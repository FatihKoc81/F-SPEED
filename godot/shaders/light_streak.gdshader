shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// Islak asfaltta ışık yansıması (3.0): her ışığın yere izdüşümünden kameraya doğru uzayan, yerde yatan yumuşak şerit.
// Dörtgen yerel UV: x enine, y boyuna. Çok örnekli ağda her örneğin konumu ışığın tabanıdır.

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.55, 1.0);
uniform float intensity = 1.0;
uniform float wet = 0.4;
uniform float ground_y = 0.03;
uniform float length_scale = 1.0;
uniform float width = 1.1;
uniform float fade_far = 170.0;

varying float vlen;
varying float vfade;

void vertex() {
	vec3 anchor = MODEL_MATRIX[3].xyz;
	float h = max(anchor.y - ground_y, 0.3);
	anchor.y = ground_y;
	vec3 to_cam = CAMERA_POSITION_WORLD - anchor;
	vec2 dir = to_cam.xz;
	float dist = length(dir);
	dir = dist > 0.001 ? dir / dist : vec2(0.0, 1.0);
	vec2 side = vec2(-dir.y, dir.x);
	float len = min(h * (2.2 + 4.0 * wet) * length_scale, dist * 0.92);
	float sc = length(MODEL_MATRIX[0].xyz);
	float w = width * sc * (0.7 + 0.25 * h / 9.0);
	vec2 p = anchor.xz + side * (UV.x - 0.5) * w + dir * UV.y * len;
	VERTEX = vec3(p.x, ground_y, p.y);
	NORMAL = vec3(0.0, 1.0, 0.0);
	vlen = len;
	vfade = (1.0 - smoothstep(fade_far * 0.6, fade_far, dist)) * smoothstep(1.0, 4.0, dist);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float a = pow(max(across, 0.0), 1.6) * pow(1.0 - UV.y, 1.35) * smoothstep(0.0, 0.06, UV.y + 0.02);
	vec3 c = COLOR.rgb * color.rgb;
	ALBEDO = c * a * intensity * (0.35 + wet) * vfade;
}
