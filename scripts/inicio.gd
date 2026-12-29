extends CanvasLayer
## Carregamento, tela inicial e criação de personagem.
var P
var raiz: Control
var fase = "carga"
var barra: Estilo.Barra
var dica: Label
var cx: Control
var boneco: Node3D
var palco: SubViewport
var completo = true
var visual = {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": false, "pele": 1}
var arma = "espada"
var nome: LineEdit
var vaga = 0
func _ready() -> void:
	layer = 10; raiz = Control.new(); raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); raiz.theme = Estilo.tema(); add_child(raiz); _carga()
func limpa() -> void: for c in raiz.get_children(): raiz.remove_child(c); c.queue_free()
func logo(y: float, tam := 92) -> void:
	var l = Estilo.rot("FERROVENTO", tam, Color("ffe6ae"), true, true); l.add_theme_constant_override("outline_size", 18); l.add_theme_color_override("font_outline_color", Color("2a1408")); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5)); l.add_theme_constant_override("shadow_offset_y", 6); l.set_anchors_preset(Control.PRESET_CENTER_TOP); l.anchor_left = 0; l.anchor_right = 1; l.offset_top = y; raiz.add_child(l)
func _carga() -> void:
	var f = ColorRect.new(); f.color = Color("120e16"); f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); raiz.add_child(f); logo(230) if not Jogo.viajando else _destino(); barra = Estilo.barra("b_xp", 460, 18); barra.anchor_left = 0.5; barra.anchor_right = 0.5; barra.anchor_top = 0.62; barra.anchor_bottom = 0.62; barra.offset_left = -230; barra.offset_right = 230; barra.offset_bottom = 18; barra.f = 0; barra.lento = 0; raiz.add_child(barra); dica = Estilo.rot("", 18, Estilo.FRACO, true); dica.anchor_left = 0; dica.anchor_right = 1; dica.anchor_top = 0.67; raiz.add_child(dica)
func _destino() -> void:
	Mundo.carrega_continente(); var z: Dictionary = Mundo.zonas[Jogo.zona]; logo(120, 46); var c: Color = Dados.PERIGO[1 if z.tipo == "cidade" else z.t][1]
	for q in [[z.nome, 54, Color("ffe6ae"), 250], ["Cidade" if z.tipo == "cidade" else "%s · Nível %s · Terra %s" % [Dados.BIOMAS[z.bio], Dados.NIVEIS[z.t], Dados.PERIGO[z.t][0].to_lower()], 21, c, 322], [Dados.CIDADES[z.id].fala if z.tipo == "cidade" else DICAS[randi() % DICAS.size()], 18, Estilo.FRACO, 366]]: var l = Estilo.rot(q[0], q[1], q[2], true, q[1] > 40); l.anchor_left = 0; l.anchor_right = 1; l.offset_top = q[3]; raiz.add_child(l)
const DICAS := ["Nas terras mortais, quem cai deixa a mochila no chão.", "Cada cidade refina melhor um material.", "Mercadoria de uma cidade vale mais quanto mais longe for vendida.", "O cofre é de cada cidade: o que ficou em Lumiar está em Lumiar.", "Comida boa dura sete minutos. Coma antes da briga.", "Fendas aparecem nas terras mortais e outros aventureiros também entram nelas.", "Um líder de bando solta essência toda vez que cai.", "Montado, dá para passar por quase tudo sem parar.", "Você evolui no que usa. Troque de arma para evoluir em outra.", "Marque um destino no mapa do continente e siga a seta."]
func passo(f: float, t: String) -> void:
	if fase == "carga": barra.poe(f); dica.text = t
	await get_tree().process_frame
