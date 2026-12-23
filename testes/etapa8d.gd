extends Node
# TESTE DA ETAPA 8, PARTE 4 (servidor de verdade, dois aparelhos): PvP E PK — sem PK não ataca; zona verde (vila) ninguém ataca; o alvo com PK
# desligado não apanha; com os dois de PK, o golpe é do SERVIDOR (dano com a defesa do alvo) e quem bateu fica rosa (não desliga o PK);
# matar quem não revidou = PK: pecado, nome vermelho e POÇA DE SANGUE; denunciar na poça (1 por pessoa) marca o assassino; ele morre e vai
# a JULGAMENTO: convocação da fila de jurados, sala com chat do júri, suborno aceito pelo juiz, pena → PRISÃO (vai para a cela, não sai,
# não fala no global, a posição fora da cela não vale) e, cumprida, o servidor solta na cidade; Pergaminho de Redenção.
# (Tempos curtos só no teste: ELY_PVP_TESTE.) Rodar: testes/rodar.sh etapa8d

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

func achar_amarela() -> Vector2:   # um lugar andável numa região amarela, longe das vilas (perto do nascimento de Aerith)
	var m := jogo.mundo.mapa
	var base := Vector2(1140, 3140)
	for r in range(20, 400, 12):
		for k in 24:
			var a := k / 24.0 * TAU
			var t := base + Vector2(cos(a), sin(a)) * r
			var px := t * 32 + Vector2(16, 16)
			var rid := m.regiao(px.x, px.y)
			var z := ""
			for rg in Dados.obter("regions").regions:
				if rg.id == rid:
					z = str(rg.get("zone", ""))
			if z != "amarela" or not m.andavel(px.x, px.y) or not m.andavel(px.x + 60, px.y):
				continue
			var longe := true
			for tw in Dados.obter("world").net.towns.values():
				if Vector2(float(tw[0]), float(tw[1])).distance_to(t) < 12:
					longe = false
			if longe:
				return px
	return Vector2.ZERO

