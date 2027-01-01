shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
varying float eye_depth;
void vertex() {
	eye_depth = length((MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz);
	if (COLOR.a > 0.5) {
		VERTEX.z += sin(TIME*1.6+MODEL_MATRIX[3].z*.3+VERTEX.x*.42) * UV.y * .105;
	}
}
void fragment() {
	if (COLOR.a < 0.5) {
		ALBEDO = texture(bark, UV*vec2(0.54,0.53)).rgb * vec3(.77,.66,.51);
	} else {
		float rhythm = UV.y*38.0+UV.x*(1.05+sin(UV.y*4.0)*.39);
		float blade = fract(rhythm);
		float tip = sin(floor(rhythm)*41.78)*.13;
		float far_mix = smoothstep(26.,90.,eye_depth);
		if (UV.x > .078 && (blade < (.24+.19*UV.x)*(1.-far_mix) || UV.x > .89+tip)) discard;
		vec3 green = COLOR.rgb * mix(.62,1.34,blade);
		ALBEDO = mix(green, vec3(.22,.32,.042),1.-smoothstep(0.,.052,UV.x));
		BACKLIGHT = ALBEDO * .52;
	}
	ROUGHNESS = .84;
}
