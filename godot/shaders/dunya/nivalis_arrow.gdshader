shader_type spatial;
render_mode cull_disabled, unshaded;
void fragment(){
	vec2 p = UV-.5;
	float d = abs(abs(p.y)*.48 - .11 + (p.x));
	float edge = max(abs(p.x),abs(p.y));
	float black = 1.0 - smoothstep(.079,.094,d);
	vec3 orange = vec3(1.0,.225,.022);
	ALBEDO = mix(orange, vec3(.013,.019,.027), max(black,smoothstep(.444,.466,edge)));
}
