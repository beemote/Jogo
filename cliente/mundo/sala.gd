extends Node2D
class_name Sala
# INTERIOR DE UM PRÉDIO (como src/scenes/InteriorScene.js do HTML): cada prédio tem a SUA sala (dados/interiors.json → rooms) mais as edições
# publicadas no editor de mapa (dados/map_edits.json → interiors.<sala>, aplicadas por cima — applyInteriorEdits do HTML, portado inteiro).
# Dois tipos de sala:
#   • "mapa": imagem do chão (base) + imagem do topo das paredes (top, por cima de TODOS) + peças (móveis do catálogo, peças animadas do pacote)
#     + grade de colisão (solid: '#' = parede) + colisão no pé dos móveis (blocks) + escadas (links), saída (exit), usos (cama, baú…)
#   • antiga ("sala"): chão e parede de ladrilho (floor/wall), porta de 2 ladrilhos no meio de baixo, itens com colisão própria (coll)
# Com o que o Godot tem pronto: peças com Y-SORT (quem está mais embaixo na frente), animação com AnimatedSprite2D, paredes e pés dos
# móveis como StaticBody2D com retângulos (o personagem da Etapa 4 bate sozinho). Camadas como no HTML: chão/tapete < móveis e NPCs (pela
# altura) < topo da parede. Os PERSONAGENS da sala (NPC do prédio, personagens do pacote, NPCs do editor) são desenhados com Boneco (Etapa 4).

const T := 32
const PAREDE := 9000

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
var _tex := {}

func textura(caminho: String) -> Texture2D:
	if not _tex.has(caminho):
		_tex[caminho] = load("res://" + caminho) if caminho != "" and ResourceLoader.exists("res://" + caminho) else null
	return _tex[caminho]

func montar(qual: String, de_onde := {}) -> bool:
	var rooms: Dictionary = Dados.obter("interiors").get("rooms", {})
	chave = qual if rooms.has(qual) else "pescador"   # como o HTML: sala que não existe vira a do pescador
	predio = de_onde
	_cat = Dados.obter("assets_catalog")
	sala = Sala.aplicar_edicoes(rooms[chave], Dados.obter("map_edits").get("interiors", {}).get(chave, []))
	W = int(sala.get("w", 10)) * T
	H = int(sala.get("h", 10)) * T
	pecas = Node2D.new()
	pecas.name = "Pecas"
	pecas.y_sort_enabled = true
	add_child(pecas)
	_corpo = StaticBody2D.new()
	_corpo.name = "Paredes"
	add_child(_corpo)
	if sala.get("type") == "mapa":
		_montar_mapa()
	else:
		_montar_antiga()
	_pisos()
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

# um nó na "altura" da profundidade (o Y-sort usa ela) com o desenho no lugar certo; profundidades especiais: chão (-500) e parede (9000)
func _por(no: Node2D, x: float, y: float, prof: float, ref = null) -> void:
	var q = _achar_ref(ref)
	if q != null and q.get("dabs") != null:
		prof = float(q.dabs)
	elif q != null and q.get("dz"):
		prof += float(q.dz)
	var base := Node2D.new()
	if prof >= PAREDE:
		base.z_index = 99
		base.position = Vector2(x, y)
		no.position = Vector2.ZERO
	elif prof <= -500:
		base.z_index = -50
		base.position = Vector2(x, y)
		no.position = Vector2.ZERO
	else:
		base.position = Vector2(x, prof)
		no.position = Vector2(0, y - prof)
	base.add_child(no)
	pecas.add_child(base)

func _achar_ref(ref) -> Variant:
	if ref == null:
		return null
	for q in sala.get("sprites", sala.get("items", [])):
		if q.get("ref") == ref:
			return q
	return null

# desenho com a âncora em (ax, ay) da imagem (0,5 / 1 = pé no meio), animado se tiver quadros
func _desenho(tex: Texture2D, quadros: SpriteFrames, ax: float, ay: float, esc: float, w: float, h: float, inicio := 0) -> Node2D:
	var s: Node2D
	if quadros:
		var a := AnimatedSprite2D.new()
		a.sprite_frames = quadros
		a.centered = false
		a.play("anda")
		a.frame = inicio
		s = a
	else:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		s = sp
	s.scale = Vector2(esc, esc)
	s.position = Vector2(-ax * w * esc, -ay * h * esc)
	var no := Node2D.new()
	no.add_child(s)
	return no

