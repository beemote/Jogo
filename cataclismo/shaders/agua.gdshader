// Água da enchente: superfície vem da simulação (duas amostras no tempo, misturadas).
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D dados : filter_nearest;
uniform float mistura = 0.0;
varying float fundo;
varying float gelo;
varying vec3 wp;
vec2 cel(ivec2 i) { vec4 d = texelFetch(dados, clamp(i, ivec2(0), ivec2(75)), 0); return mix(d.rg, d.ba, mistura); }
vec2 le(vec2 p) {
	p = p / 2.0 + 37.5;
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	return mix(mix(cel(i), cel(i + ivec2(1, 0)), f.x), mix(cel(i + ivec2(0, 1)), cel(i + ivec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec2 d = le(VERTEX.xz);
	gelo = step(d.y, -0.02);
	fundo = abs(d.y);
	float o = (sin(VERTEX.x * 0.7 + TIME * 2.1) + sin(VERTEX.z * 0.9 - TIME * 1.7)) * 0.07 * min(fundo, 1.0) * (1.0 - gelo);
	VERTEX.y = d.x + o;
	vec2 a = le(VERTEX.xz + vec2(1.0, 0.0)), b = le(VERTEX.xz + vec2(0.0, 1.0));
	NORMAL = normalize(vec3(d.x - a.x, 1.0, d.x - b.x));
	wp = VERTEX;
}
void fragment() {
	if (fundo < 0.05) { discard; }
	float n = texture(ruido, wp.xz * 0.09 + TIME * 0.03).r, n2 = texture(ruido, wp.xz * 0.14 - TIME * 0.045).r;
	float espuma = (1.0 - smoothstep(0.02, 0.045, abs(n - n2))) * 0.55 + (1.0 - smoothstep(0.05, 0.5, fundo)) * smoothstep(0.35, 0.6, n);
	vec3 c = mix(vec3(0.14, 0.52, 0.62), vec3(0.02, 0.16, 0.36), smoothstep(0.2, 3.5, fundo));
	c = mix(c, vec3(0.92, 0.98, 1.0), clamp(espuma, 0.0, 1.0));
	vec3 g = mix(vec3(0.55, 0.8, 0.95), vec3(0.95), (1.0 - smoothstep(0.0, 0.05, abs(n - 0.5))));
	ALBEDO = mix(c, g, gelo);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((n - 0.5) * 0.5, 0.0, (n2 - 0.5) * 0.5, 0.0)).xyz * (1.0 - gelo));
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	ALPHA = mix(clamp(0.45 + fundo * 0.35 + espuma, 0.0, 0.93), 0.96, gelo);
}
