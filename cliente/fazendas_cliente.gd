extends Node2D
class_name FazendasCliente
# FAZENDAS NO JOGO (drawAreas / fenceRing / canteiros do OpenWorldScene do HTML): as fazendas do registro do servidor ("fazenda:lista" /
# "fazenda:mudou") com o chão arado, a cerca branca com a porteira embaixo no meio, o espantalho e o nome; as plantas (ch.fazendaSrv, que o
# servidor manda junto com os itens) com o desenho da etapa e a terra molhada; as OBRAS (pergaminho usado → construção com 3 fases).
# Dentro da fazenda (sua ou com autorização) a dica é Plantar / Regar / Colher (F) no canteiro onde você está; perto da obra, Entregar
# materiais (F). Tudo é pedido ao servidor (fazenda:* em servidor/coleta_servidor.gd, obra:* em servidor/fazendas_servidor.gd).

signal mensagem(t: String)

const T := 32.0
var jogo: Jogo
var fazendas := {}   # id → fazenda (como o servidor manda)
var obras: Array = []
var lotes: Array = []
var _vis := {}       # id → { no, sig }
var _t := 0.0

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"fazenda:lista":
			fazendas = {}
			for f in d.get("l", []):
				fazendas[f.id] = f
			lotes = d.get("lotes", lotes)
			desenhar(true)
		"fazenda:mudou":
			if d.get("f") is Dictionary:
				fazendas[d.id] = d.f
			else:
				fazendas.erase(d.id)
			_apagar(str(d.id))
			desenhar()
			if is_instance_valid(jogo.janela) and jogo.janela is Espantalho:
				jogo.janela.atualizar()
		"fazenda:lotes":
			lotes = d.get("l", [])
			if is_instance_valid(jogo.janela) and jogo.janela is Espantalho:
				jogo.janela.atualizar()
		"pers:itens":
			desenhar(true)   # plantas mudaram

static func FA() -> Dictionary:
	return Dados.tabelas.get("farm", {})

func minha(f: Dictionary) -> bool:
	return str(f.get("ownerNick", "")).to_lower() == str(jogo.hud.nome).to_lower()

func pode(f: Dictionary) -> bool:
	var n := str(jogo.hud.nome).to_lower()
	return minha(f) or f.get("auth", []).any(func(a): return str(a).to_lower() == n)

func plantas() -> Dictionary:
	var fz = jogo.itens.get("fazenda")
	return fz.get("plantas", {}) if fz is Dictionary and fz.get("plantas") is Dictionary else {}

static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

# a mesma conta do servidor (ColetaServidor.pronta), sem mudar nada
static func pronta(rec: Dictionary, cr: Dictionary) -> bool:
	if rec.get("readyAt"):
		return true
	var need := 1 if rec.get("colhida") else int(cr.get("water", 1))
	var v := maxf(1.0, float(rec.get("vel", 1)) if rec.get("vel") != null else 1.0)
	var folga := float(Dados.obter("servidor").get("coleta", {}).get("fazenda", {}).get("folgaMs", 3000))
	return int(rec.get("regas", 0)) >= need and rec.get("ultRega") and agora() - int(rec.ultRega) >= Coleta.etapa_ms(cr, Combate._b(rec.get("colhida"))) / v - folga

static func molhada(rec: Dictionary, cr: Dictionary) -> bool:
	return rec.get("ultRega") and agora() - int(rec.ultRega) < Coleta.etapa_ms(cr, Combate._b(rec.get("colhida")))

static func etapa(rec: Dictionary, cr: Dictionary) -> int:   # o desenho: 0 broto, 1 crescendo, último = pronta
	var n: int = cr.get("stages", [""]).size()
	if pronta(rec, cr):
		return n - 1
	var need := maxi(1, int(cr.get("water", 1)))
	return clampi(floori(float(rec.get("regas", 0)) / need * (n - 1)), 0, n - 2)

# ---------------------------------------------------------------- desenho
func _process(d: float) -> void:
	_t += d
	if _t > 2.0:
		_t = 0.0
		desenhar()

func _apagar(id: String) -> void:
	if _vis.has(id):
		_vis[id].no.queue_free()
		_vis.erase(id)

func desenhar(forcar := false) -> void:
	if jogo.mundo == null:
		return
	var p := jogo.heroi.pos()
	var perto := {}
	for f in fazendas.values():
		var c := Vector2((float(f.x) + float(f.size) / 2) * T, (float(f.y) + float(f.size) / 2) * T)
		if c.distance_to(p) > (60 + float(f.size)) * T:
			continue
		perto[f.id] = true
		var sig := JSON.stringify([f, plantas().keys().filter(func(k): return str(k).begins_with(str(f.id) + "|")).map(func(k): return [k, etapa(plantas()[k], FA().crops.get(plantas()[k].crop, {})), molhada(plantas()[k], FA().crops.get(plantas()[k].crop, {}))])])
		if _vis.has(f.id) and (_vis[f.id].sig != sig or forcar):
			_apagar(f.id)
		if not _vis.has(f.id):
			_vis[f.id] = {"no": _montar(f), "sig": sig}
	for o in obras:
		var k := "obra:" + str(o.id)
		perto[k] = true
		if not _vis.has(k):
			_vis[k] = {"no": _montar_obra(o), "sig": ""}
	for id in _vis.keys():
		if not perto.has(id):
			_apagar(id)

