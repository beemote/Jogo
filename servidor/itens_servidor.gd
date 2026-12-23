extends RefCounted
class_name ItensServidor
# OS ITENS DO PERSONAGEM NO SERVIDOR (o que era pers:dono/vivo.js + pocao/comida/pergaminho do combate.js no HTML). No Godot o aparelho
# NUNCA manda a mochila: ele pede cada coisa e o servidor faz com as regras de comum/regras/itens.gd (Regras):
#   • "inv:mover" { de, para } — troca dois espaços (junta pilhas do mesmo item sem atributos);
#   • "inv:equipar" { i } e "inv:desequipar" { slot } — nível e classe conferidos; o exemplar (raridade/atributos) vai junto;
#   • "pocao:usar" { id } (ou { kind: "hp"|"mana" }: a menor que tiver, como a tecla Q/E do HTML), "comida:usar", "pergaminho:usar" —
#     o servidor tira o item e decide quanto cura / até quando vale o bônus; recarga da poção: items.json → recargaMs de cada uma (HTML 8.461),
#     senão servidor.json → combate.pocaoRecargaMs; a Revigorante (heal hp + mana) cura as duas;
#   • o KIT INICIAL (as armas e a armadura da classe, o ouro inicial: items.json → armasIniciais/equipIniciais/startBronze) entra uma vez.
# Depois de cada mudança vai "pers:itens" (mochila, equipamento, ouro) para o aparelho mostrar.

var vida: Vida

func _init(v: Vida) -> void:
	vida = v

static func D() -> Dictionary:
	return Dados.tabelas

# kit inicial (OpenWorldScene.create do HTML: bronzeStart, armasIniciais, equipIniciais — uma vez por personagem)
static func kit_inicial(ch: Dictionary) -> void:
	var dd := D()
	CombateServidor.garantir_mochila(ch)
	if not ch.get("equipment") is Dictionary:
		ch.equipment = {}
	if not ch.get("equipMeta") is Dictionary:
		ch.equipMeta = {}
	var I: Dictionary = dd.items
	if not ch.get("bronzeStart"):
		ch.currency.bronze = int(ch.currency.get("bronze", 0)) + int(I.get("startBronze", 0))
		ch.bronzeStart = true
	var cid := str(ch.get("classId", ""))
	var base := Classes.base(dd, cid)
	if not ch.get("armasIniciais"):
		var armas: Array = I.get("armasIniciais", {}).get(cid, I.get("armasIniciais", {}).get(base, []))
		for k in armas.size():
			var id = armas[k]
			if not id:
				continue
			var sl := "offhand" if k else "arma"
			if not ch.equipment.get(sl):
				ch.equipment[sl] = id
				ch.equipMeta[sl] = Regras.garantir_attrs(dd, id, null)
			else:
				Regras.por(dd, ch.inventory, id, 1)
		ch.armasIniciais = true
	if not ch.get("equipIniciais"):
		var eq: Dictionary = I.get("equipIniciais", {}).get(cid, I.get("equipIniciais", {}).get(base, {}))
		for sl in eq:
			if not ch.equipment.get(sl):
				ch.equipment[sl] = eq[sl]
				ch.equipMeta[sl] = Regras.garantir_attrs(dd, eq[sl], null)
			else:
				Regras.por(dd, ch.inventory, eq[sl], 1)
		ch.equipIniciais = true

static func foto(ch: Dictionary) -> Dictionary:
	return {"inventory": ch.get("inventory", []), "equipment": ch.get("equipment", {}), "equipMeta": ch.get("equipMeta", {}), "bronze": int(ch.get("currency", {}).get("bronze", 0)),
		"professions": ch.get("professions", {}), "pkgQueue": ch.get("pkgQueue", []),
		"fazenda": ch.get("fazendaSrv", {}), "obras": ch.get("obras", []),
		"vehicleCargo": ch.get("vehicleCargo", []), "shipHold": ch.get("shipHold", []), "boatFish": ch.get("boatFish", []), "atalhoComida": ch.get("atalhoComida", [null, null]),
		"vehicleWear": float(ch.get("vehicleWear", 1)) if ch.get("vehicleWear") != null else 1.0, "vehicle": ch.get("vehicle"), "veiculos": ch.get("veiculos", [])}   # carga do veículo e porões do barco

