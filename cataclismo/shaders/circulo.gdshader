// Círculo mágico procedural: anéis, runas e hexagrama girando.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform float giro = 0.5;
uniform float alfa = 1.0;
uniform float perto = 0.0;   // 1 = círculo pequeno do próprio mago: não esmaece

float anel(float r, float c, float w) {
	return 1.0 - smoothstep(0.0, w, abs(r - c));
}

float linha(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(0.0, w, length(pa - ba * h));
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float giro_t = TIME * giro;
	float a = atan(uv.y, uv.x) + giro_t;
	float v = anel(r, 0.97, 0.025) + anel(r, 0.88, 0.014) + anel(r, 0.6, 0.014) + anel(r, 0.28, 0.012);
	float runa = step(0.45, fract(a * 16.0 / 6.2831)) * step(0.3, fract(a * 61.0 / 6.2831));
	v += runa * step(0.9, r) * step(r, 0.955) * 0.9;
	float runa2 = step(0.6, fract(-a * 9.0 / 6.2831 + 0.2));
	v += runa2 * step(0.63, r) * step(r, 0.68) * 0.6;
	for (int i = 0; i < 6; i++) {
		float ang = float(i) * 1.0472 - giro_t * 0.7;
		vec2 p1 = vec2(cos(ang), sin(ang)) * 0.88;
		vec2 p2 = vec2(cos(ang + 2.0944), sin(ang + 2.0944)) * 0.88;
		v += linha(uv, p1, p2, 0.014) * 0.9;
	}
	v += (1.0 - smoothstep(0.0, 1.0, r)) * 0.15;
	v *= step(r, 1.0);
	ALBEDO = cor.rgb * v * 2.2;
	ALPHA = clamp(v, 0.0, 1.0) * alfa * smoothstep(1.0, 7.0, length(VERTEX) + 5.0 * perto);   // linha colada na câmera some
}
