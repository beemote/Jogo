extends Node
# FOTO NO CELULAR (precisa de tela; na nuvem: xvfb): o jogo numa tela de celular deitado 844×390 com o joystick, o botão de correr
# e a dica de interação aparecendo (perto do NPC do Banco). Confere que tudo cabe na tela; a foto fica em user://fotos/celular.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa4_celular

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
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	Controles.toque = true
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36576, "y": 100594})
	jogo.clima.hora_fixa = 12.0
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var foto := get_viewport().get_texture().get_image()
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	foto.save_png(pasta.path_join("celular.png"))
	var tela := jogo.get_viewport_rect().size
	conf("tela do celular deitado: %s (base 720 de altura)" % tela, foto.get_width() == 844 and foto.get_height() == 390, foto.get_size())
	var b: Button = jogo.combate.barra._correr   # o correr do celular fica na barra de ação, ao lado das poções (como o HTML)
	conf("botão de correr (na barra, ao lado das poções) aparece e cabe na tela", b.visible and Rect2(Vector2.ZERO, tela).encloses(b.get_global_rect()), b.get_global_rect())
	# no celular (HTML 25/10, InteracaoDica.js) a bolinha em cima do Banco substitui a caixinha de baixo (tocar nela = F)
	conf("perto do Banco: a bolinha de interação aparece (e a caixinha some)", jogo.interacao.ativa and not jogo._dica.visible, [jogo.interacao.ativa, jogo._dica.visible])
	var c := jogo.controles
	conf("joystick parado no canto de baixo à esquerda, dentro da tela", Rect2(Vector2.ZERO, tela).has_point(c._centro - Vector2(c._raio(), -c._raio())) and c._centro.x < tela.x * 0.3)
	print("      foto em ", pasta.path_join("celular.png"))
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
