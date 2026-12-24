shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Peças sólidas das magias: rocha rachada em brasa ou cristal aceso por dentro.
#include "res://shaders/calor.gdshaderinc"
uniform sampler2D fenda : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 base : source_color; uniform float brilho = 0.6; uniform float cristal = 0.0;
varying vec3 p; varying vec3 n0;
void vertex() { p = VERTEX; n0 = NORMAL; }
void fragment() {
	vec3 a = abs(n0); vec2 u = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
	float f = texture(fenda, u * 0.42 + 0.31).r; float n = texture(ruido, u * 0.6).g;
	float b = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	ALBEDO = base * (0.55 + 0.7 * n) * (1.0 - 0.7 * f * (1.0 - cristal));
	ROUGHNESS = mix(0.9, 0.18, cristal); SPECULAR = 0.5;
	float q = clamp(brilho, 0.0, 1.4);
	vec3 pedra = rampa(clamp(f * (0.35 + 0.5 * q), 0.0, 1.0)) * smoothstep(0.35, 0.75, f) * min(q * 1.6, 1.3) + cor * b * q * 0.5;
	vec3 crist = cor * (0.18 + 0.55 * b) * (0.5 + q) + miolo * (pow(b, 2.0) * 0.7 + smoothstep(0.62, 0.9, n) * 0.18) * (0.4 + q);
	EMISSION = mix(pedra, crist, cristal);
}
