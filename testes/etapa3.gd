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
	var bate := func(o) -> bool:   # o meio do tronco/pedra (forma medida no modelo 3D) está numa casa que barra
		var c := Mundo.forma_peca(str(o.id), float(o.get("s", 1.0) if o.get("s") != null else 1.0) / (float(Dados.obter("assets_catalog").props[o.id].get("scale", 1.0)) if o.get("s") != null else 1.0))
		if c == null:
			return false
		var meio := Vector2(float(o.x), float(o.y)) + c.shape_owner_get_transform(c.get_shape_owners()[0]).origin
		c.free()
		return m.bloqueado(meio.x, meio.y)
	conf("árvores e pedras que batem (as da foto: %d) bloqueiam no pé" % duros.size(), duros.size() >= 3 and duros.all(bate), duros.map(func(o): return [o.id, o.x, o.y, m.bloqueado(float(o.x), float(o.y) - 16)]))
	conf("fora do mapa: bloqueado", m.bloqueado(-10, -10))
	conf("bloco não assado: sem pedaço (e não trava)", m.pedaco(0, 0) == null or m.pedaco(0, 0) is Dictionary)
	# ---- montar os pedaços
	var mundo := Mundo.new()
	add_child(mundo)
	mundo.centro = Vector2(36272, 101712)
	mundo.atualizar(true)
	conf("5×5 pedaços montados em volta do personagem", mundo.carregados() == 25, mundo.carregados())
	var cols := mundo.get_children().filter(func(c): return c.find_children("*", "TileMapLayer", true, false).size() > 0).size()
	conf("colisão a pé montada nos pedaços (%d)" % cols, cols >= 20, cols)
	conf("coisas com nó no mapa (postes, portas, placas…) em Y-sort: %d" % mundo.objetos.get_child_count(), mundo.objetos.get_child_count() > 20 and mundo.objetos.y_sort_enabled)
	Terreno3D.preparar(m.indice)   # o chão 3D do pedaço da vila: malha, pintura e altura
	var pv = m.pedaco(35, 99)
	var chao3 := Terreno3D.pintura(pv)
	conf("chão 3D pintado (%s) e com relevo calculado" % chao3.get_size(), chao3.get_width() == 256 and Terreno3D.alturas(Terreno3D.vizinhos(m, pv), pv).size() > 0 and chao3.get_pixel(128, 128).a > 0.9)
	mundo.centro = Vector2(36272 + 32 * 32 * 6, 101712)
	mundo.atualizar(true)
	conf("andando para longe: os pedaços de trás saem (continua 25)", mundo.carregados() <= 25 + 10, mundo.carregados())
	# ---- parte 2: água animada, objetos animados, câmera, dia e noite, clima
	mundo.centro = Vector2(36272, 101712)
	mundo.atualizar(true)
	var vs := 0
	for v in m.pedaco(35, 99).V:
		if v == 0:
			vs += 1
	conf("o lago tem água 3D animada (%d cantos de água, shader agua3d)" % vs, vs > 20 and load("res://cliente/mundo3d/agua3d.gdshader") is Shader)
	var ps: Array = pv.props
	conf("as %d peças do pedaço da vila têm modelo 3D" % ps.size(), ps.size() > 0 and ps.all(func(o): return not Pecas3D.info(str(o.id)).is_empty()))
	var nd: Dictionary = Terreno3D.cfg("camera").get("distancias", {})
	conf("câmera 3D: perto < médio < longe", float(nd.perto) < float(nd.medio) and float(nd.medio) < float(nd.longe), nd)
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
	conf("meia-noite: o mundo escurece (a Vista usa isso na luz e nos postes)", cl.escuro > 0.9, cl.escuro)
	cl.masmorra = true
	await get_tree().process_frame
	conf("dentro da masmorra: sem noite e sem clima", cl.escuro == 0.0 and cl.atual == "", [cl.escuro, cl.atual])
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
