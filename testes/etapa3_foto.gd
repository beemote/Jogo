extends Node
# FOTO DA ETAPA 3 (precisa de tela; na nuvem: xvfb): o mesmo lugar da foto do HTML (testes/referencias/html_vila_lago.png) —
# celular 2400×1080, 1 pixel do mundo = 2 pontos, filtro Cores vivas — e compara ponto a ponto. Grava a foto e a montagem lado a lado
# em user://fotos/ (o caminho aparece na saída). Personagem, NPCs, nomes e o movimento da água ainda não existem no Godot
# (etapas seguintes), então a semelhança esperada não é 100%.
# Rodar: testes/rodar.sh etapa3_foto

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

const LUGARES := [
	{"nome": "vila_lago", "ref": "html_vila_lago.png", "cam": Vector2(35672, 101442), "minimo": 85.0},
	{"nome": "ponte_neve", "ref": "html_ponte_neve.png", "cam": Vector2(58280, 27890), "minimo": 75.0},   # água do rio animada + 3 monstros na foto do HTML
]

func _ready() -> void:
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await get_tree().process_frame
	var mundo := Mundo.new()
	add_child(mundo)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	add_child(cam)
	cam.make_current()
	CoresVivas.aplicar(self)
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	for L in LUGARES:
		cam.position = L.cam + Vector2(1199 / 2.0, 539 / 2.0)
		mundo.centro = cam.position
		mundo.atualizar(true)
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var foto := get_viewport().get_texture().get_image()
		foto.convert(Image.FORMAT_RGB8)
		foto.save_png(pasta.path_join("godot_%s.png" % L.nome))
		conf("%s: foto do Godot tirada (%dx%d)" % [L.nome, foto.get_width(), foto.get_height()], foto.get_width() == 2400 and foto.get_height() == 1080, foto.get_size())
		var ref := Image.load_from_file(ProjectSettings.globalize_path("res://testes/referencias/" + L.ref))
		ref.convert(Image.FORMAT_RGB8)
		var w := mini(ref.get_width(), foto.get_width())
		var h := mini(ref.get_height(), foto.get_height())
		var iguais := 0
		var total := 0
		for y in range(0, h, 2):
			for x in range(0, w, 2):
				var a := ref.get_pixel(x, y)
				var b := foto.get_pixel(x, y)
				total += 1
				if maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8))) <= 24:
					iguais += 1
		var pct := 100.0 * iguais / total
		conf("%s: o mapa bate com o HTML — %.1f%% dos pontos iguais (mínimo %d%%; faltam personagem, NPCs, monstros, nomes e o movimento da água)" % [L.nome, pct, int(L.minimo)], pct >= L.minimo, pct)
		var lado := Image.create(w, h * 2 + 8, false, Image.FORMAT_RGB8)
		lado.fill(Color8(20, 22, 30))
		lado.blit_rect(ref, Rect2i(0, 0, w, h), Vector2i(0, 0))
		lado.blit_rect(foto, Rect2i(0, 0, w, h), Vector2i(0, h + 8))
		lado.save_png(pasta.path_join("lado_a_lado_%s.png" % L.nome))
	print("      fotos em ", pasta)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
