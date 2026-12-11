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
// 3.3: kaplama (0 yok, 1 çift şerit, 2 yan şerit, 3 iki renk, 4 alev, 5 karbon kaput), gövde kutusu (yarım genişlik, alt y, üst y, yarım boy)
uniform int livery = 0;
uniform vec4 livery_color : source_color = vec4(1.0);
uniform vec4 body_box = vec4(1.0, 0.1, 1.2, 2.2);
varying vec3 lnrm;

varying vec3 lpos;
varying float dmg;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	lpos = VERTEX;
	lnrm = NORMAL;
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
	float liv_rough = 0.0;
	if (livery > 0) {
		float rx = abs(lpos.x) / body_box.x;
		float ry = (lpos.y - body_box.y) / max(body_box.z - body_box.y, 0.01);
		float rz = lpos.z / body_box.w;
		float m = 0.0;
		vec3 lc = livery_color.rgb;
		if (livery == 1) {
			m = step(0.09, rx) * step(rx, 0.27) * step(-0.25, lnrm.y);
		} else if (livery == 2) {
			m = step(0.62, rx) * (step(0.4, ry) * step(ry, 0.5) + step(0.54, ry) * step(ry, 0.57));
		} else if (livery == 3) {
			m = step(ry, 0.42);
		} else if (livery == 4) {
			float h = 0.18 + 0.55 * clamp((rz + 0.25) / 1.25, 0.0, 1.0) + 0.07 * sin(rz * 36.0) + 0.04 * sin(rz * 77.0 + 1.3);
			m = step(0.55, rx) * step(-0.25, rz) * step(ry, h);
			lc = mix(lc, vec3(1.0, 0.82, 0.18), clamp((h - ry) * 5.0, 0.0, 1.0));
		} else if (livery == 5) {
			m = step(0.36, rz) * step(0.35, lnrm.y);
			float weave = step(0.5, fract((lpos.x + lpos.z) * 18.0)) * 0.5 + step(0.5, fract((lpos.x - lpos.z) * 18.0)) * 0.5;
			lc = mix(vec3(0.03, 0.033, 0.04), vec3(0.09, 0.095, 0.11), weave);
			liv_rough = 0.12 * m;
		}
		col = mix(col, lc, m);
	}
	// 3.8: ince pullar (eskisi kumlu/oyuncak gibi görünüyordu) ve gövde altına doğru ortam gölgesi
	float f = hash13(floor(lpos * 900.0));
	float sparkle = step(0.97, f) * flake * 0.5;
	float ry_ao = clamp((lpos.y - body_box.y) / max(body_box.z - body_box.y, 0.01), 0.0, 1.0);
	col *= mix(0.42, 1.0, smoothstep(0.02, 0.42, ry_ao));
	float scratch = smoothstep(0.2, 0.9, dmg);
	float streak = step(0.55, hash13(floor(lpos * vec3(35.0, 140.0, 7.0))));
	col = mix(col, vec3(0.34, 0.35, 0.37), scratch * streak * 0.85);
	col = mix(col, col * 0.35, scratch * (1.0 - streak) * 0.4);
	col *= 1.0 - dirt * 0.35;
	col *= 1.0 - wet * 0.1;
	ALBEDO = col;
	METALLIC = mix(metallic, 0.95, sparkle) * (1.0 - scratch * 0.4);
	ROUGHNESS = clamp(liv_rough + mix(roughness, roughness * 0.55, wet) + scratch * streak * 0.45 + dirt * 0.3 + sparkle * 0.08, 0.03, 1.0);
	SPECULAR = 0.6;
	CLEARCOAT = 1.0 - scratch * 0.85;
	CLEARCOAT_ROUGHNESS = mix(0.05, 0.01, wet) + scratch * 0.35;
}
