extends Node
class_name CombateServidor
# COMBATE NO SERVIDOR (como server/src/combate.js do HTML, S3: "nada fica no celular do cliente, tudo fica no servidor"). No Godot o
# servidor faz a conta inteira — o aparelho só PEDE para atacar ("atacar" { alvo, dir }) e mostra o que o servidor decidiu:
#   • ATAQUE BÁSICO (attack/playerAttack/mageAtaque/hitMob do HTML): recarga (combat.playerAttackCooldownMs ÷ (1 + velocidade de ataque);
#     ataque de longe: ataquePadrao.cadenciaMs), alcance (corpo a corpo 1,5 m; de longe ataquePadrao.alcanceM), alvo (o selecionado se está
#     no alcance; senão o mais perto — corpo a corpo, na direção em que está virado), o golpe (Combate.golpe_no_monstro: precisão, crítico,
#     defesa, bestiário) e quando ele chega (a flecha/bolha voa: formaMs + distância ÷ velocidade);
#   • MORTE do monstro: o saque (Combate.saque — as mesmas tabelas e chances do HTML), as moedas e o XP entram direto no personagem
#     (o que não cabe na mochila se perde, como no HTML); marcos do bestiário; "mob:mortes" para quem derrubou;
#   • bolsinha ("bolsa:abrir"): o sorteio é aqui (Combate.bolsa).
# O XP em grupo, as missões e as profissões que contam mortes entram nas Etapas 6–8 (ganchos: ao_matar).

const TS := 29
signal ao_matar(cx: Dictionary, mob: Dictionary, res: Dictionary)
var party_de := Callable()   # persId → { membros, online } (servidor/social_servidor.gd): XP em grupo
var pvp = null               # PvpServidor: ataque em outro jogador (alvo "p<id>") com as regras de PvP/PK

var mundo: MundoServidor
var monstros: Monstros
var vida: Vida
var vivo: Vivo
var _agendados := []

func _init(mu: MundoServidor, mo: Monstros, vi: Vida, vv: Vivo) -> void:
	mundo = mu
	monstros = mo
	vida = vi
	vivo = vv
	monstros.ao_morrer = _monstro_morreu

static func D() -> Dictionary:
	return Dados.tabelas

static func ataque_padrao(ch: Dictionary) -> Dictionary:
	var c := Classes.cls(Dados.tabelas, ch.get("classId"))
	for s in c.get("specializations", []):
		if s.get("id") == ch.get("specId"):
			return s.get("ataquePadrao", {}) if s.get("ataquePadrao") is Dictionary else {}
	var sv := Classes.spec_viva(Dados.tabelas, ch.get("classId"))
	return sv.get("ataquePadrao", {}) if sv.get("ataquePadrao") is Dictionary else {}

static func de_longe(AP: Dictionary) -> bool:
	return AP.get("tipo") in ["bolha", "semente", "svVirote"]

# alcance do ataque básico em px (corpo a corpo: 1,5 m + 10 px nos monstros grandes)
static func alcance(AP: Dictionary, mob_grande := false) -> float:
	if de_longe(AP):
		return float(AP.get("alcanceM", 5)) * float(AP.get("metroPx", TS))
	if AP.get("tipo") == "garra":
		return float(AP.get("alcanceM", 1.6)) * TS
	return 1.5 * TS + (10.0 if mob_grande else 0.0)

static func recarga_ms(D_: Dictionary, AP: Dictionary, st: Dictionary, ch := {}) -> float:
	var imp := HabilidadesServidor.buff(ch, "impulso") if not ch.is_empty() else {}
	var vel := 1.0 + (float(imp.get("velAtaque", 0.2)) if not imp.is_empty() else 0.0)   # Impulso: +20% de velocidade de ataque
	if de_longe(AP) or AP.get("tipo") == "garra":
		return float(AP.get("cadenciaMs", 1500)) / vel
	return float(D_.game.get("combat", {}).get("playerAttackCooldownMs", 450)) / (1 + float(st.get("velAtaque", 0))) / vel

func _grande(m: Dictionary) -> bool:
	return float(Boneco.dados(str(MonstrosCliente.desenho(str(m.t.get("name", "")), int(m.t.get("level", 1)), m.tp.rid).id)).get("frame", 64)) > 64

