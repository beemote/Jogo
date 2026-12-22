class_name Construtor
extends RefCounted
## Monta o mundo: céu, terreno com colinas, grama, vilarejo de blocos
## (casas e torres que desabam de verdade), árvores, pedras e nuvens.

const AREA_GRAMA := 68.0

var j                      # o jogo
var ruido := FastNoiseLite.new()
var planos: Array = []     # [Vector2 centro, raio, altura] áreas aplainadas para construções
var mats := {}
var forma_bloco := BoxShape3D.new()
var forma_telha := BoxShape3D.new()
var trilhas: Array = []    # segmentos [a, b] de caminho de terra
var sol: DirectionalLight3D
var rng := RandomNumberGenerator.new()


func _init(jogo) -> void:
	j = jogo
	ruido.seed = 4242
	ruido.frequency = 0.018
	ruido.fractal_octaves = 3
	forma_telha.size = Vector3(1.4, 0.2, 0.98)
	forma_bloco.size = Vector3(0.98, 0.98, 0.98)
	rng.seed = 99


# ------------------------------------------------------------ materiais

func mat(cor: Color, rug := 0.85, emis := 0.0) -> StandardMaterial3D:
	var chave := "%s|%.2f|%.2f" % [cor.to_html(), rug, emis]
	if mats.has(chave):
		return mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rug
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emis
	mats[chave] = m
	return m


## Distância até a trilha de terra mais próxima.
func dist_trilha(p: Vector2) -> float:
	var d := 999.0
	for t in trilhas:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[0], t[1])))
	return d


# ------------------------------------------------------------ terreno

func altura_bruta(x: float, z: float) -> float:
	var h := ruido.get_noise_2d(x, z) * 4.0 + ruido.get_noise_2d(x * 0.3 + 100.0, z * 0.3) * 9.0
	var d := Vector2(x, z).length()
	if d > 78.0:
		h += (d - 78.0) * 0.45
	return h


## Altura atual do chão (muda com as crateras).
func altura(x: float, z: float) -> float:
	return j.terreno.altura(x, z)


func altura_natural(x: float, z: float) -> float:
	var h := altura_bruta(x, z)
	for p in planos:
		var dd := Vector2(x, z).distance_to(p[0])
		if dd < p[1] + 9.0:
			var t := clampf((dd - p[1]) / 9.0, 0.0, 1.0)
			t = t * t * (3.0 - 2.0 * t)
			h = lerpf(p[2], h, t)
	return h


func construir() -> void:
	_ambiente()
	# lugares do vilarejo (planos primeiro, para o terreno aplainar embaixo)
	var casas := [
		[Vector2(-14, -8), 6, 8, 3], [Vector2(10, -16), 7, 6, 3], [Vector2(-6, 16), 6, 8, 4],
		[Vector2(16, 8), 6, 7, 3], [Vector2(-26, 14), 5, 6, 3],
	]
	var torres := [[Vector2(-28, -18), 12], [Vector2(28, -6), 14]]
	for c in casas:
		planos.append([c[0], maxf(c[1], c[2]) * 0.75, altura_bruta(c[0].x, c[0].y)])
	for t in torres:
		planos.append([t[0], 4.5, altura_bruta(t[0].x, t[0].y)])
	var praca := Vector2(1, -1)
	planos.append([praca, 7.6, altura_bruta(praca.x, praca.y)])
	for c in casas:
		trilhas.append([c[0] + Vector2(0, -c[2] * 0.5 - 1.5), praca])
	trilhas.append([Vector2(-4, 60), Vector2(2, 28)])
	trilhas.append([Vector2(2, 28), praca])
	trilhas.append([praca, Vector2(0, -26)])
	trilhas.append([Vector2(0, -26), Vector2(18, -60)])
	_terreno()
	_grama()
	for c in casas:
		casa(c[0], c[1], c[2], c[3])
	for t in torres:
		torre(t[0], t[1])
	_muro(Vector2(-10, -30), Vector2(14, -32))
	for k in 60:
		var a := rng.randf() * TAU
		var r := rng.randf_range(20.0, 66.0)
		var p := Vector2(cos(a), sin(a)) * r
		if _perto_de_construcao(p, 5.0) or dist_trilha(p) < 4.0:
			continue
		arvore(Vector3(p.x, altura(p.x, p.y), p.y), rng.randf_range(0.8, 1.35))
	for k in 14:
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * rng.randf_range(15.0, 65.0)
		if not _perto_de_construcao(p, 6.0):
			pedra(Vector3(p.x, altura(p.x, p.y), p.y), rng.randf_range(0.7, 1.8))
	_cercas()
	_objetos(praca)
	_horizonte()
	_fazer_lotes()


