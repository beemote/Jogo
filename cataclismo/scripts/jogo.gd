extends Node2D
## Cataclismo Arcano — duelo PvP de magos com magias gigantes e surreais
## que racham, sugam, derretem e viram o mundo de cabeça para baixo.

const ESC := 2.0                 # 1 pixel de terreno = 2 pixels de tela
const TELA := Vector2(1600, 900)
const G := 520.0
const VITORIAS := 3
const MAGIAS := [
	{"nome": "Meteoro Colossal", "custo": 70, "cor": Color(1.0, 0.55, 0.15)},
	{"nome": "Buraco Negro", "custo": 80, "cor": Color(0.7, 0.35, 1.0)},
	{"nome": "Tsunami de Lava", "custo": 60, "cor": Color(1.0, 0.32, 0.05)},
	{"nome": "Raio Rachador", "custo": 50, "cor": Color(0.6, 0.92, 1.0)},
	{"nome": "Chuva de Bigornas", "custo": 55, "cor": Color(0.8, 0.82, 0.88)},
	{"nome": "Gravidade Invertida", "custo": 65, "cor": Color(0.35, 1.0, 0.6)},
]
const TEMPO_CONJURAR := 0.55

var ter: Terreno
var magos: Array = []
var ents: Array = []
var parts: Array = []        # [pos, vel, vida, vida_max, cor, tamanho, gravidade, arrasto]
var textos: Array = []       # [pos, texto, vida, cor]
var tremor := 0.0
var clarao := 0.0
var clarao_cor := Color.WHITE
var grav_global_t := 0.0
var estado := "menu"         # menu | luta | fim_rodada | fim_partida
var modo_cpu := false
var placar := [0, 0]
var rodada := 1
var fim_t := 0.0
var msg := ""
var msg_t := 0.0
var tempo := 0.0
var demo_t := 0.0
var teste_imortal := false   # usado pelo teste de fotos
var teste_sem_bot := false
var hud: Control
var fonte: Font
var estrelas: Array = []
var montanhas: Array = []
var rng := RandomNumberGenerator.new()
var _dt := 0.016


func _ready() -> void:
	rng.randomize()
	_criar_controles()
	var camada := CanvasLayer.new()
	add_child(camada)
	hud = Control.new()
	hud.size = TELA
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(hud)
	hud.draw.connect(_desenhar_hud)
	fonte = ThemeDB.fallback_font
	_gerar_fundo()
	ter = Terreno.new()
	ter.bloqueio = _pixel_em_mago
	_nova_rodada()


# ---------------------------------------------------------------- controles

func _criar_controles() -> void:
	var teclas := [
		{"esq": [KEY_A], "dir": [KEY_D], "pula": [KEY_W, KEY_SPACE], "faisca": [KEY_F],
			"magia": [KEY_G], "ant": [KEY_Q], "prox": [KEY_E]},
		{"esq": [KEY_LEFT], "dir": [KEY_RIGHT], "pula": [KEY_UP], "faisca": [KEY_K, KEY_KP_1],
			"magia": [KEY_L, KEY_KP_2], "ant": [KEY_O, KEY_KP_4], "prox": [KEY_P, KEY_KP_5]},
	]
	var botoes := {"esq": JOY_BUTTON_DPAD_LEFT, "dir": JOY_BUTTON_DPAD_RIGHT, "pula": JOY_BUTTON_A,
		"faisca": JOY_BUTTON_X, "magia": JOY_BUTTON_B, "ant": JOY_BUTTON_LEFT_SHOULDER,
		"prox": JOY_BUTTON_RIGHT_SHOULDER}
	for i in 2:
		for acao in teclas[i]:
			var nome := "p%d_%s" % [i, acao]
			if InputMap.has_action(nome):
				continue
			InputMap.add_action(nome, 0.3)
			for k in teclas[i][acao]:
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				InputMap.action_add_event(nome, ev)
			var jb := InputEventJoypadButton.new()
			jb.device = i
			jb.button_index = botoes[acao]
			InputMap.action_add_event(nome, jb)
			if acao == "esq" or acao == "dir":
				var ax := InputEventJoypadMotion.new()
				ax.device = i
				ax.axis = JOY_AXIS_LEFT_X
				ax.axis_value = -1.0 if acao == "esq" else 1.0
				InputMap.action_add_event(nome, ax)


func _unhandled_input(ev: InputEvent) -> void:
	var tecla := -1
	if ev is InputEventKey and ev.pressed and not ev.echo:
		tecla = ev.physical_keycode
	elif ev is InputEventJoypadButton and ev.pressed:
		tecla = 1000 + ev.button_index
	if tecla < 0:
		return
	match estado:
		"menu":
			if tecla == KEY_1 or tecla == KEY_KP_1 or tecla == KEY_ENTER or tecla == 1000 + JOY_BUTTON_START:
				iniciar(false)
			elif tecla == KEY_2 or tecla == KEY_KP_2 or tecla == 1000 + JOY_BUTTON_BACK:
				iniciar(true)
		"fim_partida":
			if tecla == KEY_R or tecla == KEY_ENTER or tecla == 1000 + JOY_BUTTON_START:
				iniciar(modo_cpu)
			elif tecla == KEY_ESCAPE or tecla == 1000 + JOY_BUTTON_BACK:
				voltar_menu()
		_:
			if tecla == KEY_ESCAPE:
				voltar_menu()


func _ler(i: int) -> Dictionary:
	if estado == "menu" or (i == 1 and modo_cpu):
		return _bot(i)
	var p := "p%d_" % i
	return {
		"esq": Input.get_action_strength(p + "esq"),
		"dir": Input.get_action_strength(p + "dir"),
		"pula": Input.is_action_just_pressed(p + "pula"),
		"faisca": Input.is_action_pressed(p + "faisca"),
		"magia": Input.is_action_just_pressed(p + "magia"),
		"ant": Input.is_action_just_pressed(p + "ant"),
		"prox": Input.is_action_just_pressed(p + "prox"),
	}


# ---------------------------------------------------------------- partida

func iniciar(cpu: bool) -> void:
	modo_cpu = cpu
	placar = [0, 0]
	rodada = 1
	_nova_rodada()
	estado = "luta"
	anunciar("RODADA 1 — LUTEM!")


func voltar_menu() -> void:
	estado = "menu"
	_nova_rodada()


