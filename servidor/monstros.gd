extends Node
class_name Monstros
# MONSTROS DO MUNDO NO SERVIDOR (como server/src/monstros.js do HTML, dono 14/10: "o andar dos monstros tem que ser no servidor").
# Em cada pedaço do mapa perto de algum jogador o servidor:
#   • faz os monstros nascerem (as mesmas regras do HTML: os colocados no editor; 2–5 da região por pedaço, família ao norte/sul,
#     fauna de caça faunaChance; nada em vila, perto de fazenda ou na zona sem monstros; nunca colado num jogador);
#   • anda com eles (passear perto de casa, perseguir, atacar, voltar para casa com a vida cheia, animal fugindo e cansando);
#   • escolhe QUEM atacar (provocação, tabela de ameaça, o mais perto) e QUANDO; o golpe que o alvo leva é decidido aqui
#     (Combate.dano_recebido: esquiva, bloqueio, aparar, defesa) e entregue a quem cuida da vida (`ao_golpe`, servidor/vida.gd);
#   • guarda a vida (uma só para todos), decide a morte (`ao_morrer`: saque e XP — servidor/combate_servidor.gd), faz renascer em casa
#     e sorteia o elite que aparece onde o monstro caiu;
#   • manda para cada jogador só os monstros à vista ("mobs:v": novos, posição/vida/estado, os que saíram).
# Números em dados/game.json → monstrosServidor (os padrões abaixo são os do HTML). Masmorras, iscas, empurrões: Etapas 5–9.

const T := 32
const TS := 29   # o "metro" do combate (alcances em metros)
const PADRAO := {
	"ativo": true, "tickMs": 100, "envioMs": 200, "raioChunks": 1, "esqueceChunkMs": 45000, "gerarPorTick": 2,
	"raioVisaoTiles": 26, "ameacaTrocaMult": 1.15, "ameacaDecaiPorSeg": 0.04, "ameacaTankMult": 1.6, "ameacaSpecsTank": ["tank"], "ameacaCuraMult": 0.5,
	"aggroTiles": 5, "aggroEliteTiles": 6, "voltarTiles": 12, "longeJogadorTiles": 8,
	"velPerseguir": 95, "velVoltar": 110, "velPassear": 40, "velFugir": 110, "curaVoltaPorSeg": 0.2,
	"ataqueMs": 1400, "efeitoMaxMs": 15000, "furtivoMaxMs": 20000, "eliteAtrasoMs": 700, "corpoMs": 2000, "faunaChance": 0.45,
	"faunaFogeTiles": 4, "faunaFogeMs": 2500, "corpoFaunaMs": 60000,
}
const EFEITOS := ["frozenUntil", "raizAte", "slowUntil", "fleeUntil", "provAte", "silAte", "correntesAte", "congAte", "fraqAte"]

var mapa: Mapa
var mundo: MundoServidor
var ao_golpe := Callable()      # (cx, resultado { dano, esquivou… }, nome do monstro) → id do golpe (servidor/vida.gd)
var ao_morrer := Callable()     # (monstro, cx que matou) → saque/XP (servidor/combate_servidor.gd)
var morto_cx := Callable()      # (cx) → o personagem está caído? (vida.gd)
var ativos := {}                # "cx,cy" → { k, cx, cy, visto, mobs: {id: true} }
var mobs := {}                  # id → monstro
var _seq := 0
var _t := 0.0
var _ult_envio := 0
var _agendados := []            # { em, fn }
var _voando := []               # projéteis

func _init(m: Mapa, mu: MundoServidor) -> void:
	mapa = m
	mundo = mu

func cfg() -> Dictionary:
	var c := PADRAO.duplicate()
	c.merge(Dados.obter("game").get("monstrosServidor", {}), true)
	return c

static func D() -> Dictionary:
	return Dados.tabelas

static func agora_ms() -> int:
	return Time.get_ticks_msec()

func _novo_id() -> String:
	_seq += 1
	return "w" + String.num_int64(_seq, 36)

# ---------------------------------------------------------------- quem pode ser atacado: no mundo, vivo, fora de vila/fazenda, visível
func alvo_valido(cx: Dictionary, agora: int) -> bool:
	var p = cx.get("pos")
	if cx.get("ch") == null or p == null or cx.get("mobMorto", false) or int(cx.get("furtivoAte", 0)) > agora:
		return false
	if morto_cx.is_valid() and morto_cx.call(cx):
		return false
	if p.mapa != "mundo":
		return str(p.mapa).begins_with("masm:")
	var tx := float(p.x) / T
	var ty := float(p.y) / T
	for v in mapa.vilas():
		if Vector2(float(v.x) - tx, float(v.y) - ty).length() < 7.5:
			return false
	return not mapa.perto_fazenda(float(p.x), float(p.y), 2)

# ---------------------------------------------------------------- nascer
func criar(desc: Dictionary, x: float, y: float, o := {}) -> Dictionary:
	var dd := D()
	var tp := Combate.tipo(dd, desc)
	if tp.is_empty():
		return {}
	var t: Dictionary = tp.t
	var A = dd.get("game", {}).get("mobAbilities")
	var nm := str(t.get("name")).to_lower()
	var proj = null
	var skill = null
	var tem_skill := false
	if A is Dictionary:
		var pr = t.get("proj")
		if not pr:
			for r in A.get("rules", []):
				if r.words.any(func(w): return w in nm):
					pr = r.get("proj")
					break
		if pr and A.get("projectiles", {}).has(pr):
			proj = A.projectiles[pr].duplicate()
			proj.key = pr
		tem_skill = tp.elite or t.get("category") in A.get("skillCategories", [])
		if tem_skill:
			var sk_id = A.get("defaultSkill")
			for r in A.get("skillRules", []):
				if r.words.any(func(w): return w in nm):
					sk_id = r.skill
					break
			skill = A.get("skills", {}).get(sk_id)
	var m := {"id": _novo_id(), "mapa": "mundo", "desc": desc, "tp": tp, "t": t, "elite": tp.elite, "passivo": Combate._b(t.get("passive")),
		"x": x, "y": y, "home": Vector2(x, y), "hp": float(t.hp), "maxHp": float(t.hp), "st": "idle", "dir": "down", "alvo": null,
		"next": 0, "wander": null, "atkReady": 0, "skillReady": 0, "temSkill": tem_skill, "skill": skill, "proj": proj,
		"range": float(proj.range) * TS if proj else 1.2 * TS, "ef": {}, "morto": false, "ameaca": {}}
	m.merge(o, true)
	mobs[m.id] = m
	return m

