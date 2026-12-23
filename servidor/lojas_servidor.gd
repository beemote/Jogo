extends RefCounted
class_name LojasServidor
# LOJAS DOS NPCs E BANCO NO SERVIDOR (server/src/lojas.js do HTML, S2: "o jogo todo no banco; o jogador não pode mudar preço nem criar
# item"). O servidor confere se aquela loja vende/compra o item, calcula o preço com os dados do jogo (items.json → shops, items,
# raridade.venda), confere o ouro e o espaço na mochila e muda o personagem; o aparelho só pede. Regras do HTML que continuam: semente
# pede o nível da profissão; pergaminho de fazenda, 1 por personagem; nível para comprar (barcos); o Peixeiro paga pelo exemplar, nunca
# acima do máximo da espécie; item com atributos vende um de cada vez.
# NPC PERTO (dono 16/10): lojas e serviços só onde há NPC (cidade, vila de pescadores, área de fazenda) — dentro de casa vale a porta.
# BANCO: guardar e tirar itens (ch.bankItems, game.json → bank.slots) e ouro (ch.bank).

const PRODUTOS := ["ITM_OVO_v01", "ITM_LA_v01", "ITM_LEITE_v01", "ITM_CARNE_v01", "ITM_COURO_v01", "ITM_PENA_v01"]
var itens: ItensServidor
var monstros: Monstros

func _init(i: ItensServidor, m: Monstros) -> void:
	itens = i
	monstros = m

static func D() -> Dictionary:
	return Dados.tabelas

static func shops() -> Dictionary:
	return D().get("items", {}).get("shops", {})

static func valor_venda(id, meta) -> int:
	var d := Regras.item(D(), id)
	if d.is_empty():
		return 0
	var r := str(meta.get("rarity")) if meta is Dictionary and meta.get("rarity") else str(d.get("rarity", "Comum"))
	return roundi(float(d.get("sell", 0)) * float(D().items.get("raridade", {}).get("venda", {}).get(r, 1)))

# a loja compra esse item? (as mesmas regras da janela do jogo)
static func compra(shop: Dictionary, id: String) -> bool:
	var b: Array = shop.get("buys", [])
	var d := Regras.item(D(), id)
	if d.is_empty():
		return false
	if "tudo" in b and valor_venda(id, null) > 0 and not d.get("fish"):
		return true
	if "peixe" in b and id.begins_with("ITM_PEIXE_"):
		return true
	if "colheita" in b and D().get("farm", {}).get("crops", {}).values().any(func(c): return c.get("harvest") == id):
		return true
	if "produto" in b and id in PRODUTOS:
		return true
	if "recurso" in b and valor_venda(id, null) > 0 and eh_recurso(id):
		return true
	return false

# o que o jogador PEGA (drop, coleta, barra/tábua/pó, couro) — o Ferreiro/Alquimista compram (items.json → vendaRecurso) — Regras.ehRecurso do HTML
static func eh_recurso(id: String) -> bool:
	var v := Regras.item(D(), id)
	var C = D().items.get("vendaRecurso")
	if v.is_empty() or not C is Dictionary:
		return false
	if v.get("fish") or v.get("use") == "equip" or C.get("foraPrefixos", []).any(func(p): return id.begins_with(p)) or v.get("kind") in C.get("foraKinds", []) or id in C.get("fora", []):
		return false
	return v.get("kind") in C.get("kinds", []) or v.get("use") == "material" or C.get("prefixos", []).any(func(p): return id.begins_with(p))

# perto de um NPC? (longeDoNpc do HTML: cidade, vila de pescadores ou fazenda, com margem)
func longe_do_npc(cx: Dictionary) -> String:
	var NP := {"ativo": true, "margemTiles": 6}
	NP.merge(Dados.obter("servidor").get("seguranca", {}).get("npcPerto", {}), true)
	if not NP.ativo or cx.get("conta", {}).get("admin", false):
		return ""
	var p = cx.get("ultMundo")
	if p == null:
		return "Chegue perto do NPC para usar."
	return "" if monstros.lugar(float(p.x), float(p.y), float(NP.margemTiles)).assentamento else "Chegue perto do NPC para usar."

