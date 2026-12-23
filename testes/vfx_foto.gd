extends Node
# FOTOS DAS HABILIDADES: herói e boneco de treino, 3 momentos de cada. LISTA="SKL_A SKL_B" (ou EFEITOS="explosao cura") · PARTE=0/4 · TEMPOS="0.12 0.4 0.9"
func _ready()->void:
	await get_tree().process_frame
	var S:=OS.get_environment("SAIDA"); var jogo:=Jogo.new(); add_child(jogo); var o:=Vector2(36480,100700)
	if OS.get_environment("ONDE"): var q:=OS.get_environment("ONDE").split_floats(","); o=Vector2(q[0],q[1])
	jogo.iniciar({"cid":Boneco.do_heroi("mage"),"x":o.x,"y":o.y}); jogo.hud.visible=false; jogo._hud.visible=false; jogo.clima.hora_fixa=float(OS.get_environment("HORA")) if OS.get_environment("HORA") else 12.0
	var al:=Boneco.new(); al.position=o+Vector2(130,-10); jogo.monstros.lugar.add_child(al); al.montar("MOB_RATO_01_v01"); 
	Vista.dist=float(OS.get_environment("DIST")) if OS.get_environment("DIST") else 11.0; Vista.travar=[Vista.p3(o+Vector2(66,-6),1.0),Vista.dist,44.0]
	for i in 14: await get_tree().process_frame
	var H:Dictionary=Fx.dados().habilidades; var ef:=OS.get_environment("EFEITOS").split(" ",false); var L:Array=Array(ef) if ef.size() else (Array(OS.get_environment("LISTA").split(" ",false)) if OS.get_environment("LISTA") else H.keys())
	var sks:={}; for c in Dados.obter("classes").classes: for sp in c.specializations: for s in sp.skills: sks[s.id]=s
	var pt:=OS.get_environment("PARTE").split("/"); var tp:Array=Array((OS.get_environment("TEMPOS") if OS.get_environment("TEMPOS") else "0.12 0.42 1.0").split_floats(" "))
	for k in L.size():
		if pt.size()==2 and k%int(pt[1])!=int(pt[0]): continue
		if ef.size(): Fx.tocar(L[k],Vista.p3(o+Vector2(66,0)),{"dir":Vector3(1,0,0),"para":Vista.p3(al.position)})
		else: EfeitoFx.habilidade(jogo.monstros.lugar,sks.get(L[k],{"id":L[k]}),jogo.heroi,al,al.position)
		var t:=0.0
		for j in tp.size():
			while t<tp[j]: await get_tree().process_frame; t+=get_process_delta_time()
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(S+"/%03d_%d_%s.jpg"%[k,j,L[k]],.9)
		for n in get_tree().get_nodes_in_group("vfx"): n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
