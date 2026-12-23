extends Node2D
class_name Mundo
# O MUNDO NA TELA (Etapa 3): monta os pedaços do mapa assado (comum/mapa.gd) em volta de um ponto (o jogador), como updateChunks/loadChunk
# do HTML (src/scenes/OpenWorldScene.js), só que com o que o Godot já tem pronto:
#   • chão, costa, manchas, ponte e relevo → TileMapLayer (um TileSet com um "atlas" por conjunto de ladrilhos do catálogo)
#   • estradas e pontes desenhadas por cima → Sprite2D com o pedaço da folha (est.estrada / est.ponte, mesma conta do estDraw do HTML)
#   • objetos (árvores, casas, pedras…) → Sprite2D num nó com Y-SORT (quem está mais embaixo fica na frente), na mesma profundidade do HTML
# A ordem de cima para baixo é a do HTML: chão -1000, costa -999, manchas -998, estrada -997.9, ponte -997, arte da ponte -996.99,
# relevo -996/-995, objetos (pela altura do pé). Personagens e monstros entram no nó "objetos" (Etapa 4/5) para ficarem na ordem certa.
# NPCs do mapa (Etapa 4): Boneco + nome + corpo (StaticBody2D) no pé, como spawnNpc do HTML; portas de prédio = casinha + nome.

const T := 32
var mapa: Mapa
var CH := 32
var raio := 2                  # pedaços em volta do centro (o HTML calcula pela tela; 2 = 5×5, como o HTML num celular deitado)
var por_quadro := 2            # quantos pedaços monta por quadro (sem travadas — como o HTML)
var centro := Vector2.ZERO     # o ponto que o mundo segue (o jogador)
var objetos: Node2D            # Y-sort: objetos do mapa + (depois) personagens
var _tileset: TileSet
var _gid_src := PackedInt32Array()   # gid global → id do atlas (-1 = sem)
var _gid_xy := PackedInt32Array()    # gid global → posição no atlas (x*65536 + y)
var _pedacos := {}             # "cx,cy" → { no, objetos: [] }
var _fila: Array = []
var _tex := {}                 # caminho → Texture2D (cache)
var _cat: Dictionary
var _ep: Dictionary            # assets_catalog.estradasPacote

const MEIA := {"": [0, 0, 16, 16, 0, 0], "N": [0, 8, 16, 8, 0, 8], "S": [0, 0, 16, 8, 0, 0], "O": [8, 0, 8, 16, 8, 0], "L": [0, 0, 8, 16, 0, 0]}
const CAMADAS := [["G", -100], ["G2", -99], ["D", -98], ["BR", -96], ["R1", -94], ["R2", -93]]   # z: estrada -97, arte da ponte -95

func _ready() -> void:
	mapa = Mapa.new()
	CH = mapa.CH
	_cat = Dados.obter("assets_catalog")
	_ep = _cat.get("estradasPacote", {})
	objetos = Node2D.new()
	objetos.name = "Objetos"
	objetos.y_sort_enabled = true
	add_child(objetos)
	_montar_tileset()

func textura(caminho: String) -> Texture2D:
	if not _tex.has(caminho):
		_tex[caminho] = load("res://" + caminho) if ResourceLoader.exists("res://" + caminho) else null
	return _tex[caminho]

# um TileSet com um atlas por conjunto de ladrilhos, na ordem do catálogo (a mesma do gid global do WorldGen: offset do pacote + gid local - 1)
func _montar_tileset() -> void:
	_tileset = TileSet.new()
	_tileset.tile_size = Vector2i(T, T)
	var offsets: Dictionary = mapa.indice.get("offsets", {})
	var total := 1
	for p in _cat.tilesets:
		total = maxi(total, int(offsets.get(p, 0)) + int(_cat.tilesets[p].tilecount))
	_gid_src.resize(total + 1)
	_gid_src.fill(-1)
	_gid_xy.resize(total + 1)
	var sid := 0
	for p in _cat.tilesets:
		var ts: Dictionary = _cat.tilesets[p]
		var tex := textura(ts.image)
		if tex == null:
			push_warning("[mundo] sem a imagem do conjunto %s (%s)" % [p, ts.image])
			continue
		var at := TileSetAtlasSource.new()
		at.texture = tex
		at.texture_region_size = Vector2i(T, T)
		var cols := int(ts.columns)
		var linhas := int(tex.get_height()) / T
		for i in int(ts.tilecount):
			var xy := Vector2i(i % cols, i / cols)
			if xy.x * T + T > tex.get_width() or xy.y >= linhas:
				continue
			at.create_tile(xy)
			var g := int(offsets[p]) + i
			_gid_src[g] = sid
			_gid_xy[g] = xy.x * 65536 + xy.y
		var agua: ShaderMaterial = _material_agua(str(p).trim_prefix("agua_")) if str(p).begins_with("agua_") else null
		if agua:
			for i in at.get_tiles_count():
				at.get_tile_data(at.get_tile_id(i), 0).material = agua
		_tileset.add_source(at, sid)
		sid += 1

