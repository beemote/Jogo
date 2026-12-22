// Chão destrutível: altura e estado vêm das texturas do Terreno.
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D altura : filter_nearest;
uniform sampler2D estado : filter_linear;
varying vec3 wp;
varying float cava;
float alt(ivec2 p) { return texelFetch(altura, clamp(p, ivec2(0), ivec2(240)), 0).r; }
void vertex() {
	ivec2 p = ivec2(round(VERTEX.xz + 120.0));
	float a = alt(p), l = alt(p - ivec2(1, 0)), r = alt(p + ivec2(1, 0)), t = alt(p - ivec2(0, 1)), b = alt(p + ivec2(0, 1));
	VERTEX.y = a;
	NORMAL = normalize(vec3(l - r, 2.0, t - b));
	cava = clamp((l + r + t + b) * 0.25 - a, -0.5, 0.5);
	wp = VERTEX;
}
void fragment() {
	float g = texture(ruido, wp.xz * 0.013).r;
	float m = texture(ruido, wp.xz * 0.11).r;
	float f = texture(ruido, wp.xz * 0.6).r;
	vec4 e = texture(estado, (wp.xz + 120.5) / 241.0);
	vec3 verde = mix(vec3(0.07, 0.2, 0.025), vec3(0.17, 0.33, 0.045), smoothstep(0.25, 0.75, g * 0.7 + m * 0.3)) * (0.8 + f * 0.4);
	float camada = texture(ruido, vec2(wp.x * 0.02 + wp.z * 0.02, wp.y * 0.35)).r;
	vec3 terra = mix(vec3(0.3, 0.17, 0.09), vec3(0.5, 0.32, 0.18), m * 0.6 + camada * 0.4) * (0.75 + f * 0.5);
	float t = smoothstep(0.42, 0.58, e.r + (m - 0.5) * 0.5 + (f - 0.5) * 0.2);
	vec3 c = mix(verde, terra, t);
	c = mix(c, vec3(0.035, 0.028, 0.025) * (0.6 + f), smoothstep(0.35, 0.65, e.g + (f - 0.5) * 0.4) * 0.92);
	c = mix(c, mix(vec3(0.62, 0.82, 0.95), vec3(0.93, 0.98, 1.0), f), smoothstep(0.3, 0.6, e.b + (m - 0.5) * 0.3) * 0.95);
	ALBEDO = c * (1.0 - cava * 0.7);
	ROUGHNESS = 1.0;
}
