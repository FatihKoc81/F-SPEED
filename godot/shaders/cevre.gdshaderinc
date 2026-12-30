// Araç boyası ve camının ortak çevre yansıması
// 8.9: vernikte keskin çevre yansıması. Mobil çizici verniğe gökyüzünü yansıtmıyor, boya mat duruyordu.
// 1 = garaj (stüdyo ışık kutuları dokusu), 2 = yarış (gök, ufuk silueti, asfalt; gece araç boyunca akan sokak lambaları)
uniform int yansima = 0;
uniform sampler2D yansima_doku : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec3 y_ust = vec3(0.3, 0.5, 0.9);
uniform vec3 y_ufuk = vec3(1.0);
uniform vec3 y_yer = vec3(0.08);
uniform float y_sokak = 0.0;
uniform float y_yol = 0.0;

// yay: yansıma yönünün bir pikseldeki değişimi; panel aralarında ve pahlarda beyaz nokta parıldamasın diye süzülür
vec3 vernik_cevre(vec3 rw, vec3 rl, vec3 p, float yay) {
	if (yansima == 1) {
		vec2 uv = vec2(atan(rw.x, -rw.z) * 0.15915494 + 0.5, acos(clamp(rw.y, -1.0, 1.0)) * 0.31830989);
		return textureLod(yansima_doku, uv, clamp(log2(yay * 163.0 + 1.0), 0.0, 8.0)).rgb;
	}
	vec3 g = mix(y_ufuk, y_ust, smoothstep(0.0, 0.55, rw.y));
	float az = atan(rw.x, -rw.z);
	float sil = 0.055 + 0.030 * sin(az * 9.0) + 0.022 * sin(az * 23.0 + 1.7);
	g *= mix(0.16, 1.0, smoothstep(sil - 0.012, sil + 0.018, rw.y));
	g = mix(y_yer, g, smoothstep(-0.03, 0.01, rw.y));
	if (y_sokak > 0.0 && rl.y > 0.03) {
		float t = 6.5 / rl.y;
		float yan = (abs(p.x + rl.x * t) - 5.0) * 0.75;
		float boy = (abs(fract((p.z + rl.z * t + y_yol) / 24.0) - 0.5)) * 9.0;
		g += vec3(1.0, 0.86, 0.66) * exp(-yan * yan) * exp(-boy * boy) * smoothstep(0.05, 0.22, rl.y) * y_sokak / (1.0 + yay * 5.0);
	}
	return g;
}

