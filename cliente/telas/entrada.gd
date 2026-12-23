extends Control
class_name Entrada
# TELA DE ENTRADA = LOGIN (como src/ui/title.js do HTML; o jogo é 100% online, todos no mesmo mundo):
# conecta ao servidor → entra na conta (e-mail + senha), cria conta ou entra como convidado ("lembrar de mim" guarda a sessão no
# aparelho: user://sessao.json) → escolhe o LADO (Aerith azul ou Karun vermelho — game.json → faccoes) → escolhe um dos personagens
# daquele lado (até personagem.porConta na conta) ou cria um (nome + classe inicial) → entra no mundo.
# Antes de tudo: jogar ONLINE ou SOZINHO neste aparelho (o servidor roda dentro do jogo, sem internet e sem conta — comum/rede.gd).
# Sem conexão: aviso, "Tentar de novo" e "Jogar sozinho". Quem decide tudo (nome em uso, classe, lado) é o servidor.
# Endereço do servidor: --servidor-url=ws://… > ELY_SERVIDOR > o escolhido no aparelho (tela "sem conexão" → Endereço do servidor) >
# config/godot.json → rede.servidor.

signal entrou(estado: Dictionary, personagem: Dictionary)

const SESSAO := "user://sessao.json"
const SESSAO_LOCAL := "user://sozinho/sessao.json"
var conta := {}
var lado = null                 # facção escolhida nesta tela
var aviso := ""                 # por que voltou para cá (conexão caiu, entrou em outro aparelho…): aparece no próximo cartão
var _cartao: PanelContainer
var _caixa: VBoxContainer
var _erro: Label
var _rolagem: ScrollContainer

static func url_servidor() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--servidor-url="):
			return a.get_slice("=", 1)
	if OS.has_environment("ELY_SERVIDOR"):
		return OS.get_environment("ELY_SERVIDOR")
	var c := ConfigFile.new()
	if c.load(JanelaConfig.ARQ) == OK and str(c.get_value("rede", "servidor", "")) != "":
		return str(c.get_value("rede", "servidor"))
	return str(Dados.godot.get("rede", {}).get("servidor", "ws://127.0.0.1:8080"))

static func guardar_servidor(url: String) -> void:   # o endereço escolhido no aparelho ("" = volta ao padrão do jogo)
	var c := ConfigFile.new()
	c.load(JanelaConfig.ARQ)
	c.set_value("rede", "servidor", url)
	c.save(JanelaConfig.ARQ)

# "192.168.0.10" → "ws://192.168.0.10:8080"; "meujogo.up.railway.app" → "wss://meujogo.up.railway.app"
static func normalizar(t: String) -> String:
	t = t.strip_edges()
	if t == "" or t.begins_with("ws://") or t.begins_with("wss://"):
		return t
	var ip := RegEx.create_from_string("^[0-9.]+(:[0-9]+)?$").search(t) != null or t.begins_with("localhost")
	if ip:
		return "ws://" + t + ("" if ":" in t else ":8080")
	return "wss://" + t

func _ready() -> void:
	theme = Tema.tema()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := TextureRect.new()   # a arte de abertura (blender/pintar_abertura.py), respirando devagar
	fundo.texture = load("res://assets/ui/carregamento_fundo.jpg")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var tw := fundo.create_tween().set_loops()
	for z in [1.06, 1.0]:
		tw.tween_method(func(v: float):
			fundo.pivot_offset = fundo.size / 2
			fundo.scale = Vector2(v, v), 1.0 if z > 1 else 1.06, z, 24.0).set_trans(Tween.TRANS_SINE)
	var brasa := CPUParticles2D.new()   # vaga-lumes
	brasa.amount = 26
	brasa.lifetime = 9.0
	brasa.preprocess = 9.0
	brasa.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	brasa.emission_rect_extents = Vector2(900, 380)
	brasa.position = Vector2(800, 520)
	brasa.gravity = Vector2(4, -5)
	brasa.initial_velocity_max = 9.0
	brasa.scale_amount_min = 1.5
	brasa.scale_amount_max = 4.0
	brasa.color = Color(1.0, 0.86, 0.45, 0.75)
	var some := Gradient.new()
	some.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	some.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	brasa.color_ramp = some
	add_child(brasa)
	_rolagem = ScrollContainer.new()
	_rolagem.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_rolagem)
	var centro := CenterContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(centro)
	_cartao = PanelContainer.new()
	centro.add_child(_cartao)
	get_viewport().size_changed.connect(_ajustar)
	if Rede.conectado():
		conectar()
	elif Rede.pode_sozinho() and "--sozinho" in OS.get_cmdline_user_args():   # atalho: abre direto no jogo sozinho
		sozinho()
	elif not Rede.pode_sozinho() or OS.has_environment("ELY_SERVIDOR") or Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--servidor-url=")):
		conectar()
	else:
		inicio()

