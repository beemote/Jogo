extends Node
class_name HabilidadesServidor
# HABILIDADES DECIDIDAS NO SERVIDOR (server/src/habilidades.js + castSkill/resolveSkill/hitMob do HTML). O aparelho só PEDE ("hab:usar"
# { id, alvo, ponto, dir }) e mostra; aqui o servidor confere (habilidade da classe, liberada pelo nível, recarga, mana, alcance) e faz:
#   • DANO pela fórmula oficial do Documento de Combate V1 (Raw = base60 × atributo/atributo60 + atributo × coeficiente, × cristal de poder
#     × estágio do nível → Combate.golpe_no_monstro: precisão, defesa física/mágica, crítico) na FORMA da habilidade: alvo único, área no
#     ponto escolhido, leque ou linha na direção, em volta de você;
#   • CURA (curaFormula do HTML), ESCUDO (Barreira), BÔNUS no personagem (ch.buffsServidor — Força, Impulso, Regeneração, Bênção do Bosque,
#     Tônico da Longevidade, Invisibilidade, Tocaia…) e EFEITOS NOS MONSTROS (game.json → efeitos: Agonia, Sangramento, Toxina, Veneno,
#     Queimadura com dano a cada segundo; Atordoamento, Enraizamento, Desaceleração, Fraqueza, Zero Absoluto, Mandinga);
#   • o que cada habilidade das classes iniciais faz de especial (combatProfile: teleporte e atordoamento da Investida, Barreira do Baluarte,
#     armadilha de dentes, névoa tóxica, rolamento, bote, pacto de sangue…). Habilidades sem regra própria usam a regra geral pela forma.
# Os outros jogadores perto veem o efeito ("fx"). Animações próprias de cada habilidade, cristais com efeitos especiais e os pets: aos poucos.

const TS := 29
signal mostrar(cx: Dictionary, msg: Dictionary)

var mundo: MundoServidor
var monstros: Monstros
var vida: Vida
var combate: CombateServidor
var seg: Seguranca
var mapa: Mapa
var _agendados := []
var _areas := []        # névoas e armadilhas no chão: { tipo, x, y, raio, ate, cx, sk, raw, proxT, usado }
var _mapa_atual := "mundo"   # o mapa de quem está usando a habilidade (mundo ou masmorra): só os monstros dele
var _cura_cont := []    # curas contínuas (Rejuvenescer): { cx, valor, resta, proxT }
var _t := 0.0

func _init(mu: MundoServidor, mo: Monstros, vi: Vida, co: CombateServidor, s: Seguranca, m: Mapa) -> void:
	mundo = mu
	monstros = mo
	vida = vi
	combate = co
	seg = s
	mapa = m

var pvp: PvpServidor   # PvP com habilidade (servidor/pvp_servidor.gd)

static func D() -> Dictionary:
	return Dados.tabelas

static func agora_ms() -> int:
	return Time.get_ticks_msec()

static func agora_unix() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

# ---------------------------------------------------------------- bônus do personagem (ch.buffsServidor)
static func buff(ch: Dictionary, tb: String) -> Dictionary:
	for b in ch.get("buffsServidor", []) if ch.get("buffsServidor") is Array else []:
		if b.get("talentBuff") == tb and int(b.get("until", 0)) > agora_unix():
			return b
	return {}

static func por_buff(ch: Dictionary, tb: String, ms: int, extra := {}) -> Dictionary:
	if not ch.get("buffsServidor") is Array:
		ch.buffsServidor = []
	var agora := agora_unix()
	ch.buffsServidor = ch.buffsServidor.filter(func(b): return int(b.get("until", 0)) > agora and not (b.get("talentBuff") == tb and not extra.get("_soma", false)))
	var BT: Dictionary = Dados.obter("game").get("buffsTalento", {}).get(tb, {}) if Dados.obter("game").get("buffsTalento", {}).get(tb) is Dictionary else {}
	var b := {"talentBuff": tb, "nome": BT.get("nome", tb), "until": agora + ms, "icone": BT.get("icone"), "cor": BT.get("cor")}
	b.merge(extra, true)
	b.erase("_soma")
	ch.buffsServidor.append(b)
	return b

static func tirar_buff(ch: Dictionary, tb: String) -> void:
	if ch.get("buffsServidor") is Array:
		ch.buffsServidor = ch.buffsServidor.filter(func(b): return b.get("talentBuff") != tb)

# multiplicador do dano causado pelos bônus (Força: +5% por acúmulo)
static func mult_dano(ch: Dictionary) -> float:
	var f := buff(ch, "forca")
	var BT: Dictionary = Dados.obter("game").get("buffsTalento", {}).get("forca", {})
	return 1.0 + float(BT.get("danoPorAcumulo", 0.05)) * int(f.get("stacks", 1)) if not f.is_empty() else 1.0

