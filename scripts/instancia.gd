class_name Instancia extends Node3D
## Masmorra ou arena montada na hora, longe do mapa. Tudo em quadros de 4 m; a colisão é uma grade de 1 m.
const ORI := Vector2(1000, 1000)
const LADO := 200          ## metros
const NOMES := ["Capitã Rasga-Mapa", "Tonho Sem-Volta", "Lâmina Cega", "Velha Moeda", "Dois-Dedos", "Santo do Pau Oco", "Corvo de Prata", "Maria Fumaça", "O Cobrador", "Zé Ninguém"]
const Q := 50              ## quadros por lado
var P
var tipo := "masmorra"
var nome := ""
var t := 1
var reg := 0
var volta := Vector3.ZERO  ## onde se sai no mundo
var comeco := Vector3.ZERO
var fim := Vector3.ZERO
var grade := AStarGrid2D.new()
var chao := {}             ## Vector2i -> 1
var luzes: Array = []
var mapa: ImageTexture
var grupos: Array = []
var coisas: Array = []     ## baús, saídas
var chefe = null           ## grupo do guardião
var venceu := false
var faltam := 0
var rival := -1
var conta := -1.0          ## contagem da arena
var tema := {}

func livre(x: float, z: float) -> bool: return chao.has(Vector2i(int(floor((x - ORI.x) / 4.0)), int(floor((z - ORI.y) / 4.0)))) and not grade.is_point_solid(cel(Vector3(x, 0, z)))
func cel(p: Vector3) -> Vector2i: return Vector2i(clampi(int(floor(p.x - ORI.x)), 0, LADO - 1), clampi(int(floor(p.z - ORI.y)), 0, LADO - 1))
func pt(q: Vector2i) -> Vector3: return Vector3(ORI.x + q.x * 4 + 2, 2, ORI.y + q.y * 4 + 2)
func _sala(c: Vector2i, l: int, a: int) -> void: for j in a: for i in l: chao[c + Vector2i(i - l / 2, j - a / 2)] = 1
func _corredor(a: Vector2i, b: Vector2i) -> void:
	var p := a
	while p != b:
		for k in 2: chao[p + (Vector2i(0, k - 1) if a.y == b.y else Vector2i(k - 1, 0))] = 1
		p += (b - a).sign()

func montar(e: Dictionary) -> void:
	tipo = e.tipo; nome = e.nome; t = int(e.t); reg = int(e.get("reg", 0)); tema = Dados.TEMAS[reg].duplicate(); tema.cor = tema.cor.lerp(Color("7d7f88"), 0.62); var salas := []
	if tipo == "trono": tema.cor = Color("66626e"); tema.luz = Color("ff8a6a"); tema.enf = ["ossada", "caixotes", "rocha", "barris"]
	if tipo == "vendaval": tema.cor = Color("8f86c8"); tema.luz = Color("b8a8ff"); tema.enf = ["rocha", "ossada"]
	if tipo == "fenda": tema.cor = tema.cor.lerp(Color("5a3a8a"), 0.45); tema.luz = Color("c07aff")
	if tipo == "arena": _arena(int(e.rival), e.get("treino", false))
	else: salas = _planta(3 if tipo == "trono" else (4 if tipo in ["vendaval", "fenda"] else 4 + int((t + 1) / 2.0)))
	grade.region = Rect2i(0, 0, LADO, LADO); grade.cell_size = Vector2.ONE; grade.offset = ORI + Vector2(0.5, 0.5); grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; grade.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; grade.update()
	for j in LADO: for i in LADO: if not chao.has(Vector2i(i / 4, j / 4)): grade.set_point_solid(Vector2i(i, j))
	_ergue()
	if tipo != "arena": _povoa(salas)
	var im := Image.create(LADO, LADO, false, Image.FORMAT_RGB8); im.fill(Color("15121a"))
	for c in chao: im.fill_rect(Rect2i(c * 4, Vector2i(4, 4)), tema.cor.darkened(0.25))
	mapa = ImageTexture.create_from_image(im)