func _ajustar() -> void:   # a tela inteira (o pai não é um Control: as âncoras sozinhas não dão tamanho)
	var t := get_viewport_rect().size
	position = Vector2.ZERO
	size = t
	_rolagem.size = t
	var c := _rolagem.get_child(0) as Control
	c.custom_minimum_size = t

# ---------------------------------------------------------------- montar o cartão
func _novo(largo := false) -> VBoxContainer:
	for f in _cartao.get_children():
		f.queue_free()
	_caixa = VBoxContainer.new()
	_caixa.add_theme_constant_override("separation", 9)
	_caixa.custom_minimum_size.x = 900 if largo else 560
	_cartao.add_child(_caixa)
	_erro = null
	_ajustar()
	if aviso != "":
		var l := Label.new()
		l.text = aviso
		l.theme_type_variation = "Erro"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_caixa.add_child(l)
	return _caixa

func _rotulo(t: String, variacao := "", centro := true) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = variacao
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caixa.add_child(l)
	return l

func _botao(t: String, f: Callable, principal := false, pai: Control = null) -> Button:
	var b := Button.new()
	b.text = t
	b.theme_type_variation = "Principal" if principal else ""
	b.custom_minimum_size.y = 50
	b.pressed.connect(f)
	(pai if pai else _caixa).add_child(b)
	return b

func _campo(rotulo: String, segredo := false, max := 120) -> LineEdit:
	_rotulo(rotulo, "Apagado", false)
	var e := LineEdit.new()
	e.secret = segredo
	e.max_length = max
	e.custom_minimum_size.y = 46
	_caixa.add_child(e)
	return e

func _area_erro() -> void:
	_erro = _rotulo("", "Erro")

func erro(t: String) -> void:
	if _erro:
		_erro.text = t

func _ocupado(on: bool) -> void:
	for b in _cartao.find_children("*", "BaseButton", true, false):
		b.disabled = on

# ---------------------------------------------------------------- 1) conectar
func inicio() -> void:
	_novo()
	_rotulo("Elyndra", "Logo")
	_limpar_aviso()
	_botao("Jogar sozinho neste aparelho", sozinho, true).name = "sozinho"
	_rotulo("O mundo inteiro no seu aparelho, sem internet e sem conta. Fica salvo aqui.", "Apagado")
	_botao("Jogar online", conectar).name = "online"
	_rotulo("Com os outros jogadores, no servidor.", "Apagado")

func sozinho() -> void:
	_novo()
	_rotulo("Elyndra", "Logo")
	_rotulo("Preparando o mundo…", "Apagado")
	await get_tree().process_frame
	await get_tree().process_frame
	if not await Rede.conectar_local():
		aviso = "Não deu para abrir o mundo neste aparelho. " + Rede.falha_local
		inicio()
		return
	conectar()

