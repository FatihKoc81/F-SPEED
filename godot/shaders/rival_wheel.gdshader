shader_type spatial;
render_mode cull_disabled;
uniform vec4 rim:source_color = vec4(.65,.66,.7,1.);
uniform float radius=.35;
uniform float spokes=7.;
varying vec3 p;
void vertex(){p=VERTEX/radius;}
void fragment(){
	float r = length(p.yz);
	float a = atan(p.y,p.z+.0001);
	float b = abs(cos(.5*spokes*(a+.17*r)));
	float f = min(fwidth(r),.18)+.01;
	float disc = 1.-smoothstep(.75-f,.75+f,r);
	float ring = 1.-smoothstep(.016,.025+f,abs(r-.726));
	float spar = 1.-smoothstep(.13,.24+f,b);
	float metal = max(max(spar,ring),1.-smoothstep(.14,.22,r))*disc;
	vec3 base = mix(vec3(.015,.016,.019),vec3(.041,.05,.062),disc);
	vec3 silver = rim.rgb*.65+vec3(.1,.115,.127)+vec3(.19)*ring;
	ALBEDO=mix(base,silver,metal);
	ROUGHNESS=mix(.84,.22,metal);
	METALLIC=metal*.77;
	EMISSION=silver*metal*.19;
}
