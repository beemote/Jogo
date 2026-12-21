extends Node
## Tira fotos do jogo: menu, arena e cada magia gigante em ação.
## Uso: xvfb-run godot --path cataclismo --resolution 1600x900 res://testes/fotos.tscn
## Pasta das fotos: variável DEST (padrão user://fotos).

var j
var dest := ""

func _ready() -> void:
	dest = OS.get_environment("DEST")
	if dest == "":
		dest = ProjectSettings.globalize_path("user://fotos")
	DirAccess.make_dir_recursive_absolute(dest)
	j = load("res://principal.tscn").instantiate()
	add_child(j)
	_roteiro()

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dest + "/" + nome + ".png")
	print("FOTO ", nome)

func _roteiro() -> void:
	await _espera(3.0)
	await _foto("01_menu")
	j.teste_imortal = true
	j.teste_sem_bot = true
	j.iniciar(false)
	await _espera(2.5)
	await _foto("02_arena")
	j.lancar(0, 0)                      # meteoro
	await _espera(0.75)
	await _foto("03_meteoro_caindo")
	await _espera(0.35)
	await _foto("04_meteoro_impacto")
	await _espera(1.2)
	j.lancar(1, 1)                      # buraco negro
	await _espera(1.6)
	await _foto("05_buraco_negro")
	await _espera(2.8)
	j.lancar(0, 2)                      # tsunami de lava
	await _espera(1.3)
	await _foto("06_tsunami_lava")
	await _espera(2.0)
	j.lancar(1, 3)                      # raio rachador
	await _espera(0.73)
	await _foto("07_raio_rachador")
	await _espera(1.0)
	j.lancar(0, 4)                      # chuva de bigornas
	await _espera(0.9)
	await _foto("08_chuva_bigornas")
	await _espera(2.0)
	j.lancar(1, 5)                      # gravidade invertida
	await _espera(0.45)
	await _foto("09_gravidade_invertida")
	await _espera(3.0)
	j.lancar(0, 0)
	j.lancar(1, 1)
	await _espera(2.5)
	await _foto("10_mundo_destruido")
	j.teste_imortal = false
	j.magos[1].hp = 0.0
	j._matar(1)
	j.placar = [2, 0]
	await _espera(4.0)
	await _foto("11_fim_partida")
	print("TUDO OK")
	get_tree().quit()
