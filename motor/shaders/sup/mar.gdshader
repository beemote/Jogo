shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// mar que rodopia em volta do golpe: ondas, luz ciano correndo e espuma na beira
#include "res://shaders/sup/base.gdshaderinc"
uniform float raio = 1.0;
uniform float onda = 0.5;
uniform float espuma = 1.0;
uniform vec2 furo = vec2(9.0);  // centro protegido (u,v em -1..1)
uniform float furo_r = 0.0;
uniform float fundo = 0.75;
varying vec2 pp;
void vertex() {
	pp = UV * 2.0 - 1.0; float r = length(pp); float n = n4(pp * 0.9 + vec2(t * 0.10, t * 0.06)).r - 0.5; float m = n4(pp * 2.3 - vec2(t * 0.2, 0.0)).r - 0.5;
	VERTEX.y += onda * 0.5 + (n * 1.6 + m * 0.7) * onda + exp(-(r - raio) * (r - raio) * 204.0) * onda * 1.4; VERTEX = assenta(VERTEX, MODEL_MATRIX);
}
void fragment() {
	float r = length(pp); float a = atan(pp.y, pp.x) / 6.2831853 + 0.5;
	vec2 w = (n4(vec2(a * 3.0 + t * 0.05, r * 2.0)).rg - 0.5) * 0.16;
	float s1 = n4(vec2(a * 2.0 + r * 0.8 - t * 0.07, r * 2.3 + w.x)).a; float s2 = n4(vec2(a * 4.0 + r * 1.2 - t * 0.11, r * 5.1 - w.y)).a; float g = n4(vec2(a * 5.0 + r - t * 0.10, r * 3.5) + w).g; float cx = n4(pp * 3.0 + w + t * 0.05).b;
	float man = n4(pp * 1.7 + w * 1.5 - vec2(t * 0.03, 0.0)).r; float luz = ss(0.66, 1.0, s1) * man * 1.5 + ss(0.78, 1.0, s2) * 0.22 + g * 0.10;
	float borda = r + (n4(vec2(a * 6.0, t * 0.2)).r - 0.5) * 0.10; float esp = exp(-(borda - raio) * (borda - raio) * 178.0) * espuma + espuma * 0.35 * ss(0.62, 0.9, n4(pp * 2.6 - t * 0.12).r + cx * 0.2);
	float dentro = ss(raio + 0.05, raio - 0.02, borda); float df = length(pp - furo) - furo_r; dentro *= ss(-0.004, 0.008, df); esp += furo_r > 0.0 ? 0.6 * exp(-max(df, 0.0) * 90.0) * (0.4 + g) : 0.0;
	vec3 c = c0 * (0.75 + 0.5 * n4(pp * 1.3 + t * 0.03).r) + c1 * s2 * 0.35 + c2 * luz + vec3(0.27, 0.26, 0.36) * ss(0.40, 0.80, man) * (0.45 + 0.8 * s2); c = mix(c, c3 * (0.55 + 0.5 * n4(pp * 9.0 + w).r), clamp(esp, 0.0, 1.0) * 0.85);
	c += 0.05 * cos(6.28 * (g + r * 3.0 + vec3(0.0, 0.33, 0.67))) * luz;
	ALBEDO = max(c, 0.0) * dentro * alfa * forca; ALPHA = dentro * fundo * alfa;
}
