shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Energia das magias: ruído correndo pela malha, miolo claro e borda que se desfaz.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(1.0, 0.5, 0.2);
uniform vec3 miolo : source_color = vec3(1.0);
uniform float prog = 0.0;
uniform float forca = 1.0;
uniform float rapidez = 1.0;
uniform vec2 rep = vec2(2.0, 1.0);
uniform int modo = 0; // 0 corte, 1 anel/onda, 2 coluna, 3 esfera/cúpula, 4 disco no chão, 5 cone
global uniform float vento_t;
void fragment() {
	vec2 u = UV;
	float n = texture(ruido, u * rep * vec2(1.0, 0.5) + vec2(-vento_t * 0.55 * rapidez, vento_t * 0.21 * rapidez)).g;
	float n2 = texture(ruido, u * rep * vec2(1.6, 1.0) + vec2(vento_t * 0.31 * rapidez, -vento_t * 0.62 * rapidez)).b;
	float q = n * 0.62 + n2 * 0.55;
	float a = 0.0;
	if (modo == 0) {
		float cab = smoothstep(prog * 1.55 - 0.62, prog * 1.55 - 0.05, u.x) * (1.0 - smoothstep(prog * 1.55 - 0.02, prog * 1.55 + 0.04, u.x) * step(prog, 0.65));
		a = cab * pow(u.y, 1.7) * (0.55 + q) * smoothstep(0.0, 0.08, u.x) * smoothstep(1.0, 0.9, u.x) * (1.0 - smoothstep(0.6, 1.0, prog));
	} else if (modo == 1) {
		a = sin(3.14159 * clamp(u.y, 0.0, 1.0)) * (0.45 + q * 0.9) * (1.0 - smoothstep(0.35, 1.0, prog));
	} else if (modo == 2) {
		a = pow(1.0 - u.y, 1.25) * (0.25 + 1.1 * smoothstep(0.35, 0.75, q)) * smoothstep(0.0, 0.12, prog) * (1.0 - smoothstep(0.55, 1.0, prog));
	} else if (modo == 3) {
		float b = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
		a = (b * 1.2 + 0.22 * smoothstep(0.45, 0.8, q)) * smoothstep(0.0, 0.1, prog) * (1.0 - smoothstep(0.7, 1.0, prog));
	} else if (modo == 4) {
		a = (smoothstep(0.80, 0.97, u.y) * smoothstep(1.0, 0.985, u.y) * 1.2 + 0.30 * smoothstep(0.40, 0.75, q) * smoothstep(1.0, 0.7, u.y) + 0.08) * smoothstep(0.0, 0.08, prog) * (1.0 - smoothstep(0.8, 1.0, prog));
	} else {
		float fr = prog * 1.35;
		a = smoothstep(fr - 0.55, fr, u.y) * smoothstep(fr + 0.04, fr - 0.02, u.y) * (0.3 + 1.1 * smoothstep(0.35, 0.7, q)) * smoothstep(0.0, 0.10, u.x) * smoothstep(1.0, 0.90, u.x) * (1.0 - smoothstep(0.7, 1.0, prog));
	}
	a *= forca;
	a = clamp(a, 0.0, 1.6);
	float op = clamp(a, 0.0, 1.0);
	ALBEDO = mix(cor, miolo, smoothstep(0.75, 1.6, a) * 0.85) * op;
	ALPHA = op * 0.62;
}
