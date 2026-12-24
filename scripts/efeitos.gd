class_name Efeitos extends Node3D
## Luz, energia, faíscas, fumaça e pedras das magias. Malhas feitas no Blender (efeitos.glb).
const RU := preload("res://texturas/ruido_liso.png")
const EN := preload("res://shaders/energia.gdshader")
const MODO := {"corte": 0, "giro": 1, "anel": 1, "onda": 1, "coluna": 2, "redemoinho": 2, "cupula": 3, "esfera": 3, "disco": 4, "cone": 5, "faixa": 1, "espiral": 1, "chama": 2, "asa": 1}
var _quad := {}
var _solidos := {}

func en(malha: String, el: String, p: Vector3, esc: Vector3, dur: float, o := {}) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = Pecas.efeito(malha); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = EN; m.set_shader_parameter("ruido", RU); m.set_shader_parameter("cor", Dados.EL[el][0] if el != "aco" else Color("6f8fc4")); m.set_shader_parameter("miolo", Dados.EL[el][1] if el != "aco" else Color("dfeaff")); m.set_shader_parameter("modo", o.get("modo", MODO[malha]))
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

func mat_solido(el: String, br := 0.6, _x := false) -> ShaderMaterial:   ## pedra com fendas acesas (fogo, terra) ou cristal com luz por dentro
	var k := "%s%s" % [el, br]
	if not _solidos.has(k):
		var m := _pinta("solido", Dados.EL[el][0], Dados.EL[el][1]); m.set_shader_parameter("fenda", FENDA); m.set_shader_parameter("brilho", br); m.set_shader_parameter("cristal", 0.0 if el in ["fogo", "terra", "vida", "sombra"] else 1.0)
		m.set_shader_parameter("base", {"terra": Color("6a5f55"), "fogo": Color("332a2a"), "vida": Color("5a432c"), "sombra": Color("3a2a4a"), "aco": Color("9aa4b4")}.get(el, Dados.EL[el][0].darkened(0.35))); _solidos[k] = m
	return _solidos[k]
func solido(malha: String, el: String, p: Vector3, esc: float, dur: float, o := {}) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = Pecas.efeito(malha); i.material_override = mat_solido(el, o.get("br", 0.6)); (o.get("pai", self) as Node3D).add_child(i); i.position = p; i.rotation = o.get("rot", Vector3(0, randf() * TAU, 0)); i.scale = Vector3.ONE * esc
	if dur > 0:
		var t := i.create_tween()
		if o.get("brota", false): i.scale = Vector3(esc, 0.02, esc); t.tween_property(i, "scale", Vector3.ONE * esc, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if o.has("cai"): i.position = p + o.cai; t.tween_property(i, "position", p, o.get("queda", 0.25)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(dur); t.tween_property(i, "scale", Vector3(esc * 0.7, 0.01, esc * 0.7), 0.3); t.tween_callback(i.queue_free)
	return i

const FENDA := preload("res://texturas/racha.png")
const FENDA_L := preload("res://texturas/racha_linha.png")
const PAPEL := {"chama": "chama", "fagulha": "fagulha", "fumaca": "fumaca"}
static func _pinta(sh: String, cor: Color, miolo: Color) -> ShaderMaterial:
	if cor == Dados.EL.aco[0]: cor = Color("6f8fc4"); miolo = Color("dfeaff")
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % sh); m.set_shader_parameter("ruido", RU); m.set_shader_parameter("cor", cor); m.set_shader_parameter("miolo", miolo); return m   # aço usa um azul mais fundo, para o corte ter volume
func _qm(tipo: String, tam: float, cor: Color) -> QuadMesh:
	var k := "%s%.2f%s" % [tipo, tam, "" if tipo == "fumaca" else cor.to_html()]
	if not _quad.has(k):
		var q := QuadMesh.new(); q.size = Vector2(tam * 0.16, tam * 1.9) if tipo == "fagulha" else Vector2(tam, tam); q.material = _pinta(tipo, cor, _miolo(cor)); _quad[k] = q
	return _quad[k]
func _miolo(c: Color) -> Color:
	for e in Dados.EL: if Dados.EL[e][0] == c: return Dados.EL[e][1]
	return c.lerp(Color.WHITE, 0.75)
func quanto(n: float) -> int: return maxi(1, int(n * float(Jogo.opcoes.get("efeitos", 1.0))))
## partículas: "fumaca" pede fumaça; pequenas viram fagulhas riscadas; grandes, línguas de fogo
func faiscas(p: Vector3, cor: Color, n: int, vel: float, dur: float, tam := 0.3, o := {}) -> CPUParticles3D:
	var tipo: String = "fumaca" if o.get("fumaca", false) else o.get("tipo", "fagulha" if tam < 0.4 else "chama")
	var c := CPUParticles3D.new(); c.mesh = _qm(tipo, snappedf(tam, 0.05), cor); c.amount = quanto(n); c.one_shot = not o.get("laco", false); c.explosiveness = o.get("junto", 0.92); c.lifetime = dur; c.lifetime_randomness = 0.4; c.particle_flag_align_y = tipo == "fagulha"; c.anim_offset_min = 0.0; c.anim_offset_max = 1.0
	c.direction = o.get("dir", Vector3.UP); c.spread = o.get("abre", 75.0); c.initial_velocity_min = vel * 0.35; c.initial_velocity_max = vel; c.gravity = Vector3(0, o.get("grav", -6.0), 0); c.damping_min = o.get("freio", 1.0); c.damping_max = o.get("freio", 1.0) * 1.5; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = o.get("raio", 0.15); c.scale_amount_min = 0.5; c.scale_amount_max = 1.2; c.color = cor if tipo == "fumaca" else Color.WHITE
	if tipo == "fumaca": var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.0)); g.add_point(0.15, Color(1, 1, 1, o.get("alfa", 1.0))); g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0)); c.color_ramp = g
	var cu := Curve.new(); cu.max_value = 3.0; cu.add_point(Vector2(0, o.get("t0", 1.0))); cu.add_point(Vector2(1, o.get("t1", 0.45))); c.scale_amount_curve = cu
	(o.get("pai", self) as Node3D).add_child(c); c.position = p; c.emitting = true
	if c.one_shot: get_tree().create_timer(dur * 1.5 + 0.1).timeout.connect(_solta.bind(c))
	return c
