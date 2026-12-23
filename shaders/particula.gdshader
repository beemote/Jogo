shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(e, 0.0, 0.0, 0.0), vec4(0.0, e, 0.0, 0.0), vec4(0.0, 0.0, e, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 1.6) * COLOR.a;
	ALBEDO = mix(COLOR.rgb, vec3(1.0), smoothstep(0.55, 1.0, a) * 0.55) * a * 1.15;
	ALPHA = a * 0.45;
}
