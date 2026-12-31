shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 tint=vec3(.58,.77,1.);
uniform bool turntable=false;
uniform bool mirror=false;
uniform bool premium=false;
varying vec3 lp;
void vertex(){lp=VERTEX;}
float strip(float v,float s){
	float w=max(.00001,fwidth(v)*.60);
	return 1.-smoothstep(s-w,s+w,abs(v));
}
void fragment(){
	vec3 p=lp;
	float a=atan(p.x,-p.z+.0001);
	float r=length(p.xz);
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	vec3 color;
	float opacity=1.;
	if(turntable){
		float focus=exp(-.032*dot(p.xz,p.xz));
		float seam=strip(r-3.95,.018)+strip(r-4.28,.014);
		float hair=strip(r-3.90,.008)+.6*strip(r-4.225,.006);
		float highlight=smoothstep(2.75,3.93,r)*.025;
		float spot=exp(-.23*abs(p.x+.24*p.z-1.5))*.07+exp(-.32*abs(p.x-.36*p.z+4.))*.13;
		float bar=strip(r-4.08,.017)*(.33+.67*step(.84,cos(a*6.)));
		color=vec3(.085,.115,.156)+vec3(.18,.19,.205)*focus+vec3(.67,.77,.95)*(spot+highlight);
		color+=tint*exp(-.46*abs(p.z+5.))*.18;
		color*=1.-.41*seam;
		color+=hair*.12+tint*bar*.50;
		color+=tint*.034*exp(-7.*abs(r-4.08));
		if(mirror) opacity=.891+.109*smoothstep(1.6,4.7,r);
	} else {
		float h=p.y+5.0;
		float fall=exp(-h*.58);
		float beam=exp(-h*3.);
		float lamp=exp(-2.1*abs(sin(2.*a+.46)));
		float flutes=fract(a*62.);
		float mask=(1.-smoothstep(.36,.52,abs(sin(2.*a+.46))));
		float rib=.5+.5*cos(flutes*6.283);
		float white=strip(h-.22,.023);
		float upper=strip(h-4.6,.028);
		float vertical=strip(fract(a*2.9+.14)-.5,.003)*smoothstep(.32,.38,h);
		color=vec3(.042,.064,.108)+tint*(.23*fall+.12*lamp+.02*beam);
		color+=tint*(.026*rib-.028)*(1.-mask);
		color+=tint*(.18*exp(-abs(h-.22)*5.)+.043*exp(-abs(h-4.6)*1.6));
		color+=tint*(.7*white+.66*upper+.94*vertical);
	}
		if(premium){
		if(turntable){
			float ring=strip(r-3.18,.016)+strip(r-3.23,.007);
			color=mix(color,color*vec3(.65,.70,.79),.44);
			color+=vec3(.60,.68,.75)*ring*.32;
		}else{
			float h=p.y+5.0;
			float pane=strip(fract(a*3.2+.2)-.5,.016)*smoothstep(.18,.5,h)*(1.0-smoothstep(6.3,6.8,h));
			color=mix(color,vec3(.042,.049,.063),.30);
			color+=vec3(.64,.72,.80)*pane*.58;
		}
	}
	color=max(color+vec3((grain-.5)*.013),vec3(.0));
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
	ALPHA=opacity;
}
