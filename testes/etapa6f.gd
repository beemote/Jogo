extends Node
# TESTE DA ETAPA 6, PARTE 3d (jogo + servidor de verdade, sem tela): coletar no mapa pelo JOGO — perto de uma árvore/pedra/erva aparece
# a dica "Cortar/Minerar/Colher (F)", F começa a barra de progresso, no fim o jogo pede e o servidor põe o recurso na mochila; o ponto
# sem carga some (e a colisão dele também). Rodar: testes/rodar.sh etapa6f

var ok := 0
var falhas := 0
var processos := []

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

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6f_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 22300 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Lenhadora", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var A := TesteColeta.achar_ponto(Mapa.new(), D)
	var tp: Dictionary = await Rede.pedir("npc:teleRegiao", {"regiao": A[0]})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.faccao = "aerith"
	est.x = tp.x
	est.y = tp.y
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	var pt: Dictionary = A[1]
	var kind: String = A[2]
	await esperar(func(): return jogo.mundo.pendentes() == 0, 10.0)
	for i in 4:   # anda até o ponto (devagar, como andando) e para embaixo dele
		jogo.heroi.por_em(lerp(Vector2(tp.x, tp.y), Vector2(float(pt.x), float(pt.y) + 26), (i + 1) / 4.0))
		await get_tree().create_timer(0.4).timeout
	await esperar(func(): return jogo.coleta.perto() != null, 3.0)
	var no = jogo.coleta.perto()
	conf("perto do ponto de coleta (%s): o jogo acha o ponto (%s)" % [pt.id, kind], no is Dictionary and no.no.get_meta("oid") == pt.oid, [no, pt])
	await get_tree().process_frame
	conf("a dica mostra \"%s (F)\"" % ColetaCliente.VERBO[kind], jogo._dica.visible and jogo._dica.text == ColetaCliente.VERBO[kind] + " (F)", jogo._dica.text)
	var msgs := []
	jogo.mensagem.connect(func(t): msgs.append(t))
	jogo.interagir()
	conf("sem a ferramenta: o jogo avisa para equipar", msgs.size() and "Equipe" in msgs[-1], msgs)
	var ferr: String = {"mining": "ITM_FERR_PICARETA_N01", "lumber": "ITM_FERR_MACHADO_N01", "herbs": "ITM_FERR_FOICE_N01"}[kind]
	await Rede.pedir("admin:dar", {"item": ferr})
	await esperar(func(): return Regras.contar(jogo.itens.inventory, ferr) == 1, 3.0)
	var k := -1
	for i in jogo.itens.inventory.size():
		if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == ferr:
			k = i
	await Rede.pedir("inv:equipar", {"i": k})
	await esperar(func(): return ferr in jogo.itens.get("equipment", {}).values(), 3.0)
	var antes: int = jogo.itens.inventory.filter(func(s): return s != null).size()
	jogo.interagir()
	conf("F: começa a barra de progresso (%s…)" % ColetaCliente.LABEL[kind], not jogo.coleta.coletando.is_empty() and msgs[-1].begins_with(ColetaCliente.LABEL[kind]), msgs.slice(-1))
	conf("coletando: a dica some (não coleta duas vezes)", await esperar(func(): return not jogo._dica.visible, 1.0))
	conf("no fim o servidor põe o recurso na mochila (\"+1 …\")", await esperar(func(): return jogo.itens.inventory.filter(func(s): return s != null).size() > antes, 8.0) and await esperar(func(): return msgs[-1].begins_with("+"), 2.0), msgs.slice(-2))
	conf("a barra acaba e o ponto continua (com cargas)", await esperar(func(): return jogo.coleta.coletando.is_empty(), 2.0) and jogo.coleta.perto() != null)
	# o ponto sem carga some (aviso do servidor) e a colisão dele também
	var o: Node2D = no.no
	jogo.coleta.sumidos[str(pt.oid)] = ColetaCliente.agora() + 60000
	jogo.coleta._esconder_sumidos()
	conf("ponto sem carga: some do mapa e sai da lista de perto", not o.visible and (jogo.coleta.perto() == null or jogo.coleta.perto().no != o))
	jogo.coleta.sumidos[str(pt.oid)] = ColetaCliente.agora() - 1
	jogo.coleta._esconder_sumidos()
	conf("quando a carga volta: aparece de novo", o.visible)
	# andar no meio cancela
	await get_tree().create_timer(2.0).timeout
	jogo.interagir()
	jogo.heroi.por_em(jogo.heroi.position + Vector2(30, 0))
	conf("andar no meio da coleta: para", await esperar(func(): return jogo.coleta.coletando.is_empty(), 2.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
