shader_type spatial;
// 3.0 deniz: koyu derin su, iki yönde kayan dalga normal haritası. Gökyüzü (gün batımı / ay) ve güneş parıltısı
// PBR yansımasıyla gelir; uzakta dalga ayrıntısı yumuşar.

uniform vec3 deep : source_color = vec3(0.012, 0.03, 0.05);
uniform sampler2D wave_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float scale = 0.018;
uniform float speed = 0.012;
uniform float strength = 0.55;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * scale;
	vec3 n1 = texture(wave_nrm, uv + vec2(TIME * speed, TIME * speed * 0.7)).rgb;
	vec3 n2 = texture(wave_nrm, uv * 2.3 + vec2(-TIME * speed * 1.3, TIME * speed * 0.4)).rgb;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float far = clamp(dist / 900.0, 0.0, 1.0);
	NORMAL_MAP = normalize(n1 + n2 - 1.0) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = strength * (1.0 - far * 0.6);
	ALBEDO = deep;
	ROUGHNESS = mix(0.03, 0.14, far);
	METALLIC = 0.0;
	SPECULAR = 0.7;
}