func conectar() -> void:
	_novo()
	_rotulo("Elyndra", "Logo")
	_rotulo("Conectando ao servidor…", "Apagado")
	var ok := Rede.conectado()
	for tentativa in 3:   # o servidor pode estar reiniciando: tenta 3 vezes antes de desistir
		if ok:
			break
		ok = await Rede.conectar(url_servidor())
		if not ok and tentativa < 2:
			await get_tree().create_timer(1.5).timeout
	if not ok:
		sem_conexao("Sem conexão com o servidor.")
		return
	var s = _ler_sessao()
	if s != "":
		var r := await Rede.pedir("sessao", {"token": s})
		if not r.has("erro"):
			conta = r.conta
			personagens()
			return
		_guardar_sessao("")
	if Rede.local:   # sozinho não tem conta: o aparelho é a conta
		var c := await Rede.pedir("conta:convidado")
		if c.has("erro"):
			aviso = str(c.erro)
			Rede.desconectar()
			inicio()
			return
		conta = c.conta
		_guardar_sessao(str(c.token))
		personagens()
		return
	login("entrar")

func _limpar_aviso() -> void:
	aviso = ""

func sem_conexao(msg: String) -> void:
	_novo()
	_rotulo("Elyndra", "Logo")
	_rotulo("%s\nO Elyndra é jogado online, junto com todos: verifique a internet e tente de novo." % msg)
	_botao("Tentar de novo", conectar, true)
	if Rede.pode_sozinho():
		_botao("Jogar sozinho neste aparelho", sozinho)
	_rotulo("Endereço do servidor (agora: %s)" % url_servidor(), "Apagado")   # teste: o servidor no seu PC (IP da rede) ou o da internet
	var ed := _campo("ex.: 192.168.0.10 ou meujogo.up.railway.app")
	ed.name = "endereco"
	_botao("Usar este endereço", func():
		guardar_servidor(normalizar(ed.text))
		conectar())

func _arq() -> String:
	return SESSAO_LOCAL if Rede.local else SESSAO

func _ler_sessao() -> String:
	var j = JSON.parse_string(FileAccess.get_file_as_string(_arq())) if FileAccess.file_exists(_arq()) else null
	return str(j.get("token", "")) if j is Dictionary else ""

func _guardar_sessao(token: String) -> void:
	var f := FileAccess.open(_arq(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"token": token}))

# ---------------------------------------------------------------- 2) conta
func login(aba: String) -> void:
	var criar := aba == "criar"
	var P: Dictionary = Dados.obter("servidor").get("conta", {})
	_novo()
	_rotulo("Elyndra", "Logo")
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	_caixa.add_child(abas)
	var b1 := _botao("Entrar", func(): login("entrar"), false, abas)
	var b2 := _botao("Criar conta", func(): login("criar"), false, abas)
	for b in [b1, b2]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
	b1.button_pressed = not criar
	b2.button_pressed = criar
	_limpar_aviso()
	var email := _campo("E-mail", false, int(P.get("emailMax", 120)))
	email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	var senha := _campo("Senha", true, int(P.get("senhaMax", 128)))
	var senha2: LineEdit = _campo("Repita a senha", true, int(P.get("senhaMax", 128))) if criar else null
	var lembrar := CheckBox.new()
	lembrar.text = "Lembrar de mim neste aparelho"
	lembrar.button_pressed = true
	_caixa.add_child(lembrar)
	_area_erro()
	var ok := func():
		if not "@" in email.text:
			erro("Digite o seu e-mail.")
			return
		if senha.text.length() < int(P.get("senhaMin", 8)):
			erro("A senha precisa ter pelo menos %d caracteres." % int(P.get("senhaMin", 8)))
			return
		if criar and senha.text != senha2.text:
			erro("As senhas não são iguais.")
			return
		_ocupado(true)
		erro("")
		var r := await Rede.pedir("conta:criar" if criar else "conta:entrar", {"email": email.text, "senha": senha.text})
		_ocupado(false)
		if r.has("erro"):
			erro(str(r.erro))
			return
		conta = r.conta
		_guardar_sessao(str(r.token) if lembrar.button_pressed else "")
		personagens()
	_botao("Criar conta e entrar" if criar else "Entrar", ok, true)
	(senha2 if criar else senha).text_submitted.connect(func(_t): ok.call())
	_rotulo("ou", "Apagado")
	_botao("Jogar como convidado", func():
		_ocupado(true)
		var r := await Rede.pedir("conta:convidado")
		_ocupado(false)
		if r.has("erro"):
			erro(str(r.erro))
			return
		conta = r.conta
		_guardar_sessao(str(r.token))
		personagens())
	_rotulo("Convidado: o personagem fica guardado só neste aparelho (a sessão). Crie uma conta para jogar de qualquer lugar.", "Apagado")
	email.grab_focus()

