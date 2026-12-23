extends Node
class_name MasmorrasCliente
# MASMORRAS NO APARELHO (src/scenes/Masmorras.js e Chefes.js do HTML; quem decide tudo é servidor/masmorras_servidor.gd):
#   • as ENTRADAS que o servidor sorteou ("masm:entradas"): a arte do pacote (totem, estátua, porta, redemoinho no mar) com o nome, o chefe e
#     o nível; o portal da MISSÃO (só seu); F perto = entrar (a do mar: de barco em cima do redemoinho)
#   • a SALA: montada longe do mapa do mundo, onde o servidor diz (ox, oy): chão/paredes em camadas de tiles do pacote (espelhos do Tiled), as
#     camadas de cima por cima do personagem, os objetos animados, a colisão (grade "#", o pé dos objetos grandes) e o PORTÃO da sala do chefe
#     (fecha enquanto houver monstro vivo); relógio no canto (geral.dentroMin); a SAÍDA aparece quando o chefe cai
#   • o CHEFE: barra de vida no alto; o que ele faz vem do servidor ("chefe:acao"): aviso no chão e, se o golpe pegar você, o aparelho avisa
#     ("chefe:acerto") — o servidor confere e calcula o dano (como o HTML)

const T := 32
var jogo: Jogo
var entradas := {}         # id → { x, y, mar, regiao }
var aberta := false
var missao = null          # o portal da missão { k, x, y, nivel }
var _nos_ent := {}         # id → Node2D (a entrada desenhada)
var dentro = null          # { id, mapa, ox, oy, fimEm, missao, ... }
var raiz: Node2D           # a sala
var _portao: StaticBody2D
var _portao_vis: Node2D
var _saida: Node2D
var _relogio: Label
var barra_chefe: Control
var chefe := {}            # chefe:pos (o último)
var cena3d: Node3D         # a sala em 3D (cliente/mundo3d/masmorra3d.gd)

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

static func M() -> Dictionary:
	return Dados.obter("masmorras")

func carregar(e) -> void:   # estado.masm (entrar no jogo)
	if e is Dictionary:
		_entradas(e)

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"masm:entradas":
			var antes := entradas.keys()
			_entradas(d)
			for k in entradas:
				if not k in antes and d.get("aberta"):
					jogo.avisar("A entrada de %s abriu! Fica aberta %d min." % [M().masmorras[k].nome, int(M().geral.get("abertaMin", 10))])
		"masm:missao":
			missao = d.get("e")
			_desenhar_entradas()
		"masm:portao":
			if dentro != null and d.get("aberto"):
				_abrir_portao(true)
		"masm:saida":
			if dentro != null:
				_mostrar_saida()
				jogo.avisar("Você venceu %s! A saída apareceu na sala do chefe (F)." % M().masmorras[dentro.id].nome)
		"masm:fora":
			jogo.avisar(str(d.get("motivo", "")))
			_sair_local(d)
		"chefe:pos":
			chefe = d
			if barra_chefe:
				barra_chefe.queue_redraw()
			if d.get("ev") == "fase2":
				var cd: Dictionary = Dados.obter("bosses").get("chefes", {}).get(str(d.chefe), {})
				jogo.avisar(str(cd.get("fase2", {}).get("texto", "%s ficou furioso!" % cd.get("nome", "O chefe"))))
		"chefe:acao":
			_acao(d)
		"chefe:morte":
			if d.get("semSaque"):
				jogo.avisar("O chefe caiu.")
			else:
				var l := []
				for it in d.get("itens", []):
					l.append("%d× %s" % [int(it.q), Regras.item(Dados.tabelas, it.id).get("name", it.id)])
				jogo.avisar("Chefe derrotado! +%d XP, +%d ouro%s" % [int(d.get("xp", 0)), int(d.get("bronze", 0)), (": " + ", ".join(l)) if l.size() else ""])

func _entradas(d: Dictionary) -> void:
	entradas = d.get("l", {}) if d.get("l") is Dictionary else {}
	aberta = d.get("aberta", false)
	_desenhar_entradas()

