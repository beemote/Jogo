// Baforada de explosão em tons chapados: nasce branca, vira fogo e termina em fumaça que se desfaz.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float t = 0.0;
uniform vec3 quente : source_color = vec3(1.0, 0.5, 0.06);
uniform vec3 frio : source_color = vec3(0.13, 0.11, 0.12);
varying vec3 lp;
varying float oc;
void vertex() {
	lp = VERTEX; oc = COLOR.r;
	float n = textureLod(ruido, VERTEX.xy * 0.4 + vec2(VERTEX.z * 0.3, -TIME * 0.35), 0.0).r;
	VERTEX += NORMAL * (n - 0.45) * 0.45;
}
void fragment() {
	float n = texture(ruido, lp.xy * 0.45 + vec2(lp.z * 0.45, -TIME * 0.3)).r;
	float luz = clamp(dot(NORMAL, VIEW), 0.0, 1.0) * 0.55 + oc * 0.3 + (n - 0.5) * 1.1 + 0.15;
	float calor = luz + 0.75 - t * 2.1;
	vec3 fum = frio * (0.75 + 0.9 * smoothstep(0.35, 0.4, luz) + 0.7 * smoothstep(0.7, 0.75, luz));
	vec3 c = mix(fum, quente * vec3(0.6, 0.38, 0.45), smoothstep(0.1, 0.16, calor));
	c = mix(c, quente, smoothstep(0.32, 0.38, calor));
	c = mix(c, mix(quente, vec3(1.0, 0.9, 0.45), 0.65), smoothstep(0.62, 0.68, calor));
	c = mix(c, vec3(1.0, 0.98, 0.86), smoothstep(0.98, 1.04, calor));
	ALBEDO = c * (1.0 + 0.35 * smoothstep(0.3, 0.8, calor));
	ALPHA = step((t - 0.55) * 2.1, n * 0.9 + 0.05 + oc * 0.1);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
