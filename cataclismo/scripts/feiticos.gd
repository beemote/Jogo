class_name Feiticos
extends Node
## As 9 magias gigantes e os efeitos visuais (partículas, luzes, círculos).

var j
var ativos: Array = []
var queimando := {}          # corpo -> {t, chama}: fogo que passa de bloco em bloco
var _fogo_t := 0.0
var shader_circulo: Shader = preload("res://shaders/circulo.gdshader")
var quad_add := QuadMesh.new()
var quad_alfa := QuadMesh.new()
var curva_some := Curve.new()
var grad := {}
var mat_gelo: ShaderMaterial
var forma_pico: ConvexPolygonShape3D


func _init(jogo) -> void:
	j = jogo
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	for q in [quad_add, quad_alfa]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = tex
		m.disable_receive_shadows = true
		if q == quad_add:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		else:
			m.albedo_texture = Arte.tex_fumaca()
		m.billboard_keep_scale = true
		q.material = m
	curva_some.add_point(Vector2(0, 0.6))
	curva_some.add_point(Vector2(0.25, 1.0))
	curva_some.add_point(Vector2(1, 0.0))
	grad.fogo = _grad([Color(1, 0.88, 0.45, 1), Color(1, 0.5, 0.08, 0.95), Color(0.75, 0.15, 0.03, 0.75), Color(0.12, 0.04, 0.02, 0.0)])
	grad.fumaca = _grad([Color(0.15, 0.14, 0.14, 0.0), Color(0.2, 0.19, 0.19, 0.55), Color(0.32, 0.32, 0.32, 0.0)])
	grad.poeira = _grad([Color(0.65, 0.58, 0.45, 0.8), Color(0.6, 0.55, 0.45, 0.0)])
	grad.gelo = _grad([Color(1, 1, 1, 1), Color(0.6, 0.9, 1.0, 0.9), Color(0.4, 0.7, 1.0, 0.0)])
	grad.folha = _grad([Color(0.5, 0.95, 0.3, 1), Color(0.2, 0.6, 0.15, 0.0)])
	grad.vento = _grad([Color(1, 1, 1, 0.0), Color(0.9, 0.97, 1, 0.3), Color(0.9, 1, 1, 0.0)])
	grad.roxo = _grad([Color(1, 0.8, 1, 1), Color(0.65, 0.3, 1.0, 0.9), Color(0.2, 0.0, 0.4, 0.0)])
	grad.espuma = _grad([Color(1, 1, 1, 0.9), Color(0.85, 0.96, 1.0, 0.75), Color(0.6, 0.85, 1.0, 0.0)])
	grad.raio = _grad([Color(1, 1, 1, 1), Color(0.6, 0.85, 1.0, 0.9), Color(0.3, 0.5, 1.0, 0.0)])
	mat_gelo = Arte.shader("gelo", {"congela": 0.8})
	var cone := CylinderMesh.new()   # colisão de um cristal de altura 1
	cone.top_radius = 0.0
	cone.bottom_radius = 0.17
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 1
	forma_pico = cone.create_convex_shape()


