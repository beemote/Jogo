shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// parede cilíndrica ou lâmina de luz, com riscos para cima
#include "res://shaders/sup/base.gdshaderinc"
uniform float reps = 4.0;
uniform float sobe = 0.6;
uniform float topo = 1.0;     // altura visível
uniform float risca = 1.0;
uniform float chama = 0.0;    // topo recortado em línguas
uniform float borda = 0.0;    // clareia as beiradas (placa)
uniform float come = 0.0;
uniform float base = 1.0;
uniform float pontas = 0.0;    // some nas duas pontas da parede
void vertex() { VERTEX = assenta(VERTEX, MODEL_MATRIX); }
void fragment() {
	float y = 1.0 - UV.y; float n = n4(vec2(UV.x * reps, y * 0.22 - t * sobe * 0.5)).r; float s = n4(vec2(y * 0.05 - t * sobe * 0.15, UV.x * reps * 0.5)).a; float g = n4(vec2(UV.x * reps, y * 0.7 - t * sobe)).g;
	float h;
	if (chama > 0.0) {
		float vai = (n4(vec2(UV.x * reps * 0.5, y * 0.18 - t * sobe * 0.30)).r - 0.5) * 0.55 * y + (n4(vec2(UV.x * reps * 1.5, y * 0.5 - t * sobe * 0.6)).r - 0.5) * 0.16 * y;
		float u = UV.x * reps + vai;
		float a = n4(vec2(u, 0.21 + y * 0.05 - t * sobe * 0.11)).r; float b = n4(vec2(u * 2.7 + 0.3, 0.6 + y * 0.10 - t * sobe * 0.22)).r;
		float v = a * 0.72 + b * 0.36; float yy = y / max(topo, 0.001);
		float lim = mix(0.40, 1.02, pow(yy, 0.75));
		float li = ss(lim, lim + 0.10, v);
		float fio = li * ss(lim + 0.30, lim + 0.06, v);
		h = li * (0.16 + 0.30 * (1.0 - yy)) + fio * 0.42 + li * g * 0.25;
		h *= mix(ss(0.0, 0.16, y), 1.0, base);
		h += exp(-y / 0.05) * ss(0.30, 0.8, n4(vec2(UV.x * reps * 1.2, t * 0.15)).r) * 0.95 * base;
	} else {
		float v = clamp(1.0 - y / max(topo, 0.001), 0.0, 1.0) * step(y, topo);
		h = v * mix(0.8, ss(0.35, 0.95, s) * 1.2 + 0.12, risca);
		h += borda * (ss(0.88, 1.0, abs(UV.x * 2.0 - 1.0)) + 0.25) * v;
	}
	h *= ss(come * 1.2 - 0.2, come * 1.2, n * 0.6 + g * 0.6) * forca;
	h *= mix(1.0, ss(0.0, 0.06, UV.x) * ss(1.0, 0.94, UV.x), pontas);
	ALBEDO = ramp(h) * alfa; ALPHA = clamp(h, 0.0, 1.0) * opaco * alfa;
}
