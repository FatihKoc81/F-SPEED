shader_type spatial;
render_mode cull_disabled, unshaded;
// Use the same lighting for the close trees and their distant atlas.
// A single texture sample suffices even in dense, overlapping foliage.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform bool near_leaves = false;
varying float shade;
void vertex() {
	float phase = near_leaves ? INSTANCE_CUSTOM.r : COLOR.g;
	shade = (0.76 + phase * 0.36) * (0.77 + 0.39 * max(0.0,NORMAL.y));
	if (near_leaves) {
		shade *= mix(0.68,1.12,COLOR.r);
		VERTEX.x += sin(TIME * 1.73 + phase * 6.28 + VERTEX.y * 0.4) * .041 * COLOR.b;
	}
}
void fragment() {
	vec4 texel = texture(atlas, UV);
	if (texel.a < 0.31) discard;
	vec3 leaves = max(texel.rgb, OUTPUT_IS_SRGB ? vec3(.044,.083,.037) : vec3(.005,.012,.004));
	ALBEDO = leaves * tint * shade;
}
