extends Node2D
class_name Jogo
# A CENA DO JOGO (Etapa 4): o mundo (cliente/mundo/mundo.gd) com o herói andando, a câmera seguindo, dia/noite e clima, e os prédios
# por dentro (cliente/mundo/sala.gd) — como OpenWorldScene + InteriorScene do HTML. Quem entra aqui já fez login e escolheu o personagem
# (cliente/telas/entrada.gd); a posição e o resto do personagem vêm do SERVIDOR (o jogo só mostra e pede).
#   • F (ou tocar no botão da dica / clicar no NPC) = falar com o NPC mais perto (até 3 casas) ou entrar na porta do prédio
#   • dentro do prédio: anda 0,8×, a sala ocupa a tela (centralizada, preto em volta), sai pela porta de baixo, F na escada troca de andar
# Conversas, lojas e missões entram nas Etapas 6 e 7 (aqui o NPC só cumprimenta).
# ONLINE: manda a posição ao servidor (rápida, posHz vezes por segundo — o servidor confere e corrige se for impossível), mostra os outros
# jogadores (cliente/personagem/outros.gd) e o chat local com balão. Sem servidor (testes de tela) o jogo anda sozinho, sem os outros.

signal entrou_predio(sala: String)
signal saiu_predio
signal mensagem(texto: String)
signal sair_do_jogo                  # voltar para a tela dos personagens

const T := 32
const LONGE := Vector2(-200000, -200000)   # as salas ficam bem longe do mapa (a física do mundo não alcança)

var mundo: Mundo
var heroi: Heroi
var camera: CameraJogo
var clima: Clima
var controles: Controles
var sala: Sala                 # null = no mundo
var predio := {}               # o prédio em que está (dados da porta)
var volta := Vector2.ZERO      # onde estava no mundo antes de entrar
var _hud: CanvasLayer
var _msg: Label
var _dica: Button
var _msg_t := 0.0
var _dica_alvo = null
var outros: Outros
var monstros: MonstrosCliente
var guia: GuiaMissao
var interacao: InteracaoDica
var _segura := {}   # toque segurado (menu do outro jogador no celular)
var combate: CombateCliente
var hud: Hud
var coleta: ColetaCliente
var chao: ChaoCliente
var pesca: PescaCliente
var fazendas: FazendasCliente
var missoes: MissoesCliente
var social: SocialCliente        # entre jogadores: amigos, grupo, guilda, troca, convites, chat por canal (Etapa 8)
var pvp: PvpCliente              # PK, poças de sangue, prisão e júri (Etapa 8)
var eventos: EventosCliente      # eventos diários: Caçada e Guerra de Times (Etapa 8)
var naval: NavalCliente          # o meu barco: obra, chamar, entrar, navegar, desembarcar, retirar (Etapa 9)
var veiculos: VeiculosCliente    # veículos de terra, montaria, passageiros e carga (Etapa 9)
var masm: MasmorrasCliente       # masmorras e chefes (Etapa 9)
var pets: PetsCliente            # o pet slime da Loja da Guilda (Etapa 9)
var classe := ""
var spec := ""
var itens := {}                  # mochila, equipamento e ouro que o servidor mandou ("pers:itens")
var janela: Janela               # a janela aberta (mochila / personagem)
var _camada_janelas: CanvasLayer
var online := false
var admin := false              # conta de administrador (o servidor diz ao entrar): o painel do administrador aparece nas Configurações
var jid := ""
var faccao = null
var titulo = null   # o título em uso (conquista ou marco do bestiário)
var _pos_t := 0.0
var _pos_ult := {}
var _pos_ult_t := 0
var _chat_log: VBoxContainer
var _chat_campo: LineEdit
var _chat_botao: Button
var chat: ChatUI
var _meu_balao: Balao
var _cores: CanvasLayer
var _fps: Label
var _passo_t := 0.0
var _som_t := 0.0

