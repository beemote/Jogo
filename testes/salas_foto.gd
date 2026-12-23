extends Node
# FOTOS DAS SALAS EM 3D: LUGARES="ferraria;taverna;…" SAIDA=pasta testes/foto3d.sh salas_foto
func _ready()->void:
	await get_tree().process_frame
	OS.set_environment("ELY_SEM_CARREGANDO","1"); var S:=OS.get_environment("SAIDA"); var jogo:=Jogo.new(); add_child(jogo)
	jogo.iniciar({"cid":Boneco.do_heroi("mage"),"x":36480.0,"y":100500.0}); jogo.hud.visible=false; jogo._hud.visible=false; jogo.clima.hora_fixa=12.0; var n:=0
	for k in OS.get_environment("LUGARES").split(";"):
		jogo.entrar({"room":k,"label":k,"x":36480,"y":100500},""); 
		for i in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(S+"/v%d.jpg"%n,.88); n+=1; jogo.sair()
	get_tree().quit()
