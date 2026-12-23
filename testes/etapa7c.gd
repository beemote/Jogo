extends Node
# TESTE DA ETAPA 7c (jogo + servidor de verdade, sem tela): a JANELA DE HABILIDADES (K) — pôr habilidade na barra pelo detalhe (a barra da
# HUD segue), trocar o conjunto, cristais com os Fragmentos do Caos conferidos no servidor (CORREÇÃO: não dá para gastar mais do que tem
# na mesma habilidade), tirar o cristal custa ouro, passiva presa pelo nível, resetar (objetivo do tutorial). Rodar: testes/rodar.sh etapa7c

var ok := 0
var falhas := 0
var processos := []
var jogo: Jogo

func arrastar(de: Control, para: Control) -> void:   # segurar e soltar: o Godot pede os dados ao de origem e entrega ao destino
	if de == null or para == null:
		return
	var d = de._get_drag_data(Vector2.ZERO)
	if d != null and para._can_drop_data(Vector2.ZERO, d):
		para._drop_data(Vector2.ZERO, d)
	await get_tree().create_timer(0.3).timeout

func arrastar_mouse(de: Control) -> bool:   # com o mouse de verdade: segurou e mexeu, o arrastar começa
	var vp := get_viewport()
	jogo.janela._rolar.ensure_control_visible(de)
	await get_tree().process_frame
	await get_tree().process_frame
	var a := de.get_global_rect().get_center()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = a
	vp.push_input(ev, true)
	await get_tree().process_frame
	for i in 6:
		var m := InputEventMouseMotion.new()
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		m.position = a + Vector2(0, -6 * (i + 1))
		m.relative = Vector2(0, -6)
		vp.push_input(m, true)
		await get_tree().process_frame
	var arrastando := vp.gui_is_dragging()
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = a
	vp.push_input(up, true)
	await get_tree().process_frame
	return arrastando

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
	return jogo.janela.find_child(nome, true, false) as Button if is_instance_valid(jogo.janela) else null