## Os blocos parados de cada prédio são desenhados juntos (um MultiMesh por tipo de peça).
## Bloco solto continua no lote (mover_no_lote acompanha a física): o prédio inteiro voando custa poucas chamadas de desenho.
func _fazer_lotes() -> void:
	for pred in j.predios:
		var grupos := {}
		for b in pred.cel.values():
			for mi in b.get_children():
				if mi is MeshInstance3D:
					var chave := [mi.mesh, mi.scale.z < 0.0]   # peça espelhada vai num lote também espelhado
					if not grupos.has(chave):
						grupos[chave] = []
					grupos[chave].append([b, mi])
		for chave in grupos:
			var g: Array = grupos[chave]
			var esp := Transform3D(Basis.from_scale(Vector3(1, 1, -1 if chave[1] else 1)), Vector3.ZERO)
			if g.size() < 3:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = chave[0]
			mm.instance_count = g.size()
			var o: Vector3 = g[0][0].position
			for k in g.size():
				var b: RigidBody3D = g[k][0]
				var t: Transform3D = b.transform * g[k][1].transform
				t.origin -= o
				mm.set_instance_transform(k, esp * t)
				mm.set_instance_color(k, Color.WHITE)
				g[k][1].visible = false
				var l: Array = b.get_meta("lote", [])
				l.append([mm, k, g[k][1], g[k][1].transform, o, esp])
				b.set_meta("lote", l)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.transform = Transform3D(esp.basis, o)
			j.mundo.add_child(mmi)


func mover_no_lote(b: RigidBody3D) -> void:
	for l in b.get_meta("lote"):
		var t: Transform3D = b.global_transform * l[3]
		t.origin -= l[4]
		l[0].set_instance_transform(l[1], l[5] * t)


## Tinge o bloco (carvão, gelo). Devolve falso se ele não está num lote.
func tingir_no_lote(b: RigidBody3D, cor: Color) -> bool:
	if not b.has_meta("lote"):
		return false
	for l in b.get_meta("lote"):
		l[0].set_instance_color(l[1], cor)
	return true


## Some com o bloco do lote; "mostrar" devolve a malha própria a ele.
func tirar_do_lote(b: RigidBody3D, mostrar := true) -> void:
	if not b.has_meta("lote"):
		return
	for l in b.get_meta("lote"):
		l[0].set_instance_transform(l[1], Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		l[2].visible = mostrar
	b.remove_meta("lote")


func _perto_de_construcao(p: Vector2, folga: float) -> bool:
	for q in planos:
		if p.distance_to(q[0]) < q[1] + folga:
			return true
	return false


func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = Arte.com_ruido("ceu")
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.74, 0.95)
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.tonemap_white = 3.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.6, 0.76, 0.93)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.0
	env.glow_enabled = not Arte.leve
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.2
	env.glow_bloom = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	j.mundo.add_child(we)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 38, 0)
	sol.light_energy = 1.7
	sol.light_color = Color(1.0, 0.93, 0.78)
	sol.shadow_enabled = true
	sol.shadow_blur = 1.6
	sol.directional_shadow_max_distance = 90.0
	if Arte.leve:
		sol.shadow_blur = 1.0
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sol.directional_shadow_max_distance = 30.0
	j.mundo.add_child(sol)


