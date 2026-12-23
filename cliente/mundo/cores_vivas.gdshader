shader_type canvas_item;
// mesma conta do src/scenes/ColorFX.js: cada cor da tela troca pela cor da tabela 32×32×32
uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform sampler2D lut : filter_linear;
uniform float amt = 1.0;
const float N = 32.0;
vec3 trocar(vec3 c) {
	float b = c.b * (N - 1.0), s0 = floor(b), s1 = min(s0 + 1.0, N - 1.0);
	vec2 uv = vec2((c.r * (N - 1.0) + 0.5) / (N * N), (c.g * (N - 1.0) + 0.5) / N);
	return mix(texture(lut, uv + vec2(s0 / N, 0.0)).rgb, texture(lut, uv + vec2(s1 / N, 0.0)).rgb, b - s0);
}
void fragment() {
	vec4 c = texture(tela, SCREEN_UV);
	COLOR = vec4(mix(c.rgb, trocar(clamp(c.rgb, 0.0, 1.0)), amt), 1.0);
}