func comprar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var longe := longe_do_npc(cx)
	if longe != "":
		return {"erro": longe}
	var shop = shops().get(str(m.get("loja", "")))
	var id := str(m.get("itemId", ""))
	var d := Regras.item(D(), id)
	if not shop is Dictionary or d.is_empty():
		return {"erro": "Loja ou item desconhecido."}
	var lote = null
	for l in shop.get("lotes", []):
		if l.get("id") == id:
			lote = l
	if lote == null and not id in shop.get("items", []):
		return {"erro": "Esse NPC não vende esse item."}
	var qtd := int(m.get("qtd", 1))
	if qtd < 1 or qtd > 99:
		return {"erro": "Quantidade inválida."}
	var ch: Dictionary = cx.ch
	var F: Dictionary = D().get("farm", {})
	if d.get("use") == "claimPlot":
		if qtd != 1:
			return {"erro": "Pergaminho de fazenda: só 1."}
		if not F.get("plots", {}).get(d.get("plot"), {}).get("guilda") and ch.get("pergaminhos", {}).get(d.get("plot")):
			return {"erro": "Você já adquiriu esse pergaminho."}
	if d.get("use") == "plant":
		var cr = F.get("crops", {}).get(d.get("crop"))
		var prof: String = str(cr.get("prof", "agricultura")) if cr is Dictionary else "agricultura"
		var tem := int(ch.get("professions", {}).get(prof, {}).get("level", 1)) if ch.get("professions") is Dictionary else 1
		if cr is Dictionary and int(cr.get("level", 1)) > tem and not cx.conta.get("admin", false):
			return {"erro": "Precisa %s nível %d (você: %d)." % [prof, int(cr.level), tem]}
	if d.get("nivelCompra") and int(ch.get("level", 1)) < int(d.nivelCompra) and not cx.conta.get("admin", false):
		return {"erro": "Precisa do nível %d (você: %d)." % [int(d.nivelCompra), int(ch.get("level", 1))]}
	var total := int(float(lote.price if lote else d.get("price", 0)) * qtd)
	if int(ch.currency.get("bronze", 0)) < total:
		return {"erro": "Ouro insuficiente. Derrote monstros para ganhar ouro."}
	var dd := D()
	var inv: Array = ch.inventory.duplicate(true)
	if d.get("use") == "equip" and not d.get("ferramenta") and int(d.get("stack", 1)) == 1:
		for k in qtd:   # atributos sorteados no servidor
			var meta := Regras.garantir_attrs(dd, id, null)
			if not Regras.cabe(dd, inv, id, 1, meta):
				return {"erro": "Inventário cheio."}
			Regras.por(dd, inv, id, 1, meta)
	elif not Regras.cabe(dd, inv, id, qtd) or Regras.por(dd, inv, id, qtd) != qtd:
		return {"erro": "Inventário cheio."}
	ch.inventory = inv
	ch.currency.bronze = int(ch.currency.bronze) - total
	if d.get("use") == "claimPlot":
		if not ch.get("pergaminhos") is Dictionary:
			ch.pergaminhos = {}
		ch.pergaminhos[d.plot] = true
	return itens._ok(cx, {"total": total})