# estado = { cid (desenho do herói), x, y (posição do servidor), dir, jid, faccao } — com jid = online (o servidor manda os outros)
func iniciar(estado: Dictionary) -> void:
	jid = str(estado.get("jid", ""))
	admin = bool(estado.get("admin", false))
	faccao = estado.get("faccao")
	titulo = estado.get("titulo")
	classe = str(estado.get("classe", ""))
	talents = estado.get("talents", {}) if estado.get("talents") is Dictionary else {}
	itens = estado.get("itens", {}) if estado.get("itens") is Dictionary else {}
	spec = str(estado.get("spec", "")) if estado.get("spec") else ""
	online = jid != "" and Rede.conectado()
	mundo = Mundo.new()
	mundo.name = "Mundo"
	add_child(mundo)
	Vista.comecar(self, mundo)   # o mundo em 3D
	heroi = Heroi.new()
	heroi.name = "Heroi"
	heroi.limite = Rect2(64, 64, mundo.mapa.largura_tiles() * 32 - 128, mundo.mapa.altura_tiles() * 32 - 128) if mundo else Rect2()
	heroi.vestir(str(estado.get("cid", "CHR_HEROI_ESPADA_v01")))
	heroi.boneco.dir = str(estado.get("dir", "down"))
	heroi.por_em(Vector2(float(estado.get("x", 0)), float(estado.get("y", 0))))
	mundo.objetos.add_child(heroi)
	mundo.centro = heroi.position
	mundo.atualizar(true)
	camera = CameraJogo.new()
	camera.name = "Camera"
	camera.alvo = heroi
	camera.desvio = Vector2(0, -Heroi.CAIXA.y / 2)
	add_child(camera)
	camera.global_position = heroi.global_position + camera.desvio
	clima = Clima.new()
	clima.mundo = mundo
	clima.alvo = heroi
	add_child(clima)
	controles = Controles.new()
	controles.interagir.connect(interagir)
	add_child(controles)
	if JanelaConfig.modo_salvo() != "":   # o modo escolhido nas Configurações vale mais que o palpite do aparelho
		Controles.toque = JanelaConfig.modo_salvo() == "toque"
	outros = Outros.new()
	outros.name = "Outros"
	outros.lugar = mundo.objetos
	outros.minha_faccao = faccao
	add_child(outros)
	heroi.circulos = func():   # os outros jogadores (empurram de leve) e os monstros vivos (sólidos: só barram — HTML 8.453)
		var l: Array = outros.circulos()
		var K: Dictionary = Dados.obter("game").get("colisao", {})
		if monstros and K.get("monstros") != false and K.get("monstrosSolidos") != false:
			for mob in monstros.mobs.values():
				if not mob.dead and is_instance_valid(mob.no):
					var rm: float = maxf(float(K.get("raioMonstroMin", 10)), minf(float(K.get("raioMonstroMax", 40)), float(mob.t.get("tamanho", 24)) * float(K.get("raioMonstroFator", 0.45))))
					l.append([mob.no.position - Vector2(0, float(mob.zh) / 2), rm, "m" + str(mob.id), true])
		return l
	monstros = MonstrosCliente.new()
	monstros.name = "Monstros"
	monstros.lugar = mundo.objetos
	monstros.mapa_regiao = mundo.mapa
	add_child(monstros)
	combate = CombateCliente.new()
	combate.name = "Combate"
	combate.jogo = self
	combate.mensagem.connect(avisar)
	add_child(combate)
	coleta = ColetaCliente.new(self)
	coleta.name = "Coleta"
	coleta.mensagem.connect(avisar)
	mundo.objetos.add_child(coleta)
	chao = ChaoCliente.new(self)
	chao.name = "Chao"
	chao.mensagem.connect(avisar)
	add_child(chao)
	for x in estado.get("chao", []):   # pacotes e peixes no chão quando entrou
		chao.por(x)
	pesca = PescaCliente.new(self)
	pesca.name = "Pesca"
	pesca.mensagem.connect(avisar)
	add_child(pesca)
	if estado.get("spots") is Dictionary:   # os cardumes de pesca agora
		pesca.spots = estado.spots
	fazendas = FazendasCliente.new(self)
	fazendas.name = "Fazendas"
	fazendas.mensagem.connect(avisar)
	add_child(fazendas)
	for f in estado.get("fazendas", []):   # as fazendas do mundo, os leilões e as minhas obras
		fazendas.fazendas[f.id] = f
	fazendas.lotes = estado.get("lotes", [])
	fazendas.obras = estado.get("obras", [])
	missoes = MissoesCliente.new(self)   # missões e conquistas (o servidor é o dono)
	missoes.name = "Missoes"
	missoes.mensagem.connect(avisar)
	add_child(missoes)
	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.atualizar(estado)
	hud.atualizar({"nome": str(estado.get("nome", ""))})
	hud.espada.connect(combate.atacar_mais_proximo)
	hud.jogo = self
	hud.heroi(str(estado.get("cid", "")), classe, spec)   # o rosto do retrato e o nome da classe
	hud.reportar.connect(func(): _por_janela(JanelasSocial.Reporte.new(self)))
	hud.alvo_eu.connect(func(): combate.marcar_eu())
	hud.menu.connect(abrir_janela)
	var barra := BarraHabilidades.new()
	barra.name = "Barra"
	barra.configurar(estado, classe, spec)
	barra.usar.connect(combate.usar_hab)
	barra.atacar.connect(combate.atacar_mais_proximo)
	barra.pocao.connect(func(k): pedir_itens("pocao:usar", {"kind": k}))
	barra.comida.connect(_comida_atalho)
	barra.teleporte.connect(teleporte_universal)
	barra.atalho_comida = func(): return itens.get("atalhoComida", [null, null]) if itens.get("atalhoComida") is Array else [null, null]
	barra.contar = func(k):
		if str(k).begins_with("comida:"):
			return Regras.contar(itens.get("inventory", []), str(k).substr(7))
		return itens.get("inventory", []).reduce(func(a, s):
			var h: Dictionary = Regras.item(Dados.tabelas, s.id).get("heal", {}) if s is Dictionary else {}
			return a + (int(s.get("qty", 1)) if h.get(k) and not (h.get("hp") and h.get("mana")) else 0), 0)   # a Revigorante não entra na bolinha sozinha (como o servidor)
	hud.add_child(barra)
	combate.barra = barra
	_ver_subclasse.call_deferred(int(estado.get("nivel", 1)))
	hud.renascer.connect(func():
		await combate.renascer()
		if not combate.morto:
			hud.morreu(false))
	heroi.jid = jid
	_meu_balao = Balao.new()
	_meu_balao.visible = false
	_meu_balao.z_index = 11
	_meu_balao.position = Vector2(0, -(heroi.boneco.altura + Heroi.CAIXA.y / 2 + 4))
	heroi.add_child(_meu_balao)
	Rede.mensagem.connect(_mensagem_rede)
	_montar_hud()
	if not OS.has_environment("ELY_SEM_CARREGANDO"):   # a tela de carregamento até o mapa em volta estar montado (cliente/ui/carregando.gd)
		add_child(Carregando.new(self))
	_montar_chat()
	var rast := JanelasMissoes.Rastreador.new(self)   # o rastreador das missões e a seta do objetivo
	rast.name = "Rastreador"
	rast.position = Vector2(14, 150)   # (o lugar certo — embaixo do minimapa — vem de _posicionar_chat)
	_hud.add_child(rast)
	_posicionar_chat.call_deferred()
	interacao = InteracaoDica.new(self)   # celular: a bolinha em cima do que o F faria (tocar = F)
	interacao.name = "InteracaoDica"
	mundo.add_child(interacao)
	guia = GuiaMissao.new(self)   # o caminho da missão: a seta em volta do herói, a distância e a marca no objetivo (também no minimapa)
	guia.name = "GuiaMissao"
	mundo.add_child(guia)
	var dest := JanelasMissoes.Destaque.new(self)   # a borda brilhante no botão que a missão pede
	dest.name = "Destaque"
	_hud.add_child(dest)
	social = SocialCliente.new(self)
	social.name = "Social"
	add_child(social)
	social.sincronizar()
	pvp = PvpCliente.new(self)
	pvp.name = "Pvp"
	add_child(pvp)
	eventos = EventosCliente.new(self)
	eventos.name = "Eventos"
	add_child(eventos)
	naval = NavalCliente.new(self)
	naval.name = "Naval"
	add_child(naval)
	veiculos = VeiculosCliente.new(self)
	veiculos.name = "Veiculos"
	add_child(veiculos)
	barra.veic_acao.connect(func(k):   # a habilidade do veículo: terra (dirigindo/passageiro) ou barco
		if veiculos.modo().size():
			veiculos.acao(k)
		else:
			naval.acao(k))
	naval.carregar(estado.get("naval"))
	veiculos.carregar(estado.get("veiculos"))
	masm = MasmorrasCliente.new(self)
	masm.name = "Masmorras"
	add_child(masm)
	masm.carregar(estado.get("masm"))
	pets = PetsCliente.new(self)
	pets.name = "Pets"
	add_child(pets)
	pets.carregar(estado.get("pet"))
	_config_inicial()
	if JanelaNotas.nova():   # nota de atualização nova: avisa (o botão de notas fica no painel da região)
		avisar("Nova nota de atualização: %s (botão de notas no mapa)." % str(Dados.obter("notas").notas[0].get("titulo", "")))
	if online:
		mandar_pos(true)

# ---------------------------------------------------------------- configurações e sons (Etapa 10)
func _config_inicial() -> void:
	Som.classe = classe
	Som.spec = spec
	clima.mudou_clima.connect(func(t): Som.clima(t if t != "neve" else ""))
	_aplicar_config()
	if online:   # as da conta (servidor) valem mais que as do aparelho
		var x := await Rede.pedir("config:ver")
		if x.get("config") is Dictionary and not x.config.is_empty():
			JanelaConfig.juntar(x.config)
			_aplicar_config()

func _aplicar_config() -> void:
	var C := JanelaConfig.ler()
	Som.aplicar_volumes(C)
	if str(C.get("zoomNivel", "")) != "":
		camera.trocar(str(C.zoomNivel))
	cores_vivas(float(C.get("colorFx", 1)))
	mostrar_fps(bool(C.get("showFps", false)))

func cores_vivas(v: float) -> void:   # o filtro das cores vivas (0 = desligado)
	if is_instance_valid(_cores):
		for c in _cores.get_children():
			if c is CanvasItem and c.material is ShaderMaterial:
				c.material.set_shader_parameter("amt", v)
				c.visible = v > 0

func mostrar_fps(on: bool) -> void:
	if _fps == null:
		_fps = Label.new()
		_fps.name = "FPS"
		_fps.position = Vector2(8, 98)
		_fps.add_theme_color_override("font_color", Color("#9fe39f"))
		_fps.add_theme_color_override("font_outline_color", Nome.BORDA)
		_fps.add_theme_constant_override("outline_size", 3)
		_hud.add_child(_fps)
	_fps.visible = on

