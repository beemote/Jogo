// Cristal de gelo: borda acesa, veios internos; "congela" cobre outras peças de gelo.
shader_type spatial;
render_mode cull_back, depth_draw_always;
uniform float congela = 0.0;
varying vec3 tom;
varying vec3 lp;
void vertex() { tom = COLOR.rgb; lp = VERTEX; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float veio = smoothstep(0.85, 1.0, sin(lp.x * 23.0 + lp.y * 17.0 + sin(lp.z * 19.0) * 2.0));
	vec3 g = mix(vec3(0.3, 0.62, 0.95), vec3(0.85, 0.96, 1.0), clamp(dot(tom, vec3(0.33)) * 0.9 + veio * 0.3, 0.0, 1.0));
	ALBEDO = mix(tom, g, max(congela, 0.35));
	EMISSION = vec3(0.35, 0.7, 1.0) * (f * 0.8 + 0.12) + vec3(0.5) * veio * 0.12;
	ALPHA = 0.45 + f * 0.5;
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
}
