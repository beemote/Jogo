class_name Supremo extends Node3D
## Motor das habilidades supremas: camadas com hora marcada em quadros (30 por segundo).
## O quadro manda em tudo: ir ao quadro N desenha sempre a mesma coisa, então dá para comparar com a referência.
## Eixos: a habilidade nasce em (0,0,0) e vai para +Z.
const RU := preload("res://texturas/sup/ruido4.png")
const MAPA := {"sangue": preload("res://texturas/sup/circulo_sangue.png"), "arcano": preload("res://texturas/sup/circulo_arcano.png"), "runas": preload("res://texturas/sup/runas.png"), "numeros": preload("res://texturas/sup/numeros.png"), "lua": preload("res://texturas/sup/lua.png"),
	"tecno": preload("res://texturas/sup/tecno.png"), "mira": preload("res://texturas/sup/mira.png"), "astro": preload("res://texturas/sup/astro.png"), "relogio": preload("res://texturas/sup/relogio.png"), "carta": preload("res://texturas/sup/carta.png"), "asas": preload("res://texturas/sup/asas.png"), "estrela": preload("res://texturas/sup/estrela.png")}
const PAL := {
	"rubro": ["5a0205", "c40a0c", "ff5a1e", "fff3a0"], "rubro2": ["3a0306", "b01016", "ff4a34", "ffd9c8"], "brasa": ["2a0503", "a01a08", "ff7a1c", "fff0a0"],
	"prata": ["24203a", "6a5fa8", "c9c2f2", "ffffff"], "cinza": ["22222a", "4c4a5c", "8d8a9c", "d8d6e4"], "nanquim": ["000000", "050508", "101018", "2a2a38"],
	"violeta": ["1c0a3c", "5a22b0", "b07af0", "fff0ff"], "azulado": ["06103c", "1a3ad0", "5a90ff", "f0f6ff"], "carmim": ["2c0410", "b0142a", "ff5a6a", "ffe8f0"], "orla": ["4a0838", "e0308a", "ffa8d8", "fff6fc"], "caco": ["8a82a0", "5a40a0", "a070ff", "f0e0ff"], "nevoa_v": ["150a24", "3c1f66", "6a3fa0", "b28ae0"],
	"agua": ["18283c", "33566e", "46c4d4", "eaf4fa"], "espuma": ["20262e", "6a7684", "bcc8d4", "fbfdff"], "serpente": ["14141e", "464a62", "aeb4ca", "ffffff"],
	"sangue": ["240004", "8a0414", "d81c28", "ff5448"], "cipo": ["2a0405", "a81408", "f0501c", "ffa860"], "lua": ["2c0008", "780312", "b80c22", "e02838"], "tinta": ["040001", "160105", "5a0614", "b01828"],
	"anil": ["07073a", "1c1cc0", "5a78ff", "f2f6ff"], "gelo": ["081e2a", "357c9c", "a4dcec", "ffffff"], "verde": ["04281e", "128a5c", "5ae0a0", "e0fff0"], "rosa": ["30061c", "b02060", "ff70a0", "ffe8f4"], "estrelas": ["03161e", "1c5a70", "8ad0e0", "ffffff"], "teal": ["04282a", "1a8c90", "7aeee4", "f2fffd"], "vidro_c": ["0a1618", "2c4a50", "8fb4b8", "e8ffff"], "braseiro": ["1e0203", "7c0c06", "d63a10", "ff7a34"],
	"terra": ["1c0f06", "7a3a12", "e08a34", "ffe8b4"], "poeira": ["1a1510", "4a3c2e", "94806a", "dccbb0"], "ouro": ["3a1e02", "b8680c", "ffc440", "fffbe4"], "breu": ["0a0418", "3a1470", "9048e0", "f0d8ff"], "fumo_b": ["060310", "180a30", "3a1c66", "7a48b8"], "peste": ["0c1a03", "3e7c0a", "a0dc28", "f8ffc0"], "gas": ["0a1204", "28460c", "5c861c", "a8c850"],
	"vento": ["04262a", "148a84", "6cecd0", "f4fffb"], "folha": ["0a2408", "2c8a24", "8ae050", "f6ffc8"], "neve": ["1c2c38", "5a8098", "b4d8e8", "ffffff"], "aco": ["1a2038", "4a62a8", "b8ccf8", "ffffff"], "flor": ["3a0822", "c02a70", "ff86b8", "fff0f6"],
	"lapis": ["02020e", "0a14b0", "2c5aff", "c8e4ff"], "rubi": ["140003", "b00812", "ff2c3c", "ffd8dc"], "lotus": ["2a0630", "a81c98", "ff62cc", "ffe8fb"], "espectro": ["021a16", "0c8a70", "34f0c4", "eafff9"], "solar": ["2a1c06", "a07628", "f4d68c", "fffaf0"]}
