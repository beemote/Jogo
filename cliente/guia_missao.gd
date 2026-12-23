extends Node2D
class_name GuiaMissao
# O CAMINHO DA MISSÃO — porte de src/scenes/GuiaMissao.js do HTML (dono 17/10 "Trilha + mapa", 28/10 a seta, 30/10 a seta em terra e o elite).
# Para a missão seguida (a primeira aceita que tem um lugar para mostrar): onde fica o objetivo que falta — falar (NPC de missão ou loja da
# cidade mais perto), entregar (o NPC que fecha), matar (monstro vivo perto, ou a TERRA mais perto da região onde ele vive; elite = a borda
# "Elite" da região com a chance explicada), região, pescar, coletar, e o "onde" do objetivo (loja, NPC, ponto, spot, monstro).
# Longe (mais que diretoTiles), o caminho vai pelas estradas (data/world.json → net.roads, menor caminho).
# Desenho (game.json → guiaMissao): a SETA dourada girando em volta do herói com a distância em metros, a setinha pulando em cima do objetivo e
# o ponto do objetivo (que aparece também no minimapa, que é uma câmera do mesmo mundo); a linha no chão só com guiaMissao.chao true.
# Só mostra: quem decide a missão é o servidor. As casas de terra de cada região e as lojas de cada cidade vêm do mapa assado (mapa/indice.json).

const T := 32.0
var jogo: Jogo
var alvo = null              # { x, y, nome } ou null
var pts: Array = []          # rota em px (Vector2), do herói ao alvo
var _chave := ""
var _rota_t := 0
var _rota_de := Vector2.INF
var _t := 0.0
var _fase := 0.0
var _seta: Node2D            # a seta em volta do herói (filha do herói)
var _dist: Label
var _marca: Node2D           # a setinha em cima do objetivo + o ponto (no mundo)

static var _grafo := {}      # estradas como grafo: { nos: [Vector2 em tiles], viz: [[[j, d], …]] }

static func G() -> Dictionary:
	return Dados.obter("game").get("guiaMissao", {})

func _init(j: Jogo) -> void:
	jogo = j
	z_index = 4   # em cima do chão, embaixo dos personagens

func _ready() -> void:
	_seta = Node2D.new()
	_seta.z_index = 90
	_seta.draw.connect(func(): _desenhar_seta(_seta, 1.0))
	add_child(_seta)
	_dist = Label.new()
	_dist.add_theme_font_size_override("font_size", 10)
	_dist.add_theme_color_override("font_color", Color(str(G().get("seta", {}).get("cor", "#ffd24a"))))
	_dist.add_theme_color_override("font_outline_color", Color(str(G().get("seta", {}).get("contorno", "#2a160b"))))
	_dist.add_theme_constant_override("outline_size", 4)
	_dist.z_index = 90
	add_child(_dist)
	_marca = Node2D.new()
	_marca.z_index = 90
	_marca.draw.connect(func():
		_marca.draw_set_transform(Vector2.ZERO, PI / 2, Vector2.ONE * 0.9)
		_desenhar_seta(_marca, 1.0))
	add_child(_marca)

# ---------------------------------------------------------------- qual missão e onde
func missao():   # a escolhida no diário (missoes.seguida) ou a primeira aceita que tem lugar
	var M: MissoesCliente = jogo.missoes
	var lista: Array = M.aceitas.duplicate()
	var esc = M.get("seguida")
	if esc != null and esc in lista:
		lista.erase(esc)
		lista.push_front(esc)
	for id in lista:
		var q := MissoesCliente.por_id(id)
		if not q.is_empty() and objetivo(q) != null:
			return q
	return null

