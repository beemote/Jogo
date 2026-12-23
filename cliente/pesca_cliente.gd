extends Node2D
class_name PescaCliente
# PESCA NO JOGO (spotVisuals / startFishing / minijogo do OpenWorldScene do HTML): os cardumes vivos que o servidor manda ("spots:estado":
# ondas + cardume animados, mais apagados quando FECHADOS), a dica "Pescar (F)" perto de um cardume aberto com a vara equipada (ou "Jogar
# ração (F)" no fechado com Ração na mochila), o arremesso (vara na mão, linha e boia), a mordida ("!" depois de 2–7 s) e o MINIJOGO com a
# vida do peixe (acertar o verde tira o dano da vara; o vermelho do meio, o dobro; errar não tira nada; tempo limite). Quem sorteia o
# peixe e põe na mochila é o servidor (pesca:lancar → pesca:fisgar / pesca:perder).

signal mensagem(t: String)

const T := 32.0
var jogo: Jogo
var spots := {}          # id → { x, y, fase, ate }
var _vis := {}           # id → { no, sig }
var pescando := {}       # { sp, tx, ty, t0, bite, roll, vara, boia, mordida_t, escapa_t }
var jogo_ui: Control     # o minijogo (null = fechado)
var _linha: Line2D
var _vara: Sprite2D
var _boia: AnimatedSprite2D
var _vis_t := 0.0
static var _folhas := {}

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(func(t, d):
		if t == "spots:estado":
			if d.get("tudo"):
				spots = {}
			for id in d.get("s", {}):
				spots[id] = d.s[id]
			_desenhar(true))

static func FI() -> Dictionary:
	return Dados.tabelas.get("fishing", {})

# quadros de uma folha de efeito (assets_catalog.effects: fw × fh em fila), de "de" até de+n
static func folha(id: String, n := -1, fps := 8.0, loop := true, de := 0) -> SpriteFrames:
	var k := "%s|%d|%d|%s|%d" % [id, n, roundi(fps), loop, de]
	if _folhas.has(k):
		return _folhas[k]
	var e = Dados.obter("assets_catalog").get("effects", {}).get(id)
	var sf: SpriteFrames = null
	if e is Dictionary and ResourceLoader.exists("res://" + str(e.image)):
		var tex: Texture2D = load("res://" + str(e.image))
		sf = SpriteFrames.new()
		sf.set_animation_speed("default", fps)
		sf.set_animation_loop("default", loop)
		var total := int(e.get("frames", 1))
		for i in range(de, mini(total, de + (n if n > 0 else total))):
			var a := AtlasTexture.new()
			a.atlas = tex
			a.region = Rect2(i * float(e.fw), 0, float(e.fw), float(e.fh))
			sf.add_frame("default", a)
	_folhas[k] = sf
	return sf

# os cardumes que existem agora (sem os sumidos), com a posição e a fase do servidor
func lista() -> Array:
	var out := []
	for sp in FI().get("spots", []):
		var s = spots.get(sp.id)
		if s is Dictionary and s.get("fase") != "sumido":
			var x: Dictionary = sp.duplicate()
			x.x = s.x
			x.y = s.y
			x.fase = s.fase
			x.ate = s.get("ate", 0)
			out.append(x)
	return out

func spot_em(p: Vector2, fase = "aberto") -> Variant:   # spotAt do HTML
	for sp in lista():
		if (fase == null or sp.fase == fase) and Vector2(float(sp.x) * T, float(sp.y) * T).distance_to(p) < (float(sp.get("radius", 6)) + 3) * T:
			return sp
	return null

# a dica: { role: "pesca", acao: "pescar" | "racao", sp } ou null
func perto() -> Variant:
	if jogo.sala != null or not pescando.is_empty():
		return null
	var p := jogo.heroi.pos()
	var vara = jogo.itens.get("equipment", {}).get("vara")
	var racao := str(FI().get("ciclo", {}).get("racao", "ITM_RACAO_PEIXE_v01"))
	var fz = spot_em(p, "fechado")
	if fz != null and FI().get("ciclo", {}).get("racaoNoF") != false and Regras.contar(jogo.itens.get("inventory", []), racao) > 0:
		return {"role": "pesca", "acao": "racao", "sp": fz}
	var sp = spot_em(p)
	if sp != null and vara:
		return {"role": "pesca", "acao": "pescar", "sp": sp}
	return null

func dica(a: Dictionary) -> String:
	return "Jogar ração (F)" if a.acao == "racao" else "Pescar (F)"

