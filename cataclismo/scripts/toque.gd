class_name Toque
extends Control
## Controles de toque (celular): alavanca à esquerda, câmera arrastando à direita,
## botões de lançar e pular. Tocar numa magia escolhe; tocar de novo nela lança.

const SENS := 0.0042

var j
var mover := Vector2.ZERO
var pular := false
var _andar := -1            # dedo da alavanca
var _olhar := -1            # dedo da câmera
var _pulo := -1
var _pinca := -1            # segundo dedo do lado direito: zoom
var _lente := -1            # dedo segurando + ou −
var _lente_v := 0.0
var _pos := {}              # onde está cada dedo
var _origem := Vector2.ZERO
var _sair_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	_sair_t -= dt
	if _lente >= 0:
		j.mudar_zoom(0, _lente_v * 16.0 * dt)
	if j.estado != "luta":
		soltar()
	queue_redraw()


func soltar() -> void:
	_andar = -1
	_olhar = -1
	_pulo = -1
	_pinca = -1
	_lente = -1
	_pos.clear()
	mover = Vector2.ZERO
	pular = false


func _e() -> float:
	return clampf(size.y / 900.0, 0.55, 1.5)


func _raio() -> float:
	return 120.0 * _e()


func _botoes() -> Dictionary:
	var e := _e()
	return {
		"lancar": [Vector2(size.x - 175 * e, size.y - 270 * e), 100.0 * e],
		"pular": [Vector2(size.x - 370 * e, size.y - 205 * e), 68.0 * e],
		"travar": [Vector2(size.x - 175 * e, size.y - 450 * e), 54.0 * e],
		"mais": [Vector2(size.x - 70 * e, 170 * e), 38.0 * e],
		"menos": [Vector2(size.x - 70 * e, 262 * e), 38.0 * e],
		"sair": [Vector2(size.x - 70 * e, 62 * e), 38.0 * e],
	}


## Botões do menu e do fim da luta: [retângulo, texto, ação].
func _opcoes() -> Array:
	var e := _e()
	var t := Vector2(620, 112) * e
	var x := size.x * 0.5
	if j.estado == "menu":
		return [[Rect2(Vector2(x - t.x / 2, size.y * 0.355), t), "JOGAR CONTRA O COMPUTADOR", func(): j.iniciar(false)],
			[Rect2(Vector2(x - t.x / 2, size.y * 0.355 + t.y + 18 * e), t), "TREINO SOZINHO", func(): j.iniciar(false, true)]]
	if j.estado == "fim":
		t.x = 340 * e
		return [[Rect2(Vector2(x - t.x - 20 * e, size.y * 0.62), t), "REVANCHE", func(): j.iniciar(false)],
			[Rect2(Vector2(x + 20 * e, size.y * 0.62), t), "MENU", func(): j.voltar_menu()]]
	return []


## Pede confirmação: só sai da luta no segundo toque.
func pedir_saida() -> void:
	if _sair_t > 0.0:
		_sair_t = 0.0
		j.voltar_menu()
	else:
		_sair_t = 2.0
		j.aviso("Toque de novo para sair")


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_apertar(ev.index, ev.position)
		else:
			_levantar(ev.index)
	elif ev is InputEventScreenDrag and j.estado == "luta":
		if ev.index == _andar:
			mover = ((ev.position - _origem) / _raio()).limit_length(1.0)
		elif _pinca >= 0 and (ev.index == _olhar or ev.index == _pinca):
			var antes: float = _pos[_olhar].distance_to(_pos[_pinca])
			_pos[ev.index] = ev.position
			j.mudar_zoom(0, (antes - _pos[_olhar].distance_to(_pos[_pinca])) * 0.035 / _e())
		elif ev.index == _olhar:
			_pos[_olhar] = ev.position
			var m: Mago = j.magos[0]
			if not j.seguindo(0):
				m.yaw -= ev.relative.x * SENS / _e()
			m.pitch = clampf(m.pitch - ev.relative.y * SENS / _e(), -1.2, 0.6)


func _apertar(dedo: int, p: Vector2) -> void:
	for o in _opcoes():
		if o[0].has_point(p):
			o[2].call()
			return
	if j.estado != "luta":
		return
	var m: Mago = j.magos[0]
	for k in Mago.MAGIAS.size():
		if j.telas[0][4].caixa(k).grow(5 * _e()).has_point(p):
			if m.mag == k:
				m.tentar_lancar(k, j.mira(0))
			m.mag = k
			return
	var b := _botoes()
	if p.distance_to(b.sair[0]) < b.sair[1] * 1.3:
		pedir_saida()
	elif p.distance_to(b.lancar[0]) < b.lancar[1] * 1.15:
		m.tentar_lancar(m.mag, j.mira(0))
		if _olhar < 0:
			_pos[dedo] = p
			_olhar = dedo          # segurar e arrastar o botão também mira
	elif p.distance_to(b.travar[0]) < b.travar[1] * 1.2:
		if j.solo:
			j.reconstruir()
		else:
			j.trocar_trava(0)
	elif p.distance_to(b.mais[0]) < b.mais[1] * 1.2 or p.distance_to(b.menos[0]) < b.menos[1] * 1.2:
		_lente = dedo
		_lente_v = -1.0 if p.distance_to(b.mais[0]) < p.distance_to(b.menos[0]) else 1.0
	elif p.distance_to(b.pular[0]) < b.pular[1] * 1.2:
		pular = true
		_pulo = dedo
	elif p.x < size.x * 0.4:
		if _andar < 0:
			_andar = dedo
			_origem = p
			mover = Vector2.ZERO
	elif _olhar < 0:
		_pos[dedo] = p
		_olhar = dedo
	elif _pinca < 0:
		_pos[dedo] = p
		_pinca = dedo


