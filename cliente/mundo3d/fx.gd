extends RefCounted
class_name Fx
# VFX DO JOGO: cada efeito é uma pilha de CAMADAS com hora marcada (dados/vfx.json → efeitos), pintada por uma PALETA (paletas).
# Fogo, fumaça e energia são filmes de fluido simulado (assets/vfx, blender/vfx/*.py). Só desenho: quem decide o golpe é o servidor.
# Camada: {"k":tipo, "t":começa, "d":dura (ou "T"= o tempo do efeito), "e":[tamanho de, até] em raios, "y":altura, "pal":outra paleta…}

const FOLHAS:={"explosao":[8,4],"fogo":[8,4],"fumo":[8,4],"anel":[8,4],"jato":[8,4],"coluna":[8,4],"energia":[8,4],"respingo":[8,4],"impacto":[4,4],"raio":[4,2],"corte":[1,4],"circulo":[2,2],"rachadura":[2,2],"grao":[4,4]}
const GRAOS:={"brasa":0,"risco":1,"estrela":2,"brilho":3,"folha":4,"petala":5,"pena":6,"floco":7,"gota":8,"lasca":9,"pedra":10,"caveira":11,"cruz":12,"bolha":13,"nevoa":14,"losango":15}
const SOLIDOS:=["folha","petala","pena","gota","lasca","pedra"]
static var _tex:={}; static var _pal:={}; static var _sh:={}; static var _malha:={}; static var _q:QuadMesh; static var _p:PlaneMesh

static func dados()->Dictionary: return Dados.obter("vfx")
static func tem(n:String)->bool: return dados().get("efeitos",{}).has(n)
static func bom()->bool: return RenderingServer.get_rendering_device()!=null and str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))=="forward_plus" and OS.get_environment("CELULAR")==""
static func folha(n:String)->Texture2D:
	if not _tex.has(n): _tex[n]=load("res://assets/vfx/%s.png"%n)
	return _tex[n]
static func shader(n:String)->Shader:   # no computador as beiras se misturam com o chão (precisa ler a profundidade)
	if not _sh.has(n):
		var s:Shader=load("res://cliente/mundo3d/%s.gdshader"%("casca" if n=="poco" else n))
		if n=="poco": var cp:=s.code; s=Shader.new(); s.code=cp.replace("depth_draw_never","depth_draw_always")   # o poço negro esconde o que passa atrás dele
		if bom() and "//DEFINE" in s.code: var c:=s.code; s=Shader.new(); s.code=c.replace("//DEFINE","#define MACIO\nuniform sampler2D fundo : hint_depth_texture, filter_nearest, repeat_disable;")
		_sh[n]=s
	return _sh[n]
# paleta: nome de dados/vfx.json, lista de cores (escuro → claro) ou {cor,cor2} das receitas antigas
static func paleta(p)->Dictionary:
	var k:=str(p)
	if _pal.has(k): return _pal[k]
	var cs:Array=[]; var fu:=Color("#4a4642")
	if p is Dictionary:
		var a:=Color(str(p.get("cor","#ffffff"))); var b:=Color(str(p.get("cor2","#ffb040"))); cs=[b.darkened(.86),b.darkened(.5),b.lerp(b.lightened(.1),.5),a.lerp(b,.35),a.lightened(.5),Color.WHITE]; fu=b.darkened(.55).lerp(Color("#5a5650"),.45)
	else:
		var d=dados().get("paletas",{}).get(k,null) if p is String else {"c":p}
		if d==null: d=dados().paletas.arcano
		for c in d.c: cs.append(Color(str(c)))
		fu=Color(str(d.get("fumo",Color(cs[1]).lerp(Color("#5a5650"),.4).to_html(false))))
	var g:=Gradient.new(); var o:=PackedFloat32Array(); for i in cs.size(): o.append(float(i)/(cs.size()-1))
	g.offsets=o; g.colors=PackedColorArray(cs); var t:=GradientTexture1D.new(); t.gradient=g; t.width=128
	_pal[k]={"tex":t,"fumo":fu,"cor":g.sample(.72),"forte":g.sample(.5),"claro":g.sample(.9),"escuro":g.sample(.2)}; return _pal[k]
static func claridade()->float: return clampf(.22+Vista.sol.light_energy*.62,.30,1.0) if is_instance_valid(Vista.sol) else 1.0
static func quad(chao:=false)->Mesh:
	if _q==null: _q=QuadMesh.new(); _q.size=Vector2(2,2); _q.custom_aabb=AABB(Vector3(-2,-2,-2),Vector3(4,4,4)); _p=PlaneMesh.new(); _p.size=Vector2(2,2)
	return _p if chao else _q
static func material(fo:String,pal:Dictionary,L:={})->ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=shader("filme"); var F:Array=FOLHAS[fo]; m.set_shader_parameter("folha",folha(fo)); m.set_shader_parameter("rampa",pal.tex); m.set_shader_parameter("quadros",Vector2(F[0],F[1])); var fx:Array=L.get("q",[0,F[0]*F[1]-1]); m.set_shader_parameter("faixa",Vector2(fx[0],fx[1]))
	m.set_shader_parameter("brilho",float(L.get("brilho",2.4))); m.set_shader_parameter("tampa",float(L.get("tampa",.85))); m.set_shader_parameter("fumo",Color(str(L.fumo)) if L.has("fumo") else pal.fumo); m.set_shader_parameter("claro",claridade()); m.set_shader_parameter("vira",float(L.get("vira",1))); m.set_shader_parameter("gira_q",float(L.get("ciclo",0))); m.set_shader_parameter("calor",float(L.get("calor",.60 if fo=="energia" else (.8 if fo in ["coluna","anel"] else (.66 if fo=="fogo" else 1.0))))); m.set_shader_parameter("macio",float(L.get("macio",.5 if int(L.get("vira",1))!=0 else 0.0))); return m
