shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Kart ağaç: COLOR.r iç kararma, .g ton, .b yükseklik; INSTANCE_CUSTOM.r örnek tonu
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 ton = vec3(1.0);
uniform float isik_gecir = 0.45;
uniform float ruzgar = 0.05;
uniform float boy = 1024.0;
uniform bool tek = false; // birleşik uzak ağ: örnek tonu COLOR.g içinde
varying float t2;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.7 + w.x * 0.4 + w.z * 0.3) * ruzgar * COLOR.b;
	t2 = tek ? COLOR.g : INSTANCE_CUSTOM.r;
}
void fragment() {
	vec4 c = texture(doku, UV);
	vec2 dx = dFdx(UV) * boy; vec2 dy = dFdy(UV) * boy;
	float mip = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy)) + 1e-6));
	if (c.a * (1.0 + mip * 0.28) < 0.42) discard; // uzakta ağaç seyrelmesin
	vec3 a = c.rgb * ton * mix(0.80, 1.22, COLOR.g * 0.5 + t2 * 0.5);
	a = mix(a, a * vec3(1.30, 1.08, 0.60), t2 * t2 * 0.45);
	ALBEDO = a * COLOR.r;
	BACKLIGHT = a * isik_gecir * COLOR.r;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = NORMAL; // küresel normal iki yüzde aynı
}
