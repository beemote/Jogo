extends Node
# A VISTA 3D (autoload "Vista"): desenha em 3D o que o jogo calcula em 2D. As regras, a colisão e o servidor continuam em pixels do mapa
# (32 px = 1 ladrilho = 1 metro): x do mapa → x; y do mapa → z; a altura (morro, ponte, água) vem do terreno.
#   • céu, sol, sombra, noite e neblina · câmera que segue o herói (arrastar gira, rodinha aproxima)
#   • um Ator3D para cada Boneco do mundo · nomes, barras, balões e números presos em cima da cabeça de cada um
#   • o que o jogo desenha no chão (círculos de ataque, área da habilidade…) aparece deitado no chão 3D (ver "chão desenhado")
# No servidor e nos testes sem tela tudo isto fica desligado (ativo = false).

const T:=32.0
var ativo:=false
var raiz:Node3D; var cam:Camera3D; var sol:DirectionalLight3D; var amb:WorldEnvironment; var env:Environment; var ceu:ShaderMaterial
var jogo:Node=null; var mundo=null
var giro:=0.0; var inclina:=46.0; var dist:=15.0; var _dist:=15.0; var _foco:=Vector3.ZERO; var _foco_ok:=false; var travar=null   # travar = [foco, distância, inclinação] (sala)
var atores:Array=[]            # [Boneco, Ator3D]
var terrenos:={}               # "cx,cy" → {no, alt, img}
var toque:=Vector2.ZERO        # onde a tela foi tocada por último
var _giram:Array=[]; var _arr:=false; var _arr_p:=Vector2.ZERO; var _luzes:Array=[]; var _t_luz:=0.0; var _t_vaz:=0.0; var _vaz:={}; var _dedos:={}; var _pinca:=0.0
var clima_local=null            # cores e luz de dentro da masmorra (dados/mundo3d.json → masm)
var seguidores:Array=[]        # [Node2D, Node3D, altura, gira]: peça 3D que acompanha uma coisa que anda no mapa
var flut:Array=[]              # números que sobem: [Nome, ponto 3D, y do começo]

func _ready()->void:
	process_priority=1000
	ativo=(DisplayServer.get_name()!="headless" or OS.has_environment("ELY_3D")) and not "--servidor" in OS.get_cmdline_user_args() and not OS.has_environment("ELY_SEM_3D")
	RenderingServer.global_shader_parameter_set("vento_forca",1.0)
	set_process(ativo); set_process_unhandled_input(ativo)
static func cfg(k:String)->Dictionary: return Dados.obter("mundo3d").get(k,{})
static func hexa(s)->Color: return Color.html(str(s))

func comecar(j:Node,m)->void:   # o jogo começou: monta o mundo 3D
	if not ativo: return
	acabar(); jogo=j; mundo=m; raiz=Node3D.new(); raiz.name="Mundo3D"; j.add_child(raiz); j.move_child(raiz,0); Terreno3D.preparar(m.mapa.indice)
	amb=WorldEnvironment.new(); env=Environment.new(); amb.environment=env; var s:=Sky.new(); ceu=ShaderMaterial.new(); ceu.shader=load("res://cliente/mundo3d/ceu.gdshader"); ceu.set_shader_parameter("grao",Pecas3D.grao()); s.sky_material=ceu; s.process_mode=Sky.PROCESS_MODE_REALTIME; s.radiance_size=Sky.RADIANCE_SIZE_256; env.sky=s
	env.background_mode=Environment.BG_SKY; env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED; env.fog_enabled=true; env.fog_mode=Environment.FOG_MODE_DEPTH; env.fog_sky_affect=0.0; env.fog_light_energy=1.0; env.fog_depth_curve=1.4; env.tonemap_mode=Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure=1.05; env.tonemap_white=3.5; env.glow_enabled=true; env.glow_intensity=.55; env.glow_bloom=.04; env.glow_hdr_threshold=1.05; env.ssao_enabled=true; env.ssao_radius=.8; env.ssao_intensity=1.8; env.ssao_light_affect=.15; env.adjustment_enabled=true; env.adjustment_saturation=1.02; env.adjustment_contrast=1.06; env.glow_enabled=not Real3D.simples(); env.adjustment_enabled=not Real3D.simples(); raiz.add_child(amb)
	sol=DirectionalLight3D.new(); var S:=cfg("sol"); sol.rotation_degrees=Vector3(float(S.angulo[0]),float(S.angulo[1]),0); sol.shadow_enabled=true; sol.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sol.directional_shadow_max_distance=float(S.get("sombraDist",42)); sol.shadow_blur=1.2; sol.shadow_bias=.05; sol.shadow_normal_bias=2.2; sol.shadow_opacity=.92; raiz.add_child(sol)
	cam=Camera3D.new(); cam.fov=float(cfg("camera").get("campo",46)); cam.far=220; cam.near=.2; raiz.add_child(cam); cam.make_current(); inclina=float(cfg("camera").get("inclina",46)); luz_dia(0,0,"")
	for i in int(cfg("luzes").get("maximo",7)): var o:=OmniLight3D.new(); o.visible=false; o.omni_attenuation=1.3; raiz.add_child(o); _luzes.append(o)
	zoom("perto"); _riscos_criar()
