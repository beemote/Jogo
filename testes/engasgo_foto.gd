extends Node
# ANDAR SEM ENGASGAR: atravessa o mapa correndo e mede o pior tempo que o mundo gasta num quadro.   testes/foto3d.sh engasgo_foto
func _ready()->void:
	await get_tree().process_frame
	OS.set_environment("ELY_SEM_CARREGANDO","1"); var jogo:=Jogo.new(); add_child(jogo); jogo.iniciar({"cid":Boneco.do_heroi("mage"),"x":36480.0,"y":100500.0}); jogo.clima.hora_fixa=12.0
	for i in 5: await get_tree().process_frame
	jogo.mundo.set_process(false); var L:=[]; var n:=0
	for i in 160:
		var p:=Vector2(36480-i*90.0,100500-i*60.0); jogo.heroi.por_em(p); jogo.mundo.centro=p; var a:=Time.get_ticks_usec(); jogo.mundo._process(.016); L.append((Time.get_ticks_usec()-a)/1000.0); OS.delay_msec(12)
		if i%16==0: await get_tree().process_frame
	L.sort(); print("engasgo: metade abaixo de %.1f ms · 95%% abaixo de %.1f ms · pior %.1f ms · na fila %d · pedaços %d"%[L[80],L[152],L[-1],jogo.mundo._fila.size(),jogo.mundo._pedacos.size()]); get_tree().quit()
