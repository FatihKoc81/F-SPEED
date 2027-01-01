shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// All sparks in a shell share one draw. INSTANCE_CUSTOM contains initial velocity and phase.
varying float intensity;
void vertex() {
	float f = fract(TIME*.32 + INSTANCE_CUSTOM.w);
	float t = f*2.75;
	vec3 offset = INSTANCE_CUSTOM.xyz * (1.0-exp(-1.5*t));
	offset.y -= 3.35*t*t;
	intensity = (1.0-smoothstep(.30,.95,f)) * smoothstep(.0,.045,f);
	vec3 center = (MODELVIEW_MATRIX*vec4(offset,1.0)).xyz;
	VERTEX = center + VERTEX * (.58+.6*intensity);
	POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	float radius = length(UV-.5);
	ALBEDO = COLOR.rgb * 4.5;
	ALPHA = intensity * (1.0-smoothstep(.05,.5,radius));
}
