extends Node2D
class_name Balao
# BALÃO DE FALA (balaoCriar do HTML, src/scenes/Outros.js — dono 18/10): caixinha clara com bico apontando para a cabeça, em cima de
# quem fala no chat local (você e os outros), por rede.balaoMs. dados/game.json → balaoFala (maxLetras, largura, fonte, cores).
# O ponto (0, 0) é a ponta do bico.

var txt := ""
var _linhas: PackedStringArray = []
var _w := 0.0
var _h := 0.0
var ate := 0

static func cfg() -> Dictionary:
	return Dados.obter("game").get("balaoFala", {})

func falar(texto: String) -> void:
	var B := cfg()
	var mx := int(B.get("maxLetras", 90))
	txt = texto.left(mx) + ("…" if texto.length() > mx else "")
	var f := Nome.fonte()
	var tam := int(B.get("fonte", 11))
	var larg := float(B.get("largura", 150))
	_linhas = []
	var linha := ""
	for p in txt.split(" ", false):   # quebra a linha na largura (como wordWrap do Phaser)
		var t := p if linha == "" else linha + " " + p
		if linha != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
			_linhas.append(linha)
			linha = p
		else:
			linha = t
	if linha != "":
		_linhas.append(linha)
	_w = 0.0
	for l in _linhas:
		_w = maxf(_w, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	_w += 12
	_h = f.get_height(tam) * _linhas.size() + 8
	ate = Time.get_ticks_msec() + int(Dados.obter("servidor").get("rede", {}).get("balaoMs", 5000))
	visible = true
	queue_redraw()

func _process(_d: float) -> void:
	if visible and Time.get_ticks_msec() > ate:
		visible = false

func _draw() -> void:
	if txt == "":
		return
	var B := cfg()
	var fundo := Color.html(str(B.get("corFundo", "#fffaf0")))
	fundo.a = 0.97
	var borda := Color8(0x2a, 0x1a, 0x05, 230)
	var r := Rect2(-_w / 2, -_h - 8, _w, _h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(1)
	sb.border_color = borda
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_offset = Vector2(1, 1)
	sb.shadow_size = 1
	draw_style_box(sb, r)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -9), Vector2(5, -9), Vector2(0, -1)]), fundo)
	draw_line(Vector2(-5, -8), Vector2(0, -1), borda, 1.5)
	draw_line(Vector2(5, -8), Vector2(0, -1), borda, 1.5)
	var f := Nome.fonte()
	var tam := int(B.get("fonte", 11))
	var cor := Color.html(str(B.get("corTexto", "#1b1b26")))
	var y := r.position.y + 4 + f.get_ascent(tam)
	for l in _linhas:
		draw_string(f, Vector2(-_w / 2 + 6, y), l, HORIZONTAL_ALIGNMENT_CENTER, _w - 12, tam, cor)
		y += f.get_height(tam)
