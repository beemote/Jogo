extends RefCounted
class_name RegrasMissoes
# REGRAS DAS MISSÕES E CONQUISTAS — portado de src/regras/missoes.js do HTML (o mesmo código no jogo e no servidor).
# O evento é { t: tipo, ...dados }.
#  • casa(o, t, d): quanto o evento soma no objetivo o (0 = não serve)
#  • estatistica(stats, t, d): soma os contadores da vida toda (usados pelas conquistas)
#  • CONTA_SERVIDOR: tipos de objetivo/contador que o servidor vê acontecer (ele mesmo conta e confere na entrega)
# CORREÇÃO sobre o HTML (30/10): em estatistica("matar") um comentário engolia o resto da linha — "mortes", "mortes:<família>", "elites",
# "elite:<nome>" e "mortes_mar" nunca contavam (23 conquistas travadas) e, sem o break, cada abate contava também como coleta.

const CONTA_SERVIDOR := ["matar", "chefe", "coletar", "pescar", "fazenda", "animal", "comprar", "vender", "craft", "pacote", "troca", "banco", "gema", "encantar",
	"pocao", "terreno", "barco", "falar", "regiao", "embarcar", "morrer", "destruir", "esfolar", "abater", "bolsa", "chegar"]

static func _fim(a: String, x) -> bool:   # alvo terminado em * = começa com
	return a.ends_with("*") and str(x if x != null else "").begins_with(a.left(-1))

static func casa(o: Dictionary, tipo: String, d: Dictionary) -> int:
	if o.get("t") != tipo:
		return 0
	var a = o.get("alvo")
	var n := int(d.get("qtd", 1)) if d.get("qtd") else 1
	if a == null or a == "*":
		return n
	a = str(a)
	match tipo:
		"matar":
			if a == "elite":
				return n if Combate._b(d.get("elite")) else 0
			if a.begins_with("familia:"):
				return n if d.get("familia") == a.substr(8) else 0
			if a.begins_with("nivel:"):
				return n if float(d.get("nivel", 0)) >= float(a.substr(6)) else 0
			return n if d.get("nome") == a or _fim(a, d.get("nome")) else 0
		"chefe":
			return 1 if d.get("alvo") == a else 0
		"coletar":
			return 1 if d.get("tipo") == a or d.get("item") == a else 0
		"pescar":
			return n if d.get("item") == a or d.get("raridade") == a else 0
		"fazenda":
			return n if d.get("acao") == a and (not o.get("crop") or o.crop == d.get("crop")) else 0
		"falar":
			return 1 if d.get("npc") == a or (a.begins_with("loja:") and d.get("loja") == a.substr(5)) else 0
		"regiao":
			return 1 if d.get("id") == a or (a.begins_with("cont:") and d.get("continente") == a.substr(5)) else 0
	var x = d.get("item") if d.get("item") else d.get("alvo")
	return n if d.get("item") == a or d.get("alvo") == a or _fim(a, x) else 0

# fila única por lado, na ordem de quests.json: a 1ª missão ANTES de q (do mesmo lado ou sem lado) ainda não entregue; {} = q pode ser aceita
static func anterior_pendente(lista: Array, q: Dictionary, lado, feita: Callable, tutorial = null) -> Dictionary:
	var meu := func(x) -> bool: return not (x.get("lado") and x.lado != lado) and (tutorial == null or visivel(x, tutorial))
	if not meu.call(q):
		return {}
	for x in lista:
		if x.id == q.id:
			return {}
		if meu.call(x) and not feita.call(x.id):
			return x
	return {}

# as missões do tutorial (publico "tutorial") são de quem nasceu numa classe inicial; as antigas (publico "antigo") dos personagens de antes
static func visivel(q, tutorial) -> bool:
	if not q is Dictionary:
		return true
	return Combate._b(tutorial) if q.get("publico") == "tutorial" else (not Combate._b(tutorial) if q.get("publico") == "antigo" else true)

static func requer_feito(lista: Array, r, tutorial, feita: Callable) -> bool:
	if feita.call(r):
		return true
	for y in lista:
		if y.id == r:
			return not visivel(y, tutorial)
	return false

static func acelera(lista: Array, aceitas: Array, tipo: String) -> float:
	var v := 1.0
	for id in aceitas:
		for q in lista:
			if q.id == id and q.get("acelera") is Dictionary:
				v = maxf(v, float(q.acelera.get(tipo, 1)))
	return v

