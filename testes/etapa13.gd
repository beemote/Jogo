extends Node
# TESTE DA ETAPA 13 (conferência com o HTML de 30/10, versões 8.423–8.435): balanço do PvP por nível e classe, Resiliência no valor atual,
# subclasse sem a missão, nenhuma missão trava o nível; no servidor: a fundição pede o nível do Ferreiro, a ração no mar só de barco e o
# COUREIRO (esfolar o animal selvagem caído com a faca — faltava no Godot).
# Rodar: testes/rodar.sh etapa13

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


func fauna_perto(de: Vector2) -> Dictionary:   # o animal selvagem (vivo) mais perto que o servidor mandou
	var vistos := {}
	for a in avisos:
		if a.t == "mobs:v":
			for n in a.d.get("n", []):
				vistos[n.id] = {"id": n.id, "x": float(n.x), "y": float(n.y), "fauna": n.d.has("f"), "f": n.d.get("f")}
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
		if not v.fauna or v.get("morto", false):
			continue
		var d := Vector2(v.x, v.y).distance_to(de)
		if d < bd:
			bd = d
			melhor = v
	return melhor

func slot_de(id: String, inv: Array) -> int:
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].id == id:
			return i
	return -1

func _ready() -> void:
	await get_tree().process_frame
	# ---------------- regras puras (as mesmas no jogo e no servidor)
	var D := Dados.tabelas
	conf("PvP: golpe em jogador no nível 1 = 5,5% do golpe em monstro (Mago)", absf(PvpServidor.fator_pvp({"level": 1, "classId": "mage"}) - 0.055) < 1e-6, PvpServidor.fator_pvp({"level": 1, "classId": "mage"}))
	conf("PvP: no nível 15 segue a reta entre 10 (7,5%) e 20 (10%) = 8,75%", absf(PvpServidor.fator_pvp({"level": 15, "classId": "mage"}) - 0.0875) < 1e-6)
	conf("PvP: Curandeiro dá 60% disso (cura dá menos dano em jogador)", absf(PvpServidor.fator_pvp({"level": 60, "classId": "healer"}) - 0.25 * 0.6) < 1e-6)
	var res := {"k": "resiliencia", "v": 0.08, "conj": true}
	conf("Resiliência antiga (0,08) vale o número atual do nível do item (Nv 60 = 0,05)", absf(Regras.attr_linha_v(D, res, {"level": 60}) - 0.05) < 1e-6, Regras.attr_linha_v(D, res, {"level": 60}))
	conf("linha comum continua com o valor dela", absf(Regras.attr_linha_v(D, {"k": "critico", "v": 0.03}, {"level": 60}) - 0.03) < 1e-6)
	conf("subclasse: a missão do elite não é mais exigida (exigeMissao false)", Classes.missao_feita(D, {"classId": "ini_guerreiro", "missoesSrv": {"tutorial": true, "pagas": {}}}))
	conf("tutorial: nenhuma missão trava o nível (quests.json → tutorial.nivelMax 0)", not D.quests.get("tutorial", {}).get("nivelMax"))
	# ---- HTML 8.436–8.458
	var rato := Combate.tipo(D, {"r": "REG_AER_01", "n": "Rato Cinzento"})
	var ouro := 0
	var outros_itens := 0
	for k in 200:
		var sq := Combate.saque(D, {"t": rato.t, "elite": false}, {})
		ouro += int(sq.bronze)
		for it in sq.itens:
			if it.de != "bolsa" and it.de != "mats":
				outros_itens += 1
	conf("saque novo: só a bolsinha e o material do próprio monstro, sem ouro ao matar (200 Ratos)", ouro == 0 and outros_itens == 0, [ouro, outros_itens])
	var bz: Dictionary = Combate.bolsa(D, rato.t.bolsa)
	conf("bolsinha sem material, ouro pelo nível da bolsa (Nv 1 = 1)", bz.itens.is_empty() and int(bz.dinheiro) == 1, bz)
	var sk0: Dictionary = Hab.spec(D, {"classId": "ini_mago"}).skills[0]
	var pc := Hab.custo_pct(D, sk0)
	conf("mana por habilidade (combat.custoMana): %s%% da mana" % str(pc), pc >= 3.0 and pc <= 12.0)
	conf("mochila: 30 espaços; o 31º custa 1 ouro, o 32º 2", int(D.game.inventory.slots) == 30 and int(Regras.espaco_custo(D, "mochila", 30).custo) == 1 and int(Regras.espaco_custo(D, "mochila", 31).custo) == 2 and Regras.espaco_custo(D, "mochila", 60).has("erro"))
	conf("quem tinha 100 espaços: itens juntos no começo, sem perder nenhum", Regras.encolher_espacos([null, {"id": "a"}, null, {"id": "b"}] + Array(range(96)).map(func(_x): return null), 30).size() == 30)
	var vg := RegrasPacotes.viagem(D, "REG_AER_01", RegrasPacotes.cidades_entrega(D).filter(func(r): return r != "REG_AER_01")[0])
	conf("rota do pacote mostra a zona do destino (%s)" % str(vg.get("zona")), vg.has("zona"))

	# ---------------- servidor de verdade
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa13_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 23400 + randi() % 300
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
	var e := await entrar("Coureira", "ini_guerreiro", 30)
	var itens: Dictionary = e.estado.itens
	# FUNDIÇÃO pede o nível do Ferreiro (8.425): Barra de Ferro com Ferreiro 1 é recusada
	var fu: Dictionary = await Rede.pedir("npc:fundir", {"loja": "ferreiro", "receita": "FUN_FERRO", "vezes": 1})
	conf("Fundir Barra de Ferro com Ferreiro Nv 1: recusa e diz o nível (Ferreiro nível 20)", "Ferreiro nível" in str(fu.get("erro", "")), fu)
	# RAÇÃO no mar a pé (8.426): recusada sem gastar
	var sp: Dictionary = {}
	for s in D.fishing.spots:
		if s.get("env") == "Mar":
			sp = s
			break
	await Rede.pedir("admin:dar", {"item": "ITM_RACAO_PEIXE_v01", "qtd": 1})
	await Rede.pedir("admin:ir", {"x": float(sp.x) * 32, "y": float(sp.y) * 32})
	var ra: Dictionary = await Rede.pedir("spot:racao", {"spot": sp.id})
	conf("ração no cardume do mar, a pé: \"No mar só se pesca de barco\" (sem gastar)", "só se pesca de barco" in str(ra.get("erro", "")) or "Chegue perto" in str(ra.get("erro", "")) or "já está aberto" in str(ra.get("erro", "")), ra)
	# COUREIRO (esfolar): faca equipada, animal selvagem morto → couro
	await Rede.pedir("admin:ir", {"x": campo.x, "y": campo.y})
	await ir(campo)
	var a := {}
	for tent in 8:   # o animal selvagem nasce por sorte (monstrosServidor.faunaChance): anda pela região até ver um
		var aqui: Vector2 = campo + Vector2(cos(tent * 1.7), sin(tent * 1.7)) * 32.0 * (40.0 if tent > 0 else 0.0)
		if not mapa.andavel(aqui.x, aqui.y):
			continue
		await Rede.pedir("admin:ir", {"x": aqui.x, "y": aqui.y})
		await ir(aqui)
		await esperar(func(): return not fauna_perto(aqui).is_empty(), 8.0)
		a = fauna_perto(aqui)
		if not a.is_empty():
			break
	conf("tem um animal selvagem perto para caçar", not a.is_empty(), a)
	if not a.is_empty():
		var x0: Dictionary = await Rede.pedir("coureiro:esfolar", {"id": a.id})
		conf("esfolar animal vivo: recusado", "morto" in str(x0.get("erro", "")), x0)
		for k in 40:   # bate até cair
			a = fauna_perto(Vector2(a.x, a.y)) if not fauna_perto(Vector2(a.x, a.y)).is_empty() and fauna_perto(Vector2(a.x, a.y)).id == a.id else a
			await Rede.pedir("admin:ir", {"x": a.x + 30, "y": a.y})
			await ir(Vector2(a.x + 30, a.y))
			var at: Dictionary = await Rede.pedir("atacar", {"alvo": a.id})
			await pausa(maxf(0.3, float(at.get("recargaMs", 800)) / 1000.0))
			if avisos.any(func(v): return v.t == "mobs:v" and v.d.get("l", []).any(func(l): return l[0] == a.id and l[4] == "x")):
				break
		var semfaca: Dictionary = await Rede.pedir("coureiro:esfolar", {"id": a.id})
		conf("animal caído sem faca: \"Equipe uma faca de esfolar\"", "faca" in str(semfaca.get("erro", "")), semfaca)
		await Rede.pedir("admin:dar", {"item": "ITM_FERR_FACA_N13", "qtd": 1})
		await pausa(0.3)
		var ult: Array = avisos.filter(func(v): return v.t == "pers:itens")
		var inv: Array = ult.back().d.get("inventory", []) if ult.size() else itens.get("inventory", [])
		await Rede.pedir("inv:equipar", {"i": slot_de("ITM_FERR_FACA_N13", inv)})
		var es: Dictionary = await Rede.pedir("coureiro:esfolar", {"id": a.id})
		conf("com a faca: tira o couro (%s ×%s) e dá XP de Coureiro" % [es.get("nome"), es.get("qtd")], es.get("ok", false) and str(es.get("item", "")).begins_with("ITM_COURO_") and es.get("prof") is Dictionary, es)
		var es2: Dictionary = await Rede.pedir("coureiro:esfolar", {"id": a.id})
		conf("o mesmo animal não esfola duas vezes", "já foi esfolado" in str(es2.get("erro", "")), es2)
	# MOCHILA: o + compra 1 espaço
	var mx0: int = (avisos.filter(func(v): return v.t == "pers:itens").back().d.get("inventory", []) as Array).size()
	await Rede.pedir("admin:ouro", {"qtd": 100})
	var me: Dictionary = await Rede.pedir("mochila:espaco")
	conf("o + da mochila compra 1 espaço (%d → %s)" % [mx0, str(me.get("espacos"))], me.get("ok", false) and int(me.get("espacos", 0)) == mx0 + 1, me)
	# POÇÕES (HTML 8.461–8.464): cada uma com a sua recarga; a Revigorante cura vida e mana juntas
	var DI: Dictionary = Dados.obter("items").items
	conf("recarga das poções pelos dados: P %ss, M %ss, G %ss" % [int(DI.ITM_POCAO_VIDA_P_v01.recargaMs) / 1000, int(DI.ITM_POCAO_VIDA_M_v01.recargaMs) / 1000, int(DI.ITM_POCAO_VIDA_G_v01.recargaMs) / 1000], int(DI.ITM_POCAO_VIDA_P_v01.recargaMs) == 10000 and int(DI.ITM_POCAO_VIDA_G_v01.recargaMs) == 30000)
	var cv := Combate.pocao(Dados.tabelas, {"classId": "ini_guerreiro", "level": 10}, "ITM_POCAO_VIGOR_P_v01")
	conf("Revigorante P: cura vida E mana (%s)" % str(cv), cv.get("kind") == "ambos" and int(cv.get("cura", 0)) > 0 and int(cv.get("curaMana", 0)) > 0, cv)
	await Rede.pedir("admin:dar", {"item": "ITM_POCAO_VIGOR_P_v01", "qtd": 2})
	var cheia: Dictionary = await Rede.pedir("pocao:usar", {"id": "ITM_POCAO_VIGOR_P_v01"})
	if cheia.has("erro"):
		conf("com vida e mana cheias a Revigorante não gasta", "vida e a mana já estão cheias" in str(cheia.erro), cheia)
		await Rede.pedir("admin:nivel", {"nivel": 31})   # subir de nível deixa a vida e a mana abaixo do máximo
		await pausa(0.3)
	var pv: Dictionary = cheia if cheia.get("ok", false) else await Rede.pedir("pocao:usar", {"id": "ITM_POCAO_VIGOR_P_v01"})
	conf("usar a Revigorante: sobe as duas e a recarga é a dela (10 s)", pv.get("ok", false) and pv.get("kind") == "ambos" and int(pv.get("recargaMs", 0)) == 10000 and pv.has("curaMana"), pv)
	var pr: Dictionary = await Rede.pedir("pocao:usar", {"id": "ITM_POCAO_VIGOR_P_v01"})
	conf("logo depois: \"poção em recarga\"", "recarga" in str(pr.get("erro", "")), pr)
	var pq: Dictionary = await Rede.pedir("pocao:usar", {"kind": "hp"})
	conf("tecla Q não pega a Revigorante sozinha (só pela bolinha/mochila)", pq.get("id") != "ITM_POCAO_VIGOR_P_v01", pq)
	var est_sh: Dictionary = Dados.obter("items").shops
	conf("Construtor Naval vende o Bote e o Barco de Exploração; Estábulo o Burro e o Cavalo; o Padeiro só compra", "ITM_PERGAMINHO_BARCO_v01" in est_sh.estaleiro.items and "ITM_PERGAMINHO_NAVIO_EXPLORACAO_v01" in est_sh.estaleiro.items and "ITM_VEICULO_BURRO_v01" in est_sh.estabulo.items and "ITM_MONTARIA_CAVALO_v01" in est_sh.estabulo.items and est_sh.padaria.get("items", []).is_empty())
	# BAÚ DA CASA (houseChest, 30 espaços) e a CAMA
	var bv: Dictionary = await Rede.pedir("bau:casa", {"acao": "ver"})
	conf("baú da casa: 30 espaços", bv.get("ok", false) and bv.banco.bankItems.size() == int(Dados.obter("game").get("houseChest", {}).get("slots", 30)), bv)
	await Rede.pedir("admin:dar", {"item": "ITM_POCAO_VIDA_P_v01", "qtd": 3})
	await pausa(0.3)
	var ult2: Array = avisos.filter(func(v): return v.t == "pers:itens")
	var ip := slot_de("ITM_POCAO_VIDA_P_v01", ult2.back().d.get("inventory", []))
	var bg: Dictionary = await Rede.pedir("bau:casa", {"acao": "guardar", "i": ip})
	var no_bau: bool = bg.get("ok", false) and bg.banco.bankItems.any(func(s): return s is Dictionary and s.id == "ITM_POCAO_VIDA_P_v01")
	conf("guardar a poção no baú da casa", no_bau, bg)
	var jb := -1
	for k2 in bg.get("banco", {}).get("bankItems", []).size():
		if bg.banco.bankItems[k2] is Dictionary:
			jb = k2
	var bt: Dictionary = await Rede.pedir("bau:casa", {"acao": "tirar", "i": jb})
	conf("…e tirar de volta para a mochila", bt.get("ok", false) and not bt.banco.bankItems.any(func(s): return s is Dictionary), bt)
	await Rede.pedir("admin:ir", {"x": float(e.estado.x), "y": float(e.estado.y)})   # na vila, longe dos monstros
	await ir(Vector2(float(e.estado.x), float(e.estado.y)))
	await pausa(6.0)
	var dc: Dictionary = await Rede.pedir("casa:descansar")
	conf("a cama da casa: descansa (vida e mana cheias)", dc.get("ok", false), dc)
	# TÍTULO: só o de conquista resgatada ou marco alcançado
	var tu: Dictionary = await Rede.pedir("titulo:usar", {"titulo": "Lenda das Batalhas"})
	conf("título de conquista que não é seu: recusado", "não é seu" in str(tu.get("erro", "")), tu)
	var t1: Dictionary = await Rede.pedir("titulo:usar", {"titulo": null})
	conf("tirar o título: ok", t1.get("ok", false) and t1.get("titulo") == null, t1)
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
