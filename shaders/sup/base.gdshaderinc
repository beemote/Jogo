// peças comuns das habilidades supremas. Tudo depende só de "t": o mesmo t desenha sempre o mesmo quadro.
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float t = 0.0;
uniform float alfa = 1.0;
uniform float forca = 1.0;
uniform float opaco = 0.0;
uniform vec3 c0 : source_color = vec3(0.2, 0.03, 0.02);
uniform vec3 c1 : source_color = vec3(0.6, 0.05, 0.05);
uniform vec3 c2 : source_color = vec3(0.95, 0.3, 0.12);
uniform vec3 c3 : source_color = vec3(1.0, 0.95, 0.6);
float ss(float a, float b, float x) { float k = clamp((x - a) / (b - a), 0.0, 1.0); return k * k * (3.0 - 2.0 * k); }   // aceita a > b, que no smoothstep comum varia de aparelho para aparelho
vec4 n4(vec2 u) { return textureLod(ruido, u, 0.0); }
vec3 ramp(float h) {
	vec3 c = c0 * ss(0.0, 0.16, h);
	c = mix(c, c1, ss(0.10, 0.38, h));
	c = mix(c, c2, ss(0.34, 0.66, h));
	c = mix(c, c3, ss(0.62, 1.0, h));
	return c * (1.0 + 0.6 * max(h - 1.0, 0.0));
}
float h1(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