# água animada (agua.gdshader) com os valores de dados/game.json → waterAnim; null = água parada (como waterAnim.ligado false no HTML)
func _material_agua(bioma: String) -> ShaderMaterial:
	var WA: Dictionary = Dados.obter("game").get("waterAnim", {})
	var e = WA.get("biomas", {}).get(bioma)
	if not WA.get("ligado", false) or e == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = load("res://cliente/mundo/agua.gdshader")
	var der: Dictionary = e.get("deriva", WA.get("deriva", {}))
	var quadros := int(e.get("quadros", 3))
	for camada in ["fundo", "brilho"]:
		var tex := textura(str(e.get(camada))) if e.get(camada) else null
		m.set_shader_parameter("tem_" + camada, tex != null)
		if tex:
			m.set_shader_parameter(camada, tex)
			var d: Array = der.get(camada, [0, 0])
			m.set_shader_parameter("deriva_" + camada, Vector2(float(d[0]), float(d[1])))
	m.set_shader_parameter("base", Color.html(str(e.get("base", "#4d64aa"))))
	m.set_shader_parameter("quadros", quadros)
	m.set_shader_parameter("ms", float(e.get("ms", WA.get("ms", 150))))
	m.set_shader_parameter("tam", float(WA.get("tam", 256)))
	return m

# ---------------------------------------------------------------- seguir o centro
func _process(_d: float) -> void:
	atualizar()
	var n := por_quadro
	while n > 0 and _fila.size():
		_montar(_fila.pop_front())
		n -= 1

func atualizar(tudo := false) -> void:
	var pcx := floori(centro.x / T / CH)
	var pcy := floori(centro.y / T / CH)
	var quer := {}
	for y in range(pcy - raio, pcy + raio + 1):
		for x in range(pcx - raio, pcx + raio + 1):
			if x < 0 or y < 0 or x >= int(mapa.indice.get("pedacosX", 0)) or y >= int(mapa.indice.get("pedacosY", 0)):
				continue
			var k := "%d,%d" % [x, y]
			quer[k] = true
			if not _pedacos.has(k) and not k in _fila:
				_fila.append(k)
	for k in _pedacos.keys():   # longe: desmonta
		var c: PackedStringArray = str(k).split(",")
		if not quer.has(k) and (absi(int(c[0]) - pcx) > raio + 1 or absi(int(c[1]) - pcy) > raio + 1):
			_desmontar(k)
	_fila = _fila.filter(func(k): return quer.has(k))
	_fila.sort_custom(func(a, b):
		var A: PackedStringArray = str(a).split(",")
		var B: PackedStringArray = str(b).split(",")
		return Vector2(int(A[0]) - pcx, int(A[1]) - pcy).length() < Vector2(int(B[0]) - pcx, int(B[1]) - pcy).length())
	if tudo:
		while _fila.size():
			_montar(_fila.pop_front())

func carregados() -> int:
	return _pedacos.size()

func pendentes() -> int:
	return _fila.size()

