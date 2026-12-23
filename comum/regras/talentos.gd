extends RefCounted
class_name Talentos
# CRISTAIS DAS HABILIDADES (talentos) E FRAGMENTOS DO CAOS — portado de src/core/GameState.js do HTML (talentGroups, talentEarned,
# talentSpent, pickTalent, talentRefundCost, resetTalents). Cada habilidade tem 1 cristal verde (1 Fragmento), 1 roxo (2) e 1 vermelho (3),
# 2 opções por cor; os Fragmentos chegam com o nível (spec.talentSystem.niveis) + os dados por missão (ch.fragmentosExtra). Desativar um
# cristal devolve os Fragmentos e custa ouro (talentSystem.devolverPorFragmento por Fragmento). ch.talents = { skillId: { verde, roxo, vermelha } }.

static func grupos(sk: Dictionary) -> Array:
	if sk.get("pdfTalents") is Array and sk.pdfTalents.size():
		var tiers := [[], [], []]
		for t in sk.pdfTalents:
			var k := clampi(int(t.get("tier", 1)), 1, 3) - 1
			tiers[k].append({"key": "T%d%d" % [k + 1, tiers[k].size()], "name": t.get("name"), "effect": t.get("text"), "mod": t.get("mod"), "efeito": t.get("efeito")})
		return [{"color": "verde", "cost": 1, "options": tiers[0].slice(0, 2)}, {"color": "roxo", "cost": 2, "options": tiers[1].slice(0, 2)}, {"color": "vermelha", "cost": 3, "options": tiers[2].slice(0, 2)}]
	var por := {}
	for st in sk.get("talents", []):
		var s := int(st.get("stage", 0))
		if not por.has(s):
			por[s] = []
		for o in st.get("options", []):
			var x: Dictionary = o.duplicate()
			x.key = "%d%s" % [s, o.get("key", "")]
			por[s].append(x)
	return [{"color": "verde", "cost": 1, "options": por.get(2, []).slice(0, 2)}, {"color": "roxo", "cost": 2, "options": por.get(3, []).slice(0, 2)},
		{"color": "vermelha", "cost": 3, "options": (por.get(4, []) + por.get(5, [])).slice(0, 2)}]

static func achar(D: Dictionary, id) -> Dictionary:   # { sk, spec, cls } (findSkill)
	for c in D.get("classes", {}).get("classes", []):
		for sp in c.get("specializations", []):
			for s in sp.get("skills", []):
				if s.get("id") == id:
					return {"sk": s, "spec": sp, "cls": c}
	return {}

# Fragmentos ganhos até o nível (talentEarned)
static func ganhos(D: Dictionary, ch: Dictionary, nivel = null) -> int:
	var T: Dictionary = Hab.spec(D, ch).get("talentSystem", {}) if Hab.spec(D, ch).get("talentSystem") is Dictionary else {}
	var lv := int(nivel if nivel != null else ch.get("level", 1))
	var extra := maxi(0, int(ch.get("fragmentosExtra", 0))) if nivel == null else 0
	if T.get("niveis") is Array:
		return T.niveis.filter(func(l): return int(l) <= lv).size() + extra
	var pts := int(T.get("points", 35))
	return mini(pts, floori((maxi(1, lv) - 1) * pts / 59.0)) + extra

static func gastos(D: Dictionary, ch: Dictionary, exceto := {}) -> int:
	var t := 0
	var tal: Dictionary = ch.get("talents", {}) if ch.get("talents") is Dictionary else {}
	for id in tal:
		if id == exceto.get("skillId") and exceto.get("color") == null:
			continue
		var sk: Dictionary = achar(D, id).get("sk", {})
		for g in grupos(sk):
			if tal[id] is Dictionary and tal[id].get(g.color) and not (exceto.get("skillId") == id and exceto.get("color") == g.color):
				t += int(g.cost)
	return t

static func custo_devolver(D: Dictionary, skill_id, cor) -> int:
	var a := achar(D, skill_id)
	for g in grupos(a.get("sk", {})):
		if g.color == cor:
			return int(a.get("spec", {}).get("talentSystem", {}).get("devolverPorFragmento", 0)) * int(g.cost)
	return 0

# escolher (ou tirar, se já é o escolhido) um cristal: "" = feito; senão o motivo. Só habilidade da própria classe e já liberada.
static func escolher(D: Dictionary, ch: Dictionary, skill_id, cor, key) -> String:
	var sk := Hab.skill(D, ch, skill_id)
	if sk.is_empty():
		return "Habilidade de outra classe."
	if int(ch.get("level", 1)) < int(sk.get("unlockLevel", 1)):
		return "Essa habilidade libera no nível %d." % int(sk.unlockLevel)
	var g = null
	for x in grupos(sk):
		if x.color == cor:
			g = x
	if g == null or not g.options.any(func(o): return o.key == key):
		return "Cristal inválido."
	if not ch.get("talents") is Dictionary:
		ch.talents = {}
	var atual = ch.talents.get(skill_id, {}).get(cor) if ch.talents.get(skill_id) is Dictionary else null
	if atual == key:   # tirar: devolve os Fragmentos (custa ouro)
		var custo := custo_devolver(D, skill_id, cor)
		if custo > 0:
			if int(ch.get("currency", {}).get("bronze", 0)) < custo:
				return "Precisa de %d de ouro para devolver os Fragmentos." % custo
			ch.currency.bronze = int(ch.currency.bronze) - custo
		ch.talents[skill_id].erase(cor)
		if ch.talents[skill_id].is_empty():
			ch.talents.erase(skill_id)
		return ""
	if gastos(D, ch, {"skillId": skill_id, "color": cor}) + int(g.cost) > ganhos(D, ch):
		return "Sem Fragmentos do Caos (sobe de nível)."
	if not ch.talents.get(skill_id) is Dictionary:
		ch.talents[skill_id] = {}
	ch.talents[skill_id][cor] = key
	return ""

static func cristais_postos(ch: Dictionary) -> int:   # objetivo "cristal" do tutorial: habilidades com algum cristal
	var tal: Dictionary = ch.get("talents", {}) if ch.get("talents") is Dictionary else {}
	return tal.values().filter(func(p): return p is Dictionary and (p.get("verde") or p.get("roxo") or p.get("vermelha"))).size()
