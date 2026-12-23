extends Node
# TESTE DA ETAPA 6, PARTE 3b (servidor de verdade, sem tela): coleta, pesca e fazenda decididas no servidor — o ponto vem do MAPA (oid),
# ferramenta e nível conferidos, longe recusa, rápido demais recusa, cargas do ponto, XP da profissão; pesca (lançar → sorteio no
# servidor → fisgar depois do tempo mínimo); fazenda (plantar na plantação pública, regar, colher cedo recusa). Rodar: testes/rodar.sh etapa6d

var ok := 0
var falhas := 0
var processos := []
var inv: Array = []
var equip: Dictionary = {}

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

func qtd(id: String) -> int:
	return Regras.contar(inv, id)

func espaco(id: String) -> int:
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].id == id:
			return i
	return -1

func dar(id: String, q := 1) -> void:
	var antes := qtd(id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q})
	await esperar(func(): return qtd(id) >= antes + q, 3.0)

func equipar(id: String) -> void:
	await dar(id)
	await Rede.pedir("inv:equipar", {"i": espaco(id)})
	await esperar(func(): return id in equip.values(), 3.0)

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6d_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 22000 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	Rede.mensagem.connect(func(t, d):
		if t == "pers:itens":
			inv = d.get("inventory", inv)
			equip = d.get("equipment", equip))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Coletor", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	inv = e.estado.get("itens", {}).get("inventory", [])
	equip = e.estado.get("itens", {}).get("equipment", {})
	var mapa := Mapa.new()
	var A := TesteColeta.achar_ponto(mapa, D)
	conf("há um ponto de coleta de nível 1 perto de um Teleportador (%s)" % (str(A[1].id) if A else "-"), not A.is_empty())
	if A.is_empty():
		_fim()
		return
	var pt: Dictionary = A[1]
	var kind: String = A[2]
	var tp: Dictionary = await Rede.pedir("npc:teleRegiao", {"regiao": A[0]})
	conf("viajar para o Teleportador de %s (perto do ponto)" % A[0], tp.get("ok", false), tp)
	await get_tree().create_timer(0.3).timeout
	var pedido := {"tipo": kind, "oid": pt.oid}
	var c0: Dictionary = await Rede.pedir("coleta:coletar", pedido)
	conf("coletar sem a ferramenta: \"Equipe a ferramenta certa\"", "ferramenta" in str(c0.get("erro", "")), c0)
	var ferr: String = {"mining": "ITM_FERR_PICARETA_N01", "lumber": "ITM_FERR_MACHADO_N01", "herbs": "ITM_FERR_FOICE_N01"}[kind]
	await equipar(ferr)
	conf("equipar a ferramenta (%s)" % ferr, ferr in equip.values(), equip)
	conf("ponto que não existe no mapa: recusado", (await Rede.pedir("coleta:coletar", {"tipo": kind, "oid": "g1_1"})).has("erro"))
	var outro := "mining" if kind != "mining" else "lumber"
	conf("tipo errado para a peça (%s numa peça de %s): recusado" % [outro, kind], "não é ponto" in str((await Rede.pedir("coleta:coletar", {"tipo": outro, "oid": pt.oid})).get("erro", "")))
	var antes := inv.filter(func(s): return s != null).size()
	var c1: Dictionary = await Rede.pedir("coleta:coletar", pedido)
	var item := str(c1.get("item", ""))
	conf("coletar: o servidor sorteia o recurso (%s ×%d) e põe na mochila" % [c1.get("nome", "?"), int(c1.get("qtd", 0))], c1.get("ok", false) and await esperar(func(): return qtd(item) >= int(c1.qtd), 3.0), c1)
	conf("coletar dá XP da profissão (%s)" % Coleta.PROF[kind], c1.get("prof") is Dictionary and int(c1.prof.get("ganho", 0)) > 0, c1.get("prof"))
	conf("o ponto gasta 1 carga (restam %s de %s)" % [c1.get("restam"), c1.get("max")], int(c1.get("restam", -1)) == int(c1.get("max", 0)) - 1, c1)
	var c2: Dictionary = await Rede.pedir("coleta:coletar", pedido)
	conf("coletar de novo na hora (antes do tempo de coleta): recusado", "coletou em" in str(c2.get("erro", "")), c2)
	var dur := Coleta.work_time(D.resources, kind, 1, 1) * Coleta.ferr_lenta(D.resources, D.items.items, ferr, 1)
	await get_tree().create_timer(dur / 1000.0 * 0.7).timeout
	var c3: Dictionary = await Rede.pedir("coleta:coletar", pedido)
	conf("depois do tempo de coleta (%d ms): coleta de novo" % dur, c3.get("ok", false) and int(c3.restam) == int(c1.restam) - 1, c3)
	# ---- pesca: lago de nível 1 perto?
	var FF: Dictionary = D.fishing
	var sp_ok := ""
	for sp in FF.spots:
		if sp.env != "Mar" and int(sp.get("minFishing", 1)) <= 1:
			var raio := (float(sp.get("radius", 6)) + 9) * 32
			if Coleta.lugares_spot(FF, sp).any(func(l): return Vector2(float(l[0]) * 32, float(l[1]) * 32).distance_to(A[3]) <= raio):
				sp_ok = sp.id
	var l0: Dictionary = await Rede.pedir("pesca:lancar", {"spot": "SPOT_L01"})
	conf("pescar sem vara: recusado", "vara" in str(l0.get("erro", "")), l0)
	await equipar("ITM_FERR_VARA_N01")
	var l1: Dictionary = await Rede.pedir("pesca:lancar", {"spot": "SPOT_L01"} if sp_ok != "SPOT_L01" else {"spot": "SPOT_05"})
	conf("pescar longe do lago: recusado", l1.has("erro"), l1)
	var mar := ""
	for sp in FF.spots:
		if sp.env == "Mar":
			mar = sp.id
			break
	conf("pescar no mar a pé: \"só se pesca de barco\"", "barco" in str((await Rede.pedir("pesca:lancar", {"spot": mar})).get("erro", "")))
	conf("fisgar sem lançar: recusado", (await Rede.pedir("pesca:fisgar", {})).has("erro"))
	if sp_ok == "":   # nenhum lago perto do Teleportador: o administrador vai até o lago de nível 1
		for sp in FF.spots:
			if sp_ok == "" and sp.env != "Mar" and int(sp.get("minFishing", 1)) <= 1:
				sp_ok = sp.id
				await Rede.pedir("admin:ir", {"x": float(sp.x) * 32, "y": float(sp.y) * 32})
	if sp_ok != "":
		var l2: Dictionary = await Rede.pedir("pesca:lancar", {"spot": sp_ok})
		conf("lançar no lago perto (%s): o servidor sorteia o peixe (%s)" % [sp_ok, l2.get("peixe")], l2.get("ok", false) and l2.has("peixe"), l2)
		conf("fisgar na hora (antes de 2 s): recusado", "fisgou em" in str((await Rede.pedir("pesca:fisgar", {})).get("erro", "")))
		await Rede.pedir("pesca:lancar", {"spot": sp_ok})
		await get_tree().create_timer(2.2).timeout
		var f1: Dictionary = await Rede.pedir("pesca:fisgar", {})
		conf("fisgar depois do tempo: o peixe vai para a mochila e dá XP de Pesca", f1.get("ok", false) and await esperar(func(): return qtd(str(f1.item)) >= 1, 3.0) and f1.get("prof") is Dictionary, f1)
	# ---- fazenda: plantação pública ao lado do Teleportador
	await Rede.pedir("admin:ir", {"x": A[3].x, "y": A[3].y})
	var cr_id := ""
	var lv_min := 999
	for k in D.farm.crops:
		var cr: Dictionary = D.farm.crops[k]
		if int(cr.get("level", 1)) < lv_min and not cr.get("arvore") and not cr.get("cargas"):
			lv_min = int(cr.get("level", 1))
			cr_id = k
	var CR: Dictionary = D.farm.crops[cr_id]
	var key := "%d,%d" % [int(A[3].x / 32), int(A[3].y / 32) + 1]
	conf("plantar sem semente: recusado", "sementes" in str((await Rede.pedir("fazenda:plantar", {"fazenda": "PUBLICO", "key": key, "crop": cr_id})).get("erro", "")))
	await dar(CR.seed)
	var pl: Dictionary = await Rede.pedir("fazenda:plantar", {"fazenda": "PUBLICO", "key": key, "crop": cr_id})
	conf("plantar %s na plantação pública: gasta a semente" % CR.name, pl.get("ok", false) and await esperar(func(): return qtd(CR.seed) == 0, 3.0), pl)
	await dar(CR.seed)
	conf("plantar de novo no mesmo canteiro: recusado", "já plantado" in str((await Rede.pedir("fazenda:plantar", {"fazenda": "PUBLICO", "key": key, "crop": cr_id})).get("erro", "")))
	conf("plantar longe (canteiro a 50 casas): recusado", "longe" in str((await Rede.pedir("fazenda:plantar", {"fazenda": "PUBLICO", "key": "%d,%d" % [int(A[3].x / 32) + 50, int(A[3].y / 32)], "crop": cr_id})).get("erro", "")))
	conf("regar sem balde: recusado", "Balde" in str((await Rede.pedir("fazenda:regar", {"fazenda": "PUBLICO", "key": key})).get("erro", "")))
	await dar("ITM_BALDE_AGUA_v01")
	conf("regar com o balde", (await Rede.pedir("fazenda:regar", {"fazenda": "PUBLICO", "key": key})).get("ok", false))
	conf("colher antes de crescer: recusado", "antes de crescer" in str((await Rede.pedir("fazenda:colher", {"fazenda": "PUBLICO", "key": key})).get("erro", "")))
	conf("arrancar a planta", (await Rede.pedir("fazenda:arrancar", {"fazenda": "PUBLICO", "key": key})).get("ok", false))
	conf("animal que não é animal: recusado", (await Rede.pedir("fazenda:soltar", {"item": CR.seed, "id": "Aabc"})).has("erro"))
	conf("pedido de coleta desconhecido: recusado", (await Rede.pedir("coleta:voar", {})).has("erro"))
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
