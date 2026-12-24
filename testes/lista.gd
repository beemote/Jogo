extends Node
# lista as habilidades e o desenho de cada uma: --roteiro=res://testes/lista.gd
var P
func _ready() -> void:
	for id in Dados.HAB:
		var h = Dados.HAB[id]
		print("%s|%s|%s|%s|%s|%s|%s" % [id, h.n, h.el, h.t, h.get("r",0), h.get("alc",0), Desenho.desenho(h)])
	get_tree().quit()
