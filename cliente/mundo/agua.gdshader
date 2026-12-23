shader_type canvas_item;
// ÁGUA ANIMADA (como waterDraw do HTML, src/scenes/OpenWorldScene.js): os ladrilhos agua_<bioma> são uma textura de 256 px (8×8 ladrilhos);
// a cor é a "base" + a camada "fundo" (ondulação escura) + a camada "brilho" (reflexos), cada camada com N quadros lado a lado
// (imagem de N×256 × 256) e andando devagar (deriva em px/s). No HTML o processador redesenha a textura a cada quadro;
// aqui a placa de vídeo calcula cada ponto na hora (mais leve, principalmente no celular). Valores em dados/game.json → waterAnim.
uniform sampler2D fundo : filter_nearest;
uniform sampler2D brilho : filter_nearest;
uniform bool tem_fundo = false;
uniform bool tem_brilho = false;
uniform vec4 base = vec4(0.3, 0.4, 0.66, 1.0);
uniform int quadros = 3;
uniform float ms = 150.0;
uniform vec2 deriva_fundo = vec2(0.0);
uniform vec2 deriva_brilho = vec2(0.0);
uniform float tam = 256.0;

vec4 camada(sampler2D t, vec2 px, vec2 deriva, int f, float tempo) {
	vec2 o = mod(floor(deriva * tempo / 1000.0), tam);
	vec2 s = mod(px + o, tam);
	return texelFetch(t, ivec2(int(s.x) + f * int(tam), int(s.y)), 0);
}

void fragment() {
	float t = TIME * 1000.0;
	int f = int(mod(floor(t / ms), float(quadros)));
	vec2 px = floor(UV * tam);
	vec3 c = base.rgb;
	if (tem_fundo) { vec4 l = camada(fundo, px, deriva_fundo, f, t); c = mix(c, l.rgb, l.a); }
	if (tem_brilho) { vec4 l = camada(brilho, px, deriva_brilho, f, t); c = mix(c, l.rgb, l.a); }
	COLOR = vec4(c, 1.0);
}