static func _nm(no:Node3D,mesh:Mesh,m:Material)->MeshInstance3D:
	if m.render_priority==0: m.render_priority=10   # sempre por cima dos remendos do chão
	var n:=MeshInstance3D.new(); n.mesh=mesh; n.material_override=m; n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(n); return n

# malhas que nascem de conta: arco do golpe, tubo (furacão, feixe)
static func arco(a:float)->Mesh:
	var k:="a%.2f"%a
	if not _malha.has(k):
		var s:=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var N:=40
		for i in N+1: 
			var u:=float(i)/N; var g:=(u-.5)*a
			for j in 5: var v:=j/4.0; var r:=lerpf(.36,1.0,v); s.set_uv(Vector2(u,v)); s.add_vertex(Vector3(sin(g)*r,.10*sin(v*PI)-.05*v,cos(g)*r))
		for i in N: for j in 4: var b:=i*5+j; for q in [b,b+1,b+5,b+1,b+6,b+5]: s.add_index(q)
		_malha[k]=s.commit()
	return _malha[k]
static func tubo(r0:float,r1:float,z:=false)->Mesh:   # em pé (y 0→1) ou deitado (z 0→1); uv.y = 1 no pé / 0 no começo do feixe
	var k:="t%.2f %.2f %s"%[r0,r1,z]
	if not _malha.has(k):
		var s:=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var N:=24; var M:=10
		for j in M+1:
			var v:=float(j)/M; var r:=lerpf(r0,r1,pow(v,1.35))
			for i in N+1: var g:=TAU*i/N; s.set_uv(Vector2(float(i)/N,v if z else 1.0-v)); s.set_normal(Vector3(sin(g),cos(g),0) if z else Vector3(sin(g),0,cos(g))); s.add_vertex(Vector3(sin(g)*r,cos(g)*r,v) if z else Vector3(sin(g)*r,v,cos(g)*r))
		for j in M: for i in N: var b:=j*(N+1)+i; for q in [b,b+1,b+N+1,b+1,b+N+2,b+N+1]: s.add_index(q)
		_malha[k]=s.commit()
	return _malha[k]

# ---------------------------------------------------------------- tocar
# o = {r:raio (m), pal, dur, seguir:Node2D, dir:Vector3, para:Vector3, peca, bicho}
static func tocar(nome:String,pos:Vector3,o:={})->Node3D:
	if not Vista.pronto() or pos.distance_to(Vista._foco)>48: return null
	var E:Dictionary=dados().get("efeitos",{}).get(nome,{}); if E.is_empty(): return null
	var no:=Node3D.new(); no.position=pos; no.add_to_group("vfx"); Vista.raiz.add_child(no); var C:=_ctx(E,o); var tw:=no.create_tween().set_parallel(); var fim:=_camadas(no,tw,E.c,C)
	var s=o.get("seguir")
	if s is Node2D and is_instance_valid(s): var ref:WeakRef=weakref(s); tw.tween_method(func(_v:float): var n=ref.get_ref(); if n: no.position=Vista.p3(n.global_position,pos.y-Vista.altura(n.global_position)),0.0,1.0,fim)
	var t2:=no.create_tween(); t2.tween_interval(fim+.15); t2.tween_callback(no.queue_free); return no
static func _ctx(E:Dictionary,o:Dictionary)->Dictionary:
	var d:Vector3=o.get("dir",Vector3(0,0,1)); d.y=0; if d.length()<.01: d=Vector3(0,0,1)
	return {"r":float(o.get("r",E.get("r",1.4))),"pal":paleta(o.pal) if o.get("pal") else paleta(E.get("pal","arcano")),"T":float(o.get("dur",E.get("dur",1.6))),"dir":d.normalized(),"para":o.get("para"),"peca":str(o.get("peca","")),"bicho":str(o.get("bicho",""))}
static func _tempo(v,C:Dictionary)->float: return maxf(.05,float(C.T)+float(str(v).substr(1))) if v is String else float(v)
static func _camadas(no:Node3D,tw:Tween,cs:Array,C:Dictionary)->float:
	var fim:=.1
	for L in cs:
		var D:=C
		if L.has("pal"): D=C.duplicate(); D.pal=paleta(L.pal)
		var t:=float(L.get("t",0)); var d:=_tempo(L.get("d",.6),C); fim=maxf(fim,t+d+float(L.get("sobra",0)))
		match str(L.k):
			"filme": _filme(no,tw,L,D,t,d)
			"onda": _onda(no,tw,L,D,t,d)
			"bola": _bola(no,tw,L,D,t,d)
			"corte": _corte(no,tw,L,D,t,d)
			"part": fim=maxf(fim,t+d+_part(no,L,D,t,d))
			"peca": _peca(no,tw,L,D,t,d)
			"casca": _casca(no,tw,L,D,t,d)
			"cauda": _cauda(no,tw,L,D,t,d)
			"elo": _elo(no,tw,L,D,t,d)
			"luz": _luz(no,tw,L,D,t,d)
			"treme": tw.tween_callback(func(): Vista.tremer(float(L.get("f",.1)),no.global_position)).set_delay(t)
			"ar": _ar(no,tw,L,D,t,d)
			"bicho": _bicho(no,tw,L,D,t,d)
	return fim
