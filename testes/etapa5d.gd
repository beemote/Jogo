extends Node
# TESTE DAS HABILIDADES com o servidor de verdade (sem tela): o servidor confere (da classe, nível, recarga, mana, alcance) e decide —
# golpe em alvo único, dano contínuo (Sangramento), escudo (Baluarte), teleporte com atordoamento (Investida Trovejante), bônus que muda
# a velocidade de ataque (Brado da Cólera → Impulso), cura em área e cura contínua (Curandeiro), invisibilidade que tira os monstros de
# você (Ladino), leque de flechas (Arqueiro); e a subclasse no nível 10 só depois da missão.
# Rodar: testes/rodar.sh etapa5d

var ok := 0
var falhas := 0
var processos := []
var avisos := []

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

func pausa(s: float) -> void:
	await get_tree().create_timer(s).timeout

func depois_de(i: int, t: String, f := Callable()) -> Array:
	return avisos.slice(i).filter(func(x): return x.t == t and (not f.is_valid() or f.call(x.d)))

var campo := Vector2.ZERO
var mapa: Mapa

func entrar(nome: String, classe: String, nivel: int) -> Dictionary:
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": nome, "classe": classe, "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	await Rede.pedir("admin:nivel", {"nivel": nivel})
	return e

func ir(p: Vector2) -> void:
	Rede.mandar_rapido("pos", {"x": p.x, "y": p.y, "dir": "left", "anim": "idle", "mapa": "mundo"})
	await pausa(0.3)

func monstro_perto(de: Vector2) -> Dictionary:   # o monstro (não animal) mais perto que o servidor mandou
	var vistos := {}
	for a in avisos:
		if a.t == "mobs:v":
			for n in a.d.get("n", []):
				vistos[n.id] = {"id": n.id, "x": float(n.x), "y": float(n.y), "fauna": n.d.has("f")}
			for l in a.d.get("l", []):
				if vistos.has(l[0]):
					vistos[l[0]].x = float(l[1])
					vistos[l[0]].y = float(l[2])
					vistos[l[0]].morto = l[4] == "x"
			for s in a.d.get("s", []):
				vistos.erase(s)
	var melhor := {}
	var bd := 1e9
	for v in vistos.values():
		if v.fauna or v.get("morto", false):
			continue
		var d := Vector2(v.x, v.y).distance_to(de)
		if d < bd:
			bd = d
			melhor = v
	return melhor

