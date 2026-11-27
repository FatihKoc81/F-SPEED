shader_type spatial;
render_mode unshaded, cull_disabled;
// Neon tabela / ışık: örnek rengi (COLOR) ile parlayan malzeme; enerji glow'u tetikler.
uniform float energy = 3.0;

void fragment() {
	ALBEDO = COLOR.rgb * energy;
}
