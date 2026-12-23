extends Node
## Carrega todos os scripts, inclusive os que o jogo só abre depois.
var P
func _ready() -> void: for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd"): load("res://scripts/" + f)
