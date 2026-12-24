shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Personagens e criaturas esculpidos: cor (alfa = 1 - brilho próprio), relevo e ORM (sombra, aspereza, metal).
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rel : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 geral : source_color = vec3(1.0);
uniform vec3 tinta : source_color = vec3(1.0);
uniform float forca_tinta = 0.0; // nível do item: puxa o metal para a cor
uniform float relevo = 1.0;
uniform float clarao = 0.0;
uniform float some = 0.0;
uniform vec4 estado : source_color = vec4(0.0);
uniform vec3 brasa : source_color = vec3(1.0);
uniform float forca_brilho = 4.0;
uniform float ritmo = 1.5;
uniform float vulto = 0.0; // 1 = luz de cena só do personagem (chave + contorno): descola do chão sem clarear o mapa
void fragment() {
	vec4 t = texture(cor, UV);
	vec3 m = texture(orm, UV).rgb;
	vec3 c = t.rgb * geral;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, tinta * (0.1 + 1.6 * l), m.b * forca_tinta);
	float r = fract(sin(dot(floor(UV * 90.0), vec2(12.98, 78.2))) * 43758.5);
	if (some > 0.0 && r < some) discard;
	c = mix(c, estado.rgb * (0.3 + 1.6 * l), estado.a);
	float b = clamp((1.0 - t.a) * 1.33, 0.0, 1.0);
	ALBEDO = c * (1.0 - b);
	NORMAL_MAP = texture(rel, UV).xyz;
	NORMAL_MAP_DEPTH = relevo;
	AO = m.r;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = m.g;
	METALLIC = m.b * 0.82;
	SPECULAR = 0.45;
	EMISSION = t.rgb * brasa * b * forca_brilho * (0.85 + 0.15 * sin(TIME * ritmo + UV.x * 7.0)) + vec3(clarao) + vec3(1.0, 0.45, 0.1) * step(r, some + 0.08) * step(0.001, some);
	vec3 nm = texture(rel, UV).xyz * 2.0 - 1.0;
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL * max(nm.z, 0.05));
	float chave = max(dot(n, normalize(vec3(0.35, 0.62, 0.70))), 0.0);
	float borda = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0) * clamp(n.y * 0.6 + 0.55, 0.0, 1.0);
	EMISSION += vulto * m.r * (ALBEDO * (0.05 + 0.40 * chave * chave * vec3(1.0, 0.96, 0.9)) + borda * (0.05 + 0.30 * ALBEDO) * vec3(1.0, 0.82, 0.62));
}