func objetivo(q: Dictionary):
	var M: MissoesCliente = jogo.missoes
	if M.pronta(q):
		return npc(q.get("npcFim", q.get("npc")))
	for x in M.objetivos(q, M.etapa(q)):
		if x.ok:
			continue
		var o: Dictionary = x.o
		var a = o.get("alvo")
		var p = null
		match str(o.get("t", "")):
			"falar": p = loja(str(a).substr(5)) if str(a).begins_with("loja:") else npc(a)
			"matar": p = monstro(str(a))
			"regiao": p = null if str(a).begins_with("cont:") else regiao(a)
			"pescar": p = _pesca()
			"coletar": p = coleta(str(a) if a != null else "")
			"esfolar": p = monstro(str(o.get("onde", {}).get("monstro", a)) if o.get("onde") is Dictionary else str(a))
			"ter":
				if not o.get("onde") and not o.get("entrega"):   # "tenha N ervas": vai para onde se pega (a coleta/caça da mesma etapa)
					for ir in M.objetivos(q, M.etapa(q)).map(func(z): return z.o):
						if ir != o and ir.get("t") in ["coletar", "matar", "esfolar"]:
							p = coleta(str(ir.alvo)) if ir.t == "coletar" else monstro(str(ir.get("onde", {}).get("monstro", ir.alvo)) if ir.get("onde") is Dictionary else str(ir.alvo))
							break
				elif o.get("entrega") and not o.get("onde"):
					p = npc(q.get("npcFim", q.get("npc")))
			"craft": p = material(o, x)   # falta material → onde se colhe; tem tudo → o NPC (onde.loja, abaixo)
		var onde = o.get("onde") if o.get("onde") is Dictionary else {}
		if p == null and onde.get("loja"):
			p = loja(str(onde.loja))
		if p == null and onde.get("npc"):
			p = npc(onde.npc)
		var pt = onde.get("ponto", o.get("ponto"))
		if p == null and pt is Array:
			p = {"x": float(pt[0]) * T + T / 2, "y": float(pt[1]) * T + T / 2, "nome": str(o.get("texto", "Objetivo"))}
		if p == null and onde.get("spot"):
			for s in Dados.obter("fishing").get("spots", []):
				if s.get("id") == onde.spot:
					p = {"x": float(s.x) * T + T / 2, "y": float(s.y) * T + T / 2, "nome": str(s.get("name", "Ponto de pesca"))}
		if p == null and onde.get("monstro"):
			p = monstro(str(onde.monstro))
		if p != null:
			return p
	return null

func proxima():   # a missão que dá para aceitar agora com o NPC mais perto
	var M: MissoesCliente = jogo.missoes
	var P := jogo.heroi.pos()
	var m = null
	var md := INF
	for q in MissoesCliente.lista():
		if q.id in M.aceitas or not M.liberada(q):
			continue
		var n = npc(q.get("npc"))
		if n == null:
			continue
		var d := P.distance_to(Vector2(n.x, n.y))
		if d < md:
			md = d
			m = {"q": {"id": q.id, "nome": "Nova missão: %s" % q.get("nome", "")}, "alvo": {"x": n.x, "y": n.y, "nome": "%s — nova missão" % n.nome}}
	return m

# CONTORNO (HTML 8.443/8.452): o que a missão seguida pede ganha brilho — pontos de coleta do tipo/recurso pedido, monstros/bichos do nome pedido
# e o NPC de destino; só perto (contorno.raioTiles) e no máximo contorno.max ao mesmo tempo
var _brilho := {}
func _contorno(q, al) -> void:
	var C: Dictionary = G().get("contorno", {})
	var quer := []
	if C.get("ativo") != false and q is Dictionary and q.has("etapas") and jogo.heroi:
		var P := jogo.heroi.pos()
		var R := float(C.get("raioTiles", 12)) * T
		var M: MissoesCliente = jogo.missoes
		var L := []
		if not M.pronta(q):
			for x in M.objetivos(q, M.etapa(q)):
				if x.ok:
					continue
				var o: Dictionary = x.o
				if o.get("t") == "coletar":
					for e in jogo.mundo.objetos_perto(P, R, func(n): return n.visible and ColetaServidor.tipo_da_peca(n.get_meta("peca")) == str(o.get("alvo"))):
						L.append([e[0], e[1]])
				if o.get("t") in ["matar", "esfolar"] and jogo.monstros:
					var nome := str(o.get("onde", {}).get("monstro", o.get("alvo", "")) if o.get("onde") is Dictionary else o.get("alvo", "")).to_lower()
					for mob in jogo.monstros.mobs.values():
						if (mob.dead if o.t == "esfolar" else not mob.dead) and str(mob.t.get("name", "")).to_lower() == nome and mob.no.position.distance_to(P) <= R:
							L.append([mob.no.position.distance_to(P), mob.no])
		if al is Dictionary and str(al.get("nome", "")).begins_with("Colher "):   # o ponto da coleta do material que falta (e os outros do mesmo recurso)
			var res: String = str(al.nome).substr(7)
			for e in jogo.mundo.objetos_perto(P, R, func(n): return n.visible and recurso_de(str(n.get_meta("peca"))) == res):
				L.append([e[0], e[1]])
		if al is Dictionary:
			for n in jogo.mundo.npcs:
				if is_instance_valid(n) and n.position.distance_to(Vector2(al.x, al.y)) < T * 1.5 and n.position.distance_to(P) <= R:
					L.append([n.position.distance_to(P), n])
		L.sort_custom(func(a, b): return a[0] < b[0])
		for e in L.slice(0, int(C.get("max", 6))):
			quer.append(e[1])
	var cor := Color(str(C.get("cor", "#ffd24a")))
	for no in _brilho.keys():
		if not is_instance_valid(no):
			_brilho.erase(no)
		elif not no in quer:
			no.modulate = _brilho[no]
			_brilho.erase(no)
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
	for no in quer:
		if not _brilho.has(no):
			_brilho[no] = no.modulate
		no.modulate = Color(1, 1, 1).lerp(Color(cor.r * 1.6, cor.g * 1.6, cor.b * 1.2), 0.35 + 0.25 * pulso)

