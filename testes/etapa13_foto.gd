extends Node
# FOTOS DA ETAPA 13 (precisa de tela; na nuvem: xvfb) — o que entrou na conferência com o HTML de 30/10, num celular deitado 844×390:
# a TELA DE CARREGAMENTO, o BESTIÁRIO EM LIVRO (compêndio, registro, drops, marcos), a BOLINHA DE INTERAÇÃO do celular (tocar = F), o
# baú do Banco, a FAZENDA 32×32 com o moinho (pás girando), o poço do pacote no dobro do tamanho e a placa, e a SETA DA MISSÃO
# apontando para a terra da região (com a distância). Fotos em user://fotos/ui13_*.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa13_foto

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
	get_viewport().get_texture().get_image().save_png(pasta.path_join("ui13_%s.png" % nome))

func quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	var ch := {"classId": "ini_guerreiro", "level": 1}
	ItensServidor.kit_inicial(ch)
	var jogo := Jogo.new()
	add_child(jogo)
	var itens := ItensServidor.foto(ch)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36480, "y": 100480, "classe": "ini_guerreiro", "nome": "Teste", "faccao": "aerith", "itens": itens, "jid": "p1"})
	jogo.clima.hora_fixa = 12.0
	jogo.modo_controle(true)
	var car = jogo.find_children("*", "Carregando", true, false)
	conf("ao entrar: a tela de carregamento aparece", car.size() > 0)
	await foto("carregando")
	var fim := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < fim and jogo.find_children("*", "Carregando", true, false).size():
		await get_tree().process_frame
	conf("…e some quando o mapa em volta está montado", jogo.find_children("*", "Carregando", true, false).is_empty())
	# o baú do Banco e a bolinha
	var banco: Node2D = null
	for o in jogo.mundo.npcs:
		if str(o.get_meta("npc").get("shop", "")) == "banco":
			banco = o
	conf("o Banco da vila é um baú (OBJ_BAU_BANCO_…)", banco != null and str(banco.get_meta("npc").get("cid", "")).begins_with("OBJ_BAU_BANCO_"), banco.get_meta("npc") if banco else null)
	if banco:
		jogo.heroi.por_em(banco.position + Vector2(0, 46))
		await quadros(20)
		conf("celular perto do baú: a bolinha aparece em cima (e a caixinha some)", jogo.interacao.ativa and not jogo._dica.visible)
		await foto("bolinha_bau")
	# a fazenda 32×32 (moinho, poço, placa) num lugar livre perto
	var fz := {"id": "fz_teste", "kind": "G", "size": 32, "x": int(jogo.heroi.pos().x / 32) + 6, "y": int(jogo.heroi.pos().y / 32) - 30, "ownerNick": "Teste", "dono": 1, "quadras": {}}
	jogo.fazendas.fazendas[fz.id] = fz
	jogo.heroi.por_em(Vector2((fz.x + 16) * 32, (fz.y + 23) * 32))
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	jogo.fazendas.desenhar(true)
	await quadros(20)
	var raiz: Node2D = jogo.fazendas._vis.get("fz_teste", {}).get("no")
	conf("fazenda 32×32: o moinho, o poço e a placa estão desenhados", raiz != null and raiz.get_meta("objs").get_child_count() >= 4, raiz.get_meta("objs").get_child_count() if raiz else -1)
	var corpo: StaticBody2D = raiz.find_children("*", "StaticBody2D", false, false)[0] if raiz else null
	conf("…e o moinho/poço/placa têm colisão (%d ladrilhos)" % (corpo.get_child_count() if corpo else 0), corpo != null and corpo.get_child_count() >= 16 + 4 + 1)
	conf("canteiro na terra arada planta; em volta do moinho não", FazendasCliente.mascara(fz)[5 * 32 + 5] == 0 and FazendasCliente.mascara(fz)[16 * 32 + 15] != 0)
	jogo.heroi.por_em(Vector2((fz.x + 16) * 32, (fz.y + 19.6) * 32))
	await quadros(5)
	var a = jogo._alvo_agora()
	conf("na porta do Moinho: \"Entrar: Moinho\"", a is Dictionary and a.get("role") == "fazporta", a)
	jogo.heroi.por_em(Vector2((fz.x + 14) * 32, (fz.y + 24) * 32))
	await foto("fazenda_moinho")
	# a seta da missão: Rato Cinzento (aponta para a terra da Península)
	jogo.missoes.aceitas = ["AER_T06"]
	jogo.heroi.por_em(Vector2(36480, 100480))
	await quadros(30)
	conf("seta da missão: tem alvo e o caminho", jogo.guia.alvo != null and jogo.guia.pts.size() >= 2, jogo.guia.alvo)
	if jogo.guia.alvo != null:
		conf("…o alvo é terra andável (não o mar)", not jogo.mundo.mapa.agua(jogo.guia.alvo.x, jogo.guia.alvo.y), jogo.guia.alvo)
	await foto("seta_missao")
	# o bestiário em livro
	jogo.missoes.stats["best:Rato Cinzento"] = 42
	jogo.missoes.stats["best:Coelho"] = 3
	jogo.abrir_janela("bestiario")
	await get_tree().create_timer(1.0).timeout
	var L = jogo.janela
	conf("Bestiário (B): o livro abre", L is LivroBestiario)
	await foto("bestiario_compendio")
	L._escolher("Rato Cinzento")
	await get_tree().create_timer(0.8).timeout
	await foto("bestiario_registro")
	conf("Registro: o Rato Cinzento escolhido (ficha)", L.modo == "registro" and L.sel == "Rato Cinzento")
	L.lado = "drops"
	L.atualizar()
	await foto("bestiario_drops")
	conf("Drops: a chance de cada item (simulando o saque do servidor)", L._lista_drops(L.lista.filter(func(e): return e.nome == "Rato Cinzento")[0]).size() > 0)
	L.lado = "marcos"
	L.atualizar()
	await foto("bestiario_marcos")
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
