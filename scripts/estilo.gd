class_name Estilo
## Molduras, botões e letras da interface.
const OURO := Color("ffdf9a")
const TEXTO := Color("efe6d6")
const FRACO := Color("a89c8c")
static var _t: Theme
static var _tex = {}
static func tex(c: String) -> Texture2D:
	if not _tex.has(c): _tex[c] = load(c)
	return _tex[c]
static func caixa(n: String, m: float, pad := 10.0) -> StyleBoxTexture:
	var s = StyleBoxTexture.new(); s.texture = Estilo.tex("res://hud/%s.png" % n); s.set_texture_margin_all(m); s.set_content_margin_all(pad); return s
static func tema() -> Theme:
	if _t: return _t
	var t = Theme.new(); var f = FontVariation.new(); f.base_font = load("res://fontes/Nunito.ttf"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 750}; t.default_font = f; t.default_font_size = 17
	for c in ["Label", "Button", "CheckButton", "LineEdit", "OptionButton"]: t.set_color("font_color", c, TEXTO)
	t.set_color("font_outline_color", "Label", Color(0.05, 0.03, 0.05, 0.9)); t.set_constant("outline_size", "Label", 5)
	for e in [["normal", "botao"], ["hover", "botao_foco"], ["pressed", "botao_press"], ["disabled", "botao_off"]]: var s = caixa(e[1], 16, 8); s.content_margin_left = 16; s.content_margin_right = 16; t.set_stylebox(e[0], "Button", s); t.set_stylebox(e[0], "OptionButton", s)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new()); t.set_color("font_hover_color", "Button", Color.WHITE); t.set_color("font_disabled_color", "Button", Color("7d7680")); t.set_constant("outline_size", "Button", 4); t.set_color("font_outline_color", "Button", Color(0.08, 0.04, 0.03, 0.85))
	t.set_stylebox("panel", "PanelContainer", caixa("painel", 26, 18)); t.set_stylebox("normal", "LineEdit", caixa("caixa_txt", 14, 10)); t.set_stylebox("focus", "LineEdit", caixa("caixa_txt", 14, 10))
	t.set_stylebox("panel", "TooltipPanel", caixa("dica", 14, 12)); t.set_font_size("font_size", "TooltipLabel", 16); t.set_color("font_color", "TooltipLabel", TEXTO)
	for n in ["VScrollBar", "HScrollBar"]:
		var g = StyleBoxFlat.new(); g.bg_color = Color("b98a3c"); g.set_corner_radius_all(5); g.set_content_margin_all(5); var b = StyleBoxFlat.new(); b.bg_color = Color(0, 0, 0, 0.35); b.set_corner_radius_all(5); b.set_content_margin_all(5)
		t.set_stylebox("scroll", n, b); t.set_stylebox("grabber", n, g); t.set_stylebox("grabber_highlight", n, g); t.set_stylebox("grabber_pressed", n, g)
	_t = t; return t
static func titulo_fonte() -> Font: var f = FontVariation.new(); f.base_font = load("res://fontes/Cinzel.ttf"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}; return f
static func rot(tx: String, tam := 17, cor := TEXTO, centro := false, tit := false) -> Label:
	var l = Label.new(); l.text = tx; l.add_theme_font_size_override("font_size", tam); l.add_theme_color_override("font_color", cor); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centro: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if tit: l.add_theme_font_override("font", titulo_fonte())
	return l
static func texto(tx: String, larg: float, tam := 16, cor := TEXTO) -> Label: var l = rot(tx, tam, cor); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = larg; return l
static func bot(tx: String, f: Callable, verde := false, tam := 18) -> Button:
	var b = Button.new(); b.text = tx; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", tam); b.pressed.connect(func(): Som.toca("clique", 0.8); f.call()); b.custom_minimum_size.y = 46
	if verde: for e in [["normal", "botao_verde"], ["hover", "botao_verde_foco"], ["pressed", "botao_verde"]]: var s = caixa(e[1], 16, 8); s.content_margin_left = 18; s.content_margin_right = 18; b.add_theme_stylebox_override(e[0], s)
	return b
