extends Control
## Tabuleiro de talentos: o viajante no centro e um ramo por ofício. Arraste para andar, toque num ícone para ver.
const TAM := 1500.0
const ICONES := {"placa": "peito_placa", "couro_a": "peito_couro", "pano": "peito_pano", "c_madeira": "madeira_2", "c_pedra": "pedra_2", "c_minerio": "minerio_2", "c_fibra": "fibra_2", "c_couro": "couro_2", "c_peixe": "peixe_2", "c_sitio": "colheita_2", "o_refino": "barra_2", "o_forja": "arma_martelo_a", "o_serraria": "tabua_2", "o_curtume": "curtido_2", "o_tear": "tecido_3", "o_cantaria": "kit_2", "o_casa_c": "comida_3"}
const CORES := {"Combate": Color("e0604a"), "Coleta": Color("7cc45a"), "Ofício": Color("e0a84a")}
signal escolheu(k)
var nos := []          ## {p, r, k, t, g}
var desvio = Vector2.ZERO
var zoom = 0.5
var sel := ""
var _ini = null
var _andou = 0.0
func _init() -> void: clip_contents = true; mouse_filter = MOUSE_FILTER_STOP
func _ready() -> void:
	var tot = 0
	for g in Dados.TALENTOS: tot += Dados.TALENTOS[g].size() + 1
	var i = 0.5
	for g in Dados.TALENTOS:
		var n = Dados.TALENTOS[g].size(); var am = -PI / 2 + TAU * (i + (n - 1) / 2.0) / tot; nos.append({"p": Vector2(cos(am), sin(am)) * 215, "r": 54.0, "k": "", "t": 0, "g": g, "de": Vector2.ZERO})
		for k in Dados.TALENTOS[g]:
			var a = -PI / 2 + TAU * i / tot; var d = Vector2(cos(a), sin(a)); nos.append({"p": d * 480, "r": 37.0, "k": k, "t": 0, "g": g, "de": Vector2(cos(am), sin(am)) * 215}); i += 1
			for t in range(3, 9): nos.append({"p": d * (480 + 95 * (t - 2)), "r": 27.0, "k": k, "t": t, "g": g, "de": d * (480 + 95 * (t - 3))})
		i += 1
func _tela(p: Vector2) -> Vector2: return size / 2 + (p + desvio) * zoom
func icone(k: String, t: int) -> Texture2D:
	if t > 0:
		if k == "c_sitio": return Dados.icone({"id": "colheita", "t": t})
		if k.begins_with("c_"): return Dados.icone({"id": k.substr(2), "t": t})
		if k == "o_refino": return Dados.icone({"id": "barra", "t": t})
	return Estilo.tex("res://icones/%s.png" % ICONES.get(k, "arma_%s_a" % k))
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _ini = e.position; _andou = 0.0
			else:
				if _ini != null and _andou < 14:
					for n in nos: if n.k != "" and _tela(n.p).distance_to(e.position) < maxf(n.r * zoom, 20): sel = n.k; escolheu.emit(n.k); Som.toca("clique", 0.6); break
				_ini = null
			queue_redraw()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: zoom = clampf(zoom * (1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89), 0.27, 1.3); queue_redraw()
		accept_event()
	elif e is InputEventMouseMotion and _ini != null: _andou += e.relative.length(); desvio = (desvio + e.relative / zoom).limit_length(820); queue_redraw()
func muda_zoom(f: float) -> void: zoom = clampf(zoom * f, 0.27, 1.3); queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("17131f")); var c0 = _tela(Vector2.ZERO)
	for r in [215, 480, 575, 670, 765, 860, 955, 1050]: draw_arc(c0, r * zoom, 0, TAU, 128, Color(1, 0.86, 0.6, 0.07), 1.5, true)
	for n in nos:
		var on = n.k == "" or n.t == 0 or Jogo.niv(n.k) >= Dados.PEDE[n.t]; draw_line(_tela(n.de), _tela(n.p), Color(CORES[n.g], 0.85) if on else Color(1, 1, 1, 0.13), 4.0 if on else 2.0, true)
	var fo = get_theme_default_font()
	for n in nos:
		var p = _tela(n.p); var r = n.r * zoom; if not Rect2(-60, -60, size.x + 120, size.y + 120).has_point(p): continue
		var on = n.k == "" or n.t == 0 or Jogo.niv(n.k) >= Dados.PEDE[n.t]; var cor: Color = CORES[n.g]
		draw_circle(p, r + 4, Color(0, 0, 0, 0.6)); draw_circle(p, r, cor.darkened(0.62) if on else Color("221e2a"))
		if n.k == "": _txt(fo, p + Vector2(0, 6), n.g, int(22 * maxf(zoom, 0.68)), cor.lightened(0.5)); draw_arc(p, r, 0, TAU, 48, cor, 3, true); continue
		draw_texture_rect(icone(n.k, n.t), Rect2(p - Vector2.ONE * r * 0.78, Vector2.ONE * r * 1.56), false, Color.WHITE if on else Color(0.5, 0.5, 0.55, 0.55))
		if n.t == 0:
			var a: Array = Jogo.talentos.get(n.k, [0, 0.0]); draw_arc(p, r + 1, 0, TAU, 48, Color(0, 0, 0, 0.8), 5, true); draw_arc(p, r + 1, -PI / 2, -PI / 2 + TAU * clampf(a[1] / Dados.xp_para(int(a[0])), 0.0, 1.0), 48, Color("ffd76a"), 4, true)
			draw_circle(p + Vector2(r, r) * 0.72, 13, Color("2a1c10")); _txt(fo, p + Vector2(r, r) * 0.72 + Vector2(0, 5), str(int(a[0])), 14, Color("ffe9b0"))
		else: draw_arc(p, r, 0, TAU, 40, Dados.COR_NIVEL[n.t] if on else Color(1, 1, 1, 0.2), 2.5, true); _txt(fo, p + Vector2(0, r + 13), Dados.NIVEIS[n.t], 13, Dados.COR_NIVEL[n.t].lightened(0.35) if on else Color(1, 1, 1, 0.4))
		if n.k == sel and n.t == 0: draw_arc(p, r + 8, 0, TAU, 48, Color.WHITE, 2.5, true)
	draw_circle(c0, 46 * zoom, Color("3a2a14")); draw_arc(c0, 46 * zoom, 0, TAU, 48, Color("ffd76a"), 3, true); _txt(fo, c0 + Vector2(0, 6), Jogo.nome.left(9), 14, Color("ffe9b0"))
func _txt(fo: Font, p: Vector2, s: String, fs: int, c: Color) -> void:
	var w = fo.get_string_size(s, 0, -1, fs).x; draw_string_outline(fo, p - Vector2(w / 2, 0), s, 0, -1, fs, 6, Color(0.05, 0.03, 0.06)); draw_string(fo, p - Vector2(w / 2, 0), s, 0, -1, fs, c)