func _terreno() -> void:
	j.terreno = Terreno.new()
	j.mundo.add_child(j.terreno)
	j.terreno.montar(self)
	j.terreno.ligar(Arte.tufo().surface_get_material(0))
	j.terreno.ligar(Modelos.material("flor"))
	j.agua = Agua.new()
	j.mundo.add_child(j.agua)
	j.agua.montar(j)


## Grama em canteiros de 8 m (some ao longe).
func _grama() -> void:
	var lado := 8.0
	var n := int(ceil(AREA_GRAMA / lado))
	for cx in range(-n, n):
		for cz in range(-n, n):
			var meio := Vector2(cx + 0.5, cz + 0.5) * lado
			if meio.length() > AREA_GRAMA + 4.0:
				continue
			var pos := PackedVector3Array()
			var flores: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
			for k in (170 if Arte.leve else 520):
				var p := Vector2(cx + rng.randf(), cz + rng.randf()) * lado
				if _perto_de_construcao(p, -1.4):
					continue
				var dt := dist_trilha(p)
				if dt < 1.7 + ruido.get_noise_2d(p.x * 22.0, p.y * 22.0) * 1.8:
					continue
				var q := Vector3(p.x, altura(p.x, p.y) - 0.03, p.y)
				pos.append(q)
				var mancha := ruido.get_noise_2d(p.x * 4.0, p.y * 4.0)
				if rng.randf() < 0.03 + maxf(0.0, mancha) * 0.2:
					flores[posmod(int(ruido.get_noise_2d(p.x * 1.5 + 50.0, p.y * 1.5) * 9.0) + int(rng.randf() < 0.4) * (rng.randi() % 4), 4)].append(q)
			if pos.is_empty():
				continue
			_canteiro(Arte.tufo(), pos, meio, false)
			for v in 4:
				if not flores[v].is_empty():
					_canteiro(Modelos.malha("flor%d" % v), flores[v], meio, true)


func _canteiro(malha: Mesh, pos: PackedVector3Array, meio: Vector2, flor: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = pos.size()
	var o := Vector3(meio.x, 0, meio.y)
	for k in pos.size():
		var e := rng.randf_range(0.85, 1.4) * (1.35 if Arte.leve and not flor else 1.0)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(e, e, e)), pos[k] - o))
		var g := ruido.get_noise_2d(pos[k].x * 2.5, pos[k].z * 2.5) + 0.5 + rng.randf_range(-0.2, 0.2)
		var c := Color(0.13, 0.36, 0.035).lerp(Color(0.36, 0.56, 0.06), clampf(g, 0, 1))
		if flor:
			c = Color.WHITE
		mm.set_instance_color(k, c)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.position = o
	mmi.visibility_range_end = 32.0 if Arte.leve else 60.0
	if flor and Arte.leve:
		mmi.visibility_range_end = 20.0
	else:
		mmi.add_to_group("grama")
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 10.0
	j.mundo.add_child(mmi)


# ------------------------------------------------------------ construções

func novo_predio() -> Dictionary:
	var p := {"cel": {}, "sujo": false}
	j.predios.append(p)
	return p


## Um bloco do prédio: peça modelada + caixa de colisão. Fica parado até alguém destruir.
func bloco(pos: Vector3, peca: String, pred: Dictionary, cel: Vector3i, incl := 0.0, giro := 0.0) -> MeshInstance3D:
	var b := RigidBody3D.new()
	b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	b.freeze = true
	b.mass = 3.0
	var cs := CollisionShape3D.new()
	cs.shape = forma_telha if incl != 0.0 else forma_bloco
	b.add_child(cs)
	var mi := Modelos.peca(peca, 1.0, giro)
	b.add_child(mi)
	b.position = pos
	b.rotation.z = incl
	b.collision_layer = 3
	b.set_meta("pred", pred)
	b.set_meta("cel", cel)
	if peca.left(4) in ["pare", "cant", "jane", "empe", "telh", "cume", "port", "piso"]:
		b.set_meta("infl", true)
	pred.cel[cel] = b
	j.mundo.add_child(b)
	j.corpos.append(b)
	return mi


