extends RefCounted
class_name ServicosServidor
# SERVIÇOS DOS NPCs NO SERVIDOR (server/src/servicos.js do HTML, S2 parte 2: "nada fica no celular do cliente, tudo fica no servidor"):
# produzir numa estação (Ferreiro/forja, Carpintaria, Vidraria, Tecelagem, Estaleiro, Caldeirão — crafting.json), Fornalha (barras, pós,
# tábuas), gemas e encantamentos, Trocador de materiais, destruir, reforjar atributo, engastar gema / encantar, pacotes (produzir,
# retirar, entregar pela distância), montaria, expandir o cofre do banco, revelar atributos, Teleportador de região, bênção do padre e
# os serviços pagos (curar, consertar). Tudo com os dados do jogo e as regras de comum/regras/ (Regras, Combate, RegrasPacotes, Coleta):
# o servidor confere materiais, ouro, nível e espaço, sorteia raridade e atributos e muda o personagem de uma vez só — trabalha numa
# CÓPIA e só troca se deu certo (como o mexer do HTML: se algo falhar no meio, nada muda). XP da profissão ao produzir, dado aqui.

const PRODUTOS := ["ITM_OVO_v01", "ITM_LA_v01", "ITM_LEITE_v01", "ITM_CARNE_v01", "ITM_COURO_v01", "ITM_PENA_v01"]
var itens: ItensServidor
var lojas: LojasServidor
var vida: Vida
var seg: Seguranca

func _init(i: ItensServidor, l: LojasServidor, v: Vida, s: Seguranca) -> void:
	itens = i
	lojas = l
	vida = v
	seg = s

static func D() -> Dictionary:
	return Dados.tabelas

static func I() -> Dictionary:
	return D().items.items

static func shop_de(id, chave := "") -> Variant:
	var s = D().items.get("shops", {}).get(str(id))
	if not s is Dictionary:
		return "NPC desconhecido."
	if chave != "" and not s.get(chave):
		return "Esse NPC não faz isso."
	return s

static func pagar(c: Dictionary, v: int) -> String:
	var b := int(c.get("currency", {}).get("bronze", 0))
	if b < v:
		return "Dinheiro insuficiente."
	c.currency.bronze = b - v
	return ""

static func tem_tudo(c: Dictionary, need: Dictionary) -> String:
	for m in need:
		var tem := Regras.contar_need(D(), c.inventory, m)
		if tem < int(need[m]):
			return "Faltam %d %s%s." % [int(need[m]) - tem, I().get(m, {}).get("name", m), " (na mochila, não equipado)" if I().get(m, {}).get("use") == "equip" else ""]
	return ""

static func consumir(c: Dictionary, need: Dictionary) -> String:
	for m in need:
		if not Regras.tirar_need(D(), c.inventory, m, int(need[m])):
			return "Falta %s." % I().get(m, {}).get("name", m)
	return ""

# dá o item (equipamento ganha raridade/atributos AQUI); devolve o meta, ou {"erro"} se não couber
static func dar(c: Dictionary, id, q := 1, meta = null) -> Variant:
	var def := Regras.item(D(), id)
	if def.get("use") == "equip" and not def.get("ferramenta") and int(def.get("stack", 1)) == 1:
		meta = Regras.garantir_attrs(D(), id, meta)
	if not Regras.cabe(D(), c.inventory, id, q, meta):
		return {"erro": "Inventário cheio."}
	Regras.por(D(), c.inventory, id, q, meta)
	return meta

# "eq:<slot>" (equipado) ou "inv:<i>" (mochila) → { id, meta } ou { erro }
static func item_ref(c: Dictionary, ref) -> Dictionary:
	var p := str(ref).split(":")
	if p.size() < 2:
		return {"erro": "Item não encontrado."}
	if p[0] == "eq":
		var id = c.get("equipment", {}).get(p[1])
		if not id:
			return {"erro": "Nada equipado aí."}
		if not c.get("equipMeta") is Dictionary:
			c.equipMeta = {}
		c.equipMeta[p[1]] = Regras.garantir_attrs(D(), id, c.equipMeta.get(p[1]))
		return {"id": id, "meta": c.equipMeta[p[1]]}
	var i := int(p[1])
	if p[0] != "inv" or i < 0 or i >= c.inventory.size() or not c.inventory[i] is Dictionary:
		return {"erro": "Item não encontrado."}
	var s: Dictionary = c.inventory[i]
	if I().get(s.id, {}).get("use") == "equip":
		s.meta = Regras.garantir_attrs(D(), s.id, s.get("meta"))
	return {"id": s.id, "meta": s.get("meta")}

