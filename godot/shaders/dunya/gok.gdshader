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
void sky() {
	vec3 d = EYEDIR;
	float el = asin(clamp(d.y, -1.0, 1.0)) / 1.5707963;
	vec2 uv = vec2(atan(d.x, -d.z) / 6.2831853 + kayma, 1.0 - clamp(el, 0.004, 0.998));
	vec3 x = textureLod(doku, uv, 0.0).rgb;
	x = x * x; vec3 c = x / max(vec3(1.0) - x, vec3(0.03)) * kuvvet;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = max(mix(vec3(l), c, doygun), vec3(0.0));
	c *= mix(vec3(1.0), gok_ton, clamp((c.b - c.r) * 2.5, 0.0, 1.0)); // yalnız mavi gök, bulut beyaz kalır
	c = mix(c, ufuk, smoothstep(0.10, 0.0, el) * 0.75);
	vec3 bulut = vec3(0.40, 0.43, 0.47) * (0.72 + 0.35 * clamp(l * 0.5, 0.0, 1.0)) * mix(1.25, 0.85, el);
	c = mix(c, bulut, kapali);
	float m = max(dot(d, normalize(gunes_yon)), 0.0) * (1.0 - kapali);
	c += gunes_renk * (smoothstep(0.99985, 0.99995, m) * 8.0 + pow(m, 900.0) * 1.2 + pow(m, 60.0) * 0.22 + pow(m, 8.0) * 0.07);
	c = mix(c, yer, smoothstep(0.0, -0.06, d.y));
	COLOR = c;
}