var _anims := {}
func _quadros_prop(c: Dictionary) -> SpriteFrames:
	var a = c.get("anim")
	if not a is Dictionary or a.get("frames", []).size() < 2:
		return null
	var k := "prop:" + str(a.frames[0])
	if not _anims.has(k):
		var sf := SpriteFrames.new()
		sf.add_animation("anda")
		sf.set_animation_speed("anda", float(a.get("fps", 7)))
		for f in a.frames:
			var t := textura(str(_cat.props.get(f, {}).get("image", "")))
			if t:
				sf.add_frame("anda", t)
		_anims[k] = sf if sf.get_frame_count("anda") >= 2 else null
	return _anims[k]

func _quadros_folha(sp: Dictionary, tex: Texture2D) -> SpriteFrames:   # folha de quadros do pacote (fw×fh, da esquerda para a direita)
	var k := "folha:%s:%s:%s" % [sp.image, sp.get("quadros"), sp.get("pausaMs")]
	if not _anims.has(k):
		var sf := SpriteFrames.new()
		sf.add_animation("anda")
		var fps := float(sp.get("fps", 7))
		sf.set_animation_speed("anda", fps)
		var fw := int(sp.fw)
		var fh := int(sp.fh)
		var cols := maxi(1, tex.get_width() / fw)
		var ini := int(sp.quadros[0]) if sp.get("quadros") is Array else 0   # HTML 8.443: quadros [ini, fim] e a pausa entre as voltas (pausaMs)
		var fim := int(sp.quadros[1]) if sp.get("quadros") is Array else int(sp.frames) - 1
		for f in range(ini, fim + 1):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((f % cols) * fw, (f / cols) * fh, fw, fh)
			sf.add_frame("anda", at, 1.0 + (float(sp.get("pausaMs", 0)) / 1000.0 * fps if f == fim else 0.0))
		_anims[k] = sf
	return _anims[k]

func _tem_pe(x: float, y: float, hw: float) -> bool:
	for b in sala.get("blocks", []):
		if float(b[2]) >= x - hw and float(b[0]) <= x + hw and float(b[3]) >= y - 10 and float(b[1]) <= y + 4:
			return true
	return false

func _rotulo(texto: String, x: float, y: float, cor := Nome.COR) -> void:
	var l := Nome.criar(texto, 11, cor)
	l.position = Vector2(x, y)
	l.z_index = 100
	add_child(l)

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
	var borda := Line2D.new()
	borda.points = p.polygon
	borda.closed = true
	borda.width = 2
	borda.default_color = Color8(0x2a, 0x16, 0x0b)
	p.add_child(borda)
	add_child(p)

# ---------------------------------------------------------------- sala "mapa"
func _montar_mapa() -> void:
	var r := sala
	fundo = Color.html(str(Dados.obter("game").get("interiorFundo", "#000000")))
	var base := Sprite2D.new()
	base.texture = textura(str(r.get("base", "")))
	base.centered = false
	base.scale = Vector2.ONE * float(r.get("baseScale", 1))
	base.z_index = -100
	add_child(base)
	if r.get("top"):
		var top := Sprite2D.new()
		top.texture = textura(str(r.top))
		top.centered = false
		top.z_index = 100   # topo das paredes: por cima de todo mundo
		add_child(top)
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
			var c = _cat.props.get(sp.prop)
			var tex := textura(str(c.image)) if c != null else null
			if tex == null:
				continue
			var esc := float(c.get("scale", 1))
			var quadros := _quadros_prop(c)
			var ini := maxi(0, c.anim.frames.find(sp.prop)) if quadros else 0
			_por(_desenho(tex, quadros, 0.5, 1.0, esc, tex.get_width(), tex.get_height(), ini), float(sp.x), float(sp.y), _prof_plana(sp, float(c.width) * esc, float(c.height) * esc), sp.get("ref"))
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
		var tex := textura(str(sp.get("image", "")))   # peça do próprio pacote (forja, bigorna, guarda…), animada pela folha
		if tex == null:
			continue
		var fw := float(sp.get("fw", tex.get_width()))
		var fh := float(sp.get("fh", tex.get_height()))
		var q := _quadros_folha(sp, tex) if int(sp.get("frames", 1)) > 1 else null
		var no: Node2D
		if q:
			no = _desenho(null, q, 0.5, 1.0, 1.0, fw, fh)
		else:
			no = _desenho(tex, null, 0.5, 1.0, 1.0, fw, fh)
		_por(no, float(sp.x), float(sp.y), _prof_plana(sp, fw, fh), sp.get("ref"))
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