func acabar()->void:
	for q in _contas.keys(): _colher(q)
	for a in atores: if is_instance_valid(a[1]): a[1].queue_free()
	atores.clear(); terrenos.clear(); _giram.clear(); _luzes.clear(); flut.clear(); _vaz.clear(); seguidores.clear(); clima_local=null; travar=null; _foco_ok=false
	if is_instance_valid(raiz): raiz.queue_free()
	raiz=null; cam=null; jogo=null; mundo=null
func pronto()->bool: return ativo and is_instance_valid(raiz)

# ---------------------------------------------------------------- posições
func altura(px:Vector2)->float:   # altura do chão num ponto do mapa (em metros)
	var x:=px.x/T; var z:=px.y/T; var t=terrenos.get("%d,%d"%[floori(x/32),floori(z/32)])
	return 0.0 if t==null else maxf(0.0,Terreno3D.altura_em(t.alt,x-floorf(x/32)*32,z-floorf(z/32)*32))   # sobre a água: em cima do píer, não no fundo
var _treme:=0.0
func tremer(f:float,onde:Vector3)->void: _treme=minf(.35,maxf(_treme,f*clampf(1.0-onde.distance_to(_foco)/14.0,0,1)))   # tranco da câmera (golpe pesado perto)
func p3(px:Vector2,sobe:=0.0)->Vector3: return Vector3(px.x/T,altura(px)+sobe,px.y/T)
func tela(p:Vector3)->Vector2: return cam.unproject_position(p) if cam and not cam.is_position_behind(p) else Vector2(-9999,-9999)
func chao_em(t:Vector2)->Vector2:   # ponto da tela → ponto do mapa (px)
	if not pronto(): return Vector2.ZERO
	var o:=cam.project_ray_origin(t); var d:=cam.project_ray_normal(t)
	if d.y>-.02: d.y=-.02; d=d.normalized()
	var h:=_foco.y-float(cfg("camera").get("alvoAltura",1)); var q:=o
	for i in 3: q=o+d*((o.y-h)/-d.y); h=altura(Vector2(q.x,q.z)*T)   # acerta a altura do morro
	return Vector2(q.x,q.z)*T
func mouse()->Vector2: return chao_em(get_viewport().get_mouse_position())
func girado(v:Vector2)->Vector2: return v.rotated(-deg_to_rad(giro)) if pronto() else v   # direção do controle → direção no mapa

# ---------------------------------------------------------------- chão desenhado
# Tudo que o jogo desenha em 2D no mapa (círculo do ataque, área da habilidade, canteiro, trilha da missão…) é fotografado por uma janela 2D
# em volta da câmera, e o terreno, a água e o piso das salas recebem essa foto (chao.gdshader, agua3d.gdshader, piso.gdshader).
var riscos:SubViewport
func _riscos_criar()->void:
	riscos=SubViewport.new(); riscos.name="ChaoDesenhado"; riscos.size=Vector2i(1024,1024); riscos.transparent_bg=true; riscos.disable_3d=true; riscos.gui_disable_input=true; riscos.world_2d=get_viewport().world_2d; riscos.render_target_update_mode=SubViewport.UPDATE_ALWAYS; raiz.add_child(riscos)
	Terreno3D.mat_agua().set_shader_parameter("riscos",riscos.get_texture())
