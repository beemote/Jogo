extends Node
# TESTE DA ETAPA 6, PARTE 2 (servidor de verdade, sem tela): comprar e vender nos NPCs (preço dos dados, ouro conferido, só o que a loja
# vende/compra, atributos sorteados no servidor), o banco (itens e ouro), longe do NPC não vende, e a conversa → loja → banco no jogo.
# Rodar: testes/rodar.sh etapa6b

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
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6b_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 21400 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	# jogador comum (sem poderes): na vila inicial
	await Rede.pedir("conta:convidado")
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Comprador", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.faccao = "aerith"
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	var ouro0 := int(jogo.itens.bronze)
	var preco := int(D.items.items.ITM_ARMA_ESPADA_N01.price)
	var c1: Dictionary = await Rede.pedir("loja:comprar", {"loja": "ferreiro", "itemId": "ITM_ARMA_ESPADA_N01", "qtd": 1})
	await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_ARMA_ESPADA_N01") == 1, 3.0)
	var k := -1
	for i in jogo.itens.inventory.size():
		if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == "ITM_ARMA_ESPADA_N01":
			k = i
	conf("comprar a Espada no Ferreiro (na vila): paga %d ouro e ela vem com atributos sorteados" % preco, c1.get("ok", false) and int(jogo.itens.bronze) == ouro0 - preco and k >= 0 and jogo.itens.inventory[k].get("meta") is Dictionary, [c1, jogo.itens.bronze])
	conf("item que o Ferreiro não vende: recusado", "não vende" in (await Rede.pedir("loja:comprar", {"loja": "ferreiro", "itemId": "ITM_POCAO_VIDA_P_v01", "qtd": 1})).get("erro", ""))
	var caro := ""
	for id in D.items.shops.ferreiro.items:
		if int(D.items.items.get(id, {}).get("price", 0)) > 100:
			caro = id
	if caro == "":
		caro = D.items.shops.ferreiro.items[-1]
	conf("sem ouro para o item caro: recusado", "insuficiente" in (await Rede.pedir("loja:comprar", {"loja": "ferreiro", "itemId": caro, "qtd": 99})).get("erro", ""))
	var v1: Dictionary = await Rede.pedir("loja:vender", {"loja": "ferreiro", "slot": k, "qtd": 1})
	conf("vender a Espada no Ferreiro: ele não compra equipamento (só recursos)", v1.has("erro"), v1)
	var cura_vende: Array = D.items.shops.get("feira", {}).get("items", [])
	# banco (na vila)
	var b0: Dictionary = await Rede.pedir("banco:ver")
	conf("o banco abre na vila: 100 espaços e o ouro guardado", b0.get("ok", false) and b0.banco.bankItems.size() == int(D.game.bank.slots), b0.keys())
	var g1: Dictionary = await Rede.pedir("banco:guardar", {"i": k})
	conf("guardar a Espada no banco: sai da mochila e entra no banco (com os atributos)", g1.get("ok", false) and g1.banco.bankItems.any(func(s): return s is Dictionary and s.id == "ITM_ARMA_ESPADA_N01" and s.get("meta") is Dictionary) and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_ARMA_ESPADA_N01") == 0, 3.0), g1)
	var ib := -1
	for i in g1.banco.bankItems.size():
		if g1.banco.bankItems[i] is Dictionary:
			ib = i
	var t1: Dictionary = await Rede.pedir("banco:tirar", {"i": ib})
	conf("tirar do banco: volta para a mochila", t1.get("ok", false) and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_ARMA_ESPADA_N01") == 1, 3.0), t1)
	var bolso := int(jogo.itens.bronze)
	if bolso > 0:
		var o1: Dictionary = await Rede.pedir("banco:ouro", {"guardar": bolso})
		conf("guardar o ouro no banco (%d)" % bolso, o1.get("ok", false) and int(o1.banco.bank) == bolso and await esperar(func(): return int(jogo.itens.bronze) == 0, 3.0), o1)
		conf("tirar mais ouro do que tem no banco: recusado", (await Rede.pedir("banco:ouro", {"tirar": bolso + 5})).has("erro"))
		await Rede.pedir("banco:ouro", {"tirar": bolso})
	# janelas: conversa com o Banco da vila → banco
	var banco_npc: Dictionary = {}
	for o in jogo.mundo.npcs:
		if str(o.get_meta("npc").get("shop", "")) == "banco":
			banco_npc = o.get_meta("npc")
	jogo.falar(banco_npc)
	await get_tree().process_frame
	await get_tree().process_frame
	# dono 30/10 (HTML 8.435): o Banco da vila é um baú — tocar abre o cofre direto (sem a conversa)
	conf("tocar no baú do Banco: a janela do banco abre direto (mochila e banco)", await esperar(func(): return jogo.janela is JanelasNpc.JanelaBanco, 3.0), jogo.janela)
	jogo.falar(banco_npc)
	conf("a 2ª vez vai direto para o banco (sem conversa)", await esperar(func(): return jogo.janela is JanelasNpc.JanelaBanco, 3.0))
	await get_tree().create_timer(0.6).timeout   # o banco da 2ª conversa chega pela rede
	jogo.abrir_loja("ferreiro")
	await get_tree().process_frame
	conf("loja do Ferreiro: a lista do que ele vende com os preços", jogo.janela is JanelasNpc.Loja and jogo.janela.find_children("*", "Button", true, false).size() > 20)
	# longe da vila: não vende
	var pos := Vector2(est.x, est.y)
	for i in 230:   # anda ~3.200 px para o oeste (14 px a cada 100 ms = 140 px/s): sai da vila (a vila inicial cresceu no HTML 8.441–8.458)
		pos.x -= 14
		jogo.heroi.por_em(pos)   # o jogo manda a posição do herói (posHz)
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.3).timeout
	var longe: Dictionary = await Rede.pedir("loja:comprar", {"loja": "ferreiro", "itemId": "ITM_ARMA_ESPADA_N01", "qtd": 1})
	conf("longe da vila (100 casas): \"Chegue perto do NPC\"", "perto do NPC" in longe.get("erro", ""), longe)
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
