extends Node
# QUANTO PESA: tempo para montar cada pedaço do mapa 3D (é o que engasga ao andar) e quantas chamadas de desenho/triângulos por quadro.
# testes/foto3d.sh peso_foto
func _ready()->void:
	await get_tree().process_frame
	OS.set_environment("ELY_SEM_CARREGANDO","1"); var jogo:=Jogo.new(); add_child(jogo); jogo.iniciar({"cid":Boneco.do_heroi("mage"),"x":36480.0,"y":100500.0}); jogo.clima.hora_fixa=12.0
	for i in 5: await get_tree().process_frame
	var W:Dictionary=Dados.obter("world").net.towns; var n:=0
	for k in W:
		if n>=5: break
		n+=1; var p:=Vector2(float(W[k][0]),float(W[k][1]))*32; jogo.heroi.por_em(p); jogo.mundo.centro=p; jogo.mundo._fila.clear(); for q in jogo.mundo._pedacos.keys(): jogo.mundo._desmontar(q)
		var r:=jogo.mundo.por_quadro; jogo.mundo.atualizar(false); var L:=[]; var T3:=0.0
		while jogo.mundo._fila.size():
			var a:=Time.get_ticks_usec(); var c:String=jogo.mundo._fila[0]; jogo.mundo._montar(jogo.mundo._fila.pop_front()); L.append((Time.get_ticks_usec()-a)/1000.0)
		L.sort(); Vista.cortar()
		for i in 5: await get_tree().process_frame
		var a2:=Time.get_ticks_usec(); for i in 30: await get_tree().process_frame
		print("%s: pedaço médio %.0f ms, pior %.0f ms (de %d) · desenhos %d · triângulos %d mil · nós 3D %d · quadro %.0f ms"%[k,L.reduce(func(x,y): return x+y)/L.size(),L[-1],L.size(),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000,Vista.raiz.get_child_count(),(Time.get_ticks_usec()-a2)/30000.0])
	get_tree().quit()