func _sprite(img: String, pos: Vector2, quadro := -1, fw := 32, fh := 32, centro := false) -> Sprite2D:
	var s := Sprite2D.new()
	if ResourceLoader.exists("res://" + img):
		s.texture = load("res://" + img)
	s.centered = centro
	s.position = pos
	if quadro >= 0:
		s.region_enabled = true
		s.region_rect = Rect2(quadro * fw, 0, fw, fh)
	return s

func _montar(f: Dictionary) -> Node2D:
	var raiz := Node2D.new()   # o chão (embaixo de tudo)
	var X := float(f.x) * T
	var Y := float(f.y) * T
	var n := int(f.size)
	var chao := _sprite(str(FA().get("soil", {}).get("arado", "")), Vector2(X, Y))
	chao.region_enabled = true
	chao.region_rect = Rect2(0, 0, n * T, n * T)
	chao.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	chao.z_index = -95
	raiz.add_child(chao)
	var objs := Node2D.new()   # cerca, espantalho, plantas: no Y-sort dos objetos do mapa
	jogo.mundo.objetos.add_child(objs)
	raiz.set_meta("objs", objs)
	raiz.tree_exiting.connect(func(): if is_instance_valid(objs): objs.queue_free())
	var cerca := str(FA().get("pecas", {}).get("cerca", {}).get("image", ""))
	if FA().get("cercaAuto", {}).get("ligado") != false:   # cerca branca por fora, porteira embaixo no meio (fenceRing)
		var x0 := int(f.x) - 1
		var y0 := int(f.y) - 1
		var x1 := int(f.x) + n
		var y1 := int(f.y) + n
		var gx := int(f.x) + (n >> 1) - 1
		var pecas := []
		for x in range(x0, x1 + 1):
			pecas.append([x, y0, 8 if x == x0 else (9 if x == x1 else 1)])
			if x != gx and x != gx + 1:
				pecas.append([x, y1, 10 if x == x0 else (11 if x == x1 else 0)])
		for y in range(y0 + 1, y1):
			pecas.append([x0, y, 3])
			pecas.append([x1, y, 2])
		for pc in pecas:
			var no := Node2D.new()
			no.position = Vector2(pc[0] * T, pc[1] * T + 24)   # profundidade = y + 24 (como o HTML)
			var s := _sprite(cerca, Vector2(0, -24), int(pc[2]))
			no.add_child(s)
			objs.add_child(no)
		var pt: Dictionary = FA().get("pecas", {}).get("portaoCima", {})
		var pn := Node2D.new()
		pn.position = Vector2(gx * T, y1 * T + 24)
		pn.add_child(_sprite(str(pt.get("image", "")), Vector2(0, -24), 0, int(pt.get("fw", 64)), int(pt.get("fh", 32))))
		objs.add_child(pn)
	var Ly: Dictionary = FA().get("plots", {}).get(f.kind, {}).get("layout", {})
	var es = Ly.get("espantalho")
	if es is Dictionary:   # espantalho (dono 30/10, 8.434: o de abóbora do pacote, parado, em todas as fazendas — farm.json → espantalhos)
		objs.add_child(_anim(FA().get("espantalhos", {}).get(es.get("tipo", f.kind), {}), Vector2(X + float(es.x) * T, Y + float(es.y) * T)))
	elif Ly.get("placa") is Dictionary:   # 32×32 e guilda: a placa da fazenda no lugar do espantalho
		objs.add_child(_anim(FA().get("pecas", {}).get("placa", {}), Vector2(X + float(Ly.placa.x) * T, Y + float(Ly.placa.y) * T)))
	# prédios (Moinho com as pás girando, Sede da Guilda), enfeites e poço — drawAreas do HTML
	var CAT: Dictionary = Dados.obter("assets_catalog").get("props", {})
	for pr in Ly.get("predios", []):
		var c = CAT.get(pr.get("prop"))
		if not c is Dictionary or not ResourceLoader.exists("res://" + str(c.get("image", ""))):
			continue
		var no := Node2D.new()
		no.position = Vector2(X + float(pr.x) * T, Y + float(pr.y) * T)
		var s := _sprite(str(c.image), Vector2(-float(c.get("anchorX", 0.5)) * float(c.width), -float(c.get("anchorY", 1)) * float(c.height)))
		no.add_child(s)
		if pr.get("pas") is Dictionary:   # presas no eixo da torre (pas.x/pas.y a partir do canto de cima do desenho), por cima do prédio
			var pas := _anim(FA().get("pecas", {}).get("pas", {}), s.position + Vector2(float(pr.pas.x), float(pr.pas.y)), true)
			pas.z_index = 1
			no.add_child(pas)
		objs.add_child(no)
	for d in Ly.get("enfeites", []):
		var c2 = CAT.get(d.get("prop"))
		if c2 is Dictionary and ResourceLoader.exists("res://" + str(c2.get("image", ""))):
			var no3 := Node2D.new()
			no3.position = Vector2(X + float(d.x) * T, Y + float(d.y) * T)
			no3.add_child(_sprite(str(c2.image), Vector2(-float(c2.get("anchorX", 0.5)) * float(c2.width), -float(c2.get("anchorY", 1)) * float(c2.height))))
			objs.add_child(no3)
	for w in Ly.get("agua", []):   # poço (dono 30/10, 8.434: o de pedra do pacote, no dobro do tamanho — farm.json → pecas.poco.escala)
		var pw: Dictionary = FA().get("pecas", {}).get(w.get("tipo", "poco"), {})
		var aw := _anim(pw, Vector2(X + float(w.x) * T, Y + float(w.y) * T))
		aw.scale = Vector2.ONE * float(pw.get("escala", 1))
		objs.add_child(aw)
	# sem passagem: prédios, poço, espantalho, placa e enfeites com colisão (houseColl do HTML; a cerca é só enfeite)
	var corpo := StaticBody2D.new()
	corpo.collision_layer = Mundo.CAMADA_MAPA
	corpo.collision_mask = 0
	for t in bloqueados(f):
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(T, T)
		cs.shape = rs
		cs.position = Vector2((t.x + 0.5) * T, (t.y + 0.5) * T)
		corpo.add_child(cs)
	raiz.add_child(corpo)
	# plantas
	var P := plantas()
	for k in P:
		if not str(k).begins_with(str(f.id) + "|"):
			continue
		var rec: Dictionary = P[k]
		var cr: Dictionary = FA().get("crops", {}).get(rec.get("crop"), {})
		var ij := str(k).split("|")[1].split(",")
		var cx := X + (float(ij[0]) + 0.5) * T
		var cy := Y + (float(ij[1]) + 0.5) * T
		if molhada(rec, cr):
			var m := _sprite(str(FA().get("soil", {}).get("molhado", "")), Vector2(cx, cy), -1, 32, 32, true)
			m.z_index = -94
			raiz.add_child(m)
		var st: Array = cr.get("stages", [])
		if st.size():
			var no2 := Node2D.new()
			no2.position = Vector2(cx, cy + 12)
			var sp := _sprite(str(st[etapa(rec, cr)]), Vector2.ZERO, -1, 32, 32, true)
			if sp.texture:
				sp.offset = Vector2(0, -sp.texture.get_height() / 2.0 - 2)
			no2.add_child(sp)
			no2.set_meta("planta", k)
			objs.add_child(no2)
	# animais soltos nesta fazenda (andam à toa dentro dela; quem decide alimento e produto é o servidor)
	var AN: Dictionary = jogo.itens.get("fazenda", {}).get("animais", {}) if jogo.itens.get("fazenda") is Dictionary else {}
	for aid in AN:
		var an: Dictionary = AN[aid]
		if an.get("home") != f.id or not Boneco.existe(str(an.get("cid", ""))):
			continue
		var bicho := Bicho.new()
		bicho.area = Rect2(X + T, Y + T, (n - 2) * T, (n - 2) * T)
		bicho.position = bicho.area.get_center() + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * T
		bicho.set_meta("animal", aid)
		var b := Boneco.new()
		b.montar(str(an.cid))
		bicho.boneco = b
		bicho.add_child(b)
		objs.add_child(bicho)
	var nome := Nome.criar("%s — %s%s" % [FA().get("plots", {}).get(f.kind, {}).get("name", "Fazenda"), "sua" if minha(f) else "de %s" % f.get("ownerNick", "?"), " · no leilão" if f.get("leilao") else ""], 12,
		Color("#b9f5cf") if minha(f) else (Color("#bfe3ff") if pode(f) else Nome.COR))
	nome.position = Vector2(X + n * T / 2.0, Y - T - 2)
	nome.z_index = 40
	raiz.add_child(nome)
	jogo.mundo.add_child(raiz)
	return raiz

