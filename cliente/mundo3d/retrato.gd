extends RefCounted
class_name Retrato3D
# VISOR DE UM PERSONAGEM nas janelas (escolha do herói, equipamento, bestiário, rosto do painel): um SubViewport com luz e câmera próprias.

static func visor(tam: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = tam
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_2X
	v.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("c8d4f0")
	e.environment.ambient_light_energy = 0.62
	v.add_child(e)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-42, -32, 0)
	s.light_color = Color("fff0d8")
	s.light_energy = 0.95
	v.add_child(s)
	var c := Camera3D.new()
	c.name = "Cam"
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(c)
	return v

# FOTO de um personagem (rosto do painel, bestiário): a textura já vem na hora (transparente) e recebe a foto uns quadros depois; fica guardada
static var _fotos := {}
static func foto(id: String, rosto := false, lado := 96) -> ImageTexture:
	var k := "%s|%s|%d" % [id, rosto, lado]
	if _fotos.has(k):
		return _fotos[k]
	if not Boneco.existe(id):
		return null
	var t := ImageTexture.create_from_image(Image.create(lado, lado, false, Image.FORMAT_RGBA8))
	_fotos[k] = t
	_fila.append([t, id, rosto, lado])
	if not _tirando:
		_tirar()
	return t

static var _fila: Array = []   # uma foto por vez, para não pesar
static var _tirando := false
static func _tirar() -> void:
	var arv := Engine.get_main_loop() as SceneTree
	if arv == null or DisplayServer.get_name() == "headless":
		_fila.clear()
		return
	_tirando = true
	await arv.process_frame
	while _fila.size():
		var p: Array = _fila.pop_front()
		var v := visor(Vector2i(p[3], p[3]))
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		arv.root.add_child(v)
		var a := Ator3D.new()
		v.add_child(a)
		a.montar(p[1])
		a.tocar("idle")
		a.rotation.y = 0.0 if p[2] else 0.5
		enquadrar(v, a, p[2])
		if not p[2]:
			(v.get_node("Cam") as Camera3D).size = maxf(a.alt * 1.2, minf(a.raio * 2.4, a.alt * 1.7))
		await arv.process_frame
		if p[2] and a.esq and a.esq.find_bone("cabeca") >= 0:   # rosto: a câmera vai atrás da cabeça
			var c: Camera3D = v.get_node("Cam")
			c.size = clampf(a.alt * 0.23, 0.34, 1.3)
			c.position = a.osso("cabeca") + Vector3(0, c.size * 0.2, 0) + c.basis.z * 12.0
			a.rotation.y = 0.3
			await arv.process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		if im and not im.is_empty():
			im.convert(Image.FORMAT_RGBA8)
			(p[0] as ImageTexture).update(im)
		v.queue_free()
	_tirando = false

static func enquadrar(v: SubViewport, a: Ator3D, rosto := false) -> void:   # corpo inteiro (ou só o rosto)
	var c: Camera3D = v.get_node("Cam")
	c.current = true
	var h := a.alt
	c.size = h * 0.62 if rosto else h * 1.28
	var alvo := Vector3(0, h * 0.74 if rosto else h * 0.5, 0)
	c.transform = Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3.ZERO)
	c.position = alvo + c.basis.z * 12.0 + (Vector3(0, 0, 0) if rosto else Vector3(0, 0, 0))