func _sons(d: float) -> void:   # a música do lugar (1×/s) e os passos
	_som_t += d
	if _som_t >= 1.0:
		_som_t = 0.0
		var i := {"cena": "mundo"}
		if masm and masm.dentro != null:
			i = {"cena": "masmorra", "masmorra": masm.dentro.id, "chefe": masm.chefe.get("agg", false) and masm.chefe.get("vivo", true)}
		elif sala != null:
			i = {"cena": "interior"}
		else:
			var p := heroi.pos()
			i.mar = naval.dentro
			i.escuro = clima.escuro
			i.bioma = clima._bioma(heroi.global_position)
			i.regiao = mundo.mapa.regiao(p.x, p.y)
			var R := float(Som.cfg().get("musica", {}).get("raioCidade", 7.5))
			for v in mundo.mapa.vilas():
				if Vector2(float(v.x), float(v.y)).distance_to(p / T) < float(v.get("area", R)) + R * 0.3:
					i.cidade = mundo.mapa.regiao(float(v.x) * T, float(v.y) * T)
			i.fazenda = mundo.mapa.perto_fazenda(p.x, p.y, 1) and not i.has("cidade")
		Som.lugar(i)
	if heroi.visible and not heroi.montado and heroi.velocity.length() > 20:
		_passo_t += d
		if _passo_t >= 0.36:
			_passo_t = 0.0
			Som.passo("interior" if sala != null else ("masmorra" if masm and masm.dentro != null else clima._bioma(heroi.global_position)))
	else:
		_passo_t = 0.3
	if _fps and _fps.visible:
		_fps.text = "FPS %d" % Engine.get_frames_per_second()

# ---------------------------------------------------------------- bolinhas de comida (R/G) e Teleporte Universal (T)
func _comida_atalho(i: int) -> void:
	var a: Array = itens.get("atalhoComida", [null, null]) if itens.get("atalhoComida") is Array else [null, null]
	var id = a[i] if i < a.size() else null
	if not id:
		avisar("Comida: escolha uma comida no inventário (Pôr na bolinha).")
		return
	pedir_itens("item:usar", {"id": id})

var _tele_carga := false
func teleporte_universal() -> void:   # carrega carregarSeg s parado (andar ou levar golpe cancela) e o servidor leva ao Teleportador mais perto
	if _tele_carga or not online:
		return
	var x := await Rede.pedir("tele:iniciar")
	if x.has("erro"):
		avisar(str(x.erro))
		if x.get("recMs"):
			combate.barra.recarga("TELE_UNI", int(x.recMs))
		return
	_tele_carga = true
	var p0 := heroi.pos()
	var hp0 := float(hud.get("hp") if hud.get("hp") != null else 0)
	avisar("Teleporte: carregando %d s (fique parado)…" % int(x.seg))
	var fim := Time.get_ticks_msec() + int(float(x.seg) * 1000)
	while Time.get_ticks_msec() < fim:
		await get_tree().process_frame
		if heroi.pos().distance_to(p0) > 6 or combate.morto or (hud.get("hp") != null and float(hud.hp) < hp0):
			_tele_carga = false
			avisar("Teleporte cancelado.")
			return
	_tele_carga = false
	var r := await Rede.pedir("tele:ir")
	if r.has("erro"):
		avisar(str(r.erro))
		return
	combate.barra.recarga("TELE_UNI", int(r.recMs))
	heroi.por_em(Vector2(float(r.x), float(r.y)))
	mundo.centro = heroi.position
	mundo.atualizar(true)
	mandar_pos(true)
	Som.tocar("SFX_PORTAL")
	avisar("Você chegou ao Teleportador de %s." % Combate.reg(Dados.tabelas, r.regiao).get("name", r.regiao))

func _montar_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 40
	add_child(_hud)
	_msg = Label.new()
	_msg.add_theme_font_override("font", Nome.fonte(true))
	_msg.add_theme_font_size_override("font_size", 20)
	_msg.add_theme_color_override("font_outline_color", Nome.BORDA)
	_msg.add_theme_constant_override("outline_size", 6)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_msg.position.y = 70
	_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_msg.add_theme_stylebox_override("normal", Tema.pintura("casa", 12, Vector2(20, 7)))
	_msg.add_theme_color_override("font_color", Tema.CIANO)
	_hud.add_child(_msg)
	_dica = Button.new()
	_dica.focus_mode = Control.FOCUS_NONE
	_dica.add_theme_font_override("font", Nome.fonte(true))
	_dica.add_theme_font_size_override("font_size", 20)
	for e in [["normal", "botao"], ["hover", "botao_sobre"], ["pressed", "botao_aperta"]]:
		_dica.add_theme_stylebox_override(e[0], Tema.pintura(e[1], 14, Vector2(20, 9)))
	_dica.add_theme_color_override("font_color", Tema.CIANO)
	_dica.visible = false
	_dica.pressed.connect(interagir)
	_hud.add_child(_dica)
	var sair_b := Button.new()   # o menu do jogo entra na Etapa 10; por enquanto: voltar para os personagens
	sair_b.name = "Sair"
	sair_b.text = "Personagens"
	sair_b.focus_mode = Control.FOCUS_NONE
	sair_b.add_theme_font_override("font", Nome.fonte(true))
	sair_b.add_theme_font_size_override("font_size", 22)
	sair_b.visible = false   # voltar aos personagens fica nas Configurações (engrenagem do painel da região), como no HTML
	sair_b.pressed.connect(func(): sair_do_jogo.emit())
	_hud.add_child(sair_b)

func avisar(t: String) -> void:
	_msg.text = t
	_msg.reset_size()
	_msg.position.x = (_msg.get_viewport_rect().size.x - _msg.size.x) / 2
	_msg_t = 4.0
	if chat:
		chat.adicionar(t, Tema.OURO, "sistema")   # os avisos também ficam na aba Sistema (e na Geral), como no HTML
	mensagem.emit(t)

func _process(d: float) -> void:
	if heroi == null:
		return
	if sala == null:
		mundo.centro = heroi.position
	else:
		_saida_sala()
	_msg_t -= d
	_msg.visible = _msg_t > 0
	_sons(d)
	_atualizar_dica()
	if online:
		_pos_t += d
		if _pos_t >= 1.0 / float(Dados.obter("servidor").get("rede", {}).get("posHz", 10)):
			_pos_t = 0.0
			mandar_pos()

# ---------------------------------------------------------------- rede
# o mapa de rede: mundo ou a casa (cada porta é uma casa — outrosMapa do HTML)
func mapa_rede() -> String:
	if masm and masm.dentro != null:
		return masm.mapa_rede()   # dentro da masmorra: "masm:<id>"
	if sala == null:
		return "mundo"
	var k := sala.chave.validate_node_name().replace(" ", "").left(24)
	var re := RegEx.create_from_string("[^A-Za-z0-9_]")
	k = re.sub(k, "", true)
	return "int:%s_%s" % [k, predio.get("porta", "0_0")]