func _nova_rodada() -> void:
	ter.gerar(rng.randi())
	ents.clear()
	parts.clear()
	textos.clear()
	grav_global_t = 0.0
	demo_t = 0.0
	magos = [_novo_mago(0, 110), _novo_mago(1, Terreno.L - 110)]


func _novo_mago(i: int, x: int) -> Dictionary:
	var y := ter.superficie(x)
	if y > Terreno.A:
		y = Terreno.A - 60
	return {
		"i": i, "p": Vector2(x, y - 9), "v": Vector2.ZERO, "hp": 100.0, "mana": 100.0,
		"mag": 0 if i == 0 else 1, "face": 1.0 if i == 0 else -1.0, "chao": false,
		"grav": 1.0, "grav_t": 0.0, "cd": 0.0, "conj": -1, "conj_t": 0.0, "inv": 0.0,
		"vivo": true, "nome": "Mago Violeta" if i == 0 else "Maga Âmbar",
		"cor": Color(0.58, 0.32, 1.0) if i == 0 else Color(1.0, 0.62, 0.12),
		"bot_t": randf_range(0.8, 1.6), "bot_x": float(x), "bot_preso": 0.0,
	}


func anunciar(t: String, dur := 2.2) -> void:
	msg = t
	msg_t = dur


func _checar_fim() -> void:
	var v0: bool = magos[0].vivo
	var v1: bool = magos[1].vivo
	if v0 and v1:
		return
	if v0:
		placar[0] += 1
		anunciar(magos[0].nome.to_upper() + " VENCE A RODADA!", 3.0)
	elif v1:
		placar[1] += 1
		anunciar(magos[1].nome.to_upper() + " VENCE A RODADA!", 3.0)
	else:
		anunciar("EMPATE CATACLÍSMICO!", 3.0)
	estado = "fim_rodada"
	fim_t = 3.2


# ---------------------------------------------------------------- laço

func _physics_process(dt: float) -> void:
	_dt = dt
	tempo += dt
	tremor = maxf(0.0, tremor - 28.0 * dt)
	clarao = maxf(0.0, clarao - 2.2 * dt)
	msg_t -= dt
	if grav_global_t > 0.0:
		grav_global_t -= dt
	for i in 2:
		_atualizar_mago(i, dt)
	_atualizar_ents(dt)
	var atr := []
	for e in ents:
		if e.t == "buraco":
			atr.append([e.p, 2600.0])
	ter.atualizar_detritos(dt, -1.0 if grav_global_t > 0.0 else 1.0, atr)
	_desenterrar()
	_atualizar_parts(dt)
	match estado:
		"luta":
			_checar_fim()
		"fim_rodada":
			fim_t -= dt
			if fim_t <= 0.0:
				if maxi(placar[0], placar[1]) >= VITORIAS:
					estado = "fim_partida"
				else:
					rodada += 1
					_nova_rodada()
					estado = "luta"
					anunciar("RODADA %d" % rodada)
		"menu":
			demo_t += dt
			if demo_t > 30.0 or not (magos[0].vivo and magos[1].vivo):
				_nova_rodada()


func _process(_delta: float) -> void:
	queue_redraw()
	hud.queue_redraw()


# ---------------------------------------------------------------- magos

func _atualizar_mago(i: int, dt: float) -> void:
	var m: Dictionary = magos[i]
	if not m.vivo:
		return
	var c := _ler(i)
	m.mana = minf(100.0, m.mana + 13.0 * dt)
	m.cd = maxf(0.0, m.cd - dt)
	m.inv = maxf(0.0, m.inv - dt)
	if m.grav_t > 0.0:
		m.grav_t -= dt
		if m.grav_t <= 0.0:
			m.grav = 1.0
	var gs: float = m.grav
	var alvo_vx: float = (c.dir - c.esq) * 95.0
	if m.conj >= 0:
		alvo_vx *= 0.3
	if absf(alvo_vx) > 1.0:
		m.face = signf(alvo_vx)
	var ac := 900.0 if m.chao else 520.0
	if absf(m.v.x) > 140.0:
		ac = 260.0      # empurrões de magia duram mais
	m.v.x = move_toward(m.v.x, alvo_vx, ac * dt)
	if c.pula and m.chao:
		m.v.y = -235.0 * gs
		m.chao = false
	m.v.y = clampf(m.v.y + G * gs * dt, -650.0, 650.0)
	_mover(m, dt)
	# magias
	if c.ant:
		m.mag = (m.mag + MAGIAS.size() - 1) % MAGIAS.size()
	if c.prox:
		m.mag = (m.mag + 1) % MAGIAS.size()
	if c.faisca and m.cd <= 0.0:
		_faisca(i)
	if c.magia and m.conj < 0 and m.mana >= MAGIAS[m.mag].custo:
		m.mana -= MAGIAS[m.mag].custo
		m.conj = m.mag
		m.conj_t = TEMPO_CONJURAR
	if m.conj >= 0:
		m.conj_t -= dt
		var cor: Color = MAGIAS[m.conj].cor
		for k in 2:
			var a := randf() * TAU
			_part(m.p + Vector2(cos(a), sin(a)) * 22.0, -Vector2(cos(a), sin(a)) * 40.0, 0.5, cor, 2.0, 0.0, 1.0)
		if m.conj_t <= 0.0:
			var k: int = m.conj
			m.conj = -1
			lancar(i, k)
	# limites do mundo
	if m.p.y > Terreno.A + 40:
		_matar(i)
	elif m.p.y < -30.0:
		_dano(i, 25.0, -1)
		m.grav = 1.0
		m.grav_t = 0.0
		m.p.y = -25.0
		m.v.y = 60.0


func _colide(p: Vector2) -> bool:
	var x0 := int(floor(p.x)) - 3
	var y0 := int(floor(p.y)) - 7
	for yy in [0, 3, 7, 10, 14]:
		for xx in [0, 3, 6]:
			if ter.parede(x0 + xx, y0 + yy):
				return true
	return false


