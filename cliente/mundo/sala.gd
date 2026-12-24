extends Node2D
class_name Sala
# INTERIOR DE UM PRÉDIO (como src/scenes/InteriorScene.js do HTML): cada prédio tem a SUA sala (dados/interiors.json → rooms) mais as edições
# publicadas no editor de mapa (dados/map_edits.json → interiors.<sala>, aplicadas por cima — applyInteriorEdits do HTML, portado inteiro).
# Dois tipos de sala: "mapa" (grade de colisão "solid", móveis em sprites, escadas em links, saída em exit, usos: cama, baú…) e a antiga
# (chão e parede de ladrilho, porta no meio de baixo, itens com colisão própria). ELYNDRA 3D: aqui ficam as regras (colisão, saída, NPCs, usos);
# o desenho — piso, paredes e móveis do Blender — é o Sala3D (cliente/mundo3d/sala3d.gd). Personagens = Boneco (Ator3D).

const T := 32

var chave := ""                  # a sala (ex.: "ferraria")
var sala: Dictionary             # a sala com as edições aplicadas
var predio := {}                 # quem chamou: { room, label, npc, bau, via } (como o HTML)
var W := 0
var H := 0
var spawn := Vector2.ZERO
var saida = null                 # { x0, x1, y } (sala "mapa")
var interativos: Array = []      # { role: npc|cama|bau|escada|saida…, x, y, … }
var npcs: Array = []             # personagens da sala: { cid, x, y, row, talk, loja, bicho, escala, label, npc, no (o nó desenhado) }
var paredes: Array = []          # retângulos de colisão [x0, y0, x1, y1] (também viram StaticBody2D)
var pecas: Node2D                # Y-sort: móveis + (depois) personagens
var fundo := Color.BLACK         # em volta da sala (dono 30/10: preto) — dados/game.json → interiorFundo
var _cat: Dictionary
var _corpo: StaticBody2D
var cena3d: Node3D               # a sala em 3D (cliente/mundo3d/sala3d.gd)

func montar(qual: String, de_onde := {}) -> bool:
	var rooms: Dictionary = Dados.obter("interiors").get("rooms", {})
	chave = qual if rooms.has(qual) else "pescador"   # como o HTML: sala que não existe vira a do pescador
	predio = de_onde
	_cat = Dados.obter("assets_catalog")
	sala = Sala.aplicar_edicoes(rooms[chave], Dados.obter("map_edits").get("interiors", {}).get(chave, []))
	W = int(sala.get("w", 10)) * T
	H = int(sala.get("h", 10)) * T
	tree_exiting.connect(func(): if is_instance_valid(cena3d): cena3d.queue_free())
	pecas = Node2D.new()
	pecas.name = "Pecas"
	pecas.y_sort_enabled = true
	add_child(pecas)
	_corpo = StaticBody2D.new()
	_corpo.name = "Paredes"
	add_child(_corpo)
	saida = sala.get("exit") if sala.get("type") == "mapa" else null
	cena3d = Sala3D.fazer(self)
	if sala.get("type") == "mapa":
		_montar_mapa()
	else:
		_montar_antiga()
	Sala3D.arrumar(cena3d)
	_personagens()
	for r in paredes:
		var f := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(r[2] - r[0], r[3] - r[1])
		f.shape = s
		f.position = Vector2((r[0] + r[2]) / 2.0, (r[1] + r[3]) / 2.0)
		_corpo.add_child(f)
	return true

