extends RefCounted
class_name Regras
# REGRAS DOS ITENS — portado de src/regras/itens.js do HTML (o MESMO código no jogo e no servidor): sorteio de raridade e de atributos,
# mochila (cabe, por, tirar, mover), equipar e desequipar. D = os dados do jogo (Dados.tabelas: D.items, D.game, D.classes).
# rnd = Callable que devolve 0..1 (padrão: randf) — os testes passam um sorteio fixo para comparar com o HTML.
# O resto (forja, reforjar, destruir, taxa de craft, recursos) entra com a Etapa 6.

static func _r(rnd: Callable) -> float:
	return rnd.call() if rnd.is_valid() else randf()

static func item(D: Dictionary, id) -> Dictionary:
	var it = D.get("items", {}).get("items", {}).get(id)
	return it if it is Dictionary else {}

# ---- atributos sorteados (game.json → atributos / atributosItem)
static func attr_tipo(def: Dictionary) -> Dictionary:
	if def.get("grupo") == "armadura" or def.get("type") == "Escudo":
		return {"cat": "armadura", "pool": def.get("conjunto") if def.get("grupo") == "armadura" else "PESADO"}
	if def.get("grupo") == "acessorio":
		return {"cat": "acessorio", "pool": def.get("conjunto") if def.get("conjunto") else "CONTROLE"}
	if def.get("slot") == "arma" or def.get("slot") == "offhand":
		return {"cat": "arma", "pool": "armaMagica" if def.get("stats", {}).get("mag") else "armaFisica"}
	if def.get("slot") in ["colar", "brinco1", "anel1", "capa"]:
		return {"cat": "acessorio", "pool": "CONTROLE"}
	return {"cat": "armadura", "pool": "MEDIO"}

# ESPAÇOS DA MOCHILA E DO COFRE (dono 30/10, HTML 8.437): começa com game.json → inventory/bank.slots, compra 1 por vez até .max; o k-ésimo
# espaço a mais custa compra.primeiro + (k − 1) × compra.aumento. { custo, novo } ou { erro }
static func espaco_custo(D: Dictionary, onde: String, atual: int) -> Dictionary:
	var C: Dictionary = D.get("game", {}).get("bank" if onde == "cofre" else "inventory", {})
	var base := int(C.get("slots", 30))
	var mx := int(C.get("max", 60))
	var P: Dictionary = C.get("compra", {})
	if atual >= mx:
		return {"erro": "%s já está no máximo (%d espaços)." % ["O cofre" if onde == "cofre" else "A mochila", mx]}
	var k := maxi(1, atual - base + 1)
	return {"custo": maxi(0, roundi(float(P.get("primeiro", 1)) + (k - 1) * float(P.get("aumento", 1)))), "novo": atual + 1}

# quem tinha a mochila/cofre grande: junta os itens no começo e corta os espaços vazios até o tamanho novo (nunca tira item)
static func encolher_espacos(lista: Array, base: int) -> Array:
	var itens := lista.filter(func(s): return s != null)
	var out := itens.duplicate()
	for i in maxi(0, maxi(base, itens.size()) - itens.size()):
		out.append(null)
	return out

# linha de conjunto (Resiliência/Tenacidade/Bravura) com valorAtual: true em game.json → atributos vale o número ATUAL de lá
# (dono 30/10, 8.424: muda também para os itens que já existem)
static func attr_linha_v(D: Dictionary, l: Dictionary, def) -> float:
	if l.get("conj") and def is Dictionary and not def.is_empty() and D.get("game", {}).get("atributos", {}).get(l.get("k"), {}).get("valorAtual") == true:
		return attr_valor(D, l.k, def.get("level", 1))
	return float(l.get("v", 0))

static func attr_valor(D: Dictionary, k, nivel) -> float:
	var a = D.get("game", {}).get("atributos", {}).get(k)
	if not a is Dictionary:
		return 0.0
	var L := maxf(1, float(nivel) if nivel else 1.0)
	return roundf((float(a.v1) + (float(a.v60) - float(a.v1)) * (L - 1) / 59.0) * 10000) / 10000

