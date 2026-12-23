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
	var m:=ShaderMaterial.new(); m.shader=_sh; m.set_shader_parameter("cor",Color(str(r.get("cor","#ffffff")))); m.set_shader_parameter("cor2",Color(str(r.get("cor2","#ffb040")))); m.set_shader_parameter("forca",forca); m.set_shader_parameter("beira",beira); return m
static func _peca(no:Node3D,nome:String,m:Material,p:=Vector3.ZERO,e:=1.0)->MeshInstance3D:
	var n:=MeshInstance3D.new(); n.mesh=Pecas3D.pacote("fx").get(nome); n.material_override=m; n.position=p; n.scale=Vector3.ONE*e; n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(n); return n
static func _some(tw:Tween,m:ShaderMaterial,de:float,t:float,espera:=0.0)->void: tw.parallel().tween_method(func(v:float): m.set_shader_parameter("forca",v),de,0.0,t).set_delay(espera).set_ease(Tween.EASE_IN)
static func _luz(no:Node3D,r:Dictionary,t:float,y:=1.2,e:=2.2)->void:
	var l:=OmniLight3D.new(); l.light_color=Color(str(r.get("cor2","#ffb040"))); l.omni_range=6.5; l.light_energy=e; l.position.y=y; no.add_child(l); no.create_tween().tween_property(l,"light_energy",0.0,t)
