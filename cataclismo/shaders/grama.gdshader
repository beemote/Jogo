// Tufos de grama: seguem o chão destrutível, curvam com o vento, queimam, congelam e somem ao longe.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float longe = 52.0;
varying float alt;
varying vec3 tom;
varying vec3 nv;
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
	alt = UV.y;
	tom = COLOR.rgb;
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float esc = length(MODEL_MATRIX[1].xyz);
	vec4 e = textureLod(estado, (wp.xz + 120.5) / 241.0, 0.0);
	float q = smoothstep(0.3, 0.6, e.g);
	float ge = smoothstep(0.3, 0.6, e.b);
	float d = distance(wp, (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	VERTEX *= (1.0 - smoothstep(longe * 0.7, longe, d)) * (1.0 - smoothstep(0.55, 0.75, e.r)) * mix(1.0, 0.5, q);
	tom = mix(tom, vec3(0.05, 0.035, 0.028), q);
	tom = mix(tom, vec3(0.62, 0.85, 0.98), ge * 0.85);
	float onda = sin(TIME * 1.5 + wp.x * 0.22 + wp.z * 0.16);
	float w = (onda * 0.12 + sin(TIME * 3.7 + wp.x * 1.3 + wp.z) * 0.035) * (1.0 - max(q, ge));
	VERTEX.x += w * alt * alt;
	VERTEX.z += w * 0.6 * alt * alt;
	VERTEX.y += (chao(wp.xz) - 0.04 - wp.y) / esc;
	nv = normalize((VIEW_MATRIX * vec4(0.15 * onda, 1.0, 0.1, 0.0)).xyz);
}
void fragment() {
	NORMAL = nv;
	ALBEDO = tom * mix(0.42, 1.25, alt);
	ROUGHNESS = 1.0;
	BACKLIGHT = tom * 0.25 * alt;
}
