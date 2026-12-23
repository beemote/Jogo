extends RefCounted
class_name Coleta
# REGRAS DA COLETA, PESCA, FAZENDA E XP DAS PROFISSÕES — portado de src/regras/coleta.js do HTML (o MESMO código no jogo e no servidor):
# ferramentas por faixa de nível, tempo de coleta, quantidade (1, 2 ou 3), cargas do ponto, chance de vir 2, o recurso do ponto, peixe
# (espécie/peso/nível/valor), fazenda (etapas, colheita, semente de volta) e XP de profissão e do personagem. As chances são as do HTML.
# R = resources.json, F = fishing.json / farm.json, I = items.json → items, G = game.json. rnd = Callable 0..1.

const FAIXAS := [1, 7, 13, 20, 26, 33, 40, 46, 53, 60]
const W8 := {"Comum": 10.0, "Incomum": 6.0, "Raro": 3.0, "Épico": 1.5, "Lendário": 0.8, "Ancestral": 0.5}
const XP_PESCA := {"Comum": 6, "Incomum": 14, "Raro": 30, "Épico": 60, "Lendário": 120, "Ancestral": 250}
const PROF := {"lumber": "lenhador", "mining": "mineracao", "herbs": "herbalismo"}
const SLOT := {"mining": "picareta", "lumber": "machado", "herbs": "foice"}

static func _r(rnd: Callable) -> float:
	return rnd.call() if rnd.is_valid() else randf()

static func _n(v, p := 0.0) -> float:
	return float(v) if (v is float or v is int) else p

# ---- ferramentas: faixa de nível 0–9
static func faixas(R: Dictionary) -> Array:
	return R.get("faixasFerramenta", FAIXAS) if R.get("faixasFerramenta") is Array else FAIXAS

static func faixa_ferr(R: Dictionary, lv) -> int:
	return faixas(R).filter(func(n): return float(n) <= _n(lv, 1)).size() - 1

static func ferr_lenta(R: Dictionary, I: Dictionary, tool_id, prof_lv) -> float:
	var t = I.get(tool_id) if tool_id else null
	return 1 + 0.1 * maxf(0, faixa_ferr(R, prof_lv) - _n(t.get("tier"))) if t is Dictionary and t.get("ferramenta") else 1.0

static func ferr_falta(R: Dictionary, I: Dictionary, tool_id, lv) -> String:
	var t = I.get(tool_id) if tool_id else null
	if not t is Dictionary or not t.get("ferramenta"):
		return ""
	var f := faixa_ferr(R, lv)
	if f <= _n(t.get("tier")):
		return ""
	var NV := int(faixas(R)[f])
	var req = I.get("ITM_FERR_%s_N%02d" % [t.ferramenta, NV])
	return "Precisa de %s (Nv %d) ou melhor — você está com %s (Nv %d)." % [req.name if req is Dictionary else "ferramenta melhor", NV, t.get("name", ""), int(_n(t.get("level"), 1))]

static func work_time(R: Dictionary, kind: String, res_lv, prof_lv) -> int:
	var TP: Dictionary = R.get("tempo", {"base": 1800, "porNivel": 45, "reducao": 0.025, "minimo": 0.35, "tipo": {}})
	var f := maxf(_n(TP.get("minimo"), 0.35), 1 - maxf(0, _n(prof_lv, 1) - _n(res_lv, 1)) * _n(TP.get("reducao"), 0.025))
	return roundi((float(TP.base) + _n(res_lv, 1) * float(TP.porNivel)) * _n(TP.get("tipo", {}).get(kind), 1) * f)

static func gather_chances(R: Dictionary, lvl) -> Array:
	var Q: Dictionary = R.get("quantidade", {"nv1": [70, 25, 5], "nv60": [30, 40, 30]})
	var t := clampf((_n(lvl, 1) - 1) / 59.0, 0, 1)
	var out := []
	for i in Q.nv1.size():
		out.append(float(Q.nv1[i]) + (float(Q.nv60[i]) - float(Q.nv1[i])) * t)
	return out

static func gather_qty(R: Dictionary, lvl, rnd := Callable()) -> int:
	var w := gather_chances(R, lvl)
	var tot := 0.0
	for x in w:
		tot += x
	var r := _r(rnd) * tot
	for i in w.size():
		r -= w[i]
		if r < 0:
			return i + 1
	return 1

# ---- cargas do ponto (dono 24/10)
static func cargas_de(R: Dictionary, res_lv) -> Dictionary:
	var L: Array = R.get("cargas", {}).get("niveis", [{"nivel": 1, "max": 9, "min": 5, "maxMin": 15}])
	var c: Dictionary = L[0]
	for x in L:
		if _n(res_lv, 1) >= float(x.nivel):
			c = x
	return c

static func carga_ms(cfg: Dictionary, rnd := Callable()) -> int:
	return roundi((float(cfg.min) + (float(cfg.maxMin) - float(cfg.min)) * _r(rnd)) * 60000)