func _riscos_mexer()->void:
	if not is_instance_valid(riscos): return
	var m:=clampf(_dist*2.3,26,96); var passo:=m/1024.0; var c:=Vector2(snappedf(_foco.x,passo),snappedf(_foco.z,passo)); var canto:=c-Vector2(m,m)*.5; var px:=1024.0/(m*T)
	riscos.canvas_transform=Transform2D(Vector2(px,0),Vector2(0,px),-canto*T*px); RenderingServer.global_shader_parameter_set("riscos_area",Vector4(canto.x,canto.y,m,m))

# ---------------------------------------------------------------- câmera
func zoom(n:String)->void: dist=float(cfg("camera").get("distancias",{}).get(n,15))
func cortar()->void: _foco_ok=false   # teleporte: sem deslizar
func _unhandled_input(e:InputEvent)->void:
	if not pronto(): return
	var C:=cfg("camera")
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_RIGHT or e.button_index==MOUSE_BUTTON_MIDDLE: _arr=e.pressed; _arr_p=e.position
		elif e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_UP: dist=maxf(4.5,dist*.9)
		elif e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_DOWN: dist=minf(30,dist*1.1)
	elif e is InputEventMouseMotion and _arr: _girar(e.relative*float(C.get("giroMouse",.35)))
	elif e is InputEventScreenTouch:
		if e.pressed: _dedos[e.index]=e.position
		else: _dedos.erase(e.index)
		_pinca=0
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		_dedos[e.index]=e.position
		if _dedos.size()>=2:
			var v:=_dedos.values(); var dd:float=v[0].distance_to(v[1])
			if _pinca>0: dist=clampf(dist*_pinca/maxf(1,dd),4.5,30)
			_pinca=dd
		else: _girar(e.relative*float(C.get("giroDedo",.32)))
func _input(e:InputEvent)->void:
	if e is InputEventMouseButton or e is InputEventScreenTouch: toque=e.position
func _girar(v:Vector2)->void:
	giro=wrapf(giro-v.x,-180,180); var C:=cfg("camera"); inclina=clampf(inclina+v.y*.6,float(C.get("inclinaMin",18)),float(C.get("inclinaMax",72)))
func _camera(d:float)->void:
	var a:=float(cfg("camera").get("alvoAltura",1)); var f:=_foco; var inc:=inclina; var ds:=dist; var g:=giro
	if travar is Array: f=travar[0]; ds=travar[1]; inc=travar[2]; g=giro*.25
	elif is_instance_valid(jogo) and is_instance_valid(jogo.heroi): f=p3(jogo.heroi.global_position,a+(jogo.heroi.boneco.montado.sobe*.8 if is_instance_valid(jogo.heroi.boneco.montado) else 0.0))
	if not _foco_ok: _foco=f; _dist=ds; _foco_ok=true
	var k:=1.0-exp(-d*float(cfg("camera").get("suave",14))); _foco=Vector3(lerpf(_foco.x,f.x,minf(1,k*1.6)),lerpf(_foco.y,f.y,k*.6),lerpf(_foco.z,f.z,minf(1,k*1.6))); _dist=lerpf(_dist,ds,k*.7)
	var b:=Basis(Vector3.UP,deg_to_rad(g))*Basis(Vector3.RIGHT,-deg_to_rad(inc)); var p:=_foco+b.z*_dist
	if not travar is Array: p.y=maxf(p.y,altura(Vector2(p.x,p.z)*T)+.6)
	cam.global_transform=Transform3D(b,p); cam.look_at(_foco)
	if _treme>.003: _treme*=exp(-d*9.0); cam.h_offset=randf_range(-1,1)*_treme; cam.v_offset=randf_range(-1,1)*_treme
	elif cam.h_offset!=0.0: _treme=0.0; cam.h_offset=0.0; cam.v_offset=0.0

