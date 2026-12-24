shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Clarão de impacto: pontas irregulares saindo de um miolo branco.
#include "res://shaders/calor.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float prog = 0.0;
uniform float sem = 0.0;
uniform float pontas = 1.0;
void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(e, 0.0, 0.0, 0.0), vec4(0.0, e, 0.0, 0.0), vec4(0.0, 0.0, e, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX[3].z += e * 0.35;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float g = atan(p.y, p.x) / 6.28318 + 0.5;
	float L = 0.0;
	for (int k = 0; k < 2; k++) {
		float N = k == 0 ? 13.0 : 23.0; float x = g * N + sem * 9.0; float i = floor(x); float z = fract(sin(mod(i, N) * 91.7 + sem * 57.0 + float(k) * 13.0) * 4375.5);
		float t = 1.0 - abs(fract(x) - 0.5) * 2.0; L = max(L, (0.22 + 0.78 * z * z) * pow(t, 1.1) * (k == 0 ? 1.0 : 0.72));
	}
	L *= pontas * smoothstep(0.0, 0.22, prog + 0.08);
	float v = clamp((L - r) / max(L, 0.05), 0.0, 1.0);
	float nuc = exp(-r * r * (16.0 + prog * 60.0));
	float halo = exp(-r * 4.2) * (1.0 - r) * 0.35;
	float some = 1.0 - smoothstep(0.35, 1.0, prog);
	float a = clamp(smoothstep(0.0, 0.35, v - prog * 0.55) + nuc, 0.0, 1.0) * some;
	float h = clamp(v * 1.3 + nuc + 0.25 - prog * 0.45, 0.0, 1.0);
	ALBEDO = rampa(h) * a + cor * halo * some * step(r, 1.0);
	ALPHA = a * 0.6 * smoothstep(0.35, 0.8, h);
}
