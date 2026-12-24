shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// feixes de luz que saem de um ponto, virados para a câmera; duas cores misturadas
#include "res://shaders/sup/base.gdshaderinc"
uniform float qtd = 3.0;
uniform float fino = 3.0;
uniform float corre = 0.05;
uniform float baixo = 0.35;   // quanto aparece para baixo
uniform float alcance = 1.0;
uniform vec3 outra : source_color = vec3(0.15, 0.35, 0.95);
uniform float corte_az = 0.60;
uniform float mistura = 1.0;
void vertex() {
	vec3 o = (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float e = length(MODEL_MATRIX[0].xyz);
	VERTEX = o + vec3((UV.x * 2.0 - 1.0) * e, (1.0 - UV.y * 2.0) * e, 0.0); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; p.y = -p.y; float r = length(p); float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float n = n4(vec2(a * qtd, 0.13 + t * corre)).r; float m = n4(vec2(a * qtd * 2.0, 0.63 - t * corre * 1.3)).r;
	float az = ss(corte_az, corte_az + 0.08, n4(vec2(a * qtd * 1.0 + 0.4, 0.4 + t * corre * 0.6)).r) * mistura;
	float f = pow(clamp(n * 0.75 + m * 0.65, 0.0, 1.2), fino);
	float al = alcance * (0.35 + 0.8 * n4(vec2(a * qtd, 0.8 + t * corre)).r) * mix(1.0, 1.35, az);
	float q = clamp(1.0 - r / max(al, 0.01), 0.0, 1.0);
	float h = f * q * q * 3.0 * mix(baixo, 1.0, ss(-0.12, 0.25, p.y)) * forca;
	vec3 c = mix(ramp(h), outra * min(h, 1.6) * 1.25, az);
	c += c3 * exp(-r * r * 160.0 / (alcance * alcance)) * forca;
	ALBEDO = c * ss(1.0, 0.85, r) * alfa; ALPHA = 0.0;
}
