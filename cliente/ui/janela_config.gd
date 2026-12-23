extends Janela
class_name JanelaConfig
# CONFIGURAÇÕES (winSettings do HTML; a engrenagem do painel da região ou Esc): MODO DE CONTROLE (Toque/Teclado), ÁUDIO (volume geral, som
# ambiente, efeitos, música, ouvir os sons do jogo), TELA (zoom da câmera, cores vivas, tom, mostrar FPS) e voltar aos personagens.
# Guardadas no aparelho (user://config.cfg) e na CONTA no servidor ("config:salvar" — configJogador.js do HTML: "nada fica no aparelho";
# o servidor só aceita as chaves conhecidas com tipo e limite certos) e voltam em qualquer aparelho ("config:ver" ao entrar).

const ARQ := "user://config.cfg"
const PADRAO := {"chatW": 1.0, "chatH": 1.0, "master": 0.8, "music": 0.5, "ambient": 0.6, "sfx": 0.8, "colorFx": 1.0, "colorPreset": "viva", "showFps": false, "zoomNivel": "", "controle": "auto"}
var jogo: Jogo

func _init(j: Jogo) -> void:
	super("Configurações")
	jogo = j

static func ler() -> Dictionary:
	var c := ConfigFile.new()
	var out := PADRAO.duplicate()
	if c.load(ARQ) == OK:
		for k in PADRAO:
			out[k] = c.get_value("config", k, out[k])
		var m := str(c.get_value("controle", "modo", ""))   # o jeito antigo (só o modo)
		if m != "" and out.controle == "auto":
			out.controle = m
	return out

static func gravar(k: String, v, servidor := true) -> void:
	var c := ConfigFile.new()
	c.load(ARQ)
	c.set_value("config", k, v)
	if k == "controle":
		c.set_value("controle", "modo", "" if v == "auto" else v)
	c.save(ARQ)
	if servidor and Rede.conectado():
		Rede.pedir("config:salvar", {"config": ler()})

static func juntar(do_servidor: Dictionary) -> void:   # ao entrar: as da conta valem mais que as do aparelho
	for k in do_servidor:
		if PADRAO.has(k):
			gravar(k, do_servidor[k], false)

static func modo_salvo() -> String:   # "toque", "teclado" ou "" (decide pelo aparelho)
	var m := str(ler().controle)
	return "" if m == "auto" else m

static func salvar_modo(m: String) -> void:
	gravar("controle", m)

static func volumes() -> Dictionary:
	return ler()