# ---------------------------------------------------------------- edições do editor (applyInteriorEdits do HTML)
static func aplicar_edicoes(base: Dictionary, ops: Array) -> Dictionary:
	var r: Dictionary = base.duplicate(true)
	var L := "sprites" if r.get("type") == "mapa" else "items"
	var lista: Array = r.get(L, [])
	for i in lista.size():
		if not lista[i].has("ref"):
			lista[i].ref = "s%d" % i
	r[L] = lista
	if not r.has("blocks"):
		r.blocks = []
	var cat: Dictionary = Dados.obter("assets_catalog").get("props", {})
	var pe := func(x: float, y: float, w: float) -> Array: return [roundf(x - w / 2), y - 12, roundf(x + w / 2), y]
	var achar := func(ref) -> Variant:
		if ref == "npc":
			return r.get("npcSpot", r.get("npc"))
		for q in r[L]:
			if q.get("ref") == ref:
				return q
		for q in r.get("extraNpcs", []):
			if q.get("ref") == ref:
				return q
		return null
	var largura := func(q: Dictionary) -> float:
		var c = cat.get(q.get("prop", ""))
		return float(c.width) * float(c.get("scale", 1)) / 2.0 if c != null else (float(q.fw) / 2.0 if q.has("fw") else 14.0)
	for o in ops:
		match str(o.get("t")):
			"add":
				var c = cat.get(o.get("prop", "")) if o.get("prop") else null
				if o.get("prop") and c == null:
					continue
				var w := clampf(float(c.width) * float(c.get("scale", 1)) * 0.7, 12, 96) if c != null else 20.0
				var solido: bool = c == null or c.get("collide", false)
				if L == "sprites":
					r.sprites.append({"prop": o.prop, "x": o.x, "y": o.y, "ref": o.oid} if o.get("prop") else {"cid": o.cid, "x": o.x, "y": o.y, "row": 0, "talk": o.cid, "ref": o.oid})
					if solido:
						r.blocks.append(pe.call(float(o.x), float(o.y), w) + [o.oid])
				elif o.get("prop"):
					r.items.append({"id": o.prop, "x": o.x, "y": o.y, "ref": o.oid, "coll": pe.call(float(o.x), float(o.y), w) if solido else null})
				elif o.get("cid"):
					if not r.has("extraNpcs"):
						r.extraNpcs = []
					r.extraNpcs.append({"cid": o.cid, "x": o.x, "y": o.y, "ref": o.oid})
			"prof":
				var q = achar.call(o.get("ref"))
				if q == null:
					continue
				q.erase("dz")
				q.erase("dabs")
				if o.get("dz"):
					q.dz = o.dz
				if o.get("dabs") != null:
					q.dabs = o.dabs
			"del":
				if o.get("ref") == "npc":
					r.npcSpot = null
					if r.get("npc"):
						r.npc = null
					r.npcTalk = null
					r.noNpc = true
					continue
				var xn := -1
				for i in r.get("extraNpcs", []).size():
					if r.extraNpcs[i].get("ref") == o.get("ref"):
						xn = i
				if xn >= 0:
					r.extraNpcs.remove_at(xn)
					continue
				var k := -1
				for i in r[L].size():
					if r[L][i].get("ref") == o.get("ref"):
						k = i
				if k < 0:
					continue
				var q: Dictionary = r[L][k]
				r[L].remove_at(k)
				var w: float = largura.call(q)
				r.blocks = r.blocks.filter(func(b):
					if b.size() > 4 and b[4] == q.ref:
						return false
					if b.size() > 4 and b[4]:
						return true
					var cx := (float(b[0]) + float(b[2])) / 2
					var cy := (float(b[1]) + float(b[3])) / 2
					return not (absf(cx - float(q.x)) <= w and cy >= float(q.y) - 34 and cy <= float(q.y) + 4))
			"mov":
				if o.get("ref") == "npc":
					var kk := "npcSpot" if r.get("npcSpot") else ("npc" if r.get("npc") else "")
					if kk != "":
						r[kk] = r[kk].duplicate()
						r[kk].x = o.x
						r[kk].y = o.y
					continue
				var q = achar.call(o.get("ref"))
				if q == null:
					continue
				var dx := float(o.x) - float(q.x)
				var dy := float(o.y) - float(q.y)
				var w: float = largura.call(q)
				if L == "sprites" and q in r.sprites:
					r.blocks = r.blocks.map(func(b):
						var cx := (float(b[0]) + float(b[2])) / 2
						var cy := (float(b[1]) + float(b[3])) / 2
						var dele: bool = (b[4] == q.ref) if (b.size() > 4 and b[4]) else (absf(cx - float(q.x)) <= w and cy >= float(q.y) - 34 and cy <= float(q.y) + 4)
						return [float(b[0]) + dx, float(b[1]) + dy, float(b[2]) + dx, float(b[3]) + dy, q.ref] if dele else b)
				if q.get("coll") != null:
					q.coll = [float(q.coll[0]) + dx, float(q.coll[1]) + dy, float(q.coll[2]) + dx, float(q.coll[3]) + dy]
				q.x = o.x
				q.y = o.y
			"piso":
				if not r.has("pisos"):
					r.pisos = {}
				var cam := str(o.get("cam", "chao"))
				r.pisos["%s,%s,%s" % [o.i, o.j, cam]] = {"i": o.i, "j": o.j, "pack": o.pack, "n": o.n, "cam": cam} if o.get("n") else null
			"coll":
				if not r.get("solid"):
					if not r.has("collExtra"):
						r.collExtra = []
					r.collExtra.append(o)
				else:
					var j := int(o.j)
					var i := int(o.i)
					if j >= 0 and j < r.solid.size() and i >= 0 and i < str(r.solid[j]).length():
						var row := str(r.solid[j])
						r.solid[j] = row.substr(0, i) + ("#" if o.get("v") else ".") + row.substr(i + 1)
					if not o.get("v"):
						var x0 := i * T
						var y0 := j * T
						r.blocks = r.blocks.filter(func(b): return float(b[2]) < x0 or float(b[0]) > x0 + T or float(b[3]) < y0 or float(b[1]) > y0 + T)
	return r

