extends Node
# TESTE DA ETAPA 8, PARTE 1 (servidor de verdade, dois aparelhos): ENTRE JOGADORES — amizade (pedir/aceitar, lista com online), chat
# global e privado, bloquear (o privado e o chat local param de chegar), grupo (convite em cartão, lista com a vida), TROCA (oferta,
# confirmação que cai quando a oferta muda, troca numa transação só: o item sai de um e entra no outro, o ouro também; pacote não se
# troca), GUILDA (o servidor cobra para criar, tag inválida recusada, convite, nome da guilda em cima do personagem, baú com permissão
# do líder), denúncia e reporte. Rodar: testes/rodar.sh etapa8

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
	OS.set_environment("ELY_ADMINS", "chefe@teste.com,bento@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa8_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var arq := pasta.path_join("b.db")
	var porta := 25000 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + arq, "--limite-contas=100", "--limite-login=100"]))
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
	var bid := int(pb.personagem.id)
	var aid := int(pa.personagem.id)
	B.mandar_rapido("pos", {"x": est.x + 40, "y": est.y, "dir": "left", "anim": "idle", "mapa": "mundo"})
	conf("os dois se veem", await esperar(func(): return jogo.outros.jogadores.has(jb)))
	var se: Dictionary = await B.pedir("social:estado")
	conf("social:estado: amigos, grupo, guilda, convites e as regras (dos dados)", se.has("amigos") and se.grupo == null and se.guilda == null and int(se.regras.grupoMax) == int(Dados.obter("servidor").social.grupo.max), se)
	# ---------------- amizade
	var r: Dictionary = await Rede.pedir("amigos:pedir", {"nome": "bento"})
	conf("pedir amizade pelo nome: o Bento recebe o aviso e o pedido", r.get("pedido", false) and await esperar(func(): return avisos(B, "social:amigos").any(func(x): return x.d.pedidos.any(func(p): return p.nome == "Aninha"))), r)
	conf("pedir de novo para si mesma: recusado", "próprio amigo" in str((await Rede.pedir("amigos:pedir", {"persId": aid})).get("erro", "")))
	r = await B.pedir("amigos:responder", {"persId": aid, "aceitar": true})
	conf("o Bento aceita: a lista da Aninha mostra o Bento online", await esperar(func(): return jogo.social.amigos.any(func(x): return x.nome == "Bento" and x.online)), jogo.social.amigos)
	# ---------------- chats
	await B.pedir("chat", {"canal": "global", "texto": "Oi, mundo!"})
	conf("chat global: chega para a Aninha com o canal (linha [Global])", await esperar(func(): return jogo.chat.tem("[Global] Bento: Oi, mundo!")))
	conf("chat global: a 2ª mensagem antes de intervaloMs é recusada", "Calma" in str((await B.pedir("chat", {"canal": "global", "texto": "de novo"})).get("erro", "")))
	jogo._chat_mandar("/w Bento psiu")
	conf("/w Bento: privado chega só para o Bento", await esperar(func(): return avisos(B, "chat").any(func(x): return x.d.canal == "privado" and x.d.texto == "psiu" and x.d.nome == "Aninha")))
	conf("privado para quem não está online: recusado", "não está online" in str((await Rede.pedir("chat", {"canal": "privado", "para": "Ninguém", "texto": "oi"})).get("erro", "")))
	# ---------------- bloquear
	r = await B.pedir("social:bloquear", {"persId": aid})
	conf("o Bento bloqueia a Aninha: a amizade acaba", r.get("ok", false) and await esperar(func(): return jogo.social.amigos.is_empty()), r)
	conf("…o privado da Aninha é recusado (\"não aceita mensagens\")", "não aceita" in str((await Rede.pedir("chat", {"canal": "privado", "para": "Bento", "texto": "oi?"})).get("erro", "")))
	var antes := avisos(B, "chat").size()
	await pausa(0.5)
	await Rede.pedir("chat", {"texto": "alguém aí?"})
	await pausa(0.5)
	conf("…e o chat local dela não chega para ele", avisos(B, "chat").size() == antes)
	conf("…nem convite de grupo (\"não aceita convites\")", "não aceita convites" in str((await Rede.pedir("grupo:convidar", {"persId": bid})).get("erro", "")))
	await B.pedir("social:desbloquear", {"persId": aid})
	# ---------------- grupo
	r = await Rede.pedir("grupo:convidar", {"persId": bid})
	conf("convite de grupo: chega ao Bento", r.get("ok", false) and await esperar(func(): return avisos(B, "social:convite").any(func(x): return x.d.tipo == "grupo")), r)
	var cv: Dictionary = ultimo(B, "social:convite")
	r = await B.pedir("social:responder", {"id": cv.id, "aceitar": true})
	conf("o Bento aceita: grupo com 2 e a vida de cada um (do servidor)", await esperar(func(): return jogo.social.grupo is Dictionary and jogo.social.grupo.membros.size() == 2 and jogo.social.grupo.membros.all(func(x): return x.hp != null and int(x.hpMax) > 0)), jogo.social.grupo)
	await B.pedir("chat", {"canal": "grupo", "texto": "vamos!"})
	conf("chat do grupo", await esperar(func(): return jogo.chat.tem("[Grupo] Bento: vamos!")))
	conf("o Bento não é líder: não convida", "Só o líder" in str((await B.pedir("grupo:convidar", {"persId": aid})).get("erro", "")))
	# ---------------- XP em grupo: os dois no campo; a Aninha derruba um monstro e o Bento (perto) ganha a parte dele
	await Rede.pedir("admin:nivel", {"nivel": 30})
	var m := jogo.mundo.mapa
	var lugar := Vector2((33 * 32 + 16) * 32, (98 * 32 + 16) * 32)
	for k in range(0, 400, 16):
		if m.andavel(lugar.x + k, lugar.y):
			lugar.x += k
			break
	jogo.heroi.por_em(lugar)
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	await Rede.pedir("admin:ir", {"x": lugar.x, "y": lugar.y})
	await B.pedir("admin:ir", {"x": lugar.x + 60, "y": lugar.y})
	await esperar(func(): return jogo.monstros.mobs.values().filter(func(x): return not x.fauna).size() >= 1, 10.0)
	var alvo = null
	var bd := 1e9
	for x in jogo.monstros.mobs.values():
		if not x.fauna and x.alvo.distance_to(lugar) < bd:
			bd = x.alvo.distance_to(lugar)
			alvo = x
	var xp_b0 := avisos(B, "mob:mortes").size()
	var mortes_a := []
	var pega := func(t, d): if t == "mob:mortes": mortes_a.append(d)
	Rede.mensagem.connect(pega)
	if alvo:
		jogo.heroi.por_em(alvo.alvo + Vector2(120, 0))
		await pausa(0.3)
		jogo.combate.selecionar(alvo)
	conf("a Aninha derruba o monstro", alvo != null and await esperar(func(): return mortes_a.size() > 0, 60.0), alvo)
	Rede.mensagem.disconnect(pega)
	jogo.combate.selecionar(null)
	var share: float = Dados.tabelas.game.party.xpShare[1]
	var xpm := int(Combate.tipo(Dados.tabelas, {"r": alvo.rid, "n": alvo.t.name}).t.xp) if alvo else 0
	var ra: Dictionary = mortes_a[0].l[0] if mortes_a.size() else {}
	conf("XP em grupo: a Aninha (2 perto) ganha %d%% do XP do monstro (%d)" % [roundi(share * 100), roundi(xpm * share)], int(ra.get("xp", -1)) == roundi(xpm * share), [ra.get("xp"), xpm])
	conf("…e o Bento, perto e vivo, ganha a mesma parte sem ter batido", await esperar(func(): return avisos(B, "mob:mortes").size() > xp_b0 and Combate._b(ultimo(B, "mob:mortes").l[0].get("grupo")) and int(ultimo(B, "mob:mortes").l[0].xp) == roundi(xpm * share)), ultimo(B, "mob:mortes"))
	await Rede.pedir("admin:ir", {"x": est.x, "y": est.y})
	jogo.heroi.por_em(Vector2(est.x, est.y))
	await B.pedir("admin:ir", {"x": est.x + 40, "y": est.y})
	await pausa(0.5)
	# ---------------- troca
	await Rede.pedir("admin:dar", {"item": "ITM_POCAO_VIDA_P_v01", "qtd": 5})
	await Rede.pedir("admin:ouro", {"qtd": 500})
	await Rede.pedir("admin:dar", {"item": "ITM_PACOTE_v01"})
	await pausa(0.3)
	var inv: Array = jogo.itens.inventory
	var sp := -1
	var spk := -1
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].id == "ITM_POCAO_VIDA_P_v01" and sp < 0:
			sp = i
		if inv[i] is Dictionary and inv[i].id == "ITM_PACOTE_v01":
			spk = i
	var ouro_a := int(jogo.itens.bronze)
	r = await Rede.pedir("troca:pedir", {"persId": bid})
	cv = {}
	await esperar(func(): return avisos(B, "social:convite").any(func(x): return x.d.tipo == "troca"))
	cv = ultimo(B, "social:convite")
	await B.pedir("social:responder", {"id": cv.id, "aceitar": true})
	conf("o Bento aceita a troca: a janela de troca abre no jogo da Aninha", await esperar(func(): return jogo.janela is JanelasSocial.Troca and jogo.social.troca is Dictionary))
	conf("pacote não se troca (social.troca.proibidos)", spk >= 0 and "não pode ser trocado" in str((await Rede.pedir("troca:oferta", {"itens": [{"slot": spk, "qtd": 1}], "bronze": 0})).get("erro", "")), spk)
	conf("oferecer mais do que tem: recusado", "Quantidade inválida" in str((await Rede.pedir("troca:oferta", {"itens": [{"slot": sp, "qtd": 99}], "bronze": 0})).get("erro", "")))
	conf("oferecer ouro que não tem: recusado", "não tem esse dinheiro" in str((await Rede.pedir("troca:oferta", {"itens": [], "bronze": ouro_a + 1})).get("erro", "")))
	botao("inv_%d" % sp).pressed.emit()
	conf("tocar na poção da mochila: ela entra na oferta (o Bento vê)", await esperar(func(): return ultimo(B, "troca:estado").get("outro", {}).get("itens", []).size() == 1))
	r = await Rede.pedir("troca:oferta", {"itens": [{"slot": sp, "qtd": 2}], "bronze": 100})
	var ver := int(r.ver)
	await B.pedir("troca:confirmar", {"ver": ver})
	conf("o Bento confirma (esperando a Aninha)", await esperar(func(): return jogo.social.troca.outro.ok))
	r = await Rede.pedir("troca:oferta", {"itens": [{"slot": sp, "qtd": 3}], "bronze": 100})
	conf("a Aninha muda a oferta: a confirmação do Bento cai", await esperar(func(): return not jogo.social.troca.outro.ok and int(jogo.social.troca.ver) == int(r.ver)))
	conf("confirmar com a versão velha: recusado", "mudou" in str((await B.pedir("troca:confirmar", {"ver": ver})).get("erro", "")))
	ver = int(r.ver)
	await B.pedir("troca:confirmar", {"ver": ver})
	r = await Rede.pedir("troca:confirmar", {"ver": ver})
	conf("os dois confirmam: troca feita (numa transação)", r.get("feita", false) and await esperar(func(): return jogo.social.troca == null and not jogo.janela is JanelasSocial.Troca), r)
	var itb: Dictionary = ultimo(B, "pers:itens")
	var ficou := await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01") == 2 and int(jogo.itens.bronze) == ouro_a - 100)
	conf("…a Aninha ficou com 2 poções e −100 de ouro; o Bento recebeu 3 poções", ficou and Regras.contar(itb.get("inventory", []), "ITM_POCAO_VIDA_P_v01") == 3, [Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01"), jogo.itens.bronze, ouro_a, itb.get("bronze")])
	# ---------------- guilda
	var custo := int(Dados.obter("servidor").social.guilda.custoBronze)
	conf("tag com espaço: recusada", "Tag" in str((await Rede.pedir("guilda:criar", {"nome": "Lobos do Norte", "tag": "L N"})).get("erro", "")))
	var ouro_b := int(jogo.itens.bronze)
	r = await Rede.pedir("guilda:criar", {"nome": "Lobos do Norte", "tag": "LOBO"})
	conf("criar a guilda: o servidor cobra %d de ouro e a Aninha é líder" % custo, r.get("ok", false) and r.guilda.meuCargo == "lider" and await esperar(func(): return int(jogo.itens.bronze) == ouro_b - custo), [r, jogo.itens.bronze])
	r = await B.pedir("guilda:criar", {"nome": "lobos do norte", "tag": "XX"})
	conf("nome já usado (maiúsculas não importam): recusado", "Já existe" in str(r.get("erro", "")), r)
	r = await Rede.pedir("guilda:convidar", {"persId": bid})
	conf("convidar o Bento para a guilda", r.get("ok", false), r)
	await esperar(func(): return avisos(B, "social:convite").any(func(x): return x.d.tipo == "guilda"))
	cv = ultimo(B, "social:convite")
	r = await B.pedir("social:responder", {"id": cv.id, "aceitar": true})
	conf("o Bento entra na guilda (membro)", r.get("ok", false) and r.guilda.meuCargo == "membro", r)
	conf("o nome da guilda aparece em cima do Bento no jogo da Aninha", await esperar(func(): return jogo.outros.jogadores[jb].guilda.visible and "Lobos do Norte" in jogo.outros.jogadores[jb].guilda.txt))
	await B.pedir("chat", {"canal": "guilda", "texto": "salve"})
	conf("chat da guilda com a tag", await esperar(func(): return jogo.chat.tem("[Guilda] [LOBO] Bento: salve"), 3.0), jogo.chat.msgs.slice(-3))
	await pausa(0.3)
	inv = jogo.itens.inventory
	sp = -1
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].id == "ITM_POCAO_VIDA_P_v01":
			sp = i
	r = await Rede.pedir("guilda:bauGuardar", {"slot": sp, "qtd": 1})
	conf("guardar 1 poção no baú da guilda: sai da mochila (transação)", r.get("ok", false) and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01") == 1 and jogo.social.guilda.bau.any(func(s): return s is Dictionary and s.id == "ITM_POCAO_VIDA_P_v01")), r)
	conf("pacote não vai para o baú", "não pode ir" in str((await Rede.pedir("guilda:bauGuardar", {"slot": spk})).get("erro", "")))
	var j := -1
	for k in jogo.social.guilda.bau.size():
		if jogo.social.guilda.bau[k] is Dictionary:
			j = k
	conf("o Bento (membro) não retira do baú", "só quem o líder escolher" in str((await B.pedir("guilda:bauRetirar", {"j": j})).get("erro", "")))
	await Rede.pedir("guilda:bauPermissao", {"persId": bid, "pode": true})
	r = await B.pedir("guilda:bauRetirar", {"j": j})
	conf("o líder deixa: o Bento retira (vai para a mochila dele)", r.get("ok", false) and await esperar(func(): return Regras.contar(ultimo(B, "pers:itens").get("inventory", []), "ITM_POCAO_VIDA_P_v01") == 4), r)
	conf("o Bento não expulsa a líder", "não pode expulsar" in str((await B.pedir("guilda:expulsar", {"persId": aid})).get("erro", "")))
	conf("a líder não sai com membros na guilda", "Passe a liderança" in str((await Rede.pedir("guilda:sair")).get("erro", "")))
	# ---------------- janela Social
	jogo.abrir_janela("social")
	await pausa(0.5)
	conf("janela Social (O): aba Amigos, Grupo, Guilda e Perto", jogo.janela is JanelasSocial.Social and botao("aba_grupo") != null and botao("aba_guilda") != null and botao("aba_perto") != null)
	botao("aba_guilda").pressed.emit()
	await pausa(0.2)
	conf("aba Guilda: membros com cargo e o botão do baú", jogo.janela.find_child("gm_%d" % bid, true, false) != null and botao("guilda_bau") != null)
	botao("aba_perto").pressed.emit()
	await pausa(0.2)
	conf("aba Perto: o Bento com o botão Menu", botao("menu_" + jb) != null)
	botao("menu_" + jb).pressed.emit()
	conf("menu do jogador: nível, Inspecionar, Trocar, Denunciar", await esperar(func(): return jogo.janela is JanelasSocial.MenuJogador and botao("inspecionar") != null and botao("trocar") != null and botao("denunciar") != null))
	botao("inspecionar").pressed.emit()
	conf("inspecionar: só o equipamento (nunca a mochila)", await esperar(func(): return jogo.janela is JanelasSocial.Inspecionar and jogo.janela.d.has("equipment") and not jogo.janela.d.has("inventory")))
	jogo.janela.fechar()
	jogo.janela = null
	# ---------------- denúncia e reporte
	var motivo: String = Dados.obter("servidor").social.denuncia.motivos[0]
	r = await Rede.pedir("social:denunciar", {"persId": bid, "motivo": motivo, "texto": "teste"})
	conf("denunciar: guardada no banco (o que o servidor viu)", r.get("ok", false) and int(r.id) > 0, r)
	conf("denunciar o mesmo de novo logo depois: recusado", "agora há pouco" in str((await Rede.pedir("social:denunciar", {"persId": bid, "motivo": motivo})).get("erro", "")))
	conf("reporte curto demais: recusado", "mínimo" in str((await Rede.pedir("social:reportar", {"tipo": "bug", "texto": "oi"})).get("erro", "")))
	conf("reporte de bug: guardado", (await Rede.pedir("social:reportar", {"tipo": "bug", "texto": "A porta da ferraria some às vezes."})).get("ok", false))
	# ---------------- sair
	B.desconectar()
	var off := func(l) -> bool: return l is Array and l.any(func(x): return x.nome == "Bento" and not x.online)
	conf("o Bento sai: fica offline no grupo e na guilda", await esperar(func(): return jogo.social.grupo is Dictionary and off.call(jogo.social.grupo.membros) and off.call(jogo.social.guilda.membros)), [jogo.social.grupo, jogo.social.guilda])
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
