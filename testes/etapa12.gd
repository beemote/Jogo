extends Node
# TESTE DA ETAPA 12 (publicar): o endereço do servidor escolhido no aparelho (e o "192.168…" / "meujogo.up.railway.app" virando ws/wss);
# um servidor de verdade — o do Docker (ELY_TESTE_URL=ws://127.0.0.1:18080) ou um que o teste sobe (ELY_TESTE_EXE = o jogo EXPORTADO, para
# conferir que a versão de PC também é servidor; vazio = o Godot com o projeto): criar conta, personagem, entrar, andar, sair, desligar o
# servidor e ligar de novo com o MESMO banco → a sessão e o personagem continuam lá; ATRÁS DE PROXY (ELY_PROXY=1): todos com o mesmo IP
# não se travam uns aos outros, mas errar a senha de UMA conta várias vezes trava só aquela conta.
# Rodar: testes/rodar.sh etapa12        (Docker: ELY_TESTE_URL=ws://127.0.0.1:18080 ELY_TESTE_FASE=criar|conferir testes/rodar.sh etapa12)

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

func cliente(nome: String) -> Node:
	var raiz := Node.new()
	raiz.name = nome
	get_tree().root.add_child(raiz)
	var r: Node = load("res://comum/rede.gd").new()
	r.name = "Rede"
	raiz.add_child(r)
	get_tree().set_multiplayer(SceneMultiplayer.new(), raiz.get_path())
	return r

func ligar(r: Node, url: String) -> bool:
	for i in 60:
		if await r.conectar(url, 2.0):
			return true
		await get_tree().create_timer(0.5).timeout
	return false

func subir(porta: int, banco: String, extra := []) -> int:
	var exe := OS.get_environment("ELY_TESTE_EXE")
	var args := ["--headless"]
	if exe == "":
		exe = OS.get_executable_path()
		args += ["--path", ProjectSettings.globalize_path("res://")]
	args += ["--", "--servidor", "--porta=%d" % porta, "--banco=" + banco]
	args.append_array(extra)
	var pid := OS.create_process(exe, args)
	processos.append(pid)
	return pid

# criar (ou conferir) a conta de teste num servidor: devolve o token da sessão
func jogar(url: String, email: String, nome: String) -> String:
	var r := cliente("C" + str(randi()))
	conf("liga no servidor (%s)" % url, await ligar(r, url))
	var c: Dictionary = await r.pedir("conta:criar", {"email": email, "senha": "senha12345"})
	conf("cria a conta", c.get("ok", false) or c.has("token"), c)
	var p: Dictionary = await r.pedir("pers:criar", {"nome": nome, "classe": "ini_guerreiro", "faccao": "aerith"})
	conf("cria o personagem", p.has("personagem"), p)
	var e: Dictionary = await r.pedir("pers:entrar", {"id": p.personagem.id})
	conf("entra no mundo (estado do personagem veio do servidor)", e.has("estado"), e.keys())
	var pos: Vector2 = Vector2(float(e.estado.get("pos", {}).get("x", 0)), float(e.estado.get("pos", {}).get("y", 0))) if e.estado.get("pos") is Dictionary else Vector2.ZERO
	r.mandar_rapido("pos", {"x": pos.x + 6, "y": pos.y, "dir": "right", "andando": true})
	await get_tree().create_timer(0.4).timeout
	conf("sai para a tela dos personagens", (await r.pedir("pers:sair")).get("ok", false))
	r.desconectar()
	return str(c.get("token", ""))

func conferir(url: String, token: String, email: String, nome: String) -> void:
	var r := cliente("D" + str(randi()))
	conf("liga de novo no servidor", await ligar(r, url))
	if token != "":
		var s: Dictionary = await r.pedir("sessao", {"token": token})
		conf("a sessão (lembrar de mim) continua valendo depois de religar", not s.has("erro"), s)
	else:
		var s2: Dictionary = await r.pedir("conta:entrar", {"email": email, "senha": "senha12345"})
		conf("a conta continua lá depois de religar", not s2.has("erro"), s2)
	var l: Dictionary = await r.pedir("pers:lista")
	conf("o personagem continua lá (banco guardado)", str(l.get("personagens", [])).contains(nome), l)
	r.desconectar()

func _ready() -> void:
	await get_tree().process_frame
	# 1) o endereço do servidor no aparelho
	conf("IP da rede vira ws://IP:8080", Entrada.normalizar(" 192.168.0.10 ") == "ws://192.168.0.10:8080")
	conf("IP com porta fica com a porta", Entrada.normalizar("192.168.0.10:9000") == "ws://192.168.0.10:9000")
	conf("domínio vira wss:// (internet, com cadeado)", Entrada.normalizar("meujogo.up.railway.app") == "wss://meujogo.up.railway.app")
	conf("endereço completo fica como está", Entrada.normalizar("ws://10.0.0.2:8080") == "ws://10.0.0.2:8080")
	var antes := Entrada.url_servidor()
	Entrada.guardar_servidor("ws://10.1.2.3:8080")
	conf("o endereço escolhido fica guardado no aparelho", Entrada.url_servidor() == "ws://10.1.2.3:8080", Entrada.url_servidor())
	Entrada.guardar_servidor("")
	conf("…e apagar volta ao padrão do jogo", Entrada.url_servidor() == antes, Entrada.url_servidor())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JanelaConfig.ARQ))

	# 2) um servidor de verdade
	var url := OS.get_environment("ELY_TESTE_URL")
	if url != "":   # o do Docker: a fase "criar", depois `docker restart`, depois a fase "conferir"
		var fase := OS.get_environment("ELY_TESTE_FASE")
		if fase != "conferir":
			await jogar(url, "docker@teste.com", "Dockerina")
		if fase != "criar":
			await conferir(url, "", "docker@teste.com", "Dockerina")
		_fim()
		return
	var pasta := OS.get_user_data_dir().path_join("teste_etapa12_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 28700 + randi() % 200
	var pid := subir(porta, pasta.path_join("b.db"))
	var token := await jogar("ws://127.0.0.1:%d" % porta, "ana@teste.com", "Aninha")
	OS.kill(pid)
	await get_tree().create_timer(1.0).timeout
	subir(porta + 1, pasta.path_join("b.db"))
	await conferir("ws://127.0.0.1:%d" % (porta + 1), token, "ana@teste.com", "Aninha")

	# 3) atrás de um proxy: todos com o mesmo IP
	OS.set_environment("ELY_PROXY", "1")
	subir(porta + 2, pasta.path_join("p.db"), ["--limite-login=3"])
	OS.set_environment("ELY_PROXY", "")
	var u3 := "ws://127.0.0.1:%d" % (porta + 2)
	var A := cliente("PA")
	await ligar(A, u3)
	await A.pedir("conta:criar", {"email": "bia@teste.com", "senha": "senha12345"})
	await A.pedir("conta:criar", {"email": "caio@teste.com", "senha": "senha12345"})
	var erros := []
	for i in 4:
		erros.append(str((await A.pedir("conta:entrar", {"email": "bia@teste.com", "senha": "errada%d" % i})).get("erro", "")))
	conf("errar a senha da Bia 4× trava a conta dela", "Muitas tentativas" in erros[3] and not "Muitas tentativas" in erros[0], erros)
	var c2: Dictionary = await A.pedir("conta:entrar", {"email": "caio@teste.com", "senha": "senha12345"})
	conf("…mas o Caio (mesmo IP do proxy) entra normalmente", not c2.has("erro"), c2)
	_fim()

func _fim() -> void:
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
