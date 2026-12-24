shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
uniform sampler2D altura : filter_linear, repeat_disable;
uniform sampler2D mapa0 : filter_linear, repeat_disable;
uniform sampler2D mapa1 : filter_linear, repeat_disable;
uniform sampler2DArray chao : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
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
}
void fragment() {
	vec2 uv = (pos + lado * 0.5) / lado;
	vec3 rr = texture(ruido, pos / 11.0).rgb;
	vec2 torto = (rr.xy - 0.5) * 1.1 / lado;
	vec4 a = texture(mapa0, uv + torto);
	vec4 b = texture(mapa1, uv + torto);
	float w[8] = float[](a.r, a.g, a.b, a.a, b.r, b.g, b.b, b.a);
	float esc[8] = float[](0.17, 0.20, 0.16, 0.24, 0.13, 0.12, 0.15, 0.19);
	vec2 dx = dFdx(pos), dy = dFdy(pos);
	vec3 c = vec3(0.0);
	float s = 0.0;
	for (int i = 0; i < 8; i++) {
		if (w[i] > 0.03) {
			vec3 t = textureGrad(chao, vec3(pos * esc[i], float(i)), dx * esc[i], dy * esc[i]).rgb;
			float p = w[i] * w[i] * (0.12 + dot(t, vec3(0.6, 1.0, 0.4)));
			p *= p;
			c += t * p;
			s += p;
		}
	}
	c /= max(s, 1e-5);
	vec3 m = texture(ruido, pos / 95.0).rgb;
	c *= 0.80 + 0.40 * m.r;
	c = mix(c, c * vec3(1.10, 1.0, 0.82), smoothstep(0.45, 0.8, m.g) * 0.5);
	c *= tom;
	float cz = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(cz) * vec3(0.94, 0.98, 1.08), c, 0.52);
	c = c * 0.36 * (0.80 + 0.55 * smoothstep(0.05, 0.42, cz));
	float molhado = smoothstep(agua + 0.38, agua + 0.02, alt);
	c *= mix(vec3(1.0), vec3(0.62, 0.60, 0.58), molhado);
	float fundo = smoothstep(agua, agua - 2.0, alt);
	c = mix(c, vec3(0.05, 0.16, 0.17), fundo * 0.75);
	float cau = texture(ruido, pos / 5.0 + vento_t * 0.02).g * texture(ruido, pos / 4.1 - vento_t * 0.025).b;
	c += vec3(0.5, 0.7, 0.6) * smoothstep(0.30, 0.42, cau) * 0.22 * step(alt, agua) * (1.0 - fundo);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