func _grad(cores: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array()
	g.colors = PackedColorArray()
	for k in cores.size():
		g.add_point(float(k) / (cores.size() - 1), cores[k])
	return g


func grad_cor(c: Color) -> Gradient:
	return _grad([c.lightened(0.45), c, Color(c.r, c.g, c.b, 0.0)])


# ------------------------------------------------------------ utilidades visuais

func particulas(pos: Vector3, qtd: int, vida: float, g: Gradient, vmin: float, vmax: float, tam: float,
		grav := 0.0, raio_em := 0.5, aditivo := true, um_tiro := true, pai: Node = null) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = quad_add if aditivo else quad_alfa
	p.amount = maxi(4, qtd / 2) if Arte.leve else qtd
	p.lifetime = vida
	p.one_shot = um_tiro
	p.explosiveness = 0.92 if um_tiro else 0.0
	p.randomness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio_em
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = Vector3(0, grav, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = tam * 0.6
	p.scale_amount_max = tam * 1.4
	p.scale_amount_curve = curva_some
	p.color_ramp = g
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(pai if pai else j.mundo).add_child(p)
	p.global_position = pos
	p.emitting = true
	if um_tiro:
		get_tree().create_timer(vida + 0.5).timeout.connect(p.queue_free)
	return p


func flash(pos: Vector3, cor: Color, energia: float, alcance: float, dur: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	j.mundo.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)


func esfera(raio: float, cor: Color, emis := 0.0, alfa := 1.0, aditivo := false, segs := 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = segs
	s.rings = maxi(4, segs / 2)
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor, alfa)
	if alfa < 1.0 or aditivo:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if aditivo:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emis
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func circulo(pos: Vector3, raio: float, cor: Color, dur: float, giro := 0.6, pai: Node = null, vertical := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(raio * 2.0, raio * 2.0)
	if vertical:
		pm.orientation = PlaneMesh.FACE_Z
	mi.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = shader_circulo
	sm.set_shader_parameter("cor", cor)
	sm.set_shader_parameter("giro", giro)
	sm.set_shader_parameter("alfa", 0.0)
	sm.set_shader_parameter("perto", 1.0 if raio < 4.0 else 0.0)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(pai if pai else j.mundo).add_child(mi)
	if pai:
		mi.position = pos
	else:
		var y := pos.y
		if not vertical:
			for k in 8:
				var a := k * TAU / 8.0
				y = maxf(y, j.cons.altura(pos.x + cos(a) * raio * 0.7, pos.z + sin(a) * raio * 0.7))
		mi.global_position = Vector3(pos.x, y + 0.25, pos.z)
	var tw := mi.create_tween()
	tw.tween_method(func(v): sm.set_shader_parameter("alfa", v), 0.0, 1.0, 0.2)
	tw.tween_interval(maxf(0.0, dur - 0.5))
	tw.tween_method(func(v): sm.set_shader_parameter("alfa", v), 1.0, 0.0, 0.3)
	tw.tween_callback(mi.queue_free)
	return mi


func anel(pos: Vector3, raio: float, cor: Color, dur := 0.5) -> void:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.85
	t.outer_radius = 1.0
	t.rings = 32
	mi.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(cor, 0.9)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	j.mundo.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.5, 0)
	mi.scale = Vector3.ONE * raio * 0.2
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(raio * 1.6, raio * 0.6, raio * 1.6), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)


## Nuvens de explosão modeladas: crescem, sobem, esfriam e se desfazem.
func baforadas(c: Vector3, raio: float, qtd: int, quente: Color, frio: Color) -> void:
	for k in qtd:
		var a := k * TAU / maxf(1.0, qtd - 1) + randf_range(-0.3, 0.3)
		var fora := Vector3(cos(a), randf_range(0.05, 0.5), sin(a)) * raio * randf_range(0.35, 0.6)
		if k == 0:
			fora = Vector3(0, raio * 0.5, 0)
		var mi := Modelos.peca("baforada%d" % (k % 3), 0.1, randf() * TAU)
		var m := Arte.com_ruido("explosao", {"quente": quente, "frio": frio, "t": 0.0})
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.mundo.add_child(mi)
		mi.global_position = c + fora * 0.25
		var tam := raio * (0.62 if k == 0 else randf_range(0.32, 0.48))
		var dur := randf_range(1.0, 1.5) * (1.0 + raio * 0.04)
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "scale", Vector3.ONE * tam, dur * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		tw.tween_property(mi, "global_position", c + fora + Vector3(0, raio * 0.45, 0), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(mi, "rotation:y", mi.rotation.y + randf_range(-1.0, 1.0), dur)
		tw.tween_method(func(v): m.set_shader_parameter("t", v), 0.0, 1.15, dur)
		tw.chain().tween_callback(mi.queue_free)


func vfx_explosao(c: Vector3, raio: float, cor: Color, fogo: bool) -> void:
	baforadas(c, raio, 9 if fogo else 6, Color(1.0, 0.45, 0.05) if fogo else cor, Color(0.14, 0.12, 0.13) if fogo else cor.darkened(0.6))
	var n := int(clampf(raio * 14.0, 40.0, 220.0))
	particulas(c, n, 1.1, grad.fogo if fogo else grad_cor(cor), raio * 0.6, raio * 2.6, 0.35, -9.0, raio * 0.3)
	particulas(c, n / 4, 0.5, grad_cor(cor), raio * 1.5, raio * 3.0, 0.4, -6.0, raio * 0.2)
	particulas(c, n / 5, 2.6, grad.fumaca, raio * 0.3, raio * 0.9, raio * 0.4, 1.5, raio * 0.4, false)
	particulas(c, n / 2, 1.4, grad.poeira, raio * 0.8, raio * 2.5, 0.7, -14.0, raio * 0.2, false)
	flash(c + Vector3(0, 2, 0), cor.lightened(0.3), 10.0, raio * 4.0, 0.6)
	anel(c, raio, cor, 0.45)


## Labaredas estilizadas espalhadas no chão (crescem e apagam sozinhas).
func labaredas(c: Vector3, raio: float, dur: float, pai: Node, qtd := 0) -> void:
	for k in (qtd if qtd > 0 else int(minf(70.0, raio * raio * 0.55))):
		var a := randf() * TAU
		var r := sqrt(randf()) * raio
		var pos := c + Vector3(cos(a) * r, 0, sin(a) * r)
		pos.y = maxf(j.cons.altura(pos.x, pos.z), c.y - 1.5) - 0.15
		var q := QuadMesh.new()
		q.center_offset = Vector3(0, 0.5, 0)
		var m := Arte.com_ruido("chama", {"forca": 0.0})
		var h := randf_range(1.6, 3.6) * clampf(raio / 5.0, 0.55, 2.2) * (1.25 - 0.6 * r / raio)
		var mi := Arte.peca(q, m, Vector3.ZERO, Vector3.ZERO, Vector3(h * 0.8, h, h * 0.8))
		mi.extra_cull_margin = 4.0
		pai.add_child(mi)
		mi.global_position = pos
		var tw := mi.create_tween()
		tw.tween_interval(r / raio * 0.35)
		tw.tween_method(func(v): m.set_shader_parameter("forca", v), 0.0, 1.0, 0.25)
		tw.tween_interval(maxf(0.1, dur * randf_range(0.55, 1.0) - 0.6))
		tw.tween_method(func(v): m.set_shader_parameter("forca", v), 1.0, 0.0, 0.6)
		tw.tween_callback(mi.queue_free)


func incendio(c: Vector3, raio: float, dur: float, dono) -> void:
	var no := Node3D.new()
	j.mundo.add_child(no)
	no.global_position = c
	var p := particulas(c + Vector3(0, 0.5, 0), int(raio * 6), 1.6, grad.fogo, 0.5, 2.5, 0.12, 3.0, raio, true, false, no)
	labaredas(c, raio, dur, no)
	dur += 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(raio * 0.8, 0.4, raio * 0.8)
	p.direction = Vector3.UP
	p.spread = 15.0
	var f := particulas(c + Vector3(0, 2.5, 0), int(raio * 8), 3.0, grad.fumaca, 0.5, 1.5, 3.0, 2.5, raio * 0.7, false, false, no)
	f.spread = 25.0
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.5, 0.15)
	l.light_energy = 3.0
	l.omni_range = raio * 2.5
	l.position.y = 2.0
	no.add_child(l)
	j.queimar_grama(c, raio)
	ativos.append({"f": "_p_incendio", "no": no, "c": c, "raio": raio, "dur": dur, "dono": dono, "t": 0.0,
		"luz": l, "parts": [p, f], "prox": 0.3, "raio0": raio})


func _p_incendio(e: Dictionary, dt: float) -> void:
	e.luz.light_energy = 2.5 + sin(e.t * 23.0) * 0.6 + randf() * 0.5
	for m in j.magos:
		if m.vivo:
			var d := Vector2(m.global_position.x - e.c.x, m.global_position.z - e.c.z).length()
			if d < e.raio and absf(m.global_position.y - e.c.y) < 4.0:
				j.dano(m, 11.0 * dt, e.dono)
	if e.t > e.prox:   # o fogo avança pela grama e pega no que encontrar
		e.prox += 0.6
		var novo: float = minf(e.raio0 * 1.6, e.raio + 0.9)
		if novo > e.raio:
			var a := randf() * TAU
			for k in 5:
				a += TAU / 5.0
				var p: Vector3 = _chao(e.c + Vector3(cos(a), 0, sin(a)) * e.raio)
				if not _molhado(p):
					labaredas(p, 1.6, 4.0, e.no, 1)
			e.raio = novo
			j.queimar_grama(e.c, e.raio)
		for b in j.corpos:
			if is_instance_valid(b) and b.has_meta("infl") and b.global_position.distance_to(e.c) < e.raio + 1.0 and randf() < 0.35:
				acender(b)
	if _molhado(e.c):
		e.t = maxf(e.t, e.dur)
	if e.t > e.dur:
		for p in e.parts:
			p.emitting = false
		e.fim = true
		e.atraso_livre = 3.0


## Põe fogo em algo de madeira, palha ou folha. O fogo passa para o que estiver encostado.
func acender(b: RigidBody3D) -> void:
	if queimando.size() > (28 if Arte.leve else 140) or not b.has_meta("infl") or b.has_meta("queimada") or _molhado(b.global_position):
		return
	b.set_meta("queimada", true)
	var chama := Node3D.new()
	b.add_child(chama)
	if b.has_meta("arvore"):
		labaredas(b.global_position + Vector3(0, 2.5, 0), 1.8, 6.0, chama, 7)
		var fogo := particulas(b.global_position + Vector3(0, 4, 0), 30, 1.0, grad.fogo, 0.5, 2.0, 0.4, 4.0, 1.6, true, false, chama)
		fogo.name = "fagulhas"
	else:
		labaredas(b.global_position + Vector3(0, 0.3, 0), 0.5, 6.0, chama, 1)
	queimando[b] = {"t": 0.0, "chama": chama, "passou": false}


func _molhado(p: Vector3) -> bool:
	return j.agua.ativa and j.agua.fundura(p.x, p.z) > 0.15 and p.y < j.agua.superficie(p.x, p.z) + 0.3


func _queimar_tudo(dt: float) -> void:
	for b in queimando.keys():
		if not is_instance_valid(b):
			queimando.erase(b)
			continue
		var q: Dictionary = queimando[b]
		q.t += dt
		if _molhado(b.global_position):   # a água apaga
			particulas(b.global_position, 6, 1.2, grad.vento, 0.5, 2.0, 1.5, 2.0, 0.4, false)
			q.chama.queue_free()
			queimando.erase(b)
			b.remove_meta("queimada")
			continue
		if not q.passou and q.t > 1.6:
			q.passou = true
			if b.has_meta("pred"):
				var cel: Dictionary = b.get_meta("pred").cel
				for d in j.DIRS:
					var viz = cel.get(b.get_meta("cel") + d)
					if viz and randf() < (0.85 if d.y > 0 else 0.5):
						acender(viz)
			else:
				var alcance := 5.5 if b.has_meta("arvore") else 2.2
				for o in j.corpos:
					if is_instance_valid(o) and o.has_meta("infl") and not o.has_meta("queimada") and o.global_position.distance_to(b.global_position) < alcance and randf() < 0.55:
						acender(o)
			_tostar(b)
			if b.has_meta("arvore"):
				j.queimar_grama(b.global_position, 3.0)
		if q.t > 5.0:
			j.liberar(b, Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)))
			q.chama.queue_free()
			queimando.erase(b)


