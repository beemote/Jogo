shader_type canvas_item;
// Moldura escura + leve separação de tons (sombra neutra, luz quente)
uniform float forca = 0.50;
void fragment() { vec2 u = (UV - vec2(0.5, 0.47)) * vec2(1.05, 1.0); float d = smoothstep(0.24, 0.80, length(u)); COLOR = vec4(0.004, 0.003, 0.004, d * forca); }
