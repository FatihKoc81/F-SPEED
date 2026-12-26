shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
void fragment(){
	vec2 v = abs(UV-.5)*2.;
	vec2 a = v*v;
	float d=dot(a*a,a*a);
	ALBEDO=vec3(.0009,.0011,.0023);
	ALPHA=.81*(1.-smoothstep(.008,.86,d))*(1.-.22*smoothstep(.0,.12,d));
}
