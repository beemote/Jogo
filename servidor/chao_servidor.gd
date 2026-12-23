extends RefCounted
class_name ChaoServidor
# ITENS NO CHÃO / PACOTES BOIANDO — portado de server/src/chao.js do HTML (S6). Regra do jogo: a ÚNICA coisa que cai são os peixes e pacotes
# que o jogador (ou o barco) carregava — quando ele morre ou o barco afunda. Ficam no banco (tabela chao_itens), espalhados em volta de onde
# caiu, por game.json → barcos3.pacoteMinutos; todos do mapa veem ("chao:add"); o primeiro que encostar leva ("chao:pegar" — o item sai do
# chão e entra no personagem na mesma transação, e o personagem é gravado junto: não duplica); os outros recebem "chao:del". Vencidos somem.
# MELHORIA sobre o HTML: ao morrer, o PRÓPRIO servidor solta os peixes/pacotes (no HTML o aparelho pedia "chao:soltar").

const LUGARES := ["inventory", "shipHold", "boatFish", "vehicleCargo"]

var banco: Banco
var mundo: MundoServidor
var vivo: Vivo

func _init(b: Banco, m: MundoServidor, v: Vivo) -> void:
	banco = b
	mundo = m
	vivo = v

static func L() -> Dictionary:
	var l := {"soltarDistanciaPx": 400, "pegarDistanciaPx": 72, "porSoltar": 40}
	l.merge(Dados.obter("servidor").get("chao", {}), true)
	return l

static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

static func pode(id) -> bool:   # só pacotes e peixes caem
	var d = Dados.tabelas.items.items.get(id)
	return d is Dictionary and (Combate._b(d.get("fish")) or id == "ITM_PACOTE_v01")

static func pub(r: Dictionary) -> Dictionary:
	var slot := {"id": r.itemId, "qty": int(r.qtd)}
	if r.get("meta") is String and r.meta != "":
		slot.meta = JSON.parse_string(r.meta)
	return {"id": int(r.id), "x": roundi(float(r.x)), "y": roundi(float(r.y)), "kind": "peixe" if Dados.tabelas.items.items.get(r.itemId, {}).get("fish") else "pacote",
		"slot": slot, "until": int(r.vence), "agua": int(r.get("agua", 0)) == 1}

func do_mapa(mapa: String) -> Array:
	return banco.linhas("SELECT * FROM chao_itens WHERE mapa = ? AND vence > ?", [mapa, agora()]).map(pub)

func _no_mapa(mapa: String) -> Array:
	return mundo.conexoes.values().filter(func(o): return o.get("pers") != null and str(o.get("pos", {}).get("mapa", "mundo") if o.get("pos") is Dictionary else "mundo") == mapa)

# onde cada item cai em volta do ponto: em terra um círculo pequeno; na água (navio afundou) em anéis (servidor.json → chao.espalharAgua)
static func espalhar(n: int, agua: bool, lim: Dictionary) -> Array:
	var out := []
	if not agua or not lim.get("espalharAgua") is Dictionary:
		for i in n:
			var a := float(i) / n * TAU + 0.4
			var r := (30.0 + (i % 2) * 18) if n > 6 else 34.0
			out.append(Vector2(cos(a) * r, sin(a) * r * 0.6))
		return out
	var E := {"raio": 80, "espaco": 36, "anel": 38, "achatar": 0.7}
	E.merge(lim.espalharAgua, true)
	var k := 0
	var r2 := float(E.raio)
	while out.size() < n:
		var cabe := maxi(1, floori(TAU * r2 / float(E.espaco)))
		var m := mini(cabe, n - out.size())
		for j in m:
			var a2 := float(j) / m * TAU + 0.4 + k * 0.35
			out.append(Vector2(cos(a2) * r2, sin(a2) * r2 * float(E.achatar)))
		k += 1
		r2 += float(E.anel)
	return out