# ---------------------------------------------------------------- as entradas no mundo
func _desenhar_entradas() -> void:
	var quer := entradas.duplicate()
	if missao is Dictionary:
		quer["_missao"] = missao
	for k in _nos_ent.keys():
		if not quer.has(k) or _nos_ent[k].get_meta("sig") != str(quer[k]):
			_nos_ent[k].queue_free()
			_nos_ent.erase(k)
	for k in quer:
		if _nos_ent.has(k):
			continue
		var e: Dictionary = quer[k]
		var id: String = str(e.get("k", k)) if k == "_missao" else k
		var def: Dictionary = M().masmorras.get(id, {})
		if def.is_empty():
			continue
		var ent: Dictionary = def.get("entrada", {})
		var no := Node2D.new()
		no.position = Vector2(float(e.x), float(e.y))
		no.set_meta("sig", str(e))
		var img := str(ent.get("image", ent.get("imagem", "")))
		var alt := 96.0
		if img != "":
			var peca := Pecas3D.criar("S:" + img)
			if peca:
				Vista.seguir(no, peca)
				alt = Pecas3D.altura("S:" + img) * 32
		no.set_meta("alto3d", alt / 32.0 + 0.3)
		if ent.get("tipo") == "redemoinho_mar":   # redemoinho no mar, girando
			Vista.seguir(no, Pecas3D.criar("redemoinho"), 0.0, 2.6)
		var boss: Dictionary = Dados.obter("bosses").get("chefes", {}).get(def.get("chefe"), {})
		var nm := Nome.criar(("%s — portal da missão\n(só você vê) · Nv %d" % [def.nome, int(e.get("nivel", 0))]) if k == "_missao" else ("%s\n♛ %s · Nv %d" % [def.nome, boss.get("nome", ""), int(boss.get("nivel", 0))]), 12, Color("#ffd27a"))
		nm.position = Vector2.ZERO
		nm.z_index = 30
		no.add_child(nm)
		jogo.mundo.objetos.add_child(no)
		_nos_ent[k] = no

func perto() -> Variant:   # F: entrada perto (a do mar: de barco em cima do redemoinho) / a saída
	if dentro != null:
		if _saida and jogo.heroi.pos().distance_to(_saida.position) < 1.6 * float(M().masmorras[dentro.id].get("casa", T)):
			return {"role": "masm", "acao": "sair"}
		return null
	if jogo.sala != null:
		return null
	var G: Dictionary = M().get("geral", {})
	var p := jogo.heroi.pos()
	if missao is Dictionary and not jogo.naval.dentro and p.distance_to(Vector2(float(missao.x), float(missao.y))) < float(G.get("raioEntrada", 1.6)) * T:
		return {"role": "masm", "acao": "entrar", "id": missao.k, "missao": true}
	for k in entradas:
		var e: Dictionary = entradas[k]
		if e.get("mar"):
			if jogo.naval.dentro and jogo.naval.no and jogo.naval.no.position.distance_to(Vector2(float(e.x), float(e.y) - T)) < 3 * T + Barco.extra(jogo.naval.tipo):
				return {"role": "masm", "acao": "entrar", "id": k}
		elif not jogo.naval.dentro and p.distance_to(Vector2(float(e.x), float(e.y))) < float(G.get("raioEntrada", 1.6)) * T:
			return {"role": "masm", "acao": "entrar", "id": k}
	return null

func dica(a: Dictionary) -> String:
	return "Sair da masmorra (F)" if a.acao == "sair" else "Entrar: %s (F)" % M().masmorras[a.id].nome

func usar(a: Dictionary) -> void:
	if a.acao == "sair":
		var x := await Rede.pedir("masm:sair")
		if x.has("erro"):
			jogo.avisar(str(x.erro))
		return
	entrar(str(a.id), a.get("missao", false))

# ---------------------------------------------------------------- entrar: monta a sala
func entrar(k: String, eh_missao := false) -> void:
	var x := await Rede.pedir("masm:entrar", {"id": k, "missao": eh_missao})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	var def: Dictionary = M().masmorras[k]
	if jogo.naval.dentro:   # entrou pelo redemoinho: o barco fica parado em cima dele
		jogo.naval._por_dentro(false)
	dentro = x
	_montar(def, float(x.ox), float(x.oy))
	jogo.heroi.por_em(Vector2(float(x.x), float(x.y)))
	jogo.heroi.boneco.dir = "up"
	jogo.mundo.centro = jogo.heroi.position
	jogo.monstros.trocar_mapa(str(x.mapa), jogo.mundo.objetos)
	jogo.mandar_pos(true)
	if not x.get("portaoAberto", false):
		_abrir_portao(false)
	if x.get("saida"):
		_mostrar_saida()
	jogo.missoes.evento("masmorra", {"alvo": def.id})
	var boss: Dictionary = Dados.obter("bosses").get("chefes", {}).get(def.get("chefe"), {})
	jogo.avisar("Você entrou em %s. Derrote todos os monstros para abrir a sala de ♛ %s. A saída aparece quando o chefe cair." % [def.nome, boss.get("nome", "")])

