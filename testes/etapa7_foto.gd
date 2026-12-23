extends Node
# FOTOS DA ETAPA 7 (precisa de tela; na nuvem: xvfb): o rastreador de missões no canto, a borda brilhante no botão que a missão pede e a
# seta do objetivo, num celular deitado 844×390; a janela de Missões e a conversa do NPC de missão. Fotos em user://fotos/missao_*.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa7_foto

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
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().get_texture().get_image().save_png(pasta.path_join("missao_%s.png" % nome))

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	var ch := {"classId": "ini_guerreiro", "level": 1}
	ItensServidor.kit_inicial(ch)
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36480, "y": 100480, "classe": "ini_guerreiro", "nome": "Teste", "faccao": "aerith", "itens": ItensServidor.foto(ch)})
	jogo.clima.hora_fixa = 12.0
	var tela := jogo.get_viewport_rect().size
	jogo.missoes.tutorial = true
	jogo.missoes.aceitas = ["AER_T01", "AER_T06"]
	jogo.missoes.prog = {"AER_T06": {"0:0": 2}}
	jogo.missoes.conferir()
	await foto("hud")
	var rast: Control = jogo._hud.get_node("Rastreador")
	conf("o rastreador mostra as missões ativas e cabe na tela", rast.get_child_count() >= 4 and Rect2(Vector2.ZERO, tela).encloses(rast.get_global_rect()), [rast.get_child_count(), rast.get_global_rect()])
	var dest = jogo._hud.get_node("Destaque")
	conf("a borda brilhante acende o botão do Personagem (o objetivo pede)", dest.qual() == "personagem" and dest.alvo != null)
	jogo.abrir_janela("missoes")
	await foto("janela")
	conf("a janela de Missões cabe na tela", Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.janela.get_global_rect()))
	jogo.janela.fechar()
	var n := {"quest": "AER_ALDRIC", "cid": "NPC_ARE_ARISTOCRAT_OLD_MAN_v01", "label": "Mestre Aldric"}
	jogo.missoes.aceitas = []
	jogo._por_janela(JanelasMissoes.ConversaMissao.new(jogo, n, "Mestre Aldric"))
	await foto("conversa")
	conf("a conversa do NPC de missão mostra a missão disponível", jogo.janela.find_child("ver_AER_T01", true, false) != null)
	jogo.janela.falando = "AER_T01"
	jogo.janela.atualizar()
	await foto("conversa_missao")
	conf("detalhe da missão (fala, objetivo, recompensa, Aceitar) cabe na tela", jogo.janela.find_child("aceitar", true, false) != null and Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.janela.get_global_rect()))
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