func _longe_de_todos(x: float, y: float, R: Dictionary) -> bool:
	for o in mundo.conexoes.values():
		if o.get("pos") != null and o.pos.mapa == "mundo" and Vector2(float(o.pos.x) - x, float(o.pos.y) - y).length() < float(R.longeJogadorTiles) * T:
			return false
	return true

func nascer_pedaco(A: Dictionary) -> void:
	var c = mapa.pedaco(A.cx, A.cy)
	if c == null:
		return
	var R := cfg()
	var dd := D()
	var CH := mapa.CH
	for f in c.mobs:   # monstros colocados no editor: sempre ali
		var r := Combate.reg(dd, f.get("region"))
		var t = null
		for mm in r.get("monsters", []):
			if mm.name == f.get("name"):
				t = mm
		if t == null:
			continue
		var desc := {"r": r.id, "n": t.name}
		if t.get("category") == "elite":
			desc.el = 1
		var m := criar(desc, float(f.x), float(f.y), {"k": A.k, "fixo": true})
		if not m.is_empty():
			A.mobs[m.id] = true
	if c.semMob:
		return
	var land := []
	for k in CH * CH:
		var nomob: bool = c.nomob.size() > 0 and c.nomob[k] != 0
		var faz: bool = c.lf.size() > 0 and (c.lf[k] & 1) != 0
		if c.COL[k] == 0 and c.BCOL[k] != 0 and not nomob and not faz:
			land.append(k)
	if land.size() < CH * CH * 0.15:
		return
	var reg := Combate.reg(dd, c.centro.get("rid"))
	if reg.get("monsters", []).is_empty():
		return
	var wild := Combate.fauna_da_regiao(dd, reg, c.centro.get("pack"))
	var pos := func(k) -> Vector2: return Vector2((c.x0 + k % CH) * T + T / 2.0, (c.y0 + k / CH) * T + T / 2.0)
	if wild.size() and randf() < float(R.faunaChance):
		var w = wild[randi() % wild.size()]
		var p: Vector2 = pos.call(land[randi() % land.size()])
		if _longe_de_todos(p.x, p.y, R):
			var m := criar({"f": w[0], "r": reg.id}, p.x, p.y, {"k": A.k, "fauna": w[0]})
			if not m.is_empty():
				A.mobs[m.id] = true
	var n := 2 + randi() % 3 + (1 if land.size() > CH * CH * 0.6 else 0)
	var W: Dictionary = dd.get("world", {})
	# dono 30/10 (8.423: ratos nasciam em grupos e matavam o personagem novo): cada monstro nasce a monstrosServidor.separadosTiles casas dos
	# outros, sorteando de novo o lugar (até 12 vezes) até achar um afastado
	var sep := float(R.get("separadosTiles", 0)) * T
	var cxT: float = c.x0 + CH / 2.0
	var cyT: float = c.y0 + CH / 2.0
	var viz: Array = mobs.values().filter(func(o): return not o.morto and o.mapa == "mundo" and absf(o.x / T - cxT) < CH and absf(o.y / T - cyT) < CH)
	for i in n:
		var p := Vector2.ZERO
		var ok := false
		for k in 12:
			p = pos.call(land[randi() % land.size()])
			ok = sep <= 0 or viz.all(func(o): return Vector2(o.x - p.x, o.y - p.y).length() >= sep)
			if ok:
				break
		if not ok or not _longe_de_todos(p.x, p.y, R):
			continue
		var rr := Combate.reg(dd, mapa.regiao_res(p.x, p.y))
		if rr.get("monsters", []).is_empty():
			rr = reg
		var cm: Array = rr.monsters.filter(func(mm): return mm.get("category") != "elite")
		var fams := []
		for mm in cm:
			if mm.get("familia") and not mm.familia in fams:
				fams.append(mm.familia)
		if fams.size() > 1:   # família ao norte/sul dentro da região
			var bb = W.get("regions", {}).get(rr.id, {}).get("bbox")
			var fy: float = (p.y / T / float(W.heightTiles) - float(bb[1])) / maxf(1e-6, float(bb[3]) - float(bb[1])) if bb is Array else 0.5
			var fam = fams[mini(fams.size() - 1, int(floor((1 - fy) * fams.size())))]
			cm = cm.filter(func(mm): return mm.get("familia") == fam)
		if cm.is_empty():
			continue
		var t = cm[randi() % cm.size()]
		var m := criar({"r": rr.id, "n": t.name}, p.x, p.y, {"k": A.k})
		if not m.is_empty():
			A.mobs[m.id] = true
			viz.append(m)

# subzona Elite (game.json → regionSubzones), pela distância da vila da região
func subzona_elite(x: float, y: float, rid) -> bool:
	var W: Dictionary = D().get("world", {})
	var r = W.get("regions", {}).get(rid)
	var town = W.get("net", {}).get("towns", {}).get(rid)
	var Z = D().get("game", {}).get("regionSubzones")
	if not r is Dictionary or not Z is Array:
		return false
	var tx := x / T
	var ty := y / T
	var cx: float = float(town[0]) if town else float(r.tileX) + float(r.widthTiles) / 2
	var cy: float = float(town[1]) if town else float(r.tileY) + float(r.heightTiles) / 2
	var f := minf(0.999, Vector2(tx - cx, ty - cy).length() / (0.5 * maxf(float(r.widthTiles), float(r.heightTiles))))
	var z = Z[-1]
	for zz in Z:
		if f >= float(zz.from) and f < float(zz.to):
			z = zz
			break
	return z.get("id") == "elite"

