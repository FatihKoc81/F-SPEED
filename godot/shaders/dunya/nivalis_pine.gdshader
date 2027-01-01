shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.);
uniform bool cheap = false;
uniform bool near_tree = false;
varying float light;
varying float dusting;
void vertex(){
	// The lower boughs stay dark under the snow cap. Evaluate once per vertex,
	// including for the reflected trees, instead of three sines per fragment.
	float phase = INSTANCE_CUSTOM.r;
	float height = smoothstep(.25,12.,VERTEX.y);
	dusting = .035*sin(VERTEX.y*4.5+VERTEX.x+phase*13.)+.052*height;
	light = (.59+.25*phase) * (.74+.26*height);
}
void fragment(){
	vec4 leaf = texture(atlas,UV);
	if (leaf.a < .28) discard;
	float l = dot(leaf.rgb,vec3(.22,.64,.14));
	float cap = smoothstep(.085,.34,l*(OUTPUT_IS_SRGB ? .62 : 2.18)+dusting);
	if (near_tree && !cheap) cap = min(1.,cap+.038);
	vec3 fir = mix(vec3(.038,.078,.095),vec3(.65,.75,.87),cap);
	ALBEDO = fir * light * tint;
}
