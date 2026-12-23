extends Node3D
class_name Ator3D
# UM PERSONAGEM EM 3D (herói, NPC, monstro, bicho, veículo, barco): o modelo do Blender (assets/modelos/chars/<cid>.glb) com as animações
# da família dele (assets/modelos/anim/<família>.glb). dados/personagens3d.json diz a escala, a altura e as animações trocadas.
# Gente usa corpo_vivo.gd (mistura de movimentos, golpe andando, pano solto); bichos usam o AnimationPlayer direto, no ritmo da velocidade.
# Quem manda é o Boneco (cliente/personagem/boneco.gd): posição, direção e animação; aqui é só o corpo.

const PERNA_BICHO:=.48; const PERNA_GENTE:=1.1   # altura do quadril no esqueleto-modelo dos monstros e no das pessoas (blender/esqueleto.py)
static var _cenas:={}; static var _libs:={}; static var _esq=load("res://cliente/mundo3d/esqueletos.gd"); static var _Vivo=load("res://cliente/mundo3d/corpo_vivo.gd")
var cid:=""; var alt:=1.6; var raio:=.3; var esq:Skeleton3D; var malha:MeshInstance3D; var ap:AnimationPlayer; var fam:=""; var troca:={}; var _mat:ShaderMaterial; var _sombra:=true
var vivo:=false; var giro:=0.0; var _anim:=""; var corpo:Node3D; var pisca_ate:=0; var _proprio:=false
var cv=null; var guiado:=false; var _pos:=Vector3.INF; var _vg:=0.0; var _v:=0.0; var _ligado:=true; var _vb:=1.0; const PASSOS:=["idle","walk","run"]

static func ficha(id:String)->Dictionary: var p=Dados.obter("personagens3d").get("personagens",{}).get(id); return p if p is Dictionary else {}
static func _cena(cam:String)->PackedScene:
	if not _cenas.has(cam): _cenas[cam]=load(cam) if ResourceLoader.exists(cam) else null
	return _cenas[cam]
static func biblioteca(f:String)->AnimationLibrary:
	if not _libs.has(f):
		var c:=_cena("res://assets/modelos/anim/%s.glb"%f); if c==null: return null
		var n:=c.instantiate(); _libs[f]=_esq.biblioteca(n,Dados.obter("personagens3d").familias.get(f,{})); n.free()
	return _libs[f]

func montar(id:String,extra:=1.0)->bool:
	if corpo: corpo.queue_free(); corpo=null; ap=null; esq=null; malha=null; cv=null
	cid=id; _anim=""; _mat=null; _proprio=false; var p:=ficha(id)
	if p.is_empty(): return false
	var c:=_cena("res://assets/modelos/chars/%s.glb"%id)
	if c==null: return false
	corpo=c.instantiate(); add_child(corpo); corpo.scale=Vector3.ONE*float(p.esc)*extra; alt=float(p.alt)*extra; raio=float(p.raio)*extra; fam=str(p.fam); troca=p.get("anim",{})
	var cc:Dictionary=_esq.corpo(corpo); esq=cc.esq; malha=cc.malha
	if malha:
		var q0:=malha.mesh.surface_get_material(0); vivo=fam=="gente" or (q0!=null and q0.resource_name.begins_with("bicho"))
		if vivo: Real3D.vestir(malha)
		else: malha.material_override=Pecas3D.material()
		malha.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; malha.extra_cull_margin=1.5; malha.layers=2
	if esq:
		ap=AnimationPlayer.new(); esq.get_parent().add_child(ap); ap.root_node=ap.get_path_to(esq.get_parent()); var l:=biblioteca(fam)
		if l: ap.add_animation_library("",l)
		ap.playback_default_blend_time=float(_Vivo.cfg().get("trocaBicho",.2))
		if fam in ["gente","humano"] and l and l.has_animation("trote"):
			cv=_Vivo.new(); cv.montar(ap,esq,p,hash(id)+randi()%4000,fam=="gente")
			if fam=="humano":
				var q:=esq.find_bone("quadril"); var h:=esq.get_bone_global_rest(q).origin.y; esq.motion_scale=h/PERNA_BICHO; cv.tam=clampf(h*corpo.scale.y/PERNA_GENTE,.4,2.2)
	_pos=Vector3.INF; set_process(true)
	return true

func dur(nome:String)->float: var n:=qual(nome); return ap.get_animation(n).length if ap and ap.has_animation(n) else 0.0
func qual(nome:String)->String:   # a animação certa desta família (a que não existe vira a mais parecida)
	var n:=str(troca.get(nome,nome))
	if ap==null or ap.has_animation(n): return n
	for r in [{"run":"walk","attack2":"attack","walk":"idle"}.get(n,"idle"),"idle"]:
		var q:=str(troca.get(r,r)); if ap.has_animation(q): return q
	return n