func _mover(m: Dictionary, dt: float) -> void:
	var gs: float = m.grav
	var dx: float = m.v.x * dt
	var n := int(ceil(absf(dx)))
	if n > 0:
		var passo := dx / n
		for k in n:
			var np: Vector2 = m.p + Vector2(passo, 0)
			if not _colide(np):
				m.p = np
				continue
			var subiu := false
			for s in range(1, 5):
				var sp := np - Vector2(0, s * gs)
				if not _colide(sp):
					m.p = sp
					subiu = true
					break
			if not subiu:
				m.v.x = 0.0
				break
	var dy: float = m.v.y * dt
	n = int(ceil(absf(dy)))
	m.chao = false
	if n > 0:
		var passo := dy / n
		for k in n:
			var np: Vector2 = m.p + Vector2(0, passo)
			if not _colide(np):
				m.p = np
				continue
			if signf(passo) == signf(gs):
				m.chao = true
			m.v.y = 0.0
			break
	if not m.chao and m.v.y * gs >= 0.0 and _colide(m.p + Vector2(0, gs)):
		m.chao = true


func _pixel_em_mago(x: int, y: int) -> bool:
	for m in magos:
		if m.vivo and absf(x - m.p.x) <= 4.0 and absf(y - m.p.y) <= 8.0:
			return true
	return false


func _desenterrar() -> void:
	for m in magos:
		if m.vivo and _colide(m.p) and m.p.x > 4 and m.p.x < Terreno.L - 4:
			ter.cavar(m.p, 8.0, false, 0.0, 0.0, false)


func _dano(i: int, valor: float, dono: int) -> void:
	var m: Dictionary = magos[i]
	if not m.vivo:
		return
	if dono == i:
		valor *= 0.4
	m.hp -= valor
	m.inv = 0.2
	if valor >= 2.0:
		textos.append([m.p + Vector2(randf_range(-6, 6), -16), str(int(round(valor))), 0.9, Color(1, 0.85, 0.3)])
	if teste_imortal or estado == "menu":
		m.hp = maxf(m.hp, 1.0)
	if m.hp <= 0.0:
		_matar(i)


func _matar(i: int) -> void:
	var m: Dictionary = magos[i]
	if not m.vivo:
		return
	if teste_imortal:
		m.p = Vector2(m.p.x, ter.superficie(int(m.p.x)) - 30)
		m.v = Vector2.ZERO
		return
	m.vivo = false
	m.hp = 0.0
	for k in 80:
		var a := randf() * TAU
		_part(m.p, Vector2(cos(a), sin(a)) * randf_range(30, 220), randf_range(0.6, 1.4),
			m.cor if k % 3 else Color(1, 1, 1), randf_range(2, 4), 200.0, 1.0)
	tremor = minf(18.0, tremor + 6.0)


# ---------------------------------------------------------------- bot

func _bot(i: int) -> Dictionary:
	var c := {"esq": 0.0, "dir": 0.0, "pula": false, "faisca": false, "magia": false, "ant": false, "prox": false}
	if teste_sem_bot:
		return c
	var m: Dictionary = magos[i]
	var o: Dictionary = magos[1 - i]
	var dx: float = o.p.x - m.p.x
	var fugir := 0.0
	for e in ents:
		match e.t:
			"meteoro":
				if absf(e.alvo.x - m.p.x) < 120.0:
					fugir = signf(m.p.x - e.alvo.x + 0.1)
			"buraco":
				if e.p.distance_to(m.p) < 230.0:
					fugir = signf(m.p.x - e.p.x + 0.1)
			"raio":
				if e.aviso > 0.0 and absf(e.x - m.p.x) < 40.0:
					fugir = signf(m.p.x - e.x + 0.1)
			"chuva":
				if absf(e.x - m.p.x) < 140.0:
					fugir = signf(m.p.x - e.x + 0.1)
			"tsunami":
				if (m.p.x - e.x) * e.dir > 0.0 and absf(m.p.x - e.x) < 90.0:
					c.pula = true
	var quer := 0.0
	if fugir != 0.0:
		quer = fugir
	elif absf(dx) > 230.0:
		quer = signf(dx)
	elif absf(dx) < 120.0:
		quer = -signf(dx)
	if m.p.x < 30 and quer < 0 or m.p.x > Terreno.L - 30 and quer > 0:
		quer = -quer
	if quer > 0:
		c.dir = 1.0
	elif quer < 0:
		c.esq = 1.0
	# pula se ficou preso
	if absf(m.p.x - m.bot_x) < 0.2 and quer != 0.0:
		m.bot_preso += _dt
	else:
		m.bot_preso = 0.0
	m.bot_x = m.p.x
	if m.bot_preso > 0.25 or randf() < 0.004:
		c.pula = true
	# ataca
	m.bot_t -= _dt
	if m.bot_t <= 0.0 and m.conj < 0 and o.vivo:
		m.bot_t = randf_range(1.6, 3.2)
		var k := randi() % MAGIAS.size()
		if m.mana >= MAGIAS[k].custo:
			m.mag = k
			c.magia = true
	if absf(dx) < 330.0 and randf() < 0.05 and fugir == 0.0 and o.vivo:
		m.face = signf(dx)
		c.faisca = true
		c.esq = 0.0
		c.dir = 0.0
	return c


# ---------------------------------------------------------------- magias

func _faisca(i: int) -> void:
	var m: Dictionary = magos[i]
	var o: Dictionary = magos[1 - i]
	m.cd = 0.33
	var vy := -40.0
	if signf(o.p.x - m.p.x) == m.face:
		vy += clampf(o.p.y - m.p.y, -140.0, 140.0) * 0.9
	ents.append({"t": "faisca", "p": m.p + Vector2(m.face * 8.0, -4.0), "v": Vector2(m.face * 340.0, vy),
		"vida": 1.8, "dono": i})