# ---------------------------------------------------------------- luz do dia, noite, chuva
func luz_dia(escuro:float,tarde:float,clima:String,fundo=null)->void:
	if not is_instance_valid(raiz): return
	var S:=cfg("sol"); var A:=cfg("ambiente"); var N:=cfg("noite"); var C:=cfg("ceu"); var TD:=cfg("tarde"); var F:=cfg("neblina"); var nub:=1.0 if clima=="chuva" else (.6 if clima!="" else 0.0)
	sol.light_color=hexa(S.cor).lerp(hexa(TD.sol),tarde*.75).lerp(hexa(N.sol),escuro); sol.light_energy=lerpf(float(S.energia),float(N.solEnergia),escuro)*(1.0-.35*nub)
	env.ambient_light_color=hexa(A.cor).lerp(hexa(N.ambiente),escuro); env.ambient_light_energy=lerpf(float(A.energia),float(N.ambienteEnergia),escuro)
	var hz:=hexa(C.horizonte).lerp(hexa(TD.horizonte),tarde*.8).lerp(hexa(N.horizonte),escuro).lerp(Color("8a98a8").darkened(escuro*.7),nub*.6)
	if clima=="areia": hz=hz.lerp(Color("d8b070"),.6)
	ceu.set_shader_parameter("cima",hexa(C.cima).lerp(hexa(N.cima),escuro).lerp(Color("6a7888").darkened(escuro*.7),nub*.6)); ceu.set_shader_parameter("horizonte",hz); ceu.set_shader_parameter("estrelas",escuro)
	var m:=float(F.get(clima,1.0)); env.fog_light_color=hz; env.fog_depth_begin=float(F.inicio)*m+_dist; env.fog_depth_end=float(F.fim)*m+_dist*.6
	if fundo is Color: env.background_mode=Environment.BG_COLOR; env.background_color=fundo; env.fog_enabled=false
	else: env.background_mode=Environment.BG_SKY; env.fog_enabled=true
	if clima_local is Dictionary and not clima_local.is_empty():
		var K:Dictionary=clima_local; sol.light_color=hexa(K.sol); sol.light_energy=float(K.solEnergia); env.ambient_light_color=hexa(K.ambiente); env.ambient_light_energy=float(K.ambienteEnergia); env.background_mode=Environment.BG_COLOR; env.background_color=hexa(K.fundo); env.fog_enabled=true; env.fog_light_color=hexa(K.fundo); env.fog_depth_begin=_dist+float(K.get("nevoa",12)); env.fog_depth_end=_dist+float(K.get("nevoa",12))*3.0
	if Real3D.simples(): sol.light_energy*=.55; var lb:=env.ambient_light_color*env.ambient_light_energy*.5; lb.a=.66; RenderingServer.global_shader_parameter_set("luz_base",lb)   # sem Vulkan a luz do ambiente quase não chega nos modelos: vai pelo shader
# uma peça 3D presa a um nó do mapa (tiro, pet, barco, coisa no chão…): anda com ele, some com ele
func seguir(no:Node2D,n:Node3D,sobe:=0.0,gira:=0.0)->Node3D:
	if not pronto(): n.queue_free(); return null
	raiz.add_child(n); seguidores.append([no,n,sobe,gira]); n.position=p3(no.global_position,sobe); no.set_meta("n3d",n); no.tree_exited.connect(_sumir.bind(n.get_instance_id())); return n
func fixar(no:Node2D,n:Node3D,sobe:=0.0)->Node3D:   # o mesmo para o que não anda (cerca, planta): custa nada por quadro
	var r:=seguir(no,n,sobe)
	if r: seguidores.pop_back(); no.visibility_changed.connect(_ver.bind(n.get_instance_id(),no.get_instance_id()))
	return r
