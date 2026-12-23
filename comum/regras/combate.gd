extends RefCounted
class_name Combate
# REGRAS DO COMBATE — portado de src/regras/combate.js do HTML (o MESMO código no jogo e no servidor). O servidor usa estas funções para
# DECIDIR: que monstro é esse e quanto de vida ele tem, os atributos e a defesa do personagem, o golpe que ele leva, o saque da morte
# (drops, bolsinha, armas, materiais, moedas — AS MESMAS TABELAS E CHANCES DO HTML: regra do dono, os drops não mudam), XP e nível,
# cura de poção e serviços. D = os dados do jogo (Dados.tabelas). rnd = Callable 0..1 (padrão randf; os testes passam um sorteio fixo).

static func _r(rnd: Callable) -> float:
	return rnd.call() if rnd.is_valid() else randf()

static func _b(v) -> bool:   # "verdadeiro" como no JavaScript (null, false, 0 e "" = falso)
	return not (v == null or (v is bool and not v) or ((v is int or v is float) and v == 0) or (v is String and v == ""))

static func _n(v, padrao := 0.0) -> float:   # número de um dado que pode faltar (o "?? x" do JavaScript)
	return float(v) if (v is float or v is int) else padrao

static func reg(D: Dictionary, id) -> Dictionary:
	for r in D.get("regions", {}).get("regions", []):
		if r.get("id") == id:
			return r
	return {}

# ---------------------------------------------------------------- XP e nível
static func xp_nivel(D: Dictionary, lv: int) -> int:
	var G: Dictionary = D.get("game", {})
	var T = G.get("xpTabela")
	var C: Dictionary = G.get("xpCurve", {"base": 100, "growth": 1.2})
	var v = T[lv - 1] if T is Array and lv - 1 < T.size() and lv >= 1 and T[lv - 1] else null
	if v == null or not v:
		v = roundf(float(C.base) * pow(float(C.growth), lv - 1))
	return int(roundf(float(v) * _n(G.get("xpMult"), 1.0)))

static func xp_total(D: Dictionary, level: int, xp) -> int:
	var t := 0
	for l in range(1, level):
		t += xp_nivel(D, l)
	return t + maxi(0, int(_n(xp)))

static func de_total(D: Dictionary, total) -> Dictionary:
	var cap := int(_n(D.get("game", {}).get("levelCap"), 60))
	var level := 1
	var xp := maxi(0, int(floor(float(total))))
	while level < cap and xp >= xp_nivel(D, level):
		xp -= xp_nivel(D, level)
		level += 1
	return {"level": level, "xp": xp}

# o mesmo que State.addXp (sem o bônus: quem chama já aplicou). Devolve quantos níveis subiu
static func somar_xp(D: Dictionary, ch: Dictionary, n: float) -> int:
	var trava := int(_n(ch.get("nivelTrava"), 999))
	var cap := mini(int(_n(D.get("game", {}).get("levelCap"), 60)), trava if trava > 0 else 999)
	ch.level = int(_n(ch.get("level"), 1)) if ch.get("level") else 1
	ch.xp = int(_n(ch.get("xp"), 0))
	if ch.level >= cap:
		if ch.get("nivelTrava") and ch.level == int(ch.nivelTrava):
			ch.xp = mini(xp_nivel(D, ch.level) - 1, ch.xp + maxi(0, roundi(n)))
		return 0
	ch.xp += maxi(0, roundi(n))
	var subiu := 0
	while ch.level < cap and ch.xp >= xp_nivel(D, ch.level):
		ch.xp -= xp_nivel(D, ch.level)
		ch.level += 1
		subiu += 1
	if ch.get("nivelTrava") and ch.level >= cap:
		ch.xp = mini(ch.xp, xp_nivel(D, ch.level) - 1)
	return subiu

static func bonus_comida(buffs, k, agora: int) -> float:
	var t := 0.0
	for b in buffs if buffs is Array else []:
		if (b.get("comida") == k or b.get("bonus") == k) and int(b.get("until", 0)) > agora:
			t += _n(b.get("value"))
	return t

static func bonus_perg(D: Dictionary, buffs, k, agora: int) -> float:
	var tem := false
	for b in buffs if buffs is Array else []:
		if b.get("perg") == k and int(b.get("until", 0)) > agora:
			tem = true
	return (_n(D.get("game", {}).get("pergaminhosBuff", {}).get("valor"), 0.1) if tem else 0.0) + bonus_comida(buffs, k, agora)

# ---------------------------------------------------------------- atributos do personagem
static func titulo_bonus(D: Dictionary, ch: Dictionary, donas) -> Variant:
	if not ch.get("titulo") or not D.has("achievements"):
		return null
	for a in D.achievements.get("conquistas", []):
		if a.get("titulo") == ch.titulo and a.get("tituloBonus"):
			return a.tituloBonus if donas is Dictionary and donas.get(a.id) else null
	return null