## Deixa a peça carvão; folhas secam, brilham e caem.
func _tostar(b: RigidBody3D) -> void:
	if j.cons.tingir_no_lote(b, Color(0.1, 0.075, 0.065)):
		return
	var alvo: Node = b.get_node("vis").get_child(0) if b.has_node("vis") else b
	var malhas := [alvo] if alvo is MeshInstance3D else b.get_children().filter(func(c): return c is MeshInstance3D)
	for mi in malhas:
		for k in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(k)
			if m is ShaderMaterial and m.shader.resource_path.ends_with("folhagem.gdshader"):
				var fm: ShaderMaterial = m.duplicate()
				mi.set_surface_override_material(k, fm)
				mi.create_tween().tween_method(func(v): fm.set_shader_parameter("queima", v), 0.0, 1.0, 2.6)
			else:
				mi.set_surface_override_material(k, j.cons.mat(Color(0.07, 0.05, 0.045)))


# ------------------------------------------------------------ laço

func _physics_process(dt: float) -> void:
	_fogo_t += dt
	if _fogo_t > 0.25:
		_queimar_tudo(_fogo_t)
		_fogo_t = 0.0
	for e in ativos.duplicate():
		e.t += dt
		if e.get("fim", false):
			e.atraso_livre = e.get("atraso_livre", 0.0) - dt
			if e.atraso_livre <= 0.0:
				if e.has("no") and is_instance_valid(e.no):
					e.no.queue_free()
				ativos.erase(e)
			continue
		call(e.f, e, dt)


func _raio_bate(a: Vector3, b: Vector3, excluir) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	if excluir:
		q.exclude = [excluir.get_rid()]
	return j.mundo.get_world_3d().direct_space_state.intersect_ray(q)


func _chao(p: Vector3) -> Vector3:
	return Vector3(p.x, j.cons.altura(p.x, p.z), p.z)


func lancar(m: Mago, k: int, alvo: Vector3) -> void:
	var o: Vector3 = m.global_position
	var rel := alvo - o
	if Vector2(rel.x, rel.z).length() > 70.0:
		var h := Vector2(rel.x, rel.z).normalized() * 70.0
		alvo = Vector3(o.x + h.x, alvo.y, o.z + h.y)
	j.anunciar_magia(m, k)
	match k:
		0: _fogo(m, alvo)
		1: _gelo(m, _chao(alvo))
		2: _vento(m, alvo)
		3: _floresta(m, _chao(alvo))
		4: _meteoro(m, alvo if alvo.y > j.cons.altura(alvo.x, alvo.z) + 0.5 else _chao(alvo))
		5: _buraco(m, alvo)
		6: _tornado(m, _chao(alvo))
		7: _furia(m, alvo)
		8: _diluvio(m, _chao(alvo))


# ------------------------------------------------------------ 1. bola de fogo