func _seguir(d:float)->void:
	for i in range(seguidores.size()-1,-1,-1):
		var q:Array=seguidores[i]
		if not is_instance_valid(q[0]) or not is_instance_valid(q[1]):
			if is_instance_valid(q[1]): q[1].queue_free()
			seguidores.remove_at(i); continue
		if not q[0].is_inside_tree(): continue
		q[1].visible=q[0].is_visible_in_tree(); q[1].position=p3(q[0].global_position,q[2]); if q[3]!=0.0: q[1].rotate_y(d*q[3])
func dentro(on:bool)->void:   # num prédio ou masmorra: o mundo de fora some
	for k in terrenos: terrenos[k].no.visible=not on
	if raiz and raiz.has_meta("dentro")!=on:
		if on: raiz.set_meta("dentro",1)
		else: raiz.remove_meta("dentro")
		for n in raiz.get_children(): if n.has_meta("peca"): n.visible=not on and n.get_meta("peca").visible
func _postes(d:float)->void:
	_t_luz-=d
	if _t_luz>0 or mundo==null or _luzes.is_empty(): return
	_t_luz=.25; var L:=cfg("luzes"); var esc:float=jogo.clima.escuro if jogo.clima else 0.0; var P:=[]
	if esc>.05:
		for o in mundo.luzes: if is_instance_valid(o) and o.visible: var q:=p3(Vector2(o.position.x,float(o.get_meta("pe_y"))),float(o.get_meta("alt3d",2.0))*.8); P.append([q.distance_squared_to(_foco),q,o])
		P.sort_custom(func(a,b): return a[0]<b[0]); P.push_front([0.0,_foco+Vector3(0,1.4,0),null])
	for i in _luzes.size():
		var l:OmniLight3D=_luzes[i]; l.visible=i<P.size() and P[i][0]<2200
		if l.visible: l.position=P[i][1]; l.light_color=hexa(L.get("cor","#ffb45a")); l.light_energy=float(L.get("energia",1.6))*esc*(.8 if P[i][2]==null else 1.0); l.omni_range=float(L.get("heroi",7)) if P[i][2]==null else float(L.get("alcance",7.5))

# ---------------------------------------------------------------- pedaços do mapa
func pedaco(k:String,d:Dictionary)->void:
	if not pronto() or terrenos.has(k): return
	var t:Dictionary
	if _contas.has(k): t=Terreno3D.armar(d,_colher(k))
	else: t=Terreno3D.fazer(mundo.mapa,d)
	terrenos[k]=t; raiz.add_child(t.no)
var _contas:={}   # pedaços sendo calculados fora do fio principal: "cx,cy" → [tarefa, resultado]
func pedaco_pronto(k:String,d:Dictionary)->bool:   # já dá para montar sem engasgar? (se não, manda calcular)
	if not pronto() or terrenos.has(k): return true
	if _contas.has(k): return WorkerThreadPool.is_task_completed(_contas[k][0])
	for q in _contas.keys(): if not q in mundo._fila and WorkerThreadPool.is_task_completed(_contas[q][0]): _colher(q)   # ninguém quer mais
	if _contas.size()>=2: return false
	var viz:=Terreno3D.vizinhos(mundo.mapa,d); var res:=[]; _contas[k]=[WorkerThreadPool.add_task(func(): res.append(Terreno3D.contas(viz,d))),res]; return false
func _colher(k:String)->Dictionary: var q:Array=_contas[k]; WorkerThreadPool.wait_for_task_completion(q[0]); _contas.erase(k); return q[1][0]
func tirar_pedaco(k:String)->void:
	if terrenos.has(k): terrenos[k].no.queue_free(); terrenos.erase(k)
func foto(k:String,on:bool)->void:   # a foto do mapa precisa ver tudo, mesmo longe
	for n in raiz.get_children(): if n is MeshInstance3D and n.visibility_range_end>0: n.visibility_range_end=(500.0 if on else (float(cfg("objetos").get("distancia",78)) if n.mesh.get_aabb().size.y>1.3 else float(cfg("objetos").get("pequenos",40))))