static func status(D: Dictionary, ch: Dictionary, agora := -1) -> Dictionary:
	if agora < 0:
		agora = int(Time.get_unix_time_from_system() * 1000)
	var cl: Array = D.get("classes", {}).get("classes", [])
	var c: Dictionary = Classes.cls(D, ch.get("classId"))
	if c.is_empty():
		if cl.is_empty():
			return {}
		c = cl[0]
	var spec: Dictionary = c.specializations[0]
	for s in c.specializations:
		if s.get("id") == ch.get("specId"):
			spec = s
	var a: Dictionary = spec.attributes
	var t := (int(_n(ch.get("level"), 1)) - 1) / 59.0
	var lerp_ := func(v1, v60) -> float: return roundf(float(v1) * pow(float(v60) / float(v1), t)) if float(v1) != 0 else 0.0
	var out := {"maxHp": lerp_.call(a.hp1, a.hp60), "maxMana": lerp_.call(a.mana1, a.mana60), "atq": lerp_.call(a.atq1, a.atq60), "mag": lerp_.call(a.mag1, a.mag60), "def": lerp_.call(a.def1, a.def60), "mdef": lerp_.call(a.mdef1, a.mdef60)}
	var I: Dictionary = D.get("items", {}).get("items", {})
	var eq: Dictionary = ch.get("equipment", {}) if ch.get("equipment") is Dictionary else {}
	for id in eq.values():
		var it = I.get(id) if id else null
		if not it is Dictionary or not it.get("stats") is Dictionary:
			continue
		for k in it.stats:
			out[k] = _n(out.get(k)) + float(it.stats[k])
	var at := {}
	var MULT := {"poderAtqPct": "atq", "poderHabPct": "mag", "armaduraPct": "def", "resistenciaPct": "mdef", "vidaMaxPct": "maxHp"}
	var SOMA := {"surtoCura": "curaRecebida"}
	var A: Dictionary = D.get("game", {}).get("atributos", {})
	var ok_cls := func(k) -> bool:
		var cls_ = A.get(k, {}).get("classes") if A.get(k) is Dictionary else null
		return cls_ == null or Classes.de(D, ch.get("classId")).any(func(x): return x in cls_)
	var em: Dictionary = ch.get("equipMeta", {}) if ch.get("equipMeta") is Dictionary else {}
	for sl in eq:
		var id = eq[sl]
		var it = I.get(id) if id else null
		var meta = em.get(sl)
		if not it is Dictionary or it.get("use") != "equip" or it.get("ferramenta") or not meta is Dictionary:
			continue
		for l in meta.get("attrs", []):
			var k = l.c if l.k == "classe" else l.k
			at[k] = _n(at.get(k)) + Regras.attr_linha_v(D, l, it)
		for gid in meta.get("gemas", []):
			var gm = I.get(gid, {}).get("gema") if gid else null
			if gm is Dictionary and ok_cls.call(gm.k):
				at[gm.k] = _n(at.get(gm.k)) + float(gm.v)
		var enc = I.get(meta.get("encant"), {}).get("encant") if meta.get("encant") else null
		if enc is Dictionary:
			for k in enc.stats:
				if ok_cls.call(k):
					at[k] = _n(at.get(k)) + float(enc.stats[k])
	var ms = ch.get("missoesSrv")
	var tb = titulo_bonus(D, ch, ms.get("conquistas") if ms is Dictionary else ch.get("conquistas"))
	if tb is Dictionary:
		for k in tb:
			at[k] = _n(at.get(k)) + float(tb[k])
	for k in at:
		if MULT.has(k):
			out[MULT[k]] = roundf(_n(out.get(MULT[k])) * (1 + float(at[k])))
		else:
			var kk: String = SOMA.get(k, k)
			out[kk] = _n(out.get(kk)) + float(at[k])
	for b in ch.get("buffsServidor", []) if ch.get("buffsServidor") is Array else []:
		if int(b.get("until", 0)) > agora:
			var ks: Array = b.get("stats") if b.get("stats") is Array else ([b.stat] if b.get("stat") else [])
			for k in ks:
				if out.get(k) != null:
					out[k] = roundf(float(out[k]) * (1 + _n(b.get("value"))))
			var sm = b.get("soma")   # os bônus da guilda chegam com soma: null
			if sm is Dictionary:
				for k in sm:
					out[k] = _n(out.get(k)) + float(sm[k]) * _n(b.get("value"))
	out.critDmg = 1.75 + _n(out.get("critDmg"))
	out.curaRecebida = _n(out.get("curaRecebida"))
	out.power = maxf(out.atq, out.mag)
	out.spec = spec
	out.cls = c
	return out

# TODOS OS ATRIBUTOS DO PERSONAGEM PARA BATER (totalStats do HTML, src/core/GameState.js): o status() + os atributos secundários com os limites
# de game.json → combat (crítico, dano crítico, precisão, penetração, velocidade de ataque, compostura, corpo a corpo / à distância…).
# Os buffs de habilidade, passivas e talentos que mexem nisso entram com as habilidades (Etapa 5 parte 3).
static func total(D: Dictionary, ch: Dictionary, agora := -1) -> Dictionary:
	var st := status(D, ch, agora)
	if st.is_empty():
		return {}
	var C: Dictionary = D.get("game", {}).get("combat", {})
	var spec: Dictionary = st.spec
	var nivel := int(_n(ch.get("level"), 1))
	var crit_pas := 0.0
	for s in spec.get("skills", []):
		if s.get("critPassivo") and nivel >= int(_n(s.get("unlockLevel"), 1)):
			crit_pas += float(s.critPassivo)
	st.crit = minf(_n(C.get("critCap"), 0.4), 0.05 + _n(st.get("crit")) + crit_pas)
	st.precisao = 1 + _n(st.get("precisao"))
	st.velocidade = minf(0.5, _n(st.get("velocidade")))
	st.penetracao = minf(0.5, _n(st.get("penetracao")))
	for k in ["compostura", "bravura", "reducaoResist", "corpoACorpo", "distancia"]:
		st[k] = minf(0.6, _n(st.get(k)))
	st.velAtaque = minf(0.5, _n(st.get("velAtaque")))
	st.regenVida = minf(0.02, _n(st.get("regenVida")))
	return st

# DEF mágica do monstro (o bestiário só tem DEF): conjuradores/espíritos resistem mais a magia, feras menos — mobMdef do HTML
static func mob_mdef(D: Dictionary, t: Dictionary) -> float:
	if t.get("mdef") != null:
		return roundf(float(t.mdef))
	var R: Dictionary = D.get("game", {}).get("combat", {}).get("mobMdef", {"default": 0.8, "rules": []})
	var n := str(t.get("name", "")).to_lower()
	var mult := float(R.get("default", 0.8))
	for r in R.get("rules", []):
		if r.words.any(func(w): return w in n):
			mult = float(r.mult)
			break
	return roundf(_n(t.get("def")) * mult)

