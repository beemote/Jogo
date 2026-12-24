shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// mancha de luz virada para a câmera, com risco horizontal opcional
#include "res://shaders/sup/base.gdshaderinc"
uniform float duro = 3.0;
uniform float risco = 0.0;
uniform float nuvem = 0.0;
uniform float estica_y = 1.0;
void vertex() {
	vec3 o = (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float e = length(MODEL_MATRIX[0].xyz);
	VERTEX = o + vec3((UV.x * 2.0 - 1.0) * e, (1.0 - UV.y * 2.0) * e * estica_y, 0.0); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float h = pow(max(1.0 - r, 0.0), duro);
	if (nuvem > 0.0) h *= mix(1.0, 0.55 + 0.8 * n4(UV * 0.35 + vec2(t * 0.02, -t * 0.03)).r, nuvem);
	h += risco * exp(-abs(p.y) * 90.0) * pow(max(1.0 - abs(p.x), 0.0), 2.0);
	ALBEDO = ramp(h * forca) * alfa; ALPHA = clamp(h, 0.0, 1.0) * opaco * alfa;
}
