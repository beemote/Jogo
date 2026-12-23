extends Node
class_name CombateCliente
# O COMBATE DO LADO DO JOGO (como o auto-ataque de OpenWorldScene.update, AlvoProximo.js e WorldScene.attack do HTML). Quem DECIDE é o
# servidor (servidor/combate_servidor.gd); aqui o jogo:
#   • seleciona o alvo — tocar/clicar no monstro (só seleciona: game.json → combat.autoAtaque.seguirClique false = não anda até ele) ou
#     a espada / barra de Espaço (o inimigo mais perto JÁ no alcance; apertar de novo troca para o próximo);
#   • com alvo selecionado no alcance e o golpe pronto, PEDE o ataque ("atacar") — andando ou parado (dono 24/10: andar não desliga);
#   • mostra o que o servidor decidiu: o herói vira e ataca, a flecha/bolha voa (ataque de longe), o número sobe quando chega ("Errou",
#     dano, crítico amarelo com "!"); o golpe que você leva ("jog:golpe": vermelho; "Esquivou"); morte e renascer; "+XP", "+item", nível.
# Bolinha vermelha no chão embaixo do monstro selecionado (game.json → selecao.anelChao).

signal mensagem(texto: String)

const TS := 29
var jogo: Jogo
var alvo = null                  # o monstro selecionado (Dictionary do MonstrosCliente)
var auto := false                # ataque automático ligado no alvo
var _pronto := 0                 # quando o próximo golpe pode ser pedido (o servidor confere de novo)
var _pedindo := false
var _anel: Node2D
var morto := false
var nivel := 1
var mira_hab = null              # habilidade esperando o alvo/ponto: { sk, tipo: "alvo" | "area", ponto }
var _reticulo: Node2D
var barra: BarraHabilidades
const NOMES_EF := {"agonia": "Agonia", "sangramento": "Sangramento", "toxina": "Toxina", "veneno": "Veneno", "queimadura": "Queimadura", "queimaduraFrio": "Queimadura de Frio",
	"atordoamento": "Atordoado", "enraizamento": "Preso", "desaceleracao": "Lento", "fraqueza": "Fraqueza", "zeroAbsoluto": "Zero Absoluto", "mandinga": "Mandinga"}

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)
	_anel = Node2D.new()
	_anel.z_index = -1
	_anel.draw.connect(_desenhar_anel)
	_anel.visible = false
	_reticulo = Node2D.new()
	_reticulo.z_index = 25
	_reticulo.visible = false
	_reticulo.draw.connect(_desenhar_reticulo)

func ap() -> Dictionary:   # ataquePadrao da classe do herói (vem com o desenho; a regra mesmo fica no servidor)
	return CombateServidor.ataque_padrao({"classId": jogo.classe, "specId": jogo.spec})

# alcance do auto-ataque até esse alvo (alcanceAuto do HTML)
func alcance(m: Dictionary) -> float:
	var AA: Dictionary = Dados.obter("game").get("combat", {}).get("autoAtaque", {})
	var A := ap()
	if A.get("alcanceM") and A.get("tipo") != "garra":
		return float(A.alcanceM) * float(A.get("metroPx", TS)) * float(AA.get("folgaDistancia", 0.9))
	return 1.5 * TS + (10.0 if float(m.boneco.c.get("frame", 64)) > 64 else 0.0) - float(AA.get("folgaPerto", 6))

func pos_mob(m: Dictionary) -> Vector2:   # o meio da caixinha do pé (o que o servidor usa)
	return m.no.position - Vector2(0, m.zh / 2)

var alvo_eu := false   # você mesmo selecionado (tocou no retrato): cura/buff em área sai em você (dono 30/10, HTML 8.433)

func marcar_eu() -> void:
	alvo_eu = not alvo_eu
	if alvo_eu:
		selecionar(null)
		alvo_eu = true
	jogo.hud.alvo_eu_on = alvo_eu
	jogo.hud._unit.queue_redraw()

