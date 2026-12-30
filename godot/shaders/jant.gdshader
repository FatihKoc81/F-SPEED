shader_type spatial;
// 8.10: jant boyası: yanlar ve girintiler koyu, dışa bakan yüz istenirse tornalanmış parlak metal (elmas kesim)
uniform vec4 renk : source_color = vec4(0.03, 0.03, 0.034, 1.0);
uniform vec4 yuz : source_color = vec4(0.80, 0.82, 0.86, 1.0);
uniform float kesim = 0.0;
uniform float dudak = 1.0;   // dış dudakta ince parlak halka
uniform float cap = 0.72;    // dudağın başladığı yarıçap (lastik 1)
varying vec3 ln;
varying float lr;

void vertex() {
	ln = NORMAL;
	lr = length(VERTEX.yz);
}

void fragment() {
	float dis = smoothstep(0.88, 0.97, normalize(ln).x);
	float k = dis * kesim * smoothstep(0.16, 0.24, lr);
	k = max(k, dudak * dis * smoothstep(cap, cap + 0.02, lr) * 0.85);
	ALBEDO = mix(renk.rgb, yuz.rgb, k);
	METALLIC = mix(0.55, 1.0, k);
	ROUGHNESS = mix(0.30, 0.17 + 0.05 * sin(lr * 420.0), k);
	SPECULAR = 0.5;
	CLEARCOAT = 1.0 - k;
	CLEARCOAT_ROUGHNESS = 0.08;
}
