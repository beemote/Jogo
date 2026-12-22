// Funil do tornado: faixas de vento e poeira girando.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never, specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float alfa = 1.0;
uniform float vel = 1.0;
void vertex() {
	float h = UV.y;
	VERTEX.x += sin(TIME * 2.0 + h * 5.0) * h * 0.05;
	VERTEX.z += cos(TIME * 1.6 + h * 4.0) * h * 0.05;
}
void fragment() {
	float n = texture(ruido, vec2(UV.x * 2.0 + TIME * 0.7 * vel + UV.y * 1.2, UV.y * 1.3 - TIME * 0.15)).r;
	float n2 = texture(ruido, vec2(UV.x * 4.0 + TIME * 1.1 * vel + UV.y * 2.5, UV.y * 3.0)).r;
	float v = smoothstep(0.36, 0.62, n * 0.65 + n2 * 0.35);
	ALBEDO = mix(vec3(0.33, 0.34, 0.37), vec3(0.8, 0.82, 0.85), n2);
	ROUGHNESS = 1.0;
	ALPHA = v * alfa * 0.8 * (1.0 - smoothstep(0.8, 1.0, UV.y)) * smoothstep(0.0, 0.04, UV.y);
}