func _fogo(m: Mago, alvo: Vector3) -> void:
	var p0 := m.ponta_cajado()
	var no := Node3D.new()
	j.mundo.add_child(no)
	no.global_position = p0
	var ave := Modelos.peca("fenix", 0.3)
	ave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(ave)
	no.look_at(alvo + Vector3(0.01, 0, 0), Vector3.UP)
	ave.create_tween().tween_property(ave, "scale", Vector3.ONE * 3.6, 0.45).set_ease(Tween.EASE_OUT)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.55, 0.2)
	l.light_energy = 5.0
	l.omni_range = 28.0
	no.add_child(l)
	particulas(p0, 160, 0.8, grad.fogo, 0.5, 3.0, 0.4, 1.0, 1.2, true, false, no)
	particulas(p0 - (alvo - p0).normalized() * 4.0, 36, 0.7, grad.fogo, 0.3, 1.5, 0.9, 1.0, 0.5, false, false, no)
	ativos.append({"f": "_p_fogo", "no": no, "v": (alvo - p0).normalized() * 34.0, "dono": m, "t": 0.0})


func _p_fogo(e: Dictionary, dt: float) -> void:
	var a: Vector3 = e.no.global_position
	var b: Vector3 = a + e.v * dt
	var hit := _raio_bate(a, b, e.dono)
	var o: Mago = j.outro(e.dono)
	var bateu := o.vivo and (o.global_position + Vector3(0, 1, 0)).distance_to(b) < 3.2
	if hit or bateu or e.t > 4.0:
		var pos: Vector3 = hit.position if hit else b
		j.explosao(pos, 13.0, 26.0, 32.0, e.dono, Color(1, 0.55, 0.15), true, 2.6)
		incendio(_chao(pos), 9.0, 9.0, e.dono)
		e.fim = true
	else:
		e.no.global_position = b


# ------------------------------------------------------------ 2. inverno eterno

func _gelo(m: Mago, alvo: Vector3) -> void:
	circulo(alvo, 18.0, Color(0.45, 0.85, 1.0), 12.0, 0.4)
	particulas(alvo + Vector3(0, 1, 0), 160, 1.2, grad.gelo, 1.0, 4.0, 0.35, 2.0, 8.0)
	ativos.append({"f": "_p_gelo", "pos": alvo, "dono": m, "t": 0.0, "fase": 0, "picos": [], "congelar": [],
		"no": Node3D.new()})
	j.mundo.add_child(ativos[-1].no)


func _p_gelo(e: Dictionary, dt: float) -> void:
	if e.fase == 0 and e.t > 0.5:
		e.fase = 1
		var c: Vector3 = e.pos
		for k in 46:
			var a := randf() * TAU
			var r := sqrt(randf()) * 17.0
			var px := c.x + cos(a) * r
			var pz := c.z + sin(a) * r
			var h := lerpf(24.0, 5.0, sqrt(r / 17.0)) * randf_range(0.7, 1.2)
			var pico := StaticBody3D.new()
			var mi := Modelos.peca("gelo%d" % (k % 3), 0.01)
			pico.add_child(mi)
			var cs := CollisionShape3D.new()
			cs.shape = forma_pico
			cs.scale = Vector3.ONE * h
			cs.position.y = h * 0.5
			pico.add_child(cs)
			e.no.add_child(pico)
			pico.global_position = Vector3(px, j.cons.altura(px, pz) - 0.6, pz)
			pico.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
			e.picos.append([mi, h])
		for b in j.corpos:
			if is_instance_valid(b) and b.global_position.distance_to(c) < 18.0:
				j.liberar(b, Vector3(randf_range(-3, 3), randf_range(8, 17), randf_range(-3, 3)))
				e.congelar.append(b)
		for m in j.magos:
			if m.vivo and m.global_position.distance_to(c) < 18.0:
				j.dano(m, 25.0, e.dono)
				m.empurrar(Vector3(0, 8, 0))
				if m != e.dono:
					m.congelado = 3.0
		particulas(c + Vector3(0, 2, 0), 220, 1.6, grad.gelo, 4.0, 14.0, 0.7, -10.0, 4.0, false)
		particulas(c + Vector3(0, 1, 0), 80, 3.0, grad.vento, 1.0, 3.0, 5.0, 0.5, 8.0, false)
		flash(c + Vector3(0, 4, 0), Color(0.5, 0.85, 1.0), 10.0, 30.0, 0.8)
		anel(c, 18.0, Color(0.6, 0.9, 1.0), 0.6)
		j.terreno.congelar(c, 21.0, 13.0)
		j.agua.congelar(c, 24.0, 12.0)
		for b in queimando.keys():   # o frio apaga incêndios
			if is_instance_valid(b) and b.global_position.distance_to(c) < 20.0:
				queimando[b].chama.queue_free()
				queimando.erase(b)
		for q in ativos:
			if q.f == "_p_incendio" and q.c.distance_to(c) < 20.0:
				q.t = maxf(q.t, q.dur)
		j.tremer_em(c, 0.6)
	if e.fase == 1:
		var k := clampf((e.t - 0.5) / 0.22, 0.0, 1.0)
		for q in e.picos:
			q[0].scale = Vector3(minf(1.0, k * 1.6), maxf(0.01, k), minf(1.0, k * 1.6)) * q[1]
		if e.t > 0.85 and e.congelar.size() > 0:
			for b in e.congelar:
				if is_instance_valid(b):
					b.freeze = true
					if Arte.leve and j.cons.tingir_no_lote(b, Color(1.1, 1.7, 2.4)):
						j.cons.mover_no_lote(b)
						continue
					j.cons.tirar_do_lote(b)
					for ch in b.get_children():
						if ch is MeshInstance3D:
							ch.material_override = mat_gelo
						elif ch.name == "vis":
							ch.get_child(0).material_override = mat_gelo
			e.congelar = []
		if e.t > 12.0:
			for q in e.picos:
				particulas(q[0].global_position + Vector3(0, 1, 0), 20, 1.0, grad.gelo, 2.0, 6.0, 0.4, -12.0, 1.0)
			e.fim = true


# ------------------------------------------------------------ 3. sopro do titã

