extends Node
# FOTOS PARA COMPARAR COM O HTML (Etapa 10 parte 3; precisa de tela; na nuvem: xvfb): o MAPA DO MUNDO (com busca), PROFISSÕES, NOTAS e CONFIGURAÇÕES num
# celular deitado 844×390 — tudo tem de caber na tela. Fotos em user://fotos/ui10_*.png.
# Rodar: TELA=844x390 testes/rodar.sh comparar_foto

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
	get_viewport().get_texture().get_image().save_png(pasta.path_join("cmppc_%s.png" % nome))

func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	await get_tree().process_frame
	var ch := {"classId": "ini_guerreiro", "level": 1}
	ItensServidor.kit_inicial(ch)
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36480, "y": 100480, "classe": "ini_guerreiro", "nome": "Teste", "faccao": "aerith", "itens": ItensServidor.foto(ch), "jid": "p1"})
	jogo.clima.hora_fixa = 12.0
	jogo.modo_controle(false)
	await foto("hud")
	for n in ["mochila", "personagem", "habilidades", "profissoes", "missoes", "mapa", "veiculos", "social", "config"]:
		if is_instance_valid(jogo.janela):
			jogo.janela.fechar()
			jogo.janela = null
		jogo.abrir_janela(n)
		await foto(n)
		conf(n, is_instance_valid(jogo.janela))
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
