shader_type spatial;
// Köşe renkli boyalı parça (COLOR.a pişmiş gölge)
#include "res://shaders/dunya/ortak.gdshaderinc"
uniform sampler2D gur : filter_linear_mipmap, repeat_enable;
uniform float puruz = 0.55;
uniform float metal = 0.0;
uniform float kir = 0.25;
uniform vec3 ton = vec3(1.0);
varying float uz;
varying vec3 dn;
void vertex() { uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float g = texture(gur, vec2(dn.x + dn.z, dn.y) / 6.0).g;
	ALBEDO = COLOR.rgb * ton * (1.0 - kir + 2.0 * kir * g * 0.9) * pisik(COLOR.a, uz);
	ROUGHNESS = puruz;
	METALLIC = metal;
	SPECULAR = 0.5;
}
