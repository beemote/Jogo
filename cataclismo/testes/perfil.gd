extends Node
## Mede quanto custa cada parte no processador: física do motor x código de cada script.
## Uso: LEVE=1 godot --headless --fixed-fps 60 --path . res://testes/perfil.tscn

func _ready() -> void:
	var j = load("res://principal.tscn").instantiate()
	add_child(j)
	j.teste_sem_bot = true
	j.iniciar(false)
	seed(3)
	for q in 20:
		await get_tree().physics_frame
	var m = j.magos[0]
	for k in range(-1, 9):
		if k >= 0:
			j.magos[0].hp = 1e9
			j.magos[1].hp = 1e9
			m.mana = 100.0
			m.recargas[k] = 0.0
			m.conjurando = -1
			m.tentar_lancar(k, Vector3([-14, 10, -6, 16, -26, -28, 28, 1, 4][k], 1, [-8, -16, 16, 8, 14, -18, -6, -1, 0][k]))
		var tot := 0.0
		var fis := 0.0
		var pior := 0.0
		var n := int(4.0 * Engine.physics_ticks_per_second)
		for q in n:
			var t := Time.get_ticks_usec()
			await get_tree().physics_frame
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			tot += ms
			pior = maxf(pior, ms)
			fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var soltos: int = j.corpos.filter(func(b): return is_instance_valid(b) and not b.freeze).size()
		var acord: int = j.corpos.filter(func(b): return is_instance_valid(b) and not b.freeze and not b.sleeping).size()
		print("PERFIL %-22s média %.1f ms  pior %.1f  por segundo de jogo %.0f ms | soltos %d acordados %d pares %d" % [
			"parado" if k < 0 else Mago.MAGIAS[k].nome, tot / n, pior, tot / 4.0, soltos, acord, Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)])
	# custo dos laços de código, um por um
	for alvo in [j, j.feiticos, j.agua, m, j.magos[1]]:
		var t := Time.get_ticks_usec()
		for q in 60:
			alvo._physics_process(1.0 / 60.0)
		print("PERFIL código %s: %.2f ms por passo" % [alvo.get_script().resource_path.get_file(), (Time.get_ticks_usec() - t) / 60000.0])
	get_tree().quit()
