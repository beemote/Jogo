// Lente em volta do buraco negro: entorta a tela e acende a borda.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float raio = sqrt(1.0 - f * f);
	vec3 c = texture(tela, SCREEN_UV - normalize(NORMAL.xy + 0.0001) * vec2(1.0, -1.0) * (1.0 - raio) * 0.3).rgb;
	float anel = smoothstep(0.66, 0.7, raio) * (1.0 - smoothstep(0.71, 0.82, raio));
	ALBEDO = mix(c, vec3(0.0), (1.0 - smoothstep(0.64, 0.7, raio))) + vec3(1.0, 0.75, 1.0) * anel * 1.6;
	ALPHA = (1.0 - smoothstep(0.9, 1.0, raio));
}