static func attr_sortear(D: Dictionary, def: Dictionary, excluir := [], rnd := Callable()) -> Variant:
	var AI: Dictionary = D.get("game", {}).get("atributosItem", {})
	var pool: Dictionary = AI.get("pools", {}).get(attr_tipo(def).pool, {})
	var dist: bool = def.get("type") in AI.get("distancia", [])
	var CA: Array = AI.get("classeAtributos", {}).get(def.get("class", ""), [])
	var ops := []
	for k in pool:
		var kk: String = ("distancia" if dist else "corpoACorpo") if k == "combate" else k
		if not kk in excluir and (kk != "classe" or CA.size()):
			ops.append([kk, float(pool[k])])
	if ops.is_empty():
		return null
	var tot := 0.0
	for o in ops:
		tot += o[1]
	var r := _r(rnd) * tot
	var k: String = ops[-1][0]
	for o in ops:
		r -= o[1]
		if r < 0:
			k = o[0]
			break
	var l := {"k": k, "v": attr_valor(D, k, def.get("level"))}
	if k == "classe":
		l.c = CA[int(floor(_r(rnd) * CA.size()))]
	return l

static func garantir_attrs(D: Dictionary, id, meta, rnd := Callable()) -> Dictionary:
	var def := item(D, id)
	var AI = D.get("game", {}).get("atributosItem")
	meta = meta if meta is Dictionary else {}
	if def.is_empty() or def.get("use") != "equip" or def.get("ferramenta") or not AI is Dictionary:
		return meta
	if meta.get("attrs") is Array:
		var cj0 = AI.get("conjunto", {}).get(attr_tipo(def).cat, {}).get("pvp" if def.get("pvp") else "pve") if str(meta.get("rarity", def.get("rarity", "Comum"))) != "Comum" else null
		if cj0 and not meta.attrs.any(func(a): return a.get("conj")):
			meta.attrs.append({"k": cj0, "v": attr_valor(D, cj0, def.get("level")), "conj": true})
		return meta
	if not meta.get("rarity"):
		meta.rarity = def.get("rarity", "Comum")
	var attrs := []
	for i in int(AI.get("porRaridade", {}).get(meta.rarity, 1)):
		var l = attr_sortear(D, def, attrs.map(func(a): return a.k), rnd)
		if l != null:
			attrs.append(l)
	if meta.rarity != "Comum":
		var cj = AI.get("conjunto", {}).get(attr_tipo(def).cat, {}).get("pvp" if def.get("pvp") else "pve")
		if cj:
			attrs.append({"k": cj, "v": attr_valor(D, cj, def.get("level")), "conj": true})
	meta.attrs = attrs
	return meta

# ---- raridade (items.json → raridade)
static func roll_raridade(D: Dictionary, modo := "drop", mult := 1.0, rnd := Callable()) -> String:
	var R = D.get("items", {}).get("raridade")
	if not R is Dictionary:
		return "Comum"
	var div := 1.0 if R.get("porItem") else (float(R.get("dropArma", 1)) if modo == "drop" else 1.0)
	var T: Dictionary = R.get("porItem") if R.get("porItem") else R.get("porAcao", {})
	var r := _r(rnd)
	var ordem: Array = R.get("ordem", []).duplicate()
	ordem.reverse()
	for nome in ordem:
		var p := float(T.get(nome, 0)) * mult / div
		if nome != "Comum" and r < p:
			return nome
		r -= p
	return "Comum"

static func encaixes(D: Dictionary, meta) -> int:
	return int(D.get("game", {}).get("gemas", {}).get("encaixes", {}).get(meta.get("rarity", "Comum") if meta is Dictionary else "Comum", 0))

# ---- mochila (item com atributos/meta não empilha)
static func contar(inv: Array, id) -> int:
	var n := 0
	for s in inv:
		if s is Dictionary and s.get("id") == id:
			n += int(s.get("qty", 1))
	return n

static func tirar(inv: Array, id, q: int) -> bool:
	if contar(inv, id) < q:
		return false
	var left := q
	for i in inv.size():
		if left <= 0:
			break
		var s = inv[i]
		if s is Dictionary and s.get("id") == id:
			var t := mini(int(s.get("qty", 1)), left)
			s.qty = int(s.get("qty", 1)) - t
			left -= t
			if s.qty <= 0:
				inv[i] = null
	return true

static func _pilha(D: Dictionary, id, meta) -> int:
	return 1 if meta != null else maxi(1, int(item(D, id).get("stack", 1)))

static func cabe(D: Dictionary, inv: Array, id, q: int, meta = null) -> bool:
	var st := _pilha(D, id, meta)
	var n := q
	if meta == null:
		for s in inv:
			if n > 0 and s is Dictionary and s.get("id") == id and s.get("meta") == null:
				n -= maxi(0, st - int(s.get("qty", 1)))
	for s in inv:
		if n > 0 and s == null:
			n -= st
	return n <= 0

