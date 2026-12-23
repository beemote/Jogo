extends RefCounted
# ANIMAÇÕES DOS PERSONAGENS 3D: pega o arquivo de animação da família (feito no Blender) e prepara para qualquer corpo da mesma família.
# As rotações valem para todos; posição só no osso "raiz" (cada corpo tem o seu tamanho).

static func biblioteca(cena:Node, repete:Dictionary)->AnimationLibrary:   # cena do .glb de animação; repete = {nome:[duração,repete]}
	var ap:AnimationPlayer=null
	for n in cena.find_children("*","AnimationPlayer",true,false): ap=n
	var lib:=AnimationLibrary.new()
	if ap==null: return lib
	for nome in ap.get_animation_list():
		var de:=ap.get_animation(nome); var curto:=String(nome).split("/")[-1]; var a:=Animation.new(); a.length=de.length
		var inf=repete.get(curto,[de.length,1]); a.length=float(inf[0]); a.loop_mode=Animation.LOOP_LINEAR if int(inf[1]) else Animation.LOOP_NONE
		for t in de.get_track_count():
			var osso:=String(de.track_get_path(t)).get_slice(":",1); var tipo:=de.track_get_type(t)
			if tipo==Animation.TYPE_POSITION_3D and osso!="raiz": continue
			if tipo==Animation.TYPE_SCALE_3D:
				var muda:=false
				for k in de.track_get_key_count(t): if not (de.track_get_key_value(t,k) as Vector3).is_equal_approx(Vector3.ONE): muda=true; break
				if not muda: continue
			var n:=a.add_track(tipo); a.track_set_path(n,NodePath("Skeleton3D:"+osso)); a.track_set_interpolation_type(n,de.track_get_interpolation_type(t))
			for k in de.track_get_key_count(t): a.track_insert_key(n,de.track_get_key_time(t,k),de.track_get_key_value(t,k))
		lib.add_animation(curto,a)
	return lib

static func corpo(cena:Node3D)->Dictionary:   # separa esqueleto e malha do .glb
	var esq:Skeleton3D=null; var mi:MeshInstance3D=null
	for n in cena.find_children("*","Skeleton3D",true,false): esq=n
	for n in cena.find_children("*","MeshInstance3D",true,false): mi=n
	return {"esq":esq,"malha":mi}