# ---------------------------------------------------------------- morte e renascer
func morreu(m: Dictionary, cx = null) -> void:
	if m.morto:
		return
	var agora := agora_ms()
	var g: Dictionary = D().get("game", {})
	m.morto = true
	m.st = "dead"
	m.alvo = null
	m.mortoEm = agora
	m.matador = cx.jid if cx is Dictionary and cx.has("jid") else null
	if m.get("masm"):   # masmorra: não renasce nem chama elite; sem nenhum vivo, o portão da sala do chefe abre
		m.apagarEm = agora + int(cfg().corpoMs) * (20 if m.get("chefe") else 1)
		var S = salas.get(m.mapa)
		if S != null and not S.portaoAberto and vivos_sala(S) == 0:
			S.portaoAberto = true
			if ao_portao.is_valid():
				ao_portao.call(S)
		if ao_morrer.is_valid():
			ao_morrer.call(m, cx)
		return
	if m.get("chamado"):
		m.apagarEm = agora + int(cfg().corpoMs)
	else:
		m.renasceEm = agora + maxi(int(g.get("combat", {}).get("respawnMs", 25000)), int(cfg().corpoFaunaMs) if m.passivo else 0)
	if not m.elite and not m.passivo and not m.get("fixo"):   # todo monstro morto tem chance de chamar o elite da família
		var reg := Combate.reg(D(), m.tp.rid)
		var els: Array = reg.get("monsters", []).filter(func(x): return x.get("category") == "elite")
		var t = null
		for x in els:
			if x.get("familia") and x.familia == m.t.get("familia"):
				t = x
		if t == null and els.size():
			t = els[0]
		if t != null and randf() < float(g.get("elite", {}).get("spawnChance", 0.01)) * (5.0 if subzona_elite(m.x, m.y, reg.id) else 1.0):
			var x: float = m.x
			var y: float = m.y
			var k = m.get("k")
			_agendados.append({"em": agora + int(cfg().eliteAtrasoMs), "fn": func():
				var A = ativos.get(k)
				if A == null:
					return
				var e := criar({"r": reg.id, "n": t.name, "el": 1}, x, y, {"k": k, "chamado": true})
				if not e.is_empty():
					A.mobs[e.id] = true})
	if ao_morrer.is_valid():
		ao_morrer.call(m, cx)

func renascer(m: Dictionary) -> void:   # nasce de novo em casa com outro id
	var A = ativos.get(m.get("k"))
	mobs.erase(m.id)
	if A == null:
		return
	A.mobs.erase(m.id)
	var n := criar(m.desc, m.home.x, m.home.y, {"k": m.k, "fixo": m.get("fixo", false), "fauna": m.get("fauna")})
	if not n.is_empty():
		A.mobs[n.id] = true

# ---------------------------------------------------------------- inteligência (Actors.js → MonsterSystem.update do HTML)
# MONSTRO VIVO É SÓLIDO (HTML 8.453, game.json → colisao.monstrosSolidos): não entra no jogador nem empurra; pode se afastar e contornar
func barra_jogador(m: Dictionary, nx: float, ny: float) -> bool:
	var K: Dictionary = Dados.obter("game").get("colisao", {})
	if K.get("ativo") == false or K.get("monstros") == false or K.get("monstrosSolidos") == false:
		return false
	var mn: float = maxf(float(K.get("raioMonstroMin", 10)), minf(float(K.get("raioMonstroMax", 40)), float(m.t.get("tamanho", 24)) * float(K.get("raioMonstroFator", 0.45)))) + float(K.get("raioPersonagem", 10))
	for c in mundo.conexoes.values():
		if not c.get("pos") is Dictionary or c.get("ch") == null or str(c.pos.mapa) != str(m.get("mapa", "mundo")):
			continue
		var px := float(c.pos.x)
		var py := float(c.pos.y)
		var dn := Vector2(px - nx, py - ny).length()
		if dn < mn and dn < Vector2(px - m.x, py - m.y).length():   # chegaria mais perto dentro do raio: barra
			return true
	return false

func mover(m: Dictionary, vx: float, vy: float, speed: float, dt: float) -> void:
	if speed == 0:
		return
	var s := speed * dt / 1000.0
	var ok := false
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.57, -1.57]:   # bateu: escorrega pelo lado (contorna a quina)
		var c := cos(a)
		var sn := sin(a)
		var ux := vx * c - vy * sn
		var uy := vx * sn + vy * c
		var nx: float = m.x + ux * s
		var ny: float = m.y + uy * s
		if andavel(m, nx, ny) and not barra_jogador(m, nx, ny):
			m.x = nx
			m.y = ny
			vx = ux
			vy = uy
			ok = true
			break
	if not ok:
		m.wander = null
		m.preso = true
		return
	m.preso = false
	m.dir = ("left" if vx < 0 else "right") if absf(vx) > absf(vy) else ("up" if vy < 0 else "down")

func golpes_no_alvo(m: Dictionary, alvo: Dictionary, tipo: String) -> Array:
	var dd := D()
	var ch: Dictionary = alvo.ch
	var nivel := int(m.t.get("level", 1))
	var res := []
	var atq := float(m.t.get("atq", 0))
	if int(m.ef.get("fraqAte", 0)) > agora_ms():   # Fraqueza no monstro: −3% de dano por acúmulo
		atq *= 1 - float(dd.game.get("efeitos", {}).get("fraqueza", {}).get("reducaoDano", 0.03)) * int(m.ef.get("fraqN", 1))
	if int(m.ef.get("zeroAte", 0)) > agora_ms():   # Zero Absoluto: −3% de dano por acúmulo
		atq *= 1 - float(dd.game.get("efeitos", {}).get("zeroAbsoluto", {}).get("reducaoDano", 0.03)) * int(m.ef.get("zeroN", 1))
	if tipo == "s" and m.skill:
		var sk: Dictionary = m.skill
		var pr: Dictionary = m.proj if m.proj else dd.game.get("mobAbilities", {}).get("projectiles", {}).get("flecha", {"mult": 1})
		if sk.get("volley"):
			for i in int(sk.volley):
				res.append(Combate.dano_recebido(dd, ch, atq * float(pr.get("mult", 1)) * float(sk.mult), {"magico": Combate._b(pr.get("magic")), "nivel": nivel}))
		else:
			res.append(Combate.dano_recebido(dd, ch, atq * float(sk.mult), {"magico": Combate._b(sk.get("magic")), "nivel": nivel, "naoBloqueavel": bool(m.elite)}))
	elif tipo == "p" and m.proj:
		res.append(Combate.dano_recebido(dd, ch, atq * float(m.proj.get("mult", 1)), {"magico": Combate._b(m.proj.get("magic")), "nivel": nivel}))
	else:
		res.append(Combate.dano_recebido(dd, ch, atq, {"nivel": nivel}))
	return res

