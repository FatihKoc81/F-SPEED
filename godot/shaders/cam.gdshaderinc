// 8.10: araç camı: koyu füme, içi seçilir, çevreyi keskin yansıtır (düz siyah levha gibi durmaz)
uniform vec4 ton : source_color = vec4(0.012, 0.016, 0.021, 1.0);
uniform float koyu = 0.58;
uniform float wet = 0.0;
#include "res://shaders/cevre.gdshaderinc"
varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float bak = clamp(abs(dot(n, v)), 0.0, 1.0);  // 1i azıcık aşarsa pow() sayı olmayan değer üretir
	float fr = 0.055 + 0.80 * pow(1.0 - bak, 4.2);
	ALBEDO = ton.rgb;
	METALLIC = 0.0;
	ROUGHNESS = 0.05;
	SPECULAR = yansima > 0 ? 0.0 : 0.5;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.03;
	vec3 y = vec3(0.0);
	if (yansima > 0) {
		vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-v, n), 0.0)).xyz);
		vec3 rl = normalize(transpose(mat3(MODEL_MATRIX)) * rw);
		y = vernik_cevre(rw, rl, lpos, length(fwidth(rw)));
		// dik yan cam ufuktaki ışık şeridini olduğu gibi yansıtıp sütlü durmasın; eğik ön camın parlaması kalır
		y /= 1.0 + dot(y, vec3(0.33)) * (0.45 + 2.2 * smoothstep(0.30, 0.04, abs(rw.y)));
	}
#ifdef SAYDAM
	ALPHA = clamp(mix(koyu, 1.0, fr * 1.4), 0.0, 1.0);
	EMISSION = y * fr * 1.15 / max(ALPHA, 0.3);
#else
	// içi olmayan (uzaktaki) araçta: koltuk hizasında hafif açılan derinlik
	EMISSION = y * fr * 1.15 + vec3(0.010, 0.011, 0.013) * bak;
#endif
}
