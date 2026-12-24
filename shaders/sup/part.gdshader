shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// nuvem de partículas: fagulha riscada, gota, fumaça, língua de fogo, número, estilhaço
#include "res://shaders/sup/base.gdshaderinc"
#include "res://shaders/sup/mov.gdshaderinc"
uniform float tam = 0.1;
uniform float tam2 = 0.05;
uniform float estica = 0.0;   // comprimento do risco por velocidade
uniform int tipo = 0;         // 0 ponto, 1 fagulha, 2 fumaça, 3 chama, 4 número, 5 estilhaço, 6 respingo
uniform float deita = 0.0;   // 1: deitado no chão em vez de virado para a câmera
uniform float macio = 0.0;   // fumaça lisa
uniform float some = 0.5;     // quando começa a apagar
uniform sampler2D numeros : filter_linear;
varying float idd;
varying vec2 sm;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float id = float(INSTANCE_ID);
	vec3 z = vec3(h1(id + 1.7), h1(id * 1.31 + 9.1), h1(id * 0.77 + 33.3));
	float du; float s = idade(c, z, t, du);
	idd = s / du; sm = z.xy;
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	float esc = length(MODEL_MATRIX[0].xyz);
	vec3 p = (mv * vec4(onde(c, z, max(s, 0.0)), 1.0)).xyz;
	float g = mix(tam, tam2, clamp(idd, 0.0, 1.0)) * (0.5 + z.y) * esc;
	if (s < 0.0 || idd >= 1.0) g = 0.0;
	vec2 q = UV * 2.0 - 1.0; q.y = -q.y;
	vec2 ex = vec2(1.0, 0.0); vec2 ey = vec2(0.0, 1.0); float comp = 1.0;
	if (estica > 0.0) {
		vec3 p0 = (mv * vec4(onde(c, z, max(s - 0.02, 0.0)), 1.0)).xyz;
		vec2 v = (p - p0).xy / 0.02; float l = length(v);
		if (l > 0.001) { ey = v / l; ex = vec2(ey.y, -ey.x); }
		comp = 1.0 + l * estica / max(g, 0.001) / 1.0 * step(0.0001, g);
		comp = min(comp, 40.0);
	} else if (tipo == 2 || tipo == 5 || tipo == 4) {
		float an = (tipo == 4 ? 0.0 : z.x * 6.28 + (z.y - 0.5) * (tipo == 5 ? 9.0 : 0.8) * s); ex = vec2(cos(an), sin(an)); ey = vec2(-ex.y, ex.x);
	}
	if (tipo == 3) comp = 2.3;
	VERTEX = p + vec3((ex * q.x + ey * q.y * comp) * g, 0.0);
	if (deita > 0.5) VERTEX = p + (mv[0].xyz * q.x - mv[2].xyz * q.y) / max(esc, 0.0001) * g;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q); float ap = 1.0 - ss(some, 1.0, idd);
	float h = 0.0; float op = 0.0; vec3 c;
	if (tipo == 0) { h = exp(-r * r * 5.0) * 1.5 * ap; h *= step(r, 1.0); op = h; c = ramp(h * forca); }
	else if (tipo == 1) { h = exp(-q.x * q.x * 6.0) * ss(1.0, 0.1, abs(q.y)) * 1.5 * ap; op = h; c = ramp(h * forca * (0.65 + 0.7 * sm.x)); }
	else if (tipo == 2) {
		float n = n4(UV * 0.45 + sm + vec2(0.0, t * 0.04)).r * 0.65 + n4(UV * 1.1 + sm.yx - vec2(t * 0.05, 0.0)).r * 0.4;
		h = ss(1.0, 0.15, r) * mix(ss(0.28 + 0.35 * idd, 0.95, n + 0.32 * (1.0 - r)), ss(0.1, 0.9, n) * (1.0 - r) * 1.3, macio) * ss(0.0, 0.12, idd) * ap; op = h;
		c = mix(c0, c2, ss(0.1, 0.9, n * 0.9 + (0.5 - UV.y) * 0.45)) * h * forca;
	} else if (tipo == 3) {
		vec2 u = vec2(q.x, -q.y); float y = u.y * 0.5 + 0.5;
		vec4 n = n4(vec2(UV.x * 0.22, UV.y * 0.34) + sm + vec2(0.0, t * 0.42)); vec4 m = n4(vec2(UV.x * 0.5, UV.y * 0.55) + sm.yx + vec2(0.0, t * 0.8));
		float x = u.x + (n.r - 0.5) * 1.7 * y + (m.r - 0.5) * 0.5 * y;
		float lg = 0.62 * pow(1.0 - y, 0.55) * ss(0.0, 0.22, y) * (0.55 + 0.75 * m.r);
		float cp = ss(lg, lg * 0.35, abs(x));
		float ro = ss(0.25 + 0.55 * y, 0.95, n.r * 0.55 + m.g * 0.55 + 0.35 * (1.0 - y));
		h = cp * (0.22 + ro * 1.1) * ap * ss(0.0, 0.12, idd); op = h; c = ramp(h * forca * (1.15 - 0.3 * y));
	} else if (tipo == 4) {
		float k = floor(sm.x * 15.99); h = texture(numeros, (UV + vec2(mod(k, 4.0), floor(k / 4.0))) * 0.25).r * ap; op = h; c = ramp(h * forca);
	} else if (tipo == 5) {
		float e = length(q * vec2(1.35 + q.y * (sm.y - 0.2) * 1.2, 1.0)) + (n4(UV * vec2(0.5, 0.25) + sm).r - 0.5) * 1.1; h = ss(0.74, 0.62, e) * ap * (0.55 + 0.6 * sm.x); op = h; c = ramp(h * forca);
	} else if (tipo == 7) { h = step(max(abs(q.x + q.y * 0.35), abs(q.y)), 0.7) * ap * (0.4 + 0.8 * sm.x); op = h; c = ramp(h * forca);
	} else {
		float n = n4(UV * 0.6 + sm + vec2(0.0, idd * 0.2)).g * 0.9 + n4(UV * 1.3 + sm.yx).r * 0.55;
		h = ss(1.0, 0.2, r) * ss(0.30 + 0.45 * idd, 0.9, n + 0.25 * (1.0 - r)) * ap; op = h; c = ramp(h * forca);
	}
	ALBEDO = c * alfa;
	ALPHA = clamp(op, 0.0, 1.0) * opaco * alfa;
}
