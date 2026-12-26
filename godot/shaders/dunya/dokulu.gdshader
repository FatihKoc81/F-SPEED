shader_type spatial;
render_mode cull_disabled;
// Dokulu eşya: pano, seyirci, lastik duvarı, tel. COLOR.rgb çarpan, .a gölge
#include "res://shaders/dunya/ortak.gdshaderinc"
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D doku_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float olcek = 1.0;
uniform float derin = 0.0; // normal derinliği
uniform float kesim = 0.0;
uniform float puruz = 0.6;
uniform vec3 ton = vec3(1.0);
uniform float dalga = 0.0;
varying float uz;
void vertex() {
	uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += max(0.0, sin(TIME * 5.0 + floor(w.x * 0.7) * 2.1 + floor(w.z * 0.7))) * dalga;
	VERTEX.x += sin(TIME * 6.0 + w.y * 2.0 + w.z) * dalga * 0.4;
}
void fragment() {
	vec4 c = texture(doku, UV * olcek);
	if (c.a < kesim) discard;
	ALBEDO = c.rgb * COLOR.rgb * ton * pisik(COLOR.a, uz);
	ROUGHNESS = puruz;
	SPECULAR = 0.35;
	NORMAL_MAP = texture(doku_n, UV * olcek).rgb;
	NORMAL_MAP_DEPTH = derin;
}