func menu() -> void:
	fase = "menu"; limpa(); Som.musica("mus_cidade"); logo(70, 100); var s = Estilo.rot("Forje o seu caminho em Porto Ipê", 21, Color("f0dcc0"), true); s.anchor_left = 0; s.anchor_right = 1; s.offset_top = 186; raiz.add_child(s)
	if Rede.motivo != "": aviso_m = Rede.motivo; Rede.motivo = ""
	if aviso_m != "": var a = Estilo.rot(aviso_m, 18, Color("ff9a7a"), true); a.anchor_right = 1; a.offset_top = 224; raiz.add_child(a); aviso_m = ""
	if Rede.fase == "conta": s.text = "%s · escolha seu personagem" % Rede.mundo_nome
	var v = Estilo.v(12); v.anchor_left = 0.5; v.anchor_right = 0.5; v.anchor_top = 0.42; v.offset_left = -230; v.offset_right = 230; raiz.add_child(v)
	for k in 3:
		var d = Jogo.ver(k); var h = Estilo.h(8); v.add_child(h); var t = "Novo personagem"
		if not d.is_empty(): t = "Continuar: %s   ·   %s réis   ·   %dh%02d" % [d.nome, Dados.dinheiro(d.reis), int(d.contagem.segundos / 3600), int(d.contagem.segundos / 60) % 60]
		var b = Estilo.bot(t, func(): _escolhe(k), not d.is_empty(), 20); b.custom_minimum_size = Vector2(0, 60); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
		if not d.is_empty():
			var x = Estilo.bot("Apagar", func(): pass, false, 15); h.add_child(x)
			x.pressed.connect(_apaga.bind(k, x))
	if Rede.fase == "conta": v.add_child(Estilo.bot("Sair deste mundo", func(): Rede.desliga(); Rede.fecha_mundo(); menu())); return
	var on = Estilo.bot("Jogar com amigos", online, true, 21); on.custom_minimum_size.y = 60; v.add_child(on)
	if not P.toque: v.add_child(Estilo.bot("Sair", func(): get_tree().quit()))
# ----------------------------------------------------------------- mundos compartilhados
var aviso_m := ""
var ouve: PacketPeerUDP
var achados := {}
var lista: VBoxContainer
var c_end: LineEdit
var c_usu: LineEdit
var c_sen: LineEdit
var l_msg: Label
var novo := false
func voltar() -> void:
	if fase in ["criar", "online", "servidor"]: _para_ouvir(); menu()
	elif fase == "menu": get_tree().quit()
func online() -> void:   ## jogar com amigos: escolhe o personagem do aparelho e abre ou entra
	fase = "online"; limpa(); logo(24, 54); var c = CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.offset_top = 84; raiz.add_child(c); var p = Estilo.painel(); c.add_child(p); var v = Estilo.v(12); p.add_child(v)
	var h = Estilo.h(8); v.add_child(h); h.add_child(Estilo.rot("Jogar com", 18, Estilo.FRACO)); var L := []; var ha := 0
	for k in 3: if not Jogo.ver(k).is_empty(): ha += 1
	if ha > 0 and Jogo.ver(vaga).is_empty(): for k in 3: if not Jogo.ver(k).is_empty(): vaga = k; break
	for k in 3:
		var d = Jogo.ver(k); if d.is_empty(): continue
		h.add_child(Estilo.bot(d.nome, func(): vaga = k; online(), k == vaga, 17))
	if ha < 3: h.add_child(Estilo.bot("Criar personagem", func(): for k in 3: if Jogo.ver(k).is_empty(): vaga = k; Jogo.vaga = k; criar(); return, ha == 0, 17))
	var q = PainelCoop.new(); v.add_child(q)
	q.pronto = func(): return ha > 0 and Jogo.carregar(vaga)
	var e = Estilo.h(8); v.add_child(e); e.add_child(Estilo.bot("Voltar", func(): menu())); var u = Estilo.bot("Servidor com conta", servidor, false, 14); u.modulate = Color(0.75, 0.73, 0.78); e.add_child(u)
