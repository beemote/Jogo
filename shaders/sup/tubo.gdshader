shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// corpo que corre por um caminho: cipó em brasa, serpente de água, chicote
#include "res://shaders/sup/base.gdshaderinc"
uniform float ini = 0.0;
uniform float fim = 1.0;
uniform float compr = 10.0;   // comprimento em metros
uniform int modo = 0;         // 0 cipó, 1 água, 2 luz
uniform float pulso = -9.0;    // posição da onda de brasa
uniform float pl = 0.18;
uniform float ondula = 0.0;
uniform float afina = 0.0;    // engrossa ao nascer
uniform float acesa = 0.0;
varying float vx;
void vertex() {
	vx = UV.x;
	float k = ss(fim, fim - 0.10, UV.x) * ss(ini - 0.001, ini + 0.06, UV.x);
	vec3 raioc = NORMAL * UV2.x;
	VERTEX -= raioc * (1.0 - mix(1.0, k, afina));
	if (ondula > 0.0) { float a = n4(vec2(UV.x * compr * 0.12 - t * 0.5, UV.y)).r - 0.5; VERTEX += NORMAL * a * ondula * UV2.x; }
	VERTEX = assenta(VERTEX, MODEL_MATRIX);
}
void fragment() {
	if (vx > fim || vx < ini) discard;
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	vec2 u = vec2(vx * compr * 0.25, UV.y);
	float h; float op = opaco; vec3 c;
	if (modo == 0) {
		float n = n4(u * vec2(1.0, 1.0)).g; float r = n4(u * vec2(2.0, 1.0)).r;
		float d = (vx - pulso) / pl; float on = exp(-d * d * 3.0);
		h = 0.20 + 0.25 * r * f + (on * 0.95 + acesa) * (0.55 + 0.7 * n + 0.5 * (1.0 - f)); c = ramp(h * forca);
	} else if (modo == 1) {
		vec2 w = (n4(u * 0.35 - vec2(t * 0.12, 0.0)).rg - 0.5) * 0.35;
		vec4 a = n4(vec2(vx * compr * 0.16 - t * 0.10, UV.y * 0.8) + w); vec4 b = n4(vec2(vx * compr * 0.34 - t * 0.25, UV.y * 1.5) - w);
		float es = abs(fract(vx * compr * 0.85 - abs(fract(UV.y * 3.0) * 2.0 - 1.0) * 0.45) - 0.5) * 2.0; es = ss(0.86, 1.0, es) * ss(0.25, 0.7, a.r);
		h = pow(f, 3.0) * 0.80 + pow(a.b, 3.0) * 0.16 + b.g * 0.12 + es * 0.70 + 0.22 * ss(0.45, 0.8, a.r) + 0.05; c = ramp(h * forca);
		c += 0.20 * h * f * cos(6.28318 * (f * 1.3 + vx * compr * 0.12 + a.r * 0.6 + vec3(0.0, 0.33, 0.67)));
		op = clamp(0.30 + h * 0.7, 0.0, 1.0) * opaco;
	} else { h = (1.0 - f * f) * (0.7 + 0.6 * n4(u).g) * ss(ini, ini + 0.35, vx); c = ramp(h * forca); }
	ALBEDO = max(c, 0.0) * alfa;
	ALPHA = op * alfa;
}
