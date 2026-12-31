shader_type spatial;
uniform float disc_radius=0.24;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 x=p.xz;
	float r=length(x)/max(.05,disc_radius);
	float ang=atan(x.y,x.x);
	float drill=step(length(vec2((fract(ang*3.5)-.5)*1.6,(fract(r*7.0)-.5)*2.2)),0.12)*smoothstep(.5,.65,r)*(1.0-smoothstep(.86,.98,r));
	float brush=.5+.5*sin(r*290.0);
	vec3 col=mix(vec3(.12,.135,.15),vec3(.42,.44,.46),smoothstep(.43,.58,r));
	col*=.85+.15*brush;
	ALBEDO=mix(col,vec3(.016),drill);
	METALLIC=mix(.91,.15,drill);
	ROUGHNESS=mix(.33,.65,drill);
	AO=1.0-.35*drill;
}