# põe na mochila; devolve quantos couberam
static func por(D: Dictionary, inv: Array, id, q: int, meta = null) -> int:
	var st := _pilha(D, id, meta)
	var n := q
	if meta == null:
		for s in inv:
			if n > 0 and s is Dictionary and s.get("id") == id and s.get("meta") == null and int(s.get("qty", 1)) < st:
				var a := mini(st - int(s.get("qty", 1)), n)
				s.qty = int(s.get("qty", 1)) + a
				n -= a
	for i in inv.size():
		if n <= 0:
			break
		if inv[i] == null:
			var a := mini(st, n)
			inv[i] = {"id": id, "qty": 1, "meta": meta.duplicate(true)} if meta != null else {"id": id, "qty": a}
			n -= a
	return q - n

static func mover(D: Dictionary, inv: Array, de: int, para: int) -> String:
	if de == para or de < 0 or para < 0 or de >= inv.size() or para >= inv.size() or inv[de] == null:
		return "espaço inválido"
	var a: Dictionary = inv[de]
	var b = inv[para]
	var st := maxi(1, int(item(D, a.id).get("stack", 1)))
	if b is Dictionary and b.id == a.id and a.get("meta") == null and b.get("meta") == null and int(b.get("qty", 1)) < st:
		var t := mini(st - int(b.get("qty", 1)), int(a.get("qty", 1)))
		b.qty = int(b.get("qty", 1)) + t
		a.qty = int(a.get("qty", 1)) - t
		if a.qty <= 0:
			inv[de] = null
		return ""
	inv[de] = b
	inv[para] = a
	return ""

# ---- equipar / tirar (devolve o erro em texto ou "")
static func equipar(D: Dictionary, ch: Dictionary, id, i = null) -> String:
	var it := item(D, id)
	if it.is_empty() or it.get("use") != "equip":
		return "não é equipável"
	if not it.get("ferramenta") and int(ch.get("level", 1)) < int(it.get("level", 1)):
		return "precisa do nível %d" % int(it.get("level", 1))
	if it.get("class") and not Classes.pode_usar(D, ch.get("classId"), it.class):
		return "é de outra classe (%s)" % Classes.cls(D, it.class).get("name", it.class)
	if not ch.get("inventory") is Array:
		ch.inventory = []
	var inv: Array = ch.inventory
	if i == null or i >= inv.size() or not inv[i] is Dictionary or inv[i].get("id") != id:
		i = -1
		for k in inv.size():
			if inv[k] is Dictionary and inv[k].get("id") == id:
				i = k
				break
	if i < 0:
		return "item não encontrado"
	var meta = inv[i].get("meta")
	if int(inv[i].get("qty", 1)) > 1:
		inv[i].qty = int(inv[i].qty) - 1
	else:
		inv[i] = null
	if not ch.get("equipment") is Dictionary:
		ch.equipment = {}
	if not ch.get("equipMeta") is Dictionary:
		ch.equipMeta = {}
	var slot: String = it.slot
	var old = ch.equipment.get(slot)
	var old_meta = ch.equipMeta.get(slot)
	ch.equipment[slot] = id
	ch.equipMeta[slot] = meta
	if old and por(D, inv, old, 1, old_meta) < 1:
		ch.equipment[slot] = old
		ch.equipMeta[slot] = old_meta
		por(D, inv, id, 1, meta)
		return "inventário cheio"
	return ""

static func desequipar(D: Dictionary, ch: Dictionary, slot: String) -> String:
	var id = ch.get("equipment", {}).get(slot)
	if not id:
		return "nada equipado aí"
	if not ch.get("inventory") is Array:
		ch.inventory = []
	if por(D, ch.inventory, id, 1, ch.get("equipMeta", {}).get(slot)) < 1:
		return "inventário cheio"
	ch.equipment[slot] = null
	if ch.get("equipMeta") is Dictionary:
		ch.equipMeta.erase(slot)
	return ""

# ---- CRAFT (Etapa 6): receitas em evolução, destruir, reforjar, taxa de ouro e martelo — itens.js do HTML
# a versão PvP do item também serve na receita (gasta primeiro a cópia mais simples)
static func equivalentes(D: Dictionary, id) -> Array:
	var v := item(D, id)
	return [id, v.pvpId] if v.get("pvpId") else [id]

static func contar_need(D: Dictionary, inv: Array, id) -> int:
	var n := 0
	for x in equivalentes(D, id):
		n += contar(inv, x)
	return n

