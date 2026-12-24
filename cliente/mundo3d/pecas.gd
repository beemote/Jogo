extends RefCounted
class_name Pecas3D
# AS PEÇAS 3D (modelos feitos no Blender → assets/modelos/props/<pacote>.glb): id do catálogo → malha pronta, sem repetir na memória.
# dados/modelos3d.json: id → [pacote, altura, xmin, xmax, zmin, zmax (, nome do nó)] em metros (1 ladrilho = 1 m).

static var _pac:={}        # pacote → {nome do nó: Mesh} (null = carregando)
static var _mat:ShaderMaterial
static var _vaz:ShaderMaterial
static var _grao:Texture2D
const PASTA:="res://assets/modelos/props/%s.glb"

static func info(id:String)->Array: return Dados.obter("modelos3d").get(id,Dados.obter("objetos3d").get(id,[]))
static func altura(id:String)->float: var i:=info(id); return float(i[1]) if i.size()>1 else 1.0

static func material()->ShaderMaterial:   # um só material para tudo que é parado (a cor vem do vértice)
	if _mat==null: _mat=ShaderMaterial.new(); _mat.shader=load("res://cliente/mundo3d/modelo.gdshader"); _mat.set_shader_parameter("pincel",load("res://assets/pintado/peca_c.jpg")); _mat.set_shader_parameter("folhinhas",load("res://assets/pintado/folhinhas.png"))
	return _mat
static func vazado()->ShaderMaterial:     # o que está na frente do herói fica pontilhado
	if _vaz==null: _vaz=material().duplicate(); _vaz.set_shader_parameter("tinta",Color(1,1,1,.32))
	return _vaz
static func grao()->Texture2D:
	if _grao==null:
		var f:=FastNoiseLite.new(); f.seed=7; f.frequency=.035; f.fractal_octaves=4
		_grao=ImageTexture.create_from_image(f.get_seamless_image(256,256)); var i:=_grao.get_image(); i.generate_mipmaps(); _grao=ImageTexture.create_from_image(i)
	return _grao

static func pacote(p:String)->Dictionary:
	if _pac.has(p): return _pac[p]
	var d:={}; var c=load(PASTA%p) if ResourceLoader.exists(PASTA%p) else null
	if c is PackedScene:
		var n:Node=c.instantiate()
		for m in n.find_children("*","MeshInstance3D",true,false): d[String(m.name)]=m.mesh
		n.free()
	_pac[p]=d; return d

static func malha(id:String)->Mesh:   # null = peça sem modelo
	var i:=info(id)
	if i.is_empty(): return null
	var no:=str(i[6]) if i.size()>6 else id
	return pacote(str(i[0])).get(no)

static func do_mundo(nome:String)->Mesh: return pacote("mundo").get(nome)

# nó pronto da peça (com a parte que gira, se tiver)
static func criar(id:String,sombra:=true)->MeshInstance3D:
	var m:=malha(id)
	if m==null: return null
	var n:=MeshInstance3D.new(); n.mesh=m; n.material_override=material()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra and m.get_aabb().size.y>.35 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g=pacote(str(info(id)[0])).get(id+"__gira")
	if g!=null: var h:=MeshInstance3D.new(); h.name="gira"; h.mesh=g; h.material_override=material(); n.add_child(h); Vista.girar(h)
	return n

# piso pintado de sala/masmorra: P = {pinta, medida, torto, borrao, forca, vivo, tom} (dados/mundo3d.json)
static func piso(tex:Texture2D,P:Dictionary)->ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=load("res://cliente/mundo3d/piso.gdshader"); m.set_shader_parameter("tex",tex); m.set_shader_parameter("grao",grao()); m.set_shader_parameter("riscos",Vista.riscos.get_texture())
	m.set_shader_parameter("tinta",load("res://assets/pintado/chao_c.jpg")); m.set_shader_parameter("pincel",load("res://assets/pintado/peca_c.jpg")); m.set_shader_parameter("tom",Color(str(P.get("tom","#ffffff"))))
	for k in ["pinta","medida","torto","borrao","forca","vivo","rocha"]: if P.has(k): m.set_shader_parameter(k,float(P[k]))
	return m
