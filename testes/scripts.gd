extends Node
# CONFERE OS SCRIPTS (sem tela, poucos segundos): carrega todos os .gd do projeto (com os autoloads) e diz quais não compilam.
# Rodar antes dos testes longos: testes/rodar.sh scripts

func _ready() -> void:
	var ruins := []
	var n := 0
	for pasta in ["res://comum", "res://cliente", "res://servidor", "res://testes"]:
		for f in _todos(pasta):
			n += 1
			var s = load(f)
			if s == null or not (s as Script).can_instantiate():
				ruins.append(f)
	for f in ruins:
		print("FALHA ", f)
	print("\n%d/%d conferências OK" % [n - ruins.size(), n])
	get_tree().quit(1 if ruins.size() else 0)

func _todos(p: String) -> Array:
	var out := []
	for d in DirAccess.get_directories_at(p):
		out.append_array(_todos(p.path_join(d)))
	for f in DirAccess.get_files_at(p):
		if f.ends_with(".gd"):
			out.append(p.path_join(f))
	return out