func _vento(m: Mago, alvo: Vector3) -> void:
	var dir := alvo - m.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else m.frente()
	var o := m.global_position + Vector3(0, 1.5, 0) + dir * 1.5
	var p := particulas(o, 400, 0.9, grad.vento, 35.0, 55.0, 0.9, 0.0, 1.5, false)
	p.direction = dir
	p.spread = 22.0
	p.damping_min = 15.0
	p.damping_max = 25.0
	for k in 7:
		var mi := Modelos.peca("lamina_vento", 2.0)
		var mt := Arte.shader("vento", {"alfa": 0.0})
		mi.material_override = mt
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.mundo.add_child(mi)
		mi.look_at_from_position(o, o + dir, Vector3.UP)
		mi.rotate_object_local(Vector3.BACK, [0.0, 0.7, -0.7, 1.57, 0.25, -0.4, 1.1][k])
		var tw := mi.create_tween()
		tw.tween_interval(k * 0.07 + 0.001)
		tw.tween_callback(func(): mt.set_shader_parameter("alfa", 0.9))
		tw.tween_property(mi, "global_position", o + dir * 58.0, 0.95)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * (17.0 + k % 3 * 4.0), 0.95)
		tw.parallel().tween_method(func(v): mt.set_shader_parameter("alfa", v), 0.9, 0.0, 0.95).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(mi.queue_free)
	baforadas(o + dir * 2.0, 2.5, 4, Color(0.85, 0.95, 1.0), Color(0.75, 0.8, 0.85))
	ativos.append({"f": "_p_vento", "o": o, "dir": dir, "dono": m, "t": 0.0, "tocados": {}})


func _p_vento(e: Dictionary, dt: float) -> void:
	var alcance := 58.0 * minf(1.0, e.t / 0.6)
	if e.t < 1.0:
		for b in j.corpos:
			if not is_instance_valid(b) or e.tocados.has(b.get_instance_id()):
				continue
			var rel: Vector3 = b.global_position - e.o
			var ao: float = rel.dot(e.dir)
			if ao < 0.0 or ao > alcance:
				continue
			var lat: float = (rel - e.dir * ao).length()
			if lat > 4.0 + ao * 0.45:
				continue
			e.tocados[b.get_instance_id()] = true
			var f := 1.0 - ao / 66.0
			j.liberar(b, (e.dir + Vector3(0, 0.3, 0)).normalized() * 36.0 * f * randf_range(0.7, 1.2))
		for m in j.magos:
			if m == e.dono or not m.vivo or e.tocados.has(m.get_instance_id()):
				continue
			var rel: Vector3 = m.global_position - e.o
			var ao: float = rel.dot(e.dir)
			if ao > 0.0 and ao < alcance and (rel - e.dir * ao).length() < 3.0 + ao * 0.5:
				e.tocados[m.get_instance_id()] = true
				var f := 1.0 - ao / 66.0
				m.empurrar(e.dir * 30.0 * f + Vector3(0, 9, 0))
				j.dano(m, 10.0, e.dono)
	if e.t < 0.6:   # rasga um sulco no chão
		j.terreno.pintar(_chao(e.o + e.dir * alcance), 2.0 + alcance * 0.12, 0, 0.85)
	if e.t > 1.2:
		e.fim = true


# ------------------------------------------------------------ 4. floresta instantânea

func _floresta(m: Mago, alvo: Vector3) -> void:
	circulo(alvo, 16.0, Color(0.35, 0.95, 0.3), 1.4, 0.8)
	ativos.append({"f": "_p_floresta", "pos": alvo, "dono": m, "t": 0.0, "fase": 0, "arvores": []})


func _p_floresta(e: Dictionary, dt: float) -> void:
	var c: Vector3 = e.pos
	if e.fase == 0 and e.t > 0.45:
		e.fase = 1
		for b in j.corpos:
			if is_instance_valid(b) and b.global_position.distance_to(c) < 16.0:
				var fora: Vector3 = b.global_position - c
				fora.y = 0
				j.liberar(b, Vector3(0, randf_range(14, 22), 0) + fora.normalized() * 6.0)
		for m in j.magos:
			if m.vivo and m.global_position.distance_to(c) < 16.0:
				var fora: Vector3 = m.global_position - c
				fora.y = 0
				m.empurrar(Vector3(0, 16, 0) + fora.normalized() * 8.0)
				j.dano(m, 18.0, e.dono)
		j.terreno.cavar(c, 14.0, -2.6)   # a terra incha com as raízes
		if j.agua.ativa:
			j.agua.ler_piso()
		for m in j.magos:
			m.global_position.y = maxf(m.global_position.y, j.cons.altura(m.global_position.x, m.global_position.z) + 0.05)
		var pts := [Vector2.ZERO]
		for k in 9:
			var a := k * TAU / 9.0 + randf_range(-0.3, 0.3)
			pts.append(Vector2(cos(a), sin(a)) * randf_range(6.0, 13.5))
		for p in pts:
			var px: float = c.x + p.x
			var pz: float = c.z + p.y
			var arv: RigidBody3D = j.cons.arvore(Vector3(px, j.cons.altura(px, pz), pz), (6.2 if p == Vector2.ZERO else randf_range(2.8, 4.6)))
			var vis: Node3D = arv.get_node("vis")
			vis.scale = Vector3.ONE * 0.05
			e.arvores.append([vis, 1.0])
		for k in 18:   # raízes gigantes espinhosas
			var a := k * TAU / 18.0 + randf_range(-0.2, 0.2)
			var r := randf_range(4.0, 16.0)
			var rz := Modelos.peca("raiz%d" % (k % 2), 0.05, randf() * TAU)
			j.mundo.add_child(rz)
			rz.global_position = Vector3(c.x + cos(a) * r, j.cons.altura(c.x + cos(a) * r, c.z + sin(a) * r) - 0.4, c.z + sin(a) * r)
			e.arvores.append([rz, randf_range(6.0, 14.0)])
			var tw := rz.create_tween()
			tw.tween_interval(9.0 + randf())
			tw.tween_property(rz, "scale", Vector3.ONE * 0.05, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			tw.tween_callback(rz.queue_free)
		particulas(c + Vector3(0, 3, 0), 200, 2.0, grad.folha, 4.0, 14.0, 0.6, -6.0, 6.0)
		particulas(c, 100, 1.5, grad.poeira, 3.0, 9.0, 1.2, -5.0, 6.0, false)
		flash(c + Vector3(0, 4, 0), Color(0.5, 1.0, 0.4), 6.0, 25.0, 0.6)
		j.tremer_em(c, 0.5)
	if e.fase == 1:
		var k := clampf((e.t - 0.45) / 0.9, 0.0, 1.0)
		var s := 1.0 + 0.15 * sin(k * PI) if k < 1.0 else 1.0
		var esc := (1.0 - pow(1.0 - k, 3.0)) * s
		for q in e.arvores:
			if is_instance_valid(q[0]):
				q[0].scale = Vector3.ONE * maxf(0.05, esc) * q[1]
		if e.t > 1.6:
			e.fim = true


# ------------------------------------------------------------ 5. meteoro

func _meteoro(m: Mago, alvo: Vector3) -> void:
	circulo(alvo, 24.0, Color(1.0, 0.3, 0.1), 2.2, 2.0)
	var lado := alvo - m.global_position
	lado.y = 0
	lado = lado.normalized() if lado.length() > 0.1 else m.frente()
	var ini := alvo - lado * 50.0 + Vector3(0, 95, 0)
	var no := Node3D.new()
	j.mundo.add_child(no)
	no.global_position = ini
	var rocha := Modelos.peca("meteoro", 9.5)
	rocha.name = "rocha"
	no.add_child(rocha)
	no.add_child(esfera(12.0, Color(1, 0.35, 0.05), 0.0, 0.14, true))
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.5, 0.2)
	l.light_energy = 8.0
	l.omni_range = 90.0
	no.add_child(l)
	particulas(ini, 260, 1.2, grad.fogo, 1.0, 5.0, 8.0, 2.0, 6.0, false, false, no)
	particulas(ini, 120, 3.0, grad.fumaca, 0.5, 2.0, 9.0, 1.0, 5.0, false, false, no)
	ativos.append({"f": "_p_meteoro", "no": no, "a": ini, "b": alvo, "dur": 2.0, "dono": m, "t": 0.0})


