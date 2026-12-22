extends Node
## Joga usando só toques na tela e tira fotos. Uso: TOQUE=1 LEVE=1 DEST=pasta godot ... res://testes/toque.tscn

var j


func _dedo(i: int, p: Vector2, ap: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = i
	ev.position = p
	ev.pressed = ap
	get_viewport().push_input(ev, true)


func _arrasta(i: int, p: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = i
	ev.position = p
	ev.relative = rel
	get_viewport().push_input(ev, true)


func _espera(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for q in ceili(n * Engine.physics_ticks_per_second / 60.0):   # n em sessenta avos de segundo
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("DEST") + "/" + nome + ".png")


func _ok(nome: String, v: bool) -> void:
	print("TOQUE ", "ok   " if v else "ERRO ", nome)


func _ready() -> void:
	j = load("res://principal.tscn").instantiate()
	add_child(j)
	j.teste_sem_bot = true
	await _espera(5)
	await _foto("t1_menu")
	var tq: Toque = j.toque
	_dedo(0, tq._opcoes()[0][0].get_center(), true)
	_dedo(0, Vector2.ZERO, false)
	_ok("botão do menu começa a luta", j.estado == "luta")
	await _espera(40)
	var m: Mago = j.magos[0]
	var dv: Vector3 = j.magos[1].global_position - m.global_position
	_ok("mira automática vira para o rival", j.travado[0] and absf(angle_difference(m.yaw, atan2(-dv.x, -dv.z))) < 0.05)
	m.mag = 1
	m.global_position = Vector3(12, j.cons.altura(12, 36) + 0.5, 36)
	j.magos[1].global_position = Vector3(8, j.cons.altura(8, 2) + 0.5, 2)
	await _espera(60)
	_ok("rival dentro da área marcada", j.na_mira[0])
	await _foto("t5_mira_auto")
	m.global_position = m.spawn
	m.mag = 0
	await _espera(30)
	_dedo(5, tq._botoes().travar[0], true)
	_dedo(5, Vector2.ZERO, false)
	_ok("botão solta a mira", not j.travado[0])
	var z0: float = j.zoom[0]
	_dedo(5, Vector2(1000, 200), true)
	_dedo(6, Vector2(1200, 200), true)
	_arrasta(6, Vector2(1080, 200), Vector2(-120, 0))
	_dedo(6, Vector2.ZERO, false)
	_dedo(5, Vector2.ZERO, false)
	_ok("pinça afasta (%.1f para %.1f)" % [z0, j.zoom[0]], j.zoom[0] > z0 + 2.0)
	_dedo(5, tq._botoes().menos[0], true)
	await _espera(60)
	_dedo(5, Vector2.ZERO, false)
	await _espera(40)
	_ok("botão − afasta até %.1f, câmera a %.1f m" % [j.zoom[0], m.olho.global_position.distance_to(m.global_position)], j.zoom[0] > 24.0)
	await _foto("t6_zoom_longe")
	j.zoom[0] = 10.0
	var p0 := m.global_position
	_dedo(0, Vector2(250, 600), true)
	_arrasta(0, Vector2(250, 480), Vector2(0, -120))
	var y0 := m.yaw
	_dedo(1, Vector2(1100, 400), true)
	_arrasta(1, Vector2(1200, 400), Vector2(100, 0))
	await _espera(40)
	_ok("alavanca anda para a frente (%.1f m)" % p0.distance_to(m.global_position), p0.distance_to(m.global_position) > 3.0)
	_ok("arrastar gira a câmera junto com o andar", m.yaw < y0 - 0.2)
	_arrasta(1, Vector2(1100, 400), Vector2(-100, 0))
	_dedo(2, tq._botoes().pular[0], true)
	await _espera(8)
	_ok("pular", not m.is_on_floor() and m.velocity.y > 0.0)
	_dedo(2, Vector2.ZERO, false)
	_dedo(0, Vector2.ZERO, false)
	await _espera(60)
	_ok("soltar a alavanca para", Vector2(m.velocity.x, m.velocity.z).length() < 0.2)
	j.trocar_trava(0)
	_dedo(3, j.telas[0][4].caixa(4).get_center(), true)
	_dedo(3, Vector2.ZERO, false)
	_ok("tocar escolhe a magia sem lançar", m.mag == 4 and m.conjurando < 0)
	_dedo(3, tq._botoes().lancar[0], true)
	_dedo(3, Vector2.ZERO, false)
	_ok("botão grande lança", m.conjurando == 4)
	await _espera(95)
	await _foto("t2_meteoro")
	await _espera(75)
	await _foto("t3_impacto")
	# as 9 magias com a mira automática contra um rival andando de lado
	j.travado[0] = true
	var rv: Mago = j.magos[1]
	for k in 9:
		j.iniciar(false)   # vilarejo novo para cada magia
		m = j.magos[0]
		rv = j.magos[1]
		m.global_position = Vector3(0, j.cons.altura(0, 36) + 1.0, 36)
		rv.global_position = Vector3(-6, j.cons.altura(-6, 4) + 1.0, 4)
		m.velocity = Vector3.ZERO
		rv.velocity = Vector3.ZERO
		m.congelado = 0.0
		rv.congelado = 0.0
		m.conjurando = -1
		m.mana = 100.0
		m.recargas[k] = 0.0
		m.mag = k
		rv.yaw = 0.0
		rv.vivo = true
		if k == 0:   # campo aberto (com casa no caminho ela explode na casa)
			for a in 24:
				var de := Vector2.from_angle(a * TAU / 24.0) * 50.0
				var ate := de + de.orthogonal().normalized() * 24.0
				var p := Vector3(de.x, j.cons.altura(de.x, de.y) + 1.8, de.y)
				var q := Vector3(ate.x, j.cons.altura(ate.x, ate.y) + 1.0, ate.y)
				if not j.feiticos._raio_bate(p, q, m) and not j.feiticos._raio_bate(p, q + Vector3(7, 0.5, 0), m):
					m.global_position = p
					rv.global_position = q
					break
		for q in 15:
			rv.entrada.mover = Vector2(1, 0)
			await _espera(2)
		var alvo: Vector3 = j.alvos[0]
		_dedo(3, tq._botoes().lancar[0], true)
		_dedo(3, Vector2.ZERO, false)
		var conj := m.conjurando
		var pior := 100.0
		for q in 100:
			rv.entrada.mover = Vector2(1, 0)
			await _espera(2)
			pior = minf(pior, rv.hp)
		if pior >= 95.0:
			print("TOQUE info alvo ", alvo, " rival ", rv.global_position, " vivo ", rv.vivo, " conj ", conj, " vida jade ", m.hp)
		_ok("%s acerta rival andando (vida %d)" % [Mago.MAGIAS[k].nome, pior], pior < 95.0)
		j.placar = [0, 0]
		for a in j.feiticos.ativos:
			if a.has("no") and is_instance_valid(a.no):
				a.no.queue_free()
		j.feiticos.ativos.clear()
	rv.entrada.mover = Vector2.ZERO
	if j.estado != "luta":
		j.iniciar(false)
	m = j.magos[0]
	_dedo(4, tq._botoes().sair[0], true)
	_dedo(4, Vector2.ZERO, false)
	_ok("um toque no X não sai", j.estado == "luta")
	_dedo(4, tq._botoes().sair[0], true)
	_dedo(4, Vector2.ZERO, false)
	_ok("dois toques voltam ao menu", j.estado == "menu")
	await _espera(5)
	j.iniciar(false)
	j.placar = [2, 0]
	j.nocaute(j.magos[1], j.magos[0])
	await _espera(5)
	await _foto("t4_fim")
	_dedo(0, tq._opcoes()[0][0].get_center(), true)
	_ok("revanche", j.estado == "luta" and j.placar == [0, 0])
	print("TOQUE FIM")
	get_tree().quit()
