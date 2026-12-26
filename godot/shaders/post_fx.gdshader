shader_type canvas_item;
// Ekran efektleri: hıza göre yön ve derinliğe duyarlı bulanıklık (yer ve kenar akar, uzak ve oyuncu aracı net kalır),
// viraj dönüş bulanıklığı, nitroda renk kayması ve hız çizgileri, vinyet, çarpmada parlama. DÜŞÜK'te kapalı.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float blur = 0.0;            // ileri yol (m) × pozlama
uniform vec2 kacis = vec2(0.5, 0.46); // kaçış noktası (hareket yönünün ekrandaki yeri)
uniform vec2 donme = vec2(0.0);      // kamera dönüşünün ekran kayması
uniform vec4 arac = vec4(0.5, 0.7, 0.0, 0.0); // oyuncu aracı: merkez, yarı boy (0 = maske yok)
uniform float oran = 1.78;
uniform float odak = 1.0;            // 0.5 / tan(fov/2)
uniform float goz = 1.8;             // kameranın yerden yüksekliği
uniform float aberr = 0.0;
uniform float lines = 0.0;
uniform float vignette = 0.30;
uniform float flash = 0.0;
uniform float time_s = 0.0;
uniform int samples = 6;

float hash(float n) { return fract(sin(n) * 43758.5453); }
float maske(vec2 uv) {
	if (arac.z <= 0.0) return 0.0;
	vec2 q = (uv - arac.xy) / arac.zw;
	return 1.0 - smoothstep(0.75, 1.15, pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - kacis;
	// 1/derinlik kestirimi: alt yarı düz yer, yanlar ~11 m ötede duvar, üst ~9 m
	float alt = max(d.y, 0.0) / (odak * goz);
	float yan = abs(d.x) * oran / (odak * 11.0);
	float ust = max(-d.y, 0.0) / (odak * 9.0);
	float iz = max(alt, max(yan, ust));
	vec2 v = d * min(blur * iz, 0.22) + donme * 0.75;
	float L = length(v * vec2(oran, 1.0));
	v *= min(1.0, 0.075 / max(L, 1e-4));
	float m0 = maske(uv);
	v *= 1.0 - m0;
	vec3 merkez = texture(screen_tex, uv).rgb;
	vec3 col = merkez;
	if (samples > 0 && L > 0.0006) {
		float dit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
		float w = 1.0;
		for (int i = 0; i < samples; i++) {
			float t = (float(i) + 0.5 + dit) / float(samples) - 0.5;
			vec2 q = uv + v * t;
			float k = 1.0 - maske(q);
			col += texture(screen_tex, q).rgb * k;
			w += k;
		}
		col /= w;
	}
	vec2 c = uv - vec2(0.5, 0.5);
	float r = length(c * vec2(oran, 1.0));
	if (aberr > 0.001) {
		float a = aberr * 0.010 * r;
		col.r = mix(col.r, texture(screen_tex, uv - c * a).r, 0.7);
		col.b = mix(col.b, texture(screen_tex, uv + c * a).b, 0.7);
	}
	if (lines > 0.001) {
		float ang = atan(d.y, d.x * oran);
		float seg = floor(ang * 70.0);
		float h = hash(seg * 1.37 + floor(time_s * 22.0));
		float along = fract(r * 3.0 - time_s * 6.0 + h * 5.0);
		float streak = step(0.92, h) * smoothstep(0.45, 1.0, r) * smoothstep(0.0, 0.4, along) * (1.0 - along);
		col += vec3(0.8, 0.88, 1.0) * streak * lines * 0.35;
	}
	col *= 1.0 - vignette * smoothstep(0.42, 1.12, r);
	col = mix(col, vec3(1.0, 0.95, 0.9), flash * 0.35);
	COLOR = vec4(col, 1.0);
}