func _p_meteoro(e: Dictionary, dt: float) -> void:
	var k: float = e.t / e.dur
	e.no.global_position = e.a.lerp(e.b, minf(k, 1.0))
	e.no.get_node("rocha").rotation += Vector3(1.3, 0.7, 0.4) * dt
	if k >= 1.0:
		var c: Vector3 = e.b
		j.explosao(c, 24.0, 46.0, 60.0, e.dono, Color(1, 0.45, 0.1), true, 6.5)
		incendio(_chao(c), 15.0, 12.0, e.dono)
		if c.y < j.cons.altura(c.x, c.z) + 3.0:
			var cr := Modelos.peca("cratera", 6.0, randf() * TAU)   # brasa no fundo da cratera
			j.mundo.add_child(cr)
			cr.global_position = _chao(c) + Vector3(0, 0.2, 0)
		for q in 12:
			var b: RigidBody3D = j.cons.pedra(c + Vector3(randf_range(-3, 3), 3, randf_range(-3, 3)), randf_range(0.8, 2.4))
			j.liberar(b, Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 1)).normalized() * randf_range(15, 30))
		j.tremer_em(c, 1.0)
		for p in e.no.get_children():
			if p is CPUParticles3D:
				p.emitting = false
		e.no.get_node("rocha").visible = false
		e.fim = true
		e.atraso_livre = 0.0


# ------------------------------------------------------------ 6. buraco negro

func _buraco(m: Mago, alvo: Vector3) -> void:
	var pos := alvo
	pos.y = maxf(alvo.y, j.cons.altura(alvo.x, alvo.z)) + 11.0
	var no := Node3D.new()
	j.mundo.add_child(no)
	no.global_position = pos
	var lente := esfera(8.0, Color.WHITE, 0.0, 1.0, false, 40)
	lente.material_override = Arte.shader("halo")
	no.add_child(lente)
	var disco := Node3D.new()
	disco.name = "disco"
	disco.rotation = Vector3(0.3, 0, 0.16)
	no.add_child(disco)
	var dm := PlaneMesh.new()
	dm.size = Vector2(44, 44)
	var dmat := Arte.com_ruido("disco")
	dmat.render_priority = 2
	var dmi := Arte.peca(dm, dmat)
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disco.add_child(dmi)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.35, 1.0)
	l.light_energy = 6.0
	l.omni_range = 60.0
	no.add_child(l)
	var p := particulas(pos, 300, 1.6, grad.roxo, 0.0, 1.0, 0.5, 0.0, 26.0, true, false, no)
	p.radial_accel_min = -40.0
	p.radial_accel_max = -25.0
	p.tangential_accel_min = 20.0
	p.tangential_accel_max = 30.0
	p.damping_min = 0.0
	p.damping_max = 0.5
	no.scale = Vector3.ONE * 0.05
	ativos.append({"f": "_p_buraco", "no": no, "pos": pos, "dur": 6.5, "dono": m, "t": 0.0, "engolidos": 0})


func _p_buraco(e: Dictionary, dt: float) -> void:
	var c: Vector3 = e.pos
	var cresc := minf(1.0, e.t / 0.8)
	if e.t > e.dur - 0.35:
		cresc = maxf(0.05, (e.dur - e.t) / 0.35)
	e.no.scale = Vector3.ONE * cresc
	e.no.get_node("disco").rotate_object_local(Vector3.UP, 0.8 * dt)
	var alcance := minf(42.0, 14.0 + e.t * 7.0)
	if e.t > e.get("mordida", 0.8) and e.t < e.dur - 0.5:   # arranca o chão embaixo aos poucos
		e.mordida = e.t + 0.8
		j.cavar(_chao(c), 7.0 + e.t * 1.4, 1.1, 7)
	for b in j.corpos:
		if not is_instance_valid(b):
			continue
		var d: Vector3 = c - b.global_position
		var dist := d.length()
		if dist > alcance:
			continue
		if b.freeze:
			if dist < alcance * 0.8 and randf() < dt * 4.0:
				j.liberar(b, Vector3.ZERO)
			continue
		if dist < 5.0:
			j.engolir(b)
			e.engolidos += 1
			continue
		var dirv := d / dist
		var ac := 55.0 * (1.0 - dist / 46.0) + 14.0
		var tang := dirv.cross(Vector3.UP).normalized() * ac * 0.7
		b.apply_central_force((dirv * ac + tang + Vector3(0, 22.0, 0)) * b.mass)
	for m in j.magos:
		if not m.vivo:
			continue
		var d: Vector3 = c - (m.global_position + Vector3(0, 1, 0))
		var dist := d.length()
		if dist < 46.0:
			m.velocity += d / dist * (36.0 * (1.0 - dist / 46.0) + 3.0) * dt
		if dist < 6.0:
			j.dano(m, 30.0 * dt, e.dono)
	if e.t > e.dur:
		j.explosao(c, 20.0, 36.0, 32.0, e.dono, Color(0.75, 0.4, 1.0), false)
		particulas(c, 200, 1.2, grad.roxo, 8.0, 26.0, 1.0, 0.0, 2.0)
		e.fim = true


