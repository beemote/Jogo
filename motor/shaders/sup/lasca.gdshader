shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
// pedras arrancadas do chão: sólidas, com quina acesa
#include "res://shaders/sup/base.gdshaderinc"
#include "res://shaders/sup/mov.gdshaderinc"
uniform float tam = 0.2;
uniform float brasa = 0.0;
uniform float chao = 0.0;     // altura em que param
varying vec3 loc;
varying float idd;
mat3 gira3(vec3 e, float a) { float s = sin(a); float c = cos(a); float o = 1.0 - c; return mat3(vec3(o*e.x*e.x+c, o*e.x*e.y-e.z*s, o*e.z*e.x+e.y*s), vec3(o*e.x*e.y+e.z*s, o*e.y*e.y+c, o*e.y*e.z-e.x*s), vec3(o*e.z*e.x-e.y*s, o*e.y*e.z+e.x*s, o*e.z*e.z+c)); }
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float id = float(INSTANCE_ID);
	vec3 z = vec3(h1(id + 1.7), h1(id * 1.31 + 9.1), h1(id * 0.77 + 33.3));
	float du; float s = idade(c, z, t, du); idd = s / du;
	vec3 p = onde(c, z, max(s, 0.0)); if (chao > -50.0) p.y = max(p.y, chao);
	float g = tam * (0.35 + 1.1 * z.y * z.y) * (1.0 - ss(0.75, 1.0, idd)); if (s < 0.0 || idd > 1.0) g = 0.0;
	mat3 R = gira3(normalize(z - 0.5 + 0.001), (z.x * 12.0) + s * (z.y * 9.0 - 3.0) * (p.y > chao + 0.01 ? 1.0 : 0.0));
	loc = VERTEX; VERTEX = R * (VERTEX * vec3(0.5 + z.z, 0.6 + z.x * 1.3, 0.18 + z.y * 0.35)) * g + p; NORMAL = R * NORMAL;
}
void fragment() {
	float n = n4(loc.xy * 0.4 + loc.z * 0.3).r; float q = ss(0.30, 0.5, max(max(min(abs(loc.x), abs(loc.y)), min(abs(loc.y), abs(loc.z))), min(abs(loc.x), abs(loc.z))));
	ALBEDO = c0 * (0.5 + 0.8 * n); ROUGHNESS = 0.9;
	EMISSION = c2 * brasa * (q * 0.7 + n4(loc.xz * 0.5).g * 0.8) * (1.0 - idd * 0.8);
}
