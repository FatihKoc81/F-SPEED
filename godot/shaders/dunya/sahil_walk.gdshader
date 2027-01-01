shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
uniform bool spectator = false;
// Local +Z follows the pavement. UV stores swing side and the joint anchor.
void vertex() {
	float phase = TIME*1.24+INSTANCE_CUSTOM.x;
	float path = phase-60.*floor(phase/60.);
	float heading = path < 30.0 ? 1.0 : -1.0;
	float stride = sin(phase*5.15)*UV.x;
	if (spectator) stride = .11*sin(phase*1.7)*UV.x;
	float d = max(0.0,UV.y-VERTEX.y);
	VERTEX.z += .37*stride*d;
	VERTEX.y += .066*d*stride*stride + .022*abs(sin(phase*5.15));
	if (!spectator) {
		VERTEX.xz *= heading;
		VERTEX.z += 15.-abs(path-30.);
	}
	if (COLOR.a < .5) COLOR.rgb = INSTANCE_CUSTOM.yzw;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .83;
}
