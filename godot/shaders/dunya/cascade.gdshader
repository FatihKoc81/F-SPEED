shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
void vertex(){
	VERTEX.y += sin(TIME*2.2+UV.x*28.0-UV.y*19.0)*0.105;
}
void fragment(){
	float t = TIME*0.34;
	vec2 p = vec2(UV.x*2.6, UV.y-t);
	float a = texture(noise_map, p*vec2(1.0,0.83)).r;
	float b = texture(noise_map, p*vec2(5.0,1.7)+vec2(a*0.21,t*0.23)).g;
	float edge = abs(UV.x-0.5)*2.0;
	if (edge > 0.79+0.30*a || (a+b < 0.48 && edge>0.45)) discard;
	float foam = smoothstep(0.16,0.91,a*0.55+b*0.60+UV.y*0.15);
	ALBEDO = mix(vec3(0.12,0.31,0.36),vec3(0.88,0.96,1.0),foam);
	BACKLIGHT = ALBEDO*0.48;
	ROUGHNESS = mix(0.18,0.76,foam);
}
