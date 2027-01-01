shader_type spatial;
render_mode cull_disabled, depth_draw_always, blend_mix;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool mirror = true;
varying vec2 p;
void vertex(){p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;}
void fragment(){
	vec3 frost = texture(grain, p * .023).rgb;
	vec3 fine = texture(grain, p * vec2(.082,.49)).rgb;
	float vein = 1. - smoothstep(.001,.014,abs(frost.b-.51 + .018*fine.g));
	float cloud = smoothstep(.34,.82,frost.g)*.38 + vein*.22;
	ALBEDO = mix(vec3(.055,.24,.36),vec3(.58,.86,.97),cloud);
	ROUGHNESS = .085 + cloud*.4 + fine.g*.05;
	METALLIC = .22;
	EMISSION = vec3(.016,.097,.158);
	SPECULAR = .48;
	NORMAL = normalize(NORMAL + (fine-.5)*.028 + (frost-.5)*.034);
	ALPHA = mirror ? .51 + cloud*.58 : .97;
}