func girar(n:Node3D)->void: _giram.append(n)
func peca(no:Node2D,id:String,px:Vector2,esc:=1.0)->Node3D:   # a peça do mapa em 3D (some junto com o nó dela)
	if not pronto(): return null
	var n:=Pecas3D.criar(id)
	if n==null: return null
	n.position=p3(px); n.scale=Vector3.ONE*esc; var O:=cfg("objetos"); var h:=Pecas3D.altura(id)*esc
	n.visibility_range_end=float(O.get("distancia",78)) if h>1.3 else float(O.get("pequenos",40)); raiz.add_child(n); no.set_meta("alt3d",h); no.set_meta("n3d",n); n.set_meta("peca",no)
	no.visibility_changed.connect(_ver.bind(n.get_instance_id(),no.get_instance_id())); no.tree_exiting.connect(_sumir.bind(n.get_instance_id()))
	return n
func _ver(n:int,no:int)->void:
	var a=instance_from_id(n); var b=instance_from_id(no)
	if a and b: a.visible=b.visible
func _sumir(n:int)->void:
	var a=instance_from_id(n)
	if a: a.queue_free()
func _tampando(d:float)->void:   # o que ficar entre a câmera e o herói fica pontilhado
	_t_vaz-=d
	if _t_vaz>0 or mundo==null: return
	_t_vaz=.12; var novo:={}; var a:=cam.global_position; var b:=_foco
	if not travar is Array:
		for o in mundo.objetos_perto(Vector2(_foco.x,_foco.z)*T,13*T,func(q): return q.has_meta("n3d")):
			var n:MeshInstance3D=o[1].get_meta("n3d")
			if not is_instance_valid(n) or float(o[1].get_meta("alt3d",0))<1.7: continue
			var bb:=(n.global_transform*n.get_aabb()).grow(-.12)
			if bb.intersects_segment(a,b): novo[n]=true; if not _vaz.has(n): _pintar(n,Pecas3D.vazado())
	for n in _vaz: if not novo.has(n) and is_instance_valid(n): _pintar(n,Pecas3D.material())
	_vaz=novo
func _pintar(n:MeshInstance3D,m:Material)->void:
	n.material_override=m
	for c in n.get_children(): if c is MeshInstance3D: c.material_override=m

# ---------------------------------------------------------------- personagens
func ator(b:Node2D,id:String,extra:float)->Ator3D:
	if not pronto(): return null
	var a:Ator3D=null
	for q in atores: if q[0]==b: a=q[1]
	if a==null: a=Ator3D.new(); raiz.add_child(a); atores.append([b,a])
	a.montar(id,extra); a.set_meta("novo",true); return a
func soltar(b:Node2D)->void:
	for i in atores.size():
		if atores[i][0]==b:
			if is_instance_valid(atores[i][1]): atores[i][1].queue_free()
			atores.remove_at(i); return
func _mexer_atores(d:float)->void:
	var longe:=float(cfg("personagens").get("distancia",62)); var ag:=Time.get_ticks_msec()
	for q in atores:
		var b=q[0]; var a:Ator3D=q[1]
		if not is_instance_valid(b): a.visible=false; continue
		var v:bool=b.is_visible_in_tree()
		if not v: a.visible=false; a.ligar(false); continue
		var px:Vector2=b.global_position; var pos:=p3(px,b.sobe)
		var m=b.montado
		if is_instance_valid(m) and is_instance_valid(m.ator): pos=m.ator.sela()-Vector3(0,.50*a.alt/1.6,0)
		a.position=pos; var dc:=pos.distance_to(_foco); a.visible=dc<longe; a.ligar(a.visible and dc<longe*.75)
		if not a.visible: continue
		var ang:float=b.angulo(); a.virar(ang,d,a.has_meta("novo")); if a.has_meta("novo"): a.remove_meta("novo")
		a.guiado=true; a.mexer(d,0.0 if dc<14 else .033 if dc<24 else .066)
		var c:Color=b.modulate*(b.sprite.modulate if b.sprite else Color.WHITE); var pi:=clampf((b.pisca_ate-ag)/140.0,0,1)*.7; a.tinta(c,pi)