## Lança a magia gigante k do mago i (também usada pelo teste de fotos).
func lancar(i: int, k: int) -> void:
	var m: Dictionary = magos[i]
	var o: Dictionary = magos[1 - i]
	var alvo: Vector2 = o.p
	var lado := signf(alvo.x - m.p.x)
	if lado == 0.0:
		lado = m.face
	m.face = lado
	match k:
		0:
			ents.append({"t": "meteoro", "p": Vector2(alvo.x - lado * 330.0, -150.0),
				"alvo": Vector2(alvo.x, ter.superficie(int(alvo.x))), "dono": i, "rot": 0.0})
			anunciar("METEORO COLOSSAL!", 1.2)
		1:
			ents.append({"t": "buraco", "p": alvo + Vector2(0, 6), "vida": 4.0, "r": 3.0, "dono": i, "tc": 0.0})
			anunciar("BURACO NEGRO!", 1.2)
		2:
			ents.append({"t": "tsunami", "x": m.p.x + lado * 14.0, "y": m.p.y + 7.0, "dir": lado,
				"vida": 4.2, "alt": 8.0, "tc": 0.0, "rastro": [], "dono": i})
			anunciar("TSUNAMI DE LAVA!", 1.2)
		3:
			ents.append({"t": "raio", "x": alvo.x, "aviso": 0.7, "vida": 0.5, "pts": [], "ramos": [], "dono": i})
			anunciar("RAIO RACHADOR!", 1.2)
		4:
			ents.append({"t": "chuva", "x": alvo.x, "n": 24, "tc": 0.35, "vida": 3.0, "dono": i})
			anunciar("CHUVA DE BIGORNAS!", 1.2)
		5:
			o.grav = -1.0
			o.grav_t = 4.5
			o.v.y = -170.0
			grav_global_t = 4.5
			for q in 6:
				var px: float = o.p.x + randf_range(-100, 100)
				var sy := ter.superficie(int(px))
				if sy < Terreno.A:
					ter.cavar(Vector2(px, sy + randf_range(4, 18)), randf_range(8, 15), true, 70.0, 0.8, false)
			ents.append({"t": "aurora", "vida": 4.5, "alvo": 1 - i})
			anunciar("GRAVIDADE INVERTIDA!", 1.2)


func explodir(c: Vector2, raio: float, dano_max: float, alcance: float, forca: float, dono: int, cor := Color(1, 0.6, 0.2)) -> void:
	ter.cavar(c, raio, true, forca * 0.6)
	for j in 2:
		var m: Dictionary = magos[j]
		if not m.vivo:
			continue
		var d: Vector2 = m.p - c
		var dist := d.length()
		if dist < alcance:
			var f := 1.0 - dist / alcance
			_dano(j, dano_max * f, dono)
			var dirv := d.normalized() if dist > 0.1 else Vector2.UP
			m.v += (dirv + Vector2(0, -0.6)).normalized() * forca * f
	var n := mini(int(raio * 3.0), 280)
	for k in n:
		var a := randf() * TAU
		var s := randf_range(0.15, 1.0) * raio * 4.0
		_part(c, Vector2(cos(a), sin(a)) * s, randf_range(0.35, 1.1), _fogo(randf(), cor), randf_range(2.0, 5.5), 60.0, 2.5)
	tremor = minf(20.0, tremor + raio * 0.18)
	if raio > 12.0:
		clarao = maxf(clarao, minf(0.75, raio / 110.0))
		clarao_cor = cor.lightened(0.4)
	ents.append({"t": "onda", "p": c, "r": raio * 0.3, "rmax": raio * 1.9, "vida": 0.35, "cor": cor})


func _atualizar_ents(dt: float) -> void:
	for e in ents.duplicate():
		match e.t:
			"faisca":
				e.vida -= dt
				e.v.y += 130.0 * dt
				e.p += e.v * dt
				_part(e.p, Vector2(randf_range(-20, 20), randf_range(-20, 20)), 0.3, Color(0.7, 0.9, 1.0), 1.5, 0.0, 1.0)
				var o: Dictionary = magos[1 - e.dono]
				if e.vida <= 0.0 or ter.tem(int(e.p.x), int(e.p.y)) or (o.vivo and o.p.distance_to(e.p) < 9.0) \
						or e.p.x < -20 or e.p.x > Terreno.L + 20 or e.p.y > Terreno.A:
					explodir(e.p, 8.0, 9.0, 18.0, 230.0, e.dono, Color(0.6, 0.85, 1.0))
					e.fim = true
			"meteoro":
				var dirv: Vector2 = (e.alvo - e.p).normalized()
				e.p += dirv * 370.0 * dt
				e.rot += 2.5 * dt
				for k in 5:
					_part(e.p + Vector2(randf_range(-26, 26), randf_range(-26, 26)), -dirv * randf_range(30, 110),
						randf_range(0.3, 0.8), _fogo(randf() * 0.7), randf_range(3, 7), -30.0, 1.5)
				var bateu := false
				if e.p.y > -10.0:
					for q in [Vector2(0, 28), Vector2(dirv.x * 26.0, 14), Vector2(0, 0)]:
						if ter.tem(int(e.p.x + q.x), int(e.p.y + q.y)):
							bateu = true
					for m in magos:
						if m.vivo and m.p.distance_to(e.p) < 36.0:
							bateu = true
				if bateu or e.p.y > Terreno.A or e.p.distance_to(e.alvo) < 4.0:
					explodir(e.p, 100.0, 50.0, 175.0, 600.0, e.dono, Color(1, 0.55, 0.15))
					e.fim = true
			"buraco":
				e.vida -= dt
				e.r = minf(40.0, e.r + 16.0 * dt)
				e.tc -= dt
				if e.tc <= 0.0:
					e.tc = 0.06
					ter.cavar(e.p, e.r * 1.35, true, 40.0, 0.5, false)
				for j in 2:
					var m: Dictionary = magos[j]
					if not m.vivo:
						continue
					var d: Vector2 = e.p - m.p
					var dist := d.length()
					if dist < 290.0:
						m.v += d.normalized() * (62000.0 / (dist + 50.0)) * dt
					if dist < e.r + 8.0:
						_dano(j, 32.0 * dt, e.dono)
				for k in 6:
					var a := randf() * TAU
					var rr := randf_range(50, 120)
					var dir := Vector2(cos(a), sin(a))
					var vida := randf_range(0.5, 0.9)
					_part(e.p + dir * rr, dir.orthogonal() * rr * 2.2 - dir * rr / vida,
						vida, Color(0.75, 0.45, 1.0) if k % 2 else Color(1, 0.8, 1), 2.0, 0.0, 0.0)
				if e.vida <= 0.0:
					explodir(e.p, 64.0, 30.0, 180.0, 680.0, e.dono, Color(0.75, 0.4, 1.0))
					e.fim = true
			"tsunami":
				_atualizar_tsunami(e, dt)
			"raio":
				if e.aviso > 0.0:
					e.aviso -= dt
					if e.aviso <= 0.0:
						_raio_cair(e)
				else:
					e.vida -= dt
					if e.vida <= 0.0:
						e.fim = true
			"chuva":
				e.tc -= dt
				e.vida -= dt
				if e.tc <= 0.0 and e.n > 0:
					e.tc = 0.1
					e.n -= 1
					ents.append({"t": "bigorna", "p": Vector2(e.x + randf_range(-125, 125), randf_range(-50, -15)),
						"v": Vector2(randf_range(-25, 25), 180), "rot": randf_range(-0.4, 0.4), "dono": e.dono})
				if e.n <= 0 and e.vida <= 0.0:
					e.fim = true
			"bigorna":
				e.v.y += 950.0 * dt
				e.p += e.v * dt
				var bateu: bool = ter.tem(int(e.p.x), int(e.p.y + 8)) or e.p.y > Terreno.A + 10
				for m in magos:
					if m.vivo and m.p.distance_to(e.p) < 11.0:
						bateu = true
				if bateu:
					if e.p.y < Terreno.A:
						explodir(e.p, 19.0, 15.0, 34.0, 330.0, e.dono, Color(1.0, 0.9, 0.6))
					for k in 14:
						_part(e.p, Vector2(randf_range(-160, 160), randf_range(-220, -40)), 0.5,
							Color(0.85, 0.87, 0.92), 2.0, 600.0, 0.5)
					e.fim = true
			"aurora":
				e.vida -= dt
				var o: Dictionary = magos[e.alvo]
				for k in 4:
					var x: float = o.p.x + randf_range(-140, 140)
					_part(Vector2(x, randf_range(0, Terreno.A)), Vector2(0, -randf_range(60, 200)), randf_range(0.5, 1.2),
						Color(0.35, 1.0, 0.6) if k % 2 else Color(0.7, 1.0, 0.9), randf_range(1.5, 3.0), 0.0, 0.0)
				if e.vida <= 0.0:
					e.fim = true
			"onda":
				e.vida -= dt
				e.r += (e.rmax - e.r) * 12.0 * dt
				if e.vida <= 0.0:
					e.fim = true
	ents = ents.filter(func(e): return not e.get("fim", false))


