extends Node
# FOTOS DAS JANELAS NO JOGO 3D: TELAS="hud;mapa;bestiario;mochila;personagem;veiculos" [CELULAR=1] SAIDA=pasta testes/foto3d.sh telas_foto 1280x720
func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_SEM_CARREGANDO", "1")
	Controles.toque = OS.has_environment("CELULAR")
	var S := OS.get_environment("SAIDA")
	var ch := {"classId": "ini_mago", "level": 1}
	ItensServidor.kit_inicial(ch)
	Regras.por(Dados.tabelas, ch.inventory, "ITM_POCAO_VIDA_P_v01", 5)
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_mago"), "x": 36480, "y": 100480, "classe": "ini_mago", "nome": "Teste", "faccao": "aerith", "itens": ItensServidor.foto(ch), "nivel": 1, "barra": Hab.barra(Dados.tabelas, {"classId": "ini_mago", "level": 1})})
	jogo.clima.hora_fixa = 12.0
	jogo.hud.atualizar({"hp": 100, "max": 100, "mana": 180, "maxM": 180, "xp": 300, "xpProx": 1050})
	var n := 0
	for t in OS.get_environment("TELAS").split(";"):
		if t == "sala":
			jogo.entrar({"room": "taverna", "label": "Taverna"})
		elif t != "hud":
			jogo.abrir_janela(t)
		var fim := Time.get_ticks_msec() + (7000 if t == "bestiario" else 3000)
		while Time.get_ticks_msec() < fim:
			await get_tree().process_frame
		while is_instance_valid(jogo.janela) and jogo.janela is LivroBestiario and jogo.janela._anim != null:
			await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(S + "/v%d.jpg" % n, 0.9)
		n += 1
		if OS.has_environment("DIZ"):
			for k in Retrato3D._fotos:
				print(k, " ", Retrato3D._fotos[k].get_image().get_used_rect())
		if is_instance_valid(jogo.janela):
			jogo.janela.fechar()
			jogo.janela = null
		await get_tree().process_frame
	get_tree().quit()
