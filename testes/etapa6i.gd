extends Node
# TESTE DA ETAPA 6, PARTE 3f (servidor de verdade): PACOTES — fazer na Máquina de Pacotes da cidade (receita conferida no servidor), retirar
# quando pronto, entregar na Guilda de outra cidade (o ouro pela distância, contado no servidor). CORREÇÃO sobre o HTML: a cidade é a da
# posição do jogador — dizer outra região no pedido não muda nada. E as janelas da Máquina e da Guilda. Rodar: testes/rodar.sh etapa6i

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
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6i_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 22900 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Carteiro", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	await Rede.pedir("admin:ir", {"x": est.x, "y": est.y})
	var aqui := JanelasOficina.cidade_do(jogo)
	var lista := RegrasPacotes.da_maquina(D, aqui)
	conf("a cidade inicial (%s) faz pacotes (%d)" % [aqui, lista.size()], lista.size() > 0)
	var pk: Dictionary = lista.filter(func(x): return x.get("receita", []).size())[0]
	jogo.abrir_loja("pacotes")
	await get_tree().process_frame
	conf("Máquina de Pacotes: a janela lista os pacotes da cidade (Produzir desligado sem materiais)", jogo.janela is JanelasOficina.Pacotes and jogo.janela.find_child("produzir_" + pk.id, true, false) != null and jogo.janela.find_child("produzir_" + pk.id, true, false).disabled)
	conf("produzir sem os produtos: \"Faltam produtos\"", "Faltam" in str((await Rede.pedir("npc:pacoteProduzir", {"loja": "pacotes", "pkg": pk.id})).get("erro", "")))
	for r in pk.receita:
		await Rede.pedir("admin:dar", {"item": "ITM_PEIXE_F01_v01" if r.get("grupo") == "peixe" else r.item, "qtd": int(r.qtd)})
	await Rede.pedir("admin:ouro", {"qtd": 100})
	await esperar(func(): return RegrasPacotes.confere(pk, jogo.itens.inventory).ok, 3.0)
	var outro: Dictionary = D.packages.packages.filter(func(x): return x.origin != aqui)[0]
	conf("pacote de outra cidade: \"Esta vila não produz\" (mesmo dizendo a região dele)", "não produz" in str((await Rede.pedir("npc:pacoteProduzir", {"loja": "pacotes", "pkg": outro.id, "regiao": outro.origin})).get("erro", "")))
	var pr: Dictionary = await Rede.pedir("npc:pacoteProduzir", {"loja": "pacotes", "pkg": pk.id})
	conf("produzir %s: gasta os produtos e entra na fila (%d s)" % [pk.name, int(pr.get("segundos", 0))], pr.get("ok", false) and await esperar(func(): return jogo.itens.get("pkgQueue", []).size() == 1 and not RegrasPacotes.confere(pk, jogo.itens.inventory).ok, 3.0), pr)
	conf("retirar antes de ficar pronto: recusado", "não está pronto" in str((await Rede.pedir("npc:pacoteRetirar", {"loja": "pacotes", "pkg": pk.id})).get("erro", "")))
	await get_tree().create_timer(float(pr.get("segundos", 5)) + 0.3).timeout
	var rt: Dictionary = await Rede.pedir("npc:pacoteRetirar", {"loja": "pacotes", "pkg": pk.id})
	conf("pronto: retirar põe o Pacote na mochila", rt.get("ok", false) and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_PACOTE_v01") == 1, 3.0), rt)
	var k := -1
	for i in jogo.itens.inventory.size():
		if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == "ITM_PACOTE_v01":
			k = i
	var longe := ""
	var md := 0.0
	for c in RegrasPacotes.cidades_entrega(D):
		var dd = RegrasPacotes.distancia(D, aqui, c)
		if dd != null and float(dd) > md:
			md = float(dd)
			longe = c
	var e0: Dictionary = await Rede.pedir("npc:pacoteEntregar", {"loja": "entrega", "slot": k, "regiao": longe})
	conf("entregar na própria cidade dizendo que está em %s (a mais longe): recusado — a cidade é a da posição" % longe, "nesta cidade" in str(e0.get("erro", "")), e0)
	var perto := ""
	md = 1e9
	for c in RegrasPacotes.cidades_entrega(D):
		var dd2 = RegrasPacotes.distancia(D, aqui, c)
		if c != aqui and dd2 != null and float(dd2) < md:
			md = float(dd2)
			perto = c
	var tw: Array = D.world.net.towns[perto]
	await Rede.pedir("admin:ir", {"x": float(tw[0]) * 32, "y": float(tw[1]) * 32})
	jogo.heroi.por_em(Vector2(float(tw[0]) * 32, float(tw[1]) * 32))
	await get_tree().process_frame
	var ouro0 := int(jogo.itens.bronze)
	var esperado = RegrasPacotes.valor_ouro(D, pk, aqui, perto)
	jogo.abrir_loja("entrega")
	await get_tree().process_frame
	conf("Guilda de Transportes em %s: mostra o pacote e quanto paga (%s ouro)" % [perto, str(esperado)], jogo.janela is JanelasOficina.Entrega and jogo.janela.find_child("entregar_%d" % k, true, false) != null and not jogo.janela.find_child("entregar_%d" % k, true, false).disabled)
	(jogo.janela.find_child("entregar_%d" % k, true, false) as Button).pressed.emit()
	conf("entregar: recebe %s ouro (a distância contada no servidor) e o pacote sai da mochila" % str(esperado), await esperar(func(): return int(jogo.itens.bronze) == ouro0 + int(esperado) and Regras.contar(jogo.itens.inventory, "ITM_PACOTE_v01") == 0, 4.0), [jogo.itens.bronze, ouro0, esperado])
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
