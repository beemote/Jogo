extends Node
# TESTE DA ETAPA 8, PARTE 2 (servidor de verdade): EVOLUÇÃO DA GUILDA — doar ouro dá Fundos e pontos (sem limite) e sobe o nível da guilda
# (a conta de servidor.json → social.guilda.niveis); o nome da guilda muda de cor no nível 5 (os outros veem); talentos (líder, 1 ponto por
# nível, nível mínimo) viram bônus do servidor; estandarte gasta Fundos; trocar talentos; Pedidos da Semana (entregar material); missão
# entregue conta contribuição (limite do dia); Loja da Guilda com Moedas (nível da guilda, pet com nível de contribuição e 1 por dia);
# janela do Mestre da Guilda e aba Evolução. Rodar: testes/rodar.sh etapa8b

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

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa8b_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 25300 + randi() % 300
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
	await B.pedir("conta:convidado")
	var pb: Dictionary = await B.pedir("pers:criar", {"nome": "Bento", "classe": "ini_guerreiro", "faccao": "aerith"})
	await B.pedir("pers:entrar", {"id": pb.personagem.id})
	B.mandar_rapido("pos", {"x": est.x + 40, "y": est.y, "dir": "left", "anim": "idle", "mapa": "mundo"})
	var GD: Dictionary = Dados.obter("servidor").social.guilda
	var N: Dictionary = GD.niveis
	await Rede.pedir("admin:ouro", {"qtd": 200000})
	# ---------------- Mestre da Guilda: criar
	jogo.abrir_loja("guildaMestre")
	await pausa(0.5)
	conf("Mestre da Guilda sem guilda: formulário de criar", jogo.janela is JanelasSocial.MestreGuilda and botao("criar_guilda") != null)
	(jogo.janela.find_child("guilda_nome", true, false) as LineEdit).text = "Lobos do Norte"
	(jogo.janela.find_child("guilda_tag", true, false) as LineEdit).text = "LOBO"
	botao("criar_guilda").pressed.emit()
	conf("criar pela janela do Mestre: a guilda existe e a loja aparece", await esperar(func(): return jogo.social.guilda is Dictionary and botao("comprar_ITM_POCAO_VIDA_P_v01") != null, 5.0))
	var r: Dictionary = await Rede.pedir("guilda:evo")
	var E: Dictionary = r.evo
	conf("guilda nova: nível 1, XP para o 2 = %d (xpBase), cor do nível 1, vagas %d, %d Pedidos da Semana" % [int(N.xpBase), int(N.vagasBase), int(GD.pedidos.porSemana)],
		int(E.nivel) == 1 and int(E.xpProx) == int(N.xpBase) and E.cor == "#b9c2cc" and int(E.vagas) == int(N.vagasBase) and E.pedidos.lista.size() == int(GD.pedidos.porSemana), E)
	conf("os Pedidos da Semana são os mesmos se pedir de novo (sorteio pela semana)", JSON.stringify((await Rede.pedir("guilda:evo")).evo.pedidos) == JSON.stringify(E.pedidos))
	# ---------------- doar: Fundos e pontos sem limite → sobe de nível
	var ouro0 := int(jogo.itens.bronze)
	var opp := float(GD.contrib.ouroPorPonto)
	r = await Rede.pedir("guilda:doar", {"bronze": 5000})
	var xp_n2 := 5000 / opp - float(N.xpBase)
	conf("doar 5.000 de ouro: o ouro sai, +5.000 Fundos, %d pontos → guilda nível 2 (sobram %d de XP)" % [5000 / opp, xp_n2], r.get("ok", false) and int(r.evo.nivel) == 2 and int(r.evo.xp) == int(xp_n2) and int(r.evo.fundos) == 5000
		and await esperar(func(): return int(jogo.itens.bronze) == ouro0 - 5000), [r, jogo.itens.bronze])
	conf("…e as Moedas do jogador (1 por ponto): %d" % (5000 / opp), int(r.evo.eu.moedas) == int(5000 / opp), r.evo.eu)
	conf("…o aviso de nível chega a todos da guilda", await esperar(func(): return jogo._msg.text.contains("nível 2")), jogo._msg.text)
	conf("doar mais do que tem: recusado", "não tem esse ouro" in str((await Rede.pedir("guilda:doar", {"bronze": 99999999})).get("erro", "")))
	# ---------------- talentos
	conf("talento de nível 5 na guilda nível 2: recusado", "libera no nível 5" in str((await Rede.pedir("guilda:talento", {"id": "vigor"})).get("erro", "")))
	r = await Rede.pedir("guilda:talento", {"id": "sabedoria"})
	conf("o líder põe 1 ponto em Sabedoria (+1%% de XP): vira bônus do servidor no personagem", r.get("ok", false) and int(r.evo.talentos.sabedoria) == 1 and int(r.evo.pontosLivres) == 0, r)
	conf("sem pontos livres: recusado", "Sem pontos" in str((await Rede.pedir("guilda:talento", {"id": "fortuna"})).get("erro", "")))
	# ---------------- estandarte e trocar talentos
	var e0: Dictionary = GD.estandartes[0]
	r = await Rede.pedir("guilda:estandarte", {"id": e0.id})
	conf("erguer o %s: gasta %d Fundos" % [e0.nome, int(e0.fundos)], r.get("ok", false) and int(r.evo.fundos) == 5000 - int(e0.fundos) and r.evo.estandarte is Dictionary, r)
	conf("outro estandarte com um erguido: recusado", "Já tem um estandarte" in str((await Rede.pedir("guilda:estandarte", {"id": GD.estandartes[1].id})).get("erro", "")))
	var f0 := 5000 - int(e0.fundos)
	r = await Rede.pedir("guilda:talentosTrocar")
	conf("trocar talentos: devolve o ponto e gasta %d Fundos" % int(GD.trocarTalentosFundos), r.get("ok", false) and r.evo.talentos.is_empty() and int(r.evo.fundos) == f0 - int(GD.trocarTalentosFundos) and int(r.evo.pontosLivres) == 1, r)
	# ---------------- Pedidos da Semana
	var p0: Dictionary = E.pedidos.lista[0]
	await Rede.pedir("admin:dar", {"item": p0.item, "qtd": 10})
	var mo0 := int((await Rede.pedir("guilda:evo")).moedas)
	r = await Rede.pedir("guilda:pedido", {"i": 0})
	var pts := 10 * float(p0.pontos)
	conf("entregar 10× %s no pedido: sai da mochila, %s pontos e Fundos" % [p0.item, pts], r.get("ok", false) and int(r.qtd) == 10 and int(r.evo.pedidos.lista[0].feito) == 10
		and await esperar(func(): return Regras.contar(jogo.itens.inventory, p0.item) == 0), r)
	conf("…as Moedas sobem %d" % floori(pts), int((await Rede.pedir("guilda:evo")).moedas) == floori(mo0 + pts))
	conf("entregar sem ter o item: recusado", "não tem" in str((await Rede.pedir("guilda:pedido", {"i": 0})).get("erro", "")))
	# ---------------- missão entregue conta contribuição (automática, limite do dia)
	var hoje0 := int((await Rede.pedir("guilda:evo")).evo.eu.hoje)
	await Rede.pedir("missao:aceitar", {"id": "AER_T01"})
	jogo.abrir_janela("personagem")
	jogo.abrir_janela("personagem")
	await pausa(0.5)
	r = await Rede.pedir("missao:entregar", {"id": "AER_T01"})
	conf("missão entregue: +%d pontos de contribuição de hoje (contrib.pontos.missao)" % int(GD.contrib.pontos.missao), r.has("recompensa") and int((await Rede.pedir("guilda:evo")).evo.eu.hoje) == hoje0 + int(GD.contrib.pontos.missao), r)
	# ---------------- Loja da Guilda
	var mo := int((await Rede.pedir("guilda:evo")).moedas)
	r = await Rede.pedir("guilda:lojaComprar", {"item": "ITM_POCAO_VIDA_P_v01", "qtd": 2})
	conf("Loja da Guilda: 2 Poções de Vida P por 30 Moedas", r.get("ok", false) and int(r.moedas) == mo - 30, r)
	conf("item de guilda nível 3 na guilda nível 2: recusado", "nível 3" in str((await Rede.pedir("guilda:lojaComprar", {"item": "ITM_PERGAMINHO_XP_v01"})).get("erro", "")))
	# ---------------- nível 5: a cor do nome muda (os outros veem)
	var falta := 0.0
	E = (await Rede.pedir("guilda:evo")).evo
	falta = float(E.xpProx) - float(E.xp)
	for n in range(int(E.nivel) + 1, 5):
		falta += roundf(float(N.xpBase) * pow(float(N.cresce), n - 1))
	await Rede.pedir("guilda:doar", {"bronze": int(ceilf(falta * opp)) + 2})
	E = (await Rede.pedir("guilda:evo")).evo
	var cor5 := ""
	for par in N.cores:
		if int(par[0]) <= 5:
			cor5 = str(par[1])
	conf("doando o que faltava: guilda nível 5 (vagas %d, baú %d)" % [int(N.vagasBase) + int(N.vagasPorNivel) * 4, int(N.bauBase) + int(N.bauPor5Niveis)], int(E.nivel) == 5 and int(E.vagas) == int(N.vagasBase) + int(N.vagasPorNivel) * 4 and int(E.bauEspacos) == int(N.bauBase) + int(N.bauPor5Niveis), E)
	conf("…o nome da guilda em cima da Aninha muda para a cor do nível 5 (%s) para o Bento" % cor5, await esperar(func(): return avisos(B, "jog+").any(func(x): return x.d.id == jogo.jid and x.d.get("guildaCor") == cor5)), avisos(B, "jog+").map(func(x): return x.d.get("guildaCor")))
	r = await Rede.pedir("guilda:lojaComprar", {"item": "ITM_PET_SLIME_01_v01"})
	conf("pet com contribuição nível ≥ 2: comprado (1 por dia)", r.get("ok", false) and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_PET_SLIME_01_v01") == 1), r)
	conf("2º pet no mesmo dia: recusado", "pet hoje" in str((await Rede.pedir("guilda:lojaComprar", {"item": "ITM_PET_SLIME_02_v01"})).get("erro", "")))
	# ---------------- janela: aba Evolução
	jogo.abrir_janela("social")
	await pausa(0.3)
	botao("aba_guilda").pressed.emit()
	await pausa(0.2)
	botao("guilda_evo").pressed.emit()
	conf("aba Evolução: barra de XP, talentos com +1, doar, estandartes e pedidos", await esperar(func(): return jogo.janela.find_child("xp_guilda", true, false) != null and botao("talento_vigor") != null and botao("doar") != null, 5.0))
	botao("talento_vigor").pressed.emit()
	conf("tocar +1 em Vigor: o servidor guarda", await esperar(func(): return int((jogo.janela.evo if jogo.janela.evo is Dictionary else {}).get("talentos", {}).get("vigor", 0)) == 1, 5.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
