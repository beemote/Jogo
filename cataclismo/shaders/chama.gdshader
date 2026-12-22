// Labareda estilizada: ruído subindo, cortado em três tons. UV.y = 1 na base.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float forca = 1.0;
varying float fase;
void vertex() {
	fase = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.73);
	// billboard só no eixo Y
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 f = normalize(vec3(cam.x - o.x, 0.0, cam.z - o.z));
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	float ex = length(MODEL_MATRIX[0].xyz), ey = length(MODEL_MATRIX[1].xyz) * forca;
	vec3 w = o + r * VERTEX.x * ex + vec3(0.0, 1.0, 0.0) * VERTEX.y * ey;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float a = 1.0 - UV.y;
	float n = texture(ruido, vec2(UV.x * 0.55 + fase, UV.y * 0.45 + TIME * 0.75 + fase)).r;
	float n2 = texture(ruido, vec2(UV.x * 1.3 - fase, UV.y * 0.9 + TIME * 1.3)).r;
	float x = abs(UV.x - 0.5 + (n2 - 0.5) * 0.3 * a) * 2.0;
	float forma = (1.0 - a) * 1.15 - x * mix(0.75, 1.5, a) + (n - 0.42) * 1.5;
	forma *= smoothstep(0.0, 0.12, UV.y) ;
	float corpo = smoothstep(0.16, 0.21, forma);
	vec3 c = mix(vec3(0.85, 0.1, 0.01), vec3(1.0, 0.36, 0.02), smoothstep(0.3, 0.36, forma));
	c = mix(c, vec3(1.0, 0.72, 0.12), smoothstep(0.55, 0.62, forma));
	c = mix(c, vec3(1.0, 0.95, 0.6), smoothstep(0.88, 0.96, forma));
	ALBEDO = c * 1.25;
	ALPHA = corpo * smoothstep(0.0, 0.1, 1.0 - UV.y) * clamp(forca * 2.0, 0.0, 1.0);
}
