class_name Pecas
const FERAS := ["golem", "golem_gelo", "golem_brasa", "lobo", "lobo_neve", "javali", "onca", "urso_neve", "sapo", "tatu", "jacare", "sucuri", "boitata", "touro", "ema_brava", "vespa", "aranha", "escorpiao", "esqueleto", "ente", "rainha_raiz"]   ## criaturas com veios de luz
## Carrega os modelos do Blender e troca os materiais pelos nossos shaders.
static var _mat := {}
static var _malha := {}
static var _cena := {}
const FURA := ["carvalho", "carvalho_b", "pinheiro", "pinheiro_neve", "morta", "morta_b", "salgueiro", "acacia", "casa_a", "casa_b", "casa_c", "casa_torre", "prefeitura", "forja", "fornalha", "serraria", "curtume", "tear", "cantaria", "mercado", "banco", "estabulo", "muralha", "torre", "portao", "tenda", "tenda_b", "arco_ruina", "madeira_1", "madeira_2", "madeira_3", "madeira_4", "madeira_5", "madeira_6", "barraca", "barraca_b", "mandacaru", "coluna_inteira", "madeira_7", "madeira_8", "ipe_amarelo", "ipe_rosa", "ipe_branco", "buriti", "morta_c", "pinheiro_luz", "arquibancada", "entrada"]
const TELHA := ["casa_a", "casa_b", "casa_c", "casa_torre", "prefeitura", "forja", "fornalha", "serraria", "curtume", "tear", "cantaria", "mercado", "banco", "estabulo", "torre", "portao", "barraca", "barraca_b"]
const VENTO := ["carvalho", "carvalho_b", "pinheiro", "pinheiro_neve", "salgueiro", "acacia", "arbusto", "madeira_1", "madeira_2", "madeira_3", "madeira_4", "madeira_5", "madeira_6", "madeira_7", "madeira_8", "ipe_amarelo", "ipe_rosa", "ipe_branco", "buriti"]
const FOLHA := ["tufo", "tufo_alto", "flor_a", "flor_b", "flor_c", "samambaia", "junco", "fibra_1", "fibra_2", "fibra_3", "fibra_4", "fibra_5", "fibra_6", "fibra_7", "fibra_8", "fibra_vazia", "arbusto_seco"]

static func pintado(tinta := Color.WHITE, balanco := 0.0, fura := false, telha := false, cena_ := false) -> ShaderMaterial:
	var k := "%s|%s|%s|%s|%s" % [tinta.to_html(), balanco, fura, telha, cena_]
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pintado.gdshader")
		m.set_shader_parameter("tinta", tinta); m.set_shader_parameter("balanco", balanco); m.set_shader_parameter("fura", 1.0 if fura else 0.0); m.set_shader_parameter("telhado", 1.0 if telha else 0.0); m.set_shader_parameter("cena", 1.0 if cena_ else 0.0); m.set_shader_parameter("brilho_noite", 1.0 if fura else 0.0)
		_mat[k] = m
	return _mat[k]
static func folhagem(b := 1.0, fura := false) -> ShaderMaterial:
	var k := "folha%s%s" % [b, fura]
	if not _mat.has(k): var m := ShaderMaterial.new(); m.shader = load("res://shaders/folhagem.gdshader"); m.set_shader_parameter("balanco", b); m.set_shader_parameter("fura", 1.0 if fura else 0.0); _mat[k] = m
	return _mat[k]

static func cena(n: String) -> PackedScene:
	if not _cena.has(n): _cena[n] = load("res://modelos/%s.glb" % n)
	return _cena[n]