func npc(id):   # NPC de missão: cidade + posição a partir do centro (o mesmo que o gerador usa)
	var n := MissoesCliente.npc(id)
	var t = Dados.obter("world").get("net", {}).get("towns", {}).get(n.get("cidade"))
	if not t is Array or n.get("dx") == null:
		return null
	var aj = Dados.obter("cities").get("npcAjuste", {}).get("pos", {}).get("npc_%s_q_%s" % [n.get("cidade"), id])   # NPC tirado de trás de árvore/casa
	if aj is Array:
		return {"x": float(aj[0]), "y": float(aj[1]), "nome": str(n.get("nome", id))}
	return {"x": (float(t[0]) + float(n.dx)) * T + T / 2, "y": (float(t[1]) + float(n.get("dy", 0))) * T + T - 2, "nome": str(n.get("nome", id))}

func loja(qual: String):   # a loja na cidade mais perto; a da entrega pula as cidades onde o pacote da mochila/carga foi feito (dono 30/10, 8.428)
	var fora := {}
	if qual == "entrega":
		for s in jogo.itens.get("inventory", []) + jogo.itens.get("vehicleCargo", []):
			if s is Dictionary and s.get("id") == "ITM_PACOTE_v01" and s.get("meta") is Dictionary and s.meta.get("origin"):
				fora[s.meta.origin] = true
	var p := jogo.heroi.pos()
	var m = null
	var md := INF
	for l in jogo.mundo.mapa.indice.get("lojas", []):
		if l[0] != qual or fora.has(l[4]):
			continue
		var d := p.distance_to(Vector2(float(l[1]), float(l[2])))
		if d < md:
			md = d
			m = {"x": float(l[1]), "y": float(l[2]), "nome": str(l[3])}
	return m

static func regiao(id):
	var r = Dados.obter("world").get("regions", {}).get(id)
	if not r is Dictionary or not r.get("center") is Array:
		return null
	var W: Dictionary = Dados.obter("world")
	return {"x": float(r.center[0]) * float(W.widthTiles) * T, "y": float(r.center[1]) * float(W.heightTiles) * T, "nome": str(r.get("name", id))}

# a casa de terra da região mais perto de você, fora das vilas (onde os monstros nascem); borda = a faixa "Elite" (regionSubzones), onde o
# elite tem 5× mais chance (servidor/monstros.gd → subzona_elite). Dono 30/10: a seta apontava o CENTRO da região, às vezes no mar.
func terra(rid, borda := false):
	var L: Array = jogo.mundo.mapa.indice.get("terraRegiao", {}).get(rid, [])
	if L.is_empty():
		return null
	var M := L
	if borda:
		var r = Dados.obter("world").get("regions", {}).get(rid)
		var town = Dados.obter("world").get("net", {}).get("towns", {}).get(rid)
		var Z = null
		for z in Dados.obter("game").get("regionSubzones", []):
			if z.get("id") == "elite":
				Z = z
		if r is Dictionary and Z is Dictionary:
			var cx: float = float(town[0]) if town is Array else float(r.tileX) + float(r.widthTiles) / 2
			var cy: float = float(town[1]) if town is Array else float(r.tileY) + float(r.heightTiles) / 2
			var R := 0.5 * maxf(float(r.widthTiles), float(r.heightTiles))
			var B: Array = L.filter(func(t): return Vector2(float(t[0]) - cx, float(t[1]) - cy).length() / R >= float(Z.get("from", 0.85)))
			if B.size():
				M = B
	var p := jogo.heroi.pos() / T
	var m = null
	var md := INF
	for t in M:
		var d := Vector2(float(t[0]), float(t[1])).distance_squared_to(p)
		if d < md:
			md = d
			m = t
	return {"x": float(m[0]) * T + T / 2, "y": float(m[1]) * T + T / 2} if m != null else null

