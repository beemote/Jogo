extends Node
class_name Vida
# VIDA, MANA E MORTE DO PERSONAGEM NO SERVIDOR (como server/src/vida.js do HTML, dono 14/10: "tira tudo que roda no aparelho e joga para
# o servidor"). No Godot o servidor é dono de verdade: não existe "relatório do aparelho" — o golpe decidido aqui (monstro, chefe, PvP)
# tira a vida na hora; regeneração (fora de combate e a dos itens), curas e gasto de mana são contados aqui.
#   • vida em zero = morte decidida aqui ("jog:morte"): os monstros param de mirar e só volta com "jog:renascer" depois de
#     vidaServidor.renascerMs — renasce na vila mais perto (respawnPoint do HTML), com a vida e a mana cheias;
#   • "jog:vida" { hp, mana, max, maxM, morto } vai ao aparelho quando muda (no máximo a cada envioMs).
# Números: dados/game.json → vidaServidor e combat (regenDelayMs, regenPctPerSec).

const PADRAO := {"ativo": true, "renascerMs": 2000, "maxFolga": 1.35, "envioMs": 250, "tickMs": 250}
signal morreu(cx: Dictionary, fonte: String)

var mundo: MundoServidor
var mapa: Mapa
var seg: Seguranca
var _t := 0.0

func _init(mu: MundoServidor, m: Mapa, s: Seguranca) -> void:
	mundo = mu
	mapa = m
	seg = s

func cfg() -> Dictionary:
	var c := PADRAO.duplicate()
	c.merge(Dados.obter("game").get("vidaServidor", {}), true)
	return c

func maximos(cx: Dictionary) -> Dictionary:
	var st := Combate.total(Dados.tabelas, cx.ch)
	var f := float(cfg().maxFolga)
	var base := float(st.get("maxHp", 100))
	var base_m := float(st.get("maxMana", 50))
	return {"max": maxf(1, roundf(base * f)), "maxM": maxf(1, roundf(base_m * f)), "base": base, "baseM": base_m, "regenVida": minf(0.02, float(st.get("regenVida", 0)))}

func V(cx: Dictionary) -> Variant:
	if cx.get("ch") == null:
		return null
	if cx.get("vida") == null:
		var M := maximos(cx)
		var hp = cx.ch.get("hp")
		var mana = cx.ch.get("mana")
		cx.vida = {"hp": clampf(float(hp) if (hp is float or hp is int) else M.base, 1, M.max), "mana": clampf(float(mana) if (mana is float or mana is int) else M.baseM, 0, M.maxM),
			"morto": false, "morteT": 0, "ultDano": 0, "envio": 0, "mudou": true, "regenT": Time.get_ticks_msec()}
	return cx.vida

func mandar(cx: Dictionary, forcar := false) -> void:
	var v = V(cx)
	if v == null:
		return
	var agora := Time.get_ticks_msec()
	if not forcar and (not v.mudou or agora - int(v.envio) < int(cfg().envioMs)):
		return
	v.envio = agora
	v.mudou = false
	cx.ch.hp = roundi(v.hp)
	cx.ch.mana = roundi(v.mana)
	var M := maximos(cx)
	cx.vidaPct = 0 if v.morto else clampi(roundi(100 * v.hp / M.base), 0, 100)   # barras em cima do jogador para os outros
	cx.manaPct = clampi(roundi(100 * v.mana / M.baseM), 0, 100)
	var esc := roundi(float(v.get("escudo", 0))) if Time.get_ticks_msec() < int(v.get("escudoAte", 0)) else 0
	Rede.avisar(cx.id, "jog:vida", {"hp": roundi(v.hp), "mana": roundi(v.mana), "max": roundi(M.base), "maxM": roundi(M.baseM), "morto": v.morto, "escudo": esc,
		"nivel": int(cx.ch.get("level", 1)), "xp": int(cx.ch.get("xp", 0)), "xpProx": Combate.xp_nivel(Dados.tabelas, int(cx.ch.get("level", 1))),
		"buffs": (cx.ch.get("buffsServidor", []) if cx.ch.get("buffsServidor") is Array else []).filter(func(b): return int(b.get("until", 0)) > int(Time.get_unix_time_from_system() * 1000)).map(func(b): return {"tb": b.get("talentBuff"), "nome": b.get("nome"), "icone": b.get("icone"), "ate": int(b.until), "n": int(b.get("stacks", 1))})})

func morto(cx: Dictionary) -> bool:
	return cx.get("vida") != null and cx.vida.morto

