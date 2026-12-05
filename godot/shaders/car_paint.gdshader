shader_type spatial;
// F-SPEED araç boyası (3.0): vernikli metalik boya + metal pullar, yağmurda ıslak parlaklık,
// görsel hasar: çarpma noktalarında içe göçük, çizik ve astar görünen boya kalkması.

uniform vec4 base_color : source_color = vec4(0.8, 0.1, 0.1, 1.0);
uniform float metallic = 0.45;
uniform float roughness = 0.2;
uniform float flake = 0.6;
uniform float wet = 0.0;
uniform float dirt = 0.0;
uniform vec4 dents[8];
uniform float dent_radius = 0.6;
uniform float dent_depth = 0.075;

varying vec3 lpos;
varying float dmg;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	lpos = VERTEX;
	float d = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 dn = dents[i];
		if (dn.w > 0.0) {
			float r = length(VERTEX - dn.xyz) / dent_radius;
			d += dn.w * max(0.0, 1.0 - r * r);
		}
	}
	d = min(d, 1.3);
	dmg = d;
	VERTEX -= NORMAL * d * dent_depth * (0.7 + 0.6 * hash13(floor(VERTEX * 7.0)));
}

void fragment() {
	vec3 col = base_color.rgb;
	float f = hash13(floor(lpos * 260.0));
	float sparkle = step(0.9, f) * flake;
	float scratch = smoothstep(0.2, 0.9, dmg);
	float streak = step(0.55, hash13(floor(lpos * vec3(35.0, 140.0, 7.0))));
	col = mix(col, vec3(0.34, 0.35, 0.37), scratch * streak * 0.85);
	col = mix(col, col * 0.35, scratch * (1.0 - streak) * 0.4);
	col *= 1.0 - dirt * 0.35;
	col *= 1.0 - wet * 0.1;
	ALBEDO = col;
	METALLIC = mix(metallic, 0.95, sparkle) * (1.0 - scratch * 0.4);
	ROUGHNESS = clamp(mix(roughness, roughness * 0.55, wet) + scratch * streak * 0.45 + dirt * 0.3 + sparkle * 0.08, 0.03, 1.0);
	SPECULAR = 0.6;
	CLEARCOAT = 1.0 - scratch * 0.85;
	CLEARCOAT_ROUGHNESS = mix(0.05, 0.01, wet) + scratch * 0.35;
}
