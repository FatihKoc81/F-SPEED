shader_type spatial;
varying vec2 cell;
void vertex(){
	cell=vec2(VERTEX.x+VERTEX.z*.13,VERTEX.y+.17*VERTEX.z)*24.;
}
void fragment(){
	vec2 h=vec2(1.,1.73205);
	vec2 p=mod(cell,h)-.5*h;
	vec2 q=mod(cell+.5*h,h)-.5*h;
	vec2 pt=abs(dot(p,p)<dot(q,q) ? p:q);
	float d=max(dot(pt,vec2(.5,.866025)),pt.x);
	float a=smoothstep(.32,.47,d);
	float fade=1.-smoothstep(.46,1.12,fwidth(cell.x));
	ALBEDO=vec3(.012,.015,.019)*(.21+1.67*mix(.3,a,fade));
	METALLIC=.33;
	ROUGHNESS=.42;
}
