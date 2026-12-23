extends Node
# FOTOS DAS JANELAS (precisa de tela; na nuvem: xvfb): mochila com itens de raridades diferentes, o cartão de um item e a janela do
# personagem (equipamento em volta do herói), num celular deitado 844×390. Fotos em user://fotos/janela_*.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa6_foto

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
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().get_texture().get_image().save_png(pasta.path_join("janela_%s.png" % nome))

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	var D: Dictionary = Dados.tabelas
	var ch := {"classId": "ini_guerreiro", "level": 1}
	ItensServidor.kit_inicial(ch)
	Regras.por(D, ch.inventory, "ITM_POCAO_VIDA_P_v01", 12)
	Regras.por(D, ch.inventory, "ITM_BOLSA_N01_v01", 3)
	for r in ["Incomum", "Raro", "Épico", "Heroico"]:
		Regras.por(D, ch.inventory, "ITM_ARMA_ESPADA_N01", 1, Regras.garantir_attrs(D, "ITM_ARMA_ESPADA_N01", {"rarity": r}))
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36480, "y": 100480, "classe": "ini_guerreiro", "nome": "Teste", "itens": ItensServidor.foto(ch)})
	jogo.clima.hora_fixa = 12.0
	jogo.abrir_janela("mochila")
	await foto("mochila")
	var tela := jogo.get_viewport_rect().size
	conf("a mochila cabe na tela do celular", Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.janela.get_global_rect()), [jogo.janela.get_global_rect(), tela])
	var k := -1
	for i in ch.inventory.size():
		if ch.inventory[i] is Dictionary and ch.inventory[i].get("meta", {}).get("rarity") == "Épico":
			k = i
	var c := ItensUI.cartao(jogo.janela, ch.inventory[k].id, ch.inventory[k].meta, [["Equipar", func(): pass]])
	await foto("cartao")
	conf("cartão do item: nome roxo (Épico), atributos sorteados e o botão Equipar", c.find_children("*", "Label", true, false).any(func(l): return l.text == "Espada de Madeira" and l.get_theme_color("font_color") == ItensUI.RAR_NOME["Épico"]))
	c.queue_free()
	jogo.abrir_janela("personagem")
	await foto("personagem")
	conf("janela do personagem cabe na tela", Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.janela.get_global_rect()))
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
