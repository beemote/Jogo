shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Corpo em brasa: por inteiro (alvo atingido) ou só perto das mãos (quem prepara a magia).
#include "res://shaders/calor.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 m0; uniform vec3 m1; uniform float raio = 0.0; uniform float forca = 1.0;
global uniform float vento_t;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = texture(ruido, w.xy * 0.35 - vec2(0.0, vento_t * 0.5)).g;
	VERTEX += NORMAL * (0.012 + 0.05 * n * forca);
}
void fragment() {
	float n = texture(ruido, vec2(w.x + w.z, w.y) * 0.55 - vec2(0.0, vento_t * 0.75)).g * 0.6 + texture(ruido, vec2(w.x - w.z, w.y) * 1.2 - vec2(0.0, vento_t * 1.3)).b * 0.5;
	float m = 1.0;
	if (raio > 0.0) { float d = min(distance(w, m0), distance(w, m1)) / raio; m = 1.0 - smoothstep(0.45, 1.0, d + (n - 0.5) * 0.7); }
	float b = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	float h = clamp((b * 0.62 + smoothstep(0.42, 0.85, n) * 0.55) * forca * m, 0.0, 1.0);
	float a = smoothstep(0.06, 0.40, h);
	ALBEDO = rampa(h * 0.80) * a;
	ALPHA = a * 0.62;
}
