class_name Efeitos extends Node3D
## Luz, energia, faíscas, fumaça e pedras das magias. Malhas feitas no Blender (efeitos.glb).
const RU := preload("res://texturas/ruido.png")
const EN := preload("res://shaders/energia.gdshader")
const MODO := {"corte": 0, "giro": 1, "anel": 1, "onda": 1, "coluna": 2, "redemoinho": 2, "cupula": 3, "esfera": 3, "disco": 4, "cone": 5, "faixa": 1, "espiral": 1, "chama": 2, "asa": 1}
var _quad := {}
var _solidos := {}

func en(malha: String, el: String, p: Vector3, esc: Vector3, dur: float, o := {}) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = Pecas.efeito(malha); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = EN; m.set_shader_parameter("ruido", RU); m.set_shader_parameter("cor", Dados.EL[el][0]); m.set_shader_parameter("miolo", Dados.EL[el][1]); m.set_shader_parameter("modo", o.get("modo", MODO[malha]))
	m.set_shader_parameter("forca", o.get("forca", 1.3)); m.set_shader_parameter("rapidez", o.get("rapidez", 1.0)); m.set_shader_parameter("rep", o.get("rep", Vector2(3, 1)))
	i.material_override = m; (o.get("pai", self) as Node3D).add_child(i); i.position = p; i.rotation = o.get("rot", Vector3.ZERO)
	var a: Vector3 = esc * float(o.get("de", 1.0)); i.scale = a
	if dur > 0:
		var t := i.create_tween().set_parallel(); t.tween_method(func(v): m.set_shader_parameter("prog", v), 0.0, 1.0, dur); t.tween_property(i, "scale", esc, dur * 0.7).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		if o.has("gira"): t.tween_property(i, "rotation:y", i.rotation.y + o.gira, dur)
		if o.has("sobe"): t.tween_property(i, "position:y", p.y + o.sobe, dur)
		t.chain().tween_callback(i.queue_free)
	else: m.set_shader_parameter("prog", 0.4)
	return i

func mat_solido(el: String, br := 0.6, escuro := false) -> StandardMaterial3D:
	var k := "%s%s%s" % [el, br, escuro]
	if not _solidos.has(k):
		var m := StandardMaterial3D.new(); var c: Color = {"terra": Color("8a7258"), "fogo": Color("5a3428"), "vida": Color("6a4a2c"), "gelo": Color("9fdcff"), "luz": Color("ffe9a0")}.get(el, Dados.EL[el][0])
		m.albedo_color = c; m.emission_enabled = true; m.emission = Dados.EL[el][0]; m.emission_energy_multiplier = br; m.roughness = 0.5; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _solidos[k] = m
	return _solidos[k]
func solido(malha: String, el: String, p: Vector3, esc: float, dur: float, o := {}) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = Pecas.efeito(malha); i.material_override = mat_solido(el, o.get("br", 0.6)); (o.get("pai", self) as Node3D).add_child(i); i.position = p; i.rotation = o.get("rot", Vector3(0, randf() * TAU, 0)); i.scale = Vector3.ONE * esc
	if dur > 0:
		var t := i.create_tween()
		if o.get("brota", false): i.scale = Vector3(esc, 0.02, esc); t.tween_property(i, "scale", Vector3.ONE * esc, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if o.has("cai"): i.position = p + o.cai; t.tween_property(i, "position", p, o.get("queda", 0.25)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(dur); t.tween_property(i, "scale", Vector3(esc * 0.7, 0.01, esc * 0.7), 0.3); t.tween_callback(i.queue_free)
	return i

func _qm(fumaca: bool, tam: float) -> QuadMesh:
	var k := "%s%.2f" % [fumaca, tam]
	if not _quad.has(k):
		var q := QuadMesh.new(); q.size = Vector2(tam, tam); var m := ShaderMaterial.new(); m.shader = load("res://shaders/fumaca.gdshader" if fumaca else "res://shaders/particula.gdshader"); q.material = m; _quad[k] = q
	return _quad[k]
func faiscas(p: Vector3, cor: Color, n: int, vel: float, dur: float, tam := 0.3, o := {}) -> CPUParticles3D:
	var c := CPUParticles3D.new(); c.mesh = _qm(o.get("fumaca", false), snappedf(tam, 0.05)); c.amount = maxi(1, n); c.one_shot = not o.get("laco", false); c.explosiveness = o.get("junto", 0.92); c.lifetime = dur; c.lifetime_randomness = 0.4
	c.direction = o.get("dir", Vector3.UP); c.spread = o.get("abre", 75.0); c.initial_velocity_min = vel * 0.35; c.initial_velocity_max = vel; c.gravity = Vector3(0, o.get("grav", -6.0), 0); c.damping_min = o.get("freio", 1.0); c.damping_max = o.get("freio", 1.0) * 1.5; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = o.get("raio", 0.15); c.scale_amount_min = 0.5; c.scale_amount_max = 1.2; c.color = cor
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.0 if o.get("fumaca", false) else 1.0)); g.add_point(0.15, Color(1, 1, 1, o.get("alfa", 1.0))); g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0)); c.color_ramp = g
	var cu := Curve.new(); cu.max_value = 2.0; cu.add_point(Vector2(0, o.get("t0", 1.0))); cu.add_point(Vector2(1, o.get("t1", 0.2))); c.scale_amount_curve = cu
	(o.get("pai", self) as Node3D).add_child(c); c.position = p; c.emitting = true
	if c.one_shot: get_tree().create_timer(dur * 1.5 + 0.1).timeout.connect(func(): if is_instance_valid(c): c.queue_free())
	return c