func usar(a: Dictionary) -> void:
	if a.acao == "racao":
		if a.sp.get("env") == "Mar" and not jogo.naval.dentro and jogo.naval.a_bordo == null:   # dono 30/10 (8.426): a pé a ração era gasta à toa
			mensagem.emit("No mar só se pesca de barco: suba no barco e jogue a ração de lá (a pé, pesque nos lagos e rios).")
			return
		var x := await Rede.pedir("spot:racao", {"spot": a.sp.id})
		mensagem.emit(str(x.erro) if x.has("erro") else "Ração jogada! O cardume de %s subiu: qualquer um pesca aqui por %d min." % [a.sp.name, int(FI().get("ciclo", {}).get("abertoMin", 30))])
		return
	lancar()

# ---------------------------------------------------------------- arremesso
func lancar() -> void:
	if not pescando.is_empty():
		return
	var D: Dictionary = Dados.tabelas
	var vara = jogo.itens.get("equipment", {}).get("vara")
	var rod: Dictionary = D.items.items.get(vara, {}) if vara else {}
	if rod.is_empty():
		mensagem.emit("Equipe uma vara de pesca.")
		return
	var lv := int(jogo.itens.get("professions", {}).get("pesca", {}).get("level", 1)) if jogo.itens.get("professions") is Dictionary else 1
	var p := jogo.heroi.pos()
	var sp = spot_em(p)
	if sp == null:
		var fz = spot_em(p, "fechado")
		mensagem.emit("%s está FECHADO: tenha Ração para Peixe na mochila (vende no Pescador do porto) e aperte F aqui para jogar e abrir por %d min." % [fz.name, int(FI().get("ciclo", {}).get("abertoMin", 30))] if fz != null else "Não há cardume aqui. Procure um spot de pesca (ondas com sombras de peixe na água).")
		return
	if sp.get("env") == "Mar" and not jogo.naval.dentro and jogo.naval.a_bordo == null:   # no mar, só de barco (o servidor confere)
		mensagem.emit("No mar só se pesca de barco. A pé, pesque nos lagos e rios.")
		return
	var falta := Coleta.ferr_falta(D.resources, D.items.items, vara, sp.get("minFishing", 1))
	if falta != "":
		mensagem.emit(falta)
		return
	if lv < int(sp.get("minFishing", 1)):
		mensagem.emit("Este spot pede Pesca nível %d (você tem %d)." % [int(sp.minFishing), lv])
		return
	var tx := float(sp.x) * T + randf_range(-9, 9)
	var ty := float(sp.y) * T + randf_range(-5, 5)
	var d := Vector2(tx, ty) - jogo.heroi.pos()
	jogo.heroi.boneco.dir = Boneco.dir_de(d.x, d.y)
	jogo.heroi.boneco.tocar("attack")
	pescando = {"sp": sp, "tx": tx, "ty": ty, "t0": Time.get_ticks_msec(), "bite": false, "roll": null, "vara": vara, "mordida_t": Time.get_ticks_msec() + int(randf_range(2200, 7200)), "de": jogo.heroi.pos()}
	_montar_linha(rod)
	mensagem.emit("Linha lançada em %s… quando a boia afundar, aperte F." % sp.name)
	var f0 := pescando
	var x := await Rede.pedir("pesca:lancar", {"spot": sp.id})
	if pescando != f0:
		return
	if x.has("erro"):
		mensagem.emit(str(x.erro))
		parar(false)
		return
	for fish in FI().get("fish", []):
		if fish.id == x.peixe:
			pescando.roll = {"fish": fish, "kg": x.kg, "lv": int(x.lv), "value": x.value}

func _montar_linha(rod: Dictionary) -> void:
	var V: Dictionary = FI().get("visual", {})
	_linha = Line2D.new()
	_linha.width = 1.0
	_linha.default_color = Color(0.118, 0.118, 0.176, 0.85)
	_linha.z_index = 30
	jogo.mundo.objetos.add_child(_linha)
	_boia = AnimatedSprite2D.new()
	_boia.sprite_frames = folha(str(V.get("boia", "")), 8, 6, true, 0)
	_boia.offset = Vector2(0, -2)
	_boia.z_index = 29
	if _boia.sprite_frames:
		_boia.play()
	jogo.mundo.objetos.add_child(_boia)
	var tex_vara = folha(str(rod.get("naMao", "")), 1, 1, false)
	if tex_vara:
		_vara = Sprite2D.new()
		_vara.texture = tex_vara.get_frame_texture("default", 0)
		_vara.offset = Vector2(-27 + 16, -26 + 16)
		_vara.z_index = 31
		jogo.mundo.objetos.add_child(_vara)