func _montar(def: Dictionary, ox: float, oy: float) -> void:
	_desmontar()
	raiz = Node2D.new()
	raiz.name = "Masmorra"
	jogo.mundo.add_child(raiz)
	cena3d = Masmorra3D.fazer(str(dentro.id), def, ox, oy)
	jogo.clima.masmorra = true
	# colisão: casas "#" (linhas juntas num retângulo só) + o pé dos objetos grandes
	var C := float(def.get("casa", T))
	var corpo := StaticBody2D.new()
	corpo.collision_layer = Mundo.CAMADA_MAPA
	corpo.collision_mask = 0
	var sol: Array = def.get("solid", [])
	for ty in sol.size():
		var row: String = sol[ty]
		var x0 := -1
		for tx in row.length() + 1:
			var cheio := tx < row.length() and row[tx] == "#"
			if cheio and x0 < 0:
				x0 = tx
			elif not cheio and x0 >= 0:
				_retangulo(corpo, Rect2(ox + x0 * C, oy + ty * C, (tx - x0) * C, C))
				x0 = -1
	for b in def.get("blocks", []):
		_retangulo(corpo, Rect2(ox + float(b[0]), oy + float(b[1]), maxf(4, float(b[2]) - float(b[0])), maxf(4, float(b[3]) - float(b[1]))))
	raiz.add_child(corpo)
	_relogio = Label.new()
	_relogio.add_theme_font_override("font", Nome.fonte(true))
	_relogio.add_theme_font_size_override("font_size", 14)
	_relogio.add_theme_color_override("font_outline_color", Nome.BORDA)
	_relogio.add_theme_constant_override("outline_size", 4)
	jogo.hud.add_child(_relogio)
	barra_chefe = BarraChefe.new(self)
	jogo.hud.add_child(barra_chefe)
	jogo.camera.limites(Rect2(ox, oy, float(def.w) * C, float(def.h) * C))

func _retangulo(corpo: StaticBody2D, r: Rect2) -> void:
	var f := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	f.shape = s
	f.position = r.get_center()
	corpo.add_child(f)

func _abrir_portao(abrir: bool) -> void:   # o portão da sala do chefe (fecha enquanto houver monstro vivo)
	var def: Dictionary = M().masmorras[dentro.id]
	if abrir:
		if _portao:
			_portao.queue_free()
			_portao = null
		if _portao_vis:
			var v := _portao_vis
			_portao_vis = null
			for q in Vista.seguidores:   # o portão desce para dentro do chão
				if is_instance_valid(q[0]) and q[0].get_parent() == v:
					v.create_tween().tween_method(func(a: float): q[2] = a, 0.0, -3.2, 0.9)
			get_tree().create_timer(1.0).timeout.connect(v.queue_free)
			jogo.avisar("Todos os monstros caíram: o portão da sala de ♛ %s abriu!" % Dados.obter("bosses").get("chefes", {}).get(def.chefe, {}).get("nome", ""))
		return
	var C := float(def.get("casa", T))
	var ox := float(dentro.ox)
	var oy := float(dentro.oy)
	_portao = StaticBody2D.new()
	_portao.collision_layer = Mundo.CAMADA_MAPA
	_portao.collision_mask = 0
	_portao_vis = Node2D.new()
	for c in def.get("portao", {}).get("casas", []):
		var r := Rect2(ox + float(c[0]) * C, oy + float(c[1]) * C, C, C)
		_retangulo(_portao, r)
		var dl := Vector2(c[0], c[1])   # portão em pé: vira para o lado da passagem
		var casas: Array = def.portao.casas
		var deitado: bool = casas.any(func(q): return Vector2(q[0], q[1]) == dl + Vector2(1, 0)) or not casas.any(func(q): return Vector2(q[0], q[1]) == dl + Vector2(0, 1))
		var no2 := Node2D.new()
		no2.position = r.get_center()
		_portao_vis.add_child(no2)
		var g3 := Pecas3D.criar("portao_masm")
		if g3:
			g3.scale = Vector3(C / 32.0, 1, 1)
			g3.rotation.y = 0.0 if deitado else PI / 2
			no2.set_meta("g3", g3)
	raiz.add_child(_portao)
	raiz.add_child(_portao_vis)
	for n in _portao_vis.get_children():
		if n.has_meta("g3"):
			Vista.seguir(n, n.get_meta("g3"))

func _mostrar_saida() -> void:
	if _saida or dentro == null:
		return
	var def: Dictionary = M().masmorras[dentro.id]
	var p: Dictionary = def.get("saidaPos", def.chefePos)
	_saida = Node2D.new()
	_saida.position = Vector2(float(dentro.ox) + float(p.x), float(dentro.oy) + float(p.y))
	var nm := Nome.criar("Saída (F)", 12, Color("#bff7ff"))
	_saida.set_meta("alto3d", 2.6)
	_saida.add_child(nm)
	jogo.mundo.objetos.add_child(_saida)
	var pt := Efeito3D.portal(Color("#58d8ff"))
	if pt:
		Vista.seguir(_saida, pt, 1.2)