func monstro(qual: String):   # monstro vivo perto (já na tela) ou a terra mais perto da região onde ele vive
	var serve := func(t: Dictionary) -> bool:
		if qual == "elite":
			return false
		if qual.begins_with("familia:"):
			return t.get("familia") == qual.substr(8)
		if qual.begins_with("nivel:"):
			return int(t.get("level", 0)) >= int(qual.substr(6))
		return t.get("name") == qual
	var p := jogo.heroi.pos()
	var m = null
	var md := INF
	if jogo.monstros:
		for mob in jogo.monstros.mobs.values():
			if mob.dead or not (mob.elite if qual == "elite" else serve.call(mob.t)):
				continue
			var d: float = mob.no.position.distance_to(p)
			if d < md:
				md = d
				m = {"x": mob.no.position.x, "y": mob.no.position.y, "nome": str(mob.t.get("name", qual))}
	if m != null and md < float(G().get("monstroPertoTiles", 30)) * T:
		return m
	var ch := float(Dados.obter("game").get("elite", {}).get("spawnChance", 0.01))
	var pct := func(n: float) -> String: return str(snappedf(n, 0.1)).replace(".", ",").trim_suffix(",0")
	for r in Dados.obter("regions").get("regions", []):
		var t = null
		for x in r.get("monsters", []):
			if t == null and (x.get("category") == "elite" if qual == "elite" else serve.call(x)):
				t = x
		if t == null:
			continue
		var elite: bool = t.get("category") == "elite"
		var fam = null
		if elite:
			for x in r.get("monsters", []):
				if fam == null and x.get("category") != "elite" and x.get("familia") and x.get("familia") == t.get("familia"):
					fam = x
		var c = (terra(r.id, true) if elite else null)
		if c == null:
			c = terra(r.id)
		if c == null:
			c = regiao(r.id)
		if c == null:
			continue
		var d := p.distance_to(Vector2(c.x, c.y))
		if d >= md:
			continue
		md = d
		var reg := str(Dados.obter("world").get("regions", {}).get(r.id, {}).get("name", r.get("name", "")))
		# dono 30/10: o elite não nasce sozinho — a seta mostra onde ele aparece e explica a chance
		var nome := ("%s (elite) — derrote %s em %s: %s%% de chance por monstro (%s%% nesta borda da região)" % [t.name, fam.name if fam else "os monstros", reg, pct.call(ch * 100), pct.call(ch * 500)]) if elite else "%s — %s" % [t.name, reg]
		m = {"x": c.x, "y": c.y, "nome": nome}
	if m == null:   # bicho de caça (não está na lista de monstros das regiões)
		m = fauna(qual)
	return m

func _pesca():
	var p := jogo.heroi.pos()
	var m = null
	var md := INF
	for f in Dados.obter("world").get("net", {}).get("fishing", []):
		var c := Vector2((float(f.x) + float(f.get("w", 16)) / 2) * T, (float(f.y) + float(f.get("h", 10)) / 2) * T)
		var d := c.distance_to(p)
		if d < md:
			md = d
			m = {"x": c.x, "y": c.y, "nome": "Ponto de pesca"}
	return m

func coleta(tipo: String, nome_res := ""):   # árvore, pedra ou erva já carregada perto (a mesma conta do coletar); nome_res = só desse recurso
	var l: Array = jogo.mundo.objetos_perto(jogo.heroi.pos(), 60 * T, func(o): return o.visible and (tipo == "" or ColetaServidor.tipo_da_peca(o.get_meta("peca")) == tipo) and ColetaServidor.tipo_da_peca(o.get_meta("peca")) != "" and (nome_res == "" or recurso_de(str(o.get_meta("peca"))) == nome_res))
	return {"x": l[0][1].position.x, "y": float(l[0][1].get_meta("pe_y")), "nome": "Coleta"} if l.size() else null

static func recurso_de(peca: String) -> String:   # o nome do recurso (resources.json) cujo ponto é esta peça (nodeRes do HTML)
	for kind in ["herbs", "mining", "lumber"]:
		var Rk = Dados.obter("resources").get(kind, {})
		if Rk is Dictionary:
			for nm in Rk:
				if Rk[nm] is Dictionary and peca in Rk[nm].get("nodes", []):
					return str(nm)
	return ""