# ---------------------------------------------------------------- efeitos nos monstros
func aplicar_ef(m: Dictionary, tipo: String, n: int, ms: int, cx: Dictionary) -> void:
	if m.morto:
		return
	var agora := agora_ms()
	var E: Dictionary = D().game.get("efeitos", {}).get(tipo, {}) if D().game.get("efeitos", {}).get(tipo) is Dictionary else {}
	var ef: Dictionary = m.ef
	match tipo:
		"atordoamento":
			ef.frozenUntil = maxi(int(ef.get("frozenUntil", 0)), agora + ms)
		"enraizamento":
			ef.raizAte = maxi(int(ef.get("raizAte", 0)), agora + ms)
		"desaceleracao":
			ef.slowUntil = maxi(int(ef.get("slowUntil", 0)), agora + ms)
		"fraqueza":
			ef.fraqN = mini(int(E.get("maxAcumulos", 8)), (int(ef.get("fraqN", 0)) if int(ef.get("fraqAte", 0)) > agora else 0) + n)
			ef.fraqAte = agora + ms
		"zeroAbsoluto":
			ef.zeroN = mini(int(E.get("maxAcumulos", 8)), (int(ef.get("zeroN", 0)) if int(ef.get("zeroAte", 0)) > agora else 0) + n)
			ef.zeroAte = agora + ms
		"mandinga":
			ef.mandAte = maxi(int(ef.get("mandAte", 0)), agora) + ms   # acumula na duração
		"agonia", "sangramento", "toxina", "veneno", "queimadura", "queimaduraFrio":   # dano contínuo: acumula poder
			if not ef.has("dots"):
				ef.dots = {}
			var d = ef.dots.get(tipo)
			var antes: int = int(d.n) if d is Dictionary and int(d.ate) > agora else 0
			ef.dots[tipo] = {"n": mini(int(E.get("maxAcumulos", 10)), antes + n), "ate": agora + ms, "de": cx.id, "prox": agora + 1000}
	monstros.atingido(m, cx, 1)
	mostrar.emit(cx, {"t": "mob:ef", "id": m.id, "ef": tipo})

# o dano contínuo de cada segundo (agonia: Poder Mágico × 0,1 por acúmulo; sangramento/toxina: ATQ × fração por acúmulo)
func _dots(agora: int) -> void:
	for m in monstros.mobs.values():
		if m.morto or not m.ef.has("dots"):
			continue
		for tipo in m.ef.dots.keys():
			var d: Dictionary = m.ef.dots[tipo]
			if agora > int(d.ate):
				m.ef.dots.erase(tipo)
				continue
			if agora < int(d.prox):
				continue
			d.prox = int(d.prox) + 1000
			var cx = mundo.conexoes.get(d.de)
			if cx == null or cx.get("ch") == null:
				continue
			var E: Dictionary = D().game.efeitos.get(tipo, {})
			var st := Combate.total(D(), cx.ch)
			var mag: bool = E.get("dano") == "magico" or E.has("danoPorAcumuloMag")
			var por := float(E.get("danoPorAcumuloMag", E.get("danoPorAcumuloAtq", 0.05)))
			var base := float(st.mag if mag else st.atq) * por * int(d.n) * mult_dano(cx.ch)
			var defm := Combate.mob_mdef(D(), m.t) * (1 - (float(D().game.efeitos.get("mandinga", {}).get("reducaoResist", 0.2)) if int(m.ef.get("mandAte", 0)) > agora else 0.0)) if mag else float(m.t.get("def", 0))
			var dano := maxi(1, roundi(base * 100.0 / (100.0 + defm)))
			_ferir(cx, m, dano, false, tipo)

# tira a vida do monstro (golpe já decidido), avisa quem bateu e decide a morte
func _ferir(cx: Dictionary, m: Dictionary, dano: int, crit: bool, origem := "") -> void:
	if m.morto:
		return
	m.hp -= dano
	monstros.atingido(m, cx, dano)
	mostrar.emit(cx, {"t": "mob:dano", "id": m.id, "d": dano, "c": crit, "o": origem})
	if m.hp <= 0:
		monstros.morreu(m, cx)

