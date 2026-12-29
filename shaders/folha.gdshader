shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Cartões de folha, capim e flor: a forma vem do atlas, a cor do vértice, o balanço do alfa do vértice.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
global uniform vec3 jogador_pos;
global uniform float vento_t;
global uniform vec3 tom;
uniform float fura = 0.0;
uniform float lisa = 0.0; // folha modelada, sem recorte (o valor é a claridade)
uniform float rasteira = 0.0; // capim e flor: dobra quando se pisa
uniform vec3 tinta : source_color = vec3(1.0);
varying vec3 cv;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying float pe; // 0 no pé, 1 na ponta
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
	pe = 1.0 - COLOR.a;
	float l = dot(cv, vec3(0.3, 0.6, 0.1)); cv *= (0.20 + l * 0.62) / max(l, 0.02); // sem ramo preto
	if (rasteira > 0.5) { // o capim nasce com a cor do chão onde está
		vec3 m = textureLod(ruido, w.xz / 95.0, 0.0).rgb; float k = textureLod(ruido, w.xz / 23.0, 0.0).b;
		cv *= sqrt((0.70 + 0.46 * m.r) * (0.82 + 0.34 * k)); cv = mix(cv, cv * vec3(1.10, 1.01, 0.85), smoothstep(0.40, 0.75, m.g) * 0.75); pe = COLOR.a;
	} else { // cada árvore um pouco diferente da vizinha, 
		vec2 q = floor(MODEL_MATRIX[3].xz); float z = fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); cv *= mix(vec3(0.94, 0.98, 0.92), vec3(1.10, 1.03, 0.90), z); pe = 1.0;
	}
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
	vec4 t = lisa > 0.5 ? vec4(vec3(lisa), 1.0) : texture(atlas, UV);
	if (t.a < 0.42) discard;
	NORMAL = normalize(mix(nv, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, lisa > 0.5 ? mix(0.16, 0.48, rasteira) : mix(0.50, 0.85, rasteira)));
	vec3 c = mix(vec3(0.42), t.rgb, 0.86) * cv * cv * tinta * mix(1.75, 1.75 * mix(0.66, 1.14, pe), rasteira);
	if (lisa > 0.5 && rasteira < 0.5) { // copa modelada: verde de mata, sem puxar para o limão; ipê fica com a cor dele
		c *= mix(vec3(1.0), vec3(0.60, 0.80, 0.95), smoothstep(-0.02, 0.06, cv.g - cv.r)); c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.82);
	}
	c *= mix(vec3(1.0), tom, 0.7);
	ALBEDO = c;
	EMISSION = c * tom * 0.16; // lado da sombra não vira mancha preta
	ROUGHNESS = 1.0;
}
void light() { // folha: luz que dá a volta no volume e atravessa contra o sol
	float w = clamp((dot(NORMAL, LIGHT) + 0.30) / 1.30, 0.0, 1.0);
	float t = pow(clamp(dot(VIEW, -LIGHT) * 0.5 + 0.5, 0.0, 1.0), 2.0) * 0.30 + 0.08;
	DIFFUSE_LIGHT += (vec3(w) + t * vec3(1.0, 1.05, 0.55)) * ATTENUATION * LIGHT_COLOR / PI;
}