static var _sh := {}
static var _ma := {}
var L := []           # camadas
var F0 := 541.0       # quadro em que começa
var F1 := 800.0       # quadro em que acaba
var q := 541.0
var anda := false     # avança sozinho (no jogo)
var leve := false     # menos partículas
var ritmo := 1.0
var marcas := []      # [quadro, Callable]: dano, tremor, som
var perto := Vector3(0, 0, -1)   # direção da câmera, no chão, nos eixos da habilidade

var _rel: ImageTexture = null
var _rel_a := Vector4.ZERO
var dono = null
var segue := false    # acompanha quem lançou
var ao_fim := Callable()   # quem guarda a habilidade pronta para a próxima vez
static var _tubos := {}   # malhas caras de fazer ficam guardadas para a próxima vez
static var _lote := ""
static var _vez := 0
## guarda a altura do chão em volta, para círculos, mar e raízes acompanharem o terreno
func terreno(chao: Callable, raio_m: float, n := 40) -> void:
	var im := Image.create(n, n, false, Image.FORMAT_RH); var y0 := position.y
	for j in n: for i in n: im.set_pixel(i, j, Color(chao.call(position.x + ((i + 0.5) / n - 0.5) * raio_m * 2.0, position.z + ((j + 0.5) / n - 0.5) * raio_m * 2.0) - y0, 0, 0))
	_rel = ImageTexture.create_from_image(im); _rel_a = Vector4(position.x, position.z, raio_m * 2.0, 0.06)
func assenta() -> void:   ## a habilidade guardada volta em outro lugar: troca o relevo das camadas
	for d in L: if d.m: d.m.set_shader_parameter("relevo", _rel); d.m.set_shader_parameter("rel_a", _rel_a)
static func shader(n: String) -> Shader:
	if not _sh.has(n): _sh[n] = load("res://shaders/sup/%s.gdshader" % n)
	return _sh[n]
static func _malha(n: String) -> Mesh:
	if _ma.has(n): return _ma[n]
	var m: Mesh
	match n:
		"chao": m = PlaneMesh.new(); m.size = Vector2(2, 2)
		"chao_g": m = PlaneMesh.new(); m.size = Vector2(2, 2); m.subdivide_width = 22; m.subdivide_depth = 22
		"mar": m = PlaneMesh.new(); m.size = Vector2(2, 2); m.subdivide_width = 72; m.subdivide_depth = 72
		"pe": m = QuadMesh.new(); m.size = Vector2(2, 2)
		"placa": m = QuadMesh.new(); m.size = Vector2(1, 1); m.center_offset = Vector3(0, 0.5, 0)
		"bola": m = SphereMesh.new(); m.radius = 1.0; m.height = 2.0; m.radial_segments = 64; m.rings = 32
		"meia": m = _meia()
		"tubo": m = _cil(1.0, 1.0)
		"funil": m = _cil(1.0, 0.35)
		"boca": m = _cil(0.55, 1.0)
		"caixa": m = _caixa()
		"fita": m = _fita()
		"pedra": m = _pedra()
	_ma[n] = m; return m
static func _cil(b: float, t: float) -> Mesh:   ## parede em pé, UV.y 0 no alto
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for k in 49:
		var a := TAU * k / 48.0; var d := Vector3(cos(a), 0, sin(a))
		for j in 2: v.append(d * (t if j == 0 else b) + Vector3(0, 1 - j, 0)); n.append(d); u.append(Vector2(k / 48.0, j))
		if k < 48: var i := k * 2; ix.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])
	return _arr(v, n, u, ix)