# UM GOLPE DO JOGADOR NUM MONSTRO (hitMob do HTML, src/scenes/Actors.js): precisão × evasão, penetração, crítico e dano crítico, e defesa
# FÍSICA ou MÁGICA conforme o tipo. st = Combate.total; o = { magico, distanciaM, kills (bestiário), semErro }.
# Devolve { dano (0 = errou), crit, errou }.
static func golpe_no_monstro(D: Dictionary, st: Dictionary, t: Dictionary, elite: bool, raw: float, o := {}, rnd := Callable()) -> Dictionary:
	var C: Dictionary = D.get("game", {}).get("combat", {})
	var eva := _n(t.get("eva"), 0.08 if elite else 0.05)
	raw *= 1 + _n(st.get("compostura"))
	raw *= 1 + float(Bestiario.bonus(D, _n(o.get("kills"))).dano)
	raw *= 1 + (_n(st.get("corpoACorpo")) if _n(o.get("distanciaM")) <= 3.5 else _n(st.get("distancia")))
	if not o.get("semErro") and _r(rnd) > maxf(0.5, minf(1.0, float(st.precisao) - eva)):
		return {"dano": 0, "crit": false, "errou": true}
	var magic: bool = _b(o.get("magico"))
	var mand := 1.0 - _n(D.get("game", {}).get("efeitos", {}).get("mandinga", {}).get("reducaoResist"), 0.2) if _b(o.get("mandinga")) else 1.0   # Mandinga: −20% de resistência
	var def := (mob_mdef(D, t) * mand * (1 - minf(0.5, _n(st.get("reducaoResist")))) if magic else _n(t.get("def"))) * (1 - minf(0.5, _n(st.get("penetracao"))))
	var crit := _r(rnd) < minf(_n(C.get("critCap"), 0.4), _n(st.get("crit")))
	var final := maxi(1, roundi(raw * 100.0 / (100.0 + def) * (0.95 + _r(rnd) * 0.1) * (float(st.critDmg) if crit else 1.0)))
	return {"dano": final, "crit": crit, "errou": false}

# DEFESA DO PERSONAGEM: os atributos que valem ao LEVAR um golpe (GameState.totalStats do HTML), com os limites de game.json → combat
static func defesa(D: Dictionary, ch: Dictionary, agora := -1) -> Dictionary:
	if agora < 0:
		agora = int(Time.get_unix_time_from_system() * 1000)
	var st := status(D, ch, agora)
	if st.is_empty():
		return {}
	var C: Dictionary = D.get("game", {}).get("combat", {})
	var BT: Dictionary = D.get("game", {}).get("buffsTalento", {})
	var buffs: Array = (ch.get("buffs", []) if ch.get("buffs") is Array else []).filter(func(b): return int(b.get("until", 0)) > agora)
	for b in buffs:
		var ks: Array = b.get("stats") if b.get("stats") is Array else ([b.stat] if b.get("stat") else [])
		for k in ks:
			if st.get(k) != null and (b.get("value") is float or b.get("value") is int):
				st[k] = roundf(float(st[k]) * (1 + minf(1, float(b.value))))
	var nivel := int(_n(ch.get("level"), 1))
	var spec: Dictionary = st.spec
	var lib := func(x) -> bool: return nivel >= int(_n(x.get("unlockLevel") if x is Dictionary else null, 1))
	var pas := func(id) -> Variant:
		for p in spec.get("passives", []):
			if p.get("id") == id:
				return p
		return null
	var pbar: Array = ch.get("passBar", []) if ch.get("passBar") is Array else []
	for id in pbar:
		var p = pas.call(id)
		var e = p.get("efeito") if p is Dictionary else null
		if not e is Dictionary or not lib.call(p):
			continue
		if e.get("tipo") == "atributo" and st.get(e.get("stat")) != null:
			st[e.stat] = roundf(float(st[e.stat]) * (1 + _n(e.get("valor"))))
		if e.get("tipo") == "atributos":
			for k in e.get("mult", {}):
				if st.get(k) != null:
					st[k] = roundf(float(st[k]) * (1 + float(e.mult[k])))
			for k in e.get("soma", {}):
				st[k] = _n(st.get(k)) + float(e.soma[k])
	var soma := func(k) -> float:
		var t := 0.0
		for b in buffs:
			t += _n(BT.get(b.get("talentBuff"), {}).get(k) if BT.get(b.get("talentBuff")) is Dictionary else null)
		return t
	var esq_pas := 0.0
	for id in pbar:
		var p = pas.call(id)
		if p is Dictionary and p.get("efeito") is Dictionary and p.efeito.get("esquiva") and lib.call(p):
			esq_pas += float(p.efeito.esquiva)
	st.evasao = minf(_n(C.get("evasionCap"), 0.4), 0.03 + _n(st.get("evasao")) + soma.call("somaEvasao") + esq_pas)
	var blq_pas := 0.0
	for x in spec.get("skills", []):
		if x.get("bloqueioPassivo") and lib.call(x):
			blq_pas += float(x.bloqueioPassivo)
	st.bloqueio = minf(_n(C.get("bloqueioCap"), 0.5), _n(spec.get("attributes", {}).get("bloqueio")) + _n(st.get("bloqueio")) + blq_pas + soma.call("somaBloqueio"))
	st.resist = minf(0.6, _n(st.get("resist")))
	for k in ["tenacidade", "resiliencia", "aparar", "serenidade", "equilibrio"]:
		st[k] = minf(0.6, _n(st.get(k)))
	for k in ["resFogo", "resGelo", "resSangue", "resVeneno"]:
		st[k] = minf(0.75, _n(st.get(k)))
	return st

