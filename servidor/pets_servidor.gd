extends Node
class_name PetsServidor
# PETS SLIME DA GUILDA (server/src/petsGuilda.js + src/scenes/PetGuilda.js do HTML; dados/game.json → petsGuilda). O SERVIDOR decide tudo:
#   • pet:invocar { item }: um por vez; o ITEM SOME e ele fica duracaoMin (tempo corrido no servidor, deslogado também conta); o bônus passivo
#     vira um buff do servidor (buffsServidor, petGuilda: true) até ele ir embora; pet:guardar dispensa de vez
#   • VIDA e DEFESA (vidaFrac/defFrac × as suas na hora de invocar); o monstro que apanhou dele pode ir nele (revide: o golpe cai no pet);
#     a Gosma Brasa PROVOCA a cada cadaS s; vida zerou → morreu ("pet:morreu"), o bônus sai
#   • o ATAQUE: no HTML o aparelho batia; aqui o servidor bate a cada cadMs no monstro que você atacou por último (ou no que está atrás de você,
#     até buscaM) com danoFrac do seu dano — o aparelho só desenha ("pet:ataque")
const T := 32
var mundo: MundoServidor
var monstros: Monstros
var banco: Banco
var _t := 0.0

func _init(mu: MundoServidor, mo: Monstros, b: Banco) -> void:
	mundo = mu
	monstros = mo
	banco = b

static func P() -> Dictionary:
	return Dados.tabelas.get("game", {}).get("petsGuilda", {"lista": []})
static func def_de(id) -> Dictionary:
	for p in P().get("lista", []):
		if p.id == id:
			return p
	return {}
static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)
static func ativo(ch, t := -1) -> Variant:
	var g = ch.get("petGuilda") if ch is Dictionary else null
	if t < 0:
		t = agora()
	return g if g is Dictionary and int(g.get("ate", 0)) > t and not float(g.get("hp", 1)) <= 0 else null

func _buff(d: Dictionary, ate: int) -> Variant:
	if not d.get("buff") is Dictionary:
		return null
	return {"nome": d.nome, "comida": "pet_" + str(d.id), "talentBuff": "petg_" + str(d.id), "bonus": d.buff.get("bonus"), "stats": d.buff.get("stats"), "soma": d.buff.get("soma"),
		"value": d.buff.get("v", 0), "until": ate, "icon": d.get("icone"), "petGuilda": true}

const H := ["pet:invocar", "pet:guardar"]

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	var ch: Dictionary = cx.ch
	if t == "pet:guardar":
		if ativo(ch) == null:
			return {"erro": "Nenhum pet com você."}
		acabar(cx, "guardar")
		return {"ok": true, "pet": ch.petGuilda}
	var item := str(m.get("item", ""))
	var it := Regras.item(Dados.tabelas, item)
	var d := def_de(it.get("petGuilda")) if it.get("use") == "petGuilda" else {}
	if d.is_empty():
		return {"erro": "Isso não é um pet da guilda."}
	if Regras.contar(ch.inventory, item) < 1:
		return {"erro": "Você não tem esse pet."}
	var ag := agora()
	if ativo(ch, ag) != null:
		return {"erro": "%s já está com você (um por vez)." % def_de(ch.petGuilda.id).get("nome", "Um pet")}
	var C := P()
	var st := Combate.status(Dados.tabelas, ch)
	var ate := ag + int(float(C.get("duracaoMin", 30)) * 60000)
	var mx := maxi(1, roundi(float(st.get("maxHp", 100)) * float(d.get("vidaFrac", C.get("vidaFrac", 0.4)))))
	var df := roundi(float(st.get("def", 0)) * float(d.get("defFrac", C.get("defFrac", 0.5))))
	Regras.tirar(ch.inventory, item, 1)
	ch.petGuilda = {"id": d.id, "desde": ag, "ate": ate, "hp": mx, "max": mx, "def": df}
	var bs: Array = (ch.get("buffsServidor", []) as Array).filter(func(x): return x is Dictionary and not x.get("petGuilda") and int(x.get("until", 0)) > ag) if ch.get("buffsServidor") is Array else []
	var b = _buff(d, ate)
	if b != null:
		bs.append(b)
	ch.buffsServidor = bs
	cx.sujo = true
	cx.petProx = Time.get_ticks_msec() + int(C.get("apareceMs", 600)) + 400
	cx.petProv = Time.get_ticks_msec() + 1500
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(ch))
	banco.registrar("pet:invocar", cx.conta.get("id"), cx.get("ip"), "%s: %s (%s) · vida %d · defesa %d" % [cx.pers.nome, d.id, d.nome, mx, df])
	return {"ok": true, "pet": ch.petGuilda, "buff": b}

func acabar(cx: Dictionary, motivo: String) -> void:   # morreu (ou foi dispensado): o pet e o bônus saem
	var ch: Dictionary = cx.ch
	if ch.get("petGuilda") is Dictionary:
		ch.petGuilda.ate = mini(int(ch.petGuilda.ate), agora())
		if motivo == "morreu":
			ch.petGuilda.hp = 0
	if ch.get("buffsServidor") is Array:
		ch.buffsServidor = ch.buffsServidor.filter(func(x): return not (x is Dictionary and x.get("petGuilda")))
	cx.sujo = true
	if motivo == "morreu":
		Rede.avisar(cx.id, "pet:morreu", {})
		banco.registrar("pet:morreu", cx.conta.get("id"), cx.get("ip"), "%s: %s" % [cx.pers.nome, ch.petGuilda.get("id")])

