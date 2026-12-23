extends Node
# FOTOS DA ETAPA 9 (precisa de tela; na nuvem: xvfb): o galeão navegando (o herói some, a barra do veículo), o navio de outro jogador
# ao lado, o radar e a mira do canhão (180° à frente), num celular deitado 844×390 e no PC. Fotos em user://fotos/barco_*.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa9_foto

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
	get_viewport().get_texture().get_image().save_png(pasta.path_join("barco_%s.png" % nome))

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	var ch := {"classId": "ini_guerreiro", "level": 1}
	ItensServidor.kit_inicial(ch)
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36480, "y": 100480, "classe": "ini_guerreiro", "nome": "Teste", "faccao": "aerith", "itens": ItensServidor.foto(ch), "jid": "p1"})
	jogo.jid = "p1"
	jogo.clima.hora_fixa = 12.0
	var N := jogo.naval
	# um mar aberto perto de onde nasceu
	var p0 := jogo.heroi.pos()
	var mar = null
	for r in range(4, 300, 3):
		for k in 24:
			var q := (p0 + Vector2.from_angle(TAU * k / 24.0) * r * 32).snapped(Vector2(32, 32)) + Vector2(16, 16)
			if N.casco_cabe(q.x, q.y, "galeao") and N.casco_cabe(q.x + 200, q.y, "galeao"):
				mar = q
				break
		if mar != null:
			break
	conf("achou mar aberto para o galeão", mar != null)
	if mar == null:
		get_tree().quit(1)
		return
	N.ship = {"type": "ITM_PERGAMINHO_NAVIO_GALEAO_v01", "hp": 3200, "maxHp": 4000, "velas": 100, "canhoes": 2, "maxCanhoes": 6, "slots": {"canhoes": [true, true, false, false, false, false], "radar": true}}
	N.tipo = "galeao"
	N.barco = {"x": mar.x, "y": mar.y, "d": "L", "dentro": true}
	N._desenhar()
	N._por_dentro(true)
	jogo.mundo.centro = mar
	jogo.mundo.atualizar(true)
	jogo.camera.global_position = mar
	jogo.outros.entrou({"id": "p2", "nome": "Corsario", "classe": "ini_guerreiro", "nivel": 20, "faccao": "karun"})
	jogo.outros.mexeu("p2", mar + Vector2(220, 40), "down", "idle", {"t": "mercante", "d": "O", "s": "n"})
	await foto("navegando")
	var tela := jogo.get_viewport_rect().size
	conf("navegando: o herói some e o galeão aparece", not jogo.heroi.visible and N.no != null and N.no.sprite.texture != null)
	conf("…o navio do outro jogador aparece no lugar do boneco", jogo.outros.jogadores.p2.barco != null and not jogo.outros.jogadores.p2.boneco.visible)
	conf("…a barra do veículo (Aceleração, Sair, Retirar, Lugares, No comando)", jogo.combate.barra.veic == ["acelerar", "sair", "guardar", "lugares", "comando"], jogo.combate.barra.veic)
	conf("…o radar aparece (no leme sozinho, radar instalado)", N.radar != null and Rect2(Vector2.ZERO, tela).encloses(N.radar.get_global_rect()))
	N.meu_posto = "canhao"
	N._barra()
	N.mirar()
	await foto("mira")
	conf("no canhão: a barra vira Bala de canhão e a mira aparece à frente", jogo.combate.barra.veic[0] == "canhao" and is_instance_valid(N.mira))
	N.mira.cancelar()
	jogo._por_janela(NavalCliente.JanelaBarco.new(jogo))
	await foto("janela")
	conf("a janela do barco cabe na tela do celular", Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.janela.get_global_rect()), jogo.janela.get_global_rect())
	jogo.janela.fechar()
	jogo.modo_controle(false)
	get_window().size = Vector2i(1280, 720)
	N.meu_posto = "leme"
	N._barra()
	await foto("pc")
	conf("no PC: a barra do veículo aparece", jogo.combate.barra.veic.size() == 5)
	# ---------------- montado (veículos de terra): na vila onde nasceu
	N._por_dentro(false)
	N.barco = null
	N.ship = null
	N.tipo = ""
	N._desenhar()
	jogo.heroi.por_em(p0)
	jogo.mundo.centro = p0
	jogo.mundo.atualizar(true)
	var V := jogo.veiculos
	V.vehicle = "cavalo"
	V._montar()
	jogo.outros.entrou({"id": "p3", "nome": "Carroceiro", "classe": "ini_mago", "nivel": 9, "faccao": "aerith"})
	jogo.outros.mexeu("p3", p0 + Vector2(90, 10), "left", "idle", null, null, "carroca_leve")
	await foto("montado")
	conf("montado: o cavalo debaixo do herói e o herói sentado em cima", V.montaria != null and jogo.heroi.boneco.position.y < 0 and jogo.heroi.montado)
	conf("…o outro jogador na carroça (sentado)", jogo.outros.jogadores.p3.montaria != null and jogo.outros.jogadores.p3.boneco.position.y < 0)
	# ---------------- a masmorra por dentro (Floresta Lúcida)
	V.vehicle = ""
	V._montar()
	var MC := jogo.masm
	var D9: Dictionary = MasmorrasCliente.M().masmorras.lucida
	var ox := float((jogo.mundo.mapa.largura_tiles() + 64) * 32)
	var oy := 64.0 * 32
	MC.dentro = {"id": "lucida", "mapa": "masm:lucida", "ox": ox, "oy": oy, "fimEm": 0, "x": ox + float(D9.spawn.x), "y": oy + float(D9.spawn.y) - 48}
	MC._montar(D9, ox, oy)
	MC._abrir_portao(false)
	jogo.heroi.por_em(Vector2(ox + float(D9.spawn.x) + 300, oy + float(D9.spawn.y) - 48))
	jogo.mundo.centro = jogo.heroi.position
	jogo.camera.global_position = jogo.heroi.global_position
	await foto("masmorra")
	conf("a masmorra: a sala montada com os tiles do pacote e a colisão", MC.raiz != null and MC.raiz.get_child_count() >= 3)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
