extends Node
# TESTE DA ETAPA 5 com o servidor de verdade (sem tela): os monstros nascem no servidor perto do jogador (região certa, em terra, fora
# da vila), aparecem no jogo com o desenho do bestiário, o nome e a vida, andam, perseguem e atacam quem chega perto (o golpe é decidido
# no servidor), e somem quando o jogador vai embora.
# Rodar: testes/rodar.sh etapa5b

var ok := 0
var falhas := 0
var processos := []

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(800))

func ligar(r: Node, porta: int) -> bool:
	for i in 60:
		if await r.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			return true
		await get_tree().create_timer(0.5).timeout
	return false

func esperar(f: Callable, s := 8.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func pausa(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa5b_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 20100 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	var avisos := []
	Rede.mensagem.connect(func(t, d): avisos.append({"t": t, "d": d}))
	conf("o jogo conecta", await ligar(Rede, porta))
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Caçadora", "classe": "ini_arqueiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.faccao = "aerith"
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await pausa(1.5)
	conf("na vila não nasce monstro perto (zona segura)", jogo.monstros.mobs.values().filter(func(m): return not m.fauna and m.no.position.distance_to(jogo.heroi.position) < 7 * 32).is_empty(), jogo.monstros.mobs.size())
	# vai para o campo ao lado da vila (pedaço 33,98) — administrador: o servidor não confere o salto
	var m := jogo.mundo.mapa
	var alvo := Vector2((33 * 32 + 16) * 32, (98 * 32 + 16) * 32)
	for r in range(0, 400, 16):
		if m.andavel(alvo.x + r, alvo.y):
			alvo.x += r
			break
	jogo.heroi.por_em(alvo)
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	conf("os monstros do campo nascem no servidor e aparecem no jogo (%d)" % jogo.monstros.mobs.size(), await esperar(func(): return jogo.monstros.mobs.values().filter(func(x): return not x.fauna).size() >= 2, 10.0), jogo.monstros.mobs.size())
	var mobs: Array = jogo.monstros.mobs.values()
	var em_terra := mobs.filter(func(x): return m.andavel(x.alvo.x, x.alvo.y))
	conf("todos em terra (andável), na região da vila inicial", em_terra.size() == mobs.size() and mobs.all(func(x): return x.rid == "REG_AER_01"), mobs.map(func(x): return [x.rid, x.alvo]))
	var um: Dictionary = mobs.filter(func(x): return not x.fauna)[0]
	var esperado := MonstrosCliente.desenho(str(um.t.name), int(um.t.level), um.rid)
	conf("desenho do bestiário (%s), nome \"%s\" e a barra de vida cheia (%d/%d)" % [um.boneco.cid, um.nome.txt, um.hp, um.max], um.boneco.cid == esperado.id and um.nome.txt == "%s Lv%d" % [um.t.name, int(um.t.level)] and um.barra.visible and um.hp == um.max, [um.boneco.cid, esperado, um.nome.txt])
	var D: Dictionary = Dados.tabelas
	var tp := Combate.tipo(D, {"r": um.rid, "n": um.t.name})
	conf("a vida que o servidor manda é a do bestiário com o balanço (%d)" % um.max, absf(um.max - float(tp.t.hp)) < 1, [um.max, tp.t.hp])
	# chega perto: ele persegue e ataca
	var pos0: Vector2 = um.alvo
	jogo.heroi.por_em(um.alvo + Vector2(70, 0))
	conf("chegou perto (2 casas): os monstros vêm para cima e atacam (mob:ataque)", await esperar(func(): return avisos.any(func(x): return x.t == "mob:ataque"), 10.0), avisos.map(func(x): return x.t).slice(-10))
	conf("o golpe que você leva é decidido no servidor (jog:golpe com o dano ou a esquiva)", await esperar(func(): return avisos.any(func(x): return x.t == "jog:golpe" and (x.d.has("dano"))), 6.0))
	var gs := avisos.filter(func(x): return x.t == "jog:golpe")
	var g: Dictionary = gs[0].d if gs.size() else {}
	var st := Combate.status(D, {"classId": "ini_arqueiro", "level": 1})
	conf("o dano é o de um monstro desse nível contra um arqueiro nível 1 (%s)" % str(g.get("dano")), g.has("dano") and (g.get("esquivou", false) or (int(g.dano) >= 1 and int(g.dano) <= int(float(tp.t.atq) * 2) + 2)), [g, tp.t.atq, st.def])
	conf("ele andou até você (o servidor anda com ele)", um.alvo.distance_to(pos0) > 10 or um.alvo.distance_to(jogo.heroi.pos()) < 60, [pos0, um.alvo, jogo.heroi.pos()])
	conf("animação de ataque no jogo", await esperar(func(): return um.boneco.anim.begins_with("attack:"), 4.0) or um.boneco.anim.begins_with("attack:"), um.boneco.anim)
	# vai embora: somem
	jogo.heroi.por_em(Vector2(inicio_vila()))
	conf("voltou para a vila: os monstros do campo somem do jogo", await esperar(func(): return not jogo.monstros.mobs.has(um.id), 8.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)

func inicio_vila() -> Vector2:
	var v: Array = Dados.obter("world").net.towns.REG_AER_01
	return Vector2(v[0] * 32, v[1] * 32)
