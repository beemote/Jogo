class_name Mundo extends Node3D
## Chão, água, vegetação, cidade, colisão e luz do dia.
static var T := 640
static var M := 320.0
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

## O mapa carregado agora. Porto Ipê usa os arquivos antigos; o resto do continente vem de dados/z/*.zn
static var zona := {}
static var zonas := {}     ## id -> dados da zona no grafo do continente
static var base := 0       ## região parecida (som, masmorra, água)
var saidas: Array = []
static func carrega_continente() -> void:
	if zonas.is_empty(): for z in JSON.parse_string(FileAccess.get_file_as_string("res://dados/continente.json")): z.t = int(z.t); z.bio = int(z.bio); z.gx = int(z.gx); z.gy = int(z.gy); zonas[z.id] = z
static func eh_cidade() -> bool: return zona.get("tipo", "") == "cidade"
static func eh_porto() -> bool: return zona.get("id", "") == "porto_ipe"
func montar(passo: Callable) -> void:
	carrega_continente(); zona = zonas[Jogo.zona if zonas.has(Jogo.zona) else "porto_ipe"]; base = Dados.BASE_BIO[zona.bio]; pouso = Vector2(9999, 9999)
	var c0: Texture2D; var c1: Texture2D; var rt: Texture2D
	if eh_porto():
		T = 640; M = 320.0; var b := FileAccess.get_file_as_bytes("res://dados/altura.bin"); alturas.resize(641 * (T + 1))
		for i in alturas.size(): alturas[i] = b.decode_u16(i * 2) * 60.0 / 65535.0 - 10.0
		dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/mundo.json")); if dados.has("pouso"): pouso = Vector2(dados.pouso[0], dados.pouso[1])
		var bi := _im("bloqueio"); bi.convert(Image.FORMAT_L8); bloq = bi.get_data(); var ri := _im("regiao"); ri.convert(Image.FORMAT_L8); regiao = ri.get_data()
		mapa_tex = load("res://dados/mapa.png"); c0 = load("res://dados/chao_0.png"); c1 = load("res://dados/chao_1.png"); rt = load("res://dados/regiao.png"); _peso0 = _im("chao_0"); dados["saidas"] = []
		for l in LADOS: if zona.viz.has(l): dados.saidas.append({"l": l, "x": LADOS[l].x * 62.0 + LADOS[l].y * 8.0, "z": LADOS[l].y * 62.0 + LADOS[l].x * 8.0, "r": atan2(-LADOS[l].x, -LADOS[l].y), "para": zona.viz[l]})
	else:
		var f := FileAccess.open("res://dados/z/%s.zn" % zona.id, FileAccess.READ); f.get_32(); T = f.get_32(); M = T / 2.0; var B := []
		for k in 6: var n := f.get_32(); B.append(f.get_buffer(f.get_32()).decompress(n, FileAccess.COMPRESSION_DEFLATE))
		alturas.resize((T + 1) * (T + 1)); var q := 0
		for j in T + 1:
			var v := 0
			for i in T + 1: v += B[0].decode_s16(q * 2); alturas[q] = v * 60.0 / 16383.0 - 10.0; q += 1
		_peso0 = Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, B[1]); c0 = ImageTexture.create_from_image(_peso0); c1 = ImageTexture.create_from_image(Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, B[2]))
		bloq.resize(T * T); for k in T * T: bloq[k] = 255 if B[3][k >> 3] & (128 >> (k & 7)) else 0
		dados = JSON.parse_string(B[4].get_string_from_utf8()); var mi := Image.new(); mi.load_webp_from_buffer(B[5]); mapa_tex = ImageTexture.create_from_image(mi); var u := Image.create(4, 4, false, Image.FORMAT_L8); u.fill(Color8(60 * base, 0, 0)); rt = ImageTexture.create_from_image(u)
	agua = dados.agua; saidas = dados.saidas
	RenderingServer.global_shader_parameter_set("tom", Dados.TOM[zona.bio] if not eh_porto() else Vector3.ONE); var tc: Array = zona.get("cor", [1, 1, 1]); RenderingServer.global_shader_parameter_set("telha", Vector3(tc[0], tc[1], tc[2]))
	var img := Image.create_from_data(T + 1, T + 1, false, Image.FORMAT_RF, alturas.to_byte_array()); img.convert(Image.FORMAT_RH); var tal := ImageTexture.create_from_image(img)
	await passo.call(0.1, "Erguendo o relevo"); _chao(tal, c0, c1, rt); await passo.call(0.2, "Espalhando a mata")
	var n := 0; var obj: Dictionary = dados.objetos
	if not eh_cidade(): _ruinas(obj)
	for nome in obj:
		_espalha(nome, obj[nome]); n += 1
		if n % 6 == 0: await passo.call(0.2 + 0.45 * n / obj.size(), "Espalhando a mata" if n < 20 else "Levantando " + zona.nome)
	for p in obj.get("ponte", []): pontes.append(p)
	for r in dados.recursos: recursos.append({"id": r[0], "t": int(r[1]), "p": Vector3(r[2], agua if r[0] == "peixe" else h(r[2], r[3]), r[3]), "g": r[4], "e": r[5], "cheio": 0, "tot": 0, "volta": 0.0, "no": null})
	await passo.call(0.7, "Abrindo caminhos"); _caminhos(); _luz(); _tufo = Pecas.capim(); _contato()
