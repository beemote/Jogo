extends RefCounted
class_name RankingServidor
# RANKING — portado de server/src/ranking.js do HTML (NPC de ranking nas cidades principais). As listas saem de TODOS os personagens do banco
# (e dos online, com o estado mais novo): nível, profissões, PvP, PK, conquistas e eventos; refeitas no máximo a cada game.json →
# ranking.cacheSeg; contas bloqueadas e personagens apagados ficam de fora. "ranking:ver" { aba } → { abas, aba, l, eu, total, atualizado }.

var banco: Banco
var mundo: MundoServidor
var _cache := {}
var _cache_t := 0

const ABAS := {"nivel": "Nível", "profissoes": "Profissões", "pvp": "PvP", "pk": "PK", "conquistas": "Conquistas", "eventos": "Eventos"}

func _init(b: Banco, m: MundoServidor) -> void:
	banco = b
	mundo = m

static func R() -> Dictionary:
	return Dados.obter("game").get("ranking", {})

static func _profs(c: Dictionary) -> int:
	var t := 0
	for p in (c.get("professions", {}) if c.get("professions") is Dictionary else {}).values():
		t += int(p.get("level", 0)) if p is Dictionary else 0
	return t

static func _conq(c: Dictionary) -> int:
	var m = c.get("missoesSrv", {}).get("conquistas") if c.get("missoesSrv") is Dictionary else null
	return (m if m is Dictionary else (c.get("conquistas", {}) if c.get("conquistas") is Dictionary else {})).size()

static func valor(k: String, c: Dictionary) -> Array:   # [valor para ordenar, o que mostra]
	match k:
		"nivel": return [Combate.xp_total(Dados.tabelas, int(c.get("level", 1)), c.get("xp", 0)), "Nível %d" % int(c.get("level", 1))]
		"profissoes": return [_profs(c), "%d níveis somados" % _profs(c)]
		"pvp":
			var v := int(c.get("pkSrv", {}).get("pvp", 0)) if c.get("pkSrv") is Dictionary else 0
			return [v, "%d vitória(s)" % v]
		"pk":
			var v2 := int(c.get("pkSrv", {}).get("mortes", 0)) if c.get("pkSrv") is Dictionary else 0
			return [v2, "%d PK" % v2]
		"conquistas": return [_conq(c), "%d conquista(s)" % _conq(c)]
		"eventos":
			var v3 := int(c.get("eventosSrv", {}).get("vitorias", 0)) if c.get("eventosSrv") is Dictionary else 0
			return [v3, "%d vitória(s) em eventos" % v3]
	return [0, ""]

func montar() -> Dictionary:
	var agora := Time.get_ticks_msec()
	if not _cache.is_empty() and agora - _cache_t < int(float(R().get("cacheSeg", 60)) * 1000):
		return _cache
	var on := {}
	for cx in mundo.conexoes.values():
		if cx.get("pers") != null and cx.get("ch") is Dictionary:
			on[int(cx.pers.id)] = cx.ch
	var pers := []
	for l in banco.linhas("SELECT p.id, p.nome, p.classe, p.dados FROM personagens p JOIN contas c ON c.id = p.contaId WHERE p.apagado = 0 AND c.bloqueado = 0"):
		var c = on.get(int(l.id))
		if c == null:
			var d = JSON.parse_string(l.dados) if l.dados is String else null
			c = d.get("character") if d is Dictionary else null
		if c is Dictionary:
			pers.append({"id": int(l.id), "nome": l.nome, "classe": l.classe, "c": c})
	_cache = {}
	for k in ABAS:
		var L := []
		for p in pers:
			var v := valor(k, p.c)
			if float(v[0]) > 0 or k == "nivel":
				L.append({"id": p.id, "nome": p.nome, "classe": p.classe, "nivel": int(p.c.get("level", 1)), "v": v[0], "extra": v[1]})
		L.sort_custom(func(a, b): return float(a.v) > float(b.v) or (float(a.v) == float(b.v) and str(a.nome).naturalnocasecmp_to(str(b.nome)) < 0))
		for i in L.size():
			L[i].pos = i + 1
		_cache[k] = L
	_cache_t = agora
	return _cache

func tratar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var abas: Array = R().get("abas", ABAS.keys()).filter(func(k): return ABAS.has(k))
	var aba: String = str(m.get("aba", "")) if str(m.get("aba", "")) in abas else str(abas[0])
	var L: Array = montar().get(aba, [])
	var eu = null
	for x in L:
		if int(x.id) == int(cx.get("pers", {}).get("id", -1)):
			eu = {"pos": x.pos, "extra": x.extra}
	return {"ok": true, "abas": abas.map(func(k): return {"id": k, "nome": ABAS[k]}), "aba": aba,
		"l": L.slice(0, int(R().get("top", 20))).map(func(x): return {"pos": x.pos, "nome": x.nome, "classe": x.classe, "nivel": x.nivel, "extra": x.extra}),
		"eu": eu, "total": L.size()}

func limpar() -> void:
	_cache = {}