# peça animada da fazenda (espantalho, placa, poço, pás): image com quadros lado a lado de fw×fh; pé no ponto (ou o centro, com centro)
func _anim(E: Dictionary, pos: Vector2, centro := false) -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", float(E.get("fps", 4)))
	if ResourceLoader.exists("res://" + str(E.get("image", ""))):
		var tex: Texture2D = load("res://" + str(E.image))
		for i in maxi(1, int(E.get("quadros", 1))):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * float(E.get("fw", tex.get_width())), 0, float(E.get("fw", tex.get_width())), float(E.get("fh", tex.get_height())))
			sf.add_frame("default", at)
	a.sprite_frames = sf
	a.centered = centro
	if not centro:
		a.offset = Vector2(-float(E.get("fw", 32)) / 2, -float(E.get("fh", 32)))
	a.position = pos
	a.play()
	return a

# ladrilhos (absolutos) sem passagem da fazenda: prédios, poço, espantalho, placa e enfeites com col (farmBlocked do HTML)
static func bloqueados(f: Dictionary) -> Array:
	var L: Dictionary = FA().get("plots", {}).get(f.kind, {}).get("layout", {})
	var out := []
	var add := func(r) -> void:
		if r is Array and r.size() >= 4:
			for j in range(int(r[1]), int(r[1]) + int(r[3])):
				for i in range(int(r[0]), int(r[0]) + int(r[2])):
					out.append(Vector2i(int(f.x) + i, int(f.y) + j))
	for p in L.get("predios", []):
		add.call(p.get("colisao"))
	for w in L.get("agua", []):
		add.call(w.get("colisao"))
	add.call(L.get("espantalho", {}).get("colisao") if L.get("espantalho") is Dictionary else null)
	add.call(L.get("placa", {}).get("colisao") if L.get("placa") is Dictionary else null)
	for d in L.get("enfeites", []):
		if d.get("col"):
			out.append(Vector2i(int(f.x) + floori(float(d.x)), int(f.y) + ceili(float(d.y)) - 1))
	return out

