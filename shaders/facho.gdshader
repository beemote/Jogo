shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float r = 0.6 + 0.4 * sin(UV.x * 23.0 + TIME * 0.35) * sin(UV.x * 9.0 - TIME * 0.22); ALBEDO = vec3(1.0, 0.72, 0.42) * 0.17 * r; ALPHA = smoothstep(1.0, 0.1, x) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y); }
