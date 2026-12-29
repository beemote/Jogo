extends Control
## Parte da tela que só existe no mundo compartilhado: conversa, grupo, convites e o botão de gente.
var H
var P
var linhas: VBoxContainer
var time_v: VBoxContainer
var conv: PanelContainer
var conv_l: Label
var bots: BoxContainer
var bconv: Control
var l_cod: Label
var _quem_t := 0.0
const COR := {"mapa": Color("f0ece4"), "mundo": Color("ffd890"), "grupo": Color("8fc8ff"), "guilda": Color("8ff0a0"), "sussurro": Color("f0a8ff")}
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
	linhas = Estilo.v(0); linhas.mouse_filter = MOUSE_FILTER_IGNORE; linhas.alignment = BoxContainer.ALIGNMENT_END; add_child(linhas)
	H.canto(linhas, Vector2(0.5, 0) if P.toque else Vector2(0, 1), Vector2(-300, 128) if P.toque else Vector2(16, -264)); linhas.custom_minimum_size = Vector2(420, 170 if not P.toque else 0)
	time_v = Estilo.v(5); time_v.mouse_filter = MOUSE_FILTER_IGNORE; H.canto(time_v, Vector2.ZERO, Vector2(324, 14)); add_child(time_v)
	bots = Estilo.h(6) if P.toque else Estilo.v(6); H.canto(bots, Vector2(0.5, 0) if P.toque else Vector2(1, 1), Vector2(168, 10) if P.toque else Vector2(-122, -352)); add_child(bots)
	for q in [["social", "amigos", "Jogar com amigos (L)"], ["conversa", "grito_sangue", "Conversar (Enter)"]]:
		var ic = "res://hud/magias/%s.png" % q[1]; if not ResourceLoader.exists(ic): ic = "res://hud/magias/purificar_luz.png"
		var b = TextureButton.new(); b.texture_normal = BotaoMagia.redondo(Estilo.tex(ic)); b.ignore_texture_size = true; b.stretch_mode = TextureButton.STRETCH_SCALE; b.custom_minimum_size = Vector2(50, 50); b.tooltip_text = q[2]; b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(func(): H.janela(q[0] if P.on else "amigos")); bots.add_child(b); if q[0] == "conversa": bconv = b
	l_cod = Estilo.rot("", 15, Color("a8f0b8")); H.canto(l_cod, Vector2(0.5, 0) if P.toque else Vector2(1, 1), Vector2(168, 62) if P.toque else Vector2(-250, -384)); add_child(l_cod)
	conv = Estilo.painel("painel_claro", 18, 12); H.canto(conv, Vector2(0.5, 0), Vector2(-210, 190)); conv.custom_minimum_size.x = 420; conv.visible = false; add_child(conv); var v = Estilo.v(8); conv.add_child(v); conv_l = Estilo.texto("", 390, 17, Estilo.OURO); conv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(conv_l)
	var h = Estilo.h(10); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h); h.add_child(Estilo.bot("Aceitar", func(): Rede.responde(true), true, 17)); h.add_child(Estilo.bot("Recusar", func(): Rede.responde(false), false, 17))
	Rede.falou.connect(_falou); Rede.mudou.connect(_refaz)
static func frase(o: String, q: String, t: String) -> String: return ("" if o in ["mapa", "mundo"] and q == "" else "[%s] " % {"mapa": "Aqui", "mundo": "Mundo", "grupo": "Grupo", "guilda": "Guilda", "sussurro": "Sussurro"}.get(o, o)) + (q + ": " if q != "" else "") + t
func _falou(o: String, q: String, t: String) -> void:
	if linhas.get_child_count() >= (3 if P.toque else 7): linhas.get_child(0).free()
	var l = Estilo.texto(frase(o, q, t), 420, 14 if P.toque else 15, COR.get(o, Color.WHITE) if q != "" else Color("b8b0c8")); linhas.add_child(l); var w = l.create_tween(); w.tween_interval(9.0 if P.toque else 16.0); w.tween_property(l, "modulate:a", 0.0, 1.0); w.tween_callback(l.queue_free)
func _refaz() -> void:
	conv.visible = not Rede.convite.is_empty(); if conv.visible: conv_l.text = Rede.convite.tx
	for c in time_v.get_children(): time_v.remove_child(c); c.queue_free()
	for m in Rede.membros:
		if m[0] == Rede.eu: continue
		var v = Estilo.v(1); v.mouse_filter = MOUSE_FILTER_IGNORE; time_v.add_child(v); v.add_child(Estilo.rot(m[1], 14, Color("9fd4ff"))); var b = Estilo.barra("b_vida", 130, 9); v.add_child(b); b.poe(m[2]); if P.on and m[4] != P.on.canal: v.add_child(Estilo.rot(Mundo.zonas[m[3]].nome if Mundo.zonas.has(m[3]) else "...", 12, Estilo.FRACO))
	if P.hud.jan and P.hud.jan_nome in ["social", "feira", "pessoa", "troca"] and P.hud.jan.has_method("da_rede"): P.hud.jan.da_rede()
func _process(d: float) -> void:
	visible = P.jogador != null; bconv.visible = P.on != null; l_cod.visible = Rede.coop; if P.on == null: return
	if Rede.coop:
		_quem_t -= d; if _quem_t <= 0: _quem_t = 3.0; Rede.manda(["quem"])
		var t := Rede.mundo_nome + (" · você é rival" if Rede.rival else "")
		if Rede.dono_aqui: t = "Código %s · %d de %d" % [Ponte.bonito(Rede.codigo), maxi(1, Rede.quem.size()), Servidor.MAX_COOP] if Rede.codigo != "" else ("Preparando o código..." if Rede.servidor.ponte.estado == "abrindo" else "Mundo aberto no Wi-Fi · %d de %d" % [maxi(1, Rede.quem.size()), Servidor.MAX_COOP])
		if l_cod.text != t: l_cod.text = t
	if not Rede.convite.is_empty(): Rede.convite.t -= d; if Rede.convite.t <= 0: Rede.convite = {}; _refaz()
