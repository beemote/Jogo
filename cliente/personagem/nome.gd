extends Node2D
class_name Nome
# NOMES NÍTIDOS (como src/scenes/TextoNitido.js do HTML, dono 26/10: "até o nome dos NPCs fica embaçado"): no Godot o texto do mundo usa
# fonte MSDF (desenho da letra por distância), que fica lisa em QUALQUER zoom — sem precisar redesenhar o texto a cada zoom como no HTML.
# Como no HTML (dados/game.json → render.textoMinimoPontos): no zoom médio/longe o nome não encolhe junto com o mundo — fica com pelo menos
# esse tanto de pontos da tela por pixel da fonte.
# Fonte: a do jogador (Configurações → Fonte do texto, Etapa 10); padrão dados/game.json → fonte.padrao: "legivel" = Nunito, "pixel" = Pixelify Sans.
# O ponto (0, 0) do nó é o MEIO EMBAIXO do texto (origem 0,5 / 1 do HTML).

const COR := Color8(0xff, 0xf4, 0xc9)
const BORDA := Color8(0x2a, 0x16, 0x0b)
static var _fontes := {}
static var tipo := ""        # "legivel" | "pixel" (vazio = o padrão dos dados)

var txt := ""
var tam := 11
var cor := COR
var borda := 3.0
var negrito := false
var cor_borda := BORDA
var tamanho := Vector2.ZERO   # largura × altura do texto (pixels do mundo, sem a escala)
var _ppp := -1.0

static func fonte(negrito := false) -> Font:
	var t := tipo if tipo != "" else str(Dados.obter("game").get("fonte", {}).get("padrao", "legivel"))
	var k := t + ("+" if negrito else "")
	if not _fontes.has(k):
		var arq := ("nunito-latin-%s-normal.woff2" % ("800" if negrito else "400")) if t == "legivel" else ("pixelify-sans-latin-%s-normal.woff2" % ("700" if negrito else "400"))
		var base = load("res://assets/fontes/" + arq)
		var f: FontFile = base.duplicate() if base is FontFile else FontFile.new()
		f.multichannel_signed_distance_field = true
		f.msdf_pixel_range = 16
		f.msdf_size = 48
		f.generate_mipmaps = true
		var sis := SystemFont.new()   # reserva para símbolos que a fonte não tem (♛ dos elites, emojis do chat)
		sis.font_names = PackedStringArray(["Noto Sans Symbols 2", "Noto Sans Symbols", "Segoe UI Symbol", "Apple Symbols", "DejaVu Sans", "Noto Color Emoji", "Segoe UI Emoji"])
		sis.multichannel_signed_distance_field = true
		f.fallbacks = [sis]
		_fontes[k] = f
	return _fontes[k]

# texto do mundo: tamanho em pixels do mundo (o HTML usa 10–11 px), borda = strokeThickness do Phaser (o contorno do Godot é o dobro dela)
static func criar(texto: String, tam := 11, cor := COR, borda := 3.0, negrito := false, cor_borda := BORDA) -> Nome:
	var n := Nome.new()
	n.cor_borda = cor_borda
	n.texto(texto, tam, cor, borda, negrito)
	return n

func texto(t: String, tamanho_fonte := 11, c := COR, b := 3.0, neg := false) -> void:
	txt = t
	tam = tamanho_fonte
	cor = c
	borda = b
	negrito = neg
	var f := Nome.fonte(negrito)
	var linhas := t.count("\n") + 1
	tamanho = Vector2(f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, tam).x + borda, f.get_height(tam) * linhas)
	_ppp = -1.0
	queue_redraw()

# borda por baixo (draw_multiline_string_outline) e a letra por cima, centradas; a última linha termina no ponto (0, 0)
func _draw() -> void:
	if txt == "":
		return
	var f := Nome.fonte(negrito)
	var y0 := -tamanho.y + f.get_ascent(tam)
	var x0 := -tamanho.x / 2.0
	if borda > 0:
		draw_multiline_string_outline(f, Vector2(x0, y0), txt, HORIZONTAL_ALIGNMENT_CENTER, tamanho.x, tam, -1, int(roundf(borda * 2)), cor_borda)
	draw_multiline_string(f, Vector2(x0, y0), txt, HORIZONTAL_ALIGNMENT_CENTER, tamanho.x, tam, -1, cor)

func _process(_d: float) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var ppp: float = vp.get_final_transform().get_scale().x * vp.get_canvas_transform().get_scale().x
	if absf(ppp - _ppp) < 0.001:
		return
	_ppp = ppp
	var m := float(Dados.obter("game").get("render", {}).get("textoMinimoPontos", 0))
	var e := maxf(1.0, m / ppp) if m > 0 and ppp > 0 else 1.0
	scale = Vector2(e, e)