# ---------------------------------------------------------------- um pedaço
func _montar(k: String) -> void:
	var c := k.split(",")
	var d = mapa.pedaco(int(c[0]), int(c[1]))
	var no := Node2D.new()
	no.name = "P_%s_%s" % [c[0], c[1]]
	no.position = Vector2(d.x0 * T, d.y0 * T) if d != null else Vector2.ZERO
	add_child(no)
	var reg := {"no": no, "objetos": []}
	_pedacos[k] = reg
	if d == null:
		return   # bloco não assado (ou fora do mapa)
	for cam in CAMADAS:
		var arr: PackedInt32Array = d.BRV if cam[0] == "BR" and d.BRV.size() else d[cam[0]]
		if arr.is_empty():
			continue
		var L := TileMapLayer.new()
		L.tile_set = _tileset
		L.z_index = cam[1]
		L.name = cam[0]
		for i in arr.size():
			var g := arr[i]
			if g <= 0 or g >= _gid_src.size() or _gid_src[g] < 0:
				continue
			L.set_cell(Vector2i(i % CH, i / CH), _gid_src[g], Vector2i(_gid_xy[g] >> 16, _gid_xy[g] & 0xFFFF))
		no.add_child(L)
	_estradas(no, d)
	_colisao(no, d)
	for p in d.props:
		var o := _objeto(p)
		if o:
			objetos.add_child(o)
			reg.objetos.append(o)
	for n in d.npcs:
		var o := _npc(n)
		if o:
			objetos.add_child(o)
			reg.objetos.append(o)
	_camada_foto(no)
	for o in reg.objetos:
		_camada_foto(o)
	_guardar_mapa(k, d)
	_foto_logo(k)

func _desmontar(k: String) -> void:
	var reg = _pedacos.get(k)
	if reg == null:
		return
	for o in reg.objetos:
		o.queue_free()
	reg.no.queue_free()
	_pedacos.erase(k)

# ---------------------------------------------------------------- FOTO DO PEDAÇO PARA O MAPA (HTML 8.436, chunkFoto — dono 31/10: "o mapa
# parou de aparecer como era antes — aparecia as árvores, os NPCs, o campo como está, as casas do mesmo jeito que aparece no jogo"): quando o
# pedaço termina de carregar, uma câmera à parte (SubViewport que vê o MESMO mundo) fotografa o chão, a estrada, os objetos e os NPCs dele —
# sem nomes, monstros nem jogadores: só o que está na camada de desenho 2 (visibility_layer) entra na foto. A foto fica guardada pequena
# (game.json → mapaMundo.foto.escala; 0,25 = 8 px por casa) e o mapa M usa no lugar do desenho de cores. Até pedacosGuardados pedaços.
# À noite (CanvasModulate escurecendo) a foto espera clarear — no HTML a foto nunca pega a noite.
const CAMADA_FOTO := 2
var fotos := {}                # "cx,cy" → { x0, y0, n, tex (ou null), pts: [[x, y, tipo]] }  (em tiles)
var _foto_vp: SubViewport
var _foto_cam: Camera2D
var _foto_fila: Array = []
var _fotografando := false

static func foto_cfg() -> Dictionary:
	return Dados.obter("game").get("mapaMundo", {}).get("foto", {})

func _camada_foto(n: Node) -> void:   # entra na foto (o nó e o que tem dentro), menos os nomes e balões
	if n is Nome or n is Balao:
		return
	if n is CanvasItem:
		n.visibility_layer |= CAMADA_FOTO
	for c in n.get_children():
		_camada_foto(c)

func _guardar_mapa(k: String, d: Dictionary) -> void:   # mapaGuardar do HTML: árvores, casas, pedras e pontos de coleta (reserva sem foto)
	var pts := []
	for p in d.props:
		var c = _cat.props.get(p.id)
		if not c is Dictionary:
			continue
		var own := ColetaServidor.tipo_da_peca(p.id)
		var tp := ""
		if own != "":
			tp = {"mining": "minerio", "herbs": "erva", "lumber": "arvoreColeta"}.get(own, "")
		else:
			tp = {"arvore": "arvore", "construcao": "casa", "pedra": "pedra"}.get(str(c.get("category", "")), "")
		if tp != "":
			pts.append([float(p.x) / T, float(p.y) / T, tp])
	var velho = fotos.get(k)
	fotos.erase(k)
	fotos[k] = {"x0": int(d.x0), "y0": int(d.y0), "n": CH, "tex": velho.tex if velho is Dictionary else null, "pts": pts}
	var mx := int(Dados.obter("game").get("mapaMundo", {}).get("detalhe", {}).get("pedacosGuardados", 900))
	while fotos.size() > mx:
		fotos.erase(fotos.keys()[0])

