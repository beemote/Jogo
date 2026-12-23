extends CanvasLayer
class_name Controles
# CONTROLES DO HERÓI — teclado (WASD/setas, Shift corre, F interage) e, no celular, o JOYSTICK como o do HTML (src/ui/hud.js → setupJoystick):
# aparece onde o dedo encostar na parte esquerda da tela (dados/game.json → camera.joystickArea: largura 40%, sem os 18% de cima), acompanha
# o dedo quando ele passa da borda e fica meio apagado (alphaParado) no canto quando ninguém está tocando. O joystick só anda; correr no
# celular é o botão 🏃 (liga/desliga — dono 25/10; game.json → player.corrida.joystickCorre volta o jeito antigo: puxar até a borda corre).
# O resto da HUD (barra de habilidades, poções, janelas) entra na Etapa 10.

signal interagir                   # F (ou tocar no botão de interação — Etapa 10)

static var joy := Vector2.ZERO     # -1..1 (o dedo no joystick)
static var correr_toque := false   # botão 🏃 ligado
static var toque := false          # o aparelho é de toque (mostra joystick e botão)
static var travado := false        # digitando no chat / janela aberta: o teclado não anda

var _base: Control
var _dedo := -1
var _flutua := false
var _centro := Vector2.ZERO
var _botao: Button

func _ready() -> void:
	layer = 50
	toque = toque or DisplayServer.is_touchscreen_available()
	_base = Control.new()
	_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.draw.connect(_desenhar)
	add_child(_base)
	_botao = Button.new()
	_botao.text = "Correr"
	_botao.toggle_mode = true
	_botao.focus_mode = Control.FOCUS_NONE
	_botao.add_theme_font_override("font", Nome.fonte(true))
	_botao.add_theme_font_size_override("font_size", 30)
	_botao.toggled.connect(func(v): correr_toque = v)
	add_child(_botao)
	get_viewport().size_changed.connect(_posicionar)
	_posicionar()

static func cfg_area() -> Dictionary:
	return Dados.obter("game").get("camera", {}).get("joystickArea", {})

# direção pedida agora (teclado ou joystick), tamanho até 1
static var inverte_ate := 0        # Controles Invertidos (chefe Morpheia): até este instante o personagem anda para o lado oposto

static var auto := Vector2.ZERO      # andar sozinho até o alcance da habilidade engatilhada (combate_cliente.gd); mexer cancela

static func vetor() -> Vector2:
	var v0 := Vista.girado(_vetor())   # "para cima" é para onde a câmera olha
	if v0 == Vector2.ZERO:
		v0 = auto
	return -v0 if Time.get_ticks_msec() < inverte_ate else v0

static func _vetor() -> Vector2:
	if joy != Vector2.ZERO:
		return joy
	if travado:
		return Vector2.ZERO
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1
	return v

static func quer_correr() -> bool:
	var C: Dictionary = Dados.obter("game").get("player", {}).get("corrida", {})
	var borda: bool = C.get("joystickCorre", false) == true and joy.length() >= float(C.get("joystickBorda", 0.92))
	var tecla := OS.find_keycode_from_string(str(C.get("tecla", "SHIFT")).capitalize())
	return correr_toque or borda or (not travado and (Input.is_physical_key_pressed(tecla) or Input.is_physical_key_pressed(KEY_SHIFT)))

# ---------------------------------------------------------------- joystick
func _raio() -> float:   # 150 px de 390 no celular do HTML (data-ctrl toque) = 38% da altura
	return _base.size.y * 0.19

func _canto() -> Vector2:
	var r := _raio()
	return Vector2(40.0 / 390.0 * _base.size.y + r, _base.size.y - 36.0 / 390.0 * _base.size.y - r)

func _posicionar() -> void:
	var h := _base.size.y
	_botao.size = Vector2(h * 0.2, h * 0.11)
	_botao.position = Vector2(_base.size.x - _botao.size.x - h * 0.05, h * 0.5)
	_botao.visible = false   # o correr do celular fica na barra de ação, ao lado das poções (cliente/ui/barra_habilidades.gd), como no HTML
	if not _flutua:
		_centro = _canto()
	_base.queue_redraw()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		toque = true
		var A := cfg_area()
		if e.pressed and _dedo == -1:
			var perto_base: bool = e.position.distance_to(_canto()) <= _raio() + float(Dados.obter("game").get("camera", {}).get("joystickFolgaPx", 45))
			var na_area: bool = A.get("ativo", true) != false and e.position.x <= _base.size.x * float(A.get("largura", 0.4)) and e.position.y >= _base.size.y * float(A.get("topoLivre", 0.18))
			if (perto_base or na_area) and not _botao.get_global_rect().has_point(e.position):
				_dedo = e.index
				_flutua = na_area and not perto_base
				if _flutua:
					_centro = Vector2(maxf(_raio() + 4, e.position.x), minf(_base.size.y - _raio() - 4, e.position.y))
				_mexer(e.position)
				get_viewport().set_input_as_handled()
		elif not e.pressed and e.index == _dedo:
			_soltar()
	elif e is InputEventScreenDrag and e.index == _dedo:
		_mexer(e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F and not travado:
		interagir.emit()

func _mexer(p: Vector2) -> void:
	var mx := _raio() - 12.0 / 75.0 * _raio()
	var d := p - _centro
	if d.length() > mx:
		if _flutua and cfg_area().get("acompanha", true) != false:   # dono 27/10: puxar além da borda arrasta a base junto com o dedo
			_centro += d - d.normalized() * mx
		d = d.normalized() * mx
	joy = d / mx
	_base.queue_redraw()

func _soltar() -> void:
	_dedo = -1
	_flutua = false
	joy = Vector2.ZERO
	_centro = _canto()
	_base.queue_redraw()

func _desenhar() -> void:
	if not toque:
		return
	var r := _raio()
	var a := 1.0 if _dedo != -1 else float(cfg_area().get("alphaParado", 0.45))
	var mx := r - 12.0 / 75.0 * r
	_base.draw_circle(_centro, r, Color(0.04, 0.055, 0.09, 0.35 * a))
	_base.draw_arc(_centro, r, 0, TAU, 64, Color(0.29, 0.4, 0.59, 0.7 * a), 2.0, true)
	var k := _centro + joy * mx
	_base.draw_circle(k, r * 0.4, Color(0.04, 0.055, 0.09, 0.9 * a))
	_base.draw_arc(k, r * 0.4, 0, TAU, 48, Color(0.55, 0.65, 0.85, a), 3.0, true)