func vender(cx: Dictionary, m: Dictionary) -> Dictionary:
	var longe := longe_do_npc(cx)
	if longe != "":
		return {"erro": longe}
	var shop = shops().get(str(m.get("loja", "")))
	if not shop is Dictionary:
		return {"erro": "Loja desconhecida."}
	var lugar := str(m.get("lugar", "inventory")) if m.get("lugar") in ["boatFish", "vehicleCargo"] else "inventory"
	var lista = cx.ch.get(lugar)
	var slot := int(m.get("slot", -1))
	if not lista is Array or slot < 0 or slot >= lista.size() or not lista[slot] is Dictionary:
		return {"erro": "Esse espaço está vazio."}
	var s: Dictionary = lista[slot]
	var qtd := int(m.get("qtd", 1))
	if qtd < 1 or qtd > int(s.get("qty", 1)):
		return {"erro": "Quantidade inválida."}
	if s.get("meta") is Dictionary and qtd != 1 and not Regras.item(D(), s.id).get("fish"):
		return {"erro": "Item com atributos: venda um de cada vez."}
	if not compra(shop, str(s.id)):
		return {"erro": "Esse NPC não compra esse item."}
	var v := valor_venda(s.id, s.get("meta"))
	if s.get("meta") is Dictionary and s.meta.get("value") != null:   # peixe: o valor do exemplar, nunca acima do máximo da espécie
		var mx := v
		for f in D().get("fishing", {}).get("fish", []):
			if f.get("itemId", f.get("id")) == s.id:
				mx = roundi(float(f.get("priceMinBronze", 0)) * 2)
		v = clampi(int(s.meta.value), 0, mx if mx else v)
	var total := v * qtd
	if int(s.get("qty", 1)) > qtd:
		s.qty = int(s.qty) - qtd
	elif lugar != "inventory":
		lista.remove_at(slot)
	else:
		lista[slot] = null
	cx.ch.currency.bronze = int(cx.ch.currency.get("bronze", 0)) + total
	return itens._ok(cx, {"total": total, "item": s.id})

# ---------------------------------------------------------------- banco
static func garantir_banco(ch: Dictionary) -> void:
	var n := int(Dados.obter("game").get("bank", {}).get("slots", 100))
	if not ch.get("bankItems") is Array:
		ch.bankItems = []
	while ch.bankItems.size() < n:
		ch.bankItems.append(null)
	if not (ch.get("bank") is float or ch.get("bank") is int):
		ch.bank = 0

func _mudar_banco(cx: Dictionary, de: String, para: String, i: int, qtd: int) -> Dictionary:
	var longe := longe_do_npc(cx)
	if longe != "":
		return {"erro": longe}
	garantir_banco(cx.ch)
	var A: Array = cx.ch[de]
	var B: Array = cx.ch[para]
	if i < 0 or i >= A.size() or not A[i] is Dictionary:
		return {"erro": "Esse espaço está vazio."}
	var s: Dictionary = A[i]
	qtd = clampi(qtd if qtd > 0 else int(s.get("qty", 1)), 1, int(s.get("qty", 1)))
	var meta = s.get("meta")
	if not Regras.cabe(D(), B, s.id, qtd, meta):
		return {"erro": "Banco cheio." if para == "bankItems" else "Inventário cheio."}
	Regras.por(D(), B, s.id, qtd, meta)
	if int(s.get("qty", 1)) > qtd:
		s.qty = int(s.qty) - qtd
	else:
		A[i] = null
	return itens._ok(cx, {"banco": banco_foto(cx.ch)})

func guardar(cx: Dictionary, m: Dictionary) -> Dictionary:
	return _mudar_banco(cx, "inventory", "bankItems", int(m.get("i", -1)), int(m.get("qtd", 0)))

func tirar(cx: Dictionary, m: Dictionary) -> Dictionary:
	return _mudar_banco(cx, "bankItems", "inventory", int(m.get("i", -1)), int(m.get("qtd", 0)))

func ouro(cx: Dictionary, m: Dictionary) -> Dictionary:
	var longe := longe_do_npc(cx)
	if longe != "":
		return {"erro": longe}
	garantir_banco(cx.ch)
	var g := int(m.get("guardar", 0))
	var t := int(m.get("tirar", 0))
	var c: Dictionary = cx.ch
	if g > 0:
		if int(c.currency.get("bronze", 0)) < g:
			return {"erro": "Você não tem esse ouro."}
		c.currency.bronze = int(c.currency.bronze) - g
		c.bank = int(c.bank) + g
	elif t > 0:
		if int(c.bank) < t:
			return {"erro": "O banco não tem esse ouro."}
		c.bank = int(c.bank) - t
		c.currency.bronze = int(c.currency.get("bronze", 0)) + t
	else:
		return {"erro": "Quantidade inválida."}
	return itens._ok(cx, {"banco": banco_foto(c)})