# ---------------------------------------------------------------- o pedido
func usar(cx: Dictionary, msg: Dictionary) -> Dictionary:
	if cx.get("ch") == null or cx.get("pos") == null:
		return {"erro": "Personagem ainda não carregado."}
	if vida.morto(cx):
		return {"erro": "morto"}
	var dd := D()
	var ch: Dictionary = cx.ch
	var sk := Hab.skill(dd, ch, msg.get("id"))
	if sk.is_empty():
		return {"erro": "Essa habilidade não é da sua classe."}
	if int(ch.get("level", 1)) < int(Hab.n(sk, "unlockLevel", 1)):
		return {"erro": "%s libera no nível %d." % [sk.get("name", ""), int(Hab.n(sk, "unlockLevel", 1))]}
	if cx.pos.mapa != "mundo" and not str(cx.pos.mapa).begins_with("masm:"):   # no mundo e nas masmorras
		return {"erro": "Aqui não dá para usar habilidades."}
	_mapa_atual = str(cx.pos.mapa)
	var agora := agora_ms()
	if not cx.has("habPronto"):
		cx.habPronto = {}
	if agora < int(cx.habPronto.get(sk.id, 0)):
		return {"erro": "recarga", "falta": int(cx.habPronto[sk.id]) - agora}
	var st := Combate.total(dd, ch)
	var custo := Hab.custo(dd, ch, sk, st)
	var p := Vector2(float(cx.pos.x), float(cx.pos.y))
	var mira := Hab.mira(sk)
	var alcance := Hab.alcance(ch, sk)
	var alvo = null
	var ponto := p
	var alvo_jog = null   # habilidade de alvo único solta num JOGADOR (PvP — vsHabPvp do HTML, dono 16/10)
	if mira == "alvo" and pvp != null and msg.get("alvo") and pvp.por_jid(str(msg.alvo)) != null:
		alvo_jog = pvp.por_jid(str(msg.alvo))
		var e0: String = pvp.pode_atacar(cx, alvo_jog, alcance + 12)
		if e0 != "":
			return {"erro": e0}
		ponto = Vector2(float(alvo_jog.pos.x), float(alvo_jog.pos.y))
	elif mira == "alvo":
		alvo = monstros.mob(msg.get("alvo")) if msg.get("alvo") else null
		if alvo == null or alvo.morto:
			return {"erro": "%s: toque no monstro." % sk.get("name", "")}
		if p.distance_to(Vector2(alvo.x, alvo.y)) > alcance + 12:
			return {"erro": "longe", "alcance": alcance}
		ponto = Vector2(alvo.x, alvo.y)
	elif mira == "area":
		var q = msg.get("ponto")
		ponto = Vector2(float(q.x), float(q.y)) if q is Dictionary else p
		if p.distance_to(ponto) > alcance + 12:
			return {"erro": "longe", "alcance": alcance}
	var dir := Vector2.ZERO
	if mira == "direcao":
		var q2 = msg.get("ponto")
		dir = (Vector2(float(q2.x), float(q2.y)) - p).normalized() if q2 is Dictionary else Vector2({"left": -1, "right": 1}.get(str(msg.get("dir", "down")), 0), {"up": -1, "down": 1}.get(str(msg.get("dir", "down")), 0))
		if dir == Vector2.ZERO:
			dir = Vector2(0, 1)
	cx.ultGolpeDado = Time.get_ticks_msec()   # usar habilidade também é luta (HTML 8.443)
	if not vida.gastar_mana(cx, custo):
		return {"erro": "Mana insuficiente para %s." % sk.get("name", "")}
	var rec := Hab.recarga(dd, ch, sk, st)
	cx.habPronto[sk.id] = agora + int(rec)
	if not buff(ch, "invisibilidade").is_empty() and str(sk.get("combatProfile")) != "invisibilidade":
		_revelar(cx)
	var res := {"ok": true, "id": sk.id, "recargaMs": int(rec), "mana": custo, "alvo": alvo.id if alvo else null, "ponto": {"x": roundi(ponto.x), "y": roundi(ponto.y)}, "dir": {"x": dir.x, "y": dir.y}}
	var demora := int(Hab.n(sk, "fxDelayMs", 140))
	if sk.get("fxAt") == "projectile" and alvo != null:
		demora += int(p.distance_to(ponto) / (Hab.n(sk, "fxProjectileSpeed", 10) * TS) * 1000.0)
	res.demoraMs = demora
	if alvo != null or alvo_jog == null:
		_efeito(cx, sk, st, alvo, ponto, dir, demora, res)
	_pvp_hab(cx, sk, st, ponto, mira, alcance, alvo_jog, demora, res)
	vida.mandar(cx, true)
	cx.sujo = true
	# os outros perto veem a habilidade (EfeitosOutros.js do HTML)
	for o in mundo.conexoes.values():
		if o.id != cx.id and mundo.perto(cx, o):
			Rede.avisar(o.id, "fx", {"de": cx.jid, "sk": sk.id, "alvo": res.alvo, "ponto": res.ponto, "dir": res.dir})
	return res