func atacar_ate(r: Node, jid: String, f: Callable, s := 60.0) -> bool:   # ataca o jogador (respeitando a recarga) até f() valer
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		var x: Dictionary = await r.pedir("atacar", {"alvo": jid})
		if OS.has_environment("ELY_DEBUG8D"):
			print("DEBUG atk ", x)
		await pausa(maxf(0.05, float(x.get("falta", x.get("recargaMs", 300))) / 1000.0))
	return f.call()

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com,bento@teste.com")
	OS.set_environment("ELY_PVP_TESTE", JSON.stringify({"denunciasParaMarcar": 1, "juri": {"jurados": 1, "aceitarSeg": 3, "conversaSeg": 2, "votoSeg": 2, "ofertaSeg": 20, "subornoSeg": 20, "decidirSeg": 20, "penasMin": [1, 2]}}))
	var pasta := OS.get_user_data_dir().path_join("teste_etapa8d_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 25900 + randi() % 300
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
	await Rede.pedir("admin:ouro", {"qtd": 500})
	B.mandar_rapido("pos", {"x": est.x + 40, "y": est.y, "dir": "left", "anim": "idle", "mapa": "mundo"})
	await esperar(func(): return jogo.outros.jogadores.has(jb))
	# ---------------- regras de quem ataca quem
	conf("sem PK ligado: não ataca jogador", "Ative o PK" in str((await Rede.pedir("atacar", {"alvo": jb})).get("erro", "")))
	jogo.pvp.alternar()
	conf("botão PK: liga (o servidor confirma)", await esperar(func(): return jogo.pvp.on, 3.0))
	await B.pedir("pvp:estado", {"on": true})
	conf("na vila (zona verde) ninguém ataca jogador", "Zona verde" in str((await Rede.pedir("atacar", {"alvo": jb})).get("erro", "")))
	var lugar := achar_amarela()
	conf("achou um lugar em zona amarela (%s)" % (lugar / 32).round(), lugar != Vector2.ZERO)
	await Rede.pedir("admin:ir", {"x": lugar.x, "y": lugar.y})
	jogo.heroi.por_em(lugar)
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	await B.pedir("admin:ir", {"x": lugar.x + 60, "y": lugar.y})
	await B.pedir("pvp:estado", {"on": false})
	await pausa(0.4)
	conf("o Bento com o PK desligado não apanha", "PK desligado" in str((await Rede.pedir("atacar", {"alvo": jb})).get("erro", "")))
	await B.pedir("pvp:estado", {"on": true})
	var r: Dictionary = await Rede.pedir("atacar", {"alvo": jb})
	conf("os dois de PK em zona amarela: o golpe é do servidor (dano %s)" % r.get("dano"), r.get("ok", false) and r.get("jogador", false), r)
	conf("…o Bento leva o golpe na vida do servidor (jog:golpe de PvP)", await esperar(func(): return avisos(B, "jog:golpe").any(func(x): return x.d.get("pvp") and x.d.de == jogo.jid), 3.0))
	conf("…a Aninha fica rosa (flag) para o Bento", await esperar(func(): return avisos(B, "jog+").any(func(x): return x.d.id == jogo.jid and x.d.get("cor") == "flag"), 3.0))
	conf("com o nome rosa não desliga o PK", "nome rosa" in str((await Rede.pedir("pvp:estado", {"on": false})).get("erro", "")))
	# PvP COM HABILIDADE (vsHabPvp do HTML): a de alvo único no Bento e a de área em cima dele (o servidor aplica o balanço do PvP)
	var g0: int = avisos(B, "jog:golpe").size()
	var h1: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_ICE_MAGE_01", "alvo": jb})
	conf("habilidade de alvo único no jogador: acerta (dano %s)" % str(h1.get("pvp", [{}])[0].get("dano", "?") if h1.get("pvp") else "?"), h1.get("ok", false) and h1.get("pvp", []).size() == 1, h1)
	await pausa(1.2)
	await Rede.pedir("admin:nivel", {"nivel": 40, "cheio": true})   # mana por habilidade (HTML 8.437): enche a mana para a 2ª
	var h2: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_ICE_MAGE_03", "ponto": {"x": lugar.x + 60, "y": lugar.y}})
	conf("habilidade em área em cima do jogador: acerta", h2.get("ok", false) and h2.get("pvp", []).size() == 1, h2)
	conf("…o Bento leva os golpes das habilidades na vida do servidor", await esperar(func(): return avisos(B, "jog:golpe").size() >= g0 + 2, 4.0))
	# ---------------- matar = PK
	# (o Bento fica com o PK ligado e não revida: matar quem não revidou é PK)
	await Rede.pedir("admin:nivel", {"nivel": 60})   # balanço do PvP (HTML 8.424): no 40 o golpe em jogador é 15% — no 60, 25% (antes que um monstro da zona o derrube)
	conf("a Aninha derruba o Bento (o servidor decide a morte)", await atacar_ate(Rede, jb, func(): return avisos(B, "jog:morte").size() > 0, 90.0))
	conf("matou quem não revidou = PK: pecado e o aviso", await esperar(func(): return float(jogo.pvp.pk.get("pecado", 0)) > 0 and int(jogo.pvp.pk.get("mortes", 0)) == 1 and jogo.pvp.cor == "pk", 3.0), [jogo.pvp.pk, avisos(B, "jog:morte").map(func(x): return x.d)])
	conf("…nasce a poça de sangue onde o Bento caiu (os dois veem)", await esperar(func(): return jogo.pvp.pocas.size() == 1 and avisos(B, "pvp:pocas").any(func(x): return x.d.l.size() == 1), 3.0))
	var poca: Dictionary = ultimo(B, "pvp:pocas").l[0]
	conf("a assassina não denuncia a si mesma", "a si mesmo" in str((await Rede.pedir("pvp:denunciar", {"poca": poca.id})).get("erro", "")))
	await B.pedir("jog:renascer")
	await B.pedir("admin:ir", {"x": float(poca.x) + 10, "y": float(poca.y)})
	r = await B.pedir("pvp:denunciar", {"poca": poca.id})
	conf("o Bento denuncia na poça: a Aninha fica MARCADA (denunciasParaMarcar do teste = 1)", r.get("ok", false) and r.get("marcado", false), r)
	conf("denunciar de novo: recusado", "já denunciou" in str((await B.pedir("pvp:denunciar", {"poca": poca.id})).get("erro", "")))
	# ---------------- julgamento
	await B.pedir("juri:cadastrar")
	await Rede.pedir("admin:morrer")
	conf("a marcada morre: vai a julgamento e o Bento (na fila) é convocado", await esperar(func(): return avisos(B, "juri:convite").size() > 0, 5.0))
	r = await B.pedir("juri:responder", {"id": ultimo(B, "juri:convite").id, "aceitar": true})
	conf("o Bento aceita; sem mais ninguém na fila, a sessão abre com ele de JUIZ", r.get("ok", false) and await esperar(func(): return avisos(B, "juri:inicio").any(func(x): return x.d.papel == "juiz"), 8.0), avisos(B, "juri:estado").map(func(x): return x.d.j.fase))
	conf("a janela do julgamento abre para a ré", await esperar(func(): return jogo.janela is JanelaJuri, 3.0))
	await B.pedir("chat", {"canal": "juri", "texto": "Ordem no tribunal"})
	conf("chat do júri: a ré lê o juiz", await esperar(func(): return jogo.chat.tem("Ordem no tribunal"), 3.0))
	conf("conversa → votação → empate (sem jurados) → a ré pode oferecer suborno", await esperar(func(): return jogo.pvp.juri is Dictionary and jogo.pvp.juri.fase == "oferta" and botao("oferecer") != null, 10.0), jogo.pvp.juri.get("fase") if jogo.pvp.juri is Dictionary else null)
	var ouro_b := int(ultimo(B, "pers:itens").get("bronze", eb.estado.get("bronze", 0)))
	(jogo.janela.find_child("suborno_ouro", true, false) as LineEdit).text = "100"
	botao("oferecer").pressed.emit()
	conf("a ré oferece 100 de ouro", await esperar(func(): return avisos(B, "juri:estado").any(func(x): return x.d.j.fase == "suborno"), 3.0))
	r = await B.pedir("juri:suborno", {"aceitar": true})
	conf("o juiz aceita: o ouro passa da ré para o juiz numa transação", r.get("ok", false) and await esperar(func(): return int(ultimo(B, "pers:itens").get("bronze", 0)) == ouro_b + 100, 3.0), [r, ultimo(B, "pers:itens").get("bronze"), ouro_b])
	conf("decidir com pena que não existe: recusado", "Escolha a pena" in str((await B.pedir("juri:decidir", {"culpado": true, "pena": 999})).get("erro", "")))
	r = await B.pedir("juri:decidir", {"culpado": true, "pena": 1})
	conf("o juiz decide: culpada, 1 min → a ré vai para a cela", r.get("ok", false) and await esperar(func(): return jogo.sala != null and jogo.sala.chave == "cela" and jogo.pvp.preso(), 5.0), [r, jogo.sala.chave if jogo.sala else null])
	conf("…o juiz recebe a recompensa", await esperar(func(): return int(ultimo(B, "pers:itens").get("bronze", 0)) >= ouro_b + 100 + int(Dados.obter("servidor").pvp.juri.recompensaJuiz), 3.0))
	jogo.sair()
	conf("presa: a porta da cela não abre", jogo.sala != null and jogo.sala.chave == "cela")
	conf("presa não fala no global", "Preso" in str((await Rede.pedir("chat", {"canal": "global", "texto": "socorro"})).get("erro", "")))
	conf("presa não liga o PK", "Preso" in str((await Rede.pedir("pvp:estado", {"on": true})).get("erro", "")))
	conf("pena cumprida (1 min): o servidor solta na cidade do julgamento", await esperar(func(): return jogo.sala == null and not jogo.pvp.preso(), 75.0), [jogo.sala, jogo.pvp.preso_ate])
	# ---------------- Pergaminho de Redenção
	await Rede.pedir("admin:dar", {"item": "ITM_PERGAMINHO_REDENCAO_v01"})
	await pausa(0.3)
	r = await Rede.pedir("pvp:redencao", {"id": "ITM_PERGAMINHO_REDENCAO_v01"})
	conf("Pergaminho de Redenção: a contagem de PK cai (1 → 0) e o pergaminho é gasto", r.get("ok", false) and int(r.pk.mortes) == 0 and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_PERGAMINHO_REDENCAO_v01") == 0, 3.0), r)
	conf("de novo com a contagem zerada: recusado", "zerada" in str((await Rede.pedir("pvp:redencao", {"id": "ITM_PERGAMINHO_REDENCAO_v01"})).get("erro", "")))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
