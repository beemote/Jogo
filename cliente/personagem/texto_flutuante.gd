extends RefCounted
class_name TextoFlutuante
# NÚMEROS QUE SOBEM (floatText do HTML, src/scenes/WorldScene.js): dano, "Errou", "+XP", "+item" — texto de 14 px com borda, sobe 26 px e
# some em 0,9 s, por cima de tudo.

static func mostrar(onde: Node, pos: Vector2, texto: String, cor: Color, tam := 14) -> void:
	if onde == null or not onde.is_inside_tree():
		return
	var n := Nome.criar(texto, tam, cor, 3.0)
	n.position = pos + Vector2(0, tam / 2.0)   # o HTML centraliza o texto no ponto
	n.z_index = 60
	onde.add_child(n)
	if onde is Node2D:
		Vista.flutuar(n, n.position, onde)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "position:y", n.position.y - 26, 0.9)
	tw.tween_property(n, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(n.queue_free)
