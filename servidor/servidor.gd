extends Node
# O SERVIDOR (o mesmo projeto rodando sem tela). Regra do dono: o servidor decide e guarda TUDO; o aparelho só mostra e pede.
# Transporte: WebSocket com o multiplayer nativo do Godot (comum/rede.gd), porque a versão de navegador só fala WebSocket (docs/DECISOES.md).
#   porta:  --porta=N > PORT (Railway) > dados/servidor.json → porta
#   banco:  --banco=arquivo > ELY_DB > config/godot.json → banco
#   admins: ELY_ADMINS (e-mails separados por vírgula) + dados/servidor.json → admins
#   testes: --limite-contas=N --limite-login=N (limites por IP folgados para os testes automáticos)
# Etapa 2: contas, sessões, personagens, backup e reset. Etapa 4: o personagem vive no servidor (servidor/vivo.gd), o mundo compartilhado
# (servidor/mundo_servidor.gd: posição conferida, quem vê quem, chat local). O que vem depois (combate…) entra nas etapas seguintes.

var porta := 0
var banco := Banco.new()
var contas: Contas
var pers: Personagens
var backup: Backup
var seg: Seguranca
var mundo: MundoServidor
var vivo: Vivo
var mapa: Mapa
var monstros: Monstros
var vida: Vida
var combate: CombateServidor
var habilidades: HabilidadesServidor
var itens: ItensServidor
var lojas: LojasServidor
var servicos: ServicosServidor
var coleta: ColetaServidor
var chao: ChaoServidor
var spots: SpotsServidor
var fazendas: FazendasServidor
var progresso: ProgressoServidor
var livro: LivroServidor
var ranking: RankingServidor
var social: SocialServidor
var correio: CorreioServidor
var leilao: LeilaoServidor
var pvp: PvpServidor
var eventos: EventosServidor
var naval: NavalServidor
var veiculos: VeiculosServidor
var masmorras: MasmorrasServidor
var pets: PetsServidor
var _tentativas := {}          # limite por IP: chave → [instantes]

func _arg(nome: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nome):
			return a.get_slice("=", 1)
	return ""