# o que cada ladrilho da fazenda é (farmMask do HTML): 0 = terra arada (planta), 1 = quintal, 2 = cercado, 3 = não passa, 4 = terra sem plantio, 5 = caminho
static func mascara(f: Dictionary) -> PackedByteArray:
	var n := int(f.size)
	var L: Dictionary = FA().get("plots", {}).get(f.kind, {}).get("layout", {})
	var m := PackedByteArray()
	m.resize(n * n)
	var fill := func(r, v: int) -> void:
		if r is Array and r.size() >= 4:
			for j in range(int(r[1]), int(r[1]) + int(r[3])):
				for i in range(int(r[0]), int(r[0]) + int(r[2])):
					if i >= 0 and j >= 0 and i < n and j < n:
						m[j * n + i] = v
	var Q := RegrasCercado.layout(FA(), f.kind, n)
	if not Q.is_empty():
		var s := float(Q.s)
		for qy in int(Q.g):
			for qx in int(Q.g):
				var k := "%d,%d" % [qx, qy]
				var tipo: String = "plantacao" if Q.locked.has(k) else str(f.get("quadras", {}).get(k, "plantacao"))
				if tipo != "plantacao":
					fill.call([qx * s, qy * s, s, s], 4 if tipo == "centro" else 2)
	for p in L.get("predios", []):
		fill.call(p.get("reserva"), 1)
		fill.call(p.get("terra"), 4)
	for r in L.get("terra", []):
		fill.call(r, 4)
	for w in L.get("agua", []):
		fill.call(w.get("reserva"), 1)
		fill.call(w.get("terra"), 4)
	for c in L.get("caminho", []):
		fill.call(c, 5)
	if L.get("espantalho") is Dictionary:
		fill.call(L.espantalho.get("terra"), 4)
	for p in L.get("predios", []):
		fill.call(p.get("colisao"), 3)
	for w in L.get("agua", []):
		if not w.get("terra"):
			fill.call(w.get("colisao"), 3)
	if L.get("placa") is Dictionary:
		fill.call(L.placa.get("colisao"), 3)
	return m

func _montar_obra(o: Dictionary) -> Node2D:
	var raiz := Node2D.new()
	var n := float(o.get("size", 3))
	var r := Rect2(float(o.x) * T, float(o.y) * T, n * T, n * T) if o.kind == "fazenda" else Rect2(float(o.x) - 48, float(o.y) - 32, 96, 64)
	var desenho := Obra.new()
	desenho.r = r
	desenho.z_index = -94
	raiz.add_child(desenho)
	var nm := Nome.criar("Construção (%s) — fase %d de 3" % [FA().get("plots", {}).get(o.get("plot"), {}).get("name", "barco") if o.kind == "fazenda" else "barco", int(o.fase)], 12, Color("#ffd27a"))
	nm.position = Vector2(r.get_center().x, r.position.y - 6)
	nm.z_index = 40
	raiz.add_child(nm)
	jogo.mundo.add_child(raiz)
	return raiz

class Bicho extends Node2D:   # anda à toa dentro da fazenda
	var area := Rect2()
	var boneco: Boneco
	var alvo := Vector2.ZERO
	var espera := 0.0
	func _process(d: float) -> void:
		if boneco == null:
			return
		espera -= d
		if espera > 0:
			return
		if alvo == Vector2.ZERO or position.distance_to(alvo) < 3:
			alvo = Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
			espera = randf_range(1.5, 5.0)
			boneco.tocar("idle")
			return
		var v := (alvo - position).normalized() * 18 * d
		position += v
		boneco.virar(v.x, v.y)
		boneco.tocar("walk")

