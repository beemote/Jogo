shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float noite;
void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(e, 0.0, 0.0, 0.0), vec4(0.0, e, 0.0, 0.0), vec4(0.0, 0.0, e, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0 + 0.16 * sin(atan(p.y, p.x) * 5.0 + COLOR.a * 6.0);
	ALBEDO = COLOR.rgb * (1.15 - UV.y * 0.5) * (1.0 - noite * 0.6);
	ALPHA = smoothstep(1.0, 0.35, r) * COLOR.a;
}