# ---------------------------------------------------------------- o que a habilidade faz
# PvP COM HABILIDADE (vsHabPvp do HTML, dono 14/10): com o PK ligado, no evento ou contra a outra facção, a habilidade que causa dano também
# acerta os jogadores na área/no alcance (até 8; a de alvo único só 1). O golpe vale × pvp.danoMult e passa pelo balanço do PvP
# (servidor/pvp_servidor.gd → calcular: nível, classe, defesa, Resiliência, 25% da vida no máximo). Nas masmorras, não.
func _pvp_hab(cx: Dictionary, sk: Dictionary, st: Dictionary, ponto: Vector2, mira: String, alcance: float, alvo_jog, demora: int, res: Dictionary) -> void:
	if pvp == null or str(cx.pos.mapa) != "mundo" or (not Hab.n(sk, "base60", 0) and not Hab.n(sk, "coefficient", 0)) or sk.get("targetType") == "ally":
		return
	var p := Vector2(float(cx.pos.x), float(cx.pos.y))
	var c := p
	var r := alcance
	if mira == "area":
		c = ponto
		r = Hab.raio_area(D(), cx.ch, sk)
	elif sk.get("targetType") == "self":
		if sk.get("areaShape") == "single":
			return
		r = Hab.raio_area(D(), cx.ch, sk)
	var lista := []
	for o in mundo.conexoes.values():
		if o.id == cx.id or o.get("pos") == null or o.get("ch") == null or str(o.pos.mapa) != "mundo":
			continue
		var d := Vector2(float(o.pos.x), float(o.pos.y)).distance_to(c)
		if d <= r and pvp.pode_atacar(cx, o, p.distance_to(c) + r + 24) == "":
			lista.append([0.0 if o == alvo_jog else d, o])
	if lista.is_empty():
		return
	lista.sort_custom(func(a, b): return a[0] < b[0])
	var mag: bool = sk.get("damageType") == "magico"
	var C: Dictionary = D().game.get("combat", {})
	var raw := raw_de(sk, st, cx.ch) * float(D().game.get("pvp", {}).get("danoMult", 0.85))
	var n := 8 if (mira == "area" or sk.get("areaShape") != "single") else 1
	var out := []
	for par in lista.slice(0, n):
		var o: Dictionary = par[1]
		var crit := randf() < minf(float(C.get("critCap", 0.4)), float(st.get("crit", 0)))
		var dv := maxf(1, roundf(raw * (float(C.get("critMult", 1.75)) if crit else 1.0)))
		var srv: Dictionary = pvp.calcular(cx, o, dv, mag)
		out.append({"id": o.jid, "dano": int(srv.get("dano", 0)), "esquivou": Combate._b(srv.get("esquivou")), "crit": crit, "x": float(o.pos.x), "y": float(o.pos.y)})
		depois(demora, func(): pvp.aplicar(cx, o, srv, mag))
	res.pvp = out

func raw_de(sk: Dictionary, st: Dictionary, ch: Dictionary) -> float:
	var a: Dictionary = st.spec.get("attributes", {})
	var mag: bool = sk.get("damageType") == "magico"
	var stat60 := float(a.get("mag60" if mag else "atq60", 1))
	var now := float(st.mag if mag else st.atq)
	var base := Hab.n(sk, "base60", 0) * (now / maxf(1, stat60))
	var coef := Hab.n(sk, "coefficient", 0)
	return (base + now * coef) * (1 + Hab.mods(ch, sk).power) * Hab.estagio(int(ch.get("level", 1))) * mult_dano(ch)

func cura_de(sk: Dictionary, st: Dictionary, ch: Dictionary) -> float:   # a conta da cura do HTML (resolveSkill → heals)
	var a: Dictionary = st.spec.get("attributes", {})
	var base := Hab.n(sk, "base60", 0) * (float(st.mag) / maxf(1, float(a.get("mag60", 1))))
	return maxf(1, roundf((base + 0.60 * float(st.mag) + 0.08 * float(st.maxHp)) * (1 + Hab.mods(ch, sk).power) * Hab.estagio(int(ch.get("level", 1))) * (1 + float(st.curaRecebida))))

