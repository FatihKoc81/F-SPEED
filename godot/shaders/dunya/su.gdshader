shader_type spatial;
render_mode diffuse_lambert;
// Deniz: iki yönde kayan dalga normali, kıyıda açık turkuaz, açıkta koyu; COLOR.r derinlik
uniform sampler2D gur : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 derin = vec3(0.008, 0.050, 0.085);
uniform vec3 sig = vec3(0.045, 0.20, 0.20);
varying vec3 dn;
varying float uz;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; uz = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
float yuk(vec2 p) {
	return texture(gur, p / 34.0 + vec2(TIME * 0.018, TIME * 0.010)).g * 0.6 + texture(gur, p.yx / 13.0 + vec2(-TIME * 0.030, TIME * 0.022)).g * 0.4 + texture(gur, p / 160.0 + TIME * 0.004).r * 0.8;
}
void fragment() {
	float e = 0.45;
	float h = yuk(dn.xz);
	float s = mix(1.5, 0.35, smoothstep(40.0, 900.0, uz));
	vec3 n = normalize(vec3((h - yuk(dn.xz + vec2(e, 0.0))) * s, e, (h - yuk(dn.xz + vec2(0.0, e))) * s));
	float kopuk = smoothstep(0.30, 0.02, COLOR.r + (h - 0.9) * 0.35) * smoothstep(0.86, 1.02, h);
	ALBEDO = mix(mix(sig, derin, smoothstep(0.0, 0.8, COLOR.r)), vec3(0.75), clamp(kopuk, 0.0, 1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(0.07, 0.24, smoothstep(60.0, 1200.0, uz));
	SPECULAR = 0.5;
}
