shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
void fragment(){
	float x = (UV.x-0.5)/(0.36+UV.y*0.64);
	float veil = texture(noise_map,vec2(UV.x*0.8+TIME*0.008,UV.y*0.035)).r;
	float mask = (1.0-smoothstep(0.03,0.49,abs(x))) * sin(PI*UV.y);
	float dist = length(VERTEX);
	ALBEDO = vec3(1.0,0.88,0.59);
	ALPHA = mask*veil*0.18*smoothstep(2.0,12.0,dist)*(1.0-smoothstep(72.0,118.0,dist));
}