const LADOS := {"N": Vector2(0, -1), "S": Vector2(0, 1), "L": Vector2(1, 0), "O": Vector2(-1, 0)}
const OPOSTO := {"N": "S", "S": "N", "L": "O", "O": "L"}
## onde se aparece ao chegar por um lado do mapa
func chegada(l: String) -> Vector3:
	for s in saidas: if s.l == l: var v: Vector2 = -LADOS[l] * 8.0 if not eh_porto() else LADOS[l] * -5.0; return perto_livre(Vector3(s.x + v.x, 0, s.z + v.y), 10)
	return perto_livre(Vector3(0, 0, 6.5) if eh_cidade() else Vector3(dados.centro[0], 0, dados.centro[1]), 14)
## próxima saída a tomar para chegar numa zona (busca em largura no grafo); "" se já está nela
static func caminho_zonas(de: String, para: String) -> Array:
	var ant := {de: ""}; var fila := [de]; var k := 0
	while k < fila.size() and not ant.has(para):
		for l in zonas[fila[k]].viz: var v: String = zonas[fila[k]].viz[l]; if not ant.has(v): ant[v] = fila[k]; fila.append(v)
		k += 1
	var r := []; var a := para
	while a != "" and ant.has(a): r.push_front(a); a = ant[a]
	return r

func h(x: float, z: float) -> float:
	if x > 500: return 2.0
	x = clampf(x + M, 0, T - 0.1); z = clampf(z + M, 0, T - 0.1)
	var i := int(x); var j := int(z); var u := x - i; var v := z - j
	var a := alturas[j * (T + 1) + i]; var b := alturas[j * (T + 1) + i + 1]; var c := alturas[(j + 1) * (T + 1) + i]; var d := alturas[(j + 1) * (T + 1) + i + 1]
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
func reg(x: float, z: float) -> int: return base if not eh_porto() else int(round(regiao[clampi(int(z + M), 0, T - 1) * T + clampi(int(x + M), 0, T - 1)] / 60.0))
static var pouso := Vector2(9999, 9999)   ## acampamento onde o jogo começa
static func perto_pouso(x: float, z: float, r := 40.0) -> bool: return Vector2(x, z).distance_to(pouso) < r
static func faixa(x: float, z: float) -> int:
	if x > 500: return nivel_inst
	if not eh_porto(): return 2 if eh_cidade() else int(zona.t)
	if perto_pouso(x, z): return 1
	var r := Vector2(x, z).length(); var t := 1
	for v in [72, 112, 165, 220, 268]: if r > v: t += 1
	return t
func na_cidade(p: Vector3) -> bool: return eh_cidade() and absf(p.x) < 47 and absf(p.z) < 47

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

