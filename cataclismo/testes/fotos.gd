extends Node
## Tira fotos do jogo 3D: menu e cada magia gigante destruindo o vilarejo.
## Uso: xvfb-run godot --rendering-driver opengl3 --resolution 1600x900 --path cataclismo res://testes/fotos.tscn
## Pasta das fotos: variável DEST (padrão user://fotos). FOTOS=nome1,nome2 tira só algumas.

var j
var dest := ""
var so := []

func _ready() -> void:
	dest = OS.get_environment("DEST")
	if dest == "":
		dest = ProjectSettings.globalize_path("user://fotos")
	DirAccess.make_dir_recursive_absolute(dest)
	if OS.get_environment("FOTOS") != "":
		so = OS.get_environment("FOTOS").split(",")
	j = load("res://principal.tscn").instantiate()
	add_child(j)
	_roteiro()

## Espera em quadros de física (tempo de jogo, mesmo se a tela estiver lenta).
func _espera(s: float) -> void:
	RenderingServer.render_loop_enabled = false   # não desenha durante a espera: muito mais rápido
	for k in int(s * 60.0):
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true

func _foto(nome: String) -> void:
	if not _quer(nome):
		return
	for k in 2:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dest + "/" + nome + ".png")
	print("FOTO ", nome, "  t=", Time.get_ticks_msec())

func _por(m, pos: Vector2, olhar: Vector3) -> void:
	m.global_position = Vector3(pos.x, j.cons.altura(pos.x, pos.y) + 0.2, pos.y)
	m.velocity = Vector3.ZERO
	var d: Vector3 = olhar - m.global_position
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = -0.12

func _quer(nome: String) -> bool:
	return so.is_empty() or nome in so

func _magia(k: int, de: Vector2, alvo2: Vector2, fotos: Array) -> void:
	if not fotos.any(func(f): return _quer(f[1])):
		return
	# fotos: [[segundos depois do lançamento, nome], ...]
	var alvo := Vector3(alvo2.x, j.cons.altura(alvo2.x, alvo2.y) + 1.0, alvo2.y)
	_por(j.magos[0], de, alvo)
	_por(j.magos[1], alvo2 + Vector2(5, 5), j.magos[0].global_position)
	await _espera(0.3)
	j.magos[0].mana = 100.0
	j.magos[0].recargas[k] = 0.0
	j.magos[0].mag = k
	j.magos[0].tentar_lancar(k, alvo)
	var t := 0.0
	for f in fotos:
		await _espera(f[0] - t)
		t = f[0]
		if _quer(f[1]):
			await _foto(f[1])

func _roteiro() -> void:
	await _espera(4.0)
	if _quer("01_menu"):
		await _foto("01_menu")
	j.teste_sem_bot = true
	j.iniciar(false)
	for m in j.magos:
		m.hp = 100000.0
	await _espera(1.0)
	_por(j.magos[0], Vector2(-2, 34), Vector3(0, 4, 0))
	await _espera(1.0)
	if _quer("02_vilarejo"):
		await _foto("02_vilarejo")
	await _magia(0, Vector2(0, 28), Vector2(16, 8), [[0.85, "03_bola_de_fogo"], [1.8, "04_fogo_explosao"], [6.0, "05_fogo_incendio"]])
	await _magia(1, Vector2(4, 12), Vector2(-14, -8), [[1.6, "06_inverno_eterno"]])
	await _magia(3, Vector2(-14, 52), Vector2(-6, 16), [[0.95, "07_floresta_crescendo"], [2.2, "08_floresta"]])
	await _magia(4, Vector2(4, 32), Vector2(28, -6), [[1.7, "09_meteoro_caindo"], [2.75, "10_meteoro_impacto"]])
	if _quer("11_cratera"):
		await _espera(8.0)
		_por(j.magos[0], Vector2(12, 4), Vector3(28, -4, -6))
		await _espera(0.6)
		await _foto("11_cratera")
	await _magia(5, Vector2(6, 24), Vector2(10, -16), [[2.0, "12_buraco_negro"], [5.5, "13_buraco_negro_sugando"]])
	await _magia(6, Vector2(4, 36), Vector2(2, -6), [[2.5, "14_tornado"], [5.0, "15_tornado_levando"]])
	await _magia(7, Vector2(-30, 50), Vector2(-26, 14), [[1.75, "16_furia_do_ceu"]])
	await _magia(2, Vector2(2, 0), Vector2(4, -32), [[0.6, "17_sopro_do_tita"]])
	await _magia(8, Vector2(4, 46), Vector2(8, 0), [[1.6, "18_diluvio"], [3.4, "19_enchente"], [9.0, "20_alagado"]])
	_por(j.magos[0], Vector2(0, 40), Vector3(0, 2, 0))
	await _espera(2.0)
	if _quer("21_vilarejo_destruido"):
		await _foto("21_vilarejo_destruido")
	j.teste_sem_bot = false
	j.iniciar(true)
	await _espera(1.5)
	j.modo_local = true
	j._layout()
	await _espera(1.0)
	if _quer("22_tela_dividida"):
		await _foto("22_tela_dividida")
	print("TUDO OK")
	get_tree().quit()