static func painel(n := "painel", m := 26.0, pad := 18.0) -> PanelContainer: var p = PanelContainer.new(); p.add_theme_stylebox_override("panel", caixa(n, m, pad)); return p
static func im(t: Texture2D, tam: float) -> TextureRect: var r = TextureRect.new(); r.texture = t; r.custom_minimum_size = Vector2(tam, tam); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func v(s := 8) -> VBoxContainer: var c = VBoxContainer.new(); c.add_theme_constant_override("separation", s); return c
static func h(s := 8) -> HBoxContainer: var c = HBoxContainer.new(); c.add_theme_constant_override("separation", s); return c
static func rola(c: Control, tam: Vector2) -> ScrollContainer: var s = ScrollContainer.new(); s.custom_minimum_size = tam; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(c); return s
static func barra(n: String, larg: float, alt: float) -> Barra: var b = Barra.new(); b.tex = Estilo.tex("res://hud/%s.png" % n); b.custom_minimum_size = Vector2(larg, alt); return b
class Barra extends Control:
	var tex: Texture2D
	var f = 1.0
	var lento = 1.0
	var usado = false
	var tx = ""
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _process(d: float) -> void: if lento != f: lento = move_toward(lento, f, d * 0.6) if lento > f else f; queue_redraw()
	func poe(v: float, t := "") -> void:
		v = clampf(v, 0, 1)
		if not usado: lento = v; usado = true
		if v != f or t != tx: f = v; tx = t; queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(-2, -2, size.x + 4, size.y + 4), Color("1a0f10")); draw_rect(Rect2(-2, -2, size.x + 4, size.y + 4), Color("b98a3c"), false, 1.5); draw_rect(Rect2(Vector2.ZERO, size), Color("2a2228"))
		if lento > f: draw_rect(Rect2(0, 0, size.x * lento, size.y), Color(1, 0.9, 0.7, 0.55))
		if f > 0: draw_texture_rect(tex, Rect2(0, 0, size.x * f, size.y), false)
		if tx != "": var fo = get_theme_default_font(); var fs = int(size.y * 0.78); var w = fo.get_string_size(tx, 0, -1, fs).x; var p = Vector2((size.x - w) / 2, size.y / 2 + fs * 0.36); draw_string_outline(fo, p, tx, 0, -1, fs, 4, Color(0, 0, 0, 0.8)); draw_string(fo, p, tx, 0, -1, fs, Color.WHITE)
## quadrinho de item
class Casa extends Control:
	signal toque
	signal duplo
	var item = null
	var sel = false
	var vazio: Texture2D
	var apagado = false
	func _init(i = null, tam := 66.0) -> void: item = i; custom_minimum_size = Vector2(tam, tam); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw); if i: tooltip_text = Dados.nome(i)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if e.double_click: duplo.emit()
			else: Som.toca("clique", 0.6); toque.emit()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: duplo.emit(); accept_event()
	func _get_minimum_size() -> Vector2: return custom_minimum_size
	func _draw() -> void:
		var r = Rect2(Vector2.ZERO, size); draw_texture_rect(Estilo.tex("res://hud/casa_%d.png" % (int(item.t) if item and item.id != "carga" else 0)), r, false)
		if item:
			draw_texture_rect(Dados.icone(item), r.grow(-size.x * 0.11), false, Color(0.45, 0.42, 0.45) if apagado else Color.WHITE); var fo = get_theme_default_font(); var fs = int(size.x * 0.235)
			if item.id != "carga": _t(fo, Vector2(6, fs + 1), Dados.NIVEIS[int(item.t)], fs, Dados.COR_NIVEL[int(item.t)].lightened(0.35))
			if int(item.get("n", 1)) > 1: var s = str(int(item.n)); _t(fo, Vector2(size.x - 6 - fo.get_string_size(s, 0, -1, fs).x, size.y - 6), s, fs, Color.WHITE)
			if int(item.get("e", 0)) > 0: for k in int(item.e): var c = Vector2(size.x - 10 - k * 9, 11); draw_colored_polygon([c + Vector2(0, -5), c + Vector2(4, 0), c + Vector2(0, 5), c + Vector2(-4, 0)], Color("8affc8"))
			if int(item.get("q", 0)) > 0: for k in int(item.q): draw_circle(Vector2(9 + k * 7, size.y - 9), 2.6, Color("ffd76a"))
		elif vazio: draw_texture_rect(vazio, r.grow(-size.x * 0.17), false, Color(0.05, 0.05, 0.08, 0.55))
		if sel: draw_rect(r.grow(1), Color("fff0c0"), false, 3)
		elif is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()): draw_rect(r.grow(-2), Color(1, 1, 1, 0.10))
	func _t(fo, p, s, fs, c) -> void: draw_string_outline(fo, p, s, 0, -1, fs, 5, Color(0, 0, 0, 0.9)); draw_string(fo, p, s, 0, -1, fs, c)
