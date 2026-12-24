shader_type spatial;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 ca : source_color = vec3(0.1);
uniform vec3 cb : source_color = vec3(0.05);
uniform vec3 junta : source_color = vec3(0.02);
uniform float lado = 1.0;
uniform float gira = 0.0;
uniform float fina = 0.02;
uniform float brilho = 0.5;
uniform float sujo = 0.3;
uniform float longe = 1000.0;
uniform vec3 centro = vec3(0.0, 0.0, -20.0);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * w.xz / lado; vec2 c = floor(p); vec2 f = abs(fract(p) - 0.5);
	float x = mod(c.x + c.y, 2.0); float d = 0.5 - max(f.x, f.y); float lw = fwidth(p.x) + fwidth(p.y); float j = fina > 0.0 ? 1.0 - smoothstep(fina, fina + lw * 0.7, d) : 0.0;
	float n = texture(ruido, w.xz * 0.11).r; vec3 cor = mix(ca, cb, x) * (1.0 - sujo * 0.5 + sujo * n);
	float lg = 1.0 - smoothstep(longe * 0.35, longe, distance(w.xz, centro.xz)); ALBEDO = lg * mix(cor, junta, j * clamp(1.0 - lw * 1.2, 0.0, 1.0)); ROUGHNESS = 1.0 - brilho * (0.75 + 0.25 * n); SPECULAR = 0.5 * lg;
}
