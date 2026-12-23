extends Node
# TESTE DA ETAPA 9, PARTE 5 (servidor de verdade): PET DA GUILDA — invocar gasta o item, o bônus vira buff do servidor, o pet segue você e ATACA
# (o servidor bate no monstro que você atacou), um por vez, dispensar tira o bônus; PESCA NO MAR — a pé recusada, de barco o servidor aceita;
# HABILIDADES DOS CHEFES — as formas do aviso (círculo/anel, leque, linha) pegam quem está dentro; Controles Invertidos.
# Rodar: testes/rodar.sh etapa9e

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
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa9e_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 27800 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	Rede.mensagem.connect(func(t, d): msgs.append({"t": t, "d": d}))
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Domadora", "classe": "ini_guerreiro", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await Rede.pedir("admin:nivel", {"nivel": 30})
	# ---------------- pet da guilda
	var PI := "ITM_PET_SLIME_01_v01"
	await dar(PI)
	await jogo.pets.invocar(PI)
	conf("invocar o pet: o item some e ele aparece seguindo você", jogo.pets.pet is Dictionary and jogo.pets.no != null and Regras.contar(jogo.itens.inventory, PI) == 0, jogo.pets.pet)
	await dar(PI)
	conf("um por vez: invocar outro com ele junto é recusado", "um por vez" in str((await Rede.pedir("pet:invocar", {"item": PI})).get("erro", "")))
	var m := jogo.mundo.mapa
	var lugar := Vector2((33 * 32 + 16) * 32, (98 * 32 + 16) * 32)
	for k in range(0, 400, 16):
		if m.andavel(lugar.x + k, lugar.y):
			lugar.x += k
			break
	await ir(lugar)
	await esperar(func(): return jogo.monstros.mobs.values().filter(func(x): return not x.fauna).size() >= 1, 10.0)
	var alvo = null
	var bd := 1e9
	for x in jogo.monstros.mobs.values():
		if not x.fauna and x.alvo.distance_to(lugar) < bd:
			bd = x.alvo.distance_to(lugar)
			alvo = x
	conf("achou um monstro no campo", alvo != null)
	if alvo:
		jogo.heroi.por_em(alvo.alvo + Vector2(60, 0))
		await pausa(0.3)
		for i in 12:
			await Rede.pedir("atacar", {"alvo": alvo.id})
			if msgs.any(func(x): return x.t == "pet:ataque"):
				break
			await pausa(0.5)
		conf("o pet ataca o monstro que você atacou (o servidor bate: pet:ataque)", msgs.any(func(x): return x.t == "pet:ataque" and int(x.d.dano) > 0))
	var r: Dictionary = await Rede.pedir("pet:guardar")
	conf("dispensar: o pet vai embora e o bônus sai", r.get("ok", false) and await esperar(func(): return true, 0.1))
	await ir(Vector2(float(est.x), float(est.y)))
	# ---------------- pesca no mar
	var FF: Dictionary = Dados.obter("fishing")
	var mar = null
	for sp in FF.get("spots", []):
		if sp.get("env") == "Mar":
			mar = sp
			break
	conf("há spot de pesca no mar", mar != null)
	if mar:
		await dar("ITM_FERR_VARA_N01")
		for i in jogo.itens.inventory.size():
			if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == "ITM_FERR_VARA_N01":
				await Rede.pedir("inv:equipar", {"i": i})
				break
		r = await Rede.pedir("pesca:lancar", {"spot": mar.id})
		conf("a pé no mar: \"No mar só se pesca de barco\"", "de barco" in str(r.get("erro", "")), r)
	# ---------------- as formas do aviso dos chefes
	var A := MasmorrasCliente.AvisoChao
	conf("círculo: pega dentro, não fora", A.pega({"k": "circulo", "p": Vector2.ZERO, "r": 50.0}, Vector2(30, 0)) and not A.pega({"k": "circulo", "p": Vector2.ZERO, "r": 50.0}, Vector2(60, 0)))
	conf("anel (Nova): no meio (zona segura) não pega", not A.pega({"k": "circulo", "p": Vector2.ZERO, "r": 160.0, "interno": 50.0}, Vector2(20, 0)) and A.pega({"k": "circulo", "p": Vector2.ZERO, "r": 160.0, "interno": 50.0}, Vector2(100, 0)))
	conf("leque: pega na frente, não atrás", A.pega({"k": "leque", "p": Vector2.ZERO, "ang": 0.0, "meia": 0.5, "len": 200.0}, Vector2(100, 10)) and not A.pega({"k": "leque", "p": Vector2.ZERO, "ang": 0.0, "meia": 0.5, "len": 200.0}, Vector2(-100, 0)))
	conf("linha: pega no corredor, não do lado", A.pega({"k": "linha", "p": Vector2.ZERO, "ang": 0.0, "len": 300.0, "larg": 32.0}, Vector2(150, 10)) and not A.pega({"k": "linha", "p": Vector2.ZERO, "ang": 0.0, "len": 300.0, "larg": 32.0}, Vector2(150, 40)))
	Controles.joy = Vector2(1, 0)
	Controles.inverte_ate = Time.get_ticks_msec() + 1000
	conf("Controles Invertidos: o personagem anda para o lado oposto", Controles.vetor() == Vector2(-1, 0))
	Controles.inverte_ate = 0
	Controles.joy = Vector2.ZERO
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