func _ready() -> void:
	var S: Dictionary = Dados.obter("servidor")
	var G: Dictionary = Dados.godot
	if not Rede.local:
		Engine.max_fps = int(G.get("servidor", {}).get("fpsMax", 60))
	# banco
	var arq := _arg("banco") if not Rede.local else Rede.banco_local
	if arq == "":
		arq = OS.get_environment("ELY_DB") if OS.has_environment("ELY_DB") else str(G.get("banco", "user://servidor/elyndra.db"))
	var e := banco.abrir(arq)
	if e != "":
		printerr("[servidor] ", e)
		if Rede.local:
			Rede.falha_local = e
		else:
			get_tree().quit(1)
		return
	DadosJogo.carregar(banco)   # as regras editadas pelo administrador (dados_jogo) por cima dos arquivos do jogo
	var n_itens := banco.cadastrar_itens(Dados.obter("items").get("items", {}))
	# contas, personagens, backup
	var admins: Array = S.get("admins", []).duplicate()
	admins.append_array(OS.get_environment("ELY_ADMINS").split(",", false))
	contas = Contas.new(banco, S.conta, int(G.get("senha", {}).get("iteracoes", 120000)), admins)
	pers = Personagens.new(banco, S.personagem)
	backup = Backup.new(banco)
	backup.tirar_todos = _tirar_todos
	seg = Seguranca.new(S.get("seguranca", {}))
	mundo = MundoServidor.new(S.get("rede", {}), seg)
	mundo.name = "Mundo"
	mundo.violou.connect(_violacao)
	add_child(mundo)
	vivo = Vivo.new(pers, G.get("servidor", {}))
	mapa = Mapa.new()
	monstros = Monstros.new(mapa, mundo)
	monstros.name = "Monstros"
	add_child(monstros)
	vida = Vida.new(mundo, mapa, seg)
	vida.name = "Vida"
	add_child(vida)
	monstros.ao_golpe = vida.golpe
	vida.ao_curar = func(c, n): monstros.curou(c, c, n)
	monstros.morto_cx = vida.morto
	vida.morreu.connect(func(cx, _f): monstros.largar(cx))
	combate = CombateServidor.new(mundo, monstros, vida, vivo)
	combate.name = "Combate"
	add_child(combate)
	habilidades = HabilidadesServidor.new(mundo, monstros, vida, combate, seg, mapa)
	habilidades.name = "Habilidades"
	habilidades.mostrar.connect(func(cx, msg): Rede.avisar(cx.id, str(msg.t), msg))
	add_child(habilidades)
	itens = ItensServidor.new(vida)
	lojas = LojasServidor.new(itens, monstros)
	servicos = ServicosServidor.new(itens, lojas, vida, seg)
	coleta = ColetaServidor.new(mundo, mapa, banco, itens)
	chao = ChaoServidor.new(banco, mundo, vivo)
	spots = SpotsServidor.new(mundo)
	spots.name = "Spots"
	add_child(spots)
	coleta.spots = spots
	coleta.monstros = monstros
	fazendas = FazendasServidor.new(banco, mundo, vivo)
	fazendas.name = "Fazendas"
	add_child(fazendas)
	vida.morreu.connect(func(cx, _f): chao.ao_morrer(cx))   # peixes e pacotes que carregava caem no chão
	combate.ao_matar.connect(func(cx, _m, _r): Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch)))
	progresso = ProgressoServidor.new(banco, mundo, vivo, mapa, lojas)   # missões, conquistas e contadores (servidor/progresso_servidor.gd)
	progresso.name = "Progresso"
	livro = LivroServidor.new(vivo)
	ranking = RankingServidor.new(banco, mundo)
	add_child(progresso)
	coleta.evento.connect(progresso.evento)
	combate.ao_matar.connect(func(cx, mob, res): progresso.evento(cx, {"t": "matar", "nome": res.nome, "familia": mob.t.get("familia"), "nivel": mob.t.get("level"), "elite": res.elite, "naval": false}))
	vida.morreu.connect(func(cx, _f): progresso.evento(cx, {"t": "morrer"}))
	social = SocialServidor.new(banco, mundo, vivo)   # entre jogadores: troca, amigos, bloqueios, grupo, guilda, chats (servidor/social_servidor.gd)
	social.name = "Social"
	social.vida_de = func(c):
		var v = vida.V(c)
		return {"hp": roundi(v.hp), "max": roundi(vida.maximos(c).base)} if v is Dictionary else null
	social.troca_feita.connect(func(a, b):
		progresso.evento(a, {"t": "troca"})
		progresso.evento(b, {"t": "troca"}))
	add_child(social)
	combate.party_de = social.party_de   # XP em grupo
	social.evo = GuildaEvo.new(social)   # evolução da guilda: nível, talentos, tesouro, contribuição, loja (servidor/guilda_evo.gd)
	social.H.merge(social.evo.pedidos_rede())
	progresso.ao_evento = func(cx, d): social.evo.evento(int(cx.pers.id), d)   # o que o jogador faz vira contribuição para a guilda
	correio = CorreioServidor.new(banco, social)   # cartas com itens e ouro (servidor/correio_servidor.gd)
	fazendas.correio = correio
	leilao = LeilaoServidor.new(banco, social)   # leilão de itens do Leiloeiro (servidor/leilao_servidor.gd)
	pvp = PvpServidor.new(banco, mundo, social, vida, mapa, vivo)   # PvP/PK, poças, denúncia, julgamento e prisão (servidor/pvp_servidor.gd)
	pvp.name = "Pvp"
	pvp.liberar_salto = func(c): seg.liberar_salto(c)
	add_child(pvp)
	combate.pvp = pvp
	habilidades.pvp = pvp
	vida.morreu.connect(func(cx, f): pvp.morreu(cx, f))   # morte por jogador: PvP/PK; marcado vai a julgamento
	mundo.preso_fora = pvp.fora_da_cela
	eventos = EventosServidor.new(banco, social, vida, combate, seg)   # eventos diários: Caçada e Guerra de Times (servidor/eventos_servidor.gd)
	eventos.name = "Eventos"
	add_child(eventos)
	pvp.eventos = eventos
	naval = NavalServidor.new(mundo, mapa, vivo, banco)   # barcos: chamar, entrar, navegar, descer, tripulação, canhão (servidor/naval_servidor.gd)
	naval.name = "Naval"
	naval.fazendas = fazendas
	naval.progresso = progresso
	add_child(naval)
	mundo.naval_pos = naval.na_posicao
	mundo.naval_bordo = naval.a_bordo
	naval.social = social
	naval.pvp = pvp
	naval.monstros = monstros
	naval.chao = chao
	naval.liberar_salto = func(c): seg.liberar_salto(c)
	veiculos = VeiculosServidor.new(mundo, vivo, banco, naval)   # veículos de terra, passageiros, carga e porões (servidor/veiculos_servidor.gd)
	veiculos.name = "Veiculos"
	veiculos.social = social
	add_child(veiculos)
	mundo.veic_pos = veiculos.na_posicao
	masmorras = MasmorrasServidor.new(mundo, mapa, monstros, banco, vivo, vida)   # masmorras e chefes (servidor/masmorras_servidor.gd)
	masmorras.name = "Masmorras"
	masmorras.social = social
	masmorras.progresso = progresso
	masmorras.liberar_salto = func(c): seg.liberar_salto(c)
	add_child(masmorras)
	pets = PetsServidor.new(mundo, monstros, banco)   # pets slime da Loja da Guilda (servidor/pets_servidor.gd)
	pets.name = "Pets"
	add_child(pets)
	monstros.pet_desvia = pets.desvia
	monstros.ao_portao = masmorras.portao
	monstros.ao_sala_nova = masmorras.sala_nova
	var morte_mob: Callable = monstros.ao_morrer
	monstros.ao_morrer = func(m, c):   # o chefe da masmorra: saque para todos que lutaram
		if m.get("chefe"):
			masmorras.chefe_morreu(m)
		elif morte_mob.is_valid():
			morte_mob.call(m, c)
	vida.morreu.connect(func(cx, _f): masmorras.morreu(cx))   # caiu na masmorra: renasce fora
	mundo.masm_ok = func(c, mp):
		var M2 = c.get("masm")
		return (mp == M2.mapa) if M2 is Dictionary else not str(mp).begins_with("masm:")
	mundo.veic_carona = veiculos.de_carona
	Rede.saiu.connect(_saiu_do_jogo)
	_ligar_tempos()
	# rede
	Rede.limites.merge(S.get("rede", {}), true)
	Rede.entrou.connect(func(cx): Rede.avisar(cx.id, "ola", {"versao": int(S.get("versaoProtocolo", 1)), "itens": n_itens}))
	_pedidos()
	if Rede.local:   # jogando sozinho: não abre porta nenhuma
		return
	porta = int(S.get("porta", 8080))
	if OS.has_environment("PORT"):
		porta = int(OS.get_environment("PORT"))
	if _arg("porta") != "":
		porta = int(_arg("porta"))
	if Rede.escutar(porta) != OK:
		printerr("[servidor] não abriu a porta %d" % porta)
		get_tree().quit(1)
		return
	print("[servidor] Elyndra na porta %d · banco %s · %d itens cadastrados · %d arquivos de dados" % [porta, banco.arquivo, n_itens, Dados.tabelas.size()])

func gravar_todos() -> void:
	for cx in mundo.conexoes.values():
		vivo.gravar(cx)

func _ligar_tempos() -> void:
	var min := float(backup.cfg().intervaloMin)
	if min > 0:   # backup automático
		var t := Timer.new()
		t.wait_time = min * 60.0
		t.timeout.connect(func(): if backup.ocupado == "": backup.fazer("auto"))
		add_child(t)
		t.start()
	var lc := Timer.new()   # itens do chão vencidos somem
	lc.wait_time = 60.0
	lc.timeout.connect(func():
		chao.limpar()
		correio.vencer()   # cartas vencidas voltam para quem mandou
		leilao.vencer())   # anúncios vencidos voltam para a caixa do vendedor
	add_child(lc)
	lc.start()
	var l := Timer.new()   # sessões vencidas e convidados abandonados, de hora em hora
	l.wait_time = 3600.0
	l.timeout.connect(contas.limpar)
	add_child(l)
	l.start()
	var g := Timer.new()   # o personagem vai para o banco de tempos em tempos (servidor/vivo.gd)
	g.wait_time = 5.0
	g.timeout.connect(func():
		for cx in mundo.conexoes.values():
			vivo.talvez_gravar(cx))
	add_child(g)
	g.start()

# saiu do mundo (fechou, caiu, trocou de personagem, saiu da conta): grava e some para os outros
func _saiu_do_jogo(cx: Dictionary) -> void:
	if cx.get("pers") != null and cx.get("ch") != null:
		vivo.gravar(cx)
	if monstros:
		monstros.saiu(cx)
	var estava := mundo.conexoes.has(cx.id)
	mundo.sair(cx)
	if social and estava:
		social.saiu(cx)
		pvp.saiu(cx)
		eventos.saiu(cx)
		naval.saiu(cx)
		veiculos.saiu(cx)
	cx.ch = null
	cx.mobsVendo = null

