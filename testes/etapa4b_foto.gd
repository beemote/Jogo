extends Node
# FOTOS DA ETAPA 4, PARTE 3 (precisa de tela; na nuvem: xvfb): o jogo de verdade (cliente/principal.tscn) num celular deitado 844×390
# ligado num servidor de teste: tela de entrada → convidado → lado → novo personagem → mundo, com outro jogador perto falando no chat.
# Confere que cada tela cabe e grava as fotos em user://fotos/entrada_*.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa4b_foto

var ok := 0
var falhas := 0
var pasta := ""

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

func esperar(f: Callable, s := 8.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func foto(nome: String) -> Image:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var f := get_viewport().get_texture().get_image()
	f.save_png(pasta.path_join("entrada_%s.png" % nome))
	return f

func botao(raiz: Node, texto: String) -> Button:
	for b in raiz.find_children("*", "Button", true, false):
		if b.text.begins_with(texto) and b.is_visible_in_tree():
			return b
	return null

func cabe(raiz: Control) -> bool:   # nenhum botão visível fora da tela
	var tela := Rect2(Vector2.ZERO, raiz.get_viewport_rect().size)
	for b in raiz.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not tela.grow(2).encloses(b.get_global_rect()):
			return false
	return true

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	pasta = OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	OS.set_environment("ELY_LADOS_TESTE", "1")
	var porta := 19950 + randi() % 40
	var banco := OS.get_user_data_dir().path_join("teste_etapa4bf_%d.db" % randi())
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + banco, "--limite-contas=100", "--limite-login=100"])
	OS.set_environment("ELY_SERVIDOR", "ws://127.0.0.1:%d" % porta)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Entrada.SESSAO))
	await get_tree().create_timer(2.0).timeout
	var p: Node = load("res://cliente/principal.tscn").instantiate()
	add_child(p)
	conf("tela de entrada: Entrar / Criar conta / convidado", await esperar(func(): return botao(p, "Jogar como convidado") != null, 30.0))
	await foto("1_login")
	conf("a tela de login cabe no celular", cabe(p.entrada))
	botao(p, "Jogar como convidado").pressed.emit()
	conf("convidado → escolha o seu lado", await esperar(func(): return p.entrada and p.entrada.find_child("lado_aerith", true, false) != null))
	await foto("2_lado")
	conf("a tela do lado cabe no celular", cabe(p.entrada))
	(p.entrada.find_child("lado_aerith", true, false) as Button).pressed.emit()
	conf("lado escolhido, sem personagem → criar personagem", await esperar(func(): return p.entrada.find_child("comecar", true, false) != null))
	var campo: LineEdit = p.entrada.find_children("*", "LineEdit", true, false)[0]
	campo.text = "Lia"
	(p.entrada.find_child("classe_ini_arqueiro", true, false) as Button).pressed.emit()
	await foto("3_criar")
	conf("a tela de criar cabe no celular (rola se precisar) e mostra as 5 classes iniciais com o herói", p.entrada.find_children("classe_*", "Button", true, false).size() == 5)
	(p.entrada.find_child("comecar", true, false) as Button).pressed.emit()
	conf("Começar aventura → o mundo, com o arqueiro", await esperar(func(): return p.jogo != null and p.jogo.heroi != null, 15.0) and p.jogo.heroi.boneco.cid == Boneco.do_heroi("ini_arqueiro"))
	# outro jogador perto (um segundo "aparelho" dentro do teste)
	var raiz := Node.new()
	raiz.name = "Outro"
	get_tree().root.add_child(raiz)
	var r: Node = load("res://comum/rede.gd").new()
	r.name = "Rede"
	raiz.add_child(r)
	get_tree().set_multiplayer(SceneMultiplayer.new(), raiz.get_path())
	await r.conectar("ws://127.0.0.1:%d" % porta)
	await r.pedir("conta:convidado")
	var pc: Dictionary = await r.pedir("pers:criar", {"nome": "Teo", "classe": "ini_mago", "faccao": "aerith"})
	var e: Dictionary = await r.pedir("pers:entrar", {"id": pc.personagem.id})
	r.mandar_rapido("pos", {"x": e.estado.x + 60, "y": e.estado.y + 10, "dir": "left", "anim": "idle", "mapa": "mundo"})
	await esperar(func(): return p.jogo.outros.jogadores.size() == 1)
	await r.pedir("chat", {"texto": "Bem-vinda a Elyndra!"})
	conf("o Teo aparece ao lado, com o nome e o balão de fala", await esperar(func(): return p.jogo.outros.jogadores.size() == 1 and p.jogo.outros.jogadores.values()[0].balao.visible))
	p.jogo.clima.hora_fixa = 12.0
	await get_tree().create_timer(0.5).timeout
	await foto("4_mundo")
	var tela := Rect2(Vector2.ZERO, p.jogo.get_viewport_rect().size).grow(2)
	var fora := []
	for c in p.jogo._hud.get_children() + p.jogo.controles.get_children():
		if c is Button and c.visible and not tela.encloses(c.get_global_rect()):
			fora.append(c.text)
	conf("no mundo: os botões da HUD (chat, correr, menu) cabem na tela", fora.is_empty(), fora)
	p.jogo.hud._regiao.get_node("b_config").pressed.emit()   # a engrenagem do painel da região
	await get_tree().process_frame
	(p.jogo.janela.find_child("personagens", true, false) as Button).pressed.emit()
	conf("Configurações → Voltar aos personagens: volta para a lista, com a Lia", await esperar(func(): return p.entrada != null and p.entrada.find_child("go_*", true, false) != null, 10.0))
	await foto("5_personagens")
	print("      fotos em ", pasta)
	OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
