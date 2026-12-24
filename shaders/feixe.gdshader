shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Raio contínuo com veias escuras correndo. A malha é uma faixa de z 0 a 1, virada para a câmera.
#include "res://shaders/calor.gdshaderinc"
uniform sampler2D fenda : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 a; uniform vec3 b; uniform float larg = 1.0; uniform float prog = 0.0;
global uniform float vento_t;
varying float comp;
void vertex() {
	vec3 d = b - a; comp = max(length(d), 0.01); d /= comp; vec3 p = mix(a, b, VERTEX.z);
	vec3 s = normalize(cross(d, CAMERA_POSITION_WORLD - p));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + s * VERTEX.x * larg, 1.0);
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0; float v = UV.y * comp / (larg * 7.0);
	float n = texture(ruido, vec2(UV.x * 0.7, v * 1.6 - vento_t * 2.6)).g;
	float ve = texture(fenda, vec2(UV.x, v - vento_t * 1.35)).r;
	float borda = 1.0 - x * (1.0 + prog * 1.4) - (n - 0.45) * 0.55 - prog * 0.5;
	float k = smoothstep(0.0, 0.16, borda) * smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 1.0 - min(0.3, larg * 1.2 / comp), UV.y);
	float veia = smoothstep(0.30 - prog * 0.25, 0.70, ve);
	float h = clamp(0.62 + borda * 0.62 - veia * 0.80 - prog * 0.35, 0.0, 1.0);
	float halo = pow(max(1.0 - x, 0.0), 1.5) * 0.35 * (1.0 - prog);
	ALBEDO = rampa(h) * k + cor * halo * (1.0 - k);
	ALPHA = k * 0.85 * (1.0 - prog * prog);
}