class Obra extends Node2D:   # o terreno marcado (tracejado amarelo, como a área de fazendas do HTML)
	var r := Rect2()
	func _draw() -> void:
		draw_rect(r, Color(0.91, 0.76, 0.29, 0.18))
		var c := Color(0.91, 0.76, 0.29, 0.9)
		var i := 0.0
		while i < r.size.x:
			draw_line(r.position + Vector2(i, 0), r.position + Vector2(minf(i + 8, r.size.x), 0), c, 2)
			draw_line(r.position + Vector2(i, r.size.y), r.position + Vector2(minf(i + 8, r.size.x), r.size.y), c, 2)
			i += 16
		i = 0.0
		while i < r.size.y:
			draw_line(r.position + Vector2(0, i), r.position + Vector2(0, minf(i + 8, r.size.y)), c, 2)
			draw_line(r.position + Vector2(r.size.x, i), r.position + Vector2(r.size.x, minf(i + 8, r.size.y)), c, 2)
			i += 16

# ---------------------------------------------------------------- interação
# a fazenda (sua ou autorizada) onde o herói está e o canteiro: { role: "fazenda", f, key, acao } ou a obra perto: { role: "obra", o }
func perto() -> Variant:
	if jogo.sala != null:
		return null
	var p := jogo.heroi.pos()
	for o in obras:
		var c := Vector2((float(o.x) + float(o.get("size", 0)) / 2) * T, (float(o.y) + float(o.get("size", 0)) / 2) * T) if o.kind == "fazenda" else Vector2(float(o.x), float(o.y))
		if c.distance_to(p) < (float(o.get("size", 3)) / 2 + 2) * T:
			return {"role": "obra", "o": o}
	for f in fazendas.values():   # o espantalho ou a placa (a janela da fazenda) e a porta do prédio — de qualquer fazenda
		var Ly: Dictionary = FA().get("plots", {}).get(f.kind, {}).get("layout", {})
		var es = Ly.get("espantalho") if Ly.get("espantalho") is Dictionary else Ly.get("placa")
		if es is Dictionary and Vector2((float(f.x) + float(es.x)) * T, (float(f.y) + float(es.y)) * T).distance_to(p) < 1.4 * T:
			return {"role": "espantalho", "f": f}
		for pr in Ly.get("predios", []):   # a porta do Moinho / Sede (dentro: o Vendedor da Fazenda e o baú)
			var po = pr.get("porta")
			if po is Dictionary:
				var pp := Vector2((float(f.x) + float(po.x)) * T, (float(f.y) + float(po.y)) * T)
				if pp.distance_to(p) < 1.6 * T:
					var inner = po.get("npc")
					if inner is Dictionary:
						inner = inner.duplicate()
					return {"role": "fazporta", "n": {"door": true, "room": po.get("room"), "label": po.get("label"), "bau": po.get("bau"), "inner": inner, "x": pp.x, "y": pp.y}}
	for v in _vis.values():   # um animal perto
		for o in v.no.get_meta("objs").get_children() if v.no.has_meta("objs") else []:
			if o.has_meta("animal") and o.position.distance_to(p) < 1.3 * T:
				return {"role": "animal", "id": o.get_meta("animal")}
	for f in fazendas.values():
		var i := floori(p.x / T) - int(f.x)
		var j := floori(p.y / T) - int(f.y)
		if i < 0 or j < 0 or i >= int(f.size) or j >= int(f.size) or not pode(f):
			continue
		var key := "%d,%d" % [i, j]
		var rec = plantas().get("%s|%s" % [f.id, key])
		if rec == null:
			if mascara(f)[j * int(f.size) + i] != 0:   # só a terra arada planta (não no cercado, em volta do moinho, no caminho…)
				return null
			return {"role": "fazenda", "f": f, "key": key, "acao": "plantar"}
		var cr: Dictionary = FA().get("crops", {}).get(rec.get("crop"), {})
		if pronta(rec, cr):
			return {"role": "fazenda", "f": f, "key": key, "acao": "colher", "nome": cr.get("name", "")}
		return {"role": "fazenda", "f": f, "key": key, "acao": "regar", "nome": cr.get("name", ""), "molhada": molhada(rec, cr)}
	return null

func dica(a: Dictionary) -> String:
	if a.role == "obra":
		return "Entregar materiais (F)"
	if a.role == "espantalho":
		return "Fazenda (F)"
	if a.role == "fazporta":
		return "Entrar: %s (F)" % str(a.n.get("label", "prédio"))
	if a.role == "animal":
		var an: Dictionary = jogo.itens.get("fazenda", {}).get("animais", {}).get(a.id, {})
		return "%s (F)" % Dados.obter("animals").get("farm", {}).get(an.get("cid", ""), {}).get("name", "Animal")
	match a.acao:
		"plantar": return "Plantar (F)"
		"colher": return "Colher %s (F)" % a.nome
	return ("%s crescendo…" % a.nome) if a.get("molhada") else "Regar %s (F)" % a.nome