# o golpe que o personagem LEVA (monstro, chefe ou jogador): esquivou? bloqueou? aparou? e o dano depois da defesa.
# o = { magico, nivel (de quem bate), naoBloqueavel, dot, dotTipo, jogador } — WorldScene.hurtPlayer + attrRecebido do HTML
static func dano_recebido(D: Dictionary, ch: Dictionary, atq: float, o := {}, rnd := Callable()) -> Dictionary:
	var st := defesa(D, ch)
	if st.is_empty():
		return {"dano": maxi(1, roundi(atq))}
	var C: Dictionary = D.get("game", {}).get("combat", {})
	var magic := _b(o.get("magico", false))
	var lv := int(_n(ch.get("level"), 1))
	var nv := clampi(roundi(_n(o.get("nivel"), lv)), 1, 60)
	if not o.get("dot") and _r(rnd) < float(st.evasao):
		return {"esquivou": true, "dano": 0}
	var chance_blq := maxf(0.0, float(st.bloqueio) * (1 - (nv - lv) * _n(C.get("bloqueioPorNivel"), 0.03)))
	var bloqueou: bool = not o.get("dot") and not o.get("naoBloqueavel") and chance_blq > 0 and _r(rnd) < chance_blq
	var BK = D.get("game", {}).get("balanco")
	var tab = BK.get("Kpm" if magic else "Kp") if BK is Dictionary else null
	var K := float(tab[nv - 1]) if tab is Array and nv - 1 < tab.size() and tab[nv - 1] else 100.0
	var dano := maxi(1, roundi(atq * K / (K + float(st.mdef if magic else st.def)) * (1 - float(st.resist) if magic else 1.0) * (0.9 + _r(rnd) * 0.2)))
	var f := 1.0 - float(st.resiliencia if o.get("jogador") else st.tenacidade)
	var aparou := false
	if o.get("dot"):
		var R = {"queimadura": "resFogo", "queimaduraFrio": "resGelo", "sangramentoHeroi": "resSangue", "veneno": "resVeneno"}.get(o.get("dotTipo"))
		if R:
			f *= 1 - _n(st.get(R))
	elif not o.get("naoBloqueavel") and float(st.aparar) > 0 and _r(rnd) < float(st.aparar):
		f *= 0.85
		aparou = true
	dano = maxi(1, roundi(dano * f))
	if bloqueou:
		dano = maxi(1, roundi(dano * (1 - _n(C.get("bloqueioReduz"), 0.5))))
	return {"dano": dano, "bloqueou": bloqueou, "aparou": aparou}

# o MAIOR golpe que esse personagem consegue dar (para conferir golpes; no Godot o servidor calcula, mas a conta fica igual à do HTML)
static func max_golpe(D: Dictionary, ch: Dictionary, folga := 10.0) -> int:
	var st := status(D, ch)
	if st.is_empty():
		return 0
	var bruto: float = st.power
	for sp in st.cls.get("specializations", []):
		var a: Dictionary = sp.get("attributes", {})
		for sk in sp.get("skills", []):
			var b := _n(sk.get("base60"))
			var c := _n(sk.get("coefficient"))
			if not b and not c:
				continue
			bruto = maxf(bruto, maxf(b * (st.atq / maxf(1, _n(a.get("atq60"), 1))) + st.atq * c, b * (st.mag / maxf(1, _n(a.get("mag60"), 1))) + st.mag * c))
	return int(ceil(bruto * maxf(1, st.critDmg) * folga))

# ---------------------------------------------------------------- monstros
# monstro do jeito que luta (game.json → balanco): o mobEfetivo do HTML
static func efetivo(D: Dictionary, t) -> Variant:
	var B = D.get("game", {}).get("balanco")
	if not t is Dictionary or not B is Dictionary or t.has("_doc"):
		return t
	var i := clampi(roundi(_n(t.get("level"), 1)), 1, 60) - 1
	var f := func(k, v) -> Variant:
		if v == null:
			return v
		var tab = B.get(k)
		var m := float(tab[i]) if tab is Array and i < tab.size() and tab[i] != null else 1.0
		return maxf(1.0 if float(v) > 0 else 0.0, roundf(float(v) * m))
	var o: Dictionary = t.duplicate()
	o._doc = {"hp": t.get("hp"), "atq": t.get("atq"), "def": t.get("def"), "mdef": t.get("mdef")}
	o.hp = f.call("fHP", t.get("hp"))
	o.atq = f.call("fATK", t.get("atq"))
	o.def = f.call("fDEF", t.get("def"))
	o.mdef = f.call("fDEF", t.get("mdef"))
	return o

# o mesmo monstro com a força do nível N (masmorra da missão do tutorial); não dá XP
static func escalar_para(D: Dictionary, t: Dictionary, N: int) -> Dictionary:
	var comuns := []
	for r in D.get("regions", {}).get("regions", []):
		for m in r.get("monsters", []):
			if m.get("category") == "comum" and _n(m.get("level")) > 0 and _n(m.get("hp")) > 0:
				comuns.append(m)
	if t.is_empty() or comuns.is_empty() or N <= 0:
		return t
	var ref := func(lv) -> Dictionary:
		var best: Dictionary = comuns[0]
		for m in comuns:
			if absf(float(m.level) - lv) < absf(float(best.level) - lv):
				best = m
		return efetivo(D, best)
	var a: Dictionary = ref.call(_n(t.get("level"), 1))
	var b: Dictionary = ref.call(N)
	var r := func(k) -> float: return float(b[k]) / float(a[k]) if _n(a.get(k)) > 0 and _n(b.get(k)) > 0 else 1.0
	var f := func(v, k) -> Variant: return v if v == null else maxf(1.0 if float(v) > 0 else 0.0, roundf(float(v) * r.call(k)))
	var o := t.duplicate()
	o.level = N
	o.hp = f.call(t.get("hp"), "hp")
	o.atq = f.call(t.get("atq"), "atq")
	o.def = f.call(t.get("def"), "def")
	o.mdef = f.call(t.get("mdef"), "def")
	o.xp = 0
	return o

# animais selvagens da região (animals.json → wild[].faixa: a faixa onde cai o nível de entrada da região; sem faixa = pelo bioma)
static func fauna_da_regiao(D: Dictionary, r: Dictionary, pack) -> Array:
	var out := []
	var W: Dictionary = D.get("animals", {}).get("wild", {})
	for id in W:
		var w: Dictionary = W[id]
		if w.get("guardado"):
			continue
		var ok: bool
		if w.get("faixa") is Array:
			ok = not r.is_empty() and _n(r.get("levelMin")) >= float(w.faixa[0]) and _n(r.get("levelMin")) <= float(w.faixa[1])
		else:
			ok = pack in w.get("biomes", [])
		if ok:
			out.append([id, w])
	return out