func _mao() -> Vector2:   # de onde sai a vara (rodHand do HTML)
	var o: Array = {"left": [-7, -14], "right": [7, -14], "up": [6, -18], "down": [-7, -12]}.get(jogo.heroi.boneco.dir, [0, -14])
	return jogo.heroi.pos() + Vector2(o[0], o[1])

func _process(d: float) -> void:
	_vis_t += d
	if _vis_t > 1.0:
		_vis_t = 0.0
		_desenhar()
	if pescando.is_empty():
		return
	if jogo.heroi.pos().distance_to(pescando.de) > 12 or jogo.combate.morto:   # andou: a linha volta
		parar(false)
		return
	var agora := Time.get_ticks_msec()
	# a linha: ponta da vara → boia (no arremesso a boia voa num arco por 550 ms)
	var h := _mao()
	var alvo := Vector2(pescando.tx, pescando.ty)
	var mira := Vector2((h.x + alvo.x) / 2, minf(h.y, alvo.y) - 34)
	var ang := (mira - h).angle()
	var ponta := h + Vector2(cos(ang), sin(ang)) * 34
	var u := clampf((agora - int(pescando.t0)) / 550.0, 0, 1)
	var b := ponta.lerp(alvo, u) - Vector2(0, sin(u * PI) * 50)
	if is_instance_valid(_vara):
		_vara.position = h
		_vara.rotation = ang - atan2(-25, -25)
	if is_instance_valid(_boia):
		_boia.position = b
	if is_instance_valid(_linha):
		var meio := Vector2((ponta.x + b.x) / 2, maxf(ponta.y, b.y) + (0 if u < 1 else 12))
		var pts := PackedVector2Array()
		for k in 11:
			var t := k / 10.0
			pts.append((1 - t) * (1 - t) * ponta + 2 * (1 - t) * t * meio + t * t * (b - Vector2(0, 4)))
		_linha.points = pts
	if jogo_ui != null:
		return
	if not pescando.bite and agora >= int(pescando.mordida_t):
		if jogo.online and pescando.roll == null:
			pescando.mordida_t = agora + 400   # o peixe do servidor ainda não chegou
			return
		pescando.bite = true
		pescando.escapa_t = agora + 4000
		var V: Dictionary = FI().get("visual", {})
		if is_instance_valid(_boia):
			var sf := folha(str(V.get("boia", "")), 4, 7, true, 8)
			if sf:
				_boia.sprite_frames = sf
				_boia.play()
		TextoFlutuante.mostrar(jogo.mundo.objetos, alvo - Vector2(0, 22), "!", Color("#ffd24a"), 24)
	elif pescando.bite and agora >= int(pescando.get("escapa_t", agora + 1)):
		mensagem.emit("O peixe escapou…")
		parar(false)

# F durante a pesca: cedo demais perde; com a mordida abre o minijogo; no minijogo é o golpe
func puxar() -> void:
	if pescando.is_empty():
		return
	if jogo_ui != null:
		jogo_ui.golpe()
		return
	if not pescando.bite:
		mensagem.emit("Puxou cedo demais!")
		parar(false)
		return
	_abrir_minijogo(pescando.roll)

func _abrir_minijogo(roll: Dictionary) -> void:
	var D: Dictionary = Dados.tabelas
	var MG: Dictionary = FI().get("minigame", {})
	var cfg: Dictionary = MG.get("byRarity", {}).get(roll.fish.rarity, {"zone": 0.24, "speed": 1, "time": 20})
	var rod: Dictionary = D.items.items.get(pescando.vara, {})
	var lv := int(jogo.itens.get("professions", {}).get("pesca", {}).get("level", 1)) if jogo.itens.get("professions") is Dictionary else 1
	var dano := float(rod.get("damage", 10)) / Coleta.ferr_lenta(D.resources, D.items.items, pescando.vara, lv)
	var hp := roundi(float(MG.get("hpBase", 55)) * pow(float(MG.get("hpGrowth", 1.05)), int(roll.lv) - 1) * float(MG.get("rarityHp", {}).get(roll.fish.rarity, 1)))
	var camada := CanvasLayer.new()
	camada.layer = 55
	add_child(camada)
	jogo_ui = Minijogo.new(self, roll, cfg, MG, dano, hp, "%s (%s) — Nv %d · %s (dano %d)" % [roll.fish.name, roll.fish.rarity, int(roll.lv), rod.get("name", "Vara"), roundi(dano)])
	camada.add_child(jogo_ui)
	mensagem.emit("%s fisgado! Tire os %d de vida dele em %d s (F ou toque no verde; centro vermelho = dano ×%d)." % [roll.fish.name, hp, int(cfg.time), int(MG.get("crit", {}).get("mult", 2))])