# profundidade do HTML (flatDepth): depth fixa do pacote, ou "no chão" (tapete, coisa baixa sem pé), ou pela altura do pé
func _prof_plana(sp: Dictionary, fw: float, fh: float) -> float:
	if sp.get("depth") != null:
		return float(PAREDE) if float(sp.depth) >= 900 else float(sp.depth)
	if sp.get("flat") or (not sp.get("talk") and not _tem_pe(float(sp.x), float(sp.y), maxf(10, fw / 2)) and fh <= 56):
		return -500.0
	return float(sp.y)

# ---------------------------------------------------------------- sala antiga (ladrilhos)
func _montar_antiga() -> void:
	var r := sala
	fundo = Color.html(str(Dados.obter("game").get("interiorFundo", "#000000")))
	var linhas := int(r.get("wallRows", 0))
	var porta0 := W / 2 - T
	var porta1 := W / 2 + T
	var piso = _cat.props.get(str(r.get("floor", "")))
	var muro = _cat.props.get(str(r.get("wall", "")))
	var tp := textura(str(piso.image)) if piso != null else null
	var tm := textura(str(muro.image)) if muro != null else null
	for y in range(0, H, T):
		for x in range(0, W, T):
			var borda: bool = x == 0 or x >= W - T or y >= H - T or ((y == 0) if r.get("outdoor") else (y < linhas * T))
			var porta: bool = y >= H - T and x >= porta0 and x < porta1
			var t := tm if borda and not porta else tp
			if t:
				var s := Sprite2D.new()
				s.texture = t
				s.centered = false
				s.position = Vector2(x, y)
				s.z_index = -100
				add_child(s)
	if not r.get("outdoor"):
		var so := ColorRect.new()   # soleira da porta
		so.color = Color8(0x2a, 0x1c, 0x12)
		so.position = Vector2(W / 2.0 - T, H - T)
		so.size = Vector2(2 * T, T)
		so.z_index = -99
		add_child(so)
	_rotulo("Saída", W / 2.0, H - 4)
	_parede(0, 0, W, maxi(T, linhas * T))
	_parede(0, 0, T, H)
	_parede(W - T, 0, T, H)
	_parede(0, H - T, porta0, T)
	_parede(porta1, H - T, W - porta1, T)
	for it in r.get("items", []):
		var c = _cat.props.get(it.get("id", ""))
		var tex := textura(str(c.image)) if c != null else null
		if tex == null:
			continue
		var esc := float(it.get("scale", 1)) * float(c.get("scale", 1))
		_por(_desenho(tex, _quadros_prop(c), 0.5, 1.0, esc, tex.get_width(), tex.get_height()), float(it.x), float(it.y), -500.0 if it.get("flat") else float(it.y), it.get("ref"))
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

# tiles pintados no editor (chão novo, parede, tapete de tile…): camada 'chao' embaixo de tudo, 'cima' por cima de tudo
func _pisos() -> void:
	for p in sala.get("pisos", {}).values():
		if p == null:
			continue
		var ts = _cat.tilesets.get(str(p.pack))
		var tex := textura(str(ts.image)) if ts != null else null
		if tex == null:
			continue
		var cols := int(ts.get("columns", tex.get_width() / T))
		var i := int(p.n) - 1
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2((i % cols) * T, (i / cols) * T, T, T)
		s.position = Vector2(int(p.i) * T, int(p.j) * T)
		s.z_index = 101 if p.get("cam") == "cima" else -90
		add_child(s)

# ---------------------------------------------------------------- câmera: a sala inteira ocupando a tela toda, SEMPRE centralizada, preto em volta (dono 29/10 e 30/10)
# zoom arredondado para cada ladrilho de 32 px ocupar um número inteiro de pontos (como o HTML: sem fresta entre ladrilhos)
# (a tela do jogo pode estar esticada pelo stretch "canvas_items": a conta é feita nos pontos de verdade e desfeita no fim)
func enquadrar(cam: Camera2D) -> void:
	var vp := get_viewport()
	var estica: float = vp.get_final_transform().get_scale().x
	var tela: Vector2 = vp.get_visible_rect().size * estica
	var z := minf(tela.x / W, tela.y / H)
	z = maxf(1.0 / 16.0, roundf(z * 16.0) / 16.0) / estica
	cam.zoom = Vector2(z, z)
	cam.position = global_position + Vector2(W / 2.0, H / 2.0)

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
		_por(b, float(e.x), float(e.y), float(e.y), e.get("ref") if e.get("ref") != "npc" else null)
		e.no = b
		if e.get("ref") == "npc":
			var c := Boneco.dados(str(e.cid))
			_rotulo("%s\n%s" % [c.get("name", ""), e.label] if e.get("label") else str(c.get("name", "")), float(e.x), float(e.y) - 62)
