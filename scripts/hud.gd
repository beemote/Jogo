class_name Hud extends CanvasLayer
## Interface de jogo: placa do jogador, habilidades, minimapa, alvo, avisos, números de dano e janelas.
var P
var raiz: Control
var jogo: Control
var cima: Control
var jan: Control = null
var jan_nome = ""
var b_vida: Estilo.Barra
var b_en: Estilo.Barra
var l_reis: Label
var l_forca: Label
var l_miss: Label
var l_miss_t: Label
var l_reg: Label
var l_hora: Label
var p_alvo: PanelContainer
var l_alvo: Label
var b_alvo: Estilo.Barra
var avisos: VBoxContainer
var achados: VBoxContainer
var b_acao: Estilo.Barra
var numeros: Array = []
var estados_v: Control
var mini_v: Mini
var veu: ColorRect
var bots: Array = []
var joy: Joystick
var grande: Label
var grande2: Label
var fps: Label
var aba = {}
var rede_v: Control     ## conversa, grupo e convites

func _ready() -> void:
	layer = 5; raiz = Control.new(); raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.theme = Estilo.tema(); add_child(raiz)
	cima = Camada.new(); cima.H = self; cima.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cima.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(cima)
	jogo = Control.new(); jogo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); jogo.mouse_filter = Control.MOUSE_FILTER_IGNORE; jogo.visible = false; raiz.add_child(jogo)
	_placa(); _mini(); _barra(); _alvo(); _textos(); rede_v = load("res://scripts/hud_rede.gd").new(); rede_v.H = self; rede_v.P = P; jogo.add_child(rede_v)
	veu = ColorRect.new(); veu.color = Color(0, 0, 0, 0); veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); veu.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(veu)
	Jogo.aviso.connect(avisa); Jogo.ganhou.connect(_ganhou); Jogo.talento_subiu.connect(_talento); Jogo.missao_mudou.connect(_missao); Jogo.mudou.connect(_mudou)
	get_viewport().size_changed.connect(_arruma); _arruma()
func canto(c: Control, a: Vector2, pos: Vector2) -> void: c.anchor_left = a.x; c.anchor_right = a.x; c.anchor_top = a.y; c.anchor_bottom = a.y; c.offset_left = pos.x; c.offset_top = pos.y; c.offset_right = pos.x; c.offset_bottom = pos.y
func _arruma() -> void:
	var m = 0.0
	if OS.has_feature("mobile"): var s = DisplayServer.get_display_safe_area(); var w = DisplayServer.window_get_size(); var e = raiz.get_viewport_rect().size.x / maxf(w.x, 1); m = maxf(s.position.x, w.x - s.end.x) * e
	jogo.offset_left = m; jogo.offset_right = -m

