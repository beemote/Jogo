shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float noite;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying float vida; varying float sem;
void vertex() {
	vida = INSTANCE_CUSTOM.y; sem = INSTANCE_CUSTOM.z;
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz), g = sem * 6.28 + vida * (sem - 0.5) * 1.6, c = cos(g), s = sin(g);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(e * c, e * s, 0.0, 0.0), vec4(-e * s, e * c, 0.0, 0.0), vec4(0.0, 0.0, e, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n = texture(ruido, UV * 0.55 + vec2(sem * 5.0, sem * 9.0) + vida * 0.10).g, n2 = texture(ruido, UV * 1.3 + sem * 3.0 - vida * 0.12).b;
	float d = (1.0 - r) * 1.15 + (n - 0.5) * 0.9 + (n2 - 0.5) * 0.45 - vida * 0.45;
	ALBEDO = COLOR.rgb * (0.55 + n2 * 0.55 + (0.5 - UV.y) * 0.25) * (1.0 - noite * 0.5);
	ALPHA = smoothstep(0.05, 0.75, d) * smoothstep(1.0, 0.75, r) * COLOR.a;
}
