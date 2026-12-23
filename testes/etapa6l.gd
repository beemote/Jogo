extends Node
# TESTE DA ETAPA 6, PARTE 4a (servidor de verdade): FAZENDAS E OBRAS — o pergaminho vira obra (terreno conferido), 3 fases de materiais →
# a fazenda nasce no registro (todos recebem "fazenda:mudou"), não dá para construir encostado; plantar no canteiro da fazenda; cercado;
# taxa já paga; LEILÃO: o dono põe à venda, outro personagem dá lance (o ouro fica guardado), o dono aceita com o comprador OFFLINE —
# a fazenda e o ouro mudam de mão no banco. Rodar: testes/rodar.sh etapa6l

var ok := 0
var falhas := 0
var processos := []
var avisos := []
var inv: Array = []
var ouro := 0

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

func dar(id: String, q := 1) -> void:
	var antes := Regras.contar(inv, id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q})
	await esperar(func(): return Regras.contar(inv, id) >= antes + q, 3.0)

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6l_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 23800 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	Rede.mensagem.connect(func(t, d):
		avisos.append({"t": t, "d": d})
		if t == "pers:itens":
			inv = d.get("inventory", inv)
			ouro = int(d.get("bronze", ouro)))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Fazendeira", "classe": "ini_guerreiro", "faccao": "aerith"})
	var pb: Dictionary = await Rede.pedir("pers:criar", {"nome": "Compradora", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	inv = e.estado.itens.inventory
	# um lugar longe da vila
	var x0 := float(e.estado.x) + 1600
	var y0 := float(e.estado.y)
	await Rede.pedir("admin:ir", {"x": x0, "y": y0})
	var tx := int(x0 / 32) - 4
	var ty := int(y0 / 32) - 4
	var perg: String = D.farm.pergaminhos.P
	conf("começar obra sem o pergaminho: recusado", (await Rede.pedir("obra:iniciar", {"item": perg, "kind": "fazenda", "x": tx, "y": ty})).has("erro"))
	await dar(perg)
	var o1: Dictionary = await Rede.pedir("obra:iniciar", {"item": perg, "kind": "fazenda", "x": tx, "y": ty})
	conf("pergaminho 8×8 → obra no terreno (o pergaminho sai da mochila)", o1.get("ok", false) and o1.obra.fase == 1 and await esperar(func(): return Regras.contar(inv, perg) == 0, 3.0), o1)
	await dar(perg)
	conf("outra obra encostada: \"Já tem uma fazenda aqui\"", "Já tem" in str((await Rede.pedir("obra:iniciar", {"item": perg, "kind": "fazenda", "x": tx + 5, "y": ty})).get("erro", "")))
	conf("entregar sem materiais: recusado", (await Rede.pedir("obra:entregar", {"id": o1.obra.id})).has("erro"))
	var fases: Array = D.game.construcao.fazendas.P.fases
	var r = null
	for i in fases.size():
		for id in fases[i]:
			await dar(id, int(fases[i][id]))
		r = await Rede.pedir("obra:entregar", {"id": o1.obra.id})
		if i < 2:
			conf("fase %d entregue → fase %d" % [i + 1, i + 2], r.get("ok", false) and int(r.fase) == i + 2, r)
	conf("3ª fase: a FAZENDA nasce no registro", r.get("pronto") == "fazenda" and r.get("farm") is Dictionary and int(r.farm.size) == 8, r)
	var farm: Dictionary = r.get("farm", {})
	conf("todos recebem fazenda:mudou", avisos.any(func(a): return a.t == "fazenda:mudou" and a.d.id == farm.get("id")))
	var lista: Dictionary = await Rede.pedir("fazenda:lista")
	conf("a lista tem a fazenda (dona Fazendeira)", lista.get("l", []).any(func(f): return f.id == farm.id and f.ownerNick == "Fazendeira"), lista)
	# plantar na fazenda
	var cr_id := ""
	for k in D.farm.crops:
		if cr_id == "" and int(D.farm.crops[k].get("level", 1)) == 1 and not D.farm.crops[k].get("arvore"):
			cr_id = k
	await dar(D.farm.crops[cr_id].seed)
	await Rede.pedir("admin:ir", {"x": (farm.x + 4) * 32, "y": (farm.y + 4) * 32})
	var pl: Dictionary = await Rede.pedir("fazenda:plantar", {"fazenda": farm.id, "key": "2,2", "crop": cr_id})
	conf("plantar no canteiro 2,2 da fazenda", pl.get("ok", false), pl)
	conf("taxa já paga (a 1ª semana vem junto)", "já está paga" in str((await Rede.pedir("fazenda:taxa", {"id": farm.id})).get("erro", "")))
	var aut: Dictionary = await Rede.pedir("fazenda:autorizar", {"id": farm.id, "nick": "Amiga", "add": true})
	conf("autorizar um nick", aut.get("ok", false) and "Amiga" in aut.auth, aut)
	# leilão
	var lo: Dictionary = await Rede.pedir("fazenda:leiloar", {"id": farm.id, "minimo": 50, "horas": 1})
	conf("pôr a fazenda no leilão (mínimo 50, 1 hora)", lo.get("ok", false), lo)
	conf("remover com leilão aberto: recusado", "leilão" in str((await Rede.pedir("fazenda:remover", {"id": farm.id})).get("erro", "")))
	var lotes: Dictionary = await Rede.pedir("fazenda:lista")
	var lote: Dictionary = lotes.lotes[0]
	conf("lance do próprio dono: recusado", "é sua" in str((await Rede.pedir("fazenda:lance", {"lote": lote.id, "valor": 60})).get("erro", "")))
	await Rede.pedir("pers:sair")
	var eb: Dictionary = await Rede.pedir("pers:entrar", {"id": pb.personagem.id})
	inv = eb.estado.itens.inventory
	await Rede.pedir("admin:ouro", {"qtd": 200})
	await esperar(func(): return ouro >= 200, 3.0)
	var ouro_b := ouro
	conf("lance abaixo do mínimo: recusado", "pelo menos" in str((await Rede.pedir("fazenda:lance", {"lote": lote.id, "valor": 10})).get("erro", "")))
	var la: Dictionary = await Rede.pedir("fazenda:lance", {"lote": lote.id, "valor": 100})
	conf("lance de 100: o ouro fica guardado no servidor", la.get("ok", false) and await esperar(func(): return ouro == ouro_b - 100, 3.0), [la, ouro, ouro_b])
	await Rede.pedir("pers:sair")
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var ouro_a := int(ea.estado.itens.bronze)
	ouro = ouro_a
	var ac: Dictionary = await Rede.pedir("fazenda:aceitar", {"lote": lote.id})
	var liq := roundi(100 * (1 - float(D.farm.leilao.taxa)))
	conf("aceitar o lance (compradora OFFLINE): o vendedor recebe %d (menos a taxa)" % liq, ac.get("ok", false) and int(ac.liquido) == liq and await esperar(func(): return ouro == ouro_a + liq, 3.0), [ac, ouro, ouro_a])
	var l2: Dictionary = await Rede.pedir("fazenda:lista")
	conf("a fazenda agora é da Compradora", l2.l.any(func(f): return f.id == farm.id and f.ownerNick == "Compradora"))
	await Rede.pedir("pers:sair")
	var eb2: Dictionary = await Rede.pedir("pers:entrar", {"id": pb.personagem.id})
	conf("a Compradora entra e a fazenda está nas casas dela (gravado no banco offline)", eb2.estado.get("fazendas", []).any(func(f): return f.id == farm.id and f.ownerNick == "Compradora"))
	var rm: Dictionary = await Rede.pedir("fazenda:remover", {"id": farm.id})
	conf("a nova dona remove a fazenda: o pergaminho volta para a mochila", rm.get("ok", false) and await esperar(func(): return Regras.contar(inv, perg) == 1, 3.0), rm)
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
