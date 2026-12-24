shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Pessoas e bichos: textura pintada. Cor do vértice: R metal, G brilho, B parte que muda com o nível, A pele.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 pele : source_color = vec3(1.0);
uniform float tem_pele = 0.0;
uniform vec3 geral : source_color = vec3(1.0);
uniform float clarao = 0.0;
uniform float some = 0.0;
uniform vec4 estado : source_color = vec4(0.0);
uniform float forca_tinta = 1.0;
uniform float fendas = 0.0; // colossos: as cores vivas da pintura acendem
global uniform float vento_t;
void fragment() {
	vec3 c = texture(tex, UV).rgb * geral;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, tinta * (0.12 + 1.9 * l), clamp(COLOR.b, 0.0, 1.0) * forca_tinta);
	c = mix(c, c * pele, clamp(1.0 - COLOR.a, 0.0, 1.0) * tem_pele);
	float metal = clamp(COLOR.r, 0.0, 1.0);
	float ruido = fract(sin(dot(floor(UV * 90.0), vec2(12.98, 78.2))) * 43758.5);
	if (some > 0.0 && ruido < some) discard;
	c = mix(c, estado.rgb * (0.35 + 1.4 * l), estado.a);
	ALBEDO = c;
	ROUGHNESS = mix(0.86, 0.36, metal);
	METALLIC = metal * 0.45;
	SPECULAR = 0.35 + 0.4 * metal;
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float viva = fendas * smoothstep(0.30, 0.62, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)));
	ALBEDO *= 1.0 - viva;
	EMISSION = c * c * viva * (2.3 + 0.7 * sin(vento_t * 2.2 + UV.x * 9.0)) + c * clamp(COLOR.g, 0.0, 1.0) * 1.5 + (c * 0.55 + vec3(0.035, 0.04, 0.05)) * borda + vec3(clarao) + vec3(1.0, 0.45, 0.1) * step(ruido, some + 0.08) * step(0.001, some);
}
