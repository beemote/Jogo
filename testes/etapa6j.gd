extends Node
# TESTE DA ETAPA 6, PARTE 3g (jogo + servidor de verdade, sem tela): PESCA NO JOGO — o laguinho da vila inicial (sempre aberto) chega do
# servidor; perto dele com a vara aparece "Pescar (F)"; F lança (o servidor sorteia o peixe), puxar cedo perde; depois da mordida ("!")
# F abre o minijogo; zerar a vida do peixe = o servidor põe o peixe na mochila e dá XP de Pesca. Rodar: testes/rodar.sh etapa6j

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
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6j_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 23200 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	var D: Dictionary = Dados.tabelas
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Pescadora", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	var est: Dictionary = e.estado
	conf("os cardumes chegam do servidor ao entrar (%d)" % est.get("spots", {}).size(), est.get("spots", {}).has("SPOT_INICIO_AER") and est.spots.SPOT_INICIO_AER.fase == "aberto", est.get("spots", {}).get("SPOT_INICIO_AER"))
	# um lugar em terra na beira do laguinho
	var s: Dictionary = est.spots.SPOT_INICIO_AER
	var c := Vector2(float(s.x) * 32, float(s.y) * 32)
	var mapa := Mapa.new()
	var lugar := Vector2.ZERO
	for r in range(40, 190, 8):
		for k in 24:
			var q := c + Vector2.from_angle(k / 24.0 * TAU) * r
			if lugar == Vector2.ZERO and not mapa.bloqueado(q.x, q.y) and not mapa.agua(q.x, q.y):
				lugar = q
	conf("há terra na beira do laguinho (%d px do centro)" % roundi(lugar.distance_to(c)), lugar != Vector2.ZERO)
	await Rede.pedir("admin:ir", {"x": lugar.x, "y": lugar.y})
	est.cid = est.skin
	est.x = lugar.x
	est.y = lugar.y
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	conf("perto do laguinho sem vara: sem dica de pesca", jogo.pesca.perto() == null)
	await Rede.pedir("admin:dar", {"item": "ITM_FERR_VARA_N01"})
	await esperar(func(): return Regras.contar(jogo.itens.inventory, "ITM_FERR_VARA_N01") == 1, 3.0)
	var k2 := -1
	for i in jogo.itens.inventory.size():
		if jogo.itens.inventory[i] is Dictionary and jogo.itens.inventory[i].id == "ITM_FERR_VARA_N01":
			k2 = i
	await Rede.pedir("inv:equipar", {"i": k2})
	await esperar(func(): return jogo.itens.get("equipment", {}).get("vara") == "ITM_FERR_VARA_N01", 3.0)
	await get_tree().create_timer(1.1).timeout
	conf("com a vara: a dica \"Pescar (F)\" e o cardume desenhado", jogo._dica.visible and jogo._dica.text == "Pescar (F)" and jogo.pesca._vis.has("SPOT_INICIO_AER"), [jogo._dica.text, jogo.pesca._vis.keys()])
	var msgs := []
	jogo.mensagem.connect(func(t): msgs.append(t))
	jogo.interagir()
	conf("F: lança a linha (a boia aparece no 3D; sem tela, só a pescaria)", not jogo.pesca.pescando.is_empty() and (is_instance_valid(jogo.pesca._boia) or not Vista.pronto()) and msgs[-1].begins_with("Linha lançada"), msgs.slice(-1))
	conf("o servidor sorteia o peixe ao lançar", await esperar(func(): return jogo.pesca.pescando.get("roll") != null, 3.0))
	jogo.interagir()
	conf("puxar antes da mordida: \"Puxou cedo demais!\" e a linha volta", msgs[-1] == "Puxou cedo demais!" and jogo.pesca.pescando.is_empty(), msgs.slice(-1))
	await get_tree().create_timer(0.3).timeout
	jogo.interagir()
	conf("lança de novo e espera a mordida (\"!\")", await esperar(func(): return jogo.pesca.pescando.get("bite", false), 9.0))
	jogo.interagir()
	conf("F na mordida: abre o minijogo com a vida do peixe", jogo.pesca.jogo_ui != null and jogo.pesca.jogo_ui.mx > 0 and msgs[-1].contains("fisgado"), msgs.slice(-1))
	var mj = jogo.pesca.jogo_ui
	var h0: int = mj.hp
	mj.pos = mj.zona.x + mj.zona.w * 0.05   # o cursor no verde (fora do vermelho)
	mj.golpe()
	conf("acertar o verde tira o dano da vara (%d → %d)" % [h0, mj.hp], mj.hp < h0)
	var h1: int = mj.hp
	mj.pos = 1.0 if mj.zona.x > 0.5 else 0.0
	if mj.pos >= mj.zona.x and mj.pos <= mj.zona.x + mj.zona.w:
		mj.pos = 0.5
	mj.golpe()
	conf("errar não tira vida", mj.hp == h1)
	var antes: int = jogo.itens.inventory.filter(func(x): return x != null).size()
	mj.hp = 1
	mj.pos = mj.zona.x + mj.zona.w / 2
	mj.golpe()
	conf("zerar a vida: o servidor põe o peixe na mochila (\"Pescou …\")", await esperar(func(): return jogo.itens.inventory.filter(func(x): return x != null).size() > antes or Regras.contar(jogo.itens.inventory, "ITM_PEIXE_L01_v01") > 0, 4.0) and await esperar(func(): return msgs[-1].begins_with("Pescou"), 2.0), msgs.slice(-2))
	conf("o minijogo fecha e a linha volta", jogo.pesca.jogo_ui == null and jogo.pesca.pescando.is_empty())
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