func acertar(m: Dictionary, alvo: Dictionary, r: Dictionary, extra := {}) -> void:
	if alvo.get("ch") == null or alvo.get("pos") == null or alvo.pos.mapa != m.mapa or alvo.get("mobMorto", false):
		return
	if morto_cx.is_valid() and morto_cx.call(alvo):
		return
	if pet_desvia.is_valid() and pet_desvia.call(m, alvo, r):
		return
	var id = ao_golpe.call(alvo, r, str(m.t.get("name"))) if ao_golpe.is_valid() else null
	var msg := {"id": id, "de": m.id}
	msg.merge(r)
	msg.merge(extra)
	Rede.avisar(alvo.id, "jog:golpe", msg)

func atacar(m: Dictionary, alvo: Dictionary, tipo: String, agora: int) -> void:
	m.atacou = agora
	Rede.avisar(alvo.id, "mob:ataque", {"id": m.id, "k": tipo, "x": roundi(m.x), "y": roundi(m.y)})
	var res := golpes_no_alvo(m, alvo, tipo)
	var A: Dictionary = D().get("game", {}).get("mobAbilities", {})
	var px := float(alvo.pos.x)
	var py := float(alvo.pos.y)
	if tipo == "s" and m.skill:
		var sk: Dictionary = m.skill
		if sk.get("volley"):
			var pr = m.proj if m.proj else A.get("projectiles", {}).get("flecha")
			for i in int(sk.volley):
				var ii := i
				_agendados.append({"em": agora + i * 160, "fn": func(): voar(m, alvo, px + (ii - 1) * 22, py + (ii - 1) * 10, pr, res[ii], "p")})
		else:
			var R := float(sk.get("radius", 1)) * TS
			_agendados.append({"em": agora + int(sk.get("delay", 1000)), "fn": func():
				if not m.morto and alvo.get("pos") != null and Vector2(float(alvo.pos.x) - px, float(alvo.pos.y) - py).length() <= R + 8:
					acertar(m, alvo, res[0], {"k": "s", "hab": 1, "mag": 1 if sk.get("magic") else 0})})
	elif tipo == "p" and m.proj:
		voar(m, alvo, px, py, m.proj, res[0], "p")
	else:
		_agendados.append({"em": agora + 350, "fn": func():
			if not m.morto and alvo.get("pos") != null and Vector2(float(alvo.pos.x) - m.x, float(alvo.pos.y) - m.y).length() <= m.range * 1.4 + 16:
				acertar(m, alvo, res[0], {"k": "m"})})

# projétil reto até onde o alvo ESTAVA (dá para desviar andando)
func voar(m: Dictionary, alvo: Dictionary, tx: float, ty: float, pr, r, k: String) -> void:
	if pr == null or r == null:
		return
	var d := maxf(1.0, Vector2(tx - m.x, ty - m.y).length())
	var v := float(pr.get("speed", 300))
	_voando.append({"m": m, "alvo": alvo, "x": m.x, "y": m.y, "vx": (tx - m.x) / d * v, "vy": (ty - m.y) / d * v, "resta": d / v * 1000 + 120, "r": r, "k": k, "mag": 1 if pr.get("magic") else 0})

func tick_golpes(agora: int, dt: float) -> void:
	var prontos := _agendados.filter(func(a): return agora >= a.em)
	_agendados = _agendados.filter(func(a): return agora < a.em)
	for a in prontos:
		a.fn.call()
	for i in range(_voando.size() - 1, -1, -1):
		var p: Dictionary = _voando[i]
		var Al: Dictionary = p.alvo
		var x0: float = p.x
		var y0: float = p.y
		var passo := minf(dt, p.resta)
		p.x += p.vx * passo / 1000.0
		p.y += p.vy * passo / 1000.0
		p.resta -= passo
		var acertou := false
		if Al.get("pos") != null and Al.pos.mapa == p.m.mapa:   # distância do alvo ao trecho que a flecha andou neste passo
			var a := Vector2(float(Al.pos.x), float(Al.pos.y))
			var q := Geometry2D.get_closest_point_to_segment(a, Vector2(x0, y0), Vector2(p.x, p.y))
			acertou = a.distance_to(q) <= 22
		if acertou:
			_voando.remove_at(i)
			acertar(p.m, Al, p.r, {"k": p.k, "mag": p.mag})
		elif p.resta <= 0:
			_voando.remove_at(i)

func _e(m: Dictionary, k: String, agora: int) -> bool:
	return int(m.ef.get(k, 0)) > agora