func _process(_d: float) -> void:
	if dentro == null or _relogio == null:
		return
	var fim := int(dentro.get("fimEm", 0))
	if fim > 0:
		var falta := maxi(0, fim - int(Time.get_unix_time_from_system() * 1000))
		_relogio.text = "%s: %d:%02d" % [M().masmorras[dentro.id].nome, falta / 60000, (falta / 1000) % 60]
	else:
		_relogio.text = M().masmorras[dentro.id].nome
	var tela := jogo.get_viewport_rect().size
	_relogio.reset_size()
	_relogio.position = Vector2(tela.x - 12 - _relogio.size.x, 12 + 30 + (160 if Controles.toque else 172) + 62)

func _desmontar() -> void:
	if raiz:
		raiz.queue_free()
		raiz = null
	if is_instance_valid(cena3d):
		cena3d.queue_free()
	cena3d = null
	Vista.clima_local = null
	Vista.cortar()
	jogo.clima.masmorra = false
	for n in [_relogio, barra_chefe, _saida]:
		if n:
			n.queue_free()
	_relogio = null
	barra_chefe = null
	_portao = null
	_portao_vis = null
	_saida = null
	chefe = {}

func _sair_local(d: Dictionary) -> void:   # o servidor tirou da masmorra (saída, tempo, morte)
	if dentro == null:
		return
	dentro = null
	_desmontar()
	jogo.monstros.trocar_mapa("mundo", jogo.mundo.objetos)
	jogo.camera.limites_mundo()
	if not d.get("morte", false):
		jogo.heroi.por_em(Vector2(float(d.x), float(d.y)))
		jogo.mundo.centro = jogo.heroi.position
		jogo.mundo.atualizar(true)
		if d.get("barco") and jogo.naval.no:   # volta para dentro do barco parado em cima do redemoinho
			jogo.naval._por_dentro(true)
		jogo.mandar_pos(true)

func mapa_rede() -> String:
	return str(dentro.mapa) if dentro is Dictionary else ""

