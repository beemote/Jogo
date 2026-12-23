extends Node
# TESTE DA ETAPA 8, PARTE 5 (servidor de verdade, dois aparelhos): EVENTOS DIÁRIOS — inscrição fechada fora do horário; o administrador abre
# (evento:forcar, tempos curtos); inscrever pela janela do Mestre da Arena; a GUERRA DE TIMES leva os dois ao campo, em times opostos; lá dentro
# o PvP vale sem PK (sem pecado, sem poça); derrubar o adversário dá ponto ao time; quem cai não renasce na vila e volta sozinho no campo; no fim
# os prêmios (ouro e XP) e a volta para onde estava. A CAÇADA forma o par caçador × presa e a presa pontua pela distância do centro.
# Rodar: testes/rodar.sh etapa8e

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

func cliente(nome: String) -> Node:
	var raiz := Node.new()
	raiz.name = nome
	get_tree().root.add_child(raiz)
	var r: Node = load("res://comum/rede.gd").new()
	r.name = "Rede"
	r.set_meta("avisos", [])
	r.mensagem.connect(func(t, d): r.get_meta("avisos").append({"t": t, "d": d}))
	raiz.add_child(r)
	get_tree().set_multiplayer(SceneMultiplayer.new(), raiz.get_path())
	return r

func ligar(r: Node, porta: int) -> bool:
	for i in 60:
		if await r.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			return true
		await get_tree().create_timer(0.5).timeout
	return false

