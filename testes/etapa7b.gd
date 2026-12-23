extends Node
# TESTE DA ETAPA 7b (sem tela): as regras das missões portadas do HTML (comum/regras/missoes.gd) dão os mesmos resultados que o HTML
# (testes/referencias/regras7_html.json, gerado por tools/comparar_regras.mjs): quanto cada evento soma em cada objetivo, contadores da vida
# toda, a fila única por lado, missões do tutorial, o que a mochila já cumpre. E a CORREÇÃO: derrotar um monstro conta "mortes" (no HTML
# não contava) e não conta como coleta. Rodar: testes/rodar.sh etapa7b

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(900))

func _ready() -> void:
	await get_tree().process_frame
	var D: Dictionary = Dados.tabelas
	var Q: Array = D.quests.quests
	var H = JSON.parse_string(FileAccess.get_file_as_string("res://testes/referencias/regras7_html.json"))
	var dif := []
	for e in H.casa:
		var n := RegrasMissoes.casa(e[0], e[1].t, e[1])
		if n != int(e[2]):
			dif.append([e, n])
	conf("quanto cada evento soma em cada objetivo (%d casos) igual ao HTML" % H.casa.size(), dif.is_empty(), dif.slice(0, 3))
	dif = []
	for e in H.estat:
		var s := {}
		RegrasMissoes.estatistica(s, e[0].t, e[0])
		RegrasMissoes.estatistica(s, e[0].t, e[0])
		if not TesteEtapa6e_igual(s, e[1]):
			dif.append([e, s])
	conf("contadores da vida toda (%d eventos, menos matar) iguais" % H.estat.size(), dif.is_empty(), dif.slice(0, 3))
	var feitas := {}
	var i := 0
	for q in Q.slice(0, 40):
		if i % 3:
			feitas[q.id] = true
		i += 1
	dif = []
	for e in H.fila:
		var q := MissoesCliente.por_id(e[0])
		var a := RegrasMissoes.anterior_pendente(Q, q, e[1], func(id): return feitas.has(id), e[2])
		var g = a.get("id") if not a.is_empty() else null
		if g != e[3]:
			dif.append([e, g])
	conf("fila única por lado e tutorial (%d casos) igual" % H.fila.size(), dif.is_empty(), dif.slice(0, 3))
	dif = H.visivel.filter(func(e): var q := MissoesCliente.por_id(e[0]); return RegrasMissoes.visivel(q, true) != e[1] or RegrasMissoes.visivel(q, false) != e[2])
	conf("missões do tutorial / antigas (%d) iguais" % H.visivel.size(), dif.is_empty(), dif.slice(0, 3))
	dif = []
	for e in H.noInv:
		var n := RegrasMissoes.no_inventario(e[0], H.inv, D.items.items, D.farm)
		if n != int(e[1]):
			dif.append([e, n])
	conf("o que a mochila já cumpre (%d objetivos) igual" % H.noInv.size(), dif.is_empty(), dif.slice(0, 3))
	dif = H.chave.filter(func(e): return RegrasMissoes.chave_do_servidor(e[0]) != e[1])
	conf("contadores que o servidor conhece iguais", dif.is_empty(), dif)
	var s2 := {}
	RegrasMissoes.estatistica(s2, "matar", {"nome": "Goblin Miudo", "familia": "GOBLIN", "elite": true})
	conf("CORREÇÃO: derrotar conta mortes, família, elite e o bestiário (e não conta coleta)", int(s2.get("mortes", 0)) == 1 and int(s2.get("mortes:GOBLIN", 0)) == 1 and int(s2.get("elites", 0)) == 1 and int(s2.get("best:Goblin Miudo", 0)) == 1 and int(s2.get("bestiario", 0)) == 1 and not s2.has("coletas"), s2)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)

static func TesteEtapa6e_igual(a, b) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) < 1e-6
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not TesteEtapa6e_igual(a[k], b[k]):
				return false
		return true
	return a == b