func casa(c: Vector2, larg: int, prof: int, alt: int) -> void:
	var pred := novo_predio()
	var base := Vector3(c.x - (larg - 1) * 0.5, altura(c.x, c.y) - 0.5, c.y - (prof - 1) * 0.5)
	var q: String = "_" + ["a", "b", "c"][j.predios.size() % 3]
	for y in alt + 1:
		for x in larg:
			for z in prof:
				if x > 0 and z > 0 and x < larg - 1 and z < prof - 1:
					continue
				var canto := (x == 0 or x == larg - 1) and (z == 0 or z == prof - 1)
				var frente := z == 0 or z == prof - 1
				# lado de fora da peça (+z do modelo)
				var ry := 0.0
				if z == 0:
					ry = PI
				elif not frente:
					ry = PI / 2 if x == larg - 1 else -PI / 2
				var peca: String = ["parede0", "parede1", "parede0", "parede2", "parede1"][rng.randi() % 5] + q
				if y == 0:
					peca = "base%d" % (rng.randi() % 3)
				elif canto:
					peca = "canto" + q
				elif y <= 2 and z == 0 and x == larg / 2:
					peca = "portabaixo" if y == 1 else "portacima"
				elif y == 2 and ((frente and x % 3 == 1) or (not frente and z % 3 == 1)):
					peca = "janela" + q
				elif y == alt:
					peca = "paredetopo" + q
				bloco(base + Vector3(x, y + 0.5, z), peca, pred, Vector3i(x, y, z), 0.0, ry)
	# telhado de duas águas: placas de telha inclinadas
	var topo := alt + 1
	var k := 0
	while k <= (larg - 1) / 2:
		for z in range(-1, prof + 1):
			_telha(base + Vector3(k - 0.62, topo + k + 0.12, z), q, pred, Vector3i(k - 1, topo + k, z), 1, z, prof)
			if k > 0 or z != 3:   # vão por onde passa a chaminé
				_telha(base + Vector3(larg - 1 - k + 0.62, topo + k + 0.12, z), q, pred, Vector3i(larg - k, topo + k, z), -1, z, prof)
		for x in range(k, larg - k):
			for z in [0, prof - 1]:
				var fundo: bool = z == 0
				var peca := "parede0" + q
				if larg - 1 - 2 * k > 0 and (x == k or x == larg - 1 - k):
					peca = ("empenaE" if (x == k) != fundo else "empenaD") + q   # canto cortado na inclinação
				elif k == 1 and x == larg / 2:
					peca = "janela" + q
				bloco(base + Vector3(x, topo + k + 0.5, z), peca, pred, Vector3i(x, topo + k, z), 0.0, PI if fundo else 0.0)
		k += 1
	var par := larg % 2 == 0
	for z in range(-1, prof + 1):
		if par:   # largura par: meia placa fecha o vão do topo
			for lado in [1, -1]:
				bloco(base + Vector3((larg - 1) * 0.5 - 0.3 * lado, topo + (larg - 1) * 0.5 + 0.44, z), "telhameia" + q,
					pred, Vector3i(k - 1 if lado > 0 else larg - k, topo + k, z), PI / 4 * lado, 0.0 if lado > 0 else PI)
		bloco(base + Vector3((larg - 1) * 0.5, topo + (larg - 1) * 0.5 + 0.92, z), "cumeeira" + q, pred,
			Vector3i(larg / 2, topo + k + int(par), z), 0.0001)
	# chaminé encostada na parede da direita, do chão até acima do telhado
	for y in topo + 4:
		bloco(base + Vector3(larg - 0.02, y + 0.5, 3), "chaminetopo" if y == topo + 3 else "chamine", pred, Vector3i(larg, y, 3))