func _perfil_onda(u: float) -> float:
	if u < 0.0:
		return 0.0
	if u < 26.0:
		return sqrt(u / 26.0)
	return maxf(0.0, 1.0 - (u - 26.0) / 150.0 * 0.9)


func _atualizar_tsunami(e: Dictionary, dt: float) -> void:
	e.vida -= dt
	e.x += e.dir * 175.0 * dt
	e.alt = minf(62.0, e.alt + 85.0 * dt)
	var ix := clampi(int(e.x), 0, Terreno.L - 1)
	var chao := float(ter.chao_abaixo(ix, int(e.y) - 30))
	if chao > Terreno.A:
		chao = float(Terreno.A + 10)
	e.y = lerpf(e.y, chao, 0.25)
	e.rastro.append(Vector2(e.x, e.y))
	if e.rastro.size() > 70:
		e.rastro.pop_front()
	e.tc -= dt
	if e.tc <= 0.0 and e.y < Terreno.A:
		e.tc = 0.04
		ter.cavar(Vector2(e.x, e.y + 2.0), 9.0, true, 130.0, 0.4, true)
	# respingos de lava na crista
	for k in 3:
		var u := randf_range(0, 30)
		var x: float = e.x - e.dir * u
		_part(Vector2(x, e.y - e.alt * _perfil_onda(u)), Vector2(e.dir * randf_range(40, 160), -randf_range(60, 220)),
			randf_range(0.4, 0.9), _fogo(randf() * 0.6, Color(1, 0.35, 0.05)), randf_range(2, 4), 500.0, 0.3)
	for j in 2:
		var m: Dictionary = magos[j]
		if not m.vivo or j == e.dono:
			continue
		var u: float = (e.x - m.p.x) * e.dir
		if u < -4.0 or u > 170.0:
			continue
		var top: float = e.y - e.alt * _perfil_onda(u)
		if m.p.y > top - 8.0 and m.p.y < e.y + 14.0:
			_dano(j, 30.0 * dt, e.dono)
			m.v.x += e.dir * 900.0 * dt
			m.v.y -= 500.0 * dt * m.grav
	if e.vida <= 0.0 or e.x < -120.0 or e.x > Terreno.L + 120.0:
		e.fim = true


func _raio_cair(e: Dictionary) -> void:
	var x: float = e.x
	var y := -20.0
	var pts := [Vector2(x, y)]
	while y < Terreno.A + 10:
		y += randf_range(5, 11)
		x = clampf(x + randf_range(-7, 7), 2, Terreno.L - 2)
		pts.append(Vector2(x, y))
	for k in range(1, pts.size()):
		ter.cavar_linha(pts[k - 1], pts[k], 3.6)
	var sy := ter.superficie(int(e.x))
	# galhos da rachadura
	var ramos := []
	for q in 4:
		var base: Vector2 = pts[randi_range(pts.size() / 3, pts.size() - 4)]
		var rp := [base]
		var dirx := -1.0 if q % 2 else 1.0
		for s in randi_range(4, 8):
			base = base + Vector2(dirx * randf_range(5, 10), randf_range(-3, 7))
			rp.append(base)
		for s in range(1, rp.size()):
			ter.cavar_linha(rp[s - 1], rp[s], 2.4)
		ramos.append(rp)
	e.pts = pts
	e.ramos = ramos
	if sy < Terreno.A:
		explodir(Vector2(e.x, sy), 24.0, 22.0, 55.0, 380.0, e.dono, Color(0.6, 0.9, 1.0))
	for j in 2:
		var m: Dictionary = magos[j]
		if not m.vivo:
			continue
		for p in pts:
			if p.distance_to(m.p) < 16.0:
				_dano(j, 30.0, e.dono)
				m.v += Vector2(signf(m.p.x - p.x + 0.01) * 300.0, -200.0)
				break
	clarao = 0.8
	clarao_cor = Color(0.85, 0.95, 1.0)
	tremor = minf(20.0, tremor + 9.0)


# ---------------------------------------------------------------- partículas

func _part(p: Vector2, v: Vector2, vida: float, cor: Color, tam: float, grav: float, arrasto: float) -> void:
	if parts.size() > 3000:
		return
	parts.append([p, v, vida, vida, cor, tam, grav, arrasto])


