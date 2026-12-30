// F-SPEED araç boyası (3.0): vernikli metalik boya + metal pullar, yağmurda ıslak parlaklık,
// görsel hasar: çarpma noktalarında içe göçük, çizik ve astar görünen boya kalkması.

uniform vec4 base_color : source_color = vec4(0.8, 0.1, 0.1, 1.0);
uniform float metallic = 0.45;
uniform float roughness = 0.2;
uniform float flake = 0.6;
uniform float wet = 0.0;
uniform float dirt = 0.0;
uniform vec4 dents[8];
uniform float dent_radius = 0.6;
uniform float dent_depth = 0.075;
// 3.3: kaplama (0 yok, 1 çift şerit, 2 yan şerit, 3 iki renk, 4 alev, 5 karbon kaput), gövde kutusu (yarım genişlik, alt y, üst y, yarım boy)
uniform int livery = 0;
uniform vec4 livery_color : source_color = vec4(1.0);
uniform vec4 body_box = vec4(1.0, 0.1, 1.2, 2.2);
varying vec3 lnrm;
// 4.3 tek parça gövde (CarBody): COLOR.r = kabin; camlar, farlar, stoplar, hava girişleri, kapı çizgileri yüzeye çizilir
uniform bool detailed = false;
uniform float z_ws = 0.98;      // ön cam tabanı
uniform float z_cab_end = -1.9;
uniform float z_front = 2.3;
uniform float z_rear = -2.28;
uniform vec2 head_y = vec2(0.42, 0.5);
uniform float tail_y = 0.75;
uniform float intake_y = 0.33;
uniform vec3 door_z = vec3(0.95, -0.3, -0.3); // ön, (4 kapıda) orta, arka
uniform vec2 vent_z = vec2(-0.6, -0.9);
uniform float sill_y = 0.2;
uniform float brake = 0.0;
uniform bool louvres = false;
// 4.4 araç kimliği: far, stop, ızgara biçimleri ve kaput panjurları
uniform int head_style = 0;
uniform int rear_style = 0;
uniform int grille_style = 0;
uniform bool hood_vents = false;
varying float cabf;

varying vec3 lpos;
varying float dmg;

varying float cabd;

// 5.0: kenar yumuşatmalı step (çizimli ayrıntılar pikselli/basamaklı görünmesin)
float aa(float e, float x) {
	float d = x - e;
	float w = max(fwidth(d), 1e-5) * 0.75;
	return smoothstep(-w, w, d);
}

// 8.9: vernikte keskin çevre yansıması. Mobil çizici verniğe gökyüzünü yansıtmıyor, boya mat duruyordu.
// 1 = garaj (stüdyo ışık kutuları dokusu), 2 = yarış (gök, ufuk silueti, asfalt; gece araç boyunca akan sokak lambaları)
uniform int yansima = 0;
uniform sampler2D yansima_doku : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec3 y_ust = vec3(0.3, 0.5, 0.9);
uniform vec3 y_ufuk = vec3(1.0);
uniform vec3 y_yer = vec3(0.08);
uniform float y_sokak = 0.0;
uniform float y_yol = 0.0;

