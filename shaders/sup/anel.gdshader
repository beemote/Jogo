shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// anel, disco, corte em arco e pétala: tudo em volta de um centro, com filamentos que correm pela volta
#include "res://shaders/sup/base.gdshaderinc"
uniform float raio = 0.7;
uniform float larg = 0.12;
uniform float gira = 0.4;
uniform float fa = 2.0;
uniform float fr = 1.4;
uniform float espiral = 0.6;
uniform float turb = 0.05;
uniform float come = 0.0;     // 0 inteiro, 1 rasgado até sumir
uniform float dentro = 0.0;   // luz no miolo
uniform float fio = 0.0;      // risco fino na borda
uniform float arco = 1.0;     // quanto da volta aparece; a ponta clara fica no fim
uniform float inicio = 0.0;
uniform float filete = 1.0;   // 1 filamentos de fogo, 0 riscos de velocidade
uniform float pente = 0.0;    // dentes para dentro (pétalas de corte)
uniform float cheio = 0.0;
uniform float liso = 0.0;
uniform float fibra = 0.45;    // separa os fios
uniform float assim = 3.0;    // borda de fora mais dura que a de dentro
void vertex() { if (abs(normalize(MODEL_MATRIX[1].xyz).y) > 0.98) VERTEX = assenta(VERTEX, MODEL_MATRIX); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	vec4 w = n4(vec2(a * 3.0 + t * 0.17, r * 0.7 - t * 0.23));
	vec4 v = n4(vec2(a * 1.0 - t * 0.09, r * 0.5 + t * 0.12));
	float r2 = r + (w.r - 0.5) * turb * 2.0 + (v.r - 0.5) * turb * 1.6;
	float m = 1.0;
	float lg = larg;
	if (arco < 0.999) {
		float b = fract(a - inicio);
		float k = clamp(b / max(arco, 0.001), 0.0, 1.0);
		m = step(b, arco) * pow(k, 1.3) * ss(1.0, 0.985, k);
		lg *= mix(0.12, 1.0, sin(3.14159 * pow(k, 1.7)) * 0.8 + 0.2 * k);
	}
	float d = (r2 - raio) / max(lg, 0.001);
	float perfil = exp(-d * d * (d > 0.0 ? assim : 1.0));
	vec2 u = vec2(a * fa + r * espiral - t * gira, r * fr - t * 0.05);
	float f = n4(u).g * 0.95 + n4(u * vec2(2.0, 1.9) + vec2(t * gira * 0.4, 0.3)).g * 0.6;
	f = mix(f, ss(0.28, 1.05, f) * 1.35, fibra);
	float s = n4(vec2(a * fa - t * gira, r * fr * 2.2 + r * espiral)).a;
	s = ss(0.32, 0.95, s) * 1.25;
	float g = mix(s, f, filete);
	g = mix(g, 0.35 + 0.5 * w.r, liso);
	float h = perfil * (g * 1.15 + 0.06 + cheio);
	if (pente > 0.0) {
		float de = pow(n4(vec2(a * fa * 2.0, 0.37)).a, 2.2) * 1.6 + 0.10;
		float x = (raio - r) / (pente * de);
		h = ss(-0.02, 0.02, raio - r) * exp(-x * 2.2) * (0.75 + 0.6 * s) + perfil * 0.4;
	}
	h += fio * exp(-abs(r2 - raio) / 0.0085) + fio * 0.25 * exp(-abs(r2 - raio) / 0.03);
	h *= m;
	float q = w.r * 0.55 + w.g * 0.6;
	h *= ss(come * 1.25 - 0.22, come * 1.25 + 0.02, q + (arco < 0.999 ? 0.15 : 0.0));
	float mi = dentro * ss(raio * 1.05, raio * 0.2, r) * (0.55 + 0.6 * w.r);
	h = h * forca * ss(1.0, 0.93, r);
	ALBEDO = (ramp(h) + c1 * mi) * alfa;
	ALPHA = clamp(h * 1.4, 0.0, 1.0) * opaco * alfa;
}