# missão de fazer um item (pó, tábua, barra…): falta material da receita → até onde se colhe esse material; com tudo na mochila, null (o NPC)
func material(o: Dictionary, x: Dictionary):
	var rec = null
	for l in Dados.obter("crafting").get("recipes", {}).values():
		if l is Array and rec == null:
			for r in l:
				if r is Dictionary and r.get("out") == o.get("alvo"):
					rec = r
					break
	if not rec is Dictionary or not rec.get("need") is Dictionary:
		return null
	var falta := maxi(1, int(o.get("qtd", 1)) - int(x.get("n", 0)))
	var vezes := ceili(falta / float(rec.get("qty", 1)))
	var inv: Array = jogo.itens.get("inventory", [])
	for id in rec.need:
		if Regras.contar(inv, id) >= int(rec.need[id]) * vezes:
			continue
		for kind in ["herbs", "mining", "lumber"]:
			var Rk = Dados.obter("resources").get(kind, {})
			if not Rk is Dictionary:
				continue
			for nm in Rk:
				if Rk[nm] is Dictionary and Rk[nm].get("id") == id:
					var p = coleta(kind, str(nm))
					if p == null:
						p = coleta(kind)
					if p != null:
						p.nome = "Colher %s" % nm
						return p
	return null

# o coelho e os outros bichos de caça nascem nas regiões cuja faixa de nível bate com a deles (animals.json → wild[].faixa) — a terra mais perto
func fauna(qual: String):
	var low := qual.to_lower()
	var p := jogo.heroi.pos()
	var m = null
	var md := INF
	for w in Dados.obter("animals").get("wild", {}).values():
		if not w is Dictionary or w.get("guardado"):
			continue
		var bate: bool = str(w.get("name", "")).to_lower() == low or (w.get("visualLugar", []) as Array).any(func(v): return str(v.get("nome", "")).to_lower() == low)
		if not bate:
			continue
		for r in Dados.obter("regions").get("regions", []):
			if w.get("faixa") is Array and not (float(r.get("levelMin", 0)) >= float(w.faixa[0]) and float(r.get("levelMin", 0)) <= float(w.faixa[1])):
				continue
			var c = terra(r.id)
			if c == null:
				c = regiao(r.id)
			if c == null:
				continue
			var d := p.distance_to(Vector2(c.x, c.y))
			if d < md:
				md = d
				m = {"x": c.x, "y": c.y, "nome": "%s — %s" % [w.name, Dados.obter("world").get("regions", {}).get(r.id, {}).get("name", r.get("name", ""))]}
	return m

# ---------------------------------------------------------------- RASTREAR o barco/veículo parado (Obras.veicRastrear do HTML 8.439): a seta AZUL em
# volta do herói com a distância e o ponto (no minimapa também); desliga ao chegar (barco 5 m, terra 3 m), ao entrar nele ou quando ele volta para a janela
var rastreio = null   # { tipo: "barco" | "terra" } ou null
var pacote_destino := ""
var _tinha_pacote := false   # a cidade escolhida na Máquina de Pacotes (a seta leva até a Guilda de Transportes de lá; sai ao entregar)
var _seta_r: Node2D
var _dist_r: Label
var _marca_r: Node2D

func rastrear(tipo) -> void:
	rastreio = {"tipo": tipo} if tipo != null else null
	if rastreio != null:
		jogo.avisar("Rastreando o seu %s: siga a seta azul." % ("barco" if tipo == "barco" else "veículo"))

func _rastreio_pos():
	if rastreio == null:
		return null
	if rastreio.tipo == "barco":
		var b = jogo.naval.barco   # ch.barcoEstacionado { x, y, … }
		if jogo.naval.dentro or not b is Dictionary:
			return null
		return Vector2(float(b.x), float(b.y))
	var V: VeiculosCliente = jogo.veiculos
	if V.vehicle != "" or not V.est is Dictionary:
		return null
	return Vector2(float(V.est.x), float(V.est.y))