static func _acha(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D: return n
	for f in n.get_children(): var r := _acha(f); if r: return r
	return null
static func tem(n: String) -> bool: return ResourceLoader.exists("res://texturas/c/%s_cor.webp" % n)
static var _tex := {}
static func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://texturas/c/%s.webp" % n)
	return _tex[n]
## material do escultor: duas texturas por peça e o resto na cor do vértice
static func esculpido(n: String, tinta := Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/esculpido.gdshader"); m.set_shader_parameter("cor", tex(n + "_cor")); m.set_shader_parameter("det", tex(n + "_det")); m.set_shader_parameter("tinta", tinta)
	m.set_shader_parameter("forca_tinta", 0.75 if n.begins_with("arma_") or n.begins_with("enf_") else 0.0); m.set_shader_parameter("telhado", 1.0 if n in TELHA else 0.0); m.set_shader_parameter("fura", 1.0 if n in FURA else 0.0); m.set_shader_parameter("arvore", 1.0 if n in FURA and ["carvalho", "pinheiro", "salgueiro", "acacia", "ipe", "madeira", "buriti"].any(func(q): return n.begins_with(q)) else 0.0); m.set_shader_parameter("brilho_noite", 1.0 if n in TELHA or n in ["poste", "fonte", "muralha"] else 0.0); return m
static func cartoes(n: String) -> ShaderMaterial:
	var f := n in FURA; var r := n in FOLHA; var k := "cartoes%s%s" % [f, r]
	if not _mat.has(k): var m := ShaderMaterial.new(); m.shader = load("res://shaders/folha.gdshader"); m.set_shader_parameter("atlas", load("res://texturas/folhas.png")); m.set_shader_parameter("ruido", load("res://texturas/ruido.png")); m.set_shader_parameter("fura", 1.0 if f else 0.0); m.set_shader_parameter("rasteira", 1.0 if r else 0.0); m.set_shader_parameter("lisa", 0.78); _mat[k] = m
	return _mat[k]
## touceira de capim talhada: poucas folhas largas, com vinco no meio e uma face clara e outra escura
static func capim() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 6:
		var a := i * 2.39996 + r.randf_range(-0.3, 0.3); var d := Vector3(cos(a), 0, sin(a)); var l := Vector3(-d.z, 0, d.x); var p := d * r.randf_range(0.03, 0.17); var alt := r.randf_range(0.36, 0.72); var cai := r.randf_range(0.16, 0.42); var w := r.randf_range(0.060, 0.090); var v := r.randf_range(0.88, 1.10)
		var pe := p; var meio := p + d * cai * 0.34 + Vector3(0, alt * 0.52, 0); var ponta := p + d * cai + Vector3(0, alt * (1.0 - cai * 0.35), 0)
		for s in [-1.0, 1.0]:
			var F := [[pe, 0.0], [meio + l * w * s - d * 0.02, 0.5], [meio + d * 0.02, 0.5], [meio + d * 0.02, 0.5], [meio + l * w * s - d * 0.02, 0.5], [ponta, 1.0]]
			for q in F: st.set_color(Color(v, v, v * 0.95, q[1]) * (1.0 if s > 0 else 0.90) + Color(0, 0, 0, q[1] * (0.0 if s > 0 else 0.10))); st.set_normal((Vector3.UP * 1.1 + d * 0.35 + l * s * 0.95).normalized()); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(q[0])
	var m: ArrayMesh = st.commit(); var ma: ShaderMaterial = cartoes("tufo").duplicate(); ma.set_shader_parameter("lisa", 1.0); m.surface_set_material(0, ma); return m
## malha solta (cenário, armas) já com o material certo
static func _copa(n: String, m: Mesh) -> Vector2:   ## altura do meio da copa e raio
	var c := m.get_aabb(); return Vector2(c.end.y * (0.55 if n.begins_with("pinheiro") or n == "madeira_4" else 0.72), maxf(c.size.x, c.size.z) * 0.5)
static func malha(n: String, tinta := Color.WHITE) -> Mesh:
	var k := n + tinta.to_html()
	if not _malha.has(k):
		var c := cena(n).instantiate()
		var m: Mesh = _acha(c).mesh.duplicate()
		for s in m.get_surface_count():
			var o := m.surface_get_material(s); var no := o.resource_name if o else ""
			if no == "folha":
				var mf := cartoes(n)
				if n in FURA: mf = mf.duplicate(); mf.set_shader_parameter("copa", _copa(n, m))
				m.surface_set_material(s, mf)
			elif no == "esc" and tem(n): var me := esculpido(n, tinta); me.set_shader_parameter("copa", _copa(n, m)); m.surface_set_material(s, me)
			else: m.surface_set_material(s, pintado(tinta, 0.0, n in FURA, n in TELHA, not n.begins_with("arma_") and not n.begins_with("enf_")))
		_malha[k] = m; c.free()
	return _malha[k]
static func inst(n: String, tinta := Color.WHITE) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = malha(n, tinta); return i
static var _efe := {}
static func efeito(n: String) -> Mesh:
	if _efe.is_empty():
		var c := cena("efeitos").instantiate()
		for f in c.get_children(): if f is MeshInstance3D: _efe[String(f.name)] = f.mesh
		c.free()
	return _efe[n]

## peça de vestir (malha + amarração dos ossos), lida só quando alguém usa
static var _roupa := {}
static func roupa(n: String) -> Array:
	if not _roupa.has(n):
		var c: Node = load("res://modelos/gente/%s.glb" % n).instantiate(); var m: MeshInstance3D = _acha(c); _roupa[n] = [m.mesh, m.skin]; c.free()
	return _roupa[n]
static func vivo(n: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/vivo.gdshader"); m.set_shader_parameter("cor", tex(n + "_cor")); m.set_shader_parameter("det", tex(n + "_det")); return m
## ator com esqueleto: cada superfície recebe um material só dele (para piscar, congelar, sumir)
static func veste(raiz: Node, tinta := Color.WHITE) -> Array:
	if tinta == Color.WHITE: tinta = Color(0.60, 0.53, 0.44)
	var r := []
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		var base = m.mesh.surface_get_material(0)
		var s := ShaderMaterial.new(); var nt: String = raiz.scene_file_path.get_file().get_basename()
		if base and base.resource_name == "esc" and tem(nt): s = vivo(nt)
		elif base is BaseMaterial3D and base.albedo_texture: s.shader = load("res://shaders/gente.gdshader"); s.set_shader_parameter("tex", base.albedo_texture)
		else: s.shader = load("res://shaders/pintado.gdshader")
		if raiz.scene_file_path.get_file().get_basename() in FERAS: s.set_shader_parameter("fendas", 1.0)
		s.set_shader_parameter("tinta", tinta); m.material_override = s; r.append(s)
	return r
static func anima(raiz: Node) -> AnimationPlayer:
	var a: AnimationPlayer = raiz.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["parado", "correr", "andar", "montado", "cortar", "minerar", "colher", "girar"]:
		for s in ["", "_l", "_2", "_h", "_c", "_a", "_b"]: if a.has_animation(n + s) and (s == "" or n != "girar"): a.get_animation(n + s).loop_mode = Animation.LOOP_LINEAR
	return a