func usar(a: Dictionary) -> void:
	if a.role == "espantalho":
		jogo._por_janela(Espantalho.new(jogo, a.f))
		return
	if a.role == "fazporta":
		jogo.entrar(a.n)
		return
	if a.role == "animal":
		jogo._por_janela(JanelaAnimal.new(jogo, a.id))
		return
	if a.role == "obra":
		var x := await Rede.pedir("obra:entregar", {"id": a.o.id})
		if x.has("erro"):
			mensagem.emit(str(x.erro))
			return
		if x.get("pronto") == "fazenda":
			mensagem.emit("Fazenda pronta! Ela já está no mapa.")
		elif x.get("pronto") == "barco" and x.get("ship") is Dictionary:
			jogo.naval.pronto(a.o, x.ship)
		else:
			mensagem.emit("Entregou %d materiais. Fase %d de 3." % [int(x.deu), int(x.fase)])
		_atualizar_obras(a.o.id, x)
		return
	match a.acao:
		"plantar":
			jogo._por_janela(Sementes.new(jogo, a.f, a.key))
		"regar":
			if a.get("molhada"):
				mensagem.emit("A terra ainda está molhada: espere secar para regar de novo.")
				return
			_pedir("fazenda:regar", {"fazenda": a.f.id, "key": a.key}, func(_x): return "Regou %s." % a.nome)
		"colher":
			_pedir("fazenda:colher", {"fazenda": a.f.id, "key": a.key}, func(x): return "Raio! O tronco energizado no lugar do fruto." if x.get("raio") else "+%d %s" % [int(x.get("qtd", 0)), Regras.item(Dados.tabelas, x.get("item", "")).get("name", "")])

func _pedir(t: String, m: Dictionary, ok_msg: Callable) -> void:
	var x := await Rede.pedir(t, m)
	mensagem.emit(str(x.erro) if x.has("erro") else str(ok_msg.call(x)))

func _atualizar_obras(id, x: Dictionary) -> void:
	for o in obras:
		if o.id == id:
			o.fase = int(x.get("fase", o.fase))
	if x.get("pronto"):
		obras = obras.filter(func(o): return o.id != id)
		if x.get("farm") is Dictionary:
			fazendas[x.farm.id] = x.farm
	_apagar("obra:" + str(id))
	desenhar(true)

# usar o pergaminho de fazenda (mochila): a obra começa no terreno onde o herói está (o servidor confere)
func iniciar_obra(item: String) -> void:
	var def := Regras.item(Dados.tabelas, item)
	var P: Dictionary = FA().get("plots", {}).get(def.get("plot"), {})
	var n := int(P.get("size", 8))
	var p := jogo.heroi.pos()
	var x := await Rede.pedir("obra:iniciar", {"item": item, "kind": "fazenda", "x": floori(p.x / T) - n / 2, "y": floori(p.y / T) - n / 2})
	if x.has("erro"):
		mensagem.emit(str(x.erro))
		return
	obras.append(x.obra)
	desenhar()
	if is_instance_valid(jogo.janela):
		jogo.janela.fechar()
	mensagem.emit("Construção começou! Traga os materiais da fase 1 e aperte F perto dela.")

# ---- escolher a semente (as que estão na mochila)
class Sementes extends Janela:
	var jogo: Jogo
	var f: Dictionary
	var key := ""
	func _init(j: Jogo, fz: Dictionary, k: String) -> void:
		super("Plantar")
		jogo = j
		f = fz
		key = k
	func montar() -> void:
		var inv: Array = jogo.itens.get("inventory", [])
		var lv := int(jogo.itens.get("professions", {}).get("agricultura", {}).get("level", 1)) if jogo.itens.get("professions") is Dictionary else 1
		var g := HFlowContainer.new()
		corpo.add_child(g)
		var tem := false
		for k in FazendasCliente.FA().get("crops", {}):
			var cr: Dictionary = FazendasCliente.FA().crops[k]
			var n := Regras.contar(inv, cr.get("seed", ""))
			if n <= 0:
				continue
			tem = true
			var b := Button.new()
			b.text = "%s (%d)%s" % [cr.name, n, "" if int(cr.get("level", 1)) <= lv else " — Nv %d" % int(cr.level)]
			b.name = "semente_" + k
			b.disabled = int(cr.get("level", 1)) > lv
			b.custom_minimum_size = Vector2(220, 48)
			var kk: String = k
			b.pressed.connect(func():
				fechar()
				var x := await Rede.pedir("fazenda:plantar", {"fazenda": f.id, "key": key, "crop": kk})
				jogo.avisar(str(x.erro) if x.has("erro") else "Plantou %s. Regue com o Balde de Água." % cr.name))
			g.add_child(b)
		if not tem:
			corpo.add_child(JanelasOficina._rotulo("Você não tem sementes. Compre no Vendedor da Fazenda ou com o Mestre de Obras.", null, true))

# usar o animal da mochila: solta na fazenda (sua) onde o herói está
func soltar_animal(item: String) -> void:
	var p := jogo.heroi.pos()
	var alvo = null
	for f in fazendas.values():
		if minha(f) and Rect2(float(f.x) * T, float(f.y) * T, float(f.size) * T, float(f.size) * T).has_point(p):
			alvo = f
	if alvo == null:
		mensagem.emit("Solte o animal dentro da sua fazenda.")
		return
	var id := "A" + String.num_int64(randi(), 36).to_lower().left(12)
	var x := await Rede.pedir("fazenda:soltar", {"item": item, "id": id, "fazenda": alvo.id})
	if is_instance_valid(jogo.janela):
		jogo.janela.fechar()
	mensagem.emit(str(x.erro) if x.has("erro") else "%s solto na fazenda. Alimente para ele produzir." % Dados.obter("animals").get("farm", {}).get(x.cid, {}).get("name", "Animal"))

