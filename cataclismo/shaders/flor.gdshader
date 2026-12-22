// Flores: cor pintada no vértice; seguem o chão, queimam e congelam como a grama.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 tom;
uniform sampler2D altura : filter_nearest;
uniform sampler2D estado : filter_linear;
float chao(vec2 p) {
	p = clamp(p + 120.0, vec2(0.0), vec2(239.99));
	ivec2 i = ivec2(p);
	vec2 f = fract(p);
	return mix(mix(texelFetch(altura, i, 0).r, texelFetch(altura, i + ivec2(1, 0), 0).r, f.x),
		mix(texelFetch(altura, i + ivec2(0, 1), 0).r, texelFetch(altura, i + ivec2(1, 1), 0).r, f.x), f.y);
}
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec4 e = textureLod(estado, (wp.xz + 120.5) / 241.0, 0.0);
	float q = smoothstep(0.3, 0.6, e.g);
	tom = mix(mix(COLOR.rgb, vec3(0.05, 0.035, 0.03), q), vec3(0.7, 0.9, 1.0), smoothstep(0.3, 0.6, e.b) * 0.7);
	float d = distance(wp, (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	VERTEX *= (1.0 - smoothstep(38.0, 52.0, d)) * (1.0 - smoothstep(0.55, 0.75, e.r)) * mix(1.0, 0.45, q);
	VERTEX.x += sin(TIME * 1.5 + wp.x * 0.22 + wp.z * 0.16) * 0.14 * VERTEX.y;
	VERTEX.y += (chao(wp.xz) - 0.04 - wp.y) / length(MODEL_MATRIX[1].xyz);
}
void fragment() { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); BACKLIGHT = tom * 0.4; ALBEDO = tom * 1.15; ROUGHNESS = 1.0; }
