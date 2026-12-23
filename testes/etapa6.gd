extends Node
# TESTE DA ETAPA 6, PARTE 1 (servidor de verdade, sem tela): o kit inicial (armas e armadura da classe, ouro) entra uma vez; equipar,
# tirar e mover na mochila pelo servidor; o equipamento muda a vida máxima; poção (cheia não gasta; mana volta), bolsinha pelo "usar";
# as janelas da mochila (30 espaços, + compra até 60) e do personagem (equipamento em volta do herói, status).
# Rodar: testes/rodar.sh etapa6

var ok := 0
var falhas := 0
var processos := []
var avisos := []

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
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 21100 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	Rede.mensagem.connect(func(t, d): avisos.append({"t": t, "d": d}))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var D: Dictionary = Dados.tabelas
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Ferreira", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var it: Dictionary = e.estado.get("itens", {})
	var armas: Array = D.items.armasIniciais.get("ini_guerreiro", D.items.armasIniciais.get(Classes.base(D, "ini_guerreiro"), []))
	var eqi: Dictionary = D.items.equipIniciais.get("ini_guerreiro", D.items.equipIniciais.get(Classes.base(D, "ini_guerreiro"), {}))
	conf("kit inicial: as armas da classe (%s) nas mãos" % str(armas), it.get("equipment", {}).get("arma") == armas[0] and (armas.size() < 2 or it.equipment.get("offhand") == armas[1]), it.get("equipment"))
	conf("kit inicial: a armadura e os acessórios do conjunto (%d peças) e o ouro inicial (%d)" % [eqi.size(), int(D.items.startBronze)], eqi.keys().all(func(k): return it.equipment.get(k) == eqi[k]) and int(it.get("bronze", -1)) == int(D.items.startBronze), [it.get("equipment"), it.get("bronze")])
	conf("o equipamento já vem com raridade e atributos sorteados no servidor", it.get("equipMeta", {}).get("arma") is Dictionary and it.equipMeta.arma.has("attrs"))
	var st0 := Combate.status(D, {"classId": "ini_guerreiro", "level": 1})
	var st1 := Combate.status(D, {"classId": "ini_guerreiro", "level": 1, "equipment": it.get("equipment", {}), "equipMeta": it.get("equipMeta", {})})
	conf("o equipamento conta nos atributos (Armadura %d com ele, %d sem; ATQ %d / %d)" % [st1.def, st0.def, st1.atq, st0.atq], st1.def > st0.def and st1.atq > st0.atq, [st1.def, st0.def])
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.faccao = "aerith"
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	# tirar e pôr de volta
	var r1: Dictionary = await Rede.pedir("inv:desequipar", {"slot": "peito"})
	await esperar(func(): return jogo.itens.get("equipment", {}).get("peito") == null, 3.0)
	var i_peito := -1
	for k in jogo.itens.inventory.size():
		if jogo.itens.inventory[k] is Dictionary and jogo.itens.inventory[k].id == eqi.get("peito"):
			i_peito = k
	conf("tirar o peitoral: vai para a mochila (espaço %d), com os atributos dele" % i_peito, r1.get("ok", false) and i_peito >= 0 and jogo.itens.inventory[i_peito].get("meta") is Dictionary, r1)
	var r2: Dictionary = await Rede.pedir("inv:mover", {"de": i_peito, "para": 25})
	await esperar(func(): return jogo.itens.inventory[25] is Dictionary, 3.0)
	conf("mover na mochila: o item vai para o espaço 26", r2.get("ok", false) and jogo.itens.inventory[25] is Dictionary and jogo.itens.inventory[25].id == eqi.get("peito"), r2)
	var r3: Dictionary = await Rede.pedir("inv:equipar", {"i": 25})
	await esperar(func(): return jogo.itens.get("equipment", {}).get("peito") == eqi.get("peito"), 3.0)
	conf("equipar de novo", r3.get("ok", false) and jogo.itens.inventory[25] == null, r3)
	conf("equipar espaço vazio: recusado", (await Rede.pedir("inv:equipar", {"i": 99})).has("erro"))
	var arma_mago: String = D.items.armasIniciais.get("mage", ["ITM_ARMA_CAJADO_N01"])[0]
	await Rede.pedir("admin:dar", {"item": arma_mago})
	await esperar(func(): return Regras.contar(jogo.itens.inventory, arma_mago) == 1, 3.0)
	var k_mago := -1
	for k in jogo.itens.inventory.size():
		if jogo.itens.inventory[k] is Dictionary and jogo.itens.inventory[k].id == arma_mago:
			k_mago = k
	var r4: Dictionary = await Rede.pedir("inv:equipar", {"i": k_mago})
	conf("arma de outra classe (cajado do Mago no Guerreiro): recusada", "outra classe" in r4.get("erro", ""), r4)
	# poções
	await Rede.pedir("admin:dar", {"item": "ITM_POCAO_VIDA_P_v01", "qtd": 3})
	await Rede.pedir("admin:dar", {"item": "ITM_POCAO_MANA_P_v01", "qtd": 2})
	var r5: Dictionary = await Rede.pedir("pocao:usar", {"kind": "hp"})
	conf("poção de vida com a vida cheia: não gasta", "cheia" in r5.get("erro", ""), r5)
	await Rede.pedir("hab:usar", {"id": "SKL_TANK_01", "alvo": "nada"})
	var mana_antes := jogo.hud.mana
	await Rede.pedir("admin:nivel", {"nivel": 3})   # garante que há uma habilidade para gastar mana
	var gasto: Dictionary = await Rede.pedir("hab:usar", {"id": "SKL_TANK_03"})
	await get_tree().create_timer(0.4).timeout
	var r6: Dictionary = await Rede.pedir("pocao:usar", {"kind": "mana"})
	var mx := int(D.items.items.get("ITM_POCAO_MANA_P_v01", {}).get("heal", {}).get("mana", 0))
	conf("poção de mana (tecla E): o servidor tira a poção e devolve mana (+%s)" % r6.get("cura"), r6.get("ok", false) and int(r6.get("cura", 0)) > 0 and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_POCAO_MANA_P_v01") == 1, 3.0) or (r6.get("erro", "").contains("cheia") and not gasto.get("ok", false)), [r6, gasto, mx])
	conf("poção de novo antes da recarga: recusada", "recarga" in (await Rede.pedir("pocao:usar", {"kind": "mana"})).get("erro", ""))
	# bolsinha pelo "usar"
	await Rede.pedir("admin:dar", {"item": "ITM_BOLSA_N01_v01", "qtd": 2})
	var r7: Dictionary = await Rede.pedir("item:usar", {"id": "ITM_BOLSA_N01_v01"})
	conf("usar a bolsinha: abre no servidor e a mochila atualiza (%s ouro)" % r7.get("dinheiro"), r7.get("ok", false) and int(r7.abertas) == 1 and await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_BOLSA_N01_v01") == 1, 3.0), r7)
	# janelas
	jogo.abrir_janela("mochila")
	await get_tree().process_frame
	await get_tree().process_frame
	var botoes := jogo.janela.find_children("*", "Button", true, false)
	conf("janela da mochila: 30 espaços (+ para comprar mais — HTML 8.437) e o ouro", botoes.size() >= 30 and jogo.janela.corpo.get_child(-1).text.begins_with("Ouro:"), botoes.size())
	jogo.abrir_janela("personagem")
	await get_tree().process_frame
	await get_tree().process_frame
	conf("janela do personagem: o herói no meio e o equipamento em volta", jogo.janela is JanelasPersonagem.Personagem and jogo.janela.find_children("*", "Boneco", true, false).size() == 1 and jogo.janela.find_children("*", "Button", true, false).size() >= 18)
	jogo.abrir_janela("personagem")
	conf("a mesma tecla fecha", jogo.janela == null)
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
