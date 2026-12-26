shader_type spatial;
// Islak gece asfaltı: prosedürel doku, su birikintileri, keskin şerit çizgileri (her çözünürlükte net).

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool coastal = false;
uniform float sunlit = 0.0;
uniform float lanes = 4.0;
uniform float dash_length = 12.0;
uniform float rain_wet = 0.0; // yağmurda tüm yol ıslak ve aynalı
// 3.7: sokak lambası ışık havuzları (ışık maliyeti yok): lambalar her lamp_spacing metrede, sırayla sağ/sol
uniform float lamp_spacing = 42.0;
uniform float lamp_x = 0.4;      // lambanın yol merkezinden uzaklığı (UV.x birimi)
uniform float road_width = 16.0;
uniform float pool_strength = 1.0;
uniform vec3 pool_color = vec3(1.0, 0.84, 0.66);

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
	// 3.7: gerçek asfalt yansıtması (~%8-16): taş agregası, onarım yamaları, şeritlerde lastik izi
	vec3 asphalt = mix(vec3(0.058, 0.060, 0.066), vec3(0.150, 0.152, 0.160), fine * 0.6 + coarse * 0.22 + grain * 0.18);
	float stones = smoothstep(0.78, 0.92, texture(noise_tex, wxz * 6.3 + vec2(3.1, 9.7)).r);
	asphalt += vec3(0.06) * stones;
	float patch_n = texture(noise_tex, floor(wxz / vec2(4.0, 7.0)) * 0.137 + vec2(0.31, 0.77)).r;
	float repair = step(0.83, patch_n);
	asphalt = mix(asphalt, asphalt * 0.62 + vec3(0.012), repair);
	float lane_w = 1.0 / lanes;
	float lx = fract(UV.x / lane_w) * lane_w;
	float tracks = 1.0 - smoothstep(0.0, 0.022, abs(lx - lane_w * 0.28)) * 1.0;
	tracks = max(tracks, 1.0 - smoothstep(0.0, 0.022, abs(lx - lane_w * 0.72)));
	asphalt *= 1.0 - 0.28 * tracks * (0.6 + 0.4 * coarse);

	float edge = line_mask(UV.x, 0.03, 0.005) + line_mask(UV.x, 0.97, 0.005);
	float dash = step(fract(UV.y / dash_length), 0.42);
	float lane_lines = 0.0;
	for (float i = 1.0; i < lanes; i += 1.0) {
		if (!coastal || abs(i / lanes - 0.5) > 0.005) lane_lines += line_mask(UV.x, i / lanes, 0.0035);
	}
	float paint = clamp(edge + lane_lines * dash, 0.0, 1.0) * mix(0.75, 1.0, grain);

	float wet = smoothstep(0.4, 0.62, texture(noise_tex, wxz * 0.018 + vec2(13.0, 7.0)).r) * 0.85;
	wet *= 1.0 - sunlit * 0.94;
	wet = max(wet, rain_wet * (0.72 + 0.28 * coarse));
	float damp = 0.35 + 0.65 * wet;

	ALBEDO = mix(asphalt * (1.0 - wet * 0.45), vec3(0.88, 0.88, 0.84), paint);
	float shoulder = smoothstep(0.432,0.49,abs(UV.x-0.5));
	ALBEDO *= (1.0 - 0.22 * shoulder * (1.0 - paint)) * (1.0 + sunlit * 0.18);
	if (coastal) {
		float center = max(line_mask(UV.x,.492,.0045),line_mask(UV.x,.508,.0045));
		ALBEDO = mix(ALBEDO,vec3(.94,.55,.072),center * (.68 + .32*grain));
		paint = max(paint,center);
	}
	float pool = 0.0;
	float kf = floor(UV.y / lamp_spacing);
	for (float j = 0.0; j < 2.0; j += 1.0) {
		float k = kf + j;
		float side = mod(k, 2.0) < 0.5 ? 1.0 : -1.0;
		float dy = UV.y - k * lamp_spacing;
		float dx = (UV.x - (0.5 + side * lamp_x)) * road_width;
		pool += exp(-(dy * dy * 0.6 + dx * dx * 0.5) / 80.0);
	}
	EMISSION = pool_color * (0.08 + 1.5 * pool) * pool_strength * (0.05 + min(ALBEDO.r, 0.25) * 1.1) * (1.0 - 0.35 * wet);
	ROUGHNESS = mix(mix(0.86, 0.06, wet), 0.5, paint);
	SPECULAR = mix(0.22, 0.62, wet);
	METALLIC = 0.0;
	NORMAL_MAP = texture(noise_normal, wxz * 0.45).rgb;
	NORMAL_MAP_DEPTH = mix(0.9, 0.08, wet);
}
