extends Node
# FOTOS DA ETAPA 8 (precisa de tela; na nuvem: xvfb): a janela Social (Amigos, Grupo, Guilda e o baú), a janela de Troca e o cartão de
# convite, num celular deitado 844×390 — tudo tem de caber na tela. Fotos em user://fotos/social_*.png.
# Rodar: TELA=844x390 testes/rodar.sh etapa8_foto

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
	get_viewport().get_texture().get_image().save_png(pasta.path_join("social_%s.png" % nome))

func cabe(tela: Vector2, c: Control) -> bool:
	return Rect2(Vector2.ZERO, tela).grow(2).encloses(c.get_global_rect())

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
	var tela := jogo.get_viewport_rect().size
	var S: SocialCliente = jogo.social
	S.regras = {"guildaCusto": 100, "motivos": ["Trapaça / hack", "Outro"]}
	S.amigos = [{"persId": 2, "nome": "Bento", "classe": "ini_guerreiro", "nivel": 12, "online": true}, {"persId": 3, "nome": "Clarice", "classe": "ini_mago", "nivel": 7, "online": false}]
	S.pedidos = [{"persId": 4, "nome": "Davi"}]
	jogo.abrir_janela("social")
	await foto("amigos")
	conf("Social → Amigos: pedidos e amigos (online/offline) cabem na tela", jogo.janela is JanelasSocial.Social and jogo.janela.find_child("amigo_2", true, false) != null and cabe(tela, jogo.janela))
	S.grupo = {"id": 1, "lider": 1, "max": 6, "membros": [{"persId": 1, "jid": "p1", "nome": "Teste", "classe": "ini_guerreiro", "nivel": 1, "online": true, "hp": 90, "hpMax": 120}, {"persId": 2, "jid": "p2", "nome": "Bento", "classe": "ini_guerreiro", "nivel": 12, "online": true, "hp": 300, "hpMax": 410}]}
	jogo.janela.aba = "grupo"
	jogo.janela.atualizar()
	await foto("grupo")
	conf("Social → Grupo: vida dos membros e botões do líder", jogo.janela.find_child("tirar_2", true, false) != null and cabe(tela, jogo.janela))
	var bau := []
	bau.resize(40)
	bau[0] = {"id": "ITM_POCAO_VIDA_P_v01", "qty": 3}
	S.guilda = {"id": 1, "nome": "Lobos do Norte", "tag": "LOBO", "liderId": 1, "meuCargo": "lider", "cargos": {"lider": "Líder", "oficial": "Oficial", "veterano": "Veterano", "membro": "Membro"},
		"permissoes": {"convidar": true, "expulsar": true, "cargos": true, "guardar": true, "retirar": true}, "membrosMax": 20, "bau": bau, "bauLog": [],
		"membros": [{"persId": 1, "nome": "Teste", "classe": "ini_guerreiro", "nivel": 1, "cargo": "lider", "online": true, "bauRetirar": true}, {"persId": 2, "nome": "Bento", "classe": "ini_guerreiro", "nivel": 12, "cargo": "membro", "online": true, "bauRetirar": false}]}
	jogo.janela.aba = "guilda"
	jogo.janela.atualizar()
	await foto("guilda")
	conf("Social → Guilda: membros com cargo, tirar e permissão do baú", jogo.janela.find_child("cargo_2", true, false) != null and jogo.janela.find_child("bau_perm_2", true, false) != null and cabe(tela, jogo.janela))
	jogo.janela._sub = "bau"
	jogo.janela.atualizar()
	await foto("bau")
	conf("Social → Guilda → Baú: baú e mochila (rolam dentro da janela)", jogo.janela.find_child("bau_0", true, false) != null and cabe(tela, jogo.janela))
	S.troca = {"id": 1, "ver": 3, "eu": {"persId": 1, "nome": "Teste", "itens": [], "bronze": 50, "ok": false}, "outro": {"persId": 2, "nome": "Bento", "itens": [{"slot": 0, "id": "ITM_POCAO_VIDA_P_v01", "qtd": 2}], "bronze": 0, "ok": true}}
	jogo.abrir_troca()
	await foto("troca")
	conf("Troca: as duas ofertas, ouro, mochila e Confirmar cabem na tela", jogo.janela is JanelasSocial.Troca and jogo.janela.find_child("confirmar", true, false) != null and cabe(tela, jogo.janela))
	S.troca = null
	jogo.janela.fechar()
	jogo.janela = null
	S._cartao({"id": 9, "tipo": "grupo", "de": {"persId": 2, "nome": "Bento"}, "expira": Time.get_unix_time_from_system() * 1000 + 30000})
	await foto("convite")
	var c: Control = jogo._hud.get_node("Convites")
	conf("convite em cartão com Aceitar/Recusar, no alto e dentro da tela", c.get_child_count() == 1 and c.find_child("aceitar", true, false) != null and cabe(tela, c.get_child(0)))
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
