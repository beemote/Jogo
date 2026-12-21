extends Node
## Deixa dois bots duelando (modo demonstração e contra o computador) em
## velocidade 4x e confere que nada quebra. Uso: godot --headless --path cataclismo res://testes/estresse.tscn

func _ready() -> void:
	var j = load("res://principal.tscn").instantiate()
	add_child(j)
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 60
	await get_tree().create_timer(60.0 * 4.0).timeout   # 60 s de demo
	j.iniciar(true)
	j.modo_cpu = true
	await get_tree().create_timer(90.0 * 4.0).timeout   # 90 s de partida
	print("estado=", j.estado, " placar=", j.placar, " rodada=", j.rodada, " detritos=", j.ter.dp.size())
	print("TUDO OK")
	get_tree().quit()
