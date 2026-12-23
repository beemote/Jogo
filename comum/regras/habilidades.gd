extends RefCounted
class_name Hab
# REGRAS DAS HABILIDADES — portado de src/regras/habilidades.js do HTML (o MESMO código no jogo e no servidor): a habilidade é da
# especialização do personagem, foi liberada pelo nível, cristais (talentos) escolhidos e o que eles mudam (poder, recarga, alcance,
# custo, duração), custo de mana (% da mana máxima) e recarga. D = os dados do jogo (Dados.tabelas).

# número de um campo que pode faltar OU vir vazio (null) nos dados do HTML
static func n(d: Dictionary, k: String, padrao: float) -> float:
	var v = d.get(k)
	return float(v) if (v is float or v is int) else padrao

static func grupos(sk: Dictionary) -> Array:
	if sk.get("pdfTalents") is Array and sk.pdfTalents.size():
		var tiers := [[], [], []]
		for t in sk.pdfTalents:
			var i := clampi(int(t.get("tier", 1)) - 1, 0, 2)
			tiers[i].append({"key": "T%d%d" % [i + 1, tiers[i].size()], "mod": t.get("mod"), "efeito": t.get("efeito")})
		return [{"color": "verde", "options": tiers[0].slice(0, 2)}, {"color": "roxo", "options": tiers[1].slice(0, 2)}, {"color": "vermelha", "options": tiers[2].slice(0, 2)}]
	var por := {}
	for st in sk.get("talents", []):
		if not por.has(st.stage):
			por[st.stage] = []
		for o in st.options:
			var oo: Dictionary = o.duplicate()
			oo.key = "%s%s" % [st.stage, o.key]
			por[st.stage].append(oo)
	var verm: Array = por.get(4.0, por.get(4, [])) + por.get(5.0, por.get(5, []))
	return [{"color": "verde", "options": por.get(2.0, por.get(2, [])).slice(0, 2)}, {"color": "roxo", "options": por.get(3.0, por.get(3, [])).slice(0, 2)}, {"color": "vermelha", "options": verm.slice(0, 2)}]

static func escolhidos(ch: Dictionary, sk: Dictionary) -> Array:
	var c = ch.get("talents", {}).get(sk.get("id")) if ch.get("talents") is Dictionary else null
	if not c is Dictionary:
		return []
	var out := []
	for g in grupos(sk):
		for o in g.options:
			if o.key == c.get(g.color):
				out.append(o)
	return out

static func mods(ch: Dictionary, sk: Dictionary) -> Dictionary:
	var out := {"power": 0.0, "cooldown": 0.0, "range": 0.0, "cost": 0.0, "duration": 0.0}
	for o in escolhidos(ch, sk):
		var m = o.get("mod")
		if m is Dictionary and out.has(m.get("stat")):
			out[m.stat] += float(m.value)
	return out

static func efeitos(ch: Dictionary, sk: Dictionary) -> Array:
	return escolhidos(ch, sk).map(func(o): return o.get("efeito")).filter(func(e): return e != null)

static func spec(D: Dictionary, ch: Dictionary) -> Dictionary:
	var c := Classes.cls(D, ch.get("classId"))
	for s in c.get("specializations", []):
		if s.get("id") == ch.get("specId"):
			return s
	return c.get("specializations", [{}])[0] if c.get("specializations", []).size() else {}

static func skill(D: Dictionary, ch: Dictionary, id) -> Dictionary:
	for s in spec(D, ch).get("skills", []):
		if s.get("id") == id:
			return s
	return {}

# custo de mana — a conta do jogo (castSkill): % da mana máxima, com o cristal de custo
static func custo(D: Dictionary, ch: Dictionary, sk: Dictionary, st := {}) -> int:
	if st.is_empty():
		st = Combate.status(D, ch)
	return roundi(n(st, "maxMana", 50) * maxf(1.0, custo_pct(D, sk) * (1 + mods(ch, sk).cost)) / 100.0)