# acerta um monstro com a habilidade (golpe decidido aqui; bônus de Tocaia/Invisibilidade no 1º golpe)
func acertar(cx: Dictionary, m: Dictionary, sk: Dictionary, st: Dictionary, raw: float) -> Dictionary:
	if m.morto:
		return {}
	var p := Vector2(float(cx.pos.x), float(cx.pos.y))
	var kills := float(cx.ch.get("statsSrv", {}).get("best:" + str(m.t.name), 0)) if cx.ch.get("statsSrv") is Dictionary else 0.0
	var g := Combate.golpe_no_monstro(D(), st, m.t, m.elite, raw, {"magico": sk.get("damageType") == "magico", "distanciaM": p.distance_to(Vector2(m.x, m.y)) / TS, "kills": kills, "mandinga": int(m.ef.get("mandAte", 0)) > agora_ms()})
	if g.errou:
		mostrar.emit(cx, {"t": "mob:dano", "id": m.id, "d": 0, "errou": true})
		return g
	_ferir(cx, m, int(g.dano), g.crit, str(sk.get("id", "")))
	return g

func _no_raio(c: Vector2, r: float) -> Array:
	return monstros.mobs.values().filter(func(o): return not o.morto and o.mapa == _mapa_atual and not o.passivo and Vector2(o.x, o.y).distance_to(c) <= r + Monstros.raio(o) * 0.5)

func _no_leque(p: Vector2, dir: Vector2, alcance: float, graus: float) -> Array:
	var cosmin := cos(deg_to_rad(maxf(graus, 30.0)))
	return monstros.mobs.values().filter(func(o):
		if o.morto or o.mapa != _mapa_atual or o.passivo:
			return false
		var v := Vector2(o.x, o.y) - p
		var d := v.length()
		return d <= alcance and (d < 20 or v.dot(dir) / d >= cosmin))

func _na_linha(p: Vector2, dir: Vector2, alcance: float, larg: float) -> Array:
	var fim := p + dir * alcance
	return monstros.mobs.values().filter(func(o):
		if o.morto or o.mapa != _mapa_atual or o.passivo:
			return false
		var q := Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.y), p, fim)
		return q.distance_to(Vector2(o.x, o.y)) <= larg / 2 + Monstros.raio(o) * 0.5)

func depois(ms: int, f: Callable) -> void:
	_agendados.append({"em": agora_ms() + ms, "fn": f})

# chão firme mais longe possível na direção (rolamento, investida): para antes da parede/água
func _ate_onde(de: Vector2, para: Vector2) -> Vector2:
	var ultimo := de
	var passos := maxi(1, ceili(de.distance_to(para) / 8.0))
	for i in range(1, passos + 1):
		var q := de.lerp(para, float(i) / passos)
		if not mapa.andavel(q.x, q.y):
			break
		ultimo = q
	return ultimo

func _mover(cx: Dictionary, para: Vector2, res: Dictionary) -> void:
	seg.liberar_salto(cx, 3000)
	cx.pos.x = para.x
	cx.pos.y = para.y
	cx.ultMundo = {"x": para.x, "y": para.y}
	if cx.has("mov"):
		cx.mov.ult = {"mapa": "mundo", "x": para.x, "y": para.y, "t": agora_ms()}
	res.mover = {"x": roundi(para.x), "y": roundi(para.y)}

func _revelar(cx: Dictionary) -> void:
	tirar_buff(cx.ch, "invisibilidade")
	cx.furtivoAte = 0

func _seiva(cx: Dictionary, n: int) -> int:   # Seiva do Druida (até 5): devolve quanto tem agora
	var b := buff(cx.ch, "seiva")
	var v := mini(5, int(b.get("stacks", 0)) + n)
	por_buff(cx.ch, "seiva", 30000, {"stacks": v})
	return v

