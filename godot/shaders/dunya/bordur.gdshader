shader_type spatial;
#include "res://shaders/dunya/ortak.gdshaderinc"
uniform sampler2D gur : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 renk1 : source_color = vec3(0.72, 0.06, 0.06);
uniform vec3 renk2 : source_color = vec3(0.90, 0.90, 0.88);
varying float uz;
void vertex() { uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	float p = fract(UV.y / 4.0);
	float a = fwidth(UV.y / 4.0) + 0.004;
	float k = smoothstep(0.5 - a, 0.5 + a, p) * (1.0 - smoothstep(1.0 - a, 1.0, p));
	vec4 g = texture(gur, UV / 3.0);
	vec4 g2 = texture(gur, UV / vec2(2.0, 24.0));
	vec3 c = mix(renk1, renk2, k);
	c = mix(c, vec3(0.30, 0.29, 0.27), smoothstep(0.60, 0.80, g.b) * 0.7); // dökülmüş boya
	c *= mix(1.0, 0.42, smoothstep(0.45, 0.75, g2.a) * 0.75); // lastik sürtmesi
	c *= 0.86 + 0.28 * g.g;
	ALBEDO = c * pisik(COLOR.a, uz);
	ROUGHNESS = 0.62;
	SPECULAR = 0.4;
}