func mandar_pos(forcar := false) -> void:
	var p := heroi.pos()
	var anim := heroi.boneco.anim.get_slice(":", 0) if heroi.boneco.anim != "" else "idle"
	var m := {"x": roundi(p.x), "y": roundi(p.y), "dir": heroi.boneco.dir, "anim": anim, "mapa": mapa_rede()}
	if naval:
		naval.pos_extra(m)   # navegando: o barco { t, d, s } vai junto
		veiculos.pos_extra(m)   # dirigindo: o veículo de terra
	var agora := Time.get_ticks_msec()
	if not forcar and m == _pos_ult and agora - _pos_ult_t < 1000:
		return   # parado: manda de novo só de segundo em segundo
	_pos_ult = m
	_pos_ult_t = agora
	Rede.mandar_rapido("pos", m)

func _mensagem_rede(t: String, d: Dictionary) -> void:
	match t:
		"pos:corrigir":   # o servidor não aceitou a posição: volta para a última boa
			if str(d.get("mapa", "mundo")) == mapa_rede():
				naval.corrigir(Vector2(float(d.x), float(d.y)))
				heroi.por_em(Vector2(float(d.x), float(d.y)))
				avisar("O servidor corrigiu a sua posição.")
		"aviso":
			avisar(str(d.get("texto", "")))
		"jog:vida":
			hud.atualizar(d)
			if d.get("morto") and not combate.morto:
				combate._mensagem("jog:morte", {})
			hud.morreu(Combate._b(d.get("morto")))
		"jog:morte":
			hud.morreu(true)
		"pers:itens":
			itens = d
			if combate.barra:
				combate.barra.pocoes_mudaram()
			hud.atualizar({"bronze": d.get("bronze", 0)})
			if is_instance_valid(janela) and not janela is JanelasNpc.Conversa:
				janela.atualizar()
		"mob:mortes":
			hud.atualizar(d)
			if combate.barra:
				combate.barra.nivel = int(d.get("nivel", combate.barra.nivel))
				combate.barra._atualizar()
			_ver_subclasse(int(d.get("nivel", 1)))
		"correio:nova":
			avisar("✉ Carta de %s: %s (Correio)" % [d.get("de", "?"), d.get("assunto", "")])
		"correio:novas":
			avisar("✉ Você tem %d carta(s) nova(s) no Correio — pode ser a resposta de um reporte seu." % int(d.get("n", 0)))
		"chat":
			var ln: Array = social.linha(d) if social else ["%s: %s" % [d.get("nome", "?"), d.get("texto", "")], Color.WHITE]
			_chat_linha(ln[0], ln[1], str(d.get("canal", "local")))
			if str(d.get("de", "")) == jid and str(d.get("canal", "local")) == "local":
				_meu_balao.falar(str(d.get("texto", "")))

# ---------------------------------------------------------------- chat local (o resto do chat — global, guilda, grupo — Etapa 8)
func _montar_chat() -> void:   # o chat com abas da HUD (cliente/ui/chat_ui.gd)
	chat = ChatUI.new()
	chat.name = "Chat"
	chat.jogo = self
	_hud.add_child(chat)
	chat.mandar.connect(_chat_mandar)
	_chat_log = chat.log_box
	_chat_campo = chat.campo
	_chat_botao = Button.new()   # celular: a "alça" do chat no rodapé do meio, com a setinha (#chat-toggle do HTML)
	_chat_botao.name = "ChatAlca"
	_chat_botao.flat = true
	_chat_botao.focus_mode = Control.FOCUS_NONE
	_chat_botao.tooltip_text = "Chat"
	var ic_chat: Texture2D = Tema.figura("ic_reporte")
	_chat_botao.draw.connect(func():
		var r := Rect2(Vector2.ZERO, _chat_botao.size)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color8(0x2e, 0x20, 0x15)
		sb.border_color = Tema.BORDA
		sb.set_border_width_all(2)
		sb.corner_radius_top_left = 16
		sb.corner_radius_top_right = 16
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		_chat_botao.draw_style_box(sb, r)
		if ic_chat:
			_chat_botao.draw_texture_rect(ic_chat, Rect2(r.size / 2 - Vector2(11, 11), Vector2(22, 22)), false)
		var f := Nome.fonte(true)
		_chat_botao.draw_string(f, Vector2(r.size.x / 2 - 5, -3), "▲", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.CIANO))
	_chat_botao.pressed.connect(func(): chat.alternar())
	_hud.add_child(_chat_botao)
	chat.alca = _chat_botao
	get_viewport().size_changed.connect(_posicionar_chat)
	_posicionar_chat()

func _posicionar_chat() -> void:
	var tela := get_viewport_rect().size
	_chat_botao.size = Vector2(56, 34)
	chat.posicionar()
	var rast := _hud.get_node_or_null("Rastreador") as Control
	if rast:   # as missões embaixo do minimapa, na largura do painel da região
		rast.position = Vector2(tela.x - 12 - 196 + 10, 12 + (6 + (176 if Controles.toque else 196) + 56) + 14)

func _chat_linha(t: String, cor := Color.WHITE, canal := "local") -> void:
	chat.adicionar(t, cor, canal)

func _chat_abrir() -> void:
	if social:
		_chat_campo.placeholder_text = social.dica()
	chat.abrir_campo()

func _chat_fechar() -> void:
	_chat_campo.release_focus()
	Controles.travado = false

func _chat_mandar(t: String) -> void:
	_chat_campo.text = ""
	_chat_fechar()
	if Controles.toque and chat.aberto:
		chat.alternar()
	if t.strip_edges() == "":
		return
	if not online:
		_meu_balao.falar(t)
		return
	var m := social.ler_chat(t)   # /g /p /gu /l /w Nome /r /j mudam o canal
	if m.is_empty():
		return
	var x := await Rede.pedir("chat", m)
	if x.has("erro"):
		avisar(str(x.erro))

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not _chat_campo.has_focus() and not Controles.travado:
		match e.physical_keycode:
			KEY_I: abrir_janela("mochila")
			KEY_C: abrir_janela("personagem")
			KEY_J, KEY_L: abrir_janela("missoes")   # L como no HTML (J ficou também)
			KEY_N:   # N = a janela do barco (no barco) ou a carga do transporte (como o HTML)
				if naval.dentro or naval.a_bordo != null:
					_por_janela(NavalCliente.JanelaBarco.new(self))
				else:
					_por_janela(VeiculosCliente.JanelaCarga.new(self, "vehicleCargo"))
			KEY_K: abrir_janela("habilidades")
			KEY_B: abrir_janela("bestiario")
			KEY_O: abrir_janela("social")
			KEY_V: abrir_janela("veiculos")
			KEY_M: abrir_janela("mapa")
			KEY_P: abrir_janela("profissoes")
			KEY_Q: pedir_itens("pocao:usar", {"kind": "hp"})   # Q: a poção de vida (a da bolinha ou a menor que tiver)
			KEY_E: pedir_itens("pocao:usar", {"kind": "mana"})
			KEY_R: _comida_atalho(0)
			KEY_G: _comida_atalho(1)
			KEY_T: teleporte_universal()
			KEY_ESCAPE:   # Esc: fecha a janela aberta; sem janela, abre as Configurações (como o HTML)
				if is_instance_valid(janela):
					janela.fechar()
				else:
					abrir_janela("config")
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER) and not _chat_campo.has_focus():
		_chat_abrir()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and _chat_campo.has_focus():
		_chat_campo.text = ""
		_chat_fechar()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- interação (F)