# ---------------------------------------------------------------- o chefe: o que ele faz (aviso no chão; pegou em mim = chefe:acerto)
func _acao(d: Dictionary) -> void:
	if dentro == null:
		return
	var cd: Dictionary = Dados.obter("bosses").get("chefes", {}).get(str(d.chefe), {})
	var i := int(d.get("i", -1))
	var sk: Dictionary = cd.get("basico", {}) if i < 0 else cd.get("habilidades", [])[i]
	var de := Vector2(float(d.bx), float(d.by))
	var alvo := Vector2(float(d.ax), float(d.ay))
	var cor := Color(str(sk.get("cor", cd.get("cor", "#ff5a4a"))))
	if i < 0:
		if sk.get("tipo") == "projetil":   # tiro: voa até onde o alvo estava
			var bola := AvisoChao.new()
			bola.forma = {"k": "bola", "r": 7.0}
			bola.cor = cor
			bola.position = de
			jogo.mundo.objetos.add_child(bola)
			Efeito3D.bola(bola, cor, 0.3)
			var dur := de.distance_to(alvo) / maxf(1.0, float(sk.get("velocidade", 8)) * T)
			bola.create_tween().tween_property(bola, "position", alvo, dur).finished.connect(func():
				bola.queue_free()
				if jogo.heroi.pos().distance_to(alvo) < 26:
					_acerto(str(d.chefe), sk))
		elif str(d.get("alvo")) == jogo.jid:   # corpo a corpo no alvo
			_acerto(str(d.chefe), sk)
		return
	# as habilidades: cada tipo com o seu desenho (chefeHab de src/scenes/Chefes.js); o golpe que pegar em você vira chefe:acerto
	var ch := str(d.chefe)
	var f2 := int(d.get("fase", 1)) >= 2
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("seed", 1))
	var ang := (alvo - de).angle()
	var aviso := float(sk.get("aviso", 900)) / 1000.0
	var sou_alvo := str(d.get("alvo")) == jogo.jid
	if sou_alvo:
		jogo.avisar("%s: %s! %s" % [cd.get("nome", ""), sk.get("nome", ""), sk.get("dica", "")])
	match str(sk.tipo):
		"marcas":
			var n := int(sk.get("nFase2", sk.n)) if f2 and sk.get("nFase2") else int(sk.get("n", 1))
			var av := float(sk.get("avisoFase2", sk.get("aviso", 900))) / 1000.0 if f2 and sk.get("avisoFase2") else aviso
			var g := {"acertou": false}   # círculos sobrepostos: no máximo UM golpe por lançamento
			for k in n:
				var p := alvo + (Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(sk.get("espalha", 3)) * T if k > 0 else Vector2.ZERO)
				_forma({"k": "circulo", "p": p, "r": float(sk.raio) * T}, cor, av, func(F):
					var D = sk.get("depois")
					if D is Dictionary and D.get("tipo") in ["poca", "lentidao"]:
						_zona(ch, F.p, F.r, D, cor)
					elif F.dentro and not g.acertou:
						g.acertou = true
						_acerto(ch, sk))
		"cone":
			_forma({"k": "leque", "p": de, "ang": ang, "meia": float(sk.meia), "len": float(sk.comprimento) * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk))
		"cortes":   # 3 cortes em leque, um depois do outro, mudando de lado
			for k in int(sk.get("n", 3)):
				var a2 := ang + (float(sk.get("abertura", 0.9)) * (1 if k % 2 == 0 else -1) * 0.5 if k > 0 else 0.0)
				get_tree().create_timer(k * float(sk.get("intervalo", 600)) / 1000.0).timeout.connect(func():
					_forma({"k": "leque", "p": de, "ang": a2, "meia": float(sk.meia), "len": float(sk.comprimento) * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk)))
		"cruz":
			for k in int(sk.get("bracos", 4)):
				_forma({"k": "leque", "p": de, "ang": ang + TAU * k / int(sk.get("bracos", 4)), "meia": float(sk.meia), "len": float(sk.comprimento) * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk))
		"nova":
			_forma({"k": "circulo", "p": de, "r": float(sk.raio) * T, "interno": float(sk.get("interno", 0)) * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk))
		"terremoto":   # a arena inteira treme: só não apanha quem está longe do chefe
			_forma({"k": "circulo", "p": de, "r": 7.0 * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk))
		"avalanche":   # uma fileira de pedras rolando do chefe até onde você estava
			for k in int(sk.get("n", 9)):
				var p2 := de + Vector2.from_angle(ang) * (k + 1) * float(sk.get("passo", 2.5)) * T
				get_tree().create_timer(k * float(sk.get("intervalo", 260)) / 1000.0).timeout.connect(func():
					_forma({"k": "circulo", "p": p2, "r": float(sk.raio) * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk)))
		"onda":   # um paredão de água atravessa a arena (a brecha salva)
			_forma({"k": "linha", "p": de, "ang": ang, "len": 18.0 * T, "larg": 2.4 * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk))
		"investida":
			var dest: Vector2 = Vector2(float(d.dest[0]), float(d.dest[1])) if d.get("dest") is Array else de + Vector2.from_angle(ang) * float(sk.comprimento) * T
			_forma({"k": "linha", "p": de, "ang": (dest - de).angle(), "len": de.distance_to(dest), "larg": float(sk.get("largura", 1)) * T}, cor, aviso, func(F): if F.dentro: _acerto(ch, sk))
		"leque":
			var n2 := int(sk.get("nFase2", sk.n)) if f2 and sk.get("nFase2") else int(sk.get("n", 5))
			var ab := float(sk.get("aberturaFase2", sk.abertura)) if f2 and sk.get("aberturaFase2") else float(sk.get("abertura", 0.2))
			for k in n2:
				_tiro(ch, sk, de, ang + (k - (n2 - 1) / 2.0) * ab, float(sk.get("velocidade", 8)), 6.0, cor)
		"projetilLento":
			_tiro(ch, sk, de, ang, float(sk.get("velocidade", 5)), float(sk.get("tamanho", 12)), cor)
		"pesadelo":   # espiral de estrelas saindo do chefe
			var n3 := int(float(sk.get("dura", 5000)) / float(sk.get("cada", 130)))
			for k in n3:
				var a3 := k * 0.45
				get_tree().create_timer(k * float(sk.get("cada", 130)) / 1000.0).timeout.connect(func(): if dentro != null: _tiro(ch, sk, de, a3, float(sk.get("velocidade", 5)), 5.0, cor))
		"ilusoes":   # cópias do chefe que piscam (a verdadeira é firme)
			for q in (d.get("pts", []) as Array).slice(1):
				_ilusao(ch, Vector2(float(q[0]), float(q[1])), float(sk.get("dura", 12000)) / 1000.0)
		"inverter":
			if sou_alvo:
				get_tree().create_timer(float(sk.get("atraso", 700)) / 1000.0).timeout.connect(func():
					Controles.inverte_ate = Time.get_ticks_msec() + int(sk.get("dura", 4000))
					jogo.avisar("Controles invertidos por %d s!" % int(float(sk.get("dura", 4000)) / 1000)))
		"empurrao":
			if sou_alvo:
				_mexer(jogo.heroi.pos() - de, minf(float(sk.get("velocidade", 14)), 10.0) * T, float(sk.get("dura", 450)) / 1000.0)
		"redemoinho":
			_mexer_para(de, float(sk.get("velocidade", 2.2)) * T, float(sk.get("dura", 4000)) / 1000.0)
		"tinta":
			_escurecer(float(sk.get("dura", 5000)) / 1000.0)
		"ajudantes":
			for k in int(sk.get("n", 3)):
				var ar = M().masmorras[dentro.id].get("arena", {})
				var pa := de + Vector2((k - (int(sk.n) - 1) / 2.0) * 2 * T, 1.5 * T)
				if sk.get("qual") == "nuvem" and ar is Dictionary:
					pa = Vector2(float(dentro.ox) + (float(ar.x0) + T if k % 2 == 0 else float(ar.x1) - T), float(dentro.oy) + rng.randf_range(float(ar.y0) + 2 * T, float(ar.y1) - 2 * T))
				_ajudante(ch, sk, pa)

