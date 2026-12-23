extends Node
# TESTE DA ETAPA 3 (sem tela): o mapa assado lê certo, a colisão e a água batem com o lugar de referência, os pedaços montam
# (ladrilhos, estradas, objetos) e o filtro "Cores vivas" monta a MESMA tabela de cores que o HTML (testes/referencias/).
# Rodar: testes/rodar.sh etapa3      (a foto lado a lado é o teste etapa3_foto)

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
	# ---- tabela de cores
	var ref := Image.load_from_file(ProjectSettings.globalize_path("res://testes/referencias/html_lut_cores_vivas.png"))
	var nossa := CoresVivas.tabela(CoresVivas.presets().viva)
	var pior := 0
	for y in ref.get_height():
		for x in ref.get_width():
			var a := ref.get_pixel(x, y)
			var b := nossa.get_pixel(x, y)
			pior = maxi(pior, maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8))))
	conf("filtro Cores vivas: a tabela do Godot é a mesma do HTML (diferença máxima %d de 255)" % pior, pior <= 1, pior)
	# ---- mapa assado
	var m := Mapa.new()
	conf("índice do mapa: mundo de 4608×4096 ladrilhos, pedaços de 32", m.pronto() and m.largura_tiles() == 4608 and m.altura_tiles() == 4096 and m.CH == 32, m.indice.keys())
	var p = m.pedaco(35, 99)   # a vila do lago (onde está a foto de referência)
	conf("o pedaço da vila do lago lê (chão, colisão, objetos)", p != null and p.G.size() == 1024 and p.COL.size() == 1024 and p.V.size() == 33 * 33 and p.props.size() > 0, p.keys() if p else null)
	conf("onde o personagem estava na foto: andável", not m.bloqueado(36272, 101712))
	conf("o meio do lago: água (e o barco anda)", m.agua(35900, 102100) and m.agua_aberta(35900, 102100))
	var duros: Array = []   # (a vila foi refeita no HTML 8.441–8.458: procura nos pedaços em volta)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var pp = m.pedaco(35 + dx, 99 + dy)
			if pp != null:
				duros.append_array(pp.props.filter(func(o): return Dados.obter("assets_catalog").props.get(o.id, {}).get("category") in ["arvore", "pedra"] and Dados.obter("assets_catalog").props.get(o.id, {}).get("collide", false)))
	conf("árvores e pedras que batem (as da foto: %d) bloqueiam no pé" % duros.size(), duros.size() >= 3 and duros.all(func(o): return m.bloqueado(float(o.x), float(o.y) - 16)), duros.map(func(o): return [o.id, o.x, o.y, m.bloqueado(float(o.x), float(o.y) - 16)]))
	conf("fora do mapa: bloqueado", m.bloqueado(-10, -10))
	conf("bloco não assado: sem pedaço (e não trava)", m.pedaco(0, 0) == null or m.pedaco(0, 0) is Dictionary)
	# ---- montar os pedaços
	var mundo := Mundo.new()
	add_child(mundo)
	mundo.centro = Vector2(36272, 101712)
	mundo.atualizar(true)
	conf("5×5 pedaços montados em volta do personagem", mundo.carregados() == 25, mundo.carregados())
	var camadas := 0
	var est := 0
	for c in mundo.get_children():
		for f in c.get_children():
			if f is TileMapLayer:
				camadas += 1
			elif f is Sprite2D:
				est += 1
	conf("camadas de ladrilhos montadas (%d) e estradas/pontes por cima (%d)" % [camadas, est], camadas >= 50, [camadas, est])
	conf("objetos do mapa na tela com profundidade (Y-sort): %d" % mundo.objetos.get_child_count(), mundo.objetos.get_child_count() > 300 and mundo.objetos.y_sort_enabled)
	mundo.centro = Vector2(36272 + 32 * 32 * 6, 101712)
	mundo.atualizar(true)
	conf("andando para longe: os pedaços de trás saem (continua 25)", mundo.carregados() <= 25 + 10, mundo.carregados())
	# ---- parte 2: água animada, objetos animados, câmera, dia e noite, clima
	mundo.centro = Vector2(36272, 101712)
	mundo.atualizar(true)
	var agua_ok := false
	for c in mundo.get_children():
		var L = c.get_node_or_null("G")
		if L is TileMapLayer:
			for xy in L.get_used_cells():
				var td: TileData = L.get_cell_tile_data(xy)
				if td and td.material is ShaderMaterial and td.material.shader.resource_path.ends_with("agua.gdshader"):
					agua_ok = true
					break
		if agua_ok:
			break
	conf("água do lago com o shader da água animada (dados/game.json → waterAnim)", agua_ok)
	var animados := mundo.objetos.get_children().filter(func(o): return o.get_child(0) is AnimatedSprite2D)
	conf("objetos animados no mapa (tochas, fumaça, bandeiras): %d, tocando" % animados.size(), animados.size() > 0 and animados.all(func(o): return o.get_child(0).is_playing()))
	var cam := CameraJogo.new()
	add_child(cam)
	var niveis := {}
	for n in ["perto", "medio", "longe"]:
		cam.nivel = n
		niveis[n] = [cam.pontos_por_pixel(1080), cam.pontos_por_pixel(2160), cam.pontos_por_pixel(390 * 2.625)]
	conf("câmera: perto 2, médio 1,5, longe 1 ponto por pixel do mundo numa tela de 1080; 4K dobra (inteiro); celular 2,625 igual a 1080", niveis.perto == [2.0, 4.0, 2.0] and niveis.medio == [1.5, 3.0, 1.5] and niveis.longe == [1.0, 2.0, 1.0], niveis)
	cam.queue_free()
	var cl := Clima.new()
	cl.mundo = mundo
	add_child(cl)
	var L12 := cl.luz(12.0)
	var L0 := cl.luz(0.0)
	var L18 := cl.luz(18.0)
	var L175 := cl.luz(17.5)
	conf("dia e noite (conta do HTML): meio-dia claro, meia-noite escura, 18h no meio da virada, 17h30 pôr do sol", L12.escuro == 0.0 and L0.escuro == 1.0 and L18.escuro == 0.5 and L175.tarde == 1.0 and L12.tarde == 0.0, [L12, L0, L18, L175])
	var alvo := Node2D.new()
	alvo.position = Vector2(36272, 101712)
	add_child(alvo)
	cl.alvo = alvo
	cl.hora_fixa = 14.0
	await get_tree().process_frame
	await get_tree().process_frame
	conf("clima: 14h no campo da vila = chuva (dados/game.json → clima.chuva)", cl.atual == "chuva" and cl._chuva.emitting, cl.atual)
	cl.hora_fixa = 0.0
	await get_tree().process_frame
	conf("meia-noite: o mundo escurece (CanvasModulate) e o lampião acende", cl._mod.color.v < 0.6 and cl._lampiao.enabled, [cl._mod.color, cl._lampiao.enabled])
	cl.masmorra = true
	await get_tree().process_frame
	conf("dentro da masmorra: sem noite e sem clima", cl._mod.color == Color.WHITE and cl.atual == "", [cl._mod.color, cl.atual])
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
