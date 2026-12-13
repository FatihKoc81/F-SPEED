shader_type spatial;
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
varying float cabf;

varying vec3 lpos;
varying float dmg;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	lpos = VERTEX;
	lnrm = NORMAL;
	cabf = COLOR.r;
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
	if (livery > 0) {
		float rx = abs(lpos.x) / body_box.x;
		float ry = (lpos.y - body_box.y) / max(body_box.z - body_box.y, 0.01);
		float rz = lpos.z / body_box.w;
		float m = 0.0;
		vec3 lc = livery_color.rgb;
		if (livery == 1) {
			m = step(0.09, rx) * step(rx, 0.27) * step(-0.25, lnrm.y);
		} else if (livery == 2) {
			m = step(0.62, rx) * (step(0.4, ry) * step(ry, 0.5) + step(0.54, ry) * step(ry, 0.57));
		} else if (livery == 3) {
			m = step(ry, 0.42);
		} else if (livery == 4) {
			float h = 0.18 + 0.55 * clamp((rz + 0.25) / 1.25, 0.0, 1.0) + 0.07 * sin(rz * 36.0) + 0.04 * sin(rz * 77.0 + 1.3);
			m = step(0.55, rx) * step(-0.25, rz) * step(ry, h);
			lc = mix(lc, vec3(1.0, 0.82, 0.18), clamp((h - ry) * 5.0, 0.0, 1.0));
		} else if (livery == 5) {
			m = step(0.36, rz) * step(0.35, lnrm.y);
			float weave = step(0.5, fract((lpos.x + lpos.z) * 18.0)) * 0.5 + step(0.5, fract((lpos.x - lpos.z) * 18.0)) * 0.5;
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
	float scratch = smoothstep(0.2, 0.9, dmg);
	float streak = step(0.55, hash13(floor(lpos * vec3(35.0, 140.0, 7.0))));
	col = mix(col, vec3(0.34, 0.35, 0.37), scratch * streak * 0.85);
	col = mix(col, col * 0.35, scratch * (1.0 - streak) * 0.4);
	col *= 1.0 - dirt * 0.35;
	col *= 1.0 - wet * 0.1;
	float met = mix(metallic, 0.95, sparkle) * (1.0 - scratch * 0.4);
	float rough = clamp(liv_rough + mix(roughness, roughness * 0.55, wet) + scratch * streak * 0.45 + dirt * 0.3 + sparkle * 0.08, 0.03, 1.0);
	float coat = 1.0 - scratch * 0.85;
	vec3 emit = vec3(0.0);
	if (detailed) {
		vec3 p = lpos;
		vec3 n = normalize(lnrm);
		float ax = abs(p.x);
		// ---- camlar (kabin yüzeyi)
		float cab = step(0.5, cabf);
		float ws = cab * step(0.28, n.z) * step(abs(n.x), 0.5);
		float rw = cab * step(n.z, -0.14) * step(abs(n.x), 0.5);
		float sw = cab * step(0.5, abs(n.x)) * step(p.z, z_ws - 0.24) * step(z_cab_end + 0.5, p.z);
		float dlo = cab * step(0.34, abs(n.x)) * step(p.z, z_ws - 0.1) * step(z_cab_end + 0.3, p.z);
		// 4 kapıda B sütunu
		sw *= 1.0 - step(abs(p.z - door_z.y), 0.035) * step(door_z.y, door_z.x - 0.1);
		float glass = max(max(ws, rw), sw);
		if (louvres) {
			glass = max(max(ws, sw), rw * step(0.5, fract(p.z * 14.0)));
		}
		vec3 trim = vec3(0.012, 0.012, 0.014);
		col = mix(col, trim, dlo * (1.0 - glass));
		col = mix(col, vec3(0.015, 0.02, 0.028), glass);
		met = mix(met, 0.2, max(glass, dlo));
		rough = mix(rough, 0.02, glass);
		// ---- ön alt hava girişleri (bal peteği), ortada ve iki yanda; aralarında gövde renginde dikmeler
		float frontf = step(z_front - 0.42, p.z) * step(0.15, n.z);
		float intake = frontf * step(p.y, intake_y) * step(sill_y - 0.03, p.y) * step(ax, 0.86);
		intake *= 1.0 - step(abs(ax - 0.36), 0.035);
		vec2 hc = vec2(p.x * 38.0, p.y * 44.0);
		float hex = step(0.25, abs(fract(hc.x + step(0.5, fract(hc.y)) * 0.5) - 0.5)) * step(0.22, abs(fract(hc.y) - 0.5));
		vec3 grille = mix(vec3(0.004), vec3(0.03, 0.032, 0.036), hex);
		col = mix(col, grille, intake);
		met = mix(met, 0.5, intake);
		rough = mix(rough, 0.45, intake);
		coat = mix(coat, 0.0, intake);
		// ---- farlar: ön köşelerde arkaya doğru kalkan bant, koyu lens + LED çizgisi + iki projektör
		float hz = z_front - p.z;
		float hy0 = head_y.x + hz * 0.1;
		float hy1 = head_y.y + hz * 0.12;
		float headl = step(0.36, ax) * step(hz, 0.5) * step(hy0, p.y) * step(p.y, hy1) * step(-0.2, n.z) * step(ax, 0.98);
		col = mix(col, vec3(0.03, 0.035, 0.045), headl);
		met = mix(met, 0.9, headl);
		rough = mix(rough, 0.05, headl);
		float led = headl * step(hy1 - 0.014, p.y);
		float proj = headl * step(length(vec2((ax - 0.62) * 1.0, (p.y - (hy0 + hy1) * 0.5) * 1.3)), 0.028);
		proj = max(proj, headl * step(length(vec2((ax - 0.76) * 1.0, (p.y - (hy0 + hy1) * 0.5) * 1.3)), 0.028));
		emit += vec3(0.75, 0.88, 1.0) * (led * 5.0 + proj * 3.0);
		// ---- stoplar: arka yüzde tam genişlik ince ışık çubuğu + koyu füme lens
		float back = step(p.z, z_rear + 0.3) * step(n.z, 0.25);
		float lens = back * step(tail_y - 0.085, p.y) * step(p.y, tail_y - 0.02) * step(ax, 0.97);
		col = mix(col, vec3(0.05, 0.004, 0.006), lens);
		met = mix(met, 0.6, lens);
		rough = mix(rough, 0.06, lens);
		float bar = lens * step(abs(p.y - (tail_y - 0.05)), 0.009);
		float cluster = lens * step(0.62, ax) * step(abs(p.y - (tail_y - 0.05)), 0.026);
		emit += vec3(1.0, 0.03, 0.03) * (bar + cluster * 0.6) * (2.2 + brake * 5.5);
		// ---- arka alt: difüzör/koyu tampon altı, plaka
		float diff = step(p.z, z_rear + 0.35) * step(n.z, -0.1) * step(p.y, sill_y + 0.17);
		col = mix(col, vec3(0.012), diff);
		coat = mix(coat, 0.0, diff);
		float plate = step(p.z, z_rear + 0.3) * step(n.z, -0.55) * step(ax, 0.25) * step(sill_y + 0.2, p.y) * step(p.y, sill_y + 0.31);
		col = mix(col, vec3(0.9, 0.9, 0.86), plate);
		met = mix(met, 0.0, plate);
		// ---- yan: kapı çizgileri, yan hava girişi, koyu marşpiyel
		float sidef = step(0.55, abs(n.x)) * (1.0 - cab);
		float seam = sidef * step(sill_y + 0.05, p.y) * (step(abs(p.z - door_z.x), 0.005) + step(abs(p.z - door_z.z), 0.005)
			+ step(abs(p.z - door_z.y), 0.005) * step(door_z.y, door_z.x - 0.1));
		col = mix(col, vec3(0.01), clamp(seam, 0.0, 1.0) * 0.85);
		float vy = (p.y - (sill_y + 0.12));
		float vent = sidef * step(vent_z.y, p.z) * step(p.z, vent_z.x) * step(0.0, vy) * step(vy, 0.2 - (vent_z.x - p.z) * 0.25)
			* step(vent_z.y + 0.08, vent_z.x);
		col = mix(col, vec3(0.006), vent);
		coat = mix(coat, 0.0, vent);
		float sill = step(0.3, abs(n.x)) * step(p.y, sill_y + 0.05) * (1.0 - frontf) * step(z_rear + 0.35, p.z);
		col = mix(col, vec3(0.02, 0.021, 0.024), sill);
		met = mix(met, 0.3, sill);
		rough = mix(rough, 0.4, sill);
	}
	ALBEDO = col;
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = mix(0.05, 0.01, wet) + scratch * 0.35;
	EMISSION = emit;
}
