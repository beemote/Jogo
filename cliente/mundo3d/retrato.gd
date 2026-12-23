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

static func enquadrar(v: SubViewport, a: Ator3D, rosto := false) -> void:   # corpo inteiro (ou só o rosto)
	var c: Camera3D = v.get_node("Cam")
	c.current = true
	var h := a.alt
	c.size = h * 0.62 if rosto else h * 1.28
	var alvo := Vector3(0, h * 0.74 if rosto else h * 0.5, 0)
	c.transform = Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3.ZERO)
	c.position = alvo + c.basis.z * 12.0 + (Vector3(0, 0, 0) if rosto else Vector3(0, 0, 0))