# ------------------------------------------------------------ 7. tornado

func _tornado(m: Mago, alvo: Vector3) -> void:
	var no := Node3D.new()
	j.mundo.add_child(no)
	no.global_position = alvo
	var cascas := []
	for k in 3:
		var mi := Modelos.peca("funil", 1.0, k * 2.1)
		mi.material_override = Arte.com_ruido("funil", {"vel": 1.5 - k * 0.3})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		no.add_child(mi)
		cascas.append(mi)
	var poeira := particulas(alvo, 260, 2.0, grad.poeira, 2.0, 7.0, 4.0, 6.0, 7.0, false, false, no)
	poeira.tangential_accel_min = 25.0
	poeira.tangential_accel_max = 40.0
	poeira.radial_accel_min = 4.0
	poeira.radial_accel_max = 8.0
	var vento := particulas(alvo + Vector3(0, 16, 0), 300, 1.8, grad.vento, 2.0, 5.0, 1.8, 10.0, 13.0, false, false, no)
	vento.tangential_accel_min = 40.0
	vento.tangential_accel_max = 55.0
	ativos.append({"f": "_p_tornado", "no": no, "pos": alvo, "dur": 8.5, "dono": m, "t": 0.0, "cascas": cascas,
		"seg": [poeira, vento], "fase": randf() * TAU})


func _p_tornado(e: Dictionary, dt: float) -> void:
	var o: Mago = j.outro(e.dono)
	var c: Vector3 = e.pos
	var ir := Vector3(o.global_position.x - c.x, 0, o.global_position.z - c.z)
	var mov := ir.normalized() * 5.0 if o.vivo and ir.length() > 2.0 else Vector3.ZERO
	mov += Vector3(cos(e.t * 1.3 + e.fase), 0, sin(e.t * 1.1 + e.fase)) * 3.0
	c += mov * dt
	c.y = j.cons.altura(c.x, c.z)
	e.pos = c
	e.no.global_position = c
	if e.t > e.get("rastro", 0.3):   # risca a terra por onde passa
		e.rastro = e.t + 0.25
		j.terreno.pintar(c, 5.5, 0)
	var sumir := clampf((e.dur - e.t) / 0.8, 0.0, 1.0) * minf(1.0, e.t / 0.6)
	for k in e.cascas.size():
		var mi: MeshInstance3D = e.cascas[k]
		mi.material_override.set_shader_parameter("alfa", sumir * (1.0 - k * 0.2))
		var l: float = 52.0 * (0.6 + k * 0.25) * maxf(0.05, sumir)
		mi.scale = Vector3(l, 50.0, l)
	for b in j.corpos:
		if not is_instance_valid(b):
			continue
		var rel: Vector3 = b.global_position - c
		var h := rel.y
		if h < -2.0 or h > 54.0:
			continue
		var r := Vector2(rel.x, rel.z).length()
		var rl := 5.0 + maxf(h, 0.0) * 0.3
		if r > rl + 3.0:
			continue
		if b.freeze:
			j.liberar(b, Vector3(0, 6, 0))
		var tang := Vector3(-rel.z, 0, rel.x).normalized()
		var dentro := -Vector3(rel.x, 0, rel.z).normalized()
		var f := Vector3.UP * (30.0 if h < 44.0 else 4.0) + tang * 36.0 + dentro * (18.0 if r > rl * 0.6 else -4.0)
		if h > 44.0:
			f -= dentro * 45.0
		b.apply_central_force(f * b.mass * sumir)
	for m in j.magos:
		if not m.vivo:
			continue
		var rel: Vector3 = m.global_position - c
		var r := Vector2(rel.x, rel.z).length()
		if r < 8.0 and rel.y > -1.0 and rel.y < 22.0:
			var tang := Vector3(-rel.z, 0, rel.x).normalized()
			m.velocity = m.velocity.lerp(tang * 13.0 + Vector3(0, 13.0, 0), 6.0 * dt)
			j.dano(m, 12.0 * dt, e.dono)
	if e.t > e.dur:
		for p in e.seg:
			p.emitting = false
		e.fim = true
		e.atraso_livre = 2.0


# ------------------------------------------------------------ 8. fúria do céu

func _furia(m: Mago, alvo: Vector3) -> void:
	var ini := m.global_position + m.frente() * 6.0
	var pts := []
	for k in 11:
		var p := ini.lerp(alvo, minf(1.0, float(k + 1) / 8.0))
		var ab := 3.0 if k < 7 else 10.0
		p += Vector3(randf_range(-ab, ab), 0, randf_range(-ab, ab)) * float(k < 10)
		var h := _raio_bate(p + Vector3(0, 60, 0), p - Vector3(0, 30, 0), null)
		pts.append(h.position if h else _chao(p))
	ativos.append({"f": "_p_furia", "pts": pts, "i": 0, "prox": 0.0, "dono": m, "t": 0.0})
	flash(alvo + Vector3(0, 40, 0), Color(0.7, 0.8, 1.0), 4.0, 80.0, 1.2)


func _p_furia(e: Dictionary, dt: float) -> void:
	if e.i < e.pts.size() and e.t >= e.prox:
		var ultimo: bool = e.i == e.pts.size() - 1
		_relampago(e.pts[e.i], e.dono, ultimo)
		e.i += 1
		e.prox += 0.17
	if e.i >= e.pts.size() and e.t > e.prox + 0.4:
		e.fim = true