func _forma(F: Dictionary, cor: Color, aviso: float, depois: Callable) -> void:   # aviso no chão (círculo/anel, leque ou linha) e, no fim, se pegou em você
	var a := AvisoChao.new()
	a.forma = F
	a.cor = cor
	a.position = F.p
	a.z_index = -5
	jogo.mundo.objetos.add_child(a)
	var tw := a.create_tween()
	tw.tween_property(a, "enche", 1.0, maxf(0.05, aviso))
	tw.tween_callback(func():
		F.dentro = dentro != null and AvisoChao.pega(F, jogo.heroi.pos())
		depois.call(F)
		_estouro(F, cor)
		a.queue_free())

func _estouro(F: Dictionary, cor: Color) -> void:   # o golpe do chefe caindo, em 3D
	var r := {"tipo": "explosao", "cor": cor.lightened(0.35).to_html(false), "cor2": cor.to_html(false), "raio": 1.0, "peca": "pedra"}
	match str(F.k):
		"circulo": Efeito3D.tocar(r.merged({"raio": clampf(float(F.r) / 32.0, 0.8, 5.0)}, true), F.p, 1.0, 0.6)
		"leque": for k in 3: Efeito3D.tocar(r.merged({"raio": 1.6}, true), F.p + Vector2.from_angle(float(F.ang) + (k - 1) * float(F.meia) * 0.6) * float(F.len) * 0.6, 1.0, 0.5)
		"linha": for k in 5: Efeito3D.tocar(r.merged({"raio": 1.3}, true), F.p + Vector2.from_angle(float(F.ang)) * float(F.len) * (k + 0.5) / 5.0, 1.0, 0.5)

func _zona(ch: String, p: Vector2, r: float, D: Dictionary, cor: Color) -> void:   # poça de lava (dano por segundo) ou zona de lentidão
	var z := AvisoChao.new()
	z.forma = {"k": "circulo", "p": p, "r": r}
	z.cor = cor
	z.enche = 1.0
	z.position = p
	z.z_index = -6
	jogo.mundo.objetos.add_child(z)
	var fim := Time.get_ticks_msec() + int(D.get("dura", 4000))
	var lenta: bool = D.get("tipo") == "lentidao"
	var tk := Timer.new()
	tk.wait_time = 0.5
	z.add_child(tk)
	tk.timeout.connect(func():
		var dentro_z: bool = dentro != null and jogo.heroi.pos().distance_to(p) <= r
		if lenta and not jogo.heroi.montado:
			jogo.heroi.mult = (1.0 - float(D.get("lento", 0.5))) if dentro_z else 1.0
		elif dentro_z and D.get("danoPorSegundo"):
			Rede.pedir("chefe:acerto", {"chefe": ch, "mult": float(D.danoPorSegundo) / 2, "magico": true})
		if Time.get_ticks_msec() >= fim:
			if lenta and not jogo.heroi.montado:
				jogo.heroi.mult = 1.0
			z.queue_free())
	tk.start()

func _tiro(ch: String, sk: Dictionary, de: Vector2, ang: float, vel_tiles: float, raio: float, cor: Color) -> void:   # projétil do chefe (dá para desviar)
	var b := AvisoChao.new()
	b.forma = {"k": "bola", "r": raio}
	b.cor = cor
	b.position = de
	jogo.mundo.objetos.add_child(b)
	Efeito3D.bola(b, cor, raio / 22.0)
	var vel := Vector2.from_angle(ang) * vel_tiles * T
	var vida := {"t": 0.0}
	b.tick = func(dt: float):
		b.position += vel * dt
		vida.t += dt
		if dentro == null or vida.t > 3.5:
			b.queue_free()
		elif jogo.heroi.pos().distance_to(b.position) < raio + 10:
			_acerto(ch, sk)
			b.queue_free()