# ---------------------------------------------------------------- ataque básico
func atacar(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("ch") == null or cx.get("pos") == null:
		return {"erro": "Personagem ainda não carregado."}
	cx.ultGolpeDado = Time.get_ticks_msec()   # batendo também é luta: a vida não regenera (HTML 8.443)
	if vida.morto(cx):
		return {"erro": "morto"}
	if cx.pos.mapa != "mundo" and not str(cx.pos.mapa).begins_with("masm:"):   # no mundo e nas masmorras
		return {"erro": "Aqui não dá para atacar."}
	var agora := Time.get_ticks_msec()
	var dd := D()
	var st := Combate.total(dd, cx.ch)
	var AP := ataque_padrao(cx.ch)
	if agora < int(cx.get("atkPronto", 0)):
		return {"erro": "recarga", "falta": int(cx.atkPronto) - agora}
	var p := Vector2(float(cx.pos.x), float(cx.pos.y))
	var longe := de_longe(AP)
	if pvp != null and m.get("alvo") is String and str(m.alvo).begins_with("p") and str(m.alvo).substr(1).is_valid_int():
		return _atacar_jogador(cx, m, st, AP, agora)
	var dir := str(m.get("dir", cx.pos.get("dir", "down")))
	var f: Vector2 = {"left": Vector2(-1, 0), "right": Vector2(1, 0), "up": Vector2(0, -1), "down": Vector2(0, 1)}.get(dir, Vector2(0, 1))
	var alvo = null
	var sel = monstros.mob(m.get("alvo")) if m.get("alvo") else null
	if sel != null and not sel.morto and sel.mapa == cx.pos.mapa and p.distance_to(Vector2(sel.x, sel.y)) <= alcance(AP, _grande(sel)) + float(Dados.obter("game").get("combat", {}).get("autoAtaque", {}).get("alvoProximoFolgaPx", 6)):
		alvo = sel
	if alvo == null:
		var bd := 1e9
		for o in monstros.mobs.values():
			if o.morto or o.mapa != cx.pos.mapa:
				continue
			var v := Vector2(o.x, o.y) - p
			var d := v.length()
			if d > alcance(AP, longe or _grande(o)) or (longe and o.passivo):
				continue
			if not longe and d > 0.7 * TS and v.dot(f) / d < 0.3:
				continue
			if d < bd:
				bd = d
				alvo = o
	if alvo == null:
		return {"erro": "sem alvo"}
	cx.atkPronto = agora + int(recarga_ms(dd, AP, st, cx.ch))
	var dist := p.distance_to(Vector2(alvo.x, alvo.y))
	var kills := float(cx.ch.get("statsSrv", {}).get("best:" + str(alvo.t.name), 0)) if cx.ch.get("statsSrv") is Dictionary else 0.0
	var raw := float(st.power) * HabilidadesServidor.mult_dano(cx.ch)   # dano do ataque básico: o maior entre ATQ e Poder Mágico (como o HTML) × Força
	if not HabilidadesServidor.buff(cx.ch, "tocaia").is_empty():   # Tocaia (Sobrevivente): o próximo virote +50%
		raw *= 1.5
		HabilidadesServidor.tirar_buff(cx.ch, "tocaia")
	if not HabilidadesServidor.buff(cx.ch, "invisibilidade").is_empty():   # Invisibilidade: o golpe revela e sai mais forte (Cilada)
		raw *= 1.3 + float(st.get("cilada", 0))
		HabilidadesServidor.tirar_buff(cx.ch, "invisibilidade")
		cx.furtivoAte = 0
	var g := Combate.golpe_no_monstro(dd, st, alvo.t, alvo.elite, raw, {"distanciaM": dist / TS, "kills": kills})
	var demora := (float(AP.get("formaMs", AP.get("puxaMs", 0))) + dist / (float(AP.get("velM", 9)) * TS) * 1000.0) if longe else 160.0
	var id: String = alvo.id
	cx.petAlvo = id   # o pet da guilda ataca o mesmo monstro
	_agendados.append({"em": agora + int(demora), "fn": func(): _acertar(cx, id, g)})
	for o in mundo.conexoes.values():   # todos veem (EfeitosOutros.js do HTML, dono 28/10): o tiro/golpe do ataque básico
		if o.id != cx.id and mundo.perto(cx, o):
			Rede.avisar(o.id, "fx", {"de": cx.jid, "atk": "a" if longe else "m", "alvo": id, "ms": int(demora)})
	return {"ok": true, "alvo": id, "dano": g.dano, "crit": g.crit, "errou": g.errou, "demoraMs": int(demora), "longe": longe, "recargaMs": int(recarga_ms(dd, AP, st, cx.ch))}

# ataque básico em outro jogador: as regras (PK, zona, facção, distância) e o golpe são do servidor (servidor/pvp_servidor.gd)
func _atacar_jogador(cx: Dictionary, m: Dictionary, st: Dictionary, AP: Dictionary, agora: int) -> Dictionary:
	var dd := D()
	var alvo = pvp.por_jid(m.alvo)
	var longe := de_longe(AP)
	var alc := maxf(float(PvpServidor.P().distanciaPx), alcance(AP, false) + float(Dados.obter("game").get("combat", {}).get("autoAtaque", {}).get("alvoProximoFolgaPx", 6)))
	var e: String = pvp.pode_atacar(cx, alvo, alc)
	if e != "":
		return {"erro": e}
	cx.atkPronto = agora + int(recarga_ms(dd, AP, st, cx.ch))
	var raw := float(st.power) * HabilidadesServidor.mult_dano(cx.ch)
	var magico := float(st.get("mag", 0)) > float(st.get("atq", 0))
	var srv: Dictionary = pvp.calcular(cx, alvo, raw, magico)
	var dist := Vector2(float(cx.pos.x), float(cx.pos.y)).distance_to(Vector2(float(alvo.pos.x), float(alvo.pos.y)))
	var demora := (float(AP.get("formaMs", AP.get("puxaMs", 0))) + dist / (float(AP.get("velM", 9)) * TS) * 1000.0) if longe else 160.0
	_agendados.append({"em": agora + int(demora), "fn": func(): pvp.aplicar(cx, alvo, srv, magico)})
	return {"ok": true, "alvo": m.alvo, "jogador": true, "dano": int(srv.get("dano", 0)), "crit": false, "errou": Combate._b(srv.get("esquivou")), "demoraMs": int(demora), "longe": longe, "recargaMs": int(recarga_ms(dd, AP, st, cx.ch))}

func _acertar(cx: Dictionary, id: String, g: Dictionary) -> void:
	var m = monstros.mob(id)
	if m == null or m.morto or not mundo.conexoes.has(cx.id) or vida.morto(cx):
		return
	if g.errou:
		return
	m.hp -= float(g.dano)
	monstros.atingido(m, cx, float(g.dano))
	if m.hp <= 0:
		monstros.morreu(m, cx)

func _process(_d: float) -> void:
	var agora := Time.get_ticks_msec()
	if _agendados.is_empty():
		return
	var prontos := _agendados.filter(func(a): return agora >= a.em)
	_agendados = _agendados.filter(func(a): return agora < a.em)
	for a in prontos:
		a.fn.call()

# ---------------------------------------------------------------- morte do monstro: saque, moedas e XP
static func garantir_mochila(ch: Dictionary) -> void:
	var n := int(Dados.obter("game").get("inventory", {}).get("slots", 100))
	if not ch.get("inventory") is Array:
		ch.inventory = []
	if not ch.get("espacos3010"):   # dono 30/10 (HTML 8.437): mochila e cofre de 30 (compra até 60) — quem tinha mais fica com os itens juntos no começo
		var G: Dictionary = Dados.obter("game")
		if ch.inventory.size() > int(G.get("inventory", {}).get("max", 60)):
			ch.inventory = Regras.encolher_espacos(ch.inventory, n)
		if ch.get("bankItems") is Array and ch.bankItems.size() > int(G.get("bank", {}).get("max", 60)):
			ch.bankItems = Regras.encolher_espacos(ch.bankItems, int(G.get("bank", {}).get("slots", 30)))
		ch.espacos3010 = true
	while ch.inventory.size() < n:
		ch.inventory.append(null)
	if not ch.get("currency") is Dictionary:
		ch.currency = {"bronze": 0}

func _monstro_morreu(m: Dictionary, cx) -> void:
	if not cx is Dictionary or cx.get("ch") == null or not mundo.conexoes.has(cx.id):
		return
	var dd := D()
	var c: Dictionary = cx.ch
	garantir_mochila(c)
	var agora := int(Time.get_unix_time_from_system() * 1000)
	var bD := Combate.bonus_perg(dd, c.get("buffsServidor"), "drop", agora)
	var bX := Combate.bonus_perg(dd, c.get("buffsServidor"), "xp", agora)
	if not c.get("statsSrv") is Dictionary:
		c.statsSrv = {}
	var nome := str(m.t.name)
	var kills_antes := float(c.statsSrv.get("best:" + nome, 0))
	var s := Combate.saque(dd, {"t": m.t, "elite": m.elite, "naval": false, "rid": m.tp.rid}, {"bonusDrop": bD + float(Bestiario.bonus(dd, kills_antes).drop)})
	var itens := []
	for it in s.itens:   # o que não cabe na mochila se perde (como sempre foi no jogo)
		var def := Regras.item(dd, it.id)
		var meta = it.get("meta")
		if def.get("use") == "equip" and not def.get("ferramenta") and int(def.get("stack", 1)) == 1:
			meta = Regras.garantir_attrs(dd, it.id, meta)   # raridade e atributos sorteados AQUI
		if not Regras.cabe(dd, c.inventory, it.id, it.q, meta):
			continue
		Regras.por(dd, c.inventory, it.id, it.q, meta)
		var e: Dictionary = it.duplicate()
		if meta != null:
			e.meta = meta
		itens.append(e)
	var cap := int(dd.game.get("levelCap", 60))
	var G := grupo_perto(cx)
	var xp := 0 if int(c.get("level", 1)) >= cap else maxi(0, roundi(float(s.xp) * float(G.mult) * (1 + bX)))
	var subiu := Combate.somar_xp(dd, c, xp)
	_pagar_pecado(cx, xp)
	# (o abate entra em statsSrv["best:<nome>"] pelo evento "matar" do progresso — servidor/progresso_servidor.gd)
	var mb := marcos(c, m.t, kills_antes)
	subiu += int(mb[1])
	var bes: Array = mb[0]
	c.currency.bronze = int(c.currency.get("bronze", 0)) + int(s.bronze)
	cx.sujo = true
	var res := {"id": m.id, "nome": nome, "nivel": m.t.get("level"), "elite": bool(m.elite or m.t.get("category") == "elite"), "itens": itens, "bronze": s.bronze, "xp": xp}
	if bes.size():
		res.bes = bes
	Rede.avisar(cx.id, "mob:mortes", {"nivel": c.level, "xp": c.xp, "xpProx": Combate.xp_nivel(dd, int(c.level)), "bronze": c.currency.bronze, "subiu": subiu, "l": [res]})
	if subiu:
		_subiu(cx)
	ao_matar.emit(cx, m, res)
	# XP EM GRUPO (combate.js do HTML): o resto do grupo perto ganha a mesma parte (com o bônus de pergaminho de cada um); a morte conta
	# nas missões de todos que estão perto
	var xp_grupo: float = float(s.xp) * float(G.mult)
	for o in G.outros:
		var oc: Dictionary = o.ch
		if not oc.get("statsSrv") is Dictionary:
			oc.statsSrv = {}
		var ka := float(oc.statsSrv.get("best:" + nome, 0))
		var ganhou := 0 if int(oc.get("level", 1)) >= cap else maxi(0, roundi(xp_grupo * (1 + Combate.bonus_perg(dd, oc.get("buffsServidor"), "xp", agora))))
		var sb := Combate.somar_xp(dd, oc, ganhou)
		_pagar_pecado(o, ganhou)
		var mo := marcos(oc, m.t, ka)
		sb += int(mo[1])
		o.sujo = true
		var ro := {"id": m.id, "nome": nome, "nivel": m.t.get("level"), "elite": res.elite, "itens": [], "bronze": 0, "xp": ganhou, "grupo": true}
		if mo[0].size():
			ro.bes = mo[0]
		Rede.avisar(o.id, "mob:mortes", {"nivel": oc.level, "xp": oc.xp, "xpProx": Combate.xp_nivel(dd, int(oc.level)), "bronze": int(oc.currency.get("bronze", 0)), "subiu": sb, "l": [ro]})
		Rede.avisar(o.id, "aviso", {"texto": ("+%d XP do grupo (%s derrotou %s)." % [ganhou, cx.pers.nome, nome]) if ganhou > 0 else "%s (grupo) derrotou %s." % [cx.pers.nome, nome]})
		if sb:
			_subiu(o)
		ao_matar.emit(o, m, ro)

# o XP dos monstros paga o pecado do PK (pvp.js do HTML); zerou: o nome deixa de ser vermelho
func _pagar_pecado(cx: Dictionary, xp: int) -> void:
	var k = cx.ch.get("pkSrv")
	if not k is Dictionary or float(k.get("pecado", 0)) <= 0 or xp <= 0:
		return
	k.pecado = maxi(0, int(k.pecado) - xp)
	if int(k.pecado) == 0 and pvp != null:
		pvp.mostrar(cx)
		pvp.enviar_pk(cx, {"aviso": "Seu pecado foi pago: o nome deixou de ser vermelho."})

# quem está no grupo de quem matou, no mesmo mapa, vivo e a até game.json → party.xpRaioTiles: cada um recebe o XP × party.xpShare[n − 1]
func grupo_perto(cx: Dictionary) -> Dictionary:
	var g = party_de.call(cx.pers.id) if party_de.is_valid() else null
	if not g is Dictionary:
		return {"mult": 1.0, "outros": []}
	var P: Dictionary = D().game.get("party", {})
	var raio := float(P.get("xpRaioTiles", 40)) * 32
	var outros := []
	for c in mundo.conexoes.values():
		if c.get("pers") == null or c.get("ch") == null or int(c.pers.id) == int(cx.pers.id) or not int(c.pers.id) in g.online:
			continue
		if c.get("pos") is Dictionary and cx.get("pos") is Dictionary and c.pos.mapa == cx.pos.mapa and Vector2(float(c.pos.x) - float(cx.pos.x), float(c.pos.y) - float(cx.pos.y)).length() <= raio and not vida.morto(c):
			outros.append(c)
	var sh: Array = P.get("xpShare", [1])
	return {"mult": float(sh[mini(sh.size(), outros.size() + 1) - 1]) if outros.size() else 1.0, "outros": outros}

# marcos do bestiário que o abate atravessou → XP extra uma vez; devolve [o que mostrar, subiu de nível]
func marcos(c: Dictionary, t: Dictionary, antes: float) -> Array:
	var dd := D()
	var cap := int(dd.game.get("levelCap", 60))
	var nome := str(t.name)
	var bes := []
	var subiu := 0
	for mc in Bestiario.cruzou(dd, antes, antes + 1):
		var xb := roundi(float(t.get("xp", 0)) * float(mc.xpMult)) if mc.get("xpMult") and int(c.get("level", 1)) < cap else 0
		if xb:
			subiu += Combate.somar_xp(dd, c, xb)
		var e := {"nome": nome, "kills": mc.kills, "texto": Bestiario.texto(mc, nome)}
		if xb:
			e.xp = xb
		if mc.get("titulo"):
			e.titulo = Bestiario.titulo(mc, nome)
		bes.append(e)
	return [bes, subiu]

func _subiu(cx: Dictionary) -> void:
	vida.mandar(cx, true)   # vida/mana máximas mudaram
	var v = vida.V(cx)
	if v:   # subiu de nível: vida e mana cheias (como o HTML)
		var M := vida.maximos(cx)
		v.hp = M.base
		v.mana = M.baseM
		v.mudou = true
		vida.mandar(cx, true)
	mundo.anunciar_nivel(cx)

# ---------------------------------------------------------------- bolsinha: abrir (o sorteio é aqui; mochila cheia = para e nada se perde)
func abrir_bolsa(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	var id := str(m.get("id", ""))
	var dd := D()
	if not dd.get("items", {}).get("bolsas", {}).has(id):
		return {"erro": "Isso não é bolsinha."}
	var c: Dictionary = cx.ch
	garantir_mochila(c)
	var vezes := clampi(int(m.get("vezes", 1)), 1, int(Dados.obter("servidor").get("combate", {}).get("bolsaMax", 100)))
	var out := {"abertas": 0, "ganho": {}, "equips": [], "dinheiro": 0, "cheio": false}
	var bD := Combate.bonus_perg(dd, c.get("buffsServidor"), "drop", int(Time.get_unix_time_from_system() * 1000))
	for v in vezes:
		if Regras.contar(c.inventory, id) < 1:
			break
		var b := Combate.bolsa(dd, id, int(c.get("professions", {}).get("saqueador", {}).get("level", 1)) if c.get("professions") is Dictionary else 1, bD)
		if b.is_empty():
			break
		var inv: Array = c.inventory.duplicate(true)
		Regras.tirar(inv, id, 1)
		var cabe := true
		for it in b.itens:
			if not Regras.cabe(dd, inv, it, int(b.itens[it])):
				cabe = false
				break
			Regras.por(dd, inv, it, int(b.itens[it]))
		var metas: Array = b.equips.map(func(e): return Regras.garantir_attrs(dd, e.id, {"rarity": e.rarity}))
		if cabe:
			for k in b.equips.size():
				if not Regras.cabe(dd, inv, b.equips[k].id, 1, metas[k]):
					cabe = false
					break
				Regras.por(dd, inv, b.equips[k].id, 1, metas[k])
		if not cabe:
			out.cheio = true
			break
		c.inventory = inv
		out.abertas += 1
		out.dinheiro += int(b.dinheiro)
		for it in b.itens:
			out.ganho[it] = int(out.ganho.get(it, 0)) + int(b.itens[it])
		for k in b.equips.size():
			out.equips.append({"id": b.equips[k].id, "rarity": b.equips[k].rarity, "meta": metas[k]})
	if out.abertas == 0:
		return {"erro": "Mochila cheia: libere espaço para abrir.", "cheio": true} if out.cheio else {"erro": "Você não tem essa bolsinha."}
	c.currency.bronze = int(c.currency.get("bronze", 0)) + out.dinheiro
	cx.sujo = true
	out.ok = true
	return out