func _solta(n) -> void: if is_instance_valid(n): n.queue_free()
func poeira(p: Vector3, n := 8, e := 1.0, cor := Color("4a4038")) -> void: faiscas(p + Vector3(0, 0.15, 0), cor, n, 2.4 * e, 1.1, 1.5 * e, {"fumaca": true, "abre": 85.0, "grav": 0.35, "freio": 3.0, "t0": 0.45, "t1": 1.5, "alfa": 0.5, "raio": 0.35 * e})
func luz(p: Vector3, el: String, alc: float, forca: float, dur: float) -> void:
	var l := OmniLight3D.new(); l.light_color = Dados.EL[el][0]; l.omni_range = alc * 1.25; l.omni_attenuation = 1.2; l.light_energy = forca * 2.4; l.position = p; add_child(l); var t := l.create_tween(); t.tween_property(l, "light_energy", 0.0, dur * 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_callback(l.queue_free)
var _placa: QuadMesh
func estrela(p: Vector3, el: String, tam: float, dur := 0.26, pontas := 1.0) -> void:   ## clarão de impacto
	if _placa == null: _placa = QuadMesh.new(); _placa.size = Vector2(2, 2)
	var i := MeshInstance3D.new(); i.mesh = _placa; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := _pinta("estrela", Dados.EL[el][0], Dados.EL[el][1]); m.set_shader_parameter("sem", randf()); m.set_shader_parameter("pontas", pontas); m.render_priority = 2; i.material_override = m; add_child(i); i.position = p; i.scale = Vector3.ONE * tam
	var t := i.create_tween(); t.tween_method(func(v): m.set_shader_parameter("prog", v), 0.0, 1.0, dur); t.tween_callback(i.queue_free)

# ------------------------------------------------------------ chão rachado e raio
var _marcas: Array = []
func _malha_chao(p: Vector3, r: float, yaw := 0.0, comp := 0.0) -> ArrayMesh:   ## tapete de pontos colado ao terreno (comp > 0: faixa a partir de p)
	var nx := 4 if comp > 0 else clampi(int(r * 2.2), 5, 14); var nz := clampi(int(comp * 1.1), 5, 26) if comp > 0 else nx
	var V := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array(); var f := Vector3(sin(yaw), 0, cos(yaw)); var s := Vector3(f.z, 0, -f.x); var M = get_parent().mundo
	for j in nz + 1: for i in nx + 1:
		var u := Vector2(float(i) / nx, float(j) / nz); var q := p + s * (u.x * 2 - 1) * r + f * (u.y * comp if comp > 0 else (u.y * 2 - 1) * r); q.y = M.chao(q.x, q.z) + 0.07; V.append(q); U.append(u)
	for j in nz: for i in nx: var k := j * (nx + 1) + i; I.append_array([k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func racha(p: Vector3, r: float, el: String, dura := 4.0, quente := 1.0, yaw := -1.0, comp := 0.0) -> void:
	_marcas = _marcas.filter(func(x): return is_instance_valid(x)); if _marcas.size() > (14 if Jogo.opcoes.get("efeitos", 1.0) > 0.7 else 7): _marcas.pop_front().queue_free()
	var i := MeshInstance3D.new(); i.mesh = _malha_chao(p, r, yaw if comp > 0 else randf() * TAU, comp); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := _pinta("racha", Dados.EL[el][0], Dados.EL[el][1]); m.render_priority = -1
	m.set_shader_parameter("fenda", FENDA_L if comp > 0 else FENDA); m.set_shader_parameter("linha", 1.0 if comp > 0 else 0.0); m.set_shader_parameter("comp", maxf(comp / (r * 8.0), 0.3)); m.set_shader_parameter("dura", dura); m.set_shader_parameter("quente", quente); i.material_override = m; add_child(i); _marcas.append(i)
	var t := i.create_tween(); t.tween_method(func(v): m.set_shader_parameter("idade", v), 0.0, dura, dura); t.tween_callback(i.queue_free)
static var _faixa: ArrayMesh
func feixe(a: Vector3, b: Vector3, el: String, larg: float) -> MeshInstance3D:   ## raio de a até b; quem chamou mexe em "b" e depois chama apaga()
	if _faixa == null:
		var V := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
		for j in 25: for x in [-1.0, 1.0]: V.append(Vector3(x, 0, j / 24.0)); U.append(Vector2(x * 0.5 + 0.5, j / 24.0))
		for j in 24: var k := j * 2; I.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = I; _faixa = ArrayMesh.new(); _faixa.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); _faixa.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 200, 4000))
	var i := MeshInstance3D.new(); i.mesh = _faixa; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := _pinta("feixe", Dados.EL[el][0], Dados.EL[el][1]); m.set_shader_parameter("fenda", FENDA_L); m.set_shader_parameter("a", a); m.set_shader_parameter("b", b); m.set_shader_parameter("larg", larg); m.render_priority = 1; i.material_override = m; i.set_meta("a", a); i.set_meta("b", b); i.set_meta("el", el); i.set_meta("larg", larg); add_child(i); return i
