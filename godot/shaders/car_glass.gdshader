shader_type spatial;
// 4.0 (sahip: "arabalar araba gibi değil"): cam kabin tek kara kütle değil; ön cam, yan camlar, arka cam
// ve aralarında gövde renginde A/B/C sütunları. UV.x: sağ alt (0) → tavan (0,5) → sol alt (1); UV.y: z (m).
uniform vec4 paint_color : source_color = vec4(0.8, 0.05, 0.06, 1.0);
uniform float z_front = 1.0;
uniform float z_rear = -1.9;
uniform float b_pillar = 0.0;
uniform float doors = 2.0;

void fragment() {
	float u = UV.x;
	float z = UV.y;
	float len = max(z_front - z_rear, 0.5);
	float f = (z - z_rear) / len;              // 0 arka, 1 ön
	float side = min(u, 1.0 - u);              // 0 alt kenar, 0,5 tavan ortası
	float glass = 0.0;
	// Ön cam: kabinin ön %31'i (4.2: tavana taşmıyor, tavan gövde renginde), yanlardan sütun payı
	glass = max(glass, step(0.69, f) * step(0.13, side) * step(f, 0.99));
	// Arka cam: arka %22, biraz daha dar
	glass = max(glass, step(f, 0.27) * step(0.2, side) * step(0.01, f));
	// Yan camlar: alt şeritte, A sütunu ile C sütunu (yelken) arasında
	float sidewin = step(side, 0.28) * step(0.02, side) * step(0.26, f) * step(f, 0.72);
	// B sütunu (dört kapılıda belirgin, ikide ince ayrım yok)
	float bp = 1.0 - step(abs(f - (0.5 + b_pillar)), doors > 3.0 ? 0.025 : 0.0);
	glass = max(glass, sidewin * bp);
	// Cam kenarında ince siyah çerçeve
	float trim = step(side, 0.3) * step(0.25, f) * step(f, 0.735) * (1.0 - sidewin);
	vec3 glass_col = vec3(0.02, 0.03, 0.045);
	vec3 trim_col = vec3(0.015, 0.015, 0.018);
	vec3 col = mix(paint_color.rgb, glass_col, glass);
	col = mix(col, trim_col, trim * (1.0 - glass));
	ALBEDO = col;
	METALLIC = mix(0.45, 0.9, glass);
	ROUGHNESS = mix(0.2, 0.04, glass);
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.03;
	SPECULAR = 0.6;
}