func _planta(n: int) -> Array:
	var L := [Vector2i(0, randi() % 3)]; var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while L.size() < n:  # caminho sem cruzar, numa malha 6x6
		dirs.shuffle(); var ok := false
		for d in dirs: var q: Vector2i = L[-1] + d; if q.x < 6 and q.y >= 0 and q.y < 6 and not L.has(q): L.append(q); ok = true; break
		if not ok: L = [Vector2i(0, randi() % 3)]
	var r := []
	for k in L.size():
		var c: Vector2i = L[k] * 8 + Vector2i(4, 4); var u := k == L.size() - 1; var l := 7 if u and tipo in ["trono", "vendaval"] else (6 if u else (3 if k == 0 else 4 + randi() % 2)); var a := 7 if u and tipo in ["trono", "vendaval"] else (6 if u else (3 if k == 0 else 4 + randi() % 2)); _sala(c, l, a); r.append({"c": c, "l": l, "a": a})
		if k > 0: _corredor(r[k - 1].c, c)
	return r

func _multi(n: String, L: Array, cor: Color) -> void:
	if L.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Pecas.malha(n, cor.lerp(Color.WHITE, 0.30)); mm.instance_count = L.size(); for i in L.size(): mm.set_instance_transform(i, L[i])
	var r := MultiMeshInstance3D.new(); r.multimesh = mm; add_child(r); if n in ["m_parede", "m_nicho"]: r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # ficam nas costas da sala: a sombra cairia no vazio
func _ergue() -> void:
	var fd := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(LADO * 2, LADO * 2); var ma := StandardMaterial3D.new(); ma.albedo_color = Color("0a0810") if tipo != "arena" else Color("8a9a4e"); ma.roughness = 1.0
	if tipo != "arena": ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.material = ma; fd.mesh = pm; fd.position = Vector3(ORI.x + LADO / 2.0, 1.72, ORI.y + LADO / 2.0); add_child(fd)
	var piso := []; var par := []; var nic := []; var mur := []; var pil := []; var k := 0
	for q in chao:
		var p := pt(q); piso.append(Transform3D(Basis(Vector3.UP, (randi() % 4) * PI / 2), p))
		for d in [[Vector2i(0, -1), 0.0], [Vector2i(-1, 0), PI / 2]]:
			if chao.has(q + d[0]): continue
			var w := Transform3D(Basis(Vector3.UP, d[1]), p + Vector3(d[0].x, 0, d[0].y) * 2)
			if tipo == "arena": mur.append(w); continue
			k += 1
			if k % 3 == 0: nic.append(w); luzes.append([w.origin + Vector3(-d[0].x, 0, -d[0].y) * 0.7 + Vector3(0, 1.7, 0), tema.luz.lerp(Color("ffb060"), 0.55), true])
			else: par.append(w)
		for d in [[Vector2i(0, 1), PI], [Vector2i(1, 0), -PI / 2]]: if not chao.has(q + d[0]): mur.append(Transform3D(Basis(Vector3.UP, d[1]), p + Vector3(d[0].x, 0, d[0].y) * 2))
		if tipo != "arena" and (chao.has(q + Vector2i(-1, 0)) == chao.has(q + Vector2i(0, -1))) and not chao.has(q + Vector2i(-1, -1)): pil.append(Transform3D(Basis(), p + Vector3(-2.45, 0, -2.45)))
	var fu := MultiMesh.new(); fu.transform_format = MultiMesh.TRANSFORM_3D; var fp := PlaneMesh.new(); fp.size = Vector2(4.0, 4.0); var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/laje.gdshader"); fm.set_shader_parameter("cor", load("res://texturas/chao_cor.png")); fm.set_shader_parameter("rel", load("res://texturas/chao_rel.png")); fm.set_shader_parameter("ruido", load("res://texturas/ruido.png")); fm.set_shader_parameter("tinta", tema.cor.lerp(Color.WHITE, 0.45)); fp.material = fm; fu.mesh = fp; fu.instance_count = piso.size()   # lajes em coordenada de mundo, sem emenda
	for i in piso.size(): fu.set_instance_transform(i, Transform3D(Basis(), piso[i].origin - Vector3(0, 0.005, 0)))
	var fr := MultiMeshInstance3D.new(); fr.multimesh = fu; fr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fr)
	_multi("m_parede", par, tema.cor); _multi("m_nicho", nic, tema.cor); _multi("m_mureta", mur, tema.cor); _multi("m_pilar", pil, tema.cor)
func _braseiro(p: Vector3) -> void:
	var i := Pecas.inst("m_braseiro"); i.position = p; add_child(i); luzes.append([p + Vector3(0, 1.7, 0), Color("ffb060"), true]); trava(p, 0)
