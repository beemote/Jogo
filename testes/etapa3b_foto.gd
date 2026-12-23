extends Node
# FOTOS DA ETAPA 3, PARTE 2 (precisa de tela; na nuvem: xvfb): a mesma vila do lago de noite (meia-noite) e com chuva (14h), lado a lado
# com as fotos do HTML (testes/referencias/html_vila_noite.png e html_vila_chuva.png), e a água mexendo (2 fotos em horas diferentes).
# A luz do Godot é a nativa (CanvasModulate + PointLight2D), não a película do HTML: confere o efeito (escuro, lampião, chuva), não ponto a ponto.
# Rodar: testes/rodar.sh etapa3b_foto

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

func brilho(img: Image, r: Rect2i) -> float:
	var s := 0.0
	var n := 0
	for y in range(r.position.y, r.end.y, 4):
		for x in range(r.position.x, r.end.x, 4):
			s += img.get_pixel(x, y).v
			n += 1
	return s / maxf(1, n)

func foto() -> Image:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var f := get_viewport().get_texture().get_image()
	f.convert(Image.FORMAT_RGB8)
	return f

func _ready() -> void:
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await get_tree().process_frame
	var mundo := Mundo.new()
	add_child(mundo)
	var cam := Camera2D.new()
	cam.position = Vector2(35672 + 1199 / 2.0, 101442 + 539 / 2.0)
	cam.zoom = Vector2(2, 2)
	add_child(cam)
	cam.make_current()
	mundo.centro = cam.position
	mundo.atualizar(true)
	var alvo := Node2D.new()   # o personagem (ainda sem desenho — Etapa 4)
	alvo.position = Vector2(36272, 101712)
	mundo.objetos.add_child(alvo)
	var clima := Clima.new()
	clima.mundo = mundo
	clima.alvo = alvo
	add_child(clima)
	CoresVivas.aplicar(self)
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	var heroi := Rect2i(1000, 380, 300, 200)   # em volta do personagem (pontos da tela)
	var longe := Rect2i(1900, 900, 400, 150)
	# ---- dia (referência para comparar)
	clima.hora_fixa = 12.0
	var dia: Image = await foto()
	# ---- noite
	clima.hora_fixa = 0.0
	var noite: Image = await foto()
	noite.save_png(pasta.path_join("godot_vila_noite.png"))
	var ref_n := Image.load_from_file(ProjectSettings.globalize_path("res://testes/referencias/html_vila_noite.png"))
	ref_n.convert(Image.FORMAT_RGB8)
	var bn := brilho(noite, Rect2i(0, 0, 2398, 1078))
	var br := brilho(ref_n, Rect2i(0, 0, 2398, 1078))
	conf("noite: a tela escurece como no HTML (brilho médio %.2f no Godot, %.2f no HTML, de %.2f de dia)" % [bn, br, brilho(dia, Rect2i(0, 0, 2398, 1078))], absf(bn - br) < 0.12 and bn < brilho(dia, Rect2i(0, 0, 2398, 1078)) * 0.8, [bn, br])
	conf("noite: o lampião clareia em volta do personagem (%.2f perto, %.2f longe)" % [brilho(noite, heroi), brilho(noite, longe)], brilho(noite, heroi) > brilho(noite, longe) * 1.3)
	_lado(ref_n, noite, pasta.path_join("lado_a_lado_vila_noite.png"))
	# ---- chuva (14h no campo)
	clima.hora_fixa = 14.0
	for i in 30:
		await get_tree().process_frame
	var chuva: Image = await foto()
	chuva.save_png(pasta.path_join("godot_vila_chuva.png"))
	var gotas := 0
	for y in range(0, 1078, 3):
		for x in range(0, 2398, 3):
			if chuva.get_pixel(x, y).v > dia.get_pixel(x, y).v + 0.12:   # ponto mais claro que de dia sem chuva = gota (a chuva escurece o resto)
				gotas += 1
	conf("chuva: gotas na tela (%d pontos de gota)" % gotas, clima.atual == "chuva" and gotas > 150, gotas)
	var ref_c := Image.load_from_file(ProjectSettings.globalize_path("res://testes/referencias/html_vila_chuva.png"))
	ref_c.convert(Image.FORMAT_RGB8)
	_lado(ref_c, chuva, pasta.path_join("lado_a_lado_vila_chuva.png"))
	# ---- água mexendo
	clima.hora_fixa = 12.0
	var a1: Image = await foto()
	for i in 20:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	var a2: Image = await foto()
	var lago := Rect2i(100, 500, 800, 450)
	var dif := 0
	for y in range(lago.position.y, lago.end.y, 3):
		for x in range(lago.position.x, lago.end.x, 3):
			if a1.get_pixel(x, y) != a2.get_pixel(x, y):
				dif += 1
	conf("a água do lago se mexe (%d pontos mudaram em 0,6 s)" % dif, dif > 500, dif)
	print("      fotos em ", pasta)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)

func _lado(a: Image, b: Image, arq: String) -> void:
	var w := mini(a.get_width(), b.get_width())
	var h := mini(a.get_height(), b.get_height())
	var lado := Image.create(w, h * 2 + 8, false, Image.FORMAT_RGB8)
	lado.fill(Color8(20, 22, 30))
	lado.blit_rect(a, Rect2i(0, 0, w, h), Vector2i(0, 0))
	lado.blit_rect(b, Rect2i(0, 0, w, h), Vector2i(0, h + 8))
	lado.save_png(arq)