func poeira(p: Vector3, n := 8, e := 1.0, cor := Color("b8a184")) -> void: faiscas(p + Vector3(0, 0.15, 0), cor, n, 2.6 * e, 0.8, 0.9 * e, {"fumaca": true, "abre": 85.0, "grav": 0.4, "freio": 3.0, "t0": 0.5, "t1": 1.6, "alfa": 0.42, "raio": 0.35 * e})
func luz(p: Vector3, el: String, alc: float, forca: float, dur: float) -> void:
	var l := OmniLight3D.new(); l.light_color = Dados.EL[el][0]; l.omni_range = alc; l.light_energy = forca; l.position = p; add_child(l); var t := l.create_tween(); t.tween_property(l, "light_energy", 0.0, dur); t.tween_callback(l.queue_free)

func relampago(a: Vector3, b: Vector3, el := "raio", larg := 0.16, dur := 0.22) -> void:
	for v in 2:
		var pts := [a]; var n := maxi(4, int(a.distance_to(b) / 0.8))
		for k in range(1, n): pts.append(a.lerp(b, float(k) / n) + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * (0.42 if v == 0 else 0.7))
		pts.append(b); var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var cam := get_viewport().get_camera_3d()
		for k in pts.size():
			var d: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized(); var s: Vector3 = d.cross(cam.global_position - pts[k]).normalized() * larg * (1.0 if v == 0 else 0.45)
			for q in [0.0, 1.0]: im.surface_set_uv(Vector2(float(k) / pts.size(), q)); im.surface_set_normal(Vector3.UP); im.surface_add_vertex(pts[k] + s * (q * 2 - 1))
		im.surface_end(); var i := MeshInstance3D.new(); i.mesh = im; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = EN; m.set_shader_parameter("ruido", RU); m.set_shader_parameter("cor", Dados.EL[el][0]); m.set_shader_parameter("miolo", Color.WHITE); m.set_shader_parameter("modo", 1); m.set_shader_parameter("forca", 2.6); i.material_override = m; add_child(i)
		var t := i.create_tween(); t.tween_method(func(x): m.set_shader_parameter("prog", x), 0.2, 1.0, dur); t.tween_callback(i.queue_free)

func aviso(p: Vector3, r: float, dur: float, cone := 0.0, yaw := 0.0, cor := Color("ff3a24")) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = Pecas.efeito("cone" if cone > 0 else "disco"); var m := ShaderMaterial.new(); m.shader = load("res://shaders/aviso.gdshader"); m.render_priority = -1; m.set_shader_parameter("cor", cor); i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
	i.position = p + Vector3(0, 0.12, 0); i.rotation.y = yaw; i.scale = Vector3(r * (cone / 35.0 if cone > 0 else 1.0), 1, r)
	if dur > 0: var t := i.create_tween(); t.tween_method(func(v): m.set_shader_parameter("prog", v), 0.0, 1.0, dur); t.tween_callback(i.queue_free)
	return i