func _efeito(cx: Dictionary, sk: Dictionary, st: Dictionary, alvo, ponto: Vector2, dir: Vector2, demora: int, res: Dictionary) -> void:
	var dd := D()
	var ch: Dictionary = cx.ch
	var p := Vector2(float(cx.pos.x), float(cx.pos.y))
	var perfil := str(sk.get("combatProfile", ""))
	var raw := raw_de(sk, st, ch)
	var raio := Hab.raio_area(dd, ch, sk)
	var alcance := Hab.alcance(ch, sk)
	var dur_mod: float = 1 + Hab.mods(ch, sk).duration
	var golpe_alvo := func(extra: Callable) -> void:   # alvo único (com o bônus de Tocaia no próximo)
		depois(demora, func():
			if alvo == null or alvo.morto:
				return
			var r := raw
			if not buff(ch, "tocaia").is_empty():
				r *= 1.5
				tirar_buff(ch, "tocaia")
			var g := acertar(cx, alvo, sk, st, r)
			if not g.is_empty() and not g.errou:
				extra.call(alvo, g))
	var nada := func(_m, _g): pass
	match perfil:
		# ---------------- Mago / Bruxo
		"bxSeta":
			golpe_alvo.call(func(m, _g): aplicar_ef(m, "agonia", 1, int(6000 * dur_mod), cx))
		"bxMaldicao":
			depois(demora, func():
				if alvo and not alvo.morto:
					aplicar_ef(alvo, "agonia", 3, int(10000 * dur_mod), cx)
					aplicar_ef(alvo, "mandinga", 1, int(6000 * dur_mod), cx))
		"esferaGelo":
			depois(demora, func():
				if alvo == null:
					return
				for m in _no_raio(Vector2(alvo.x, alvo.y), raio):
					var g := acertar(cx, m, sk, st, raw)
					if not g.is_empty() and not g.errou:
						aplicar_ef(m, "desaceleracao", 1, 3000, cx)
						aplicar_ef(m, "zeroAbsoluto", 1, 5000, cx))
		"bxPacto":
			var M := vida.maximos(cx)
			vida.aplicar_dano(cx, M.base * 0.15, "Pacto de Sangue")
			por_buff(ch, "forca", int(10000 * dur_mod), {"stacks": 2})
			res.buff = "forca"
		# ---------------- Guerreiro / Berserker
		"bkRasgo":
			golpe_alvo.call(func(m, _g): aplicar_ef(m, "sangramento", 3, int(6000 * dur_mod), cx))
		"egide":   # Baluarte: Barreira em você e golpe em volta
			var escudo := roundf((0.10 * float(st.maxHp) + 0.20 * float(st.def)) * (1 + Hab.mods(ch, sk).power) * Hab.estagio(int(ch.get("level", 1))))
			vida.escudo(cx, escudo, int(6000 * dur_mod))
			res.escudo = escudo
			depois(demora, func():
				for m in _no_raio(p, raio):
					acertar(cx, m, sk, st, raw))
		"bkBrado":
			por_buff(ch, "impulso", int(8000 * dur_mod), {"velAtaque": float(dd.game.get("buffsTalento", {}).get("impulso", {}).get("velAtaque", 0.2))})
			for m in _no_raio(p, raio):
				aplicar_ef(m, "fraqueza", 2, int(6000 * dur_mod), cx)
			res.buff = "impulso"
		# ---------------- Curandeiro / Alquimista / Druida
		"transformacaoDirecional":
			golpe_alvo.call(func(_m, g):
				vida.curar(cx, roundf(float(g.dano) * 0.3)))   # "restaura vida": 30% do dano causado
		"drEspinhos":
			var sv := _seiva(cx, 1)
			var forte := sv >= 3
			if forte:
				por_buff(ch, "seiva", 30000, {"stacks": sv - 3})
			var r0 := raw * (1.5 if forte else 1.0)
			depois(demora, func():
				if alvo and not alvo.morto:
					var g := acertar(cx, alvo, sk, st, r0)
					if forte and not g.is_empty() and not g.errou:
						aplicar_ef(alvo, "enraizamento", 1, 1500, cx))
		"circuloTransmutacao":
			depois(demora, func():
				for m in _no_raio(ponto, raio):
					acertar(cx, m, sk, st, raw)
				if p.distance_to(ponto) <= raio:
					vida.curar(cx, cura_de(sk, st, ch)))
		"drRejuvenescer":
			_seiva(cx, 1)
			_cura_cont.append({"cx": cx.id, "valor": maxf(1, roundf(raw)), "resta": 8, "proxT": agora_ms() + 1000})
			vida.curar(cx, maxf(1, roundf(raw)))
			res.cura = maxf(1, roundf(raw))
		"elixirVida":
			por_buff(ch, "elixirVida", int(15000 * dur_mod), {"stat": "maxHp", "value": 0.2})
			por_buff(ch, "regeneracao", int(15000 * dur_mod), {"stacks": 1})
			res.buff = "elixirVida"
		"drBencao":
			_seiva(cx, 1)
			por_buff(ch, "bencaoBosque", int(15000 * dur_mod), {"stats": ["maxHp"], "value": 0.10})
			por_buff(ch, "bencaoBosqueDef", int(15000 * dur_mod), {"stat": "def", "value": 0.15})
			res.buff = "bencaoBosque"
		# ---------------- Arqueiro / Sobrevivente
		"svPesado":
			golpe_alvo.call(func(m, _g):   # empurra 1,5 m para longe de você
				var v := (Vector2(m.x, m.y) - p).normalized()
				var para := Vector2(m.x, m.y) + v * 1.5 * TS
				var q := _ate_onde(Vector2(m.x, m.y), para)
				m.x = q.x
				m.y = q.y)
		"tiroMultiplo":   # leque: até 5 inimigos na direção
			depois(demora, func():
				var l := _no_leque(p, dir, alcance, Hab.n(sk, "coneGraus", 18))
				l.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_to(p) < Vector2(b.x, b.y).distance_to(p))
				for m in l.slice(0, 5):
					acertar(cx, m, sk, st, raw))
		"svDentes":   # armadilha no chão (até 3; dura 30 s; o 1º que pisar)
			var minhas := _areas.filter(func(a): return a.tipo == "dentes" and a.cx == cx.id)
			if minhas.size() >= 3:
				_areas.erase(minhas[0])
			_areas.append({"tipo": "dentes", "x": ponto.x, "y": ponto.y, "raio": raio, "ate": agora_ms() + 30000, "cx": cx.id, "sk": sk, "st": st, "raw": raw})
			res.armadilha = true
		"evocacaoEspirito":   # o espírito ataca o alvo selecionado 3 vezes (o pet de verdade entra com os pets)
			var a0 = monstros.mob(res.get("alvo")) if res.get("alvo") else null
			if a0 == null:
				var perto := _no_raio(p, 8 * TS)
				perto.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_to(p) < Vector2(b.x, b.y).distance_to(p))
				a0 = perto[0] if perto.size() else null
			if a0 != null:
				for i in 3:
					depois(demora + i * 1000, func(): acertar(cx, a0, sk, st, raw))
		"svRolamento":   # rola 4 m para trás (para longe do inimigo mais perto) e ganha Tocaia
			var perto2 := _no_raio(p, 8 * TS)
			var costas := -dir if dir != Vector2.ZERO else Vector2(0, 1)
			if perto2.size():
				perto2.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_to(p) < Vector2(b.x, b.y).distance_to(p))
				costas = (p - Vector2(perto2[0].x, perto2[0].y)).normalized()
			_mover(cx, _ate_onde(p, p + costas * 4 * TS), res)
			por_buff(ch, "tocaia", 10000)
			res.buff = "tocaia"
		# ---------------- Ladino / Víbora
		"vbGarra":
			golpe_alvo.call(func(m, _g): aplicar_ef(m, "toxina", 1, 8000, cx))
		"laminaCrepusculo":
			golpe_alvo.call(func(m, _g): aplicar_ef(m, "desaceleracao", 1, int(4000 * dur_mod), cx))
		"vbBote":   # avança até o inimigo e dá o bote
			if alvo != null:
				var v2 := (Vector2(alvo.x, alvo.y) - p)
				_mover(cx, _ate_onde(p, Vector2(alvo.x, alvo.y) - v2.normalized() * 20), res)
			golpe_alvo.call(func(m, _g):
				aplicar_ef(m, "atordoamento", 1, 1000, cx)
				aplicar_ef(m, "toxina", 1, 8000, cx))
		"invisibilidade":   # some para os monstros (furtivo); o próximo golpe sai mais forte e revela
			var ms := int((5000 + 1000 * float(st.get("cilada", 0))) * dur_mod)
			por_buff(ch, "invisibilidade", ms)
			cx.furtivoAte = agora_ms() + ms
			monstros.largar(cx)
			res.buff = "invisibilidade"
		"vbNevoa":
			_areas.append({"tipo": "nevoa", "x": ponto.x, "y": ponto.y, "raio": raio, "ate": agora_ms() + 6000, "cx": cx.id, "sk": sk, "st": st, "raw": raw, "proxT": agora_ms() + 200})
		_:
			_regra_geral(cx, sk, st, alvo, ponto, dir, demora, res, raw, raio, alcance, perfil)
	# atordoamento/teleporte declarados nos dados (Investida Trovejante)
	if sk.get("teleporte") and Hab.mira(sk) == "area":   # some e cai no ponto escolhido (em terra)
		_mover(cx, ponto if mapa.andavel(ponto.x, ponto.y) else Vida.terra_perto(mapa, ponto, 3), res)

