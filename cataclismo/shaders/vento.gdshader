// Lâmina de vento em meia-lua.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float alfa = 1.0;
void fragment() {
	float r = 0.6 + 0.4 * sin(UV.x * 30.0 + UV.y * 9.0 - TIME * 30.0);
	ALBEDO = mix(vec3(0.75, 0.95, 1.0), vec3(1.0), 1.0 - UV.y);
	ALPHA = alfa * smoothstep(0.0, 0.15, UV.x) * (1.0 - smoothstep(0.85, 1.0, UV.x)) * mix(1.0, 0.0, UV.y) * (0.65 + 0.35 * r);
}