static func tirar_need(D: Dictionary, inv: Array, id, q: int) -> bool:
	var ids := equivalentes(D, id)
	if item(D, id).get("use") != "equip":
		return tirar(inv, id, q)
	if contar_need(D, inv, id) < q:
		return false
	var ordem: Array = D.get("items", {}).get("raridade", {}).get("ordem", ["Comum", "Incomum", "Raro", "Épico", "Heroico"])
	var peso := func(s: Dictionary) -> float:
		var m = s.get("meta")
		var r := str(m.get("rarity")) if m is Dictionary and m.get("rarity") else str(item(D, s.id).get("rarity", "Comum"))
		var g: int = (m.get("gemas", []) if m is Dictionary else []).filter(func(x): return x).size()
		return maxf(0, ordem.find(r)) * 100 + g * 10 + (5 if m is Dictionary and m.get("encant") else 0) + (0 if s.id == id else 1)
	var vagas := []
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].id in ids:
			vagas.append([inv[i], i])
	vagas.sort_custom(func(a, b): return peso.call(a[0]) < peso.call(b[0]))
	var left := q
	for v in vagas:
		if left <= 0:
			break
		var s: Dictionary = v[0]
		var t := mini(int(s.get("qty", 1)), left)
		s.qty = int(s.get("qty", 1)) - t
		left -= t
		if s.qty <= 0:
			inv[v[1]] = null
	return true

# destruir no Ferreiro: 20% dos materiais da receita que faz o item (game.json → destruir) → { receita, itens: { id: qtd } } ou {}
static func destruir(D: Dictionary, id) -> Dictionary:
	var CF = D.get("game", {}).get("destruir")
	if not CF is Dictionary:
		return {}
	var I: Dictionary = D.items.items
	var pct := float(CF.get("pct", 0.2))
	var r = null
	for lista in D.get("crafting", {}).get("recipes", {}).values():
		for x in lista if lista is Array else []:
			if x is Dictionary and (x.get("out") == id or I.get(x.get("out"), {}).get("pvpId") == id) and x.get("armaPlano"):
				r = x
				break
		if r != null:
			break
	if r == null:
		return {}
	var mats := []
	for m in r.get("need", {}):
		if I.has(m) and I[m].get("use") != "equip":
			mats.append([m, int(r.need[m])])
	if mats.is_empty():
		return {}
	var itens := {}
	for e in mats:
		var v := int(floor(e[1] * pct + 1e-9))
		if v > 0:
			itens[e[0]] = v
	if CF.get("minimoUm", true) != false and itens.is_empty():
		mats.sort_custom(func(a, b): return a[1] > b[1])
		itens[mats[0][0]] = 1
	return {"receita": r.id, "itens": itens}

static func reforjar_custo(D: Dictionary, id) -> Dictionary:
	var L := int(item(D, id).get("level", 1))
	var RF: Dictionary = D.game.atributosItem.reforjar
	var nv := 1
	for k in RF.barras:
		if int(k) <= L and int(k) > nv:
			nv = int(k)
	return {"barra": RF.barras[str(nv)], "qtd": int(RF.qtdBarras), "bronze": maxi(1, roundi(L * float(RF.bronzePorNivel)))}

static func taxa_craft(D: Dictionary, r: Dictionary) -> int:
	var T = D.get("game", {}).get("taxaCraft")
	if not T is Dictionary or not r.get("armaPlano"):
		return 0
	return maxi(0, roundi(float(T.get("fator", 0)) * pow(float(r.get("nivel", r.get("nivelCraft", 1))), float(T.get("expoente", 2)))))

# martelo de crafting (game.json → martelo): "" = pode
static func martelo_falta(D: Dictionary, ch: Dictionary, r: Dictionary) -> String:
	var M = D.get("game", {}).get("martelo")
	if not M is Dictionary or not M.get("exigido") or not r.get("armaPlano"):
		return ""
	var N: Array = M.get("niveis", [1])
	var nivel_de := func(lv) -> int: return maxi(0, N.filter(func(n): return float(n) <= float(lv if lv else 1)).size() - 1)
	var need := maxi(0, nivel_de.call(r.get("nivelCraft", r.get("nivel"))) - int(M.get("folgaNiveis", 1)))
	var id = ch.get("equipment", {}).get("martelo") if ch.get("equipment") is Dictionary else null
	var def := item(D, id) if id else {}
	if def.is_empty() or def.get("ferramenta") != "MARTELO":
		return "Equipe um martelo (Nv %d ou melhor) para craftar." % int(N[need])
	return "Precisa de um martelo Nv %d ou melhor (o seu: Nv %d)." % [int(N[need]), int(def.get("level", 1))] if int(def.get("tier", 0)) < need else ""