func ia(m: Dictionary, agora: int, dt: float, alvos: Array) -> void:
	var R := cfg()
	var ef: Dictionary = m.ef
	var por_id := {}
	for c in alvos:
		por_id[c.id] = c
	var alvo = null
	if _e(m, "provAte", agora) and por_id.has(ef.get("provDe")):
		alvo = por_id[ef.provDe]
	elif m.alvo != null and por_id.has(m.alvo):
		alvo = por_id[m.alvo]
	if not m.ameaca.is_empty():   # TABELA DE AMEAÇA: quem causou mais (dano; Tank vale mais) toma o alvo
		var f := pow(1 - float(R.ameacaDecaiPorSeg), dt / 1000.0)
		var top = null
		var tv := 0.0
		for c in m.ameaca.keys():
			var cc = por_id.get(c)
			if cc == null:
				m.ameaca.erase(c)
				continue
			var nv: float = m.ameaca[c] * f
			m.ameaca[c] = nv
			if nv > tv:
				tv = nv
				top = cc
		if top != null and not _e(m, "provAte", agora) and (alvo == null or top.id != alvo.id) and (alvo == null or tv > float(m.ameaca.get(alvo.id, 0)) * float(R.ameacaTrocaMult)):
			alvo = top
	var aggro := float(R.aggroEliteTiles if m.elite else R.aggroTiles) * T
	var best = null
	var bd := 1e9
	for c in alvos:
		var d := Vector2(float(c.pos.x) - m.x, float(c.pos.y) - m.y).length()
		if d < bd:
			bd = d
			best = c
	if alvo == null and m.st != "return" and not m.passivo and best != null and bd < aggro:
		alvo = best
	var from_home: float = Vector2(m.x, m.y).distance_to(m.home)
	var vx := 0.0
	var vy := 0.0
	var speed := 0.0
	if m.passivo and int(m.get("cansadoAte", 0)) > agora:   # animal cansado de correr para um instante
		m.st = "idle"
		m.fugindoDesde = null
		return
	if m.passivo and best != null and bd < float(R.get("faunaFogeTiles", 4)) * T and not _e(m, "fleeUntil", agora) and not _e(m, "frozenUntil", agora) and not _e(m, "raizAte", agora):
		ef.fleeUntil = agora + int(R.get("faunaFogeMs", 2500))
		ef.fleeDe = best.id
	var foge_de = mundo.conexoes.get(ef.get("fleeDe"))
	if _e(m, "fleeUntil", agora) and foge_de != null and foge_de.get("pos") != null and not _e(m, "frozenUntil", agora) and not _e(m, "raizAte", agora):
		var fx: float = m.x - float(foge_de.pos.x)
		var fy: float = m.y - float(foge_de.pos.y)
		var fd := maxf(1.0, Vector2(fx, fy).length())
		if m.passivo:   # não corre para sempre: cansa e para um pouco
			if m.get("fugindoDesde") == null:
				m.fugindoDesde = agora
			if agora - int(m.fugindoDesde) > int(R.get("faunaCorreMs", 2800)):
				m.cansadoAte = agora + int(R.get("faunaCansaMs", 1500))
				m.fugindoDesde = null
				ef.fleeUntil = 0
				m.st = "idle"
				return
		m.st = "flee"
		mover(m, fx / fd, fy / fd, float(R.get("faunaVelFoge", 120) if m.passivo else R.velFugir) * (0.5 if _e(m, "slowUntil", agora) else 1.0), dt)
		return
	if m.st == "flee":
		m.st = "idle"
	if m.passivo:
		m.fugindoDesde = null
		m.alvo = null
		m.st = "idle"
	elif alvo != null and m.st != "return":
		m.alvo = alvo.id
		var d := Vector2(float(alvo.pos.x) - m.x, float(alvo.pos.y) - m.y).length()
		var fol := (1.9 if m.get("preso") else 1.3) if m.st == "attack" else (1.8 if m.get("preso") else 1.0)
		m.st = "attack" if d <= m.range * fol else "chase"
	elif alvo == null and (m.st == "chase" or m.st == "attack"):
		m.alvo = null
		m.st = "return"
	if (m.st == "chase" or m.st == "attack") and from_home > float(R.voltarTiles) * T and not _e(m, "provAte", agora):
		m.st = "return"
		m.alvo = null
	if m.st == "return" and m.get("stAnt") != "return" and R.get("vidaCheiaAoVoltar", true) != false:   # desistiu: a vida reseta na hora
		m.hp = m.maxHp
		m.ameaca.clear()
	m.stAnt = m.st
	var Al = por_id.get(m.alvo) if m.alvo != null else null
	if m.temSkill and not m.skillReady:
		m.skillReady = agora + 2500   # a 1ª habilidade só depois de 2,5 s de luta (como o HTML)
	if m.st == "chase" and Al != null:
		var dx: float = float(Al.pos.x) - m.x
		var dy: float = float(Al.pos.y) - m.y
		var d := maxf(1.0, Vector2(dx, dy).length())
		speed = float(R.velPerseguir)
		vx = dx / d
		vy = dy / d
		var pt = m.get("perto")
		if pt == null or d < pt.d - 4 or ((m.x - pt.x) * dx + (m.y - pt.y) * dy) / d > float(R.get("travadoPassoPx", 24)):
			m.perto = {"d": d, "t": agora, "x": m.x, "y": m.y}
		elif agora - int(pt.t) > int(R.get("desisteTravadoMs", 4000)):   # travado atrás de algo: ataca se está colado, senão desiste
			if d <= m.range * 2:
				m.st = "attack"
			else:
				m.st = "return"
				m.alvo = null
			m.perto = null
		if d <= m.range or (m.get("preso") and d <= m.range * 1.8):
			m.st = "attack"
	elif m.st == "attack" and Al != null:
		var dx: float = float(Al.pos.x) - m.x
		var dy: float = float(Al.pos.y) - m.y
		var d := Vector2(dx, dy).length()
		m.dir = ("left" if dx < 0 else "right") if absf(dx) > absf(dy) else ("up" if dy < 0 else "down")
		if d > m.range * (1.9 if m.get("preso") else 1.3):
			m.st = "chase"
		elif _e(m, "frozenUntil", agora):
			pass   # congelado/atordoado: não ataca
		elif m.temSkill and not _e(m, "silAte", agora) and not _e(m, "correntesAte", agora) and agora >= int(m.skillReady):
			m.skillReady = agora + int(D().game.get("mobAbilities", {}).get("skillEveryMs", 8000))
			atacar(m, Al, "s", agora)
		elif agora >= int(m.atkReady):
			m.atkReady = agora + (int(m.proj.cd) if m.proj else int(float(R.ataqueMs) * (2.0 if _e(m, "congAte", agora) else 1.0)))
			atacar(m, Al, "p" if m.proj else "m", agora)
	elif m.st == "return":
		var hx: float = m.home.x - m.x
		var hy: float = m.home.y - m.y
		var hd := maxf(1.0, Vector2(hx, hy).length())
		speed = float(R.velVoltar)
		vx = hx / hd
		vy = hy / hd
		m.hp = minf(m.maxHp, m.hp + m.maxHp * float(R.curaVoltaPorSeg) * dt / 1000.0)
		if hd < 8:
			m.st = "idle"
			m.hp = m.maxHp
	else:   # passear perto de casa
		if agora > int(m.next):
			m.next = agora + 1500 + randi() % 3500
			m.wander = Vector2(m.home.x + (randf() - 0.5) * 8 * T, m.home.y + (randf() - 0.5) * 8 * T) if randf() < 0.55 else null
		if m.wander != null:
			var w: Vector2 = m.wander - Vector2(m.x, m.y)
			if w.length() > 6:
				speed = float(R.velPassear)
				vx = w.x / w.length()
				vy = w.y / w.length()
			else:
				m.wander = null
	if _e(m, "frozenUntil", agora) or _e(m, "raizAte", agora):
		speed = 0
	elif _e(m, "slowUntil", agora):
		speed *= 1 - float(D().game.get("efeitos", {}).get("desaceleracao", {}).get("velocidade", 0.5))
	if m.st == "return" and speed and not andavel(m, m.x + vx * 6, m.y + vy * 6) and not andavel(m, m.x + vx * 6, m.y) and not andavel(m, m.x, m.y + vy * 6):
		m.x = m.home.x   # preso no caminho de casa: volta direto
		m.y = m.home.y
		m.st = "idle"
		m.hp = m.maxHp
		return
	mover(m, vx, vy, speed, dt)