static func fauna(D: Dictionary, w: Dictionary, lv) -> Dictionary:
	var F: Dictionary = D.get("servidor", {}).get("combate", {}).get("fauna", {})
	var L := float(lv)
	var o := {"name": w.get("name"), "level": lv, "hp": _n(F.get("vidaBase")) + L * _n(F.get("vidaPorNivel")),
		"atq": (_n(F.get("ataqueBase")) + L * _n(F.get("ataquePorNivel"))) if w.get("aggressive") else 0,
		"def": _n(F.get("defesaBase")) + L * _n(F.get("defesaPorNivel")), "xp": _n(F.get("xpBase")) + L * _n(F.get("xpPorNivel")),
		"category": "comum", "passive": not w.get("aggressive", false), "drops": w.get("drops"), "fauna": true}
	if w.get("scale"):
		o.scale = w.scale
	return o

static func fauna_visual(w: Dictionary, rid, pack) -> Dictionary:
	for o in w.get("visualLugar", []):
		if rid in o.get("regioes", []) or pack in o.get("biomas", []):
			return {"sprite": o.get("sprite", w.get("sprite")), "nome": o.get("nome")}
	return {"sprite": w.get("sprite"), "nome": null}

static func naval_reserva(D: Dictionary, r: Dictionary) -> Dictionary:
	var f: Dictionary = D.game.naval.fallback
	var soma := 0.0
	for m in r.monsters:
		soma += float(m.level)
	var lv := roundi(soma / r.monsters.size())
	return {"name": "%s de %s" % [f.name, r.name], "level": lv, "hp": roundi(float(f.hpPerLv) * lv + 60), "atq": roundi(float(f.atqPerLv) * lv + 6), "def": roundi(float(f.defPerLv) * lv + 4), "xp": roundi(float(f.xpPerLv) * lv + 20), "category": "comum", "naval": true}

static func pirata(D: Dictionary, lv: int) -> Dictionary:
	var Pi: Dictionary = D.game.naval.pirate
	return {"name": "%s Lv%d" % [Pi.name, lv], "level": lv, "hp": float(Pi.hpBase) + float(Pi.hpPerLv) * lv, "atq": roundi(float(Pi.atqBase) + float(Pi.atqPerLv) * lv), "def": roundi(float(Pi.defPerLv) * lv), "xp": float(Pi.xpPerLv) * lv, "category": "raro", "pirate": true, "proj": "canhao", "coinMult": Pi.get("coinMult"), "drops": "material regional"}

# a descrição do monstro → o tipo de verdade ({} = não existe). d:
#   { r, n } monstro da região r com o nome n · el: 1 elite · nv: 1 do mar   |  { f, r } fauna f na região r
#   { nf: r } monstro do mar da reserva   |  { pi: r, n? } navio pirata
static func tipo(D: Dictionary, d) -> Dictionary:
	if not d is Dictionary:
		return {}
	var s := func(v) -> bool: return v is String and v.length() <= 80
	if s.call(d.get("ch")):   # chefe (bosses.json): o mesmo monstro de chefes.js do HTML (vida pela curva de progressão × vidaMult)
		var B: Dictionary = D.get("bosses", {})
		var cd = B.get("chefes", {}).get(d.ch)
		if not cd is Dictionary:
			return {}
		var tc = efetivo(D, {"name": cd.nome, "level": cd.nivel, "hp": cd.vida, "atq": cd.ataque, "def": cd.defesa, "xp": cd.xp, "category": "chefe", "familia": "CHEFE",
			"coinMult": B.get("geral", {}).get("escala", {}).get("moedas", 1), "ownDrops": [], "bolsa": cd.get("bolsa"), "chefe": d.ch, "sprite": cd.get("sprite")})
		var vm := float(B.get("geral", {}).get("vidaMult", 1))
		if vm != 1:
			tc.hp = roundf(float(tc.hp) * vm)
		return {"t": tc, "elite": false, "naval": false, "rid": null, "chave": "ch:" + str(d.ch)}
	if s.call(d.get("f")):
		var r := reg(D, d.get("r"))
		var w = D.get("animals", {}).get("wild", {}).get(d.f)
		if r.is_empty() or not w is Dictionary:
			return {}
		return {"t": efetivo(D, fauna(D, w, r.levelMin)), "elite": false, "naval": false, "rid": r.id, "chave": "f:%s:%s" % [d.f, r.id]}
	if s.call(d.get("nf")):
		var r := reg(D, d.nf)
		if r.get("monsters", []).is_empty() or not D.get("game", {}).get("naval"):
			return {}
		return {"t": efetivo(D, naval_reserva(D, r)), "elite": false, "naval": true, "rid": r.id, "chave": "nf:" + r.id}
	if s.call(d.get("pi")):
		var r := reg(D, d.pi)
		if r.get("monsters", []).is_empty() or not D.get("game", {}).get("naval", {}).get("pirate"):
			return {}
		var base = null
		if s.call(d.get("n")):
			for m in r.monsters:
				if m.name == d.n:
					base = m
		else:
			base = naval_reserva(D, r)
		if base == null:
			return {}
		return {"t": efetivo(D, pirata(D, int(base.level))), "elite": false, "naval": true, "rid": r.id, "chave": "pi:%s:%s" % [r.id, d.get("n", "")]}
	if s.call(d.get("r")) and s.call(d.get("n")):
		var r := reg(D, d.r)
		var t = null
		for m in r.get("monsters", []):
			if m.name == d.n:
				t = m
				break
		if t == null:
			return {}
		var tt: Dictionary = t
		if d.get("nv"):
			tt = t.duplicate()
			tt.naval = true
		return {"t": efetivo(D, tt), "elite": _b(d.get("el")) and t.get("category") == "elite", "naval": _b(d.get("nv")), "rid": r.id, "chave": "r:%s:%s:%d" % [r.id, d.n, 1 if d.get("el") else 0]}
	return {}