## lado 1 = água esquerda (sobe para +x), -1 = direita. As pontas levam o beiral de madeira.
func _telha(pos: Vector3, q: String, pred: Dictionary, cel: Vector3i, lado: int, z: int, prof: int) -> void:
	var ponta := z == -1 or z == prof
	var mi := bloco(pos, ("telhabeira" if ponta else "telha") + q, pred, cel, PI / 4 * lado, 0.0 if lado > 0 else PI)
	if ponta and (z == -1) == (lado > 0):
		mi.scale.z = -1.0


func torre(c: Vector2, alt: int) -> void:
	var pred := novo_predio()
	var base := Vector3(c.x, altura(c.x, c.y) - 0.5, c.y)
	for y in alt + 1:
		for x in range(-4, 5):
			for z in range(-4, 5):
				var d := Vector2(x, z).length()
				if d < 2.4 or d > 3.6:
					continue
				if y == alt and (x + z) % 2 != 0:
					continue  # ameias
				if y % 4 == 2 and y < alt - 1 and (x == 0 or z == 0) and d > 3.0:
					continue  # seteiras
				var peca := "pedra%d" % (rng.randi() % 3)
				if y == alt:
					peca = "ameia"
				elif y == alt - 1 or y == alt / 2:
					peca = "faixa"
				elif y <= 1:
					peca = "pedra3"
				var mi := bloco(base + Vector3(x, y + 0.5, z), peca, pred, Vector3i(x + 4, y, z + 4), 0.0, PI / 2 * (rng.randi() % 4))
				if y > 0 and y < 7 and d > 2.9 and (absi(x) == 3 or absi(z) == 3) and ruido.get_noise_2d(x * 30.0 + c.x, z * 30.0 + c.y) * 9.0 > y - 3.0:
					var h := Modelos.peca("hera%d" % (rng.randi() % 2), 1.0, (PI / 2 * signf(x)) if absi(x) == 3 else (0.0 if z > 0 else PI))
					mi.get_parent().add_child(h)
	# piso no topo
	for x in range(-2, 3):
		for z in range(-2, 3):
			if Vector2(x, z).length() < 2.5:
				bloco(base + Vector3(x, alt - 0.5, z), "piso", pred, Vector3i(x + 4, alt - 1, z + 4))
	pred.cel[Vector3i(4, alt - 1, 4)].add_child(Modelos.peca("bandeira"))


func _muro(a: Vector2, b: Vector2) -> void:
	var pred := novo_predio()
	var n := int(a.distance_to(b))
	for k in n:
		var p := a.lerp(b, float(k) / n)
		var h := altura(p.x, p.y) - 0.5
		for y in 3:
			if y == 2 and k % 2:
				continue
			bloco(Vector3(p.x, h + y + 0.5, p.y), "ameia" if y == 2 else "pedra%d" % (rng.randi() % 4), pred, Vector3i(k, y, 0))


# ------------------------------------------------------------ natureza

func malha_arvore(escala: float) -> Node3D:
	var tipos := ["carvalho0", "carvalho1", "carvalho2", "pinheiro0", "pinheiro1", "betula", "cerejeira", "outono", "carvalho0"]
	if escala > 2.0:
		tipos = ["carvalho0", "carvalho1", "carvalho2", "cerejeira"]
	var raiz := Node3D.new()
	raiz.add_child(Modelos.peca(tipos[rng.randi() % tipos.size()], escala, rng.randf() * TAU))
	return raiz


func arvore(pos: Vector3, escala: float) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	b.freeze = true
	b.mass = 25.0 * escala
	var vis := malha_arvore(escala)
	vis.name = "vis"
	b.add_child(vis)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4 * escala
	cap.height = 4.5 * escala
	cs.shape = cap
	cs.position.y = 2.25 * escala
	b.add_child(cs)
	var cs2 := CollisionShape3D.new()
	var esf := SphereShape3D.new()
	esf.radius = 1.4 * escala
	cs2.shape = esf
	cs2.position.y = 4.0 * escala
	b.add_child(cs2)
	b.position = pos - Vector3(0, 0.2, 0)
	b.set_meta("arvore", true)
	j.arvores.append(b)
	b.set_meta("infl", true)
	j.mundo.add_child(b)
	j.corpos.append(b)
	return b


