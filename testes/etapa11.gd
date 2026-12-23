extends Node
# TESTE DA ETAPA 11 (servidor de verdade, dois aparelhos): PAINEL DO ADMINISTRADOR — conta comum é barrada (e anotada); resumo; buscar e ver um
# jogador ONLINE; dar/tirar item, ouro e nível valem na hora no aparelho dele; silenciar no chat e liberar; reportes (marcar corrigido); registros;
# REGRAS DO JOGO: publicar a versão editada de um arquivo (vale no servidor e o aparelho recebe ao entrar) e voltar ao original; expulsar; banir
# (derruba e não entra mais) e desbanir; o painel abre pelas Configurações só para o administrador.
# Rodar: testes/rodar.sh etapa11

var ok := 0
var falhas := 0
var processos := []
var jogo: Jogo
var msgs := []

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

func pausa(s: float) -> void:
	await get_tree().create_timer(s).timeout

func botao(nome: String) -> Button:
	return jogo.janela.find_child(nome, true, false) as Button if is_instance_valid(jogo.janela) else null

func dar(id: String, q := 1) -> void:
	var antes := Regras.contar(jogo.itens.get("inventory", []), id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q})
	await esperar(func(): return Regras.contar(jogo.itens.get("inventory", []), id) >= antes + q, 3.0)

func ir(p: Vector2) -> void:
	await Rede.pedir("admin:ir", {"x": p.x, "y": p.y})
	jogo.heroi.por_em(p)
	jogo.mundo.centro = p
	jogo.mundo.atualizar(true)
	await pausa(0.3)

# uma beira de água: chão firme com água para o bote a até 5 ladrilhos (procura em volta de onde nasceu)
func beira(c: Vector2, tp := "bote") -> Array:
	var N := jogo.naval
	for r in range(4, 260, 4):
		for k in 32:
			var a := TAU * k / 32.0
			var p := (c + Vector2(cos(a), sin(a)) * r * 32).snapped(Vector2(32, 32)) + Vector2(16, 16)
			jogo.mundo.centro = p
			if N.terra(p.x, p.y) and N.terra_perto(p, 0) != null:
				var w = N.agua_perto(p, tp, 5)
				if w != null:
					return [p, w]
	return []