func trava(p: Vector3, r: int) -> void: var c := cel(p); for j in range(-r, r + 1): for i in range(-r, r + 1): grade.set_point_solid(c + Vector2i(i, j))
func _bau(p: Vector3, premio := false) -> void:
	var i := Pecas.inst("bau"); i.position = p; i.scale = Vector3.ONE * (1.5 if premio else 1.0); add_child(i); _coisa({"no": i, "p": p, "t": t, "cheio": true, "volta": 1e9, "tipo": "bau", "r": 1.9, "premio": premio, "titulo": "Tesouro do guardião" if premio else ""})
	if premio: P.efe.en("coluna", "luz", Vector3.ZERO, Vector3(0.55, 2.6, 0.55), 0, {"pai": i, "forca": 0.35})
func _saida(p: Vector3) -> void: var i := Pecas.inst("portal"); i.position = p; i.scale = Vector3.ONE * 0.85; add_child(i); luzes.append([p + Vector3(0, 1.8, 1), Color("9a7aff"), false]); trava(p, 1); _coisa({"no": i, "p": p + Vector3(0, 0, 1.6), "t": t, "cheio": true, "tipo": "saida", "r": 2.2, "titulo": "Sair", "alt": 3.0, "rr": 1.2})
func _coisa(c: Dictionary) -> void: coisas.append(c); P.baus.append(c)

func _povoa(S: Array) -> void:
	comeco = pt(S[0].c); _saida(comeco + Vector3(0, 0, -3.4)); comeco += Vector3(0, 0, 1)
	for k in range(1, S.size()):
		var s: Dictionary = S[k]; var c := pt(s.c); var u := k == S.size() - 1; var mx: float = s.l * 2 - 1.3; var mz: float = s.a * 2 - 1.3
		for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			var p := pt(s.c - Vector2i(s.l / 2, s.a / 2)) - Vector3(2, 0, 2) + Vector3(s.l * 2, 0, s.a * 2) + Vector3(q[0] * mx, 0, q[1] * mz)
			if u or (q[0] + q[1] == 0 and randf() < 0.5): _braseiro(p)
			elif randf() < 0.75: var i := Pecas.inst(tema.enf.pick_random()); i.position = p; i.rotation.y = randf() * TAU; add_child(i); trava(p, 0)
		if not u:
			var g := {"tipo": tema.bichos[(k + randi() % 2) % tema.bichos.size()], "t": t, "x": c.x, "z": c.z, "n": 3 + (1 if t > 3 else 0) + (k % 2), "r": 5.0, "lider": k % 2 == 0, "inst": true}
			if tipo == "trono": g.tipo = "esqueleto" if k == 1 else "golem"; g.n = 5; g.lider = true
			if tipo == "vendaval": g.tipo = ["encantado", "monge"][k % 2]; g.n = 4; g.lider = true
			if tipo == "fenda": g.tipo = "cacador"; g.n = 1 + mini(k, 2); g.lider = false
			_grupo(g)
			if k == S.size() - 2 or randf() < 0.35: _bau(c + Vector3(mx - 1.2, 0, -mz + 1.5))
		else:
			fim = c; chefe = {"tipo": tema.chefe[0], "chefe": tema.chefe[1], "mini": true, "esc": tema.chefe[2], "t": t, "x": c.x, "z": c.z, "n": 1, "r": 4.0, "inst": true}
			if tipo == "vendaval": chefe = {"tipo": "ventania", "chefe": "Ventania", "esc": 1.7, "t": 8, "x": c.x, "z": c.z, "n": 1, "r": 4.0, "inst": true}
			if tipo == "fenda": chefe = {"tipo": "cacador", "chefe": NOMES[randi() % NOMES.size()], "mini": true, "esc": 1.18, "t": t, "x": c.x, "z": c.z, "n": 1, "r": 4.0, "inst": true}; _grupo({"tipo": "cacador", "t": t, "x": c.x, "z": c.z - 3, "n": 2, "r": 5.0, "lider": false, "inst": true}); _bau(c + Vector3(mx - 1.2, 0, -mz + 1.5))
			if tipo == "trono":
				chefe = {"tipo": "rei_ferro", "chefe": "Rei de Ferro", "esc": 1.75, "t": 6, "x": c.x, "z": c.z, "n": 1, "r": 4.0, "inst": true}; var i := Pecas.inst("trono"); i.position = c + Vector3(0, 0, -s.a * 2 + 3.5); add_child(i); trava(i.position, 2)
			_grupo(chefe)
func _grupo(g: Dictionary) -> void: var x := g.merged({"vivos": 0, "volta": 0.0, "ativo": false, "i": P.grupos.size()}); grupos.append(x); P.grupos.append(x); if g.has("chefe"): chefe = x