# onde a habilidade em área sai sozinha (alvoDaArea do HTML): o monstro selecionado ou o jogador inimigo selecionado; as de cura/buff
# (game.json → combat.areaSemDano) só em você (retrato) ou no jogador amigo selecionado; null = a mira de sempre
func alvo_da_area(sk: Dictionary):
	var CB: Dictionary = Dados.obter("game").get("combat", {})
	if CB.get("areaNoAlvoSelecionado") == false:
		return null
	var jog_ok := func(a) -> bool:
		var o = jogo.outros.jogadores.get(str(a.id))
		return o != null and (jogo.outros.inimigo(o.info) or str(o.info.get("cor", "")) in ["flag", "pk"] or jogo.hud.pk_on)
	if sk.get("id") in CB.get("areaSemDano", []):
		if alvo_eu and alvo == null:
			return {"p": jogo.heroi.pos()}
		if alvo != null and alvo.get("jogador") and not jog_ok.call(alvo):
			return {"p": alvo.no.position}
		return null
	if alvo != null and not alvo.dead and not alvo.get("jogador"):
		return {"p": pos_mob(alvo), "mob": alvo}
	if alvo != null and alvo.get("jogador") and jog_ok.call(alvo):
		return {"p": alvo.no.position}
	return null

func selecionar(m, ligar_auto := true) -> void:
	if m != null and alvo_eu:   # escolheu outro alvo: sai de você
		alvo_eu = false
		jogo.hud.alvo_eu_on = false
		jogo.hud._unit.queue_redraw()
	alvo = m
	auto = ligar_auto and m != null and (not m.fauna or true)
	if _anel.get_parent():
		_anel.get_parent().remove_child(_anel)
	if m != null:
		m.no.add_child(_anel)
		_anel.visible = true
		_anel.queue_redraw()

func _desenhar_anel() -> void:
	var SA = Dados.obter("game").get("selecao", {}).get("anelChao")
	if not SA is Dictionary or SA.get("ativo", true) == false or alvo == null:
		return
	var rx := maxf(float(SA.get("minimoPx", 12)), alvo.boneco.altura * float(SA.get("largura", 0.55)))
	var ry := rx * float(SA.get("achatado", 0.5))
	var cor := Color.html(str(SA.get("cor", "#ff3b30")))
	var pts := PackedVector2Array()
	for i in 33:
		var a := i / 32.0 * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry / 2 - 2))
	_anel.draw_colored_polygon(pts, Color(cor, float(SA.get("alphaFundo", 0.22))))
	_anel.draw_polyline(pts, cor, float(SA.get("linha", 2)), true)

# outro jogador como alvo (PvP): o mesmo formato do monstro selecionado; o servidor confere PK, zona, facção e distância
func alvo_jogador(jid: String) -> Variant:
	var o = jogo.outros.jogadores.get(jid)
	if o == null:
		return null
	return {"id": jid, "no": o.no, "boneco": o.boneco, "zh": 10.0, "dead": false, "fauna": false, "jogador": true, "t": {"name": str(o.info.get("nome", "?"))}}

func selecionar_jogador(jid: String) -> void:
	var a = alvo_jogador(jid)
	if a == null:
		mensagem.emit("Esse jogador não está perto.")
		return
	var o = jogo.outros.jogadores.get(jid)   # auto-ataque só em quem dá para atacar agora (inimigo, marcado/PK, ou com o seu PK ligado)
	selecionar(a, o != null and (jogo.outros.inimigo(o.info) or str(o.info.get("cor", "")) in ["flag", "pk"] or jogo.hud.pk_on))

# espada / Espaço: o inimigo mais perto já no alcance; de novo = o próximo (AlvoProximo.js)
func atacar_mais_proximo() -> void:
	if morto:
		return
	var folga := float(Dados.obter("game").get("combat", {}).get("autoAtaque", {}).get("alvoProximoFolgaPx", 6))
	var p := jogo.heroi.pos()
	var cands := []
	for m in jogo.monstros.mobs.values():
		if m.dead or m.fauna:
			continue
		var d := pos_mob(m).distance_to(p)
		if d <= alcance(m) + folga:
			cands.append([d, m])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	if cands.is_empty():
		mensagem.emit("Nenhum inimigo no alcance.")
		return
	var escolhido = cands[0][1]
	for c in cands:
		if c[1] != alvo:
			escolhido = c[1]
			break
	selecionar(escolhido)

