shader_type spatial;
// Taranmış kaya (CC0), sıcak kum tonuna çekilir
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D doku_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 ton = vec3(1.15, 1.0, 0.82);
void fragment() {
	vec3 a = texture(doku, UV).rgb;
	ALBEDO = mix(a, vec3(dot(a, vec3(0.333))), 0.25) * ton;
	NORMAL_MAP = texture(doku_n, UV).rgb;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
