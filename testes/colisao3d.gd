extends Node
# COLISÃO PELA FORMA: no mapa de verdade, o herói anda reto contra prédios, árvores, pedras e cercas da vila e NÃO pode atravessar; e sai sozinho se aparecer dentro de uma peça.
var ok := 0; var ruim := 0
func conf(n: String, c: bool, x = "") -> void:
	if c: ok += 1
	else: ruim += 1
	print(("ok   " if c else "FALHOU ") + n, "  ", x)
func _ready() -> void:
	var m := Mundo.new(); add_child(m); var c := Vector2(36480, 100500); m.centro = c
	for i in 200: await get_tree().physics_frame
	var h := Heroi.new(); m.objetos.add_child(h); h.vestir("CLS_GUERREIRO"); h.set_physics_process(false)
	var P: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pegadas.json"))
	var testadas := 0; var furou := []; var sem := 0
	for o in m.objetos_perto(c, 1400, func(o): return P.has(o.get_meta("peca"))):
		var no: Node2D = o[1]; var corpo := no.get_node_or_null("Forma") as StaticBody2D
		if corpo == null: sem += 1; continue
		var k: int = corpo.get_shape_owners()[0]; var alvo := corpo.global_position + corpo.shape_owner_get_transform(k).origin
		var f := corpo.shape_owner_get_shape(k, 0); var raio: float = f.radius if f is CircleShape2D else (f as RectangleShape2D).size.length() / 2
		if testadas >= 220: break
		testadas += 1
		for dir in [Vector2.LEFT, Vector2.DOWN]:
			h.position = alvo + dir * (raio + 30) + Vector2(0, 5); var q := h._preso(h.position)
			if q: continue
			for i in ceili((raio * 2 + 60) / 8.0): h.move_and_collide(-dir * 8.0)
			if (h.pos() - alvo).dot(dir) < 0: furou.append(no.get_meta("peca"))
	conf("peças da vila com forma", sem == 0 and testadas > 60, "%d testadas, %d sem corpo" % [testadas, sem]); conf("o herói não atravessa nenhuma", furou.is_empty(), furou.slice(0, 12))
	var presos := 0; var n := 0
	for o in m.objetos_perto(c, 1200, func(o): return o.has_node("Forma")).slice(0, 80):
		var corpo: StaticBody2D = o[1].get_node("Forma"); h.position = corpo.global_position + corpo.shape_owner_get_transform(corpo.get_shape_owners()[0]).origin + Vector2(0, 5)
		h._t_encalhe = 0; h._desencalhar(0.1); n += 1
		if h._preso(h.position): presos += 1
	conf("quem aparece dentro de uma peça sai sozinho", presos == 0, "%d de %d presos" % [presos, n])
	var s := m.objetos_perto(c, 1400, func(o): return o.has_node("Forma"))[0][1] as Node2D
	m.mostrar_objeto(s, false); conf("ponto colhido some com a colisão", s.get_node("Forma").collision_layer == 0); m.mostrar_objeto(s, true); conf("e volta com ela", s.get_node("Forma").collision_layer == Mundo.CAMADA_MAPA)
	print("%d ok, %d falharam" % [ok, ruim]); get_tree().quit(ruim)