func _rastreio_tick() -> void:
	if _seta_r == null:
		_seta_r = Node2D.new()
		_seta_r.z_index = 90
		_seta_r.draw.connect(func():
			var pts := PackedVector2Array([Vector2(14, 0), Vector2(-6, -11), Vector2(-1, 0), Vector2(-6, 11)])
			_seta_r.draw_colored_polygon(pts, Color("#5fd3ff"))
			_seta_r.draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#0b2233"), 2.0))
		add_child(_seta_r)
		_dist_r = Label.new()
		_dist_r.add_theme_font_size_override("font_size", 10)
		_dist_r.add_theme_color_override("font_color", Color("#5fd3ff"))
		_dist_r.add_theme_color_override("font_outline_color", Color("#0b2233"))
		_dist_r.add_theme_constant_override("outline_size", 4)
		_dist_r.z_index = 90
		add_child(_dist_r)
		_marca_r = Node2D.new()
		_marca_r.z_index = 90
		_marca_r.draw.connect(func():
			_marca_r.draw_circle(Vector2.ZERO, 7, Color("#0b2233"))
			_marca_r.draw_circle(Vector2.ZERO, 5, Color("#5fd3ff")))
		add_child(_marca_r)
	var q = _rastreio_pos()
	var P := jogo.heroi.pos() if jogo.heroi else Vector2.ZERO
	if rastreio != null and q == null:
		rastreio = null
	if rastreio != null and P.distance_to(q) < (5.0 if rastreio.tipo == "barco" else 3.0) * T:
		jogo.avisar("Você chegou no seu %s." % ("barco" if rastreio.tipo == "barco" else "veículo"))
		rastreio = null
	var on := rastreio != null and jogo.sala == null
	_seta_r.visible = on
	_dist_r.visible = on
	_marca_r.visible = on
	if not on:
		return
	var c := P + Vector2(0, -20)
	var ang := (q - c).angle()
	_seta_r.position = c + Vector2.from_angle(ang) * 62
	_seta_r.rotation = ang
	_dist_r.text = "%s %d m" % ["Barco" if rastreio.tipo == "barco" else "Veículo", roundi(P.distance_to(q) / T)]
	_dist_r.reset_size()
	_dist_r.position = c + Vector2.from_angle(ang) * 84 - _dist_r.size / 2
	_marca_r.position = q

# ---------------------------------------------------------------- o caminho pelas estradas
static func _estradas() -> Dictionary:
	if not _grafo.is_empty():
		return _grafo
	var nos: Array = []
	var ids := {}
	var viz: Array = []
	var no := func(x: float, y: float) -> int:
		var k := "%s,%s" % [x, y]
		if not ids.has(k):
			ids[k] = nos.size()
			nos.append(Vector2(x, y))
			viz.append([])
		return ids[k]
	var liga := func(a: int, b: int) -> void:
		if a != b:
			var d: float = nos[a].distance_to(nos[b])
			viz[a].append([b, d])
			viz[b].append([a, d])
	var dono := {}
	var pontas := []
	var RR: Array = Dados.obter("world").get("net", {}).get("roads", []).filter(func(r): return (r.get("pts", []) as Array).size())
	for k in RR.size():
		var r: Dictionary = RR[k]
		var a := -1
		for pt in r.pts:
			var b: int = no.call(float(pt[0]), float(pt[1]))
			if not dono.has(b):
				dono[b] = k
			if a >= 0:
				liga.call(a, b)
			a = b
		pontas.append([no.call(float(r.pts[0][0]), float(r.pts[0][1])), r.get("a"), k])
		pontas.append([no.call(float(r.pts[-1][0]), float(r.pts[-1][1])), r.get("b"), k])
	# HTML 8.443: as estradas acabam nos portões e os ramais encostam no meio de outra sem ponto em comum — liga as pontas da mesma cidade e
	# cada ponta ao ponto mais perto de outra estrada (até guiaMissao.emendaTiles)
	var por_cidade := {}
	for p in pontas:
		if p[1] and p[1] != "rede":
			if not por_cidade.has(p[1]):
				por_cidade[p[1]] = []
			por_cidade[p[1]].append(p[0])
	for L in por_cidade.values():
		for i in L.size():
			for j in range(i + 1, L.size()):
				liga.call(L[i], L[j])
	var E := float(G().get("emendaTiles", 4))
	for p in pontas:
		var m := -1
		var md := E
		for j in nos.size():
			if dono.get(j, -1) == p[2]:
				continue
			var dd: float = nos[j].distance_to(nos[p[0]])
			if dd < md:
				md = dd
				m = j
		if m >= 0:
			liga.call(p[0], m)
	_grafo = {"nos": nos, "viz": viz}
	return _grafo

static func _mais_perto(p: Vector2) -> Array:
	var nos: Array = _estradas().nos
	var m := -1
	var md := INF
	for i in nos.size():
		var d: float = nos[i].distance_to(p)
		if d < md:
			md = d
			m = i
	return [m, md]

static func _dijkstra(a: int, b: int) -> Array:   # menor caminho de nós (vazio se não ligam)
	var viz: Array = _estradas().viz
	var dist := {a: 0.0}
	var de := {}
	var feito := {}
	var fila: Array = [[0.0, a]]
	while fila.size():
		var mi := 0
		for i in fila.size():
			if fila[i][0] < fila[mi][0]:
				mi = i
		var it: Array = fila[mi]
		fila.remove_at(mi)
		var u: int = it[1]
		if feito.has(u):
			continue
		feito[u] = true
		if u == b:
			break
		for e in viz[u]:
			var nd: float = it[0] + float(e[1])
			if nd < float(dist.get(e[0], INF)):
				dist[e[0]] = nd
				de[e[0]] = u
				fila.append([nd, e[0]])
	if not feito.has(b):
		return []
	var out := [b]
	while out[0] != a:
		out.push_front(de[out[0]])
	return out

func rota(al: Vector2) -> Array:
	var P := jogo.heroi.pos()
	var d_tiles := P.distance_to(al) / T
	if d_tiles < float(G().get("diretoTiles", 40)) or Dados.obter("world").get("net", {}).get("roads", []).is_empty():
		return [P, al]
	var A := _mais_perto(P / T)
	var B := _mais_perto(al / T)
	if A[0] < 0 or B[0] < 0 or A[1] + B[1] >= d_tiles:
		return [P, al]
	var cam: Array = [A[0]] if A[0] == B[0] else _dijkstra(A[0], B[0])
	if cam.is_empty():   # as estradas daqui não chegam lá: pelas estradas até o ponto ligado mais perto do objetivo, o resto em linha reta (HTML 8.443)
		var nos: Array = _estradas().nos
		var viz: Array = _estradas().viz
		var vis := {A[0]: true}
		var fila: Array = [A[0]]
		var m: int = A[0]
		var md := INF
		while fila.size():
			var u: int = fila.pop_back()
			var dd: float = nos[u].distance_to(al / T)
			if dd < md:
				md = dd
				m = u
			for e in viz[u]:
				if not vis.has(e[0]):
					vis[e[0]] = true
					fila.append(e[0])
		if A[1] + md >= d_tiles:
			return [P, al]
		cam = [A[0]] if m == A[0] else _dijkstra(A[0], m)
		if cam.is_empty():
			return [P, al]
	var out: Array = [P]
	for i in cam:
		out.append(_estradas().nos[i] * T)
	out.append(al)
	return out

# ---------------------------------------------------------------- todo quadro
func _process(d: float) -> void:
	_rastreio_tick()
	var K := G()
	_t -= d
	if _t <= 0:
		_t = float(K.get("atualizarMs", 200)) / 1000.0
		_atualizar(K)
	var P := jogo.heroi.pos() if jogo.heroi else Vector2.ZERO
	var S: Dictionary = K.get("seta", {})
	var mostra: bool = alvo != null and S.get("ativo", true) != false and P.distance_to(Vector2(alvo.x, alvo.y)) >= float(K.get("chegouTiles", 2)) * T
	_seta.visible = mostra
	_dist.visible = mostra and S.get("distancia", true) != false
	_marca.visible = alvo != null and S.get("marcaNoAlvo", true) != false
	if alvo != null:
		_marca.position = Vector2(alvo.x, alvo.y - 78 - absf(sin(Time.get_ticks_msec() / 220.0)) * 8)
	if mostra:
		var prox := Vector2(alvo.x, alvo.y)   # o próximo ponto do caminho que ainda está à frente (pelo menos 3 ladrilhos)
		var i_a := -1
		for i in range(1, pts.size()):
			if pts[i].distance_to(P) > 3 * T:
				prox = pts[i]
				i_a = i
				break
		var d_cam := P.distance_to(Vector2(alvo.x, alvo.y))   # a distância do caminho que falta (pelas estradas — HTML 8.443)
		if i_a > 0:
			d_cam = pts[i_a].distance_to(P)
			for i in range(i_a, pts.size() - 1):
				d_cam += pts[i].distance_to(pts[i + 1])
		var c := P + Vector2(0, -20)
		var ang := (prox - c).angle()
		var r := float(S.get("raioPx", 46)) * (1 + sin(Time.get_ticks_msec() / 160.0) * float(S.get("pulsar", 0.12)))
		_seta.position = c + Vector2.from_angle(ang) * r
		_seta.rotation = ang
		_dist.text = "%d m" % roundi(d_cam / T)
		_dist.reset_size()
		_dist.position = c + Vector2.from_angle(ang) * (r + 20) - _dist.size / 2
	if K.get("chao") == true:
		_fase = fmod(_fase + float(K.get("velocidade", 0.12)), 1.0)
		queue_redraw()

func _atualizar(K: Dictionary) -> void:
	if K.get("ativo") == false or jogo.sala != null or jogo.naval.dentro or jogo.naval.a_bordo != null or not jogo.heroi:
		alvo = null
		pts = []
		return
	var q = missao()
	var al = objetivo(q) if q != null else null
	if pacote_destino != "":   # rota do pacote escolhida na Máquina (HTML 8.443): a seta leva até a Guilda de Transportes de lá
		var tem_pac: bool = (jogo.itens.get("inventory", []) + jogo.itens.get("vehicleCargo", [])).any(func(s): return s is Dictionary and s.get("id") == "ITM_PACOTE_v01") or jogo.itens.get("pkgQueue", []).size() > 0
		if not tem_pac and _tinha_pacote:   # entregou: a rota sai
			pacote_destino = ""
		_tinha_pacote = tem_pac
		for l in jogo.mundo.mapa.indice.get("lojas", []):
			if pacote_destino != "" and l[0] == "entrega" and l[4] == pacote_destino:
				q = {"id": "pacote", "nome": "Entregar pacote"}
				al = {"x": float(l[1]), "y": float(l[2]), "nome": "Guilda de Transportes — %s" % Combate.reg(Dados.tabelas, pacote_destino).get("name", pacote_destino)}
	if al == null and K.get("proximaMissao") != false:   # entregou e a próxima está com outro NPC: a seta leva até ele (HTML 8.443)
		var px = proxima()
		if px != null:
			q = px.q
			al = px.alvo
	_contorno(q if al != null else null, al)
	if al == null:
		alvo = null
		pts = []
		return
	var P := jogo.heroi.pos()
	var chave := "%s:%d,%d" % [q.id, roundi(al.x / T), roundi(al.y / T)]
	var agora := Time.get_ticks_msec()
	if chave != _chave or _rota_de.distance_to(P) > float(K.get("recalcularTiles", 6)) * T or agora - _rota_t > int(K.get("recalcularMs", 3000)):
		pts = rota(Vector2(al.x, al.y))
		_chave = chave
		_rota_t = agora
		_rota_de = P
	alvo = al
	alvo.missao = q.get("nome", "")

func _desenhar_seta(no: CanvasItem, k: float) -> void:
	var S: Dictionary = G().get("seta", {})
	var t := float(S.get("tamanho", 1)) * k
	var fi := Color(str(S.get("cor", "#ffd24a")))
	var co := Color(str(S.get("contorno", "#2a160b")))
	var pts_ := func(L: Array, e: float) -> PackedVector2Array:
		var o := PackedVector2Array()
		for v in L:
			o.append(Vector2(v[0], v[1]) * t * e)
		return o
	no.draw_colored_polygon(pts_.call([[14, 0], [-6, -11], [-1, 0], [-6, 11]], 1.25), co)
	no.draw_colored_polygon(pts_.call([[14, 0], [-6, -11], [-1, 0], [-6, 11]], 1.0), fi)
	no.draw_colored_polygon(pts_.call([[12, -1], [-4, -9], [-1, -1]], 1.0), Color(1, 1, 1, 0.55))

# a linha no chão (só com guiaMissao.chao true): traço dourado com contorno escuro, em pedaços que andam para o objetivo
func _draw() -> void:
	var K := G()
	if K.get("chao") != true or alvo == null or pts.size() < 2:
		return
	var P := jogo.heroi.pos()
	if P.distance_to(Vector2(alvo.x, alvo.y)) < float(K.get("chegouTiles", 2)) * T:
		return
	var L: Array = pts.duplicate()
	L[0] = P
	var mx := float(K.get("trilhaTiles", 40)) * T
	var cor := Color(str(K.get("cor", "#ffd24a")))
	var larg := float(K.get("larguraLinha", 4))
	var traco := float(K.get("tracoTiles", 0.7)) * T
	var ciclo := traco + float(K.get("vaoTiles", 0.35)) * T
	var s := -ciclo * (1 - _fase)
	var acum := 0.0
	for i in L.size() - 1:
		var a: Vector2 = L[i]
		var b: Vector2 = L[i + 1]
		var comp := a.distance_to(b)
		if comp < 1:
			continue
		var u := (b - a) / comp
		while s < acum + comp and s < mx:
			var x0 := maxf(maxf(s, acum), T * 0.6)
			var x1 := minf(minf(s + traco, acum + comp), mx)
			if x1 > x0:
				var al := maxf(0.25, 1 - x0 / mx) * float(K.get("opacidade", 1))
				draw_line(a + u * (x0 - acum), a + u * (x1 - acum), Color(0.16, 0.09, 0.04, al * 0.75), larg + 3)
				draw_line(a + u * (x0 - acum), a + u * (x1 - acum), Color(cor, al), larg)
			if s + traco > acum + comp:
				break
			s += ciclo
		acum += comp
