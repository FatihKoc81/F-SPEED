shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform bool ridge = false;
uniform bool piste = false;
uniform bool cheap = false;
uniform float islak = 0.0;
varying vec3 point;
varying float incline;
void vertex(){
	point = VERTEX;
	incline = abs(NORMAL.y);
}
void fragment(){
	vec2 u = point.xz + point.y * vec2(.18,.56);
	vec3 snow = vec3(.73,.83,.96);
	vec3 noise = texture(grain, u * .059).rgb;
	float fine = cheap ? noise.g : texture(grain, u * .57).r;
	float drift = .77 + .28*noise.r + .12*fine;
	if (ridge) {
		vec2 faces = (point.xz + vec2(.43,.74)*point.y)*.032;
		vec3 rock = texture(stone,faces).rgb * vec3(.51,.62,.8);
		float cover = smoothstep(.54,.84,incline + (noise.b-.55)*.48 + min(point.y/1100.,.12));
		snow = mix(rock, snow, cover);
	} else if (piste) {
		float edge = abs(UV.x);
		float path = abs(edge - 3.3 + .11*(noise.g-.5) + .18*sin(UV.y*.047));
		float wheel = 1.0 - smoothstep(.12,.36,abs(path-.89));
		float swept = 1.0-smoothstep(6.2,8.,edge);
		float packed = swept*(.13+.27*wheel+.08*sin(11.*path + .6*noise.r));
		snow = mix(snow,vec3(.22,.34,.53),clamp(packed + islak*.18,0.,1.));
		drift *= .88 + .12 * smoothstep(0.0,1.,noise.b);
	}
	ALBEDO = snow * drift;
	ROUGHNESS = .88 - islak * .29;
	if (!cheap) {
		NORMAL = normalize(NORMAL + vec3(noise.rg-.5, fine-.5)*.105);
	}
}