func _rodape() -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_caixa.add_child(h)
	var l := Label.new()
	l.theme_type_variation = "Apagado"
	l.text = "Jogando sozinho · " if Rede.local else ("Conta de convidado" if conta.get("convidado") else str(conta.get("email", ""))) + " · "
	h.add_child(l)
	var b := LinkButton.new()
	b.text = "Voltar ao início" if Rede.local else "Sair da conta"
	b.add_theme_color_override("font_color", Tema.CIANO)
	b.pressed.connect(sair_da_conta)
	h.add_child(b)

func sair_da_conta() -> void:
	if Rede.local:
		Rede.desconectar()
		conta = {}
		lado = null
		inicio()
		return
	await Rede.pedir("conta:sair")
	_guardar_sessao("")
	conta = {}
	lado = null
	login("entrar")

# ---------------------------------------------------------------- 3) lado e personagens
static func faccoes() -> Dictionary:
	var F: Dictionary = Dados.obter("game").get("faccoes", {})
	return F if F.get("ativo", false) else {}

func lados() -> void:
	var r := await Rede.pedir("pers:lista")
	if r.has("erro"):
		sem_conexao(str(r.erro))
		return
	var F := faccoes()
	_novo(true)
	_rotulo("Escolha o seu lado", "Titulo")
	_rotulo("Elyndra está dividida. Escolha a sua facção e depois o personagem que vai jogar.", "Apagado")
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	_caixa.add_child(linha)
	for id in F.get("lista", {}):
		var d: Dictionary = F.lista[id]
		var fechada: bool = d.get("fechada", false) and OS.get_environment("ELY_LADOS_TESTE") != "1"
		var n: int = r.personagens.filter(func(p): return p.faccao == id).size()
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 300
		b.disabled = fechada
		var cor := Color.html(str(d.get("cor", "#888888")))
		b.add_theme_stylebox_override("normal", Tema.caixa(Color(Color.html(str(d.get("corEscura", "#333333"))), 0.55), cor, 3))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color(Color.html(str(d.get("corEscura", "#333333"))), 0.85), cor.lightened(0.3), 3))
		b.name = "lado_" + id
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var tex = Outros._simbolo(id)
		if tex:
			var img := TextureRect.new()
			img.texture = tex
			img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			img.custom_minimum_size = Vector2(0, 72)
			img.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(img)
		for par in [[str(d.get("titulo", d.get("nome", id))), "Titulo"], ["Lado %s" % d.get("time", ""), "Apagado"], ["“%s”" % d.get("lema", ""), ""],
				["Em breve (fechado durante os testes)" if fechada else ("%d personagem(ns) seu(s) deste lado" % n if n else "Nenhum personagem seu deste lado ainda"), "Apagado"]]:
			var l := Label.new()
			l.text = par[0]
			l.theme_type_variation = par[1]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		b.pressed.connect(func():
			lado = id
			personagens())
		linha.add_child(b)
	_rodape()

static func nome_classe(id: String) -> String:
	for c in Dados.obter("classes").get("classes", []):
		if c.id == id:
			return str(c.get("name", id))
	return id