# ------------------------------------------------------------ receitas prontas
func corte(a: Node3D, h: Dictionary) -> void:
	var e: float = h.alc; var el: String = h.el; var y := a.rotation.y
	if h.get("fx", "") == "cone":
		var c := en("cone", el, a.position + Vector3(0, 0.7, 0), Vector3(e * h.ang / 35.0, 1, e), 0.55, {"rot": Vector3(0, y, 0), "forca": 1.8, "rep": Vector2(2, 2)}); c.position.y += 0
		var f := Vector3(sin(y), 0.05, cos(y)); faiscas(a.position + Vector3(0, 1.0, 0) + f * 0.8, Dados.EL[el][0], 46, e * 2.4, 0.5, 0.75, {"dir": f, "abre": h.ang * 0.8, "grav": 1.5, "freio": 3.0, "t0": 0.5, "t1": 1.4}); luz(a.position + f * 2 + Vector3(0, 1.5, 0), el, 8, 3, 0.4); return
	if h.ang < 25:
		var f := Vector3(sin(y), 0, cos(y)); en("cone", el, a.position + Vector3(0, 1.0, 0), Vector3(e * 0.32, 1, e), 0.3, {"rot": Vector3(0, y, 0), "forca": 2.4}); faiscas(a.position + f * e * 0.7 + Vector3(0, 1, 0), Dados.EL[el][1], 10, 7, 0.25, 0.2, {"dir": f, "abre": 12.0, "grav": 0.0}); return
	en("corte", el, a.position + Vector3(0, 0.95, 0), Vector3(e, e * 0.7, e), 0.32, {"rot": Vector3(randf_range(-0.15, 0.15), y, randf_range(-0.35, 0.35)), "forca": 2.4}); if h.n == "Cortes Gêmeos" or h.n == "Sentença": en("corte", el, a.position + Vector3(0, 1.1, 0), Vector3(-e, e * 0.7, e), 0.42, {"rot": Vector3(0, y, 0.5), "forca": 2.4})
	if el == "sangue" or el == "veneno": faiscas(a.position + Vector3(sin(y), 0.9, cos(y)) * e * 0.5, Dados.EL[el][0], 14, 5, 0.5, 0.22)
func volta(p: Vector3, r: float, el: String) -> void:
	en("giro", el, p + Vector3(0, 0.8, 0), Vector3(r, 1, r), 0.42, {"forca": 1.9, "de": 0.5, "gira": -5.0}); en("anel", el, p + Vector3(0, 0.15, 0), Vector3(r, 1, r), 0.5, {"de": 0.2, "forca": 1.2}); poeira(p, 7, 0.8)
func estouro(p: Vector3, r: float, el: String, grande := false) -> void:
	en("anel", el, p + Vector3(0, 0.12, 0), Vector3(r, 1, r) * 1.15, 0.5, {"de": 0.15, "forca": 1.7}); en("onda", el, p, Vector3(r, r * 0.7, r), 0.42, {"de": 0.2, "forca": 1.5}); faiscas(p + Vector3(0, 0.4, 0), Dados.EL[el][0], int(14 + 6 * r), 3.0 + r * 2.0, 0.6, 0.35)
	if r > 1.8: en("cupula", el, p, Vector3(r, r * 0.8, r) * 0.9, 0.3, {"de": 0.3, "forca": 1.3}); poeira(p, 6 + int(r * 2), r * 0.35)
	luz(p + Vector3(0, 1.4, 0), el, r * 3.0 + 3, 4.0 if grande else 2.5, 0.35)
func cura(p: Vector3, r := 1.2) -> void:
	en("coluna", "vida", p, Vector3(r, 2.6, r), 0.9, {"forca": 0.9}); en("espiral", "vida", p, Vector3(r, 1.2, r), 0.9, {"forca": 1.5, "gira": 5.0}); faiscas(p + Vector3(0, 0.3, 0), Dados.EL.vida[0], 16, 2.2, 1.1, 0.25, {"grav": 1.4, "abre": 25.0, "raio": r * 0.7, "junto": 0.3})