func _placa() -> void:
	var p = Estilo.painel("painel_claro", 18, 12); canto(p, Vector2(0, 0), Vector2(14, 12)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; jogo.add_child(p); var v = Estilo.v(7); p.add_child(v); var h = Estilo.h(10); v.add_child(h)
	var n = Estilo.rot("", 18, Estilo.OURO, false, true); n.name = "nome"; n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(n); l_forca = Estilo.rot("", 15, Estilo.FRACO); h.add_child(l_forca)
	b_vida = Estilo.barra("b_vida", 262, 21); v.add_child(b_vida); b_en = Estilo.barra("b_energia", 262, 13); v.add_child(b_en)
	var r = Estilo.h(5); r.add_child(Estilo.im(Estilo.tex("res://icones/reis.png"), 22)); l_reis = Estilo.rot("0", 16, Color("ffd76a")); r.add_child(l_reis); v.add_child(r)
	estados_v = Control.new(); estados_v.set_script(null); canto(estados_v, Vector2.ZERO, Vector2(18, 136)); jogo.add_child(estados_v)
func _mini() -> void:
	mini_v = Mini.new(); mini_v.P = P; canto(mini_v, Vector2(1, 0), Vector2(-198, 10)); mini_v.custom_minimum_size = Vector2(184, 184); mini_v.size = Vector2(184, 184); jogo.add_child(mini_v)
	l_reg = Estilo.rot("", 16, Estilo.OURO, true, true); canto(l_reg, Vector2(1, 0), Vector2(-226, 192)); l_reg.custom_minimum_size.x = 240; jogo.add_child(l_reg); l_hora = Estilo.rot("", 14, Estilo.FRACO, true); canto(l_hora, Vector2(1, 0), Vector2(-226, 212)); l_hora.custom_minimum_size.x = 240; jogo.add_child(l_hora)
	var c = Estilo.painel("dica", 12, 10); c.modulate.a = 0.92; canto(c, Vector2(0, 0) if P.toque else Vector2(1, 0), Vector2(18, 146) if P.toque else Vector2(-266, 240)); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; jogo.add_child(c); var v = Estilo.v(2); c.add_child(v); l_miss_t = Estilo.rot("", 16, Estilo.OURO); v.add_child(l_miss_t); l_miss = Estilo.texto("", 232, 14); v.add_child(l_miss)
	fps = Estilo.rot("", 13, Color("9aa")); canto(fps, Vector2(1, 0), Vector2(-250, 8)); jogo.add_child(fps)
const MENU := [["mochila", "bolsa_terra", "Mochila (I)"], ["habilidades", "foco_raio", "Habilidades (P)"], ["talentos", "florescer_vida", "Talentos (K)"], ["missoes", "olho_vento", "Missões (J)"], ["mapa", "puxar_luz", "Mapa (M)"], ["opcoes", "giro_aco", "Opções (O)"]]
func _barra() -> void:
	b_acao = Estilo.barra("b_cast", 260, 20); canto(b_acao, Vector2(0.5, 1), Vector2(-130, -168)); b_acao.visible = false; jogo.add_child(b_acao)
	if P.toque:
		joy = Joystick.new(); joy.P = P; canto(joy, Vector2(0, 1), Vector2(20, -330)); joy.size = Vector2(330, 320); jogo.add_child(joy)
		var c = Vector2(-104, -104); _b("", 118, "acao", c)
		for q in [["Q", 192, 176], ["W", 232, 184], ["E", 272, 176]]: var a = deg_to_rad(q[1] - 8 if q[0] == "Q" else (q[1] if q[0] == "W" else q[1] + 6)); _b(q[0], 88, "magia", c + Vector2(cos(a), sin(a)) * 150)
		for q in [["R", 186], ["D", 207], ["F", 228], ["pocao", 249], ["comida", 270]]: var a = deg_to_rad(q[1] - 2); _b("" if q[0].length() > 1 else q[0], 64, q[0] if q[0].length() > 1 else "magia", c + Vector2(cos(a), sin(a)) * 252)
		var ax = deg_to_rad(222); _b("X", 82, "magia", c + Vector2(cos(ax), sin(ax)) * 346)
		_b("", 58, "montar", Vector2(-52, -444))
	else:
		var p = Estilo.painel("faixa", 18, 0); canto(p, Vector2(0.5, 1), Vector2(-437, -84)); p.custom_minimum_size = Vector2(874, 66); p.modulate.a = 0.93; jogo.add_child(p); var x = -389.0
		for q in [["Q", 80, "magia"], ["W", 80, "magia"], ["E", 80, "magia"], ["R", 66, "magia"], ["D", 66, "magia"], ["F", 66, "magia"], ["X", 76, "magia"], ["1", 60, "pocao"], ["2", 60, "comida"], ["G", 60, "montar"]]:
			var b = _b(q[0], q[1], q[2], Vector2(0, 0)); canto(b, Vector2(0.5, 1), Vector2(x, -58 - q[1] / 2.0)); b.size = Vector2(q[1], q[1]); x += q[1] + (10 if q[0] not in ["E", "F", "X"] else 22)
	var m = Estilo.h(6) if P.toque else Estilo.v(6); canto(m, Vector2(0.5, 0) if P.toque else Vector2(1, 1), Vector2(-168, 10) if P.toque else Vector2(-64, -352)); jogo.add_child(m)
	for q in MENU:
		var b = TextureButton.new(); b.texture_normal = BotaoMagia.redondo(Estilo.tex("res://hud/magias/%s.png" % q[1])); b.ignore_texture_size = true; b.stretch_mode = TextureButton.STRETCH_SCALE; b.custom_minimum_size = Vector2(50, 50); b.tooltip_text = q[2]; b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(func(): janela(q[0])); m.add_child(b); var a = Estilo.im(Estilo.tex("res://hud/aro_fino.png"), 50); b.add_child(a)
func _b(t: String, tam: float, tp: String, c: Vector2) -> BotaoMagia:
	var b = BotaoMagia.new(t if tp == "magia" else "", tam, tp); b.P = P; b.rotulo = t; if tp == "acao": b.tex = Estilo.tex("res://hud/magias/adagas_aco.png"); elif_montar(b, tp)
	elif_montar(b, tp); canto(b, Vector2(1, 1), c - Vector2(tam, tam) / 2); b.size = Vector2(tam, tam); jogo.add_child(b); bots.append(b); return b
func elif_montar(b: BotaoMagia, tp: String) -> void: if tp == "montar": b.tex = Estilo.tex("res://hud/magias/montar_terra.png")
func _alvo() -> void:
	p_alvo = Estilo.painel("painel_claro", 18, 10); canto(p_alvo, Vector2(0.5, 0), Vector2(-160, 70 if P.toque else 12)); p_alvo.mouse_filter = Control.MOUSE_FILTER_IGNORE; jogo.add_child(p_alvo); var v = Estilo.v(5); p_alvo.add_child(v); l_alvo = Estilo.rot("", 17, Color("ffb0a0"), true); v.add_child(l_alvo); b_alvo = Estilo.barra("b_vida", 296, 18); v.add_child(b_alvo); p_alvo.visible = false
func _textos() -> void:
	avisos = Estilo.v(2); canto(avisos, Vector2(0.5, 0.33), Vector2(-300, 0)); avisos.custom_minimum_size.x = 600; avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE; jogo.add_child(avisos); achados = Estilo.v(3); achados.mouse_filter = Control.MOUSE_FILTER_IGNORE; canto(achados, Vector2(0, 0), Vector2(18, 290 if P.toque else 190)); jogo.add_child(achados)
	grande = Estilo.rot("", 46, Color.WHITE, true, true); grande.add_theme_constant_override("outline_size", 12); canto(grande, Vector2(0.5, 0.2), Vector2(-400, 0)); grande.custom_minimum_size.x = 800; grande.modulate.a = 0; jogo.add_child(grande); grande2 = Estilo.rot("", 21, Color.WHITE, true); canto(grande2, Vector2(0.5, 0.2), Vector2(-400, 58)); grande2.custom_minimum_size.x = 800; grande2.modulate.a = 0; jogo.add_child(grande2)

func entrar() -> void: jogo.visible = true; (jogo.find_child("nome", true, false) as Label).text = Jogo.nome; _missao(); _mudou()
func _mudou() -> void: l_reis.text = Dados.dinheiro(Jogo.reis); l_forca.text = "Força %d" % Jogo.numeros().forca; if jan and jan.has_method("refaz") and jan.is_inside_tree(): jan.call_deferred("refaz")
func _missao() -> void:
	if Jogo.missao < Dados.MISSOES.size(): var m: Dictionary = Dados.MISSOES[Jogo.missao]; l_miss_t.text = m.n; l_miss.text = m.d + ("\n%d / %d" % [mini(Jogo.missao_n, m.q), m.q] if m.q > 1 and m.t != "arma" else "")
	else: l_miss_t.text = "Lenda do Ferrovento"; l_miss.text = "Você terminou a trilha principal. Fendas, arena, comércio e contratos continuam."
func _talento(k: String, n: int) -> void:
	for g in Dados.TALENTOS: if Dados.TALENTOS[g].has(k): avisa("%s subiu para o nível %d" % [Dados.TALENTOS[g][k], n], Color("a8f08a")); Som.toca("nivel", 0.8); if P.jogador: P.efe.aura(P.jogador, "luz")
func avisa(t: String, c: Color) -> void:
	for x in avisos.get_children(): if x.text == t: return
	if avisos.get_child_count() > 3: avisos.get_child(0).free()
	var l = Estilo.rot(t, 21, c, true); l.add_theme_constant_override("outline_size", 8); avisos.add_child(l); var w = l.create_tween(); w.tween_interval(1.9); w.tween_property(l, "modulate:a", 0.0, 0.5); w.tween_callback(l.queue_free)
func _ganhou(i: Dictionary, n: int) -> void:
	for x in achados.get_children(): if x.get_meta("k") == Jogo.chave(i) and x.get_meta("t") > Time.get_ticks_msec() - 2500: x.set_meta("n", x.get_meta("n") + n); x.set_meta("t", Time.get_ticks_msec()); (x.get_child(1) as Label).text = "+%d %s" % [x.get_meta("n"), Dados.nome(i)]; return
	if achados.get_child_count() > 6: achados.get_child(0).free()
	var h = Estilo.h(8); h.add_child(Estilo.Casa.new({"id": i.id, "t": i.t, "e": i.get("e", 0), "q": i.get("q", 0), "n": 1}, 40)); h.get_child(0).mouse_filter = Control.MOUSE_FILTER_IGNORE; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; var l = Estilo.rot("+%d %s" % [n, Dados.nome(i)], 17, Dados.COR_NIVEL[int(i.t)].lightened(0.3)); h.add_child(l); h.set_meta("k", Jogo.chave(i)); h.set_meta("n", n); h.set_meta("t", Time.get_ticks_msec()); achados.add_child(h)
func numero(p: Vector3, t: String, c: Color, e: float) -> void: if numeros.size() < 40: numeros.append({"p": p, "t": t, "c": c, "e": e, "v": 0.0, "x": randf_range(-14, 14)})
func barra_acao(t: String, f: float) -> void: b_acao.visible = t != ""; b_acao.poe(f, t)
func lugar(n: String, s: String, c: Color) -> void: grande.text = n; grande2.text = s; grande2.add_theme_color_override("font_color", c); for l in [grande, grande2]: var t: Tween = l.create_tween(); t.tween_property(l, "modulate:a", 1.0, 0.5); t.tween_interval(1.9); t.tween_property(l, "modulate:a", 0.0, 0.8)
func escurece() -> void: veu.color.a = 1.0; var t = create_tween(); t.tween_property(veu, "color:a", 0.0, 0.8)
func tapado() -> bool: return jan != null

func _process(d: float) -> void:
	for n in numeros.duplicate(): n.v += d; if n.v > 0.95: numeros.erase(n)
	cima.queue_redraw(); var J = P.jogador
	if J == null: return
	b_vida.poe(J.vida / J.vida_max, "%d / %d" % [J.vida, J.vida_max]); b_en.poe(J.energia / J.energia_max); l_reis.text = Dados.dinheiro(Jogo.reis)
	if not J.prep.is_empty() and J.prep.c > 0.35: barra_acao(Dados.HAB[J.prep.id].n, 1.0 - J.prep.t / J.prep.c); b_acao.set_meta("m", 1)
	elif b_acao.has_meta("m"): b_acao.remove_meta("m"); barra_acao("", 0)
	var a = P.alvo; p_alvo.visible = a != null and is_instance_valid(a)
	if p_alvo.visible: l_alvo.text = "%s  %s" % [a.nome, Dados.NIVEIS[a.t]]; b_alvo.poe(a.vida / a.vida_max, "%s" % Dados.dinheiro(a.vida))
	if Engine.get_process_frames() % 15 == 0:
		for x in achados.get_children(): if x.get_meta("t") < Time.get_ticks_msec() - 3200: x.queue_free()
		var c: bool = P.mundo.na_cidade(J.position); var f = Mundo.faixa(J.position.x, J.position.z); l_reg.text = P.nome_lugar(J.position); var hh = int(Jogo.tempo * 24); l_hora.text = "%s   %02d:%02d" % ["Cidade" if c else ("Arena" if P.mundo.inst and P.mundo.inst.tipo == "arena" else "Nível %s · %s" % [Dados.NIVEIS[f], Dados.PERIGO[f][0]]), hh, int(fmod(Jogo.tempo * 24, 1) * 6) * 10]; l_hora.add_theme_color_override("font_color", Dados.PERIGO[1 if c else f][1]); fps.text = "%d fps" % Engine.get_frames_per_second(); _est(J)
func _est(J: Ator) -> void:
	for c in estados_v.get_children(): c.queue_free()
	var x = 0
	for k in J.estados:
		if k == "firme": continue
		var ic: String = {"furia": "punho_sangue", "pressa": "bota_vento", "escudo": "escudo_aco", "sede": "cura_sangue", "regen": "cura_vida", "defesa": "escudo_reflete_luz", "energia": "purificar_luz", "ligeiro": "corte_duplo_aco", "forte": "punho_sangue", "farto": "folha_vida", "robusto": "escudo_terra", "agil": "corte_duplo_aco", "veloz": "bota_vento", "vigor": "purificar_luz", "sanguineo": "cura_sangue", "oculto": "sombra_sombra", "queima": "bola_fogo_fogo", "veneno": "veneno_veneno", "sangra": "sangue_sangue", "lento": "floco_gelo", "preso": "prisao_gelo", "atordoado": "raio_luz", "silencio": "corrente_raio", "reflete": "escudo_reflete_luz"}.get(k, "foco_raio"); var i = Estilo.im(Estilo.tex("res://hud/magias/%s.png" % ic), 30); i.position = Vector2(x, 0); estados_v.add_child(i); var l = Estilo.rot(str(int(ceil(J.estados[k][0]))), 13); l.position = Vector2(x + 8, 26); estados_v.add_child(l); x += 34

# ------------------------------------------------------------------ janelas
const ONLINE := ["amigos", "social", "pessoa", "conversa", "feira", "troca"]
func janela(n: String, extra = null) -> void:
	if jan_nome == n and extra == null: fechar(); return
	fechar(true); jan_nome = n; jan = load("res://scripts/janelas_online.gd" if n in ONLINE else "res://scripts/janelas.gd").new(); jan.H = self; jan.P = P; jan.tipo = n; jan.extra = extra; raiz.add_child(jan); Som.toca("abrir", 0.8)
	if P.jogador: P.jogador.direcao = Vector3.ZERO
	P.segura_mouse = false
func abre_oficina(of: String) -> void: janela("oficina", of)
func fechar(mudo := false) -> void:
	if jan: jan.queue_free(); jan = null; jan_nome = ""; if not mudo: Som.toca("fechar", 0.8)
func voltar() -> void:
	if jan:
		if not jan_nome in ["morte", "fala"]: fechar()
	elif Jogo.jogando: janela("opcoes")
func morreu(quem: String, perda: String) -> void: fechar(true); await get_tree().create_timer(1.6).timeout; janela("morte", [quem, perda])

# ------------------------------------------------------------------ camada desenhada sobre o mundo
class Camada extends Control:
	var H
	func _draw() -> void:
		var P = H.P; if P.jogador == null: return
		var cam: Camera3D = P.cam; var fo: Font = Estilo.tema().default_font; var J = P.jogador; var tela = Rect2(-60, -60, size.x + 120, size.y + 120)
		for n in P.npcs:
			if n.p.distance_to(J.position) > 26: continue
			var s = cam.unproject_position(n.p + Vector3(0, 2.25, 0)); if not tela.has_point(s): continue
			if n.titulo != "": _t(fo, s, n.titulo, 17, Color("ffe2a0")); _t(fo, s + Vector2(0, 16), n.nome, 13, Color("d8d0c0"))
			else: _t(fo, s, n.nome, 14, Color("a8d0ff"))
		for b in P.baus:
			if b.cheio and b.get("titulo", "") != "" and b.p.distance_to(J.position) < 22: var s = cam.unproject_position(b.p + Vector3(0, b.get("alt", 0.8) + 0.5, 0)); if tela.has_point(s): _t(fo, s, b.titulo, 16, Color("ffe2a0")); if b.tipo == "viagem": _t(fo, s + Vector2(0, 17), b.sub, 13, b.cor)
			if b.cheio and b.tipo == "entrada" and b.p.distance_to(J.position) < 22: var s = cam.unproject_position(b.p + Vector3(0, b.get("alt", 0.8) + 0.5, 0)); _t(fo, s + Vector2(0, 17), "Nível " + Dados.NIVEIS[b.t], 13, Dados.COR_NIVEL[b.t].lightened(0.6))
		for c in P.criaturas:
			if c.morto: if c.couro > 0 and c.dist(J) < 9: _t(fo, cam.unproject_position(c.position + Vector3(0, 0.8, 0)), "Esfolar", 14, Color("e8c890"))
			if c.morto: continue
			var s = cam.unproject_position(c.position + Vector3(0, c.alt_corpo + 0.35, 0)); if not tela.has_point(s): continue
			var lar = 110.0 if c.chefe != "" else (74.0 if c.lider else 54.0); var ativo: bool = c.vida < c.vida_max or P.alvo == c or c.alvo == J
			if ativo: draw_rect(Rect2(s.x - lar / 2 - 1.5, s.y - 1.5, lar + 3, 8), Color(0.05, 0.02, 0.03, 0.9)); draw_rect(Rect2(s.x - lar / 2, s.y, lar * c.vida / c.vida_max, 5), Color("e8463c") if c.bravo else Color("e8b03c")); if not c.prep.is_empty(): draw_rect(Rect2(s.x - lar / 2, s.y + 7, lar * (1 - c.prep.t / c.prep.c), 3), Color("c89aff"))
			if (Jogo.opcoes.nomes and c.alvo == null) or P.alvo == c or c.lider or c.chefe != "": _t(fo, s - Vector2(0, 5), "%s %s" % [c.nome, Dados.NIVEIS[c.t]], 17 if c.chefe != "" else 13, Color("ff9a5a") if c.lider or c.chefe != "" else (Color("f0d8d0") if c.bravo else Color("e8e0b0")))
			if c.estados.has("atordoado"): _t(fo, s - Vector2(0, 22), "Atordoado", 14, Color("ffe060"))
		if P.on: _outros(fo, cam, J, P.on, tela)
		if not P.guia.is_empty() and P.guia.has("p") and not H.tapado(): _guia(fo, cam, J)
		if not P.toque and not H.tapado():
			var o: Dictionary = P.sob(get_viewport().get_mouse_position())
			if o.get("tipo", "") == "coletar": var r: Dictionary = o.alvo; _t(fo, cam.unproject_position(r.p + Vector3(0, 2.6 if r.id == "madeira" else 1.2, 0)), "%s  %d/%d" % [Dados.MAT[r.id][1][r.t], r.cheio, r.tot], 15, Dados.COR_NIVEL[r.t].lightened(0.35))
		var s2 = cam.unproject_position(J.position + Vector3(0, 2.15 + (0.8 if Jogo.montado else 0.0), 0)); _t(fo, s2, Jogo.nome, 14, Color("c8f0ff"))
		for n in H.numeros:
			var k: float = n.v / 0.95; var s = cam.unproject_position(n.p) + Vector2(n.x * (1 + k), -46 * (1 - pow(1 - k, 2.5))); var e: float = n.e * (1.0 + 0.55 * maxf(0, 1 - n.v * 8)); _t(fo, s, n.t, int(21 * e), Color(n.c, 1.0 - smoothstep(0.65, 1.0, k)))
	func _outros(fo: Font, cam: Camera3D, J, on, tela: Rect2) -> void:
		for o in on.gente.values():
			if not o.visible or o.dist(J) > 32: continue
			var s = cam.unproject_position(o.position + Vector3(0, 2.15 + (0.8 if o.sinais & 2 else 0.0), 0)); if not tela.has_point(s): continue
			var h: bool = on.hostil(o); var am: bool = on.amigo(o); var cor = Color("ff6a5a") if h else (Color("7fe8a0") if am else Color("e8e4f0")); var tg: String = o.ficha.get("tag", "")
			if h or am or o.vida < o.vida_max: draw_rect(Rect2(s.x - 33.5, s.y - 1.5, 67, 8), Color(0.05, 0.02, 0.03, 0.9)); draw_rect(Rect2(s.x - 32, s.y, 64 * clampf(o.vida / o.vida_max, 0, 1), 5), Color("e8463c") if h else Color("5ad06a"))
			_t(fo, s - Vector2(0, 5), ("[%s] " % tg if tg != "" else "") + o.nome, 15, cor); if o.sinais & 8: _t(fo, s - Vector2(0, 22), "hostil", 12, Color("ff6a5a"))
		if on.torre.size() > 0 and on.torre_no and J.position.distance_to(on.torre_no.position) < 40:
			var s = cam.unproject_position(on.torre_no.position + Vector3(0, 6.4, 0)); _t(fo, s, "Torre de " + Mundo.zona.nome, 17, Color("ffe2a0")); _t(fo, s + Vector2(0, 18), "Domínio de " + on.torre[1] if on.torre[1] != "" else "Sem dono: fique aqui com sua guilda para tomar", 14, Color("d8d0c0"))
			if on.torre[2] != "": draw_rect(Rect2(s.x - 71, s.y + 25, 142, 10), Color(0, 0, 0, 0.8)); draw_rect(Rect2(s.x - 70, s.y + 26, 140 * on.torre[3], 8), Color("ffd14a")); _t(fo, s + Vector2(0, 50), on.torre[2] + " está tomando", 14, Color("ffd14a"))
	func _guia(fo: Font, cam: Camera3D, J) -> void:
		var g = P_().guia; var p: Vector3 = g.p + Vector3(0, g.alt, 0); var tt = Time.get_ticks_msec() * 0.001; var s = cam.unproject_position(p); var m = Rect2(Vector2(90, 90), size - Vector2(180, 210)); var perto = J.position.distance_to(g.p) < 26 and m.has_point(s)
		if perto:
			s.y += sin(tt * 4) * 6; draw_colored_polygon([s + Vector2(0, 13), s + Vector2(-13, -7), s + Vector2(0, -2), s + Vector2(13, -7)], Color("2a1804")); draw_colored_polygon([s + Vector2(0, 10), s + Vector2(-9, -5), s + Vector2(0, -1), s + Vector2(9, -5)], Color("ffd14a")); return
		var v = Vector2(g.p.x - J.position.x, g.p.z - J.position.z).rotated(PI / 4).normalized(); var c = cam.unproject_position(J.position + Vector3(0, 0.9, 0)); var q = c + v * Vector2(150, 118) * (1.0 + 0.04 * sin(tt * 5)); var l = Vector2(-v.y, v.x)
		draw_colored_polygon([q + v * 24, q - v * 12 + l * 18, q - v * 4, q - v * 12 - l * 18], Color("2a1804")); draw_colored_polygon([q + v * 18, q - v * 8 + l * 12, q - v * 2, q - v * 8 - l * 12], Color("ffd14a")); _t(fo, q - v * 26 + Vector2(0, 5), "%d m" % J.position.distance_to(g.p), 14, Color("ffe9b0"))
	func P_(): return H.P
	func _t(fo: Font, p: Vector2, s: String, fs: int, c: Color) -> void:
		var w = fo.get_string_size(s, 0, -1, fs).x; p = (p - Vector2(w / 2, 0)).round(); draw_string_outline(fo, p, s, 0, -1, fs, 5, Color(0.03, 0.02, 0.04, 0.85 * c.a)); draw_string(fo, p, s, 0, -1, fs, c)
class Mini extends Control:
	var P
	var mat: ShaderMaterial
	var fundo: ColorRect
	func _ready() -> void:
		fundo = ColorRect.new(); fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fundo.mouse_filter = MOUSE_FILTER_IGNORE; var s = Shader.new(); s.code = "shader_type canvas_item; uniform sampler2D m : filter_linear; uniform vec2 c; uniform float z = 0.13; void fragment(){ vec2 q = UV - 0.5; float a = 0.785398; q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * q; vec3 k = texture(m, c + q * z).rgb; COLOR = vec4(k * 1.05, smoothstep(0.47, 0.46, length(UV - 0.5))); }"; mat = ShaderMaterial.new(); mat.shader = s; fundo.material = mat; fundo.show_behind_parent = true; add_child(fundo); mouse_filter = MOUSE_FILTER_STOP
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: P.hud.janela("mapa"); accept_event()
	func _process(_d: float) -> void:
		if P.jogador == null: return
		if mat.get_shader_parameter("m") == null and P.mundo.mapa_tex: mat.set_shader_parameter("m", P.mundo.mapa_tex)
		var i = P.mundo.inst; mat.set_shader_parameter("m", i.mapa if i else P.mundo.mapa_tex); mat.set_shader_parameter("z", 83.2 / (Instancia.LADO if i else Mundo.T))
		mat.set_shader_parameter("c", Vector2(P.jogador.position.x - Instancia.ORI.x, P.jogador.position.z - Instancia.ORI.y) / Instancia.LADO if i else Vector2((P.jogador.position.x + Mundo.M) / Mundo.T, (P.jogador.position.z + Mundo.M) / Mundo.T)); queue_redraw()
	func _pt(p: Vector3) -> Vector2: var v = Vector2(p.x - P.jogador.position.x, p.z - P.jogador.position.z).rotated(PI / 4) / 83.2 * size.x; return size / 2 + v
	func _draw() -> void:
		if P.jogador == null: return
		var c = size / 2; var lim = size.x * 0.44
		for r in P.mundo.recursos: if r.cheio > 0 and absf(r.p.x - P.jogador.position.x) < 42 and absf(r.p.z - P.jogador.position.z) < 42: var q = _pt(r.p); if q.distance_to(c) < lim: draw_circle(q, 2.2, Color({"madeira": "b8804a", "pedra": "d0d0d0", "minerio": "ff9a4a", "fibra": "a8e060", "peixe": "6ab8ff"}[r.id]))
		for a in P.criaturas: if not a.morto: var q = _pt(a.position); if q.distance_to(c) < lim: draw_circle(q, 5.0 if a.chefe != "" else 2.8, Color("ff4a3a") if a.bravo else Color("ffd04a"))
		for n in P.npcs: if n.of != "": var q = _pt(n.p); if q.distance_to(c) < lim: draw_circle(q, 3.6, Color("241a10")); draw_circle(q, 2.6, Color("7fe0ff"))
		for b in P.baus: if b.cheio and b.tipo in ["entrada", "saida"]: var q = _pt(b.p); if q.distance_to(c) < lim: draw_circle(q, 5, Color("1a1024")); draw_circle(q, 3.8, Color("b08aff"))
		for b in P.baus: if b.tipo == "viagem": var q = _pt(b.p); q = c + (q - c).limit_length(lim); draw_circle(q, 5, Color("101418")); draw_circle(q, 3.8, b.cor)
		if P.on: for o in P.on.gente.values(): if o.visible and not o.morto: var q = _pt(o.position); if P.on.amigo(o) or q.distance_to(c) < lim: q = c + (q - c).limit_length(lim); draw_circle(q, 4.4, Color("101418")); draw_circle(q, 3.3, Color("ff4a3a") if P.on.hostil(o) else (Color("6af08a") if P.on.amigo(o) else Color("f0f0ff")))
		if P.guia.has("p"): var q = _pt(P.guia.p); q = c + (q - c).limit_length(lim); draw_circle(q, 6.5, Color("2a1804")); draw_circle(q, 5, Color("ffd14a"))
		if Jogo.tumulo_aqui(): var q = _pt(Vector3(Jogo.tumulo.x, 0, Jogo.tumulo.z)); q = c + (q - c).limit_length(lim); draw_circle(q, 5, Color("fff0a0"))
		var y: float = P.jogador.rotation.y - PI / 4; var f = Vector2(sin(y), cos(y)); var l = Vector2(f.y, -f.x); draw_colored_polygon([c + f * 9, c - f * 6 + l * 6, c - f * 3, c - f * 6 - l * 6], Color.WHITE); draw_texture_rect(Estilo.tex("res://hud/mini.png"), Rect2(Vector2.ZERO, size), false)
class Joystick extends Control:
	var P
	var dedo = -1
	var centro = Vector2.ZERO
	var v = Vector2.ZERO
	func _init() -> void: mouse_filter = MOUSE_FILTER_STOP
	func _input(e: InputEvent) -> void:
		if P.hud.tapado() or not is_visible_in_tree():
			if dedo >= 0: dedo = -1; v = Vector2.ZERO; P.jogador.direcao = Vector3.ZERO; queue_redraw()
			return
		if e is InputEventScreenTouch:
			if e.pressed and dedo < 0 and get_global_rect().has_point(e.position): dedo = e.index; centro = e.position - global_position; v = Vector2.ZERO; get_viewport().set_input_as_handled(); queue_redraw()
			elif not e.pressed and e.index == dedo: dedo = -1; v = Vector2.ZERO; P.jogador.direcao = Vector3.ZERO; get_viewport().set_input_as_handled(); queue_redraw()
		elif e is InputEventScreenDrag and e.index == dedo: v = (e.position - global_position - centro).limit_length(78) / 78; P.jogador.direcao = Vector3(v.x, 0, v.y).rotated(Vector3.UP, PI / 4) if v.length() > 0.18 else Vector3.ZERO; get_viewport().set_input_as_handled(); queue_redraw()
	func _draw() -> void: var c = centro if dedo >= 0 else Vector2(130, size.y - 130); draw_circle(c, 82, Color(0, 0, 0, 0.22)); draw_arc(c, 82, 0, TAU, 48, Color(1, 0.9, 0.65, 0.45), 3, true); draw_circle(c + v * 58, 34, Color(1, 0.92, 0.7, 0.55 if dedo >= 0 else 0.3))