func montar() -> void:
	var C := ler()
	corpo.add_child(JanelasSocial._rot("MODO DE CONTROLE", Tema.OURO))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	corpo.add_child(h)
	for par in [["toque", "TOQUE", "Celular: joystick, habilidades em arco, chat com a alça"], ["teclado", "TECLADO", "PC: WASD, teclas 1–5, Q/E, chat fixo"]]:
		var m: String = par[0]
		var on := Controles.toque == (m == "toque")
		var b := Button.new()
		b.name = "modo_" + m
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(190, 70)
		b.text = "%s\n%s" % [par[1], par[2]]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_stylebox_override("normal", Tema.caixa(Color8(0x2c, 0x22, 0x19) if on else Tema.CASA, Tema.CIANO if on else Tema.LINHA, 2, 0))
		b.add_theme_color_override("font_color", Tema.CIANO if on else Tema.APAGADO)
		b.pressed.connect(func():
			salvar_modo(m)
			Som.tocar("ui_click")
			jogo.modo_controle(m == "toque")
			atualizar())
		h.add_child(b)
	var auto := CheckBox.new()   # "Escolher sozinho pelo aparelho" (controle: auto)
	auto.name = "auto"
	auto.text = "Escolher sozinho pelo aparelho"
	auto.button_pressed = str(C.controle) == "auto"
	auto.toggled.connect(func(on):
		gravar("controle", "auto" if on else ("toque" if Controles.toque else "teclado"))
		if on:
			jogo.modo_controle(DisplayServer.is_touchscreen_available()))
	corpo.add_child(auto)
	corpo.add_child(JanelasSocial._rot("ÁUDIO", Tema.OURO))
	for par in [["master", "Volume geral"], ["ambient", "Som ambiente"], ["sfx", "Efeitos"], ["music", "Música"]]:
		var k: String = par[0]
		_barra(par[1], k, float(C[k]), 0.0, 1.0, func(v):
			gravar(k, v)
			Som.aplicar_volumes(ler()))
	var ouvir := HFlowContainer.new()
	ouvir.name = "ouvir"
	for id in ["SFX_UI_CLIQUE", "SFX_ATAQUE_CORPO", "SFX_MAGIA", "SFX_ACERTO", "SFX_CURA", "SFX_MOEDAS", "SFX_SUCESSO", "SFX_PORTAL", "SFX_BARCO", "SFX_EXPLOSAO"]:
		var s = Som.cfg().get("sons", {}).get(id)
		if s is Dictionary:
			var sid: String = id
			ouvir.add_child(JanelasSocial._bt(str(s.get("nome", id)), func(): Som.tocar(sid), false, "som_" + id))
	corpo.add_child(JanelasSocial._rot("Ouvir os sons do jogo:", Tema.APAGADO))
	corpo.add_child(ouvir)
	corpo.add_child(JanelasSocial._rot("Todos os sons são livres (CC0 / domínio público). O catálogo fica em dados/audio.json.", Tema.APAGADO, true))
	corpo.add_child(JanelasSocial._rot("TELA", Tema.OURO))
	var zh := HBoxContainer.new()
	zh.add_child(JanelasSocial._rot("Zoom da câmera:"))
	var niveis: Dictionary = Dados.obter("game").get("camera", {}).get("zoomPixel", {}).get("niveis", {"perto": 2, "medio": 1.5, "longe": 1})
	for n in niveis:
		var nn: String = n
		var b2 := JanelasSocial._bt({"perto": "Perto", "medio": "Médio", "longe": "Longe"}.get(n, n), func():
			gravar("zoomNivel", nn)
			jogo.camera.trocar(nn)
			atualizar(), jogo.camera.nivel == n, "zoom_" + n)
		zh.add_child(b2)
	corpo.add_child(zh)
	_barra("Cores vivas", "colorFx", float(C.colorFx), 0.0, 1.0, func(v):
		gravar("colorFx", v)
		jogo.cores_vivas(v))
	for par in [["Largura do chat", "chatW", 0.6, 2.0], ["Altura do chat", "chatH", 0.5, 3.0]]:
		var k2: String = par[1]
		_barra(par[0], k2, float(C.get(k2, 1.0)), par[2], par[3], func(v):
			gravar(k2, v)
			jogo.chat.posicionar())
	var fps := CheckBox.new()
	fps.name = "fps"
	fps.text = "Mostrar FPS"
	fps.button_pressed = bool(C.showFps)
	fps.toggled.connect(func(on):
		gravar("showFps", on)
		jogo.mostrar_fps(on))
	corpo.add_child(fps)
	corpo.add_child(JanelasSocial._rot("TECLAS", Tema.OURO))
	corpo.add_child(JanelasSocial._rot("WASD / setas: andar · 1–5: habilidades · Espaço: atacar · Q / E: poções · C I K J B O V M: Personagem, Mochila, Habilidades, Missões, Bestiário, Social, Veículos, Mapa · P: Profissões · Enter: chat · Esc: fechar / configurações · F: falar/usar", null, true))
	if jogo.admin:   # só para contas de administrador (o servidor confere de novo cada comando)
		corpo.add_child(JanelasSocial._bt("Painel do administrador", func():
			fechar()
			jogo.janela = null
			jogo.add_child(PainelAdmin.new(jogo)), true, "painel_admin"))
	if jogo.online:
		corpo.add_child(JanelasSocial._bt("Voltar aos personagens", func(): fechar(); jogo.janela = null; jogo.sair_do_jogo.emit(), false, "personagens"))

func _barra(rot: String, k: String, v: float, a: float, b: float, f: Callable) -> void:
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 8)
	var l := JanelasSocial._rot("%s: %d%%" % [rot, roundi(v * 100)])
	l.custom_minimum_size = Vector2(170, 0)
	lh.add_child(l)
	var s := HSlider.new()
	s.name = "vol_" + k
	s.min_value = a
	s.max_value = b
	s.step = 0.05
	s.value = v
	s.custom_minimum_size = Vector2(200, 24)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(x):
		l.text = "%s: %d%%" % [rot, roundi(x * 100)]
		f.call(x))
	lh.add_child(s)
	corpo.add_child(lh)
