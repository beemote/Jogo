// Onda gigante do Dilúvio.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float alfa = 1.0;
varying float crista;
varying vec3 lp;
void vertex() {
	crista = COLOR.r;
	lp = VERTEX;
	VERTEX.y *= 1.0 + sin(VERTEX.x * 7.0 + TIME * 3.0) * 0.05;
	VERTEX.z += sin(VERTEX.x * 11.0 + VERTEX.y * 5.0 - TIME * 5.0) * 0.012;
}
void fragment() {
	float n = texture(ruido, vec2(lp.x * 1.3, UV.y * 0.9 - TIME * 0.55)).r;
	float n2 = texture(ruido, vec2(lp.x * 3.1, UV.y * 1.6 - TIME * 0.9)).r;
	float esp = smoothstep(0.52, 0.6, n * 0.55 + n2 * 0.25 + crista * 0.55);
	vec3 c = mix(vec3(0.015, 0.14, 0.34), vec3(0.08, 0.56, 0.68), smoothstep(0.0, 0.8, UV.y));
	c = mix(c, vec3(0.2, 0.75, 0.8), (1.0 - smoothstep(0.0, 0.03, abs(n2 - 0.5))) * 0.6);
	ALBEDO = mix(c, vec3(0.95, 0.99, 1.0), esp);
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 0.12;
	ALPHA = alfa * mix(0.9, 1.0, esp);
}
