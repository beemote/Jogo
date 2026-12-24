// rampa de calor comum às magias: escuro -> cor -> miolo -> branco
uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.1);
uniform vec3 miolo : source_color = vec3(1.0, 0.94, 0.7);
vec3 rampa(float h) {
	vec3 e = cor * cor * 0.50 + vec3(0.02, 0.0, 0.0);
	vec3 c = mix(e * 0.25, e, smoothstep(0.0, 0.25, h));
	c = mix(c, cor * 1.05, smoothstep(0.20, 0.55, h));
	c = mix(c, mix(cor, miolo, 0.38) * 1.15, smoothstep(0.55, 0.84, h));
	return mix(c, miolo * 1.35, smoothstep(0.84, 1.0, h));
}
