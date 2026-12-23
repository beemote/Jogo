extends RefCounted
class_name Real3D
# MATERIAIS REALISTAS: o modelo do Blender só diz o NOME do material de cada parte (pele-…, cabelo-…, linho, couro, aco…); aqui ele vira material de verdade.
# Todos os personagens dividem os mesmos materiais (a cor vem do vértice; a tinta e o piscar são por instância).
static var _m:={}
const P:={"linho":[3.2,1.6,.9,.12],"la":[2.6,1.75,1.1,.25],"seda":[2.4,1.3,.6,.35],"couro":[3.4,1.7,1.0,.05],"aco":[1.6,1.15,.8,0.0],"ouro":[2.0,1.1,.7,0.0],"malha":[5.0,1.7,1.2,0.0],"pelo":[3.0,1.7,1.3,.4],"cabo":[2.5,1.7,1.0,0.0],"escama":[4.0,1.7,1.2,.1],"palha":[6.0,1.5,1.4,0.0],"chifre":[2.0,1.8,.8,0.0],"dentefosco":[2.0,1.25,.3,0.0]}
const DE:={"palha":"la","chifre":"cabo","dentefosco":"linho"}
static func t(c:String)->Texture2D: return load("res://assets/real/"+c)
static var _s:={}
static func simples()->bool: return RenderingServer.get_rendering_device()==null   # web e aparelho sem Vulkan: não existe valor por instância; quem precisa de tinta ganha material próprio (Ator3D.tinta)
static func sombreador(n:String)->Shader:
	if not _s.has(n):
		var s:Shader=load("res://cliente/real/%s.gdshader"%n)
		if simples(): var c:=s.code; s=Shader.new(); s.code=c.replace("instance uniform","uniform")
		_s[n]=s
	return _s[n]
static func material(nome:String)->Material:
	nome=nome.get_slice(".",0)
	if _m.has(nome): return _m[nome]
	var m:=ShaderMaterial.new(); var b:=nome.get_slice("-",0); var x:=nome.get_slice("-",1) if "-" in nome else ""
	match b:
		"bicho": m.shader=sombreador("bicho"); m.set_shader_parameter("pincel",load("res://assets/pintado/peca_c.jpg"))
		"pele": m.shader=sombreador("pele"); m.set_shader_parameter("c",t("pele/%s.jpg"%x)); var s:="male" if x.ends_with("_male") else "female"; m.set_shader_parameter("n",t("pele/%s_caucasian_%s_n.jpg"%[x.get_slice("_",0),s]))
		"cabelo","sobr","cilio","barba":
			m.shader=sombreador("cabelo"); m.set_shader_parameter("c",t("cabelo/%s.webp"%x)); m.set_shader_parameter("corte",.32 if b=="cabelo" else .2)
			if b=="barba": m.set_shader_parameter("fofo",.8); m.set_shader_parameter("claro",1.5)
			if b in["sobr","cilio"]: m.set_shader_parameter("claro",1.0)
		"olho": m.shader=sombreador("olho"); m.set_shader_parameter("c",t("pele/olho_%s.webp"%x))
		"olholuz": m.shader=sombreador("olho"); m.set_shader_parameter("c",t("pele/olho_ice.webp")); m.set_shader_parameter("luz",1.6)
		"dente": m.shader=sombreador("cabelo"); m.set_shader_parameter("c",t("pele/dentes.webp")); m.set_shader_parameter("claro",1.0)
		"bota": m.shader=sombreador("pano"); m.set_shader_parameter("c",t("mat/%s_c.jpg"%x)); m.set_shader_parameter("n",t("mat/%s_n.jpg"%x)); m.set_shader_parameter("r",t("mat/couro_r.jpg")); m.set_shader_parameter("claro",3.4); m.set_shader_parameter("cinza",1.0)
		"luz": var q:=StandardMaterial3D.new(); q.vertex_color_use_as_albedo=true; q.emission_enabled=true; q.emission=Color(1,1,1); q.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY; q.emission_energy_multiplier=2.6; q.roughness=.15; _m[nome]=q; return q
		_:
			var p=P.get(b,P.linho); if not P.has(b): b="linho"
			m.shader=sombreador("pano"); for k in["c","n","r"]: m.set_shader_parameter(k,t("mat/%s_%s.jpg"%[DE.get(b,b),k]))
			m.set_shader_parameter("metal",1.0 if b in["aco","ouro"] else (.5 if b=="malha" else 0.0)); m.set_shader_parameter("vezes",p[0]); m.set_shader_parameter("claro",p[1]); m.set_shader_parameter("relevo",p[2]); m.set_shader_parameter("penugem",p[3])
	_m[nome]=m; return m
static func vestir(mi:MeshInstance3D)->void:
	for i in mi.mesh.get_surface_count():
		var a:=mi.mesh.surface_get_material(i); mi.set_surface_override_material(i,material(a.resource_name if a else "linho"))
