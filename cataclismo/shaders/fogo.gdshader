// Corpo da fênix: fogo vivo correndo da cabeça para a cauda, asas batendo.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	float asa = max(abs(VERTEX.x) - 0.3, 0.0);
	VERTEX.y += sin(TIME * 13.0 - asa * 1.2) * asa * 0.42;
	VERTEX.y += sin(TIME * 9.0 - VERTEX.z * 2.0) * 0.09 * max(VERTEX.z, 0.0);
}
void fragment() {
	float n = texture(ruido, vec2(lp.x * 0.5 + lp.y * 0.3, lp.z * 0.4 - TIME * 1.3)).r;
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float q = n * 1.2 + f * 0.25 - 0.12 * length(lp) + 0.05;
	vec3 c = mix(vec3(0.85, 0.12, 0.01), vec3(1.0, 0.42, 0.03), smoothstep(0.3, 0.36, q));
	c = mix(c, vec3(1.0, 0.76, 0.18), smoothstep(0.5, 0.56, q));
	c = mix(c, vec3(1.0, 0.97, 0.7), smoothstep(0.72, 0.8, q));
	ALBEDO = c * 1.35;
	ALPHA = step(0.12 + max(length(lp) - 1.2, 0.0) * 0.16, n);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
