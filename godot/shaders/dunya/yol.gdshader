shader_type spatial;
render_mode diffuse_lambert;
// Pist asfaltı: taranmış doku + lastik birikimi (COLOR.r) + kenar tozu (COLOR.g) + çizgiler. UV = (yanal m, boyuna m; parça 80 m)
#include "res://shaders/dunya/ortak.gdshaderinc"
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D doku_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D gur : filter_linear_mipmap, repeat_enable;
uniform bool ucuz = false; // düşük kalite: normal haritası ve boyuna çizgilenme yok
uniform float yari = 6.5;
uniform vec3 ton = vec3(4.0, 4.4, 5.0);
uniform float puruz = 0.78;
uniform float islak = 0.0;
uniform int cizgi = 0; // 2 dağ yolu // 0 pist (beyaz kenar), 1 otoyol (sarı orta çift çizgi + beyaz kenar + kesik şerit)
varying float uz;
void vertex() { uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
float cz(float x, float c, float w) { float a = fwidth(x) + 0.004; return 1.0 - smoothstep(w - a, w + a, abs(x - c)); }
void fragment() {
	vec2 u = UV;
	vec4 g1 = texture(gur, u / vec2(40.0));
	vec4 g2 = ucuz ? vec4(0.5) : texture(gur, u / vec2(5.0, 80.0) + vec2(0.13, 0.0)); // boyuna çizgilenme
	vec3 a = texture(doku, u / 4.0).rgb * ton;
	float ince = texture(gur, u / 8.0).g;
	a *= 0.84 + 0.22 * (g1.r - 0.5) + 0.26 * ince;
	a = mix(a, vec3(dot(a, vec3(0.333))) * vec3(0.97, 1.0, 1.05), 0.7);
	// serim ekleri: ortada ve şeritlerde ince koyu derz, iki tonlu şeritler
	float serit = smoothstep(-0.02, 0.02, u.x - 0.15);
	a *= mix(0.94, 1.04, serit);
	a *= 1.0 - 0.45 * cz(u.x + 0.03 * (g1.g - 0.5), 0.15, 0.018);
	// lastik: ideal çizgide koyu ve biraz parlak
	float l = clamp(COLOR.r * (0.55 + 1.5 * (g2.a - 0.35)), 0.0, 1.0);
	a *= mix(1.0, 0.34, l);
	// kenar tozu
	float t = COLOR.g * smoothstep(0.35, 0.8, ince * 0.6 + g1.g * 0.6);
	a = mix(a, vec3(0.20, 0.185, 0.15), t * 0.34);
	// çizgiler
	float as = smoothstep(0.16, 0.40, ince * 0.7 + g1.b * 0.3); // aşınma
	float b = 0.0; float s = 0.0;
	if (cizgi == 0) { b = cz(abs(u.x), yari - 0.22, 0.085); }
	else if (cizgi == 2) {
		b = cz(abs(u.x), yari - 0.32, 0.085);
		s = cz(abs(u.x), 0.175, 0.076);
		// Fine aggregate in the two paved lanes, damp patches near the verges.
		float damp = smoothstep(0.53,0.74,g1.b + 0.14*COLOR.g);
		a *= 1.0 - damp*0.17;
		s *= 1.18;
	} else {
		b = cz(abs(u.x), yari - 0.55, 0.075) + cz(abs(u.x), yari * 0.5 - 0.1, 0.065) * step(fract(u.y / 10.0), 0.4);
		s = cz(abs(u.x), 0.14, 0.055);
	}
	a = mix(a, vec3(0.62, 0.62, 0.60), clamp(b, 0.0, 1.0) * as * 0.92);
	a = mix(a, vec3(0.62, 0.36, 0.03), clamp(s, 0.0, 1.0) * as * 0.92);
	float light_mask = pisik(COLOR.a, uz);
	if (cizgi == 2) {
		// Projected tree crowns have a broken edge on shadowless devices.
		light_mask += (1.0-light_mask)*smoothstep(0.48,0.8,ince+0.17*(g1.b-0.5))*0.65;
		// Checkered stripe only at the actual start, not every UV tile.
		if (COLOR.b > 0.5) a = mix(a,vec3(0.025+0.54*mod(floor(u.x*2.0)+floor(u.y*2.0),2.0)),0.78);
	}
	ALBEDO = a * light_mask * (1.0 - 0.45 * islak);
	float r = puruz - (cizgi == 2 ? 0.14*smoothstep(0.53,0.74,g1.b+0.14*COLOR.g) : 0.0) + (0.5 - ince) * 0.16 - l * 0.16;
	ROUGHNESS = mix(clamp(r, 0.3, 1.0), 0.12, islak * smoothstep(0.35, 0.6, g1.r + 0.15));
	SPECULAR = 0.5;
	if (!ucuz && uz < 60.0) {
		NORMAL_MAP = texture(doku_n, u / 4.0).rgb;
		NORMAL_MAP_DEPTH = mix(0.9, 0.25, islak) * (1.0 - smoothstep(35.0, 60.0, uz));
	}
}
