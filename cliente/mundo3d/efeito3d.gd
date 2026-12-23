extends RefCounted
class_name Efeito3D
# EFEITOS DAS HABILIDADES EM 3D: peças do Blender (assets/modelos/props/fx.glb) + partículas + clarão. O id do quadro 2D (classes.json →
# effectFrames…) escolhe a receita em dados/efeitos3d.json. Quem decide o golpe é o servidor — aqui é só o desenho.

static var _ach:={}; static var _sh:Shader
static func receita(ids:Array)->Dictionary:
	if ids.is_empty(): return {}
	var k:=str(ids[0])
	if not _ach.has(k):
		var D:Dictionary=Dados.obter("efeitos3d"); _ach[k]=D.get("padrao",{})
		for r in D.get("regras",[]):
			if str(r[0]) in k: _ach[k]=r[1]; break
	return _ach[k]
static func _mat(r:Dictionary,forca:=1.0,beira:=0.0)->ShaderMaterial:
	if _sh==null: _sh=load("res://cliente/mundo3d/efeito.gdshader")
	var m:=ShaderMaterial.new(); m.shader=_sh; m.set_shader_parameter("cor",Color(str(r.get("cor","#ffffff")))); m.set_shader_parameter("cor2",Color(str(r.get("cor2","#ffb040")))); m.set_shader_parameter("forca",forca); m.set_shader_parameter("beira",beira); m.set_shader_parameter("grao",Pecas3D.grao()); m.set_shader_parameter("bruto",1.0 if str(r.get("peca",""))=="pedra" else 0.0); return m
static func _peca(no:Node3D,nome:String,m:Material,p:=Vector3.ZERO,e:=1.0)->MeshInstance3D:
	var n:=MeshInstance3D.new(); n.mesh=Pecas3D.pacote("fx").get(nome); n.material_override=m; n.position=p; n.scale=Vector3.ONE*e; n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(n); return n
# luz pintada (brilho.gdshader) num quadrado: deitada no chão (vira 0), de frente para a câmera (1) ou em pé (2)
static var _shb:Shader; static var _chao_q:PlaneMesh; static var _pe_q:QuadMesh
static func _luzir(no:Node3D,modo:int,r:Dictionary,p:=Vector3.ZERO,e:=1.0,vira:=0,forca:=1.0)->Array:   # → [nó, material]
	if _shb==null: _shb=load("res://cliente/mundo3d/brilho.gdshader"); _chao_q=PlaneMesh.new(); _chao_q.size=Vector2(2,2); _pe_q=QuadMesh.new(); _pe_q.size=Vector2(2,2)
	var m:=ShaderMaterial.new(); m.shader=_shb; m.set_shader_parameter("modo",modo); m.set_shader_parameter("cor",Color(str(r.get("cor","#ffffff")))); m.set_shader_parameter("cor2",Color(str(r.get("cor2","#ffb040")))); m.set_shader_parameter("forca",forca); m.set_shader_parameter("vira",float(vira)); m.set_shader_parameter("semente",randf()); m.set_shader_parameter("grao",Pecas3D.grao())
	var n:=MeshInstance3D.new(); n.mesh=_chao_q if vira==0 else _pe_q; n.material_override=m; n.position=p; n.scale=Vector3.ONE*e; n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(n); return [n,m]
static func _cresce(tw:Tween,n:Node3D,ate,t:float,espera:=0.0)->void: tw.parallel().tween_property(n,"scale",ate if ate is Vector3 else Vector3.ONE*float(ate),t).set_delay(espera).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
static func _clarao(no:Node3D,tw:Tween,r:Dictionary,p:Vector3,raio:float,t:=.35,espera:=0.0)->void:   # clarão rápido
	var L:=_luzir(no,0,r,p,.05,1); _cresce(tw,L[0],raio,t*.45,espera); _some(tw,L[1],1.0,t,espera+t*.25)