func entrar_cli(nome: String, email: String, porta: int) -> Array:
	var r := cliente(nome)
	await ligar(r, porta)
	await r.pedir("conta:criar", {"email": email, "senha": "senha12345"})
	var p: Dictionary = await r.pedir("pers:criar", {"nome": nome, "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await r.pedir("pers:entrar", {"id": p.personagem.id})
	return [r, e, int(p.personagem.id)]

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa11_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 28400 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Chefona", "classe": "ini_guerreiro", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	est.admin = ea.get("admin", false)
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	var xb := await entrar_cli("Bento", "bento@teste.com", porta)
	var B: Node = xb[0]
	var bid: int = xb[2]
	conf("conta comum: o painel é barrado", "administrador" in str((await B.pedir("admin:resumo")).get("erro", "")))
	var r: Dictionary = await Rede.pedir("admin:resumo")
	conf("resumo: 2 online, contas e personagens", r.get("ok", false) and r.online.size() == 2 and int(r.contas) == 2, r)
	conf("…a tentativa da conta comum ficou anotada (alerta de segurança)", int(r.seguranca24h) >= 1)
	r = await Rede.pedir("admin:buscar", {"texto": "bent"})
	conf("buscar: acha o Bento (online)", r.get("personagens", []).any(func(p): return p.nome == "Bento" and p.online), r)
	r = await Rede.pedir("admin:personagem", {"id": bid})
	var cid: int = int(r.personagem.contaId)
	conf("ver o Bento: mochila e ouro", r.get("ok", false) and r.character.inventory is Array, r.get("personagem"))
	r = await Rede.pedir("admin:darItem", {"id": bid, "itemId": "ITM_POCAO_VIDA_P_v01", "qtd": 7})
	conf("dar 7 poções ao Bento: chega na hora no aparelho dele", r.get("ok", false) and int(r.entregues) == 7 and await esperar(func(): return avisos(B, "pers:itens").any(func(x): return Regras.contar(x.d.inventory, "ITM_POCAO_VIDA_P_v01") >= 7), 3.0), r)
	var inv: Array = avisos(B, "pers:itens").back().d.inventory
	var k := -1
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].id == "ITM_POCAO_VIDA_P_v01":
			k = i
	r = await Rede.pedir("admin:tirarItem", {"id": bid, "lugar": "inventory", "slot": k, "qtd": 2})
	conf("tirar 2 dessas poções", r.get("ok", false) and int(r.tirado.qtd) == 2, r)
	r = await Rede.pedir("admin:dinheiro", {"id": bid, "bronze": 555})
	conf("definir o ouro do Bento: 555", r.get("ok", false) and await esperar(func(): return int(avisos(B, "pers:itens").back().d.get("bronze", 0)) == 555, 3.0))
	r = await Rede.pedir("admin:nivelPers", {"id": bid, "nivel": 12})
	conf("definir o nível do Bento: 12", r.get("ok", false) and int((await Rede.pedir("admin:personagem", {"id": bid})).personagem.nivel) == 12)
	r = await Rede.pedir("admin:silenciar", {"contaId": cid, "minutos": 5, "motivo": "spam"})
	conf("silenciar o Bento: não fala no chat", r.get("ok", false) and "silenciado" in str((await B.pedir("chat", {"canal": "local", "texto": "oi"})).get("erro", "")))
	await Rede.pedir("admin:silenciar", {"contaId": cid, "minutos": 0})
	conf("…liberar: fala de novo", (await B.pedir("chat", {"canal": "local", "texto": "voltei"})).get("ok", false))
	await B.pedir("social:reportar", {"tipo": "bug", "texto": "A ponte da vila some quando chove."})
	r = await Rede.pedir("admin:reportes", {"estado": "aberto"})
	var rep = r.get("reportes", []).filter(func(x): return "ponte" in str(x.texto))
	conf("reportes: o bug do Bento aparece", rep.size() == 1, r)
	if rep.size():
		# a TELA do painel: aba Reportes → escrever → tocar em Responder (a carta sai pelo servidor)
		var painel := PainelAdmin.new(jogo)
		jogo.add_child(painel)
		painel.ir("reportes")
		await esperar(func(): return painel.find_child("resposta_%d" % int(rep[0].id), true, false) != null, 3.0)
		var campo: LineEdit = painel.find_child("resposta_%d" % int(rep[0].id), true, false)
		var b_resp: Button = painel.find_child("responder_%d" % int(rep[0].id), true, false)
		conf("painel › Reportes: cada reporte tem o campo da resposta e os botões Responder / Responder e corrigir", campo != null and b_resp != null and painel.find_child("responder_corrigir_%d" % int(rep[0].id), true, false) != null)
		if campo and b_resp:
			campo.text = "Oi Bento, vamos olhar a ponte hoje!"
			b_resp.pressed.emit()
			conf("tocar em Responder: a carta chega no Correio do Bento", await esperar(func(): return avisos(B, "correio:nova").size() > 0, 3.0))
		painel.queue_free()
		var vazio: Dictionary = await Rede.pedir("admin:reporte:responder", {"id": rep[0].id, "texto": "  "})
		conf("responder ao reporte sem texto: recusado", vazio.has("erro"), vazio)
		var rs: Dictionary = await Rede.pedir("admin:reporte:responder", {"id": rep[0].id, "texto": "Obrigado! A ponte já foi arrumada, atualize o jogo."})
		conf("responder ao reporte: a carta vai para o Bento (online)", rs.get("ok", false) and rs.get("para") == "Bento" and rs.get("online", false), rs)
		conf("…o Bento é avisado na hora (correio:nova)", await esperar(func(): return avisos(B, "correio:nova").size() > 0, 3.0))
		var cx_b: Dictionary = await B.pedir("correio:caixa")
		var carta = cx_b.get("cartas", []).filter(func(c): return "reporte" in str(c.assunto))
		conf("…a carta está no Correio dele, de Equipe Elyndra, com a resposta e o reporte citado", carta.size() == 2 and carta.all(func(c): return c.de == "Equipe Elyndra" and "ponte da vila some" in str(c.texto)) and carta.any(func(c): return "ponte já foi arrumada" in str(c.texto)), cx_b)
		var lista_r: Dictionary = await Rede.pedir("admin:reportes", {})
		conf("…o painel guarda a resposta no reporte", lista_r.reportes.any(func(x): return int(x.id) == int(rep[0].id) and "ponte já foi arrumada" in str(x.get("resposta", ""))))
		await Rede.pedir("admin:reporte:marcar", {"id": rep[0].id, "estado": "corrigido", "nota": "arrumado"})
		conf("…marcar corrigido", int((await Rede.pedir("admin:reportes", {"estado": "aberto"})).abertos) == 0)
	r = await Rede.pedir("admin:registros", {"tipo": "admin:"})
	conf("registros: as ações do administrador estão anotadas", r.get("registros", []).any(func(g): return g.tipo == "admin:dar-item") and r.registros.any(func(g): return g.tipo == "admin:dinheiro"))
	# ---------------- regras do jogo
	var g = JSON.parse_string(str(await DadosJogo.juntar(func(i): return await Rede.pedir("admin:dados:ler", {"arquivo": "game", "parte": i}))))
	var antes := int(g.petsGuilda.duracaoMin)
	g.petsGuilda.duracaoMin = antes + 15
	r = await PainelAdmin.publicar("game", JSON.stringify(g))
	conf("publicar a regra editada (pets duram +15 min)", r.get("ok", false), r)
	conf("…JSON quebrado é recusado", "inválido" in str((await Rede.pedir("admin:dados:publicar", {"arquivo": "game", "conteudo": "{ruim"})).get("erro", "")))
	r = await Rede.pedir("admin:dados:lista")
	conf("…a lista marca o arquivo como editado", r.arquivos.any(func(a): return a.arquivo == "game" and a.editado))
	var xc := await entrar_cli("Clara", "clara@teste.com", porta)
	conf("…quem entra recebe a versão nova (dadosHashes → dados:pegar)", (xc[1] as Dictionary).get("dadosHashes", {}).has("game") and int(JSON.parse_string(str(await DadosJogo.juntar(func(i): return await xc[0].pedir("dados:pegar", {"arquivo": "game", "parte": i})))).petsGuilda.duracaoMin) == antes + 15)
	await Rede.pedir("admin:dados:voltar", {"arquivo": "game"})
	conf("voltar ao original", int(JSON.parse_string(str(await DadosJogo.juntar(func(i): return await Rede.pedir("admin:dados:ler", {"arquivo": "game", "parte": i})))).petsGuilda.duracaoMin) == antes)
	# ---------------- painel na tela
	jogo.abrir_janela("config")
	conf("Configurações do administrador: botão Painel do administrador", await esperar(func(): return botao("painel_admin") != null, 3.0))
	botao("painel_admin").pressed.emit()
	var achar := func():
		for c in jogo.get_children():
			if c is PainelAdmin:
				return c
		return null
	await esperar(func(): return achar.call() != null, 3.0)
	var P: PainelAdmin = achar.call()
	conf("o painel abre no Resumo", P != null and await esperar(func(): return P.corpo.get_child_count() >= 2, 4.0))
	(P.find_child("aba_jogadores", true, false) as Button).pressed.emit()
	conf("aba Jogadores: a lista com o Bento e o botão Ver", await esperar(func(): return P.find_child("ver_%d" % bid, true, false) != null, 4.0))
	(P.find_child("ver_%d" % bid, true, false) as Button).pressed.emit()
	conf("ver o Bento no painel: dar item, banir, silenciar, a mochila", await esperar(func(): return P.find_child("dar", true, false) != null and P.find_child("banir", true, false) != null and P.find_child("tirar_inventory_%d" % k, true, false) != null, 4.0))
	P.fechar()
	# ---------------- expulsar e banir
	r = await Rede.pedir("admin:expulsar", {"id": bid, "motivo": "teste"})
	conf("expulsar: o Bento é desconectado", r.get("ok", false) and await esperar(func(): return not B.conectado(), 4.0))
	r = await Rede.pedir("admin:banir", {"contaId": cid, "horas": 1, "motivo": "trapaça"})
	conf("banir a conta do Bento por 1 h", r.get("ok", false))
	var B2 := cliente("B2")
	await ligar(B2, porta)
	conf("…banido não entra", "banid" in str((await B2.pedir("conta:entrar", {"email": "bento@teste.com", "senha": "senha12345"})).get("erro", "")).to_lower())
	await Rede.pedir("admin:desbanir", {"contaId": cid})
	conf("desbanir: entra de novo", (await B2.pedir("conta:entrar", {"email": "bento@teste.com", "senha": "senha12345"})).has("token") or (await B2.pedir("pers:lista")).has("personagens"))
	var xr: Dictionary = await B2.pedir("pers:entrar", {"id": bid})
	conf("o Bento entra de novo: o jogo avisa que tem carta nova no Correio (a resposta do reporte)", xr.has("estado") and await esperar(func(): return avisos(B2, "correio:novas").size() > 0 and int(avisos(B2, "correio:novas")[0].d.n) >= 1, 3.0), xr.keys())
	conf("não dá para banir o administrador", "administrador" in str((await Rede.pedir("admin:banir", {"contaId": int(est.get("contaId", 1)) if est.get("contaId") else 1, "motivo": "x"})).get("erro", "")))
	_fim()

func _fim() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JanelaConfig.ARQ))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
