// movimento de cada partícula calculado do zero a partir de t
uniform float vida = 1.0;
uniform float atraso = 0.0;   // tempo ao longo do qual elas nascem
uniform bool laco = false;
uniform int forma = 0;        // 0 bola, 1 disco, 2 aro deitado, 3 linha em x, 4 aro em pé (xy), 5 casca de meia esfera, 6 caixa
uniform vec3 area = vec3(1.0);
uniform vec3 pa = vec3(0.0);   // forma 7: triângulo pa, pb, pc no chão
uniform vec3 pb = vec3(1.0, 0.0, 0.0);
uniform vec3 pc = vec3(0.0, 0.0, 1.0);
uniform vec3 dir = vec3(0.0, 1.0, 0.0);
uniform float vel = 3.0;
uniform float sorte = 0.6;    // quanto a velocidade varia
uniform float radial = 0.0;   // 0 segue dir, 1 sai do centro
uniform float abre = 0.3;
uniform float grav = 0.0;
uniform float freio = 0.0;
uniform float turbi = 0.0;
uniform float orbita = 0.0;   // voltas por segundo em torno de y
uniform float suga = 0.0;     // puxa para o eixo
vec3 origem(vec4 c, vec3 z) {
	float a = c.x * 6.2831853;
	if (forma == 1) return vec3(cos(a), 0.0, sin(a)) * sqrt(c.y) * area + vec3(0.0, (c.z - 0.5) * area.y, 0.0);
	if (forma == 2) return vec3(cos(a), 0.0, sin(a)) * area * (0.92 + 0.16 * c.y) + vec3(0.0, (c.z - 0.5) * area.y, 0.0);
	if (forma == 3) return vec3(c.x * 2.0 - 1.0, c.y - 0.5, c.z - 0.5) * area;
	if (forma == 4) return vec3(cos(a), sin(a), (c.y - 0.5) * 0.1) * area;
	if (forma == 5) { float y = c.y; float q = sqrt(max(1.0 - y * y, 0.0)); return vec3(cos(a) * q, y, sin(a) * q) * area; }
	if (forma == 6) return (c.xyz - 0.5) * 2.0 * area;
	if (forma == 7) { float s = sqrt(c.x); return pa * (1.0 - s) + pb * s * (1.0 - c.y) + pc * s * c.y + vec3(0.0, c.z * area.y, 0.0); }
	float y = c.y * 2.0 - 1.0; float q = sqrt(max(1.0 - y * y, 0.0)); return vec3(cos(a) * q, y, sin(a) * q) * pow(c.z, 0.33) * area;
}
vec3 onde(vec4 c, vec3 z, float s) {
	vec3 o = origem(c, z);
	vec3 fora = normalize(o + vec3(0.0001, 0.0, 0.0));
	vec3 solto = normalize(z * 2.0 - 1.0 + 0.0001);
	vec3 d = normalize(mix(normalize(dir), fora, radial) + solto * abre);
	float v = vel * mix(1.0, 0.25 + 1.5 * z.x * z.x, sorte);
	float q = freio > 0.01 ? (1.0 - exp(-freio * s)) / freio : s;
	vec3 p = o + d * v * q + vec3(0.0, 0.5 * grav * s * s, 0.0);
	if (turbi > 0.0) p += turbi * vec3(sin(s * 3.1 + z.y * 40.0 + p.y * 1.3), sin(s * 2.3 + z.z * 40.0) * 0.5, cos(s * 2.7 + z.x * 40.0 + p.y)) * min(s, 1.0);
	if (suga > 0.0) p.xz *= max(1.0 - suga * s * s, 0.0);
	if (orbita != 0.0) { float k = orbita * 6.2831853 * s * (0.6 + 0.8 * z.y); p.xz = mat2(vec2(cos(k), sin(k)), vec2(-sin(k), cos(k))) * p.xz; }
	return p;
}
float idade(vec4 c, vec3 z, float tt, out float dur) {
	dur = vida * (0.45 + 0.55 * z.z);
	float s = tt - c.w * atraso;
	return laco ? mod(s + c.w * vida * 3.0, dur) : s;
}
