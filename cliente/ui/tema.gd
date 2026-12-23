extends RefCounted
class_name Tema
# APARÊNCIA DAS TELAS E JANELAS — a mesma do HTML (src/ui/hud.css, tema "v3"): fundo azul-escuro meio transparente, borda escura com
# linha azul por dentro, dourado nos títulos, ciano no botão principal, texto claro. Fonte do texto: a do jogo (Nome.fonte: Nunito ou
# Pixelify); títulos com Silkscreen (como --title do HTML). Usado pela tela de entrada e, depois, pela HUD e pelas janelas (Etapa 10).

const FUNDO := Color(15 / 255.0, 20 / 255.0, 32 / 255.0, 0.93)
const LINHA := Color8(0x2b, 0x3a, 0x5c)
const BORDA := Color8(0x05, 0x07, 0x0c)
const OURO := Color8(0xf2, 0xc1, 0x4e)
const CIANO := Color8(0x5e, 0xe0, 0xff)
const TEXTO := Color8(0xe8, 0xec, 0xf6)
const APAGADO := Color8(0x8d, 0x9b, 0xbb)
const ERRO := Color8(0xff, 0x7a, 0x6a)
const CASA := Color8(0x0a, 0x0e, 0x17)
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

static func fonte_titulo() -> Font:
	if _titulo == null:
		var f = load("res://assets/fontes/silkscreen-latin-400-normal.woff2")
		_titulo = f if f is Font else Nome.fonte(true)
	return _titulo

static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = Nome.fonte()
	t.default_font_size = 24
	t.set_color("font_color", "Label", TEXTO)
	var painel := caixa(FUNDO, LINHA, 3, 2)
	painel.shadow_color = Color(0, 0, 0, 0.6)
	painel.shadow_size = 18
	painel.content_margin_left = 26
	painel.content_margin_right = 26
	painel.content_margin_top = 20
	painel.content_margin_bottom = 20
	t.set_stylebox("panel", "PanelContainer", painel)
	# botões: normal = casa escura com linha; "Principal" = ciano (o .title-start do HTML)
	t.set_stylebox("normal", "Button", caixa(CASA, LINHA))
	t.set_stylebox("hover", "Button", caixa(Color8(0x14, 0x1b, 0x2c), Color8(0x4a, 0x65, 0x96)))
	t.set_stylebox("pressed", "Button", caixa(Color8(0x14, 0x1b, 0x2c), CIANO))
	t.set_stylebox("hover_pressed", "Button", caixa(Color8(0x14, 0x1b, 0x2c), CIANO))
	t.set_stylebox("disabled", "Button", caixa(Color(CASA, 0.6), Color(LINHA, 0.6)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", CIANO)
	t.set_color("font_disabled_color", "Button", APAGADO)
	t.set_type_variation("Principal", "Button")
	t.set_stylebox("normal", "Principal", caixa(CIANO, BORDA))
	t.set_stylebox("hover", "Principal", caixa(Color8(0x8b, 0xea, 0xff), BORDA))
	t.set_stylebox("pressed", "Principal", caixa(Color8(0x2a, 0x8f, 0xb0), BORDA))
	t.set_stylebox("disabled", "Principal", caixa(Color(CIANO, 0.5), BORDA))
	t.set_color("font_color", "Principal", Color8(0x06, 0x12, 0x1a))
	t.set_color("font_hover_color", "Principal", Color8(0x06, 0x12, 0x1a))
	t.set_color("font_pressed_color", "Principal", Color8(0x06, 0x12, 0x1a))
	t.set_font("font", "Principal", fonte_titulo())
	# campos de texto
	t.set_stylebox("normal", "LineEdit", caixa(CASA, LINHA))
	t.set_stylebox("focus", "LineEdit", caixa(CASA, CIANO))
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

# o QUADRO V3 do HTML (.frame): fundo azul-escuro, borda escura, linha azul por dentro, sombra embaixo e os cantinhos dourados
static func quadro(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.45))
	ci.draw_rect(r, FUNDO)
	ci.draw_rect(r.grow(-3), LINHA, false, 2.0)
	ci.draw_rect(r.grow(-4.5), CASA, false, 1.0)
	ci.draw_rect(r.grow(-1), BORDA, false, 2.0)
	var a := r.position + Vector2(-1, -1)
	ci.draw_line(a, a + Vector2(10, 0), OURO, 2.0)
	ci.draw_line(a, a + Vector2(0, 10), OURO, 2.0)
	var b := r.end + Vector2(1, 1)
	ci.draw_line(b, b - Vector2(10, 0), OURO, 2.0)
	ci.draw_line(b, b - Vector2(0, 10), OURO, 2.0)

# a BOLINHA do HTML (#menu button no tema V3): círculo escuro com degradê, borda escura e anel azul; ícone no meio; a tecla no canto (PC)
static func bolinha(b: Control, tex: Texture2D, aceso := 0.0, tecla := "", anel := Color8(0x4a, 0x65, 0x96)) -> void:
	var c := b.size / 2
	var r := minf(c.x, c.y)
	b.draw_circle(c, r, BORDA)
	b.draw_circle(c, r - 3, Color8(0x12, 0x1a, 0x2e))
	b.draw_circle(c + Vector2(-r * 0.2, -r * 0.25), r * 0.55, Color8(0x1f, 0x2a, 0x44, 0xa0))
	b.draw_arc(c, r - 1, 0, TAU, 48, anel.lerp(CIANO, aceso), 2.0, true)
	if b is BaseButton and (b as BaseButton).is_hovered():
		b.draw_circle(c, r - 3, Color(1, 1, 1, 0.08))
	if tex:
		var s := r * 1.15
		b.draw_texture_rect(tex, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false)
	if tecla != "":
		var f := fonte_titulo()
		var sz := f.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
		var k := Rect2(b.size - Vector2(maxf(16, sz.x + 6), 15) + Vector2(6, 6), Vector2(maxf(16, sz.x + 6), 15))
		b.draw_rect(k, CASA)
		b.draw_rect(k, anel, false, 2.0)
		b.draw_string(f, Vector2(k.position.x + (k.size.x - sz.x) / 2, k.end.y - 4), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, OURO)
