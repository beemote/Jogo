class_name Mundo extends Node3D
## Chão, água, vegetação, cidade, colisão e luz do dia.
const T := 640
const M := 320.0
var alturas: PackedFloat32Array
var bloq: PackedByteArray
var regiao: PackedByteArray
var grade := AStarGrid2D.new()
var dados := {}
var agua := 0.35
var recursos: Array = []
var pontes: Array = []
var sol: DirectionalLight3D
var amb: WorldEnvironment
var mapa_tex: Texture2D
var _grama := {}
var _tufo: Mesh
var _peso0: Image
var luzes: Array = []
var inst = null            ## masmorra ou arena aberta (fica em x > 500)
static var nivel_inst := 1

func _im(n: String) -> Image: return (load("res://dados/%s.png" % n) as Texture2D).get_image()

func montar(passo: Callable) -> void:
	var b := FileAccess.get_file_as_bytes("res://dados/altura.bin")
	alturas.resize(641 * 641)
	for i in alturas.size(): alturas[i] = b.decode_u16(i * 2) * 60.0 / 65535.0 - 10.0
	var img := Image.create_from_data(641, 641, false, Image.FORMAT_RF, alturas.to_byte_array()); img.convert(Image.FORMAT_RH)
	var tal := ImageTexture.create_from_image(img)
	dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/mundo.json")); agua = dados.agua; if dados.has("pouso"): pouso = Vector2(dados.pouso[0], dados.pouso[1])
	var bi := _im("bloqueio"); bi.convert(Image.FORMAT_L8); bloq = bi.get_data()
	var ri := _im("regiao"); ri.convert(Image.FORMAT_L8); regiao = ri.get_data()
	mapa_tex = load("res://dados/mapa.png"); await passo.call(0.1, "Erguendo o relevo")
	_chao(tal); await passo.call(0.2, "Espalhando a mata")
	var n := 0
	var obj: Dictionary = dados.objetos
	for nome in obj:
		_espalha(nome, obj[nome]); n += 1
		if n % 6 == 0: await passo.call(0.2 + 0.45 * n / obj.size(), "Espalhando a mata" if n < 20 else "Levantando Porto Ipê")
	for p in obj.get("ponte", []): pontes.append(p)
	for r in dados.recursos: recursos.append({"id": r[0], "t": int(r[1]), "p": Vector3(r[2], agua if r[0] == "peixe" else h(r[2], r[3]), r[3]), "g": r[4], "e": r[5], "cheio": 0, "tot": 0, "volta": 0.0, "no": null})
	await passo.call(0.7, "Abrindo caminhos"); _caminhos(); _luz(); _tufo = Pecas.malha("tufo"); _peso0 = _im("chao_0")

func h(x: float, z: float) -> float:
	if x > 500: return 2.0
	x = clampf(x + M, 0, 639.9); z = clampf(z + M, 0, 639.9)
	var i := int(x); var j := int(z); var u := x - i; var v := z - j
	var a := alturas[j * 641 + i]; var b := alturas[j * 641 + i + 1]; var c := alturas[(j + 1) * 641 + i]; var d := alturas[(j + 1) * 641 + i + 1]
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)
func chao(x: float, z: float) -> float:  ## altura onde se pisa (contando pontes)
	var y := h(x, z)
	if y < 1.6:
		for p in pontes:
			var d := Vector2(x - p[0], z - p[1]).rotated(p[2])
			if absf(d.x) < 1.5 and absf(d.y) < 3.4 * p[3]: y = maxf(y, 1.0 + 0.35 + 0.35 * cos(d.y / p[3] * 0.45))
	return maxf(y, agua - 0.55)
func livre(x: float, z: float) -> bool:
	if x > 500: return inst != null and inst.livre(x, z)
	var i := int(floor(x + M)); var j := int(floor(z + M))
	return i >= 0 and j >= 0 and i < T and j < T and bloq[j * T + i] < 128
func cabe(p: Vector3, r := 0.32) -> bool: return livre(p.x - r, p.z) and livre(p.x + r, p.z) and livre(p.x, p.z - r) and livre(p.x, p.z + r)
func reg(x: float, z: float) -> int: return int(round(regiao[clampi(int(z + M), 0, T - 1) * T + clampi(int(x + M), 0, T - 1)] / 60.0))
static var pouso := Vector2(9999, 9999)   ## acampamento onde o jogo começa
static func perto_pouso(x: float, z: float, r := 40.0) -> bool: return Vector2(x, z).distance_to(pouso) < r
static func faixa(x: float, z: float) -> int:
	if x > 500: return nivel_inst
	if perto_pouso(x, z): return 1
	var r := Vector2(x, z).length(); var t := 1
	for v in [72, 112, 165, 220, 268]: if r > v: t += 1
	return t
func na_cidade(p: Vector3) -> bool: return absf(p.x) < 47 and absf(p.z) < 47

func _caminhos() -> void:
	grade.region = Rect2i(0, 0, T, T); grade.cell_size = Vector2.ONE; grade.offset = Vector2(-M + 0.5, -M + 0.5); grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; grade.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; grade.update()
	for j in T: for i in T: if bloq[j * T + i] >= 128: grade.set_point_solid(Vector2i(i, j))