func _levantar(dedo: int) -> void:
	if dedo == _andar:
		_andar = -1
		mover = Vector2.ZERO
	elif dedo == _olhar:
		_olhar = _pinca        # se sobrou um dedo, ele continua mirando
		_pinca = -1
	elif dedo == _pinca:
		_pinca = -1
	elif dedo == _lente:
		_lente = -1
	elif dedo == _pulo:
		_pulo = -1
		pular = false


func _draw() -> void:
	var e := _e()
	var hud: Hud = j.telas[0][4]
	for o in _opcoes():
		draw_rect(o[0], Color(0.08, 0.05, 0.16, 0.82))
		draw_rect(o[0], Color(1, 0.8, 0.45, 0.95), false, 4.0 * e)
		_texto(o[0].get_center() + Vector2(0, 13 * e), o[1], int(36 * e))
	if j.estado != "luta":
		return
	var m: Mago = j.magos[0]
	var b := _botoes()
	# alavanca
	var c := _origem if _andar >= 0 else Vector2(210 * e, size.y - 240 * e)
	var viva := 1.0 if _andar >= 0 else 0.55
	draw_circle(c, _raio(), Color(0.05, 0.03, 0.1, 0.28 * viva))
	draw_arc(c, _raio(), 0, TAU, 48, Color(1, 1, 1, 0.5 * viva), 3.0 * e, true)
	draw_circle(c + mover * _raio() * 0.75, 50 * e, Color(1, 1, 1, 0.55 * viva))
	# lançar, com o ícone da magia escolhida e a recarga em volta
	var mg: Dictionary = Mago.MAGIAS[m.mag]
	var pode := m.pode_lancar(m.mag)
	draw_circle(b.lancar[0], b.lancar[1], Color(0.08, 0.05, 0.16, 0.7))
	draw_arc(b.lancar[0], b.lancar[1], -PI / 2, -PI / 2 + TAU * (1.0 - m.recargas[m.mag] / mg.recarga), 56, Color(mg.cor, 1.0 if pode else 0.5), 7.0 * e, true)
	hud.icone(m.mag, b.lancar[0], 50 * e, 1.0 if pode else 0.35, self)
	# pular
	draw_circle(b.pular[0], b.pular[1], Color(0.08, 0.05, 0.16, 0.85 if _pulo >= 0 else 0.6))
	draw_arc(b.pular[0], b.pular[1], 0, TAU, 40, Color(1, 1, 1, 0.7), 3.0 * e, true)
	for q in 2:
		var o: Vector2 = b.pular[0] + Vector2(0, (q * 24 - 8) * e)
		draw_polyline(PackedVector2Array([o + Vector2(-26, 12) * e, o + Vector2(0, -14) * e, o + Vector2(26, 12) * e]), Color.WHITE, 6.0 * e, true)
	# travar a mira no rival
	var tr: bool = j.seguindo(0)
	var ct := Color(1.0, 0.3, 0.22) if tr else Color(1, 1, 1, 0.75)
	draw_circle(b.travar[0], b.travar[1], Color(0.3, 0.05, 0.05, 0.75) if tr else Color(0.08, 0.05, 0.16, 0.6))
	if j.solo:   # no treino, o mesmo botão refaz o vilarejo (casinha)
		var c0: Vector2 = b.travar[0]
		draw_polyline(PackedVector2Array([c0 + Vector2(-30, 0) * e, c0 + Vector2(0, -28) * e, c0 + Vector2(30, 0) * e]), Color.WHITE, 5.0 * e, true)
		draw_rect(Rect2(c0 + Vector2(-20, 0) * e, Vector2(40, 26) * e), Color.WHITE, false, 5.0 * e)
	else:
		draw_arc(b.travar[0], 26 * e, 0, TAU, 32, ct, 4.0 * e, true)
	for q in ([] if j.solo else [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]):
		draw_line(b.travar[0] + q * 14 * e, b.travar[0] + q * 38 * e, ct, 4.0 * e, true)
	_texto(b.travar[0] + Vector2(0, -64 * e), "RECONSTRUIR" if j.solo else "MIRA AUTOMÁTICA" if tr else "MIRA LIVRE", int(20 * e))
	# zoom
	for n in ["mais", "menos"]:
		draw_circle(b[n][0], b[n][1], Color(0.08, 0.05, 0.16, 0.7))
		draw_line(b[n][0] - Vector2(16 * e, 0), b[n][0] + Vector2(16 * e, 0), Color.WHITE, 5.0 * e)
	draw_line(b.mais[0] - Vector2(0, 16 * e), b.mais[0] + Vector2(0, 16 * e), Color.WHITE, 5.0 * e)
	# sair
	draw_circle(b.sair[0], b.sair[1], Color(0.08, 0.05, 0.16, 0.7))
	for q in [Vector2(1, 1), Vector2(1, -1)]:
		draw_line(b.sair[0] - q * 13 * e, b.sair[0] + q * 13 * e, Color.WHITE, 5.0 * e, true)


func _texto(p: Vector2, t: String, tam: int) -> void:
	var f := ThemeDB.fallback_font
	draw_string_outline(f, p - Vector2(1500, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 3000, tam, 6, Color(0.05, 0.02, 0.1, 0.9))
	draw_string(f, p - Vector2(1500, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 3000, tam, Color.WHITE)