static func _arr(v, n, u, ix, u2 = null) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = ix
	if u2 != null: a[Mesh.ARRAY_TEX_UV2] = u2
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
static func _meia() -> Mesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for j in 25:
		for k in 81:
			var a := TAU * k / 80.0; var h := PI / 2 * j / 24.0; var d := Vector3(cos(a) * sin(h), cos(h), sin(a) * sin(h)); v.append(d); n.append(d); u.append(Vector2(k / 80.0, j / 24.0))
			if j < 24 and k < 80: var i := j * 81 + k; ix.append_array([i, i + 1, i + 81, i + 81, i + 1, i + 82])
	return _arr(v, n, u, ix)
static func _petala_malha() -> Mesh:   ## pétala de rosa: concha com a beira virada; nasce na origem e sobe
	if _ma.has("petala"): return _ma.petala
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for j in 13:
		for k in 13:
			var y := j / 12.0; var x := k / 6.0 - 1.0; var l := 0.62 * sin(PI * pow(y, 0.62) * 0.86 + 0.12) * (1.0 + 0.05 * sin(k * 2.6 + j)); v.append(Vector3(x * l, y * 1.15 + 0.06 * absf(x) * -y, 0.34 * sin(y * 2.3) - 0.42 * x * x * l - 0.30 * pow(maxf(y - 0.72, 0) * 3.0, 2.0) * -1.0)); u.append(Vector2(k / 12.0, y))
	for j in 13:
		for k in 13: var a := v[mini(k + 1, 12) + j * 13] - v[maxi(k - 1, 0) + j * 13]; var b := v[k + mini(j + 1, 12) * 13] - v[k + maxi(j - 1, 0) * 13]; n.append(a.cross(b).normalized())
	for j in 12:
		for k in 12: var i := j * 13 + k; ix.append_array([i, i + 1, i + 13, i + 13, i + 1, i + 14])
	_ma["petala"] = _arr(v, n, u, ix); return _ma.petala
static func _caixa() -> Mesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for b in [Basis(), Basis(Vector3.UP, PI / 2), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2), Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.RIGHT, -PI / 2)]:
		var i := v.size(); for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: v.append(b * Vector3(c.x, c.y, 1) * 0.5); n.append(b * Vector3(0, 0, 1)); u.append(c * 0.5 + Vector2(0.5, 0.5))
		ix.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])
	return _arr(v, n, u, ix)
static func _fita() -> Mesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for k in 41:
		for j in 2: v.append(Vector3(k / 40.0, j, 0)); n.append(Vector3(0, 0, 1)); u.append(Vector2(k / 40.0, j))
		if k < 40: var i := k * 2; ix.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])
	return _arr(v, n, u, ix)
static func _pedra() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var r := RandomNumberGenerator.new(); r.seed = 4; var p := []
	for k in 8: p.append(Vector3((k & 1) - 0.5, ((k >> 1) & 1) - 0.5, ((k >> 2) & 1) - 0.5) * Vector3(r.randf_range(0.6, 1.2), r.randf_range(0.7, 1.3), r.randf_range(0.5, 1.1)))
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		for i in [0, 1, 2, 0, 2, 3]: st.add_vertex(p[f[i]])
	st.generate_normals(); return st.commit()
## tubo seguindo pontos: raio por ponto; "tranca" fios torcidos em volta do caminho
static func tubo(pts: Array, raio: Callable, fios := 1, torce := 0.0, larg := 0.0, passos := 96, lados := 9) -> ArrayMesh:
	_vez += 1; var ch := "%s_%d" % [_lote, _vez]; if _lote != "" and _tubos.has(ch): return _tubos[ch]
	var c := Curve3D.new(); c.bake_interval = 0.1
	for k in pts.size():
		var a: Vector3 = pts[maxi(k - 1, 0)]; var b: Vector3 = pts[mini(k + 1, pts.size() - 1)]; var tg := (b - a) / 6.0; c.add_point(pts[k], -tg, tg)
	var l := c.get_baked_length(); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array()
	for f in fios:
		var up := Vector3.UP; var b0 := v.size(); var cen := []
		var ref := Vector3.UP
		for i in passos + 1:
			var k := i / float(passos); var p := c.sample_baked(l * k, true); var d := (c.sample_baked(minf(l * k + 0.05, l), true) - c.sample_baked(maxf(l * k - 0.05, 0), true)).normalized()
			up = (ref - d * ref.dot(d)).normalized(); if up.length() < 0.5: up = d.cross(Vector3.RIGHT).normalized()
			ref = up; var a := TAU * (f / float(fios) + k * torce); var fora := (up * cos(a) + d.cross(up) * sin(a)); cen.append(p + fora * larg * (0.35 + 0.65 * sin(PI * clampf(k * 1.1, 0, 1))))
		up = Vector3.UP
		for i in passos + 1:
			var k := i / float(passos); var d: Vector3 = (cen[mini(i + 1, passos)] - cen[maxi(i - 1, 0)]).normalized(); up = (up - d * up.dot(d)).normalized(); if up.length() < 0.5: up = d.cross(Vector3.RIGHT).normalized()
			var s := d.cross(up); var r: float = raio.call(k)
			for j in lados + 1: var a := TAU * j / lados; var nn := up * cos(a) + s * sin(a); v.append(cen[i] + nn * r); n.append(nn); u.append(Vector2(k, j / float(lados))); u2.append(Vector2(r, f))
			if i < passos:
				for j in lados: var o := b0 + i * (lados + 1) + j; ix.append_array([o, o + 1, o + lados + 1, o + lados + 1, o + 1, o + lados + 2])
	var m := _arr(v, n, u, ix, u2); m.set_meta("l", l); m.set_meta("c", c); if _lote != "": _tubos[ch] = m
	return m

