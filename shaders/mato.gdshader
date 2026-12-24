shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Folhas e capim em geometria: COLOR.a = quanto balança
uniform float vento = 1.0;
uniform float claro = 1.25;
varying float alt;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float raj = 0.5 + 0.5 * sin(TIME * 0.7 - p.x * 0.25 - p.z * 0.18);
	vec3 d = vec3(sin(TIME * 2.3 + p.x * 1.7 + p.z) * 0.6 + 0.8 * raj, 0.0, cos(TIME * 1.9 + p.z * 1.5) * 0.4) * COLOR.a * COLOR.a * 0.16 * vento;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(d, 0.0)).xyz; alt = COLOR.a; NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
}
void fragment() { if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = COLOR.rgb * mix(0.35, 1.15, alt) * claro; ROUGHNESS = 1.0; BACKLIGHT = COLOR.rgb * 0.35; }