# tira do personagem os itens pedidos ([{ lugar, idx }]) que podem cair e põe no chão em volta de (x, y)
func soltar_itens(cx: Dictionary, x: float, y: float, pedidos: Array, agua := false) -> Dictionary:
	var lim := L()
	var mapa := str(cx.get("pos", {}).get("mapa", "mundo")) if cx.get("pos") is Dictionary else "mundo"
	var c: Dictionary = cx.ch
	var saiu := []
	for p in pedidos.slice(0, int(lim.porSoltar)):
		if not p is Dictionary or not p.get("lugar") in LUGARES or not (p.get("idx") is int or p.get("idx") is float):
			continue
		var arr = c.get(p.lugar)
		var i := int(p.idx)
		if not arr is Array or i < 0 or i >= arr.size() or not arr[i] is Dictionary or not pode(arr[i].id):
			continue
		saiu.append(arr[i])
		arr[i] = null
	for k in ["shipHold", "boatFish", "vehicleCargo"]:   # porões são listas sem buracos
		if c.get(k) is Array:
			c[k] = c[k].filter(func(v): return v != null)
	if saiu.is_empty():
		return {"erro": "Nada para soltar."}
	var vence := agora() + int(float(Dados.obter("game").get("barcos3", {}).get("pacoteMinutos", 15)) * 60000)
	var lugar := espalhar(saiu.size(), agua, lim)
	var ids := []
	var ok := banco.transacao(func():
		for i in saiu.size():
			var s: Dictionary = saiu[i]
			var id := banco.inserir("INSERT INTO chao_itens (mapa, x, y, itemId, qtd, meta, deId, deNome, criado, vence, agua) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
				[mapa, x + lugar[i].x, y + lugar[i].y, s.id, int(s.get("qty", 1)), JSON.stringify(s.meta) if s.get("meta") != null else null, int(cx.pers.id), str(cx.pers.nome), agora(), vence, 1 if agua else 0])
			if id <= 0:
				return false
			ids.append(id)
		return vivo.gravar(cx))   # o personagem sem os itens é gravado junto: não duplica se o servidor cair
	if not ok:
		return {"erro": "Erro no servidor."}
	var novos := []
	for id in ids:
		var r = banco.linha("SELECT * FROM chao_itens WHERE id = ?", [id])
		if r is Dictionary:
			novos.append(pub(r))
	for o in _no_mapa(mapa):
		Rede.avisar(o.id, "chao:add", {"l": novos})
	banco.registrar("chao:soltar", cx.conta.get("id"), cx.get("ip"), "%s: %s em %s (%d, %d)" % [cx.pers.nome, ", ".join(novos.map(func(d): return "%d× %s" % [d.slot.qty, d.slot.id])), mapa, x, y])
	return {"ok": true, "l": novos}

# morreu: tudo o que pode cair (peixes e pacotes da mochila, do porão e da carga) cai onde ele estava
func ao_morrer(cx: Dictionary) -> void:
	if cx.get("ch") == null or not cx.get("pos") is Dictionary:
		return
	soltar_tudo(cx, float(cx.pos.x), float(cx.pos.y), false)

# tudo o que pode cair (peixes e pacotes da mochila, do porão e da carga) cai em volta de (x, y) — morte ou naufrágio (agua: boiando)
func soltar_tudo(cx: Dictionary, x: float, y: float, agua: bool) -> void:
	if cx.get("ch") == null:
		return
	var pedidos := []
	for lugar in LUGARES:
		var arr = cx.ch.get(lugar)
		if arr is Array:
			for i in arr.size():
				if arr[i] is Dictionary and pode(arr[i].id):
					pedidos.append({"lugar": lugar, "idx": i})
	if pedidos.size() and soltar_itens(cx, x, y, pedidos, agua).get("ok"):
		Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))