# HABILIDADE ENGATILHADA (pendingSkill do HTML): o alvo longe — o herói anda até o alcance e solta; mexer, o alvo sumir ou
# combat.engatilhadaMaxMs (10 s) cancelam
var engatilhada = null   # { sk, alvo, area: bool, alcance, desde }

func _engatilhar(sk: Dictionary, a: Dictionary, area: bool, alcance_px: float) -> void:
	engatilhada = {"sk": sk, "alvo": a, "area": area, "alcance": alcance_px, "desde": Time.get_ticks_msec()}
	mensagem.emit("%s: indo até o alvo…" % sk.get("name", ""))

func _engatilhada_tick() -> void:
	var e = engatilhada
	var a: Dictionary = e.alvo
	var some: bool = a.dead or not (jogo.outros.jogadores.has(a.id) if a.get("jogador") else jogo.monstros.mobs.has(a.id))
	if some or Controles._vetor() != Vector2.ZERO or morto or Time.get_ticks_msec() - int(e.desde) > int(Dados.obter("game").get("combat", {}).get("engatilhadaMaxMs", 10000)):
		engatilhada = null
		Controles.auto = Vector2.ZERO
		return
	var p := jogo.heroi.pos()
	var q: Vector2 = a.no.position if a.get("jogador") else pos_mob(a)
	if q.distance_to(p) <= float(e.alcance) - 4:
		engatilhada = null
		Controles.auto = Vector2.ZERO
		if e.area:
			pedir_hab(e.sk, {"ponto": {"x": q.x, "y": q.y}, "dir": jogo.heroi.boneco.dir})
		else:
			pedir_hab(e.sk, {"alvo": a.id})
		return
	Controles.auto = (q - p).normalized()

func _process(_d: float) -> void:
	if engatilhada != null:
		_engatilhada_tick()
	if mira_hab != null and mira_hab.tipo == "area":
		if not _reticulo.get_parent() and jogo.monstros.lugar:
			jogo.monstros.lugar.add_child(_reticulo)
		if not Controles.toque:   # PC: o círculo segue o mouse; o clique solta
			mira_hab.ponto = jogo.get_global_mouse_position()
		_reticulo.visible = true
		_reticulo.queue_redraw()
	elif _reticulo.visible:
		_reticulo.visible = false
	if alvo != null and (alvo.dead or not (jogo.outros.jogadores.has(alvo.id) if alvo.get("jogador") else jogo.monstros.mobs.has(alvo.id))):
		selecionar(null)
	if morto or alvo == null or not auto or _pedindo or jogo.sala != null:
		return
	if Time.get_ticks_msec() < _pronto:
		return
	var p := jogo.heroi.pos()
	if pos_mob(alvo).distance_to(p) > alcance(alvo):
		return
	atacar()

func atacar() -> void:
	if _pedindo or not jogo.online:
		return
	_pedindo = true
	var dir := jogo.heroi.boneco.dir
	if alvo != null:   # vira para o alvo
		var v := pos_mob(alvo) - jogo.heroi.pos()
		dir = Boneco.dir_de(v.x, v.y, dir)
	var x := await Rede.pedir("atacar", {"alvo": alvo.id if alvo != null else null, "dir": dir})
	_pedindo = false
	if x.has("erro"):
		if x.erro == "recarga":
			_pronto = Time.get_ticks_msec() + int(x.get("falta", 100))
		return
	_pronto = Time.get_ticks_msec() + int(x.get("recargaMs", 450))
	Som.tocar("attack_bow" if x.get("longe") else "attack_melee")   # a classe troca o som (audio.json → porClasse)
	var m = alvo if x.get("jogador") and alvo != null else jogo.monstros.mobs.get(str(x.alvo))
	jogo.heroi.boneco.dir = dir
	jogo.heroi.boneco.tocar("attack", true)
	if m == null:
		return
	if alvo == null:
		selecionar(m)
	if x.get("longe"):
		_projetil(m, int(x.demoraMs))
	get_tree().create_timer(int(x.demoraMs) / 1000.0).timeout.connect(func(): _mostrar_golpe(m, x))