func ganhou() -> void:
	var f0 := pescando
	f0.ganhou = true
	var x := await Rede.pedir("pesca:fisgar", {})
	if x.has("erro"):
		mensagem.emit(str(x.erro))
	elif x.get("material"):
		mensagem.emit("Pescou %s (%s) — material de comida. Cozinhe na Fogueira da cidade." % [x.nome, x.raridade])
	else:
		mensagem.emit("Pescou %s (%s) — %s kg, vale %d ouro." % [x.nome, x.raridade, str(x.kg), int(x.value)])
	if not x.has("erro"):
		TextoFlutuante.mostrar(jogo.mundo.objetos, jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 10), "💦 +1 %s" % x.nome, Color("#b9f5cf"))
	if pescando == f0:
		parar(true)

func parar(ganho: bool) -> void:
	if not pescando.is_empty() and pescando.get("roll") != null and not ganho and not pescando.get("ganhou"):
		Rede.pedir("pesca:perder")   # o peixe escapou: o servidor esquece o sorteio
	pescando = {}
	for n in [_linha, _boia, _vara]:
		if is_instance_valid(n):
			n.queue_free()
	if jogo_ui != null:
		jogo_ui.get_parent().queue_free()
		jogo_ui = null
	if jogo.heroi.boneco.anim.begins_with("attack"):
		jogo.heroi.boneco.tocar("idle")

# ---------------------------------------------------------------- os cardumes perto (ondas + cardume)
func _desenhar(forcar := false) -> void:
	if jogo.mundo == null:
		return
	var V: Dictionary = FI().get("visual", {})
	var p := jogo.heroi.pos()
	var perto_ids := {}
	for sp in lista():
		var c := Vector2(float(sp.x) * T, float(sp.y) * T)
		if c.distance_to(p) > 40 * T:
			continue
		perto_ids[sp.id] = true
		var sig := "%s,%s,%s" % [sp.x, sp.y, sp.fase]
		var o = _vis.get(sp.id)
		if o != null and (o.sig != sig or forcar):
			o.no.queue_free()
			_vis.erase(sp.id)
			o = null
		if o == null:
			var aberto: bool = sp.fase == "aberto"
			var sc := float(V.get("escalaRio", 0.7)) if sp.get("env") == "Rio" else 1.0
			var no := Node2D.new()
			no.position = c
			no.z_index = -90   # por cima da água e do chão, embaixo dos personagens
			var alfa := 1.0 if aberto else float(V.get("fechadoAlpha", 0.75))
			if aberto or V.get("cardumeFechado") != false:
				var a := AnimatedSprite2D.new()
				a.sprite_frames = folha(str(V.get("cardume", "")), 16, 9 if aberto else 6)
				a.scale = Vector2.ONE * 1.3 * sc
				a.modulate.a = alfa
				if a.sprite_frames:
					a.play()
					a.frame = randi() % 16
				no.add_child(a)
			var w := AnimatedSprite2D.new()
			w.sprite_frames = folha(str(V.get("ondas", "")), 12, 10 if aberto else 7)
			w.scale = Vector2.ONE * 1.9 * sc
			w.modulate.a = alfa
			if w.sprite_frames:
				w.play()
				w.frame = randi() % 12
			no.add_child(w)
			jogo.mundo.add_child(no)
			_vis[sp.id] = {"no": no, "sig": sig}
	for id in _vis.keys():
		if not perto_ids.has(id):
			_vis[id].no.queue_free()
			_vis.erase(id)