static func _v3(a,d:=Vector3.ZERO)->Vector3: return Vector3(a[0],a[1],a[2]) if a is Array else d
static func _bl(b:Basis,v:Vector3)->Basis: return Basis(b.x*v.x,b.y*v.y,b.z*v.z)
static func _mostra(tw:Tween,n:Node3D,t:float)->void:
	if t>.01: n.visible=false; tw.tween_callback(func(): if is_instance_valid(n): n.visible=true).set_delay(t)
static func _some(tw:Tween,m:ShaderMaterial,t:float,d:float,f0:=1.0,entra:=0.0)->void:
	if entra>0: m.set_shader_parameter("forca",0.0); tw.tween_method(func(v:float): m.set_shader_parameter("forca",v),0.0,f0,entra).set_delay(t)
	else: m.set_shader_parameter("forca",f0)
	tw.tween_method(func(v:float): m.set_shader_parameter("forca",v),f0,0.0,d).set_delay(t+maxf(entra,0)).set_ease(Tween.EASE_IN)
static func _filme(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t0:float,d:float)->void:
	var fo:=str(L.get("f","fumo")); var N:=int(L.get("n",1)); var vira:=int(L.get("vira",1)); var e:Array=L.get("e",[1,1]); var R:float=1.0 if L.get("abs") else float(C.r); var sp:=float(L.get("roda",0))*float(C.r); var a0:=randf()*TAU
	for i in N:
		var t:=t0+float(L.get("passo",0))*i; var m:=material(fo,C.pal,L); m.set_shader_parameter("q",randf() if L.has("ciclo") else 0.0)
		var g=L.get("giro",0); m.set_shader_parameter("giro",randf()*TAU if g is String else deg_to_rad(float(g)))
		var n:=_nm(no,quad(vira==0),m); var an:=a0+TAU*i/N; var j:=(1.0+randf_range(-.18,.18)) if N>1 else 1.0; var q:=Vector3(sin(an),0,cos(an))*sp*(1.0 if N>1 else 0.0)
		n.position=q+Vector3(0,float(L.get("y",0.12 if vira==0 else .8)),0)+(C.dir as Vector3)*float(L.get("frente",0)); if L.get("mao"): n.position+=(C.dir as Vector3)*float(C.r)*.5
		var x:=float(L.get("largo",1.0)); var es:=func(v:float)->Vector3: return Vector3(v*x,v,v) if vira!=0 else Vector3(v,v,v)
		m.set_shader_parameter("perto",float(L.perto) if L.has("perto") else clampf(maxf(float(e[0]),float(e[1]))*R*.55,.2,1.6) if vira==1 or vira==2 else 0.0); n.scale=es.call(maxf(.01,float(e[0])*R*j)); tw.tween_property(n,"scale",es.call(float(e[1])*R*j),d*float(L.get("cresce",.8))).set_delay(t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC if not L.get("reto") else Tween.TRANS_LINEAR)
		if not L.has("ciclo"): 
			if L.get("volta"): tw.tween_method(func(v:float): m.set_shader_parameter("q",v),1.0,0.0,d).set_delay(t)
			else: tw.tween_method(func(v:float): m.set_shader_parameter("q",v),0.0,1.0,d).set_delay(t)
		if L.has("sobe"): tw.tween_property(n,"position:y",n.position.y+float(L.sobe),d).set_delay(t)
		if L.has("rodar"): var gi:float=m.get_shader_parameter("giro"); tw.tween_method(func(v:float): m.set_shader_parameter("giro",v),gi,gi+deg_to_rad(float(L.rodar))*d,d).set_delay(t)
		_mostra(tw,n,t); var so:=float(L.get("some",.35))*d; _some(tw,m,t+d-so-float(L.get("entra",0)),so,float(L.get("forca",1)),0.0)
		if L.has("entra"): m.set_shader_parameter("forca",0.0); tw.tween_method(func(v:float): m.set_shader_parameter("forca",v),0.0,float(L.get("forca",1)),float(L.entra)).set_delay(t)
# nuvem de bolas em volume (bolha.gdshader): n bolas de raio e·r espalhadas por roda·r. calor 0 poeira · 1 fogo→fumaça · 2 energia. forma: "cupula", "chao" (anel de poeira), "chama"
static func esfera()->Mesh:
	if not _malha.has("bolha"): var s:=SphereMesh.new(); s.radius=1; s.height=2; s.radial_segments=32 if bom() else 16; s.rings=18 if bom() else 9; s.custom_aabb=AABB(Vector3(-5,-5,-5),Vector3(10,10,10)); _malha.bolha=s
	return _malha.bolha
