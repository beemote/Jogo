extends Node
## Lança as 9 magias sem parar e mede o custo de cada quadro (sem tela).
## Uso: godot --headless --fixed-fps 60 --path cataclismo res://testes/estresse.tscn -- semente

func _ready() -> void:
	var j = load("res://principal.tscn").instantiate()
	add_child(j)
	j.teste_sem_bot = true
	j.iniciar(false)
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]) if args.size() > 0 else 1)
	for m in j.magos:
		m.hp = 1.0e9
	var tempos := []
	var pior := {}
	var ordem := range(9)
	ordem.shuffle()
	var total: int = j.corpos.size()
	for v in 18:
		var k: int = ordem[v % 9]
		var m = j.magos[v % 2]
		m.mana = 100.0
		m.recargas[k] = 0.0
		m.conjurando = -1
		m.congelado = 0.0
		var a := randf() * TAU
		var r := randf() * 32.0
		m.tentar_lancar(k, Vector3(cos(a) * r, j.cons.altura(cos(a) * r, sin(a) * r) + 1.0, sin(a) * r))
		for q in 150:
			var t := Time.get_ticks_usec()
			await get_tree().physics_frame
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			tempos.append(ms)
			if ms > pior.get(k, 0.0):
				pior[k] = ms
	var soltos: int = j.corpos.filter(func(b): return is_instance_valid(b) and not b.freeze).size()
	tempos.sort()
	print("QUADROS %d  mediana %.1f ms  p95 %.1f  p99 %.1f  pior %.1f" % [tempos.size(), tempos[tempos.size() / 2], tempos[int(tempos.size() * 0.95)], tempos[int(tempos.size() * 0.99)], tempos[-1]])
	for k in pior:
		print("  pior de %s: %.1f ms" % [Mago.MAGIAS[k].nome, pior[k]])
	print("corpos no início %d, agora %d, soltos %d, queimando %d" % [total, j.corpos.size(), soltos, j.feiticos.queimando.size()])
	for m in j.magos:
		if not m.global_position.is_finite() or m.global_position.y < j.cons.altura(m.global_position.x, m.global_position.z) - 2.0:
			print("ERRO: mago embaixo do chão ", m.global_position)
	print("ESTRESSE OK")
	get_tree().quit()