func _mostrar_golpe(m: Dictionary, x: Dictionary) -> void:
	if not is_instance_valid(m.no):
		return
	var topo: Vector2 = m.no.position - Vector2(0, m.boneco.altura + m.zh / 2)
	if x.errou:
		TextoFlutuante.mostrar(jogo.monstros.lugar, topo, "Errou", Color8(0xcf, 0xcf, 0xcf))
		return
	TextoFlutuante.mostrar(jogo.monstros.lugar, topo, "%d%s" % [int(x.dano), "!" if x.crit else ""], Color8(0xff, 0xd2, 0x4a) if x.crit else Color.WHITE)
	if not m.dead and not m.boneco.ocupado():
		m.boneco.tocar("hurt", true)

# a bolha/flecha do ataque de longe voando até o monstro (ataquePadrao.fxVoo do HTML, ou um risco simples)
func _projetil(m: Dictionary, ms: int, origem = null, A0 = null) -> void:   # origem/A0: o tiro de OUTRO jogador (todos veem — EfeitosOutros.js)
	var A: Dictionary = A0 if A0 is Dictionary else ap()
	var cat: Dictionary = Dados.obter("assets_catalog").get("props", {})
	var quadros := SpriteFrames.new()
	quadros.add_animation("voa")
	quadros.set_animation_speed("voa", 1000.0 / float(A.get("frameMs", 70)))
	for id in A.get("fxVoo", []):
		var c = cat.get(str(id).strip_edges())
		var t = load("res://" + str(c.image)) if c is Dictionary and ResourceLoader.exists("res://" + str(c.image)) else null
		if t:
			quadros.add_frame("voa", t)
	var no := Node2D.new()
	no.z_index = 30
	if quadros.get_frame_count("voa") > 0:
		var s := AnimatedSprite2D.new()
		s.sprite_frames = quadros
		s.play("voa")
		if A.get("tint"):
			s.modulate = Color.hex((int(A.tint) << 8) | 0xff)
		no.add_child(s)
	else:
		var l := Line2D.new()
		l.points = PackedVector2Array([Vector2(-6, 0), Vector2(6, 0)])
		l.width = 2
		l.default_color = Color8(0xff, 0xe9, 0xa8)
		no.add_child(l)
	var de: Vector2 = (origem if origem is Vector2 else jogo.heroi.position) - Vector2(0, 22)
	no.position = de
	jogo.monstros.lugar.add_child(no)
	var para: Vector2 = m.no.position - Vector2(0, m.boneco.altura / 2)
	no.rotation = (para - de).angle() if A.get("gira") else 0.0
	var tw := no.create_tween()
	tw.tween_property(no, "position", para, maxf(0.05, (ms - float(A.get("formaMs", 0))) / 1000.0)).set_delay(float(A.get("formaMs", 0)) / 1000.0)
	tw.tween_callback(no.queue_free)