func _relampago(p: Vector3, dono, grande: bool) -> void:
	var no := Node3D.new()
	j.mundo.add_child(no)
	var topo := p + Vector3(randf_range(-10, 10), 90, randf_range(-6, 6))
	var pts := [topo]
	for k in range(1, 14):
		var q := topo.lerp(p, k / 13.0)
		if k < 13:
			q += Vector3(randf_range(-3.2, 3.2), 0, randf_range(-3.2, 3.2))
		pts.append(q)
	var nucleo := StandardMaterial3D.new()
	nucleo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nucleo.albedo_color = Color(1, 1, 1)
	var brilho := StandardMaterial3D.new()
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brilho.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	brilho.albedo_color = Color(0.5, 0.7, 1.0, 0.5)
	var larg := 0.9 if grande else 0.5
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		for camada in 2:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var w: float = larg if camada == 0 else larg * 4.0
			bm.size = Vector3(w, w, a.distance_to(b) + w)
			mi.mesh = bm
			mi.material_override = nucleo if camada == 0 else brilho
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.add_child(mi)
			mi.look_at_from_position((a + b) * 0.5, b, Vector3.FORWARD)
	var tw := no.create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(func(): no.visible = false)
	tw.tween_interval(0.05)
	tw.tween_callback(func(): no.visible = true)
	tw.tween_interval(0.1)
	tw.tween_callback(no.queue_free)
	flash(p + Vector3(0, 6, 0), Color(0.75, 0.85, 1.0), 16.0, 40.0, 0.35)
	j.explosao(p, 13.0 if grande else 7.0, 24.0, 24.0 if grande else 13.0, dono, Color(0.6, 0.8, 1.0), false, 2.5 if grande else 1.2)
	for b in j.corpos:   # o raio incendeia madeira e folhas
		if is_instance_valid(b) and b.has_meta("infl") and b.global_position.distance_to(p) < 6.0 and randf() < 0.3:
			acender(b)
	if j.agua.fundura(p.x, p.z) > 0.2:   # água conduz: choque em quem estiver molhado
		for m in j.magos:
			if m.vivo and m != dono and j.agua.fundura(m.global_position.x, m.global_position.z) > 0.2 and m.global_position.distance_to(p) < 30.0:
				j.dano(m, 9.0, dono)
				particulas(m.global_position + Vector3(0, 1, 0), 40, 0.4, grad.raio, 3.0, 9.0, 0.3, 0.0, 0.6)
	particulas(p + Vector3(0, 0.5, 0), 80, 0.6, grad.raio, 6.0, 16.0, 0.35, -18.0, 0.5)
	j.queimar_grama(p, 6.0 if grande else 4.0)
	j.tremer_em(p, 0.45)


# ------------------------------------------------------------ 9. dilúvio

func _diluvio(m: Mago, alvo: Vector3) -> void:
	var dir := alvo - m.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else m.frente()
	var no := Node3D.new()
	j.mundo.add_child(no)
	var ini := _chao(m.global_position + dir * 5.0)
	no.look_at_from_position(ini, ini + dir, Vector3.UP)
	var onda := Modelos.peca("onda", 0.1)
	var mt := Arte.com_ruido("onda")
	onda.material_override = mt
	onda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(onda)
	var esp := particulas(ini, 260, 1.1, grad.espuma, 2.0, 7.0, 2.4, -7.0, 1.0, false, false, no)
	esp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	esp.emission_box_extents = Vector3(20, 1.5, 2)
	esp.position = Vector3(0, 13, -5)
	var pe := particulas(ini, 160, 0.9, grad.espuma, 3.0, 9.0, 2.6, -6.0, 1.0, false, false, no)
	pe.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pe.emission_box_extents = Vector3(22, 0.5, 2)
	pe.position = Vector3(0, 1, -6)
	circulo(ini, 12.0, Color(0.25, 0.65, 1.0), 1.2, 1.5)
	ativos.append({"f": "_p_diluvio", "no": no, "pos": ini, "dir": dir, "onda": onda, "mt": mt, "seg": [esp, pe], "dono": m, "t": 0.0,
		"tocados": {}, "prox": 0.0})


func _p_diluvio(e: Dictionary, dt: float) -> void:
	var dur := 2.9
	e.pos = _chao(e.pos + e.dir * 23.0 * dt)
	e.no.global_position = e.no.global_position.lerp(e.pos, 0.35)
	var k := minf(1.0, e.t / 0.6) * clampf((dur - e.t) / 0.7, 0.0, 1.0)
	e.onda.scale = Vector3(26.0, maxf(0.05, 17.0 * k), 13.0)
	e.mt.set_shader_parameter("alfa", clampf((dur - e.t) / 0.4, 0.0, 1.0))
	if e.t > e.prox:
		e.prox += 0.2
		for l in [-14.0, 0.0, 14.0]:
			j.agua.despejar(e.pos - e.dir * 4.0 + e.dir.cross(Vector3.UP) * l, 11.0, 0.75)
		j.tremer_em(e.pos, 0.3)
	for b in j.corpos:
		if not is_instance_valid(b) or e.tocados.has(b.get_instance_id()):
			continue
		var rel: Vector3 = b.global_position - e.pos
		if absf(rel.dot(e.dir)) < 3.5 and absf(rel.dot(e.dir.cross(Vector3.UP))) < 24.0 * k and rel.y < 15.0 * k:
			e.tocados[b.get_instance_id()] = true
			if randf() < 0.8:
				j.liberar(b, e.dir * randf_range(10.0, 20.0) + Vector3(0, randf_range(1, 6), 0))
	for m in j.magos:
		if m == e.dono or not m.vivo:
			continue
		var rel: Vector3 = m.global_position - e.pos
		if absf(rel.dot(e.dir)) < 4.0 and absf(rel.dot(e.dir.cross(Vector3.UP))) < 24.0 * k and rel.y < 14.0 * k:
			if not e.tocados.has(m.get_instance_id()):
				e.tocados[m.get_instance_id()] = true
				j.dano(m, 26.0, e.dono)
			m.velocity = m.velocity.lerp(e.dir * 24.0 + Vector3(0, 5, 0), 8.0 * dt)
	if e.t > dur:
		for p in e.seg:
			p.emitting = false
		e.fim = true
		e.atraso_livre = 1.5