# chao:soltar (o barco afundou — Etapa 9): o servidor confere a distância e o que pode cair
func soltar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var x := float(m.get("x", NAN))
	var y := float(m.get("y", NAN))
	if is_nan(x) or is_nan(y):
		return {"erro": "Lugar inválido."}
	var p = cx.get("pos")
	if p is Dictionary and Vector2(x, y).distance_to(Vector2(float(p.x), float(p.y))) > float(L().soltarDistanciaPx):
		return {"erro": "Longe demais."}
	var r := soltar_itens(cx, x, y, m.get("itens", []) if m.get("itens") is Array else [], Combate._b(m.get("agua")))
	if r.get("ok"):
		Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	return r

func pegar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var lim := L()
	var onde := str(m.get("onde", "inventory")) if m.get("onde") in LUGARES else "inventory"
	var mapa := str(cx.get("pos", {}).get("mapa", "mundo")) if cx.get("pos") is Dictionary else "mundo"
	var r = banco.linha("SELECT * FROM chao_itens WHERE id = ?", [int(m.get("id", 0))])
	if not r is Dictionary or int(r.vence) <= agora() or str(r.mapa) != mapa:
		return {"erro": "Já não está aqui."}
	var p = cx.get("pos")
	if p is Dictionary and Vector2(float(r.x), float(r.y)).distance_to(Vector2(float(p.x), float(p.y))) > float(lim.pegarDistanciaPx) * (2 if Combate._b(m.get("barco")) else 1):
		return {"erro": "Chegue mais perto."}
	var II: Dictionary = Dados.tabelas.items.items
	var slot := {"id": r.itemId, "qty": int(r.qtd)}
	if r.get("meta") is String and r.meta != "":
		slot.meta = JSON.parse_string(r.meta)
	var c: Dictionary = cx.ch.duplicate(true)
	if onde == "inventory":
		var inv: Array = c.get("inventory", [])
		var i := inv.find(null)
		if i < 0 or inv.any(func(s): return s is Dictionary and (II.get(s.id, {}).get("fish") or s.id == "ITM_PACOTE_v01")):
			return {"erro": "Sem espaço."}   # 1 pacote OU 1 peixe no inventário
		inv[i] = slot
	elif onde == "vehicleCargo":
		var vid = c.get("vehicle", c.get("veicEstacionado", {}).get("vid") if c.get("veicEstacionado") is Dictionary else null)
		var cap_v := 0
		for v in Dados.obter("game").get("vehicles", []):
			if v.get("id") == vid:
				cap_v = int(v.get("packages", 0))
		if not c.get("vehicleCargo") is Array:
			c.vehicleCargo = []
		if c.vehicleCargo.size() >= cap_v:
			return {"erro": "Sem espaço."}
		c.vehicleCargo.append(slot)
	else:
		var cap := int(m.get("cap", 0))
		if not c.get(onde) is Array:
			c[onde] = []
		if cap and c[onde].size() >= mini(cap, 40):
			return {"erro": "Sem espaço."}
		c[onde].append(slot)
	var antes: Dictionary = cx.ch
	var foi := [false]
	var ok := banco.transacao(func():
		banco.executar("DELETE FROM chao_itens WHERE id = ?", [int(r.id)])
		if int(banco.valor("SELECT changes()")) != 1:
			foi[0] = true   # outro pegou primeiro
			return false
		cx.ch = c
		return vivo.gravar(cx))
	if not ok:
		cx.ch = antes
		return {"erro": "Outro jogador pegou primeiro." if foi[0] else "Erro no servidor."}
	for o in _no_mapa(mapa):
		Rede.avisar(o.id, "chao:del", {"id": int(r.id)})
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	banco.registrar("chao:pegar", cx.conta.get("id"), cx.get("ip"), "%s: %d× %s (de %s)" % [cx.pers.nome, int(r.qtd), r.itemId, r.get("deNome", "?")])
	return {"ok": true, "id": int(r.id), "onde": onde}

func limpar() -> void:
	banco.executar("DELETE FROM chao_itens WHERE vence <= ?", [agora()])
