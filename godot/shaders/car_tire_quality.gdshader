shader_type spatial;
uniform float radius=0.35;
uniform bool lettering=true;
uniform sampler2D sidewall : filter_linear_mipmap, repeat_disable;
varying vec3 pos;
varying vec3 nrm;
void vertex() { pos=VERTEX; nrm=NORMAL; }
void fragment() {
	float radial=length(pos.yz)/max(radius,0.1);
	float a=atan(pos.z,pos.y);
	float side=abs(normalize(nrm).x);
	float tread=(1.0-smoothstep(0.45,0.78,side))*smoothstep(0.82,0.99,radial);
	float grip=0.5+0.5*cos(a*70.0+pos.x*52.0);
	float ring=0.07*exp(-90.0*abs(radial-0.93))+0.045*exp(-100.0*abs(radial-0.79));
	vec3 col=vec3(.025,.027,.031)*(0.82+0.28*tread*grip)+ring*vec3(.045);
	if(lettering) {
		vec2 uv=vec2(pos.z,-pos.y)/(radius*2.0)+vec2(.5);
		if(pos.x<0.0) uv.x=1.0-uv.x;
		float ink=texture(sidewall,uv).r*smoothstep(0.62,0.9,side);
		col=mix(col,vec3(.35,.36,.35),ink*.76);
	}
	ALBEDO=col;
	ROUGHNESS=mix(.77,.91,tread);
	SPECULAR=0.35;
	METALLIC=0.0;
}