func esperar(f: Callable, s := 5.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func avisos(r: Node, t: String) -> Array:
	return r.get_meta("avisos").filter(func(x): return x.t == t)

func ultimo(r: Node, t: String) -> Dictionary:
	var l := avisos(r, t)
	return l.back().d if l.size() else {}

func pausa(s: float) -> void:
	await get_tree().create_timer(s).timeout

func botao(nome: String) -> Button:
	return jogo.janela.find_child(nome, true, false) as Button if is_instance_valid(jogo.janela) else null

func atacar_ate(r: Node, jid: String, f: Callable, s := 60.0) -> bool:   # ataca o jogador (respeitando a recarga) até f() valer
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		var x: Dictionary = await r.pedir("atacar", {"alvo": jid})
		await pausa(maxf(0.05, float(x.get("falta", x.get("recargaMs", 300))) / 1000.0))
	return f.call()

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com,bento@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa8e_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 26200 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Aninha", "classe": "ini_mago", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	var B := cliente("B")
	await ligar(B, porta)
	await B.pedir("conta:criar", {"email": "bento@teste.com", "senha": "senha12345"})
	var pb: Dictionary = await B.pedir("pers:criar", {"nome": "Bento", "classe": "ini_guerreiro", "faccao": "aerith"})
	var eb: Dictionary = await B.pedir("pers:entrar", {"id": pb.personagem.id})
	var jb := str(eb.estado.jid)
	await Rede.pedir("admin:nivel", {"nivel": 40})
	var EV: Dictionary = Dados.obter("eventos")
	var campo := Vector2(float(EV.campo.centro[0]) * 32 + 16, float(EV.campo.centro[1]) * 32 + 16)
	var inicio_a := jogo.heroi.pos()
	conf("inscrição fora do horário: recusada", "abrem" in str((await B.pedir("evento:entrar", {"tipo": "guerra"})).get("erro", "")))
	conf("só o administrador abre um evento na hora", "administrador" in str((await B.pedir("evento:forcar", {"tipo": "outro"})).get("erro", "")) or "desconhecido" in str((await B.pedir("evento:forcar", {"tipo": "outro"})).get("erro", "")))
	var r: Dictionary = await Rede.pedir("evento:forcar", {"tipo": "guerra", "inscricaoSeg": 2, "contagemSeg": 2, "duracaoSeg": 60})
	conf("o administrador abre a Guerra de Times (inscrições abertas para todos)", r.get("ok", false) and r.fase == "inscricao" and await esperar(func(): return avisos(B, "aviso").any(func(x): return "inscrições abertas" in str(x.d.texto))), r)
	jogo.abrir_loja("eventos")
	conf("Mestre da Arena: a janela com o botão Inscrever-se", await esperar(func(): return jogo.janela is EventosCliente.JanelaArena and botao("entrar_guerra") != null, 5.0))
	botao("entrar_guerra").pressed.emit()
	conf("inscrever pela janela", await esperar(func(): return jogo.eventos.eventos.get("guerra", {}).get("inscrito", false), 3.0))
	r = await B.pedir("evento:entrar", {"tipo": "guerra"})
	conf("o Bento se inscreve; inscrever de novo: recusado", r.get("ok", false) and "já está inscrito" in str((await B.pedir("evento:entrar", {"tipo": "guerra"})).get("erro", "")), r)
	jogo.janela.fechar()
	jogo.janela = null
	conf("na hora: os dois vão para o campo (o servidor teleporta)", await esperar(func(): return jogo.heroi.pos().distance_to(campo) < 40 * 32 and avisos(B, "evento:ir").any(func(x): return x.d.get("inicio")), 12.0), [jogo.heroi.pos() / 32, campo / 32])
	var eu = jogo.eventos.meu()
	var eb2: Dictionary = ultimo(B, "evento:estado")
	conf("times opostos (Vermelho × Azul)", eu is Dictionary and eb2.get("eu") is Dictionary and eu.eu.time != eb2.eu.time, [eu, eb2.get("eu")])
	var pb_ir: Dictionary = ultimo(B, "evento:ir")
	await B.pedir("admin:ir", {"x": jogo.heroi.pos().x + 60, "y": jogo.heroi.pos().y})
	await pausa(0.3)
	conf("no evento ataca o adversário SEM ligar o PK", (await Rede.pedir("atacar", {"alvo": jb})).get("ok", false))
	conf("derruba o Bento: +1 para o time da Aninha", await atacar_ate(Rede, jb, func(): return avisos(B, "jog:morte").size() > 0, 60.0) and await esperar(func(): return int(jogo.eventos.eventos.guerra.get("placar", {}).get(eu.eu.time, 0)) == 1, 3.0), jogo.eventos.eventos.guerra.get("placar"))
	conf("…sem PK: nada de pecado nem poça", float(jogo.pvp.pk.get("pecado", 0)) == 0 and jogo.pvp.pocas.is_empty())
	conf("quem cai no evento não renasce na vila", "volta sozinho" in str((await B.pedir("jog:renascer")).get("erro", "")))
	conf("…volta sozinho no campo depois de renascerSeg", await esperar(func(): return avisos(B, "evento:ir").any(func(x): return x.d.get("renascer")), 10.0))
	var ouro0 := int(jogo.itens.get("bronze", 0))
	await Rede.pedir("evento:terminar", {"tipo": "guerra"})
	var P: Dictionary = EV.eventos.guerra.premios
	conf("fim: a Aninha (time vencedor) ganha %d de ouro e volta para onde estava" % int(P.vencedor.ouro), await esperar(func(): return int(jogo.itens.get("bronze", 0)) == ouro0 + int(P.vencedor.ouro) and jogo.heroi.pos().distance_to(inicio_a) < 64, 5.0), [jogo.itens.get("bronze"), ouro0, jogo.heroi.pos(), inicio_a])
	conf("…o Bento recebe o resultado de perdedor", await esperar(func(): return avisos(B, "evento:fim").any(func(x): return x.d.resultado == "perdedor"), 3.0))
	# ---------------- Caçada
	await Rede.pedir("evento:forcar", {"tipo": "cacada", "inscricaoSeg": 1, "contagemSeg": 1, "duracaoSeg": 30})
	await Rede.pedir("evento:entrar", {"tipo": "cacada"})
	await B.pedir("evento:entrar", {"tipo": "cacada"})
	conf("Caçada: um caçador e uma presa, cada um com o outro de alvo", await esperar(func(): var e = jogo.eventos.meu(); return e is Dictionary and e.tipo == "cacada" and e.eu.alvo == jb, 10.0), jogo.eventos.meu())
	var papel: String = jogo.eventos.meu().eu.papel
	conf("…a presa ganha pontos pela distância do centro", await esperar(func(): var e = jogo.eventos.meu(); var eb3: Dictionary = ultimo(B, "evento:estado"); return (int(e.eu.pontos) if papel == "presa" else int(eb3.get("eu", {}).get("pontos", 0))) > 0, 8.0))
	await Rede.pedir("evento:terminar", {"tipo": "cacada"})
	conf("fim da Caçada: os dois recebem o resultado", await esperar(func(): return avisos(B, "evento:fim").filter(func(x): return x.d.tipo == "cacada").size() == 1, 3.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