# ---- COLISÃO MACIA entre monstros: quem está encostado se afasta devagar (game.json → colisao)
static func raio(m: Dictionary) -> float:
	var K: Dictionary = Dados.obter("game").get("colisao", {})
	return maxf(float(K.get("raioMonstroMin", 10)), minf(float(K.get("raioMonstroMax", 40)), float(m.t.get("tamanho", 24)) * float(K.get("raioMonstroFator", 0.45))))

func separar(dt: float) -> void:
	var K: Dictionary = D().get("game", {}).get("colisao", {})
	if K.get("ativo", true) == false or K.get("monstrosEntreSi", true) == false:
		return
	var grade := {}
	var cel := 64.0
	for m in mobs.values():
		if m.morto:
			continue
		var k := Vector2i(floori(m.x / cel), floori(m.y / cel))
		if not grade.has(k):
			grade[k] = []
		grade[k].append(m)
	var passo := float(K.get("velSeparar", 60)) * dt / 1000.0
	for k in grade:
		for a in grade[k]:
			var p := Vector2.ZERO
			for oy in [-1, 0, 1]:
				for ox in [-1, 0, 1]:
					for b in grade.get(k + Vector2i(ox, oy), []):
						if b == a:
							continue
						var dd := Vector2(a.x - b.x, a.y - b.y)
						var d := dd.length()
						var mn := raio(a) + raio(b)
						if d >= mn:
							continue
						if d < 0.5:
							var ang := (str(a.id).unicode_at(str(a.id).length() - 1) % 16) / 16.0 * TAU
							p += Vector2(cos(ang), sin(ang))
						else:
							p += dd / d * (mn - d) / mn
			if p.length() == 0:
				continue
			var n: Vector2 = Vector2(a.x, a.y) + p.normalized() * passo
			if andavel(a, n.x, n.y):
				a.x = n.x
				a.y = n.y

# ---------------------------------------------------------------- relógio
# ---------------------------------------------------------------- MASMORRAS (server/src/monstros.js → salas): cada masmorra é uma sala só para quem
# está nela ("masm:<id>"), longe do mapa do mundo (x = (largura do mundo + 64) casas + índice × 8000, y = 64 casas). Os monstros dela nascem quando
# o primeiro jogador entra, não renascem nem chamam elite; sem nenhum vivo, o PORTÃO da sala do chefe abre. A sala zera quando fica vazia ou a
# entrada muda de lugar (o chefe é de servidor/masmorras_servidor.gd).
var salas := {}           # mapa → { mapa, id, def, ox, oy, C, ciclo, visto, mobs: {id: true}, portaoAberto, missao }
var pet_desvia := Callable()   # (m, alvo, r) → true = o golpe caiu no pet da guilda (servidor/pets_servidor.gd)
var ao_portao := Callable()   # (sala) o portão abriu
var ao_sala_nova := Callable()   # (sala) a sala acabou de ser montada (o chefe nasce)

func andavel(m: Dictionary, x: float, y: float) -> bool:
	if m.get("mapa", "mundo") == "mundo":
		return mapa.andavel(x, y)
	var S = salas.get(m.mapa)
	return S != null and andavel_sala(S, x, y)

static func andavel_sala(S: Dictionary, px: float, py: float, com_portao := true) -> bool:
	var C := float(S.C)
	var tx := floori((px - float(S.ox)) / C)
	var ty := floori((py - float(S.oy)) / C)
	var sol: Array = S.def.get("solid", [])
	if ty < 0 or ty >= sol.size():
		return false
	var row: String = sol[ty]
	if tx < 0 or tx >= row.length() or row[tx] == "#":
		return false
	var rx := px - float(S.ox)
	var ry := py - float(S.oy)
	for b in S.def.get("blocks", []):
		if rx >= float(b[0]) and rx <= float(b[2]) and ry >= float(b[1]) and ry <= float(b[3]):
			return false
	if com_portao and not S.portaoAberto:
		for c in S.def.get("portao", {}).get("casas", []):
			if int(c[0]) == tx and int(c[1]) == ty:
				return false
	return true

