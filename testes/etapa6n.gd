extends Node
# TESTE DA ETAPA 6, PARTE 4c (jogo + servidor de verdade, sem tela): o ESPANTALHO (janela da fazenda: taxa já paga, autorizar um nick,
# leilão aberto e cancelado) e os ANIMAIS (soltar o Galo pela mochila, ele aparece andando na fazenda, alimentar, abater).
# Rodar: testes/rodar.sh etapa6n

var ok := 0
var falhas := 0
var processos := []
var jogo: Jogo

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(800))

func esperar(f: Callable, s := 8.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func dar(id: String, q := 1) -> void:
	var antes := Regras.contar(jogo.itens.inventory, id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q})
	await esperar(func(): return Regras.contar(jogo.itens.inventory, id) >= antes + q, 3.0)

func botao(nome: String) -> Button:
	return jogo.janela.find_child(nome, true, false) as Button if is_instance_valid(jogo.janela) else null

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6n_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 24400 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Criadora", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.x = float(est.x) + 1600
	await Rede.pedir("admin:ir", {"x": est.x, "y": est.y})
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	var perg: String = D.farm.pergaminhos.P
	await dar(perg)
	await jogo.fazendas.iniciar_obra(perg)
	for fase in D.game.construcao.fazendas.P.fases:
		for id in fase:
			await dar(id, int(fase[id]))
		jogo.interagir()
		await get_tree().create_timer(0.4).timeout
	await esperar(func(): return jogo.fazendas.fazendas.size() == 1, 3.0)
	var f: Dictionary = jogo.fazendas.fazendas.values()[0]
	var es: Dictionary = D.farm.plots.P.layout.espantalho
	jogo.heroi.por_em(Vector2((float(f.x) + float(es.x)) * 32, (float(f.y) + float(es.y)) * 32 + 20))
	await get_tree().create_timer(0.3).timeout
	conf("perto do espantalho: \"Fazenda (F)\"", jogo._dica.text == "Fazenda (F)", jogo._dica.text)
	jogo.interagir()
	await get_tree().process_frame
	conf("a janela da fazenda abre (taxa paga: botão desligado)", jogo.janela is FazendasCliente.Espantalho and botao("taxa") != null and botao("taxa").disabled)
	(jogo.janela.find_child("nick", true, false) as LineEdit).text = "Vizinha"
	botao("autorizar").pressed.emit()
	conf("autorizar \"Vizinha\" pela janela", await esperar(func(): return jogo.fazendas.fazendas[f.id].get("auth", []).has("Vizinha"), 3.0))
	await get_tree().process_frame
	botao("leiloar_24").pressed.emit()
	conf("abrir leilão de 24 h pela janela", await esperar(func(): return jogo.fazendas.lotes.size() == 1, 3.0))
	await esperar(func(): return botao("cancelar") != null, 2.0)
	conf("com leilão: o botão Cancelar aparece", botao("cancelar") != null)
	if botao("cancelar"):
		botao("cancelar").pressed.emit()
	conf("cancelar o leilão", await esperar(func(): return jogo.fazendas.lotes.is_empty(), 3.0))
	jogo.janela.fechar()
	# animais
	await dar("ITM_GALO_ANIMAL_v01")
	jogo.heroi.por_em(Vector2((float(f.x) + 1.5) * 32, (float(f.y) + 1.5) * 32))
	await get_tree().process_frame
	await jogo.fazendas.soltar_animal("ITM_GALO_ANIMAL_v01")
	conf("soltar o Galo pela mochila: ele entra na fazenda (servidor)", await esperar(func(): return jogo.itens.get("fazenda", {}).get("animais", {}).size() == 1, 3.0))
	var aid: String = jogo.itens.fazenda.animais.keys()[0]
	jogo.fazendas.desenhar(true)
	await get_tree().process_frame
	var bicho = null
	for v in jogo.fazendas._vis.values():
		if v.no.has_meta("objs"):
			for o in v.no.get_meta("objs").get_children():
				if o.has_meta("animal"):
					bicho = o
	conf("o Galo aparece andando na fazenda", bicho != null)
	jogo._por_janela(FazendasCliente.JanelaAnimal.new(jogo, aid))
	await get_tree().process_frame
	conf("janela do animal: sem alimento na mochila, sem botão de dar", botao("alimentar_ITM_RACAO_v01") == null and botao("abater") != null)
	await dar("ITM_RACAO_v01")
	jogo.janela.atualizar()
	await get_tree().process_frame
	botao("alimentar_ITM_RACAO_v01").pressed.emit()
	conf("dar a ração: o alimento sobe", await esperar(func(): return int(jogo.itens.fazenda.animais[aid].get("food", 0)) > 0, 3.0))
	botao("abater").pressed.emit()
	conf("abater: a carne entra na mochila e o animal sai", await esperar(func(): return jogo.itens.fazenda.animais.is_empty() and Regras.contar(jogo.itens.inventory, "ITM_CARNE_GALINHA_v01") > 0, 3.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