# a regra geral pela forma (resolveSkill do HTML): cura, escudo, bônus ou dano em alvo único / área / leque / linha
func _regra_geral(cx: Dictionary, sk: Dictionary, st: Dictionary, alvo, ponto: Vector2, dir: Vector2, demora: int, res: Dictionary, raw: float, raio: float, alcance: float, perfil: String) -> void:
	var ch: Dictionary = cx.ch
	var p := Vector2(float(cx.pos.x), float(cx.pos.y))
	if perfil in ["heal", "hot", "aoe_heal", "cleanse"]:
		var c := cura_de(sk, st, ch)
		if perfil == "hot":
			_cura_cont.append({"cx": cx.id, "valor": maxf(1, roundf(c / 5)), "resta": 4, "proxT": agora_ms() + 1000})
			c = maxf(1, roundf(c / 5))
		vida.curar(cx, c)
		res.cura = c
		return
	if perfil == "shield":
		var e := roundf((0.10 * float(st.maxHp) + 0.20 * float(st.def)) * (1 + Hab.mods(ch, sk).power) * Hab.estagio(int(ch.get("level", 1))))
		vida.escudo(cx, e, 10000)
		res.escudo = e
		return
	if perfil in ["buff", "defense"] or (sk.get("coefficient") == null and Hab.mira(sk) == "si"):
		var stat := "mag" if sk.get("damageType") == "magico" else ("def" if perfil == "defense" else "atq")
		var v: float = 0.12 * (1 + Hab.mods(ch, sk).power) * Hab.estagio(int(ch.get("level", 1)))
		por_buff(ch, "hab_" + str(sk.id), int(8000 * (1 + Hab.mods(ch, sk).duration)), {"stat": stat, "value": v, "nome": sk.get("name")})
		if perfil == "defense":
			vida.curar(cx, roundf(0.08 * float(st.maxHp)))
		res.buff = "hab_" + str(sk.id)
		return
	if sk.get("coefficient") == null:
		return
	var at_ms := int(Hab.n(sk, "atordoaMs", 0))
	var bate := func(m):
		var g := acertar(cx, m, sk, st, raw)
		if at_ms > 0 and not g.is_empty() and not g.errou:
			aplicar_ef(m, "atordoamento", 1, at_ms, cx)
	match Hab.mira(sk):
		"alvo":
			depois(demora, func():
				if alvo and not alvo.morto:
					bate.call(alvo))
		"area":
			depois(demora, func():
				for m in _no_raio(ponto, raio):
					bate.call(m))
		"direcao":
			depois(demora, func():
				var l := _na_linha(p, dir, alcance, Hab.n(sk, "larguraTiles", 2) * TS) if sk.get("areaShape") == "line" else _no_leque(p, dir, alcance, Hab.n(sk, "coneGraus", 45))
				for m in l:
					bate.call(m))
		_:
			depois(demora, func():
				for m in _no_raio(p, raio):
					bate.call(m))

