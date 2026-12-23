extends Node
# TESTE DA ETAPA 7 (jogo + servidor de verdade, sem tela): MISSÕES E CONQUISTAS — o personagem novo de classe inicial faz o tutorial; o
# Mestre Aldric (perto de onde se nasce) tem "!" em cima; a conversa mostra a missão; aceitar fora da fila recusa; aceitar a 1ª; abrir a
# janela pedida (C) deixa a missão pronta ("?"); entregar paga a recompensa dos DADOS (XP e itens); conquista de nível resgatada sozinha;
# o servidor vê a região; missão de matar não entrega antes do servidor ver. Rodar: testes/rodar.sh etapa7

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

func botao(nome: String) -> Button:
	return jogo.janela.find_child(nome, true, false) as Button if is_instance_valid(jogo.janela) else null

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa7_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 24700 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Aprendiz", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await esperar(func(): return jogo.missoes.tutorial, 5.0)
	conf("personagem novo de classe inicial: faz o tutorial (o servidor diz)", jogo.missoes.tutorial)
	conf("Aldric oferece a 1ª missão (O seu lado)", jogo.missoes.do_npc("AER_ALDRIC").disponiveis.any(func(q): return q.id == "AER_T01"))
	await get_tree().create_timer(1.0).timeout
	var aldric: Node2D = null
	for o in jogo.mundo.npcs:
		if o.get_meta("npc").get("quest") == "AER_ALDRIC":
			aldric = o
	conf("o Mestre Aldric está perto de onde se nasce, com \"!\" em cima", aldric != null and aldric.get_node_or_null("MarcaMissao") != null and aldric.get_node("MarcaMissao").get_meta("m") == "!", [aldric, aldric.get_node_or_null("MarcaMissao") if aldric else null])
	conf("aceitar a 2ª antes da 1ª (fila única): recusado", "Primeiro conclua" in str((await Rede.pedir("missao:aceitar", {"id": "AER_T02"})).get("erro", "")))
	jogo.heroi.por_em(aldric.position + Vector2(0, 30))
	await get_tree().process_frame
	jogo.falar(aldric.get_meta("npc"))
	await get_tree().process_frame
	conf("falar com Aldric: a conversa mostra a missão", jogo.janela is JanelasMissoes.ConversaMissao and botao("ver_AER_T01") != null)
	botao("ver_AER_T01").pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	botao("aceitar").pressed.emit()
	conf("aceitar: a missão fica ativa (servidor)", await esperar(func(): return "AER_T01" in jogo.missoes.aceitas, 3.0))
	await get_tree().process_frame
	conf("o rastreador mostra a missão e o objetivo", jogo._hud.get_node("Rastreador").get_child_count() >= 2)
	conf("ainda não pronta (falta abrir a janela do Personagem)", not jogo.missoes.pronta(MissoesCliente.por_id("AER_T01")))
	jogo.abrir_janela("personagem")
	conf("abrir a janela do Personagem (C): a missão fica pronta", jogo.missoes.pronta(MissoesCliente.por_id("AER_T01")))
	jogo.abrir_janela("personagem")
	await get_tree().create_timer(1.0).timeout
	conf("Aldric agora tem \"?\" (entregar)", aldric.get_node_or_null("MarcaMissao") != null and aldric.get_node("MarcaMissao").get_meta("m") == "?")
	var xp0 := int(jogo.hud.xp) if "xp" in jogo.hud else 0
	var pocoes0 := Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01")
	jogo.falar(aldric.get_meta("npc"))
	await get_tree().process_frame
	botao("entregar_AER_T01").pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	botao("confirmar_entregar").pressed.emit()
	conf("entregar: paga a recompensa dos dados (3 Poções de Vida P)", await esperar(func(): return "AER_T01" in jogo.missoes.pagas and Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01") == pocoes0 + 3, 3.0), [jogo.missoes.pagas, Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01")])
	conf("entregar de novo: recusado", "já foi entregue" in str((await Rede.pedir("missao:entregar", {"id": "AER_T01"})).get("erro", "")))
	# missão de matar: o servidor confere
	await jogo.missoes.aceitar("AER_T02")
	conf("a próxima da fila (AER_T02) pode ser aceita agora", "AER_T02" in jogo.missoes.aceitas)
	# conquista de nível: resgatada sozinha
	await Rede.pedir("admin:nivel", {"nivel": 5})
	conf("nível 5: a conquista \"Nível 5\" é resgatada sozinha (servidor confere)", await esperar(func(): return "NIVEL_5" in jogo.missoes.conquistas, 8.0), jogo.missoes.conquistas)
	conf("conquista de 50 monstros sem ter matado: recusada", "ainda não vê" in str((await Rede.pedir("conquista:resgatar", {"id": "MORTES_50"})).get("erro", "")))
	# região vista pelo servidor
	var outra: String = "REG_AER_11"
	var tw: Array = D.world.net.towns[outra]
	await Rede.pedir("admin:ir", {"x": float(tw[0]) * 32, "y": float(tw[1]) * 32})
	jogo.heroi.por_em(Vector2(float(tw[0]) * 32, float(tw[1]) * 32))
	await get_tree().create_timer(2.6).timeout
	var pr: Dictionary = await Rede.pedir("missao:progresso")
	conf("o servidor viu você chegar em %s (contador da região)" % outra, pr.get("stats", {}).has("regiao:" + outra), pr.get("stats"))
	conf("falar com loja longe de cidade: recusado", (await Rede.pedir("missao:falar", {"npc": "AER_ALDRIC"})).has("erro"))
	jogo.abrir_janela("missoes")
	await get_tree().process_frame
	conf("janela de Missões (J) abre com as ativas", jogo.janela is JanelasMissoes.Missoes and botao("abandonar_AER_T02") != null)
	botao("aba_conquistas").pressed.emit()
	await get_tree().process_frame
	conf("aba Conquistas mostra a lista", jogo.janela.corpo.get_child_count() > 10)
	jogo.abrir_janela("bestiario")
	await get_tree().process_frame
	conf("Bestiário (B) abre", jogo.janela is LivroBestiario)
	var rk: Dictionary = await Rede.pedir("ranking:ver", {"aba": "nivel"})
	conf("ranking de nível: o personagem aparece (eu: %s)" % str(rk.get("eu")), rk.get("ok", false) and rk.get("l", []).any(func(x): return x.nome == "Aprendiz") and rk.get("eu") is Dictionary, rk)
	var rc: Dictionary = await Rede.pedir("ranking:ver", {"aba": "conquistas"})
	conf("ranking de conquistas: conta as resgatadas", rc.get("l", []).any(func(x): return x.nome == "Aprendiz"), rc)
	jogo.abrir_loja("ranking")
	await esperar(func(): return jogo.janela is JanelasMissoes.Ranking and not jogo.janela.dados.is_empty(), 3.0)
	conf("NPC do Ranking: a janela com as abas", jogo.janela is JanelasMissoes.Ranking and jogo.janela.find_child("aba_profissoes", true, false) != null)
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
