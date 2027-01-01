shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.);
uniform bool cheap = false;
uniform bool near_tree = false;
varying float light;
varying vec2 branch;
void vertex(){
	branch = VERTEX.xy+VERTEX.z*.59;
	light = .74 + .32 * INSTANCE_CUSTOM.r;
}
void fragment(){
	vec4 leaf = texture(atlas,UV);
	if (leaf.a < .36) discard;
	float l = dot(leaf.rgb,vec3(.22,.64,.14));
	float band = 0.;
	float fleck = 0.;
	if (!cheap) {
		band = sin(branch.y*7.3 + sin(branch.x*4.9 + light*13.)*2.4);
		fleck = sin(branch.x*23.2 + branch.y*18.3 + band*4.6);
	}
	float cap = smoothstep(.06,.31,l*(OUTPUT_IS_SRGB ? 0.67 : 2.74)+.022*band+.023*fleck);
	if (near_tree) cap = clamp(cap+.07,0.,1.);
	vec3 fir = mix(vec3(.039,.084,.103),vec3(.67,.77,.89),cap*.92);
	ALBEDO = fir * light * tint;
}
