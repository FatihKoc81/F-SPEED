shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;
// Yola yapışık lastik izi
uniform sampler2D gur : filter_linear_mipmap_anisotropic, repeat_enable;
void vertex() { vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); VERTEX += (inverse(MODELVIEW_MATRIX) * vec4(normalize(-v.xyz) * min(0.02 * -v.z * 0.12, 0.25), 0.0)).xyz; }
void fragment() {
	float n = texture(gur, vec2(UV.x * 0.4, UV.y / 9.0)).a;
	float e = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = vec3(0.012, 0.012, 0.014);
	ALPHA = COLOR.a * e * smoothstep(0.22, 0.62, n) * 0.62;
}
