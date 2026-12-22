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
	for q in n:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true


func _foto(nome: String) -> void:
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