# ---------------------------------------------------------------- o que o servidor manda
func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"mob:dano":
			_dano_mob(d)
		"mob:ef":
			var m = jogo.monstros.mobs.get(str(d.get("id", "")))
			if m != null and NOMES_EF.has(str(d.get("ef", ""))):
				TextoFlutuante.mostrar(jogo.monstros.lugar, m.no.position - Vector2(0, m.boneco.altura + m.zh / 2 + 16), NOMES_EF[str(d.ef)], Color8(0x9f, 0xd6, 0xff), 11)
		"jog:cura":
			TextoFlutuante.mostrar(jogo.heroi.get_parent(), jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 14), "+%d" % int(d.get("v", 0)), Color8(0x7c, 0xfc, 0x9a))
		"fx":   # outro jogador usou uma habilidade: todos veem (EfeitosOutros.js)
			var o = jogo.outros.jogadores.get(str(d.get("de", "")))
			if o == null:
				return
			if d.get("atk"):   # o ataque básico dele: o tiro voando até o alvo (de longe) e o golpe animando
				o.boneco.tocar("attack", true)
				var ma = jogo.monstros.mobs.get(str(d.get("alvo", "")))
				if d.atk == "a" and ma != null:
					var cl := str(o.info.get("classe", ""))
					_projetil(ma, int(d.get("ms", 400)), o.no.position, CombateServidor.ataque_padrao({"classId": cl, "specId": o.info.get("spec")}))
				return
			var sk := {}
			for c in Dados.obter("classes").get("classes", []):
				for sp in c.get("specializations", []):
					for s2 in sp.get("skills", []):
						if s2.get("id") == d.get("sk"):
							sk = s2
			if sk.is_empty():
				return
			var mob = jogo.monstros.mobs.get(str(d.get("alvo", ""))) if d.get("alvo") else null
			o.boneco.tocar("attack", true)
			EfeitoFx.habilidade(jogo.monstros.lugar, sk, o.no, mob.no if mob else null, Vector2(float(d.ponto.x), float(d.ponto.y)) + Vector2(0, 5))
		"jog:golpe":
			var topo := jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 6)
			if d.get("esquivou"):
				TextoFlutuante.mostrar(jogo.heroi.get_parent(), topo, "Esquivou", Color8(0x9f, 0xd6, 0xff))
			else:
				TextoFlutuante.mostrar(jogo.heroi.get_parent(), topo, str(int(d.get("dano", 0))), Color8(0xff, 0x5a, 0x4a))
				Som.tocar("player_hurt")
				_piscar()
		"jog:morte":
			Som.evento("q:morrer")
			morto = true
			jogo.heroi.parado = true
			jogo.heroi.boneco.tocar("death", true)
			selecionar(null)
		"mob:mortes":
			nivel = int(d.get("nivel", nivel))
			Som.tocar("death")
			for r in d.get("l", []):
				var topo := jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 20)
				if int(r.get("xp", 0)) > 0:
					TextoFlutuante.mostrar(jogo.heroi.get_parent(), topo, "+%d XP" % int(r.xp), Color8(0x9a, 0xe6, 0x6e))
				for it in r.get("itens", []):
					mensagem.emit("+%d %s" % [int(it.q), Regras.item(Dados.tabelas, it.id).get("name", it.id)])
				if int(r.get("bronze", 0)) > 0:
					mensagem.emit("+%d ouro" % int(r.bronze))
				for b in r.get("bes", []):
					mensagem.emit(str(b.get("texto", "")))
			if int(d.get("subiu", 0)) > 0:
				Som.tocar("level_up")
				mensagem.emit("Você subiu para o nível %d!" % nivel)
				TextoFlutuante.mostrar(jogo.heroi.get_parent(), jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 36), "Nível %d!" % nivel, Color8(0xff, 0xd2, 0x4a), 18)

# dono 24/10: o herói atacando/andando só PISCA de vermelho ao apanhar (combat.danoVisual)
func _piscar() -> void:
	var DV: Dictionary = Dados.obter("game").get("combat", {}).get("danoVisual", {})
	var s: AnimatedSprite2D = jogo.heroi.boneco.sprite
	s.modulate = Color.hex((int(DV.get("cor", 0xff7a7a)) << 8) | 0xff)
	get_tree().create_timer(float(DV.get("piscaMs", 120)) / 1000.0).timeout.connect(func(): if is_instance_valid(s): s.modulate = Color.WHITE)

func renascer() -> void:
	var x := await Rede.pedir("jog:renascer")
	if x.has("erro"):
		mensagem.emit(str(x.erro))
		return
	morto = false
	jogo.heroi.parado = false
	jogo.heroi.boneco.tocar("idle", true)
	if x.has("x"):
		if jogo.sala:
			jogo.sair()
		jogo.heroi.por_em(Vector2(float(x.x), float(x.y)))
		jogo.mundo.centro = jogo.heroi.position
		jogo.mundo.atualizar(true)

