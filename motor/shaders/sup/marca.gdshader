shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// desenho no chão: círculo de magia que se escreve, gira e se apaga
#include "res://shaders/sup/base.gdshaderinc"
uniform sampler2D mapa : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool faixa = false;   // mapa em tira dobrado em volta (runas)
uniform vec2 aro = vec2(0.80, 0.95);
uniform float voltas = 2.0;
uniform float gira = 0.0;
uniform float come = 0.0;
uniform float borra = 0.0;    // tinta escorrendo
uniform float aparece = 1.0;  // do centro para fora
uniform float pulsa = 0.0;
void vertex() { if (abs(normalize(MODEL_MATRIX[1].xyz).y) > 0.98) VERTEX = assenta(VERTEX, MODEL_MATRIX); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float an = t * gira; p = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * p; float r = length(p); float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	vec4 w = n4(p * 0.8 + vec2(t * 0.03, 0.1)); vec4 v = n4(p * 2.1 - vec2(0.0, t * 0.05));
	p += (w.rg - 0.5) * borra * 0.06; float m;
	if (faixa) { float y = (r - aro.x) / (aro.y - aro.x); m = step(0.0, y) * step(y, 1.0) * textureLod(mapa, vec2(a * voltas, 1.0 - y), 1.0).r; }
	else m = texture(mapa, p * 0.5 + 0.5).r * step(max(abs(p.x), abs(p.y)), 1.0);
	float tinta = borra * ss(0.55, 0.9, w.r) * ss(0.95, 0.6, r) * ss(0.55, 0.8, r) * 0.7;
	float h = (m * (0.35 + 0.8 * v.r + 0.4 * v.g) + tinta) * ss(come * 1.2 - 0.2, come * 1.2, w.r * 0.6 + v.g * 0.6);
	h *= ss(aparece * 1.15, aparece * 1.15 - 0.15, r) * (1.0 + pulsa * sin(t * 6.0 - r * 9.0) * 0.4) * forca;
	ALBEDO = ramp(h) * alfa; ALPHA = clamp(h * 1.6, 0.0, 1.0) * opaco * alfa;
}
