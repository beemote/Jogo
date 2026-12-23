extends Node
# TESTE DA ETAPA 10, PARTE 1: SONS E CONFIGURAÇÕES — o nome antigo vira o som do catálogo e a classe troca o som do golpe; a música certa de
# cada lugar (vila, bioma, mar, noite, masmorra, chefe); as configurações vão para a CONTA no servidor (só as chaves conhecidas, com limite)
# e voltam ao entrar; a janela de Configurações tem os volumes, os sons para ouvir, o zoom e o FPS.
# Rodar: testes/rodar.sh etapa10

var ok := 0
var falhas := 0
var processos := []
var jogo: Jogo
var msgs := []
const COMIDA := "ITM_COMIDA_ENSOPADO_CAMPEAO_v01"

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

func entrar_cli(nome: String, email: String, faccao: String, porta: int, classe := "ini_guerreiro") -> Array:
	var r := cliente(nome)
	await ligar(r, porta)
	await r.pedir("conta:criar", {"email": email, "senha": "senha12345"})
	var p: Dictionary = await r.pedir("pers:criar", {"nome": nome, "classe": classe, "faccao": faccao})
	var e: Dictionary = await r.pedir("pers:entrar", {"id": p.personagem.id})
	return [r, e, int(p.personagem.id)]

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa10_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 28100 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	await ligar(Rede, porta)
	# ---------------- sons
	conf("atalho: attack_melee → SFX_ATAQUE_CORPO", Som.resolver("attack_melee") == "SFX_ATAQUE_CORPO")
	Som.classe = "mage"
	conf("a classe troca o som do golpe (mago: magia)", Som.resolver("attack_melee") == "SFX_MAGIA")
	Som.classe = ""
	var L: Dictionary = Som.cfg().lugares
	conf("música: vila de Solis", Som.musica_do_lugar({"cidade": "REG_AER_01"}) == L.cidades.REG_AER_01)
	conf("música: bioma floresta / mar / noite", Som.musica_do_lugar({"bioma": "floresta"}) == L.biomas.floresta and Som.musica_do_lugar({"mar": true}) == L.mar and Som.musica_do_lugar({"bioma": "campo", "escuro": 0.9}) == L.noite)
	conf("música: masmorra e chefe", Som.musica_do_lugar({"cena": "masmorra", "masmorra": "lucida"}) == L.masmorras.lucida and Som.musica_do_lugar({"cena": "masmorra", "chefe": true}) == L.chefe)
	# ---------------- configurações na conta
	await Rede.pedir("conta:criar", {"email": "ouvido@teste.com", "senha": "senha12345"})
	var r: Dictionary = await Rede.pedir("config:salvar", {"config": {"master": 0.3, "music": 7, "showFps": true, "infiniteMoney": true, "lixo": "x", "zoomNivel": "longe"}})
	conf("config:salvar: só as chaves conhecidas, com limite (poder de teste e lixo fora)", r.get("ok", false) and is_equal_approx(float(r.config.master), 0.3) and float(r.config.music) == 1.0 and not r.config.has("infiniteMoney") and not r.config.has("lixo"), r)
	r = await Rede.pedir("config:ver")
	conf("config:ver: voltam da conta", r.get("config", {}).get("zoomNivel") == "longe" and r.config.get("showFps") == true, r)
	var pa: Dictionary = await Rede.pedir("pers:criar", {"nome": "Ouvinte", "classe": "ini_guerreiro", "faccao": "aerith"})
	var ea: Dictionary = await Rede.pedir("pers:entrar", {"id": pa.personagem.id})
	var est: Dictionary = ea.estado
	est.cid = est.skin
	est.faccao = "aerith"
	jogo = Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	conf("ao entrar: as da conta valem (zoom longe, FPS ligado)", await esperar(func(): return jogo.camera.nivel == "longe" and jogo._fps != null and jogo._fps.visible, 4.0), jogo.camera.nivel)
	jogo.abrir_janela("config")
	conf("janela: volumes, sons para ouvir, zoom e FPS", await esperar(func(): return botao("zoom_perto") != null and jogo.janela.find_child("vol_music", true, false) != null and jogo.janela.find_child("ouvir", true, false).get_child_count() > 3, 3.0))
	(jogo.janela.find_child("vol_music", true, false) as HSlider).value = 0.2
	await pausa(0.5)
	r = await Rede.pedir("config:ver")
	conf("mexer no volume da música salva na conta", is_equal_approx(float(r.config.get("music", -1)), 0.2), r)
	# ---------------- Teleporte Universal (T) e bolinhas de comida (R/G)
	jogo.janela.fechar()
	jogo.janela = null
	conf("tele:ir sem carregar: recusado", "Carregue" in str((await Rede.pedir("tele:ir")).get("erro", "")))
	var p0 := jogo.heroi.pos()
	jogo.teleporte_universal()
	conf("Teleporte: carrega 5 s parado e o servidor leva ao Teleportador mais perto", await esperar(func(): return jogo.heroi.pos().distance_to(p0) > 32 and not jogo._tele_carga, 9.0), [p0, jogo.heroi.pos()])
	conf("…de novo na hora: recarga", "recarga" in str((await Rede.pedir("tele:iniciar")).get("erro", "")))
	conf("…a barra mostra a recarga do teleporte", int(jogo.combate.barra.pronto.get("TELE_UNI", 0)) > Time.get_ticks_msec())
	r = await Rede.pedir("comida:atalho", {"i": 0, "id": "ITM_ARMA_ESPADA_N01"})
	conf("bolinha de comida: só comida com bônus", "comida" in str(r.get("erro", "")))
	r = await Rede.pedir("comida:atalho", {"i": 0, "id": COMIDA})
	conf("pôr a comida na bolinha R (o servidor guarda)", r.get("ok", false) and await esperar(func(): return jogo.itens.get("atalhoComida", [null])[0] == COMIDA, 3.0))
	_fim()

func _fim() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JanelaConfig.ARQ))   # não deixa as configurações do teste no aparelho
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