func avisar(cx: Dictionary) -> void:
	cx.sujo = true
	Rede.avisar(cx.id, "pers:itens", foto(cx.ch))
	vida.mandar(cx, true)   # vida/mana máximas podem ter mudado com o equipamento

func _ok(cx: Dictionary, x := {}) -> Dictionary:
	avisar(cx)
	var r := {"ok": true}
	r.merge(x)
	return r

# ---------------------------------------------------------------- pedidos
func mover(cx: Dictionary, m: Dictionary) -> Dictionary:
	var e := Regras.mover(D(), cx.ch.inventory, int(m.get("de", -1)), int(m.get("para", -1)))
	return {"erro": e} if e != "" else _ok(cx)

func equipar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var i := int(m.get("i", -1))
	var inv: Array = cx.ch.inventory
	if i < 0 or i >= inv.size() or not inv[i] is Dictionary:
		return {"erro": "Espaço vazio."}
	var e := Regras.equipar(D(), cx.ch, inv[i].id, i)
	return {"erro": "Não deu para equipar: %s." % e} if e != "" else _ok(cx)

func desequipar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var e := Regras.desequipar(D(), cx.ch, str(m.get("slot", "")))
	return {"erro": "Não deu para tirar: %s." % e} if e != "" else _ok(cx)

func pocao(cx: Dictionary, m: Dictionary) -> Dictionary:
	var dd := D()
	var I: Dictionary = dd.items.items
	var inv: Array = cx.ch.inventory
	var id := str(m.get("id", ""))
	if id == "" and m.get("kind") in ["hp", "mana"]:   # tecla Q/E: a da bolinha; senão a menor que tiver
		var kind := str(m.kind)
		var fixo = cx.ch.get("atalhoPot", {}).get(kind) if cx.ch.get("atalhoPot") is Dictionary else null
		if fixo and I.get(fixo, {}).get("heal", {}).get(kind) and Regras.contar(inv, fixo) > 0:
			id = str(fixo)
		else:
			var tem := []
			for s in inv:
				if s is Dictionary and I.get(s.id, {}).get("heal", {}).get(kind) and not (I[s.id].heal.get("hp") and I[s.id].heal.get("mana")) and not s.id in tem:   # a Revigorante só pela bolinha ou pela mochila (HTML 8.462)
					tem.append(s.id)
			tem.sort_custom(func(a, b): return float(I[a].heal[kind]) < float(I[b].heal[kind]))
			if tem.is_empty():
				return {"erro": "sem poção de %s" % ("vida" if kind == "hp" else "mana")}
			id = tem[0]
	var it = I.get(id)
	if not it is Dictionary or not it.get("heal") is Dictionary:
		return {"erro": "Isso não é poção."}
	var agora := Time.get_ticks_msec()
	if agora < int(cx.get("pocaoAte", 0)):
		return {"erro": "poção em recarga"}
	if Regras.contar(inv, id) < 1:
		return {"erro": "Você não tem essa poção."}
	var kind2 := "hp" if it.heal.get("hp") else "mana"
	var dois: bool = it.heal.get("hp") and it.heal.get("mana")
	if (vida.cheia(cx, "hp") and vida.cheia(cx, "mana")) if dois else vida.cheia(cx, kind2):   # dono 19/10: não gasta poção com a vida/mana cheia
		return {"erro": "a vida e a mana já estão cheias" if dois else ("a vida já está cheia" if kind2 == "hp" else "a mana já está cheia")}
	var ef := Combate.pocao(dd, cx.ch, id)
	Regras.tirar(inv, id, 1)
	var cd := int(it.get("recargaMs", Dados.obter("servidor").get("combate", {}).get("pocaoRecargaMs", 3000)))   # dono 01/11: a recarga de cada poção (items.json → recargaMs)
	cx.pocaoAte = agora + cd
	if ef.kind == "ambos":
		vida.curar(cx, float(ef.cura))
		vida.dar_mana(cx, float(ef.curaMana))
	elif ef.kind == "hp":
		vida.curar(cx, float(ef.cura))
	else:
		vida.dar_mana(cx, float(ef.cura))
	var r := {"id": id, "kind": ef.kind, "cura": ef.cura, "recargaMs": cd}
	if ef.has("curaMana"):
		r.curaMana = ef.curaMana
	return _ok(cx, r)

