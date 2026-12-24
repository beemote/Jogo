extends Node2D
class_name Mundo
# O MUNDO DO JOGO: monta os pedaços do mapa assado (comum/mapa.gd) em volta de um ponto (o jogador), como updateChunks/loadChunk do HTML.
# ELYNDRA 3D: aqui ficam as REGRAS do mundo em 2D (posição de cada peça, colisão, NPCs, pontos de coleta); o desenho é 3D:
#   • chão, água, morros, pontes, cercas e capim → cliente/mundo3d/terreno.gd
#   • árvores, casas, pedras… → um nó 2D sem desenho (dados da peça) + o modelo do Blender (Vista.peca)
#   • NPCs → Boneco + nome + corpo (StaticBody2D) no pé; portas de prédio = casinha + nome

const T := 32
var mapa: Mapa
var CH := 32
var raio := 2                  # pedaços em volta do centro (o HTML calcula pela tela; 2 = 5×5, como o HTML num celular deitado)
var por_quadro := 2            # quantos pedaços monta por quadro (sem travadas — como o HTML)
var centro := Vector2.ZERO     # o ponto que o mundo segue (o jogador)
var objetos: Node2D            # Y-sort: objetos do mapa + (depois) personagens
var _pedacos := {}             # "cx,cy" → { no, objetos: [] }
var _fila: Array = []
var _cat: Dictionary
var pecas: Node2D              # as peças do mapa (sem desenho: só os dados; o modelo 3D é da Vista)

func _ready() -> void:
	mapa = Mapa.new()
	CH = mapa.CH
	_cat = Dados.obter("assets_catalog")
	pecas = Node2D.new()
	pecas.name = "Pecas"
	add_child(pecas)
	objetos = Node2D.new()
	objetos.name = "Objetos"
	objetos.y_sort_enabled = true
	add_child(objetos)

# ---------------------------------------------------------------- seguir o centro
func _process(_d: float) -> void:
	atualizar()
	var n := por_quadro
	for k in _fila.slice(0, 3):   # as contas do pedaço rodam fora do fio principal; aqui só entra o que já está pronto
		var c: PackedStringArray = str(k).split(",")
		var d = mapa.pedaco(int(c[0]), int(c[1]))
		var aqui := int(c[0]) == floori(centro.x / T / CH) and int(c[1]) == floori(centro.y / T / CH)   # onde o herói pisa não espera
		if d == null or aqui or Vista.pedaco_pronto(k, d):
			_fila.erase(k)
			_montar(k)
			n -= 1
			if n <= 0 or Vista.pronto():
				break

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
	Vista.pedaco(k, d)
	_colisao(no, d)
	for p in d.props:
		var o := _objeto(p)
		if o:
			pecas.add_child(o)
			reg.objetos.append(o)
	for n in d.npcs:
		var o := _npc(n)
		if o:
			objetos.add_child(o)
			reg.objetos.append(o)
	_guardar_mapa(k, d)
	_foto_logo(k)

func _desmontar(k: String) -> void:
	var reg = _pedacos.get(k)
	if reg == null:
		return
	for o in reg.objetos:
		o.queue_free()
	reg.no.queue_free()
	Vista.tirar_pedaco(k)
	_pedacos.erase(k)

# ---------------------------------------------------------------- FOTO DO PEDAÇO PARA O MAPA (HTML 8.436, chunkFoto): quando o pedaço termina
# de carregar, uma câmera de cima (SubViewport que vê o MESMO mundo 3D, sem os personagens) fotografa o chão, as casas e as árvores dele.
# A foto fica guardada pequena (game.json → mapaMundo.foto.escala; 0,25 = 8 pontos por casa); o mapa M e o minimapa usam ela.
# À noite ou dentro de um prédio a foto espera.
var fotos := {}                # "cx,cy" → { x0, y0, n, tex (ou null), pts: [[x, y, tipo]] }  (em tiles)
var _foto_vp: SubViewport
var _foto_cam: Camera3D
var _foto_fila: Array = []
var _fotografando := false

static func foto_cfg() -> Dictionary:
	return Dados.obter("game").get("mapaMundo", {}).get("foto", {})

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
	if F.get("ativo", true) == false or not Vista.pronto() or (fotos.get(k, {}).get("tex") != null):
		return
	await get_tree().create_timer(float(F.get("esperaMs", 400)) / 1000.0).timeout
	if not k in _foto_fila:
		_foto_fila.append(k)
	_fotografar()

func _noite() -> bool:
	return is_instance_valid(Vista.jogo) and Vista.jogo.clima != null and Vista.jogo.clima.escuro > 0.05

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
			_foto_vp.world_3d = get_viewport().find_world_3d()
			_foto_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_foto_cam = Camera3D.new()
			_foto_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			_foto_cam.rotation_degrees = Vector3(-90, 0, 0)
			_foto_cam.cull_mask = 1   # (os personagens estão na camada 2)
			_foto_cam.far = 90
			var amb := Environment.new()
			amb.background_mode = Environment.BG_COLOR
			amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			amb.ambient_light_color = Color("e8ecf8")
			amb.ambient_light_energy = 0.7
			_foto_cam.environment = amb
			_foto_vp.add_child(_foto_cam)
			add_child(_foto_vp)
		_foto_vp.size = Vector2i(n, n)
		_foto_cam.size = CH
		_foto_cam.position = Vector3(f.x0 + CH / 2.0, 60, f.y0 + CH / 2.0)
		_foto_cam.make_current()
		Vista.foto(k, true)
		_foto_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		Vista.foto(k, false)
		if _pedacos.get(k) != reg or not fotos.has(k):
			continue
		var img := _foto_vp.get_texture().get_image()
		if img != null and not img.is_empty():
			fotos[k].tex = ImageTexture.create_from_image(img)
	_fotografando = false

