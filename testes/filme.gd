extends Node
# FILME do herói andando, correndo, batendo e usando habilidades no mundo: CLASSE=warrior HABS="SKL_TANK_08,SKL_TANK_01" godot --write-movie saida.avi --fixed-fps 30 res://testes/filme.tscn
var jogo:Jogo; var q:=0; var habs:=[]; var falta:={}
func passa(s:float)->void: for i in int(s*30): await get_tree().process_frame
func hab(id:String)->void:
	var sk:Dictionary=falta.get(id,{}); var h=jogo.heroi; if sk.is_empty(): return
	h.boneco.golpe=CorpoVivo.da_habilidade(id); h.boneco.tocar("attack",true); EfeitoFx.habilidade(jogo.monstros.lugar,sk,h,null,h.position+Vector2(90,0),false)
func _ready()->void:
	await get_tree().process_frame
	OS.set_environment("ELY_SEM_CARREGANDO","1"); var c:=OS.get_environment("CLASSE"); habs=OS.get_environment("HABS").split(",")
	for cl in Dados.obter("classes").classes: for sp in cl.get("specializations",[]): for s in sp.get("skills",[]): if s.id in habs and not falta.has(s.id): falta[s.id]=s
	var P:=Vector2(36480,100500); if OS.has_environment("ONDE"): var o:=OS.get_environment("ONDE").split(","); P=Vector2(float(o[0]),float(o[1]))
	jogo=Jogo.new(); add_child(jogo); jogo.iniciar({"cid":Boneco.do_heroi(c),"x":P.x,"y":P.y}); jogo.hud.visible=false; jogo._hud.visible=false; jogo.clima.hora_fixa=float(OS.get_environment("HORA")) if OS.has_environment("HORA") else 10.0
	await passa(2); print("QUADRO ",Engine.get_process_frames())
	var J:=[Vector2(1,0),Vector2(.7,.7),Vector2(-.3,1),Vector2(-1,.1),Vector2(-.6,-.8),Vector2(.4,-1)]
	await passa(.5)
	for v in J: Controles.joy=v.normalized(); await passa(.55)
	Controles.joy=Vector2.ZERO; await passa(.7)
	for i in 3: jogo.heroi.boneco.tocar("attack",true); await passa(.62)
	for x in habs: await passa(.25); hab(x); await passa(1.3)
	Controles.joy=Vector2(1,.2).normalized(); await passa(.5); jogo.heroi.boneco.tocar("attack",true); await passa(.8); Controles.joy=Vector2.ZERO; await passa(.6); get_tree().quit()
