extends Node
# PONTO DE ENTRADA: o MESMO projeto vira o jogo ou o servidor.
#   jogo:     godot --path .
#   servidor: godot --headless --path . -- --servidor [--porta=8080]
# (o que vem depois de "--" são os argumentos do Elyndra)

func _ready() -> void:
	var cena := "res://servidor/servidor.tscn" if "--servidor" in OS.get_cmdline_user_args() else "res://cliente/principal.tscn"
	get_tree().change_scene_to_file.call_deferred(cena)
