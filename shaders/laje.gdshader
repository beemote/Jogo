shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Piso das masmorras: laje do chão do mundo (camada 3) em coordenada de mundo, com terra nas juntas, musgo nos cantos e poças.
uniform sampler2DArray cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray rel : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 musgo : source_color = vec3(0.20, 0.24, 0.12);
varying vec2 p;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; p = w.xz;
	if (abs(NORMAL.y) > 0.5) { TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
	else { p = vec2(w.x + w.z, w.y); TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); BINORMAL = vec3(0.0, 1.0, 0.0); }
}
void fragment() {
	vec2 q = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * 0.21;
	vec4 c = texture(cor, vec3(q, 3.0)); vec3 r = texture(rel, vec3(q, 3.0)).rgb;
	vec3 a = texture(ruido, p / 17.0).rgb; float b = texture(ruido, p / 5.3).g;
	vec3 k = c.rgb * (0.62 + 0.42 * a.r) * (0.80 + 0.36 * b);
	k *= 0.45 + 0.65 * smoothstep(0.10, 0.62, c.a);
	float m = smoothstep(0.52, 0.78, a.g + (0.42 - c.a) * 0.45 + (b - 0.5) * 0.35);
	k = mix(k, musgo * (0.35 + 0.9 * b), m * 0.72);
	float u = smoothstep(0.56, 0.74, a.b + (0.5 - c.a) * 0.30);
	ALBEDO = k * tinta * mix(1.0, 0.62, u);
	ROUGHNESS = mix(clamp(r.b, 0.45, 1.0), 0.24, u); SPECULAR = 0.42;
	NORMAL_MAP = vec3(mix(r.rg, vec2(0.5), u * 0.7), 1.0); NORMAL_MAP_DEPTH = 1.2;
}