# ---------------------------------------------------------------- peças
func _parede(x: float, y: float, w: float, h: float) -> void:
	paredes.append([x, y, x + w, y + h])

func _por(no: Node2D, x: float, y: float) -> void:   # um personagem da sala no lugar dele
	var base := Node2D.new()
	base.position = Vector2(x, y)
	base.add_child(no)
	pecas.add_child(base)

func _tem_pe(x: float, y: float, hw: float) -> bool:
	for b in sala.get("blocks", []):
		if float(b[2]) >= x - hw and float(b[0]) <= x + hw and float(b[3]) >= y - 10 and float(b[1]) <= y + 4:
			return true
	return false

func _rotulo(texto: String, x: float, y: float, cor := Nome.COR) -> void:
	var l := Nome.criar(texto, 11, cor)
	l.position = Vector2(x, y)
	l.z_index = 100
	l.set_meta("alto3d", 0.0)
	pecas.add_child(l)

# marcas desenhadas (sem depender de fonte com emoji): casinha da saída, porta e setas da escada
func _marca(tipo: String, x: float, y: float) -> void:
	var p := Polygon2D.new()
	var pts := {
		"saida": [Vector2(-7, 0), Vector2(-7, -8), Vector2(0, -14), Vector2(7, -8), Vector2(7, 0)],
		"subir": [Vector2(-7, 0), Vector2(0, -12), Vector2(7, 0)],
		"descer": [Vector2(-7, -12), Vector2(7, -12), Vector2(0, 0)],
		"porta": [Vector2(-6, 0), Vector2(-6, -14), Vector2(6, -14), Vector2(6, 0)],
	}
	p.polygon = PackedVector2Array(pts.get(tipo, pts.subir))
	p.color = Color8(0xff, 0xe9, 0xa8)
	p.position = Vector2(x, y - 4)
	p.z_index = 100
	p.set_meta("alto3d", 1.9 if tipo != "saida" else 0.5)
	var borda := Line2D.new()
	borda.points = p.polygon
	borda.closed = true
	borda.width = 2
	borda.default_color = Color8(0x2a, 0x16, 0x0b)
	p.add_child(borda)
	pecas.add_child(p)