func _foto_logo(k: String) -> void:
	var F := foto_cfg()
	if F.get("ativo", true) == false or DisplayServer.get_name() == "headless" or (fotos.get(k, {}).get("tex") != null):
		return
	await get_tree().create_timer(float(F.get("esperaMs", 400)) / 1000.0).timeout
	if not k in _foto_fila:
		_foto_fila.append(k)
	_fotografar()

func _noite() -> bool:
	for c in get_children():
		if c is CanvasModulate and c.visible and (c.color.r < 0.97 or c.color.g < 0.97 or c.color.b < 0.97):
			return true
	return false

func _fotografar() -> void:
	if _fotografando:
		return
	_fotografando = true
	while _foto_fila.size():
		var k: String = _foto_fila.pop_front()
		var reg = _pedacos.get(k)
		var f = fotos.get(k)
		if reg == null or not f is Dictionary or f.tex != null:
			continue
		if _noite() or not is_visible_in_tree():   # de noite ou dentro de um prédio: tenta de novo daqui a pouco (enquanto o pedaço estiver aqui)
			_foto_fila.append(k)
			await get_tree().create_timer(20.0).timeout
			continue
		var px := float(CH * T)
		var n := maxi(32, roundi(px * float(foto_cfg().get("escala", 0.25))))
		if _foto_vp == null:
			_foto_vp = SubViewport.new()
			_foto_vp.name = "FotoPedaco"
			_foto_vp.world_2d = get_viewport().world_2d
			_foto_vp.canvas_cull_mask = CAMADA_FOTO
			_foto_vp.transparent_bg = false
			_foto_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_foto_cam = Camera2D.new()
			_foto_vp.add_child(_foto_cam)
			add_child(_foto_vp)
			var p0: Node = self   # quem está acima do mundo também precisa estar na camada da foto
			while p0 != null:
				if p0 is CanvasItem:
					p0.visibility_layer |= CAMADA_FOTO
				p0 = p0.get_parent()
			objetos.visibility_layer |= CAMADA_FOTO
		_foto_vp.size = Vector2i(n, n)
		_foto_cam.zoom = Vector2.ONE * (n / px)
		_foto_cam.position = Vector2(f.x0 * T, f.y0 * T) + Vector2(px, px) / 2
		_foto_cam.make_current()
		_foto_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if _pedacos.get(k) != reg or not fotos.has(k):
			continue
		var img := _foto_vp.get_texture().get_image()
		if img != null and not img.is_empty():
			fotos[k].tex = ImageTexture.create_from_image(img)
	_fotografando = false