# no mundo: NPCs e portas a até 3 casas (npcsPerto do HTML: o mais perto primeiro; decoração não conta)
func npcs_perto() -> Array:
	var p := heroi.pos()
	var out := []
	for o in mundo.npcs:
		var n: Dictionary = o.get_meta("npc")
		if n.get("decor"):
			continue
		var dd: float = o.position.distance_to(p)
		if dd < 3 * T:
			out.append([dd, o])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(x): return x[1])

# na sala: o interativo mais perto a até 2,2 casas (nearest do HTML, que mede 8 px acima do ponto)
func perto_na_sala() -> Variant:
	var p := heroi.pos()   # o herói é filho da sala: coordenadas da sala
	var melhor = null
	var md := 2.2 * T
	for o in sala.interativos:
		var dd := Vector2(float(o.x), float(o.y) - 8).distance_to(p)
		if dd < md:
			md = dd
			melhor = o
	return melhor

func _alvo_agora() -> Variant:
	if sala:
		return perto_na_sala()
	if not pesca.pescando.is_empty():   # pescando: F puxa a linha (ou é o golpe do minijogo)
		return {"role": "puxar"}
	var mp = masm.perto()   # masmorra: a entrada perto (de barco: o redemoinho) / a saída lá dentro
	if mp != null:
		return mp
	if naval.dentro or naval.a_bordo != null:   # navegando: F encostado na terra desembarca; em alto mar pega o que boia ou pesca
		var nv0 = naval.perto()
		if nv0 != null:
			return nv0
		var cb = chao.perto()
		return cb if cb != null else pesca.perto()
	if veiculos.vehicle != "" or veiculos.carona != null:   # dirigindo / passageiro: F desce
		return veiculos.perto()
	var l := npcs_perto()
	if l.size():
		return l[0]
	var nb = naval.perto()   # perto do meu barco: entrar
	if nb != null:
		return nb
	var nv = veiculos.perto()   # perto do meu veículo estacionado / do veículo de alguém do grupo
	if nv != null:
		return nv
	var c = chao.perto()   # pacote/peixe no chão
	if c != null:
		return c
	var cp = monstros.corpo_perto(heroi.pos(), itens.get("equipment", {}).get("faca")) if monstros else null   # Coureiro: o animal morto (faca equipada)
	if cp != null:
		return {"role": "corpo", "mob": cp}
	var pc = pvp.perto() if pvp else null   # poça de sangue: Denunciar
	if pc != null:
		return pc
	var fz = fazendas.perto()   # canteiro da fazenda / obra
	if fz != null:
		return fz
	var pe = pesca.perto()   # cardume de pesca
	return pe if pe != null else coleta.perto()   # sem NPC/porta perto: o ponto de coleta (árvore, minério, erva)

func _texto_dica(a) -> String:
	if a == null:
		return ""
	if a is Node2D:
		var n: Dictionary = a.get_meta("npc")
		if n.get("door"):
			return "Entrar: %s (F)" % n.get("label", "Entrada")
		match str(Boneco.dados(str(n.get("cid", ""))).get("role", "")):   # como o HTML: o baú do Banco (dono 30/10) e o caldeirão/fogueira dizem o que abrem
			"banco": return "Abrir o Baú do Banco (F)"
			"cozinha": return "Preparar poções no Caldeirão (F)" if n.get("shop") == "caldeirao" else "Cozinhar na Fogueira (F)"
		return "Falar com %s (F)" % _nome_npc(n)
	match str(a.role):
		"coleta": return coleta.dica(a)
		"chao": return "Pegar %s (F)" % a.nome
		"corpo": return "Tirar o couro: %s (F)" % str(a.mob.t.get("name", "animal"))
		"poca": return "Denunciar %s (F)" % a.nome
		"pesca": return pesca.dica(a)
		"fazenda", "obra", "espantalho", "animal", "fazporta": return fazendas.dica(a)
		"barco": return naval.dica(a)
		"veiculo": return veiculos.dica(a)
		"masm": return masm.dica(a)
		"puxar": return "" if pesca.jogo_ui != null else "Puxar (F)"
		"npc": return "Falar com %s (F)" % _nome_npc(a.npc)
		"cama": return "Descansar (F)"
		"bau": return "%s (F)" % a.get("label", "Abrir baú") if a.get("label") else "Abrir baú (F)"
		"escada": return "%s (F)" % a.link.get("label", "Escada") if a.link.get("label") else "Escada (F)"
		"saida": return "Sair (F)"
	return "Oficina (F)"

func _nome_npc(n: Dictionary) -> String:
	if n.get("label"):
		return str(n.label)
	return str(Boneco.dados(str(n.get("cid", ""))).get("name", "NPC"))

func _atualizar_dica() -> void:
	var a = _alvo_agora()
	_dica_alvo = a
	var t := _texto_dica(a)
	_dica.visible = t != "" and not (Controles.toque and chat != null and chat.aberto) and not (interacao != null and interacao.ativa)   # o que tem bolinha sai da caixinha   # chat aberto no celular: o aviso some (como o HTML)
	if t != "" and _dica.text != t:
		_dica.text = t
		_dica.reset_size()
	var tela := _dica.get_viewport_rect().size
	if Controles.toque:   # #hints do HTML: no celular à esquerda do arco (right 340, bottom 30); no PC acima da barra (bottom 104, left 50% + 54)
		_dica.position = Vector2(tela.x - 410 - _dica.size.x, tela.y - 30 - _dica.size.y)   # à esquerda do correr
	else:
		_dica.position = Vector2(tela.x / 2 + 54 - _dica.size.x / 2, tela.y - 116 - _dica.size.y)

func interagir() -> void:
	var a = _alvo_agora()
	if a == null:
		return
	if a is Node2D:
		var n: Dictionary = a.get_meta("npc")
		if n.get("door"):
			entrar(n)
		else:
			falar(n)
		return
	match str(a.role):
		"coleta": coleta.coletar(a)
		"chao": chao.pegar(a)
		"corpo":
			var tx: String = await monstros.esfolar(a.mob)
			if tx != "":
				avisar(tx)
		"poca": pvp.denunciar(a)
		"pesca": pesca.usar(a)
		"fazenda", "obra", "espantalho", "animal", "fazporta": fazendas.usar(a)
		"barco": naval.usar(a)
		"veiculo": veiculos.usar(a)
		"masm": masm.usar(a)
		"puxar": pesca.puxar()
		"saida": sair()
		"escada": _escada(a.link)
		"npc": falar(a.npc)
		"cama":
			var xc := await Rede.pedir("casa:descansar")
			avisar(str(xc.erro) if xc.has("erro") else "Você descansou: vida e mana recuperadas.")
		"bau": abrir_bau(str(a.get("bau")) if a.get("bau") else str(predio.get("bau", "bau_casa")) if predio is Dictionary and predio.get("bau") else "bau_casa")
		_: avisar("Oficina da casa: a produção usa as receitas de crafting (Etapa 6).")

var _ja_falou := {}   # tipos de NPC com quem já conversou nesta sessão (depois vai direto para a loja — como o HTML)

