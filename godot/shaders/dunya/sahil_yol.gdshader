shader_type spatial;
render_mode diffuse_lambert;
#include "res://shaders/dunya/ortak.gdshaderinc"
// UV is in local metres. The baked green channel stores the actual road width.
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D doku_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D gur : filter_linear_mipmap, repeat_enable;
uniform bool night = false;
uniform bool cheap = false;
uniform float islak = 0.0;
varying float distance_to_eye;
varying vec3 world;
void vertex() {
	distance_to_eye = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
float stripe(float x, float w) {
	float aa = min(0.3, fwidth(x)) + 0.003;
	return 1.0 - smoothstep(w-aa, w+aa, abs(x));
}
void fragment() {
	float width = COLOR.g * 10.0;
	float x = abs(UV.x);
	vec3 grain = texture(gur, UV / 7.0).rgb;
	vec3 asphalt = texture(doku, UV * 0.245).rgb;
	// Compatibility renders texture samples in display space.
	asphalt *= (OUTPUT_IS_SRGB ? vec3(1.22,1.27,1.36) : vec3(3.28,3.54,3.86)) * (0.85 + 0.29*grain.g);
	float wear = COLOR.r * clamp(0.3 + grain.b, 0.0, 1.0);
	asphalt *= 1.0 - wear * 0.68;
	float outside = stripe(x-width+0.19, 0.083);
	float dashed = stripe(x-width*0.49,0.067) * step(fract(UV.y/10.94),0.38) * smoothstep(6.55,7.65,width);
	float centre = stripe(x-0.165, 0.073);
	float fade = 1.0 - smoothstep(70.0,170.0,distance_to_eye);
	asphalt = mix(asphalt,vec3(0.71,0.71,0.68),max(outside,dashed)*fade*(0.7+0.29*grain.g));
	asphalt = mix(asphalt,vec3(0.89,0.53,0.065),centre*fade*(0.75+0.24*grain.g));
	float edge = smoothstep(width-.02,width+.11,x);
	asphalt = mix(asphalt, mix(vec3(.69,.68,.63),vec3(.63,.031,.023),step(.5,fract(UV.y/4.1))),edge);
	float mask = pisik(COLOR.a,distance_to_eye);
	// Baked crown shadows extend along the promenade on shadowless phones.
	if (world.x > -11.0 && world.z > -369.0 && world.z < 172.0) {
		vec2 p = vec2(world.x-1.15,mod(world.z+9.5,18.46)-9.23);
		float frond = 0.5+0.5*cos(atan(p.y,p.x)*14.0 + 3.0*grain.g);
		float shade = smoothstep(0.2,1.0,frond)* (1.0-smoothstep(2.1,5.0,length(p)));
		mask *= pisik(1.0-shade,distance_to_eye);
	}
	ALBEDO = asphalt * (night ? 1.0 : mask) * (1.0-islak*.46);
	float gloss = islak*smoothstep(.24,.79,grain.r);
	ROUGHNESS = mix(0.72-0.17*wear,0.12,gloss);
	if (night) {
		float pool = smoothstep(.03,.95,COLOR.b) * (.30 + .70*(1.0-smoothstep(1.0,6.7,abs(x-width+2.6))));
		vec3 warm = vec3(1.0,.585,.22);
		EMISSION = asphalt * warm * pool * 0.93;
		EMISSION += warm * pool * (0.02+0.23*gloss) * smoothstep(.31,.78,grain.b);
		ROUGHNESS *= .78;
	}
	if (!cheap && distance_to_eye < 58.0) {
		NORMAL_MAP = texture(doku_n,UV*.245).rgb;
		NORMAL_MAP_DEPTH = mix(.68,.24,islak)*(1.0-smoothstep(31.0,58.0,distance_to_eye));
	}
}
