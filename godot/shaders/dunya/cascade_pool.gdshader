shader_type spatial;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 p = UV-0.5;
	float r = length(p);
	if (r>0.49) discard;
	float n = texture(noise_map,UV*3.0+vec2(TIME*0.035,0.0)).r;
	float phase = r*124.0-TIME*6.5+n*4.5;
	float crest = sin(phase);
	float foam = 1.0-smoothstep(0.09,0.36, r+n*0.18+crest*0.016);
	ALBEDO = mix(vec3(0.018,0.14,0.145),vec3(0.78,0.92,0.92),foam);
	ROUGHNESS = 0.12 + foam*0.6;
	NORMAL = normalize(NORMAL + (TANGENT*p.x+BINORMAL*p.y)*(crest*0.4+n-0.45));
}
