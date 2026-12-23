extends Node
# TESTE DA ETAPA 6, PARTE 3h (jogo + servidor de verdade, sem tela): as abas novas das oficinas pelos BOTÕES da janela — Vidraria (fazer
# gema, engastar no encaixe de um item Raro, encantar), Ferreiro (reforjar uma linha, destruir com confirmação) e Trocador (Aerith ⇄
# Karun). Rodar: testes/rodar.sh etapa6k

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

func botao(nome: String) -> Button:
	return jogo.janela.find_child(nome, true, false) as Button

func aba(nome: String) -> void:
	botao("aba_" + nome).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame

func qtd(id: String) -> int:
	return Regras.contar(jogo.itens.inventory, id)

func dar(id: String, q := 1, rar := "") -> void:
	var antes := qtd(id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q, "raridade": rar})
	await esperar(func(): return qtd(id) >= antes + q, 3.0)

func espaco(id: String) -> int:
	for i in jogo.itens.inventory.size():
		if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == id:
			return i
	return -1

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6k_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 23500 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Joalheira", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	await Rede.pedir("admin:ouro", {"qtd": 500})
	# ---- Vidraria: fazer uma gema
	var R: Dictionary = D.game.gemas.receitas[0]
	for id in R.need:
		await dar(id, int(R.need[id]))
	jogo.abrir_loja("vidraria")
	await get_tree().process_frame
	conf("Vidraria: abas Gemas / Encantamentos / Engastar (como o HTML)", jogo.janela is JanelasOficina.Producao and botao("aba_gemas") != null and botao("aba_encantamentos") != null and botao("aba_engastar") != null)
	conf("Gemas no molde do Ferreiro: a régua de NÍVEL e o ícone da gema", botao("jn_%d" % int(R.nivel)) != null and botao("js_" + R.out) != null)
	if not botao("joia_" + R.out):
		botao("jn_%d" % int(R.nivel)).pressed.emit()
		await get_tree().process_frame
		botao("js_" + R.out).pressed.emit()
		await get_tree().process_frame
	conf("Gemas: com os materiais o ⚒ CRIAR fica ligado", botao("joia_" + R.out) != null and not botao("joia_" + R.out).disabled)
	botao("joia_" + R.out).pressed.emit()
	conf("Fazer: a gema (%s) entra na mochila" % D.items.items[R.out].name, await esperar(func(): return qtd(R.out) == 1, 3.0))
	# ---- engastar num item Raro (1 encaixe)
	await dar("ITM_ARMA_ESPADA_N01", 1, "Raro")
	await aba("engastar")
	var ref := "inv:%d" % espaco("ITM_ARMA_ESPADA_N01")
	var b_item := botao("item_" + ref.replace(":", "_"))
	if b_item:
		b_item.pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
	var bg := botao("gema_0_" + R.out)
	conf("Engastar: o item Raro mostra 1 encaixe e a gema para pôr", bg != null, jogo.janela.F)
	if bg:
		bg.pressed.emit()
	var k := espaco("ITM_ARMA_ESPADA_N01")
	conf("engastar: a gema sai da mochila e vai para o encaixe do item", await esperar(func(): return qtd(R.out) == 0 and jogo.itens.inventory[k].get("meta", {}).get("gemas", []).has(R.out), 3.0), jogo.itens.inventory[k])
	# ---- encantar
	var RE: Dictionary = D.game.gemas.receitas.filter(func(x): return x.tipo == "encantamento")[0]
	await dar(RE.out)
	await aba("engastar")   # no HTML o encantamento também é aplicado no Engastar
	var be := botao("encant_" + RE.out)
	conf("Encantar: o encantamento aparece para aplicar", be != null)
	if be:
		be.pressed.emit()
	conf("encantar: o item fica com o encantamento", await esperar(func(): return jogo.itens.inventory[k].get("meta", {}).get("encant") == RE.out, 3.0), jogo.itens.inventory[k].get("meta"))
	# ---- Ferreiro: reforjar e destruir
	var custo := Regras.reforjar_custo(D, "ITM_ARMA_ESPADA_N01")
	await dar(custo.barra, int(custo.qtd))
	jogo.abrir_loja("ferreiro")
	await get_tree().process_frame
	await aba("reforjar")
	jogo.janela.F.ref = "inv:%d" % k
	jogo.janela.atualizar()
	await get_tree().process_frame
	var antes: Array = jogo.itens.inventory[k].meta.attrs.duplicate(true)
	var br := botao("reforjar_0")
	conf("Reforjar: com as barras e o ouro o botão da 1ª linha fica ligado", br != null and not br.disabled)
	if br:
		br.pressed.emit()
	conf("reforjar: gasta as barras e o servidor sorteia a linha de novo", await esperar(func(): return qtd(custo.barra) == 0, 3.0) and jogo.itens.inventory[k].meta.attrs.size() == antes.size(), [antes, jogo.itens.inventory[k].meta.attrs])
	await aba("destruir")
	jogo.janela.F.ref = "inv:%d" % k
	jogo.janela.atualizar()
	await get_tree().process_frame
	var bd := botao("destruir")
	conf("Destruir: o botão pede confirmação", bd != null, [jogo.janela.aba, jogo.janela.F, jogo.janela.corpo.get_children().map(func(c): return c.name + ":" + c.get_class())])
	var volta := Regras.destruir(D, "ITM_ARMA_ESPADA_N01")
	if bd:
		bd.pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		conf("1º toque só arma a confirmação (o item continua)", qtd("ITM_ARMA_ESPADA_N01") == 1 and botao("destruir").text.begins_with("Confirmar"))
		botao("destruir").pressed.emit()
	conf("2º toque: destrói (%s)" % ("devolve " + str(volta.get("itens")) if volta.size() else "sem receita"), await esperar(func(): return qtd("ITM_ARMA_ESPADA_N01") == 0, 3.0) if volta.size() else true)
	# ---- Trocador
	var par: Dictionary = D.game.trocaMateriais.pares[0]
	await dar(par.aerith, 3)
	jogo.abrir_loja("troca")
	await get_tree().process_frame
	var bt := botao("trocar_0_ae")
	conf("Trocador: mostra a troca do material de Aerith pelo de Karun", bt != null)
	if bt:
		bt.pressed.emit()
	conf("trocar 1: sai 1 de Aerith, entra 1 de Karun", await esperar(func(): return qtd(par.aerith) == 2 and qtd(par.karun) == 1, 3.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