# CUSTO DE MANA (dono 30/10, HTML 8.437: "o consumo de mana vai ser dependente da força e nível da habilidade"): % da mana máxima =
# base + porNivel × nível em que libera + porSegRecarga × recarga (s) + porForca × coeficiente (até forcaMax), entre min e max (game.json →
# combat.custoMana); sem isso (ou ativo false), o costPercent fixo
static func custo_pct(D: Dictionary, sk: Dictionary) -> float:
	var M = D.get("game", {}).get("combat", {}).get("custoMana")
	if not M is Dictionary or M.get("ativo") == false:
		return n(sk, "costPercent", 5)
	var p := n(M, "base", 2) + n(M, "porNivel", 0.06) * n(sk, "unlockLevel", 1) + n(M, "porSegRecarga", 0.1) * n(sk, "cooldownMs", 0) / 1000.0 + n(M, "porForca", 1) * minf(n(sk, "coefficient", 0), n(M, "forcaMax", 3))
	return roundf(minf(n(M, "max", 12), maxf(n(M, "min", 3), p)) * 10) / 10.0

# a recarga (ms) com os cristais e atributos do personagem
static func recarga(D: Dictionary, ch: Dictionary, sk: Dictionary, st := {}) -> float:
	if st.is_empty():
		st = Combate.status(D, ch)
	var tm := mods(ch, sk)
	var ms := n(sk, "cooldownMs", 5000) * maxf(0.2, 1 + tm.cooldown)
	var metade := false
	for e in efeitos(ch, sk):
		if e.get("tipo") == "recargaMenos":
			ms -= float(e.get("ms", 0))
		if e.get("tipo") == "infernoCongelado":
			ms -= float(e.get("recargaMs", 0))
		if e.get("tipo") in ["recargaComElixir", "recargaMetadeComCargas"]:
			metade = true
	if metade:
		ms /= 2
	return maxf(0.0, ms * (1 - minf(0.9, float(st.get("recargaHab", 0)))))

# estágio de evolução da habilidade pelo nível (Documento de Combate V1: Lv30/40/50/60 → 1,12/1,25/1,40/1,58×) — stageMult do HTML
static func estagio(nivel: int) -> float:
	return 1.58 if nivel >= 60 else (1.40 if nivel >= 50 else (1.25 if nivel >= 40 else (1.12 if nivel >= 30 else 1.0)))

# alcance da habilidade em px (cristal de alcance, +m dos cristais, metragem própria) — skillAlcance do HTML
static func alcance(ch: Dictionary, sk: Dictionary) -> float:
	var mais := 0.0
	for e in efeitos(ch, sk):
		mais += n(e, "alcanceM", 0)
	return maxf(1.2, (n(sk, "rangeTiles", 3) + mais) * (1 + mods(ch, sk).range)) * n(sk, "metroPx", 29)

# raio da área em px (classes.json → areaRadiusTiles; padrão combat.aoeDefaultRadiusTiles)
static func raio_area(D: Dictionary, ch: Dictionary, sk: Dictionary) -> float:
	var mais := 0.0
	for e in efeitos(ch, sk):
		mais += n(e, "raioMaisM", 0)
	return (n(sk, "areaRadiusTiles", n(D.get("game", {}).get("combat", {}), "aoeDefaultRadiusTiles", 2.2)) + mais) * n(sk, "metroPx", 29)

# como a habilidade mira: "alvo" (monstro selecionado), "area" (ponto no chão), "direcao" (leque/linha para um lado), "si" (em você)
static func mira(sk: Dictionary) -> String:
	if sk.get("targetType") == "direcao":
		return "direcao"
	if sk.get("areaShape") in ["circle", "area"] and sk.get("targetType") in ["enemy", "area"]:
		return "area"
	if sk.get("areaShape") == "single" and sk.get("targetType") in ["enemy", "escolher"]:
		return "alvo"
	return "si"

static func protege(sk: Dictionary) -> bool:
	var t := str(sk.get("description", "")).to_lower()
	return sk.get("targetType") in ["self", "ally"] or RegEx.create_from_string("escudo|barreira|cura|regenera|protege|absorve|reduz o dano|armadura|invulner|imune").search(t) != null

# a barra de 5 atalhos em 3 conjuntos (ch.barSets); sem barra guardada: as habilidades da especialização na ordem (castSkill do HTML:
# set[i] || spec.skills[i])
static func barra(D: Dictionary, ch: Dictionary) -> Array:
	if ch.get("barSets") is Array and ch.barSets.size():
		return ch.barSets
	var ids: Array = spec(D, ch).get("skills", []).map(func(s): return s.id)
	var sets := []
	for k in 3:
		var l := []
		for i in 5:
			l.append(ids[k * 5 + i] if k * 5 + i < ids.size() else null)
		sets.append(l)
	return sets