static func cargas_agora(rec, cfg: Dictionary, agora: int, rnd := Callable()) -> Dictionary:
	if not rec is Dictionary:
		return {"n": int(cfg.max), "prox": null}
	while int(rec.n) < int(cfg.max) and rec.prox != null and int(rec.prox) <= agora:
		rec.n = int(rec.n) + 1
		rec.prox = int(rec.prox) + carga_ms(cfg, rnd) if int(rec.n) < int(cfg.max) else null
	if int(rec.n) >= int(cfg.max):
		rec.n = int(cfg.max)
		rec.prox = null
	return rec

static func gastar_carga(rec: Dictionary, cfg: Dictionary, agora: int, rnd := Callable()) -> Dictionary:
	if int(rec.n) >= int(cfg.max):
		rec.prox = agora + carga_ms(cfg, rnd)
	rec.n = int(rec.n) - 1
	return rec

static func chance_dobro(R: Dictionary, I: Dictionary, prof_lv, tool_id, res_lv, comida := 0.0) -> float:
	var Dd: Dictionary = R.get("dobro", {"porNivelProf": 0.005, "maxProf": 0.3, "ferrPorFaixa": 0.05})
	var t = I.get(tool_id) if tool_id else null
	var prof := minf(_n(Dd.get("maxProf"), 0.3), _n(Dd.get("porNivelProf"), 0.005) * _n(prof_lv, 1))
	var ferr := maxf(0, _n(t.get("tier")) - faixa_ferr(R, res_lv)) * _n(Dd.get("ferrPorFaixa"), 0.05) if t is Dictionary and t.get("ferramenta") else 0.0
	return prof + ferr + comida

static func qtd_golpe(chance: float, rnd := Callable()) -> int:
	var q := 1
	var c := chance
	while c > 0 and q < 3:
		if _r(rnd) < minf(1.0, c):
			q += 1
		else:
			break
		c -= 1
	return q

# o que pode sair do ponto de coleta → { pool, resLv, own } ou { erro }
static func no_de(R: Dictionary, regiao: Dictionary, kind: String, asset_id, prof_lv) -> Dictionary:
	var RK: Dictionary = R.get(kind, {})
	var own = null
	for k in RK:
		if asset_id in RK[k].get("nodes", []):
			own = k
			break
	var PN: String = {"lumber": "Lenhador", "mining": "Mineração", "herbs": "Herbalismo"}.get(kind, kind)
	var names: Array = regiao.get("resources", {}).get(kind, [])
	if own != null:
		if float(RK[own].level) > _n(prof_lv, 1):
			return {"erro": "%s pede %s nível %d (você tem %d)." % [own, PN, int(RK[own].level), int(_n(prof_lv, 1))]}
		return {"pool": [own], "resLv": int(RK[own].level), "own": own}
	if names.is_empty():
		return {"erro": "Nada para coletar aqui."}
	var pool := names.filter(func(x): return RK.has(x) and float(RK[x].level) <= _n(prof_lv, 1))
	if pool.is_empty():
		var lo := 999
		for x in names:
			lo = mini(lo, int(RK.get(x, {}).get("level", 1)))
		return {"erro": "Os recursos desta região pedem %s nível %d (você tem %d)." % [PN, lo, int(_n(prof_lv, 1))]}
	var mn := 999
	for x in pool:
		mn = mini(mn, int(RK.get(x, {}).get("level", 1)))
	return {"pool": pool, "resLv": mn}

static func sortear_recurso(R: Dictionary, kind: String, pool: Array, rnd := Callable()) -> Dictionary:
	var name = pool[int(floor(_r(rnd) * pool.size()))]
	var o: Dictionary = {"name": name}
	o.merge(R[kind][name])
	return o

static func xp_coleta(it: Dictionary) -> int:
	return 5 + roundi(_n(it.get("level"), 1) / 2)

# ---- pesca
static func roll_fish(F: Dictionary, spot: Dictionary, lv, rnd := Callable()) -> Dictionary:
	var w8: Dictionary = F.get("pesoRaridade", W8)
	var pool := []
	for id in spot.species:
		for x in F.fish:
			if x.id == id and float(x.fishLevel[0]) <= maxf(_n(lv, 1), _n(spot.get("level"), 1)):
				pool.append(x)
				break
	var tot := 0.0
	for x in pool:
		tot += _n(w8.get(x.rarity), 1)
	var r := _r(rnd) * tot
	var fish: Dictionary = pool[0]
	for x in pool:
		r -= _n(w8.get(x.rarity), 1)
		if r <= 0:
			fish = x
			break
	var q := _r(rnd)
	var band: Array = F.weightBands[0]
	for b in F.weightBands:
		if q < float(b[2]):
			band = b
			break
		q -= float(b[2])
	var frac := float(band[0]) + _r(rnd) * (float(band[1]) - float(band[0]))
	var kg := snappedf(float(fish.wMin) + (float(fish.wMax) - float(fish.wMin)) * frac, 0.01)
	var flv := int(fish.fishLevel[0]) + int(floor(_r(rnd) * (int(fish.fishLevel[1]) - int(fish.fishLevel[0]) + 1)))
	return {"fish": fish, "kg": kg, "lv": flv, "value": roundi(float(fish.priceMinBronze) * (1 + frac))}

