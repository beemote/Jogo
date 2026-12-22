// Esfera de fogo/lava com superfície fervendo.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float rocha = 0.0; // 0 = fogo puro, 1 = pedra com rachaduras de lava
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	float n = textureLod(ruido, normalize(VERTEX).xy * 0.5 + (rocha > 0.5 ? 0.0 : TIME * 0.6), 0.0).r;
	VERTEX += NORMAL * (n - 0.45) * length(VERTEX) * 0.55;
}
void fragment() {
	vec3 q = normalize(lp);
	float t = TIME * (rocha > 0.5 ? 0.05 : 0.7);
	float n = texture(ruido, q.xy * 0.55 + t).r * 0.6 + texture(ruido, q.zy * 1.1 - t).r * 0.4;
	vec3 fogo = mix(vec3(0.95, 0.2, 0.01), vec3(1.0, 0.65, 0.1), smoothstep(0.35, 0.5, n));
	fogo = mix(fogo, vec3(1.0, 0.96, 0.65), smoothstep(0.55, 0.66, n));
	float r = (1.0 - smoothstep(0.01, 0.045, abs(n - 0.5)));
	vec3 pedra = mix(vec3(0.06, 0.035, 0.03), vec3(0.16, 0.09, 0.07), n) + vec3(1.6, 0.5, 0.06) * r;
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(fogo * 1.3, pedra + vec3(1.2, 0.35, 0.04) * borda, rocha);
}