func cel(p: Vector3) -> Vector2i: return Vector2i(clampi(int(floor(p.x + M)), 0, T - 1), clampi(int(floor(p.z + M)), 0, T - 1))
func reta(a: Vector3, b: Vector3) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z); var n := int(d.length() / 0.4) + 1
	for k in n + 1: var q := a.lerp(b, float(k) / n); if not cabe(q, 0.28): return false
	return true
func perto_livre(p: Vector3, rm := 6) -> Vector3:
	if cabe(p): return p
	for r in range(1, rm * 2): for k in 12: var q := p + Vector3(cos(k * TAU / 12), 0, sin(k * TAU / 12)) * r * 0.5; if cabe(q): return q
	return p
func rota(a: Vector3, b: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array()
	if reta(a, b): o.append(b); return o
	if (a.x > 500) != (b.x > 500): return o
	b = perto_livre(b); a = perto_livre(a, 3)
	if a.x < 500 and a.distance_to(b) > 90: b = a + (b - a).limit_length(90); b = perto_livre(b)
	var c: PackedVector2Array = inst.grade.get_point_path(inst.cel(a), inst.cel(b), true) if a.x > 500 and inst else grade.get_point_path(cel(a), cel(b), true)
	var ant := a; var k := 0
	while k < c.size():
		var j := k
		while j + 1 < c.size() and j - k < 24 and reta(ant, Vector3(c[j + 1].x, 0, c[j + 1].y)): j += 1
		ant = Vector3(c[j].x, 0, c[j].y); o.append(ant); k = j + 1
	return o
func solida(p: Vector3, s: bool) -> void:
	var c := cel(p); bloq[c.y * T + c.x] = 255 if s else 0; grade.set_point_solid(c, s)

func _chao(tal: Texture2D) -> void:
	var t := (load("res://texturas/chao.png") as Texture2D).get_image(); var L: Array[Image] = []
	for k in 8: var q := t.get_region(Rect2i(0, 512 * k, 512, 512)); q.convert(Image.FORMAT_RGB8); q.generate_mipmaps(); L.append(q)
	var arr := Texture2DArray.new(); arr.create_from_images(L)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/chao.gdshader"); m.set_shader_parameter("altura", tal); m.set_shader_parameter("chao", arr); m.set_shader_parameter("mapa0", load("res://dados/chao_0.png")); m.set_shader_parameter("mapa1", load("res://dados/chao_1.png")); m.set_shader_parameter("ruido", load("res://texturas/ruido.png")); m.set_shader_parameter("agua", agua)
	var p := PlaneMesh.new(); p.size = Vector2(32, 32); p.subdivide_width = 31; p.subdivide_depth = 31; p.material = m
	var am := ShaderMaterial.new(); am.shader = load("res://shaders/agua.gdshader"); am.set_shader_parameter("altura", tal); am.set_shader_parameter("ruido", load("res://texturas/ruido.png")); am.set_shader_parameter("regiao", load("res://dados/regiao.png")); am.set_shader_parameter("agua", agua)
	var pa := PlaneMesh.new(); pa.size = Vector2(32, 32); pa.material = am
	for j in 20: for i in 20:
		var c := Vector3(i * 32 - 304, 0, j * 32 - 304); var mn := 99.0; var mx := -99.0
		for v in range(0, 33, 2): for u in range(0, 33, 2): var y := alturas[(j * 32 + v) * 641 + i * 32 + u]; mn = minf(mn, y); mx = maxf(mx, y)
		var o := MeshInstance3D.new(); o.mesh = p; o.position = c; o.custom_aabb = AABB(Vector3(-16, mn - 1, -16), Vector3(32, mx - mn + 2, 32)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
		if mn < agua: var w := MeshInstance3D.new(); w.mesh = pa; w.position = c + Vector3(0, agua, 0); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w)

func _espalha(nome: String, L: Array) -> void:
	var malha := Pecas.malha(nome); var g := {}
	for o in L:
		var k := Vector2i(int(floor(o[0] / 40.0)), int(floor(o[1] / 40.0)))
		if not g.has(k): g[k] = []
		g[k].append(o)
	for k in g:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha; mm.instance_count = g[k].size(); var c := Vector3(k.x * 40 + 20, 0, k.y * 40 + 20)
		for i in g[k].size():
			var o: Array = g[k][i]; var e: float = o[3]; var b := Basis(Vector3.UP, o[2])
			if nome == "ponte": b = b * Basis.from_scale(Vector3(1.15, 1, e))
			else: b = b.scaled(Vector3.ONE * e)
			var y: float = o[4] if o.size() > 4 else h(o[0], o[1])
			if nome in Dados.OFICINAS or nome.begins_with("casa") or nome in ["muralha", "torre", "portao", "fonte"]: y = 2.0
			mm.set_instance_transform(i, Transform3D(b, Vector3(o[0], y, o[1]) - c))
			if nome in ["poste", "fogueira", "forja", "fornalha", "casa_c", "cristal"]: luzes.append([Vector3(o[0], y + (2.5 if nome == "poste" else 1.4), o[1]), Color("7fd0ff") if nome == "cristal" else Color("ffb060"), nome == "fogueira"])
		var r := MultiMeshInstance3D.new(); r.multimesh = mm; r.position = c
		if nome in Pecas.FOLHA or nome == "seixos": r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.visibility_range_end = 62
		add_child(r)

## tufos de capim só em volta do jogador
func grama(p: Vector3) -> void:
	var c := Vector2i(int(floor(p.x / 14.0)), int(floor(p.z / 14.0))); var quer := {}
	if Jogo.opcoes.grama: for j in range(-2, 2): for i in range(-2, 3): quer[c + Vector2i(i, j)] = 1
	for k in _grama.keys():
		if not quer.has(k):
			_grama[k].queue_free(); _grama.erase(k)
	for k in quer:
		if not _grama.has(k):
			_grama[k] = _moita(k); return
func _moita(k: Vector2i) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = hash(k); var L := []
	for i in 110:
		var x := (k.x + r.randf()) * 14.0; var z := (k.y + r.randf()) * 14.0
		if absf(x) > 318 or absf(z) > 318: continue
		var w := _peso0.get_pixel(int(x + M), int(z + M)).r; var e := r.randf_range(0.6, 1.25)
		if w < 0.6 or not livre(x, z) or h(x, z) < agua + 0.3: continue
		L.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * r.randf_range(0.7, 1.1), e)), Vector3(x, h(x, z) - 0.03, z)))
	var n := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _tufo; mm.instance_count = L.size()
	for i in L.size(): mm.set_instance_transform(i, L[i]); mm.set_instance_color(i, Color(0.060, 0.115, 0.014) * r.randf_range(0.75, 1.35))
	n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n