# movimento impossível: anota; com acao "expulsar", depois de violacoesParaAgir seguidas, derruba (como violacao() do HTML)
func _violacao(cx: Dictionary, v: Dictionary) -> void:
	banco.registrar("seguranca:" + str(v.tipo), cx.conta.id if cx.get("conta") else null, cx.ip, "%s: %s" % [cx.pers.nome if cx.get("pers") else "?", v.detalhe])
	var MV: Dictionary = seg.MV
	if v.tipo == "velocidade" and MV.get("acao") == "expulsar" and float(v.get("violacoes", 0)) >= float(MV.get("violacoesParaAgir", 3)):
		_saiu_do_jogo(cx)
		cx.pers = null
		Rede.derrubar(cx.id, "Movimento impossível detectado: conexão encerrada.", 4011)

# tira do jogo quem está com personagem (o painel, sem personagem, fica) e espera eles saírem
func _tirar_todos(texto: String) -> void:
	for cx in Rede.conexoes.values():
		if cx.pers != null:
			Rede.derrubar(cx.id, texto, 4012)
	await get_tree().create_timer(float(backup.cfg().esperaSairMs) / 1000.0).timeout

# limite por IP numa janela de tempo (como permitido() do HTML)
func _permitido(chave: String, maximo: int, janela_ms: int) -> bool:
	var agora := Time.get_ticks_msec()
	var l: Array = _tentativas.get(chave, []).filter(func(t): return agora - t < janela_ms)
	if l.size() >= maximo:
		_tentativas[chave] = l
		return false
	l.append(agora)
	_tentativas[chave] = l
	return true

func _manutencao() -> Dictionary:
	return {"erro": "O servidor está em manutenção (%s): entre de novo daqui a pouco." % backup.ocupado} if backup.ocupado != "" else {}

