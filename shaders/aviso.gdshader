shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled, fog_disabled;
// Aviso de golpe: aro de brasa e selo que se enche até a hora do impacto.
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.12);
uniform float prog = 0.0;
global uniform float vento_t;
void fragment() {
	float r = 1.0 - UV.y;
	float aro = smoothstep(0.945, 0.975, r) * smoothstep(1.0, 0.985, r);
	float halo = smoothstep(0.70, 1.0, r) * 0.30;
	float dentes = smoothstep(0.35, 0.25, abs(fract(UV.x * 24.0 + vento_t * 0.15) - 0.5)) * smoothstep(0.885, 0.895, r) * smoothstep(0.935, 0.925, r);
	float frente = smoothstep(prog - 0.16, prog, r) * step(r, prog);
	float cheio = step(r, prog) * 0.16;
	ALBEDO = cor * (aro * 1.3 + halo * 0.5 + dentes * 0.7 + frente * frente * 0.75 + cheio * 0.8);
	ALPHA = clamp(aro * 0.6 + halo * 0.35 + cheio + 0.10 + dentes * 0.4, 0.0, 0.8);
}