# ---------------------------------------------------------------- habilidades (castSkill do HTML: o servidor confere e decide)
func usar_hab(sk: Dictionary) -> void:
	if morto or jogo.sala != null:
		return
	if mira_hab != null and mira_hab.sk.id == sk.id:   # apertar de novo cancela
		mira_hab = null
		mensagem.emit("%s: cancelado." % sk.get("name", ""))
		return
	var ch := {"classId": jogo.classe, "specId": jogo.spec if jogo.spec != "" else null}
	match Hab.mira(sk):
		"alvo":
			if alvo != null and alvo.get("jogador"):   # PvP: habilidade de alvo único no jogador escolhido (o servidor confere PK, zona e distância)
				pedir_hab(sk, {"alvo": alvo.id})
			elif alvo != null and not alvo.dead and not alvo.get("jogador") and pos_mob(alvo).distance_to(jogo.heroi.pos()) > Hab.alcance(ch, sk):
				_engatilhar(sk, alvo, false, Hab.alcance(ch, sk))   # longe: anda até o alcance e solta
			elif alvo != null and not alvo.dead:
				pedir_hab(sk, {"alvo": alvo.id})
			else:   # sem monstro selecionado: aperta a habilidade e depois toca no monstro
				mira_hab = {"sk": sk, "tipo": "alvo"}
				mensagem.emit("%s: toque no monstro." % sk.get("name", ""))
		"area":   # mira no chão: o círculo verde (no monstro selecionado, se está no alcance; senão na frente)
			var p := jogo.heroi.pos()
			var reach := Hab.alcance(ch, sk)
			var ta = null if sk.get("miraEmVoce") else alvo_da_area(sk)   # dono 30/10: com alvo selecionado, sai direto nele sem a bolinha
			if ta != null:
				if ta.p.distance_to(p) <= reach:
					pedir_hab(sk, {"ponto": {"x": ta.p.x, "y": ta.p.y}, "dir": jogo.heroi.boneco.dir})
				elif ta.has("mob"):
					_engatilhar(sk, ta.mob, true, reach)   # longe: o herói anda até dar o alcance e solta (como a de alvo único)
				else:
					mensagem.emit("%s: alvo longe (mais de %d m)." % [sk.get("name", ""), roundi(reach / 32.0)])
				return
			var q: Vector2 = p + {"left": Vector2(-1, 0), "right": Vector2(1, 0), "up": Vector2(0, -1)}.get(jogo.heroi.boneco.dir, Vector2(0, 1)) * minf(reach, 3 * 32)
			if alvo != null and not alvo.dead and pos_mob(alvo).distance_to(p) <= reach:
				q = pos_mob(alvo)
			mira_hab = {"sk": sk, "tipo": "area", "ponto": q, "alcance": reach, "raio": Hab.raio_area(Dados.tabelas, ch, sk)}
			mensagem.emit(("%s: clique onde ela vai cair." if not Controles.toque else "%s: toque onde ela vai cair.") % sk.get("name", ""))
		"direcao":
			var td = alvo_da_area(sk)
			var para: Vector2 = td.p if td != null else pos_mob(alvo) if alvo != null and not alvo.dead else (jogo.get_global_mouse_position() if not Controles.toque else jogo.heroi.pos() + {"left": Vector2(-1, 0), "right": Vector2(1, 0), "up": Vector2(0, -1)}.get(jogo.heroi.boneco.dir, Vector2(0, 1)) * 64)
			pedir_hab(sk, {"ponto": {"x": para.x, "y": para.y}, "dir": jogo.heroi.boneco.dir})
		_:
			pedir_hab(sk, {"alvo": alvo.id if alvo != null else null, "dir": jogo.heroi.boneco.dir})

# clique/toque no mundo com uma habilidade esperando: devolve true se usou o clique
func clique_mira(w: Vector2) -> bool:
	if mira_hab == null:
		return false
	if mira_hab.tipo == "alvo":
		var m = jogo.monstros.no_ponto(w)
		if m == null:
			return false
		selecionar(m)
		var sk: Dictionary = mira_hab.sk
		mira_hab = null
		pedir_hab(sk, {"alvo": m.id})
		return true
	var sk2: Dictionary = mira_hab.sk
	if w.distance_to(jogo.heroi.pos()) > float(mira_hab.alcance) + 12:
		mensagem.emit("%s: longe demais." % sk2.get("name", ""))
		return true
	mira_hab = null
	pedir_hab(sk2, {"ponto": {"x": w.x, "y": w.y}, "dir": jogo.heroi.boneco.dir})
	return true

func _desenhar_reticulo() -> void:
	if mira_hab == null or mira_hab.tipo != "area":
		return
	var p := jogo.heroi.pos()
	var q: Vector2 = mira_hab.ponto
	var ok: bool = q.distance_to(p) <= float(mira_hab.alcance)
	var cor := Color8(0x8e, 0xf5, 0x8e) if ok else Color8(0xff, 0x66, 0x66)
	_reticulo.draw_arc(p, mira_hab.alcance, 0, TAU, 64, Color(1, 1, 1, 0.35), 1.0, true)
	_reticulo.draw_circle(q, mira_hab.raio, Color(cor, 0.16))
	_reticulo.draw_arc(q, mira_hab.raio, 0, TAU, 48, Color(cor, 0.9), 2.0, true)
	_reticulo.draw_circle(q, 3, Color(1, 1, 1, 0.8))

