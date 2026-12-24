shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Energia das magias: ruído correndo pela malha, miolo em brasa e borda que se rasga.
#include "res://shaders/calor.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float prog = 0.0;
uniform float forca = 1.0;
uniform float rapidez = 1.0;
uniform vec2 rep = vec2(2.0, 1.0);
uniform int modo = 0; // 0 corte, 1 anel/onda, 2 coluna, 3 esfera/cúpula, 4 disco no chão, 5 cone
global uniform float vento_t;
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y); // as malhas chegam com a vertical invertida
	float n = texture(ruido, u * rep * vec2(1.0, 0.5) + vec2(-vento_t * 0.55 * rapidez, vento_t * 0.21 * rapidez)).g;
	float n2 = texture(ruido, u * rep * vec2(1.6, 1.0) + vec2(vento_t * 0.31 * rapidez, -vento_t * 0.62 * rapidez)).b;
	float q = n * 0.62 + n2 * 0.55;
	float a = 0.0;
	if (modo == 0) {
		float cab = smoothstep(prog * 1.7 - 0.95, prog * 1.7 - 0.05, u.x) * (1.0 - smoothstep(prog * 1.7 - 0.02, prog * 1.7 + 0.03, u.x) * step(prog, 0.6));
		float rasgo = u.y - (1.0 - cab) * 0.75 + (q - 0.6) * 0.75;
		a = smoothstep(0.18, 0.95, rasgo) * cab * 1.25 * smoothstep(0.0, 0.08, u.x) * smoothstep(1.0, 0.92, u.x) * (1.0 - smoothstep(0.55, 1.0, prog));
	} else if (modo == 1) {
		float s = sin(3.14159 * clamp(u.y, 0.0, 1.0));
		a = smoothstep(prog * 1.05 - 0.10, prog * 1.05 + 0.28, s * (0.35 + q * 0.75)) * s * (1.0 - smoothstep(0.55, 1.0, prog));
	} else if (modo == 2) {
		float z = 1.0 - u.y;
		a = smoothstep(0.30 + u.y * 0.55, 0.85 + u.y * 0.3, q + 0.12) * z * 1.5 * smoothstep(0.0, 0.12, prog) * (1.0 - smoothstep(0.5, 1.0, prog));
	} else if (modo == 3) {
		float b = 1.0 - abs(dot(NORMAL, VIEW));
		a = (pow(b, 3.2) * 1.15 + pow(b, 1.2) * 0.16 + 0.16 * smoothstep(0.62, 0.85, q)) * smoothstep(0.0, 0.1, prog) * (1.0 - smoothstep(0.7, 1.0, prog));
	} else if (modo == 4) {
		a = (smoothstep(0.86, 0.97, u.y) * smoothstep(1.0, 0.985, u.y) * 0.5 + 0.45 * smoothstep(0.55, 0.85, q) * smoothstep(1.0, 0.6, u.y) + 0.03) * smoothstep(0.0, 0.08, prog) * (1.0 - smoothstep(0.8, 1.0, prog));
	} else {
		float fr = prog * 1.35;
		a = smoothstep(fr - 0.75, fr, u.y) * smoothstep(fr + 0.06, fr - 0.04, u.y) * smoothstep(0.30, 0.85, q + 0.1) * 1.35 * smoothstep(0.0, 0.16, u.x) * smoothstep(1.0, 0.84, u.x) * (1.0 - smoothstep(0.65, 1.0, prog));
	}
	a = clamp(a * (0.5 + 0.22 * forca), 0.0, 1.0);
	a = mix(a, a * (0.45 + 0.75 * q), 0.8);
	float op = smoothstep(0.02, 0.45, a);
	ALBEDO = rampa(a) * op;
	ALPHA = op * 0.80;
}