# usa a habilidade e espera o efeito; só tenta de novo quando o servidor avisou que o golpe ERROU (acerto é sorteio, regra do jogo)
func usar_ate_acertar(pedido: Callable, chegou: Callable, s := 4.0) -> Dictionary:
	var r := {}
	for vez in 5:
		var i := avisos.size()
		r = await Rede.pedir("hab:usar", pedido.call())
		if not r.get("ok", false) or await esperar(func(): return chegou.call(i), s):
			r["chegou"] = r.get("ok", false)
			return r
		if depois_de(i, "mob:dano", func(d): return d.get("errou", false)).is_empty():
			return r
		print("      errou o golpe, tenta de novo")
		await pausa(maxf(0.2, float(r.get("recargaMs", 1000)) / 1000.0 - s + 0.3))
	return r

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa5d_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 20800 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	Rede.mensagem.connect(func(t, d): avisos.append({"t": t, "d": d}))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await pausa(0.5)
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	mapa = Mapa.new()
	campo = Vector2((33 * 32 + 16) * 32, (98 * 32 + 16) * 32)
	for r in range(0, 400, 16):
		if mapa.andavel(campo.x + r, campo.y):
			campo.x += r
			break
	# ---------------- GUERREIRO nível 9
	await entrar("Tanque", "ini_guerreiro", 9)
	await ir(campo)
	await esperar(func(): return not monstro_perto(campo).is_empty(), 10.0)
	var m := monstro_perto(campo)
	await ir(Vector2(m.x + 40, m.y))
	m = monstro_perto(Vector2(m.x, m.y))
	var i0 := avisos.size()
	var r1: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_TANK_01", "alvo": m.id})
	conf("Golpe Esmagador no alvo: o servidor aceita e tira a mana (%s)" % r1.get("mana"), r1.get("ok", false) and int(r1.mana) > 0, r1)
	conf("…e o golpe chega no monstro (mob:dano)", await esperar(func(): return depois_de(i0, "mob:dano", func(d): return d.id == m.id).size() > 0, 3.0))
	conf("usar de novo antes da recarga: recusado", (await Rede.pedir("hab:usar", {"id": "SKL_TANK_01", "alvo": m.id})).get("erro", "") == "recarga")
	conf("habilidade de outra classe: recusada", "não é da sua classe" in (await Rede.pedir("hab:usar", {"id": "SKL_ICE_MAGE_01", "alvo": m.id})).get("erro", ""))
	var r2: Dictionary = await usar_ate_acertar(func(): return {"id": "SKL_BERSERK_02", "alvo": m.id}, func(i): return depois_de(i, "mob:ef", func(d): return d.ef == "sangramento").size() > 0 and depois_de(i, "mob:dano", func(d): return d.get("o") == "sangramento").size() > 0)
	conf("Rasgo Sangrento: Sangramento no monstro e dano a cada segundo", r2.get("chegou", false), r2)
	var r3: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_TANK_03"})
	conf("Baluarte: Barreira (escudo de %s) — a vida mostra o escudo" % r3.get("escudo"), r3.get("ok", false) and float(r3.get("escudo", 0)) > 0 and await esperar(func(): return avisos.any(func(x): return x.t == "jog:vida" and int(x.d.get("escudo", 0)) > 0), 3.0), r3)
	var alvo2 := monstro_perto(Vector2(m.x, m.y))
	var alvo_ponto := [Vector2.ZERO]
	var r4: Dictionary = await usar_ate_acertar(func():
		alvo2 = monstro_perto(Vector2(alvo2.x, alvo2.y))
		alvo_ponto[0] = Vector2(alvo2.x + 10, alvo2.y)
		return {"id": "SKL_TANK_02", "ponto": {"x": alvo_ponto[0].x, "y": alvo_ponto[0].y}}, func(i): return depois_de(i, "mob:ef", func(d): return d.ef == "atordoamento").size() > 0, 3.0)
	conf("Investida Trovejante: teleporta para o ponto escolhido (%s) e atordoa quem está perto" % str(r4.get("mover")), r4.get("chegou", false) and r4.get("mover") is Dictionary and Vector2(r4.mover.x, r4.mover.y).distance_to(alvo_ponto[0]) < 100, r4)
	var semimp: Dictionary = await Rede.pedir("atacar", {"alvo": alvo2.id})
	await pausa(0.6)
	var r5: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_BERSERK_03"})
	await pausa(0.6)
	var comimp: Dictionary = await Rede.pedir("atacar", {"alvo": alvo2.id})
	conf("Brado da Cólera: Impulso — o ataque fica mais rápido (recarga %s → %s ms)" % [semimp.get("recargaMs"), comimp.get("recargaMs")], r5.get("ok", false) and r5.get("buff") == "impulso" and int(comimp.get("recargaMs", 999)) < int(semimp.get("recargaMs", 0)), [semimp, comimp])
	var sub: Dictionary = await Rede.pedir("classe:escolher", {"classe": "warrior"})
	conf("subclasse no nível 9: recusada (só no nível 10)", "nível 10" in sub.get("erro", ""), sub)
	await Rede.pedir("admin:nivel", {"nivel": 10})
	var sub2: Dictionary = await Rede.pedir("classe:escolher", {"classe": "warrior"})
	conf("subclasse no nível 10 sem a missão: liberada (HTML 8.432, classes.json → iniciante.exigeMissao false)", sub2.get("ok", false), sub2)
	# ---------------- CURANDEIRO nível 9
	await entrar("Curador", "ini_curandeiro", 9)
	await ir(campo)
	await pausa(0.5)
	var m2 := monstro_perto(campo)
	await ir(Vector2(m2.x + 60, m2.y))
	i0 = avisos.size()
	var c1: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_DRUIDA_02"})
	conf("Rejuvenescer: cura agora (+%s) e a cada segundo (jog:cura)" % c1.get("cura"), c1.get("ok", false) and float(c1.get("cura", 0)) > 0 and await esperar(func(): return depois_de(i0, "jog:cura").size() >= 2, 4.0), c1)
	m2 = monstro_perto(Vector2(m2.x, m2.y))
	i0 = avisos.size()
	var c2: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_ALQ_02", "ponto": {"x": m2.x, "y": m2.y}})
	conf("Círculo Vital na área: golpeia o monstro dentro dele", c2.get("ok", false) and await esperar(func(): return depois_de(i0, "mob:dano").size() > 0, 3.0), c2)
	conf("área longe demais: recusada", (await Rede.pedir("hab:usar", {"id": "SKL_ALQ_02", "ponto": {"x": m2.x + 3000, "y": m2.y}})).get("erro", "") in ["longe", "recarga"])
	# ---------------- LADINO nível 7: invisível, os monstros largam
	await entrar("Sombra", "ini_ladino", 7)
	await ir(campo)
	await pausa(0.5)
	var m3 := monstro_perto(campo)
	await ir(Vector2(m3.x + 40, m3.y))
	await esperar(func(): return avisos.slice(-30).any(func(x): return x.t == "mob:ataque"), 8.0)
	var v1: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_ROGUE_03"})
	await pausa(2.0)
	var i1 := avisos.size()
	await pausa(2.0)
	conf("Manto da Noite: invisível — os monstros param de atacar", v1.get("ok", false) and v1.get("buff") == "invisibilidade" and depois_de(i1, "mob:ataque").is_empty(), [v1, depois_de(i1, "mob:ataque").size()])
	# ---------------- ARQUEIRO nível 3: leque de flechas
	await entrar("Arqueira", "ini_arqueiro", 3)
	await ir(campo)
	await pausa(0.5)
	var m4 := monstro_perto(campo)
	await ir(Vector2(m4.x + 50, m4.y))
	await pausa(0.4)
	m4 = monstro_perto(Vector2(m4.x, m4.y))   # a posição mais nova (ele vem para cima)
	i0 = avisos.size()
	var a1: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_ARCHER_02", "ponto": {"x": m4.x, "y": m4.y}})
	conf("Leque de Flechas na direção do monstro: acerta", a1.get("ok", false) and await esperar(func(): return depois_de(i0, "mob:dano").size() > 0, 3.0), a1)
	conf("habilidade ainda presa (nível 5): recusada", "libera no nível" in (await Rede.pedir("hab:usar", {"id": "SKL_SOBREV_02", "ponto": {"x": m4.x, "y": m4.y}})).get("erro", ""))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