# ---------------------------------------------------------------- nomes, barras e balões presos na cabeça
func _prender(n:CanvasItem,p:Vector3,topo:float,k:float)->void:   # o ponto (0, -topo) do nó vai para onde "p" aparece na tela
	var t:=tela(p); var pai:=(n.get_parent() as CanvasItem).get_global_transform() if n.get_parent() is CanvasItem else Transform2D()
	RenderingServer.canvas_item_set_transform(n.get_canvas_item(),pai.affine_inverse()*Transform2D(Vector2(k,0),Vector2(0,k),t+Vector2(0,topo*k)))
func escala_nome(p:Vector3)->float: return clampf(17.0/maxf(1,cam.global_position.distance_to(p)),.72,1.35)
func _etiquetas()->void:
	var lim:=float(cfg("personagens").get("nomes",38)); var lugar:Node=jogo.sala.pecas if is_instance_valid(jogo.sala) else mundo.objetos
	for n in lugar.get_children():
		if not n is Node2D or not n.visible or n.has_meta("chao3d"): continue
		var b=n.get_node_or_null("Boneco") if n.has_node("Boneco") else (n.get_meta("boneco") if n.has_meta("boneco") else null); var p:Vector3; var topo:=0.0
		if b is Boneco and is_instance_valid(b.ator): p=b.ator.position+Vector3(0,b.ator.alt+.08,0); topo=b.altura
		else: p=p3(n.global_position,float(n.get_meta("alto3d",0.0)))
		if p.distance_to(_foco)>lim: p=Vector3(0,-9999,0)
		_prender(n,p,topo,escala_nome(p))
	for i in range(flut.size()-1,-1,-1):
		var f:Array=flut[i]
		if not is_instance_valid(f[0]): flut.remove_at(i); continue
		_prender(f[0],f[1],(f[2]-f[0].position.y)*-1.0-10.0,escala_nome(f[1])*1.15)
func flutuar(n:Node2D,pos:Vector2,onde:Node2D)->void:   # número que sobe: em cima do personagem mais perto daquele ponto
	if not pronto(): return
	var g:=onde.get_global_transform()*pos; var melhor=null; var md:=1e9
	for q in atores:
		if not is_instance_valid(q[0]) or not q[1].visible: continue
		var o:Vector2=q[0].global_position; if absf(o.x-g.x)<40 and g.y<o.y+24 and g.y>o.y-260: var dd:=absf(o.x-g.x)*2+absf(o.y-g.y-40); if dd<md: md=dd; melhor=q[1]
	flut.append([n,melhor.position+Vector3(0,melhor.alt+.1,0) if melhor else p3(g,1.4),n.position.y])
func toca(b,pe:Vector2,w:Vector2)->bool:   # o toque pegou este personagem? (na tela; sem tela, a caixa 2D de antes)
	if pronto(): return caixa(b).has_point(toque)
	var l:=maxf(28.0,b.altura*.8); return Rect2(pe+Vector2(-l/2,-b.altura-4),Vector2(l,b.altura+8)).has_point(w)
func toca_npc(o:Node2D)->bool:
	if o.has_node("Boneco"): return caixa(o.get_node("Boneco")).has_point(toque)
	return tela(p3(o.position,1.2)).distance_to(toque)<44
func caixa(b)->Rect2:   # o retângulo do personagem na tela (para tocar/clicar nele)
	if not is_instance_valid(b.ator) or not b.ator.visible: return Rect2(-9999,-9999,0,0)
	var a:Ator3D=b.ator; var pe:=tela(a.position); var c:=tela(a.position+Vector3(0,a.alt,0)); var h:=maxf(26,absf(pe.y-c.y)); var w:=maxf(24,h*clampf(a.raio*2.4/a.alt,.45,1.6)); return Rect2(pe.x-w/2,pe.y-h-4,w,h+8)

func _process(d:float)->void:
	if not pronto() or not is_instance_valid(jogo): return
	_seguir(d); _mexer_atores(d); _camera(d); _riscos_mexer(); _postes(d); _tampando(d); _etiquetas()
	for i in range(_giram.size()-1,-1,-1):
		if is_instance_valid(_giram[i]): _giram[i].rotate_object_local(Vector3.BACK,d*.6)
		else: _giram.remove_at(i)
