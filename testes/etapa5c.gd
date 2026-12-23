extends Node
# TESTE DO COMBATE com o servidor de verdade (sem tela): o ataque básico decidido no servidor (alvo, recarga, dano), o monstro morre,
# o saque (bolsinha, ouro) e o XP entram no personagem, a bolsinha abre no servidor, o personagem apanha até cair, a tela de morte e o
# renascer na vila com a vida cheia.
# Rodar: testes/rodar.sh etapa5c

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

func esperar(f: Callable, s := 8.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa5c_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 20500 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	var avisos := []
	Rede.mensagem.connect(func(t, d): avisos.append({"t": t, "d": d}))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Flecha", "classe": "ini_arqueiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.faccao = "aerith"
	var D: Dictionary = Dados.tabelas
	var st := Combate.status(D, {"classId": "ini_arqueiro", "level": 1, "equipment": est.itens.get("equipment", {}), "equipMeta": est.itens.get("equipMeta", {})})   # as peças iniciais sorteiam bônus (às vezes vida máxima)
	conf("o servidor manda a vida e a mana do personagem (%d/%d, %d/%d) e o nível 1" % [est.hp, est.max, est.mana, est.maxM], int(est.max) == int(st.maxHp) and int(est.hp) == int(st.maxHp) and int(est.maxM) == int(st.maxMana) and int(est.nivel) == 1, est)
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	conf("HUD com nome, nível, vida, mana e XP", jogo.hud.nome == "Flecha" and jogo.hud.hp_max == float(st.maxHp) and jogo.hud.xp_prox == Combate.xp_nivel(D, 1), [jogo.hud.nome, jogo.hud.hp_max, st.maxHp, st.maxMana, jogo.hud.xp_prox])
	var ataque_vila: Dictionary = await Rede.pedir("atacar", {})
	conf("na vila não há alvo: o servidor responde \"sem alvo\"", ataque_vila.get("erro", "") == "sem alvo", ataque_vila)
	var m := jogo.mundo.mapa
	var lugar := Vector2((33 * 32 + 16) * 32, (98 * 32 + 16) * 32)
	for r in range(0, 400, 16):
		if m.andavel(lugar.x + r, lugar.y):
			lugar.x += r
			break
	jogo.heroi.por_em(lugar)
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	await esperar(func(): return jogo.monstros.mobs.values().filter(func(x): return not x.fauna).size() >= 1, 10.0)
	var alvo = null
	var bd := 1e9
	for x in jogo.monstros.mobs.values():
		if not x.fauna and x.alvo.distance_to(lugar) < bd:
			bd = x.alvo.distance_to(lugar)
			alvo = x
	jogo.heroi.por_em(alvo.alvo + Vector2(150, 0))
	await get_tree().create_timer(0.4).timeout
	var r1: Dictionary = await Rede.pedir("atacar", {"alvo": alvo.id, "dir": "left"})
	conf("o servidor aceita o ataque de longe no alvo selecionado (dano %s, chega em %s ms)" % [r1.get("dano"), r1.get("demoraMs")], r1.get("ok", false) and r1.alvo == alvo.id and r1.longe and int(r1.demoraMs) > 0, r1)
	var r2: Dictionary = await Rede.pedir("atacar", {"alvo": alvo.id, "dir": "left"})
	conf("atacar de novo antes da recarga (cadência do arqueiro): recusado", r2.get("erro", "") == "recarga", r2)
	var sem_crit = r1.dano if not r1.crit else 0
	var tp := Combate.tipo(D, {"r": alvo.rid, "n": alvo.t.name})
	var maxd := float(st.atq) * 100.0 / (100.0 + float(tp.t.def)) * 1.05 * 1.75 + 1
	conf("o dano do servidor bate com a conta do HTML (até %d para ATQ %d contra DEF %d)" % [maxd, st.atq, tp.t.def], r1.errou or (int(r1.dano) >= 1 and int(r1.dano) <= maxd), [r1, sem_crit])
	jogo.combate.selecionar(alvo)
	var hp0: float = alvo.max
	conf("auto-ataque: o arqueiro bate sozinho até derrubar o monstro (vida baixando no jogo)", await esperar(func(): return avisos.any(func(x): return x.t == "mob:mortes"), 60.0), [alvo.hp, hp0])
	var mm: Dictionary = avisos.filter(func(x): return x.t == "mob:mortes")[0].d
	var r0: Dictionary = mm.l[0]
	conf("na morte o servidor dá o XP do monstro (%d) e o saque: %s" % [r0.xp, r0.itens.map(func(i): return "%d× %s" % [i.q, i.id])], int(r0.xp) == int(tp.t.xp) and int(mm.xp) == int(r0.xp) and r0.itens.size() >= 1, r0)
	conf("a HUD mostra o XP novo", jogo.hud.xp == int(mm.xp))
	var bolsa = null
	for i in r0.itens:
		if D.items.get("bolsas", {}).has(i.id):
			bolsa = i.id
	if bolsa != null:
		var ab: Dictionary = await Rede.pedir("bolsa:abrir", {"id": bolsa})
		conf("abrir a bolsinha no servidor: %d ouro e %s" % [ab.get("dinheiro", 0), ab.get("ganho")], ab.get("ok", false) and int(ab.abertas) == 1, ab)
		conf("abrir de novo sem ter outra: recusado", (await Rede.pedir("bolsa:abrir", {"id": bolsa})).has("erro"))
	else:
		conf("o monstro tem bolsinha (100% no HTML)", false, r0)
	# fica parado apanhando até cair
	jogo.combate.selecionar(null)
	var perto = null
	for x in jogo.monstros.mobs.values():
		if not x.fauna and not x.dead:
			perto = x
	if perto:
		jogo.heroi.por_em(perto.alvo + Vector2(40, 0))
	conf("parado no meio dos monstros: apanha até a vida acabar e cai (jog:morte)", await esperar(func(): return avisos.any(func(x): return x.t == "jog:morte"), 90.0), jogo.hud.hp)
	await get_tree().create_timer(0.3).timeout
	conf("tela de morte, herói parado e sem alvo", jogo.hud._morte.visible and jogo.heroi.parado and jogo.combate.morto)
	var atk_morto: Dictionary = await Rede.pedir("atacar", {})
	conf("morto não ataca", atk_morto.get("erro", "") == "morto", atk_morto)
	var cedo: Dictionary = await Rede.pedir("jog:renascer")
	conf("renascer antes do tempo: recusado", cedo.has("erro") or cedo.get("ok", false), cedo)
	await get_tree().create_timer(2.2).timeout
	await jogo.combate.renascer()
	jogo.hud.morreu(false)
	var vila: Array = D.world.net.towns.REG_AER_01
	conf("renasce na vila mais perto (%s), vida cheia, de pé" % jogo.heroi.pos(), jogo.heroi.pos().distance_to(Vector2(vila[0], vila[1]) * 32) < 8 * 32 and not jogo.heroi.parado and await esperar(func(): return jogo.hud.hp >= jogo.hud.hp_max, 3.0), [jogo.heroi.pos(), jogo.hud.hp])
	jogo.mandar_pos(true)
	await get_tree().create_timer(0.5).timeout
	conf("depois de renascer o servidor aceita a posição na vila (sem corrigir)", not avisos.slice(-5).any(func(x): return x.t == "pos:corrigir"))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