// yay: yansıma yönünün bir pikseldeki değişimi; panel aralarında ve pahlarda beyaz nokta parıldamasın diye süzülür
vec3 vernik_cevre(vec3 rw, vec3 rl, vec3 p, float yay) {
	if (yansima == 1) {
		vec2 uv = vec2(atan(rw.x, -rw.z) * 0.15915494 + 0.5, acos(clamp(rw.y, -1.0, 1.0)) * 0.31830989);
		return textureLod(yansima_doku, uv, clamp(log2(yay * 163.0 + 1.0), 0.0, 8.0)).rgb;
	}
	vec3 g = mix(y_ufuk, y_ust, smoothstep(0.0, 0.55, rw.y));
	float az = atan(rw.x, -rw.z);
	float sil = 0.055 + 0.030 * sin(az * 9.0) + 0.022 * sin(az * 23.0 + 1.7);
	g *= mix(0.16, 1.0, smoothstep(sil - 0.012, sil + 0.018, rw.y));
	g = mix(y_yer, g, smoothstep(-0.03, 0.01, rw.y));
	if (y_sokak > 0.0 && rl.y > 0.03) {
		float t = 6.5 / rl.y;
		float yan = (abs(p.x + rl.x * t) - 5.0) * 0.75;
		float boy = (abs(fract((p.z + rl.z * t + y_yol) / 24.0) - 0.5)) * 9.0;
		g += vec3(1.0, 0.86, 0.66) * exp(-yan * yan) * exp(-boy * boy) * smoothstep(0.05, 0.22, rl.y) * y_sokak / (1.0 + yay * 5.0);
	}
	return g;
}

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	lpos = VERTEX;
	lnrm = NORMAL;
	cabf = detailed ? 1.0 : COLOR.r;  // 8.9: gövde dosyasındaki ortam gölgesi (araclar/arac/ao.py)
	cabd = UV2.x;
	float d = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 dn = dents[i];
		if (dn.w > 0.0) {
			float r = length(VERTEX - dn.xyz) / dent_radius;
			d += dn.w * max(0.0, 1.0 - r * r);
		}
	}
	d = min(d, 1.3);
	dmg = d;
	VERTEX -= NORMAL * d * dent_depth * (0.7 + 0.6 * hash13(floor(VERTEX * 7.0)));
}

