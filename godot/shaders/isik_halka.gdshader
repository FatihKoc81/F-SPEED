shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 8.9: far ve stop parıltısı: kameraya dönük yumuşak hale ve ince yatay huzme; ışığın önünden bakınca görünür, yandan söner
uniform vec3 renk : source_color = vec3(0.75, 0.88, 1.0);
uniform float guc = 1.0;
uniform float boy = 0.42;
uniform float yon = 1.0;
varying float gor;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 d = CAMERA_POSITION_WORLD - c;
	float uz = length(d);
	d /= max(uz, 0.001);
	gor = smoothstep(0.10, 0.80, dot(normalize(MODEL_MATRIX[2].xyz) * yon, d));
	float s = boy * clamp(0.75 + uz * 0.045, 0.75, 3.2);
	vec4 v = VIEW_MATRIX * vec4(c + d * min(0.22, uz * 0.3), 1.0);
	v.xy += VERTEX.xy * s * 2.0;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float r = length(u);
	float h = exp(-r * r * 26.0) * 0.85 + exp(-r * 5.0) * 0.16 + exp(-abs(u.y) * 34.0) * exp(-u.x * u.x * 6.0) * 0.22;
	h *= (1.0 - smoothstep(0.75, 1.0, r)) * gor * guc;
	ALBEDO = renk * max(h, 1.0);
	ALPHA = clamp(h, 0.0, 1.0);  // saydam zeminli araç resimlerinde siyah kutu kalmasın
}
