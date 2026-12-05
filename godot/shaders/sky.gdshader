shader_type sky;
// F-SPEED gökyüzü (3.0): gradyan, şehir ışık kirliliği, alttan aydınlanan bulutlar, yıldızlar, ay/güneş diski.
// TIME kullanılmaz: yansıma haritası yalnız bir kez hesaplanır (mobil için ucuz).

uniform vec3 top_color : source_color = vec3(0.012, 0.02, 0.05);
uniform vec3 mid_color : source_color = vec3(0.045, 0.04, 0.1);
uniform vec3 horizon_color : source_color = vec3(0.17, 0.085, 0.19);
uniform vec3 glow_color : source_color = vec3(1.0, 0.42, 0.18);
uniform float glow_energy = 0.42;
uniform vec3 ground_color : source_color = vec3(0.012, 0.014, 0.022);
uniform vec3 sun_dir = vec3(0.35, 0.3, -0.88);
uniform vec3 sun_color : source_color = vec3(0.85, 0.9, 1.0);
uniform float sun_size = 0.03;
uniform float sun_energy = 5.0;
uniform float halo = 0.35;
uniform float stars = 1.0;
uniform float clouds = 0.65;
uniform vec3 cloud_color : source_color = vec3(0.1, 0.07, 0.13);
uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
uniform float energy = 1.0;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	float up = clamp(y, 0.0, 1.0);
	vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, 0.2, up));
	col = mix(col, top_color, smoothstep(0.15, 0.8, up));
	float az = atan(d.x, d.z);
	float band = 0.62 + 0.38 * sin(az * 3.0 + 1.3) * sin(az * 7.0 + 0.4);
	col += glow_color * glow_energy * exp(-up * 9.0) * band;
	vec3 sd = normalize(sun_dir);
	float cs = dot(d, sd);
	if (y > -0.02) {
		vec2 uv = d.xz / (max(y, 0.0) + 0.12) * 0.08;
		float c = texture(cloud_tex, uv).r;
		c = smoothstep(0.42, 0.85, c) * clouds * smoothstep(0.0, 0.1, y);
		vec3 cc = cloud_color + glow_color * glow_energy * 0.3 * exp(-up * 4.0) + sun_color * halo * 0.6 * pow(max(cs, 0.0), 4.0);
		col = mix(col, cc, c * 0.85);
		vec3 p = d * 260.0;
		vec3 cell = floor(p);
		float h = hash13(cell);
		float star = step(0.9965, h) * smoothstep(0.5, 0.0, length(fract(p) - 0.5));
		col += vec3(star) * stars * (1.0 - c) * smoothstep(0.05, 0.3, y) * (0.5 + hash13(cell + 7.0)) * 2.2;
	}
	float ang = acos(clamp(cs, -1.0, 1.0));
	col += sun_color * sun_energy * smoothstep(sun_size, sun_size * 0.8, ang);
	col += sun_color * halo * (pow(max(cs, 0.0), 48.0) * 0.7 + pow(max(cs, 0.0), 6.0) * 0.22);
	col = mix(col, ground_color + glow_color * glow_energy * 0.06, smoothstep(0.0, -0.08, y));
	COLOR = col * energy;
}
