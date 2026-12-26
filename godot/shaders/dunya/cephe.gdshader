shader_type spatial;
// Bina cephesi (ambientCG taramaları, CC0): renk, normal, pürüz (R) ve metal (G); camlar göğü yansıtır
#include "res://shaders/dunya/ortak.gdshaderinc"
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D doku_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D doku_r : filter_linear_mipmap, repeat_enable;
uniform vec3 ton = vec3(1.0);
varying float uz;
void vertex() { uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec3 r = texture(doku_r, UV).rgb;
	ALBEDO = texture(doku, UV).rgb * ton * pisik(COLOR.a, uz);
	ROUGHNESS = clamp(r.r, 0.06, 1.0);
	METALLIC = r.g * 0.75;
	NORMAL_MAP = texture(doku_n, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - smoothstep(80.0, 260.0, uz);
}