func _arena(k: int, treino: bool) -> void:
	tema = {"cor": Color("d8b27a"), "luz": Color("ffd08a")}; var c := Vector2i(12, 12); rival = -1 if treino else k
	for j in range(-4, 5): for i in range(-4, 5): if Vector2(i, j).length() < 4.4: chao[c + Vector2i(i, j)] = 1
	comeco = pt(c) + Vector3(9, 0, 9); fim = pt(c); conta = 3.0
	for i in range(-3, 4): for q in [[pt(c + Vector2i(i, -5)) + Vector3(0, 0, -0.6), 0.0], [pt(c + Vector2i(-5, i)) + Vector3(-0.6, 0, 0), PI / 2]]: var a := Pecas.inst("arquibancada"); a.position = q[0]; a.rotation.y = q[1]; add_child(a)
	for q in [Vector2i(-3, -3), Vector2i(3, -3), Vector2i(-3, 3), Vector2i(3, 3)]: luzes.append([pt(c + q) + Vector3(0, 1.8, 0), Color("ffc080"), false]); var b := Pecas.inst("m_braseiro"); b.position = pt(c + q); add_child(b)
	var R: Array = Dados.RIVAIS[k]; faltam = R[4]; var nv := t
	var g := {"tipo": "rival", "rival": k, "t": nv, "x": pt(c).x - 8, "z": pt(c).z - 8, "n": R[4], "r": 3.0, "inst": true, "vivos": 0, "volta": 0.0, "ativo": false, "i": P.grupos.size()}; grupos.append(g); P.grupos.append(g)
func _process(d: float) -> void:
	if conta > 0 and P.jogador:
		var a := int(ceil(conta)); conta -= d; P.jogador.estado("preso", 0.2, 0)
		if int(ceil(conta)) != a: P.hud.lugar(str(int(ceil(conta))) if conta > 0 else "Lutem!", nome, Color("ffd76a")); Som.toca("clique" if conta > 0 else "urro")
		if conta <= 0: for c in P.criaturas: if c.grupo.has("rival"): c.agro(P.jogador)

func caiu(c) -> void:  ## alguém daqui morreu
	if tipo == "arena":
		faltam -= 1
		if faltam > 0 or venceu: return
		venceu = true; var pr := int(180 * pow(2.0, t - 1)); Jogo.reis += pr
		if rival >= 0 and rival == Jogo.arena: Jogo.arena += 1; pr *= 2; Jogo.reis += pr / 2
		Jogo.conta("arena", "", 1, t); P.ganha("reliquia", maxi(2, t), 1); Som.toca("missao"); Jogo.aviso.emit("Vitória!  +%s réis" % Dados.dinheiro(pr), Color("ffd76a")); P.hud.lugar("Vitória", nome, Color("ffd76a")); Jogo.mudou.emit(); _saida(fim); return
	if c.chefe == "" or venceu: return
	venceu = true; if P.on: Rede.manda(["inst_fim"])
	_bau(P.mundo.perto_livre(fim + Vector3(3.5, 0, 2)), true); _saida(fim + Vector3(-3.5, 0, -1.5)); if tipo == "masmorra": Jogo.conta("masmorra", "", 1, t); Jogo.fama(2 + t)
	if tipo == "fenda": Jogo.conta("fenda", "", 1, t); Jogo.fama(6 + 2 * t); P.ganha("reliquia", t, 2)
	P.hud.lugar({"fenda": "Fenda fechada", "trono": "O trono está vazio", "vendaval": "O vento parou"}.get(tipo, "Masmorra vencida"), nome, Color("ffd76a"))
func guia() -> Dictionary:
	if venceu:
		for c in coisas: if c.cheio and c.get("premio", false): return {"p": c.p, "alt": 1.8}
		return {"p": coisas[-1].p if coisas[-1].tipo == "saida" else coisas[0].p, "alt": 3.4}
	return {} if tipo == "arena" else {"p": fim, "alt": 4.0}
func desfaz() -> void:
	for g in grupos: P.grupos.erase(g)
	for c in P.criaturas.duplicate(): if c.grupo.get("inst", false): P.criaturas.erase(c); c.queue_free()
	for c in coisas: P.baus.erase(c)
	for x in P.tiros:
		if is_instance_valid(x.no): x.no.queue_free()
		if x.get("fx") != null and is_instance_valid(x.fx): x.fx.queue_free()
	P.tiros.clear(); P.zonas.clear(); P.quedas.clear(); P.alvo = null; queue_free()
