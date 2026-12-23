extends Node
# TESTE DA ETAPA 9, PARTE 4 (servidor de verdade): MASMORRAS E CHEFE — o servidor sorteia as entradas e manda a todos; F na entrada entra (a sala é
# montada longe do mundo, com os tiles e a colisão do pacote); os monstros da sala vêm do servidor; o portão da sala do chefe fica fechado com
# monstro vivo e abre quando todos caem; o chefe acorda e luta (vida única no servidor); derrubado, quem lutou recebe o saque e a SAÍDA
# aparece; F na saída volta para fora; voltar de novo no mesmo ciclo: o chefe já caiu (sem saque de novo); posição de masmorra que o servidor
# não deu: recusada; o relógio acaba → volta para fora.
# Rodar: testes/rodar.sh etapa9d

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
	var pasta := OS.get_user_data_dir().path_join("teste_etapa9d_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 27500 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	Rede.mensagem.connect(func(t, d): msgs.append({"t": t, "d": d}))
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Exploradora", "classe": "ini_guerreiro", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	var MC := jogo.masm
	await Rede.pedir("admin:nivel", {"nivel": 70})
	var r: Dictionary = await Rede.pedir("masm:forcar")
	conf("o servidor sorteia as entradas e manda a todos (masm:entradas)", await esperar(func(): return MC.entradas.size() >= 4, 4.0), MC.entradas.keys())
	var k := ""
	for id in MC.entradas:
		if not MC.entradas[id].get("mar"):
			k = id
			break
	conf("uma entrada em terra (%s)" % k, k != "" and MC._nos_ent.has(k))
	if k == "":
		_fim()
		return
	var e: Dictionary = MC.entradas[k]
	var def: Dictionary = MasmorrasCliente.M().masmorras[k]
	await ir(Vector2(float(e.x), float(e.y) + 8))
	conf("perto: a dica é Entrar: %s (F)" % def.nome, jogo._texto_dica(jogo._alvo_agora()) == "Entrar: %s (F)" % def.nome, jogo._texto_dica(jogo._alvo_agora()))
	msgs.clear()
	Rede.mandar_rapido("pos", {"x": 100, "y": 100, "dir": "down", "anim": "idle", "mapa": "masm:" + k})
	conf("posição de masmorra que o servidor não deu: recusada", await esperar(func(): return msgs.any(func(x): return x.t == "pos:corrigir"), 3.0))
	jogo.heroi.por_em(Vector2(float(e.x), float(e.y) + 8))
	await pausa(0.3)
	jogo.interagir()
	conf("F entra: a sala é montada longe do mundo (mapa masm:%s)" % k, await esperar(func(): return MC.dentro != null and jogo.mapa_rede() == "masm:" + k and MC.raiz != null, 5.0), jogo.mapa_rede())
	conf("…o herói no começo da sala e o relógio no canto", await esperar(func(): return MC._relogio != null and ":" in MC._relogio.text, 2.0) and jogo.heroi.pos().distance_to(Vector2(float(MC.dentro.x), float(MC.dentro.y))) < 24, [jogo.heroi.pos(), MC.dentro.x, MC.dentro.y])
	conf("…os monstros da sala vêm do servidor (com o chefe)", await esperar(func(): return jogo.monstros.mobs.size() >= 3 and jogo.monstros.mobs.values().any(func(m): return m.t.get("chefe")), 5.0), jogo.monstros.mobs.size())
	conf("…o portão da sala do chefe está fechado (monstro vivo)", MC._portao != null and not MC.dentro.portaoAberto)
	await Rede.pedir("masm:forcar", {"matar": true})
	conf("todos os monstros caíram: o portão abre", await esperar(func(): return MC._portao == null, 4.0))
	r = await Rede.pedir("masm:forcar", {"ir": "chefe"})
	jogo.heroi.por_em(Vector2(float(r.x), float(r.y)))
	conf("perto do chefe: ele acorda (barra de vida no alto)", await esperar(func(): return MC.chefe.get("agg", false) and MC.barra_chefe.visible, 5.0), MC.chefe)
	var rb: Dictionary = await Rede.pedir("masm:forcar", {"chefeHp": 1})
	var xp0 := int(jogo.hud.get("xp") if jogo.hud.get("xp") != null else 0)
	var morreu := false
	for i in 40:
		await Rede.pedir("atacar", {"alvo": rb.mob})
		if msgs.any(func(x): return x.t == "chefe:morte"):
			morreu = true
			break
		await pausa(0.3)
	var cm: Dictionary = msgs.filter(func(x): return x.t == "chefe:morte").back().d if morreu else {}
	conf("o chefe cai: quem lutou recebe o saque (bolsinhas e itens — o ouro vem nas bolsinhas, HTML 8.438; XP até o nível máximo)", morreu and (cm.get("itens", []) as Array).any(func(i): return str(i.id).begins_with("ITM_BOLSA_")) and cm.has("xp"), cm)
	conf("…a saída aparece na sala do chefe", await esperar(func(): return MC._saida != null, 3.0))
	r = await Rede.pedir("masm:forcar", {"ir": "saida"})
	jogo.heroi.por_em(Vector2(float(r.x), float(r.y)))
	await pausa(0.2)
	conf("perto da saída: Sair da masmorra (F)", jogo._texto_dica(jogo._alvo_agora()) == "Sair da masmorra (F)", jogo._texto_dica(jogo._alvo_agora()))
	jogo.interagir()
	conf("F na saída: volta para fora, onde entrou", await esperar(func(): return MC.dentro == null and jogo.mapa_rede() == "mundo" and jogo.heroi.pos().distance_to(Vector2(float(e.x), float(e.y))) < 80, 4.0), jogo.heroi.pos())
	jogo.interagir()
	conf("entrar de novo no mesmo ciclo: o chefe já caiu (a saída já está lá)", await esperar(func(): return MC.dentro != null and MC._saida != null, 5.0))
	await Rede.pedir("masm:forcar", {"tempo": 1})
	conf("o relógio acaba: volta para fora", await esperar(func(): return MC.dentro == null and jogo.mapa_rede() == "mundo", 5.0))
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