func servidor() -> void:   ## mundo grande num computador ligado o tempo todo: contas, feira e guildas
	fase = "servidor"; limpa(); logo(24, 54); var c = CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.offset_top = 90; raiz.add_child(c); var p = Estilo.painel(); c.add_child(p); var h = Estilo.h(26); p.add_child(h); var cf = ConfigFile.new(); cf.load("user://mundos.cfg")
	var v = Estilo.v(8); v.custom_minimum_size.x = 420; h.add_child(v); v.add_child(Estilo.rot("Entrar em um mundo", 25, Estilo.OURO, false, true)); v.add_child(Estilo.rot("Endereço", 15, Estilo.FRACO)); c_end = _campo("Ex.: 192.168.0.10", cf.get_value("m", "end", ""), 90); v.add_child(c_end)
	v.add_child(Estilo.rot("Usuário", 15, Estilo.FRACO)); c_usu = _campo("Seu usuário neste mundo", cf.get_value("m", "usu", ""), 20); v.add_child(c_usu); v.add_child(Estilo.rot("Senha", 15, Estilo.FRACO)); c_sen = _campo("Senha", "", 40); c_sen.secret = true; v.add_child(c_sen); c_sen.text_submitted.connect(func(_t): _liga(false))
	l_msg = Estilo.texto("Primeira vez neste mundo? Escolha usuário e senha e toque em Criar conta.", 420, 15, Estilo.FRACO); v.add_child(l_msg); var b = Estilo.h(8); v.add_child(b); b.add_child(Estilo.bot("Entrar", func(): _liga(false), true)); b.add_child(Estilo.bot("Criar conta", func(): _liga(true))); b.add_child(Estilo.bot("Voltar", func(): _para_ouvir(); menu()))
	var w = Estilo.v(8); w.custom_minimum_size.x = 380; h.add_child(w); w.add_child(Estilo.rot("Mundos nesta rede", 25, Estilo.OURO, false, true)); lista = Estilo.v(6); lista.custom_minimum_size.y = 120; w.add_child(lista); w.add_child(Estilo.rot("Abrir o seu", 25, Estilo.OURO, false, true))
	w.add_child(Estilo.texto("Este aparelho vira o mundo. Quem estiver na mesma rede Wi-Fi entra pelo endereço abaixo, e o mundo fica aberto enquanto o jogo estiver aberto.", 380, 15, Estilo.FRACO)); w.add_child(Estilo.rot("Endereço: " + (", ".join(Rede.meus_enderecos()) if Rede.meus_enderecos().size() > 0 else "sem rede"), 17, Color("a8f0b8"))); w.add_child(Estilo.bot("Mundo aberto" if Rede.servidor else "Abrir mundo neste aparelho", _abre_mundo, not Rede.servidor))
	if not Rede.resposta.is_connected(_resposta): Rede.resposta.connect(_resposta)
	ouve = PacketPeerUDP.new(); if ouve.bind(Servidor.PORTA_AVISO) != OK: ouve = null
	_mostra_achados()
func _campo(d: String, t: String, n: int) -> LineEdit: var l = LineEdit.new(); l.placeholder_text = d; l.text = t; l.max_length = n; l.custom_minimum_size.y = 46; return l
func _para_ouvir() -> void: if ouve: ouve.close(); ouve = null
func _abre_mundo() -> void:
	if not Rede.abre_mundo("Mundo de " + (c_usu.text if c_usu.text != "" else "Ferrovento")): _msg("Não consegui abrir: outro mundo já usa esta porta", true); return
	c_end.text = "127.0.0.1"; _msg("Mundo aberto. Agora escolha usuário e senha e toque em Criar conta. A primeira conta manda no mundo.", false)
func _msg(t: String, ruim: bool) -> void: if is_instance_valid(l_msg): l_msg.text = t; l_msg.add_theme_color_override("font_color", Color("ff9a7a") if ruim else Color("c8f0c8"))
func _liga(criar_: bool) -> void:
	if c_end.text.strip_edges() == "": _msg("Diga o endereço do mundo", true); return
	if c_usu.text.strip_edges().length() < 3 or c_sen.text.length() < 4: _msg("Usuário com 3 letras ou mais e senha com 4 ou mais", true); return
	_msg("Ligando...", false); Rede.liga(c_end.text, c_usu.text, c_sen.text, criar_)
func _resposta(m: Array) -> void:
	if m[0] == "nao": _msg(m[1], true); if is_instance_valid(l_nome): l_nome.text = m[1]
	if m[0] == "dentro" and fase == "servidor": var cf = ConfigFile.new(); cf.set_value("m", "end", c_end.text); cf.set_value("m", "usu", c_usu.text); cf.save("user://mundos.cfg"); _para_ouvir(); menu()