func _luz() -> void:
	sol = DirectionalLight3D.new(); sol.shadow_enabled = Jogo.opcoes.sombras; sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sol.directional_shadow_max_distance = 46; sol.shadow_bias = 0.05; sol.shadow_normal_bias = 1.6; sol.shadow_opacity = 0.82; sol.directional_shadow_fade_start = 0.9; add_child(sol)
	amb = WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 1.6; e.fog_enabled = true; e.fog_density = 0.0; e.fog_mode = Environment.FOG_MODE_DEPTH if "FOG_MODE_DEPTH" in Environment else 0
	e.adjustment_enabled = true; e.adjustment_saturation = 1.0; e.adjustment_contrast = 1.04; e.glow_enabled = true; e.glow_intensity = 0.5; e.glow_bloom = 0.04; e.glow_hdr_threshold = 0.95; amb.environment = e; add_child(amb); hora(0.35)
const CEU := [[0.0, "20304f", 0.08, "3a4a78", 0.5], [0.21, "3a3a60", 0.12, "4a5078", 0.5], [0.27, "ffb684", 0.72, "988aa6", 0.48], [0.36, "ffe2b8", 0.88, "93a3bd", 0.46], [0.5, "fff2dc", 0.95, "a0b0c4", 0.48], [0.66, "ffe0b0", 0.92, "9aa2b8", 0.46], [0.75, "ffb07c", 0.80, "9c8ca6", 0.48], [0.81, "5a4a80", 0.15, "4a4f7c", 0.5], [1.0, "20304f", 0.08, "3a4a78", 0.5]]
func hora(t: float) -> float:
	var a = CEU[0]; var b = CEU[1]
	for k in CEU.size() - 1: if t >= CEU[k][0]: a = CEU[k]; b = CEU[k + 1]
	var f: float = clampf((t - a[0]) / (b[0] - a[0]), 0, 1); var n := clampf(1.0 - lerpf(a[2], b[2], f) / 0.7, 0, 1)
	sol.light_color = Color(a[1]).lerp(Color(b[1]), f); sol.light_energy = lerpf(a[2], b[2], f) + n * 0.42
	if n > 0.5: sol.light_color = sol.light_color.lerp(Color("8fb0ff"), 0.6)
	var dia := clampf((t - 0.24) / 0.54, 0, 1); var g := lerpf(-60, 60, dia) if n < 0.6 else 25.0
	sol.rotation_degrees = Vector3(-52 + absf(g) * 0.22, 20 + g, 0)
	var e := amb.environment; var c := Color(a[3]).lerp(Color(b[3]), f); e.ambient_light_color = c; e.ambient_light_energy = lerpf(a[4], b[4], f); e.background_color = c.darkened(0.35); e.fog_light_color = c
	if inst and inst.tipo != "arena":  # debaixo da terra: fundo preto e luz ambiente na cor da região
		var k: Color = inst.tema.luz.lerp(Color.WHITE, 0.45); e.background_color = Color(0.022, 0.018, 0.03); e.fog_light_color = e.background_color; e.ambient_light_color = k; e.ambient_light_energy = 0.36; sol.light_color = k; sol.light_energy = 0.3; sol.rotation_degrees = Vector3(-58, 70, 0)
	RenderingServer.global_shader_parameter_set("noite", n); return n