func estica(i: MeshInstance3D, b: Vector3) -> void: i.set_meta("b", b); (i.material_override as ShaderMaterial).set_shader_parameter("b", b)
func apaga(i: MeshInstance3D) -> void:   ## o raio afina, some e deixa o chão rachado, brasa e fumaça no caminho
	var a: Vector3 = i.get_meta("a"); var b: Vector3 = i.get_meta("b"); var el: String = i.get_meta("el"); var l: float = i.get_meta("larg"); var m: ShaderMaterial = i.material_override; var d := Vector3(b.x - a.x, 0, b.z - a.z); var y := atan2(d.x, d.z)
	var t := i.create_tween(); t.tween_interval(0.16); t.tween_method(func(v): m.set_shader_parameter("prog", v), 0.0, 1.0, 0.34); t.tween_callback(i.queue_free)
	racha(a, l * 1.5, el, 4.5, 1.0, y, d.length()); for k in 4: var q := a.lerp(b, (k + 0.6) / 4.0); faiscas(q, Dados.EL[el][0], 12, 6.0, 0.8, 0.3, {"raio": l * 1.4, "abre": 60.0, "dir": d.normalized() + Vector3.UP * 0.6}); poeira(q - Vector3(0, 0.8, 0), 3, 1.2)

# ------------------------------------------------------------ brasa no corpo
func brasa(a: Ator, el: String, dur: float, forca := 1.0, maos := false) -> void:   ## o corpo todo (atingido) ou só as mãos (preparando a magia)
	if not is_instance_valid(a.corpo): return
	var L: Array = a.corpo.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.is_visible_in_tree()); if L.is_empty(): return
	var m := _pinta("brasa", Dados.EL[el][0], Dados.EL[el][1]); m.set_shader_parameter("forca", 0.0); for x in L: x.material_overlay = m
	a.set_meta("brasa", m); var e: float = a.corpo.scale.x; var esq: Skeleton3D = null; var ossos := []
	if maos:
		var S := a.corpo.find_children("*", "Skeleton3D", true, false); if not S.is_empty(): esq = S[0]; for n in [["mao.L", "mao.R"], ["fi.L", "fi.R"]]: if ossos.is_empty() and esq.find_bone(n[0]) >= 0: ossos = [esq.find_bone(n[0]), esq.find_bone(n[1])]
		m.set_shader_parameter("raio", 0.62 * e)
	var t := a.create_tween(); var atu := func(v: float):
		if not is_instance_valid(a) or not is_instance_valid(a.corpo): return
		m.set_shader_parameter("forca", forca * minf(v * 6.0, 1.0) * (1.0 - smoothstep(0.55, 1.0, v)))
		if esq and is_instance_valid(esq) and ossos.size() == 2: for k in 2: m.set_shader_parameter("m%d" % k, esq.global_transform * esq.get_bone_global_pose(ossos[k]).origin)
	t.tween_method(atu, 0.0, 1.0, dur); t.tween_callback(func(): if a.has_meta("brasa") and a.get_meta("brasa") == m: for x in L: if is_instance_valid(x): x.material_overlay = null)
	if maos and esq and ossos.size() == 2 and el != "aco":
		for k in 2:
			var b := BoneAttachment3D.new(); esq.add_child(b); b.bone_name = esq.get_bone_name(ossos[k]); var f := faiscas(Vector3.ZERO, Dados.EL[el][0], 12, 1.0, 0.42, 0.55 * e, {"pai": b, "laco": true, "junto": 0.0, "grav": 3.0, "abre": 180.0, "raio": 0.10, "t0": 1.0, "t1": 0.5}); f.local_coords = false
			get_tree().create_timer(dur * 0.8).timeout.connect(_para.bind(f)); get_tree().create_timer(dur * 0.8 + 0.6).timeout.connect(_solta.bind(b))