func pedra(pos: Vector3, escala: float) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	b.freeze = true
	b.mass = 30.0 * escala
	var mi := Modelos.peca("pedra%d" % (rng.randi() % 4), escala)
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var esf := SphereShape3D.new()
	esf.radius = escala * 0.8
	cs.shape = esf
	b.add_child(cs)
	b.position = pos
	b.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
	j.mundo.add_child(b)
	j.corpos.append(b)
	return b


func _cercas() -> void:
	# cercas de madeira na beira da trilha de entrada
	var a := Vector2(-4, 58)
	var b := Vector2(2, 28)
	var dir := (b - a).normalized()
	for lado in [-1, 1]:
		for k in 14:
			if k == 6 or k == 7:
				continue
			var p: Vector2 = a + dir * (k * 2.0) + dir.orthogonal() * 3.4 * lado
			_cerca(Vector3(p.x, altura(p.x, p.y), p.y), atan2(dir.x, dir.y))


func _cerca(pos: Vector3, giro: float) -> void:
	objeto("cerca", pos + Vector3(0, 0.45, 0), giro, 4.0, Vector3(0.2, 1.2, 2.0), 0.0)


## Objeto solto do vilarejo (barril, carroça...): voa e quebra a cena como todo o resto.
func objeto(nome: String, pos: Vector3, giro: float, massa: float, tam: Vector3, meio_y: float, esc := 1.0) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	b.freeze = true
	b.mass = massa
	var mi := Modelos.peca(nome, esc)
	if Arte.leve and tam.length() < 3.0 and not nome.begins_with("praca"):
		mi.visibility_range_end = 45.0      # miudeza longe não aparece mesmo
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = tam * esc
	cs.shape = f
	cs.position.y = meio_y * esc
	b.add_child(cs)
	b.position = pos
	b.rotation.y = giro
	if not (nome in ["fonte", "poco", "lampiao"] or nome.begins_with("praca")):
		b.set_meta("infl", true)
	j.mundo.add_child(b)
	j.corpos.append(b)
	return b


func _no_chao(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, altura(x, z) + y, z)


