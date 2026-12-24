shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// face de caixa de luz: só as quinas acesas, vidro fraco no meio
#include "res://shaders/sup/base.gdshaderinc"
uniform float linha = 0.03;
uniform float vidro = 0.06;
uniform float tracejado = 0.0;
uniform float canto = 0.5;
uniform float cacos = 0.0;
uniform float progr = 1.0;    // risca as quinas aos poucos
uniform float no_chao = 0.0;
void vertex() { if (no_chao > 0.5) VERTEX = assenta(VERTEX, MODEL_MATRIX); }
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0); float d = 1.0 - max(p.x, p.y); float e = min(p.x, p.y);
	float h = ss(linha, linha * 0.25, d) * 1.1 + exp(-d / (linha * 2.5)) * 0.35;
	h *= mix(1.0, step(0.5, fract(e * 14.0 + t * 2.0)), tracejado) * step(1.0 - progr, e);
	h += canto * exp(-length(1.0 - p) * 9.0);
	vec4 n = n4(UV * 0.5 + floor(UV * 3.0) * 0.17 + vec2(t * 0.05)); float cc = cacos * step(0.70, n4(floor(UV * vec2(4.0, 3.0) + UV.yx * 1.3) * 0.19 + 0.1 + floor(t * 3.0) * 0.07).r);
	h += vidro * (0.4 + n.r) + cc * 0.55;
	ALBEDO = ramp(h * forca) * alfa; ALPHA = clamp(h, 0.0, 1.0) * opaco * alfa;
}
