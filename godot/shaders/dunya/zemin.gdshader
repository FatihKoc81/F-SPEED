shader_type spatial;
render_mode diffuse_lambert;
// Çim / çakıl / kuru ot. Pist kenarında COLOR = (çakıl, yeşil boya, kir, gölge); arazide (0, kuruluk, orman, gölge)
#include "res://shaders/dunya/ortak.gdshaderinc"
uniform sampler2D cim : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cim_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cakil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kuru : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gur : filter_linear_mipmap, repeat_enable;
uniform bool arazi = false;
uniform bool sehir = false; // kaldırım/beton: çim lekesi ve biçme şeridi yok
uniform vec3 cim_ton = vec3(0.80, 0.80, 0.70);
uniform vec3 kuru_ton = vec3(0.62, 0.62, 0.48);
uniform float kuruluk = 0.0;
varying float uz;
uniform sampler2D kaya : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D kaya_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool kayalik = false; // dik yamaçta kaya katmanları (dağ pisti)
uniform vec3 kaya_ton = vec3(1.0);
uniform float kaya_gri = 0.0;
varying vec2 dun;
varying vec3 dn;
varying vec3 wn;
void vertex() { uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; dun = dn.xz; wn = NORMAL; }
void fragment() {
	vec2 u = UV;
	vec4 g1 = texture(gur, dun / 95.0);
	vec4 g2 = texture(gur, dun / 13.0);
	vec3 c = texture(cim, u / 2.0).rgb;
	vec3 c2 = texture(cim, u.yx / 8.0).rgb; // uzakta tekrar belli olmasın
	c = mix(c, c2, 0.35 + 0.3 * smoothstep(15.0, 60.0, uz)) * cim_ton;
	c *= 0.72 + 0.56 * g1.r;
	if (!sehir) {
		c = mix(c, c * vec3(1.30, 1.06, 0.72), smoothstep(0.45, 0.72, g1.g)); // sararmış leke
		c = mix(vec3(dot(c, vec3(0.33, 0.57, 0.10))), c, 0.80);
	}
	vec3 k = texture(kuru, u / 4.0).rgb * kuru_ton;
	float kr;
	if (arazi) {
		kr = sehir ? 0.0 : clamp(COLOR.g * 0.55 + kuruluk, 0.0, 1.0);
		c = mix(c, k, smoothstep(0.35, 0.75, kr + (g2.g - 0.5) * 0.7));
		c = mix(c, c * vec3(0.50, 0.52, 0.42), COLOR.b * 0.85); // orman altı
	} else {
		// biçilmiş çim şeritleri
		if (!sehir) c *= mix(0.93, 1.07, smoothstep(0.45, 0.55, abs(fract(u.y / 16.0) - 0.5) * 2.0));
		kr = sehir ? 0.0 : clamp(COLOR.b * 0.9 + kuruluk, 0.0, 1.0);
		c = mix(c, k * 0.9, smoothstep(0.42, 0.78, kr + (g2.g - 0.5) * 0.9));
		vec3 ck = texture(cakil, u / 2.5).rgb * vec3(0.98, 1.0, 1.04) * (0.8 + 0.4 * g2.r);
		float f = smoothstep(0.40, 0.60, COLOR.r + (g2.b - 0.5) * 0.5 * step(0.02, COLOR.r));
		c = mix(c, ck, f);
		// boyalı kaçış alanı (bordürün dışı)
		float b = smoothstep(0.55, 0.62, COLOR.g);
		vec3 by = vec3(0.035, 0.21, 0.13) * (0.7 + 0.6 * g2.g);
		by = mix(by, vec3(0.2, 0.2, 0.19), smoothstep(0.62, 0.75, g2.b) * 0.5);
		c = mix(c, by, b);
	}
	NORMAL_MAP = texture(cim_n, u / 2.0).rgb;
	NORMAL_MAP_DEPTH = 0.8 * (1.0 - smoothstep(20.0, 60.0, uz));
	if (kayalik) {
		float dik = smoothstep(0.86, 0.70, normalize(wn).y + (g2.g - 0.5) * 0.30);
		if (dik > 0.01) {
			vec2 ku = (abs(wn.x) > abs(wn.z) ? dn.zy : dn.xy) * vec2(1.0, -1.0) / 9.0 + (g1.rg - 0.5) * 0.12;
			vec3 ky = texture(kaya, ku).rgb * kaya_ton;
			ky = mix(ky, texture(kaya, ku * 0.37).rgb * kaya_ton, 0.4) * (0.75 + 0.5 * g1.r);
			ky = mix(ky, vec3(dot(ky, vec3(0.4, 0.45, 0.15))) * kaya_ton, kaya_gri);
			c = mix(c, ky, dik);
			NORMAL_MAP = mix(NORMAL_MAP, texture(kaya_n, ku).rgb, dik);
			NORMAL_MAP_DEPTH = mix(NORMAL_MAP_DEPTH, 1.6 * (1.0 - smoothstep(60.0, 200.0, uz)), dik);
		}
	}
	ALBEDO = c * pisik(COLOR.a, uz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