func falar(n: Dictionary) -> void:   # conversa → missões / loja / banco
	Som.evento("npc:talk")
	if online and (n.get("quest") or n.get("shop")):   # objetivo "falar": o servidor confere que está perto e conta
		Rede.pedir("missao:falar", {"npc": n.quest} if n.get("quest") else {"loja": n.shop})
	if n.get("quest"):   # NPC de missão: a conversa com as missões dele
		_por_janela(JanelasMissoes.ConversaMissao.new(self, n, _nome_npc(n)))
		return
	var shop = Dados.obter("items").get("shops", {}).get(str(n.get("shop", "")))
	if shop is Dictionary and (str(Boneco.dados(str(n.get("cid", ""))).get("role", "")) in ["maquina", "correio", "cozinha", "banco"] or n.get("shop") == "cozinha"):   # HTML 8.443: a Cozinheira abre as receitas direto   # máquina, correio, caldeirão/fogueira e o baú do Banco (dono 30/10): sem conversa, abre direto
		abrir_loja(str(n.shop), n)
		return
	var chave := str(n.get("cid", "")) + "|" + str(n.get("shop", ""))
	if shop is Dictionary and _ja_falou.has(chave):
		abrir_loja(str(n.shop), n)
		return
	_ja_falou[chave] = true
	_por_janela(JanelasNpc.Conversa.new(self, n, _nome_npc(n)))

# muda o modo de controle (Configurações): toque = celular, senão PC; tudo da HUD se arruma de novo
func modo_controle(toque: bool) -> void:
	Controles.toque = toque
	hud._posicionar()
	if combate.barra:
		combate.barra._posicionar()
	controles._posicionar()
	_posicionar_chat()

# ---------------------------------------------------------------- entre jogadores (Etapa 8)
# pena cumprida: o servidor solta na cidade do julgamento (sai da cela direto para lá)
func soltar(p: Vector2) -> void:
	if sala != null:
		sair()
	heroi.por_em(p)
	mundo.centro = heroi.position
	mundo.atualizar(true)
	if online:
		mandar_pos(true)

func trocar_janela(j: Janela) -> void:
	_por_janela(j)

func menu_jogador(alvo: Dictionary) -> void:   # o menu de outro jogador (persId, jid ou nome)
	_por_janela(JanelasSocial.MenuJogador.new(self, alvo))

func inspecionar(pid: int) -> void:
	var x := await Rede.pedir("social:inspecionar", {"persId": pid})
	if x.has("erro"):
		avisar(str(x.erro))
		return
	_por_janela(JanelasSocial.Inspecionar.new(x))

func abrir_troca() -> void:
	var j := JanelasSocial.Troca.new(self)
	j.set_meta("qual", "troca")
	_por_janela(j)

func privado_com(nome: String) -> void:
	if not social:
		return
	social.pm_alvo = nome
	social.canal = "privado"
	_chat_abrir()

func _por_janela(j: Janela) -> void:
	if is_instance_valid(janela):
		janela.fechar()
	janela = j
	if _camada_janelas == null:
		_camada_janelas = CanvasLayer.new()
		_camada_janelas.layer = 60
		add_child(_camada_janelas)
	_camada_janelas.add_child(janela)

func usar_titulo(t) -> void:   # escolher (ou tirar, com o mesmo) o título: o servidor confere
	var x := await Rede.pedir("titulo:usar", {"titulo": null if t == titulo else t})
	if x.has("erro"):
		avisar(str(x.erro))
		return
	titulo = x.get("titulo")
	avisar("Título em uso: %s." % titulo if titulo else "Sem título.")
	if is_instance_valid(janela):
		janela.atualizar()

func abrir_loja(id: String, _n := {}) -> void:
	var shop = Dados.obter("items").get("shops", {}).get(id)
	if not shop is Dictionary:
		return
	if shop.get("bank"):
		var x := await Rede.pedir("banco:ver")
		if x.has("erro"):
			avisar(str(x.erro))
			return
		_por_janela(JanelasNpc.JanelaBanco.new(self, x.banco))
		return
	if shop.get("craft") or shop.get("fundir") or shop.get("gemas") or shop.get("troca"):   # oficinas: Forja, Produzir, Fornalha (cliente/ui/janelas_oficina.gd)
		_por_janela(JanelasOficina.Producao.new(self, id))
		return
	if shop.get("heal") or shop.get("bencao"):
		_por_janela(JanelasOficina.Curandeiro.new(self, id))
		return
	if shop.get("regioes"):
		_por_janela(JanelasOficina.Teleporte.new(self))
		return
	if shop.get("montaria"):   # Mestre de Montaria: montarias e veículos, consertar (shopMontaria do HTML)
		_por_janela(JanelasOficina.Montaria.new(self, id))
		return
	if shop.get("ranking"):
		_por_janela(JanelasMissoes.Ranking.new(self))
		return
	if shop.get("eventos"):   # Mestre da Arena: inscrição nos eventos diários (Etapa 8)
		_por_janela(EventosCliente.JanelaArena.new(self))
		return
	if shop.get("leilao"):   # Leiloeiro: leilão de itens entre jogadores + Lotes (Etapa 8)
		_por_janela(JanelasNpc.JanelaLeilao.new(self, id))
		return
	if shop.get("correio"):   # caixa de correio (Etapa 8)
		_por_janela(JanelaCorreio.new(self))
		return
	if shop.get("guildaMestre"):   # Mestre da Guilda: criar a guilda e a Loja da Guilda (Etapa 8)
		_por_janela(JanelasSocial.MestreGuilda.new(self))
		return
	if shop.get("bauKey") == "guildChest":   # baú da guilda (sala da Guilda)
		var j := JanelasSocial.Social.new(self, "guilda")
		j._sub = "bau"
		_por_janela(j)
		return
	if shop.get("packages"):
		_por_janela(JanelasOficina.Pacotes.new(self, id))
		return
	if shop.get("delivery"):
		_por_janela(JanelasOficina.Entrega.new(self, id))
		return
	if shop.get("items", []).is_empty() and shop.get("buys", []).is_empty() and shop.get("lotes", []).is_empty():
		avisar("%s: esse serviço chega com o sistema dele." % shop.get("name", id))
		return
	_por_janela(JanelasNpc.Loja.new(self, id))

# Teleportador de região: o servidor confere, cobra e muda a posição; o jogo leva o herói junto
func teleportar(regiao: String, de := "") -> void:
	var x := await Rede.pedir("npc:teleRegiao", {"regiao": regiao, "de": de})
	if x.has("erro"):
		avisar(str(x.erro))
		return
	if is_instance_valid(janela):
		janela.fechar()
	heroi.por_em(Vector2(float(x.x), float(x.y)))
	mundo.centro = heroi.position
	mundo.atualizar(true)
	camera.global_position = heroi.global_position + camera.desvio
	_pos_ult = {}
	mandar_pos(true)
	avisar("Viagem para %s (%d ouro)." % [str(Combate.reg(Dados.tabelas, regiao).get("name", regiao)), int(x.get("pago", 0))])

func pedir_loja(t: String, m: Dictionary) -> void:
	var x := await Rede.pedir(t, m)
	if x.has("erro"):
		avisar(str(x.erro))
		return
	if t == "loja:comprar":
		avisar("Comprado por %d ouro." % int(x.get("total", 0)))
	else:
		avisar("Vendido por %d ouro." % int(x.get("total", 0)))

func _soltar_da_sala() -> void:   # a bolinha do celular estava dentro da sala que vai sumir: volta para o mundo
	if interacao != null and is_instance_valid(sala) and interacao.get_parent() == sala:
		interacao.reparent(mundo, false)