func _atualizar_parts(dt: float) -> void:
	var k := 0
	while k < parts.size():
		var q: Array = parts[k]
		q[2] -= dt
		if q[2] <= 0.0:
			parts[k] = parts[parts.size() - 1]
			parts.pop_back()
			continue
		q[1].y += q[6] * dt
		q[1] *= maxf(0.0, 1.0 - q[7] * dt)
		q[0] += q[1] * dt
		k += 1
	var j := 0
	while j < textos.size():
		textos[j][2] -= dt
		textos[j][0].y -= 25.0 * dt
		if textos[j][2] <= 0.0:
			textos.remove_at(j)
		else:
			j += 1


func _fogo(f: float, base := Color(1, 0.5, 0.1)) -> Color:
	if f < 0.2:
		return Color(1, 1, 0.85)
	if f < 0.45:
		return Color(1, 0.85, 0.3).lerp(base, 0.3)
	if f < 0.75:
		return base
	return base.darkened(0.55)


# ---------------------------------------------------------------- desenho

func _gerar_fundo() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for k in 160:
		estrelas.append(Vector3(r.randf() * TELA.x, r.randf() * TELA.y * 0.7, r.randf_range(0.5, 3.0)))
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.004
	for camada in 2:
		var pts := PackedVector2Array()
		pts.append(Vector2(0, TELA.y))
		for x in range(0, int(TELA.x) + 21, 20):
			var h := 430.0 + camada * 110.0 + n.get_noise_1d(x + camada * 900) * 140.0
			pts.append(Vector2(x, h))
		pts.append(Vector2(TELA.x, TELA.y))
		montanhas.append(pts)


func _desenhar_fundo(sh: Vector2) -> void:
	var topo := Color(0.05, 0.02, 0.14)
	var base := Color(0.55, 0.17, 0.42)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(TELA.x, 0), TELA, Vector2(0, TELA.y)]),
		PackedColorArray([topo, topo, base, base]))
	for s in estrelas:
		var a := 0.45 + 0.45 * sin(tempo * s.z + s.x)
		draw_rect(Rect2(s.x, s.y, 2, 2), Color(1, 1, 1, a))
	var lua := Vector2(1230, 190) + sh * 0.2
	draw_circle(lua, 120, Color(1, 0.85, 0.7, 0.08))
	draw_circle(lua, 95, Color(0.98, 0.9, 0.78))
	draw_circle(lua + Vector2(-30, -20), 18, Color(0.88, 0.78, 0.7))
	draw_circle(lua + Vector2(25, 30), 26, Color(0.9, 0.8, 0.72))
	draw_circle(lua + Vector2(40, -40), 10, Color(0.88, 0.78, 0.7))
	draw_set_transform(lua, -0.35, Vector2(1, 0.22))
	draw_arc(Vector2.ZERO, 165, 0, TAU, 80, Color(1, 0.7, 0.9, 0.55), 10)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var cores := [Color(0.25, 0.08, 0.3), Color(0.14, 0.05, 0.2)]
	for k in montanhas.size():
		var pts: PackedVector2Array = montanhas[k].duplicate()
		for q in pts.size():
			pts[q] += sh * (0.3 + k * 0.2)
		draw_colored_polygon(pts, cores[k])


func _draw() -> void:
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremor
	_desenhar_fundo(sh)
	draw_set_transform(sh, 0, Vector2(ESC, ESC))
	draw_texture(ter.tex, Vector2.ZERO)
	for k in ter.dp.size():
		draw_rect(Rect2(ter.dp[k], Vector2.ONE), ter.dc[k])
	_desenhar_ents(sh, false)
	for m in magos:
		if m.vivo:
			_desenhar_mago(m, sh)
	draw_set_transform(sh, 0, Vector2(ESC, ESC))
	_desenhar_ents(sh, true)
	for q in parts:
		var f: float = q[2] / q[3]
		var t: float = q[5] * (0.4 + 0.6 * f)
		var c: Color = q[4]
		c.a = clampf(f * 1.5, 0.0, 1.0)
		draw_rect(Rect2(q[0] - Vector2(t, t) * 0.5, Vector2(t, t)), c)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if grav_global_t > 0.0:
		draw_rect(Rect2(Vector2.ZERO, TELA), Color(0.2, 1.0, 0.5, 0.08 + 0.04 * sin(tempo * 8.0)))
	if clarao > 0.0:
		draw_rect(Rect2(Vector2.ZERO, TELA), Color(clarao_cor, clarao * 0.55))


