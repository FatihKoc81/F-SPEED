shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
uniform bool spectator = false;
// Local +Z follows the pavement. UV stores swing side and the joint anchor.
void vertex() {
	float phase = TIME*1.24+INSTANCE_CUSTOM.x;
	float path = phase-60.*floor(phase/60.);
	float heading = path < 30.0 ? 1.0 : -1.0;
	float gait = phase*4.4;
	float swing = .32*sin(gait)*UV.x;
	float variant = fract(INSTANCE_CUSTOM.x*.367);
	if (spectator) {
		swing = 0.;
		// Some fans lift one or both arms. Hips and feet stay on the stand.
		if (UV.y>1.2 && (variant>.83 || (UV.x>0. && variant>.59))) {
			swing = 2.42+.32*sin(phase*3.);
		}
	}
	float c = cos(swing);
	float s = sin(swing);
	mat2 joint = mat2(vec2(c,-s),vec2(s,c));
	VERTEX.yz = joint * (VERTEX.yz-vec2(UV.y,0.))+vec2(UV.y,0.);
	NORMAL.yz = joint * NORMAL.yz;
	if (!spectator) {
		VERTEX.y += .015*abs(sin(gait));
		VERTEX.xz *= heading;
		NORMAL.xz *= heading;
		VERTEX.z += 15.-abs(path-30.);
	}
	if (COLOR.a < .5) COLOR.rgb = INSTANCE_CUSTOM.yzw;
	else if (COLOR.a < .9) COLOR.rgb *= .58+.60*variant;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .83;
}