func _ilusao(ch: String, p: Vector2, dura: float) -> void:   # cópia do chefe: meio transparente e piscando
	var cd: Dictionary = Dados.obter("bosses").get("chefes", {}).get(ch, {})
	if not Boneco.existe(str(cd.get("sprite", ""))):
		return
	var b := Boneco.new()
	b.montar(str(cd.sprite), 1.0, 2.0)
	b.position = p
	b.modulate.a = 0.55
	jogo.mundo.objetos.add_child(b)
	var tw := b.create_tween().set_loops(int(dura / 0.5))
	tw.tween_property(b, "modulate:a", 0.25, 0.25)
	tw.tween_property(b, "modulate:a", 0.6, 0.25)
	get_tree().create_timer(dura).timeout.connect(b.queue_free)

func _ajudante(ch: String, sk: Dictionary, p: Vector2) -> void:   # nuvem (persegue e dá choque), diabrete/bolha (explode ao encostar)
	var A: Dictionary = Dados.obter("bosses").get("ajudantes", {}).get(str(sk.get("qual", "")), {})
	var no := Node2D.new()
	no.position = p
	if Boneco.existe(str(A.get("sprite", ""))):
		var b := Boneco.new()
		b.montar(str(A.sprite), float(A.get("escala", 1)), 2.0)
		no.add_child(b)
	jogo.mundo.objetos.add_child(no)
	var nuvem: bool = sk.get("qual") == "nuvem"
	var est := {"t": 0.0, "choque": 0.8}
	var tk := Timer.new()
	tk.wait_time = 0.05
	no.add_child(tk)
	tk.timeout.connect(func():
		est.t += 0.05
		var h := jogo.heroi.pos()
		var v := h - no.position
		if dentro == null or est.t * 1000 > float(sk.get("dura", 8000)):
			no.queue_free()
			return
		no.position += v.normalized() * minf(v.length(), float(sk.get("velocidade", 1.2)) * T * 0.05)
		if nuvem:
			est.choque -= 0.05
			if est.choque <= 0:
				est.choque = float(sk.get("cada", 1500)) / 1000.0
				if v.length() <= float(sk.get("raio", 2.4)) * T:
					_acerto(ch, sk)
		elif v.length() < 1.0 * T:   # encostou: explode
			_acerto(ch, sk)
			no.queue_free())
	tk.start()

func _mexer(dir: Vector2, vel: float, dura: float) -> void:   # Rajada de Vento: joga você para longe do chefe
	var tw := create_tween()
	var p0 := jogo.heroi.pos()
	var p1 := p0 + dir.normalized() * vel * dura
	tw.tween_method(func(q: Vector2):
		if dentro != null:
			jogo.heroi.velocity = Vector2.ZERO
			jogo.heroi.move_and_collide(q - jogo.heroi.pos()), p0, p1, dura)

func _mexer_para(c: Vector2, vel: float, dura: float) -> void:   # Redemoinho: puxa todo mundo para o meio
	var fim := Time.get_ticks_msec() + int(dura * 1000)
	var tk := Timer.new()
	tk.wait_time = 0.05
	add_child(tk)
	tk.timeout.connect(func():
		if dentro == null or Time.get_ticks_msec() >= fim:
			tk.queue_free()
			return
		var v := c - jogo.heroi.pos()
		if v.length() > 8:
			jogo.heroi.move_and_collide(v.normalized() * vel * 0.05))
	tk.start()

func _escurecer(dura: float) -> void:   # Nuvem de Tinta: a tela escurece
	var cv := CanvasLayer.new()
	cv.layer = 35
	var r := ColorRect.new()
	r.color = Color(0.01, 0.02, 0.05, 0.0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(r)
	jogo.add_child(cv)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.8, 0.4)
	tw.tween_interval(maxf(0.1, dura - 0.8))
	tw.tween_property(r, "color:a", 0.0, 0.4)
	tw.tween_callback(cv.queue_free)

func _acerto(ch: String, sk: Dictionary) -> void:
	if not sk.get("dano") or jogo.combate.morto:
		return
	Rede.pedir("chefe:acerto", {"chefe": ch, "mult": float(sk.dano), "magico": sk.get("magico", false)})