func abrir_bau(qual: String) -> void:   # casa: o seu baú; sede da guilda: o baú da guilda (InteriorScene do HTML)
	if qual == "bau_guilda":
		abrir_loja("bau_guilda")
		return
	var x := await Rede.pedir("bau:casa", {"acao": "ver"})
	if x.has("erro"):
		avisar(str(x.erro))
		return
	_por_janela(JanelasNpc.JanelaBanco.new(self, x.banco))

func pedir_banco(t: String, m: Dictionary) -> void:
	var x := await Rede.pedir(t, m)
	if x.has("erro"):
		avisar(str(x.erro))
		return
	if is_instance_valid(janela) and janela is JanelasNpc.JanelaBanco and x.get("banco") is Dictionary:
		janela.banco = x.banco
		janela.atualizar()

# clicar/tocar no NPC ou na porta (perto) também conversa / entra, como no HTML
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE and not Controles.travado:
		combate.atacar_mais_proximo()   # dono 23/10: Espaço = inimigo mais perto no alcance + ataque automático
		get_viewport().set_input_as_handled()
		return
	# OUTRO JOGADOR (Outros.js do HTML): botão direito (PC) ou segurar o dedo 450 ms (celular) abre o menu dele — antes do NPC (dono 30/10,
	# HTML 8.426: morador parado em cima do jogador pegava o botão direito); o toque rápido escolhe ele como alvo
	if sala == null and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and Controles.toque:
		if e.pressed:
			_segura = {"t": Time.get_ticks_msec(), "p": Vista.mouse()}
		elif not _segura.is_empty():
			var sw: Vector2 = _segura.p
			var longo: bool = Time.get_ticks_msec() - int(_segura.t) >= 450 and Vista.mouse().distance_to(sw) < 14
			_segura = {}
			var jid0 := outros.no_ponto(sw) if longo else ""
			if jid0 != "":
				menu_jogador({"jid": jid0})
				get_viewport().set_input_as_handled()
				return
	if sala == null and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		var jid1 := outros.no_ponto(Vista.mouse())
		if jid1 != "":
			menu_jogador({"jid": jid1})
			get_viewport().set_input_as_handled()
			return
	if sala or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var w := Vista.mouse()
	if combate.clique_mira(w):   # habilidade esperando o alvo/ponto
		get_viewport().set_input_as_handled()
		return
	var mob = monstros.no_ponto(w)
	if mob != null:   # tocou/clicou no monstro: seleciona e liga o auto-ataque (não anda até ele — combat.autoAtaque.seguirClique)
		combate.selecionar(mob)
		get_viewport().set_input_as_handled()
		return
	var jid := outros.no_ponto(w)
	if jid != "":   # tocou no outro jogador: ele vira o alvo (PvP: o servidor confere PK, zona e facção)
		combate.selecionar_jogador(jid)
		get_viewport().set_input_as_handled()
		return
	for o in mundo.npcs:
		var n: Dictionary = o.get_meta("npc")
		var r := Rect2(o.position + Vector2(-16, -20), Vector2(32, 26)) if n.get("door") else Rect2(o.position + Vector2(-20, -60), Vector2(40, 66))
		if (Vista.toca_npc(o) if Vista.pronto() else r.has_point(w)):
			if o.position.distance_to(heroi.pos()) < 3 * T:
				if n.get("door"):
					entrar(n)
				else:
					falar(n)
			else:
				avisar("Chegue mais perto.")
			get_viewport().set_input_as_handled()
			return

# ---------------------------------------------------------------- prédios (enterBuilding / InteriorScene / leave do HTML)
func entrar(n: Dictionary, via := "") -> void:
	var rooms: Dictionary = Dados.obter("interiors").get("rooms", {})
	var qual := str(n.get("room", ""))
	var troca = Dados.obter("interiors").get("salaDe", {}).get(qual)   # HTML 8.443: a porta abre noutra sala (a Torre dos Magos na sala oval)
	if troca is String and rooms.has(troca):
		qual = troca
	if not rooms.has(qual):
		return
	if sala == null:
		volta = heroi.pos()
		predio = {"room": qual, "label": n.get("label"), "npc": n.get("inner"), "bau": n.get("bau"), "main": qual,
			"porta": "%d_%d" % [roundi(float(n.get("x", volta.x)) / T), roundi(float(n.get("y", volta.y)) / T)]}   # cada porta é uma casa
	_trocar_sala(qual, via)
	if via == "":
		avisar("Você entrou: %s. Saia pela porta de baixo." % str(predio.get("label") if predio.get("label") else sala.sala.get("name", qual)))
	entrou_predio.emit(qual)

func _trocar_sala(qual: String, via: String) -> void:
	if sala:
		heroi.get_parent().remove_child(heroi)
		_soltar_da_sala()
		sala.queue_free()
	else:
		mundo.objetos.remove_child(heroi)
		mundo.visible = false
		mundo.process_mode = Node.PROCESS_MODE_DISABLED
		clima.masmorra = true
	sala = Sala.new()
	sala.name = "Sala"
	sala.position = LONGE
	var de := predio.duplicate()
	de.room = qual
	if via != "":
		de.via = via
	add_child(sala)
	sala.montar(qual, de)
	clima.sala_fundo = sala.fundo
	heroi.dentro = true
	heroi.z_index = 1   # personagem sempre na frente dos móveis (PERS do HTML); o topo das paredes (z 99) fica por cima
	sala.pecas.add_child(heroi)
	outros.trocar_lugar(sala.pecas)
	monstros.trocar_mapa(mapa_rede(), sala.pecas)
	heroi.por_em(sala.spawn)
	heroi.boneco.dir = "up"
	camera.enquadrar_sala(sala)
	if online:
		mandar_pos(true)

func _escada(link: Dictionary) -> void:
	if link.get("at"):   # porta para outro cômodo da mesma sala
		heroi.por_em(Vector2(float(link.at.x), float(link.at.y)))
		return
	var to := str(link.get("to", ""))
	if not Dados.obter("interiors").get("rooms", {}).has(to):
		return
	var de := sala.chave
	_trocar_sala(to, de)

func _saida_sala() -> void:
	var p := heroi.pos()
	var ex = sala.saida
	if sala.sala.get("type") == "mapa" and ex == null:
		return   # andar de cima/de baixo: só sai pela escada
	if ex != null:
		if p.y > float(ex.y) and p.x > float(ex.x0) and p.x < float(ex.x1):
			sair()
	elif p.y > sala.H - T + 6 and absf(p.x - sala.W / 2.0) < T:
		sair()

func sair() -> void:
	if sala == null:
		return
	if pvp and pvp.preso() and sala.chave == "cela":
		avisar("Preso: a porta da cela só abre quando a pena acabar.")
		return
	avisar("Você saiu: %s." % str(predio.get("label") if predio.get("label") else sala.sala.get("name", "")))
	heroi.get_parent().remove_child(heroi)
	_soltar_da_sala()
	sala.queue_free()
	sala = null
	clima.sala_fundo = null
	heroi.dentro = false
	heroi.z_index = 0
	mundo.visible = true
	mundo.process_mode = Node.PROCESS_MODE_INHERIT
	clima.masmorra = false
	mundo.objetos.add_child(heroi)
	outros.trocar_lugar(mundo.objetos)
	monstros.trocar_mapa("mundo", mundo.objetos)
	heroi.por_em(volta)
	heroi.boneco.dir = "down"
	camera.voltar_mundo(heroi)
	predio = {}
	if online:
		mandar_pos(true)
	saiu_predio.emit()