# uma peça do mapa: o nó guarda os dados dela (a posição continua a da profundidade do HTML: dabs ?? (depth ?? y) + dz); o modelo é 3D
func _objeto(p: Dictionary) -> Node2D:
	var c = _cat.props.get(p.id)
	if c == null:
		return null
	var esc := float(p.get("s", c.get("scale", 1.0)) if p.get("s") != null else c.get("scale", 1.0))
	var prof := float(p.get("dabs")) if p.get("dabs") != null else float(p.get("depth", p.y) if p.get("depth") != null else p.y) + float(p.get("dz") if p.get("dz") != null else c.get("dz", 0) if c.get("dz") != null else 0)
	var no := Node2D.new()
	no.position = Vector2(float(p.x), prof)
	no.set_meta("oid", p.get("oid", ""))
	no.set_meta("peca", p.id)
	no.set_meta("pe_y", float(p.y))   # onde a peça encosta no chão
	no.set_meta("topo", float(p.y) - float(c.get("anchorY", 1.0)) * float(c.height) * esc)
	if c.get("luz") is Dictionary:   # poste, farol, tocha: a luz da noite (Vista acende)
		no.set_meta("luz", c.luz)
		no.set_meta("pe", float(p.y) - prof)
		luzes.append(no)
		no.tree_exiting.connect(func(): luzes.erase(no))
	var razao := esc / maxf(0.01, float(c.get("scale", 1.0) if c.get("scale") else 1.0))
	var corpo := forma_peca(str(p.id), razao)
	if corpo:
		corpo.position = Vector2(0, float(p.y) - prof)
		no.add_child(corpo)
	Vista.peca(no, str(p.id), Vector2(float(p.x), float(p.y)), razao)
	return no

# COLISÃO PELA FORMA DO MODELO 3D (dados/pegadas.json, medido em cada modelo por testes/pegadas.gd): círculos (tronco, poste, pedra) e
# retângulos (casa, muro, cerca). null = passa por cima (grama, flor, erva).
static var _pegadas: Dictionary = {}
static var _formas: Dictionary = {}
static func forma_peca(id: String, razao := 1.0) -> StaticBody2D:
	if _pegadas.is_empty():
		_pegadas = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pegadas.json"))
	if not _pegadas.has(id):
		return null
	var chave := "%s*%.3f" % [id, razao]
	if not _formas.has(chave):   # as formas são compartilhadas por todas as peças iguais
		var l := []
		for c in _pegadas[id].get("c", []):
			var s := CircleShape2D.new()
			s.radius = float(c[2]) * T * razao
			l.append([s, Vector2(c[0], c[1]) * T * razao])
		for r in _pegadas[id].get("r", []):
			var s := RectangleShape2D.new()
			s.size = Vector2(maxf(4.0, (float(r[2]) - float(r[0])) * T * razao), maxf(4.0, (float(r[3]) - float(r[1])) * T * razao))
			l.append([s, Vector2(float(r[0]) + float(r[2]), float(r[1]) + float(r[3])) * .5 * T * razao])
		_formas[chave] = l
	var corpo := StaticBody2D.new()
	corpo.name = "Forma"
	corpo.collision_layer = CAMADA_MAPA
	corpo.collision_mask = 0
	for f in _formas[chave]:
		var k := corpo.create_shape_owner(corpo)
		corpo.shape_owner_set_transform(k, Transform2D(0, f[1]))
		corpo.shape_owner_add_shape(k, f[0])
	return corpo

var luzes: Array = []  # objetos com luz que estão no mapa agora

# ---------------------------------------------------------------- colisão a pé (COL do mapa assado = a camada Collision do HTML)
# uma TileMapLayer invisível por pedaço com um ladrilho "parede" de 32×32: o CharacterBody2D do herói bate sozinho (física do Godot)
var _tileset_col: TileSet
const CAMADA_MAPA := 1          # camada de física das paredes do mapa e das salas (o herói procura nela)

func _colisao(no: Node2D, d: Dictionary) -> void:
	var col: PackedByteArray = d.CB if d.get("CB", PackedByteArray()).size() else d.COL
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
	var corpo := o.get_node_or_null("Forma") as StaticBody2D
	if corpo:
		corpo.collision_layer = CAMADA_MAPA if on else 0

# ---------------------------------------------------------------- NPCs (spawnNpc do HTML)
var npcs: Array = []   # NPCs e portas montados agora (o jogador procura quem está perto para conversar / entrar — Etapa 4)

func _npc(n: Dictionary) -> Node2D:
	var no := Node2D.new()
	no.position = Vector2(float(n.x), float(n.y))
	no.set_meta("npc", n)
	no.set_meta("oid", n.get("oid", ""))
	if n.get("door"):   # porta de prédio com interior: marcador discreto + nome; F (ou tocar) entra
		no.set_meta("alto3d", 2.1)   # em cima da porta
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
		if n.get("top"):   # guarda em cima do muro
			b.sobe = 3.0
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
