shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;
uniform sampler2D altura : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D regiao : filter_linear, repeat_disable;
uniform float agua = 0.35;
uniform float lado = 640.0;
global uniform float vento_t;
global uniform float noite;
varying vec2 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float f = agua - texture(altura, (pos + lado * 0.5 + 0.5) / (lado + 1.0)).r;
	if (f < -0.05) discard;
	float n1 = texture(ruido, pos / 17.0 + vec2(vento_t * 0.012, vento_t * 0.008)).g;
	float n2 = texture(ruido, pos / 9.0 - vec2(vento_t * 0.016, -vento_t * 0.006)).b;
	float n = n1 * 0.6 + n2 * 0.4;
	float brejo = smoothstep(0.38, 0.5, texture(regiao, (pos + lado * 0.5) / lado).r) * smoothstep(0.56, 0.5, texture(regiao, (pos + lado * 0.5) / lado).r);
	vec3 raso = mix(vec3(0.16, 0.50, 0.50), vec3(0.24, 0.33, 0.13), brejo);
	vec3 fundo = mix(vec3(0.03, 0.16, 0.27), vec3(0.06, 0.11, 0.06), brejo);
	vec3 c = mix(raso, fundo, smoothstep(0.1, 1.9, f));
	c += (n - 0.5) * 0.10;
	float onda = sin(f * 13.0 - vento_t * 1.6 + n1 * 7.0) * 0.5 + 0.5;
	float esp = smoothstep(0.20, 0.03, f + (n - 0.5) * 0.22) + smoothstep(0.62, 0.15, f) * smoothstep(0.80, 0.97, onda) * smoothstep(0.42, 0.6, n) * 0.8;
	float risco = smoothstep(0.72, 0.78, texture(ruido, pos / 6.0 + vec2(vento_t * 0.014, 0.0)).g * 0.55 + n2 * 0.55) * 0.22;
	c = mix(c, vec3(0.86, 0.95, 0.96), clamp(esp, 0.0, 1.0) * 0.85);
	ALBEDO = (c + risco * 0.5) * vec3(0.40, 0.44, 0.50);
	ALPHA = clamp(smoothstep(-0.05, 0.10, f) * (0.58 + 0.34 * smoothstep(0.0, 1.4, f)) + esp * 0.4, 0.0, 0.96);
	NORMAL = normalize((VIEW_MATRIX * vec4((n1 - 0.5) * 0.5, 1.0, (n2 - 0.5) * 0.5, 0.0)).xyz);
	ROUGHNESS = 0.16;
	SPECULAR = 0.55;
}