func _chao(tal: Texture2D, c0: Texture2D, c1: Texture2D, rt: Texture2D) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/chao.gdshader"); m.set_shader_parameter("altura", tal); m.set_shader_parameter("cor", load("res://texturas/chao_cor.png")); m.set_shader_parameter("rel", load("res://texturas/chao_rel.png")); m.set_shader_parameter("mapa0", c0); m.set_shader_parameter("mapa1", c1); m.set_shader_parameter("lado", float(T)); m.set_shader_parameter("ruido", load("res://texturas/ruido.png")); m.set_shader_parameter("agua", agua)
	_chao_mat = m; var p := PlaneMesh.new(); p.size = Vector2(32, 32); p.subdivide_width = 31; p.subdivide_depth = 31; p.material = m
	var am := ShaderMaterial.new(); am.shader = load("res://shaders/agua.gdshader"); am.set_shader_parameter("altura", tal); am.set_shader_parameter("ruido", load("res://texturas/ruido.png")); am.set_shader_parameter("regiao", rt); am.set_shader_parameter("lado", float(T)); am.set_shader_parameter("agua", agua)
	var pa := PlaneMesh.new(); pa.size = Vector2(32, 32); pa.material = am
	for j in T / 32: for i in T / 32:
		var c := Vector3(i * 32 - M + 16, 0, j * 32 - M + 16); var mn := 99.0; var mx := -99.0
		for v in range(0, 33, 2): for u in range(0, 33, 2): var y := alturas[(j * 32 + v) * (T + 1) + i * 32 + u]; mn = minf(mn, y); mx = maxf(mx, y)
		var o := MeshInstance3D.new(); o.mesh = p; o.position = c; o.custom_aabb = AABB(Vector3(-16, mn - 1, -16), Vector3(32, mx - mn + 2, 32)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
		if mn < agua: var w := MeshInstance3D.new(); w.mesh = pa; w.position = c + Vector3(0, agua, 0); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w)

var _chao_mat: ShaderMaterial
const PE := {"casa": [5.6, 0.50], "carvalho": [2.7, 0.62], "salgueiro": [2.8, 0.6], "pinheiro": [2.0, 0.62], "acacia": [2.3, 0.6], "ipe": [2.6, 0.6], "morta": [1.4, 0.5], "buriti": [1.4, 0.5], "mandacaru": [1.0, 0.5], "rocha": [1.7, 0.6], "arbusto": [1.1, 0.5], "muralha": [3.2, 0.45], "torre": [4.2, 0.5], "coluna": [1.1, 0.5], "muro": [1.6, 0.45], "tenda": [2.6, 0.45], "tronco": [1.5, 0.5], "caixotes": [1.2, 0.5], "barris": [1.1, 0.5], "carroca": [1.7, 0.4], "barraca": [2.4, 0.4], "totem": [1.0, 0.5], "poste": [0.7, 0.4], "fonte": [3.0, 0.4], "poco": [1.7, 0.45], "madeira": [2.2, 0.55], "minerio": [1.7, 0.55], "pedra": [1.7, 0.55], "fibra": [1.0, 0.35]}   ## raio e força da sombra no pé
func _contato() -> void:   ## escurece o chão onde as coisas encostam nele: é o que tira o ar de "colado por cima"
	var n := T * 2; var b := PackedByteArray(); b.resize(n * n); b.fill(255); var tudo: Dictionary = dados.objetos.duplicate()
	for r in recursos: if r.id != "peixe": tudo.get_or_add("_" + r.id, []).append([r.p.x, r.p.z, 0, r.e])
	for nome: String in tudo:
		var q: Array = []; var limpo := nome.trim_prefix("_")
		for k in PE: if limpo.begins_with(k): q = PE[k]; break
		if q.is_empty() and limpo in Dados.OFICINAS or limpo in ["mercado", "prefeitura", "banco", "estabulo"]: q = PE.casa
		if q.is_empty(): continue
		for o in tudo[nome]:
			var ra: float = q[0] * float(o[3]) * 2.0; var cx: float = (o[0] + M) * 2.0; var cz: float = (o[1] + M) * 2.0; var ir := int(ra) + 1
			for j in range(maxi(int(cz) - ir, 0), mini(int(cz) + ir + 1, n)):
				for i in range(maxi(int(cx) - ir, 0), mini(int(cx) + ir + 1, n)):
					var d := sqrt((i - cx) * (i - cx) + (j - cz) * (j - cz)) / ra; if d >= 1.0: continue
					var k := j * n + i; d = 1.0 - d; b[k] = int(b[k] * (1.0 - q[1] * d * d * (3.0 - 2.0 * d)))
	_chao_mat.set_shader_parameter("contato", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_L8, b)))

