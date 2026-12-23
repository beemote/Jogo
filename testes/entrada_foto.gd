extends Node
# FOTOS DA TELA DE ENTRADA (sem servidor): conta, escolha de personagem e de classe.   SAIDA=pasta testes/foto3d.sh entrada_foto
func _ready() -> void:
	var saida := OS.get_environment("SAIDA")
	var e: Control = load("res://cliente/telas/entrada.gd").new()
	add_child(e)
	var n := 0
	await get_tree().create_timer(7.0).timeout   # as tentativas de conexão acabam antes
	for f in OS.get_environment("TELAS").split(";", false):
		var p := f.split(":")
		if p[0] == "login":
			e.login(p[1])
		elif p[0] == "criar":
			e.lado = p[1]
			e.criar_personagem(true, 0)
		elif e.has_method(p[0]):
			e.call(p[0])
		for i in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("%s/v%d.jpg" % [saida, n], 0.92)
		n += 1
	get_tree().quit()
