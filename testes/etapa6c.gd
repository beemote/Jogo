extends Node
# TESTE DA ETAPA 6, PARTE 3 (servidor de verdade, sem tela): os serviços dos NPCs decididos no servidor — produzir no Caldeirão do
# Alquimista, forjar no Ferreiro (martelo, taxa, raridade sorteada), destruir, Fornalha (uma vez e "todos"), expandir o cofre, curar
# (preço contado no servidor), bênção do padre, Teleportador de região. Rodar: testes/rodar.sh etapa6c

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

func esperar(f: Callable, s := 8.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func qtd(id: String) -> int:
	return Regras.contar(jogo.itens.inventory, id)

func espaco(id: String) -> int:
	for i in jogo.itens.inventory.size():
		if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == id:
			return i
	return -1

func dar(id: String, q := 1) -> void:
	var antes := qtd(id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q})
	await esperar(func(): return qtd(id) >= antes + q, 3.0)

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6c_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 21700 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Artesao", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	# ---- Caldeirão do Alquimista: Poção de Vida P (2 pós de erva dourada + 1 maçã → 3 poções)
	var r0: Dictionary = await Rede.pedir("npc:produzir", {"loja": "caldeirao", "receita": "REC_POCAO_VIDA_P"})
	conf("produzir sem os materiais: recusado com o que falta", "Faltam" in str(r0.get("erro", "")), r0)
	await dar("ITM_PO_ERVA_DOURADA_v01", 2)
	await dar("ITM_MACA_v01", 1)
	var pocoes := qtd("ITM_POCAO_VIDA_P_v01")
	var r1: Dictionary = await Rede.pedir("npc:produzir", {"loja": "caldeirao", "receita": "REC_POCAO_VIDA_P"})
	conf("produzir a Poção de Vida P: gasta os materiais e dá 3 poções", r1.get("ok", false) and await esperar(func(): return qtd("ITM_POCAO_VIDA_P_v01") == pocoes + 3 and qtd("ITM_MACA_v01") == 0 and qtd("ITM_PO_ERVA_DOURADA_v01") == 0, 3.0), r1)
	conf("produzir dá XP da profissão (alquimista)", r1.get("prof") is Dictionary, r1)
	conf("receita de outra estação: recusada", (await Rede.pedir("npc:produzir", {"loja": "ferreiro", "receita": "REC_POCAO_VIDA_P"})).has("erro"))
	conf("loja que não produz: recusada", "não faz isso" in str((await Rede.pedir("npc:produzir", {"loja": "banco", "receita": "REC_POCAO_VIDA_P"})).get("erro", "")))
	# ---- Ferreiro: forjar Sapatos de Aprendiz (plano: item do Nv 1 + materiais, martelo, taxa)
	var rec := "REC_ARMAD_LEVE_BOTAS_N07"
	var R: Dictionary = {}
	for x in D.crafting.recipes.ferreiro:
		if x.id == rec:
			R = x
	for id in R.need:
		await dar(id, int(R.need[id]))
	var f0: Dictionary = await Rede.pedir("npc:produzir", {"loja": "ferreiro", "receita": rec})
	conf("forjar sem martelo equipado: \"Equipe um martelo\"", "martelo" in str(f0.get("erro", "")), f0)
	await dar("ITM_FERR_MARTELO_N01", 1)
	var eq: Dictionary = await Rede.pedir("inv:equipar", {"i": espaco("ITM_FERR_MARTELO_N01")})
	await esperar(func(): return jogo.itens.get("equipment", {}).get("martelo") == "ITM_FERR_MARTELO_N01", 3.0)
	conf("equipar o martelo (espaço da ferramenta)", eq.get("ok", false) and jogo.itens.get("equipment", {}).get("martelo") == "ITM_FERR_MARTELO_N01", eq)
	await Rede.pedir("admin:ouro", {"qtd": 1000})
	await esperar(func(): return int(jogo.itens.bronze) >= 1000, 3.0)
	var ouro0 := int(jogo.itens.bronze)
	var taxa := Regras.taxa_craft(D, R)
	var f1: Dictionary = await Rede.pedir("npc:produzir", {"loja": "ferreiro", "receita": rec})
	var saiu := str(f1.get("out", ""))
	conf("forjar: sai o item (%s) com raridade sorteada no servidor e cobra a taxa (%d)" % [saiu, taxa], f1.get("ok", false) and f1.get("rarity") != null and await esperar(func(): return qtd(saiu) == 1 and int(jogo.itens.bronze) == ouro0 - taxa, 3.0), [f1, jogo.itens.bronze, ouro0])
	conf("forjar consumiu o item do Nv 1 e os materiais", R.need.keys().all(func(id): return qtd(id) == 0), R.need.keys().map(func(id): return [id, qtd(id)]))
	# ---- destruir: devolve parte dos materiais
	var d1: Dictionary = await Rede.pedir("npc:destruir", {"loja": "ferreiro", "ref": "inv:%d" % espaco(saiu)})
	conf("destruir o item forjado no Ferreiro: some e devolve materiais", d1.get("ok", false) and d1.get("devolve") is Dictionary and await esperar(func(): return qtd(saiu) == 0, 3.0), d1)
	conf("destruir item equipado: recusado (tire primeiro)", (await Rede.pedir("npc:destruir", {"loja": "ferreiro", "ref": "eq:arma"})).has("erro"))
	# ---- Fornalha: 3 pedras → 1 barra; "todos"
	await dar("ITM_MIN2_PEDRA_v01", 10)
	var barras := qtd("ITM_BARRA_PEDRA_v01")
	var u1: Dictionary = await Rede.pedir("npc:fundir", {"loja": "ferreiro", "receita": "FUN_PEDRA"})
	conf("Fornalha: 3 pedras → 1 barra", u1.get("ok", false) and await esperar(func(): return qtd("ITM_BARRA_PEDRA_v01") == barras + 1 and qtd("ITM_MIN2_PEDRA_v01") == 7, 3.0), u1)
	var u2: Dictionary = await Rede.pedir("npc:fundir", {"loja": "ferreiro", "receita": "FUN_PEDRA", "vezes": "todos"})
	conf("Fornalha \"todos\": funde as 7 pedras que dão (2 barras, sobra 1)", int(u2.get("vezes", 0)) == 2 and await esperar(func(): return qtd("ITM_BARRA_PEDRA_v01") == barras + 3 and qtd("ITM_MIN2_PEDRA_v01") == 1, 3.0), u2)
	conf("Fornalha sem pedras suficientes: recusado", "Faltam" in str((await Rede.pedir("npc:fundir", {"loja": "ferreiro", "receita": "FUN_PEDRA"})).get("erro", "")))
	# ---- banco: expandir o cofre
	var ouro1 := int(jogo.itens.bronze)
	var custo := int(D.game.bank.expandCost[0])
	var b1: Dictionary = await Rede.pedir("npc:bancoExpandir", {"loja": "banco"})
	if ouro1 >= custo:
		conf("expandir o cofre: +%d espaços por %d de ouro" % [int(D.game.bank.expandSlots), custo], b1.get("ok", false) and int(b1.espacos) == int(D.game.bank.slots) + int(D.game.bank.expandSlots), b1)
	else:
		conf("expandir o cofre sem ouro (%d < %d): recusado" % [ouro1, custo], "insuficiente" in str(b1.get("erro", "")), b1)
	# ---- curar: o preço sai do que falta (não do aparelho)
	var c0: Dictionary = await Rede.pedir("npc:pagar", {"loja": "cura", "servico": "curar", "valor": 1})
	conf("curar com vida e mana cheias: recusado", "cheias" in str(c0.get("erro", "")), c0)
	# ---- bênção do padre
	var ouro2 := int(jogo.itens.bronze)
	var preco := int(D.game.bencaoPadre.precos.ataque)
	var bn: Dictionary = await Rede.pedir("npc:bencao", {"loja": "cura", "perg": "ataque"})
	if ouro2 >= preco:
		conf("bênção do padre (ataque): paga %d e ganha o bônus por %d min" % [preco, int(D.game.bencaoPadre.duracaoMin)], bn.get("ok", false) and bn.get("buff") is Dictionary and await esperar(func(): return int(jogo.itens.bronze) == ouro2 - preco, 3.0), bn)
	else:
		conf("bênção sem ouro: recusada", bn.has("erro"), bn)
	conf("bênção desconhecida: recusada", (await Rede.pedir("npc:bencao", {"loja": "cura", "perg": "voar"})).has("erro"))
	# ---- Teleportador de região
	var tp: Dictionary = await Rede.pedir("npc:teleRegiao", {"regiao": "REG_AER_10"})
	var alvo: Array = D.cities.teleportadores.pos.REG_AER_10
	conf("Teleportador: vai para o da região escolhida (o servidor muda a posição)", tp.get("ok", false) and absf(float(tp.x) - (float(alvo[0]) * 32 + 16)) < 1, tp)
	conf("Teleportador para região que não existe: recusado", (await Rede.pedir("npc:teleRegiao", {"regiao": "REG_NADA"})).has("erro"))
	if not Regras.item(D, "ITM_PACOTE_v01").is_empty():
		await dar("ITM_PACOTE_v01", 1)
	if qtd("ITM_PACOTE_v01") > 0:
		conf("Teleportador com pacote na mochila: bloqueado", "pacote" in str((await Rede.pedir("npc:teleRegiao", {"regiao": "REG_AER_01"})).get("erro", "")))
	conf("pedido de serviço desconhecido: recusado", (await Rede.pedir("npc:voar", {})).has("erro"))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
