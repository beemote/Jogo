// Copa de árvore: some INTEIRA quando fica entre a câmera e o herói, colada na câmera ou com o pé abaixo da tela (copa solta parece folha no chão).
uniform vec2 copa = vec2(4.0, 2.0); // altura do meio e raio
varying float some;   // copa e galhos altos
varying float some_t; // árvore toda
float copa_tela(vec3 raiz, mat4 ver, mat4 proj) { vec4 r = proj * (ver * vec4(raiz, 1.0)); return r.w > 0.1 ? smoothstep(-0.98, -0.80, r.y / r.w) : 0.0; }
vec2 copa_some(vec3 raiz, float e, vec3 heroi, vec3 olho) { // x = não cobre o herói; y = longe da câmera
	vec3 c = raiz + vec3(0.0, copa.x * e, 0.0) - heroi - vec3(0.0, 0.9, 0.0); vec3 k = olho - heroi - vec3(0.0, 0.9, 0.0);
	float s = clamp(dot(c, k) / dot(k, k), 0.0, 1.0); return vec2(smoothstep(copa.y * e + 0.35, copa.y * e + 0.60, length(c - k * s)), smoothstep(0.66, 0.54, s));
}
bool copa_fora(float v, vec2 f) { ivec2 g = ivec2(f) % 4; float m[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34); return v < 0.999 && v <= m[g.x + g.y * 4]; }