# ---- o animal: alimentar, pegar o produto, abater
class JanelaAnimal extends Janela:
	var jogo: Jogo
	var id := ""
	func _init(j: Jogo, i: String) -> void:
		super("Animal")
		jogo = j
		id = i
	func montar() -> void:
		var an: Dictionary = jogo.itens.get("fazenda", {}).get("animais", {}).get(id, {})
		var d: Dictionary = Dados.obter("animals").get("farm", {}).get(an.get("cid", ""), {})
		var I: Dictionary = Dados.tabelas.items.items
		corpo.add_child(JanelasOficina._rotulo("%s — alimento para %d produções%s" % [d.get("name", "Animal"), int(an.get("food", 0)), (" · dá %s a cada %d min" % [I.get(d.get("product"), {}).get("name", "?"), int(d.get("minutes", 0))]) if d.get("product") else ""], Tema.OURO))
		var FD: Dictionary = Dados.obter("animals").get("feeding", {})
		var crops: Array = FazendasCliente.FA().get("crops", {}).values().map(func(c): return c.get("harvest"))
		var h := JanelasOficina._linha()
		corpo.add_child(h)
		var vis := {}
		for s2 in jogo.itens.get("inventory", []):
			if s2 is Dictionary and not vis.has(s2.id) and (s2.id in FD.get("items", []) or (FD.get("anyCrop") and s2.id in crops)):
				vis[s2.id] = true
				var comida: String = s2.id
				var b := JanelasOficina._botao("Dar %s%s" % [I.get(comida, {}).get("name", comida), " ♥" if d.get("favorita") == comida else ""], func(): _pedir("fazenda:alimentar", {"id": id, "item": comida}, func(x): return "Alimentado (%d)%s." % [int(x.food), " — comida favorita!" if x.get("favorita") else ""]), false, "alimentar_" + comida)
				h.add_child(b)
		if vis.is_empty():
			corpo.add_child(JanelasOficina._rotulo("Sem alimento na mochila (ração ou colheita da fazenda).", null, true))
		var h2 := JanelasOficina._linha()
		corpo.add_child(h2)
		if d.get("product"):
			h2.add_child(JanelasOficina._botao("Pegar produto", func(): _pedir("fazenda:produto", {"id": id}, func(x): return "+%d %s" % [int(x.qtd), x.nome]), true, "produto"))
		if d.get("carne"):
			h2.add_child(JanelasOficina._botao("Abater", func(): _pedir("fazenda:abater", {"id": id}, func(x): return "+%d %s" % [int(x.qtd), x.nome]), false, "abater"))
	func _pedir(t: String, m: Dictionary, ok_msg: Callable) -> void:
		var x := await Rede.pedir(t, m)
		jogo.avisar(str(x.erro) if x.has("erro") else str(ok_msg.call(x)))
		if is_instance_valid(self):
			atualizar()

