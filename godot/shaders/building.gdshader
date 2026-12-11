shader_type spatial;
// Gökdelen cephesi: dünya koordinatından pencere ızgarası, örnek başına rastgele yanan pencereler.
// INSTANCE_CUSTOM: x = cephe tonu, y = doluluk, z/w = tohum.

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 cust;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cust = INSTANCE_CUSTOM;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_box(vec2 f, vec2 lo, vec2 hi, vec2 aa) {
	vec2 a = smoothstep(lo - aa, lo + aa, f);
	vec2 b = 1.0 - smoothstep(hi - aa, hi + aa, f);
	return a.x * a.y * b.x * b.y;
}

void fragment() {
	vec3 base = mix(vec3(0.045, 0.052, 0.07), vec3(0.12, 0.125, 0.15), cust.x);
	if (abs(wnrm.y) > 0.5) {
		ALBEDO = base * 0.55;
		ROUGHNESS = 0.92;
	} else {
		float u = abs(wnrm.x) > 0.5 ? wpos.z : wpos.x;
		// 3.9: daha ince pencere ızgarası (2 cam / hücre), az ve sönük yanan, beyaza yakın ışık (çocuksu renkli kareler yerine)
		vec2 cell = vec2(u / 1.9, wpos.y / 3.6);
		vec2 f = fract(cell);
		vec2 id = floor(cell);
		vec2 aa = fwidth(cell) * 1.5;
		float win = soft_box(f, vec2(0.1, 0.22), vec2(0.9, 0.82), aa);
		vec2 room = floor(vec2(id.x / 3.0, id.y));
		float lit = step(0.8 - cust.y * 0.2, hash(room + cust.zw * 91.0));
		float above_ground = step(1.0, id.y);
		vec3 warm = vec3(1.0, 0.84, 0.64);
		vec3 cool = vec3(0.78, 0.88, 1.0);
		vec3 wc = mix(warm, cool, step(0.75, hash(room * 1.37 + cust.zw)));
		float far = clamp(length(fwidth(cell)) * 2.0, 0.0, 1.0);
		float glow = mix(win, 0.2, far) * lit * above_ground;
		ALBEDO = mix(base, vec3(0.02, 0.025, 0.035), win * (1.0 - far));
		ROUGHNESS = mix(0.86, 0.1, win * (1.0 - far));
		METALLIC = win * 0.45 * (1.0 - far);
		EMISSION = wc * glow * (0.35 + hash(room + 3.1) * 0.55) * 0.75;
		// Kat aralarında koyu döşeme bandı
		ALBEDO *= mix(1.0, 0.6, step(0.88, f.y));
		// Zemin katta dükkan vitrini ışığı
		float shop = (1.0 - step(1.0, id.y)) * step(0.35, f.y) * step(f.y, 0.85);
		EMISSION += vec3(1.0, 0.55, 0.25) * shop * step(0.55, hash(vec2(floor(u / 9.0), cust.z))) * 1.2;
	}
}