func _pedidos() -> void:
	var R := Rede.tratadores
	var REDE: Dictionary = Dados.obter("servidor").get("rede", {}).duplicate()
	if _arg("limite-contas") != "":   # só para os testes automáticos (muitas contas do mesmo IP)
		REDE.contasPorHoraIp = int(_arg("limite-contas"))
	if _arg("limite-login") != "":
		REDE.loginPorMinutoIp = int(_arg("limite-login"))
	# ATRÁS DE UM PROXY (Railway etc.: ELY_PROXY=1 ou config/godot.json → rede.atrasDeProxy) todo mundo chega com o IP do proxy — o WebSocket
	# do Godot não mostra o X-Forwarded-For. Aí os limites "por IP" viram um limite do servidor inteiro (× proxyMultiplica) e o login também é limitado por e-mail.
	var GR: Dictionary = Dados.godot.get("rede", {})
	var proxy: bool = OS.get_environment("ELY_PROXY") == "1" or GR.get("atrasDeProxy", false) == true
	var lim := func(n: int) -> int:
		return n * int(GR.get("proxyMultiplica", 20)) if proxy else n
	var de := func(cx) -> String:
		return "proxy" if proxy else str(cx.ip)
	var email_ok := func(m) -> bool:   # tentativas de login numa mesma conta (vale com ou sem proxy)
		return _permitido("le:" + str(m.get("email", "")).strip_edges().to_lower(), int(REDE.get("loginPorMinutoIp", 12)), 60000)
	var com_conta := func(f: Callable) -> Callable:
		return func(cx, m):
			if cx.conta == null:
				return {"erro": "Entre na conta primeiro."}
			return await f.call(cx, m)
	var so_admin := func(f: Callable) -> Callable:
		return func(cx, m):
			if cx.conta == null or not cx.conta.admin:
				return {"erro": "Só o administrador pode fazer isso."}
			return await f.call(cx, m)

	# ---------------------------------------------------------------- contas
	R["conta:criar"] = func(cx, m):
		if _manutencao().size():
			return _manutencao()
		if not _permitido("c:" + de.call(cx), lim.call(int(REDE.get("contasPorHoraIp", 6))), 3600000):
			return {"erro": "Muitas contas criadas daqui: tente mais tarde."}
		var x: Dictionary = await contas.criar(m.get("email"), m.get("senha"), cx.ip)
		if not x.has("erro"):
			cx.conta = x.conta
			cx.token = x.token
		return x
	R["conta:entrar"] = func(cx, m):
		if not _permitido("l:" + de.call(cx), lim.call(int(REDE.get("loginPorMinutoIp", 12))), 60000) or not email_ok.call(m):
			return {"erro": "Muitas tentativas: espere um minuto."}
		var x: Dictionary = await contas.entrar(m.get("email"), m.get("senha"), cx.ip)
		if not x.has("erro"):
			cx.conta = x.conta
			cx.token = x.token
		return x
	R["conta:convidado"] = func(cx, m):
		if not _permitido("c:" + de.call(cx), lim.call(int(REDE.get("contasPorHoraIp", 6))), 3600000):
			return {"erro": "Muitas contas criadas daqui: tente mais tarde."}
		var x := contas.convidado(cx.ip)
		cx.conta = x.conta
		cx.token = x.token
		return x
	R["sessao"] = func(cx, m):
		if not _permitido("l:" + de.call(cx), lim.call(int(REDE.get("loginPorMinutoIp", 12)) * 5), 60000):
			return {"erro": "Muitas tentativas: espere um minuto."}
		var x := contas.retomar(m.get("token"), cx.ip)
		if not x.has("erro"):
			cx.conta = x.conta
			cx.token = x.token
		return x
	R["conta:converter"] = com_conta.call(func(cx, m):
		var x: Dictionary = await contas.converter(int(cx.conta.id), m.get("email"), m.get("senha"), cx.ip)
		if not x.has("erro"):
			cx.conta = x.conta
		return x)
	R["conta:sair"] = func(cx, m):
		_saiu_do_jogo(cx)
		contas.sair(cx.token)
		cx.conta = null
		cx.token = ""
		cx.pers = null
		return {"ok": true}

	# ---------------------------------------------------------------- personagens
	# configurações do jogador na CONTA (configJogador.js do HTML: "nada fica no aparelho"): só as chaves conhecidas, com tipo e limite
	R["config:ver"] = com_conta.call(func(cx, _m):
		var t = banco.valor("SELECT config FROM contas WHERE id = ?", [int(cx.conta.id)])
		var j = JSON.parse_string(str(t)) if t is String and t != "" else null
		return {"ok": true, "config": _config_limpa(j)})
	R["config:salvar"] = com_conta.call(func(cx, m):
		if JSON.stringify(m.get("config")).length() > 4000:
			return {"erro": "Configurações grandes demais."}
		var c := _config_limpa(m.get("config"))
		banco.executar("UPDATE contas SET config = ? WHERE id = ?", [JSON.stringify(c), int(cx.conta.id)])
		return {"ok": true, "config": c})
	R["pers:lista"] = com_conta.call(func(cx, m): return {"personagens": pers.listar(int(cx.conta.id))})
	R["pers:criar"] = com_conta.call(func(cx, m):
		if _manutencao().size():
			return _manutencao()
		return pers.criar(int(cx.conta.id), m.get("nome"), m.get("classe"), cx.ip, m.get("faccao"), bool(cx.conta.admin)))
	R["pers:apagar"] = com_conta.call(func(cx, m): return pers.apagar(int(cx.conta.id), m.get("id"), cx.ip))
	R["pers:entrar"] = com_conta.call(func(cx, m):
		if _manutencao().size():
			return _manutencao()
		var x := pers.abrir(int(cx.conta.id), m.get("id"))
		if x.has("erro"):
			return x
		for o in Rede.conexoes.values():   # o mesmo personagem aberto em outro lugar: grava, tira do mundo e derruba o antigo
			if o.id != cx.id and o.pers != null and int(o.pers.id) == int(x.personagem.id):
				_saiu_do_jogo(o)
				o.pers = null
				Rede.derrubar(o.id, "Este personagem entrou em outro aparelho.", 4009)
		_saiu_do_jogo(cx)   # trocou de personagem: o anterior sai do mundo
		cx.pers = x.personagem
		var estado := vivo.carregar(cx, x.personagem, x.get("dados"))
		cx.vida = null
		cx.mobMorto = false
		mundo.entrar(cx, estado)
		var M := vida.maximos(cx)
		var vv = vida.V(cx)
		estado.merge({"hp": roundi(vv.hp), "mana": roundi(vv.mana), "max": roundi(M.base), "maxM": roundi(M.baseM), "nome": cx.pers.nome, "itens": ItensServidor.foto(cx.ch)})
		estado.merge({"jid": cx.jid, "skin": cx.skin})
		x.erase("dados")   # o personagem fica no servidor: o jogo recebe só o que precisa mostrar
		estado.chao = chao.do_mapa("mundo")   # pacotes e peixes no chão agora
		estado.spots = spots.st             # os cardumes de pesca agora
		fazendas.entrou(cx)
		social.entrou(cx)   # nome da guilda, grupo, aviso aos amigos
		correio.ao_entrar(cx)   # cartas não lidas
		pvp.entrou(cx)   # PK, poças e (se estiver) a prisão
		naval.entrou(cx)   # o barco que estava fora (na água, parado ou navegando)
		estado.naval = naval.estado(cx)
		veiculos.entrou(cx)   # o veículo de terra (dirigindo, estacionado ou esquecido)
		estado.veiculos = veiculos.estado(cx)
		cx.masm = null
		estado.pet = PetsServidor.ativo(cx.ch)   # o pet da guilda (se ainda está com você)
		estado.masm = masmorras.pub_entradas()   # as entradas das masmorras abertas agora
		estado.fazendas = fazendas.todas().map(FazendasServidor.pub)   # as fazendas do mundo e os leilões
		estado.lotes = fazendas.lotes_pub()
		estado.obras = cx.ch.get("obras", [])
		progresso.garantir(cx.ch)   # campos das missões (o tutorial vale para quem nasceu numa classe inicial)
		estado.itens = ItensServidor.foto(cx.ch)
		estado.titulo = cx.ch.get("titulo")
		x.merge({"estado": estado, "nascer": pers.jogo.nascer, "admin": bool(cx.conta.admin), "faccoes": pers.jogo.faccoes, "dadosHashes": DadosJogo.hashes(banco)})
		return x)
	R["pers:sair"] = com_conta.call(func(cx, m):   # volta para a tela dos personagens
		_saiu_do_jogo(cx)
		cx.pers = null
		return {"ok": true})

	# ---------------------------------------------------------------- mundo (Etapa 4)
	Rede.rapidos["pos"] = func(cx, m):
		if cx.get("pers") != null:
			mundo.posicao(cx, m)
	Rede.rapidos["mob:eu"] = func(cx, m):   # caí / fiquei invisível / reabri o mundo (manda tudo de novo)
		if cx.get("pers") != null:
			monstros.eu(cx, m)
	R["atacar"] = func(cx, m):   # ataque básico: o servidor escolhe o alvo, confere a recarga e decide o golpe
		if cx.get("pers") == null:
			return {"erro": "Entre no mundo primeiro."}
		if cx.get("noBarco") or cx.get("aBordo") != null or cx.get("carona") != null or cx.ch.get("vehicle") is String:   # dentro de qualquer veículo ninguém solta habilidade (game.json → veiculoBarra)
			return {"erro": "Dentro de veículo não dá para usar habilidades."}
		return combate.atacar(cx, m)
	R["hab:usar"] = func(cx, m):   # habilidade: o servidor confere e decide tudo (servidor/habilidades_servidor.gd)
		if cx.get("pers") == null:
			return {"erro": "Entre no mundo primeiro."}
		if cx.get("noBarco") or cx.get("aBordo") != null or cx.get("carona") != null or cx.ch.get("vehicle") is String:   # dentro de qualquer veículo ninguém solta habilidade (game.json → veiculoBarra)
			return {"erro": "Dentro de veículo não dá para usar habilidades."}
		return habilidades.usar(cx, m)
	R["classe:escolher"] = func(cx, m):   # subclasse no nível 10 (server/src/subclasse.js do HTML): o servidor confere e troca
		if cx.get("pers") == null or cx.get("ch") == null:
			return {"erro": "Entre no mundo primeiro."}
		var alvo := str(m.get("classe", ""))
		var motivo := Classes.pode_escolher(Dados.tabelas, cx.ch, alvo)
		if motivo != "":
			return {"erro": "Não dá para escolher agora: %s." % motivo}
		var r := Classes.aplicar_escolha(Dados.tabelas, cx.ch, alvo)
		cx.pers.classe = alvo
		pers.trocar_classe(int(cx.pers.id), alvo)
		banco.registrar("classe:escolher", cx.conta.id, cx.ip, "%s → %s" % [cx.pers.nome, alvo])
		vivo.gravar(cx)
		mundo.anunciar_nivel(cx)
		vida.mandar(cx, true)
		return {"ok": true, "classe": alvo, "spec": cx.ch.get("specId"), "skin": cx.skin, "barra": Hab.barra(Dados.tabelas, cx.ch), "removidas": r.removidas, "novas": r.novas}
	R["jog:renascer"] = func(cx, m):
		if cx.get("pers") == null:
			return {"erro": "Entre no mundo primeiro."}
		if cx.get("evento") != null:   # no evento quem caiu volta sozinho no lado dele
			return {"erro": "No evento você volta sozinho em poucos segundos."}
		return vida.renascer(cx)
	R["bolsa:abrir"] = func(cx, m):
		if cx.get("pers") == null:
			return {"erro": "Entre no mundo primeiro."}
		var r := combate.abrir_bolsa(cx, m)
		if r.get("ok"):
			itens.avisar(cx)
			progresso.evento(cx, {"t": "bolsa", "item": m.get("id"), "qtd": int(r.get("abertas", 1))})
		return r
	# ---------------------------------------------------------------- itens (Etapa 6): o aparelho pede, o servidor faz (servidor/itens_servidor.gd)
	var com_pers := func(f: Callable) -> Callable:
		return func(cx, m):
			if cx.get("pers") == null or cx.get("ch") == null:
				return {"erro": "Entre no mundo primeiro."}
			var r = f.call(cx, m)
			if social.troca_de.has(int(cx.pers.id)):   # a mochila pode ter mudado: a troca confere a oferta
				social.mudou_mochila(cx)
			return r
	# conta para as missões/conquistas o que deu certo (o evento sai do pedido e da resposta)
	var conta := func(f: Callable, ev: Callable) -> Callable:
		return func(cx, m):
			var r = await f.call(cx, m)
			if r is Dictionary and r.get("ok"):
				var e = ev.call(m, r)
				if e is Dictionary:
					progresso.evento(cx, e)
			return r
	R["inv:mover"] = com_pers.call(itens.mover)
	R["inv:equipar"] = com_pers.call(itens.equipar)
	R["inv:desequipar"] = com_pers.call(itens.desequipar)
	R["pocao:usar"] = conta.call(com_pers.call(itens.pocao), func(m, _r): return {"t": "pocao", "item": m.get("id")})
	R["comida:usar"] = com_pers.call(itens.comida)
	R["pergaminho:usar"] = com_pers.call(itens.pergaminho)
	R["item:usar"] = com_pers.call(func(cx, m): return itens.usar(cx, m, combate))
	R["loja:comprar"] = conta.call(com_pers.call(lojas.comprar), func(m, _r): return {"t": "comprar", "item": m.get("itemId"), "qtd": int(m.get("qtd", 1)), "loja": m.get("loja")})
	R["loja:vender"] = conta.call(com_pers.call(lojas.vender), func(m, r): return {"t": "vender", "item": r.get("item"), "qtd": int(m.get("qtd", 1)), "bronze": int(r.get("total", 0))})
	R["banco:ver"] = com_pers.call(lojas.ver_banco)
	R["banco:guardar"] = conta.call(com_pers.call(lojas.guardar), func(_m, _r): return {"t": "banco"})
	R["banco:tirar"] = com_pers.call(lojas.tirar)
	R["npc:cofreEspaco"] = com_pers.call(lojas.cofre_espaco)
	R["mochila:espaco"] = com_pers.call(lojas.mochila_espaco)
	R["bau:casa"] = com_pers.call(lojas.bau)   # o baú da casa (moinho, sede, casa da fazenda)
	R["casa:descansar"] = com_pers.call(func(cx, _m):   # a cama da casa (InteriorScene do HTML): vida e mana cheias, fora de combate
		var v = vida.V(cx)
		if v == null or v.morto:
			return {"erro": "Você está caído."}
		if Time.get_ticks_msec() - int(v.get("ultDano", 0)) < int(Dados.obter("game").get("combat", {}).get("regenDelayMs", 5000)):
			return {"erro": "Não dá para descansar em combate."}
		var M := vida.maximos(cx)
		v.hp = M.max
		v.mana = M.maxM
		v.mudou = true
		vida.mandar(cx, true)
		return {"ok": true})
	R["banco:ouro"] = conta.call(com_pers.call(lojas.ouro), func(m, _r): return {"t": "banco", "bronze": int(m.guardar)} if m.get("guardar") else null)
	for t in ["npc:produzir", "npc:destruir", "npc:fundir", "npc:joia", "npc:trocar", "npc:reforjar", "npc:engastar", "npc:encantarItem",
			"npc:pacoteProduzir", "npc:pacoteRetirar", "npc:pacoteEntregar", "npc:montaria", "npc:bancoExpandir", "npc:revelar", "npc:teleRegiao", "npc:bencao", "npc:pagar"]:
		var tt: String = t
		R[t] = conta.call(com_pers.call(func(cx, m):   # serviços dos NPCs (servidor/servicos_servidor.gd)
			m.t = tt
			return servicos.tratar(cx, m)), func(m, r):   # o mesmo evento que o HTML conta para cada serviço (servicos.js → eventoDe)
				match tt:
					"npc:produzir": return {"t": "craft", "item": r.get("out"), "qtd": int(r.get("qtd", 1)), "loja": m.get("loja")}
					"npc:fundir": return {"t": "craft", "item": r.get("out"), "qtd": int(r.get("qtd", 1)), "loja": "fundir"}
					"npc:joia": return {"t": "craft", "item": r.get("out"), "loja": "joalheiro"}
					"npc:trocar": return {"t": "troca", "item": r.get("para"), "qtd": int(r.get("qtd", 1))}
					"npc:engastar": return {"t": "gema"}
					"npc:encantarItem": return {"t": "encantar"}
					"npc:destruir": return {"t": "destruir", "item": r.get("item")}
					"npc:pacoteProduzir": return {"t": "pacote", "alvo": "fazer", "item": r.get("pkg")}
					"npc:pacoteEntregar": return {"t": "pacote", "alvo": "entregar"}
				return null)
	for t in ["coleta:coletar", "coleta:sumidos", "coleta:raios", "coleta:raio", "pesca:lancar", "pesca:fisgar", "pesca:perder", "fazenda:plantar", "fazenda:regar",
			"fazenda:colher", "fazenda:cortarFruta", "fazenda:arrancar", "fazenda:ciclo", "fazenda:raio", "fazenda:soltar", "fazenda:alimentar", "fazenda:produto", "fazenda:abater", "coureiro:esfolar"]:
		var tt: String = t
		R[t] = com_pers.call(func(cx, m):   # coleta, pesca e fazenda (servidor/coleta_servidor.gd)
			m.t = tt
			return coleta.tratar(cx, m))
	for t in ["obra:iniciar", "obra:entregar", "veiculo:aprender", "barco:remover", "barco:usar", "fazenda:remover", "fazenda:autorizar", "fazenda:quadra",
			"fazenda:cercado", "fazenda:taxa", "fazenda:lista", "fazenda:leiloar", "fazenda:lance", "fazenda:aceitar", "fazenda:cancelarLeilao"]:
		var tt: String = t
		R[t] = conta.call(com_pers.call(func(cx, m):   # fazendas, obras e leilão de fazendas (servidor/fazendas_servidor.gd)
			m.t = tt
			return fazendas.tratar(cx, m)), func(_m, r):
				if r.get("pronto") == "fazenda":
					return {"t": "terreno", "alvo": r.farm.kind if r.get("farm") is Dictionary else null}
				if r.get("pronto") == "barco":
					return {"t": "barco", "alvo": r.ship.type if r.get("ship") is Dictionary else null}
				return null)
	for t in ["missao:aceitar", "missao:abandonar", "missao:entregar", "missao:nivel", "missao:progresso", "missao:falar", "missao:jogo", "conquista:resgatar", "bestiario:ver"]:
		var tt: String = t
		R[t] = com_pers.call(func(cx, m):   # missões e conquistas (servidor/progresso_servidor.gd)
			m.t = tt
			return progresso.tratar(cx, m))
	for t in ["hab:barra", "hab:conjunto", "hab:passiva", "hab:cristal", "hab:resetCristais"]:
		var tt: String = t
		R[t] = com_pers.call(func(cx, m):   # janela de habilidades: barra, passivas e cristais (servidor/livro_servidor.gd)
			m.t = tt
			var r := livro.tratar(cx, m)
			if r.get("ok") and tt == "hab:cristal":
				vida.mandar(cx, true)
			return r)
	R["ranking:ver"] = com_pers.call(func(cx, m): return ranking.tratar(cx, m))   # NPC de ranking nas capitais (servidor/ranking_servidor.gd)
	R["hab:ver"] = com_pers.call(func(cx, _m):
		LivroServidor.garantir(cx.ch)
		var r := LivroServidor.foto(cx.ch)
		r.ok = true
		return r)
	R["admin:profissao"] = so_admin.call(func(cx, m): return progresso.admin_profissao(cx, m) if cx.get("ch") != null else {"erro": "Entre no mundo primeiro."})
	R["spot:racao"] = com_pers.call(spots.racao)   # pesca: cardumes vivos (servidor/spots_servidor.gd)
	R["spots:estado"] = com_pers.call(func(_cx, _m): return {"ok": true, "s": spots.st})
	# TELEPORTE UNIVERSAL (dono 19/10): carrega carregarSeg s e leva ao Teleportador mais perto; o servidor confere a carga, a recarga e as travas
	for tt in ["tele:iniciar", "tele:ir"]:
		var tq: String = tt
		R[tt] = com_pers.call(func(cx, m):
			m.t = tq
			return _tele_universal(cx, m))
	R["comida:atalho"] = com_pers.call(func(cx, m):   # as 2 bolinhas de comida com bônus (R/G — game.json → atalhoComida); a mesma comida não fica nas duas
		var i := int(m.get("i", -1)) if (m.get("i") is int or m.get("i") is float) else -1
		if i < 0 or i > 1:
			return {"erro": "Bolinha inválida."}
		var id = m.get("id")
		if id != null and not Regras.item(Dados.tabelas, str(id)).get("comida"):
			return {"erro": "Aqui só entra comida que dá bônus (do Caldeirão)."}
		var a: Array = cx.ch.get("atalhoComida", [null, null]) if cx.ch.get("atalhoComida") is Array else [null, null]
		while a.size() < 2:
			a.append(null)
		if id != null:
			for k in 2:
				if a[k] == id:
					a[k] = null
		a[i] = id
		cx.ch.atalhoComida = a
		cx.sujo = true
		Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
		return {"ok": true, "atalhoComida": a})
	# TÍTULO sobre o personagem (hudMissoes/hudBestiario do HTML): o de uma conquista resgatada ou de um marco do bestiário alcançado; o bônus
	# do título (achievements.json → tituloBonus) vale pela regra de combate; quem vê recebe o título no "jog+" (mundo_servidor.gd → pub)
	R["titulo:usar"] = com_pers.call(func(cx, m):
		var t = m.get("titulo")
		if t == null or str(t) == "":
			cx.ch.titulo = null
		else:
			var ok := false
			var pagas: Dictionary = cx.ch.get("missoesSrv", {}).get("conquistas", {})
			for a in Dados.obter("achievements").get("conquistas", []):
				if a.get("titulo") == str(t) and pagas.get(a.id):
					ok = true
			var st: Dictionary = cx.ch.get("statsSrv", {}) if cx.ch.get("statsSrv") is Dictionary else {}
			for k in st:
				if not ok and str(k).begins_with("best:"):
					for mc in Bestiario.marcos(Dados.tabelas):
						if float(st[k]) >= float(mc.kills) and Bestiario.titulo(mc, str(k).substr(5)) == str(t):
							ok = true
			if not ok:
				return {"erro": "Esse título ainda não é seu."}
			cx.ch.titulo = str(t).left(32)
		cx.sujo = true
		mundo.anunciar(cx)
		return {"ok": true, "titulo": cx.ch.get("titulo")})
	R["chao:soltar"] = com_pers.call(chao.soltar)   # itens no chão (servidor/chao_servidor.gd)
	R["chao:pegar"] = com_pers.call(chao.pegar)
	R["chao:lista"] = com_pers.call(func(cx, _m): return {"ok": true, "l": chao.do_mapa(str(cx.get("pos", {}).get("mapa", "mundo")) if cx.get("pos") is Dictionary else "mundo")})
	R["chat"] = func(cx, m):
		if cx.get("pers") == null:
			return {"erro": "Entre no mundo primeiro."}
		return social.chat(cx, m)   # todos os canais (servidor/social_servidor.gd)
	Rede.rapidos["navio:remo"] = func(cx, m):   # tripulante no leme: a direção vai ao aparelho do dono
		if cx.get("pers") != null and cx.get("ch") != null:
			naval.remo(cx, m)
	for t in PetsServidor.H:   # pets da guilda
		var tpg: String = t
		R[t] = com_pers.call(func(cx, m): return pets.tratar(cx, m, tpg))
	for t in MasmorrasServidor.H:   # masmorras e o chefe (servidor/masmorras_servidor.gd)
		var tm: String = t
		R[t] = com_pers.call(func(cx, m): return masmorras.tratar(cx, m, tm))
	for t in VeiculosServidor.H:   # veículos de terra, passageiros, carga (servidor/veiculos_servidor.gd)
		var tv: String = t
		R[t] = com_pers.call(func(cx, m): return veiculos.tratar(cx, m, tv))
	for t in NavalServidor.H + NavalServidor.H2:   # barcos (servidor/naval_servidor.gd)
		var tn: String = t
		R[t] = com_pers.call(func(cx, m): return naval.tratar(cx, m, tn))
	for t in EventosServidor.TIPOS:   # eventos diários (servidor/eventos_servidor.gd)
		var te: String = t
		R[t] = com_pers.call(func(cx, m): return eventos.tratar(cx, m, te))
	for t in PvpServidor.TIPOS:   # PvP, PK, poças, júri (servidor/pvp_servidor.gd)
		var tp: String = t
		R[t] = com_pers.call(func(cx, m): return pvp.tratar(cx, m, tp))
	for t in leilao.H:   # leilão (servidor/leilao_servidor.gd)
		var tl: String = t
		R[t] = com_pers.call(func(cx, m): return leilao.tratar(cx, m, tl))
	for t in correio.H:   # correio (servidor/correio_servidor.gd)
		var tc: String = t
		R[t] = com_pers.call(func(cx, m): return correio.tratar(cx, m, tc))
	for t in social.H:   # troca, amigos, bloqueios, grupo, guilda, denúncia, reporte
		var tt: String = t
		R[t] = com_pers.call(func(cx, m): return social.tratar(cx, m, tt))

	# ---------------------------------------------------------------- administrador: o próprio personagem (testes; o painel completo é a Etapa 11)
	R["admin:nivel"] = so_admin.call(func(cx, m):
		if cx.get("ch") == null:
			return {"erro": "Entre no mundo primeiro."}
		cx.ch.level = clampi(int(m.get("nivel", 1)), 1, int(Dados.obter("game").get("levelCap", 60)))
		cx.ch.xp = 0
		cx.sujo = true
		banco.registrar("admin:nivel", cx.conta.id, cx.ip, "%s → nível %d" % [cx.pers.nome, cx.ch.level])
		mundo.anunciar_nivel(cx)
		if m.get("cheio"):   # (testes) vida e mana cheias
			var vv = vida.V(cx)
			if vv:
				var MM := vida.maximos(cx)
				vv.hp = MM.max
				vv.mana = MM.maxM
		vida.mandar(cx, true)
		return {"ok": true, "nivel": cx.ch.level})

	R["admin:dar"] = so_admin.call(func(cx, m):   # dar um item ao próprio personagem (testes; o painel completo é a Etapa 11)
		if cx.get("ch") == null:
			return {"erro": "Entre no mundo primeiro."}
		var id := str(m.get("item", ""))
		if Regras.item(Dados.tabelas, id).is_empty():
			return {"erro": "Item que não existe."}
		var q := clampi(int(m.get("qtd", 1)), 1, 9999)
		var meta = Regras.garantir_attrs(Dados.tabelas, id, {"rarity": m.raridade} if m.get("raridade") else null) if Regras.item(Dados.tabelas, id).get("use") == "equip" else null
		var n := Regras.por(Dados.tabelas, cx.ch.inventory, id, q, meta if meta is Dictionary and not meta.is_empty() else null)
		banco.registrar("admin:dar", cx.conta.id, cx.ip, "%s: %d× %s" % [cx.pers.nome, n, id])
		itens.avisar(cx)
		return {"ok": true, "dados": n})

	R["admin:ir"] = so_admin.call(func(cx, m):   # levar o próprio personagem a um lugar do mundo (testes; o painel completo é a Etapa 11)
		if cx.get("ch") == null:
			return {"erro": "Entre no mundo primeiro."}
		var x := float(m.get("x", 0))
		var y := float(m.get("y", 0))
		seg.liberar_salto(cx)
		cx.pos = {"mapa": "mundo", "x": x, "y": y, "dir": "down", "anim": "idle"}
		cx.ultMundo = {"x": x, "y": y}
		if cx.has("mov"):
			cx.mov.ult = {"mapa": "mundo", "x": x, "y": y, "t": Time.get_ticks_msec()}
		banco.registrar("admin:ir", cx.conta.id, cx.ip, "%s → %d,%d" % [cx.pers.nome, x, y])
		return {"ok": true, "x": x, "y": y})
	R["admin:barco"] = so_admin.call(func(cx, m):   # o próprio personagem ganha um barco já construído / muda o casco (testes)
		if cx.get("ch") == null:
			return {"erro": "Entre no mundo primeiro."}
		if m.has("hp") and cx.ch.get("ship") is Dictionary:
			cx.ch.ship.hp = clampi(int(m.hp), 0, int(cx.ch.ship.get("maxHp", 1000)))
			return {"ok": true, "ship": cx.ch.ship}
		var id := str(m.get("item", ""))
		if not Dados.tabelas.items.get("ships", {}).has(id):
			return {"erro": "Barco desconhecido."}
		var f: Array = cx.ch.get("barcosFeitos", []) if cx.ch.get("barcosFeitos") is Array else []
		if not id in f:
			f.append(id)
		cx.ch.barcosFeitos = f
		banco.registrar("admin:barco", cx.conta.id, cx.ip, "%s: %s" % [cx.pers.nome, id])
		return {"ok": true, "feitos": f})
	R["admin:morrer"] = so_admin.call(func(cx, _m):   # o próprio personagem morre (testes)
		if cx.get("ch") == null:
			return {"erro": "Entre no mundo primeiro."}
		vida.aplicar_dano(cx, 1e9, "admin")
		return {"ok": true})
	R["admin:ouro"] = so_admin.call(func(cx, m):   # dar ouro ao próprio personagem (testes; o painel completo é a Etapa 11)
		if cx.get("ch") == null:
			return {"erro": "Entre no mundo primeiro."}
		var q := clampi(int(m.get("qtd", 0)), 0, 1000000)
		cx.ch.currency.bronze = int(cx.ch.currency.get("bronze", 0)) + q
		banco.registrar("admin:ouro", cx.conta.id, cx.ip, "%s: +%d ouro" % [cx.pers.nome, q])
		itens.avisar(cx)
		return {"ok": true, "bronze": cx.ch.currency.bronze})

	# ---------------------------------------------------------------- administrador: banco de dados
	_admin_painel(R, com_conta)
	R["admin:backups"] = so_admin.call(func(cx, m):
		var x := backup.estado()
		x.ok = true
		return x)
	R["admin:backupFazer"] = so_admin.call(func(cx, m): return backup.fazer("manual", int(cx.conta.id)))
	R["admin:resetJogadores"] = so_admin.call(func(cx, m):
		if m.get("confirmar") != "RESETAR JOGADORES":
			return {"erro": "Para confirmar, escreva RESETAR JOGADORES."}
		return await backup.resetar(int(cx.conta.id)))
	R["admin:restaurarJogadores"] = so_admin.call(func(cx, m):
		if m.get("confirmar") != "RESTAURAR":
			return {"erro": "Para confirmar, escreva RESTAURAR."}
		return await backup.restaurar(m.get("arquivo"), int(cx.conta.id)))