static func _onda(no:Node3D,tw:Tween,r:Dictionary,raio:float,t:=.5,espera:=0.0,y:=.05)->void:   # onda de choque no chão
	var L:=_luzir(no,1,r,Vector3(0,y,0),.05); _cresce(tw,L[0],raio,t*.8,espera); _some(tw,L[1],1.0,t*.75,espera+t*.3)
static func _circulo(no:Node3D,tw:Tween,r:Dictionary,raio:float,t:float)->void:   # círculo mágico
	var L:=_luzir(no,2,r,Vector3(0,.06,0),raio*.2); _cresce(tw,L[0],raio,.28); _some(tw,L[1],1.0,.5,t)
static func _queimado(no:Node3D,tw:Tween,r:Dictionary,raio:float,t:float)->void: var L:=_luzir(no,4,r,Vector3(0,.03,0),raio,0,.0); tw.parallel().tween_method(func(v:float): L[1].set_shader_parameter("forca",v),0.0,1.0,.12); _some(tw,L[1],1.0,.7,t)
static func _linguas(no:Node3D,tw:Tween,r:Dictionary,n:int,raio:float,t:float,alto:=1.0)->void:   # labaredas de luz que sobem
	for i in n:
		var a:=TAU*i/n+randf()*.7; var L:=_luzir(no,7,r,Vector3(sin(a)*raio*.45,.45,cos(a)*raio*.45),.2,1); var w:=.03*i; _cresce(tw,L[0],raio*randf_range(.42,.62),.2,w); tw.parallel().tween_property(L[0],"position:y",.5+alto*randf_range(.6,1.1),t).set_delay(w); _some(tw,L[1],1.0,t*.8,w+t*.2)
static func _golpe(no:Node3D,tw:Tween,r:Dictionary,raio:float,y:float,giro:Vector3,arco:float,espera:=0.0)->void:   # rastro de lâmina
	var L:=_luzir(no,3,r,Vector3(0,y,0),raio); L[0].rotation=giro; L[1].set_shader_parameter("arco",arco); L[1].set_shader_parameter("anda",0.0); tw.parallel().tween_method(func(v:float): L[1].set_shader_parameter("anda",v),0.0,1.0,.24).set_delay(espera).set_ease(Tween.EASE_OUT); _some(tw,L[1],1.0,.3,espera+.18)
static func _some(tw:Tween,m:ShaderMaterial,de:float,t:float,espera:=0.0)->void: tw.parallel().tween_method(func(v:float): m.set_shader_parameter("forca",v),de,0.0,t).set_delay(espera).set_ease(Tween.EASE_IN)
static func _luz(no:Node3D,r:Dictionary,t:float,y:=1.2,e:=2.2)->void:
	var l:=OmniLight3D.new(); l.light_color=Color(str(r.get("cor2","#ffb040"))); l.omni_range=6.5; l.light_energy=e; l.position.y=y; no.add_child(l); no.create_tween().tween_property(l,"light_energy",0.0,t)
static var _ping:StandardMaterial3D
static func _pingo()->StandardMaterial3D:
	if _ping==null:
		var im:=Image.create(32,32,false,Image.FORMAT_RGBA8)
		for y in 32: for x in 32: var p:=Vector2(x-15.5,y-15.5)/16.0; var v:=clampf(1.0-p.length(),0,1); var e:=clampf(1.0-absf(p.x)*absf(p.y)*60.0,0,1)*v; im.set_pixel(x,y,Color(1,1,1,clampf(v*v*v*1.6+e*.55,0,1)))
		im.generate_mipmaps(); _ping=StandardMaterial3D.new(); _ping.albedo_texture=ImageTexture.create_from_image(im); _ping.vertex_color_use_as_albedo=true; _ping.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; _ping.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; _ping.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; _ping.billboard_keep_scale=true; _ping.cull_mode=BaseMaterial3D.CULL_DISABLED
	return _ping
