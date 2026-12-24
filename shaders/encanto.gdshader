shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_back, shadows_disabled;
// Encantamento: veios de luz que correm pela arma e contorno aceso. Vai por cima do material normal.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.4, 0.8, 1.0);
uniform float forca = 1.0;
global uniform float vento_t;
varying vec3 v;
void vertex() { v = VERTEX; VERTEX += NORMAL * 0.004; }
void fragment() {
	float n = texture(ruido, vec2(v.x + v.z, v.y * 0.55 - vento_t * 0.22) * 1.3).r;
	float veia = smoothstep(0.10, 0.0, abs(n - 0.5)) ;
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float onda = 0.75 + 0.25 * sin(vento_t * 3.0 - v.y * 6.0);
	ALBEDO = cor * (veia * 0.55 + borda * 0.9) * onda * forca;
}
