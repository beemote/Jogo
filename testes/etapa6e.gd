extends Node
# TESTE DA ETAPA 6, PARTE 3c (sem tela): as regras de coleta, pesca, fazenda, XP das profissões, pacotes e craft portadas do HTML
# (comum/regras/coleta.gd, pacotes.gd, itens.gd) dão EXATAMENTE os mesmos números que o HTML com o mesmo sorteio fixo
# (testes/referencias/regras6_html.json, gerado por tools/comparar_regras.mjs a partir do HTML). Rodar: testes/rodar.sh etapa6e

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(900))

static func _sorteio(semente: int) -> Callable:
	var s := [semente & 0xFFFFFFFF]
	return func() -> float:
		s[0] = (s[0] * 1664525 + 1013904223) & 0xFFFFFFFF
		return s[0] / 4294967296.0

static func vazio(v):   # o "nada" do HTML (null) é "" ou {} no Godot
	return null if (v is String and v == "") or (v is Dictionary and v.is_empty()) else v

static func igual(a, b) -> bool:
	a = vazio(a)
	b = vazio(b)
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) < 1e-6
	if a is Dictionary and b is Dictionary:
		var ka: Array = a.keys().filter(func(k): return a[k] != null)
		var kb: Array = b.keys().filter(func(k): return b[k] != null)
		if ka.size() != kb.size():
			return false
		for k in ka:
			if not b.has(k) or not igual(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not igual(a[i], b[i]):
				return false
		return true
	if a == null or b == null:
		return a == b or (a == false and b == null) or (a == null and b == false)
	return a == b

func lista(nome: String, l: Array, f: Callable) -> void:
	var dif := []
	for e in l:
		var r = f.call(e)
		if r != null:
			dif.append(r)
	conf(nome % l.size(), dif.is_empty(), dif.slice(0, 3))

func _ready() -> void:
	await get_tree().process_frame
	var D: Dictionary = Dados.tabelas
	var R: Dictionary = D.resources
	var I: Dictionary = D.items.items
	var F: Dictionary = D.fishing
	var FA: Dictionary = D.farm
	var G: Dictionary = D.game
	var H = JSON.parse_string(FileAccess.get_file_as_string("res://testes/referencias/regras6_html.json"))
	lista("tempo de coleta (%d casos: tipo × nível do recurso × nível da profissão) igual ao HTML", H.trabalho, func(e):
		var g := Coleta.work_time(R, e[0], e[1], e[2])
		return null if igual(g, e[3]) else [e, g])
	lista("ferramentas (%d casos): lentidão, \"precisa de ferramenta melhor\" e chance de vir 2 iguais", H.ferr, func(e):
		var g := [Coleta.ferr_lenta(R, I, e[0], e[1]), Coleta.ferr_falta(R, I, e[0], e[1]), Coleta.chance_dobro(R, I, e[1], e[0], e[1], 0.05)]
		return null if igual(g, e.slice(2)) else [e, g])
	lista("chances de 1/2/3 e quantidade sorteada (%d níveis) iguais", H.qtd, func(e):
		var g := [Coleta.gather_chances(R, e[0]), Coleta.gather_qty(R, e[0], _sorteio(int(e[0]) * 13))]
		return null if igual(g, e.slice(1)) else [e, g])
	lista("cargas do ponto e tempo de volta (%d níveis) iguais", H.cargas, func(e):
		var c := Coleta.cargas_de(R, e[0])
		var g := [c, Coleta.carga_ms(c, _sorteio(int(e[0])))]
		return null if igual(g, e.slice(1)) else [e, g])
	lista("golpes de coleta com chance de dobro (%d sorteios) iguais", H.golpe, func(e):
		var g := Coleta.qtd_golpe(float(e[0]), _sorteio(int(e[1])))
		return null if igual(g, e[2]) else [e, g])
	var regs := {}
	for r in D.regions.regions:
		regs[r.id] = r
	lista("o que sai de cada ponto (%d casos: região × tipo × nível, peça da região e peça própria) igual ao HTML", H.no, func(e):
		var g := [Coleta.no_de(R, regs[e[0]], e[1], "NADA", e[2]), Coleta.no_de(R, regs[e[0]], e[1], e[3], e[2])]
		return null if igual(g, e.slice(4)) else [e, g])
	lista("recurso sorteado (%d casos) igual", H.recurso, func(e):
		var g = Coleta.sortear_recurso(R, e[0], e[1], _sorteio(int(e[2]))).name
		return null if g == e[3] else [e, g])
	var spots := {}
	for s in F.spots:
		spots[s.id] = s
	lista("PEIXE sorteado em %d lançadas (espécie, kg, nível, valor) igual ao HTML", H.peixe, func(e):
		var r := Coleta.roll_fish(F, spots[e[0]], e[1], _sorteio(int(e[2])))
		var g := {"fish": r.fish.id, "kg": r.kg, "lv": r.lv, "value": r.value}
		return null if igual(g, e[3]) else [e, g])
	lista("fazenda (%d plantas): semente de volta, ciclo e tempo de cada etapa iguais", H.semente, func(e):
		var cr: Dictionary = FA.crops[e[0]]
		var g := [Coleta.semente_volta(FA, cr, false, _sorteio(str(e[0]).length())), Coleta.semente_volta(FA, cr, true, _sorteio(str(e[0]).length() + 1)), Coleta.ciclo(cr), Coleta.etapa_ms(cr, false), Coleta.etapa_ms(cr, true)]
		return null if igual(g, e.slice(1)) else [e, g])
	lista("colheita (%d casos: quantidade e XP, inclusive estragada) igual", H.colheita, func(e):
		var cr: Dictionary = FA.crops[e[0]]
		var q := Coleta.qtd_colheita(R, FA, cr, e[1], e[2], _sorteio(str(e[0]).length() * 3 + int(e[1])))
		var g := [q, Coleta.xp_colheita(cr, q)]
		return null if igual(g, e.slice(3)) else [e, g])
	lista("XP para cada nível das profissões (%d casos) igual", H.xpProf, func(e):
		var g := Coleta.xp_prof_nivel(G, e[0], int(e[1]))
		return null if igual(g, e[2]) else [e, g])
	lista("somar XP de profissão (%d casos: subir 1 e vários níveis) igual", H.somaProf, func(e):
		var p := {"level": e[1], "xp": e[2]}
		var s := Coleta.somar_xp_prof(G, p, e[0], float(e[3]))
		return null if igual([s, p], e.slice(4)) else [e, [s, p]])
	lista("pacotes: distância, multiplicador e rota entre as cidades (%d pares) iguais", H.viagem, func(e):
		var g := RegrasPacotes.viagem(D, e[0], e[1])
		return null if igual(g, e[2]) else [e, g])
	var pac := {}
	for p in D.packages.packages:
		pac[p.get("id", p.name)] = p
	lista("pacotes: o ouro da entrega (%d casos) igual", H.valor, func(e):
		var g = RegrasPacotes.valor_ouro(D, pac[e[0]], e[1], e[2])
		return null if igual(g, e[3]) else [e, g])
	lista("destruir no Ferreiro: os materiais que voltam (%d equipamentos) iguais", H.destruir, func(e):
		var g := Regras.destruir(D, e[0])
		return null if igual(g, e[1]) else [e, g])
	lista("reforjar atributo: barra, quantidade e ouro (%d equipamentos) iguais", H.reforjar, func(e):
		var g := Regras.reforjar_custo(D, e[0])
		return null if igual(g, e[1]) else [e, g])
	lista("taxa do craft no Ferreiro (%d receitas) igual", H.taxa, func(e):
		var r = null
		for x in D.crafting.recipes.ferreiro:
			if x.id == e[0]:
				r = x
		var g := Regras.taxa_craft(D, r)
		return null if igual(g, e[1]) else [e, g])
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
