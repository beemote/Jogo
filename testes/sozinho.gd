extends Node
# JOGAR SOZINHO: o servidor dentro do jogo (comum/rede.gd → conectar_local): conta do aparelho, criar personagem, entrar, andar, bater, sair e achar tudo salvo.
var ok := 0; var n := 0
func conf(t: String, v: bool, d = "") -> void:
	n += 1; ok += int(v); print("OK    " + t if v else "FALHA %s — %s" % [t, d])
func _ready() -> void:
	for f in ["elyndra.db", "elyndra.db-wal", "elyndra.db-shm"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sozinho_teste/" + f))
	Rede.banco_local = "user://sozinho_teste/elyndra.db"
	var avisos := {}; Rede.mensagem.connect(func(t, _d): avisos[t] = int(avisos.get(t, 0)) + 1)
	conf("o complemento do banco está no jogo", Rede.pode_sozinho())
	var t0 := Time.get_ticks_msec()
	conf("o mundo abre sem rede", await Rede.conectar_local(), Rede.falha_local)
	print("      abriu em %d ms" % (Time.get_ticks_msec() - t0))
	conf("conectado", Rede.conectado() and Rede.eh_servidor())
	var c := await Rede.pedir("conta:convidado"); conf("conta do aparelho", c.has("token"), c)
	var nome := "Solo%d" % (randi() % 99999)
	var p := await Rede.pedir("pers:criar", {"nome": nome, "classe": str(Entrada.classes_para_criar()[0].id), "faccao": Entrada.faccoes().lista.keys()[0]}); conf("cria o personagem", p.has("personagem"), p)
	if not p.has("personagem"): fim(); return
	var id := int(p.personagem.id); var e := await Rede.pedir("pers:entrar", {"id": id}); conf("entra no mundo", e.has("estado"), e.get("erro", ""))
	var x0 := float(e.estado.x); var y0 := float(e.estado.y)
	var jogo := Jogo.new(); add_child(jogo); var est: Dictionary = e.estado; est.cid = Boneco.do_heroi(str(est.get("classe", "")), ""); est.faccao = p.personagem.get("faccao"); jogo.iniciar(est)
	for i in 90: await get_tree().process_frame
	conf("o jogo sabe que está no ar", jogo.online)
	conf("o servidor avisa o jogo (%s)" % [avisos.keys()], avisos.size() > 0)
	var srv = Rede.srv_local; var cx = Rede.conexoes[Rede.LOCAL]
	conf("o herói vive no servidor do aparelho", srv.mundo.conexoes.has(Rede.LOCAL))
	jogo.queue_free(); await get_tree().process_frame
	cx.ch.gold = 4321; srv.gravar_todos()
	conf("sai do mundo", (await Rede.pedir("pers:sair")) != null)
	Rede.desconectar(); conf("desligou", not Rede.conectado() and not Rede.local)
	conf("volta a abrir", await Rede.conectar_local())
	var s := await Rede.pedir("sessao", {"token": c.token}); conf("a sessão do aparelho continua", not s.has("erro"), s)
	var l := await Rede.pedir("pers:lista"); conf("o personagem está lá", l.get("personagens", []).any(func(q): return q.nome == nome), l)
	var e2 := await Rede.pedir("pers:entrar", {"id": id}); conf("com o ouro salvo e no mesmo lugar", int(Rede.conexoes[Rede.LOCAL].ch.get("gold", 0)) == 4321 and Vector2(e2.estado.x, e2.estado.y).distance_to(Vector2(x0, y0)) < 64, e2.get("erro", ""))
	Rede.desconectar(); fim()
func fim() -> void:
	print("\n%d/%d conferências OK" % [ok, n]); get_tree().quit(0 if ok == n else 1)
