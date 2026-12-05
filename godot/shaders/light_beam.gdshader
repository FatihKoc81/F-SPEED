shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Far hüzmesi (3.0): sahte hacimsel ışık konisi. Kenarlarda ve uca doğru söner; kameraya çok yakınsa kaybolur.

uniform vec4 color : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float intensity = 0.18;

uniform float half_height = 7.5;

varying float vdist;
varying float vt;

void vertex() {
	vdist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vt = clamp((half_height - VERTEX.y) / (2.0 * half_height), 0.0, 1.0);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float t = vt;
	float a = pow(facing, 1.3) * pow(clamp(1.0 - t, 0.0, 1.0), 1.7) * smoothstep(0.0, 0.06, t);
	a *= smoothstep(1.5, 5.0, vdist);
	ALBEDO = color.rgb * a * intensity;
}