# partículas (peças pequenas do Blender): forma = estouro | sobe | gira | rastro
static func _part(no:Node3D,r:Dictionary,nome:String,n:int,vida:float,forma:String,raio:float,e:=1.0,uma:=true)->CPUParticles3D:
	var p:=CPUParticles3D.new(); p.mesh=Pecas3D.pacote("fx").get(nome); p.material_override=_mat(r,.99); p.amount=n;
	if nome=="faisca":
		var qd:=QuadMesh.new(); qd.size=Vector2(.30,.30); p.mesh=qd; p.material_override=_pingo(); p.amount=n+n/2; var gd:=Gradient.new(); var c1:=Color(str(r.get("cor","#ffffff"))); var c2:=Color(str(r.get("cor2","#ffb040"))); gd.offsets=PackedFloat32Array([0,.35,1]); gd.colors=PackedColorArray([c1.lerp(Color.WHITE,.6)*1.6,c1*1.4,Color(c2,.0)]); p.color_ramp=gd
	p.lifetime=vida; p.one_shot=uma; p.explosiveness=.92 if forma=="estouro" else .0; p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.scale_amount_min=.5*e; p.scale_amount_max=1.1*e
	var c:=Curve.new(); c.add_point(Vector2(0,.6)); c.add_point(Vector2(.25,1)); c.add_point(Vector2(1,0)); p.scale_amount_curve=c; p.angle_min=-180; p.angle_max=180; p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius=raio*.3; p.direction=Vector3.UP
	match forma:
		"estouro": p.spread=78; p.initial_velocity_min=raio*1.4; p.initial_velocity_max=raio*3.4; p.gravity=Vector3(0,-7,0)
		"sobe": p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING; p.emission_ring_axis=Vector3.UP; p.emission_ring_radius=raio*.8; p.emission_ring_inner_radius=raio*.3; p.emission_ring_height=.2; p.spread=8; p.initial_velocity_min=1.2; p.initial_velocity_max=2.4; p.gravity=Vector3.ZERO
		"gira": p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING; p.emission_ring_axis=Vector3.UP; p.emission_ring_radius=raio; p.emission_ring_inner_radius=raio*.7; p.emission_ring_height=.6; p.spread=20; p.initial_velocity_min=.2; p.initial_velocity_max=.6; p.gravity=Vector3.ZERO; p.radial_accel_min=-raio*3; p.radial_accel_max=-raio*2; p.tangential_accel_min=raio*4; p.tangential_accel_max=raio*6
		_: p.local_coords=false; p.spread=180; p.initial_velocity_min=.1; p.initial_velocity_max=.6; p.gravity=Vector3(0,.4,0)
	no.add_child(p); p.emitting=true; return p
# fumaça macia: bolas de névoa viradas para a câmera (o desenho da bola nasce aqui, sem imagem)
static var _bola_fumo:Texture2D
static func _fumo(no:Node3D,r:Dictionary,n:int,vida:float,raio:float)->void:
	if _bola_fumo==null:
		var im:=Image.create(64,64,false,Image.FORMAT_RGBA8); var ru:=FastNoiseLite.new(); ru.frequency=.055; ru.seed=7
		for y in 64: for x in 64: var d:=Vector2(x-31.5,y-31.5).length()/32.0+ru.get_noise_2d(x,y)*.38; var luz:=.78+.22*clampf(1.0-y/48.0,0,1); im.set_pixel(x,y,Color(luz,luz,luz,smoothstep(1.0,.35,d)))
		_bola_fumo=ImageTexture.create_from_image(im)
	var p:=CPUParticles3D.new(); var q:=QuadMesh.new(); q.size=Vector2.ONE*1.25; p.mesh=q; var m:=StandardMaterial3D.new(); m.albedo_texture=_bola_fumo; m.vertex_color_use_as_albedo=true; m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; m.cull_mode=BaseMaterial3D.CULL_DISABLED; m.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED; p.material_override=m
	p.amount=n; p.lifetime=vida*.8; p.one_shot=true; p.explosiveness=.55; p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius=raio*.6; p.position.y=.35; p.direction=Vector3.UP; p.spread=70; p.gravity=Vector3(0,.3,0); p.initial_velocity_min=.2; p.initial_velocity_max=.7; p.angle_min=-180; p.angle_max=180; p.angular_velocity_min=-30; p.angular_velocity_max=30; p.scale_amount_min=.6*sqrt(raio); p.scale_amount_max=1.15*sqrt(raio)
	var c:=Curve.new(); c.add_point(Vector2(0,.35)); c.add_point(Vector2(.4,.9)); c.add_point(Vector2(1,1.15)); p.scale_amount_curve=c
	var a:=Color(str(r.get("cor","#ffffff"))); var b:=Color(str(r.get("cor2","#888888"))); var g:=Gradient.new(); g.offsets=PackedFloat32Array([0,.2,.6,1]); g.colors=PackedColorArray([Color(a,0),Color(a,.62),Color(b.lerp(a,.4),.5),Color(b,0)]); p.color_ramp=g; no.add_child(p); p.emitting=true
