// Disco de acreção do buraco negro: faixas em espiral.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float n = texture(ruido, vec2(a * 2.0 + TIME * 0.35 / (r + 0.2), r * 1.6 - TIME * 0.12)).r;
	float n2 = texture(ruido, vec2(a * 4.0 + r * 1.5 + TIME * 0.5, r * 3.0)).r;
	float faixa = smoothstep(0.26, 0.34, r) * (1.0 - smoothstep(0.5, 1.0, r));
	float v = faixa * smoothstep(0.3, 0.75, n * 0.65 + n2 * 0.35 + (0.6 - r) * 0.35);
	vec3 c = mix(vec3(0.35, 0.08, 1.0), vec3(1.0, 0.45, 0.9), (1.0 - smoothstep(0.35, 0.75, r)));
	c = mix(c, vec3(1.0, 0.92, 0.8), (1.0 - smoothstep(0.3, 0.45, r)));
	ALBEDO = c * v * 2.2;
	ALPHA = clamp(v, 0.0, 1.0);
}