# ---------------------------------------------------------------- relógio: golpes que demoram, dano contínuo, névoas, armadilhas, curas
func _process(d: float) -> void:
	var agora := agora_ms()
	if _agendados.size():
		var prontos := _agendados.filter(func(a): return agora >= a.em)
		_agendados = _agendados.filter(func(a): return agora < a.em)
		for a in prontos:
			a.fn.call()
	_t += d
	if _t < 0.1:
		return
	_t = 0.0
	_dots(agora)
	for a in _areas.duplicate():
		var cx = mundo.conexoes.get(a.cx)
		if agora > int(a.ate) or cx == null:
			_areas.erase(a)
			continue
		if a.tipo == "dentes":
			var l := _no_raio(Vector2(a.x, a.y), a.raio)
			if l.size():
				var g := acertar(cx, l[0], a.sk, a.st, a.raw)
				if not g.is_empty() and not g.errou:
					aplicar_ef(l[0], "enraizamento", 1, 2500, cx)
				_areas.erase(a)
		elif a.tipo == "nevoa" and agora >= int(a.proxT):
			a.proxT = int(a.proxT) + 1000
			for m in _no_raio(Vector2(a.x, a.y), a.raio):
				var g := acertar(cx, m, a.sk, a.st, a.raw)
				aplicar_ef(m, "toxina", 1, 8000, cx)
				aplicar_ef(m, "desaceleracao", 1, 1500, cx)
	for c in _cura_cont.duplicate():
		var cx = mundo.conexoes.get(c.cx)
		if cx == null or c.resta <= 0:
			_cura_cont.erase(c)
			continue
		if agora >= int(c.proxT):
			c.proxT = int(c.proxT) + 1000
			c.resta -= 1
			vida.curar(cx, c.valor)
			mostrar.emit(cx, {"t": "jog:cura", "v": c.valor})
	for cx in mundo.conexoes.values():   # Regeneração (bônus): 2% da vida por segundo por acúmulo; fim da invisibilidade
		if cx.get("ch") == null:
			continue
		var rg := buff(cx.ch, "regeneracao")
		if not rg.is_empty() and agora - int(cx.get("regenHabT", 0)) >= 1000:
			cx.regenHabT = agora
			vida.curar(cx, vida.maximos(cx).base * float(Dados.obter("game").get("buffsTalento", {}).get("regeneracao", {}).get("curaPorSeg", 0.02)) * int(rg.get("stacks", 1)))
