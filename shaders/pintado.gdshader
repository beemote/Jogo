shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Modelos com a pintura nos vértices. UV.x = metal, 1-UV.y = brilho próprio, UV2.x = parte que muda de cor com o nível.
global uniform vec3 jogador_pos;
global uniform float vento_t;
global uniform float noite;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float balanco = 0.0;
uniform float fura = 0.0;
global uniform vec3 telha;
uniform float telhado = 0.0;
uniform float brilho_noite = 0.0;
uniform float clarao = 0.0;
uniform float cena = 0.0;
uniform vec4 estado : source_color = vec4(0.0);
varying float dentro;
void vertex() {
	if (balanco > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float f = clamp(VERTEX.y * 0.35, 0.0, 1.6);
		float s = sin(vento_t * 1.7 + w.x * 0.35 + w.z * 0.27) + 0.45 * sin(vento_t * 4.1 + w.x * 1.3 + VERTEX.y * 2.0);
		VERTEX.x += s * f * balanco * 0.07;
		VERTEX.z += s * f * balanco * 0.04;
	}
}
void fragment() {
	if (fura > 0.5) {
		vec3 p = (VIEW_MATRIX * vec4(jogador_pos + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
		if (VERTEX.z > p.z + 1.4) {
			float d = length((VERTEX.xy / -VERTEX.z - p.xy / -p.z) * vec2(1.0, 0.85)) * -p.z;
			float a = smoothstep(1.2, 3.0, d) * 0.92 + 0.08;
			ivec2 q = ivec2(FRAGCOORD.xy) % 4;
			float m[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);
			if (a < m[q.x + q.y * 4]) discard;
		}
	}
	vec3 c = pow(COLOR.rgb, vec3(0.62)) * 0.92;
	if (balanco > 0.0) {
		c = pow(c, vec3(0.80)) * 0.88;
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.42));
	}
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, tinta * (0.35 + 1.5 * l), clamp(UV2.x, 0.0, 1.0));
	if (telhado > 0.5 && dot(telha, vec3(1.0)) < 2.95) { float v = smoothstep(1.35, 1.7, c.r / max(c.g, 0.01)) * smoothstep(1.4, 1.8, c.r / max(c.b, 0.01)) * step(0.12, c.r); c = mix(c, telha * (0.25 + 1.55 * l), v); }
	if (fura > 0.5 || balanco > 0.0 || cena > 0.5) c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.96, 0.99, 1.05), c, balanco > 0.0 ? 0.62 : 0.72) * (balanco > 0.0 ? 0.52 : 0.48);
	float metal = clamp(UV.x, 0.0, 1.0);
	float br = clamp(1.0 - UV.y, 0.0, 1.0);
	c = mix(c, estado.rgb * (0.5 + l), estado.a);
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.42, metal);
	METALLIC = metal * 0.35;
	SPECULAR = 0.3 + 0.4 * metal;
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * br * mix(1.0, 0.55 + 1.6 * noite, brilho_noite) + c * borda * 0.16 * (1.0 - noite * 0.6) + vec3(clarao);
}