func _espalha(nome: String, L: Array) -> void:
	var malha := Pecas.malha(nome); var g := {}; var lad: float = 40.0 if nome in Pecas.FOLHA or nome == "seixos" else 20.0   # peça pesada em blocos menores: o que está fora da tela não é desenhado
	for o in L:
		var k := Vector2i(int(floor(o[0] / lad)), int(floor(o[1] / lad)))
		if not g.has(k): g[k] = []
		g[k].append(o)
	for k in g:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = malha; mm.instance_count = g[k].size(); var c := Vector3((k.x + 0.5) * lad, 0, (k.y + 0.5) * lad)
		for i in g[k].size():
			var o: Array = g[k][i]; var e: float = o[3]; var b := Basis(Vector3.UP, o[2])
			if nome == "ponte": b = b * Basis.from_scale(Vector3(1.15, 1, e))
			else: b = b.scaled(Vector3.ONE * e)
			var y: float = o[4] if o.size() > 4 else h(o[0], o[1])
			if nome in Dados.OFICINAS or nome.begins_with("casa") or nome in ["muralha", "torre", "portao", "fonte"]: y = 2.0 if eh_cidade() and maxf(absf(o[0]), absf(o[1])) < 50 else h(o[0], o[1]) - 0.05
			var pp := Vector3(o[0], y, o[1]) - c; mm.set_instance_transform(i, Transform3D(b, pp)); mm.set_instance_custom_data(i, Color(pp.x, pp.y, pp.z, e)); mm.set_instance_color(i, Color.WHITE)
			if nome in ["poste", "fogueira", "forja", "fornalha", "casa_c", "cristal", "cristal_luz"]: luzes.append([Vector3(o[0], y + (2.5 if nome == "poste" else 1.4), o[1]), Color("7fd0ff") if nome == "cristal" else Color("c79bff") if nome == "cristal_luz" else Color("ffb060"), nome == "fogueira"])
		var r := MultiMeshInstance3D.new(); r.multimesh = mm; r.position = c
		if nome in Pecas.FOLHA or nome == "seixos": r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.visibility_range_end = 62
		add_child(r)

static func _pe_de(t: Transform3D) -> Color: return Color(t.origin.x, t.origin.y, t.origin.z, t.basis.y.length())   ## pé e tamanho da planta, para o shader
## tufos de capim só em volta do jogador
func grama(p: Vector3) -> void:
	var c := Vector2i(int(floor(p.x / 14.0)), int(floor(p.z / 14.0))); var quer := {}
	if Jogo.opcoes.grama: for j in range(-2, 2): for i in range(-2, 3): quer[c + Vector2i(i, j)] = 1
	for k in _grama.keys():
		if not quer.has(k):
			_grama[k].queue_free(); _grama.erase(k)
	var falta := quer.keys().filter(func(k): return not _grama.has(k)); if falta.is_empty(): return
	if _grama.is_empty():   # acabou de chegar: enche tudo de uma vez, para nada brotar na frente do jogador
		for k in falta: _grama[k] = _moita(k)
		return
	falta.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared()); _grama[falta[0]] = _moita(falta[0])
func _moita(k: Vector2i) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = hash(k); var L := []
	for i in ((480 if Jogo.opcoes.get("efeitos", 1.0) > 0.7 else 300) / (2 if Jogo.alivio() >= 2 else 1)):   # capim em manchas: denso num canto, ralo no outro
		var x := (k.x + r.randf()) * 14.0; var z := (k.y + r.randf()) * 14.0; var sorte := r.randf()
		if absf(x) > M - 2 or absf(z) > M - 2: continue
		var w := _peso0.get_pixel(int(x + M), int(z + M)).r; var man := _mancha.get_noise_2d(x, z) * 0.5 + 0.5; var e := r.randf_range(0.46, 0.76) + 0.34 * man
		if w < 0.6 or sorte > smoothstep(0.30, 0.68, man) * 0.85 + 0.15 or not livre(x, z) or h(x, z) < agua + 0.3: continue
		L.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * r.randf_range(0.7, 1.1), e)), Vector3(x, h(x, z) - 0.03, z)))
	var n := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = _tufo; mm.instance_count = L.size()
	for i in L.size(): mm.set_instance_transform(i, L[i]); mm.set_instance_custom_data(i, _pe_de(L[i])); mm.set_instance_color(i, Color(0.45, 0.53, 0.33) * r.randf_range(0.88, 1.12))
	n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _miudos(k, r, n); return n