func _mostra_achados() -> void:
	for x in lista.get_children(): lista.remove_child(x); x.queue_free()
	for e in achados: lista.add_child(Estilo.bot("%s  (%s)" % achados[e], func(): c_end.text = e, false, 16))
	if achados.is_empty(): lista.add_child(Estilo.texto("Procurando... Se não aparecer, digite o endereço que aparece na tela de quem abriu o mundo.", 380, 15, Estilo.FRACO))
func _process(_d: float) -> void:
	if ouve == null: return
	while ouve.get_available_packet_count() > 0:
		var x = ouve.get_packet().get_string_from_utf8().split("|"); if x.size() < 4 or x[0] != "FERROVENTO": continue
		var e = "%s:%s" % [ouve.get_packet_ip(), x[2]]; var n = [x[1], "%s jogando" % x[3]]; if achados.get(e) != n: achados[e] = n; _mostra_achados()
func _apaga(k: int, x: Button) -> void:
	if x.text == "Certeza?": Jogo.apagar(k); menu()
	else: x.text = "Certeza?"
func _escolhe(k: int) -> void:
	vaga = k; Jogo.vaga = k
	if Jogo.carregar(k): entra()
	else: criar()
func entra() -> void:
	if Jogo.zona != Mundo.zona.id: Jogo.viajando = true; Jogo.chega = Jogo.chega if Jogo.chega != "" else "="; get_tree().reload_current_scene(); return
	P.hud.escurece(); P.comecar(); queue_free()
