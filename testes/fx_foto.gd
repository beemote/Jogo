extends Node
# FOTOS DOS EFEITOS 3D: todas as receitas de dados/efeitos3d.json, 12 por foto. SAIDA=pasta testes/foto3d.sh fx_foto · PARTE=0/3 roda só um terço
func _ready()->void:
	await get_tree().process_frame
	var S:=OS.get_environment("SAIDA"); var jogo:=Jogo.new(); add_child(jogo); var o:=Vector2(78416,101500)
	jogo.iniciar({"cid":Boneco.do_heroi("mage"),"x":o.x,"y":o.y}); jogo.hud.visible=false; jogo._hud.visible=false; jogo.clima.hora_fixa=12.0
	for i in 12: await get_tree().process_frame
	Vista.dist=17; var R:Array=Dados.obter("efeitos3d").regras; var pt:=OS.get_environment("PARTE").split("/"); var ini:=0; var fim:=ceili(R.size()/12.0)
	if pt.size()==2: ini=int(pt[0])*ceili(fim/float(pt[1])); fim=mini(fim,ini+ceili(ceili(R.size()/12.0)/float(pt[1])))
	for f in range(ini,fim):
		for i in 12:
			if f*12+i>=R.size(): break
			var r:Dictionary=R[f*12+i][1]; var p:=o+Vector2((i%4-1.5)*5.2,(i/4-1.0)*5.0)*32.0
			if r.tipo=="projetil": Efeito3D.voar(r,p-Vector2(80,0),p+Vector2(60,0),1.0,1.6,func(_q): pass)
			else: Efeito3D.tocar(r,p,1.0,1.2)
		Engine.time_scale=1.0; var t:=0.0
		while t<.42: await get_tree().process_frame; t+=minf(get_process_delta_time(),.14)
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(S+"/v%d.jpg"%f,.9)
		for i in 14: await get_tree().process_frame
	get_tree().quit()