static func insumo(id) -> bool:
	var d = I().get(id)
	return d is Dictionary and (d.get("kind") != null or D().get("farm", {}).get("crops", {}).values().any(func(c): return c.get("harvest") == id) or id in PRODUTOS)

# ---------------------------------------------------------------- o pedido (na cópia; só troca se deu certo)
func tratar(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	var longe := lojas.longe_do_npc(cx) if str(m.get("t")) != "npc:teleRegiao" else ""
	if longe != "":
		return {"erro": longe}
	var c: Dictionary = cx.ch.duplicate(true)
	CombateServidor.garantir_mochila(c)
	var f := Callable(self, "_" + str(m.get("t", "")).replace(":", "_"))
	if not f.is_valid():
		return {"erro": "Pedido desconhecido."}
	var r: Dictionary = f.call(m, c, cx)
	if r.has("erro"):
		return r
	if r.get("xpProf") is Dictionary and float(r.xpProf.v) > 0:   # XP da profissão ao produzir
		r.prof = Coleta.dar_xp_prof(c, r.xpProf.prof, float(r.xpProf.v), D().game)
		r.erase("xpProf")
	cx.ch = c
	r.ok = true
	itens.avisar(cx)
	return r

# ---- produzir numa estação (crafting.json → recipes.<estação>): receitas simples e a forja do plano (raridade + PvE/PvP)
func _npc_produzir(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "craft")
	if shop is String:
		return {"erro": shop}
	var r = null
	for x in D().get("crafting", {}).get("recipes", {}).get(shop.craft, []):
		if x.get("id") == m.get("receita"):
			r = x
	if r == null:
		return {"erro": "Receita não encontrada."}
	if r.get("guardado"):
		return {"erro": "Essa receita não é mais feita."}
	var out := Regras.item(D(), r.out)
	if out.is_empty():
		return {"erro": "Item da receita não existe."}
	if not r.get("armaPlano"):
		var pl := int(c.get("professions", {}).get(r.get("profissao", ""), {}).get("level", 1)) if c.get("professions") is Dictionary else 1
		if r.get("nivelCraft") and pl < int(r.nivelCraft):
			return {"erro": "Precisa de %s nível %d (você: %d)." % ["Cozinheiro" if r.get("profissao") == "cozinheiro" else str(r.get("profissao")), int(r.nivelCraft), pl]}
		if r.get("nivelPers") and int(c.get("level", 1)) < int(r.nivelPers):
			return {"erro": "Precisa do nível %d (você: %d)." % [int(r.nivelPers), int(c.get("level", 1))]}
		var e := tem_tudo(c, r.need)
		if e != "":
			return {"erro": e}
		var tx := int(r.get("bronze", 0))
		if tx > int(c.currency.get("bronze", 0)):
			return {"erro": "Custa %d de ouro (você tem %d)." % [tx, int(c.currency.get("bronze", 0))]}
		if tx:
			pagar(c, tx)
		consumir(c, r.need)
		var dm = dar(c, r.out, int(r.get("qty", 1)))
		if dm is Dictionary and dm.has("erro"):
			return dm
		return {"out": r.out, "qtd": int(r.get("qty", 1)), "xpProf": {"prof": r.get("profissao"), "v": float(r.get("xp", 0))}}
	var flv := int(c.get("professions", {}).get("ferreiro", {}).get("level", 1)) if c.get("professions") is Dictionary else 1
	var nc := int(r.get("nivelCraft", 1))
	if flv < nc:
		return {"erro": "Precisa do Ferreiro nível %d (você: %d)." % [nc, flv]}
	var mf := Regras.martelo_falta(D(), c, r)
	if mf != "":
		return {"erro": mf}
	var e2 := tem_tudo(c, r.need)
	if e2 != "":
		return {"erro": e2}
	if not c.inventory.any(func(x): return x == null):
		return {"erro": "Inventário cheio."}
	var desc := 0.0
	for b in c.get("buffsServidor", []) if c.get("buffsServidor") is Array else []:
		if b.get("bonus") == "taxa" and int(b.get("until", 0)) > int(Time.get_unix_time_from_system() * 1000):
			desc += float(b.get("value", 0))
	var tx2 := roundi(Regras.taxa_craft(D(), r) * (1 - minf(0.5, desc)))
	if tx2 > int(c.currency.get("bronze", 0)):
		return {"erro": "Taxa do craft: %d de ouro (você tem %d)." % [tx2, int(c.currency.get("bronze", 0))]}
	if tx2:
		pagar(c, tx2)
	consumir(c, r.need)
	var bonus := minf(3, 1 + maxf(0, flv - nc) * 0.05)
	var id = out.pvpId if out.get("pvpId") and randf() < float(out.get("chancePvp", 0.5)) else r.out
	var meta = null if out.get("ferramenta") else {"rarity": Regras.roll_raridade(D(), "craft", bonus)}
	var m2 = dar(c, id, 1, meta)
	if m2 is Dictionary and m2.has("erro"):
		return m2
	return {"out": id, "qtd": 1, "rarity": m2.get("rarity") if m2 is Dictionary else null, "xpProf": {"prof": r.get("profissao"), "v": float(r.get("xp", 0))}}

# ---- Ferreiro: destruir um equipamento da mochila → 20% dos materiais da receita
func _npc_destruir(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"))
	if shop is String:
		return {"erro": shop}
	var CF = D().game.get("destruir")
	if not CF is Dictionary or not m.get("loja") in CF.get("lojas", []):
		return {"erro": "Esse NPC não destrói itens."}
	var p := str(m.get("ref", "")).split(":")
	if p.size() < 2 or p[0] != "inv":
		return {"erro": "Tire o item do corpo e destrua pela mochila."}
	var i := int(p[1])
	if i < 0 or i >= c.inventory.size() or not c.inventory[i] is Dictionary:
		return {"erro": "Item não encontrado."}
	var s: Dictionary = c.inventory[i]
	var dv := Regras.destruir(D(), s.id)
	if dv.is_empty():
		return {"erro": "Esse item não tem receita no Ferreiro: não dá para destruir."}
	c.inventory[i] = null
	for id in dv.itens:
		if not Regras.cabe(D(), c.inventory, id, int(dv.itens[id])):
			return {"erro": "Mochila cheia: libere espaço para os materiais."}
	for id in dv.itens:
		Regras.por(D(), c.inventory, id, int(dv.itens[id]))
	return {"item": s.id, "rarity": s.get("meta", {}).get("rarity") if s.get("meta") is Dictionary else null, "devolve": dv.itens}

# ---- Fornalha: recipes.fundicao do tipo da loja
func _npc_fundir(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "fundir")
	if shop is String:
		return {"erro": shop}
	var FA = D().game.get("fornalhaAbas")
	var pode := func(t) -> bool: return t == shop.fundir or (FA is Dictionary and FA.get("todas") and not shop.get("fundirSo") and FA.get("abas", []).any(func(a): return a.get("tipo") == t))
	var r = null
	for x in D().get("crafting", {}).get("recipes", {}).get("fundicao", []):
		if x.get("id") == m.get("receita") and pode.call(x.get("tipo", "minerio")):
			r = x
	if r == null:
		return {"erro": "Receita não encontrada."}
	var pl := int(c.get("professions", {}).get(r.get("profissao", ""), {}).get("level", 1))   # dono 30/10 (8.425): a fundição pede o nível da profissão (crafting.json → fundicao.nivelCraft)
	if r.get("nivelCraft") and pl < int(r.nivelCraft):
		var NP := {"ferreiro": "Ferreiro", "carpinteiro": "Carpinteiro", "alquimista": "Alquimista", "coureiro": "Coureiro", "cozinheiro": "Cozinheiro"}
		return {"erro": "Precisa do %s nível %d (você: %d)." % [NP.get(r.get("profissao"), str(r.get("profissao"))), int(r.nivelCraft), pl]}
	var ings: Array = r.need.keys()
	var mx := 999999
	for id in ings:
		mx = mini(mx, Regras.contar(c.inventory, id) / int(r.need[id]))
	var vezes := mx if str(m.get("vezes")) == "todos" else mini(mx, maxi(1, int(m.get("vezes", 1))))
	if vezes <= 0:
		for id in ings:
			if Regras.contar(c.inventory, id) < int(r.need[id]):
				return {"erro": "Faltam %d %s." % [int(r.need[id]) - Regras.contar(c.inventory, id), I().get(id, {}).get("name", id)]}
	var feitas := 0
	while feitas < vezes:
		if not Regras.cabe(D(), c.inventory, r.out, int(r.get("qty", 1))):
			if feitas == 0:
				return {"erro": "Inventário cheio."}
			break
		for id in ings:
			Regras.tirar(c.inventory, id, int(r.need[id]))
		Regras.por(D(), c.inventory, r.out, int(r.get("qty", 1)))
		feitas += 1
	return {"out": r.out, "qtd": feitas * int(r.get("qty", 1)), "vezes": feitas, "xpProf": {"prof": r.get("profissao"), "v": float(r.get("xp", 5)) * feitas}}

# ---- Vidraria: gema / encantamento (game.json → gemas.receitas)
func _npc_joia(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "gemas")
	if shop is String:
		return {"erro": shop}
	var r = null
	for x in D().game.get("gemas", {}).get("receitas", []):
		if x.get("out") == m.get("out"):
			r = x
	if r == null:
		return {"erro": "Receita não encontrada."}
	var e := tem_tudo(c, r.need)
	if e != "":
		return {"erro": e}
	var p := pagar(c, int(r.get("bronze", 0)))
	if p != "":
		return {"erro": p}
	consumir(c, r.need)
	var dm = dar(c, r.out, 1)
	if dm is Dictionary and dm.has("erro"):
		return dm
	return {"out": r.out, "qtd": 1}

# ---- Trocador: material de Aerith ⇄ Karun do mesmo nível, 1 por 1
func _npc_trocar(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "troca")
	if shop is String:
		return {"erro": shop}
	var pares: Array = D().game.get("trocaMateriais", {}).get("pares", [])
	var k := int(m.get("par", -1))
	if k < 0 or k >= pares.size():
		return {"erro": "Troca desconhecida."}
	var p: Dictionary = pares[k]
	var de = p.karun if str(m.get("dir")) == "ka" else p.aerith
	var para = p.aerith if str(m.get("dir")) == "ka" else p.karun
	var tem := Regras.contar(c.inventory, de)
	var n := tem if str(m.get("n")) == "todos" else mini(tem, maxi(1, int(m.get("n", 1))))
	if n <= 0:
		return {"erro": "Você não tem %s." % I().get(de, {}).get("name", de)}
	Regras.tirar(c.inventory, de, n)
	if not Regras.cabe(D(), c.inventory, para, n):
		return {"erro": "Mochila cheia: libere espaço para receber o material."}
	Regras.por(D(), c.inventory, para, n)
	return {"de": de, "para": para, "qtd": n}

# ---- Ferreiro: reforjar 1 atributo (barras + ouro); o novo é sorteado aqui
func _npc_reforjar(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"))
	if shop is String:
		return {"erro": shop}
	var ir := item_ref(c, m.get("ref"))
	if ir.has("erro"):
		return ir
	var def := Regras.item(D(), ir.id)
	var meta = ir.meta
	var idx := int(m.get("idx", -1))
	if def.is_empty() or not meta is Dictionary or idx < 0 or idx >= meta.get("attrs", []).size() or meta.attrs[idx].get("conj"):
		return {"erro": "Essa linha não pode ser reforjada."}
	var custo := Regras.reforjar_custo(D(), ir.id)
	if Regras.contar(c.inventory, custo.barra) < int(custo.qtd):
		return {"erro": "Faltam %d %s." % [int(custo.qtd) - Regras.contar(c.inventory, custo.barra), I().get(custo.barra, {}).get("name", "barras")]}
	var nova = Regras.attr_sortear(D(), def, meta.attrs.map(func(a): return a.k))
	if nova == null:
		return {"erro": "Não há outro atributo para sortear."}
	var p := pagar(c, int(custo.bronze))
	if p != "":
		return {"erro": p}
	Regras.tirar(c.inventory, custo.barra, int(custo.qtd))
	var antes = meta.attrs[idx]
	meta.attrs[idx] = nova
	return {"antes": antes, "nova": nova}

# ---- Vidraria: engastar gema (encaixes pela raridade) e encantar (1 por item; o novo tira o antigo)
func _npc_engastar(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "gemas")
	if shop is String:
		return {"erro": shop}
	var ir := item_ref(c, m.get("ref"))
	if ir.has("erro"):
		return ir
	var meta = ir.meta
	var g := Regras.item(D(), m.get("gema"))
	var n := Regras.encaixes(D(), meta)
	var idx := int(m.get("idx", -1))
	if not g.get("gema"):
		return {"erro": "Isso não é uma gema."}
	if n == 0:
		return {"erro": "Este item não tem encaixe (só Raro, Épico e Heroico)."}
	if idx < 0 or idx >= n:
		return {"erro": "Encaixe inválido."}
	if not Regras.tirar(c.inventory, m.gema, 1):
		return {"erro": "Você não tem essa gema."}
	var gs := []
	for i in n:
		gs.append(meta.get("gemas", [])[i] if i < meta.get("gemas", []).size() else null)
	gs[idx] = m.gema
	meta.gemas = gs
	return {}

func _npc_encantarItem(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "gemas")
	if shop is String:
		return {"erro": shop}
	var ir := item_ref(c, m.get("ref"))
	if ir.has("erro"):
		return ir
	if not Regras.item(D(), m.get("enc")).get("encant"):
		return {"erro": "Isso não é um encantamento."}
	if not ir.meta is Dictionary:
		return {"erro": "Só equipamento recebe encantamento."}
	if not Regras.tirar(c.inventory, m.enc, 1):
		return {"erro": "Você não tem esse encantamento."}
	ir.meta.encant = m.enc
	return {}

# ---- Pacotes: produzir (insumos + taxa), retirar quando pronto, entregar em outra cidade (paga pela distância)
# a cidade onde o jogador está (a mais perto da posição que o servidor conhece). CORREÇÃO sobre o HTML: lá a região vinha do aparelho
# (dava para dizer a cidade mais longe e ganhar mais ouro na entrega); aqui o servidor descobre. Administrador sem posição: a do pedido.
static func cidade_aqui(cx: Dictionary, m: Dictionary) -> String:
	var p = cx.get("ultMundo")
	if not p is Dictionary:
		return str(m.get("regiao", "")) if cx.get("conta", {}).get("admin", false) else ""
	var t := Vector2(float(p.x), float(p.y)) / 32.0
	var melhor := ""
	var md := 1e18
	var towns: Dictionary = D().get("world", {}).get("net", {}).get("towns", {})
	for rid in towns:
		var d := Vector2(float(towns[rid][0]), float(towns[rid][1])).distance_to(t)
		if d < md:
			md = d
			melhor = rid
	return melhor

static func _pacote(id) -> Dictionary:
	for p in D().get("packages", {}).get("packages", []):
		if p.get("id") == id:
			return p
	return {}

func _npc_pacoteProduzir(m: Dictionary, c: Dictionary, cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "packages")
	if shop is String:
		return {"erro": shop}
	var p := _pacote(m.get("pkg"))
	if p.is_empty():
		return {"erro": "Pacote desconhecido."}
	var aqui := cidade_aqui(cx, m)
	if p.origin != aqui:
		return {"erro": "Esta vila não produz esse pacote."}
	if p.get("receita", []).size():
		var cf := RegrasPacotes.confere(p, c.inventory)
		if not cf.ok:
			var faltam: Array = cf.linhas.filter(func(l): return int(l.tem) < int(l.qtd)).map(func(l): return "%d× %s" % [int(l.qtd) - int(l.tem), "peixe" if l.get("grupo") == "peixe" else I().get(l.get("item"), {}).get("name", l.get("item"))])
			return {"erro": "Faltam produtos: " + ", ".join(faltam) + "."}
		var pg := pagar(c, int(p.get("costGold", 0)))
		if pg != "":
			return {"erro": pg}
		RegrasPacotes.consome(p, c.inventory)
	else:
		var ins: Array = c.inventory.filter(func(s): return s is Dictionary and s.get("meta") == null and insumo(s.id))
		var tem := 0
		for s in ins:
			tem += int(s.get("qty", 1))
		if tem < int(p.get("inputs", 0)):
			return {"erro": "Faltam insumos: %d." % (int(p.inputs) - tem)}
		var pg2 := pagar(c, int(p.get("costGold", 0)))
		if pg2 != "":
			return {"erro": pg2}
		var falta := int(p.get("inputs", 0))
		for s in ins:
			var t := mini(falta, int(s.get("qty", 1)))
			Regras.tirar(c.inventory, s.id, t)
			falta -= t
			if falta <= 0:
				break
	var segs := int(RegrasPacotes.cfg(D()).producaoSeg)
	var rapido: bool = m.get("rapido") and cx.conta.get("admin", false)
	if not c.get("pkgQueue") is Array:
		c.pkgQueue = []
	c.pkgQueue.append({"pkg": p.id, "ready": int(Time.get_unix_time_from_system() * 1000) + (0 if rapido else segs * 1000)})
	return {"pkg": p.id, "segundos": 0 if rapido else segs}

func _npc_pacoteRetirar(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "packages")
	if shop is String:
		return {"erro": shop}
	var q: Array = c.get("pkgQueue", []) if c.get("pkgQueue") is Array else []
	var agora := int(Time.get_unix_time_from_system() * 1000)
	var i := -1
	for k in q.size():
		if q[k].pkg == m.get("pkg") and int(q[k].ready) <= agora:
			i = k
			break
	if i < 0:
		return {"erro": "Esse pacote ainda não está pronto."}
	var p := _pacote(m.get("pkg"))
	if p.is_empty():
		return {"erro": "Pacote desconhecido."}
	if c.inventory.filter(func(s): return s is Dictionary and (s.id == "ITM_PACOTE_v01" or I().get(s.id, {}).get("fish"))).size() >= 1:
		return {"erro": "Você já carrega 1 pacote ou peixe: guarde-o no seu transporte (Carga) antes de pegar outro."}
	var dm = dar(c, "ITM_PACOTE_v01", 1, {"pkg": p.id, "name": p.name, "origin": p.origin, "originName": p.get("originName"), "dif": p.get("difficulty"), "box": "assets/items/ITM_CAIXA_PACOTE_D%s_v01.png" % str(p.get("difficulty"))})
	if dm is Dictionary and dm.has("erro"):
		return dm
	q.remove_at(i)
	return {"pkg": p.id, "nome": p.name, "origem": p.get("originName")}

func _npc_pacoteEntregar(m: Dictionary, c: Dictionary, cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "delivery")
	if shop is String:
		return {"erro": shop}
	var da_carga: bool = m.get("carga") != null
	if da_carga and not c.get("vehicle"):
		return {"erro": "Monte no transporte para entregar o que está na carga."}
	var lista: Array = c.get("vehicleCargo", []) if da_carga else c.inventory
	var k := int(m.get("carga") if da_carga else m.get("slot", -1))
	if k < 0 or k >= lista.size() or not lista[k] is Dictionary or lista[k].id != "ITM_PACOTE_v01":
		return {"erro": "Esse espaço não tem pacote."}
	var s: Dictionary = lista[k]
	var p := _pacote(s.get("meta", {}).get("pkg"))
	if p.is_empty():
		return {"erro": "Pacote desconhecido."}
	var origem = s.meta.get("origin", p.origin)
	var aqui := cidade_aqui(cx, m)
	var ouro = RegrasPacotes.valor_ouro(D(), p, origem, aqui)
	if ouro == null:
		return {"erro": "Este pacote foi feito nesta cidade: entregue em outra (quanto mais longe, mais paga)." if aqui == origem else "Não há entrega de pacotes nesta região."}
	if da_carga:
		lista.remove_at(k)
	else:
		lista[k] = null
	c.currency.bronze = int(c.currency.get("bronze", 0)) + int(ouro)
	return {"recompensa": ouro, "nome": p.name}

# ---- Banco: expandir o cofre (+10 espaços, preço por expansão — game.json → bank)
func _npc_bancoExpandir(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "bank")
	if shop is String:
		return {"erro": shop}
	LojasServidor.garantir_banco(c)
	var B: Dictionary = D().game.bank
	var step := int(B.get("expandSlots", 10))
	var n := maxi(0, roundi(float(c.bankItems.size() - int(B.slots)) / step))
	var custos: Array = B.get("expandCost", [])
	if n >= custos.size():
		return {"erro": "O cofre já está no tamanho máximo."}
	var p := pagar(c, int(custos[n]))
	if p != "":
		return {"erro": p}
	for k in step:
		c.bankItems.append(null)
	return {"espacos": c.bankItems.size(), "custo": custos[n]}

func _npc_revelar(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var ir := item_ref(c, m.get("ref"))
	return ir if ir.has("erro") else {"attrs": ir.meta.get("attrs", []) if ir.meta is Dictionary else []}

# ---- Teleportador de região (dono 18/10): perto de um deles; leva para o de outra região por um preço baixo
func _npc_teleRegiao(m: Dictionary, c: Dictionary, cx: Dictionary) -> Dictionary:
	var TP: Dictionary = D().get("cities", {}).get("teleportadores", {})
	var P: Dictionary = D().game.get("teleporteRegioes", {})
	var p = cx.get("ultMundo")
	var R := float(P.get("pertoTiles", 4)) * 32
	if not cx.conta.get("admin", false) and (p == null or not TP.get("pos", {}).values().any(func(t): return Vector2(float(t[0]) * 32 + 16, float(t[1]) * 32 + 16).distance_to(Vector2(float(p.x), float(p.y))) <= R)):
		return {"erro": "Chegue perto do Teleportador para viajar."}
	var dest = TP.get("pos", {}).get(m.get("regiao"))
	if not dest is Array:
		return {"erro": "Destino desconhecido."}
	var pac := func(l) -> bool: return (l if l is Array else []).any(func(x): return x is Dictionary and x.get("id") == "ITM_PACOTE_v01")
	if pac.call(c.inventory):
		return {"erro": "Teleporte bloqueado: você está carregando um pacote."}
	if pac.call(c.get("vehicleCargo")):
		return {"erro": "Teleporte bloqueado: há pacote na carga do seu transporte."}
	if pac.call(c.get("shipHold")):
		return {"erro": "Teleporte bloqueado: há pacote no porão do navio."}
	if c.get("vehicle"):
		return {"erro": "Teleporte bloqueado: desça do transporte antes de viajar."}
	if m.get("de") and m.de == m.regiao:
		return {"erro": "Você já está nessa região."}
	var v := maxi(0, roundi(float(P.get("preco", 30))))
	var pg := pagar(c, v)
	if pg != "":
		return {"erro": pg}
	var x := float(dest[0]) * 32 + 16
	var y := (float(dest[1]) + float(P.get("chegadaTiles", 2))) * 32 + 6
	seg.liberar_salto(cx)   # o servidor mandou: o pulo é legítimo
	cx.pos = {"mapa": "mundo", "x": x, "y": y, "dir": "down", "anim": "idle"}
	cx.ultMundo = {"x": x, "y": y}
	if cx.has("mov"):
		cx.mov.ult = {"mapa": "mundo", "x": x, "y": y, "t": Time.get_ticks_msec()}
	return {"pago": v, "regiao": m.regiao, "x": x, "y": y}

# ---- Igreja: o padre dá o bônus na hora, pago em ouro (game.json → bencaoPadre; o bônus é o do pergaminho)
func _npc_bencao(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "bencao")
	if shop is String:
		return {"erro": shop}
	var B: Dictionary = D().game.get("bencaoPadre", {})
	var P: Dictionary = D().game.get("pergaminhosBuff", {})
	var k := str(m.get("perg", ""))
	var cfg = P.get(k)
	var preco = B.get("precos", {}).get(k)
	if not cfg is Dictionary or preco == null:
		return {"erro": "Bênção desconhecida."}
	var pg := pagar(c, int(preco))
	if pg != "":
		return {"erro": pg}
	var agora := int(Time.get_unix_time_from_system() * 1000)
	var segs := int(float(B.get("duracaoMin", 30)) * 60)
	var b := {"nome": str(cfg.get("nome", k)).replace("Pergaminho de", "Bênção de"), "perg": k, "talentBuff": "perg_" + k, "stats": cfg.get("stats"), "value": float(P.get("valor", 0.1)) if cfg.get("stats") else 0.0, "until": agora + segs * 1000}
	if not c.get("buffsServidor") is Array:
		c.buffsServidor = []
	c.buffsServidor = c.buffsServidor.filter(func(x): return int(x.get("until", 0)) > agora and x.get("perg") != k)
	c.buffsServidor.append(b)
	return {"pago": preco, "buff": b, "segundos": segs}

# ---- serviços pagos (game.json → servicosNpc): curar (efeito decidido aqui), consertar veículo…
func _npc_pagar(m: Dictionary, c: Dictionary, cx: Dictionary) -> Dictionary:
	var P: Dictionary = D().game.get("servicosNpc", {})
	var s = P.get(m.get("servico"))
	if not s is Dictionary:
		return {"erro": "Serviço desconhecido."}
	var shop = shop_de(m.get("loja"), str(s.get("loja", "")))
	if shop is String:
		return {"erro": shop}
	if m.servico == "consertar":
		var VW: Dictionary = D().game.get("vehicleWear", {})
		var pct := roundi((1 - float(c.get("vehicleWear", 1))) * 100)
		if pct <= 0:
			return {"erro": "Seu veículo já está inteiro."}
		var v := maxi(1, roundi(pct * float(VW.get("repairCostPerPct", 0.06))))
		var pg := pagar(c, v)
		if pg != "":
			return {"erro": pg}
		c.vehicleWear = 1
		return {"pago": v, "vehicleWear": 1}
	if s.get("materiais") is Dictionary:
		var e := tem_tudo(c, s.materiais)
		if e != "":
			return {"erro": e}
		consumir(c, s.materiais)
	var valor := float(m.get("valor", 0))
	if s.get("porPonto") != null:   # curar: o preço sai do que falta de vida + mana, contado AQUI (o HTML aceitava o valor do aparelho)
		var vv = vida.V(cx)
		if vv == null:
			return {"erro": "Personagem ainda não carregado."}
		var mx := vida.maximos(cx)
		var falta := maxf(0, float(mx.base) - float(vv.hp)) + maxf(0, float(mx.baseM) - float(vv.mana))   # até o máximo normal (a folga é só tolerância)
		if falta < 1:
			return {"erro": "Você já está com a vida e a mana cheias."}
		valor = falta * float(s.porPonto)
	var v2 := int(s.preco) if s.get("preco") != null else clampi(roundi(valor), int(s.get("min", 0)), int(s.get("max", 0)))
	var pg2 := pagar(c, v2)
	if pg2 != "":
		return {"erro": pg2}
	var r := {"pago": v2}
	var E = D().servidor.get("combate", {}).get("servicos", {}).get(m.servico)
	if E is Dictionary and E.get("cura") is Dictionary:   # curar: vida e mana (o servidor decide quanto)
		var st := Combate.status(D(), c)
		var cura := {"hp": roundi(float(st.maxHp) * float(E.cura.get("vida", 0))), "mana": roundi(float(st.maxMana) * float(E.cura.get("mana", 0)))}
		vida.curar(cx, cura.hp)
		vida.dar_mana(cx, cura.mana)
		r.cura = cura
	elif E is Dictionary and E.get("buffs") is Array:
		var agora := int(Time.get_unix_time_from_system() * 1000)
		var ate := agora + int(float(E.get("segundos", 30)) * 1000)
		if not c.get("buffsServidor") is Array:
			c.buffsServidor = []
		var sid := str(E.get("id", m.servico))
		c.buffsServidor = c.buffsServidor.filter(func(x): return int(x.get("until", 0)) > agora and x.get("skillId") != sid)
		for b in E.buffs:
			c.buffsServidor.append({"stat": b.stat, "value": b.valor, "until": ate, "skillId": sid})
		r.buff = {"segundos": E.get("segundos", 30)}
	return r

# ---- Mestre de Montaria: comprar montaria/veículo (preço do item, nível)
func _npc_montaria(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Dictionary:
	var shop = shop_de(m.get("loja"), "montaria")
	if shop is String:
		return {"erro": shop}
	var v = null
	for x in D().game.get("vehicles", []):
		if x.get("id") == m.get("veiculo") and x.get("item"):
			v = x
	if v == null:
		return {"erro": "Montaria desconhecida."}
	if v.get("obter") == "missao":
		return {"erro": "%s: só vem de missão." % v.name}
	if v.get("obter") == "craft":
		return {"erro": "%s: feito na Carpintaria (com Tronco Energizado)." % v.name}
	if int(c.get("level", 1)) < int(v.get("level", 1)):
		return {"erro": "Precisa do nível %d." % int(v.level)}
	if Regras.contar(c.inventory, v.item) or v.id in c.get("veiculos", []):
		return {"erro": "Você já tem (está na sua janela de Veículos)."}
	var pg := pagar(c, int(I().get(v.item, {}).get("price", 0)))
	if pg != "":
		return {"erro": pg}
	var dm = dar(c, v.item, 1)
	if dm is Dictionary and dm.has("erro"):
		return dm
	return {"out": v.item}
