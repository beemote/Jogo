class_name BotaoMagia extends Control
## Botão redondo de habilidade: recarga em relógio, mira arrastando no celular.
var P
var tecla = ""
var tipo = "magia"      ## magia, pocao, comida, acao, montar, menu
var rotulo = ""
var tex: Texture2D
var dedo = -1
var ini = Vector2.ZERO
var arrasto = Vector2.ZERO
var ultimo = 0.0
var brilha = 0.0
static var _mask = {}
static var _pl: StyleBox
static func plaq() -> StyleBox:
	if _pl == null: _pl = Estilo.caixa("dica", 8, 2)
	return _pl
func _init(t: String, tam: float, tp := "magia") -> void: tecla = t; tipo = tp; custom_minimum_size = Vector2(tam, tam); size = custom_minimum_size; mouse_filter = MOUSE_FILTER_STOP; tooltip_text = " "
func hab() -> String: return Jogo.habilidades().get(tecla, "")
static func redondo(t: Texture2D) -> Texture2D:
	if t == null: return null
	if not _mask.has(t.resource_path):
		var i = t.get_image(); i = i.duplicate(); if i.is_compressed(): i.decompress()
		i.convert(Image.FORMAT_RGBA8); var n = i.get_width()
		for y in n: for x in n: var r = Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length(); var c = i.get_pixel(x, y); c.a *= clampf(n / 2.0 - r, 0, 1); i.set_pixel(x, y, c)
		_mask[t.resource_path] = ImageTexture.create_from_image(i)
	return _mask[t.resource_path]
func _process(d: float) -> void:
	if P.jogador == null: return
	var r = resta()[0] as float
	if ultimo > 0 and r <= 0: brilha = 1.0
	ultimo = r; brilha = maxf(0, brilha - d * 2.5); queue_redraw()
	if dedo >= 0 and tipo == "magia": P.mostra_mira(tecla, ponto())
func resta() -> Array:
	var J = P.jogador
	if tipo == "magia": var h = hab(); return [J.recarga.get(h, 0.0), Dados.HAB[h].cd if h != "" else 1.0]
	if tipo in ["pocao", "comida"]: return [J.recarga.get(tipo, 0.0), 40.0 if tipo == "pocao" else 25.0]
	if tipo == "acao": return [J.espera_atk, maxf(J.linha().vel, 0.1)]
	return [0.0, 1.0]
func ponto() -> Vector3:
	var h = hab()
	if h == "": return P.jogador.position
	if arrasto.length() < 22: return P.ponto_auto(h)
	var v = Vector3(arrasto.x, 0, arrasto.y).rotated(Vector3.UP, PI / 4) / 95.0; return P.jogador.position + v.limit_length(1.0) * maxf(Dados.HAB[h].get("alc", 1.0), 1.0)
func dentro(p: Vector2) -> bool: return is_visible_in_tree() and (p - global_position - size / 2).length() < size.x / 2 + 5
func _input(e: InputEvent) -> void:
	if P.hud.tapado() or not P.toque: return
	if e is InputEventScreenTouch:
		if e.pressed and dedo < 0 and dentro(e.position): dedo = e.index; ini = e.position; arrasto = Vector2.ZERO; get_viewport().set_input_as_handled(); _aperta()
		elif not e.pressed and e.index == dedo:
			dedo = -1; get_viewport().set_input_as_handled()
			if tipo == "magia": P.solta_mira(tecla, ponto()) if arrasto.length() < 190 else P.mira_no.hide()
	elif e is InputEventScreenDrag and e.index == dedo: arrasto = e.position - ini; get_viewport().set_input_as_handled()
func _gui_input(e: InputEvent) -> void:
	if P.toque or not (e is InputEventMouseButton) or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
	if tipo == "magia": P.solta_mira(tecla, P.ponto_auto(hab())) if hab() != "" else null
	else: fazer()
func _aperta() -> void: if tipo != "magia": fazer()
func fazer() -> void:
	match tipo:
		"pocao", "comida": P.jogador.consumir(tipo)
		"acao": P.acao()
		"montar": P.jogador.montar_animal()
