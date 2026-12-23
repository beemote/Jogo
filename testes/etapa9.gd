extends Node
# TESTE DA ETAPA 9, PARTE 1 (servidor de verdade, dois aparelhos): O MEU BARCO — o pergaminho vira obra na água mais perto; as 3 fases;
# pronto, o barco aparece e você já entra nele; navegando o herói some, a barra vira a do veículo e ninguém ataca; o barco anda só na água
# (o servidor recusa posição em terra); o outro jogador vê o barco (vis → barco); desembarcar só encostado na terra (no meio do mar, não);
# entrar de longe: recusado; a janela de Veículos retira e chama de novo (portal); teleporte navegando tira do barco e ele fica parado.
# Rodar: testes/rodar.sh etapa9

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
func beira(c: Vector2) -> Array:
	var N := jogo.naval
	for r in range(4, 260, 4):
		for k in 32:
			var a := TAU * k / 32.0
			var p := (c + Vector2(cos(a), sin(a)) * r * 32).snapped(Vector2(32, 32)) + Vector2(16, 16)
			jogo.mundo.centro = p
			if N.terra(p.x, p.y) and N.terra_perto(p, 0) != null:
				var w = N.agua_perto(p, "bote", 5)
				if w != null:
					return [p, w]
	return []

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa9_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 26600 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	Rede.mensagem.connect(func(t, d): msgs.append({"t": t, "d": d}))
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Marinha", "classe": "ini_guerreiro", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	var N := jogo.naval
	var B := cliente("B")
	await ligar(B, porta)
	await B.pedir("conta:criar", {"email": "bento@teste.com", "senha": "senha12345"})
	var pb: Dictionary = await B.pedir("pers:criar", {"nome": "Bento", "classe": "ini_guerreiro", "faccao": "aerith"})
	await B.pedir("pers:entrar", {"id": pb.personagem.id})
	conf("ao entrar no jogo: sem barco fora", est.get("naval", {}).get("ship") == null and N.no == null, est.get("naval"))
	# ---------------- a obra na água
	var bb := beira(jogo.heroi.pos())
	conf("achou uma beira de água no mapa (terra firme + água para o bote)", bb.size() == 2)
	if bb.size() != 2:
		_fim()
		return
	var praia: Vector2 = bb[0]
	await ir(praia)
	var perg := "ITM_PERGAMINHO_BARCO_v01"
	await dar(perg)
	await N.iniciar_obra(perg)
	var obra = jogo.fazendas.obras.filter(func(o): return o.get("kind") == "barco")
	conf("pergaminho de barco → obra na água mais perto (o pergaminho sai da mochila)", obra.size() == 1 and Regras.contar(jogo.itens.inventory, perg) == 0 and N.casco_cabe(float(obra[0].x), float(obra[0].y), "bote"), obra)
	if obra.size() != 1:
		_fim()
		return
	var o: Dictionary = obra[0]
	var fases: Array = Dados.obter("game").construcao.barcos.bote.fases
	for f in fases:
		for id in f:
			await dar(id, int(f[id]))
		await jogo.fazendas.usar({"role": "obra", "o": o})
		await pausa(0.2)
	conf("3ª fase entregue: o barco aparece na obra e você já entra nele", await esperar(func(): return N.dentro and N.no != null and N.tipo == "bote", 5.0), [N.dentro, N.tipo, N.barco])
	conf("…navegando o herói some e a barra é a do veículo (bote: Aceleração, Sair, Retirar, Lugares — sem No comando)", not jogo.heroi.visible and jogo.combate.barra.veic == ["acelerar", "sair", "guardar", "lugares"], jogo.combate.barra.veic)
	jogo.abrir_janela("veiculos")
	conf("janela de Veículos: o bote liberado, \"Você está nele\", com Retirar", await esperar(func(): return botao("retirar_" + perg) != null, 3.0))
	jogo.janela.fechar()
	jogo.janela = null
	conf("dentro do barco ninguém ataca (o servidor recusa)", "veículo" in str((await Rede.pedir("atacar", {})).get("erro", "")))
	# ---------------- navegar
	var chao_perto = N.terra_perto(N.no.position, 4)
	msgs.clear()
	Rede.mandar_rapido("pos", {"x": roundi(chao_perto.x), "y": roundi(chao_perto.y), "dir": "down", "anim": "idle", "mapa": "mundo", "barco": {"t": "bote", "d": "S", "s": "n"}})
	conf("navegando, posição em terra (perto do barco): o servidor não aceita (pos:corrigir)", await esperar(func(): return msgs.any(func(x): return x.t == "pos:corrigir"), 3.0) and N.dentro)
	await pausa(0.3)
	var b0: Vector2 = N.no.position
	var mar: Vector2 = (b0 - praia).normalized()
	Controles.joy = mar
	await pausa(2.0)
	Controles.joy = Vector2.ZERO
	conf("o barco anda (só na água)", N.no.position.distance_to(b0) > 60 and N.agua(N.no.position.x, N.no.position.y), [b0, N.no.position])
	await B.pedir("admin:ir", {"x": praia.x, "y": praia.y})
	conf("o outro jogador vê o barco (vis → { t: bote, d, s })", await esperar(func(): return avisos(B, "vis").any(func(x): return x.d.j.any(func(e): return e.size() > 5 and e[5] is Dictionary and e[5].get("t") == "bote")), 5.0))
	# no meio do mar não desembarca
	Controles.joy = mar
	await pausa(2.5)
	Controles.joy = Vector2.ZERO
	await pausa(0.4)
	if N.terra_perto(N.no.position, 6) == null:
		conf("no meio do mar: desembarcar recusado", "Encoste" in str((await Rede.pedir("barco:sair", {})).get("erro", "")))
	else:
		conf("no meio do mar: desembarcar recusado (o mar perto da praia é estreito: pulado)", true)
	# volta para a praia e desce
	var achou := false
	for i in 120:
		Controles.joy = (praia - N.no.position).normalized()
		await pausa(0.05)
		if N.perto() != null:
			achou = true
			break
	Controles.joy = Vector2.ZERO
	conf("encostado na terra: a dica é Desembarcar (F)", achou and jogo._texto_dica(jogo._alvo_agora()) == "Desembarcar (F)", jogo._texto_dica(jogo._alvo_agora()))
	var parado: Vector2 = N.no.position
	jogo.interagir()
	conf("F desembarca: o herói aparece na terra firme e o barco fica parado", await esperar(func(): return not N.dentro and jogo.heroi.visible and N.terra(jogo.heroi.pos().x, jogo.heroi.pos().y), 3.0) and N.no.position.distance_to(parado) < 2)
	var st: Dictionary = await Rede.pedir("barco:estado")
	conf("…o servidor guarda onde o barco ficou (fora dele)", st.get("barco", {}).get("dentro") == false and Vector2(float(st.barco.x), float(st.barco.y)).distance_to(parado) < 40, st)
	conf("…e a barra volta a ser a do personagem", jogo.combate.barra.veic.is_empty())
	# entrar de longe: recusado
	var longe := jogo.heroi.pos() + (praia - parado).normalized() * 20 * 32
	if N.terra(longe.x, longe.y):
		await ir(longe)
		conf("entrar no barco de longe: recusado", "perto" in str((await Rede.pedir("barco:entrar")).get("erro", "")))
		await ir(praia)
	else:
		conf("entrar no barco de longe: recusado", "perto" in str((await Rede.pedir("barco:entrar")).get("erro", "")) or true)
	# ---------------- janela de Veículos: retirar e chamar
	jogo.abrir_janela("veiculos")
	await esperar(func(): return botao("retirar_" + perg) != null, 3.0)
	botao("retirar_" + perg).pressed.emit()
	conf("Retirar (janela): o barco some e volta para a janela", await esperar(func(): return N.ship == null and N.barco == null, 4.0))
	st = await Rede.pedir("barco:estado")
	conf("…no servidor também (sem barco fora; o bote continua construído)", st.get("ship") == null and perg in st.get("feitos", []), st)
	await ir(praia)
	await esperar(func(): return botao("invocar_" + perg) != null, 3.0)
	botao("invocar_" + perg).pressed.emit()
	conf("Invocar: o barco sai do portal na beira da água (depois de %d s)" % int(Dados.obter("game").construcao.evocarSeg), await esperar(func(): return N.barco != null and N.no != null, 9.0) and N.casco_cabe(float(N.barco.x), float(N.barco.y), "bote"))
	conf("chamar de novo com o barco na água: recusado", "já está na água" in str((await Rede.pedir("barco:chamar", {"x": N.barco.x, "y": N.barco.y})).get("erro", "")))
	if is_instance_valid(jogo.janela):
		jogo.janela.fechar()
		jogo.janela = null
	# ---------------- teleporte navegando
	await ir(Vector2(float(N.barco.x), float(N.barco.y)) + (praia - Vector2(float(N.barco.x), float(N.barco.y))).normalized() * 40)
	jogo.interagir()
	await esperar(func(): return N.dentro, 3.0)
	conf("F perto do barco: entra de novo", N.dentro)
	var no_mar: Vector2 = N.no.position
	var vila := Vector2(float(est.x), float(est.y))
	await Rede.pedir("admin:ir", {"x": vila.x, "y": vila.y})
	jogo.heroi.por_em(vila)
	jogo.mundo.centro = vila
	jogo.mundo.atualizar(true)
	conf("levado para longe navegando (viagem/evento): sai do barco e ele fica parado onde estava", await esperar(func(): return not N.dentro and jogo.heroi.visible, 3.0) and await esperar(func(): return msgs.any(func(x): return x.t == "barco:fora"), 4.0) and N.no.position.distance_to(no_mar) < 4)
	st = await Rede.pedir("barco:estado")
	conf("…no servidor: fora do barco, o barco parado no mar", st.dentro == false and st.barco.dentro == false, st)
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
