extends RefCounted
class_name Tema
# APARÊNCIA DAS TELAS E JANELAS: couro escuro, bronze batido e pergaminho, molduras pintadas por blender/pintar_ui.py (assets/ui/v4).
# Fonte do texto: a do jogo (Nome.fonte); títulos em Alegreya SC. Usado pela tela de entrada, pela HUD e pelas janelas.

const FUNDO := Color(38 / 255.0, 27 / 255.0, 19 / 255.0, 0.95)
const LINHA := Color8(0x6b, 0x4d, 0x2e)
const BORDA := Color8(0x10, 0x09, 0x06)
const OURO := Color8(0xf6, 0xcb, 0x72)
const CIANO := Color8(0xff, 0xdc, 0x96)   # destaque (o nome ficou do tema antigo)
const TEXTO := Color8(0xf6, 0xec, 0xd8)
const APAGADO := Color8(0xbf, 0xa9, 0x88)
const ERRO := Color8(0xff, 0x7a, 0x6a)
const CASA := Color8(0x1c, 0x13, 0x0d)
static var _tema: Theme
static var _titulo: Font

static func caixa(fundo: Color, linha: Color, borda := 2, canto := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = linha
	s.set_border_width_all(borda)
	s.set_corner_radius_all(canto)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

# moldura pintada (assets/ui/v4/<nome>.png) que estica pelo meio: canto = quanto da beirada não estica
static var _pint := {}
static func pintura(nome: String, canto := 14.0, folga := Vector2(14, 8)) -> StyleBoxTexture:
	var k := "%s|%s|%s" % [nome, canto, folga]
	if not _pint.has(k):
		var s := StyleBoxTexture.new()
		s.texture = load("res://assets/ui/v4/%s.png" % nome)
		s.set_texture_margin_all(canto)
		s.content_margin_left = folga.x
		s.content_margin_right = folga.x
		s.content_margin_top = folga.y
		s.content_margin_bottom = folga.y
		_pint[k] = s
	return _pint[k]
static var _figs := {}   # guardadas: o desenho não segura a textura sozinho
static func figura(nome: String) -> Texture2D:
	if not _figs.has(nome):
		_figs[nome] = load("res://assets/ui/v4/%s.png" % nome)
	return _figs[nome]

static func fonte_titulo() -> Font:
	if _titulo == null:
		var f = load("res://assets/fontes/alegreya-sc-latin-800-normal.woff2")
		_titulo = f if f is Font else Nome.fonte(true)
	return _titulo

static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = Nome.fonte()
	t.default_font_size = 24
	t.set_color("font_color", "Label", TEXTO)
	var painel := pintura("painel", 30, Vector2(30, 26))
	t.set_stylebox("panel", "PanelContainer", painel)
	# botões: normal = casa escura com linha; "Principal" = ciano (o .title-start do HTML)
	t.set_stylebox("normal", "Button", pintura("botao"))
	t.set_stylebox("hover", "Button", pintura("botao_sobre"))
	t.set_stylebox("pressed", "Button", pintura("botao_aperta"))
	t.set_stylebox("hover_pressed", "Button", pintura("botao_aperta"))
	t.set_stylebox("disabled", "Button", pintura("botao_apagado"))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", CIANO)
	t.set_color("font_disabled_color", "Button", APAGADO)
	t.set_type_variation("Principal", "Button")
	t.set_stylebox("normal", "Principal", pintura("principal"))
	t.set_stylebox("hover", "Principal", pintura("principal_sobre"))
	t.set_stylebox("pressed", "Principal", pintura("principal_aperta"))
	t.set_stylebox("disabled", "Principal", pintura("principal_apagado"))
	t.set_color("font_color", "Principal", Color8(0x2a, 0x12, 0x04))
	t.set_color("font_hover_color", "Principal", Color8(0x2a, 0x12, 0x04))
	t.set_color("font_pressed_color", "Principal", Color8(0x2a, 0x12, 0x04))
	t.set_font("font", "Principal", fonte_titulo())
	# campos de texto
	t.set_stylebox("normal", "LineEdit", pintura("campo"))
	t.set_stylebox("focus", "LineEdit", caixa(Color(0, 0, 0, 0), OURO, 2, 6))
	t.set_color("font_color", "LineEdit", TEXTO)
	t.set_color("font_placeholder_color", "LineEdit", APAGADO)
	t.set_color("caret_color", "LineEdit", CIANO)
	t.set_color("font_color", "CheckBox", TEXTO)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", TEXTO)
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(k, "CheckBox", StyleBoxEmpty.new())
	# títulos
	t.set_type_variation("Logo", "Label")
	t.set_font("font", "Logo", fonte_titulo())
	t.set_font_size("font_size", "Logo", 76)
	t.set_color("font_color", "Logo", OURO)
	t.set_color("font_shadow_color", "Logo", Color.BLACK)
	t.set_constant("shadow_offset_x", "Logo", 4)
	t.set_constant("shadow_offset_y", "Logo", 4)
	t.set_type_variation("Titulo", "Label")
	t.set_font("font", "Titulo", fonte_titulo())
	t.set_font_size("font_size", "Titulo", 34)
	t.set_color("font_color", "Titulo", OURO)
	t.set_type_variation("Apagado", "Label")
	t.set_color("font_color", "Apagado", APAGADO)
	t.set_font_size("font_size", "Apagado", 20)
	t.set_type_variation("Erro", "Label")
	t.set_color("font_color", "Erro", ERRO)
	_tema = t
	return t

# o QUADRO: painel de couro com moldura de bronze (a sombra da pintura passa 6 px para fora)
static func quadro(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_style_box(pintura("painel", 30), r.grow(6))

# plaquinha de pergaminho (nome do herói, nome da região)
static func placa(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_style_box(pintura("placa", 18), r)

# casa quadrada (item, habilidade no PC)
static func casa(ci: CanvasItem, r: Rect2, acesa := false) -> void:
	ci.draw_style_box(pintura("casa", 12), r)
	if acesa:
		ci.draw_rect(r.grow(-3), OURO, false, 2.0)

# a BOLINHA: aro de metal com miolo de vidro escuro; ícone no meio; a tecla no canto (PC)
static func bolinha(b: Control, tex: Texture2D, aceso := 0.0, tecla := "", anel := Color.WHITE) -> void:
	var c := b.size / 2
	var r := minf(c.x, c.y) * 1.08
	b.draw_texture_rect(figura("aro_ouro" if aceso > 0.5 else "aro"), Rect2(c - Vector2(r, r), Vector2(r, r) * 2), false, anel)
	if tex:
		var s := r * 1.22
		b.draw_texture_rect(tex, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false)
	if b is BaseButton and (b as BaseButton).is_hovered():
		b.draw_circle(c, r * 0.76, Color(1, 0.9, 0.7, 0.14))
	if tecla != "":
		plaqueta(b, tecla, b.size + Vector2(5, 5))

# a tecla de atalho numa plaquinha (fim = canto de baixo à direita dela)
static func plaqueta(b: CanvasItem, t: String, fim: Vector2) -> void:
	var f := Nome.fonte(true)
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	var k := Rect2(fim - Vector2(maxf(16, sz.x + 8), 15), Vector2(maxf(16, sz.x + 8), 15))
	b.draw_style_box(caixa(BORDA, LINHA, 1, 4), k)
	b.draw_string(f, Vector2(k.position.x + (k.size.x - sz.x) / 2, k.end.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, OURO)

# barra de vida/mana/xp: calha escura e líquido com brilho
static func barra(ci: CanvasItem, r: Rect2, q: float, cor: Color) -> void:
	ci.draw_style_box(pintura("barra", 7), r)
	var d := r.grow_individual(-3, -3, -3, -3)
	var w := d.size.x * clampf(q, 0, 1)
	if w < 1:
		return
	ci.draw_rect(Rect2(d.position, Vector2(w, d.size.y)), cor.darkened(0.28))
	ci.draw_rect(Rect2(d.position, Vector2(w, d.size.y * 0.62)), cor)
	ci.draw_rect(Rect2(d.position + Vector2(0, 1), Vector2(w, d.size.y * 0.22)), Color(1, 1, 1, 0.34))
	ci.draw_rect(Rect2(d.position + Vector2(maxf(0, w - 2), 0), Vector2(minf(2, w), d.size.y)), Color(1, 1, 1, 0.45))