func _desenhar_ents(_sh: Vector2, frente: bool) -> void:
	for e in ents:
		match e.t:
			"meteoro":
				if not frente:
					var pulso := 0.5 + 0.5 * sin(tempo * 18.0)
					draw_arc(e.alvo, 44.0 + pulso * 8.0, 0, TAU, 40, Color(1, 0.2, 0.1, 0.8), 1.5)
					draw_line(e.alvo + Vector2(-8, -8), e.alvo + Vector2(8, 8), Color(1, 0.2, 0.1), 1.5)
					draw_line(e.alvo + Vector2(-8, 8), e.alvo + Vector2(8, -8), Color(1, 0.2, 0.1), 1.5)
				else:
					var p: Vector2 = e.p
					draw_circle(p, 48, Color(1, 0.5, 0.1, 0.15))
					draw_circle(p, 38, Color(1, 0.6, 0.2, 0.35))
					draw_circle(p, 31, Color(0.32, 0.16, 0.12))
					for q in 6:
						var a: float = e.rot + q * TAU / 6.0
						draw_line(p + Vector2(cos(a), sin(a)) * 6.0, p + Vector2(cos(a + 0.4), sin(a + 0.4)) * 28.0,
							Color(1, 0.6, 0.15), 2.0)
					draw_circle(p + Vector2(-9, -9), 7, Color(0.45, 0.25, 0.18))
					draw_circle(p + Vector2(10, 6), 4, Color(0.45, 0.25, 0.18))
			"buraco":
				if frente:
					var p: Vector2 = e.p
					var r: float = e.r
					for q in 4:
						var rr := r + 6.0 + q * 7.0 + sin(tempo * 6.0 + q) * 2.0
						draw_arc(p, rr, tempo * (2.0 + q), tempo * (2.0 + q) + 4.5, 32,
							Color(0.75, 0.45, 1.0, 0.5 - q * 0.1), 2.0)
					draw_circle(p, r + 3.0, Color(1, 0.85, 1.0, 0.9))
					draw_circle(p, r, Color(0, 0, 0))
			"tsunami":
				if frente:
					_desenhar_tsunami(e)
			"raio":
				if e.aviso > 0.0:
					if not frente:
						var a := 0.25 + 0.25 * sin(tempo * 40.0)
						draw_line(Vector2(e.x, 0), Vector2(e.x, Terreno.A), Color(0.6, 0.9, 1.0, a), 1.0)
						for q in 5:
							draw_circle(Vector2(e.x + (q - 2) * 14.0, 6.0 + (q % 2) * 4.0), 12.0, Color(0.18, 0.18, 0.28, 0.9))
				elif frente:
					var a: float = clampf(e.vida / 0.5, 0.0, 1.0)
					var linha := PackedVector2Array(e.pts)
					draw_polyline(linha, Color(0.5, 0.85, 1.0, 0.45 * a), 7.0)
					draw_polyline(linha, Color(1, 1, 1, a), 2.0)
					for rp in e.ramos:
						draw_polyline(PackedVector2Array(rp), Color(0.8, 0.95, 1.0, a), 1.0)
			"chuva":
				if not frente and e.n > 0:
					for q in 9:
						draw_circle(Vector2(e.x + (q - 4) * 24.0, 4.0 + (q % 3) * 5.0), 16.0, Color(0.2, 0.2, 0.25, 0.92))
			"bigorna":
				if frente:
					draw_set_transform(_sh + e.p * ESC, e.rot, Vector2(ESC, ESC) * 1.7)
					var cor := Color(0.42, 0.44, 0.5)
					draw_colored_polygon(PackedVector2Array([Vector2(-8, -4), Vector2(6, -4), Vector2(9, -2),
						Vector2(4, -1), Vector2(3, 2), Vector2(5, 4), Vector2(-5, 4), Vector2(-3, 2), Vector2(-4, -1),
						Vector2(-8, -2)]), cor)
					draw_line(Vector2(-7, -4), Vector2(6, -4), Color(0.75, 0.77, 0.85), 1.0)
					draw_set_transform(_sh, 0, Vector2(ESC, ESC))
			"faisca":
				if frente:
					draw_circle(e.p, 4.0, Color(0.6, 0.85, 1.0, 0.35))
					draw_circle(e.p, 2.0, Color(0.85, 0.95, 1.0))
			"onda":
				if frente:
					var a: float = clampf(e.vida / 0.35, 0.0, 1.0)
					var c: Color = e.cor
					c.a = a * 0.8
					draw_arc(e.p, e.r, 0, TAU, 48, c, 2.5 * a + 0.5)


func _desenhar_tsunami(e: Dictionary) -> void:
	var rastro: Array = e.rastro
	if rastro.size() < 2:
		return
	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	for k in range(rastro.size() - 1, -1, -1):
		var p: Vector2 = rastro[k]
		var u: float = (e.x - p.x) * e.dir
		cima.append(Vector2(p.x, p.y - e.alt * _perfil_onda(u) + sin(tempo * 7.0 + p.x * 0.08) * 1.2))
		baixo.append(Vector2(p.x, p.y + 4.0))
	for k in cima.size() - 1:
		if absf(cima[k].x - cima[k + 1].x) < 0.01:
			continue
		draw_colored_polygon(PackedVector2Array([cima[k], cima[k + 1], baixo[k + 1], baixo[k]]),
			Color(0.85, 0.18, 0.02, 0.95))
	var interior := PackedVector2Array()
	for k in cima.size():
		interior.append(cima[k].lerp(baixo[k], 0.35))
	draw_polyline(interior, Color(1.0, 0.55, 0.1, 0.9), 4.0)
	draw_polyline(cima, Color(1.0, 0.95, 0.5), 2.0)


func _desenhar_mago(m: Dictionary, sh: Vector2) -> void:
	var piscar: bool = m.inv > 0.0 and int(tempo * 30.0) % 2 == 0
	if m.conj >= 0:
		var cor: Color = MAGIAS[m.conj].cor
		var prog: float = 1.0 - m.conj_t / TEMPO_CONJURAR
		draw_set_transform(sh + m.p * ESC, tempo * 3.0, Vector2(ESC, ESC))
		var r := 12.0 + prog * 12.0
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(cor, 0.9), 1.0)
		draw_arc(Vector2.ZERO, r * 0.75, 0, TAU, 40, Color(cor, 0.6), 1.0)
		var estrela := PackedVector2Array()
		for q in 6:
			var a := q * TAU * 2.0 / 5.0
			estrela.append(Vector2(cos(a), sin(a)) * r * 0.75)
		draw_polyline(estrela, Color(cor, 0.8), 1.0)
	draw_set_transform(sh + m.p * ESC, 0, Vector2(ESC * m.face, ESC * m.grav))
	var robe: Color = Color.WHITE if piscar else m.cor
	var gema: Color = MAGIAS[m.mag].cor
	draw_line(Vector2(3, 7), Vector2(4.5, -9), Color(0.55, 0.35, 0.2), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(4, 7), Vector2(-4, 7)]), robe)
	draw_rect(Rect2(-3, 2, 6, 1), robe.darkened(0.45))
	draw_rect(Rect2(-2, -5, 4, 3), Color(0.98, 0.8, 0.66))
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -2.5), Vector2(2, -2.5), Vector2(0.5, 1.5)]), Color(0.93, 0.93, 0.97))
	draw_rect(Rect2(0.5, -4.5, 1, 1), Color(0.1, 0.05, 0.12))
	draw_rect(Rect2(-4.5, -6, 9, 1.2), robe.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(-3, -5.5), Vector2(3, -5.5), Vector2(0.5, -11), Vector2(-3, -14.5),
		Vector2(-1.2, -10.5)]), robe.darkened(0.2))
	draw_rect(Rect2(-0.5, -9, 1, 1), Color(1, 0.9, 0.4))
	draw_circle(Vector2(4.5, -10), 3.2, Color(gema, 0.25 + 0.1 * sin(tempo * 7.0)))
	draw_circle(Vector2(4.5, -10), 1.6, gema)
	draw_circle(Vector2(4.2, -10.4), 0.6, Color.WHITE)
	if m.grav < 0.0:
		draw_arc(Vector2(0, 0), 11, 0, TAU, 24, Color(0.35, 1.0, 0.6, 0.6), 0.8)
	draw_set_transform(sh, 0, Vector2(ESC, ESC))


