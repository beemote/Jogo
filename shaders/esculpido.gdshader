shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Cenário e armas do escultor. cor = RGB; det = relevo xy + aspereza. Vértice: R metal, G sombra, B brilho próprio, A parte que muda de cor.
uniform sampler2D cor : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D det : filter_linear_mipmap, repeat_disable;
global uniform vec3 jogador_pos;
global uniform float noite;
global uniform vec3 telha;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float forca_tinta = 0.0; // arma: metal puxa para a cor do nível
uniform float telhado = 0.0;     // construção: telha puxa para a cor da cidade
uniform float fura = 0.0;
uniform float brilho_noite = 0.0;
uniform float clarao = 0.0;
uniform float geral = 1.0;
uniform vec4 estado : source_color = vec4(0.0);
uniform float arvore = 0.0;
#include "res://shaders/copa.gdshaderinc"
void vertex() {
	some = 1.0; some_t = 1.0;
	if (arvore > 0.5 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec3 pe = (MODEL_MATRIX * vec4(INSTANCE_CUSTOM.xyz, 1.0)).xyz; float e = INSTANCE_CUSTOM.w > 0.0 ? INSTANCE_CUSTOM.w : length(MODEL_MATRIX[1].xyz);
		vec2 q = copa_some(pe, e, jogador_pos, CAMERA_POSITION_WORLD); some_t = copa_tela(pe, VIEW_MATRIX, PROJECTION_MATRIX) * q.y; some = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - pe.y > copa.x * e * 0.52 ? q.x : 1.0;
	}
}
void fragment() {
	if (arvore > 0.5 && copa_fora(min(some, some_t), FRAGCOORD.xy)) discard;
	if (fura > 0.5) {
		vec3 p = (VIEW_MATRIX * vec4(jogador_pos + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
		if (VERTEX.z > p.z + 1.4) {
			float d = length((VERTEX.xy / -VERTEX.z - p.xy / -p.z) * vec2(1.0, 0.85)) * -p.z;
			ivec2 q = ivec2(FRAGCOORD.xy) % 4;
			float m[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);
			if (smoothstep(1.2, 3.0, d) * 0.92 + 0.08 < m[q.x + q.y * 4]) discard;
		}
	}
	vec3 c = texture(cor, UV).rgb;
	vec3 d = texture(det, UV).rgb;
	vec3 fogo = c;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, telha * l * 1.9, COLOR.a * telhado * step(dot(telha, vec3(1.0)), 2.95) * 0.72);
	c = mix(c, tinta * (0.10 + 1.7 * l), COLOR.a * forca_tinta);
	if (telhado < 0.5) c *= mix(vec3(1.0), tinta, 1.0 - forca_tinta);
	c = mix(c, estado.rgb * (0.3 + 1.6 * l), estado.a);
	float metal = COLOR.r * smoothstep(0.90, 0.62, d.b);
	c *= 1.0 - 0.34 * smoothstep(0.50, 1.0, l) * (1.0 - COLOR.b); // pedra clara não estoura no sol
	ALBEDO = c * geral * (1.0 - COLOR.b);
	NORMAL_MAP = vec3(d.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = d.b;
	METALLIC = metal * 0.80;
	SPECULAR = 0.42;
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.25;
	c = mix(fogo, c, step(0.01, forca_tinta)); // brasa e janela não pegam a cor da pedra
	EMISSION = mix(c * c * 2.2, c * (0.9 + 3.2 * noite), brilho_noite) * COLOR.b + vec3(clarao);
}