# móvel barra pela forma do modelo 3D (Mundo.forma_peca), menos o que fica na parede e o que taparia escada, balcão, porta ou chegada
func _forma_movel(r: Dictionary, id: String, p: Vector2) -> void:
	if id in Dados.obter("salas3d").get("parede", []):
		return
	var corpo := Mundo.forma_peca(id)
	if corpo == null:
		return
	var livres := []
	for n in ["spawn", "exit", "npcSpot"]:
		if r.get(n) is Dictionary and r[n].has("x"):
			livres.append(Vector2(float(r[n].x), float(r[n].y)))
	for l in r.get("links", []) + r.get("uses", []):
		livres.append(Vector2(float(l.get("x", l.get("x0", 0))), float(l.get("y", l.get("y0", 0)))))
	for k in corpo.get_shape_owners():
		var t := corpo.shape_owner_get_transform(k).origin + p
		var f := corpo.shape_owner_get_shape(k, 0)
		var m: Vector2 = Vector2.ONE * f.radius if f is CircleShape2D else (f as RectangleShape2D).size / 2
		for q in livres:
			if Rect2(t - m, m * 2).grow(24).has_point(q):
				corpo.free()
				return
	corpo.position = p
	corpo.name = "Forma_" + id
	add_child(corpo)

# ---------------------------------------------------------------- sala "mapa"
func _montar_mapa() -> void:
	var r := sala
	fundo = Color.html(str(Dados.obter("game").get("interiorFundo", "#000000")))
	var linhas: Array = r.get("solid", [])
	for j in linhas.size():
		var row := str(linhas[j])
		var i := 0
		while i < row.length():
			if row[i] != "#":
				i += 1
				continue
			var k := i
			while k < row.length() and row[k] == "#":
				k += 1
			_parede(i * T, j * T, (k - i) * T, T)
			i = k
	var bn = predio.get("npc")
	var bn_posto := false
	for sp in r.get("sprites", []):
		if sp.get("prop"):   # móvel do catálogo (velas, relógio, lareira… animados)
			Sala3D.movel(cena3d, str(sp.prop), float(sp.x), float(sp.y))
			_forma_movel(r, str(sp.prop), Vector2(float(sp.x), float(sp.y)))
			continue
		if sp.get("cid"):   # personagem do pacote (NPC, morador, bicho): desenhado na Etapa 4
			var e := {"cid": sp.cid, "x": sp.x, "y": sp.y, "row": sp.get("row", 0), "talk": sp.get("talk"), "loja": sp.get("loja"), "bicho": sp.get("bicho"), "escala": sp.get("escala", 1), "ref": sp.get("ref")}
			if bn is Dictionary and bn.get("cid") and not bn_posto and sp.get("talk") == bn.cid:
				e.fala = bn.cid   # o desenho é o do pacote (sp.cid); quem atende é o NPC do prédio
			npcs.append(e)
			if sp.get("bicho"):
				continue
			_parede(float(sp.x) - 11, float(sp.y) - 12, 22, 12)   # NPC: ninguém atravessa
			var loja: bool = bn is Dictionary and (bn.get("cid") == sp.cid or sp.get("loja"))
			if loja:
				bn_posto = true
				if sp.get("loja") and bn.get("label"):
					_rotulo(str(bn.label), float(sp.x), float(sp.y) - 70)
			interativos.append({"role": "npc", "x": sp.x, "y": sp.y, "npc": bn if loja else {"cid": sp.cid, "shop": null}})
			continue
		var img := str(sp.get("image", ""))   # peça do próprio pacote (forja, bigorna, guarda…)
		if img == "":
			continue
		var fh := float(sp.get("fh", 32))
		Sala3D.movel(cena3d, "S:" + img, float(sp.x), float(sp.y))
		for g in Dados.obter("salas3d").get("gente", {}).get(img, []):   # quem estava pintado no desenho (guarda, juiz, freguês…): personagem de verdade
			if Boneco.existe(str(g[0])):
				npcs.append({"cid": g[0], "x": float(sp.x) - float(sp.get("fw", 32)) / 2 + (float(g[1]) if g[1] != null else float(sp.get("fw", 32)) / 2), "y": float(sp.y) - fh + (float(g[2]) if g[2] != null else fh), "row": g[3], "pose": g[4]})
		if sp.get("talk"):   # guardas, carcereiro, morador com loja: F conversa
			if not _tem_pe(float(sp.x), float(sp.y), 11):
				_parede(float(sp.x) - 11, float(sp.y) - 12, 22, 12)
			if sp.get("label"):
				_rotulo(str(sp.label), float(sp.x), float(sp.y) - fh - 2)
			var npc = {"cid": sp.talk, "shop": sp.shop, "label": sp.get("label")} if sp.get("shop") else (bn if bn is Dictionary and bn.get("cid") == sp.talk else {"cid": sp.talk, "shop": null})
			interativos.append({"role": "npc", "x": sp.x, "y": sp.y, "npc": npc})
	# o NPC (com a loja) do prédio, no lugar dele
	if bn is Dictionary and bn.get("cid") and not bn_posto and not r.get("npcTalk") and not r.get("noNpc") and r.get("npcSpot") and not r.get("sprites", []).any(func(s): return s.get("talk") == bn.cid):
		npcs.append({"cid": bn.cid, "x": r.npcSpot.x, "y": r.npcSpot.y, "row": 0, "label": bn.get("label"), "npc": bn, "ref": "npc"})
		_parede(float(r.npcSpot.x) - 11, float(r.npcSpot.y) - 12, 22, 12)
		interativos.append({"role": "npc", "x": r.npcSpot.x, "y": r.npcSpot.y, "npc": bn})
	if r.get("morador"):
		npcs.append({"morador": r.morador})
	for u in r.get("uses", []):   # casa: cama, baú, oficina; sede da Guilda: baú da guilda
		interativos.append({"role": u.role, "x": u.x, "y": u.y, "bau": u.get("bau"), "label": u.get("label")})
	for b in r.get("blocks", []):
		_parede(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
	if r.get("npcTalk") and bn is Dictionary and bn.get("cid") and not r.get("noNpc"):
		var bn2: Dictionary = bn.duplicate()   # HTML 8.443: quem está pintado na sala pode ter nome e desenho próprios (npcTalk.label/cid)
		if r.npcTalk.get("label"):
			bn2.label = r.npcTalk.label
			_rotulo(str(r.npcTalk.label), float(r.npcTalk.x), float(r.npcTalk.y) - 62)
		if r.npcTalk.get("cid"):
			bn2.cid = r.npcTalk.cid
		interativos.append({"role": "npc", "x": r.npcTalk.x, "y": r.npcTalk.y, "npc": bn2})
	for l in r.get("links", []):   # escadas: F troca de andar
		_marca("porta" if l.get("at") else ("subir" if "subir" in str(l.get("label", "")).to_lower() else "descer"), float(l.x), float(l.y))
		interativos.append({"role": "escada", "x": l.x, "y": l.y, "link": l})
	spawn = Vector2(float(r.spawn.x), float(r.spawn.y)) if r.get("spawn") else Vector2(W / 2.0, H - T)
	if predio.get("via"):
		for l in r.get("links", []):
			if l.get("to") == predio.via:
				spawn = Vector2(float(l.x), float(l.y))
	saida = r.get("exit")
	if saida:
		var sx := (float(saida.x0) + float(saida.x1)) / 2
		var sy := float(saida.y) + 4
		_marca("saida", sx, sy)
		_rotulo("Saída", sx, sy - 16)
		interativos.append({"role": "saida", "x": sx, "y": sy})

# ---------------------------------------------------------------- sala antiga (ladrilhos)
func _montar_antiga() -> void:
	var r := sala
	fundo = Color.html(str(Dados.obter("game").get("interiorFundo", "#000000")))
	var linhas := int(r.get("wallRows", 0))
	var porta0 := W / 2 - T
	var porta1 := W / 2 + T
	_rotulo("Saída", W / 2.0, H - 4)
	_parede(0, 0, W, maxi(T, linhas * T))
	_parede(0, 0, T, H)
	_parede(W - T, 0, T, H)
	_parede(0, H - T, porta0, T)
	_parede(porta1, H - T, W - porta1, T)
	for it in r.get("items", []):
		Sala3D.movel(cena3d, str(it.get("id", "")), float(it.x), float(it.y), float(it.get("scale", 1)))
		if it.get("coll") and not it.get("flat"):
			_parede(float(it.coll[0]), float(it.coll[1]), float(it.coll[2]) - float(it.coll[0]), float(it.coll[3]) - float(it.coll[1]))
		if it.get("role"):
			interativos.append({"role": it.role, "x": it.x, "y": it.y})
	for e in r.get("extraNpcs", []):
		npcs.append({"cid": e.cid, "x": e.x, "y": e.y, "row": 0, "ref": e.get("ref")})
		_parede(float(e.x) - 11, float(e.y) - 12, 22, 12)
	for o in r.get("collExtra", []):
		if o.get("v"):
			_parede(int(o.i) * T, int(o.j) * T, T, T)
	var n = predio.get("npc")
	if n is Dictionary and n.get("cid") and r.get("npc"):
		npcs.append({"cid": n.cid, "x": r.npc.x, "y": r.npc.y, "row": 0, "label": n.get("label"), "npc": n, "ref": "npc"})
		_parede(float(r.npc.x) - 11, float(r.npc.y) - 12, 22, 12)
		interativos.append({"role": "npc", "x": r.npc.x, "y": r.npc.y, "npc": n})
	spawn = Vector2(W / 2.0, H - T - 14)

# ---------------------------------------------------------------- câmera: a sala inteira na tela, centralizada (Vista.travar)
func enquadrar(_cam = null) -> void:
	if not Vista.pronto():
		return
	var C := Terreno3D.cfg("salas")
	var tela := get_viewport().get_visible_rect().size
	var fov := deg_to_rad(Vista.cam.fov)
	var inc := float(C.get("inclina", 52))
	var larg := float(W) / T
	var alt := float(H) / T * sin(deg_to_rad(inc)) + 1.6
	var dist := maxf(alt, larg * tela.y / tela.x) * float(C.get("margem", 1.1)) / (2.0 * tan(fov / 2.0)) + float(H) / T * 0.25
	Vista.travar = [Vector3((global_position.x + W / 2.0) / T, 0.4, (global_position.y + H / 2.0) / T), dist, inc]

# ---------------------------------------------------------------- personagens da sala (Etapa 4)
# como InteriorScene.js: Boneco parado na linha `row` (0 baixo, 1 esquerda, 2 direita, 3 cima), na altura do pé; o NPC do prédio tem nome
# (nome do personagem + nome do prédio, 62 px acima). Bichos (gato, galinhas) e a moradora passeiam — isso entra com o movimento (Etapa 4 parte 2).
func _personagens() -> void:
	for e in npcs:
		if not e.get("cid") or not Boneco.existe(str(e.cid)):
			continue
		var b := Boneco.new()
		b.dir = Boneco.DIRS[clampi(int(e.get("row", 0)), 0, 3)]
		b.montar(str(e.cid), float(e.get("escala", 1)))
		_por(b, float(e.x), float(e.y))
		b.pose = str(e.get("pose", "")) if e.get("pose") else ""
		b.posar(b.pose)
		e.no = b
		if e.get("ref") == "npc":
			var c := Boneco.dados(str(e.cid))
			_rotulo("%s\n%s" % [c.get("name", ""), e.label] if e.get("label") else str(c.get("name", "")), float(e.x), float(e.y) - 62)
