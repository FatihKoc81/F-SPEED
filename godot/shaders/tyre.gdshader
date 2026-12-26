shader_type spatial;
varying vec3 tire_p;
uniform bool trail = false;
void vertex() {
	tire_p = VERTEX;
}
void fragment() {
	float arc = atan(tire_p.y, tire_p.z) * (trail ? 6.35 : 11.46);
	float width = abs(tire_p.x);
	float u = arc + width * (trail ? 3.9 : 4.3);
	float w = max(fwidth(u), .02);
	float groove = 1.-smoothstep(.055,.055+w,abs(fract(u)-.5));
	float seal = 1.-smoothstep(.001,.007,abs(width-.052));
	float onroad = 1.-smoothstep(trail?.114:.094,trail?.142:.119,width);
	float line = smoothstep(.155,.28,fract(width*25.));
	float rubber = mix(.018,.033,clamp(tire_p.y+.4,0.,1.));
	rubber *= 1.-onroad*max(groove*.73,trail ? line*.42 : seal*.72);
	ALBEDO = vec3(.84,.87,.94)*rubber;
	ROUGHNESS = .67+groove*.2;
	SPECULAR = .22;
}