# ---------------------------------------------------------------- HUD

func _texto(h: Control, x: float, y: float, t: String, tam: int, cor: Color, alinh := HORIZONTAL_ALIGNMENT_CENTER, borda := 6) -> void:
	var px := x - 1000.0 if alinh == HORIZONTAL_ALIGNMENT_CENTER else x
	var larg := 2000.0 if alinh == HORIZONTAL_ALIGNMENT_CENTER else -1.0
	h.draw_string_outline(fonte, Vector2(px, y), t, alinh, larg, tam, borda, Color(0.05, 0.0, 0.1, 0.9))
	h.draw_string(fonte, Vector2(px, y), t, alinh, larg, tam, cor)


func _desenhar_hud() -> void:
	var h := hud
	for t in textos:
		var a: float = clampf(t[2] / 0.5, 0.0, 1.0)
		var c: Color = t[3]
		c.a = a
		_texto(h, t[0].x * ESC, t[0].y * ESC, t[1], 26, c, HORIZONTAL_ALIGNMENT_CENTER, 5)
	if estado == "menu":
		_hud_menu(h)
		return
	for i in 2:
		var m: Dictionary = magos[i]
		var x0 := 30.0 if i == 0 else TELA.x - 450.0
		_texto(h, x0, 42, m.nome + ("  (computador)" if i == 1 and modo_cpu else ""), 28, m.cor, HORIZONTAL_ALIGNMENT_LEFT)
		for k in VITORIAS:
			var cx := x0 + 420.0 - k * 26.0
			h.draw_circle(Vector2(cx, 32), 9, Color(0.1, 0.05, 0.15))
			if placar[i] > k:
				h.draw_circle(Vector2(cx, 32), 7, Color(1, 0.85, 0.3))
		var vida := clampf(m.hp / 100.0, 0.0, 1.0)
		h.draw_rect(Rect2(x0, 54, 420, 24), Color(0.08, 0.03, 0.12, 0.9))
		h.draw_rect(Rect2(x0 + 2, 56, 416 * vida, 20), Color(1.0, 0.25, 0.3).lerp(Color(0.3, 1.0, 0.5), vida))
		h.draw_rect(Rect2(x0, 84, 420, 12), Color(0.08, 0.03, 0.12, 0.9))
		h.draw_rect(Rect2(x0 + 2, 86, 416 * m.mana / 100.0, 8), Color(0.35, 0.55, 1.0))
		var mg: Dictionary = MAGIAS[m.mag]
		var pode: bool = m.mana >= mg.custo
		var cor: Color = mg.cor if pode else Color(mg.cor, 0.45)
		_texto(h, x0, 126, "%s  (%d)" % [mg.nome, mg.custo], 24, cor, HORIZONTAL_ALIGNMENT_LEFT)
		if m.vivo:
			_texto(h, m.p.x * ESC, (m.p.y - 22.0 * m.grav) * ESC, "J%d" % (i + 1), 18, m.cor, HORIZONTAL_ALIGNMENT_CENTER, 4)
	_texto(h, TELA.x / 2, 40, "RODADA %d" % rodada, 24, Color(0.9, 0.85, 1.0))
	if msg_t > 0.0:
		var a := clampf(msg_t / 0.4, 0.0, 1.0)
		_texto(h, TELA.x / 2, 300, msg, 64, Color(1, 0.9, 0.5, a), HORIZONTAL_ALIGNMENT_CENTER, 12)
	if estado == "fim_partida":
		h.draw_rect(Rect2(Vector2.ZERO, TELA), Color(0.03, 0.0, 0.08, 0.65))
		var venc: Dictionary = magos[0] if placar[0] > placar[1] else magos[1]
		_texto(h, TELA.x / 2, 380, venc.nome.to_upper() + " VENCE O DUELO!", 76, venc.cor, HORIZONTAL_ALIGNMENT_CENTER, 14)
		_texto(h, TELA.x / 2, 450, "%d  x  %d" % [placar[0], placar[1]], 48, Color(1, 0.9, 0.6))
		_texto(h, TELA.x / 2, 560, "R ou Enter — revanche        Esc — menu", 32, Color(0.9, 0.9, 1.0))
	_texto(h, TELA.x / 2, TELA.y - 18,
		"J1: A/D andar · W pular · F faísca · G magia gigante · Q/E trocar      J2: setas · K faísca · L magia · O/P trocar",
		18, Color(0.85, 0.8, 0.95, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 4)


func _hud_menu(h: Control) -> void:
	h.draw_rect(Rect2(Vector2.ZERO, TELA), Color(0.03, 0.0, 0.08, 0.55))
	var pulso := 0.5 + 0.5 * sin(tempo * 2.0)
	_texto(h, TELA.x / 2, 210, "CATACLISMO ARCANO", 112, Color(1, 0.8, 0.4).lerp(Color(1, 0.5, 0.9), pulso),
		HORIZONTAL_ALIGNMENT_CENTER, 22)
	_texto(h, TELA.x / 2, 270, "Duelo de magos. Magias gigantes. O mundo não sobrevive.", 30, Color(0.9, 0.85, 1.0))
	_texto(h, TELA.x / 2, 380, "[1]  Duelo local — 2 jogadores", 40, Color(1, 1, 1))
	_texto(h, TELA.x / 2, 440, "[2]  Contra o computador", 40, Color(1, 1, 1))
	var y := 540.0
	for k in MAGIAS.size():
		var col := k % 3
		var lin := k / 3
		_texto(h, 380.0 + col * 420.0, y + lin * 44.0, MAGIAS[k].nome, 28, MAGIAS[k].cor)
	_texto(h, TELA.x / 2, 700, "J1: A/D andar · W pular · F faísca · G magia gigante · Q/E trocar magia", 24, Color(0.85, 0.8, 0.95))
	_texto(h, TELA.x / 2, 736, "J2: setas · K faísca · L magia gigante · O/P trocar magia", 24, Color(0.85, 0.8, 0.95))
	_texto(h, TELA.x / 2, 772, "Controle: A pular · X faísca · B magia · LB/RB trocar", 24, Color(0.85, 0.8, 0.95))
	_texto(h, TELA.x / 2, 850, "Quem cair no abismo ou ficar sem vida perde a rodada. Vence quem ganhar 3.", 22, Color(1, 0.85, 0.5))
