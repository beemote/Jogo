extends Node
# TESTE DA ETAPA 2 — servidor e banco, de ponta a ponta pela rede (como os testes do HTML: server/test/protocolo, seguranca, admin, backup):
# cadastro e login (e-mail/senha inválidos, repetido, senha errada), sessão lembrada e sair, personagens (nome, classe inicial, facção,
# nome em uso, 10 por conta, de outra conta, o mesmo personagem em 2 aparelhos), apagar, senha guardada sem texto, administrador,
# backup, reset SÓ dos jogadores e restauração, registros, e o limite de contas por IP.
# Rodar: testes/rodar.sh etapa2

var ok := 0
var falhas := 0
var pasta := ""
var processos := []

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

# um "aparelho" a mais: um nó Rede com a própria conexão (o RPC acha /root/Rede do servidor pelo caminho relativo "Rede")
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

func subir_servidor(porta: int, banco: String, extra := []) -> int:
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + banco]
	args.append_array(extra)
	var pid := OS.create_process(OS.get_executable_path(), args)
	processos.append(pid)
	return pid

func ligar(r: Node, porta: int) -> bool:
	for i in 60:
		if await r.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			return true
		await get_tree().create_timer(0.5).timeout
	return false

func esperar(f: Callable, s := 10.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	await get_tree().process_frame   # a cena termina de montar antes de pendurar os "aparelhos" na raiz
	OS.set_environment("ELY_ADMINS", "chefe@elyndra.com")
	OS.set_environment("ELY_LADOS_TESTE", "1")   # o lado Karun está "fechado" nos dados (dono 17/10); os testes liberam, como no HTML
	pasta = OS.get_user_data_dir().path_join("teste_etapa2_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var arq := pasta.path_join("b.db")
	var porta := 19000 + randi() % 500
	subir_servidor(porta, arq, ["--limite-contas=100", "--limite-login=100"])
	var A := cliente("A")
	conf("o jogo conecta no servidor", await ligar(A, porta))
	conf("o servidor manda 'ola' com a versão do protocolo", await esperar(func(): return A.get_meta("avisos").any(func(x): return x.t == "ola" and x.d.versao == 1)), A.get_meta("avisos"))
	var t0 := Time.get_ticks_msec()

	# ---- cadastro
	conf("e-mail inválido: recusado", (await A.pedir("conta:criar", {"email": "ana@", "senha": "senha12345"})).get("erro", "") == "E-mail inválido.")
	conf("senha curta: recusada", "senha precisa" in (await A.pedir("conta:criar", {"email": "ana@teste.com", "senha": "123"})).get("erro", ""))
	var ca: Dictionary = await A.pedir("conta:criar", {"email": "Ana@Teste.com", "senha": "senha12345"})
	conf("cadastro: conta criada, já entra e recebe o token", ca.has("conta") and ca.conta.email == "ana@teste.com" and not ca.conta.admin and str(ca.get("token", "")).length() > 30, ca)
	print("      (senha calculada em %d ms)" % (Time.get_ticks_msec() - t0))
	var B := cliente("B")
	await ligar(B, porta)
	conf("mesmo e-mail (outras maiúsculas): recusado", "Já existe" in (await B.pedir("conta:criar", {"email": "ANA@teste.com", "senha": "outrasenha1"})).get("erro", ""))
	conf("sem conta não lista personagens", (await B.pedir("pers:lista")).get("erro", "") == "Entre na conta primeiro.")
	# ---- login
	conf("senha errada: recusada (mesma mensagem de e-mail que não existe)", (await B.pedir("conta:entrar", {"email": "ana@teste.com", "senha": "errada123"})).get("erro", "") == "E-mail ou senha errados.")
	conf("e-mail que não existe: mesma mensagem", (await B.pedir("conta:entrar", {"email": "nada@teste.com", "senha": "errada123"})).get("erro", "") == "E-mail ou senha errados.")
	var lb: Dictionary = await B.pedir("conta:entrar", {"email": " ana@teste.com ", "senha": "senha12345"})
	conf("login certo (com espaços e maiúsculas no e-mail)", lb.has("token") and int(lb.conta.id) == int(ca.conta.id), lb)
	var C := cliente("C")
	await ligar(C, porta)
	var sc: Dictionary = await C.pedir("sessao", {"token": lb.token})
	conf("'lembrar de mim': o token entra na conta em outro aparelho", sc.has("conta") and int(sc.conta.id) == int(ca.conta.id), sc)
	await B.pedir("conta:sair")
	conf("depois de sair, o token não entra mais", "expirada" in (await C.pedir("sessao", {"token": lb.token})).get("erro", ""))
	conf("token inventado: recusado", (await C.pedir("sessao", {"token": "abc"})).has("erro"))

	# ---- personagens
	conf("nome inválido: recusado", "Nome de" in (await A.pedir("pers:criar", {"nome": "a", "classe": "ini_mago", "faccao": "aerith"})).get("erro", ""))
	conf("classe que não existe: recusada", (await A.pedir("pers:criar", {"nome": "Aninha", "classe": "dragao", "faccao": "aerith"})).get("erro", "") == "Classe inválida.")
	var j: Dictionary = Personagens.dados_do_jogo()
	if j.soIniciais:
		conf("subclasse direto (sem ser admin): recusada", "classe inicial" in (await A.pedir("pers:criar", {"nome": "Aninha", "classe": "bruxo", "faccao": "aerith"})).get("erro", ""))
	if j.faccoes != null and j.faccoes.get("ativo", false):
		conf("sem lado (facção): recusado", "lado" in (await A.pedir("pers:criar", {"nome": "Aninha", "classe": "ini_mago"})).get("erro", ""))
	var p1: Dictionary = await A.pedir("pers:criar", {"nome": "  Ana   Maga ", "classe": "ini_mago", "faccao": "aerith"})
	conf("personagem criado (espaços arrumados, facção guardada, nível 1)", p1.has("personagem") and p1.personagem.nome == "Ana Maga" and p1.personagem.faccao == "aerith" and p1.personagem.nivel == 1, p1)
	var cb: Dictionary = await B.pedir("conta:criar", {"email": "beto@teste.com", "senha": "senha12345"})
	conf("nome em uso por outra conta (outras maiúsculas): recusado", "em uso" in (await B.pedir("pers:criar", {"nome": "ANA MAGA", "classe": "ini_guerreiro", "faccao": "karun"})).get("erro", ""))
	var pb: Dictionary = await B.pedir("pers:criar", {"nome": "Beto", "classe": "ini_guerreiro", "faccao": "karun"})
	conf("Beto criado do outro lado (Karun)", pb.has("personagem") and pb.personagem.faccao == "karun", pb)
	var maximo := int(Dados.obter("servidor").personagem.porConta)
	for i in maximo - 1:
		await A.pedir("pers:criar", {"nome": "Ana%d" % i, "classe": "ini_arqueiro", "faccao": "aerith"})
	conf("%d personagens na conta" % maximo, (await A.pedir("pers:lista")).personagens.size() == maximo)
	conf("o %dº: recusado" % (maximo + 1), "até %d" % maximo in (await A.pedir("pers:criar", {"nome": "AnaDemais", "classe": "ini_ladino", "faccao": "aerith"})).get("erro", ""))
	conf("entrar no personagem de outra conta: recusado", (await B.pedir("pers:entrar", {"id": p1.personagem.id})).get("erro", "") == "Personagem não encontrado.")
	var en: Dictionary = await A.pedir("pers:entrar", {"id": p1.personagem.id})
	conf("entrar no próprio personagem (com o lugar de nascer e as facções)", en.has("personagem") and en.has("nascer") and en.faccoes != null, en.keys())
	await C.pedir("conta:entrar", {"email": "ana@teste.com", "senha": "senha12345"})
	var en2: Dictionary = await C.pedir("pers:entrar", {"id": p1.personagem.id})
	conf("o mesmo personagem em outro aparelho: entra, e o primeiro é avisado e desconectado", en2.has("personagem") and await esperar(func(): return A.get_meta("avisos").any(func(x): return x.t == "aviso" and x.d.get("codigo") == 4009)) and await esperar(func(): return not A.conectado()), A.get_meta("avisos"))
	var antes: int = (await C.pedir("pers:lista")).personagens.size()
	conf("apagar personagem: sai da lista", (await C.pedir("pers:apagar", {"id": p1.personagem.id})).get("ok", false) and (await C.pedir("pers:lista")).personagens.size() == antes - 1)

	# ---- administrador, backup, reset e restauração
	conf("jogador comum não faz backup", "administrador" in (await B.pedir("admin:backupFazer")).get("erro", ""))
	var D := cliente("D")
	await ligar(D, porta)
	var cd: Dictionary = await D.pedir("conta:criar", {"email": "chefe@elyndra.com", "senha": "senhadochefe"})
	conf("a conta do e-mail de administrador (ELY_ADMINS) é administradora", cd.has("conta") and cd.conta.admin, cd)
	await D.pedir("pers:criar", {"nome": "Chefe", "classe": "ini_mago", "faccao": "aerith"})
	var e0: Dictionary = await D.pedir("admin:backups")
	conf("estado do backup (de hora em hora, guarda 48 h + 30 dias) e quantos jogadores tem", e0.get("ok", false) and int(e0.intervaloMin) == 60 and int(e0.manterHoras) == 48 and int(e0.jogadores.contas) == 2 and int(e0.jogadores.personagens) == maximo + 2, e0.get("jogadores", e0))
	var b1: Dictionary = await D.pedir("admin:backupFazer")
	conf("fazer backup: o arquivo aparece na pasta de backups (ao lado do banco)", b1.get("ok", false) and FileAccess.file_exists(pasta.path_join("backups").path_join(b1.arquivo)) and int(b1.bytes) > 0, b1)
	conf("reset sem escrever RESETAR JOGADORES: recusado", "RESETAR JOGADORES" in (await D.pedir("admin:resetJogadores", {"confirmar": "sim"})).get("erro", ""))
	var rs: Dictionary = await D.pedir("admin:resetJogadores", {"confirmar": "RESETAR JOGADORES"})
	conf("reset: faz um backup antes", rs.get("ok", false) and str(rs.get("backup", "")).ends_with("antes-do-reset.db"), rs)
	conf("reset: quem estava jogando é desconectado", await esperar(func(): return not C.conectado()))
	var e1: Dictionary = await D.pedir("admin:backups")
	conf("reset: somem as contas e personagens dos jogadores; a conta do administrador fica (e o painel continua)", e1.get("ok", false) and int(e1.jogadores.contas) == 0 and int(e1.jogadores.personagens) == 0 and int(e1.jogadores.contasAdmin) == 1, e1.get("jogadores", e1))
	var E := cliente("E")
	await ligar(E, porta)
	conf("a conta antiga do jogador não entra mais", (await E.pedir("conta:entrar", {"email": "ana@teste.com", "senha": "senha12345"})).has("erro"))
	conf("restaurar sem escrever RESTAURAR: recusado", "RESTAURAR" in (await D.pedir("admin:restaurarJogadores", {"arquivo": rs.backup, "confirmar": "ok"})).get("erro", ""))
	conf("restaurar um backup que não existe: recusado", (await D.pedir("admin:restaurarJogadores", {"arquivo": "elyndra-20200101-000000-x.db", "confirmar": "RESTAURAR"})).get("erro", "") == "Backup não encontrado.")
	var rt: Dictionary = await D.pedir("admin:restaurarJogadores", {"arquivo": rs.backup, "confirmar": "RESTAURAR"})
	conf("restaurar: faz um backup antes e volta tudo dos jogadores", rt.get("ok", false) and str(rt.backup).ends_with("antes-de-restaurar.db") and int(rt.restaurado.contas) == 2 and int(rt.restaurado.personagens) == maximo + 2, rt)
	var la: Dictionary = await E.pedir("conta:entrar", {"email": "ana@teste.com", "senha": "senha12345"})
	conf("a Ana entra de novo e os personagens dela voltaram", la.has("conta") and (await E.pedir("pers:lista")).get("personagens", []).size() == maximo - 1, la)
	conf("o administrador continua administrador", (await D.pedir("admin:backups")).get("ok", false))

	# ---- olhando o banco direto
	var bd := Banco.new()
	bd.abrir(arq)
	var sa = bd.linha("SELECT senha FROM contas WHERE email = 'ana@teste.com'")
	conf("a senha não fica no banco (só o pbkdf2 com sal)", sa != null and str(sa.senha).begins_with("pbkdf2-sha256$") and not "senha12345" in str(sa.senha), sa)
	conf("o token não fica no banco (só o sha256 dele)", bd.linha("SELECT 1 FROM sessoes WHERE tokenHash = ?", [str(la.get("token", "x"))]) == null and bd.linha("SELECT 1 FROM sessoes WHERE tokenHash = ?", [str(la.get("token", "x")).sha256_text()]) != null)
	var tipos := bd.linhas("SELECT DISTINCT tipo FROM registros").map(func(r): return r.tipo)
	conf("registros: cadastro, login errado, personagem, backup, reset e restauração anotados", ["conta:criar", "login:falhou", "pers:criar", "admin:backup", "admin:reset-jogadores", "admin:restaurar-jogadores"].all(func(t): return t in tipos), tipos)
	conf("todos os itens do jogo cadastrados no banco", int(bd.valor("SELECT COUNT(*) FROM itens")) == Dados.obter("items").items.size())
	bd.fechar()

	# ---- limite de contas por IP (servidor com o limite de verdade baixo)
	var porta2 := porta + 600
	OS.set_environment("ELY_LADOS_TESTE", "0")
	subir_servidor(porta2, pasta.path_join("c.db"), ["--limite-contas=2"])
	var F := cliente("F")
	await ligar(F, porta2)
	await F.pedir("conta:criar", {"email": "x1@teste.com", "senha": "senha12345"})
	await F.pedir("conta:criar", {"email": "x2@teste.com", "senha": "senha12345"})
	var fechados: Array = Personagens.dados_do_jogo().faccoes.get("lista", {}).keys().filter(func(k): return Personagens.dados_do_jogo().faccoes.lista[k].get("fechada", false))
	if fechados.size():
		conf("lado fechado nos dados (%s): recusado sem a liberação dos testes" % fechados[0], "lado" in (await F.pedir("pers:criar", {"nome": "Xis", "classe": "ini_mago", "faccao": fechados[0]})).get("erro", ""))
	conf("limite de contas criadas pelo mesmo IP", "Muitas contas" in (await F.pedir("conta:criar", {"email": "x3@teste.com", "senha": "senha12345"})).get("erro", ""))

	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
