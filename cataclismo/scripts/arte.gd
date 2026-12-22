class_name Arte
extends RefCounted
## Oficina de arte: gera por código todas as texturas e malhas do jogo.
## Tudo fica guardado em cache estático (gera uma vez só).

static var _c := {}
## Celular: gráficos leves e controles de toque (LEVE=1 e TOQUE=1 imitam no computador).
static var leve := OS.has_feature("mobile") or OS.get_environment("LEVE") != ""
static var toque := OS.has_feature("mobile") or OS.get_environment("TOQUE") != ""


static func ruido() -> ImageTexture:
	if not _c.has("ruido"):
		var n := FastNoiseLite.new()
		n.seed = 11
		n.frequency = 0.016
		n.fractal_octaves = 4
		var im := n.get_seamless_image(256, 256)
		im.generate_mipmaps()
		_c.ruido = ImageTexture.create_from_image(im)
	return _c.ruido


static func shader(nome: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nome)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func com_ruido(nome: String, params := {}) -> ShaderMaterial:
	var m := shader(nome, params)
	m.set_shader_parameter("ruido", ruido())
	return m


## Ramalhete de folhas com transparência (R = brilho da folha).
static func tex_folhas() -> ImageTexture:
	if _c.has("folhas"):
		return _c.folhas
	var t := 96
	var im := Image.create(t, t, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.5, 0.5, 0.5, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 26:
		var a := rng.randf() * TAU
		var c := Vector2(t, t) * 0.5 + Vector2.from_angle(a) * sqrt(rng.randf()) * t * 0.35
		var d := Vector2.from_angle(a + rng.randf_range(-0.7, 0.7))
		var comp := t * rng.randf_range(0.1, 0.14)
		var br := rng.randf_range(0.35, 1.0)
		for y in range(maxi(0, int(c.y - comp)), mini(t, int(c.y + comp) + 1)):
			for x in range(maxi(0, int(c.x - comp)), mini(t, int(c.x + comp) + 1)):
				var p := Vector2(x, y) - c
				var u := p.dot(d) / comp
				var v := p.dot(d.orthogonal()) / comp
				if absf(v) < 0.5 * (1.0 - u * u):
					im.set_pixel(x, y, Color(br * (0.75 if absf(v) < 0.06 else 1.0), 0, 0, 1))
	im.generate_mipmaps()
	_c.folhas = ImageTexture.create_from_image(im)
	return _c.folhas


static func peca(malha: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, esc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = esc
	return mi


## Baforada de fumaça com borda irregular (em vez de bolinha lisa).
static func tex_fumaca() -> ImageTexture:
	if _c.has("fumaca"):
		return _c.fumaca
	var n := FastNoiseLite.new()
	n.frequency = 0.035
	n.fractal_octaves = 3
	var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var r := Vector2(x - 48, y - 48).length() / 48.0
			var v := n.get_noise_2d(x, y)
			var a := smoothstep(0.0, 0.22, 0.82 - r + v * 0.55)
			var b := clampf(0.85 + v * 0.5 - (y - 48) / 48.0 * 0.22, 0.0, 1.0)
			im.set_pixel(x, y, Color(b, b, b, a if r < 0.97 else 0.0))
	im.generate_mipmaps()
	_c.fumaca = ImageTexture.create_from_image(im)
	return _c.fumaca


static func tufo() -> ArrayMesh:
	if _c.has("tufo"):
		return _c.tufo
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in (5 if leve else 9):
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * rng.randf() * 0.26
		var lado := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.022, 0.036)
		var h := rng.randf_range(0.34, 0.68)
		var cai := Vector3(cos(a), 0, sin(a)) * h * rng.randf_range(0.15, 0.5)
		var m := o + cai * 0.3 + Vector3(0, h * 0.6, 0)
		var p := o + cai + Vector3(0, h, 0)
		if leve:   # celular: folha de um triângulo só, mais larga
			for v in [[o - lado * 1.9, 0.0], [o + lado * 1.9, 0.0], [p, 1.0]]:
				st.set_color(Color.WHITE)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0, v[1]))
				st.add_vertex(v[0])
			continue
		for v in [[o - lado, 0.0], [o + lado, 0.0], [m + lado * 0.8, 0.6], [o - lado, 0.0], [m + lado * 0.8, 0.6],
				[m - lado * 0.8, 0.6], [m - lado * 0.8, 0.6], [m + lado * 0.8, 0.6], [p, 1.0]]:
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	_c.tufo = st.commit()
	_c.tufo.surface_set_material(0, shader("grama", {"longe": 30.0 if leve else 52.0}))
	return _c.tufo
