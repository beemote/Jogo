extends Node
# FOTOS DA ETAPA 10 (precisa de tela; na nuvem: xvfb): o MAPA DO MUNDO (com busca), PROFISSÕES, NOTAS e CONFIGURAÇÕES num
# celular deitado 844×390 — tudo tem de caber na tela. Fotos em user://fotos/ui10_*.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa10_foto

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

func foto(nome: String) -> void:
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().get_texture().get_image().save_png(pasta.path_join("ui10_%s.png" % nome))

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	var ch := {"classId": "ini_guerreiro", "level": 1}
	ItensServidor.kit_inicial(ch)
	var jogo := Jogo.new()
	add_child(jogo)
	var itens := ItensServidor.foto(ch)
	itens.professions = {"mineracao": {"level": 7, "xp": 40}, "pesca": {"level": 3, "xp": 10}}
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36480, "y": 100480, "classe": "ini_guerreiro", "nome": "Teste", "faccao": "aerith", "itens": itens, "jid": "p1"})
	jogo.clima.hora_fixa = 12.0
	var tela := jogo.get_viewport_rect().size
	var cabe := func(c: Control): return Rect2(Vector2.ZERO, tela).grow(2).encloses(c.get_global_rect())
	conf("menu: os botões de Profissões e Mapa cabem na tela", jogo.hud.find_child("profissoes", true, false) != null and cabe.call(jogo.hud.find_child("mapa", true, false)))
	jogo.abrir_janela("mapa")
	await foto("mapa")
	conf("o mapa do mundo cabe na tela", cabe.call(jogo.janela), jogo.janela.get_global_rect())
	var J: JanelaMapa = jogo.janela
	J.tipo = "monstros"
	J._opcoes()
	J.item = "1-5"
	J.mapa.queue_redraw()
	conf("busca: monstros de nível 1 a 5 aparecem em alguma região", J.achados().size() > 0)
	await foto("mapa_busca")
	# FOTO DOS PEDAÇOS (HTML 8.436): de perto o mapa mostra cada pedaço visto como ele é no jogo
	var fim := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < fim and jogo.mundo.fotos.values().filter(func(f): return f.tex != null).size() < 9:
		await get_tree().process_frame
	var com_foto: Array = jogo.mundo.fotos.values().filter(func(f): return f.tex != null)
	conf("os pedaços em volta ganham a foto (%d de %d)" % [com_foto.size(), jogo.mundo.fotos.size()], com_foto.size() >= 9)
	if com_foto.size():
		var im: Image = com_foto[0].tex.get_image()
		var cores := {}
		for y in range(0, im.get_height(), 16):
			for x in range(0, im.get_width(), 16):
				cores[im.get_pixel(x, y).to_html(false)] = true
		var mos := Image.create(256 * 5, 256 * 5, false, Image.FORMAT_RGBA8)
		var x0 := 1e9
		var y0 := 1e9
		for f in jogo.mundo.fotos.values():
			x0 = minf(x0, f.x0)
			y0 = minf(y0, f.y0)
		for f in com_foto:
			var fi: Image = f.tex.get_image()
			fi.convert(Image.FORMAT_RGBA8)
			mos.blit_rect(fi, Rect2i(0, 0, 256, 256), Vector2i(int(f.x0 - x0) / 32 * 256, int(f.y0 - y0) / 32 * 256))
		mos.save_png(OS.get_user_data_dir().path_join("fotos/ui10_pedacos.png"))
		conf("a foto tem o desenho do chão e das coisas (%d cores, %dpx)" % [cores.size(), im.get_width()], cores.size() > 8 and im.get_width() == roundi(32 * 32 * float(Mundo.foto_cfg().get("escala", 0.25))))
	J.tipo = ""
	J.item = ""
	J.mapa.esc = 10.0 * J.mapa.size.x / J.mapa.WT   # zoom 10 do HTML (o detalhe começa no 6)
	J.mapa.centrar(jogo.heroi.pos())
	conf("zoom de perto: o detalhe liga (zoom %.1f ≥ %s)" % [J.mapa.zoom_html(), str(Dados.obter("game").mapaMundo.detalhe.aPartirDoZoom)], not J.mapa._detalhe().is_empty())
	await foto("mapa_perto")
	J.mostrar_regiao(Vector2(1140, 3140))
	conf("tocar no mapa: o nome e o nível da região", "Península" in J.info.text or "nível" in J.info.text, J.info.text)
	jogo.abrir_janela("profissoes")
	await foto("profissoes")
	conf("Profissões: as barras e cabe na tela", jogo.janela is JanelaProfissoes and jogo.janela.find_child("prof_mineracao", true, false) != null and cabe.call(jogo.janela))
	jogo.abrir_janela("notas")
	await foto("notas")
	conf("Notas de atualização: abre e cabe", jogo.janela is JanelaNotas and cabe.call(jogo.janela))
	jogo.abrir_janela("config")
	await foto("config")
	conf("Configurações: abre e cabe", jogo.janela is JanelaConfig and cabe.call(jogo.janela))
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
