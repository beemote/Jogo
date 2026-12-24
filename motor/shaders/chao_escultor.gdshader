shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Chão em camadas: cor do vértice R = lajes, G = grama seca, B = mancha (sangue/umidade). A altura decide quem aparece na emenda.
uniform sampler2D a_cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D a_rel : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D a_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D b_cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D b_rel : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D b_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D c_cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D c_rel : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D c_orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float ladrilho = 4.0;
uniform vec3 geral : source_color = vec3(1.0);
varying vec3 w;
void vertex() { w = VERTEX; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); NORMAL = normalize(NORMAL); }
void fragment() {
	vec2 u = w.xz / ladrilho; vec2 v = vec2(u.x * 0.8 + u.y * 0.6, -u.x * 0.6 + u.y * 0.8) * 1.13;
	vec3 oa = texture(a_orm, u).rgb; vec3 ob = texture(b_orm, v).rgb; vec3 oc = texture(c_orm, v * 1.31).rgb;
	float ka = COLOR.r * 1.6 - 0.8 + oa.b * 0.7; float kb = ob.b * 0.7; float kc = COLOR.g * 1.6 - 0.8 + oc.b * 0.5;
	float m = max(ka, max(kb, kc)) - 0.16; vec3 p = max(vec3(ka, kb, kc) - m, 0.0); p /= p.x + p.y + p.z;
	vec3 c = texture(a_cor, u).rgb * p.x + texture(b_cor, v).rgb * p.y + texture(c_cor, v * 1.31).rgb * p.z;
	float g = texture(b_orm, u * 0.11).b; c *= mix(0.72, 1.22, g);
	vec3 o = oa * p.x + ob * p.y + oc * p.z;
	float s = smoothstep(0.35, 0.75, COLOR.b * 1.3 - o.b * 0.35 + (texture(b_orm, u * 1.7).b - 0.5) * 0.9);
	c = mix(c, vec3(0.055, 0.006, 0.005) + c * vec3(0.10, 0.02, 0.02), s * 0.92);
	ALBEDO = c * geral; ROUGHNESS = mix(o.g, 0.34, s); SPECULAR = 0.4; AO = o.r; AO_LIGHT_AFFECT = 0.35;
	NORMAL_MAP = texture(a_rel, u).xyz * p.x + texture(b_rel, v).xyz * p.y + texture(c_rel, v * 1.31).xyz * p.z; NORMAL_MAP_DEPTH = mix(1.25, 0.5, s);
}