# golpe decidido no servidor (r = Combate.dano_recebido): tira a vida na hora; devolve o id do golpe (para o aparelho casar com a animação)
var _seq := 0
func golpe(cx: Dictionary, r: Dictionary, fonte := "") -> Variant:
	var v = V(cx)
	if v == null or v.morto or not cfg().ativo or r.get("esquivou", false):
		return null
	_seq += 1
	aplicar_dano(cx, float(r.get("dano", 0)), fonte)
	return "g" + String.num_int64(_seq, 36)

func aplicar_dano(cx: Dictionary, n: float, fonte := "") -> void:
	var v = V(cx)
	if v == null or v.morto or n <= 0 or v.get("inv", false):
		return
	if float(v.get("escudo", 0)) > 0 and Time.get_ticks_msec() < int(v.get("escudoAte", 0)):   # Barreira: absorve antes da vida
		var abs_ := minf(float(v.escudo), n)
		v.escudo = float(v.escudo) - abs_
		n -= abs_
		v.mudou = true
		if n <= 0:
			return
	v.hp = maxf(0, v.hp - n)
	v.ultDano = Time.get_ticks_msec()
	v.mudou = true
	if v.hp <= 0:
		morrer(cx, fonte)

func morrer(cx: Dictionary, fonte := "") -> void:
	var v = V(cx)
	if v == null or v.morto:
		return
	v.morto = true
	v.morteT = Time.get_ticks_msec()
	v.hp = 0.0
	v.mudou = true
	v.porQuem = fonte
	cx.mobMorto = true
	Rede.avisar(cx.id, "jog:morte", {"por": fonte if fonte != "" else null})
	mandar(cx, true)
	morreu.emit(cx, fonte)

# a vila (ou cidade) mais perto: renasce ali, em terra (respawnPoint + landNear do HTML)
func ponto_renascer(cx: Dictionary) -> Vector2:
	var w = cx.get("ultMundo", cx.get("posicaoSalva", {}))
	var p := Vector2(float(w.get("x", 0)), float(w.get("y", 0))) / 32.0
	var melhor = null
	var md := 1e18
	for t in Dados.obter("world").get("net", {}).get("towns", {}).values():
		var d := Vector2(float(t[0]), float(t[1])).distance_to(p)
		if d < md:
			md = d
			melhor = Vector2(float(t[0]), float(t[1]))
	if melhor == null:
		return Vivo.nascer(cx.get("pers", {}).get("faccao"))
	return terra_perto(mapa, melhor * 32, 6)

