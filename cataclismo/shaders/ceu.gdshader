// Céu com nuvens volumosas de ruído em camadas.
shader_type sky;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
float dens(vec2 p) {
	float v = texture(ruido, p * 0.09).r * 0.62 + texture(ruido, p * 0.27 + 0.3).r * 0.26 + texture(ruido, p * 0.8).r * 0.12;
	return smoothstep(0.52, 0.66, v);
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.6, 0.8, 0.95), vec3(0.09, 0.3, 0.75), pow(h, 0.55));
	if (EYEDIR.y > 0.015) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.18) * 1.6;
		float d = dens(p);
		float sombra = dens(p + LIGHT0_DIRECTION.xz * 0.16);
		vec3 nuvem = mix(vec3(1.0, 0.99, 0.96), vec3(0.62, 0.71, 0.86), sombra * 0.75 * d);
		c = mix(c, nuvem, d * smoothstep(0.015, 0.16, EYEDIR.y) * 0.95);
	}
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += vec3(1.0, 0.85, 0.55) * (pow(s, 900.0) * 2.0 + pow(s, 24.0) * 0.18);
	COLOR = c;
}
