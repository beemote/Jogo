extends Node
# FOTOS DAS OFICINAS (precisa de tela; na nuvem: xvfb): Forja do Ferreiro, Fornalha, Caldeirão do Alquimista (Produzir), Curandeiro e
# Teleportador num celular deitado 844×390 — tudo cabe na tela, os botões aparecem e ficam desligados quando falta material.
# Fotos em user://fotos/oficina_*.png. Rodar: TELA=844x390 testes/rodar.sh etapa6g_foto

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
	get_viewport().get_texture().get_image().save_png(pasta.path_join("oficina_%s.png" % nome))

func achar(j: Node, nome: String) -> Button:
	return j.find_child(nome, true, false) as Button

func _ready() -> void:
	get_window().size = Vector2i(844, 390)
	await get_tree().process_frame
	var D: Dictionary = Dados.tabelas
	var ch := {"classId": "ini_guerreiro", "level": 1}
	ItensServidor.kit_inicial(ch)
	Regras.por(D, ch.inventory, "ITM_MIN2_PEDRA_v01", 10)
	Regras.por(D, ch.inventory, "ITM_PO_ERVA_DOURADA_v01", 2)
	Regras.por(D, ch.inventory, "ITM_MACA_v01", 1)
	var it := ItensServidor.foto(ch)
	it.professions = Coleta.profs_padrao(D.game)
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": 36480, "y": 100480, "classe": "ini_guerreiro", "nome": "Teste", "itens": it})
	jogo.clima.hora_fixa = 12.0
	jogo.hud.visible = false
	var tela := jogo.get_viewport_rect().size
	var cabe := func(): return Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.janela.get_global_rect())
	jogo.abrir_loja("ferreiro")
	await get_tree().process_frame
	conf("Ferreiro: a janela abre em Comprar (ele também vende) com as abas da oficina", jogo.janela is JanelasNpc.Loja and jogo.janela.aba == "comprar" and achar(jogo.janela, "aba_forja") != null and achar(jogo.janela, "aba_fornalha") != null)
	achar(jogo.janela, "aba_forja").pressed.emit()
	await foto("forja")
	conf("Ferreiro → Forja (Arma / Armadura / Acessório / Ferramenta) e cabe na tela", jogo.janela is JanelasOficina.Producao and achar(jogo.janela, "cat_arma") != null and cabe.call(), jogo.janela.get_global_rect())
	conf("Forja sem materiais: CRIAR desligado com o que falta", achar(jogo.janela, "criar") != null and achar(jogo.janela, "criar").disabled)
	achar(jogo.janela, "cat_ferramenta").pressed.emit()
	await foto("forja_ferramenta")
	conf("Forja → Ferramenta: as receitas das ferramentas", jogo.janela.F.cat == "ferramenta" and jogo.janela.F.get("sel") != null, jogo.janela.F)
	achar(jogo.janela, "aba_fornalha").pressed.emit()
	await foto("fornalha")
	var bf := achar(jogo.janela, "fundir_FUN_PEDRA")
	conf("Fornalha: 10 pedras dão para fundir (botão ligado)", bf != null and not bf.disabled and cabe.call(), [bf, cabe.call(), jogo.janela.get_global_rect(), jogo.janela.get_combined_minimum_size(), jogo.janela._rolar.get_combined_minimum_size(), jogo.janela._rolar.custom_minimum_size, jogo.janela.corpo.get_combined_minimum_size()])
	jogo.abrir_loja("caldeirao")
	await foto("caldeirao")
	conf("Caldeirão do Alquimista: Poção de Vida P com os materiais = Produzir ligado", achar(jogo.janela, "produzir_REC_POCAO_VIDA_P") != null and not achar(jogo.janela, "produzir_REC_POCAO_VIDA_P").disabled and cabe.call())
	conf("receita sem material: Produzir desligado", jogo.janela.find_children("produzir_*", "Button", true, false).any(func(b): return b.disabled))
	jogo.abrir_loja("cura")
	await foto("curandeiro")
	conf("Curandeiro: curar e as bênçãos do padre", achar(jogo.janela, "curar") != null and achar(jogo.janela, "bencao_ataque") != null and cabe.call())
	jogo.abrir_loja("teleporteRegiao")
	await foto("teleporte")
	conf("Teleportador: as regiões para viajar (e cabe na tela, rolando)", jogo.janela is JanelasOficina.Teleporte and jogo.janela.find_children("tp_*", "Button", true, false).size() >= 50 and cabe.call())
	# pesca: o laguinho da vila e o minijogo
	jogo.janela.fechar()
	var c := Vector2(1096 * 32, 3100 * 32)
	jogo.pesca.spots = {"SPOT_INICIO_AER": {"x": 1096, "y": 3100, "fase": "aberto", "ate": 0}}
	jogo.heroi.por_em(c + Vector2(0, -40))
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	jogo.camera.global_position = jogo.heroi.global_position + jogo.camera.desvio
	jogo.pesca._desenhar(true)
	for i in 20:
		await get_tree().process_frame
	await foto("pesca_cardume")
	conf("o cardume do laguinho aparece (ondas + cardume)", jogo.pesca._vis.has("SPOT_INICIO_AER"))
	var fish: Dictionary = D.fishing.fish[0]
	jogo.pesca.pescando = {"sp": D.fishing.spots[0], "tx": c.x, "ty": c.y, "t0": 0, "bite": true, "roll": {"fish": fish, "kg": 1.2, "lv": 1, "value": 10}, "vara": "ITM_FERR_VARA_N01", "mordida_t": 0, "de": jogo.heroi.pos(), "escapa_t": Time.get_ticks_msec() + 99999}
	jogo.pesca._abrir_minijogo(jogo.pesca.pescando.roll)
	await foto("pesca_minijogo")
	conf("o minijogo cabe na tela", Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.pesca.jogo_ui.get_global_rect()), jogo.pesca.jogo_ui.get_global_rect())
	# fazenda 8×8 com plantas em etapas diferentes (uma regada)
	jogo.pesca.parar(false)
	var fx := 1150
	var fy := 3135
	var agora := int(Time.get_unix_time_from_system() * 1000)
	jogo.fazendas.fazendas = {"fazT": {"id": "fazT", "kind": "P", "x": fx, "y": fy, "size": 8, "ownerNick": "Teste", "auth": []}}
	jogo.itens.fazenda = {"plantas": {"fazT|1,1": {"crop": "TRIGO", "regas": 0, "ultRega": 0}, "fazT|2,1": {"crop": "TRIGO", "regas": 1, "ultRega": agora}, "fazT|3,1": {"crop": "TRIGO", "readyAt": agora}, "fazT|5,2": {"crop": "CENOURA", "readyAt": agora}}}
	jogo.heroi.por_em(Vector2((fx + 6) * 32, (fy + 3) * 32))
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	jogo.camera.global_position = jogo.heroi.global_position + jogo.camera.desvio
	jogo.fazendas.desenhar(true)
	for i in 20:
		await get_tree().process_frame
	await foto("fazenda")
	conf("a fazenda aparece (chão, cerca, espantalho e as plantas)", jogo.fazendas._vis.has("fazT"))
	# janela de Habilidades (K) com cristais
	jogo.hud.nivel = 8
	jogo.abrir_janela("habilidades")
	var chh := {"classId": "ini_guerreiro", "level": 8}
	var skh: Dictionary = Hab.spec(D, chh).skills[1]
	jogo.janela.livro = {"barra": Hab.barra(D, chh), "barSet": 0, "passBar": [null, null, null], "talents": {skh.id: {"verde": Talentos.grupos(skh)[0].options[0].key}}, "fragmentos": 3, "gastos": 1}
	jogo.janela.atualizar()
	await foto("habilidades")
	conf("janela de Habilidades cabe na tela", Rect2(Vector2.ZERO, tela).grow(2).encloses(jogo.janela.get_global_rect()), jogo.janela.get_global_rect())
	jogo.janela.sel = skh.id
	jogo.janela.atualizar()
	await foto("habilidades_cristais")
	conf("detalhe da habilidade com os cristais", jogo.janela.find_child("cristal_verde_*", true, false) != null)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
