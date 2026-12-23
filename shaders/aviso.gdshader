shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled, fog_disabled;
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.12);
uniform float prog = 0.0;
void fragment() {
	float b = smoothstep(0.90, 0.95, UV.y) * smoothstep(1.0, 0.985, UV.y);
	float cheio = step(UV.y, prog);
	ALBEDO = cor * (1.0 + 0.4 * b);
	ALPHA = b * 0.75 + cheio * 0.26 + 0.12;
}