# ---------------------------------------------------------------- o minijogo (painel fixo na tela)
class Minijogo extends Control:
	var pesca: PescaCliente
	var roll: Dictionary
	var cfg: Dictionary
	var MG: Dictionary
	var dano := 10.0
	var hp := 1
	var mx := 1
	var pos := 0.0
	var dir := 1.0
	var zona := {"x": 0.0, "w": 0.25}
	var passou := 0.0
	var brilho := 0.0
	var esperando := false
	var titulo := ""
	var pops := []   # [texto, cor, x, vida]
	func _init(p: PescaCliente, r: Dictionary, c: Dictionary, m: Dictionary, d: float, h: int, t: String) -> void:
		pesca = p
		roll = r
		cfg = c
		MG = m
		dano = d
		hp = h
		mx = h
		titulo = t
		pos = randf()
		dir = -1.0 if randf() < 0.5 else 1.0
		_nova_rodada()
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_ajustar()
		get_viewport().size_changed.connect(_ajustar)
	func _ajustar() -> void:
		var tela := get_viewport_rect().size
		size = Vector2(minf(560 * 1.6, tela.x - 40), 168 * 1.6)
		position = Vector2((tela.x - size.x) / 2, minf(tela.y - size.y - 20, tela.y / 2 + 30))
	func _nova_rodada() -> void:
		zona = {"x": randf() * (1 - float(cfg.zone)), "w": float(cfg.zone)}
	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			golpe()
			accept_event()
	func golpe() -> void:
		if esperando:
			return
		var cw: float = zona.w * float(MG.get("crit", {}).get("width", 0.3))
		var cx: float = zona.x + (zona.w - cw) / 2
		if pos >= zona.x and pos <= zona.x + zona.w:
			var crit := pos >= cx and pos <= cx + cw
			var d := roundi(dano * (float(MG.get("crit", {}).get("mult", 2)) if crit else 1.0))
			hp = maxi(0, hp - d)
			brilho = 0.2
			pops.append(["CRÍTICO -%d" % d if crit else "-%d" % d, Color("#ff6b5a") if crit else Color("#ffe38a"), pos, 0.8])
			if hp <= 0:
				esperando = true
				pesca.ganhou()
				return
		else:
			pops.append(["errou", Color("#ff9b8a"), pos, 0.8])
		_nova_rodada()
	func _process(d: float) -> void:
		pos += dir * float(cfg.speed) * d
		if pos > 1:
			pos = 1
			dir = -1
		if pos < 0:
			pos = 0
			dir = 1
		passou += d
		brilho -= d
		for p in pops:
			p[3] -= d
		pops = pops.filter(func(p): return p[3] > 0)
		if not esperando and passou > float(cfg.time):
			pesca.mensagem.emit("O tempo acabou — %s escapou com %d de vida." % [roll.fish.name, hp])
			pesca.parar(false)
			return
		queue_redraw()
	func _draw() -> void:
		var e := size.x / 560.0
		var f := Nome.fonte(true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.063, 0.094, 0.149, 0.93))
		draw_rect(Rect2(Vector2.ZERO, size), Color("#ffd97a"), false, 2)
		var pad := 20 * e
		var bw := size.x - pad * 2
		draw_string(f, Vector2(0, 22 * e), titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(15 * e), Color("#fff4c9"))
		var hy := 30 * e   # vida do peixe
		draw_rect(Rect2(pad, hy, bw, 16 * e), Color("#2a1414"))
		draw_rect(Rect2(pad, hy, bw * float(hp) / mx, 16 * e), Color("#d64a3a"))
		draw_string(f, Vector2(0, hy + 13 * e), "Vida %d / %d" % [hp, mx], HORIZONTAL_ALIGNMENT_CENTER, size.x, int(12 * e), Color.WHITE)
		var ry := 58 * e   # barra: verde com o vermelho no meio e o cursor amarelo
		var rh := 40 * e
		var cw: float = zona.w * float(MG.get("crit", {}).get("width", 0.3))
		var cx: float = zona.x + (zona.w - cw) / 2
		draw_rect(Rect2(pad, ry, bw, rh), Color("#1b2738"))
		draw_rect(Rect2(pad + zona.x * bw, ry, zona.w * bw, rh), Color.WHITE if brilho > 0 else Color("#2fae5f"))
		draw_rect(Rect2(pad + cx * bw, ry + 8 * e, cw * bw, rh - 16 * e), Color("#d63a2e"))
		draw_rect(Rect2(pad + pos * bw - 5 * e, ry - 8 * e, 10 * e, rh + 16 * e), Color("#ffd24a"))
		var ty := size.y - 44 * e   # tempo
		var resta := maxf(0, 1 - passou / float(cfg.time))
		draw_rect(Rect2(pad, ty, bw, 14 * e), Color("#142233"))
		draw_rect(Rect2(pad, ty, bw * resta, 14 * e), Color("#e2a52a"))
		draw_string(f, Vector2(0, ty + 12 * e), "%.1f s" % maxf(0, float(cfg.time) - passou), HORIZONTAL_ALIGNMENT_CENTER, size.x, int(11 * e), Color("#2a1a05") if resta > 0.15 else Color.WHITE)
		draw_string(f, Vector2(0, size.y - 10 * e), "F ou toque: acerte o verde — o centro VERMELHO dá dano extra", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(12 * e), Color("#ffd97a"))
		for p in pops:
			draw_string(f, Vector2(pad + p[2] * bw - 60 * e, 50 * e - (0.8 - p[3]) * 30 * e), p[0], HORIZONTAL_ALIGNMENT_CENTER, 120 * e, int(18 * e), Color(p[1], minf(1, p[3] * 2)))
