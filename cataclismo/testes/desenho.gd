extends Node
## Conta o que a placa de vídeo desenha por quadro. Uso igual ao fotos.tscn (LEVE=1 testa o modo celular).

func _ready() -> void:
	var j = load("res://principal.tscn").instantiate()
	add_child(j)
	j.teste_sem_bot = true
	for q in 30:
		await get_tree().physics_frame
	j.iniciar(false)
	for q in 60:
		await get_tree().physics_frame
	for y in 4:
		j.magos[0].yaw = y * PI / 2
		for q in 4:
			await RenderingServer.frame_post_draw
		var vp: SubViewport = j.telas[0][2]
		var r := vp.get_viewport_rid()
		var l := []
		for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			for i in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
				l.append(RenderingServer.viewport_get_render_info(r, t, i))
		print("DESENHO lado %d: tela %d chamadas %d triângulos | sombra %d chamadas %d triângulos" % [y, l[0], l[1], l[2], l[3]])
	# em plena destruição: tornado no meio do vilarejo
	j.magos[0].yaw = 0.0
	j.feiticos.lancar(j.magos[0], 6, Vector3(-6, 0, 16))
	RenderingServer.render_loop_enabled = false
	for q in 4 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	for q in 4:
		await RenderingServer.frame_post_draw
	var rv: RID = j.telas[0][2].get_viewport_rid()
	print("DESENHO tornado: %d chamadas %d triângulos | sombra %d triângulos" % [
		RenderingServer.viewport_get_render_info(rv, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(rv, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_render_info(rv, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
