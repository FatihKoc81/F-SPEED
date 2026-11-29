shader_type spatial;
// Islak gece asfaltı: prosedürel doku, su birikintileri, keskin şerit çizgileri (her çözünürlükte net).

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float lanes = 4.0;
uniform float dash_length = 12.0;
uniform float rain_wet = 0.0; // yağmurda tüm yol ıslak ve aynalı

varying vec2 wxz;

void vertex() {
	wxz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float line_mask(float x, float c, float w) {
	float d = abs(x - c);
	float aa = max(fwidth(x) * 1.2, 0.0005);
	return 1.0 - smoothstep(w - aa, w + aa, d);
}

void fragment() {
	float coarse = texture(noise_tex, wxz * 0.035).r;
	float fine = texture(noise_tex, wxz * 0.55).r;
	float grain = texture(noise_tex, wxz * 2.7).r;
	vec3 asphalt = mix(vec3(0.030, 0.032, 0.038), vec3(0.085, 0.088, 0.096), fine * 0.65 + coarse * 0.2 + grain * 0.15);

	float edge = line_mask(UV.x, 0.03, 0.005) + line_mask(UV.x, 0.97, 0.005);
	float dash = step(fract(UV.y / dash_length), 0.42);
	float lane_lines = 0.0;
	for (float i = 1.0; i < lanes; i += 1.0) {
		lane_lines += line_mask(UV.x, i / lanes, 0.0035);
	}
	float paint = clamp(edge + lane_lines * dash, 0.0, 1.0) * mix(0.75, 1.0, grain);

	float wet = smoothstep(0.52, 0.72, texture(noise_tex, wxz * 0.018 + vec2(13.0, 7.0)).r);
	wet = max(wet, rain_wet * (0.72 + 0.28 * coarse));
	float damp = 0.35 + 0.65 * wet;

	ALBEDO = mix(asphalt * (1.0 - wet * 0.45), vec3(0.88, 0.88, 0.84), paint);
	ROUGHNESS = mix(mix(0.72, 0.06, wet), 0.45, paint);
	SPECULAR = mix(0.5, 0.65, damp);
	METALLIC = 0.0;
	NORMAL_MAP = texture(noise_normal, wxz * 0.45).rgb;
	NORMAL_MAP_DEPTH = mix(0.9, 0.08, wet);
}