func criar() -> void:
	fase = "criar"; limpa(); var f = ColorRect.new(); f.color = Color(0.06, 0.04, 0.08, 0.72); f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); raiz.add_child(f); var h = Estilo.h(24); var c = CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); raiz.add_child(c); var pn = Estilo.painel(); c.add_child(pn); pn.add_child(h)
	var sc = SubViewportContainer.new(); sc.stretch = true; sc.custom_minimum_size = Vector2(380, 560); h.add_child(sc); palco = SubViewport.new(); palco.own_world_3d = true; palco.transparent_bg = true; palco.msaa_3d = Viewport.MSAA_4X; sc.add_child(palco); var w = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("2a2430"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a8a8c8"); e.ambient_light_energy = 0.7; w.environment = e; palco.add_child(w); var l = DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 35, 0); l.light_color = Color("ffe8c8"); l.light_energy = 1.5; palco.add_child(l); var k = Camera3D.new(); k.position = Vector3(0.3, 1.25, 4.6); k.fov = 28; palco.add_child(k); k.look_at(Vector3(0, 0.95, 0)); boneco = Pecas.cena("gente").instantiate(); palco.add_child(boneco); boneco.rotation.y = 0.35; Pecas.anima(boneco).play("parado")
	var v = Estilo.v(9); v.custom_minimum_size.x = 440; h.add_child(v); v.add_child(Estilo.rot("Seu personagem", 28, Estilo.OURO, false, true)); nome = LineEdit.new(); nome.placeholder_text = "Nome"; nome.max_length = 16; nome.custom_minimum_size.y = 46; v.add_child(nome); cx = Estilo.v(4); v.add_child(cx); var bs = Estilo.h(10); v.add_child(bs); var bv = Estilo.bot("Voltar", menu); bs.add_child(bv); var bc = Estilo.bot("Começar", _pronto, true, 22); bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bs.add_child(bc); _ops()
func _linha(t: String, L: Array, atual, f: Callable) -> void:
	cx.add_child(Estilo.rot(t, 16, Estilo.FRACO)); var h = HFlowContainer.new(); h.custom_minimum_size.x = 430; cx.add_child(h)
	for o in L:
		var b: BaseButton
		if o[1] is Color:
			var q = Button.new(); var s = StyleBoxFlat.new(); s.bg_color = o[1]; s.set_corner_radius_all(20); s.set_border_width_all(4 if o[0] == atual else 1); s.border_color = Color("fff0c0") if o[0] == atual else Color("201418"); for e in ["normal", "hover", "pressed"]: q.add_theme_stylebox_override(e, s)
			q.custom_minimum_size = Vector2(42, 42); q.focus_mode = Control.FOCUS_NONE; q.pressed.connect(func(): f.call(o[0]); Som.toca("clique"); _ops()); b = q
		else: b = Estilo.bot(o[1], func(): f.call(o[0]); _ops(), o[0] == atual, 16); b.custom_minimum_size.y = 40
		h.add_child(b)
func _ops() -> void:
	for c in cx.get_children(): cx.remove_child(c); c.queue_free()
	_linha("Cabelo", [["cabelo_curto", "Curto"], ["cabelo_longo", "Longo"], ["cabelo_coque", "Coque"]], visual.cabelo, func(x): visual.cabelo = x); var L = []; for k in Jogador.CABELO.size(): L.append([k, Jogador.CABELO[k]])
	_linha("Cor do cabelo", L, visual.cor_cabelo, func(x): visual.cor_cabelo = x); L = []; for k in Jogador.PELES.size(): var pl: Vector3 = Jogador.PELES[k]; var pc := Color("a87a5e").srgb_to_linear(); L.append([k, Color(minf(pc.r * pl.x, 1), minf(pc.g * pl.y, 1), minf(pc.b * pl.z, 1)).linear_to_srgb()])
	_linha("Pele", L, visual.pele, func(x): visual.pele = x); _linha("Barba", [[false, "Sem"], [true, "Com"]], visual.barba, func(x): visual.barba = x); L = []; for a in Dados.ARMAS: L.append([a, Dados.ARMAS[a].n[0].replace("Cajado de ", "").replace("Cajado da ", "").replace("Cajado ", "")])
	_linha("Primeira arma (dá para usar todas depois)", L, arma, func(x): arma = x); _linha("Começo", [[true, "Desde o acampamento"], [false, "Direto na cidade"]], completo, func(x): completo = x); var tp = "pano" if Dados.ARMAS[arma].anim[0] == "conjurar" else ("placa" if arma in ["martelo", "machado", "espada", "lanca", "maca"] else "couro"); var eq = {"arma": {"id": arma + "_a", "t": 1}, "peito": {"id": "peito_" + tp, "t": 1}, "pes": {"id": "pes_" + tp, "t": 1}}; Jogador.pinta(boneco, visual, eq); var esq: Skeleton3D = boneco.find_children("*", "Skeleton3D", true, false)[0]
	for x in esq.get_children(): if x is BoneAttachment3D: esq.remove_child(x); x.queue_free()
	Jogador.arma(esq, eq, {}); boneco.set_meta("tp", tp); var par: String = "parado" + Jogador.pegada(eq); if Pecas.anima(boneco).current_animation != par: Pecas.anima(boneco).play(par, 0.2)
var l_nome: Label
func _pronto() -> void:
	var n = nome.text.strip_edges(); if n == "": n = "Viajante"
	if Rede.fase == "conta":   # no mundo compartilhado cada nome é único
		Rede.manda(["nome", vaga, n]); var m: Array = await Rede.resposta; if not is_inside_tree(): return
		if m[0] != "nome" or not m[1]: nome.text = ""; nome.placeholder_text = str(m[2]) if m.size() > 2 else str(m[1]); Som.toca("erro"); return
		n = m[2]
	Jogo.novo(n, visual); Jogo.primeira = arma; var tp: String = boneco.get_meta("tp")
	if completo: Jogo.equip = {}; Jogo.mochila = []; Jogo.reis = 0.0; Jogo.no_pouso = true; Jogo.lugar = [Mundo.pouso.x - 3.0, Mundo.pouso.y + 1.5]
	else:
		Jogo.missao = Dados.M_CIDADE; Jogo.equip = {"arma": Jogo.it(arma + "_a", 1), "peito": Jogo.it("peito_" + tp, 1), "pes": Jogo.it("pes_" + tp, 1), "kit": Jogo.it("kit", 1), "comida": {"id": "comida", "t": 1, "e": 0, "q": 0, "n": 3}, "pocao": {"id": "pocao_vida", "t": 1, "e": 0, "q": 0, "n": 3}}; Jogo.mochila = []
	entra()