void fragment() {
	vec3 col = base_color.rgb;
	float liv_rough = 0.0;
	// 8.9: metalik boya bakış açısına göre açılıp koyulaşır; girinti ve panel araları kararır
	float bak = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float golge = smoothstep(0.06, 0.62, cabf);
	if (livery > 0) {
		float rx = abs(lpos.x) / body_box.x;
		float ry = (lpos.y - body_box.y) / max(body_box.z - body_box.y, 0.01);
		float rz = lpos.z / body_box.w;
		float m = 0.0;
		vec3 lc = livery_color.rgb;
		if (livery == 1) {
			m = aa(0.09, rx) * aa(rx, 0.27) * aa(-0.25, lnrm.y);
		} else if (livery == 2) {
			m = aa(0.62, rx) * (aa(0.4, ry) * aa(ry, 0.5) + aa(0.54, ry) * aa(ry, 0.57));
		} else if (livery == 3) {
			m = aa(ry, 0.42);
		} else if (livery == 4) {
			float h = 0.18 + 0.55 * clamp((rz + 0.25) / 1.25, 0.0, 1.0) + 0.07 * sin(rz * 36.0) + 0.04 * sin(rz * 77.0 + 1.3);
			m = aa(0.55, rx) * aa(-0.25, rz) * aa(ry, h);
			lc = mix(lc, vec3(1.0, 0.82, 0.18), clamp((h - ry) * 5.0, 0.0, 1.0));
		} else if (livery == 5) {
			m = aa(0.36, rz) * aa(0.35, lnrm.y);
			float weave = aa(0.5, fract((lpos.x + lpos.z) * 18.0)) * 0.5 + aa(0.5, fract((lpos.x - lpos.z) * 18.0)) * 0.5;
			lc = mix(vec3(0.03, 0.033, 0.04), vec3(0.09, 0.095, 0.11), weave);
			liv_rough = 0.12 * m;
		}
		col = mix(col, lc, m);
	}
	// 3.8: ince pullar (eskisi kumlu/oyuncak gibi görünüyordu) ve gövde altına doğru ortam gölgesi
	float f = hash13(floor(lpos * 900.0));
	float sparkle = step(0.97, f) * flake * 0.5;
	float ry_ao = clamp((lpos.y - body_box.y) / max(body_box.z - body_box.y, 0.01), 0.0, 1.0);
	col *= mix(0.42, 1.0, smoothstep(0.02, 0.42, ry_ao));
	col *= mix(0.62, 1.10, pow(bak, 1.4)) * mix(0.03, 1.0, golge);
	float scratch = smoothstep(0.2, 0.9, dmg);
	float streak = step(0.55, hash13(floor(lpos * vec3(35.0, 140.0, 7.0))));
	col = mix(col, vec3(0.34, 0.35, 0.37), scratch * streak * 0.85);
	col = mix(col, col * 0.35, scratch * (1.0 - streak) * 0.4);
	col *= 1.0 - dirt * 0.35;
	col *= 1.0 - wet * 0.1;
	float met = mix(metallic, 0.95, sparkle) * (1.0 - scratch * 0.4);
	float rough = clamp(liv_rough + mix(roughness, roughness * 0.55, wet) + scratch * streak * 0.45 + dirt * 0.3 + sparkle * 0.08, 0.03, 1.0);
	float coat = (1.0 - scratch * 0.85) * smoothstep(0.10, 0.45, cabf);
	met *= mix(0.2, 1.0, golge);
	rough = mix(0.75, rough, golge);
	vec3 emit = vec3(0.0);
	float glass_m = 0.0;
	if (detailed) {
		vec3 p = lpos;
		vec3 n = normalize(lnrm);
		float ax = abs(p.x);
		// ---- camlar (kabin yüzeyi)
		float cab = aa(0.0, cabd);
		float ws = cab * aa(0.28, n.z) * aa(abs(n.x), 0.5);
		float rw = cab * aa(n.z, -0.14) * aa(abs(n.x), 0.5);
		float cpz = z_cab_end + 0.62 + (p.y - tail_y) * 1.4;
		float sw = cab * aa(0.5, abs(n.x)) * aa(p.z, z_ws - 0.24) * aa(cpz, p.z);
		float dlo = cab * aa(0.34, abs(n.x)) * aa(p.z, z_ws - 0.1) * aa(cpz - 0.06, p.z);
		// 4 kapıda B sütunu
		sw *= 1.0 - aa(abs(p.z - door_z.y), 0.035) * aa(door_z.y, door_z.x - 0.1);
		float glass = max(max(ws, rw), sw);
		if (louvres) {
			glass = max(max(ws, sw), rw * aa(0.5, fract(p.z * 14.0)));
		}
		vec3 trim = vec3(0.012, 0.012, 0.014);
		col = mix(col, trim, dlo * (1.0 - glass));
		glass_m = glass;
		col = mix(col, vec3(0.015, 0.02, 0.028), glass);
		met = mix(met, 0.2, max(glass, dlo));
		rough = mix(rough, 0.02, glass);
		// ---- ön alt hava girişleri (bal peteği), ortada ve iki yanda; aralarında gövde renginde dikmeler
		float frontf = aa(z_front - 0.42, p.z) * aa(0.15, n.z);
		float intake = frontf * aa(p.y, intake_y) * aa(sill_y - 0.03, p.y) * aa(ax, 0.86);
		intake *= 1.0 - aa(abs(ax - 0.36), 0.035);
		vec2 hc = vec2(p.x * 38.0, p.y * 44.0);
		float hex = aa(0.25, abs(fract(hc.x + aa(0.5, fract(hc.y)) * 0.5) - 0.5)) * aa(0.22, abs(fract(hc.y) - 0.5));
		vec3 grille = mix(vec3(0.004), vec3(0.03, 0.032, 0.036), hex);
		col = mix(col, grille, intake);
		met = mix(met, 0.5, intake);
		rough = mix(rough, 0.45, intake);
		coat = mix(coat, 0.0, intake);
		// ---- farlar: ön köşelerde arkaya doğru kalkan bant, koyu lens + LED çizgisi + iki projektör
		float hz = z_front - p.z;
		float hy0 = head_y.x + hz * 0.1 + hz * hz * 0.32;
		float hy1 = head_y.y + hz * 0.12;
		float headl = aa(0.36 + hz * 0.25, ax) * aa(hz, 0.5) * aa(hy0, p.y) * aa(p.y, hy1) * aa(-0.2, n.z) * aa(ax, 0.98);
		// 6.0: lens = füme cam altında krom yansıtıcı (alttan üste parlaklaşan), çizgi gibi değil gerçek far kabı gibi
		float hv = clamp((p.y - hy0) / max(hy1 - hy0, 0.01), 0.0, 1.0);
		vec3 bowl = mix(vec3(0.05, 0.055, 0.065), vec3(0.32, 0.33, 0.36), smoothstep(0.15, 0.85, hv) * (0.6 + 0.4 * sin(ax * 60.0) * 0.5 + 0.2));
		col = mix(col, bowl, headl);
		met = mix(met, 1.0, headl);
		rough = mix(rough, 0.03, headl);
		coat = mix(coat, 1.0, headl);
		float hmid = (hy0 + hy1) * 0.5;
		float hh = max(hy1 - hy0, 0.01);
		float led = 0.0;
		float proj = 0.0;
		if (head_style == 0) {
			// ince LED bıçak + iki küçük projektör
			led = headl * aa(hy1 - 0.014, p.y);
			proj = headl * aa(length(vec2(ax - 0.62, (p.y - hmid) * 1.3)), 0.02);
			proj = max(proj, headl * aa(length(vec2(ax - 0.76, (p.y - hmid) * 1.3)), 0.02));
		} else if (head_style == 1) {
			// dörtlü dikey LED modül: koyu lens içinde dört ince ışık çubuğu ve üstte ince çizgi
			float cell = fract((ax - 0.47) / 0.105);
			float inside = aa(0.47, ax) * aa(ax, 0.89);
			led = headl * inside * aa(0.38, cell) * aa(cell, 0.52) * aa(hy0 + hh * 0.2, p.y) * aa(p.y, hy1 - hh * 0.25);
			led = max(led, headl * aa(hy1 - 0.01, p.y) * 0.8);
		} else if (head_style == 2) {
			// Y pençe: iki çapraz LED çizgi ve dikey kol
			float u = (ax - 0.4) / 0.55;
			float v = (p.y - hy0) / hh;
			float l1 = aa(abs(v - (0.95 - u * 0.9)), 0.035) * aa(0.35, u);
			float l2 = aa(abs(v - (0.05 + u * 0.9)), 0.035) * aa(0.35, u);
			float l3 = aa(abs(u - 0.38), 0.015);
			led = headl * clamp(l1 + l2 + l3, 0.0, 1.0);
		} else if (head_style == 3) {
			// yatay ince oval lens: üst kenarda kavisli LED, içte krom yansıtıcı, küçük koyu projektör
			vec2 q = vec2((ax - 0.7) / 0.2, (p.y - hmid) / (hh * 0.5));
			float r = length(q);
			headl *= aa(r, 1.0);
			led = headl * aa(0.8, r) * aa(-0.1, q.y);
			col = mix(col, vec3(0.22, 0.23, 0.25), headl * aa(r, 0.75) * aa(q.y, 0.2));
			proj = headl * aa(length(q - vec2(-0.35, -0.15)), 0.16) * 0.5;
		} else if (head_style == 4) {
			// ince lüks far: yalnızca üst LED çizgisi, alt lens krom
			led = headl * aa(hy1 - 0.02, p.y);
			col = mix(col, vec3(0.3, 0.31, 0.33), headl * aa(p.y, hy0 + 0.02));
		} else {
			// tam genişlik ışık bandı (ortada da devam eder)
			float band = aa(z_front - 0.3, p.z) * aa(-0.2, n.z) * aa(abs(p.y - (hy1 - 0.006)), 0.004) * aa(ax, 0.95);
			led = max(headl * aa(hy1 - 0.01, p.y), band);
			proj = headl * aa(length(vec2(ax - 0.78, (p.y - hmid) * 1.3)), 0.022);
		}
		emit += vec3(0.8, 0.9, 1.0) * (led * 2.6 + proj * 1.6);
		// ---- ön ızgara: 1 dik krom çubuklu büyük ızgara, 2 ortada at nalı
		float face = aa(z_front - 0.18, p.z) * aa(0.3, n.z);
		if (grille_style == 1) {
			float gm = face * aa(ax, 0.34) * aa(intake_y + 0.02, p.y) * aa(p.y, head_y.y - 0.01);
			float slat = aa(0.5, fract(p.x * 30.0));
			vec3 gc = mix(vec3(0.02), vec3(0.75, 0.77, 0.8), slat);
			float frame = gm * (1.0 - aa(ax, 0.32) * aa(intake_y + 0.04, p.y) * aa(p.y, head_y.y - 0.03));
			col = mix(col, mix(gc, vec3(0.8, 0.82, 0.86), frame), gm);
			met = mix(met, 0.95, gm);
			rough = mix(rough, 0.12, gm);
		} else if (grille_style == 2) {
			float gy = (p.y - (intake_y - 0.06)) / max(head_y.y - intake_y, 0.05);
			float hsh = aa(ax, 0.17 * (0.65 + 0.35 * clamp(gy, 0.0, 1.0))) * aa(0.0, gy) * aa(gy, 1.0);
			float gm = face * hsh;
			float rimg = gm * (1.0 - aa(ax, 0.17 * (0.65 + 0.35 * clamp(gy, 0.0, 1.0)) - 0.025) * aa(0.06, gy) * aa(gy, 0.94));
			vec2 hc2 = vec2(p.x * 60.0, p.y * 60.0);
			float mesh = aa(0.3, abs(fract(hc2.x + hc2.y) - 0.5)) * aa(0.3, abs(fract(hc2.x - hc2.y) - 0.5));
			col = mix(col, mix(mix(vec3(0.005), vec3(0.06), mesh), vec3(0.82, 0.84, 0.88), rimg), gm);
			met = mix(met, 0.95, gm);
			rough = mix(rough, 0.15, gm);
		}
		// ---- kaput panjurları
		if (hood_vents) {
			float hood = aa(0.6, n.y) * (1.0 - cab) * aa(z_ws + 0.25, p.z) * aa(p.z, z_front - 0.4) * aa(0.12, ax) * aa(ax, 0.42);
			float lv = aa(0.45, fract(p.z * 22.0));
			col = mix(col, vec3(0.006), hood * lv);
			coat = mix(coat, 0.0, hood);
		}
		// ---- stoplar: arka yüzde tam genişlik ince ışık çubuğu + koyu füme lens
		float back = aa(p.z, z_rear + 0.3) * aa(n.z, 0.25);
		float lens = back * aa(tail_y - 0.085, p.y) * aa(p.y, tail_y - 0.02) * aa(ax, 0.97);
		float ty = tail_y - 0.05;
		float bar = 0.0;
		float cluster = 0.0;
		if (rear_style == 0) {
			bar = lens * aa(abs(p.y - ty), 0.009);
			cluster = lens * aa(0.62, ax) * aa(abs(p.y - ty), 0.026);
		} else if (rear_style == 1) {
			lens *= aa(0.5, ax);
			cluster = lens * (aa(abs(p.y - ty + 0.018), 0.008) + aa(abs(p.y - ty - 0.018), 0.008));
			bar = lens * aa(0.88, ax);
		} else if (rear_style == 2) {
			// C / Y biçimi: yanlarda dikey kol + iki yatay kol
			lens *= aa(0.55, ax);
			float vert = aa(abs(ax - 0.62), 0.012);
			float hor = aa(0.62, ax) * (aa(abs(p.y - (tail_y - 0.025)), 0.008) + aa(abs(p.y - (tail_y - 0.075)), 0.008));
			cluster = lens * clamp(vert + hor, 0.0, 1.0);
		} else if (rear_style == 3) {
			// yuvarlak çift stop
			float d1 = length(vec2(ax - 0.62, (p.y - ty) * 1.2));
			float d2 = length(vec2(ax - 0.8, (p.y - ty) * 1.2));
			lens *= aa(0.5, ax);
			cluster = lens * (aa(abs(d1 - 0.035), 0.009) + aa(abs(d2 - 0.035), 0.009));
			bar = lens * (aa(d1, 0.018) + aa(d2, 0.018));
		} else {
			// ince lüks: dikey dar lambalar, ortada krom şerit
			lens *= aa(0.7, ax);
			cluster = lens * aa(abs(ax - 0.82), 0.05);
			float chrome = back * aa(abs(p.y - ty), 0.006) * aa(ax, 0.68);
			col = mix(col, vec3(0.8, 0.82, 0.86), chrome);
			met = mix(met, 1.0, chrome);
		}
		col = mix(col, vec3(0.05, 0.004, 0.006), lens);
		met = mix(met, 0.6, lens);
		rough = mix(rough, 0.06, lens);
		emit += vec3(1.0, 0.03, 0.03) * clamp(bar + cluster * 0.8, 0.0, 1.2) * (3.4 + brake * 5.5);
		// ---- arka alt: difüzör/koyu tampon altı, plaka
		float diff = aa(p.z, z_rear + 0.35) * aa(n.z, -0.1) * aa(p.y, sill_y + 0.17);
		col = mix(col, vec3(0.012), diff);
		coat = mix(coat, 0.0, diff);
		// 6.0: arka tamponda iki yanda koyu bal peteği hava çıkışları (düz kırmızı arka yüz yerine)
		float outl = back * aa(abs(p.y - (sill_y + 0.24)), 0.055) * aa(0.42, ax) * aa(ax, 0.86);
		vec2 hr = vec2(p.x * 34.0, p.y * 40.0);
		float hex2 = aa(0.25, abs(fract(hr.x + aa(0.5, fract(hr.y)) * 0.5) - 0.5)) * aa(0.22, abs(fract(hr.y) - 0.5));
		col = mix(col, mix(vec3(0.004), vec3(0.03, 0.032, 0.036), hex2), outl);
		coat = mix(coat, 0.0, outl);
		rough = mix(rough, 0.5, outl);
		float plate = aa(p.z, z_rear + 0.3) * aa(n.z, -0.55) * aa(ax, 0.25) * aa(sill_y + 0.2, p.y) * aa(p.y, sill_y + 0.31);
		col = mix(col, vec3(0.72, 0.72, 0.7), plate);
		met = mix(met, 0.0, plate);
		// ---- yan: kapı çizgileri, yan hava girişi, koyu marşpiyel
		float sidef = aa(0.55, abs(n.x)) * (1.0 - cab);
		float seam = sidef * aa(sill_y + 0.05, p.y) * (aa(abs(p.z - door_z.x), 0.005) + aa(abs(p.z - door_z.z), 0.005)
			+ aa(abs(p.z - door_z.y), 0.005) * aa(door_z.y, door_z.x - 0.1));
		col = mix(col, vec3(0.01), clamp(seam, 0.0, 1.0) * 0.85);
		float vy = (p.y - (sill_y + 0.1));
		float vent = sidef * aa(vent_z.y, p.z) * aa(p.z, vent_z.x) * aa(0.0, vy) * aa(vy, 0.035 + (vent_z.x - p.z) * 0.1)
			* aa(vent_z.y + 0.08, vent_z.x);
		col = mix(col, vec3(0.006), vent);
		coat = mix(coat, 0.0, vent);
		float sill = aa(0.3, abs(n.x)) * aa(p.y, sill_y + 0.055 - abs(p.z) * 0.008) * (1.0 - frontf) * aa(z_rear + 0.35, p.z);
		col = mix(col, vec3(0.02, 0.021, 0.024), sill);
		met = mix(met, 0.3, sill);
		rough = mix(rough, 0.4, sill);
	}
	ALBEDO = col;
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = 0.6 * golge;
	AO = mix(0.15, 1.0, golge);
	AO_LIGHT_AFFECT = 0.55;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = mix(0.05, 0.01, wet) + scratch * 0.35;
	if (yansima > 0) {
		vec3 rv = reflect(-normalize(VIEW), normalize(NORMAL));
		vec3 rw = normalize((INV_VIEW_MATRIX * vec4(rv, 0.0)).xyz);
		vec3 rl = normalize(transpose(mat3(MODEL_MATRIX)) * rw);
		float yay = length(fwidth(rw));
		float fr2 = (0.045 + 0.55 * pow(1.0 - bak, 4.0)) / (1.0 + yay * 1.5);
		emit += vernik_cevre(rw, rl, lpos, yay) * fr2 * coat * golge * (1.0 - dirt * 0.6);
		rough = clamp(rough + yay * 0.5, 0.0, 1.0);
	}
	EMISSION = emit;
#ifdef GLASS_PASS
	// 6.0: gerçek cam (iç mekân görünür); kenara doğru yansıma artar (Fresnel)
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALPHA = mix(1.0, mix(0.3, 0.92, fr), glass_m);
	ALBEDO = mix(ALBEDO, vec3(0.02, 0.025, 0.032), glass_m);
	CLEARCOAT = mix(CLEARCOAT, 1.0, glass_m);
#endif
}