func comida(cx: Dictionary, m: Dictionary) -> Dictionary:   # comida do Caldeirão: o bônus vai para ch.buffsServidor (um de cada tipo; a nova renova)
	var dd := D()
	var id := str(m.get("id", ""))
	var def := Regras.item(dd, id)
	var c = def.get("comida")
	var TT: Dictionary = dd.game.get("comidas", {}).get("tipos", {})
	if not c is Dictionary or not TT.has(c.get("k")):
		return {"erro": "Isso não é comida."}
	if Regras.contar(cx.ch.inventory, id) < 1:
		return {"erro": "Você não tem essa comida."}
	var ms := int(float(c.get("min", dd.game.comidas.get("duracaoMin", 30))) * 60000)
	var lista: Array = [c] + (c.get("mais", []) if c.get("mais") is Array else [])
	var agora := int(Time.get_unix_time_from_system() * 1000)
	var ks: Array = lista.map(func(e): return e.k)
	Regras.tirar(cx.ch.inventory, id, 1)
	if not cx.ch.get("buffsServidor") is Array:
		cx.ch.buffsServidor = []
	cx.ch.buffsServidor = cx.ch.buffsServidor.filter(func(b): return int(b.get("until", 0)) > agora and not b.get("comida") in ks)
	var buffs := []
	for e in lista:
		if not TT.has(e.k):
			continue
		var b := {"nome": def.get("name"), "comida": e.k, "talentBuff": e.get("tb", "comida_" + str(e.k)), "stats": TT[e.k].get("stats"), "bonus": TT[e.k].get("bonus"), "value": e.v, "icon": def.get("icon"), "until": agora + ms}
		cx.ch.buffsServidor.append(b)
		buffs.append(b)
	return _ok(cx, {"id": id, "buffs": buffs, "segundos": ms / 1000})

func pergaminho(cx: Dictionary, m: Dictionary) -> Dictionary:   # Pergaminhos de 1 h (Curandeiro): XP/drop/atributo +valor
	var dd := D()
	var id := str(m.get("id", ""))
	var def := Regras.item(dd, id)
	var P: Dictionary = dd.game.get("pergaminhosBuff", {})
	var cfg = P.get(def.get("perg", ""))
	if not cfg is Dictionary:
		return {"erro": "pergaminho desconhecido"}
	if Regras.contar(cx.ch.inventory, id) < 1:
		return {"erro": "Você não tem esse pergaminho."}
	var agora := int(Time.get_unix_time_from_system() * 1000)
	var seg := int(float(P.get("duracaoMin", 60)) * 60)
	Regras.tirar(cx.ch.inventory, id, 1)
	if not cx.ch.get("buffsServidor") is Array:
		cx.ch.buffsServidor = []
	cx.ch.buffsServidor = cx.ch.buffsServidor.filter(func(b): return int(b.get("until", 0)) > agora and b.get("perg") != def.perg)
	var b := {"nome": cfg.get("nome"), "perg": def.perg, "talentBuff": "perg_" + str(def.perg), "stats": cfg.get("stats"), "value": float(P.get("valor", 0.1)) if cfg.get("stats") else 0.0, "until": agora + seg * 1000}
	cx.ch.buffsServidor.append(b)
	return _ok(cx, {"id": id, "buff": b, "segundos": seg})

# "usar" genérico do inventário (o item diz o que é): poção, comida, pergaminho, bolsinha
func usar(cx: Dictionary, m: Dictionary, combate: CombateServidor) -> Dictionary:
	var def := Regras.item(D(), m.get("id"))
	match str(def.get("use", "")):
		"potion": return pocao(cx, m)
		"comida": return comida(cx, m)
		"pergBuff": return pergaminho(cx, m)
		"bolsa":
			var r := combate.abrir_bolsa(cx, m)
			if r.get("ok"):
				avisar(cx)
			return r
	if def.get("comida"):
		return comida(cx, m)
	return {"erro": "Esse item ainda não tem uso aqui (vem com o sistema dele)."}