func personagens() -> void:
	var F := faccoes()
	if not F.is_empty() and lado == null:
		lados()
		return
	var r := await Rede.pedir("pers:lista")
	if r.has("erro"):
		sem_conexao(str(r.erro))
		return
	var todos: Array = r.personagens
	var lista: Array = todos.filter(func(p): return F.is_empty() or p.faccao == lado or p.faccao == null)
	if lista.is_empty():
		criar_personagem(true, todos.size())
		return
	var dl: Dictionary = F.get("lista", {}).get(lado, {}) if lado != null else {}
	_novo()
	_limpar_aviso()
	_rotulo(str(dl.get("titulo", dl.get("nome", ""))) if not dl.is_empty() else "Seus personagens", "Titulo")
	for p in lista:
		var h := HBoxContainer.new()
		_caixa.add_child(h)
		var b := _botao("%s\n%s • Nv %d" % [p.nome, nome_classe(str(p.classe)), int(p.nivel)], func(): entrar(int(p.id)), false, h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 76
		b.name = "go_%d" % int(p.id)
		_botao("Apagar", func(): _apagar(p), false, h)
	var mx := int(Dados.obter("servidor").get("personagem", {}).get("porConta", 3))
	if todos.size() < mx:
		_botao("Novo personagem — %d de %d na conta" % [todos.size(), mx], func(): criar_personagem(false, todos.size()))
	_area_erro()
	if not F.is_empty():
		_botao("Trocar de lado", func():
			lado = null
			lados())
	if conta.get("convidado") and not Rede.local:
		_botao("Criar conta (guardar estes personagens com e-mail e senha)", converter)
	_rodape()

func _apagar(p: Dictionary) -> void:   # confirmar digitando o nome (como o prompt do HTML)
	_novo()
	_rotulo("Apagar %s" % p.nome, "Titulo")
	_rotulo("Para apagar, digite o nome do personagem. Não dá para desfazer.")
	var e := _campo("Nome")
	_area_erro()
	_botao("Apagar para sempre", func():
		if e.text != str(p.nome):
			erro("O nome não confere.")
			return
		var x := await Rede.pedir("pers:apagar", {"id": int(p.id)})
		if x.has("erro"):
			erro(str(x.erro))
			return
		personagens(), true)
	_botao("Voltar", personagens)

func converter() -> void:
	var P: Dictionary = Dados.obter("servidor").get("conta", {})
	_novo()
	_rotulo("Criar conta", "Titulo")
	_rotulo("Seus personagens de convidado passam para esta conta: depois é só entrar com o e-mail e a senha em qualquer aparelho.", "Apagado")
	var email := _campo("E-mail")
	var senha := _campo("Senha", true)
	var senha2 := _campo("Repita a senha", true)
	_area_erro()
	_botao("Criar conta", func():
		if not "@" in email.text:
			erro("Digite o seu e-mail.")
			return
		if senha.text.length() < int(P.get("senhaMin", 8)):
			erro("A senha precisa ter pelo menos %d caracteres." % int(P.get("senhaMin", 8)))
			return
		if senha.text != senha2.text:
			erro("As senhas não são iguais.")
			return
		var r := await Rede.pedir("conta:converter", {"email": email.text, "senha": senha.text})
		if r.has("erro"):
			erro(str(r.erro))
			return
		conta = r.conta
		personagens(), true)
	_botao("Voltar", personagens)

# ---------------------------------------------------------------- 4) novo personagem (nome + classe inicial)
static func classes_para_criar() -> Array:
	var C: Dictionary = Dados.obter("classes")
	var ini: Dictionary = C.get("iniciante", {})
	var so: bool = ini.get("ligado", true) != false and ini.get("criarSoIniciais", false)
	return C.get("classes", []).filter(func(c): return c.get("habilitada", true) != false and (not so or c.get("inicial", false)))

func criar_personagem(primeiro: bool, na_conta: int) -> void:
	var F := faccoes()
	var dl: Dictionary = F.get("lista", {}).get(lado, {}) if lado != null else {}
	var classes := classes_para_criar()
	var escolha := {"id": str(classes[0].id) if classes.size() else "mage"}
	_novo(true)
	_rotulo("Novo personagem" + (" — %s" % dl.get("titulo", dl.get("nome", "")) if not dl.is_empty() else ""), "Titulo")
	var PP: Dictionary = Dados.obter("servidor").get("personagem", {})
	var nome := _campo("Nome", false, int(PP.get("nomeMax", 16)))
	nome.placeholder_text = "Como vão te chamar em Elyndra?"
	var grade := GridContainer.new()
	grade.columns = 5
	grade.add_theme_constant_override("h_separation", 10)
	_caixa.add_child(grade)
	var botoes := []
	for c in classes:
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(160, 210)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "classe_" + str(c.id)
		b.add_theme_stylebox_override("pressed", Tema.caixa(Color8(0x2c, 0x22, 0x19), Tema.CIANO, 3))
		b.add_theme_stylebox_override("hover_pressed", Tema.caixa(Color8(0x2c, 0x22, 0x19), Tema.CIANO, 3))
		var heroi := Boneco.new()   # o herói da classe parado, olhando para baixo (como heroIdle do HTML)
		heroi.montar(Boneco.do_heroi(str(c.id)), 1.0, 2.0)
		heroi.scale = Vector2(2.5, 2.5)
		heroi.position = Vector2(80, 158)
		b.add_child(heroi)
		var l := Label.new()
		l.text = str(c.get("name", c.id))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 165)
		l.size = Vector2(160, 40)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		b.button_pressed = str(c.id) == escolha.id
		b.pressed.connect(func():
			escolha.id = str(c.id)
			for o in botoes:
				o.button_pressed = o == b)
		botoes.append(b)
		grade.add_child(b)
	_area_erro()
	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", 9)
	_caixa.add_child(acoes)
	var voltar := _botao("Trocar de lado" if (not F.is_empty() and primeiro and na_conta == 0) else ("Sair da conta" if primeiro and F.is_empty() else "Voltar"), func():
		if not F.is_empty() and primeiro:
			lado = null
			lados()
		elif primeiro:
			sair_da_conta()
		else:
			personagens(), false, acoes)
	voltar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ir := _botao("Começar aventura", func():
		var n := " ".join(nome.text.strip_edges().split(" ", false))
		if n.length() < int(PP.get("nomeMin", 3)):
			erro("O nome precisa de pelo menos %d letras." % int(PP.get("nomeMin", 3)))
			return
		_ocupado(true)
		var r := await Rede.pedir("pers:criar", {"nome": n, "classe": escolha.id, "faccao": lado})
		_ocupado(false)
		if r.has("erro"):
			erro(str(r.erro))
			return
		entrar(int(r.personagem.id)), true, acoes)
	ir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ir.name = "comecar"
	nome.grab_focus()

# ---------------------------------------------------------------- 5) entrar
func entrar(id: int) -> void:
	_ocupado(true)
	var r := await Rede.pedir("pers:entrar", {"id": id})
	_ocupado(false)
	if r.has("erro"):
		erro(str(r.erro))
		return
	var hs: Dictionary = r.get("dadosHashes", {}) if r.get("dadosHashes") is Dictionary else {}
	for f in hs:   # regras editadas pelo administrador: pega a versão do servidor
		if DadosJogo.hash_de(Dados.obter(f)) != str(hs[f]):
			var ff: String = f
			var tx = await DadosJogo.juntar(func(i): return await Rede.pedir("dados:pegar", {"arquivo": ff, "parte": i}))
			var j = JSON.parse_string(tx) if tx is String else null
			if j is Dictionary:
				Dados.tabelas[f] = j
	var e: Dictionary = r.estado
	e.admin = r.get("admin", false)
	e.cid = str(e.get("skin", "")) if Boneco.existe(str(e.get("skin", ""))) else Boneco.do_heroi(str(e.get("classe", "")), str(e.get("spec", "")) if e.get("spec") else "")
	e.faccao = r.personagem.get("faccao")
	entrou.emit(e, r.personagem)
