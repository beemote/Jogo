extends Node
# TESTE DAS MONTARIAS VOADORAS (só no Elyndra 3D; servidor de verdade): estão à venda no Estábulo; ler, invocar, montar, voar por cima de parede e
# de água, não poder descer nem retirar fora da terra firme, pousar e descer. Rodar: testes/rodar.sh voar

var ok := 0
var falhas := 0
var processos := []
var jogo: Jogo
var msgs := []

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(800))

func cliente(nome: String) -> Node:
	var raiz := Node.new()
	raiz.name = nome
	get_tree().root.add_child(raiz)
	var r: Node = load("res://comum/rede.gd").new()
	r.name = "Rede"
	r.set_meta("avisos", [])
	r.mensagem.connect(func(t, d): r.get_meta("avisos").append({"t": t, "d": d}))
	raiz.add_child(r)
	get_tree().set_multiplayer(SceneMultiplayer.new(), raiz.get_path())
	return r

func ligar(r: Node, porta: int) -> bool:
	for i in 60:
		if await r.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			return true
		await get_tree().create_timer(0.5).timeout
	return false

func esperar(f: Callable, s := 5.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func avisos(r: Node, t: String) -> Array:
	return r.get_meta("avisos").filter(func(x): return x.t == t)

func pausa(s: float) -> void:
	await get_tree().create_timer(s).timeout

func botao(nome: String) -> Button:
	return jogo.janela.find_child(nome, true, false) as Button if is_instance_valid(jogo.janela) else null

func dar(id: String, q := 1) -> void:
	var antes := Regras.contar(jogo.itens.get("inventory", []), id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q})
	await esperar(func(): return Regras.contar(jogo.itens.get("inventory", []), id) >= antes + q, 3.0)

func ir(p: Vector2) -> void:
	await Rede.pedir("admin:ir", {"x": p.x, "y": p.y})
	jogo.heroi.por_em(p)
	jogo.mundo.centro = p
	jogo.mundo.atualizar(true)
	await pausa(0.3)

# uma beira de água: chão firme com água para o bote a até 5 ladrilhos (procura em volta de onde nasceu)
func beira(c: Vector2, tp := "bote") -> Array:
	var N := jogo.naval
	for r in range(4, 260, 4):
		for k in 32:
			var a := TAU * k / 32.0
			var p := (c + Vector2(cos(a), sin(a)) * r * 32).snapped(Vector2(32, 32)) + Vector2(16, 16)
			jogo.mundo.centro = p
			if N.terra(p.x, p.y) and N.terra_perto(p, 0) != null:
				var w = N.agua_perto(p, tp, 5)
				if w != null:
					return [p, w]
	return []

func entrar_cli(nome: String, email: String, faccao: String, porta: int, classe := "ini_guerreiro") -> Array:
	var r := cliente(nome)
	await ligar(r, porta)
	await r.pedir("conta:criar", {"email": email, "senha": "senha12345"})
	var p: Dictionary = await r.pedir("pers:criar", {"nome": nome, "classe": classe, "faccao": faccao})
	var e: Dictionary = await r.pedir("pers:entrar", {"id": p.personagem.id})
	return [r, e, int(p.personagem.id)]

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com,bento@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_voar_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 29100 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	Rede.mensagem.connect(func(t, d): msgs.append({"t": t, "d": d}))
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Carroceira", "classe": "ini_guerreiro", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	var V := jogo.veiculos
	var ITEM := "ITM_MONTARIA_GRIFO_v01"
	await Rede.pedir("admin:nivel", {"nivel": 45})
	await Rede.pedir("admin:dar", {"ouro": 20000})
	var lj: Dictionary = Dados.obter("items").shops.estabulo
	conf("o Mestre do Estábulo vende as 10 montarias novas", Dados.obter("game").vehicles.filter(func(v): return v.get("obter") == "loja").all(func(v): return v.item in lj.items))
	await dar(ITEM)
	conf("a montaria chega na mochila", Regras.contar(jogo.itens.inventory, ITEM) == 1)
	await V.aprender(ITEM)
	conf("ler o item: o Grifo entra na janela de Veículos", "grifo" in V.liberados, V.liberados)
	# chão firme com parede a até 6 ladrilhos à direita
	var p0 := jogo.heroi.pos()
	var chao = null
	for r in range(6, 200, 2):
		for k in 24:
			var q := (p0 + Vector2.from_angle(TAU * k / 24.0) * r * 32).snapped(Vector2(32, 32)) + Vector2(16, 16)
			var N := jogo.naval
			if chao == null and N.terra(q.x, q.y) and N.terra(q.x, q.y + 32) and N.terra(q.x, q.y - 32) and N.terra(q.x - 32, q.y) and N.terra(q.x + 32, q.y) and not N.terra(q.x + 96, q.y) and not N.terra(q.x + 128, q.y) and not N.terra(q.x + 160, q.y):
				chao = q
	await ir(chao)
	var e1: Dictionary = await Rede.pedir("veiculo:invocar", {"id": "grifo", "x": chao.x, "y": chao.y})
	conf("invocar o Grifo na terra", e1.has("ok"), e1)
	V.est = e1.get("est")
	V._parado()
	conf("ele aparece parado no mapa com o modelo 3D dele", V.parado != null and V.parado.cid == "MON_GRIFO_v01" and V.parado.tem("walk"))
	await V.entrar()
	conf("montar: o herói vai em cima, sem bater em parede", await esperar(func(): return V.vehicle == "grifo" and V.montaria != null, 3.0) and jogo.heroi.collision_mask == 0 and jogo.heroi.voando)
	await pausa(0.3)
	Controles.joy = Vector2(1, 0)
	var alto := 0.0
	var fora := false
	for i in 600:
		await get_tree().physics_frame
		alto = maxf(alto, V.montaria.sobe)
		if jogo.heroi.pos().x > chao.x + 118 and not jogo.naval.terra(jogo.heroi.pos().x, jogo.heroi.pos().y):
			fora = true
			break
	Controles.joy = Vector2.ZERO
	conf("voando passa por cima do que barra a pé (parede, morro ou água)", fora, [chao, jogo.heroi.pos()])
	conf("ele sobe do chão andando (%.1f m)" % alto, alto > 0.8, alto)
	await pausa(0.6)
	var x: Dictionary = await Rede.pedir("veiculo:sair")
	conf("em cima de parede ou água o servidor não deixa descer", "terra firme" in str(x.get("erro", "")), x)
	x = await Rede.pedir("veiculo:guardar")
	conf("…nem retirar", "terra firme" in str(x.get("erro", "")), x)
	Controles.joy = Vector2(-1, 0)
	await esperar(func(): return jogo.heroi.pos().x <= chao.x, 6.0)
	Controles.joy = Vector2.ZERO
	await pausa(0.6)
	await V.sair()
	conf("de volta à terra: desce, e a parede volta a barrar", V.vehicle == "" and jogo.heroi.collision_mask == Mundo.CAMADA_MAPA and not jogo.heroi.voando, V.vehicle)
	for p in processos:
		OS.kill(p)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