## miudezas do chão, por região: [modelo, quantos por mancha, tamanho mínimo, tamanho máximo]
const MIUDO := [
	[["samambaia", 3, 0.6, 1.1], ["seixos", 4, 0.5, 1.5], ["flor_a", 2, 0.7, 1.1], ["cogumelos", 0.35, 0.6, 1.1], ["tufo_alto", 3, 0.5, 0.9]],
	[["seixos", 6, 0.5, 1.9], ["arbusto_seco", 0.8, 0.5, 1.0], ["tufo_alto", 2, 0.4, 0.7]],
	[["junco", 2.5, 0.6, 1.1], ["samambaia", 3, 0.7, 1.2], ["seixos", 3, 0.5, 1.3], ["cogumelos", 0.6, 0.7, 1.3]],
	[["seixos", 6, 0.6, 2.0], ["arbusto_seco", 0.8, 0.5, 0.9]],
	[["tufo_alto", 6, 0.6, 1.1], ["flor_c", 3, 0.7, 1.1], ["seixos", 3, 0.5, 1.3]],
	[["flor_a", 3, 0.7, 1.1], ["flor_b", 2.5, 0.7, 1.1], ["samambaia", 1.5, 0.6, 1.0], ["seixos", 3, 0.5, 1.3], ["tufo_alto", 2, 0.5, 0.8]],
	[["seixos", 7, 0.6, 2.0], ["arbusto_seco", 1.2, 0.5, 1.1]],
	[["cogumelos_azul", 0.6, 0.7, 1.4], ["samambaia", 2.5, 0.7, 1.2], ["seixos", 4, 0.5, 1.5]]]
var _mancha := _ruido_mancha()
static func _ruido_mancha() -> FastNoiseLite: var q := FastNoiseLite.new(); q.seed = 7; q.frequency = 0.045; q.fractal_octaves = 2; return q
func _miudos(k: Vector2i, r: RandomNumberGenerator, pai: Node3D) -> void:
	var meio := Vector3((k.x + 0.5) * 14.0, 0, (k.y + 0.5) * 14.0); if na_cidade(meio) or absf(meio.x) > M or absf(meio.z) > M: return
	var g := {}; var cheio: float = 1.0 if Jogo.opcoes.get("efeitos", 1.0) > 0.7 else 0.6
	for c in 6:
		var cx := (k.x + r.randf()) * 14.0; var cz := (k.y + r.randf()) * 14.0
		for q in MIUDO[reg(cx, cz) if eh_porto() else int(zona.bio)]:
			var quer: float = q[1] * cheio * r.randf_range(0.4, 1.4); var nq := int(quer) + (1 if r.randf() < quer - int(quer) else 0)
			for i in nq:
				var x := cx + r.randfn(0, 1.9); var z := cz + r.randfn(0, 1.9); var e := r.randf_range(q[2], q[3]); var gi := r.randf() * TAU
				if absf(x) > M - 3 or absf(z) > M - 3 or not livre(x, z) or h(x, z) < agua + (0.12 if q[0] == "junco" else 0.35) or _peso0.get_pixel(int(x + M), int(z + M)).a > 0.25: continue
				if not g.has(q[0]): g[q[0]] = []
				g[q[0]].append(Transform3D(Basis(Vector3.UP, gi).scaled(Vector3.ONE * e), Vector3(x, h(x, z) - 0.03, z)))
	for nome in g:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = Pecas.malha(nome); mm.instance_count = g[nome].size()
		for i in g[nome].size(): mm.set_instance_transform(i, g[nome][i]); mm.set_instance_custom_data(i, _pe_de(g[nome][i])); mm.set_instance_color(i, Color.WHITE)
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pai.add_child(o)
## restos de construção e de viagem espalhados no mapa. Sempre iguais (a semente é o nome do mapa) e só onde sobra espaço em volta, para nunca fechar passagem
const RESTOS := [
	[["arco_ruina", 0, 0, 0, 2.1, 0.8], ["coluna", 3.4, 1.6, 0.6, 0.6, 0.6], ["seixos", 1.6, 2.2, 1, 0, 0], ["seixos", -2.4, 1.4, 2, 0, 0]],
	[["muro_ruina", 0, 0, 0, 1.9, 0.6], ["muro_ruina", -2.6, 2.3, 1.57, 1.9, 0.6], ["toco", 2.2, 2.4, 1, 0.4, 0.4]],
	[["coluna_inteira", -2, 0, 0, 0.5, 0.5], ["coluna", 1.6, 0.2, 2, 0.6, 0.6], ["muro_ruina", 0, -2.6, 0.1, 1.9, 0.6]],
	[["tronco_caido", 0, 0, 0.4, 1.2, 0.5], ["toco", 2.3, 0.8, 0, 0.4, 0.4], ["seixos", 1.2, -1.6, 0, 0, 0]],
	[["rocha_grande", 0, 0, 0, 1.0, 0.8], ["rocha", 2.0, 0.9, 1, 0.5, 0.5], ["seixos", 1.2, 2.0, 2, 0, 0], ["seixos", -1.8, 1.3, 2, 0, 0]],
	[["totem", 0, 0, 0, 0.6, 0.4], ["rocha", 1.7, 1.0, 0, 0.5, 0.5], ["seixos", -1.3, 1.0, 1, 0, 0]],
	[["carroca", 0, 0, 0.5, 0.9, 1.7], ["caixotes", 2.6, 1.4, 1, 0.7, 0.5]],
	[["ossada", 0, 0, 0, 0, 0], ["seixos", 1.8, 0.6, 1, 0, 0]]]
