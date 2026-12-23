extends Node
# FOTOS DA ETAPA 3, PARTE 3 (precisa de tela): ferraria, taverna e casa antiga por dentro, lado a lado com o HTML
# (testes/referencias/html_sala_*.png). Compara só o retângulo da sala (no HTML a ferraria aparece deslocada para a direita; no Godot
# todas ficam centralizadas). NPCs, personagem e nomes entram na Etapa 4, então a semelhança esperada não é 100%.
# Rodar: testes/rodar.sh etapa3c_foto

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

# câmera do HTML na foto (x, y da tela em pixels do mundo; zoom da tela do jogo, que é metade dos pontos de verdade: ×2,0016)
const SALAS := [
	{"sala": "ferraria", "cam": Vector2(-394, 0), "zoom": 1.125, "minimo": 70.0},
	{"sala": "taverna", "cam": Vector2(-213, 4), "zoom": 1.0625, "minimo": 60.0},   # cheia de NPCs (Etapa 4)
	{"sala": "casa_v1", "cam": Vector2(-136, 0), "zoom": 1.53125, "minimo": 75.0},
]

func _ready() -> void:
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await get_tree().process_frame
	var cam := Camera2D.new()
	add_child(cam)
	cam.make_current()
	CoresVivas.aplicar(self)
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	for S in SALAS:
		var s := Sala.new()
		add_child(s)
		s.montar(S.sala, {"room": S.sala})
		RenderingServer.set_default_clear_color(s.fundo)
		s.enquadrar(cam)
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var foto := get_viewport().get_texture().get_image()
		foto.convert(Image.FORMAT_RGB8)
		foto.save_png(pasta.path_join("godot_sala_%s.png" % S.sala))
		var z_html: float = S.zoom * 2400.0 / 1199.0
		conf("%s: mesmo zoom do HTML (%.4f no Godot × %.4f no HTML, pontos por pixel do mundo)" % [S.sala, cam.zoom.x, z_html], absf(cam.zoom.x - z_html) < 0.01, cam.zoom.x)
		# o retângulo da sala nas duas fotos
		var ref := Image.load_from_file(ProjectSettings.globalize_path("res://testes/referencias/html_sala_%s.png" % S.sala))
		ref.convert(Image.FORMAT_RGB8)
		var hx := int(roundf(-S.cam.x * z_html))
		var hy := int(roundf(-S.cam.y * z_html))
		var gx := int(roundf(1200 - s.W * cam.zoom.x / 2))
		var gy := int(roundf(540 - s.H * cam.zoom.y / 2))
		var w := mini(int(s.W * cam.zoom.x), mini(ref.get_width() - hx, 2400 - gx))
		var h := mini(int(s.H * cam.zoom.y), mini(ref.get_height() - hy, 1080 - gy))
		var iguais := 0
		var total := 0
		for y in range(0, h, 2):
			for x in range(0, w, 2):
				var a := ref.get_pixel(hx + x, hy + y)
				var b := foto.get_pixel(gx + x, gy + y)
				total += 1
				if maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8))) <= 24:
					iguais += 1
		var pct := 100.0 * iguais / maxi(1, total)
		conf("%s: a sala bate com o HTML — %.1f%% dos pontos iguais (mínimo %d%%)" % [S.sala, pct, int(S.minimo)], pct >= S.minimo, pct)
		var lado := Image.create(w, h * 2 + 8, false, Image.FORMAT_RGB8)
		lado.fill(Color8(20, 22, 30))
		lado.blit_rect(ref, Rect2i(hx, hy, w, h), Vector2i(0, 0))
		lado.blit_rect(foto, Rect2i(gx, gy, w, h), Vector2i(0, h + 8))
		lado.save_png(pasta.path_join("lado_a_lado_sala_%s.png" % S.sala))
		s.queue_free()
		await get_tree().process_frame
	print("      fotos em ", pasta)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
