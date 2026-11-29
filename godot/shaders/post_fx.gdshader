shader_type canvas_item;
// Ekran efektleri (2. aşama): hıza göre kenarlarda radyal bulanıklık, nitroda renk kayması ve hız çizgileri, vinyet,
// çarpışmada kısa beyaz parlama. Kalite ayarına göre örnek sayısı değişir (DÜŞÜK'te kapalı).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur = 0.0;
uniform float aberr = 0.0;
uniform float lines = 0.0;
uniform float vignette = 0.38;
uniform float flash = 0.0;
uniform float time_s = 0.0;
uniform int samples = 6;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5, 0.54);
	float r = length(d * vec2(1.78, 1.0));
	float k = blur * smoothstep(0.18, 0.8, r) * 0.07;
	vec3 col = vec3(0.0);
	float wsum = 0.0;
	for (int i = 0; i < samples; i++) {
		float t = float(i) / float(max(samples - 1, 1));
		float w = 1.0 - t * 0.5;
		col += texture(screen_tex, uv - d * k * t).rgb * w;
		wsum += w;
	}
	col /= wsum;
	if (aberr > 0.001) {
		float a = aberr * 0.012 * r;
		col.r = texture(screen_tex, uv - d * a).r * 0.7 + col.r * 0.3;
		col.b = texture(screen_tex, uv + d * a).b * 0.7 + col.b * 0.3;
	}
	if (lines > 0.001) {
		float ang = atan(d.y, d.x);
		float seg = floor(ang * 70.0);
		float h = hash(seg * 1.37 + floor(time_s * 22.0));
		float along = fract(r * 3.0 - time_s * 6.0 + h * 5.0);
		float streak = step(0.9, h) * smoothstep(0.3, 0.95, r) * smoothstep(0.0, 0.4, along) * (1.0 - along);
		col += vec3(0.7, 0.85, 1.0) * streak * lines * 0.55;
	}
	col *= 1.0 - vignette * smoothstep(0.42, 1.08, r);
	col = mix(col, vec3(1.0, 0.95, 0.9), flash * 0.35);
	COLOR = vec4(col, 1.0);
}