func _draw() -> void:
	var c = size / 2; var r = size.x / 2; var t: Texture2D = tex; var n = -1; var vaz = false
	if tipo == "magia":
		var h = hab(); vaz = h == ""
		if not vaz: t = Estilo.tex("res://hud/magias/%s.png" % Dados.HAB[h].ic)
	elif tipo in ["pocao", "comida"]: vaz = not Jogo.equip.has(tipo); if not vaz: t = Dados.icone(Jogo.equip[tipo]); n = int(Jogo.equip[tipo].n)
	if vaz and tipo == "magia" and P.toque: return
	draw_circle(c, r + 2, Color(0, 0, 0, 0.45))
	draw_texture_rect(Estilo.tex("res://hud/fundo_red.png"), Rect2(Vector2.ZERO, size), false)
	if t and not vaz:
		var q = Rect2(c - Vector2.ONE * r * 0.9, Vector2.ONE * r * 1.8); draw_texture_rect(redondo(t) if tipo in ["magia", "acao", "montar"] else t, q if tipo in ["magia", "acao", "montar"] else q.grow(-r * 0.25), false)
	if P.jogador and not vaz:
		var a = resta(); var f: float = a[0] / a[1]; var sem: bool = tipo == "magia" and P.jogador.energia < Dados.HAB[hab()].get("en", 0)
		if f > 0:
			var pts = PackedVector2Array([c])
			for k in 33: var g = -PI / 2 - TAU * f * k / 32.0; pts.append(c + Vector2(cos(g), sin(g)) * r * 0.9)
			draw_colored_polygon(pts, Color(0.03, 0.02, 0.05, 0.74))
			var fo = get_theme_default_font(); var s = ("%.1f" % a[0]) if a[0] < 3 else str(int(ceil(a[0]))); var fs = int(r * 0.78); _s(fo, c + Vector2(-fo.get_string_size(s, 0, -1, fs).x / 2, fs * 0.36), s, fs, Color.WHITE)
		elif sem: draw_circle(c, r * 0.9, Color(0.05, 0.1, 0.4, 0.55))
	draw_texture_rect(Estilo.tex("res://hud/aro_fino.png"), Rect2(Vector2.ZERO, size), false)
	if brilha > 0: draw_arc(c, r * (1.0 + 0.25 * (1 - brilha)), 0, TAU, 40, Color(1, 0.95, 0.7, brilha), 5, true)
	if dedo >= 0: draw_arc(c, r + 3, 0, TAU, 40, Color("8fe0ff"), 4, true); if arrasto.length() > 22: draw_circle(c + arrasto.limit_length(95), 15, Color(0.6, 0.9, 1, 0.5)); draw_arc(c, 95, 0, TAU, 48, Color(0.6, 0.9, 1, 0.25), 2, true)
	var fo2 = get_theme_default_font(); var l = rotulo if rotulo != "" else tecla
	if not P.toque and l != "": var w = fo2.get_string_size(l, 0, -1, 15).x + 10; draw_style_box(plaq(), Rect2(c.x - w / 2 - 2, size.y - 13, w + 4, 21)); draw_string(fo2, Vector2(c.x - w / 2 + 5, size.y + 3), l, 0, -1, 15, Estilo.OURO)
	if n > 0: _s(fo2, Vector2(size.x - 24, 16), str(n), 16, Color.WHITE)
func _s(fo: Font, p: Vector2, s: String, fs: int, c: Color) -> void: draw_string_outline(fo, p, s, 0, -1, fs, 6, Color(0, 0, 0, 0.9)); draw_string(fo, p, s, 0, -1, fs, c)
func _get_tooltip(_p: Vector2) -> String:
	if tipo != "magia" or hab() == "": return {"pocao": "Poção equipada", "comida": "Comida equipada", "montar": "Montar / desmontar", "acao": "Atacar ou coletar o mais próximo"}.get(tipo, "")
	var h: Dictionary = Dados.HAB[hab()]; return "%s\n%s\nRecarga %ss   Energia %d" % [h.n, h.d, h.cd, h.get("en", 0)]
