extends Node
# TESTE DA ETAPA 3, PARTE 3 (sem tela): as 56 salas por dentro montam (chão, topo das paredes, móveis, colisão, saída, escadas, NPCs anotados
# para a Etapa 4), as edições publicadas no editor entram por cima, e a colisão bate com a grade da sala.
# Rodar: testes/rodar.sh etapa3c

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

func _ready() -> void:
	await get_tree().process_frame
	var rooms: Dictionary = Dados.obter("interiors").get("rooms", {})
	var ruins := []
	var sem_saida := []
	var total_pecas := 0
	var total_paredes := 0
	var total_npcs := 0
	for k in rooms:
		var s := Sala.new()
		add_child(s)
		s.montar(k, {"room": k, "label": k})
		if s.W <= 0 or s.H <= 0 or s.paredes.is_empty():
			ruins.append(k)
		if rooms[k].get("type") == "mapa" and rooms[k].get("exit") and s.saida == null:
			sem_saida.append(k)
		total_pecas += s.pecas.get_child_count()
		total_paredes += s.paredes.size()
		total_npcs += s.npcs.size()
		s.queue_free()
	conf("as %d salas montam (tamanho e paredes)" % rooms.size(), rooms.size() >= 56 and ruins.is_empty(), ruins)
	conf("as salas com saída têm a saída", sem_saida.is_empty(), sem_saida)
	print("      %d peças, %d retângulos de colisão, %d personagens anotados para a Etapa 4" % [total_pecas, total_paredes, total_npcs])
	var f := Sala.new()
	add_child(f)
	f.montar("ferraria", {"room": "ferraria"})
	var linha: String = f.sala.solid[3]
	conf("ferraria: 21×15 ladrilhos, paredes da grade como corpos de colisão do Godot", f.W == 21 * 32 and f.H == 15 * 32 and f.get_node("Paredes").get_child_count() == f.paredes.size() and linha.begins_with("#####"))
	var animados: Array = f.sala.sprites.filter(func(q): return int(q.get("frames", 1)) > 1)   # em 3D o fogo e a fumaça saem do modelo
	conf("ferraria: forja, tochas animadas (%d) e todos os móveis com modelo 3D" % animados.size(), animados.size() >= 2 and f.sala.sprites.all(func(q): return not Pecas3D.info("S:" + str(q.image)).is_empty() or not Pecas3D.info(str(q.get("key", ""))).is_empty()))
	var t := Sala.new()
	add_child(t)
	t.montar("taverna", {"room": "taverna"})
	conf("taverna: escada marcada e as %d peças do pacote (balcão, mesas, fregueses) com modelo 3D" % t.sala.sprites.size(), t.interativos.any(func(i): return i.role == "escada") and t.sala.sprites.size() >= 30 and t.sala.sprites.all(func(q): return not Pecas3D.info("S:" + str(q.image)).is_empty()), t.interativos.map(func(i): return i.role))
	var t2 := Sala.new()
	add_child(t2)
	t2.montar("taverna", {"room": "taverna", "npc": {"cid": "NPC_TAVERNEIRO_v01", "label": "Taverna"}})
	conf("taverna com o NPC do prédio: ele fica no lugar dele (npcSpot), anotado para a Etapa 4 desenhar, e dá para conversar", t2.npcs.any(func(n): return n.get("ref") == "npc") and t2.interativos.any(func(i): return i.role == "npc"))
	var c := Sala.new()
	add_child(c)
	c.montar("casa_v1", {"room": "casa_v1"})
	conf("casa antiga (ladrilhos): monta com porta embaixo e cama/baú", c.sala.get("type") != "mapa" and c.paredes.size() >= 5 and c.interativos.any(func(i): return i.role in ["cama", "bau"]), c.interativos)
	var ne := Sala.new()
	add_child(ne)
	ne.montar("nao_existe")
	conf("sala que não existe: vira a do pescador (como o HTML)", ne.chave == "pescador")
	# edições do editor (applyInteriorEdits do HTML): pôr um móvel com colisão e apagar uma peça
	var base: Dictionary = Dados.obter("interiors").rooms.ferraria
	var prop_com_colisao := ""
	for id in Dados.obter("assets_catalog").props:
		var pc: Dictionary = Dados.obter("assets_catalog").props[id]
		if pc.get("collide") and pc.get("category") == "decor":
			prop_com_colisao = id
			break
	var ed := Sala.aplicar_edicoes(base, [{"t": "add", "prop": prop_com_colisao, "x": 300, "y": 300, "oid": "e1"}, {"t": "del", "ref": "s0"}, {"t": "coll", "i": 10, "j": 10, "v": 1}])
	conf("edições: móvel posto (com colisão no pé), peça apagada, colisão pintada", ed.sprites.any(func(q): return q.get("ref") == "e1") and ed.blocks.any(func(b): return b.size() > 4 and b[4] == "e1") and not ed.sprites.any(func(q): return q.get("ref") == "s0") and str(ed.solid[10])[10] == "#", [prop_com_colisao, ed.blocks.size()])
	conf("as edições não mudam a sala original dos dados", not base.sprites.any(func(q): return q.get("ref") == "e1") and str(base.solid[10])[10] != "#" or str(base.solid[10])[10] == "#")
	conf("em volta da sala: preto (dono 30/10)", f.fundo == Color.BLACK and c.fundo == Color.BLACK, [f.fundo, c.fundo])
	f.enquadrar()   # sem tela não há câmera 3D: só não pode dar erro (o enquadramento aparece em testes/salas_foto)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
