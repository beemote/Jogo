shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform vec3 jogador_pos;
global uniform float vento_t;
uniform float balanco = 1.0;
uniform float fura = 0.0;
global uniform vec3 tom;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float f = clamp(VERTEX.y, 0.0, 1.2);
	float s = sin(vento_t * 2.1 + w.x * 0.6 + w.z * 0.45) + 0.4 * sin(vento_t * 5.0 + w.x * 2.0);
	vec2 e = w.xz - jogador_pos.xz;
	float d = length(e);
	if (fura > 0.5) { d = 9.0; f = clamp(VERTEX.y * 0.35, 0.0, 1.6); }
	vec2 emp = normalize(e + 0.001) * smoothstep(0.95, 0.1, d) * 0.45 * f;
	vec3 mv = vec3(s * f * balanco * 0.07 + emp.x, -length(emp) * 0.4, s * f * balanco * 0.05 + emp.y);
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * mv);
	NORMAL = normalize(mix(NORMAL, inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0), fura > 0.5 ? 0.25 : 0.75));
}
void fragment() {
	if (fura > 0.5) {
		vec3 p = (VIEW_MATRIX * vec4(jogador_pos + vec3(0.0, 0.9, 0.0), 1.0)).xyz;
		if (VERTEX.z > p.z + 1.4) {
			float d = length((VERTEX.xy / -VERTEX.z - p.xy / -p.z) * vec2(1.0, 0.85)) * -p.z;
			ivec2 q = ivec2(FRAGCOORD.xy) % 4;
			float m[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);
			if (smoothstep(1.2, 3.0, d) * 0.92 + 0.08 < m[q.x + q.y * 4]) discard;
		}
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, fura > 0.5 ? 0.15 : 0.6));
	vec3 c = pow(COLOR.rgb, vec3(0.62)) * 0.92;
	if (fura < 0.5) c *= tom;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.94, 1.0, 1.04), c, 0.58) * (fura < 0.5 ? 0.27 : 0.55);
	ALBEDO = c;
	EMISSION = c * clamp(1.0 - UV.y, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