const ROCHA_BIO := ["", "_rubra", "", "_neve", "", "", "_cinza", "_luz"]
func _ruinas(obj: Dictionary) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(zona.id) + 77; var longe := []; var feitos := 0
	for q in dados.recursos: longe.append([q[2], q[3], 5.5])
	for q in dados.criaturas: longe.append([q.x, q.z, 9.0 if q.has("chefe") else 6.0])
	for q in dados.get("entradas", []): longe.append([q.x, q.z, 13.0])
	for q in dados.get("saidas", []): longe.append([q.x, q.z, 16.0])
	for q in dados.get("baus", []): if q is Array and q.size() > 1 and q[0] is float: longe.append([q[0], q[1], 6.0])
	longe.append([dados.centro[0], dados.centro[1], 9.0])
	for tenta in 900:
		if feitos >= 46: break
		var x := r.randf_range(-M + 22, M - 22); var z := r.randf_range(-M + 22, M - 22); var y := h(x, z); var ok := y > agua + 0.7; var gi := r.randf() * TAU; var qual := r.randi() % RESTOS.size()
		if not ok or _peso0.get_pixel(int(x + M), int(z + M)).a > 0.2: continue
		for k in 20:
			for d in [2.0, 4.5, 6.5]: var a := k * TAU / 20; if ok and (not livre(x + cos(a) * d, z + sin(a) * d) or absf(h(x + cos(a) * d, z + sin(a) * d) - y) > 0.25 * d): ok = false
		if ok: for q in longe: if absf(x - q[0]) < q[2] and absf(z - q[1]) < q[2]: ok = false; break
		if not ok: continue
		feitos += 1; longe.append([x, z, 15.0])
		for p in RESTOS[qual]:
			var d := Vector2(p[1], p[2]).rotated(gi); var nome: String = p[0]; var giro: float = -gi + p[3]; var e := r.randf_range(0.9, 1.12)
			if nome.begins_with("rocha"): nome = "rocha" + (ROCHA_BIO[zona.bio] if not (zona.bio == 7 and nome.ends_with("grande")) else "_cinza") + nome.trim_prefix("rocha")
			if not obj.has(nome): obj[nome] = []
			obj[nome].append([x + d.x, z + d.y, giro, e])
			if p[4] > 0:
				for j in range(-3, 4): for i in range(-3, 4):
					var c := Vector2(floorf(x + d.x) + i + 0.5, floorf(z + d.y) + j + 0.5); var v := (c - Vector2(x + d.x, z + d.y)).rotated(giro)
					if absf(v.x) < p[4] * e + 0.35 and absf(v.y) < p[5] * e + 0.35: bloq[int(c.y + M) * T + int(c.x + M)] = 255