func _admin_painel(R: Dictionary, com_conta: Callable) -> void:   # o painel do administrador (servidor/admin_servidor.gd)
	var adm := AdminServidor.new(banco, mundo, social, backup, vivo)
	adm.correio = correio
	for t in AdminServidor.H:
		if R.has(t):
			continue   # os de backup já existiam (Etapa 2)
		var ta: String = t
		R[t] = com_conta.call(func(cx, m): return await adm.tratar(cx, m, ta))
	R["dados:pegar"] = com_conta.call(func(_cx, m):   # o aparelho pede a versão editada de um arquivo de regras
		var f := str(m.get("arquivo", ""))
		if not f in DadosJogo.arquivos():
			return {"erro": "Arquivo desconhecido."}
		var r := DadosJogo.parte(JSON.stringify(Dados.obter(f)), int(m.get("parte", 0)) if (m.get("parte") is int or m.get("parte") is float) else 0)   # em partes
		r.ok = true
		return r)

# as chaves de configuração que o servidor guarda (o resto é jogado fora; poderes de teste nunca) — configJogador.js → CHAVES
static func _config_limpa(b) -> Dictionary:
	var out := {}
	if not b is Dictionary:
		return out
	for k in ["master", "music", "ambient", "sfx", "colorFx"]:
		if (b.get(k) is float or b.get(k) is int):
			out[k] = clampf(float(b[k]), 0, 1)
	for k in ["chatW", "chatH"]:
		if (b.get(k) is float or b.get(k) is int):
			out[k] = clampf(float(b[k]), 0.3, 4)
	if b.get("showFps") is bool:
		out.showFps = b.showFps
	for k in ["zoomNivel", "colorPreset"]:
		if b.get(k) is String and RegEx.create_from_string("^[A-Za-z0-9_-]{0,40}$").search(b[k]) != null:
			out[k] = b[k]
	if b.get("controle") in ["auto", "teclado", "toque"]:
		out.controle = b.controle
	return out