static func xp_pesca(F: Dictionary, rarity) -> int:
	return int(F.get("xpRaridade", XP_PESCA).get(rarity, 6))

# ---- fazenda
static func ciclo(cr: Dictionary) -> float:
	return float(cr.growMinutes) * 60000

static func etapa_ms(cr: Dictionary, colhida: bool) -> float:
	return (_n(cr.get("rebrotaMin"), float(cr.growMinutes) / _n(cr.get("water"), 1)) if colhida else float(cr.growMinutes) / _n(cr.get("water"), 1)) * 60000

static func semente_volta(F: Dictionary, cr: Dictionary, late: bool, rnd := Callable()) -> bool:
	if cr.get("perene"):
		return false
	var sr = F.get("seedReturn")
	var base := 0.3
	for x in sr.get("byLevel", []) if sr is Dictionary else []:
		if _n(cr.get("level"), 1) <= float(x[0]):
			base = float(x[1])
			break
	return _r(rnd) < base + (0.0 if late else _n(sr.get("wateredBonus") if sr is Dictionary else null))

static func qtd_colheita(R: Dictionary, F: Dictionary, cr: Dictionary, lv, rot: bool, rnd := Callable()) -> int:
	var y: Array = cr.get("yield", [1, 3])
	if rot:
		return maxi(1, int(floor(float(y[0]) * _n(F.get("decay", {}).get("rotYield"), 0.5)))) if cr.get("tipo") == "verdura" else 1
	return int(y[0]) + int(floor(_r(rnd) * (int(y[1]) - int(y[0]) + 1))) if cr.get("tipo") == "verdura" else gather_qty(R, lv, rnd)

static func xp_colheita(cr: Dictionary, q: int) -> int:
	return roundi(_n(cr.get("xp"), 6 * q))

# ---- XP
static func xp_to_next(G: Dictionary, lv: int) -> int:
	return roundi(float(G.xpCurve.base) * pow(float(G.xpCurve.growth), lv - 1))

static func xp_prof_nivel(G: Dictionary, id, lv: int) -> int:
	var tab = G.get("xpProf", {}).get(id) if G.get("xpProf") is Dictionary else null
	var v = tab[lv - 1] if tab is Array and lv - 1 < tab.size() and tab[lv - 1] else xp_to_next(G, lv)
	return roundi(float(v) * _n(G.get("xpMultProf"), _n(G.get("xpMult"), 1)))

static func somar_xp_prof(G: Dictionary, p: Dictionary, id, xp: float) -> int:
	var subiu := 0
	p.xp = int(_n(p.get("xp"))) + maxi(0, roundi(xp))
	p.level = int(_n(p.get("level"), 1))
	while p.xp >= xp_prof_nivel(G, id, p.level) and p.level < int(_n(G.get("levelCap"), 60)):
		p.xp -= xp_prof_nivel(G, id, p.level)
		p.level += 1
		subiu += 1
	return subiu

# as profissões do personagem novo (progresso.profsPadrao do HTML)
static func profs_padrao(G: Dictionary) -> Dictionary:
	var p := {}
	for x in G.get("professions", {}).get("gathering", []) + G.get("professions", {}).get("crafting", []):
		p[x.id] = {"level": 1, "xp": 0}
	return p

# XP de profissão num personagem (darXpProf do HTML): { id, ganho, nivel, xp, subiu } ou {}
static func dar_xp_prof(ch: Dictionary, prof, n: float, G: Dictionary) -> Dictionary:
	if not prof or n <= 0:
		return {}
	if not ch.get("professions") is Dictionary:
		ch.professions = profs_padrao(G)
	var p = ch.professions.get(prof)
	if not p is Dictionary:
		return {}
	var agora := int(Time.get_unix_time_from_system() * 1000)
	for b in ch.get("buffsServidor", []) if ch.get("buffsServidor") is Array else []:
		if b.get("bonus") == "xpProf" and int(b.get("until", 0)) > agora:
			n *= 1 + _n(b.get("value"))
	var subiu := somar_xp_prof(G, p, prof, n)
	return {"id": prof, "ganho": roundi(n), "nivel": p.level, "xp": p.xp, "subiu": subiu}

# os lugares de um ponto de pesca (ele e os outros do mesmo tipo na região) em ladrilhos — lugaresSpot do HTML
static func lugares_spot(F: Dictionary, sp: Dictionary) -> Array:
	var out := [[sp.get("x"), sp.get("y")]]
	for o in F.get("spots", []):
		if o.get("region") == sp.get("region") and o.get("env") == sp.get("env"):
			if o.get("pool") is Array:
				out.append_array(o.pool)
			else:
				out.append([o.get("x"), o.get("y")])
	return out