class AvisoChao extends Node2D:   # o aviso no chão enchendo (círculo/anel, leque, linha) ou a bola do tiro
	var forma := {"k": "circulo", "r": 40.0}
	var raio := 40.0
	var cor := Color.RED
	var cheio := false
	var tick := Callable()
	var enche := 0.0:
		set(v):
			enche = v
			queue_redraw()
	func _process(d: float) -> void:
		if tick.is_valid():
			tick.call(d)
	static func pega(F: Dictionary, h: Vector2) -> bool:   # o ponto está dentro da forma?
		var v: Vector2 = h - F.p
		match str(F.k):
			"circulo":
				return v.length() <= float(F.r) and v.length() >= float(F.get("interno", 0))
			"leque":
				return v.length() <= float(F.len) and absf(angle_difference(float(F.ang), v.angle())) <= float(F.meia)
			"linha":
				var u := Vector2.from_angle(float(F.ang))
				var t := v.dot(u)
				return t >= 0 and t <= float(F.len) and absf(v.cross(u)) <= float(F.larg) / 2
		return false
	func _draw() -> void:
		var c1 := Color(cor.r, cor.g, cor.b, 0.16)
		var c2 := Color(cor.r, cor.g, cor.b, 0.34)
		var c3 := Color(cor.r, cor.g, cor.b, 0.9)
		match str(forma.k):
			"bola":
				draw_circle(Vector2.ZERO, float(forma.r), cor)
				draw_arc(Vector2.ZERO, float(forma.r), 0, TAU, 16, Color.WHITE, 1.5)
			"circulo":
				var r := float(forma.r)
				draw_circle(Vector2.ZERO, r, c1)
				draw_circle(Vector2.ZERO, r * enche, c2)
				if forma.get("interno"):
					draw_circle(Vector2.ZERO, float(forma.interno), Color(0.3, 1, 0.5, 0.25))
				draw_arc(Vector2.ZERO, r, 0, TAU, 48, c3, 2.0, true)
			"leque":
				var pts := PackedVector2Array([Vector2.ZERO])
				var pts2 := PackedVector2Array([Vector2.ZERO])
				for k in 25:
					var a := float(forma.ang) - float(forma.meia) + 2 * float(forma.meia) * k / 24.0
					pts.append(Vector2.from_angle(a) * float(forma.len))
					pts2.append(Vector2.from_angle(a) * float(forma.len) * enche)
				draw_colored_polygon(pts, c1)
				draw_colored_polygon(pts2, c2)
				draw_polyline(pts + PackedVector2Array([Vector2.ZERO]), c3, 2.0, true)
			"linha":
				var u := Vector2.from_angle(float(forma.ang))
				var n := u.orthogonal() * float(forma.larg) / 2
				var L := float(forma.len)
				draw_colored_polygon(PackedVector2Array([n, u * L + n, u * L - n, -n]), c1)
				draw_colored_polygon(PackedVector2Array([n, u * L * enche + n, u * L * enche - n, -n]), c2)
				draw_polyline(PackedVector2Array([n, u * L + n, u * L - n, -n, n]), c3, 2.0, true)

class BarraChefe extends Control:   # a vida do chefe no alto da tela
	var Mc: MasmorrasCliente
	func _init(m: MasmorrasCliente) -> void:
		Mc = m
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		var tela := get_viewport_rect().size
		size = Vector2(minf(420, tela.x - 640), 34)
		position = Vector2((tela.x - size.x) / 2, 14)
		visible = Mc.chefe.get("agg", false) and Mc.chefe.get("vivo", true)
	func _draw() -> void:
		var c := Mc.chefe
		var cd: Dictionary = Dados.obter("bosses").get("chefes", {}).get(str(c.get("chefe", "")), {})
		var f := Nome.fonte(true)
		var t := "♛ %s — %s%s" % [cd.get("nome", "Chefe"), cd.get("titulo", ""), "  (fase 2)" if int(c.get("fase", 1)) >= 2 else ""]
		draw_string_outline(f, Vector2(0, 12), t, HORIZONTAL_ALIGNMENT_LEFT, size.x, 12, 4, Tema.BORDA)
		draw_string(f, Vector2(0, 12), t, HORIZONTAL_ALIGNMENT_LEFT, size.x, 12, Color(str(cd.get("cor", "#ffd27a"))))
		var r := Rect2(0, 18, size.x, 12)
		draw_rect(r, Tema.BORDA)
		draw_rect(r.grow(-2), Color8(0x2a, 0x10, 0x10))
		var p := clampf(float(c.get("hp", 1)) / maxf(1, float(c.get("max", 1))), 0, 1)
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * p, r.size.y - 4)), Color8(0xd0, 0x3a, 0x3a))