# estradas (peças de 16 px esticadas 2×) e pontes desenhadas por cima — a mesma conta do estDraw do HTML
func _sprite(tex: Texture2D, regiao: Rect2, pos: Vector2, escala: Vector2, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = regiao
	s.position = pos
	s.scale = escala
	s.z_index = z
	return s

func _estradas(no: Node2D, d: Dictionary) -> void:
	var E: Dictionary = d.est
	for e in E.get("estrada", []):   # [folha, coluna, linha, i, j, meia]
		var f = _ep.get("folhas", {}).get(e[0])
		var tex := textura(f.image) if f != null else null
		if tex == null:
			continue
		var m: Array = MEIA.get(str(e[5]), MEIA[""])
		var cc := int(e[1])
		var rr := int(e[2])
		if cc < 0 or rr < 0 or (cc + 1) * 16 > tex.get_width() or (rr + 1) * 16 > tex.get_height():
			continue
		no.add_child(_sprite(tex, Rect2(cc * 16 + m[0], rr * 16 + m[1], m[2], m[3]), Vector2((int(e[3]) * 16 + m[4]) * 2, (int(e[4]) * 16 + m[5]) * 2), Vector2(2, 2), -97))
	for e in E.get("ponte", []):     # [nome, parte, i, j, n, horiz, reta]
		var nome := str(e[0])
		var parte := str(e[1])
		var i := int(e[2])
		var j := int(e[3])
		var n := float(e[4])
		var horiz := bool(e[5])
		var tex := _ponte_tex(nome, horiz)
		if tex == null:
			continue
		var w := tex.get_width()
		var h := tex.get_height()
		if e.size() > 6 and e[6]:   # PONTE RETA: só o meio da arte, 1 pedaço por ladrilho do tabuleiro
			var larg := n * 16 * 1.25
			var reg := Rect2((w >> 1) - 8, 0, 16, h) if horiz else Rect2(0, (h >> 1) - 8, w, 16)
			var s: Sprite2D
			if horiz:
				var cy := (j + n / 2) * 16
				s = _sprite(tex, reg, Vector2(i * 32, (cy - larg * 0.56) * 2), Vector2(32.0 / 16, larg * 2 / h), -95)
			else:
				var cx := (i + n / 2) * 16
				s = _sprite(tex, reg, Vector2((cx - larg / 2) * 2, j * 32), Vector2(larg * 2 / w, 32.0 / 16), -95)
			no.add_child(s)
			continue
		if horiz:
			var fr: Array = {"L": [0, 32], "M": [(w >> 1) - 8, 16], "R": [w - 32, 32]}.get(parte, [0, 32])
			var cy := (j + n / 2) * 16
			var x := i * 16 - 16 if parte == "L" else i * 16
			no.add_child(_sprite(tex, Rect2(fr[0], 0, fr[1], h), Vector2(x * 2, roundf(cy - h * 0.55) * 2), Vector2(2, 2), -95))
		else:
			var fr: Array = {"T": [0, 32], "M": [(h >> 1) - 8, 16], "B": [h - 32, 32]}.get(parte, [0, 32])
			var cx := (i + n / 2) * 16
			var y := j * 16 - 16 if parte == "T" else j * 16
			no.add_child(_sprite(tex, Rect2(0, fr[0], w, fr[1]), Vector2(roundf(cx - w / 2.0) * 2, y * 2), Vector2(2, 2), -95))

# a arte vertical da ponte vem com linhas vazias entre a ponta e o corpo: junta as linhas (como ponteJunta do HTML)
func _ponte_tex(nome: String, horiz: bool) -> Texture2D:
	var f = _ep.get("pontes", {}).get(nome)
	if f == null and nome == "VERTICAL":
		f = _ep.get("ponteV")
	if f == null:
		return null
	var tex := textura(f.image)
	if tex == null or horiz:
		return tex
	var k: String = f.image + "#junta"
	if _tex.has(k):
		return _tex[k]
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var linhas := []
	var faixas = _ep.get("ponteV", {}).get("juntar") if nome == "VERTICAL" else null
	if faixas is Array:
		for fx in faixas:
			for y in range(int(fx[0]), mini(int(fx[1]), img.get_height())):
				linhas.append(y)
	else:
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0:
					linhas.append(y)
					break
	var o := Image.create(img.get_width(), maxi(1, linhas.size()), false, Image.FORMAT_RGBA8)
	for q in linhas.size():
		o.blit_rect(img, Rect2i(0, linhas[q], img.get_width(), 1), Vector2i(0, q))
	_tex[k] = ImageTexture.create_from_image(o)
	return _tex[k]

# um objeto do mapa: profundidade = dabs ?? (depth ?? y) + dz (a do HTML); o nó fica na altura da profundidade (o Y-sort usa ela)
# e o desenho é empurrado de volta para o lugar dele
func _objeto(p: Dictionary) -> Node2D:
	var c = _cat.props.get(p.id)
	if c == null:
		return null
	var tex := textura(c.image)
	if tex == null:
		return null
	var esc := float(p.get("s", c.get("scale", 1.0)) if p.get("s") != null else c.get("scale", 1.0))
	var prof := float(p.get("dabs")) if p.get("dabs") != null else float(p.get("depth", p.y) if p.get("depth") != null else p.y) + float(p.get("dz") if p.get("dz") != null else c.get("dz", 0) if c.get("dz") != null else 0)   # dz da peça; sem ele, o do catálogo (HTML 8.456: grade do jardim atrás)
	var no := Node2D.new()
	no.position = Vector2(float(p.x), prof)
	var quadros := _quadros(c)
	var s: Node2D
	if quadros:   # fonte, bandeira, fogueira, tocha, fumaça…: anima com os quadros do pacote, começando no próprio desenho (como propAnim do HTML)
		var a := AnimatedSprite2D.new()
		a.sprite_frames = quadros
		a.centered = false
		a.play("anda")
		a.frame = maxi(0, c.anim.frames.filter(func(f): return _cat.props.has(f) and textura(_cat.props[f].image) != null).find(p.id))
		s = a
	else:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		s = sp
	s.scale = Vector2(esc, esc)
	s.position = Vector2(-float(c.get("anchorX", 0.5)) * tex.get_width() * esc, float(p.y) - prof - float(c.get("anchorY", 1.0)) * tex.get_height() * esc)
	no.add_child(s)
	no.set_meta("oid", p.get("oid", ""))
	no.set_meta("peca", p.id)
	no.set_meta("pe_y", float(p.y))   # onde a peça encosta no chão (a posição do nó é a da profundidade)
	no.set_meta("topo", float(p.y) - float(c.get("anchorY", 1.0)) * tex.get_height() * esc)
	if c.get("luz") is Dictionary:   # poste, farol, tocha: a luz da noite (cliente/mundo/clima.gd acende)
		no.set_meta("luz", c.luz)
		no.set_meta("pe", float(p.y) - prof)
		luzes.append(no)
		no.tree_exiting.connect(func(): luzes.erase(no))
	return no

var _anims := {}       # frames[0] → SpriteFrames (montado uma vez e reaproveitado)
var luzes: Array = []  # objetos com luz que estão no mapa agora

func _quadros(c: Dictionary) -> SpriteFrames:
	var a = c.get("anim")
	if not a is Dictionary or a.get("frames", []).size() < 2:
		return null
	var k := str(a.frames[0])
	if not _anims.has(k):
		var sf := SpriteFrames.new()
		sf.add_animation("anda")
		sf.set_animation_speed("anda", float(a.get("fps", 7)))
		sf.set_animation_loop("anda", true)
		for f in a.frames:
			var q = _cat.props.get(f)
			var t := textura(q.image) if q != null else null
			if t:
				sf.add_frame("anda", t)
		_anims[k] = sf if sf.get_frame_count("anda") >= 2 else null
	return _anims[k]

# ---------------------------------------------------------------- colisão a pé (COL do mapa assado = a camada Collision do HTML)
# uma TileMapLayer invisível por pedaço com um ladrilho "parede" de 32×32: o CharacterBody2D do herói bate sozinho (física do Godot)
var _tileset_col: TileSet
const CAMADA_MAPA := 1          # camada de física das paredes do mapa e das salas (o herói procura nela)

func _colisao(no: Node2D, d: Dictionary) -> void:
	var col: PackedByteArray = d.COL
	if col.is_empty():
		return
	if _tileset_col == null:
		_tileset_col = TileSet.new()
		_tileset_col.tile_size = Vector2i(T, T)
		_tileset_col.add_physics_layer()
		_tileset_col.set_physics_layer_collision_layer(0, CAMADA_MAPA)
		var at := TileSetAtlasSource.new()
		at.texture = ImageTexture.create_from_image(Image.create(T, T, false, Image.FORMAT_RGBA8))   # transparente: não desenha nada
		at.texture_region_size = Vector2i(T, T)
		at.create_tile(Vector2i.ZERO)
		_tileset_col.add_source(at, 0)
		var td := at.get_tile_data(Vector2i.ZERO, 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)]))
	var L := TileMapLayer.new()
	L.name = "COL"
	L.tile_set = _tileset_col
	for i in col.size():
		if col[i] != 0:
			L.set_cell(Vector2i(i % CH, i / CH), 0, Vector2i.ZERO)
	no.add_child(L)

