extends "res://testes/toque.gd"
## Treino sozinho, só com toques: as 9 magias seguidas, sem rival, e reconstruir.

func _ready() -> void:
	j = load("res://principal.tscn").instantiate()
	add_child(j)
	await _espera(5)
	await _foto("s1_menu")
	var tq: Toque = j.toque
	_dedo(0, tq._opcoes()[1][0].get_center(), true)
	_dedo(0, Vector2.ZERO, false)
	_ok("botão TREINO SOZINHO abre o treino", j.estado == "luta" and j.solo)
	await _espera(40)
	var m: Mago = j.magos[0]
	var y0 := m.yaw
	_dedo(1, Vector2(1100, 350), true)
	_arrasta(1, Vector2(1150, 350), Vector2(50, 0))
	_dedo(1, Vector2.ZERO, false)
	_ok("câmera livre", m.yaw < y0 - 0.1)
	m.yaw = y0
	var longe: float = j.alvos[0].distance_to(m.global_position)
	_ok("mira cai longe do mago (%.0f m)" % longe, longe > 15.0)
	var n: int = j.corpos.size()
	for k in 9:
		m.mag = k
		await _espera(40)
		_dedo(3, tq._botoes().lancar[0], true)
		_dedo(3, Vector2.ZERO, false)
		_ok("lança %s logo em seguida" % Mago.MAGIAS[k].nome, m.conjurando == k)
		await _espera(70)
		if k == 4:
			await _foto("s2_treino")
	await _espera(700)
	_ok("sem rival, sem dano, sem placar", m.hp == 100.0 and not j.magos[1].vivo and not j.magos[1].visible and j.placar == [0, 0] and j.estado == "luta")
	_dedo(5, tq._botoes().travar[0], true)
	_dedo(5, Vector2.ZERO, false)
	await _espera(10)
	var pecas := 0
	for p in j.predios:
		pecas += p.cel.size()
	_ok("reconstruir devolve o vilarejo e continua no treino (%d corpos)" % j.corpos.size(), j.solo and j.corpos.size() >= n - 5 and pecas > 1000)
	j.voltar_menu()
	j.iniciar(false)
	await _espera(30)
	_ok("depois do treino, a luta normal tem rival", not j.solo and j.magos[1].vivo and j.magos[1].visible and j.magos[1].bot)
	print("TOQUE FIM")
	get_tree().quit()