func _para(f) -> void: if is_instance_valid(f): f.emitting = false
func _clarao_de(a, y: float, el: String, t: float) -> void: if is_instance_valid(a) and not a.morto: estrela(a.position + Vector3(0, y, 0), el, t, 0.22)
func canaliza(a: Ator, h: Dictionary, c: float) -> void:   ## tudo que acontece antes do golpe sair
	var el: String = h.el; brasa(a, el, c + 0.35, 1.25, true); if c < 0.3: return
	var e: float = a.corpo.scale.x if is_instance_valid(a.corpo) else 1.0; var y: float = a.alt_corpo * 0.95
	if a is Criatura and a.chefe != "" or h.get("r", 0) >= 3.5 or h.get("tam", 0) > 1:
		Som.toca("carga", 0.8, a.position)
		var g := en("esfera", el, Vector3(0, y, 0), Vector3.ONE * 0.35 * e, c, {"pai": a, "de": 4.0, "forca": 1.7}); g.material_override.render_priority = 1
		faiscas(Vector3(0, y, 0), Dados.EL[el][0], 20, 0.6, c, 0.3, {"pai": a, "junto": 0.1, "raio": 1.5 * e, "grav": 0.0}).radial_accel_min = -6.0 * e; poeira(a.position, 5, 0.9 * e)
		get_tree().create_timer(maxf(c - 0.10, 0.05)).timeout.connect(_clarao_de.bind(a, y, el, 1.3 * e))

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
		var f := Vector3(sin(y), 0.05, cos(y)); faiscas(a.position + Vector3(0, 1.0, 0) + f * 0.8, Dados.EL[el][0], 60, e * 2.8, 0.62, 1.1, {"dir": f, "abre": h.ang * 0.75, "grav": 1.0, "freio": 4.0, "junto": 0.55, "t0": 0.35, "t1": 1.7}); faiscas(a.position + Vector3(0, 1.0, 0) + f, Dados.EL[el][0], 26, e * 3.2, 0.55, 0.3, {"dir": f, "abre": h.ang * 0.8, "grav": -3.0, "junto": 0.6}); estrela(a.position + Vector3(0, 1.1, 0) + f * 0.9, el, 1.2, 0.3); racha(a.position + f * 0.8, e * 0.36, el, 2.8, 0.9, y, e * 0.95); luz(a.position + f * 2 + Vector3(0, 1.5, 0), el, 8, 3, 0.4); return
	if h.ang < 25:
		var f := Vector3(sin(y), 0, cos(y)); en("cone", el, a.position + Vector3(0, 1.0, 0), Vector3(e * 0.32, 1, e), 0.3, {"rot": Vector3(0, y, 0), "forca": 2.4}); faiscas(a.position + f * e * 0.7 + Vector3(0, 1, 0), Dados.EL[el][1], 10, 7, 0.25, 0.2, {"dir": f, "abre": 12.0, "grav": 0.0}); return
	var fr := a.position + Vector3(sin(y), 0, cos(y)) * e * 0.62 + Vector3(0, 0.95, 0); faiscas(fr, Dados.EL[el][0], 12, 7, 0.4, 0.25, {"abre": 70.0, "raio": e * 0.35, "grav": -4.0}); luz(fr, el, e * 2 + 2, 1.3, 0.22); if el in FOGOSO: faiscas(fr, Dados.EL[el][0], 9, 2.4, 0.45, 0.75, {"abre": 90.0, "raio": e * 0.4, "grav": 2.0})
	if e > 3.2: racha(a.position + Vector3(sin(y), 0, cos(y)) * 0.6, e * 0.30, el, 2.6, 0.9 if el != "aco" else 0.0, y, e * 0.95)
	en("corte", el, a.position + Vector3(0, 0.95, 0), Vector3(e, e * 0.7, e), 0.34, {"rot": Vector3(randf_range(-0.15, 0.15), y, randf_range(-0.35, 0.35)), "forca": 2.4}); if h.n == "Cortes Gêmeos" or h.n == "Sentença": en("corte", el, a.position + Vector3(0, 1.1, 0), Vector3(-e, e * 0.7, e), 0.42, {"rot": Vector3(0, y, 0.5), "forca": 2.4})
	if el == "sangue" or el == "veneno": faiscas(a.position + Vector3(sin(y), 0.9, cos(y)) * e * 0.5, Dados.EL[el][0], 14, 5, 0.5, 0.22)
