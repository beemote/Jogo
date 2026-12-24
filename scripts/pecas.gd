class_name Pecas
const FERAS := ["golem", "golem_gelo", "golem_brasa", "lobo", "lobo_neve", "javali", "onca", "urso_neve", "sapo", "tatu", "jacare", "sucuri", "boitata", "touro", "ema_brava", "vespa", "aranha", "escorpiao", "esqueleto", "ente", "rainha_raiz"]   ## criaturas com veios de luz
## Carrega os modelos do Blender e troca os materiais pelos nossos shaders.
static var _mat := {}
static var _malha := {}
static var _cena := {}
const FURA := ["carvalho", "carvalho_b", "pinheiro", "pinheiro_neve", "morta", "morta_b", "salgueiro", "acacia", "casa_a", "casa_b", "casa_c", "casa_torre", "prefeitura", "forja", "fornalha", "serraria", "curtume", "tear", "cantaria", "mercado", "banco", "estabulo", "muralha", "torre", "portao", "tenda", "tenda_b", "arco_ruina", "madeira_1", "madeira_2", "madeira_3", "madeira_4", "madeira_5", "madeira_6", "barraca", "barraca_b", "mandacaru", "coluna_inteira", "madeira_7", "madeira_8", "ipe_amarelo", "ipe_rosa", "ipe_branco", "buriti", "morta_c", "pinheiro_luz"]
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
## malha solta (cenário, armas) já com o material certo
static func malha(n: String, tinta := Color.WHITE) -> Mesh:
	var k := n + tinta.to_html()
	if not _malha.has(k):
		var c := cena(n).instantiate()
		var m: Mesh = _acha(c).mesh.duplicate()
		for s in m.get_surface_count(): m.surface_set_material(s, folhagem() if n in FOLHA else folhagem(0.8, true) if n.begins_with("pinheiro") or n == "madeira_4" else pintado(tinta, 1.0 if n in VENTO else 0.0, n in FURA, n in TELHA, not n.begins_with("arma_") and not n.begins_with("enf_")))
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

## ator com esqueleto: cada superfície recebe um material só dele (para piscar, congelar, sumir)
static func veste(raiz: Node, tinta := Color.WHITE) -> Array:
	var r := []
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		var base = m.mesh.surface_get_material(0)
		var s := ShaderMaterial.new()
		if base is BaseMaterial3D and base.albedo_texture: s.shader = load("res://shaders/gente.gdshader"); s.set_shader_parameter("tex", base.albedo_texture)
		else: s.shader = load("res://shaders/pintado.gdshader")
		if raiz.scene_file_path.get_file().get_basename() in FERAS: s.set_shader_parameter("fendas", 1.0)
		s.set_shader_parameter("tinta", tinta); m.material_override = s; r.append(s)
	return r
static func anima(raiz: Node) -> AnimationPlayer:
	var a: AnimationPlayer = raiz.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["parado", "correr", "andar", "montado", "cortar", "minerar", "colher", "girar"]:
		if a.has_animation(n): a.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	return a