func tocar(nome:String,vel:=1.0,de_novo:=false)->void:
	if ap==null: return
	var n:=qual(nome)
	if cv:
		var novo:=nome!=_anim or de_novo; _anim=nome
		if not novo: return
		if nome in PASSOS: cv.pose(str(troca.get("idle","")) if nome=="idle" and troca.has("idle") and _v<.1 else "")
		elif nome.begins_with("attack") or nome.begins_with("golpe") or n.begins_with("attack") or nome in ["bloqueio","escudada","investida_escudo","rolar"]: cv.golpe(n,vel)
		elif nome=="hurt": cv.dor()
		elif ap.has_animation(n): cv.pose(n)
		return
	if not ap.has_animation(n): return
	_vb=vel
	if n==_anim and not de_novo: ap.speed_scale=vel; return
	if de_novo and n==_anim: ap.stop(true)
	_anim=n; ap.speed_scale=vel; ap.play(n)
	if ap.get_animation(n).loop_mode!=Animation.LOOP_NONE: ap.seek(randf()*ap.get_animation(n).length,false)

func tinta(c:Color,pisca:=0.0)->void:
	if malha==null: return
	if vivo and Real3D.simples():
		if c==Color.WHITE and pisca<=0 and not _proprio: return
		if not _proprio:
			_proprio=true
			for i in malha.get_surface_override_material_count():
				var m=malha.get_surface_override_material(i); if m is ShaderMaterial: malha.set_surface_override_material(i,m.duplicate())
		for i in malha.get_surface_override_material_count():
			var m=malha.get_surface_override_material(i); if m is ShaderMaterial: m.set_shader_parameter("tinta",c); m.set_shader_parameter("pisca",pisca)
		return
	if vivo: malha.set_instance_shader_parameter("tinta",c); malha.set_instance_shader_parameter("pisca",pisca); return
	if c==Color.WHITE and pisca<=0 and _mat==null: return
	if _mat==null: _mat=Pecas3D.material().duplicate(); malha.material_override=_mat
	_mat.set_shader_parameter("tinta",c); _mat.set_shader_parameter("pisca",Color(1,1,1,pisca))

func virar(alvo:float,d:float,ja:=false)->void:
	var ant:=giro; giro=alvo if ja else lerp_angle(giro,alvo,1.0-exp(-d*float(_Vivo.cfg().get("vira",12)))); rotation.y=giro
	if d>0 and not ja: _vg=lerpf(_vg,wrapf(giro-ant,-PI,PI)/d,1.0-exp(-d*14.0))
func mexer(d:float,longe:=0.0)->void:   # por quadro: a velocidade vem do quanto o corpo andou; longe = de quanto em quanto tempo atualiza (s)
	if ap==null or not _ligado or d<=0: return
	var p:=global_position; var v:=0.0
	if _pos!=Vector3.INF: v=Vector2(p.x-_pos.x,p.z-_pos.z).length()/d
	if v>26: v=_v; if cv: cv.largar()
	_pos=p; _v=lerpf(_v,v,1.0-exp(-d*22.0))
	if cv: var i:Vector2=cv.mexer(d,_v,_vg,longe); if corpo: corpo.rotation=Vector3(i.x,0,-i.y)
	elif _anim in ["walk","run"]:   # bicho: as patas no ritmo do chão
		var m:=_v/maxf(.3,float(_Vivo.cfg().get("bichoCorre" if _anim=="run" else "bichoAnda",4.2))*pow(maxf(.4,alt)/1.2,.35)); ap.speed_scale=_vb*clampf(m,.55,1.7)
		if corpo and fam in ["quad","humano"]: corpo.rotation.z=lerpf(corpo.rotation.z,-clampf(_vg*_v*.006,-.2,.2),1.0-exp(-d*8.0))
func _process(d:float)->void:   # fora do mundo (janela, efeito): ninguém guia, o próprio corpo se mexe
	if guiado or cv==null or not _ligado or not is_visible_in_tree(): return
	cv.mexer(d,{"walk":1.6,"run":7.0}.get(_anim,0.0),0.0)
func osso(nome:String)->Vector3:   # posição de um osso no mundo (sela, mão…)
	if esq==null: return global_position
	var i:=esq.find_bone(nome); return global_position if i<0 else (esq.global_transform*esq.get_bone_global_pose(i)).origin
func sela()->Vector3:
	var h:=alt*.6
	if fam=="quad" or fam=="ave": var p:=osso("corpo"); return p+Vector3(0,.14*(corpo.scale.y if corpo else 1.0),0)
	return global_position+Vector3(0,h if fam!="veiculo" else .75,0)
func ligar(on:bool)->void:   # longe da câmera: para a animação (economiza)
	_ligado=on
	if ap and cv==null and ap.active!=on: ap.active=on
