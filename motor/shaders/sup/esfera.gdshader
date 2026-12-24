shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// cúpula, bolha, buraco negro, lua: borda acesa e teia de energia
#include "res://shaders/sup/base.gdshaderinc"
uniform float borda = 3.0;
uniform float fb = 1.0;       // força da borda
uniform float teia = 0.5;
uniform float filete = 0.0;
uniform float veu = 0.0;
uniform vec2 rep = vec2(4.0, 2.0);
uniform vec2 corre = vec2(0.05, 0.10);
uniform float turb = 0.05;    // borda ondulada
uniform float come = 0.0;
uniform float preto = 0.0;    // miolo tapado
uniform float iris = 0.0;     // reflexo de bolha de sabão
uniform vec3 outra : source_color = vec3(0.0);
uniform sampler2D mapa : hint_default_white, repeat_enable, filter_linear;
uniform float so_borda = 0.0;  // teia só perto da beira
uniform float usa_mapa = 0.0;
varying vec3 loc;
void vertex() {
	loc = VERTEX;
	float n = n4(UV * rep * 0.8 + t * corre * 1.5).r - 0.5;
	VERTEX += NORMAL * n * turb;
}
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	vec2 u = UV * rep;
	vec2 w = (n4(u * 0.5 + t * corre).rg - 0.5) * 0.35;
	vec4 a = n4(u + w + t * corre);
	vec4 b = n4(u * 1.9 - w - t * corre * 1.4);
	float e = pow(f, borda) * fb * (0.75 + 0.6 * a.r);
	float te = (a.b * 0.8 + b.b * 0.35) * teia * (0.25 + f) + (a.g + b.g * 0.6) * filete * (0.2 + 0.9 * f);
	float sb = mix(1.0, ss(0.25, 0.95, f), so_borda); te *= sb;
	float h = (e + te + veu * (0.3 + 0.7 * a.r)) * forca;
	float k = ss(come * 1.2 - 0.12, come * 1.2, a.r * 0.6 + b.g * 0.5 + 0.02);
	h *= k;
	vec3 c = ramp(h);
	c += outra * pow(b.g, 1.6) * teia * 1.6 * k * sb;
	if (iris > 0.0) c += iris * h * (0.5 + 0.5 * cos(6.28318 * (f * 1.6 + a.r * 0.9 + vec3(0.0, 0.33, 0.67)))) * 0.55;
	if (usa_mapa > 0.0) c = mix(c, c3 * texture(mapa, UV * vec2(2.0, 1.0) + vec2(t * 0.02, 0.0)).r * (1.0 - f * 0.4) * forca, usa_mapa);
	ALBEDO = c * alfa;
	ALPHA = clamp(max(preto * k, h * opaco), 0.0, 1.0) * alfa;
}