static func terra_perto(m: Mapa, p: Vector2, raio: int) -> Vector2:
	var tx := floori(p.x / 32)
	var ty := floori(p.y / 32)
	for r in range(0, raio + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := Vector2((tx + dx) * 32 + 16, (ty + dy) * 32 + 16)
				if m.andavel(c.x, c.y) and m.andavel(c.x + 32, c.y) and m.andavel(c.x - 32, c.y) and m.andavel(c.x, c.y + 32) and m.andavel(c.x, c.y - 32):
					return c
	return p

func renascer(cx: Dictionary, forcar := false) -> Dictionary:
	var v = V(cx)
	if v == null:
		return {"erro": "Sem personagem."}
	if not v.morto:
		return {"ok": true, "hp": roundi(v.hp)}
	if not forcar and Time.get_ticks_msec() - int(v.morteT) < int(cfg().renascerMs):
		return {"erro": "Ainda não dá para renascer."}
	var M := maximos(cx)
	v.morto = false
	v.hp = M.base
	v.mana = M.baseM
	v.mudou = true
	cx.mobMorto = false
	var p := ponto_renascer(cx)
	seg.liberar_salto(cx)   # o servidor mandou: o pulo até a vila é legítimo
	cx.pos = {"mapa": "mundo", "x": p.x, "y": p.y, "dir": "down", "anim": "idle"}
	cx.ultMundo = {"x": p.x, "y": p.y}
	if cx.has("mov"):
		cx.mov.ult = {"mapa": "mundo", "x": p.x, "y": p.y, "t": Time.get_ticks_msec()}
	mandar(cx, true)
	return {"ok": true, "hp": roundi(v.hp), "x": p.x, "y": p.y}

# Barreira (escudo): absorve dano até acabar ou o tempo passar
func escudo(cx: Dictionary, valor: float, ms: int) -> void:
	var v = V(cx)
	if v == null or v.morto:
		return
	v.escudo = float(v.get("escudo", 0)) * (1 if Time.get_ticks_msec() < int(v.get("escudoAte", 0)) else 0) + valor
	v.escudoAte = Time.get_ticks_msec() + ms
	v.mudou = true
	mandar(cx, true)

var ao_curar := Callable()   # (cx, n) a cura conta na luta do chefe e na ameaça dos monstros (servidor/monstros.gd → curou)

# PvP (dono 29/10, 8.424): quem bateu ou apanhou de jogador fica "em luta de PvP" por pvp.combatExitSeconds; nesse tempo cura, poção e regeneração
# valem × pvp.balanco.curaEmPvp, e numa luta longa a cura ainda perde amortecerPorS por segundo depois de amortecerDepoisS (até amortecerMin)
func em_pvp(cx: Dictionary) -> bool:
	var v = cx.get("vida")
	return v is Dictionary and v.get("pvpT") != null and Time.get_ticks_msec() - int(v.pvpT) < int(float(Dados.obter("game").get("pvp", {}).get("combatExitSeconds", 30)) * 1000)

func marcar_pvp(cx: Dictionary) -> void:
	var v = V(cx)
	if v == null:
		return
	if not em_pvp(cx):
		v.pvpIni = Time.get_ticks_msec()
	v.pvpT = Time.get_ticks_msec()

func cura_pvp(cx: Dictionary) -> float:
	if not em_pvp(cx):
		return 1.0
	var B: Dictionary = PvpServidor.BAL()
	var num := func(k: String, p: float) -> float:   # o valor do balanço (vazio = o padrão; amortecerDepoisS vazio = sem amortecimento, como o ?? do HTML)
		var v = B.get(k)
		return float(v) if v is float or v is int else p
	var s: float = (Time.get_ticks_msec() - int(cx.vida.get("pvpIni", Time.get_ticks_msec()))) / 1000.0 - num.call("amortecerDepoisS", INF)
	return maxf(0, num.call("curaEmPvp", 1)) * (maxf(num.call("amortecerMin", 0), 1 - s * num.call("amortecerPorS", 0)) if s > 0 else 1.0)

func curar(cx: Dictionary, n: float) -> void:   # cura decidida pelo servidor (poção, habilidade)
	var v = V(cx)
	if v == null or v.morto or n <= 0:
		return
	n *= cura_pvp(cx)
	if ao_curar.is_valid():
		ao_curar.call(cx, n)
	v.hp = minf(maximos(cx).max, v.hp + n)
	v.mudou = true
	mandar(cx, true)

func dar_mana(cx: Dictionary, n: float) -> void:
	var v = V(cx)
	if v == null or v.morto or n <= 0:
		return
	v.mana = minf(maximos(cx).maxM, v.mana + n)
	v.mudou = true
	mandar(cx, true)

func gastar_mana(cx: Dictionary, n: float) -> bool:   # habilidade: tem mana? gasta
	var v = V(cx)
	if v == null or v.morto or v.mana < n:
		return false
	v.mana -= n
	v.mudou = true
	return true

func cheia(cx: Dictionary, kind: String) -> bool:   # poção com a vida/mana cheia não é usada (dono 19/10)
	var v = V(cx)
	if v == null or v.morto:
		return false
	var M := maximos(cx)
	return v.mana >= M.baseM if kind == "mana" else v.hp >= M.base

func _process(d: float) -> void:
	_t += d * 1000
	if _t < float(cfg().tickMs):
		return
	_t = 0.0
	tick()

func tick() -> void:
	if not cfg().ativo:
		return
	var agora := Time.get_ticks_msec()
	var G: Dictionary = Dados.obter("game").get("combat", {})
	for cx in mundo.conexoes.values():
		var v = V(cx)
		if v == null:
			continue
		var dt := (agora - int(v.regenT)) / 1000.0
		v.regenT = agora
		if not v.morto and dt > 0:
			var M := maximos(cx)
			# dono 31/10 (HTML 8.443): em luta (apanhou OU bateu nos últimos regenDelayMs) nada regenera — nem a dos itens (vidaServidor.regenItensEmCombate)
			var em_luta: bool = agora - maxi(int(v.ultDano), int(cx.get("ultGolpeDado", 0))) < int(G.get("regenDelayMs", 5000))
			if M.regenVida > 0 and v.hp < M.base and (not em_luta or cfg().get("regenItensEmCombate", false) == true):
				v.hp = minf(M.base, v.hp + M.base * M.regenVida * dt * cura_pvp(cx))
				v.mudou = true
			if not em_luta:
				if v.hp < M.base:
					v.hp = minf(M.base, v.hp + M.base * float(G.get("regenPctPerSec", 0.02)) * dt)
					v.mudou = true
				if v.mana < M.baseM:
					v.mana = minf(M.baseM, v.mana + M.baseM * 0.03 * dt)
					v.mudou = true
		mandar(cx)