# ---------------------------------------------------------------- bolsinha (items.json → bolsas): abrir UMA
static func bolsa(D: Dictionary, id, nivel_saqueador := 1, bonus_drop := 0.0, rnd := Callable()) -> Dictionary:
	var B = D.get("items", {}).get("bolsas", {}).get(id)
	var I: Dictionary = D.get("items", {}).get("items", {})
	if not B is Dictionary:
		return {}
	var mult := (1 + nivel_saqueador * 0.01) * (1 + bonus_drop)
	var itens := {}
	var equips := []
	var tx := taxa_drop(D)
	var ret := retirados(D)
	var ex = B.get("extra")
	if D.get("game", {}).get("drops", {}).get("bolsaMateriais") != false and ex is Dictionary and ex.get("itens", []).size() and _r(rnd) < float(ex.chance) * mult * tx:   # dono 30/10 (HTML 8.438): bolsinha sem material
		var W: Array = ex.get("pesos") if ex.get("pesos") is Array else ex.itens.map(func(_x): return 1)
		var tot := 0.0
		for w in W:
			tot += float(w)
		var r := _r(rnd) * tot
		var j := 0
		while j < W.size() - 1:
			r -= float(W[j])
			if r < 0:
				break
			j += 1
		var rq := _r(rnd)
		var Cd: Array = ex.get("cadeia", [1, 0.5, 0.25])
		if not ret.has(ex.itens[j]):
			itens[ex.itens[j]] = maxi(1, Cd.filter(func(c): return rq < float(c) * mult).size())
	if _r(rnd) < _n(B.get("equipChance"), 0.01) * mult * tx:
		var pool := I.keys().filter(func(k): return I[k].get("use") == "equip" and I[k].get("plano") and not I[k].get("pvp") and not I[k].get("legacy") and I[k].get("level") == B.get("nivel"))
		if pool.size():
			var e = pool[int(floor(_r(rnd) * pool.size()))]
			if I.get(e, {}).get("pvpId") and _r(rnd) < _n(I[e].get("chancePvp"), 0.5):
				e = I[e].pvpId
			equips.append({"id": e, "rarity": Regras.roll_raridade(D, "drop", mult, rnd)})
	var faixas: Array = D.items.get("bolsasDinheiro", [[1, 1, 3]])
	var r2 := _r(rnd)
	var faixa = null
	for f in faixas:
		if r2 < float(f[0]):
			faixa = f
			break
		r2 -= float(f[0])
	if faixa == null:
		faixa = faixas[0]
	var base := _n(B.get("dinheiroBase"))
	var dinheiro := maxi(1 if base > 0 else 0, roundi(base * (float(faixa[1]) + _r(rnd) * (float(faixa[2]) - float(faixa[1]))) * mult))
	var OB = D.get("game", {}).get("drops", {}).get("ouroBolsa", {}).get(str(int(_n(B.get("nivel"), 1))))   # dono 30/10 (HTML 8.438): "bolsinhas mais fracas dão 1, vai subindo devagarzinho"
	if OB is float or OB is int:
		dinheiro = int(OB)
	return {"itens": itens, "equips": equips, "dinheiro": dinheiro, "xpSaqueador": roundi(4 + float(B.get("nivel", 1)) / 2)}

static func xp_caca(t: Dictionary) -> int:
	return maxi(2, roundi(_n(t.get("level"), 1) / 2)) * (3 if t.get("passive") else 1)

# ---------------------------------------------------------------- saque da morte (as MESMAS tabelas e chances do HTML)
static func retirados(D: Dictionary) -> Dictionary:
	var s := {}
	for x in D.get("game", {}).get("drops", {}).get("retirados", []):
		s[x] = true
	return s

static func taxa_drop(D: Dictionary) -> float:
	var v = D.get("game", {}).get("drops", {}).get("taxaDrop")
	return float(v) if (v is float or v is int) and float(v) >= 0 else 1.0

# mob = { t (efetivo), elite, naval, rid }; o = { bonusDrop, masm, rnd } → { itens: [{ id, q, de, meta?, ab?, ac? }], bronze, xp }
static func saque(D: Dictionary, mob: Dictionary, o := {}) -> Dictionary:
	var rnd: Callable = o.get("rnd", Callable())
	var I: Dictionary = D.get("items", {}).get("items", {})
	var t: Dictionary = mob.t
	var out := []
	var bonus := _n(o.get("bonusDrop"))
	var ret := retirados(D)
	var dar := func(id, q, de, x := {}) -> void:
		if not I.has(id) or not (float(q) >= 1) or ret.has(id):
			return
		var e := {"id": id, "q": int(q), "de": de}
		e.merge(x)
		out.append(e)
	var tem_bolsa: bool = t.get("bolsa") != null and I.has(t.get("bolsa"))
	# dono 30/10 (HTML 8.438): só a bolsinha (100%; elite 2) e o material do PRÓPRIO monstro (cadeia 1/2/3); couro só esfolando, carne só da fazenda;
	# ouro só abrindo as bolsinhas (game.json → drops.materialProprio)
	var MP = D.get("game", {}).get("drops", {}).get("materialProprio")
	if MP is Dictionary and MP.get("ativo") and (tem_bolsa or t.get("fauna")):
		if tem_bolsa:
			dar.call(t.bolsa, 2 if (mob.get("elite") or t.get("category") == "elite") else 1, "bolsa")
		var proprio = null
		for e2 in t.get("matsKill", []):
			if proprio == null and not e2.get("abaixo") and not e2.get("acima"):
				proprio = e2
		if proprio != null and not t.get("fauna"):
			var r3 := _r(rnd)
			var q3: int = (MP.get("cadeia", [0.14, 0.04, 0.01]) as Array).filter(func(c): return r3 < float(c) * (1 + bonus)).size()
			if q3:
				dar.call(proprio.item, q3, "mats")
		if MP.get("materialChefe") != false:
			material_chefe(D, mob, o, dar, rnd, bonus)
		var sem_ouro: bool = MP.get("ouroMonstro") == false or (t.get("fauna") and MP.get("faunaSemOuro"))
		return {"itens": out, "bronze": 0 if sem_ouro else moedas(D, mob, rnd), "xp": _n(t.get("xp"))}
	if tem_bolsa:
		dar.call(t.bolsa, 2 if (mob.get("elite") or t.get("category") == "elite") else 1, "bolsa")
	else:
		roll_drops(D, t, dar, rnd)
	creature_drop(D, mob, dar, rnd, bonus)
	if not tem_bolsa:
		weapon_drop(D, mob, dar, rnd)
	else:
		mats_kill(D, t, dar, rnd, bonus)
	material_chefe(D, mob, o, dar, rnd, bonus)
	return {"itens": out, "bronze": moedas(D, mob, rnd), "xp": _n(t.get("xp"))}

