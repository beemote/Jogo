extends Node
# TESTE DA ETAPA 8, PARTE 3 (servidor de verdade, dois aparelhos): CORREIO — carta com texto, item e ouro (o selo é cobrado; o item e o ouro
# saem na hora e ficam guardados na carta), quem recebe é avisado, lê, retira (vai para a mochila), apaga; devolver manda de volta; carta
# vencida com anexos volta sozinha; bloqueio barra a carta. LEILÃO — anunciar (o item sai da mochila), listar com categoria, comprar parte
# (o dinheiro vai para a caixa do vendedor menos a taxa), item com atributos um de cada vez, cancelar (volta para a caixa), receber a caixa;
# as janelas do Correio e do Leiloeiro. Rodar: testes/rodar.sh etapa8c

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

func pos_item(inv: Array, id: String) -> int:
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].id == id:
			return i
	return -1

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com,bento@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa8c_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var arq := pasta.path_join("b.db")
	var porta := 25600 + randi() % 300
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
	await B.pedir("pers:entrar", {"id": pb.personagem.id})
	var aid := int(pa.personagem.id)
	await Rede.pedir("admin:ouro", {"qtd": 1000})
	await B.pedir("admin:ouro", {"qtd": 1000})
	await Rede.pedir("admin:dar", {"item": "ITM_POCAO_VIDA_P_v01", "qtd": 10})
	await pausa(0.3)
	var C: Dictionary = Dados.obter("servidor").correio
	var LL: Dictionary = Dados.obter("servidor").leilao
	# ================= CORREIO
	var ouro0 := int(jogo.itens.bronze)
	var sp := pos_item(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01")
	conf("carta para si mesma: recusada", "você mesmo" in str((await Rede.pedir("correio:enviar", {"para": "Aninha", "texto": "oi"})).get("erro", "")))
	conf("carta para quem não existe: recusada", "Ninguém se chama" in str((await Rede.pedir("correio:enviar", {"para": "Fulano", "texto": "oi"})).get("erro", "")))
	conf("carta vazia: recusada", "vazia" in str((await Rede.pedir("correio:enviar", {"para": "Bento"})).get("erro", "")))
	var selo := int(C.taxa) + int(C.taxaPorAnexo)
	var r: Dictionary = await Rede.pedir("correio:enviar", {"para": "Bento", "assunto": "Presente", "texto": "Para a viagem.", "ouro": 50, "anexos": [{"slot": sp, "qtd": 3}]})
	conf("enviar carta com 3 poções e 50 de ouro: selo %d; o ouro e as poções saem na hora" % selo, r.get("ok", false) and int(r.taxa) == selo and await esperar(func(): return int(jogo.itens.bronze) == ouro0 - 50 - selo and Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01") == 7), [r, jogo.itens.bronze])
	conf("o Bento é avisado (correio:nova)", await esperar(func(): return avisos(B, "correio:nova").any(func(x): return x.d.de == "Aninha" and int(x.d.n) == 1)))
	var cx_b: Dictionary = await B.pedir("correio:caixa")
	var carta: Dictionary = cx_b.cartas[0] if cx_b.get("cartas", []).size() else {}
	conf("a caixa do Bento tem a carta (não lida, com anexos e ouro)", not carta.is_empty() and not carta.lida and int(carta.ouro) == 50 and carta.anexos.size() == 1, cx_b)
	r = await B.pedir("correio:ler", {"id": carta.id})
	conf("ler: marca lida", r.get("ok", false) and r.carta.lida and int(r.naoLidas) == 0, r)
	conf("apagar com anexos pendentes: recusado", "Retire ou devolva" in str((await B.pedir("correio:apagar", {"id": carta.id})).get("erro", "")))
	r = await B.pedir("correio:retirar", {"id": carta.id})
	var itb: Dictionary = ultimo(B, "pers:itens")
	conf("retirar: as 3 poções vão para a mochila e os 50 de ouro para o bolso do Bento", r.get("ok", false) and int(r.ouro) == 50 and await esperar(func(): return Regras.contar(ultimo(B, "pers:itens").get("inventory", []), "ITM_POCAO_VIDA_P_v01") == 3), [r, itb.get("bronze")])
	conf("retirar de novo: recusado", "nada para retirar" in str((await B.pedir("correio:retirar", {"id": carta.id})).get("erro", "")))
	conf("apagar depois de retirar", (await B.pedir("correio:apagar", {"id": carta.id})).get("ok", false))
	# devolver
	sp = pos_item(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01")
	await Rede.pedir("correio:enviar", {"para": "Bento", "assunto": "Volta", "anexos": [{"slot": sp, "qtd": 2}]})
	cx_b = await B.pedir("correio:caixa")
	r = await B.pedir("correio:devolver", {"id": cx_b.cartas[0].id})
	conf("o Bento devolve: a Aninha recebe a carta de volta (aviso)", r.get("ok", false) and await esperar(func(): return jogo._msg.text.contains("Carta devolvida") or jogo._msg.text.contains("✉")), [r, jogo._msg.text])
	var cx_a: Dictionary = await Rede.pedir("correio:caixa")
	conf("…com as 2 poções (devolvida: não se devolve de novo)", cx_a.cartas.size() == 1 and cx_a.cartas[0].devolvida and int(cx_a.cartas[0].anexos[0].qtd) == 2 and "já é uma devolução" in str((await Rede.pedir("correio:devolver", {"id": cx_a.cartas[0].id})).get("erro", "")), cx_a)
	await Rede.pedir("correio:retirar", {"id": cx_a.cartas[0].id})
	conf("a Aninha retira: volta a ter 7 poções", await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01") == 7))
	# carta vencida com anexos volta sozinha
	sp = pos_item(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01")
	r = await Rede.pedir("correio:enviar", {"para": "Bento", "assunto": "Esquecida", "anexos": [{"slot": sp, "qtd": 1}]})
	var bd := Banco.new()
	bd.abrir(arq)
	bd.executar("UPDATE correio SET expira = 1 WHERE id = ?", [int(r.id)])
	bd.fechar()
	cx_a = await Rede.pedir("correio:caixa")
	conf("carta vencida com anexo: volta sozinha para quem mandou", cx_a.cartas.any(func(c): return c.devolvida and "Esquecida" in str(c.assunto) and c.anexos.size() == 1), cx_a)
	# bloqueio
	await B.pedir("social:bloquear", {"persId": aid})
	conf("o Bento bloqueou a Aninha: a carta dela é recusada", "não aceita cartas" in str((await Rede.pedir("correio:enviar", {"para": "Bento", "texto": "oi"})).get("erro", "")))
	await B.pedir("social:desbloquear", {"persId": aid})
	# janela
	jogo.abrir_loja("correio")
	conf("caixa de correio: a janela abre com Caixa, Escrever e Enviadas", await esperar(func(): return jogo.janela is JanelaCorreio and botao("aba_escrever") != null and botao("aba_enviadas") != null, 3.0))
	botao("aba_escrever").pressed.emit()
	await pausa(0.2)
	conf("Escrever: para, assunto, texto, anexos da mochila, selo e Enviar", botao("enviar") != null and jogo.janela.find_child("para", true, false) != null)
	jogo.janela.fechar()
	jogo.janela = null
	# ================= LEILÃO
	await pausa(0.5)
	sp = pos_item(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01")
	conf("preço inválido: recusado", "Preço" in str((await Rede.pedir("leilao:vender", {"slot": sp, "qtd": 1, "precoUnit": 0})).get("erro", "")))
	r = await Rede.pedir("leilao:vender", {"slot": sp, "qtd": 5, "precoUnit": 10, "horas": 12})
	conf("anunciar 5 poções a 10/un: as poções saem da mochila", r.get("ok", false) and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01") == 1), r)
	var anuncio := int(r.id)
	var ls: Dictionary = await B.pedir("leilao:listar", {"categoria": "pocoes"})
	conf("o anúncio aparece para todos (categoria Poções, vendedor Aninha)", ls.anuncios.size() == 1 and ls.anuncios[0].vendedor == "Aninha" and int(ls.anuncios[0].qtd) == 5, ls)
	conf("busca pelo nome que não existe: nada", (await B.pedir("leilao:listar", {"busca": "zzzz"})).anuncios.is_empty())
	conf("comprar o próprio anúncio: recusado", "é seu" in str((await Rede.pedir("leilao:comprar", {"id": anuncio, "qtd": 1})).get("erro", "")))
	r = await B.pedir("leilao:comprar", {"id": anuncio, "qtd": 2})
	conf("o Bento compra 2 (20 de ouro): as poções vão para a mochila dele", r.get("ok", false) and int(r.total) == 20 and await esperar(func(): return Regras.contar(ultimo(B, "pers:itens").get("inventory", []), "ITM_POCAO_VIDA_P_v01") == 5), r)
	var recebe := floori(20 * (1 - float(LL.taxaPct) / 100.0))
	var meus: Dictionary = await Rede.pedir("leilao:meus")
	conf("na caixa da Aninha: %d de ouro (20 − taxa de %d%%); o anúncio fica com 3" % [recebe, int(LL.taxaPct)], meus.caixa.size() == 1 and int(meus.caixa[0].bronze) == recebe and int(meus.anuncios[0].qtd) == 3, meus)
	conf("comprar mais do que restou: recusado", "Só restam 3" in str((await B.pedir("leilao:comprar", {"id": anuncio, "qtd": 4})).get("erro", "")))
	r = await Rede.pedir("leilao:cancelar", {"id": anuncio})
	conf("cancelar: as 3 que sobraram vão para a caixa", r.get("ok", false) and (await Rede.pedir("leilao:meus")).caixa.size() == 2)
	var b0 := int(jogo.itens.bronze)
	r = await Rede.pedir("leilao:receber")
	conf("receber a caixa: +%d de ouro e as 3 poções de volta" % recebe, r.get("ok", false) and int(r.bronze) == recebe and int(r.itens) == 3 and await esperar(func(): return int(jogo.itens.bronze) == b0 + recebe and Regras.contar(jogo.itens.inventory, "ITM_POCAO_VIDA_P_v01") == 4), r)
	# item com atributos (raridade)
	var arma: String = Dados.tabelas.items.armasIniciais.get("mage", ["ITM_ARMA_CAJADO_N01"])[0]
	await Rede.pedir("admin:dar", {"item": arma, "raridade": "Raro"})
	await pausa(0.3)
	var sa := -1
	for i in jogo.itens.inventory.size():
		var s = jogo.itens.inventory[i]
		if s is Dictionary and s.id == arma and s.get("meta", {}).get("rarity") == "Raro":
			sa = i
	r = await Rede.pedir("leilao:vender", {"slot": sa, "qtd": 1, "precoUnit": 100})
	var la: Dictionary = (await B.pedir("leilao:listar", {"categoria": "armas"}))
	conf("anunciar a arma Rara: aparece em Armas com a raridade e os atributos", r.get("ok", false) and la.anuncios.size() == 1 and la.anuncios[0].raridade == "Raro" and la.anuncios[0].meta is Dictionary, la)
	r = await B.pedir("leilao:comprar", {"id": la.anuncios[0].id, "qtd": 1})
	conf("o Bento compra: a arma chega com os mesmos atributos", r.get("ok", false) and await esperar(func(): return ultimo(B, "pers:itens").get("inventory", []).any(func(s): return s is Dictionary and s.id == arma and s.get("meta", {}).get("rarity") == "Raro")), r)
	await Rede.pedir("admin:dar", {"item": "ITM_PACOTE_v01"})
	await pausa(0.3)
	conf("pacote não vai a leilão (leilao.proibidos)", "não pode ir a leilão" in str((await Rede.pedir("leilao:vender", {"slot": pos_item(jogo.itens.inventory, "ITM_PACOTE_v01"), "qtd": 1, "precoUnit": 5})).get("erro", "")))
	# janela do Leiloeiro
	jogo.abrir_loja("leiloeiro")
	conf("Leiloeiro: abas Leilão, Anunciar, Meus anúncios, Caixa e Lotes", await esperar(func(): return jogo.janela is JanelasNpc.JanelaLeilao and botao("aba_anunciar") != null and botao("aba_caixa") != null and botao("aba_comprar") != null, 3.0))
	botao("aba_caixa").pressed.emit()
	conf("aba Caixa: o ouro da venda da arma com Receber tudo", await esperar(func(): return botao("receber") != null, 3.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
