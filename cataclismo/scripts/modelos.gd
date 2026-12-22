class_name Modelos
extends RefCounted
## Carrega as peças feitas no Blender (pasta modelos/) e põe os materiais do jogo.

const ARQUIVOS := ["construcao", "natureza", "objetos", "magias"]
const FOLHAS := {
	"folhas_verde": [Color(0.08, 0.27, 0.05), Color(0.4, 0.66, 0.12)],
	"folhas_lima": [Color(0.14, 0.33, 0.04), Color(0.6, 0.76, 0.14)],
	"folhas_rosa": [Color(0.62, 0.16, 0.32), Color(1.0, 0.66, 0.78)],
	"folhas_ouro": [Color(0.6, 0.18, 0.03), Color(1.0, 0.62, 0.1)],
	"folhas_pinho": [Color(0.03, 0.16, 0.08), Color(0.17, 0.44, 0.17)],
}
static var _m := {}
static var _mats := {}


static func malha(nome: String) -> ArrayMesh:
	if _m.is_empty():
		for a in ARQUIVOS:
			var cena: Node = load("res://modelos/%s.glb" % a).instantiate()
			for mi in cena.find_children("*", "MeshInstance3D", true, false):
				var me: ArrayMesh = mi.mesh
				for k in me.get_surface_count():
					me.surface_set_material(k, material(me.surface_get_material(k).resource_name, String(mi.name)))
				_m[String(mi.name)] = me
			cena.free()
	return _m[nome]


static func material(nome: String, dono := "") -> Material:
	if dono.begins_with("flor"):
		nome = "flor"
	if _mats.has(nome):
		return _mats[nome]
	var m: Material
	if FOLHAS.has(nome):
		m = Arte.shader("folhagem", {"folhas": Arte.tex_folhas(), "escuro": FOLHAS[nome][0], "claro": FOLHAS[nome][1]})
	else:
		match nome:
			"gelo", "lava", "vento", "flor":
				m = Arte.shader(nome)
			"fogo", "explosao", "funil", "onda":
				m = Arte.com_ruido(nome)
			"olho_fogo":
				m = StandardMaterial3D.new()
				m.albedo_color = Color(0.2, 0.0, 0.0)
			_:
				m = StandardMaterial3D.new()
				m.vertex_color_use_as_albedo = true
				m.roughness = 0.92
				if nome == "vidro":
					m.emission_enabled = true
					m.emission = Color(1.0, 0.62, 0.22)
					m.emission_energy_multiplier = 0.45
	_mats[nome] = m
	return m


static func peca(nome: String, esc := 1.0, giro := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha(nome)
	mi.scale = Vector3.ONE * esc
	mi.rotation.y = giro
	return mi
