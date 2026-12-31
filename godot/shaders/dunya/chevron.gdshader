shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 p = UV - 0.5;
	float x = p.x + abs(p.y)*0.78;
	float stripe = (1.0-smoothstep(0.12,0.15,abs(x-0.145))) * (1.0-smoothstep(0.38,0.4,abs(p.y)));
	float edge = smoothstep(0.44,0.46,max(abs(p.x),abs(p.y)));
	ALBEDO = mix(vec3(0.014,0.019,0.018),vec3(0.46),edge);
	EMISSION = vec3(1.0,0.098,0.008)*stripe*1.7;
	ROUGHNESS = 0.36;
}