const FOGOSO := ["fogo", "sangue", "sombra", "arcano", "veneno", "luz", "raio"]
func volta(p: Vector3, r: float, el: String) -> void:
	en("giro", el, p + Vector3(0, 0.8, 0), Vector3(r, 1, r), 0.42, {"forca": 0.9 if el == "aco" or r > 4 else 2.0, "de": 0.5, "gira": -5.0}); en("giro", el, p + Vector3(0, 0.35, 0), Vector3(r, 0.7, r) * 0.8, 0.5, {"forca": 0.5 if el == "aco" or r > 4 else 1.6, "de": 0.4, "gira": -7.0}); poeira(p, 6, 0.8); luz(p + Vector3(0, 1.2, 0), el, r * 2 + 3, 1.6, 0.3)
	faiscas(p + Vector3(0, 0.7, 0), Dados.EL[el][0], int(10 + 4 * r), 4.0 + r * 2.0, 0.45, 0.3, {"abre": 180.0, "raio": r * 0.5, "grav": -2.0})
	if el in FOGOSO: faiscas(p + Vector3(0, 0.6, 0), Dados.EL[el][0], int(6 + 3 * r), 3.0, 0.5, 0.9, {"abre": 180.0, "raio": r * 0.7, "grav": 2.0})
func estouro(p: Vector3, r: float, el: String, grande := false) -> void:
	var c: Color = Dados.EL[el][0]; var alto := p + Vector3(0, 0.35 + r * 0.16, 0)
	estrela(alto, el, 0.8 + r * 0.72, 0.22 + r * 0.015); luz(p + Vector3(0, 1.2 + r * 0.2, 0), el, r * 3.0 + 4, 4.0 if grande else 2.6, 0.38)
	en("onda", el, p, Vector3(r, r * 0.5, r), 0.34, {"de": 0.15, "forca": 0.5 if r > 3 else 1.0}); faiscas(alto, c, int(12 + 7 * r), 5.0 + r * 2.6, 0.55 + r * 0.04, 0.3 + r * 0.03, {"abre": 82.0, "grav": -9.0})
	if r > 1.2 and el != "aco": racha(p, r * 1.12, el, 3.2 + r * 0.35, 0.45 if el in ["vento", "vida"] else 1.0)
	if el in FOGOSO: faiscas(alto, c, int(8 + r * 5), 2.2 + r * 1.3, 0.55 + r * 0.05, 0.6 + r * 0.34, {"abre": 80.0, "grav": 2.2, "freio": 3.0, "raio": r * 0.28, "t0": 0.7, "t1": 1.0})
	elif el in ["gelo", "vento", "vida"]: faiscas(alto, c, int(5 + r * 3), 2.0 + r, 0.6, 0.5 + r * 0.25, {"abre": 85.0, "grav": 0.6, "freio": 3.0, "raio": r * 0.3, "t0": 0.6, "t1": 1.1})
	if r > 2.2 and el != "aco": Som.toca("impacto", clampf(r / 5.0, 0.45, 1.0), p)
	if r > 1.8:
		poeira(p, 5 + int(r * 2), r * 0.36, Color("3a3230") if el in ["fogo", "sangue", "sombra"] else Color("4a4440")); lascas(p, r, el)
		if grande: en("anel", el, p + Vector3(0, 0.12, 0), Vector3(r, 1, r) * 1.4, 0.5, {"de": 0.2, "forca": 1.0})
