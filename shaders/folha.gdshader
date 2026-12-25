shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Cartões de folha, capim e flor: a forma vem do atlas, a cor do vértice, o balanço do alfa do vértice.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
global uniform vec3 jogador_pos;
global uniform float vento_t;
global uniform vec3 tom;
uniform float fura = 0.0;
uniform float rasteira = 0.0; // capim e flor: dobra quando se pisa
uniform vec3 tinta : source_color = vec3(1.0);
varying vec3 cv;
varying vec3 nv; // normal própria: o motor vira a do verso do cartão e escurecia metade das folhas
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float raj = 0.6 + 0.4 * sin(vento_t * 0.7 - w.x * 0.22 - w.z * 0.16);
	vec3 mv = vec3(sin(vento_t * 1.9 + w.x * 0.9 + w.z * 0.7) * 0.6 + 0.7 * raj, sin(vento_t * 2.7 + w.x * 2.0) * 0.18, cos(vento_t * 1.6 + w.z * 1.1) * 0.4) * COLOR.a * mix(0.055, 0.075, rasteira);
	if (rasteira > 0.5) {
		vec2 e = w.xz - jogador_pos.xz;
		float f = smoothstep(0.95, 0.1, length(e)) * COLOR.a * 0.42;
		mv += vec3(normalize(e + 0.001) * f, -f * 0.5).xzy;
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * mv;
	cv = COLOR.rgb;
	nv = mat3(VIEW_MATRIX) * normalize(mat3(MODEL_MATRIX) * NORMAL);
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
	vec4 t = texture(atlas, UV);
	if (t.a < 0.42) discard;
	NORMAL = normalize(mix(nv, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, mix(0.50, 0.85, rasteira)));
	vec3 c = t.rgb * cv * cv * tinta * mix(2.0, 1.30, rasteira);
	c *= mix(vec3(1.0), tom, 0.7);
	ALBEDO = c;
	BACKLIGHT = c * 0.45;
	EMISSION = c * tom * 0.14; // lado da sombra não vira mancha preta
	ROUGHNESS = 1.0;
}
