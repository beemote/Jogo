shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Língua de fogo: cada partícula é um pedaço de chama que se rasga com a idade.
#include "res://shaders/calor.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying float vida;
varying float sem;
void vertex() {
	vida = INSTANCE_CUSTOM.y; sem = INSTANCE_CUSTOM.z;
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz), g = (sem - 0.5) * 2.6, c = cos(g), s = sin(g);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(e * c, e * s, 0.0, 0.0), vec4(-e * s, e * c, 0.0, 0.0), vec4(0.0, 0.0, e, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float n = texture(ruido, UV * 0.42 + vec2(sem * 7.3, sem * 3.1 + vida * 0.55)).g;
	float n2 = texture(ruido, UV * 0.95 + vec2(sem * 2.3, sem * 5.7 + vida * 0.9)).b;
	float f = 1.0 - length(vec2(p.x * (1.15 - 0.45 * p.y), p.y * 0.95));
	float d = f * 1.05 + (n - 0.5) * 1.25 + (n2 - 0.5) * 0.65 - vida * 1.05 + 0.10;
	d *= smoothstep(0.0, 0.18, f);
	float a = smoothstep(0.02, 0.10, d);
	float h = clamp(d * 0.95 + 0.34 * (1.0 - vida) - 0.10, 0.0, 1.0);
	ALBEDO = rampa(h) * a * COLOR.a;
	ALPHA = a * COLOR.a * 0.92;
}