static func _no(p:Vector3,vida:float,seguir=null)->Node3D:
	var n:=Node3D.new(); n.position=p; Vista.raiz.add_child(n); var tw:=n.create_tween()
	if seguir is Node2D and is_instance_valid(seguir):
		var ref:WeakRef=weakref(seguir); tw.tween_method(func(_v:float): var s=ref.get_ref(); if s: n.position=Vista.p3(s.global_position,p.y-Vista.altura(s.global_position)),0.0,1.0,vida)
	else: tw.tween_interval(vida)
	tw.tween_callback(n.queue_free); return n

static func tocar(r:Dictionary,px:Vector2,esc:=1.0,dur:=.7,seguir=null)->void:   # px = lugar no mapa
	if r.is_empty() or not Vista.pronto() or Vista.p3(px).distance_to(Vista._foco)>45: return
	var raio:=float(r.get("raio",1.2))*clampf(esc,.6,2.4); var t:=clampf(dur,.5,2.4); var tipo:=str(r.get("tipo","explosao")); if tipo=="projetil": tipo="explosao"
	var no:=_no(Vista.p3(px,.06),t+.8,seguir); var pc:=str(r.get("peca","faisca")); var m:=_mat(r); var tw:=no.create_tween().set_parallel()
	tw.tween_interval(.02)
	match tipo:
		"explosao":
			_queimado(no,tw,r,raio*.9,t); _clarao(no,tw,r,Vector3(0,.8,0),raio*1.25,.42); _onda(no,tw,r,raio*1.25,.55); _linguas(no,tw,r,5,raio,.6,.9); var fr:=r.duplicate(); fr.peca="fumaca"
			if pc!="faisca": _part(no,r,pc,14,.75,"estouro",raio,.42 if pc in ["pedra","chama","cristal","fumaca"] else 1.1)
			_part(no,r,"faisca",24,.6,"estouro",raio*1.4,1.5); _luz(no,r,.5,1.2,3.2)
		"sobe":
			_circulo(no,tw,r,1.05,t); var L:=_luzir(no,5,r,Vector3(0,1.35,0),1.0,2); L[0].scale=Vector3(.2,1.6,1); _cresce(tw,L[0],Vector3(.95,1.6,1),.25); _some(tw,L[1],.95,.6,t*.6)
			if pc!="faisca": _part(no,r,pc,9,1.1,"sobe",.8,1.0)
			_part(no,r,"faisca",26,1.1,"sobe",.9,1.3); _luz(no,r,t,1.2,1.6); _onda(no,tw,r,1.5,.5)
		"corte":
			for i in int(r.get("n",2)): _golpe(no,tw,r,raio*1.15,.8+.12*(i%3),Vector3(.42*(1 if i%2 else -1),randf()*TAU,.30*(1 if i%2 else -1)),3.6,i*.09)
			_clarao(no,tw,r,Vector3(0,.9,0),raio*.7,.3,.08); _part(no,r,"faisca",18,.5,"estouro",raio*1.2,1.4); _luz(no,r,.35)
		"circulo":
			_circulo(no,tw,r,raio,t); _onda(no,tw,r,raio*1.15,.5)
			_part(no,r,str(r.get("sobe","faisca")),26,1.1,"sobe",raio,1.3); _luz(no,r,t+.3,1.0,1.6)
			if r.get("estoura",false): _clarao(no,tw,r,Vector3(0,.7,0),raio*1.2,.45,t*.6); _onda(no,tw,r,raio*1.3,.5,t*.6); _linguas(no,tw,r,5,raio,.6)
		"chuva":
			var n:=int(r.get("n",16)); var gd:=float(r.get("grande",1.0))
			for i in n:
				var q:=Vector2.from_angle(randf()*TAU)*sqrt(randf())*raio; var w:=t*.8*i/n; var g:=_peca(no,pc,m,Vector3(q.x+1.4,8,q.y-1.0),gd*(.9+.4*randf())); g.visible=false; g.rotation=Vector3(PI/2+.12,0,.17) if pc in ["flecha","faca"] else Vector3(0,randf()*TAU,.17)
				tw.tween_callback(func(): g.visible=true).set_delay(w); tw.tween_property(g,"position",Vector3(q.x,.35,q.y),.3).set_delay(w).set_ease(Tween.EASE_IN); tw.tween_callback(func(): _bate(no,r,Vector3(q.x,.05,q.y),.35*gd)).set_delay(w+.3); tw.tween_property(g,"scale",Vector3.ONE*.01,.22).set_delay(w+.42)
			_circulo(no,tw,r,raio*1.05,t+.2); _luz(no,r,t+.4,1.4,1.3)
		"nevoa": _fumo(no,r,30,t+.5,raio); _linguas(no,tw,r,6,raio*.9,t+.2,.4); _part(no,r,"faisca",12,t,"sobe",raio,1.0)
		"raio":
			for i in 3: var L:=_luzir(no,8,r,Vector3((i-1)*.30*raio,3.0,(i%2)*.3),1.0,2,0.0); L[0].scale=Vector3(1.5,3.2,1); _some(tw,L[1],1.0,.26,.10*i)
			_queimado(no,tw,r,raio*.8,t); _clarao(no,tw,r,Vector3(0,.4,0),raio*1.4,.4); _onda(no,tw,r,raio*1.2,.45); _part(no,r,"faisca",26,.6,"estouro",raio*1.4,1.6); _luz(no,r,.4,2.0,4.5)
		"vortice":
			for i in 2: var L:=_luzir(no,6,r,Vector3(0,.10+.5*i,0),.1); _cresce(tw,L[0],raio*(1.15-.45*i),.3); _some(tw,L[1],1.0,.5,t)
			_part(no,r,"faisca",40,.8,"gira",raio,1.6,false); var L2:=_luzir(no,0,r,Vector3(0,.8,0),.1,1); _cresce(tw,L2[0],raio*.55,t); _some(tw,L2[1],1.0,.4,t); _luz(no,r,t+.3)
		"domo":
			var mb:=_mat(r,.9,1); var e:=_peca(no,"domo",mb,Vector3.ZERO,.2); tw.tween_property(e,"scale",Vector3.ONE*raio,.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); _some(tw,mb,.9,.5,t); _some(tw,m,1.0,.5,t); _circulo(no,tw,r,raio*1.02,t); _onda(no,tw,r,raio*1.35,.5)
			if pc!="faisca": for i in 4: var g:=_peca(no,pc,m,Vector3(sin(TAU*i/4),0,cos(TAU*i/4))*raio+Vector3(0,.9,0),.9); g.rotation.y=TAU*i/4
			_luz(no,r,t,1.2,1.4)
		"surge":
			var n:=int(r.get("n",5))
			for i in n:
				var q:=Vector3.ZERO if n==1 else Vector3(sin(TAU*i/n),0,cos(TAU*i/n))*raio*.7; var alto:=.9 if pc in ["escudo_fx","caveira_fx"] else .0; var g:=_peca(no,pc,m,q-Vector3(0,1.4,0),1.0 if n>1 else maxf(1,raio)); g.rotation.y=TAU*i/n
				tw.tween_property(g,"position:y",alto,.24).set_delay(.04*i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_queimado(no,tw,r,raio*1.0,t); _onda(no,tw,r,raio*1.35,.5); _clarao(no,tw,r,Vector3(0,.5,0),raio*.9,.35); _some(tw,m,1,.4,t); _part(no,r,"faisca",22,.7,"estouro",raio,1.4); _luz(no,r,t)
		"grito":
			for i in 3: _onda(no,tw,r,raio*(1.0+.12*i),.6,i*.15,.06+.35*i)
			_clarao(no,tw,r,Vector3(0,1.1,0),raio*.8,.5); _linguas(no,tw,r,4,raio*.7,.6)
			_part(no,r,pc,22,.6,"estouro",raio,1.0 if pc=="faisca" else .6); _luz(no,r,.6)
		"marca":
			var g:=_peca(no,pc,m,Vector3(0,1.0 if pc=="portal" else 2.1,0),.1); if pc=="mira": g.rotation.x=PI/2
			tw.tween_property(g,"scale",Vector3.ONE*(1.2 if pc=="portal" else .5),.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(g,"rotation:z",TAU*.6,t+.4); _some(tw,m,1,.4,t); var L:=_luzir(no,0,r,g.position,.9,1,.8); _some(tw,L[1],.8,.4,t); _circulo(no,tw,r,.85,t); _part(no,r,"faisca",16,.8,"sobe",.8,1.3); _luz(no,r,t,1.4,1.2)
		"bicho":
			for i in int(r.get("n",1)):
				var a:=Ator3D.new(); no.add_child(a)
				if not a.montar(str(r.bicho),1.0): a.queue_free(); continue
				a.scale*=float(r.get("escala",1.0))
				var mm:=_mat(r,.9,.35); if a.malha: a.malha.material_override=mm
				var an:=TAU*i/float(r.n)+randf()*.5; var de:=Vector3(sin(an),0,cos(an))*raio*1.6; var voa:bool=a.fam in ["ave","voa","morcego"]; if voa: de.y=2.6
				a.position=de; a.rotation.y=atan2(-de.x,-de.z); a.tocar("voando" if voa else "run"); var w:=.06*i
				tw.tween_property(a,"position",Vector3(-de.x*.5,.7 if voa else 0.0,-de.z*.5),t*.75).set_delay(w); _some(tw,mm,.95,.3,w+t*.6)
			_part(no,r,"faisca",24,.8,"estouro",raio,1.2); _luz(no,r,t)
static func _bate(no:Node3D,r:Dictionary,p:Vector3,e:float)->void:
	if not is_instance_valid(no): return
	var L:=_luzir(no,1,r,p,.1); var h:=_luzir(no,0,r,p+Vector3(0,.25,0),e*1.3,1); var tw:=no.create_tween().set_parallel(); _cresce(tw,L[0],e*2.2,.28); _some(tw,L[1],1.0,.3,.08); _some(tw,h[1],1.0,.25); tw.chain().tween_callback(L[0].queue_free); tw.tween_callback(h[0].queue_free)

# projétil: sai de "de" (mapa) e vai até o nó/ponto; ao chegar chama fim(px)
static func voar(r:Dictionary,de:Vector2,para,esc:float,dur:float,fim:Callable)->void:
	if not Vista.pronto(): return
	var no:=Node3D.new(); no.position=Vista.p3(de,1.0); Vista.raiz.add_child(no); var pc:=str(r.get("peca","cristal")); var g:=_peca(no,pc,_mat(r),Vector3.ZERO,clampf(esc,.8,1.8)*(1.0 if pc!="pedra" else .7)); if pc in ["cristal","estilhaco"]: g.rotation.x=PI/2
	var h:MeshInstance3D=_luzir(no,0,r,Vector3.ZERO,(.42 if pc in ["flecha","faca"] else .95)*clampf(esc,.8,1.6),1)[0]
	if not pc in ["flecha","faca"]:
		for i in 4: _luzir(no,7,r,Vector3(0,0,-.32*(i+1)),(.44-.07*i)*clampf(esc,.8,1.6),1,1.0-.16*i)
	var rt:=_part(no,r,"faisca",30,.4,"rastro",.45,1.5 if pc!="pedra" else .4,false); rt.emission_sphere_radius=.12
	var l:=OmniLight3D.new(); l.light_color=Color(str(r.get("cor2","#ffffff"))); l.omni_range=4.5; l.light_energy=1.3; no.add_child(l)
	var alvo:=func()->Vector2: return para.global_position if para is Node2D and is_instance_valid(para) else (para if para is Vector2 else de)
	var arco:=.9 if pc=="frasco" else .12; var gira:=pc in ["frasco","escudo_fx"]; var a0:=Vista.p3(de,1.0); var tw:=no.create_tween()
	tw.tween_method(func(q:float):
		var b:=Vista.p3(alvo.call(),.85); var p:=a0.lerp(b,q)+Vector3(0,sin(q*PI)*arco*2.0,0); var dv:=b-a0; no.rotation.y=atan2(dv.x,dv.z); no.position=p; if gira: g.rotation.x=q*18.0,0.0,1.0,dur)
	tw.tween_callback(func(): fim.call(alvo.call()); no.queue_free())

# fogo aceso para sempre (tocha, braseiro): duas labaredas e um halo; longe da câmera nem é desenhado
static func chama(e:=1.0,c:=Color("#ffa040"))->Node3D:
	if not Vista.pronto(): return null
	var no:=Node3D.new(); var r:={"cor":"#fff0a0","cor2":c.to_html(false)}
	for q in [[7,Vector3(0,.10,0),.34,1.0],[7,Vector3(.04,.02,.03),.26,1.0],[0,Vector3(0,.05,-.02),.85,.62]]: var L:=_luzir(no,q[0],r,q[1]*e,float(q[2])*e,1,q[3]); (L[0] as MeshInstance3D).visibility_range_end=30
	return no

# portal parado (saída da masmorra): gira e brilha até ser tirado
static func portal(c:Color)->Node3D:
	if not Vista.pronto(): return null
	var r:={"cor":c.lightened(.4).to_html(false),"cor2":c.to_html(false)}; var no:=Node3D.new(); var g:=_peca(no,"portal",_mat(r),Vector3.ZERO,1.5); var L:=_luzir(no,6,r,Vector3(0,0,.02),1.35); L[0].rotation.x=PI/2; _part(no,r,"faisca",18,1.2,"gira",1.0,1.2,false); _luz_fixa(no,c); Vista.girar(g); return no
static func _luz_fixa(no:Node3D,c:Color,e:=1.4)->void: var l:=OmniLight3D.new(); l.light_color=c; l.omni_range=6; l.light_energy=e; no.add_child(l)
# bola de energia presa a um nó que anda no mapa (tiro do chefe)
static func bola(n2:Node2D,c:Color,raio:float)->void:
	if not Vista.pronto(): return
	var r:={"cor":c.lightened(.45).to_html(false),"cor2":c.to_html(false)}; var no:=Node3D.new(); _peca(no,"esfera",_mat(r),Vector3.ZERO,clampf(raio,.18,.8)*.7); _luzir(no,0,r,Vector3.ZERO,clampf(raio,.18,.8)*2.6,1); _part(no,r,"faisca",22,.45,"rastro",.4,1.2,false); _luz_fixa(no,c,1.0); Vista.seguir(n2,no,.8)
