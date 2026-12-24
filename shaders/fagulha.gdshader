shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Fagulha riscada na direção do voo.
#include "res://shaders/calor.gdshaderinc"
varying float vida;
void vertex() {
	vida = INSTANCE_CUSTOM.y;
	vec3 y = MODEL_MATRIX[1].xyz; float e = length(y); y /= max(e, 1e-4);
	vec3 o = MODEL_MATRIX[3].xyz; vec3 x = normalize(cross(y, CAMERA_POSITION_WORLD - o));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + x * VERTEX.x * e + y * VERTEX.y * e, 1.0);
}
void fragment() {
	float a = pow(max(1.0 - abs(UV.x - 0.5) * 2.0, 0.0), 1.4) * smoothstep(0.0, 0.25, 1.0 - UV.y) * smoothstep(0.0, 0.6, UV.y + 0.15);
	a *= 1.0 - smoothstep(0.55, 1.0, vida);
	ALBEDO = rampa(1.0 - vida * 0.62) * a * 1.35;
	ALPHA = a * 0.5;
}
