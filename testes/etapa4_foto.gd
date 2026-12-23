extends Node
# FOTO DA ETAPA 4 (precisa de tela; na nuvem: xvfb): a praça da vila com os NPCs e os nomes (testes/referencias/html_vila_npcs.png) —
# celular 2400×1080, 1 pixel do mundo = 2 pontos, filtro Cores vivas — e compara ponto a ponto. Grava a foto e a montagem lado a lado
# em user://fotos/ (o caminho aparece na saída). O "!" da missão (Etapa 7) ainda não existe no Godot.
# Rodar: testes/rodar.sh etapa4_foto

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
	{"nome": "vila_npcs", "ref": "html_vila_npcs.png", "cam": Vector2(35880, 100230), "minimo": 77.0},   # (01/11: a foto do HTML é em modo celular — a bolinha de interação e o brilho da missão em cima da Anciã tiram ~1 ponto)   # a foto do HTML saiu anoitecendo: película escondida mas o lampião do herói somado (brilho laranja); "!" da missão = Etapa 7
]

func _ready() -> void:
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await get_tree().process_frame
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("mage"), "x": 36480, "y": 100500})   # o personagem da foto do HTML (Mago, desenho da especialização)
	jogo.clima.hora_fixa = 12.0
	jogo.hud.visible = false   # a foto do HTML foi tirada sem a interface
	jogo._hud.visible = false   # (o chat, os avisos e a dica também)
	conf("herói da foto: %s" % jogo.heroi.boneco.cid, jogo.heroi.boneco.cid == "CHR_HEROI_MAGO_VERMELHO_v06")
	var mundo := jogo.mundo
	var cam := jogo.camera
	cam.alvo = null
	cam.zoom = Vector2(2, 2)
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	for L in LUGARES:
		cam.position = L.cam + Vector2(1199 / 2.0, 539 / 2.0)
		mundo.centro = jogo.heroi.position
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
		conf("%s: o mapa bate com o HTML — %.1f%% dos pontos iguais (mínimo %d%%)" % [L.nome, pct, int(L.minimo)], pct >= L.minimo, pct)
		var lado := Image.create(w, h * 2 + 8, false, Image.FORMAT_RGB8)
		lado.fill(Color8(20, 22, 30))
		lado.blit_rect(ref, Rect2i(0, 0, w, h), Vector2i(0, 0))
		lado.blit_rect(foto, Rect2i(0, 0, w, h), Vector2i(0, h + 8))
		lado.save_png(pasta.path_join("lado_a_lado_%s.png" % L.nome))
		foto.get_region(Rect2i(1000, 380, 700, 420)).save_png(pasta.path_join("recorte_%s.png" % L.nome))
		ref.get_region(Rect2i(1000, 380, 700, 420)).save_png(pasta.path_join("recorte_html_%s.png" % L.nome))
	print("      fotos em ", pasta)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