func sala(mapa_k: String, def: Dictionary, id: String, idx: int, ciclo: int, missao = null) -> Dictionary:
	var S = salas.get(mapa_k)
	if S != null and S.ciclo != ciclo:
		apagar_sala(S)
		S = null
	if S != null:
		return S
	S = {"mapa": mapa_k, "id": id, "def": def, "ox": (mapa.largura_tiles() + 64) * T + idx * 8000, "oy": 64 * T, "C": float(def.get("casa", T)), "ciclo": ciclo,
		"visto": agora_ms(), "mobs": {}, "portaoAberto": false, "missao": missao}
	for q in def.get("monstros", []):
		var r := Combate.reg(D(), q.get("regiao"))
		var t = null
		for mm in r.get("monsters", []):
			if mm.name == q.get("nome"):
				t = mm
		if t == null:
			continue
		var mb := criar({"r": r.id, "n": t.name}, float(S.ox) + float(q.x), float(S.oy) + float(q.y), {"k": mapa_k, "mapa": mapa_k, "fixo": true, "masm": true})
		if mb.is_empty():
			continue
		if missao is Dictionary:   # masmorra da missão: força do nível da missão, sem XP
			mb.t = Combate.escalar_para(D(), mb.t, int(missao.get("nivel", 40)))
			mb.hp = float(mb.t.hp)
			mb.maxHp = mb.hp
			mb.missao = true
		S.mobs[mb.id] = true
	if S.mobs.is_empty():
		S.portaoAberto = true
	salas[mapa_k] = S
	if ao_sala_nova.is_valid():
		ao_sala_nova.call(S)
	return S

func apagar_sala(S: Dictionary) -> void:
	for id in S.mobs:
		mobs.erase(id)
	salas.erase(S.mapa)

func vivos_sala(S: Dictionary) -> int:
	var n := 0
	for id in S.mobs:
		var mb = mobs.get(id)
		if mb != null and not mb.morto and not mb.get("chefe"):
			n += 1
	return n

func _process(d: float) -> void:
	_t += d * 1000.0
	var R := cfg()
	if _t < float(R.tickMs) or not R.ativo:
		return
	var dt := minf(500.0, _t)
	_t = 0.0
	tick(dt)

func tick(dt := 100.0) -> void:
	var R := cfg()
	var agora := agora_ms()
	var todos := mundo.conexoes.values().filter(func(c): return c.get("ch") != null and c.get("pos") != null)
	var jogs := todos.filter(func(c): return c.pos.mapa == "mundo")
	var gerar := int(R.gerarPorTick)
	for c in jogs:   # pedaços ativos: em volta de cada jogador
		var pcx := floori(float(c.pos.x) / T / mapa.CH)
		var pcy := floori(float(c.pos.y) / T / mapa.CH)
		var rc := int(R.raioChunks)
		for y in range(pcy - rc, pcy + rc + 1):
			for x in range(pcx - rc, pcx + rc + 1):
				if x < 0 or y < 0 or x * mapa.CH >= mapa.largura_tiles() or y * mapa.CH >= mapa.altura_tiles():
					continue
				var k := "%d,%d" % [x, y]
				var A = ativos.get(k)
				if A == null:
					if gerar <= 0:
						continue
					gerar -= 1
					A = {"k": k, "cx": x, "cy": y, "mobs": {}}
					ativos[k] = A
					nascer_pedaco(A)
				A.visto = agora
	for k in ativos.keys():
		if agora - int(ativos[k].visto) > int(R.esqueceChunkMs):
			for id in ativos[k].mobs:
				mobs.erase(id)
			ativos.erase(k)
	for k in salas.keys():   # sala vazia por um tempo: zera
		var S: Dictionary = salas[k]
		if todos.any(func(c): return c.pos.mapa == k):
			S.visto = agora
		elif agora - int(S.visto) > int(R.get("salaVaziaMs", 60000)):
			apagar_sala(S)
	var alvos := todos.filter(func(c): return alvo_valido(c, agora))
	for m in mobs.values():
		if m.morto:
			if m.get("apagarEm") and agora >= int(m.apagarEm):
				mobs.erase(m.id)
				if ativos.has(m.get("k")):
					ativos[m.k].mobs.erase(m.id)
				if salas.has(m.get("k")):
					salas[m.k].mobs.erase(m.id)
			elif m.get("renasceEm") and agora >= int(m.renasceEm):
				renascer(m)
			continue
		var perto := alvos.filter(func(c): return c.pos.mapa == m.mapa and Vector2(float(c.pos.x) - m.x, float(c.pos.y) - m.y).length() < float(R.get("perseguirTiles", 16) if c.id == m.alvo else 16) * T)
		if m.get("chefe"):
			continue   # o chefe da masmorra é dirigido por servidor/masmorras_servidor.gd
		if perto.is_empty() and m.st == "idle" and m.wander == null:
			continue   # ninguém por perto: fica parado (economiza)
		ia(m, agora, dt, perto)
	separar(dt)
	tick_golpes(agora, dt)
	if agora - _ult_envio >= int(R.envioMs):
		_ult_envio = agora
		enviar(todos.filter(func(c): return c.pos.mapa == "mundo" or str(c.pos.mapa).begins_with("masm:")), R)

