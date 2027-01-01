shader_type sky;
// Taranmış gerçek gök (CC0) + güneş diski. Doku yalnız üst yarım küre, karekök kodlu.
uniform sampler2D doku : filter_linear_mipmap, repeat_enable;
uniform vec3 gunes_yon = vec3(0.5, 0.8, -0.6);
uniform vec3 gunes_renk = vec3(1.0, 0.95, 0.86);
uniform float kayma = 0.0;
uniform float kuvvet = 1.0;
uniform float doygun = 1.25;
uniform vec3 ufuk = vec3(0.72, 0.80, 0.88);
uniform vec3 yer = vec3(0.16, 0.18, 0.12);
uniform vec3 gok_ton = vec3(1.0);
uniform float kapali = 0.0; // yağmur ve siste kapalı gök
uniform bool sahil_gecesi = false;
uniform int saat = 0; // 0 gündüz, 1 gün batımı, 2 gece
float zar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float el = asin(clamp(d.y, -1.0, 1.0)) / 1.5707963;
	vec2 uv = vec2(atan(d.x, -d.z) / 6.2831853 + kayma, 1.0 - clamp(el, 0.004, 0.998));
	vec3 x = textureLod(doku, uv, 0.0).rgb;
	x = x * x; vec3 c = x / max(vec3(1.0) - x, vec3(0.03)) * kuvvet;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = max(mix(vec3(l), c, doygun), vec3(0.0));
	c *= mix(vec3(1.0), gok_ton, clamp((c.b - c.r) * 2.5, 0.0, 1.0)); // yalnız mavi gök, bulut beyaz kalır
	float yak = 0.5 + 0.5 * dot(normalize(d.xz + vec2(0.0001)), normalize(gunes_yon.xz)); // güneş tarafı 1
	if (saat > 0) {
		float bl = clamp((x.r / max(x.b, 0.02) - 0.52) * 2.4, 0.0, 1.0); // bulut örtüsü
		vec3 tepe; vec3 orta; vec3 alt; vec3 br;
		if (saat == 1) {
			float y2 = yak * yak;
			tepe = vec3(0.13, 0.20, 0.40);
			orta = mix(vec3(0.36, 0.29, 0.42), vec3(0.92, 0.47, 0.25), y2);
			alt = mix(vec3(0.62, 0.42, 0.42), vec3(1.30, 0.66, 0.28), y2 * yak);
			br = mix(vec3(0.34, 0.24, 0.32), vec3(1.22, 0.62, 0.38), y2) * (0.55 + 0.65 * clamp(l, 0.0, 1.2));
		} else {
			tepe = vec3(0.008, 0.013, 0.032);
			orta = vec3(0.020, 0.030, 0.062);
			alt = vec3(0.060, 0.072, 0.115);
			br = vec3(0.045, 0.055, 0.085) * (0.5 + 0.8 * clamp(l, 0.0, 1.2));
		}
		c = mix(alt, orta, smoothstep(0.0, 0.17, el));
		c = mix(c, tepe, smoothstep(0.10, 0.62, el));
		if (saat == 2) {
			vec2 h = vec2(atan(d.x, -d.z) * 90.0, d.y * 260.0);
			vec2 hi = floor(h);
			float yz = step(0.988, zar(hi));
			vec2 of = fract(h) - vec2(0.3) - 0.4 * vec2(zar(hi + 3.1), zar(hi + 7.7));
			c += vec3(0.85, 0.92, 1.0) * yz * smoothstep(0.16, 0.0, length(of)) * smoothstep(0.03, 0.3, el) * (0.35 + 1.1 * zar(hi + 1.7)) * (1.0 - bl);
		}
		c = mix(c, br, bl * 0.85 * smoothstep(0.0, 0.06, el));
	} else {
		c = mix(c, ufuk, smoothstep(0.10, 0.0, el) * 0.75);
	}
	vec3 bulut = (saat == 2 ? 0.10 : (saat == 1 ? 0.62 : 1.0)) * vec3(0.40, 0.43, 0.47) * (0.72 + 0.35 * clamp(l * 0.5, 0.0, 1.0)) * mix(1.25, 0.85, el);
	c = mix(c, bulut, kapali);
	float m = max(dot(d, normalize(gunes_yon)), 0.0) * (1.0 - kapali);
	if (saat == 1) { c += gunes_renk * (smoothstep(0.99955, 0.99975, m) * 9.0 + pow(m, 500.0) * 1.6 + pow(m, 40.0) * 0.55 + pow(m, 6.0) * 0.14); }
	else if (saat == 2) { c += gunes_renk * (smoothstep(0.99990, 0.99994, m) * 1.6 + pow(m, 900.0) * 0.14 + pow(m, 40.0) * 0.03); }
	else { c += gunes_renk * (smoothstep(0.99985, 0.99995, m) * 8.0 + pow(m, 900.0) * 1.2 + pow(m, 60.0) * 0.22 + pow(m, 8.0) * 0.07); }
	c = mix(c, yer, smoothstep(0.0, -0.06, d.y));
	if (sahil_gecesi) {
		// Preserve the deep blue horizon in the Compatibility renderer.
		c += mix(vec3(.069,.128,.212),vec3(.019,.037,.092),smoothstep(.0,.42,el));
	}
	COLOR = c;
}