# ---------------------------------------------------------------- pontos de coleta (nodeNear / nodeShow do HTML)
# os objetos montados a até r px de p que passam no filtro: [[distância, nó], …] do mais perto ao mais longe
func objetos_perto(p: Vector2, r: float, filtro: Callable) -> Array:
	var out := []
	for reg in _pedacos.values():
		for o in reg.objetos:
			if not is_instance_valid(o) or not o.has_meta("peca"):
				continue
			var d := Vector2(o.position.x, float(o.get_meta("pe_y"))).distance_to(p)
			if d <= r and filtro.call(o):
				out.append([d, o])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out

# o ponto de coleta some (sem deixar colisão invisível) e volta
func mostrar_objeto(o: Node2D, on: bool) -> void:
	if o.visible == on:
		return
	o.visible = on
	var c = _cat.props.get(o.get_meta("peca"))
	if not c is Dictionary or not c.get("collide"):
		return
	var x := o.position.x
	var y := float(o.get_meta("pe_y"))
	for reg in _pedacos.values():
		var L = reg.no.get_node_or_null("COL")
		var x0: float = reg.no.position.x
		var y0: float = reg.no.position.y
		if L == null or x < x0 or y < y0 or x >= x0 + CH * T or y >= y0 + CH * T:
			continue
		var fw := int(c.get("footprint", [1])[0])
		var tx := floori((x - x0) / T)
		var ty := floori((y - y0) / T)
		for a in fw:
			var i := tx - (fw >> 1) + a
			if i >= 0 and i < CH and ty >= 0 and ty < CH:
				if on:
					L.set_cell(Vector2i(i, ty), 0, Vector2i.ZERO)
				else:
					L.erase_cell(Vector2i(i, ty))