func chegada(p: Vector3, el: String) -> void: en("coluna", el, p, Vector3(0.8, 3.2, 0.8), 0.4, {"forca": 1.6}); en("anel", el, p + Vector3(0, 0.1, 0), Vector3(1.7, 1, 1.7), 0.4, {"de": 0.2}); faiscas(p + Vector3(0, 0.9, 0), Dados.EL[el][0], 16, 4, 0.45, 0.25, {"grav": 0.0, "abre": 180.0})
func aura(a: Node3D, el: String) -> void: en("coluna", el, Vector3.ZERO, Vector3(0.95, 2.4, 0.95), 0.8, {"pai": a, "forca": 1.1}); en("anel", el, Vector3(0, 0.1, 0), Vector3(1.8, 1, 1.8), 0.6, {"pai": a, "de": 0.2, "forca": 1.7}); en("espiral", el, Vector3.ZERO, Vector3(0.9, 1.1, 0.9), 0.8, {"pai": a, "gira": 6.0, "forca": 1.4})
func area(p: Vector3, h: Dictionary) -> void:
	var r: float = h.r; var el: String = h.el; var g: bool = h.get("grande", false)
	match h.get("fx", ""):
		"espada", "meteoro": pass
		"raio": relampago(p + Vector3(randf_range(-2, 2), 13, randf_range(-2, 2)), p, el, 0.34 if r > 2 else 0.2, 0.3); if r > 2: relampago(p + Vector3(2, 13, 1), p, el, 0.2, 0.36)
		"espinhos":
			for k in int(r * (4.0 if g else 3.0)): var a := randf() * TAU; var d := sqrt(randf()) * r * 0.9; solido("espinho", "gelo", p + Vector3(cos(a) * d, -0.1, sin(a) * d), randf_range(0.5, 1.0) * (1.25 if g else 0.85), 1.3, {"brota": true, "br": 0.35})
		"raizes": solido("raizes", "vida", p - Vector3(0, 0.1, 0), r * 0.8, 1.6, {"brota": true, "br": 0.05}); if g: for k in 5: solido("raizes", "vida", p + Vector3(cos(k * 1.26), 0, sin(k * 1.26)) * r * 0.65, r * 0.4, 1.5, {"brota": true, "br": 0.05})
	estouro(p, r, el, r > 3)
	if el == "terra":
		for k in 7: var a := k * TAU / 7; solido("placa", "terra", p + Vector3(cos(a), -0.05, sin(a)) * r * 0.62, r * 0.32, 1.0, {"brota": true, "br": 0.0, "rot": Vector3(0, -a + PI / 2, 0)})
	if el == "fogo": faiscas(p + Vector3(0, 0.3, 0), Dados.EL.fogo[0], 26, 5, 0.8, 0.9, {"grav": 2.0, "raio": r * 0.4, "t0": 1.0, "t1": 0.1}); faiscas(p + Vector3(0, 0.6, 0), Color("4a3a34"), 9, 3, 1.4, 1.5, {"fumaca": true, "grav": 1.5, "alfa": 0.5, "raio": r * 0.4, "t1": 1.8})
func proj(h: Dictionary) -> Node3D:
	var n := Node3D.new(); add_child(n); var el: String = h.el; var c: Color = Dados.EL[el][0]; var g := 1.6 if h.get("grande", false) else 1.0
	match h.get("fx", ""):
		"flecha": var f := Pecas.inst("arma_flecha"); f.rotation.x = PI / 2; f.position.z = -0.4; f.scale = Vector3.ONE * 1.25 * g; n.add_child(f); if g > 1: en("esfera", el, Vector3.ZERO, Vector3(0.45, 0.45, 0.9), 0, {"pai": n, "forca": 1.6})
		"faca": var f := Pecas.inst("arma_faca"); f.rotation.x = PI / 2; f.scale = Vector3.ONE * 1.4; n.add_child(f)
		"lasca": solido("lasca", el, Vector3.ZERO, 1.25, 0, {"pai": n, "rot": Vector3.ZERO, "br": 0.7})
		"folha": solido("folha", el, Vector3.ZERO, 1.5, 0, {"pai": n, "rot": Vector3.ZERO, "br": 0.9})
		"pedras": pass
		"fenix":
			for s in [-1, 1]: var a := en("asa", el, Vector3(0, -1.1, 0), Vector3(s * 1.15, 1.1, 1.0), 0, {"pai": n, "forca": 2.4, "rep": Vector2(2, 2)}); a.rotation = Vector3(0.5, 0, 0); var t := a.create_tween().set_loops(); t.tween_property(a, "rotation:z", s * 0.4, 0.22); t.tween_property(a, "rotation:z", -s * 0.25, 0.22)
			en("esfera", el, Vector3.ZERO, Vector3(0.4, 0.4, 0.95), 0, {"pai": n, "forca": 2.4})
		_:
			var r := 0.62 if h.get("tam", 0.4) > 1 else 0.3; en("esfera", el, Vector3.ZERO, Vector3.ONE * r, 0, {"pai": n, "forca": 2.6, "rapidez": 2.0}); if el == "fogo": solido("rochedo", el, Vector3.ZERO, 0.32, 0, {"pai": n, "br": 1.4})
	faiscas(Vector3.ZERO, c, 22, 0.7, 0.42, 0.55 if h.get("fx", "") in ["bola", "fenix", "orbe"] else 0.25, {"pai": n, "laco": true, "junto": 0.0, "grav": 0.0, "abre": 180.0, "t0": 1.0, "t1": 0.1}).local_coords = false
	return n
