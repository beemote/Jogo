shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// relâmpago entre a origem e "ate", redesenhado várias vezes por segundo
#include "res://shaders/sup/base.gdshaderinc"
uniform vec3 ate = vec3(0.0, 5.0, 0.0);
uniform float torto = 0.12;
uniform float grossura = 0.05;
uniform float ritmo = 12.0;
uniform float semente = 0.0;
uniform float cresce = 1.0;
vec3 ponto(float k) {
	float s = floor(t * ritmo) * 7.13 + semente * 3.7; vec3 e = normalize(ate); vec3 x = normalize(cross(e, vec3(0.31, 0.2, 0.93))); vec3 y = cross(e, x);
	float l = length(ate); float c = sin(3.14159 * clamp(k, 0.0, 1.0));
	vec2 j = (n4(vec2(k * l * 0.045 + s, s * 0.37)).ra - 0.5) * 2.2 + (n4(vec2(k * l * 0.21 + s * 1.7, s * 0.11 + 0.5)).ra - 0.5) * 0.7;
	return ate * k + (x * j.x + y * j.y) * torto * l * c;
}
void vertex() {
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX; float k = UV.x * cresce;
	vec3 p = (mv * vec4(ponto(k), 1.0)).xyz; vec3 q = (mv * vec4(ponto(k + 0.02), 1.0)).xyz;
	vec2 d = normalize((q - p).xy + 0.00001); VERTEX = p + vec3(-d.y, d.x, 0.0) * (UV.y * 2.0 - 1.0) * grossura * 3.0 * length(MODEL_MATRIX[0].xyz) * mix(1.0, 0.35, UV.x); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float y = abs(UV.y * 2.0 - 1.0); float h = exp(-y * y * 26.0) * 1.2 + exp(-y * 4.0) * 0.32; float pi = 0.55 + 0.6 * h1(floor(t * ritmo) + semente);
	h *= pi * ss(1.0, 0.8, UV.x) * forca; ALBEDO = ramp(h) * alfa; ALPHA = 0.0;
}
