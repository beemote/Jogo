extends Node
# TESTE DA ETAPA 4, PARTE 3 (sem tela, servidor de verdade): o personagem vive no servidor e nasce na vila do lado dele, a posição vai
# e volta (quem está perto aparece andando, quem sai some), chat local com balão, o servidor recusa teleporte e velocidade impossível,
# entrar num prédio tira você da visão de quem está fora, e a posição fica guardada no banco ao sair (como os testes do HTML:
# server/test/protocolo, seguranca, vivo, corrida).
# Rodar: testes/rodar.sh etapa4b

var ok := 0
var falhas := 0
var processos := []

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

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

func pausa(s: float) -> void:
	await get_tree().create_timer(s).timeout

func novo(r: Node, nome: String, classe: String) -> Dictionary:
	await r.pedir("conta:convidado")
	var p: Dictionary = await r.pedir("pers:criar", {"nome": nome, "classe": classe, "faccao": "aerith"})
	return await r.pedir("pers:entrar", {"id": p.personagem.id})

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa4b_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var arq := pasta.path_join("b.db")
	var porta := 19600 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + arq, "--limite-contas=100", "--limite-login=100"]))
	# A = o jogo de verdade (autoload Rede + cena do Jogo)
	conf("o jogo conecta no servidor", await ligar(Rede, porta))
	var ea: Dictionary = await novo(Rede, "Aninha", "ini_mago")
	var vila: Array = Dados.obter("world").net.towns.REG_AER_01
	var est: Dictionary = ea.get("estado", {})
	conf("personagem novo nasce na vila inicial de Aerith (%s), com id de jogador e desenho escolhido pelo servidor (%s)" % [Vector2(est.get("x", 0), est.get("y", 0)), est.get("skin")], est.get("x") == vila[0] * 32.0 and est.get("y") == vila[1] * 32.0 and str(est.get("jid", "")).begins_with("p") and est.get("skin") == Boneco.do_heroi("ini_mago"), est)
	conf("o jogo não recebe o personagem inteiro (fica no servidor)", not ea.has("dados"))
	est.cid = est.skin
	est.faccao = "aerith"
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	conf("jogo online: manda a posição e espera os outros", jogo.online and jogo.jid == est.jid)
	# B = outro aparelho, no mesmo lugar
	var B := cliente("B")
	await ligar(B, porta)
	var eb: Dictionary = await novo(B, "Bento", "ini_guerreiro")
	var jb := str(eb.estado.jid)
	conf("Bento aparece no jogo da Aninha (jog+ com nome, classe e desenho)", await esperar(func(): return jogo.outros.jogadores.has(jb) and jogo.outros.jogadores[jb].no.visible), jogo.outros.jogadores.keys())
	var ob = jogo.outros.jogadores.get(jb, {})
	conf("…com o boneco do guerreiro, o nome \"Bento\" e o símbolo de Aerith", ob.get("boneco") is Boneco and ob.boneco.cid == Boneco.do_heroi("ini_guerreiro") and ob.nome.txt == "Bento" and ob.simbolo.texture != null)
	conf("a Aninha aparece para o Bento (jog+ e vis)", await esperar(func(): return avisos(B, "jog+").any(func(x): return x.d.nome == "Aninha") and avisos(B, "vis").size() > 0))
	await pausa(0.6)
	var pa := jogo.heroi.pos()
	conf("colisão macia: os dois nasceram no mesmo ponto e a Aninha foi empurrada para o lado (%.1f px)" % pa.distance_to(Vector2(vila[0] * 32, vila[1] * 32)), pa.distance_to(Vector2(vila[0] * 32, vila[1] * 32)) >= 15, pa)
	# B anda 120 px para a direita, 10 por mensagem
	var b0 := Vector2(eb.estado.x, eb.estado.y)
	for i in 12:
		B.mandar_rapido("pos", {"x": b0.x + 10 * (i + 1), "y": b0.y, "dir": "right", "anim": "walk", "mapa": "mundo"})
		await pausa(0.08)
	await pausa(0.5)
	var nb: Node2D = jogo.outros.jogadores[jb].no
	conf("o Bento anda no jogo da Aninha: chegou suave à posição nova (%s), virado para a direita" % (nb.position - Vector2(0, 5)), (nb.position - Vector2(0, 5)).distance_to(b0 + Vector2(120, 0)) < 3 and jogo.outros.jogadores[jb].boneco.dir == "right", nb.position)
	# A anda (joystick) e B vê
	Controles.joy = Vector2(0, 1)
	await pausa(0.7)
	Controles.joy = Vector2.ZERO
	await pausa(0.4)
	var ult: Array = avisos(B, "vis").back().d.j.filter(func(e): return e[0] == jogo.jid)
	conf("a Aninha anda e o Bento recebe a posição dela (%s ≈ %s)" % [Vector2(ult[0][1], ult[0][2]) if ult.size() else "-", jogo.heroi.pos().round()], ult.size() and Vector2(ult[0][1], ult[0][2]).distance_to(jogo.heroi.pos()) < 2, ult)
	# chat local
	conf("chat: mensagem vazia recusada", (await B.pedir("chat", {"texto": "   "})).has("erro"))
	await B.pedir("chat", {"texto": "Olá, Aninha!"})
	conf("chat local: a Aninha vê o balão em cima do Bento e a linha no chat", await esperar(func(): return jogo.outros.jogadores[jb].balao.visible and jogo.outros.jogadores[jb].balao.txt == "Olá, Aninha!" and jogo.chat.tem("Bento: Olá, Aninha!")))
	await B.pedir("chat", {"texto": "1"})
	conf("chat: mais que chatPorSegundo no mesmo segundo é recusado", "Devagar" in (await B.pedir("chat", {"texto": "2"})).get("erro", ""))
	jogo._chat_mandar("Oi, Bento")
	conf("a Aninha fala: o balão aparece em cima dela e o Bento recebe", await esperar(func(): return jogo._meu_balao.visible and avisos(B, "chat").any(func(x): return x.d.texto == "Oi, Bento")))
	# teleporte: recusado e corrigido
	var bpos: Vector2 = b0 + Vector2(120, 0)
	B.mandar_rapido("pos", {"x": bpos.x + 5000, "y": bpos.y, "dir": "right", "anim": "walk", "mapa": "mundo"})
	conf("teleporte (5.000 px de uma vez): o servidor recusa e manda voltar (pos:corrigir)", await esperar(func(): return avisos(B, "pos:corrigir").size() > 0 and Vector2(avisos(B, "pos:corrigir")[0].d.x, avisos(B, "pos:corrigir")[0].d.y).distance_to(bpos) < 1), avisos(B, "pos:corrigir"))
	await pausa(0.4)
	conf("…e para a Aninha o Bento continua onde estava", (jogo.outros.jogadores[jb].no.position - Vector2(0, 5)).distance_to(bpos) < 3)
	# mapa inválido
	B.mandar_rapido("pos", {"x": bpos.x, "y": bpos.y, "mapa": "../../etc"})
	await pausa(0.3)
	conf("mapa inventado: ignorado", jogo.outros.jogadores.has(jb))
	# C entra perto e depois A entra num prédio
	var C := cliente("C")
	await ligar(C, porta)
	var ec: Dictionary = await novo(C, "Caio", "ini_arqueiro")
	var jc := str(ec.estado.jid)
	conf("Caio vê a Aninha", await esperar(func(): return avisos(C, "jog+").any(func(x): return x.d.id == jogo.jid)))
	var porta_n: Node2D = null
	for o in jogo.mundo.npcs:
		if o.get_meta("npc").get("door") and o.get_meta("npc").get("room") == "ferraria":
			porta_n = o
	jogo.heroi.por_em(porta_n.position + Vector2(0, 30))
	await pausa(0.3)
	jogo.entrar(porta_n.get_meta("npc"))
	conf("a Aninha entra na ferraria: some para quem está fora (jog-) e o mapa dela é a casa daquela porta (%s)" % jogo.mapa_rede(), jogo.mapa_rede().begins_with("int:ferraria_") and await esperar(func(): return avisos(C, "jog-").any(func(x): return x.d.id == jogo.jid)))
	conf("dentro do prédio a Aninha não vê ninguém de fora", await esperar(func(): return jogo.outros.jogadores.is_empty()))
	jogo.sair()
	conf("saiu do prédio: volta a ver e ser vista", await esperar(func(): return jogo.outros.jogadores.has(jc) and avisos(C, "jog+").filter(func(x): return x.d.id == jogo.jid).size() >= 2))
	# C some ao fechar; a posição fica no banco
	var cfim := Vector2(ec.estado.x, ec.estado.y) + Vector2(0, 60)
	for i in 6:
		C.mandar_rapido("pos", {"x": ec.estado.x, "y": ec.estado.y + 10 * (i + 1), "dir": "down", "anim": "walk", "mapa": "mundo"})
		await pausa(0.1)
	await pausa(0.3)
	C.desconectar()
	conf("o Caio fecha o jogo: some para a Aninha", await esperar(func(): return not jogo.outros.jogadores.has(jc)))
	await pausa(0.3)
	var bd := Banco.new()
	bd.abrir(arq)
	var lin = bd.linha("SELECT dados FROM personagens WHERE nome = 'Caio'")
	bd.fechar()
	var dd = JSON.parse_string(str(lin.dados)) if lin != null and lin.dados is String else null
	conf("ao sair, o personagem vai para o banco com a posição (%s)" % (str(dd.position) if dd is Dictionary else "-"), dd is Dictionary and dd.character.name == "Caio" and Vector2(dd.position.x, dd.position.y).distance_to(cfim) < 1, dd)
	# velocidade impossível: 3 janelas seguidas → expulso
	var D := cliente("D")
	await ligar(D, porta)
	var ed: Dictionary = await novo(D, "Dario", "ini_ladino")
	var p := Vector2(ed.estado.x, ed.estado.y)
	for i in 30:
		p += Vector2(0, 60)   # 60 px a cada 50 ms = 1.200 px/s
		D.mandar_rapido("pos", {"x": p.x, "y": p.y, "dir": "down", "anim": "run", "mapa": "mundo"})
		await pausa(0.05)
	conf("correr a 1.200 px/s (velocidadeMaxPx 420): o servidor derruba a conexão (4011)", await esperar(func(): return avisos(D, "aviso").any(func(x): return x.d.get("codigo") == 4011) and not D.conectado(), 6.0), avisos(D, "aviso"))
	# voltar para a tela dos personagens
	var sp: Dictionary = await Rede.pedir("pers:sair")
	conf("pers:sair: a Aninha sai do mundo e o Bento deixa de vê-la", sp.get("ok", false) and await esperar(func(): return avisos(B, "jog-").any(func(x): return x.d.id == jogo.jid)))
	var ea2: Dictionary = await Rede.pedir("pers:entrar", {"id": int(ea.personagem.id)})
	conf("entrando de novo, a Aninha volta onde estava (%s)" % Vector2(ea2.estado.x, ea2.estado.y), Vector2(ea2.estado.x, ea2.estado.y).distance_to(jogo.heroi.pos()) < 2, ea2.estado)
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
