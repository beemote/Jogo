extends Node
# FOTOS DO MUNDO 3D (sem servidor): testes/rodar.sh vista_foto   ·  LUGARES="x,y,giro,inclina,dist,hora;…"  SAIDA=pasta
func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_SEM_CARREGANDO","1")
	var L := OS.get_environment("LUGARES"); if L=="": L="36480,100500,0,46,13,12"
	var S := OS.get_environment("SAIDA"); if S=="": S=OS.get_user_data_dir()
	var jogo := Jogo.new(); add_child(jogo); var t0:=Time.get_ticks_msec(); var n:=0
	var p0:=L.split(";")[0].split(",")
	jogo.iniciar({"cid": Boneco.do_heroi(OS.get_environment("CLASSE") if OS.has_environment("CLASSE") else "mage"), "x": float(p0[0]), "y": float(p0[1])})
	if OS.get_environment("SEM_NOMES")!="": Dados.obter("mundo3d")["personagens"]["nomes"]=0
	print("montou em ",Time.get_ticks_msec()-t0," ms")
	if OS.get_environment("BICHOS")!="":   # BICHOS="id:anim:dx:dy:giro,…" → criaturas em volta do primeiro lugar (metros)
		for q in OS.get_environment("BICHOS").split(","):
			var b:=q.split(":"); var a3:=Ator3D.new(); Vista.raiz.add_child(a3)
			if a3.montar(b[0]): a3.position=Vista.p3(Vector2(float(p0[0]),float(p0[1]))+Vector2(float(b[2]),float(b[3]))*Vista.T); a3.virar(deg_to_rad(float(b[4])),0,true); a3.tocar(b[1])
			if b.size()>5:   # sexto campo: quem vai montado
				var c3:=Ator3D.new(); Vista.raiz.add_child(c3); c3.montar(b[5]); c3.tocar("montado"); await get_tree().process_frame; c3.position=a3.sela()-Vector3(0,.50*c3.alt/1.6,0); c3.virar(deg_to_rad(float(b[4])),0,true)
	for l in L.split(";"):
		var p:=l.split(","); jogo.heroi.por_em(Vector2(float(p[0]),float(p[1]))); jogo.mundo.centro=jogo.heroi.position; t0=Time.get_ticks_msec(); jogo.mundo.atualizar(true)
		Vista.giro=float(p[2]); Vista.inclina=float(p[3]); Vista.dist=float(p[4]); Vista.cortar(); jogo.clima.hora_fixa=float(p[5]); jogo.hud.visible=p.size()>6; jogo._hud.visible=p.size()>6
		var t1:=Time.get_ticks_msec()-t0
		for i in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(S+"/v%d.jpg"%n,.88)
		print("v%d: pedaços %d ms · chamadas %d · triângulos %d · fps %.0f · atores %d"%[n,t1,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.TIME_FPS),Vista.atores.size()]); n+=1
	get_tree().quit()
