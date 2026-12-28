shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Gente e criaturas do escultor. cor = RGB; det = relevo xy + aspereza.
// Vértice: R metal, G sombra, B brilho próprio, A = 1 pele, 0..0.45 parte que muda com o nível.
uniform sampler2D cor : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D det : filter_linear_mipmap, repeat_disable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 pele = vec3(1.0);
uniform vec3 geral = vec3(1.0);
uniform vec3 brilho = vec3(1.0);
uniform float clarao = 0.0;
uniform float some = 0.0;
uniform vec4 estado : source_color = vec4(0.0);
uniform float poder = 0.0; // nível alto: o metal pulsa na cor do nível
uniform float vulto = 1.0; // luz de recorte só do personagem
uniform float frente = 0.0; // capa: o lado de fora fica na frente da armadura (metros), sem furar quando o corpo se curva
global uniform float vento_t;
global uniform float noite;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 q = PROJECTION_MATRIX * v;
	vec3 para = normalize(-v.xyz);
	float fora = PROJECTION_MATRIX[3][3] > 0.5 ? 0.0 : frente * smoothstep(0.0, 0.35, dot(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), para));
	vec4 p = PROJECTION_MATRIX * vec4(v.xyz + para * fora, 1.0);
	POSITION = vec4(q.xy, p.z / p.w * q.w, q.w);
}
void fragment() {
	vec3 c = texture(cor, UV).rgb;
	vec3 d = texture(det, UV).rgb;
	float ehpele = step(0.75, COLOR.a);
	float muda = (1.0 - ehpele) * clamp(COLOR.a * 2.0, 0.0, 1.0);
	c *= mix(geral, pele, ehpele);
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, tinta * (0.05 + 1.9 * l), muda);
	c = mix(c, estado.rgb * (0.3 + 1.6 * l), estado.a);
	float ruido = fract(sin(dot(floor(UV * 90.0), vec2(12.98, 78.2))) * 43758.5);
	if (some > 0.0 && ruido < some) discard;
	float metal = COLOR.r * smoothstep(0.92, 0.60, d.b);
	NORMAL_MAP = vec3(d.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.15;
	vec3 alb = c * (1.0 - COLOR.b) * 1.12; float mx = max(alb.r, max(alb.g, alb.b)); alb *= min(1.0, (0.56 + 0.20 * smoothstep(0.56, 1.4, mx)) / max(mx, 0.001)); // branco não estoura no sol
	ALBEDO = alb;
	ROUGHNESS = d.b;
	METALLIC = metal * 0.55;
	SPECULAR = 0.46;
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.22;
	vec3 n = normalize(NORMAL);
	float borda = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.4);
	float alto = clamp((INV_VIEW_MATRIX * vec4(n, 0.0)).y * 0.6 + 0.4, 0.0, 1.0);
	EMISSION = c * c * brilho * COLOR.b * (2.6 + 0.5 * sin(vento_t * 2.4 + UV.x * 7.0)) + vulto * (c * 0.14 + (c * 0.9 + vec3(0.05, 0.042, 0.03)) * borda * alto * COLOR.g) + poder * tinta * (muda * l * (0.7 + 0.3 * sin(vento_t * 1.8 + UV.y * 9.0)) + borda * 0.55 * (1.0 - ehpele)) + vec3(clarao) + vec3(1.0, 0.45, 0.1) * step(ruido, some + 0.08) * step(0.001, some);
}