func apertar(nome: String) -> void:
	var b := botao(nome)
	if b:
		b.pressed.emit()
	for i in 3:
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa7c_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 25000 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Guerreira", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	est.cid = est.skin
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await Rede.pedir("admin:nivel", {"nivel": 8})
	await esperar(func(): return int(jogo.hud.nivel) == 8, 3.0)
	var ch := {"classId": "ini_guerreiro", "level": 8}
	var esperado := Talentos.ganhos(D, ch)
	jogo.abrir_janela("habilidades")
	await esperar(func(): return not jogo.janela.livro.is_empty(), 3.0)
	await get_tree().process_frame
	conf("janela de Habilidades (K): Fragmentos do nível 8 = %d" % esperado, jogo.janela is JanelaHabilidades and int(jogo.janela.livro.fragmentos) == esperado, jogo.janela.livro.get("fragmentos"))
	var sp := Hab.spec(D, ch)
	var sk: Dictionary = sp.skills.filter(func(s): return int(s.get("unlockLevel", 1)) <= 8)[1]
	var presa: Dictionary = sp.skills.filter(func(s): return int(s.get("unlockLevel", 1)) > 8)[0]
	await apertar("hab_" + presa.id)
	conf("habilidade presa (%s, Nv %d): o detalhe avisa e não tem botão de equipar" % [presa.name, int(presa.unlockLevel)], botao("equipar_0") == null)
	await apertar("voltar")
	conf("pôr habilidade presa pelo servidor: recusado", "libera no nível" in str((await Rede.pedir("hab:barra", {"i": 0, "skill": presa.id})).get("erro", "")))
	await apertar("hab_" + sk.id)
	await apertar("equipar_4")
	conf("pôr %s no quadrado 5: a barra da HUD segue" % sk.name, await esperar(func(): return jogo.combate.barra.sets[jogo.combate.barra.atual][4] == sk.id, 3.0), jogo.combate.barra.sets)
	# arrastar (HTML 31/10): segurar a habilidade e soltar no quadrado 1 da barra
	await apertar("voltar")
	var livres: Array = sp.skills.filter(func(s): return int(s.get("unlockLevel", 1)) <= 8 and s.id != sk.id)
	var sk2: Dictionary = livres[-1]
	await jogo.janela._pedir("hab:barra", {"i": 1, "skill": null})   # o quadrado 2 vazio (o arrastar é que põe)
	conf("quadrado 2 vazio antes de arrastar", jogo.combate.barra.sets[jogo.combate.barra.atual][1] == null, jogo.combate.barra.sets)
	await get_tree().create_timer(0.3).timeout
	conf("segurar e mexer a habilidade: o arrastar começa (o ícone vai junto)", await arrastar_mouse(botao("hab_" + sk2.id)))
	await get_tree().create_timer(0.3).timeout
	await arrastar(botao("hab_" + sk2.id), botao("barra_1"))
	conf("arrastar %s até o quadrado 2: equipa (a barra da HUD segue)" % sk2.name, await esperar(func(): return jogo.combate.barra.sets[jogo.combate.barra.atual][1] == sk2.id, 3.0), jogo.combate.barra.sets)
	await arrastar(botao("barra_1"), botao("barra_3"))
	conf("arrastar do quadrado 2 para o 4: troca de lugar", await esperar(func(): return jogo.combate.barra.sets[jogo.combate.barra.atual][3] == sk2.id and jogo.combate.barra.sets[jogo.combate.barra.atual][1] != sk2.id, 3.0), jogo.combate.barra.sets)
	await apertar("hab_" + sk.id)
	var gs: Array = Talentos.grupos(sk)
	var verde: String = gs[0].options[0].key
	var roxo: String = gs[1].options[0].key
	var verm: String = gs[2].options[0].key
	await apertar("cristal_verde_" + verde)
	conf("cristal verde: gasta 1 Fragmento", await esperar(func(): return int(jogo.janela.livro.get("gastos", 0)) == 1, 3.0))
	if esperado >= 3:
		await apertar("cristal_roxo_" + roxo)
		conf("cristal roxo: gasta mais 2 (total 3)", await esperar(func(): return int(jogo.janela.livro.get("gastos", 0)) == 3, 3.0))
		var r: Dictionary = await Rede.pedir("hab:cristal", {"skill": sk.id, "cor": "vermelha", "key": verm})
		conf("CORREÇÃO: o vermelho na MESMA habilidade (custa 3, já gastou %d de %d) é recusado" % [3, esperado], "Sem Fragmentos" in str(r.get("erro", "")) if esperado < 6 else r.get("ok", false), r)
	var ouro0 := int(jogo.itens.get("bronze", 0))
	var custo := Talentos.custo_devolver(D, sk.id, "verde")
	var t: Dictionary = await Rede.pedir("hab:cristal", {"skill": sk.id, "cor": "verde", "key": verde})
	if ouro0 < custo:
		conf("tirar o cristal sem ouro para devolver (%d): recusado" % custo, "ouro" in str(t.get("erro", "")), t)
	else:
		conf("tirar o cristal: devolve o Fragmento e custa %d de ouro" % custo, t.get("ok", false), t)
	var pas: Array = sp.get("passives", [])
	if pas.size():
		conf("passiva presa pelo nível: recusada", "libera no nível" in str((await Rede.pedir("hab:passiva", {"i": 0, "id": pas[0].id})).get("erro", "")) or int(pas[0].get("unlockLevel", 1)) <= 8)
	jogo.janela.atualizar()
	await get_tree().process_frame
	conf("cristais postos (objetivo \"cristal\" do tutorial)", Talentos.cristais_postos({"talents": jogo.talents}) >= 1, jogo.talents)
	await apertar("voltar")
	await apertar("reset")
	await apertar("reset")
	conf("resetar (2 toques): todos os cristais saem", await esperar(func(): return int(jogo.janela.livro.get("gastos", -1)) == 0 and jogo.talents.is_empty(), 3.0))
	await apertar("conjunto_2")
	conf("trocar para o conjunto III (servidor guarda)", await esperar(func(): return int(jogo.janela.livro.get("barSet", 0)) == 2 and jogo.combate.barra.atual == 2, 3.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