static func tinta_bola(L:Dictionary,C:Dictionary)->ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=shader("bolha"); m.set_shader_parameter("rampa",C.pal.tex); m.set_shader_parameter("fumo",(C.pal.forte as Color).lerp(C.pal.escuro,.45).lerp(C.pal.fumo,.25) if str(L.get("fumo",""))=="@" else (Color(str(L.fumo)) if L.has("fumo") else C.pal.fumo)); m.set_shader_parameter("tampa",float(L.get("tampa",1))); m.set_shader_parameter("calor",float(L.get("calor",1))); m.set_shader_parameter("brilho",float(L.get("brilho",2.2))); m.set_shader_parameter("claro",claridade()); m.set_shader_parameter("sol",Vista.sol.global_basis.z if is_instance_valid(Vista.sol) else Vector3(.4,.8,.3)); return m
static func _bola(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:
	var m:=tinta_bola(L,C); m.render_priority=9; var fm:=str(L.get("forma","cupula")); var ch:=fm=="chama"; var n:=int(L.get("n",12)); if not bom(): n=maxi(3,int(n*.7))
	var R:float=1.0 if L.get("abs") else float(C.r); var ro:=float(L.get("roda",.55))*R; var e:=float(L.get("e",.5))*R; if float(L.get("calor",1))<.5: e=minf(e,.62)
	var ps:=float(L.get("passo",.10)); var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_custom_data=true; mm.use_colors=true; mm.mesh=esfera(); mm.instance_count=n
	for i in n:
		var u:=(i+.5)/n; var an:=i*2.39996+randf()*.5; var h:=0.0; var x:=1.0; var k:=randf_range(.62,1.12)
		match fm:
			"cupula": h=lerpf(.05,1.0,1.0-u); x=sqrt(maxf(0,1.0-h*h))*(1.0 if i%3 else .45); k*=lerpf(1.0,.72,x); if i==0: x=0.0; k=1.25
			"chao": h=.05
			_: x=sqrt(u); h=0.0; k*=lerpf(1.15,.6,x)
		var p:=Vector3(cos(an)*x,h*float(L.get("alto",.8)),sin(an)*x)*ro
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,randf()*TAU).scaled(Vector3.ONE*e*k),p*(.35 if not ch else 1.0))); var dr:=p.normalized()*.5+Vector3.ONE*.5; mm.set_instance_color(i,Color(dr.x,dr.y,dr.z)); mm.set_instance_custom_data(i,Color(randf(),(randf() if ch else ps*randf()*(1.0 if i>n/4 else .3)),k,randf_range(.75,1.15)))
	var g:=MultiMeshInstance3D.new(); g.multimesh=mm; g.material_override=m; g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.position=Vector3(0,float(L.get("y",.35)),0)+(C.dir as Vector3)*float(L.get("frente",0)); g.custom_aabb=AABB(Vector3.ONE*-(ro+e*3),Vector3.ONE*(ro+e*3)*2); no.add_child(g)
	m.set_shader_parameter("espalha",0.0 if ch else ro*.75); m.set_shader_parameter("sobe",float(L.get("sobe",.6))*(R if ch else 1.0))
	if ch: m.set_shader_parameter("ciclo",float(L.get("ciclo",1.6))); m.set_shader_parameter("estica",float(L.get("estica",2.0))); g.scale=Vector3.ONE*.05; tw.tween_property(g,"scale",Vector3.ONE,.18).set_delay(t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(g,"scale",Vector3(.6,.02,.6),.3).set_delay(t+maxf(.2,d-.3)).set_ease(Tween.EASE_IN)
	else: tw.tween_method(func(v:float): m.set_shader_parameter("q",v),0.0,1.0,d).set_delay(t)
	_mostra(tw,g,t)
static func _onda(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:
	var m:=ShaderMaterial.new(); m.shader=shader("onda"); m.set_shader_parameter("rampa",C.pal.tex); m.set_shader_parameter("grao",Pecas3D.grao()); m.set_shader_parameter("brilho",float(L.get("brilho",2.0))); m.set_shader_parameter("semente",randf()); m.render_priority=8
	var n:=_nm(no,quad(true),m); n.position.y=float(L.get("y",.13)); var e:Array=L.get("e",[.5,1.5]); var R:=float(C.r); n.scale=Vector3.ONE*float(e[0])*R; tw.tween_property(n,"scale",Vector3.ONE*float(e[1])*R,d).set_delay(t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO); tw.tween_method(func(v:float): m.set_shader_parameter("q",v),0.0,1.0,d).set_delay(t).set_ease(Tween.EASE_OUT); _mostra(tw,n,t)
static func _corte(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:
	var m:=material("corte",C.pal,L); var ca:=float(L.get("cauda",.85)); var n:=_nm(no,arco(deg_to_rad(float(L.get("arco",200)))),m); m.set_shader_parameter("vira",0.0); m.set_shader_parameter("macio",.0); var g:=_v3(L.get("g",[0,0,0])); var b:=Basis(Vector3.UP,atan2((C.dir as Vector3).x,(C.dir as Vector3).z)+deg_to_rad(g.y))*Basis(Vector3(0,0,1),deg_to_rad(g.z))*Basis(Vector3(1,0,0),deg_to_rad(g.x)); var e:=float(L.get("e",1.2))*float(C.r)
	if L.get("inv"): b=b*Basis(Vector3(0,0,1),PI)
	n.transform=Transform3D(_bl(b,Vector3.ONE*e),Vector3(0,float(L.get("y",.95)),0)+(C.dir as Vector3)*float(L.get("frente",0)))
	tw.tween_method(func(v:float): m.set_shader_parameter("rastro",Vector4(1,v,ca,float(L.get("v",0)))),0.0,1.0+ca*.9,d*1.3).set_delay(t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if L.has("voa"): tw.tween_property(n,"position",n.position+(C.dir as Vector3)*float(L.voa),d).set_delay(t)
	m.set_shader_parameter("rastro",Vector4(1,0,ca,0)); _mostra(tw,n,t); _some(tw,m,t+d*.6,d*.7)
static func _part(no:Node3D,L:Dictionary,C:Dictionary,t:float,d:float)->float:   # devolve quanto ainda dura depois
	var g:=str(L.get("g","brasa")); var filme:=FOLHAS.has(g); var L2:=L.duplicate()
	if not filme: L2.q=[GRAOS[g],GRAOS[g]]
	var risco:bool=g=="risco" or L.get("alinha",false); L2.vira=4 if risco else 1
	if not L2.has("tampa"): L2.tampa=.7 if filme else 0.0
	var m:=material(g if filme else "grao",C.pal,L2); m.set_shader_parameter("peca",1.0); if g in SOLIDOS: m.set_shader_parameter("solido",1.0); m.set_shader_parameter("tampa",1.0)
	m.set_shader_parameter("perto",.45 if filme else .12); m.render_priority=11; var p:=CPUParticles3D.new(); p.mesh=quad(); p.material_override=m; p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bola:=g in ["explosao","fumo","fogo"]   # rastro de fogo e de fumaça: bolinhas em volume, não foto
	if bola:
		var LB:=L.duplicate(); LB.calor=0.0 if g=="fumo" else (1.0 if (C.pal.cor as Color).r>.8 and (C.pal.cor as Color).b<.5 else 2.0); LB.tampa=clampf(.3+float(L.get("tampa",.7)),.3,1.0)
		if g=="fumo" and float(L.get("brilho",0))>=.9: LB.fumo="@"
		var mb:=tinta_bola(LB,C); mb.set_shader_parameter("peca",1.0); p.mesh=esfera(); p.material_override=mb
	var R:float=float(C.r)*float(L.get("raio",1)); var vi:=float(L.get("vida",.7)); p.lifetime=vi; p.amount=maxi(1,int(float(L.get("n",16))*(1.0 if bom() else .6))); p.lifetime_randomness=.45; p.emitting=false
	var e:=float(L.get("e",.12))*(.48 if bola else 1.0); p.scale_amount_min=e*.55; p.scale_amount_max=e*1.25; var c:=Curve.new(); var ec:Array=L.get("curva",[.45,1,.55] if bola else [.5,1,0] if not filme else [.45,1,1.25]); c.max_value=2; c.add_point(Vector2(0,ec[0])); c.add_point(Vector2(.3,ec[1])); c.add_point(Vector2(1,ec[2])); p.scale_amount_curve=c
	if filme: p.anim_speed_min=1; p.anim_speed_max=1
	var gr:=Gradient.new(); gr.offsets=PackedFloat32Array([0,.12,.65,1]); gr.colors=PackedColorArray([Color(1,1,1,0 if filme else 1),Color(1,1,1,1),Color(1,1,1,.9),Color(1,1,1,0)]); p.color_ramp=gr
	if not risco: p.angle_min=-180; p.angle_max=180; var w:=float(L.get("rola",90)); p.angular_velocity_min=-w; p.angular_velocity_max=w
	else: p.particle_flag_align_y=true
	p.position=Vector3(0,float(L.get("y",.5)),0)+(C.dir as Vector3)*float(L.get("frente",0)); p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius=R*.25; p.direction=Vector3.UP; p.gravity=Vector3(0,float(L.get("cai",0)),0); var v:Array=L.get("v",[1,3]); p.initial_velocity_min=v[0]; p.initial_velocity_max=v[1]; var forma:=str(L.get("forma","estouro")); var um:=forma in ["estouro","leque"]
	var disco:=func(den:float,alt:float): p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING; p.emission_ring_axis=Vector3.UP; p.emission_ring_radius=R; p.emission_ring_inner_radius=R*den; p.emission_ring_height=alt
	match forma:
		"estouro": p.spread=float(L.get("abre",75)); p.damping_min=float(L.get("freio",1.5)); p.damping_max=float(L.get("freio",1.5))*2; p.explosiveness=.95
		"leque": p.direction=(C.dir as Vector3)+Vector3(0,.12,0); p.spread=float(L.get("abre",22)); p.explosiveness=.9; p.damping_min=float(L.get("freio",1)); p.damping_max=p.damping_min*2
		"jorro": p.direction=(C.dir as Vector3)+Vector3(0,.10,0); p.spread=float(L.get("abre",12)); p.damping_min=float(L.get("freio",1)); p.damping_max=p.damping_min*2; p.emission_sphere_radius=.12
		"volta":   # sai do alvo e vem para quem usou
			var lon:Vector3=((C.para as Vector3)-no.position) if C.para is Vector3 else (C.dir as Vector3)*4; p.position=lon+Vector3(0,.9,0); p.emission_sphere_radius=.3; p.direction=-lon.normalized(); p.spread=9; var ve:=lon.length()/vi; p.initial_velocity_min=ve*.9; p.initial_velocity_max=ve*1.2
		"sobe": disco.call(float(L.get("dentro",.1)),.2); p.spread=6
		"chove": disco.call(0.0,.6); p.position.y=float(L.get("y",7)); p.direction=Vector3(-.12,-1,.08); p.spread=2; if g=="risco" or g=="gota": p.particle_flag_align_y=true; m.set_shader_parameter("vira",4.0); p.angle_min=0; p.angle_max=0; p.angular_velocity_min=0; p.angular_velocity_max=0
		"gira": disco.call(.75,float(L.get("alto",.8))); p.spread=25; p.tangential_accel_min=R*5; p.tangential_accel_max=R*8; p.radial_accel_min=-R*4.5; p.radial_accel_max=-R*3
		"puxa": disco.call(.8,.9); p.spread=180; p.initial_velocity_min=0; p.initial_velocity_max=.1; p.radial_accel_min=-R*7/(vi*vi)*.5; p.radial_accel_max=-R*5/(vi*vi)*.5
		"rastro": p.local_coords=false; p.emission_sphere_radius=float(L.get("raio",.12)); p.spread=180
		"flutua": disco.call(0.0,.9); p.spread=180
	p.one_shot=um; if um: p.explosiveness=float(L.get("junto",p.explosiveness))
	no.add_child(p)
	var li:=func(): if is_instance_valid(p): p.emitting=true
	if t>.01: no.create_tween().tween_callback(li).set_delay(t)
	else: p.emitting=true
	if not um: no.create_tween().tween_callback(func(): if is_instance_valid(p): p.emitting=false).set_delay(t+d)
	return vi
static func _cauda(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:   # risco de luz atrás do tiro (a frente é o +Z dele); estica conforme ele anda
	var L2:=L.duplicate(); L2.vira=4; L2.macio=0.0; L2.q=[1,1]; var m:=material("grao",C.pal,L2); var n:=_nm(no,quad(),m); var c:=float(L.get("e",2.6)); var w:=float(L.get("w",.14)); n.basis=Basis(Vector3(w,0,0),Vector3(0,0,.05),Vector3(0,-1,0)); n.position.y=float(L.get("y",0))
	tw.tween_method(func(v:float): n.basis=Basis(Vector3(w,0,0),Vector3(0,0,c*.5*v),Vector3(0,-1,0)); n.position.z=-c*.5*v+.25,.05,1.0,minf(.16,d*.6)).set_delay(t)
static func _luz(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:
	var l:=OmniLight3D.new(); l.light_color=C.pal.cor; l.omni_range=float(L.get("alc",3.2))*maxf(1.3,float(C.r)); l.position.y=float(L.get("y",1.2)); var e:=float(L.get("e",4))*lerpf(.75,.30,claridade()); l.light_energy=0.0; no.add_child(l); tw.tween_property(l,"light_energy",e,minf(.07,d*.2)).set_delay(t); tw.tween_property(l,"light_energy",0.0,d*.9).set_delay(t+minf(.08,d*.2) if not L.get("fica") else t+d*.65).set_ease(Tween.EASE_OUT)
static func _ar(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:
	if not bom(): return
	var m:=ShaderMaterial.new(); m.shader=shader("onda_ar"); m.render_priority=8; var n:=_nm(no,quad(),m); n.position.y=float(L.get("y",.7)); n.scale=Vector3.ONE*float(L.get("e",2.2))*float(C.r); tw.tween_method(func(v:float): m.set_shader_parameter("q",v),0.0,1.0,d).set_delay(t).set_ease(Tween.EASE_OUT); _mostra(tw,n,t)
static func _casca(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:
	var mo:=int(L.get("modo",0)); var m:=ShaderMaterial.new(); m.shader=shader("casca" if mo!=3 else "poco"); m.set_shader_parameter("modo",mo); m.set_shader_parameter("rampa",C.pal.tex); m.set_shader_parameter("grao",Pecas3D.grao()); m.set_shader_parameter("brilho",float(L.get("brilho",2.0))); m.set_shader_parameter("semente",randf()); m.render_priority=9; var e:=float(L.get("e",1))*float(C.r); var n:MeshInstance3D
	match mo:
		0: 
			if not _malha.has("esf"): var s:=SphereMesh.new(); s.radius=1; s.height=2; s.radial_segments=40; s.rings=20; _malha.esf=s
			n=_nm(no,_malha.esf,m); n.position.y=float(L.get("y",.15)); n.scale=Vector3.ONE*e*.75; tw.tween_property(n,"scale",Vector3.ONE*e,.35).set_delay(t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		1: var r:Array=L.get("boca",[.35,1.0]); n=_nm(no,tubo(r[0],r[1]),m); n.position.y=float(L.get("y",0)); n.scale=Vector3(e,float(L.get("alto",3)),e)
		2:
			var a:=no.position+Vector3(0,float(L.get("y",1.0)),0)+(C.dir as Vector3)*.5; var b:Vector3=(C.para as Vector3)+Vector3(0,.7,0) if C.para is Vector3 else a+(C.dir as Vector3)*6; var v:=b-a; var c:=maxf(.5,v.length()); n=_nm(no,tubo(1,1,true),m); n.transform=Transform3D(_bl(Basis.looking_at(-v.normalized() if v.length()>.1 else -(C.dir as Vector3)),Vector3(e,e,c)),a-no.position); m.set_shader_parameter("comprido",c)
			var gr:=e; tw.tween_method(func(q:float): n.scale=Vector3(gr*q,gr*q,c),.2,1.0,.14).set_delay(t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_: 
			if not _malha.has("esf"): var s2:=SphereMesh.new(); s2.radius=1; s2.height=2; _malha.esf=s2
			n=_nm(no,_malha.esf,m); n.position.y=float(L.get("y",1.3)); n.scale=Vector3.ONE*.01; tw.tween_property(n,"scale",Vector3.ONE*e,.4).set_delay(t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(n,"scale",Vector3.ONE*.01,.25).set_delay(t+d-.25)
	m.set_shader_parameter("nasce",0.0 if mo!=3 else 1.0); if mo!=3: tw.tween_method(func(v:float): m.set_shader_parameter("nasce",v),-1.0 if mo==0 else 0.0,1.0,float(L.get("nasce",.35))).set_delay(t).set_ease(Tween.EASE_OUT)
	_mostra(tw,n,t); _some(tw,m,t+d*.7,d*.3)
static func _elo(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:   # raio entre dois pontos (ou do céu ao chão)
	var a:=no.position+Vector3(0,float(L.get("y",1.0)),0); var b:=a+(C.dir as Vector3)*5
	if L.get("ceu"): a=no.position+Vector3(randf_range(-1.2,1.2),float(L.get("alto",8)),-1.0); b=no.position+Vector3(randf_range(-1,1),0,randf_range(-1,1))*float(L.get("espalha",0))*float(C.r)+Vector3(0,.05,0)
	elif C.para is Vector3: b=(C.para as Vector3)+Vector3(0,.8,0)
	for i in int(L.get("n",1)):
		var L2:=L.duplicate(); L2.vira=4; L2.ciclo=float(L.get("ciclo",16)); L2.tampa=0.0; L2.macio=0.0; var m:=material(str(L.get("f","raio")),C.pal,L2); m.set_shader_parameter("q",randf()); var n:=_nm(no,quad(),m); var v:=b-a; var c:=maxf(.3,v.length()); var y:=-v/c; var x:=y.cross(Vector3(0,0,1) if absf(y.z)<.9 else Vector3.RIGHT).normalized(); n.transform=Transform3D(Basis(x*float(L.get("e",.8)),y*c*.5,x.cross(y)),(a+b)*.5-no.position); _mostra(tw,n,t+i*float(L.get("passo",.05))); _some(tw,m,t+d*.45+i*.04,d*.5)
static func _solta(r:Dictionary)->Dictionary: return {"cor":"#"+(r.pal.cor as Color).to_html(false),"cor2":"#"+(r.pal.forte as Color).to_html(false)}
static func _peca(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:
	var pc:=str(L.get("p","cristal")); if pc=="@": pc=C.peca if C.peca!="" else str(L.get("ou","cristal"))
	var r:=_solta(C); r.peca=pc; var N:=int(L.get("n",1)); var ro:=float(L.get("roda",0))*float(C.r); var e:=float(L.get("e",1))*(1.0 if L.get("abs") else maxf(.6,float(C.r)*.6)); var y:=float(L.get("y",0)); var mv:=str(L.get("m","surge")); var a0:=randf()*TAU if mv!="leque" else 0.0; var pai:Node3D=no
	if mv in ["orbita","gira"]: pai=Node3D.new(); no.add_child(pai); tw.tween_property(pai,"rotation:y",float(L.get("vel",5))*d,d).set_delay(t)
	for i in N:
		var m:=Efeito3D._mat(r,1.0,.8 if pc in ["escudo_fx","espada_fx"] else 0.0)
		if pc=="gelo_fx": m=ShaderMaterial.new(); m.shader=shader("gelo"); m.set_shader_parameter("rampa",C.pal.tex); m.set_shader_parameter("grao",Pecas3D.grao()); m.set_shader_parameter("claro",claridade()); m.set_shader_parameter("sol",Vista.sol.global_basis.z)
		var g:=_nm(pai,Pecas3D.pacote("fx").get(pc),m); var an:=a0+TAU*i/N+(randf_range(-.25,.25) if mv in ["surge","cai"] else 0.0); var k:=e*(randf_range(.75,1.2) if N>1 and mv in ["surge","cai"] else 1.0); var dd:=ro*(sqrt(randf()) if L.get("solto") else 1.0); var q:=Vector3(sin(an),0,cos(an))*dd; if N>1 or L.has("roda"): pass
		else: q=Vector3.ZERO
		q+=(C.dir as Vector3)*float(L.get("frente",0)); var w:=t+float(L.get("passo",.03))*i; g.scale=Vector3.ONE*k; g.rotation.y=an+deg_to_rad(float(L.get("ry",0))); _mostra(tw,g,w)
		match mv:
			"surge":
				g.position=q+Vector3(0,y-1.5*k,0); if L.get("torto") and N>1: g.rotation.x=float(L.torto)*randf_range(.6,1.2)
				tw.tween_property(g,"position:y",y,.18).set_delay(w).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			"cai":
				var alto:=float(L.get("alto",8)); g.position=q+Vector3(1.6,alto,-1.4); g.rotation=Vector3(PI/2+.16 if pc in ["flecha","faca","espada_fx"] else randf()*3,0,.18); tw.tween_property(g,"position",q+Vector3(0,y,0),.26).set_delay(w).set_ease(Tween.EASE_IN)
				if L.get("bate"): tw.tween_callback(func(): if is_instance_valid(no): _camadas_solta(no,q,str(L.bate),C)).set_delay(w+.26)
			"orbita","gira": g.position=q+Vector3(0,y,0); if L.has("rx"): g.rotation.x=deg_to_rad(float(L.rx))
			"leque": var h:=(C.dir as Vector3).rotated(Vector3.UP,(i-(N-1)*.5)*deg_to_rad(float(L.get("abre",16)))) as Vector3; g.position=h*.4+Vector3(0,y,0); g.rotation=Vector3(0,atan2(h.x,h.z),0); tw.tween_property(g,"position",h*float(L.get("vai",5))+Vector3(0,y*.7,0),d).set_delay(w)
			"solta": g.position=q+Vector3(0,y,0); g.scale=Vector3.ONE*.01; tw.tween_property(g,"scale",Vector3.ONE*k,.22).set_delay(w).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(g,"rotation:y",g.rotation.y+float(L.get("vel",2))*d,d).set_delay(w)
			_: g.position=q+Vector3(0,y,0)
		tw.tween_method(func(v:float): m.set_shader_parameter("forca",v),1.0,0.0,minf(.4,d*.4)).set_delay(w+maxf(.1,d-minf(.4,d*.4)))
static func _camadas_solta(no:Node3D,p:Vector3,nome:String,C:Dictionary)->void:   # efeito pequeno num ponto do efeito grande
	var E:Dictionary=dados().efeitos.get(nome,{}); if E.is_empty(): return
	var f:=Node3D.new(); f.position=p; no.add_child(f); var D:=C.duplicate(); D.r=float(E.get("r",.6)); var tw:=f.create_tween().set_parallel(); _camadas(f,tw,E.c,D)
static func _bicho(no:Node3D,tw:Tween,L:Dictionary,C:Dictionary,t:float,d:float)->void:   # espírito: o bicho do jogo feito de luz, que corre/voa para o alvo
	var id:=str(L.get("id","")); if id=="@": id=C.bicho
	var N:=int(L.get("n",1)); var ro:=float(L.get("roda",0))*float(C.r)
	for i in N:
		var a:=Ator3D.new(); no.add_child(a); if not a.montar(id,1.0): a.queue_free(); continue
		a.scale*=float(L.get("e",1)); var m:=Efeito3D._mat(_solta(C),1.0,.55); if a.malha: a.malha.material_override=m
		var voa:bool=a.fam in ["ave","voa","morcego"]; var h:=float(L.get("y",1.6 if voa else 0.0)); var an:=TAU*i/N; var q:=Vector3(sin(an),0,cos(an))*ro; var w:=t+.05*i; var vai=L.get("vai"); var de:=q+Vector3(0,h,0); var ate:=de
		if vai!=null: de=(C.dir as Vector3)*-float(L.get("tras",1.5))+Vector3(q.x,h,q.z); ate=(C.dir as Vector3)*float(vai)+Vector3(q.x*.3,h*.4,q.z*.3); if C.para is Vector3 and L.get("alvo"): ate=(C.para as Vector3)-no.position+Vector3(q.x*.2,h*.4,q.z*.2)
		var v:=ate-de if vai!=null else (C.dir as Vector3); a.position=de; a.rotation.y=atan2(v.x,v.z); a.tocar(str(L.get("anim","voando" if voa else ("run" if vai!=null else "attack")))); _mostra(tw,a,w)
		if L.get("orbita"): tw.tween_method(func(x:float): var z:=an+x; a.position=Vector3(sin(z)*ro,h+sin(x*2+i)*.3,cos(z)*ro); a.rotation.y=z+PI/2,0.0,float(L.orbita)*d,d).set_delay(w)
		elif vai!=null: tw.tween_property(a,"position",ate,d*.7).set_delay(w+d*.08).set_ease(Tween.EASE_IN)
		tw.tween_method(func(x:float): m.set_shader_parameter("forca",x),0.0,.95,.15).set_delay(w); tw.tween_method(func(x:float): m.set_shader_parameter("forca",x),.95,0.0,.3).set_delay(w+maxf(.2,d-.3))

# projétil: o efeito viaja de "de" até o nó/ponto; ao chegar chama fim(px)
static func voar(nome:String,de:Vector2,para,dur:float,o:={},fim:=Callable())->void:
	if not Vista.pronto(): return
	var E:Dictionary=dados().get("efeitos",{}).get(nome,{}); var alvo:=func()->Vector2: return para.global_position if para is Node2D and is_instance_valid(para) else (para if para is Vector2 else de)
	var a0:=Vista.p3(de,1.0); var b0:=Vista.p3(alvo.call(),.85); var no:=Node3D.new(); no.position=a0; no.add_to_group("vfx"); Vista.raiz.add_child(no); var v0:=b0-a0; o=o.merged({"dir":v0,"dur":dur}); var C:=_ctx(E,o); var tw:=no.create_tween().set_parallel(); var giro:=Node3D.new(); no.add_child(giro); C.dir=Vector3(0,0,1); _camadas(giro,tw,E.get("c",[]),C)
	var arc:=float(E.get("arco",.10))*(1.0+v0.length()*.12); var ult:=[a0]; var t2:=no.create_tween()
	t2.tween_method(func(q:float):
		var b:=Vista.p3(alvo.call(),.85); var p:=a0.lerp(b,q)+Vector3(0,sin(q*PI)*arc,0); var dv:Vector3=p-ult[0]; if dv.length()>.02: giro.basis=Basis.looking_at(-dv.normalized()) if absf(dv.normalized().y)<.98 else giro.basis; ult[0]=p
		no.position=p,0.0,1.0,dur)
	t2.tween_callback(func(): giro.visible=false; if fim.is_valid(): fim.call(alvo.call())); 
	for p in giro.get_children(): if p is CPUParticles3D and not p.local_coords: p.reparent(no)
	t2.tween_callback(func(): for p in no.get_children(): if p is CPUParticles3D: p.emitting=false); t2.tween_interval(.9); t2.tween_callback(no.queue_free)
