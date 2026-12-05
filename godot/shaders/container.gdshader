shader_type spatial;
// 3.0 liman konteyneri: oluklu yan sac, kapı/çerçeve uçları, koyu üst kenar. Renk örnekten (COLOR) gelir.

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float side = 1.0 - abs(ln.y);
	float rib = 0.5 + 0.5 * sin((abs(ln.x) > 0.5 ? lp.z : lp.x) * 21.0);
	float frame = max(step(5.85, abs(lp.x)), step(1.12, abs(lp.y)));
	float shade = mix(1.0, 0.78 + 0.22 * rib, side) * (1.0 - 0.3 * frame);
	ALBEDO = c * shade;
	ROUGHNESS = 0.62 - 0.16 * rib * side;
	METALLIC = 0.3;
}
