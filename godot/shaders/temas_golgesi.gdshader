shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,shadows_disabled;
uniform vec2 axle_a;
uniform vec2 axle_b;
uniform vec2 axle_c;
uniform float radius;
varying vec2 ground;
void vertex(){
 ground=VERTEX.xz;
}
float footprint(vec2 pos,vec2 axle){
 vec2 d=(pos-axle)/radius;
 float wide=dot(d*d,vec2(2.1,1.65));
 float core=dot(d*d,vec2(5.1,11.0));
 return .58*(1.-smoothstep(.0,1.8,wide))+.41*(1.-smoothstep(.0,1.,core));
}
void fragment(){
 vec2 uv=abs(UV-.5)*2.;
 vec2 a=uv*uv;
 float dist=dot(a*a,a*a);
 float under=.78*(1.-smoothstep(.002,.80,dist))*(1.-.28*smoothstep(.0,.102,dist));
 vec2 pos=vec2(abs(ground.x),ground.y);
 float wheels=max(footprint(pos,axle_a),footprint(pos,axle_b));
 if(axle_c.x>0.) wheels=max(wheels,footprint(pos,axle_c));
 ALBEDO=vec3(.0006,.0009,.0014);
 ALPHA=1.-(1.-under)*(1.-wheels);
}