# quanto da mochila serve para o objetivo o (0 = não vale para este tipo)
static func no_inventario(o: Dictionary, inv: Array, I: Dictionary, farm: Dictionary) -> int:
	var a = o.get("alvo")
	var RES := ["lumber", "mining", "herbs"]
	var conta := func(f: Callable) -> int:
		var s := 0
		for x in inv:
			if x is Dictionary and I.has(x.id) and f.call(x.id, I[x.id]):
				s += int(x.get("qty", 1))
		return s
	match str(o.get("t", "")):
		"coletar":
			if a == null or a == "*":
				return conta.call(func(_id, d): return d.get("kind") in RES and not d.get("use"))
			if a in RES:
				return conta.call(func(_id, d): return d.get("kind") == a and not d.get("use"))
			return conta.call(func(id, _d): return id == a) if I.has(a) else 0
		"pescar":
			return conta.call(func(id, _d): return id == a) if a and I.has(a) else 0
		"craft", "animal", "comprar":
			return conta.call(func(id, _d): return id == a) if a and a != "*" and I.has(a) else 0
		"fazenda":
			if not a in ["colher", "cortar"] or not o.get("crop"):
				return 0
			var h = farm.get("crops", {}).get(o.crop, {}).get("harvest")
			return conta.call(func(id, _d): return id == h) if h else 0
	return 0

static func estatistica(s: Dictionary, tipo: String, d: Dictionary) -> void:
	var n := int(d.get("qtd", 1)) if d.get("qtd") else 1
	var soma := func(k: String, v := 1) -> void: s[k] = int(s.get(k, 0)) + v
	match tipo:
		"matar":
			if d.get("nome"):
				if not s.get("best:%s" % d.nome):
					soma.call("bestiario", 1)
				soma.call("best:%s" % d.nome, n)
			soma.call("mortes", n)
			if d.get("familia"):
				soma.call("mortes:%s" % d.familia, n)
			if Combate._b(d.get("elite")):
				soma.call("elites", n)
				soma.call("elite:%s" % d.get("nome"), n)
			if Combate._b(d.get("naval")):
				soma.call("mortes_mar", n)
		"coletar":
			soma.call("coleta:%s" % d.get("tipo"), 1)
			soma.call("coletas", 1)
		"pescar":
			soma.call("peixes", n)
			if d.get("raridade"):
				soma.call("peixes:%s" % d.raridade, n)
			if d.get("kg") and float(d.kg) > float(s.get("peixe_kg", 0)):
				s.peixe_kg = roundf(float(d.kg) * 10) / 10
		"fazenda":
			soma.call("fazenda:%s" % d.get("acao"), n)
			if Combate._b(d.get("arvore")) and d.get("acao") == "plantar":
				soma.call("arvores", n)
		"comprar": soma.call("compras", n)
		"vender":
			soma.call("vendas", n)
			if d.get("bronze"):
				soma.call("bronze_vendas", int(d.bronze))
		"craft": soma.call("crafts", n)
		"pocao": soma.call("pocoes", 1)
		"pacote": soma.call("pacotes_entregues" if d.get("alvo") == "entregar" else "pacotes_feitos", n)
		"troca": soma.call("trocas", n)
		"banco": soma.call("depositos", 1)
		"barco":
			soma.call("barcos", 1)
			if d.get("alvo"):
				soma.call("barco:%s" % d.alvo, 1)
		"embarcar": soma.call("embarques", 1)
		"terreno": soma.call("terrenos", 1)
		"gema": soma.call("gemas", 1)
		"encantar": soma.call("encantamentos", 1)
		"morrer": soma.call("quedas", 1)
		"chefe":
			soma.call("chefes", 1)
			if d.get("alvo"):
				if not s.get("chefe:%s" % d.alvo):
					soma.call("chefes_diferentes", 1)
				soma.call("chefe:%s" % d.alvo, 1)
		"animal": soma.call("produtos_animais", n)
		"regiao":
			if d.get("id") and not s.get("regiao:%s" % d.id):
				s["regiao:%s" % d.id] = 1
				if not Combate._b(d.get("mar")):
					soma.call("regioes", 1)
			if d.get("continente") and not s.get("cont:%s" % d.continente):
				s["cont:%s" % d.continente] = 1
				soma.call("continentes", 1)
				soma.call("visitou:%s" % d.continente, 1)

static var _rx_srv := RegEx.create_from_string("^(regioes|regiao:|cont:|visitou:|continentes|bestiario|best:|quedas|chefes_diferentes|embarques|mortes|elites|elite:|mortes_mar|coleta:|coletas|peixes|peixe_kg|fazenda:|arvores|compras|vendas|bronze_vendas|crafts|pocoes|pacotes_|trocas|depositos|barcos|barco:|terrenos|gemas|encantamentos|chefes|chefe:|produtos_animais)")

static func chave_do_servidor(k) -> bool:   # contadores que o servidor conhece
	return _rx_srv.search(str(k if k != null else "")) != null
