extends Node
# TESTE DA ETAPA 9, PARTE 2 (servidor de verdade, três aparelhos): O NAVIO COM TRIPULAÇÃO — canhões e radar instalados na janela do barco;
# só quem é do grupo embarca; escolher o lugar (canhão); o tripulante vai junto com o navio (o servidor decide a posição); quem está no leme
# não atira; munição, recarga, salva do navio e os 180° à frente; o canhão acerta o navio de um inimigo (o casco é do servidor) e o afunda:
# a carga cai boiando, quem estava perto vê afundar, o capitão acorda na terra; Kit de Reparo; Aceleração (Combustível, recarga); o capitão
# para de navegar → a tripulação desce.
# Rodar: testes/rodar.sh etapa9b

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
	OS.set_environment("ELY_ADMINS", "chefe@teste.com,bento@teste.com,corsario@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa9b_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 26900 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	Rede.mensagem.connect(func(t, d): msgs.append({"t": t, "d": d}))
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Capita", "classe": "ini_guerreiro", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	var N := jogo.naval
	var xb := await entrar_cli("Bento", "bento@teste.com", "aerith", porta)
	var B: Node = xb[0]
	var bid: int = xb[2]
	var jb := "p%d" % bid
	var xc := await entrar_cli("Corsario", "corsario@teste.com", "karun", porta)
	var C: Node = xc[0]
	var jc := "p%d" % int(xc[2])
	var GAL := "ITM_PERGAMINHO_NAVIO_GALEAO_v01"
	# ---------------- o galeão na água, com 2 canhões e o radar
	var bb := beira(jogo.heroi.pos(), "galeao")
	conf("achou uma beira de água para o galeão", bb.size() == 2)
	if bb.size() != 2:
		_fim()
		return
	var praia: Vector2 = bb[0]
	await ir(praia)
	N.feitos = (await Rede.pedir("admin:barco", {"item": GAL})).feitos
	await dar("ITM_CANHAO_NAVAL_v01", 2)
	await dar("ITM_RADAR_NAVAL_v01", 1)
	await N.chamar(GAL)
	conf("o galeão sai do portal na beira da água", await esperar(func(): return N.barco != null and N.tipo == "galeao", 9.0), N.barco)
	jogo._por_janela(NavalCliente.JanelaBarco.new(jogo))
	conf("janela do barco: 6 encaixes de canhão e o radar", await esperar(func(): return botao("slot_canhao_5") != null and botao("slot_radar") != null, 3.0))
	botao("slot_canhao_0").pressed.emit()
	await esperar(func(): return int(N.ship.get("canhoes", 0)) == 1, 3.0)
	await N.slot({"canhao": 1})
	await N.slot({"radar": true})
	conf("instalou 2 canhões e o radar (saem da mochila)", int(N.ship.canhoes) == 2 and N.ship.slots.radar == true and Regras.contar(jogo.itens.inventory, "ITM_CANHAO_NAVAL_v01") == 0, N.ship)
	conf("instalar sem ter o canhão: recusado", "não tem Canhão" in str((await Rede.pedir("barco:slot", {"canhao": 2})).get("erro", "")))
	jogo.janela.fechar()
	jogo.janela = null
	await ir(Vector2(float(N.barco.x), float(N.barco.y)) + (praia - Vector2(float(N.barco.x), float(N.barco.y))).normalized() * 60)
	await N.entrar()
	conf("o capitão entra no galeão (no leme)", N.dentro and N.meu_posto == "leme")
	conf("…barra do galeão: Aceleração, Sair, Retirar, Lugares e No comando", jogo.combate.barra.veic == ["acelerar", "sair", "guardar", "lugares", "comando"], jogo.combate.barra.veic)
	conf("…no leme sozinho, com o radar instalado e vazio: o radar aparece", N.radar != null)
	# ---------------- tripulação
	var cais: Vector2 = N.terra_perto(N.no.position, 6)
	await B.pedir("admin:ir", {"x": cais.x, "y": cais.y})
	await C.pedir("admin:ir", {"x": cais.x, "y": cais.y})
	await pausa(0.3)
	conf("fora do grupo: não embarca", "grupo" in str((await B.pedir("navio:embarcar", {"dono": jogo.jid})).get("erro", "")))
	await Rede.pedir("grupo:convidar", {"persId": bid})
	await esperar(func(): return avisos(B, "social:convite").any(func(x): return x.d.tipo == "grupo"), 3.0)
	var cv: Dictionary = avisos(B, "social:convite").back().d
	await B.pedir("social:responder", {"id": cv.id, "aceitar": true})
	await pausa(0.3)
	var lg: Dictionary = await B.pedir("navio:lugares", {"dono": jogo.jid})
	conf("os lugares do galeão: leme do capitão, 2 canhões livres, o radar", lg.get("ok", false) and lg.postos.leme == "Capita" and lg.postos.canhao == [null, null] and lg.postos.temRadar, lg)
	var r: Dictionary = await B.pedir("navio:embarcar", {"dono": jogo.jid, "posto": "canhao", "k": 0})
	conf("o Bento (do grupo) embarca no canhão 1", r.get("ok", false) and r.posto == "canhao", r)
	conf("…o capitão fica sabendo (navio:tripulacao)", await esperar(func(): return N.trip.get("l", []).any(func(x): return x.nome == "Bento"), 3.0), N.trip)
	conf("…o leme do Bento não sem permissão", "permissão" in str((await B.pedir("navio:posto", {"posto": "leme"})).get("erro", "")))
	var mar: Vector2 = (N.no.position - cais).normalized()
	Controles.joy = mar
	await pausa(1.2)
	Controles.joy = Vector2.ZERO
	await pausa(0.4)
	B.mandar_rapido("pos", {"x": 10, "y": 10, "dir": "down", "anim": "idle", "mapa": "mundo"})
	await pausa(0.4)
	var vc: Array = avisos(C, "vis").back().d.j.filter(func(e): return e[0] == jb) if avisos(C, "vis").size() else []
	conf("o tripulante vai junto com o navio (a posição é a do navio, decidida no servidor)", vc.size() == 1 and Vector2(float(vc[0][1]), float(vc[0][2])).distance_to(N.no.position) < 48 and vc[0][6] == jogo.jid, [vc, N.no.position])
	conf("no barco do outro o tripulante não ataca", "veículo" in str((await B.pedir("atacar", {})).get("erro", "")))
	# ---------------- canhão
	var frente: Vector2 = NavalServidor.DIRV[N.no.dir].normalized()
	var alvo := N.no.position + frente * 120
	conf("no leme não atira", "leme" in str((await Rede.pedir("navio:disparo", {"ponto": {"x": alvo.x, "y": alvo.y}})).get("erro", "")))
	conf("sem munição: recusado", "munição" in str((await B.pedir("navio:disparo", {"ponto": {"x": alvo.x, "y": alvo.y}})).get("erro", "")))
	await B.pedir("admin:dar", {"item": "ITM_MUNICAO_CANHAO_v01", "qtd": 3})
	r = await B.pedir("navio:disparo", {"ponto": {"x": alvo.x, "y": alvo.y}})
	conf("o Bento atira na água à frente (gasta 1 munição)", r.get("ok", false) and r.get("agua", false) and int(r.municao) == 2, r)
	conf("…de novo na hora: recarregando", "recarregando" in str((await B.pedir("navio:disparo", {"ponto": {"x": alvo.x, "y": alvo.y}})).get("erro", "")))
	await N.posto("canhao")
	conf("o capitão vai para o canhão 2 (o navio para; a barra vira Bala de canhão)", N.meu_posto == "canhao" and jogo.combate.barra.veic[0] == "canhao", [N.meu_posto, jogo.combate.barra.veic])
	await dar("ITM_MUNICAO_CANHAO_v01", 5)
	var atras := N.no.position - frente * 120
	conf("atirar para trás do navio: recusado (só 180° à frente)", "frente" in str((await Rede.pedir("navio:disparo", {"ponto": {"x": atras.x, "y": atras.y}})).get("erro", "")))
	var longe := N.no.position + frente * 20 * 32
	conf("fora do alcance: recusado", "alcance" in str((await Rede.pedir("navio:disparo", {"ponto": {"x": longe.x, "y": longe.y}})).get("erro", "")))
	# ---------------- o navio do Corsário (outra facção)
	var cr: Dictionary = await C.pedir("admin:barco", {"item": GAL})
	await C.pedir("barco:usar", {"item": GAL})
	var pc = null
	for k in 24:
		var q: Vector2 = N.no.position + frente.rotated((k % 6 - 2.5) * 0.35) * (140 + 20 * (k / 6))
		if N.casco_cabe(q.x, q.y, "galeao"):
			pc = q
			break
	conf("achou água para o navio do Corsário à frente do galeão", pc != null)
	if pc == null:
		_fim()
		return
	await C.pedir("admin:ir", {"x": pc.x, "y": pc.y})
	r = await C.pedir("barco:chamar", {"x": pc.x, "y": pc.y})
	r = await C.pedir("barco:entrar")
	conf("o Corsário navega o galeão dele", r.get("ok", false), [cr, r])
	await C.pedir("admin:dar", {"item": "ITM_PEIXE_F01_v01", "qtd": 1})
	C.mandar_rapido("pos", {"x": roundi(pc.x), "y": roundi(pc.y), "dir": "down", "anim": "idle", "mapa": "mundo", "barco": {"t": "galeao", "d": "S", "s": "p"}})
	await pausa(0.4)
	r = await Rede.pedir("navio:disparo", {"ponto": {"x": pc.x, "y": pc.y}})
	conf("o canhão acerta o navio do inimigo (dano no casco do servidor)", r.get("ok", false) and r.get("jogador") == jc and int(r.dano) > 0, r)
	conf("…o Corsário recebe navio:dano com o casco", await esperar(func(): return avisos(C, "navio:dano").any(func(x): return int(x.d.hp) == int(r.hp)), 3.0))
	await C.pedir("admin:barco", {"hp": 10})
	await pausa(float(Dados.obter("game").naval.cannon.reloadMs) / 1000.0 + 0.2)
	r = await B.pedir("navio:disparo", {"ponto": {"x": pc.x, "y": pc.y}})
	conf("casco a zero: o navio do Corsário afunda", r.get("ok", false) and int(r.get("hp", -1)) == 0 and await esperar(func(): return avisos(C, "navio:afundou").size() > 0, 3.0), r)
	var af: Dictionary = avisos(C, "navio:afundou").back().d if avisos(C, "navio:afundou").size() else {}
	conf("…o Corsário acorda na terra e o casco fica em zero", af.has("x") and N.terra(float(af.get("x", 0)), float(af.get("y", 0))) and int(af.get("ship", {}).get("hp", -1)) == 0, af)
	conf("…a carga (o peixe) caiu boiando onde o navio estava", await esperar(func(): return msgs.any(func(x): return x.t == "chao:add" and x.d.l.any(func(i): return i.slot.id == "ITM_PEIXE_F01_v01")), 3.0))
	conf("…quem estava perto viu o navio afundar", await esperar(func(): return msgs.any(func(x): return x.t == "navio:afundouPerto" and x.d.jid == jc), 3.0))
	conf("casco destruído: não entra no barco", (await C.pedir("barco:entrar")).has("erro"))
	await C.pedir("admin:dar", {"item": "ITM_KIT_REPARO_NAVAL_v01", "qtd": 1})
	r = await C.pedir("barco:kit", {"id": "ITM_KIT_REPARO_NAVAL_v01"})
	conf("Kit de Reparo: +%d%% do casco" % roundi(float(Dados.obter("game").naval.kit.pct) * 100), r.get("ok", false) and int(r.hp) == roundi(float(r.maxHp) * float(Dados.obter("game").naval.kit.pct)), r)
	# ---------------- Aceleração
	await N.posto("leme")
	conf("de volta ao leme: a barra do comando", N.meu_posto == "leme" and jogo.combate.barra.veic[0] == "acelerar")
	conf("Aceleração sem Combustível: recusada", "Combustível" in str((await Rede.pedir("veiculo:acelerar")).get("erro", "")))
	await dar("ITM_COMBUSTIVEL_v01", 2)
	var v0 := N.velocidade()
	await N.acelerar()
	conf("Aceleração: +30%% por %d s (gasta 1 Combustível)" % int(Dados.obter("game").veiculoBarra.aceleracao.segundos), absf(N.velocidade() - v0 * 1.3) < 1 and Regras.contar(jogo.itens.inventory, "ITM_COMBUSTIVEL_v01") == 1, [v0, N.velocidade()])
	conf("…de novo: recarregando", "recarregando" in str((await Rede.pedir("veiculo:acelerar")).get("erro", "")))
	conf("o tripulante não acelera", "comando" in str((await B.pedir("veiculo:acelerar")).get("erro", "")))
	# ---------------- o capitão para de navegar: a tripulação desce
	var vila := Vector2(float(est.x), float(est.y))
	await Rede.pedir("admin:ir", {"x": vila.x, "y": vila.y})
	jogo.heroi.por_em(vila)
	jogo.mundo.centro = vila
	jogo.mundo.atualizar(true)
	conf("o capitão sai do navio (levado para longe): o Bento desembarca na terra", await esperar(func(): return avisos(B, "navio:fora").size() > 0, 5.0) and N.terra(float(avisos(B, "navio:fora").back().d.get("x", 0)), float(avisos(B, "navio:fora").back().d.get("y", 0))))
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