static func material_chefe(D: Dictionary, mob: Dictionary, o: Dictionary, dar: Callable, rnd: Callable, bonus: float) -> void:
	var MC = D.get("game", {}).get("materiaisChefe")
	var B = D.get("bosses", {}).get("chefes")
	var M = D.get("masmorras", {}).get("masmorras")
	if not MC is Dictionary or not MC.get("ativo") or not B is Dictionary or mob.get("naval"):
		return
	var mat_de := func(bid) -> Variant:
		for x in B.get(bid, {}).get("saque", []) if B.get(bid) is Dictionary else []:
			if "_DROPM_" in str(x.get("item", "")):
				return x.item
		return null
	if o.get("masm"):
		var it = mat_de.call(M.get(o.masm, {}).get("chefe") if M is Dictionary else null)
		if it and _r(rnd) < _n(MC.get("chanceDentro")) * (1 + bonus) * taxa_drop(D):
			dar.call(it, 1, "chefeMat")
		return
	if _n(mob.t.get("level"), 1) < _n(MC.get("nivelMinFora"), 55):
		return
	var todos: Array = B.keys().map(func(k): return mat_de.call(k)).filter(func(x): return x != null)
	if todos.is_empty():
		return
	var em := _n(MC.get("eliteMult"), 1) if (mob.get("elite") or mob.t.get("category") == "elite") else 1.0
	if _r(rnd) < _n(MC.get("chanceFora")) * em * (1 + bonus) * taxa_drop(D):
		dar.call(todos[int(floor(_r(rnd) * todos.size()))], 1, "chefeMat")

static func roll_drops(D: Dictionary, t: Dictionary, dar: Callable, rnd: Callable) -> void:
	var table = D.get("materials", {}).get("dropsMonstro")
	if not table is Array or t.get("ownDrops"):
		return
	var lower := str(t.get("name")).to_lower()
	for d in table:
		var words := Array(str(d.monstro).to_lower().split(" ")).filter(func(w): return w.length() > 3)
		if not words.any(func(w): return w in lower):
			continue
		if _r(rnd) >= str(d.chance).to_int() / 100.0 * taxa_drop(D):
			continue
		var qs := str(d.get("qtd", d.get("quantidade", "1"))).split("-")
		var qmin := qs[0].to_int()
		var qmax := qs[1].to_int() if qs.size() > 1 else 0
		dar.call(d.id, qmin + int(floor(_r(rnd) * (qmax - qmin + 1))) if qmin and qmax else 1, "mat", {"nome": d.get("nome")})

static func weapon_drop(D: Dictionary, mob: Dictionary, dar: Callable, rnd: Callable) -> void:
	var AD = D.get("items", {}).get("armasDrop")
	var t: Dictionary = mob.t
	if not AD is Dictionary:
		return
	var lv := -1
	for k in AD:
		var n := str(k).to_int()
		if n <= _n(t.get("level"), 1) and n > lv:
			lv = n
	if lv < 1:
		return
	var f: Dictionary = AD[str(lv)]
	if _r(rnd) >= float(f.chance) * (2.0 if mob.get("elite") else 1.0) * taxa_drop(D):
		return
	var id = f.itens[int(floor(_r(rnd) * f.itens.size()))]
	var def = D.items.items.get(id)
	if def is Dictionary and def.get("pvpId") and _r(rnd) < _n(def.get("chancePvp"), 0.5):
		id = def.pvpId
	dar.call(id, 1, "arma", {"meta": {"rarity": Regras.roll_raridade(D, "drop", 1, rnd)}})

static func moedas(D: Dictionary, mob: Dictionary, rnd := Callable()) -> int:
	var Dr: Dictionary = D.get("game", {}).get("drops", {})
	var t: Dictionary = mob.t
	if not mob.get("elite") and t.get("category") != "chefe" and _r(rnd) >= _n(Dr.get("moedaChance"), 1):
		return 0
	var tab: Array = Dr.get("coinByLevel", [])
	var row = null
	for r in tab:
		if _n(t.get("level")) <= float(r[0]):
			row = r
			break
	if row == null:
		row = tab[-1] if tab.size() else [60, 8, 30]
	var v := int(row[1]) + int(floor(_r(rnd) * (int(row[2]) - int(row[1]) + 1)))
	return roundi(v * (_n(Dr.get("eliteCoinMult"), 2) if mob.get("elite") else 1.0) * _n(t.get("coinMult"), 1))

static func mats_kill(D: Dictionary, t: Dictionary, dar: Callable, rnd: Callable, bonus := 0.0) -> void:
	var dm := (1 + bonus) * taxa_drop(D)
	for e in t.get("matsKill", []):
		var r := _r(rnd)
		var q: int = e.cadeia.filter(func(c): return r < float(c) * dm).size()
		if q:
			dar.call(e.item, q, "mats", {"ab": _b(e.get("abaixo")), "ac": _b(e.get("acima"))})