# ---------------------------------------------------------------- NPCs (spawnNpc do HTML)
var npcs: Array = []   # NPCs e portas montados agora (o jogador procura quem está perto para conversar / entrar — Etapa 4)

func _npc(n: Dictionary) -> Node2D:
	var no := Node2D.new()
	no.position = Vector2(float(n.x), float(n.y))
	no.set_meta("npc", n)
	no.set_meta("oid", n.get("oid", ""))
	if n.get("door"):   # porta de prédio com interior: marcador discreto + nome; F (ou tocar) entra
		no.add_child(Mundo.casinha(Color8(0xff, 0xe9, 0xa8)))
		var r := Nome.criar(str(n.get("label")) if n.get("label") else "Entrada", 10)
		r.position = Vector2(0, -18)
		r.z_index = 10
		no.add_child(r)
	else:
		var c := Boneco.dados(str(n.get("cid", "")))
		if c.is_empty():
			return null
		var b := Boneco.new()
		b.name = "Boneco"
		b.montar(str(n.cid))
		no.add_child(b)
		if n.get("top"):   # guarda em cima de muro/torre: sempre por cima do prédio
			no.z_index = 1
		else:
			no.add_child(Mundo.corpo_pe(22, 12, 6))
		if not n.get("decor"):
			var nome := str(c.get("name", n.cid))
			if n.get("label"):
				nome = str(n.label) if n.get("soLabel") else "%s\n%s" % [c.get("name", ""), n.label]
			var r := Nome.criar(nome, 11)
			r.position = Vector2(0, -64)
			r.z_index = 10
			no.add_child(r)
	npcs.append(no)
	no.tree_exiting.connect(func(): npcs.erase(no))
	return no

# corpo parado no pé (largura × altura, centrado acima do pé `acima` pixels): ninguém atravessa
static func corpo_pe(w: float, h: float, acima: float) -> StaticBody2D:
	var corpo := StaticBody2D.new()
	var f := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(w, h)
	f.shape = s
	f.position = Vector2(0, -acima)
	corpo.add_child(f)
	return corpo

# casinha desenhada (o "⌂" do HTML, sem depender de fonte com esse sinal)
static func casinha(cor: Color) -> Node2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(-6, -7), Vector2(0, -12), Vector2(6, -7), Vector2(6, 0)])
	p.color = cor
	var l := Line2D.new()
	l.points = PackedVector2Array([Vector2(-6, 0), Vector2(-6, -7), Vector2(0, -12), Vector2(6, -7), Vector2(6, 0), Vector2(-6, 0)])
	l.width = 2
	l.default_color = Color8(0x2a, 0x16, 0x0b)
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.show_behind_parent = true
	p.add_child(l)
	p.z_index = 10
	return p