func golpe(cx: Dictionary, d: float) -> bool:   # golpe de monstro no pet (a defesa do pet reduz); true = morreu
	var g = ativo(cx.get("ch"))
	if g == null:
		return false
	var dano := maxi(1, roundi(d * 100.0 / (100.0 + float(g.get("def", 0)))))
	g.hp = maxi(0, int(g.get("hp", g.max)) - dano)
	Rede.avisar(cx.id, "pet:vida", {"hp": g.hp, "max": g.max, "dano": dano})
	if int(g.hp) <= 0:
		acabar(cx, "morreu")
		return true
	return false

# o golpe do monstro que está "no pet" (revide/provocação) cai no pet, não no dono (chamado por servidor/monstros.gd → acertar)
func desvia(m: Dictionary, alvo: Dictionary, r: Dictionary) -> bool:
	var ef: Dictionary = m.get("ef", {})
	if ef.get("petDe") != alvo.get("id") or int(ef.get("petAte", 0)) <= Time.get_ticks_msec() or ativo(alvo.get("ch")) == null:
		return false
	golpe(alvo, float(r.get("dano", 0)))
	Rede.avisar(alvo.id, "pet:apanhou", {"de": m.id})
	return true

func _process(d: float) -> void:
	_t += d
	if _t < 0.2:
		return
	_t = 0.0
	var C := P()
	var tk := Time.get_ticks_msec()
	for cx in mundo.conexoes.values():
		if cx.get("ch") == null or not cx.get("pos") is Dictionary:
			continue
		var g = ativo(cx.ch)
		if g == null:
			if cx.ch.get("petGuilda") is Dictionary and int(cx.ch.petGuilda.get("ate", 0)) <= agora() and not cx.get("petAvisado"):
				cx.petAvisado = true
				if cx.ch.get("buffsServidor") is Array:
					cx.ch.buffsServidor = cx.ch.buffsServidor.filter(func(x): return not (x is Dictionary and x.get("petGuilda")))
				Rede.avisar(cx.id, "pet:foi", {})
			continue
		cx.petAvisado = false
		var d0 := def_de(g.id)
		var p := Vector2(float(cx.pos.x), float(cx.pos.y))
		if d0.get("provocar") is Dictionary and tk >= int(cx.get("petProv", 0)):   # Gosma Brasa: os monstros a raioM metros vão nela por ms
			var PV: Dictionary = d0.provocar
			cx.petProv = tk + int(float(PV.get("cadaS", 8)) * 1000)
			var n := 0
			for mb in monstros.mobs.values():
				if mb.morto or mb.passivo or mb.get("chefe") or mb.mapa != cx.pos.mapa or Vector2(mb.x, mb.y).distance_to(p) > float(PV.get("raioM", 4)) * T:
					continue
				mb.ef.petDe = cx.id
				mb.ef.petAte = tk + int(PV.get("ms", 3000))
				mb.ef.provDe = cx.id
				mb.ef.provAte = tk + int(PV.get("ms", 3000))
				n += 1
			if n:
				Rede.avisar(cx.id, "pet:provocou", {"n": n})
		if tk < int(cx.get("petProx", 0)):
			continue
		var alvo = monstros.mob(cx.get("petAlvo")) if cx.get("petAlvo") else null
		if alvo == null or alvo.morto or alvo.mapa != cx.pos.mapa or Vector2(alvo.x, alvo.y).distance_to(p) > float(C.get("buscaM", 8)) * T:
			alvo = null
			var bd := INF
			for mb in monstros.mobs.values():   # o monstro que está atrás de você
				if mb.morto or mb.passivo or mb.mapa != cx.pos.mapa or mb.alvo != cx.id:
					continue
				var dd := Vector2(mb.x, mb.y).distance_to(p)
				if dd <= float(C.get("buscaM", 8)) * T and dd < bd:
					bd = dd
					alvo = mb
		if alvo == null:
			continue
		cx.petProx = tk + int(C.get("cadMs", 1400))
		var st := Combate.status(Dados.tabelas, cx.ch)
		var raw := maxf(float(st.get("power", 0)), float(st.get("atq", 1))) * float(C.get("danoFrac", 0.1))
		var dano := maxi(1, roundi(raw * 100.0 / (100.0 + float(alvo.t.get("def", 0)))))
		alvo.hp -= dano
		monstros.atingido(alvo, cx, dano)
		Rede.avisar(cx.id, "pet:ataque", {"mob": alvo.id, "dano": dano, "x": roundi(alvo.x), "y": roundi(alvo.y)})
		var RV: Dictionary = C.get("revide", {})
		if not d0.get("provocar") and not alvo.get("chefe") and randf() < float(RV.get("chance", 0.35)):   # o monstro que apanhou pode ir no pet
			alvo.ef.petDe = cx.id
			alvo.ef.petAte = tk + int(RV.get("ms", 1500))
		if alvo.hp <= 0:
			monstros.morreu(alvo, cx)