static func creature_drop(D: Dictionary, mob: Dictionary, dar: Callable, rnd: Callable, bonus := 0.0) -> void:
	var t: Dictionary = mob.t
	var I: Dictionary = D.items.items
	var give := func(id, q) -> void: dar.call(id, q, "criatura")
	var tx := taxa_drop(D)
	var roll := func(e) -> int:
		if _r(rnd) < float(e.chance) * (1 + bonus) * tx:
			return int(e.qty[0]) + int(floor(_r(rnd) * (int(e.qty[1]) - int(e.qty[0]) + 1)))
		return 0
	if t.get("ownDrops") or t.get("dropTable"):
		for e in t.get("ownDrops", []) if t.get("ownDrops") is Array else []:
			give.call(e.item, roll.call(e))
		var tb: Array = D.get("drop_tables", {}).get("tables", {}).get(t.get("dropTable", ""), []) if t.get("dropTable") else []
		if tb.size():
			var w := 0.0
			for e in tb:
				w += float(e.chance)
			var r := _r(rnd) * w
			var esc: Dictionary = tb[0]
			for x in tb:
				r -= float(x.chance)
				if r < 0:
					esc = x
					break
			give.call(esc.item, roll.call(esc))
		if mob.get("elite") or t.get("category") == "elite":
			var fd = t.get("dropFamilia")
			var fam: Array = D.items.get("familiaDrops", {}).get(t.get("familia", ""), []).duplicate() if t.get("familia") else []
			if fd is Dictionary and fam.size() and _r(rnd) < float(fd.chance) * tx:
				var n := int(fd.qtd[0]) + int(floor(_r(rnd) * (int(fd.qtd[1]) - int(fd.qtd[0]) + 1)))
				while n > 0 and fam.size():
					n -= 1
					var k := int(floor(_r(rnd) * fam.size()))
					var it = fam[k]
					fam.remove_at(k)
					give.call(it, 1 + int(floor(_r(rnd) * 2)))
			for e in D.get("drop_tables", {}).get("tables", {}).get("elite", []):
				give.call(e.item, roll.call(e))
			if not t.get("bolsa") and _r(rnd) < _n(D.game.get("drops", {}).get("eliteEquipChance"), 0.1):
				var eq := _equips_ate(I, _n(t.get("level")), true)
				if eq.size():
					give.call(eq[int(floor(_r(rnd) * eq.size()))], 1)
		return
	var Dr = D.get("game", {}).get("drops")
	if not Dr is Dictionary or t.get("drops") is Array:
		for it in t.get("drops") if t.get("drops") is Array else []:
			if _r(rnd) < 0.8:
				give.call(it, 1)
		return
	var words := Array(str(t.get("drops", "")).to_lower().replace(";", "/").replace(",", "/").split("/")).map(func(w): return w.strip_edges()).filter(func(w): return w != "")
	var pick_word := func(lista: Array) -> Variant:
		var ok := []
		for w in lista:
			var achou = null
			for k in Dr.words:
				if k in w:
					achou = k
					break
			if achou != null and not achou in Dr.get("ignore", []):
				ok.append(achou)
		return ok[int(floor(_r(rnd) * ok.size()))] if ok.size() else null
	var rx := RegEx.create_from_string("(\\d+)\\D+(\\d+)?")
	var m := rx.search(str(t.get("chance", "60–85%")))
	var lo := float(m.get_string(1)) if m else 60.0
	var hi := float(m.get_string(2)) if m and m.get_string(2) != "" else lo
	var chance := (lo + _r(rnd) * (hi - lo)) / 100.0
	var cat: String = "elite" if mob.get("elite") else str(t.get("category", "comum"))
	var qq: Array = Dr.get("qty", {}).get(cat, [1, 2])
	var q := int(qq[0]) + int(floor(_r(rnd) * (int(qq[1]) - int(qq[0]) + 1)))
	if _r(rnd) < (0.9 if mob.get("elite") else chance):
		var w = pick_word.call(words)
		if w == null or Dr.words.get(w) == "regional":
			var pool := []
			for x in reg(D, mob.get("rid")).get("monsters", []):
				if x.get("category") != "elite":
					pool.append_array(Array(str(x.get("drops")).to_lower().split("/")))
			w = pick_word.call(pool)
			if w == null:
				w = "carne"
		give.call(Dr.words.get(w), q)
	if mob.get("elite"):
		if _r(rnd) < float(Dr.get("eliteEquipChance", 0)):
			var eq := _equips_ate(I, _n(t.get("level")), false)
			if eq.size():
				give.call(eq[int(floor(_r(rnd) * eq.size()))], 1)
		give.call("ITM_DROP_ELITE_v01", 1)

# os 12 equipamentos de nível mais alto até o nível do monstro (na ordem do HTML: Object.entries + sort estável por nível)
static func _equips_ate(I: Dictionary, nivel: float, novo: bool) -> Array:
	var l := []
	for k in I:
		var it: Dictionary = I[k]
		if it.get("use") == "equip" and not it.get("chefe") and _n(it.get("level"), 1) <= nivel and (not novo or (not it.get("legacy") and not it.get("pvp"))):
			l.append([k, _n(it.get("level"), 1), l.size()])
	l.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[2] < b[2]))
	return l.slice(0, 12).map(func(x): return x[0])

# ---------------------------------------------------------------- curas decididas pelo servidor
static func pocao(D: Dictionary, ch: Dictionary, id) -> Dictionary:
	var it = D.get("items", {}).get("items", {}).get(id)
	var h = it.get("heal") if it is Dictionary else null
	if not h is Dictionary:
		return {}
	var st := status(D, ch)
	if st.is_empty():
		return {}
	if h.get("hp") and h.get("mana"):   # dono 01/11 (HTML 8.462): Poção Revigorante — vida e mana juntas
		return {"kind": "ambos", "cura": roundi(st.maxHp * float(h.hp) / 100.0 * (1 + st.curaRecebida)), "curaMana": roundi(st.maxMana * float(h.mana) / 100.0)}
	if h.get("hp"):
		return {"kind": "hp", "cura": roundi(st.maxHp * float(h.hp) / 100.0 * (1 + st.curaRecebida))}
	if h.get("mana"):
		return {"kind": "mana", "cura": roundi(st.maxMana * float(h.mana) / 100.0)}
	return {}
