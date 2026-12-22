// Rocha com rachaduras de lava pulsando (a lava é a parte laranja pintada no Blender).
shader_type spatial;
varying vec3 tom;
void vertex() { tom = COLOR.rgb; }
void fragment() {
	float q = smoothstep(0.12, 0.6, tom.r);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = tom;
	EMISSION = mix(vec3(0.0), vec3(1.0, 0.38, 0.05) * (2.2 + sin(TIME * 7.0) * 0.5), q) + vec3(1.0, 0.3, 0.03) * f * 0.9;
	ROUGHNESS = 0.9;
}