func _objetos(praca: Vector2) -> void:
	var px := praca.x
	var pz := praca.y
	for f in 3:
		for k in 12:
			var ang := (k + 0.5) * TAU / 12
			var r: float = 2.4 + [1.5, 5.5, 9.0][f] * 0.42
			var o := objeto("praca_%d_%d" % [f, k], _no_chao(px + sin(ang) * r, pz + cos(ang) * r), 0.0, 6.0, Vector3(1.4, 0.12, 1.4), 0.0)
			o.set_meta("baixo", true)
	objeto("fonte", _no_chao(px, pz), 0.4, 80.0, Vector3(3.6, 1.8, 3.6), 0.6)
	objeto("banca", _no_chao(px - 6.0, pz + 4.2), 2.2, 14.0, Vector3(2.5, 2.4, 1.4), 1.2)
	objeto("banca", _no_chao(px + 6.4, pz + 3.2), -2.0, 14.0, Vector3(2.5, 2.4, 1.4), 1.2)
	objeto("carroca", _no_chao(px + 5.0, pz - 6.0), 0.6, 16.0, Vector3(2.4, 1.5, 1.6), 0.8)
	objeto("carroca", _no_chao(-1.0, 40.0), 1.2, 16.0, Vector3(2.4, 1.5, 1.6), 0.8)
	objeto("poco", _no_chao(-15.0, 5.0), 0.5, 50.0, Vector3(2.0, 2.6, 2.0), 1.3)
	objeto("placa", _no_chao(5.6, 27.0), 0.3, 5.0, Vector3(0.6, 1.7, 0.3), 0.85)
	objeto("placa", _no_chao(3.0, -27.0), 2.8, 5.0, Vector3(0.6, 1.7, 0.3), 0.85)
	for a in 4:
		var ang := a * TAU / 4 + 0.75
		objeto("lampiao", _no_chao(px + cos(ang) * 7.0, pz + sin(ang) * 7.0), -ang + PI, 8.0, Vector3(0.3, 2.8, 0.3), 1.4)
	# barris, caixotes, feno e abóboras perto das casas
	for c in planos.slice(0, 5):
		var ang := rng.randf() * TAU
		var meio: Vector2 = c[0] + Vector2(cos(ang), sin(ang)) * (c[1] + 0.8)
		for k in 6:
			var x := meio.x + rng.randf_range(-1.8, 1.8)
			var z := meio.y + rng.randf_range(-1.8, 1.8)
			match k:
				0, 1:
					objeto("barril", _no_chao(x, z, 0.48), rng.randf() * TAU, 5.0, Vector3(0.7, 1.0, 0.7), 0.0)
				2, 3:
					objeto("caixote", _no_chao(x, z, 0.42), rng.randf() * TAU, 5.0, Vector3(0.95, 0.95, 0.95), 0.0, 0.9)
				4:
					objeto("feno", _no_chao(x, z, 0.55), rng.randf() * TAU, 4.0, Vector3(1.1, 1.1, 1.1), 0.0)
				5:
					objeto("abobora", _no_chao(x, z), rng.randf() * TAU, 1.5, Vector3(0.5, 0.4, 0.5), 0.2, 1.3)
	# mato: arbustos, samambaias, cogumelos, troncos e tocos
	for k in 130:
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * rng.randf_range(12.0, 72.0)
		if _perto_de_construcao(p, 1.5) or dist_trilha(p) < 3.0:
			continue
		var pos := _no_chao(p.x, p.y)
		var giro := rng.randf() * TAU
		match k % 10:
			0, 1, 2, 3:
				objeto("arbusto%d" % (k % 3), pos, giro, 2.0, Vector3(1.0, 0.9, 1.0), 0.45, rng.randf_range(0.8, 1.4))
			8:
				objeto("tronco_caido", pos, giro, 15.0, Vector3(3.0, 0.6, 0.6), 0.35)
			9:
				objeto("toco", pos, giro, 15.0, Vector3(0.7, 0.6, 0.7), 0.3)
			_:
				objeto("cogumelos" if k % 10 == 7 else "samambaia", pos, giro, 0.5, Vector3(0.4, 0.2, 0.4), 0.1, rng.randf_range(1.0, 1.7))


## Montanhas nevadas e bosque ao longe.
func _horizonte() -> void:
	for k in 15:
		var a := k * TAU / 15.0 + rng.randf_range(-0.12, 0.12)
		var r := rng.randf_range(195.0, 250.0)
		var l := rng.randf_range(75.0, 115.0)
		var mi := Modelos.peca("montanha%d" % (k % 3), l, rng.randf() * TAU)
		mi.scale.y = l * rng.randf_range(0.85, 1.35)
		mi.position = Vector3(cos(a) * r, 2.0, sin(a) * r)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.mundo.add_child(mi)
	# bosque na encosta que cerca a arena
	# (no celular em 9 gomos por espécie: só desenha o lado para onde a câmera olha, com menos detalhe longe)
	var gomos := 9 if Arte.leve else 1
	for nome in ["carvalho0", "carvalho1", "betula", "outono", "pinheiro0", "pinheiro1", "pinheiro0"]:
		for s in gomos:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Modelos.malha(nome)
			mm.instance_count = 45 / gomos
			var meio := Vector3(cos((s + 0.5) * TAU / gomos), 0, sin((s + 0.5) * TAU / gomos)) * (96.0 if Arte.leve else 0.0)
			for k in mm.instance_count:
				var a := (s + rng.randf()) * TAU / gomos
				var r := rng.randf_range(79.0, 114.0)
				var x := cos(a) * r
				var z := sin(a) * r
				var e := rng.randf_range(1.2, 2.1)
				mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(e, e, e)), Vector3(x, altura(x, z) - 0.2, z) - meio))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = meio
			if Arte.leve:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			j.mundo.add_child(mmi)
