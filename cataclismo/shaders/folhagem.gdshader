// Copas fofas: cartões de folhas com normal esférica.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D folhas : filter_linear_mipmap;
uniform vec3 escuro : source_color = vec3(0.1, 0.3, 0.07);
uniform vec3 claro : source_color = vec3(0.45, 0.7, 0.15);
uniform float queima = 0.0;
varying vec3 nv;
varying vec3 lp;
varying float luz;
void vertex() {
	lp = VERTEX;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += vec3(sin(TIME * 1.4 + wp.x * 0.5), sin(TIME * 1.9 + wp.z * 0.7) * 0.6, cos(TIME * 1.2 + wp.y * 0.5)) * 0.05;
	nv = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	luz = COLOR.r;
}
void fragment() {
	vec4 t = texture(folhas, UV);
	float sorte = fract(sin(dot(floor(lp * 6.0), vec3(12.99, 78.2, 37.7))) * 43758.5);
	ALPHA = t.a * step(queima * 1.02, sorte + 0.02);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = nv;
	ALBEDO = mix(escuro, claro, clamp(luz * 0.8 + t.r * 0.45 - 0.2, 0.0, 1.0));
	ALBEDO = mix(ALBEDO, vec3(0.05, 0.03, 0.02), smoothstep(0.0, 0.5, queima));
	EMISSION = vec3(1.0, 0.3, 0.03) * (1.0 - smoothstep(0.0, 0.25, sorte - queima)) * step(0.001, queima) * 1.5;
	BACKLIGHT = claro * 0.3 * (1.0 - queima);
	ROUGHNESS = 1.0;
}