func _tele_universal(cx: Dictionary, m: Dictionary) -> Dictionary:   # teleUniversal do HTML (server/src/index.js)
	var TU := {"carregarSeg": 5, "recargaSeg": 60}
	TU.merge(Dados.obter("game").get("teleporteUniversal", {}), true)
	var c: Dictionary = cx.ch
	var agora := int(Time.get_unix_time_from_system() * 1000)
	if not cx.pos is Dictionary or cx.pos.mapa != "mundo":
		return {"erro": "Na masmorra não dá: o teleporte é só no mundo aberto." if str(cx.pos.mapa).begins_with("masm:") else "Saia do prédio para usar o teleporte."}
	if vida.morto(cx):
		return {"erro": "Você está caído."}
	var pac := func(l): return l is Array and l.any(func(x): return x is Dictionary and x.get("id") == "ITM_PACOTE_v01")
	if pac.call(c.get("inventory")) or pac.call(c.get("vehicleCargo")) or pac.call(c.get("shipHold")):
		return {"erro": "Teleporte bloqueado: você está levando um pacote."}
	if c.get("vehicle") is String or cx.get("noBarco") or cx.get("aBordo") != null or cx.get("carona") != null:
		return {"erro": "Desça do transporte antes de usar o teleporte."}
	if pvp.preso(c):
		return {"erro": "Preso: sem teleporte até o fim da pena."}
	var rec := int(c.get("teleUniAte", 0)) - agora
	if rec > 0:
		return {"erro": "Teleporte em recarga: %d s." % ceili(rec / 1000.0), "recAte": c.teleUniAte, "recMs": rec}
	if m.t == "tele:iniciar":
		cx.teleIni = Time.get_ticks_msec()
		return {"ok": true, "seg": TU.carregarSeg}
	if not cx.get("teleIni") or Time.get_ticks_msec() - int(cx.teleIni) < int(float(TU.carregarSeg) * 1000) - 500:
		return {"erro": "Carregue o teleporte primeiro."}
	cx.teleIni = 0
	var TP: Dictionary = Dados.obter("cities").get("teleportadores", {}).get("pos", {})
	var P: Dictionary = Dados.obter("game").get("teleporteRegioes", {})
	var best = null
	var bd := INF
	for rid in TP:
		var d := Vector2(float(TP[rid][0]) * 32 + 16, float(TP[rid][1]) * 32 + 16).distance_to(Vector2(float(cx.pos.x), float(cx.pos.y)))
		if d < bd:
			bd = d
			best = rid
	if best == null:
		return {"erro": "Nenhum Teleportador no mundo."}
	var desc := 0.0
	for b in c.get("buffsServidor", []):   # talento Portais da guilda: recarga menor
		if b is Dictionary and b.get("bonus") == "teleporte" and int(b.get("until", 0)) > agora:
			desc += float(b.get("value", 0))
	var ate := agora + int(float(TU.recargaSeg) * 1000 * (1 - minf(0.6, desc)))
	c.teleUniAte = ate
	cx.sujo = true
	seg.liberar_salto(cx)
	var x := float(TP[best][0]) * 32 + 16
	var y := (float(TP[best][1]) + float(P.get("chegadaTiles", 2))) * 32 + 6
	cx.pos = {"mapa": "mundo", "x": x, "y": y, "dir": "down", "anim": "idle"}
	cx.ultMundo = {"x": x, "y": y}
	if cx.get("mov") is Dictionary:
		cx.mov.ult = {"mapa": "mundo", "x": x, "y": y, "t": Time.get_ticks_msec()}
		cx.mov.janela = []
	banco.registrar("tele:universal", cx.conta.get("id"), cx.get("ip"), "%s → %s" % [cx.pers.nome, best])
	return {"ok": true, "regiao": best, "x": x, "y": y, "recAte": ate, "recMs": ate - agora}
