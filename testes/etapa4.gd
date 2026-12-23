extends Node
# TESTE DA ETAPA 4 (sem tela): bonecos dos personagens (dados/characters.json) com as 4 direções, NPCs do mapa e das salas desenhados,
# nomes com a fonte do jogo; o herói andando (teclado/joystick), correndo com fôlego, batendo nas paredes e nos NPCs, entrando e saindo dos prédios.
# Rodar: testes/rodar.sh etapa4

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

func _ready() -> void:
	await get_tree().process_frame
	await parte1()
	await parte2()
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)

func parte1() -> void:
	var todos: Dictionary = Dados.obter("characters").get("characters", {})
	var sem := []
	var anims := 0
	for cid in todos:
		var sf := Boneco.quadros(cid)
		if sf == null or not sf.has_animation("idle:" + str(Boneco.direcoes(todos[cid])[0])):
			sem.append(cid)
			continue
		for a in sf.get_animation_names():
			anims += 1
			if sf.get_frame_count(a) < 1:
				sem.append("%s %s" % [cid, a])
	conf("os %d personagens têm desenho animado (%d animações por direção)" % [todos.size(), anims], todos.size() >= 300 and sem.is_empty(), sem)
	var b := Boneco.new()
	add_child(b)
	b.montar("CHR_HEROI_ASSASSINO_NV7_v06")
	var sf := b.sprite.sprite_frames
	conf("herói: idle/walk/run nas 4 direções; idle da linha de cima tem só 4 quadros (framesPorLinha)", sf.has_animation("walk:left") and sf.has_animation("run:up") and sf.get_frame_count("idle:down") == 12 and sf.get_frame_count("idle:up") == 4, [sf.get_frame_count("idle:down"), sf.get_frame_count("idle:up")])
	var q0: AtlasTexture = sf.get_frame_texture("walk:right", 0)
	conf("herói: a direita é a 3ª linha da folha e a escala é 2× (corpo %.0f px de altura)" % b.altura, q0.region.position.y == 2 * 64 and b.sprite.scale == Vector2(2, 2) and b.altura == 31 * 2, [q0.region, b.sprite.scale, b.altura])
	b.virar(-3, 1)
	b.tocar("walk")
	conf("virar para a esquerda e andar toca walk:left", b.anim == "walk:left" and b.sprite.is_playing())
	var obj := Boneco.new()
	obj.montar("OBJ_CALDEIRAO_COZINHA_v01")
	conf("folha de uma linha só (oneRow): as 4 direções tocam a mesma linha", obj.sprite.sprite_frames.get_frame_texture("idle:up", 0).region.position.y == 0)
	obj.free()
	var m := Mundo.new()
	add_child(m)
	m.centro = Vector2(35672, 101442) + Vector2(600, 270)
	m.atualizar(true)
	var bonecos := m.npcs.filter(func(n): return n.has_node("Boneco"))
	var portas := m.npcs.filter(func(n): return n.get_meta("npc").get("door"))
	var com_corpo := bonecos.filter(func(n): return n.get_children().any(func(c): return c is StaticBody2D))
	var nomes := m.npcs.filter(func(n): return n.get_children().any(func(c): return c is Nome) or n.get_meta("npc").get("decor"))   # enfeite (fogueira, caldeirão) não leva nome
	conf("vila do lago: %d NPCs desenhados (%d com corpo) e %d portas, com nome" % [bonecos.size(), com_corpo.size(), portas.size()], bonecos.size() >= 5 and portas.size() >= 2 and com_corpo.size() >= 3 and nomes.size() >= bonecos.size(), [bonecos.size(), portas.size()])
	var n0: Node2D = bonecos[0]
	conf("NPC fica no Y-sort dos objetos e na posição do mapa", n0.get_parent() == m.objetos and n0.position == Vector2(float(n0.get_meta("npc").x), float(n0.get_meta("npc").y)))
	m.centro = Vector2(-100000, -100000)
	m.atualizar(true)
	await get_tree().process_frame
	conf("longe: os NPCs saem junto com os pedaços", m.npcs.is_empty(), m.npcs.size())
	m.queue_free()
	var t := Sala.new()
	add_child(t)
	t.montar("taverna", {"room": "taverna", "npc": {"cid": "NPC_CIDADAO_02_v01", "label": "Taverna"}})
	var des := t.npcs.filter(func(e): return e.get("no") is Boneco)
	conf("taverna: o NPC do prédio e os personagens do pacote desenhados (%d de %d)" % [des.size(), t.npcs.size()], des.size() >= 1 and des.size() >= t.npcs.filter(func(e): return e.get("cid")).size(), t.npcs.map(func(e): return e.get("cid")))
	var l := Nome.criar("Ferreiro\nFerraria")
	add_child(l)
	conf("nome: fonte do jogo (%s, MSDF), duas linhas, centrado acima do ponto" % Nome.fonte().get_font_name(), Nome.fonte() is FontFile and (Nome.fonte() as FontFile).multichannel_signed_distance_field and l.tamanho.y >= 28 and l.tamanho.y <= 40 and l.tamanho.x > 30, l.tamanho)

func quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func parte2() -> void:
	var inicio: Array = Dados.obter("world").net.towns.REG_AER_01
	var j := Jogo.new()
	add_child(j)
	j.iniciar({"cid": "CHR_HEROI_ASSASSINO_NV7_v06", "x": inicio[0] * 32, "y": inicio[1] * 32})
	await quadros(2)
	var h := j.heroi
	conf("jogo: herói na vila inicial de Aerith (%s), dentro do Y-sort do mundo, câmera seguindo" % h.pos(), h.pos() == Vector2(inicio[0] * 32, inicio[1] * 32) and h.get_parent() == j.mundo.objetos and j.camera.alvo == h)
	var p0 := h.pos()
	Controles.joy = Vector2(1, 0)
	await quadros(60)
	var andou := h.pos().x - p0.x
	conf("joystick para a direita 1 s: andou %.0f px (speedPx 140), virado para a direita, animação walk" % andou, andou > 120 and andou < 150 and h.boneco.anim == "walk:right", [andou, h.boneco.anim])
	Controles.joy = Vector2(0.5, 0)
	p0 = h.pos()
	await quadros(60)
	andou = h.pos().x - p0.x
	conf("joystick puxado pela metade: metade da velocidade (%.0f px)" % andou, andou > 55 and andou < 80, andou)
	Controles.joy = Vector2.ZERO
	Controles.correr_toque = true
	await quadros(2)
	conf("parado não corre nem gasta fôlego; animação idle", h.folego == 1.0 and h.boneco.anim == "idle:right", [h.folego, h.boneco.anim])
	Controles.joy = Vector2(0, 1)
	p0 = h.pos()
	await quadros(60)
	andou = h.pos().y - p0.y
	conf("correndo (botão 🏃): 1,6× mais rápido (%.0f px em 1 s), animação run, fôlego gastando (%.2f)" % [andou, h.folego], andou > 200 and andou < 235 and h.boneco.anim == "run:down" and h.folego < 0.72 and h.folego > 0.6, [andou, h.boneco.anim, h.folego])
	await quadros(130)
	conf("fôlego acabou (3 s): cansado, volta a andar normal", h.cansado and not h.correndo and h.boneco.anim == "walk:down", [h.cansado, h.folego, h.boneco.anim])
	Controles.correr_toque = false
	Controles.joy = Vector2.ZERO
	# parede: procura um ladrilho bloqueado à esquerda e anda até ele
	var m := j.mundo.mapa
	var alvo := Vector2.ZERO
	for raio in range(3, 40):
		for k in 16:
			var a := k / 16.0 * TAU
			var q := (h.pos() / 32).floor() + (Vector2(cos(a), sin(a)) * raio).round()
			var c := q * 32 + Vector2(16, 16)
			if m.bloqueado(c.x, c.y) and not m.bloqueado(c.x + 32, c.y) and not m.bloqueado(c.x + 64, c.y) and not m.bloqueado(c.x + 96, c.y + 0) and not m.bloqueado(c.x + 64, c.y - 32) and not m.bloqueado(c.x + 64, c.y + 32):
				alvo = c
				break
		if alvo != Vector2.ZERO:
			break
	h.por_em(alvo + Vector2(80, 0))
	j.mundo.centro = h.position
	j.mundo.atualizar(true)
	await quadros(2)
	Controles.joy = Vector2(-1, 0)
	await quadros(90)
	Controles.joy = Vector2.ZERO
	var borda := alvo.x + 16
	conf("anda até a parede do mapa (ladrilho bloqueado em %s) e para nela, sem entrar (pé em x %.1f, parede em %.0f)" % [alvo, h.pos().x, borda], h.pos().x >= borda + 6.9 and h.pos().x <= borda + 9 and not m.bloqueado(h.pos().x - 7, h.pos().y), [h.pos(), borda])
	# NPC: o Banco da praça
	var banco: Node2D = null
	for o in j.mundo.npcs:
		if o.get_meta("npc").get("oid", "").ends_with("_banco"):
			banco = o
	h.por_em(banco.position + Vector2(0, 40))
	await quadros(2)
	Controles.joy = Vector2(0, -1)
	await quadros(60)
	Controles.joy = Vector2.ZERO
	conf("bate no corpo do NPC (Banco) e não atravessa (pé %.1f px abaixo dele)" % (h.position.y - banco.position.y), h.position.y > banco.position.y and h.position.y <= banco.position.y + 12, [h.position, banco.position])
	# dono 30/10 (HTML 8.435): o Banco é um BAÚ que combina com a vila e abre o cofre direto, sem conversa
	conf("o Banco da vila é o baú (OBJ_BAU_BANCO_…)", str(banco.get_meta("npc").get("cid", "")).begins_with("OBJ_BAU_BANCO_"), banco.get_meta("npc").get("cid"))
	conf("perto do baú a dica diz \"Abrir o Baú do Banco (F)\"", j._texto_dica(j._alvo_agora()) == "Abrir o Baú do Banco (F)", j._texto_dica(j._alvo_agora()))
	j.interagir()
	await quadros(2)
	conf("F não abre conversa (vai direto ao cofre)", not j.janela is JanelasNpc.Conversa, j.janela)
	# porta: a do Ferreiro
	var porta: Node2D = null
	for o in j.mundo.npcs:
		if o.get_meta("npc").get("door") and o.get_meta("npc").get("room") == "ferraria":
			porta = o
	h.por_em(porta.position + Vector2(0, 30))
	await quadros(2)
	var fora := h.pos()
	j.interagir()
	await quadros(2)
	conf("F na porta do Ferreiro: entra na ferraria (sala, herói dentro, mundo escondido, câmera enquadrando a sala)", j.sala != null and j.sala.chave == "ferraria" and h.get_parent() == j.sala.pecas and not j.mundo.visible and j.camera.sala == j.sala and h.dentro, [j.sala, h.get_parent()])
	conf("na sala o herói nasce na porta e anda 0,8× (velocidade %.0f)" % h.velocidade_base(), h.pos() == j.sala.spawn and absf(h.velocidade_base() - 112) < 0.01)
	p0 = h.pos()
	Controles.joy = Vector2(0, -1)
	await quadros(30)
	Controles.joy = Vector2.ZERO
	conf("anda dentro da sala (%.0f px para cima)" % (p0.y - h.pos().y), p0.y - h.pos().y > 40)
	Controles.joy = Vector2(0, 1)
	for i in 120:
		await quadros(1)
		if j.sala == null:
			break
	Controles.joy = Vector2.ZERO
	conf("andando para baixo sai pela porta: volta ao mundo onde estava", j.sala == null and h.get_parent() == j.mundo.objetos and j.mundo.visible and h.pos() == fora and j.camera.alvo == h, [j.sala, h.pos(), fora])
	# escada: a taverna tem andar de cima
	j.entrar({"room": "taverna", "label": "Taverna"})
	await quadros(2)
	var esc = j.sala.interativos.filter(func(i): return i.role == "escada" and not i.link.get("at"))
	if esc.size():
		h.por_em(Vector2(float(esc[0].x), float(esc[0].y)))
		await quadros(2)
		j.interagir()
		await quadros(2)
	conf("F na escada da taverna troca de andar (%s)" % (j.sala.chave if j.sala else "-"), esc.size() > 0 and j.sala != null and j.sala.chave != "taverna", esc)
	j.sair()
	j.queue_free()
