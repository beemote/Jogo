extends Node
# TESTE DA ETAPA 6, PARTE 4b (jogo + servidor de verdade, sem tela): FAZENDA PELO JOGO — usar o pergaminho na mochila começa a obra ali,
# "Entregar materiais (F)" passa as 3 fases, a fazenda aparece desenhada (chão, cerca, espantalho); no canteiro "Plantar (F)" abre as
# sementes, plantar mostra a planta; "Regar (F)" com o balde molha a terra. Rodar: testes/rodar.sh etapa6m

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

func dar(id: String, q := 1) -> void:
	var antes := Regras.contar(jogo.itens.inventory, id)
	await Rede.pedir("admin:dar", {"item": id, "qtd": q})
	await esperar(func(): return Regras.contar(jogo.itens.inventory, id) >= antes + q, 3.0)

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6m_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 24100 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Agricultora", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.x = float(est.x) + 1600   # longe da vila
	await Rede.pedir("admin:ir", {"x": est.x, "y": est.y})
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	var perg: String = D.farm.pergaminhos.P
	await dar(perg)
	await jogo.fazendas.iniciar_obra(perg)
	conf("usar o pergaminho: a obra começa onde o herói está", jogo.fazendas.obras.size() == 1 and Regras.contar(jogo.itens.inventory, perg) == 0, jogo.fazendas.obras)
	await get_tree().process_frame
	conf("perto da obra: \"Entregar materiais (F)\" e a obra desenhada", jogo._dica.text == "Entregar materiais (F)" and jogo.fazendas._vis.has("obra:" + str(jogo.fazendas.obras[0].id)), jogo._dica.text)
	var fases: Array = D.game.construcao.fazendas.P.fases
	for i in fases.size():
		for id in fases[i]:
			await dar(id, int(fases[i][id]))
		jogo.interagir()
		await esperar(func(): return jogo.fazendas.obras.is_empty() or int(jogo.fazendas.obras[0].fase) == i + 2, 3.0)
	conf("3 fases entregues pelo F: a fazenda fica pronta", jogo.fazendas.obras.is_empty() and jogo.fazendas.fazendas.size() == 1)
	var f: Dictionary = jogo.fazendas.fazendas.values()[0]
	jogo.fazendas.desenhar(true)
	conf("a fazenda aparece desenhada (chão, cerca, espantalho)", jogo.fazendas._vis.has(f.id))
	jogo.heroi.por_em(Vector2((float(f.x) + 2.5) * 32, (float(f.y) + 2.5) * 32 + 5))
	await get_tree().create_timer(0.3).timeout
	await get_tree().process_frame
	conf("no canteiro: \"Plantar (F)\"", jogo._dica.text == "Plantar (F)", jogo._dica.text)
	var cr_id := ""
	for k in D.farm.crops:
		if cr_id == "" and int(D.farm.crops[k].get("level", 1)) == 1 and not D.farm.crops[k].get("arvore"):
			cr_id = k
	await dar(D.farm.crops[cr_id].seed)
	jogo.interagir()
	await get_tree().process_frame
	var b := jogo.janela.find_child("semente_" + cr_id, true, false) as Button if is_instance_valid(jogo.janela) else null
	conf("F abre as sementes da mochila (%s)" % D.farm.crops[cr_id].name, b != null)
	if b:
		b.pressed.emit()
	conf("plantar: a planta entra na fazenda (servidor) e aparece", await esperar(func(): return jogo.fazendas.plantas().keys().any(func(k): return str(k).begins_with(str(f.id) + "|")), 3.0))
	await get_tree().create_timer(0.3).timeout
	conf("plantado: a dica vira \"Regar … (F)\"", jogo._dica.text.begins_with("Regar"), jogo._dica.text)
	await dar("ITM_BALDE_AGUA_v01")
	jogo.interagir()
	conf("regar com o balde: a terra fica molhada (\"crescendo…\")", await esperar(func(): return jogo._dica.text.ends_with("crescendo…"), 3.0), jogo._dica.text)
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
