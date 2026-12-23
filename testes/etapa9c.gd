extends Node
# TESTE DA ETAPA 9, PARTE 3 (servidor de verdade, dois aparelhos): VEÍCULOS DE TERRA — ler o pergaminho libera na janela de Veículos; Invocar
# (sai do portal na sua frente, na terra); F perto = entrar (o personagem vai sentado em cima, a barra vira a do veículo, ninguém ataca);
# dirigir (o outro jogador vê o veículo; o desgaste sai no servidor); passageiro do grupo (vai junto, some para os outros); carga (pacote);
# F = descer (fica parado); Retirar de longe (a carga fica guardada nele); um veículo por vez (o barco não sai com a carroça fora).
# Rodar: testes/rodar.sh etapa9c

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
	var pasta := OS.get_user_data_dir().path_join("teste_etapa9c_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 27200 + randi() % 300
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
	var xb := await entrar_cli("Bento", "bento@teste.com", "aerith", porta)
	var B: Node = xb[0]
	var bid: int = xb[2]
	var jb := "p%d" % bid
	var ITEM := "ITM_VEICULO_CARROCA_LEVE_v01"
	await dar(ITEM)
	await V.aprender(ITEM)
	conf("pergaminho de carroça: nível baixo ainda lê (libera na janela)", "carroca_leve" in V.liberados and Regras.contar(jogo.itens.inventory, ITEM) == 0, V.liberados)
	conf("invocar abaixo do nível do veículo: recusado", "exige nível" in str((await Rede.pedir("veiculo:invocar", {"id": "carroca_leve", "x": jogo.heroi.pos().x, "y": jogo.heroi.pos().y + 40})).get("erro", "")))
	await Rede.pedir("admin:nivel", {"nivel": 10})
	await pausa(0.3)
	# um chão livre (sem colisão) com espaço em volta, perto de onde nasceu
	var p0 := jogo.heroi.pos()
	var chao = null
	for r in range(10, 60, 2):
		for k in 12:
			var q := (p0 + Vector2.from_angle(TAU * k / 12.0) * r * 32).snapped(Vector2(32, 32)) + Vector2(16, 16)
			var livre := true
			for dx in range(-3, 4):
				if not jogo.naval.terra(q.x + dx * 32, q.y) or not jogo.naval.terra(q.x + dx * 32, q.y + 48):
					livre = false
			if not livre:
				continue
			await ir(q)
			if jogo.npcs_perto().is_empty():
				chao = q
				break
		if chao != null:
			break
	jogo.heroi.boneco.dir = "down"
	jogo.abrir_janela("veiculos")
	conf("janela de Veículos: a Carroça leve liberada (Invocar)", await esperar(func(): return botao("invocar_carroca_leve") != null, 3.0))
	botao("invocar_carroca_leve").pressed.emit()
	conf("Invocar: a carroça sai do portal na sua frente (na terra)", await esperar(func(): return V.est != null and V.parado != null, 4.0) and Vector2(float(V.est.x), float(V.est.y)).distance_to(jogo.heroi.pos()) < 80, V.est)
	jogo.janela.fechar()
	jogo.janela = null
	conf("perto: a dica é Entrar: Carroça leve (F)", jogo._texto_dica(jogo._alvo_agora()) == "Entrar: Carroça leve (F)", jogo._texto_dica(jogo._alvo_agora()))
	jogo.interagir()
	conf("F entra: dirigindo a carroça (o personagem vai sentado em cima)", await esperar(func(): return V.vehicle == "carroca_leve" and V.montaria != null and jogo.heroi.montado, 3.0))
	await pausa(0.2)
	conf("…cortado na cintura e acima do veículo", jogo.heroi.boneco.sprite.material is ShaderMaterial and jogo.heroi.boneco.position.y < 0, jogo.heroi.boneco.position)
	conf("…a barra do veículo (Aceleração, Sair, Retirar, No comando)", jogo.combate.barra.veic == ["acelerar", "sair", "guardar", "comando"], jogo.combate.barra.veic)
	conf("…dirigindo ninguém ataca", "veículo" in str((await Rede.pedir("atacar", {})).get("erro", "")))
	await B.pedir("admin:ir", {"x": chao.x + 64, "y": chao.y})
	var p1 := jogo.heroi.pos()
	Controles.joy = Vector2(1, 0)
	await pausa(1.0)
	Controles.joy = Vector2.ZERO
	conf("dirigir: a carroça anda (velocidade do veículo, sem corrida)", jogo.heroi.pos().distance_to(p1) > 40, [p1, jogo.heroi.pos()])
	conf("o outro jogador vê a carroça (vis → veículo)", await esperar(func(): return avisos(B, "vis").any(func(x): return x.d.j.any(func(e): return e.size() > 7 and str(e[7]) == "carroca_leve")), 4.0))
	var st: Dictionary = await Rede.pedir("veiculo:estado")
	conf("…o desgaste sai no servidor (andou → menos de 100%)", float(st.wear) < 1.0, st.wear)
	# ---------------- passageiro
	conf("fora do grupo: não entra de passageiro", "grupo" in str((await B.pedir("veiculo:embarcar", {"dono": jogo.jid})).get("erro", "")))
	await Rede.pedir("grupo:convidar", {"persId": bid})
	await esperar(func(): return avisos(B, "social:convite").any(func(x): return x.d.tipo == "grupo"), 3.0)
	await B.pedir("social:responder", {"id": avisos(B, "social:convite").back().d.id, "aceitar": true})
	await B.pedir("admin:ir", {"x": jogo.heroi.pos().x + 40, "y": jogo.heroi.pos().y})
	await pausa(0.3)
	var r: Dictionary = await B.pedir("veiculo:embarcar", {"dono": jogo.jid})
	conf("o Bento (do grupo) entra de passageiro (2 lugares)", r.get("ok", false) and int(r.lugares) == 2, r)
	conf("…para quem dirige o passageiro some (vai dentro)", await esperar(func(): return jogo.outros.jogadores.has(jb) and not jogo.outros.jogadores[jb].no.visible, 3.0))
	conf("…o passageiro não acelera", "dirige" in str((await B.pedir("veiculo:acelerar")).get("erro", "")))
	# ---------------- carga
	await dar("ITM_PACOTE_v01")
	var ip := -1
	for i in jogo.itens.inventory.size():
		if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == "ITM_PACOTE_v01":
			ip = i
	jogo._por_janela(VeiculosCliente.JanelaCarga.new(jogo, "vehicleCargo"))
	conf("janela da carga: o pacote da mochila pode ser guardado", await esperar(func(): return botao("guardar_%d" % ip) != null, 3.0))
	botao("guardar_%d" % ip).pressed.emit()
	conf("…guardou na carga (1/3)", await esperar(func(): return (jogo.itens.get("vehicleCargo", []) as Array).size() == 1, 3.0))
	conf("espada na carga: recusado (só pacotes e peixes)", (await Rede.pedir("carga:mover", {"de": "inventory", "idx": 0, "para": "vehicleCargo"})).has("erro"))
	jogo.janela.fechar()
	jogo.janela = null
	# ---------------- descer e retirar
	jogo.interagir()
	conf("F desce: a carroça fica parada onde estava", await esperar(func(): return V.vehicle == "" and V.est != null and V.parado != null and not jogo.heroi.montado, 3.0))
	conf("…o passageiro desce junto", await esperar(func(): return avisos(B, "veiculo:fora").size() > 0, 3.0))
	conf("…a barra volta a ser a do personagem", jogo.combate.barra.veic.is_empty())
	await Rede.pedir("admin:barco", {"item": "ITM_PERGAMINHO_BARCO_v01"})
	conf("…(barco:usar recusado)", "veículo fora" in str((await Rede.pedir("barco:usar", {"item": "ITM_PERGAMINHO_BARCO_v01"})).get("erro", "")))
	await ir(jogo.heroi.pos() + Vector2(0, 20 * 32) if jogo.naval.terra(jogo.heroi.pos().x, jogo.heroi.pos().y + 640) else jogo.heroi.pos())
	conf("longe: entrar recusado", "perto" in str((await Rede.pedir("veiculo:entrar")).get("erro", "perto")))
	jogo.abrir_janela("veiculos")
	await esperar(func(): return botao("retirar_carroca_leve") != null, 3.0)
	# HTML 8.439: de longe, Retirar só libera veiculosJanela.retirarLongeMin (10) minutos depois que o último saiu; o veículo não some sozinho
	var rl: Dictionary = await Rede.pedir("veiculo:guardar")
	conf("Retirar de longe logo depois de descer: ainda não (libera em 10 min) e a carroça fica parada", "libera em" in str(rl.get("erro", "")) and V.est != null, rl)
	conf("…a carga continua guardada nela", (jogo.itens.get("vehicleCargo", []) as Array).size() == 1)
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
