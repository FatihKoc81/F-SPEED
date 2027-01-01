shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform bool ridge = false;
uniform bool piste = false;
uniform bool cheap = false;
uniform bool mobile_fast = false;
uniform float islak = 0.0;
varying vec3 point;
varying float incline;
void vertex(){
	point = VERTEX;
	incline = abs(NORMAL.y);
}
void fragment(){
	vec2 u = point.xz + point.y * vec2(.18,.56);
	vec3 snow = vec3(.68,.79,.91);
	vec3 noise = texture(grain, u * .059).rgb;
	float fine = cheap ? noise.g : texture(grain, u * .57).r;
	float broad = texture(grain,u*.014).g;
	float ripple = mobile_fast ? (noise.b*2.0-1.0) : sin(u.x*4.8 + sin(u.y*.85 + noise.r*2.4)*1.2);
	float drift = .65 + .31*noise.r + .18*fine + .10*broad;
	// Packed ridges and blue ambient shadows along the sculpted snowbanks.
	float crust = smoothstep(.28,.72,noise.b + .10*ripple);
	snow = mix(vec3(.51,.64,.81),snow, .40+.60*crust);
	if (ridge) {
		vec2 faces = (point.xz + vec2(.43,.74)*point.y)*.032;
		vec3 rock = texture(stone,faces).rgb * vec3(.51,.62,.8);
		float cover = smoothstep(.54,.84,incline + (noise.b-.55)*.48 + min(point.y/1100.,.12));
		snow = mix(rock, snow, cover);
	} else if (piste) {
		float edge = abs(UV.x);
		// World-space meander keeps the tyre channels continuous over the lap seam.
		float path = abs(edge - 3.3 + .11*(noise.g-.5) + .18*sin(dot(u,vec2(.039,.047))));
		float wheel = 1.0 - smoothstep(.11,.44,abs(path-.89));
		float shoulder = 1.0 - smoothstep(.08,.20,abs(abs(path-.89)-.38));
		float swept = 1.0-smoothstep(6.2,8.,edge);
		float packed = swept*(.14+.43*wheel+.065*sin(11.*path + .6*noise.r));
		snow = mix(snow,vec3(.22,.34,.53),clamp(packed + islak*.18,0.,1.));
		drift *= .90 + .13 * smoothstep(0.0,1.,noise.b)+.09*shoulder;
		// Broad, blue shadows beside the snow banks also work without shadow maps.
		float shade = smoothstep(3.0,8.75,edge+.78*(noise.g-.5))*(.12+.18*broad);
		snow *= vec3(1.)-shade*vec3(1.0,.81,.54);
	} else {
		float occlusion = (1.-smoothstep(.38,.98,incline))*(.23+.14*noise.r);
		snow *= vec3(1.)-occlusion*vec3(.91,.76,.48);
	}
	ALBEDO = snow * drift;
	ROUGHNESS = .88 - islak * .29;
	if (!cheap) {
		NORMAL = normalize(NORMAL + vec3(noise.rg-.5, fine-.5)*.17);
	}
}
