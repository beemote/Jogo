extends RefCounted
class_name CorpoVivo
# O CORPO EM MOVIMENTO (gente): mistura parado → andar → trotar → correr pela velocidade DE VERDADE (o pé não escorrega), golpe só da cintura para cima
# quando está correndo, dor por cima de tudo, inclinação nas curvas e na arrancada, e o pano solto (capa, aba, cauda) que balança com o peso.
# Números em dados/mundo3d.json → movimento. Quem manda é o Ator3D (ator.gd).

const BAIXO:=["raiz","quadril","perna_d","pe_d","tornozelo_d","dedos_d","perna_e","pe_e","tornozelo_e","dedos_e"]
const CIMA:=["tronco","peito","pescoco","cabeca","mandibula","ombro_d","braco_d","mao_d","punho_d","arma_d","ombro_e","braco_e","mao_e","punho_e","arma_e","asa_d","asa_e","ponta_d","ponta_e"]
const DOR:=["tronco","peito","pescoco","cabeca","ombro_d","ombro_e"]
var arv:AnimationTree; var esq:Skeleton3D; var ap:AnimationPlayer; var K:Dictionary; var jeito:=""; var passos:={}
var tam:=1.0   # tamanho da perna perto da de gente: bicho pequeno dá mais passos, gigante dá menos
var vel:=0.0; var _anda:=0.0; var _pose:=0.0; var _quer_pose:=0.0; var _poses:=""; var _guarda:=0.0; var _guarda_ate:=0.0; var _t:=0.0; var _combo:={}; var _golpe_ate:=0.0; var _sobra:=0.0
var _incl:=0.0; var _frente:=0.0; var _vel_ant:=0.0; var _corr:Array=[]
var _n:={}   # nós de animação que trocam de filme

static func da_habilidade(id:String)->String: return str(cfg().get("habilidades",{}).get(id,""))   # que movimento cada habilidade usa (dados/mundo3d.json)
static func cfg()->Dictionary: return Dados.obter("mundo3d").get("movimento",{})

func montar(a:AnimationPlayer,e:Skeleton3D,f:Dictionary,acaso:int,gente:=true)->void:
	ap=a; esq=e; K=cfg(); jeito=str(f.get("jeito","")); passos=Dados.obter("personagens3d").familias.get("gente",{}).get("_passos",{})
	var r:=AnimationNodeBlendTree.new()
	var par:="idle"; var tr:Dictionary=f.get("anim",{})
	if not gente: par=str(tr.get("idle","idle"))
	elif not tr.has("idle"):
		var L:=["idle","espera","idle","espera2"]; par="idle_h" if jeito=="h" and ap.has_animation("idle_h") else "idle" if jeito!="" else str(L[acaso%4])
	else: par=str(tr.idle)
	if not ap.has_animation(par): par="idle"
	_no(r,"parado",par,0.0); _no(r,"guarda",{"e":"idle_e","h":"idle_h","s":"idle_escudo"}.get(jeito,par if gente or tr.has("idle") else "idle_e"),0.0)
	r.add_node("alerta",AnimationNodeBlend2.new()); r.connect_node("alerta",0,"parado"); r.connect_node("alerta",1,"guarda")
	var bs:=AnimationNodeBlendSpace1D.new(); bs.min_space=0; bs.max_space=12; bs.sync=true; var s:="_"+jeito if jeito in ["e","h"] else ""
	for q in [["walk","andaEm",1.2],["trote","trotaEm",5.0],["run","correEm",8.6]]:
		var nome:=str(tr.get(q[0],tr.get("run",q[0]+s) if q[0]=="trote" else q[0]+s)); nome=nome if ap.has_animation(nome) else str(q[0]); bs.add_blend_point(_ciclo(nome),float(K.get(q[1],q[2])))
	r.add_node("passo",bs); r.add_node("ritmo",AnimationNodeTimeScale.new()); r.connect_node("ritmo",0,"passo")
	r.add_node("anda",AnimationNodeBlend2.new()); (r.get_node("anda") as AnimationNodeBlend2).sync=true; r.connect_node("anda",0,"alerta"); r.connect_node("anda",1,"ritmo")
	_no(r,"filme_pose",par,0.0); r.add_node("busca",AnimationNodeTimeSeek.new()); r.connect_node("busca",0,"filme_pose")
	r.add_node("pose",AnimationNodeBlend2.new()); r.connect_node("pose",0,"anda"); r.connect_node("pose",1,"busca")
	var ant:="pose"
	for q in [["g_baixo",BAIXO],["g_cima",CIMA],["dor",DOR]]:
		var n:=str(q[0]); _no(r,"filme_"+n,"hurt" if n=="dor" else "attack",0.0); r.add_node("vel_"+n,AnimationNodeTimeScale.new()); r.connect_node("vel_"+n,0,"filme_"+n)
		var o:=AnimationNodeOneShot.new(); o.filter_enabled=true; o.fadein_time=.05 if n=="dor" else .07; o.fadeout_time=.22 if n!="g_baixo" else .28; o.fadein_curve=null
		for b in q[1]: o.set_filter_path(NodePath("Skeleton3D:"+b),true)
		r.add_node(n,o); r.connect_node(n,0,ant); r.connect_node(n,1,"vel_"+n); ant=n
	r.connect_node("output",0,ant)
	arv=AnimationTree.new(); esq.get_parent().add_child(arv); arv.tree_root=r; arv.anim_player=arv.get_path_to(ap); arv.root_node=arv.get_path_to(esq.get_parent()); arv.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; arv.active=true
	_t=float(acaso%997)*.01; arv.advance(_t)
	_montar_panos(str(f.get("pano","")))

