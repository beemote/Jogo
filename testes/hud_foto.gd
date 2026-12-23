extends Node
# FOTOS DA HUD (precisa de tela; na nuvem: xvfb): a HUD igual à do HTML (hud.css V3) no celular deitado 844×390 (modo toque: retrato,
# região com minimapa redondo e PK, menu de bolinhas no alto, joystick, arco de habilidades em volta da espada, poções e correr) e no PC
# (modo teclado: barra em fila embaixo, menu em grade). Tudo tem de caber na tela sem se sobrepor. Fotos em user://fotos/hud_*.png.
# Rodar: TELA=844x390 testes/rodar.sh hud_foto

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
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().get_texture().get_image().save_png(pasta.path_join("hud_%s.png" % nome))

func dentro(tela: Vector2, c: Control) -> bool:
	return Rect2(Vector2.ZERO, tela).grow(2).encloses(c.get_global_rect())

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	Controles.toque = true
	var ch := {"classId": "ini_mago", "level": 1}
	ItensServidor.kit_inicial(ch)
	Regras.por(Dados.tabelas, ch.inventory, "ITM_POCAO_VIDA_P_v01", 5)
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_mago"), "x": 36480, "y": 100480, "classe": "ini_mago", "nome": "Teste", "faccao": "aerith", "itens": ItensServidor.foto(ch), "nivel": 1,
		"barra": Hab.barra(Dados.tabelas, {"classId": "ini_mago", "level": 1})})
	jogo.clima.hora_fixa = 12.0
	jogo.hud.atualizar({"hp": 100, "max": 100, "mana": 180, "maxM": 180, "xp": 300, "xpProx": 1050,
		"buffs": [{"tb": "forca", "nome": "Força", "ate": Time.get_unix_time_from_system() * 1000 + 45000}, {"tb": "regen", "nome": "Regeneração", "ate": Time.get_unix_time_from_system() * 1000 + 300000}]})
	jogo.missoes.tutorial = true
	jogo.missoes.aceitas = ["AER_T01", "AER_T06"]
	jogo.missoes.prog = {"AER_T06": {"0:0": 2}}
	jogo.missoes.conferir()
	jogo.chat.adicionar("[Global] Bento: Alguém para a masmorra?", SocialCliente.COR.global, "global")
	jogo.chat.adicionar("Clarice: oi!", Color.WHITE, "local")
	jogo.avisar("Você entrou na Península Solis.")
	var tela := jogo.get_viewport_rect().size
	await foto("celular")
	var h: Hud = jogo.hud
	var b: BarraHabilidades = jogo.combate.barra
	conf("celular: retrato, região com minimapa, menu, barra e XP dentro da tela", dentro(tela, h._unit) and dentro(tela, h._regiao) and dentro(tela, h._menu) and dentro(tela, b), [h._unit.get_global_rect(), h._regiao.get_global_rect(), h._menu.get_global_rect(), b.get_global_rect(), tela])
	conf("celular: o menu não encosta na região nem no retrato", not h._menu.get_global_rect().intersects(h._regiao.get_global_rect()) and not h._menu.get_global_rect().intersects(h._unit.get_global_rect()))
	conf("celular: espada grande (100) com 5 habilidades em arco, 2 poções e correr", b._atk.size.x == 100 and b._botoes.size() == 5 and b._correr.visible and b._pocoes.size() == 2)
	conf("o rosto do herói recortado no retrato", h._rosto != null)
	conf("o minimapa desenha o mundo (segunda câmera)", h._mm_vp.world_2d == jogo.get_viewport().world_2d)
	var rast: Control = jogo._hud.get_node("Rastreador")
	conf("as missões ficam embaixo do minimapa, dentro da tela, sem tocar a barra", rast.get_child_count() >= 3 and dentro(tela, rast) and rast.global_position.y > h._regiao.get_global_rect().end.y and not (b._botoes + [b._troca, b._atk]).any(func(x): return rast.get_global_rect().intersects(x.get_global_rect())), [rast.get_global_rect(), b.get_global_rect()])
	conf("celular: o chat fica escondido embaixo com a alça", jogo.chat.global_position.y >= tela.y - 1 and jogo._chat_botao.visible)
	jogo.chat.alternar()
	await foto("celular_chat")
	conf("celular: a alça sobe o chat (abas, registro e campo) para dentro da tela", dentro(tela, jogo.chat) and jogo.chat.tem("masmorra"), jogo.chat.get_global_rect())
	jogo.chat.escolher("global")
	conf("aba Global: só o global e o canal de envio vira global", jogo.chat.log_box.get_child_count() == 1 and jogo.social.canal == "global")
	jogo.chat.escolher("geral")
	jogo.chat.alternar()
	jogo._chat_campo.release_focus()
	jogo.modo_controle(false)
	await foto("pc")
	conf("PC: o chat fixo embaixo à esquerda, sem tocar a barra nem o joystick", dentro(tela, jogo.chat) and not jogo.chat.get_global_rect().intersects(b.get_global_rect()), [jogo.chat.get_global_rect(), b.get_global_rect()])
	conf("PC: barra em fila embaixo e menu em grade, dentro da tela", dentro(tela, b) and dentro(tela, h._menu) and not b.get_global_rect().intersects(h._menu.get_global_rect()), [b.get_global_rect(), h._menu.get_global_rect()])
	jogo.abrir_janela("config")
	await foto("config")
	conf("Configurações (engrenagem / Esc): modo Toque ou Teclado", jogo.janela is JanelaConfig and jogo.janela.find_child("modo_toque", true, false) != null)
	(jogo.janela.find_child("modo_toque", true, false) as Button).pressed.emit()
	conf("escolher Toque: a HUD volta ao arco do celular", Controles.toque and b._correr.visible)
	JanelaConfig.salvar_modo("")
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