# o que cada jogador vê: novos, quem mudou (posição/vida/estado/ataque) e quem saiu
func enviar(jogs: Array, R: Dictionary) -> void:
	var raio_v := float(R.raioVisaoTiles) * T
	for c in jogs:
		if not c.has("mobsVendo") or c.mobsVendo == null:
			c.mobsVendo = {}
		var vendo: Dictionary = c.mobsVendo
		var agora := {}
		var novos := []
		var l := []
		for m in mobs.values():
			if m.mapa != c.pos.mapa or (m.mapa == "mundo" and (absf(m.x - float(c.pos.x)) > raio_v or absf(m.y - float(c.pos.y)) > raio_v)):   # na masmorra: a sala inteira
				continue
			agora[m.id] = true
			var st: String = "x" if m.morto else str(m.st)[0]
			var hp := roundi(maxf(0, m.hp))
			var x := roundi(m.x)
			var y := roundi(m.y)
			var prev = vendo.get(m.id)
			var at := 1 if m.get("atacou") and int(m.atacou) > (int(prev.at) if prev else 0) else 0
			if prev == null:
				var n := {"id": m.id, "d": m.desc, "x": x, "y": y, "hp": hp, "max": roundi(m.maxHp), "st": st, "dir": m.dir}
				if m.get("chamado"):
					n.ch = 1
				if m.get("chefe"):
					n.chefe = m.chefe
				novos.append(n)
			elif prev.x != x or prev.y != y or prev.hp != hp or prev.st != st or at:
				l.append([m.id, x, y, hp, st, m.dir, at])
			vendo[m.id] = {"x": x, "y": y, "hp": hp, "st": st, "at": int(m.get("atacou", 0))}
		var sai := []
		for id in vendo.keys():
			if not agora.has(id):
				sai.append(id)
				vendo.erase(id)
		if novos.size() or l.size() or sai.size():
			Rede.avisar(c.id, "mobs:v", {"mapa": c.pos.mapa, "n": novos, "l": l, "s": sai})

# ---------------------------------------------------------------- o que os outros sistemas pedem
func mob(id) -> Variant:
	return mobs.get(str(id))

# golpe aceito (combate): quem bateu entra na ameaça e vira o alvo; animal foge
func atingido(m: Dictionary, cx: Dictionary, dano := 1.0) -> void:
	if m.morto:
		return
	if m.get("chefe") and cx.get("pers") != null:   # quem deu dano no chefe entra no saque
		var pp: Dictionary = m.part.get(int(cx.pers.id), {"dano": 0.0, "cura": 0.0, "nome": cx.pers.nome})
		pp.dano = float(pp.dano) + maxf(0, dano)
		pp.ult = agora_ms()
		m.part[int(cx.pers.id)] = pp
	var R := cfg()
	if not m.passivo:
		var tank: bool = cx.get("ch", {}).get("specId") in R.ameacaSpecsTank
		m.ameaca[cx.id] = float(m.ameaca.get(cx.id, 0)) + maxf(1, dano) * (float(R.ameacaTankMult) if tank else 1.0)
	if m.passivo:
		if not int(m.get("cansadoAte", 0)) > agora_ms():
			m.ef.fleeUntil = agora_ms() + 3500
			m.ef.fleeDe = cx.id
		return
	if alvo_valido(cx, agora_ms()) and (m.st == "idle" or m.st == "return"):
		m.alvo = cx.id
		m.st = "chase"

# cura num aliado: os monstros que atacam o aliado passam a ver quem curou (ameaça)
func curou(cx: Dictionary, alvo: Dictionary, valor: float) -> void:
	for m in mobs.values():
		if m.get("chefe") and not m.morto and cx.get("pos") is Dictionary and m.mapa == cx.pos.mapa and m.get("agg") and cx.get("pers") != null:   # curar na luta do chefe conta como participação
			var pp: Dictionary = m.part.get(int(cx.pers.id), {"dano": 0.0, "cura": 0.0, "nome": cx.pers.nome})
			pp.cura = float(pp.cura) + minf(maxf(0, valor), 1e6)
			m.part[int(cx.pers.id)] = pp
		if not m.morto and m.alvo == alvo.get("id"):
			m.ameaca[cx.id] = float(m.ameaca.get(cx.id, 0)) + valor * float(cfg().ameacaCuraMult)

# morto / invisível: os monstros param de perseguir; "reset" = o aparelho (re)abriu o mundo e quer tudo de novo
func eu(cx: Dictionary, m: Dictionary) -> void:
	if m.get("reset"):
		cx.mobsVendo = null
		return
	cx.mobMorto = Combate._b(m.get("morto"))
	var f := float(m.get("furtivoMs", 0)) if (m.get("furtivoMs") is float or m.get("furtivoMs") is int) else 0.0
	cx.furtivoAte = agora_ms() + int(minf(f, float(cfg().furtivoMaxMs))) if f > 0 else 0
	if cx.mobMorto or cx.furtivoAte:
		largar(cx)

func largar(cx: Dictionary) -> void:   # quem estava atrás dele volta para casa
	for m in mobs.values():
		m.ameaca.erase(cx.get("id"))
		if m.alvo == cx.get("id"):
			m.alvo = null
			if m.st != "idle":
				m.st = "return"
		if m.ef.get("fleeDe") == cx.get("id"):
			m.ef.fleeDe = null
		if m.ef.get("provDe") == cx.get("id"):
			m.ef.provDe = null

func saiu(cx: Dictionary) -> void:
	largar(cx)

# onde fica este ponto do mapa aberto (lugar do HTML): nas cidades/vilas (área da vila + margem), numa vila de pescadores ou numa fazenda
func lugar(px: float, py: float, margem := 0.0) -> Dictionary:
	var tx := px / T
	var ty := py / T
	var cidades := []
	for t in mapa.vilas():
		var a := maxf(float(t.get("area", 20) if t.get("area") != null else 20), float(t.get("r", 7))) + margem
		if absf(tx - float(t.x)) <= a and absf(ty - float(t.y)) <= a:
			cidades.append(t.id)
	var vila := false
	for q in D().get("world", {}).get("net", {}).get("fishing", []):
		if tx >= float(q.x) - margem - 4 and tx <= float(q.x) + float(q.w) + margem + 4 and ty >= float(q.y) - margem - 4 and ty <= float(q.y) + float(q.h) + margem + 4:
			vila = true
	var fazenda := mapa.perto_fazenda(px, py, 1)
	return {"cidades": cidades, "assentamento": cidades.size() > 0 or vila or fazenda}

func estado() -> Dictionary:
	return {"ativos": ativos.size(), "mobs": mobs.size()}