# ---------------------------------------------------------------- subclasse no nível 10 (hudSubclasse.js do HTML)
var _janela_sub: PanelContainer

func _ver_subclasse(nivel: int) -> void:
	var C := Classes.cfg(Dados.tabelas)
	if not online or not Classes.inicial(Dados.tabelas, classe) or nivel < int(C.get("nivelEscolha", 10)) or _janela_sub != null:
		return
	_janela_sub = PanelContainer.new()
	_janela_sub.theme = Tema.tema()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_janela_sub.add_child(v)
	var t := Label.new()
	t.text = "Escolha a sua subclasse"
	t.theme_type_variation = "Titulo"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := Label.new()
	d.text = "As habilidades da outra saem da barra e entram as da escolhida. Não dá para voltar."
	d.theme_type_variation = "Apagado"
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 640
	v.add_child(d)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for sub in Classes.cls(Dados.tabelas, classe).get("subclasses", []):
		var c := Classes.cls(Dados.tabelas, sub)
		var b := Button.new()
		b.custom_minimum_size = Vector2(310, 200)
		b.text = "\n\n\n\n" + str(c.get("name", sub))
		b.name = "sub_" + str(sub)
		var bon := Boneco.new()
		bon.montar(Boneco.do_heroi(str(sub)), 1.0, 2.0)
		bon.scale = Vector2(1.4, 1.4)
		bon.position = Vector2(155, 120)
		b.add_child(bon)
		var s_id := str(sub)
		b.pressed.connect(func(): escolher_subclasse(s_id))
		h.add_child(b)
	var depois_b := Button.new()
	depois_b.text = "Depois"
	depois_b.pressed.connect(func():
		_janela_sub.queue_free()
		_janela_sub = null)
	v.add_child(depois_b)
	_hud.add_child(_janela_sub)
	_janela_sub.reset_size()
	_janela_sub.position = (get_viewport_rect().size - _janela_sub.size) / 2

func escolher_subclasse(sub: String) -> void:
	var x := await Rede.pedir("classe:escolher", {"classe": sub})
	if x.has("erro"):
		avisar(str(x.erro))
		return
	classe = str(x.classe)
	spec = str(x.spec) if x.get("spec") else ""
	heroi.vestir(str(x.skin) if Boneco.existe(str(x.get("skin", ""))) else Boneco.do_heroi(classe, spec))
	combate.barra.configurar({"barra": x.barra, "nivel": combate.barra.nivel}, classe, spec)
	avisar("Agora você é %s!" % Classes.cls(Dados.tabelas, classe).get("name", classe))
	if _janela_sub:
		_janela_sub.queue_free()
		_janela_sub = null

# ---------------------------------------------------------------- itens: janelas e pedidos (Etapa 6)
const JANELA_MISSAO := {"mochila": "inventory", "personagem": "character", "missoes": "quests", "bestiario": "bestiary", "habilidades": "skills"}
var talents := {}   # os cristais postos (o servidor manda — janela de habilidades)

# o servidor mudou o livro de habilidades (barra, conjunto, passivas, cristais): a barra da HUD segue
func livro_mudou(x: Dictionary) -> void:
	talents = x.get("talents", talents) if x.get("talents") is Dictionary else {}
	if combate.barra and x.get("barra") is Array:
		combate.barra.sets = x.barra
		combate.barra.atual = int(x.get("barSet", combate.barra.atual))
		combate.barra._troca.text = ["I", "II", "III"][combate.barra.atual]
		combate.barra._atualizar()
	missoes.agendar()   # alvo do objetivo "janela"

func abrir_janela(qual: String) -> void:
	var era := ""
	if is_instance_valid(janela):
		era = str(janela.get_meta("qual", ""))
		janela.fechar()
		janela = null
	if era == qual:
		return   # a mesma tecla fecha
	var j: Janela
	match qual:
		"mochila": j = JanelasPersonagem.Mochila.new(self)
		"missoes": j = JanelasMissoes.Missoes.new(self)
		"habilidades": j = JanelaHabilidades.new(self)
		"social": j = JanelasSocial.Social.new(self)
		"config": j = JanelaConfig.new(self)
		"veiculos": j = NavalCliente.JanelaVeiculos.new(self)
		"mapa": j = JanelaMapa.new(self)
		"profissoes": j = JanelaProfissoes.new(self)
		"notas": j = JanelaNotas.new(self)
		"bestiario":
			missoes.sincronizar()
			j = LivroBestiario.new(self)   # o livro igual ao do HTML (cliente/ui/livro_bestiario.gd)
		_: j = JanelasPersonagem.Personagem.new(self)
	j.set_meta("qual", qual)
	if not Controles.toque:
		j.tecla = {"mochila": "I", "personagem": "C", "habilidades": "K", "profissoes": "P", "missoes": "J", "bestiario": "B", "mapa": "M", "social": "O", "veiculos": "V", "config": "Esc"}.get(qual, "")
	_por_janela(j)   # as janelas ficam por cima da HUD
	if missoes and JANELA_MISSAO.has(qual):
		missoes.evento("janela", {"alvo": JANELA_MISSAO[qual]})

func pedir_itens(t: String, m: Dictionary) -> void:
	if not online:
		return
	var equip_id = itens.get("inventory", [])[int(m.i)].id if t == "inv:equipar" and int(m.get("i", -1)) in range(itens.get("inventory", []).size()) and itens.inventory[int(m.i)] is Dictionary else null
	var x := await Rede.pedir(t, m)
	if x.has("erro"):
		avisar(str(x.erro).substr(0, 1).to_upper() + str(x.erro).substr(1))
		return
	if equip_id:
		missoes.evento("equipou", {"item": equip_id})
	var topo := heroi.position - Vector2(0, heroi.boneco.altura + 14)
	if x.get("cura"):
		TextoFlutuante.mostrar(heroi.get_parent(), topo, "+%d" % int(x.cura), Color8(0x7c, 0xfc, 0x9a) if x.get("kind") in ["hp", "ambos"] else Color8(0x7a, 0xb8, 0xff))
	if x.get("curaMana"):   # Revigorante: a mana também
		TextoFlutuante.mostrar(heroi.get_parent(), topo - Vector2(0, 14), "+%d" % int(x.curaMana), Color8(0x7a, 0xb8, 0xff))
	if x.get("kind") in ["hp", "mana", "ambos"] and int(x.get("recargaMs", 0)) > 0 and combate.barra:   # a recarga desta poção nas bolinhas (P 10 s, M 20 s, G 30 s)
		combate.barra.pocao_ate = Time.get_ticks_msec() + int(x.recargaMs)
	if x.has("abertas"):
		var l := []
		for it in x.get("ganho", {}):
			l.append("%d× %s" % [int(x.ganho[it]), Regras.item(Dados.tabelas, it).get("name", it)])
		for e in x.get("equips", []):
			l.append("%s (%s)" % [Regras.item(Dados.tabelas, e.id).get("name", e.id), e.rarity])
		avisar("Bolsinha: +%d ouro%s" % [int(x.dinheiro), (", " + ", ".join(l)) if l.size() else ""])
	if x.get("buffs") is Array or x.get("buff") is Dictionary:
		avisar("Bônus ativo por %d min." % roundi(float(x.get("segundos", 0)) / 60.0))
