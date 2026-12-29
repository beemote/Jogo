class_name PainelCoop extends HBoxContainer
## Jogar com amigos: abrir o meu mundo ou entrar no de alguém pelo código. Usado na tela inicial e dentro do jogo.
var pronto: Callable        ## confere se há personagem escolhido
var livre := false
var ouve: PacketPeerUDP
var achados := {}
var lista: VBoxContainer
var c_cod: LineEdit
var l_msg: Label
var bots: Array = []

func _ready() -> void:
	add_theme_constant_override("separation", 26); var ult := ConfigFile.new(); ult.load("user://mundos.cfg")
	var v = Estilo.v(8); v.custom_minimum_size.x = 370; add_child(v); v.add_child(Estilo.rot("Abrir o meu mundo", 24, Estilo.OURO, false, true))
	v.add_child(Estilo.texto("Você recebe um código. Quem tiver o código entra de qualquer lugar, com o próprio personagem. O mundo fica aberto enquanto você estiver jogando.", 370, 15, Estilo.FRACO))
	v.add_child(Estilo.rot("Luta entre jogadores", 15, Estilo.FRACO)); var h = Estilo.h(8); v.add_child(h); var L := [Estilo.bot("Só com rivais", Callable(), true, 16), Estilo.bot("Todos contra todos", Callable(), false, 16)]
	var expl = Estilo.texto("", 370, 14, Estilo.FRACO)
	var pinta := func(): for k in 2: L[k].modulate = Color.WHITE if (k == 1) == livre else Color(0.62, 0.6, 0.66); expl.text = "Companheiros também podem ferir uns aos outros, fora das cidades." if livre else "Companheiros não se ferem. Quem entra como rival pode lutar com todos, fora das cidades."
	for k in 2: h.add_child(L[k]); L[k].pressed.disconnect(L[k].pressed.get_connections()[0].callable); L[k].pressed.connect(func(): livre = k == 1; Som.toca("clique", 0.8); pinta.call())
	v.add_child(expl); pinta.call(); var a = Estilo.bot("Abrir meu mundo", _abre, true, 20); a.custom_minimum_size.y = 54; v.add_child(a); bots.append(a)
	var w = Estilo.v(8); w.custom_minimum_size.x = 390; add_child(w); w.add_child(Estilo.rot("Entrar no mundo de alguém", 24, Estilo.OURO, false, true)); w.add_child(Estilo.rot("Código", 15, Estilo.FRACO)); c_cod = LineEdit.new(); c_cod.placeholder_text = "Ex.: K7F-3QX"; c_cod.max_length = 9; c_cod.text = ult.get_value("m", "cod", ""); c_cod.custom_minimum_size.y = 52; c_cod.add_theme_font_size_override("font_size", 24); w.add_child(c_cod)
	var b = Estilo.h(8); w.add_child(b); for q in [["Entrar como companheiro", 0], ["Entrar como rival", 1]]: var x = Estilo.bot(q[0], func(): _entra(q[1]), q[1] == 0, 17); x.custom_minimum_size.y = 54; b.add_child(x); bots.append(x)
	l_msg = Estilo.texto("Companheiro ajuda e divide as recompensas. Rival vem para lutar.", 390, 15, Estilo.FRACO); w.add_child(l_msg)
	w.add_child(Estilo.rot("Mundos perto de você", 17, Estilo.OURO)); lista = Estilo.v(6); w.add_child(lista)
	Rede.resposta.connect(_resposta); ouve = PacketPeerUDP.new(); if ouve.bind(Servidor.PORTA_AVISO) != OK: ouve = null
	_mostra()
func _exit_tree() -> void: if ouve: ouve.close(); ouve = null
func _msg(t: String, ruim := false) -> void: l_msg.text = t; l_msg.add_theme_color_override("font_color", Color("ff9a7a") if ruim else Color("c8f0c8"))
func _trava(s: bool) -> void: for b in bots: b.disabled = s
func _pode() -> bool:
	if Rede.fase == "ligando": return false
	if pronto.is_valid() and not pronto.call(): _msg("Escolha antes o personagem que vai jogar", true); return false
	return true
func _abre() -> void:
	if not _pode(): return
	_trava(true); _msg("Abrindo o seu mundo..."); if not Rede.abre_coop(livre): _trava(false); _msg("O aparelho não deixou abrir o mundo. Feche outros jogos abertos e tente de novo.", true)
func _entra(papel: int, perto := "") -> void:
	if not _pode(): return
	if perto == "":
		if c_cod.text.strip_edges() == "": _msg("Digite o código que apareceu para quem abriu o mundo", true); return
		var cf := ConfigFile.new(); cf.load("user://mundos.cfg"); cf.set_value("m", "cod", c_cod.text.strip_edges().to_upper()); cf.save("user://mundos.cfg")
	_trava(true); _msg("Procurando o mundo..."); Rede.entra_coop(c_cod.text, papel, perto)
func _resposta(m: Array) -> void: if m[0] == "nao": _trava(false); _msg(m[1], true)
func _mostra() -> void:
	for x in lista.get_children(): lista.remove_child(x); x.queue_free()
	for e in achados: lista.add_child(Estilo.bot("%s  (%s)" % achados[e], func(): _entra(0, e), false, 16))
	if achados.is_empty(): lista.add_child(Estilo.texto("Se alguém no mesmo Wi-Fi abrir um mundo, ele aparece aqui e entra com um toque.", 390, 14, Estilo.FRACO))
func _process(_d: float) -> void:
	while ouve and ouve.get_available_packet_count() > 0:
		var x = ouve.get_packet().get_string_from_utf8().split("|"); if x.size() < 5 or x[0] != "FERROVENTO" or x[4] != "coop": continue
		var e = "%s:%s" % [ouve.get_packet_ip(), x[2]]; var n = [x[1], "%s jogando" % x[3]]; if achados.get(e) != n: achados[e] = n; _mostra()