static func banco_foto(ch: Dictionary) -> Dictionary:
	garantir_banco(ch)
	return {"bankItems": ch.bankItems, "bank": int(ch.bank)}

# BAÚ DA CASA (npc:cofre do HTML com bauKey houseChest): guardar/tirar um espaço inteiro (game.json → houseChest.slots); o que não cabe fica onde estava
static func garantir_bau(ch: Dictionary) -> void:
	var n := int(Dados.obter("game").get("houseChest", {}).get("slots", 30))
	if not ch.get("houseChest") is Array:
		ch.houseChest = []
	while ch.houseChest.size() < n:
		ch.houseChest.append(null)

func bau(cx: Dictionary, m: Dictionary) -> Dictionary:
	garantir_bau(cx.ch)
	var acao := str(m.get("acao", "ver"))
	if acao == "ver":
		return {"ok": true, "banco": {"bankItems": cx.ch.houseChest, "bau": true}}
	var de := "inventory" if acao == "guardar" else "houseChest"
	var para := "houseChest" if acao == "guardar" else "inventory"
	var A: Array = cx.ch[de]
	var i := int(m.get("i", -1))
	if i < 0 or i >= A.size() or not A[i] is Dictionary:
		return {"erro": "Espaço vazio."}
	var s: Dictionary = A[i]
	if acao == "guardar" and s.id == "ITM_PACOTE_v01":
		return {"erro": "Pacote de entrega não pode ser guardado."}
	if not Regras.cabe(D(), cx.ch[para], s.id, int(s.get("qty", 1)), s.get("meta")):
		return {"erro": "Baú cheio." if acao == "guardar" else "Inventário cheio."}
	Regras.por(D(), cx.ch[para], s.id, int(s.get("qty", 1)), s.get("meta"))
	A[i] = null
	return itens._ok(cx, {"banco": {"bankItems": cx.ch.houseChest, "bau": true}})

# + no fim do cofre (npc:cofreEspaco do HTML 8.437): 1 espaço, 31º = 1 ouro, 32º = 2… até bank.max; perto do Banco
func cofre_espaco(cx: Dictionary, _m: Dictionary) -> Dictionary:
	var longe := longe_do_npc(cx)
	if longe != "":
		return {"erro": longe}
	garantir_banco(cx.ch)
	var x := Regras.espaco_custo(D(), "cofre", cx.ch.bankItems.size())
	if x.has("erro"):
		return x
	if int(cx.ch.currency.get("bronze", 0)) < int(x.custo):
		return {"erro": "Dinheiro insuficiente."}
	cx.ch.currency.bronze = int(cx.ch.currency.bronze) - int(x.custo)
	cx.ch.bankItems.append(null)
	return itens._ok(cx, {"banco": banco_foto(cx.ch), "custo": x.custo})

# + no fim da mochila (mochila:espaco do HTML 8.437)
func mochila_espaco(cx: Dictionary, _m: Dictionary) -> Dictionary:
	var x := Regras.espaco_custo(D(), "mochila", cx.ch.inventory.size())
	if x.has("erro"):
		return x
	if int(cx.ch.currency.get("bronze", 0)) < int(x.custo):
		return {"erro": "Dinheiro insuficiente."}
	cx.ch.currency.bronze = int(cx.ch.currency.bronze) - int(x.custo)
	cx.ch.inventory.append(null)
	return itens._ok(cx, {"espacos": cx.ch.inventory.size(), "custo": x.custo})

func ver_banco(cx: Dictionary, _m: Dictionary) -> Dictionary:
	var longe := longe_do_npc(cx)
	if longe != "":
		return {"erro": longe}
	return {"ok": true, "banco": banco_foto(cx.ch)}
