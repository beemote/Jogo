extends RefCounted
class_name Classes
# CLASSES INICIAIS E ESCOLHA DA SUBCLASSE (dono 24/10) — portado de src/regras/classes.js do HTML, a MESMA regra no jogo e no servidor.
# O personagem nasce na classe inicial da família (dados/classes.json: inicial: true e subclasses: [1ª, 2ª]); no nível iniciante.nivelEscolha
# escolhe a subclasse. Enquanto é inicial, vale como as duas subclasses para armas, atributos de magia, efeitos e sons (Classes.de).
# D = os dados do jogo (Dados.tabelas): D.classes, D.quests…

static func cfg(D: Dictionary) -> Dictionary:
	return D.get("classes", {}).get("iniciante", {})

static func cls(D: Dictionary, id) -> Dictionary:
	for c in D.get("classes", {}).get("classes", []):
		if c.get("id") == id:
			return c
	return {}

static func inicial(D: Dictionary, id) -> bool:
	var c := cls(D, id)
	return c.get("inicial", false) and c.get("subclasses", []).size() > 0

# a classe e, se for inicial, as suas subclasses
static func de(D: Dictionary, id) -> Array:
	var c := cls(D, id)
	return [id] + c.get("subclasses", []) if c.get("inicial", false) else [id]

# a classe "de referência" para o que é por classe e a inicial não tem (armas iniciais, sons, prêmios): a 1ª subclasse
static func base(D: Dictionary, id) -> String:
	var c := cls(D, id)
	if c.get("inicial", false) and c.get("subclasses", []).size():
		return str(c.subclasses[0])
	return str(id)

static func spec_viva(D: Dictionary, id) -> Dictionary:
	var sps: Array = cls(D, id).get("specializations", [])
	for s in sps:
		if not s.get("guardada", false):
			return s
	return sps[0] if sps.size() else {}

static func pode_usar(D: Dictionary, class_id, it_class) -> bool:
	if it_class == null or it_class == "":
		return true
	for k in de(D, class_id):
		var c := cls(D, k)
		if k == it_class or c.get("armasDe") == it_class or c.get("armasLegado") == it_class:
			return true
	return false

# pode escolher agora? devolve o motivo (texto) ou ""
static func pode_escolher(D: Dictionary, ch: Dictionary, alvo) -> String:
	var C := cfg(D)
	var c := cls(D, ch.get("classId"))
	if C.get("ligado", true) == false:
		return "a escolha de subclasse está desligada"
	if not c.get("inicial", false):
		return "você já tem subclasse"
	if not alvo in c.get("subclasses", []):
		return "essa subclasse não é da sua classe"
	if cls(D, alvo).is_empty():
		return "subclasse desconhecida"
	if int(ch.get("level", 1)) < int(C.get("nivelEscolha", 10)):
		return "só no nível %d" % int(C.get("nivelEscolha", 10))
	if not missao_feita(D, ch):
		return "entregue antes a missão da subclasse (o elite do nível 10)"
	return ""

static func missao_feita(D: Dictionary, ch: Dictionary) -> bool:
	if cfg(D).get("exigeMissao") is bool and cfg(D).exigeMissao == false:   # dono 30/10 (8.432): no nível 10 a janela abre com ou sem a missão
		return true
	var subs: Array = D.get("quests", {}).get("quests", []).filter(func(q): return q.get("subclasse", false))
	var ms: Dictionary = ch.get("missoesSrv", {}) if ch.get("missoesSrv") is Dictionary else {}
	var tutorial = ms.get("tutorial") if ms.get("tutorial") != null else inicial(D, ch.get("classId"))
	if subs.is_empty() or not tutorial:
		return true
	for q in subs:
		if ms.get("pagas", {}).get(q.id) or q.id in ch.get("questsDone", []):
			return true
	return false

# troca a classe do personagem; devolve { removidas, novas } (ids das habilidades)
static func aplicar_escolha(D: Dictionary, ch: Dictionary, alvo) -> Dictionary:
	var antes := spec_viva(D, ch.get("classId"))
	var sp := spec_viva(D, alvo)
	var lv := int(ch.get("level", 1))
	var ids := {}
	for s in sp.get("skills", []):
		ids[s.id] = true
	var removidas: Array = antes.get("skills", []).map(func(s): return s.id).filter(func(i): return not ids.has(i))
	ch.classId = alvo
	ch.specId = sp.get("id")
	if ch.get("talents") is Dictionary:
		for k in ch.talents.keys():
			if not ids.has(k):
				ch.talents.erase(k)
	if not (ch.get("barSets") is Array and ch.barSets.size()):
		ch.barSets = [[null, null, null, null, null], [null, null, null, null, null], [null, null, null, null, null]]
	var na_barra := {}
	for s in ch.barSets:
		for i in s.size():
			if s[i] != null and not ids.has(s[i]):
				s[i] = null
			if s[i] != null:
				na_barra[s[i]] = true
	var livres: Array = sp.get("skills", []).filter(func(s): return not s.get("foraDaBarraPadrao", false) and int(s.get("unlockLevel", 1)) <= lv and not na_barra.has(s.id)).map(func(s): return s.id)
	var atual: Array = ch.barSets[int(ch.get("barSet", 0))] if int(ch.get("barSet", 0)) < ch.barSets.size() else ch.barSets[0]
	var novas := []
	for i in atual.size():
		if livres.is_empty():
			break
		if atual[i] == null:
			atual[i] = livres.pop_front()
			novas.append(atual[i])
	if ch.get("passBar") is Array:
		var ps := {}
		for p in sp.get("passives", []):
			ps[p.id] = true
		ch.passBar = ch.passBar.map(func(p): return p if p != null and ps.has(p) else null)
	return {"removidas": removidas, "novas": novas}
