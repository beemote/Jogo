shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Chão que racha, acende por dentro e esfria até virar fenda preta.
#include "res://shaders/calor.gdshaderinc"
uniform sampler2D fenda : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float idade = 0.0;   // segundos
uniform float dura = 4.0;
uniform float linha = 0.0;
uniform float comp = 1.0;
uniform float quente = 1.0;
global uniform float vento_t;
void fragment() {
	vec4 t = linha > 0.5 ? texture(fenda, vec2(UV.x, UV.y * comp)) : texture(fenda, UV);
	float d = linha > 0.5 ? UV.y * 0.6 : t.g;
	float abre = smoothstep(d, d + 0.18, idade * 7.0);
	float n = texture(ruido, UV * 2.0 * vec2(1.0, comp) + vento_t * 0.05).g;
	float calor = quente * exp(-idade * 5.2 / dura) * (0.62 + 0.75 * n);
	float larg = mix(0.55, 0.28, clamp(calor, 0.0, 1.0));
	float f = smoothstep(larg, larg + 0.22, t.r) * abre;
	float ponta = linha > 0.5 ? smoothstep(0.0, 0.10, UV.y - n * 0.10) * smoothstep(1.0, 0.86, UV.y + n * 0.10) * smoothstep(0.0, 0.12, min(UV.x, 1.0 - UV.x)) : 1.0;
	float some = (1.0 - smoothstep(dura * 0.72, dura, idade)) * ponta;
	float halo = smoothstep(0.05, 0.7, t.r) * abre * calor * 0.5 + (1.0 - d) * (1.0 - d) * calor * abre * 0.30;
	float h = clamp(calor * (0.55 + 0.55 * (1.0 - d)), 0.0, 1.0);
	vec3 c = rampa(h) * f * smoothstep(0.03, 0.18, calor) + cor * halo * 0.8;
	float preto = max(f * 0.92, t.b * abre * 0.62);
	ALBEDO = c * some;
	ALPHA = preto * some;
}
