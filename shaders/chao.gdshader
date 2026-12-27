shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Chão do mundo: 8 camadas esculpidas (cor + altura / relevo + aspereza). A altura decide quem aparece na emenda.
uniform sampler2D altura : filter_linear, repeat_disable;
uniform sampler2D mapa0 : filter_linear, repeat_disable;
uniform sampler2D mapa1 : filter_linear, repeat_disable;
uniform sampler2DArray cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray rel : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D contato : filter_linear, repeat_disable, hint_default_white;
uniform float agua = 0.35;
uniform float lado = 640.0;
global uniform vec3 tom;
global uniform float vento_t;
varying vec2 pos;
varying float alt;
float h(vec2 p) { return texture(altura, (p + lado * 0.5 + 0.5) / (lado + 1.0)).r; }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pos = w.xz;
	alt = h(pos);
	VERTEX.y = alt;
	NORMAL = normalize(vec3(h(pos - vec2(1.0, 0.0)) - h(pos + vec2(1.0, 0.0)), 2.0, h(pos - vec2(0.0, 1.0)) - h(pos + vec2(0.0, 1.0))));
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(TANGENT, NORMAL));
}
void fragment() {
	vec2 uv = (pos + lado * 0.5) / lado;
	vec3 rr = texture(ruido, pos / 11.0).rgb;
	vec2 torto = (rr.xy - 0.5) * 1.3 / lado;
	vec4 a = texture(mapa0, uv + torto);
	vec4 b = texture(mapa1, uv + torto);
	float w[8] = float[](a.r, a.g, a.b, a.a, b.r, b.g, b.b, b.a);
	vec2 q = pos * 0.25;
	vec2 dx = dFdx(q), dy = dFdy(q);
	// duas camadas mais fortes: é o que o olho vê, e metade do custo
	int i1 = 0; int i2 = 1; float w1 = -1.0; float w2 = -1.0;
	for (int i = 0; i < 8; i++) { if (w[i] > w1) { w2 = w1; i2 = i1; w1 = w[i]; i1 = i; } else if (w[i] > w2) { w2 = w[i]; i2 = i; } }
	vec4 c1 = textureGrad(cor, vec3(q, float(i1)), dx, dy);
	vec3 r1 = textureGrad(rel, vec3(q, float(i1)), dx, dy).rgb;
	if (w2 > 0.04) {
		vec4 c2 = textureGrad(cor, vec3(q, float(i2)), dx, dy);
		vec3 r2 = textureGrad(rel, vec3(q, float(i2)), dx, dy).rgb;
		float d = (w1 - w2) * 1.5 + (c1.a - c2.a) * 0.75;
		float m = smoothstep(-0.10, 0.10, d) ; m = mix(m, 1.0, smoothstep(0.10, 0.04, w2));
		c1 = mix(c2, c1, m); r1 = mix(r2, r1, m);
	}
	vec3 c = c1.rgb;
	vec3 m = texture(ruido, pos / 95.0).rgb;
	float k = texture(ruido, pos / 23.0).b;
	c *= (0.70 + 0.46 * m.r) * (0.82 + 0.34 * k); // mesma conta do capim em folha.gdshader: tufo e chão mudam juntos
	c = mix(c, c * vec3(1.20, 1.02, 0.72), smoothstep(0.40, 0.75, m.g) * 0.75);
	c *= mix(vec3(1.0), vec3(0.50, 0.50, 0.40), a.r); c *= mix(vec3(1.0), vec3(1.40, 1.45, 1.15), b.a * (1.0 - a.r));
	c *= 0.78 + 0.44 * smoothstep(0.15, 0.75, c1.a); // o fundo de cada folha, grão e pedra fica na sombra
	c *= mix(1.0, 0.66 + 0.16 * m.b, a.a); // calçada
	c *= tom; c *= 0.15 + 0.85 * texture(contato, uv + torto * 0.35).r;
	float neve = b.g;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.90) * mix(1.0, 0.46, neve);
	float asp = r1.b;
	float molhado = smoothstep(agua + 0.55, agua + 0.02, alt + (c1.a - 0.5) * 0.25);
	c *= mix(1.0, 0.45, molhado); asp = mix(asp, 0.30, molhado);
	float fundo = smoothstep(agua, agua - 2.0, alt);
	c = mix(c, vec3(0.012, 0.030, 0.030), fundo * 0.85);
	float cau = texture(ruido, pos / 5.0 + vento_t * 0.02).g * texture(ruido, pos / 4.1 - vento_t * 0.025).b;
	c += vec3(0.20, 0.28, 0.24) * smoothstep(0.30, 0.42, cau) * 0.16 * step(alt, agua) * (1.0 - fundo);
	ALBEDO = c;
	ROUGHNESS = clamp(asp, 0.18, 1.0);
	SPECULAR = 0.4;
	NORMAL_MAP = vec3(r1.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.15;
}