func _luz() -> void:
	sol = DirectionalLight3D.new(); sol.shadow_enabled = Jogo.opcoes.sombras and Jogo.alivio() < 3; sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sol.directional_shadow_max_distance = 46; sol.shadow_bias = 0.05; sol.shadow_normal_bias = 1.6; sol.shadow_opacity = 0.82; sol.directional_shadow_fade_start = 0.9; add_child(sol)
	amb = WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 1.6; var ceu := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(.17, .18, .21); pm.sky_horizon_color = Color(.80, .68, .54); pm.ground_horizon_color = Color(.30, .23, .17); pm.ground_bottom_color = Color(.05, .04, .035); ceu.sky_material = pm; ceu.radiance_size = Sky.RADIANCE_SIZE_64; e.sky = ceu; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.fog_enabled = true; e.fog_density = 0.0; e.fog_mode = Environment.FOG_MODE_DEPTH if "FOG_MODE_DEPTH" in Environment else 0
	e.adjustment_enabled = true; e.adjustment_saturation = 0.80; e.adjustment_contrast = 1.12; e.glow_enabled = true; e.glow_intensity = 0.6; e.glow_bloom = 0.0; e.glow_hdr_threshold = 0.92; e.glow_hdr_scale = 1.6; amb.environment = e; add_child(amb); hora(0.35)
## [hora, cor do sol, força do sol, cor do ambiente, força do ambiente]: luz dura e ambiente frio e baixo, para a magia ser a maior luz da cena
const CEU := [[0.0, "20304f", 0.08, "34406a", 0.40], [0.21, "3a3a60", 0.12, "424a70", 0.38], [0.27, "ff9e66", 1.35, "6c6a80", 0.40], [0.36, "ffd9ac", 1.85, "77808f", 0.42], [0.5, "ffe6c6", 2.05, "808694", 0.44], [0.66, "ffd2a0", 1.90, "7a808e", 0.42], [0.75, "ff9a62", 1.45, "6e6880", 0.40], [0.81, "5a4a80", 0.20, "424670", 0.38], [1.0, "20304f", 0.08, "34406a", 0.40]]
func hora(t: float) -> float:
	var a = CEU[0]; var b = CEU[1]
	for k in CEU.size() - 1: if t >= CEU[k][0]: a = CEU[k]; b = CEU[k + 1]
	var f: float = clampf((t - a[0]) / (b[0] - a[0]), 0, 1); var n := clampf(1.0 - lerpf(a[2], b[2], f) / 1.25, 0, 1)
	sol.light_color = Color(a[1]).lerp(Color(b[1]), f); sol.light_energy = lerpf(a[2], b[2], f) + n * 0.62
	if n > 0.5: sol.light_color = sol.light_color.lerp(Color("8fb0ff"), 0.6)
	var dia := clampf((t - 0.24) / 0.54, 0, 1); var g := lerpf(-60, 60, dia) if n < 0.6 else 25.0
	sol.rotation_degrees = Vector3(-46 + absf(g) * 0.20, 24 + g, 0)
	var e := amb.environment; var c := Color(a[3]).lerp(Color(b[3]), f); e.ambient_light_color = c.lerp(Color("8ea4e0"), 0.75 * n); e.ambient_light_energy = lerpf(a[4], b[4], f) * (1.0 + 0.8 * n); e.background_color = c.darkened(0.35); e.fog_light_color = c
	if inst and inst.tipo != "arena":  # debaixo da terra: fundo preto e luz ambiente na cor da região
		var k: Color = inst.tema.luz.lerp(Color.WHITE, 0.45); e.background_color = Color(0.022, 0.018, 0.03); e.fog_light_color = e.background_color; e.ambient_light_color = k; e.ambient_light_color = k.lerp(Color("5a6884"), 0.55); e.ambient_light_energy = 1.05; sol.light_color = k.lerp(Color("aebcd8"), 0.5); sol.light_energy = 0.85; sol.rotation_degrees = Vector3(-58, 70, 0)
	RenderingServer.global_shader_parameter_set("noite", n); return n
