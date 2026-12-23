extends RefCounted
class_name LivroServidor
# O LIVRO DE HABILIDADES NO SERVIDOR (o que a janela de Habilidades muda — no HTML ia no personagem do aparelho): a barra (3 conjuntos de 5,
# só habilidades da classe já liberadas), o conjunto em uso, as 3 bolinhas de passiva (só passivas da classe já liberadas), os cristais
# (Fragmentos conferidos — comum/regras/talentos.gd) e o reset de todos os cristais (grátis, como no HTML).

var vivo: Vivo

func _init(v: Vivo) -> void:
	vivo = v

static func D() -> Dictionary:
	return Dados.tabelas

static func garantir(ch: Dictionary) -> void:
	ch.barSets = Hab.barra(D(), ch).duplicate(true)
	if not (ch.get("barSet") is int or ch.get("barSet") is float):
		ch.barSet = 0
	if not ch.get("passBar") is Array or ch.passBar.size() != 3:
		ch.passBar = [null, null, null]
	if not ch.get("talents") is Dictionary:
		ch.talents = {}

static func foto(ch: Dictionary) -> Dictionary:
	return {"barra": Hab.barra(D(), ch), "barSet": int(ch.get("barSet", 0)), "passBar": ch.get("passBar", [null, null, null]), "talents": ch.get("talents", {}),
		"fragmentos": Talentos.ganhos(D(), ch), "gastos": Talentos.gastos(D(), ch), "fragmentosExtra": int(ch.get("fragmentosExtra", 0))}

func tratar(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	var ch: Dictionary = cx.ch
	garantir(ch)
	var lv := int(ch.get("level", 1))
	match str(m.get("t", "")):
		"hab:barra":   # põe a habilidade (ou nada) no quadrado i do conjunto
			var s := int(m.get("conjunto", ch.barSet))
			var i := int(m.get("i", -1))
			if s < 0 or s > 2 or i < 0 or i > 4:
				return {"erro": "Quadrado inválido."}
			var id = m.get("skill")
			if id != null:
				var sk := Hab.skill(D(), ch, id)
				if sk.is_empty():
					return {"erro": "Habilidade de outra classe."}
				if lv < int(sk.get("unlockLevel", 1)):
					return {"erro": "Essa habilidade libera no nível %d." % int(sk.unlockLevel)}
				var j: int = ch.barSets[s].find(id)   # já estava em outro quadrado do conjunto: troca de lugar
				if j >= 0 and j != i:
					ch.barSets[s][j] = ch.barSets[s][i]
			ch.barSets[s][i] = id
		"hab:conjunto":
			ch.barSet = clampi(int(m.get("conjunto", 0)), 0, 2)
		"hab:passiva":   # põe a passiva (ou nada) na bolinha i
			var i := int(m.get("i", -1))
			if i < 0 or i > 2:
				return {"erro": "Bolinha inválida."}
			var id = m.get("id")
			if id != null:
				var p = null
				for x in Hab.spec(D(), ch).get("passives", []):
					if x.get("id") == id:
						p = x
				if p == null:
					return {"erro": "Passiva de outra classe."}
				if lv < int(p.get("unlockLevel", 1)):
					return {"erro": "Essa passiva libera no nível %d." % int(p.unlockLevel)}
				var j: int = ch.passBar.find(id)
				if j >= 0 and j != i:
					ch.passBar[j] = ch.passBar[i]
			ch.passBar[i] = id
		"hab:cristal":
			var e := Talentos.escolher(D(), ch, m.get("skill"), m.get("cor"), m.get("key"))
			if e != "":
				return {"erro": e}
		"hab:resetCristais":
			ch.talents = {}
		_:
			return {"erro": "Pedido desconhecido."}
	cx.sujo = true
	var r := foto(ch)
	r.ok = true
	return r