static var _lasca: Mesh
func lascas(p: Vector3, r: float, el: String) -> void:   ## pedaços de chão que voam e caem
	if _lasca == null: var b := BoxMesh.new(); b.size = Vector3(0.22, 0.13, 0.17); var m := StandardMaterial3D.new(); m.albedo_color = Color("3b3634"); m.roughness = 0.9; b.material = m; _lasca = b
	var c := CPUParticles3D.new(); c.mesh = _lasca; c.amount = quanto(6 + r * 3); c.one_shot = true; c.explosiveness = 1.0; c.lifetime = 1.0; c.direction = Vector3.UP; c.spread = 48; c.initial_velocity_min = 3.0 + r * 0.4; c.initial_velocity_max = 6.5 + r * 0.9; c.gravity = Vector3(0, -16, 0); c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = r * 0.45; c.scale_amount_min = 0.4; c.scale_amount_max = 1.5; c.particle_flag_rotate_y = true; c.angle_min = 0; c.angle_max = 360; c.angular_velocity_min = -400; c.angular_velocity_max = 400
	var cu := Curve.new(); cu.add_point(Vector2(0, 1)); cu.add_point(Vector2(0.75, 1)); cu.add_point(Vector2(1, 0)); c.scale_amount_curve = cu; add_child(c); c.position = p; c.emitting = true; get_tree().create_timer(1.3).timeout.connect(_solta.bind(c))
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
	if el == "fogo": faiscas(p + Vector3(0, 0.2, 0), Dados.EL.fogo[0], int(8 + r * 3), 1.2, 1.5, 0.75, {"grav": 1.4, "raio": r * 0.55, "junto": 0.3, "abre": 25.0, "t0": 1.0, "t1": 0.6}); faiscas(p + Vector3(0, 0.8, 0), Color("241e1e"), 8, 2.4, 1.9, 1.9, {"fumaca": true, "grav": 1.5, "alfa": 0.6, "raio": r * 0.4, "t0": 0.6, "t1": 1.8})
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
			var r := 0.62 if h.get("tam", 0.4) > 1 else 0.3; en("esfera", el, Vector3.ZERO, Vector3.ONE * r, 0, {"pai": n, "forca": 2.6, "rapidez": 2.0}); _nucleo(n, el, r * 2.6); if el == "fogo": solido("rochedo", el, Vector3.ZERO, 0.32, 0, {"pai": n, "br": 1.4})
	var mg: bool = h.get("fx", "") in ["bola", "fenix", "orbe"]; faiscas(Vector3.ZERO, c, 20, 0.7, 0.42, 0.8 if mg else 0.25, {"pai": n, "laco": true, "junto": 0.0, "grav": 0.0, "abre": 180.0, "t0": 1.0, "t1": 0.5}).local_coords = false
	if mg: faiscas(Vector3.ZERO, c, 10, 2.2, 0.5, 0.25, {"pai": n, "laco": true, "junto": 0.0, "grav": -2.0, "abre": 180.0}).local_coords = false; var l := OmniLight3D.new(); l.light_color = c; l.omni_range = 5.5; l.light_energy = 2.2; n.add_child(l)
	return n
func _nucleo(n: Node3D, el: String, tam: float) -> void:
	if _placa == null: _placa = QuadMesh.new(); _placa.size = Vector2(2, 2)
	var i := MeshInstance3D.new(); i.mesh = _placa; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := _pinta("estrela", Dados.EL[el][0], Dados.EL[el][1]); m.set_shader_parameter("prog", 0.2); m.set_shader_parameter("pontas", 0.55); m.set_shader_parameter("sem", randf()); i.material_override = m; n.add_child(i); i.scale = Vector3.ONE * tam