func _no(r:AnimationNodeBlendTree,n:String,filme:String,_x:float)->void: var a:=AnimationNodeAnimation.new(); a.animation=filme; r.add_node(n,a); _n[n]=a
func _ciclo(filme:String)->AnimationNodeAnimation: var a:=AnimationNodeAnimation.new(); a.animation=filme; a.use_custom_timeline=true; a.timeline_length=1.0; a.stretch_time_scale=true; a.loop_mode=Animation.LOOP_LINEAR; return a
func _p(n:String,v)->void: arv.set("parameters/"+n,v)

func pose(nome:String)->void:   # "" = em pé/andando
	if nome=="": _quer_pose=0.0; return
	_quer_pose=1.0
	if nome==_poses and _pose>.02: return
	_poses=nome; _n.filme_pose.animation=nome; _p("busca/seek_request",0.0 if nome=="death" else fmod(_t,maxf(.1,ap.get_animation(nome).length)))

func golpe(nome:String,dura:=0.0)->void:   # golpe: alterna as variações (nome, nome_2, nome_3); parado = corpo inteiro, andando = só da cintura para cima
	var i:=int(_combo.get(nome,0)); var n:=nome if i==0 else "%s_%d"%[nome,i+1]
	if not ap.has_animation(n): n=nome; i=0
	_combo[nome]=i+1 if ap.has_animation("%s_%d"%[nome,i+2]) else 0
	var L:=ap.get_animation(n).length; var v:=clampf(L/maxf(.15,dura*float(K.get("golpeFolga",1.5))),float(K.get("golpeMin",1.0)),float(K.get("golpeMax",1.8))) if dura>0 else 1.15
	for o in ["g_baixo","g_cima"]:
		_n["filme_"+o].animation=n; _p("vel_%s/scale"%o,v)
		if o=="g_cima" or _anda<.35: _p(o+"/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_golpe_ate=_t+L/v; _guarda_ate=_t+float(K.get("guardaS",6))
func dor()->void:
	var i:=int(_combo.get("dor",0)); _combo.dor=1-i; _n.filme_dor.animation="hurt_2" if i else "hurt"; _p("vel_dor/scale",1.0); _p("dor/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE); _guarda_ate=_t+float(K.get("guardaS",6))
func parar_golpe()->void:
	for o in ["g_baixo","g_cima"]: _p(o+"/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

func mexer(d:float,v:float,giro_v:float,passo_min:=0.0)->Vector2:   # v = velocidade (m/s), giro_v = giro (rad/s); devolve a inclinação do corpo (para a frente, para o lado)
	_t+=d; _sobra+=d; v/=tam
	vel=lerpf(vel,v,1.0-exp(-d*float(K.get("resposta",11))))
	if v<.05 and vel<.15: vel=0.0
	var ac:=(vel-_vel_ant)/maxf(d,.004); _vel_ant=vel
	_frente=lerpf(_frente,clampf(ac*float(K.get("inclinaArranca",.010)),-.16,.16),1.0-exp(-d*9.0)); _incl=lerpf(_incl,clampf(giro_v*vel*float(K.get("inclinaCurva",.0075)),-.24,.24),1.0-exp(-d*8.0))
	if _sobra<passo_min: return Vector2(_frente,_incl)
	var h:=_sobra; _sobra=0.0
	_anda=move_toward(_anda,clampf(vel/.7,0,1),h*7.0); _pose=move_toward(_pose,_quer_pose,h*(9.0 if _poses=="death" else 4.5)); _guarda=move_toward(_guarda,1.0 if _t<_guarda_ate else 0.0,h*2.6)
	var w:=float(passos.get("walk",1.03)); var tr:=float(passos.get("trote",6.35)); var rn:=float(passos.get("run",10.2)); var a:=float(K.get("andaEm",1.2)); var b:=float(K.get("trotaEm",5.0)); var c:=float(K.get("correEm",8.6)); var pw:=w*1.333; var pt:=tr*.933; var pr:=rn*.667
	var pas:=pw if vel<=a else lerpf(pw,pt,(vel-a)/(b-a)) if vel<=b else lerpf(pt,pr,minf(1,(vel-b)/(c-b)))   # quantos metros anda em cada ciclo, na mistura de agora
	_p("passo/blend_position",vel); _p("ritmo/scale",clampf(vel/pas,.55,float(K.get("cadenciaMax",1.9)))*float(K.get("cadencia",1.08))); _p("anda/blend_amount",smoothstep(0,1,_anda)); _p("pose/blend_amount",smoothstep(0,1,_pose)); _p("alerta/blend_amount",smoothstep(0,1,_guarda))
	if _anda>.35 and bool(arv.get("parameters/g_baixo/active")) : _p("g_baixo/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	arv.advance(h); _panos(h)
	return Vector2(_frente,_incl)

# ---------------------------------------------------------------- pano solto: cada osso é um peso pendurado, com vento, sem entrar no corpo
func _montar_panos(tem:String)->void:
	var L:=[]
	if tem.contains("c"): L.append([["capa","capa2","capa3"],.42,-1.0])
	if tem.contains("f"): L.append([["aba_f"],.55,1.0])
	if tem.contains("t"): L.append([["aba_t"],.55,-1.0])
	for q in L:
		var os:=[]; for n in q[0]: var i:=esq.find_bone(n); if i>=0: os.append(i)
		if os.is_empty(): continue
		var c:={"o":os,"p":[],"v":[],"r":[],"l":[],"lado":q[2],"base":esq.get_bone_parent(os[0]),"novo":true}
		for k in os.size():
			var dd:Vector3=esq.get_bone_rest(os[k+1]).origin if k+1<os.size() else Vector3(0,-float(q[1]),0) if os.size()==1 else esq.get_bone_rest(os[k]).origin
			c.r.append(dd); c.l.append(dd.length()); c.p.append(Vector3.ZERO); c.v.append(Vector3.ZERO)
		_corr.append(c)
func _panos(d:float)->void:
	if _corr.is_empty(): return
	var X:=esq.global_transform; var e:=X.basis.get_scale().x; var I:=X.affine_inverse(); var n:=clampi(ceili(d/.02),1,3); var h:=minf(d,.06)/n; var g:=float(K.get("panoPeso",16.0)); var ar:=float(K.get("panoAr",3.2))
	var frente:=(X.basis*Vector3(0,0,1)).normalized()
	for c in _corr:
		var gp:Transform3D=esq.get_bone_global_pose(c.base); var topo:Vector3=X*(gp*esq.get_bone_rest(c.o[0]).origin); var perna:=0.0
		if c.o.size()==1:   # aba da frente/de trás: a coxa empurra
			for b in ["perna_d","perna_e"]: var i:=esq.find_bone(b); if i>=0: var dc:Vector3=esq.get_bone_global_pose(i).basis*Vector3(0,-1,0); perna=maxf(perna,dc.z*c.lado)
		for s in n:
			var ant:=topo
			for k in c.o.size():
				var l:float=c.l[k]*e
				if c.novo: c.p[k]=ant+Vector3(0,-l,0)
				else:
					var vento:Vector3=Vector3(sin(_t*1.7+k*.6),0,cos(_t*1.3+k*.9))*.55+frente*c.lado*(.5+.5*sin(_t*2.3+k))*.35
					c.v[k]+=(Vector3(0,-g,0)+vento*1.6)*h; c.v[k]*=exp(-ar*h); c.p[k]+=c.v[k]*h
				var q:Vector3=c.p[k]; var dir:=(q-ant).normalized() if q.distance_to(ant)>.001 else Vector3.DOWN
				var fora:float=dir.dot(frente)*c.lado; var minimo:float=.05+.04*k if c.o.size()>1 else maxf(-.02,perna*.92)
				if fora<minimo: dir=(dir+frente*c.lado*(minimo-fora)).normalized()
				if dir.y>.12: dir.y=.12; dir=dir.normalized()
				var novo:=ant+dir*l; if not c.novo: c.v[k]+=(novo-q)/h*.72
				if c.v[k].length()>14: c.v[k]=c.v[k].normalized()*14
				c.p[k]=novo; ant=novo
			c.novo=false
		var G:Basis=gp.basis; var a2:Vector3=I*topo
		for k in c.o.size():
			var b2:Vector3=I*(c.p[k] as Vector3); var de:Vector3=(G*(c.r[k] as Vector3)).normalized(); var para:=(b2-a2).normalized(); var Q:=Quaternion(de,para) if de.dot(para)>-.999 else Quaternion.IDENTITY
			var N:=Basis(Q)*G; esq.set_bone_pose_rotation(c.o[k],(G.inverse()*N).get_rotation_quaternion()); G=N; a2=b2
func largar()->void: for c in _corr: c.novo=true   # teleporte: o pano não vem de longe