func pedir_hab(sk: Dictionary, extra: Dictionary) -> void:
	var m := {"id": sk.id}
	m.merge(extra)
	var x := await Rede.pedir("hab:usar", m)
	if x.has("erro"):
		match str(x.erro):
			"recarga": pass
			"longe": mensagem.emit("%s: chegue mais perto." % sk.get("name", ""))
			_: mensagem.emit(str(x.erro))
		return
	if barra:
		barra.recarga(str(sk.id), int(x.get("recargaMs", 0)))
	var alvo_no: Node2D = null
	var mob = jogo.monstros.mobs.get(str(x.get("alvo", ""))) if x.get("alvo") else null
	if mob != null:
		alvo_no = mob.no
	var ponto := Vector2(float(x.ponto.x), float(x.ponto.y))
	var v := ponto - jogo.heroi.pos()
	if v.length() > 4:
		jogo.heroi.boneco.dir = Boneco.dir_de(v.x, v.y, jogo.heroi.boneco.dir)
	if str(sk.get("heroAnim", "attack")) != "none":
		jogo.heroi.boneco.tocar(str(sk.get("heroAnim", "attack")) if sk.get("heroAnim") else "attack", true)
	if x.get("mover") is Dictionary:   # teleporte / bote / rolamento: o servidor já pôs você lá
		jogo.heroi.por_em(Vector2(float(x.mover.x), float(x.mover.y)))
	EfeitoFx.habilidade(jogo.monstros.lugar, sk, jogo.heroi, alvo_no, ponto + Vector2(0, 5), jogo.heroi.boneco.dir == "left")
	var topo := jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 14)
	if x.get("cura"):
		TextoFlutuante.mostrar(jogo.heroi.get_parent(), topo, "+%d" % int(x.cura), Color8(0x7c, 0xfc, 0x9a))
	if x.get("escudo"):
		TextoFlutuante.mostrar(jogo.heroi.get_parent(), topo, "+%d escudo" % int(x.escudo), Color8(0xcd, 0xd8, 0xff))
	for pj in x.get("pvp", []):   # PvP com habilidade: o número que saiu de verdade em cada jogador
		var opj = jogo.outros.jogadores.get(str(pj.id))
		if opj:
			TextoFlutuante.mostrar(jogo.monstros.lugar, opj.no.position - Vector2(0, opj.boneco.altura + 14), "Esquivou" if pj.esquivou else "%d%s" % [int(pj.dano), "!" if pj.crit else ""], Color8(0xff, 0xd2, 0x4a) if pj.crit else Color8(0xff, 0x9a, 0xd9))
	if x.get("buff"):
		var B = Dados.obter("game").get("buffsTalento", {}).get(str(x.buff))
		TextoFlutuante.mostrar(jogo.heroi.get_parent(), topo, str(B.get("nome", sk.get("name", ""))) if B is Dictionary else str(sk.get("name", "")), Color8(0xff, 0xe0, 0x66))

# números das habilidades e dos efeitos (o servidor manda cada golpe)
func _dano_mob(d: Dictionary) -> void:
	var m = jogo.monstros.mobs.get(str(d.get("id", "")))
	if m == null:
		return
	var topo: Vector2 = m.no.position - Vector2(0, m.boneco.altura + m.zh / 2)
	if d.get("errou"):
		TextoFlutuante.mostrar(jogo.monstros.lugar, topo, "Errou", Color8(0xcf, 0xcf, 0xcf))
	else:
		Som.tocar("hit")
		return
	var dot: bool = str(d.get("o", "")) in NOMES_EF
	var cor := Color8(0xff, 0xd2, 0x4a) if d.get("c") else (Color8(0xc9, 0x8b, 0xff) if dot else Color.WHITE)
	TextoFlutuante.mostrar(jogo.monstros.lugar, topo + Vector2(randf_range(-8, 8), 0), "%d%s" % [int(d.get("d", 0)), "!" if d.get("c") else ""], cor, 12 if dot else 14)
	if not m.dead and not dot and not m.boneco.ocupado():
		m.boneco.tocar("hurt", true)