static func mat(sh: String, pal: String, pars := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader(sh); m.set_shader_parameter("ruido", RU)
	for k in 4: m.set_shader_parameter("c%d" % k, Color(PAL[pal][k]))
	for k in pars:
		var v = pars[k]; if k == "mapa": v = MAPA[v]
		if k == "outra": v = Color(v)
		m.set_shader_parameter(k, v)
	if sh == "part": m.set_shader_parameter("numeros", MAPA.numeros)
	return m
## põe uma camada: shader, malha, cores, do quadro a ao quadro b. o: parâmetros do shader + pos/esc/rot; cur: curvas [[quadro, valor], …]
func c(sh: String, malha, pal: String, a: float, b: float, o := {}, cur := {}) -> Node3D:
	var pa := o.duplicate(); for k in ["pos", "esc", "rot", "pai", "ord"]: pa.erase(k)
	if _rel and malha is String and malha == "chao": malha = "chao_g"; if sh == "moldura": pa["no_chao"] = 1.0
	var i := MeshInstance3D.new(); i.mesh = _malha(malha) if malha is String else malha; i.material_override = mat(sh, pal, pa); return _poe(i, a, b, o, cur)
func _poe(i: Node3D, a: float, b: float, o: Dictionary, cur: Dictionary) -> Node3D:
	if i is GeometryInstance3D:
		if _rel and i.material_override is ShaderMaterial: i.material_override.set_shader_parameter("relevo", _rel); i.material_override.set_shader_parameter("rel_a", _rel_a)
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.extra_cull_margin = 60.0; i.sorting_offset = o.get("ord", 0.0)
	(o.get("pai", self) as Node3D).add_child(i); i.position = o.get("pos", Vector3.ZERO); i.rotation = o.get("rot", Vector3.ZERO)
	var e = o.get("esc", 1.0); i.scale = e if e is Vector3 else Vector3.ONE * e
	i.visible = false; L.append({"n": i, "a": a, "b": b, "cur": cur, "m": i.material_override if i is GeometryInstance3D and i.material_override is ShaderMaterial else null}); return i
## risco reto de luz (torto 0) ou relâmpago entre dois pontos
func raio(pal: String, a: float, b: float, de: Vector3, ate: Vector3, gros: float, o := {}, cur := {}) -> Node3D:
	o = {"torto": 0.0, "semente": L.size() * 1.0}.merged(o, true); o["pos"] = de; o["ate"] = ate - de; o["grossura"] = gros; return c("eletr", "fita", pal, a, b, o, cur)
## corrente de elos de ferro
func corrente(a: float, b: float, de: Vector3, ate: Vector3, barriga: float, cur := {}) -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.045; t.outer_radius = 0.11; t.rings = 10; t.ring_segments = 6; var n := int(de.distance_to(ate) / 0.17); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = t; mm.instance_count = n
	var f := (ate - de).normalized(); var lado := f.cross(Vector3.UP).normalized()
	for k in n: var x := k / float(n - 1); mm.set_instance_transform(k, Transform3D(Basis(f, lado, f.cross(lado)).rotated(f, PI / 2 * (k % 2)) * Basis.from_scale(Vector3(1.35, 1, 1)), de.lerp(ate, x) - Vector3(0, sin(PI * x) * barriga, 0)))
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; var m := StandardMaterial3D.new(); m.albedo_color = Color("8a90a0"); m.metallic = 0.4; m.roughness = 0.45; m.emission_enabled = true; m.emission = Color("2a3040"); i.material_override = m; _poe(i, a, b, {}, cur)
## parede em pé do ponto a ao ponto b
func parede(sh: String, pal: String, a: float, b: float, de: Vector3, ate: Vector3, alt: float, o := {}, cur := {}) -> Node3D:
	var d := ate - de; o = o.duplicate(); o["pos"] = (de + ate) * 0.5; o["rot"] = Vector3(0, -atan2(d.z, d.x), 0); o["esc"] = Vector3(d.length(), alt, 1); return c(sh, "placa", pal, a, b, o, cur)
## partículas; vida e atraso em quadros
func p(n: int, malha_tipo: int, pal: String, a: float, b: float, o := {}, cur := {}) -> Node3D:
	var pa := {"vida": o.get("vida", b - a) / 30.0, "atraso": o.get("atraso", 0.0) / 30.0}; for k in o: if not k in ["pos", "esc", "rot", "pai", "vida", "atraso", "ord", "pedra", "semente"]: pa[k] = o[k]
	var pedra: bool = o.get("pedra", false); if not pedra: pa["tipo"] = malha_tipo
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _malha("pedra" if pedra else "pe"); mm.instance_count = maxi(4, int(n * (0.4 if leve else 1.0))); var r := RandomNumberGenerator.new(); r.seed = int(o.get("semente", L.size() * 77 + 5))
	for k in mm.instance_count: mm.set_instance_transform(k, Transform3D()); mm.set_instance_custom_data(k, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	mm.custom_aabb = AABB(Vector3.ONE * -60, Vector3.ONE * 120); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat("lasca" if pedra else "part", pal, pa); return _poe(i, a, b, o, cur)
## luz de verdade, que pinta o piso e as pessoas
func luz(cor: String, a: float, b: float, pos: Vector3, raio: float, cur: Dictionary) -> void:
	var l := OmniLight3D.new(); l.light_color = Color(cor); l.omni_range = raio; l.omni_attenuation = 1.0; l.light_specular = 0.6; _poe(l, a, b, {"pos": pos}, cur)
func marca(f: float, fn: Callable) -> void: marcas.append([f, fn, false])

static func val(l: Array, f: float):   ## interpola a curva; número e vetor podem se misturar
	if f <= l[0][0]: return l[0][1] if l[0][1] is Vector3 else float(l[0][1])
	for k in range(1, l.size()):
		if f <= l[k][0]:
			var a = l[k - 1][1]; var b = l[k][1]; var x: float = (f - l[k - 1][0]) / maxf(l[k][0] - l[k - 1][0], 0.001)
			if a is Vector3 or b is Vector3: return (a if a is Vector3 else Vector3.ONE * a).lerp(b if b is Vector3 else Vector3.ONE * b, x)
			return lerpf(a, b, x)
	return l[-1][1] if l[-1][1] is Vector3 else float(l[-1][1])
func vai(f: float) -> void:
	q = f
	for d in L:
		var n: Node3D = d.n; var on: bool = f >= d.a and f < d.b; n.visible = on
		if not on: continue
		if d.m: d.m.set_shader_parameter("t", (f - d.a) / 30.0 + (0.0 if n is MultiMeshInstance3D else fmod(d.a * 0.37, 9.0)))
		for k in d.cur:
			if k == "fn": d.cur.fn.call(n, f); continue
			var v = val(d.cur[k], f)
			match k:
				"pos": n.position = v
				"rot": n.rotation = v
				"esc": n.scale = (v if v is Vector3 else Vector3.ONE * float(v)).max(Vector3.ONE * 0.0001)
				"luz": (n as OmniLight3D).light_energy = v
				_: d.m.set_shader_parameter(k, v)
func _process(dt: float) -> void:
	if not anda: return
	if segue and is_instance_valid(dono): position = dono.position
	vai(q + dt * 30.0 * ritmo)
	for m in marcas:
		if not m[2] and q >= m[0]: m[2] = true; m[1].call()
	if q >= F1:
		if ao_fim.is_valid(): ao_fim.call(self)
		else: queue_free()