# partículas (peças pequenas do Blender): forma = estouro | sobe | gira | rastro
static func _part(no:Node3D,r:Dictionary,nome:String,n:int,vida:float,forma:String,raio:float,e:=1.0,uma:=true)->CPUParticles3D:
	var p:=CPUParticles3D.new(); p.mesh=Pecas3D.pacote("fx").get(nome); p.material_override=_mat(r,.95); p.amount=n; p.lifetime=vida; p.one_shot=uma; p.explosiveness=.92 if forma=="estouro" else .0; p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.scale_amount_min=.5*e; p.scale_amount_max=1.1*e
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
			var b:=_mat(r,.9,.6); var e:=_peca(no,"esfera",b,Vector3(0,.7,0),.1); tw.tween_property(e,"scale",Vector3.ONE*raio*.62,.16).set_ease(Tween.EASE_OUT); _some(tw,b,.9,.3,.05)
			var a:=_peca(no,"anel",m,Vector3(0,.05,0),.2); tw.tween_property(a,"scale",Vector3(raio,1,raio),.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); _some(tw,m,1,.45,.1)
			_part(no,r,pc,20,.7,"estouro",raio,.55 if pc in ["pedra","chama","cristal"] else 1.2); _part(no,r,"faisca",18,.55,"estouro",raio*1.3,1.3); _luz(no,r,.45)
		"sobe":
			var a:=_peca(no,"runa",m,Vector3(0,.04,0),.9); tw.tween_property(a,"rotation:y",2.4,t+.4); _some(tw,m,.9,.5,t-.1); _part(no,r,pc,16,.9,"sobe",1.0,1.2); _part(no,r,"faisca",24,1.1,"sobe",1.0,1.1); _luz(no,r,t,1.2,1.2)
			var cl:=_mat(r,.35,1); var c:=_peca(no,"anel_alto",cl,Vector3.ZERO,.9); tw.tween_property(c,"position:y",1.7,t); tw.tween_property(c,"scale",Vector3(.6,1,.6),t); _some(tw,cl,.8,t)
		"corte":
			for i in int(r.get("n",2)):
				var mm:=_mat(r,0); var g:=_peca(no,pc if "corte" in pc else "corte",mm,Vector3(0,.75+.22*(i%3),0),raio*.55); g.rotation=Vector3(.5*(1 if i%2 else -1),TAU*i/3.0,.35*(1 if i%2 else -1)); var w:=i*.09
				tw.tween_property(g,"rotation:y",g.rotation.y+(3.6 if i%2==0 else -3.6),.34).set_delay(w).set_ease(Tween.EASE_OUT); tw.tween_property(g,"scale",Vector3.ONE*raio,.3).set_delay(w); _some(tw,mm,1.0,.34,w)
			_part(no,r,"faisca",16,.5,"estouro",raio,1.2)
		"circulo":
			var a:=_peca(no,"runa",m,Vector3(0,.05,0),.1); tw.tween_property(a,"scale",Vector3(raio,1,raio),.25).set_ease(Tween.EASE_OUT); tw.tween_property(a,"rotation:y",3.0,t+.6); _some(tw,m,1,.45,t); var m2:=_mat(r,.7); var b:=_peca(no,"runa_quad",m2,Vector3(0,.08,0),raio*.62); tw.tween_property(b,"rotation:y",-4.0,t+.6); _some(tw,m2,.8,.45,t)
			_part(no,r,str(r.get("sobe","faisca")),26,1.1,"sobe",raio,1.3); _luz(no,r,t+.3,1.0,1.6)
			if r.get("estoura",false): var mb:=_mat(r,0); var e:=_peca(no,"esfera",mb,Vector3(0,.5,0),.2); tw.tween_property(e,"scale",Vector3.ONE*raio*.8,.3).set_delay(t*.6); _some(tw,mb,.9,.45,t*.6)
		"chuva":
			var n:=int(r.get("n",16)); var gd:=float(r.get("grande",1.0))
			for i in n:
				var q:=Vector2.from_angle(randf()*TAU)*sqrt(randf())*raio; var w:=t*.8*i/n; var g:=_peca(no,pc,m,Vector3(q.x+1.4,8,q.y-1.0),gd*(.9+.4*randf())); g.visible=false; g.rotation=Vector3(PI/2+.12,0,.17) if pc in ["flecha","faca"] else Vector3(0,randf()*TAU,.17)
				tw.tween_callback(func(): g.visible=true).set_delay(w); tw.tween_property(g,"position",Vector3(q.x,.35,q.y),.3).set_delay(w).set_ease(Tween.EASE_IN); tw.tween_callback(func(): _bate(no,r,Vector3(q.x,.05,q.y),.35*gd)).set_delay(w+.3); tw.tween_property(g,"scale",Vector3.ONE*.01,.22).set_delay(w+.42)
			_luz(no,r,t+.4,1.4,1.3)
		"nevoa": _fumo(no,r,30,t+.5,raio); _part(no,r,"faisca",12,t,"sobe",raio,1.0)
		"raio":
			for i in 3:
				var mm:=_mat(r,0); var g:=_peca(no,"raio_%d"%i,mm,Vector3((i-1)*.35*raio,0,(i%2)*.3),1.0); g.rotation.y=randf()*TAU; g.scale=Vector3(1.3,1.1,1.3); _some(tw,mm,1.0,.22,.09*i)
			var a:=_peca(no,"anel",m,Vector3(0,.05,0),.2); tw.tween_property(a,"scale",Vector3(raio,1,raio),.3); _some(tw,m,1,.4,.1); _part(no,r,"faisca",26,.6,"estouro",raio*1.4,1.5); _luz(no,r,.4,2.0,4.0)
		"vortice":
			for i in 3:
				var mm:=_mat(r,.8); var g:=_peca(no,"corte_inteiro",mm,Vector3(0,.12+.35*i,0),raio*(.75-.18*i)); tw.tween_property(g,"rotation:y",-TAU*(1.4+.5*i),t+.4); _some(tw,mm,.85,.4,t)
			_part(no,r,"faisca",40,.8,"gira",raio,1.5,false); var mb:=_mat(r,.8,.4); var e:=_peca(no,"esfera",mb,Vector3(0,.7,0),raio*.14); tw.tween_property(e,"scale",Vector3.ONE*raio*.26,t); _some(tw,mb,.9,.3,t); _luz(no,r,t+.3)
		"domo":
			var mb:=_mat(r,.9,1); var e:=_peca(no,"domo",mb,Vector3.ZERO,.2); tw.tween_property(e,"scale",Vector3.ONE*raio,.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); _some(tw,mb,.9,.5,t); _some(tw,m,.8,.5,t); _peca(no,"runa",m,Vector3(0,.05,0),raio)
			if pc!="faisca": for i in 4: var g:=_peca(no,pc,m,Vector3(sin(TAU*i/4),0,cos(TAU*i/4))*raio+Vector3(0,.9,0),.9); g.rotation.y=TAU*i/4
			_luz(no,r,t,1.2,1.4)
		"surge":
			var n:=int(r.get("n",5))
			for i in n:
				var q:=Vector3.ZERO if n==1 else Vector3(sin(TAU*i/n),0,cos(TAU*i/n))*raio*.7; var alto:=.9 if pc in ["escudo_fx","caveira_fx"] else .0; var g:=_peca(no,pc,m,q-Vector3(0,1.4,0),1.0 if n>1 else maxf(1,raio)); g.rotation.y=TAU*i/n
				tw.tween_property(g,"position:y",alto,.24).set_delay(.04*i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_some(tw,m,1,.4,t); _part(no,r,"faisca",20,.7,"estouro",raio,1.2); _luz(no,r,t)
		"grito":
			for i in 3: var mm:=_mat(r,0); var a:=_peca(no,"anel_alto",mm,Vector3(0,.1,0),.3); tw.tween_property(a,"scale",Vector3(raio,1.4,raio),.5).set_delay(i*.14).set_ease(Tween.EASE_OUT); _some(tw,mm,.95,.5,i*.14)
			_part(no,r,pc,22,.6,"estouro",raio,1.0 if pc=="faisca" else .6); _luz(no,r,.6)
		"marca":
			var g:=_peca(no,pc,m,Vector3(0,1.0 if pc=="portal" else 2.1,0),.1); if pc=="mira": g.rotation.x=PI/2
			tw.tween_property(g,"scale",Vector3.ONE*(1.2 if pc=="portal" else .5),.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(g,"rotation:z",TAU*.6,t+.4); _some(tw,m,1,.4,t); _part(no,r,"faisca",16,.8,"sobe",.8,1.2); _luz(no,r,t,1.4,1.2)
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
	var m:=_mat(r); var a:=_peca(no,"anel",m,p,.1); var tw:=no.create_tween().set_parallel(); tw.tween_property(a,"scale",Vector3(e*1.8,1,e*1.8),.22); _some(tw,m,.9,.25); tw.chain().tween_callback(a.queue_free)

# projétil: sai de "de" (mapa) e vai até o nó/ponto; ao chegar chama fim(px)
static func voar(r:Dictionary,de:Vector2,para,esc:float,dur:float,fim:Callable)->void:
	if not Vista.pronto(): return
	var no:=Node3D.new(); no.position=Vista.p3(de,1.0); Vista.raiz.add_child(no); var pc:=str(r.get("peca","cristal")); var g:=_peca(no,pc,_mat(r),Vector3.ZERO,clampf(esc,.8,1.8)*(1.0 if pc!="pedra" else .7)); if pc in ["cristal","estilhaco"]: g.rotation.x=PI/2
	var h:=_peca(no,"esfera",_mat(r,.5,.3),Vector3.ZERO,.34*clampf(esc,.8,1.6)); h.visible=pc!="flecha" and pc!="faca"; var rt:=_part(no,r,"faisca" if pc!="pedra" else "chama",26,.4,"rastro",.4,1.1 if pc!="pedra" else .4,false); rt.emission_sphere_radius=.12
	var l:=OmniLight3D.new(); l.light_color=Color(str(r.get("cor2","#ffffff"))); l.omni_range=4.5; l.light_energy=1.3; no.add_child(l)
	var alvo:=func()->Vector2: return para.global_position if para is Node2D and is_instance_valid(para) else (para if para is Vector2 else de)
	var arco:=.9 if pc=="frasco" else .12; var gira:=pc in ["frasco","escudo_fx"]; var a0:=Vista.p3(de,1.0); var tw:=no.create_tween()
	tw.tween_method(func(q:float):
		var b:=Vista.p3(alvo.call(),.85); var p:=a0.lerp(b,q)+Vector3(0,sin(q*PI)*arco*2.0,0); var dv:=b-a0; no.rotation.y=atan2(dv.x,dv.z); no.position=p; if gira: g.rotation.x=q*18.0,0.0,1.0,dur)
	tw.tween_callback(func(): fim.call(alvo.call()); no.queue_free())

# portal parado (saída da masmorra): gira e brilha até ser tirado
static func portal(c:Color)->Node3D:
	if not Vista.pronto(): return null
	var r:={"cor":c.lightened(.4).to_html(false),"cor2":c.to_html(false)}; var no:=Node3D.new(); var g:=_peca(no,"portal",_mat(r),Vector3.ZERO,1.5); _part(no,r,"faisca",18,1.2,"gira",1.0,1.2,false); _luz_fixa(no,c); Vista.girar(g); return no
static func _luz_fixa(no:Node3D,c:Color,e:=1.4)->void: var l:=OmniLight3D.new(); l.light_color=c; l.omni_range=6; l.light_energy=e; no.add_child(l)
# bola de energia presa a um nó que anda no mapa (tiro do chefe)
static func bola(n2:Node2D,c:Color,raio:float)->void:
	if not Vista.pronto(): return
	var r:={"cor":c.lightened(.45).to_html(false),"cor2":c.to_html(false)}; var no:=Node3D.new(); _peca(no,"esfera",_mat(r),Vector3.ZERO,clampf(raio,.18,.8)); _part(no,r,"faisca",22,.45,"rastro",.4,1.2,false); _luz_fixa(no,c,1.0); Vista.seguir(n2,no,.8)