# ---- o espantalho: a janela da fazenda (taxa, autorizados, cercado, leilão, remover)
class Espantalho extends Janela:
	var jogo: Jogo
	var f: Dictionary
	var confirma := false
	func _init(j: Jogo, fz: Dictionary) -> void:
		super(str(FazendasCliente.FA().get("plots", {}).get(fz.kind, {}).get("name", "Fazenda")))
		jogo = j
		f = fz
	func montar() -> void:
		var FA := FazendasCliente.FA()
		f = jogo.fazendas.fazendas.get(f.id, f)
		var mine := jogo.fazendas.minha(f)
		corpo.add_child(JanelasOficina._rotulo("Dona(o): %s%s" % [f.get("ownerNick", "?"), " (você)" if mine else ""], Tema.OURO))
		var lote = null
		for l in jogo.fazendas.lotes:
			if l.get("farmId") == f.id:
				lote = l
		if not mine:
			if lote is Dictionary:
				corpo.add_child(JanelasOficina._rotulo("No leilão: mínimo %d · maior lance %s" % [int(lote.minimo), str(lote.get("topo")) if lote.get("topo") != null else "nenhum"]))
				var lv := int(ceil(float(lote.topo) * (1 + float(FA.get("leilao", {}).get("passo", 0.05))))) if lote.get("topo") != null else int(lote.minimo)
				var lid: int = int(lote.id)
				corpo.add_child(JanelasOficina._botao("Dar lance de %d ouro" % lv, func(): _pedir("fazenda:lance", {"lote": lid, "valor": lv}, func(_x): return "Lance de %d dado (o ouro fica guardado)." % lv), true, "lance"))
			return
		var vence := int(f.get("taxaVence", 0))
		var dias := (vence - FazendasCliente.agora()) / 86400000.0
		var taxa := int(FA.get("taxa", {}).get("valor", {}).get(f.kind, 0))
		var h := JanelasOficina._linha()
		corpo.add_child(h)
		h.add_child(JanelasOficina._rotulo("Taxa semanal: %d ouro — %s" % [taxa, ("paga (vence em %.1f dias)" % dias) if dias > 0 else "VENCIDA: pague para não perder a fazenda"], Color("#9fe39f") if dias > 0 else Color("#ff8a7a")))
		var bt := JanelasOficina._botao("Pagar taxa", func(): _pedir("fazenda:taxa", {"id": f.id}, func(_x): return "Taxa paga."), false, "taxa")
		bt.disabled = dias > 0
		h.add_child(bt)
		# autorizados
		corpo.add_child(JanelasOficina._rotulo("Quem pode mexer: %s" % (", ".join(f.get("auth", [])) if f.get("auth", []).size() else "ninguém além de você"), null, true))
		var h2 := JanelasOficina._linha()
		corpo.add_child(h2)
		var campo := LineEdit.new()
		campo.placeholder_text = "Nick do jogador"
		campo.custom_minimum_size.x = 260
		campo.name = "nick"
		h2.add_child(campo)
		h2.add_child(JanelasOficina._botao("Autorizar", func(): _pedir("fazenda:autorizar", {"id": f.id, "nick": campo.text, "add": true}, func(_x): return "%s agora pode mexer na fazenda." % campo.text), false, "autorizar"))
		for a in f.get("auth", []):
			var nk: String = a
			h2.add_child(JanelasOficina._botao("Tirar %s" % a, func(): _pedir("fazenda:autorizar", {"id": f.id, "nick": nk, "add": false}, func(_x): return "Pronto.")))
		# cercado
		var ops: Array = RegrasCercado.cfg(FA).opcoes.get(f.kind, [])
		if ops.size() > 1:
			var h3 := JanelasOficina._linha()
			corpo.add_child(h3)
			h3.add_child(JanelasOficina._rotulo("Cercado de animais:", null, true))
			var atual = RegrasCercado.fracao_atual(FA, f)
			for o in ops:
				var fr := float(o)
				h3.add_child(JanelasOficina._botao(RegrasCercado.nome(fr), func(): _pedir("fazenda:cercado", {"id": f.id, "frac": fr}, func(_x): return "Cercado: %s." % RegrasCercado.nome(fr)), atual != null and absf(float(atual) - fr) < 1e-6, "cercado_%d" % roundi(fr * 100)))
		# leilão
		var LL: Dictionary = FA.get("leilao", {})
		if lote is Dictionary:
			corpo.add_child(JanelasOficina._rotulo("No leilão: mínimo %d · %d lance(s) · maior: %s" % [int(lote.minimo), lote.get("lances", []).size(), str(lote.get("topo")) if lote.get("topo") != null else "nenhum"]))
			var h4 := JanelasOficina._linha()
			corpo.add_child(h4)
			var lid2: int = int(lote.id)
			if lote.get("topo") != null:
				h4.add_child(JanelasOficina._botao("Vender por %d" % int(lote.topo), func(): _pedir("fazenda:aceitar", {"lote": lid2}, func(x): return "Vendida para %s (você recebeu %d)." % [x.comprador, int(x.liquido)]), true, "aceitar"))
			h4.add_child(JanelasOficina._botao("Cancelar leilão", func(): _pedir("fazenda:cancelarLeilao", {"lote": lid2}, func(_x): return "Leilão cancelado."), false, "cancelar"))
		else:
			var h5 := JanelasOficina._linha()
			corpo.add_child(h5)
			var mn := SpinBox.new()
			mn.min_value = float(LL.get("precoMin", 1))
			mn.max_value = 10000000
			mn.value = float(FA.get("plots", {}).get(f.kind, {}).get("price", 1000)) * 2
			mn.name = "minimo"
			h5.add_child(JanelasOficina._rotulo("Leilão — mínimo:", null, true))
			h5.add_child(mn)
			for hr in LL.get("duracoesHoras", [24]):
				var hh := float(hr)
				h5.add_child(JanelasOficina._botao("%dh" % int(hr), func(): _pedir("fazenda:leiloar", {"id": f.id, "minimo": mn.value, "horas": hh}, func(_x): return "Leilão aberto no Leiloeiro."), false, "leiloar_%d" % int(hr)))
		# remover
		var br := JanelasOficina._botao("Confirmar: remover (as plantas se perdem)" if confirma else "Remover fazenda (o pergaminho volta)", func():
			if not confirma:
				confirma = true
				atualizar()
				return
			_pedir("fazenda:remover", {"id": f.id}, func(_x): return "Fazenda removida: o pergaminho voltou para a mochila."), false, "remover")
		corpo.add_child(br)
	func _pedir(t: String, m: Dictionary, ok_msg: Callable) -> void:
		var x := await Rede.pedir(t, m)
		jogo.avisar(str(x.erro) if x.has("erro") else str(ok_msg.call(x)))
		if is_instance_valid(self):
			atualizar()
