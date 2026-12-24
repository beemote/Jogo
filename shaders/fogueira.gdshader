shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float fase = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0, 1, 0), INV_VIEW_MATRIX[2].xyz)), 0), vec4(0, 1, 0, 0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0, 1, 0))), 0), MODEL_MATRIX[3]) * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1)); }
void fragment() {
	vec2 u = UV; float y = 1.0 - u.y; float t = TIME * 1.5 + fase; float x = (u.x - 0.5) * 2.0; x += (n(vec2(u.x * 3.0, y * 3.0 - t * 2.0)) - 0.5) * 0.9 * y;
	float k = n(vec2(x * 3.2 + fase, y * 2.6 - t * 2.4)) * 0.6 + n(vec2(x * 7.0, y * 6.0 - t * 4.0)) * 0.4;
	float f = (1.0 - abs(x) / (0.75 * (1.0 - y * 0.75))) * smoothstep(0.0, 0.10, y); f = clamp(f * 1.3 + (k - 0.62) * 1.9 - y * 0.75, 0.0, 1.0);
	ALBEDO = mix(vec3(1.4, 0.16, 0.01), vec3(2.6, 1.3, 0.35), smoothstep(0.25, 0.95, f)); ALPHA = smoothstep(0.02, 0.35, f);
}
