shader_type spatial;
// Bina cephesi (ambientCG taramaları, CC0): renk, normal, pürüz (R) ve metal (G); camlar göğü yansıtır
#include "res://shaders/dunya/ortak.gdshaderinc"
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D doku_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D doku_r : filter_linear_mipmap, repeat_enable;
uniform vec3 ton = vec3(1.0);
uniform float gece = 0.0; // gece pencerelerin bir bölümü ışıklı
float zar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
varying float uz;
void vertex() { uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec3 r = texture(doku_r, UV).rgb;
	vec3 tint = mix(vec3(1.0), COLOR.rgb, smoothstep(.25,.60,r.r)*.78);
	ALBEDO = texture(doku, UV).rgb * ton * tint * pisik(COLOR.a, uz);
	ROUGHNESS = clamp(r.r, 0.06, 1.0);
	METALLIC = r.g * 0.75;
	if (gece > 0.0) {
		float cam = 1.0 - smoothstep(0.16, 0.34, r.r); // cam pürüzsüz
		vec2 oda = floor(UV * vec2(6.0, 6.0));
		float yan = step(0.70, zar(oda));
		EMISSION = mix(vec3(1.0, 0.72, 0.40), vec3(0.75, 0.86, 1.0), step(0.7, zar(oda + 5.3))) * cam * yan * gece * (0.18 + 0.52 * zar(oda + 2.1));
	}
	NORMAL_MAP = texture(doku_n, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - smoothstep(80.0, 260.0, uz);
}
