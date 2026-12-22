extends Node
## Cataclismo Arcano — duelo PvP 3D de magos em terceira pessoa.
## Tudo se destrói: casas, árvores e até o chão. 9 magias gigantescas.

const VITORIAS := 3
const DIRS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

var mundo: Node3D
var cons: Construtor
var feiticos: Feiticos
var magos: Array = []
var corpos: Array = []
var predios: Array = []
var terreno: Terreno
var agua: Agua
var textos: Array = []          # [pos 3D, texto, vida, cor]
var estado := "menu"            # menu | luta | fim
var modo_local := false
var placar := [0, 0]
var tempo := 0.0
var msg := ""
var msg_t := 0.0
var anuncio := ""
var anuncio_t := 0.0
var anuncio_k := 0
var anuncio_cor := Color.WHITE
var teste_sem_bot := false
var usado := false             # o vilarejo já foi destruído nesta partida

var telas: Array = []           # [Control, SubViewportContainer, SubViewport, Camera3D, Hud]
var tremor := [0.0, 0.0]
var _ant := {}                  # estado anterior de botões (bordas)
var _limpar_t := 0.0
var toque: Toque                # só existe no celular


func _ready() -> void:
	randomize()
	if Arte.leve:
		Engine.max_physics_steps_per_frame = 3   # aparelho lento: câmera lenta em vez de travar
	for i in 2:
		var tela := Control.new()
		tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tela)
		var cont := SubViewportContainer.new()
		cont.stretch = true
		cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cont.set_anchors_preset(Control.PRESET_FULL_RECT)
		tela.add_child(cont)
		var vp := SubViewport.new()
		vp.msaa_3d = Viewport.MSAA_2X
		vp.positional_shadow_atlas_size = 1024
		if Arte.leve:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.positional_shadow_atlas_size = 0
			vp.scaling_3d_scale = 0.75
			vp.mesh_lod_threshold = 5.0
		cont.add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 66.0
		cam.far = 700.0
		vp.add_child(cam)
		cam.current = true
		var hud := Hud.new()
		hud.j = self
		hud.idx = i
		hud.cam = cam
		hud.set_anchors_preset(Control.PRESET_FULL_RECT)
		tela.add_child(hud)
		telas.append([tela, cont, vp, cam, hud])
	if Arte.toque:
		toque = Toque.new()
		toque.j = self
		toque.set_anchors_preset(Control.PRESET_FULL_RECT)
		telas[0][0].add_child(toque)
	mundo = Node3D.new()
	telas[0][2].add_child(mundo)
	feiticos = Feiticos.new(self)
	add_child(feiticos)
	_criar_mundo()
	_layout()
	get_viewport().size_changed.connect(_layout)


func _criar_mundo() -> void:
	cons = Construtor.new(self)
	cons.construir()
	var cores := [Color(0.1, 0.36, 0.42), Color(0.55, 0.08, 0.1)]
	var nomes := ["Arquimago Jade", "Feiticeira Rubra"]
	var spawns := [Vector3(-4, 0, 44), Vector3(6, 0, -46)]
	for i in 2:
		var m := Mago.new()
		mundo.add_child(m)
		m.montar(self, i, cores[i], nomes[i])
		var s: Vector3 = spawns[i]
		s.y = cons.altura(s.x, s.z) + 1.0
		m.spawn = s
		m.global_position = s
		m.yaw = PI if i == 1 else 0.0
		m.mag = 0
		m.bot = true
		magos.append(m)


func _layout() -> void:
	var t := get_viewport().get_visible_rect().size
	var dividir := modo_local and estado != "menu"
	var w := t.x / 2.0 if dividir else t.x
	telas[0][0].position = Vector2.ZERO
	telas[0][0].size = Vector2(w, t.y)
	telas[1][0].visible = dividir
	telas[1][2].render_target_update_mode = SubViewport.UPDATE_ALWAYS if dividir else SubViewport.UPDATE_DISABLED
	if dividir:
		telas[1][0].position = Vector2(w, 0)
		telas[1][0].size = Vector2(w, t.y)


# ------------------------------------------------------------ partida

func _recriar() -> void:
	for e in feiticos.ativos:
		if e.has("no") and is_instance_valid(e.no):
			e.no.queue_free()
	feiticos.ativos.clear()
	magos.clear()
	corpos.clear()
	predios.clear()
	feiticos.queimando.clear()
	textos.clear()
	var velho := mundo
	velho.name = "velho"
	telas[0][2].remove_child(velho)
	velho.queue_free()
	mundo = Node3D.new()
	telas[0][2].add_child(mundo)
	_criar_mundo()


func iniciar(local: bool) -> void:
	if usado:
		_recriar()
	usado = true
	modo_local = local
	estado = "luta"
	placar = [0, 0]
	magos[0].bot = false
	magos[1].bot = not local
	for m in magos:
		m.renascer()
	magos[0].yaw = 0.0
	magos[1].yaw = PI
	if not teste_sem_bot and not toque:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_layout()
	aviso("LUTEM!")


func voltar_menu() -> void:
	_recriar()
	usado = false
	estado = "menu"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for m in magos:
		m.bot = true
		m.renascer()
	_layout()


func aviso(t: String, d := 2.0) -> void:
	msg = t
	msg_t = d


func anunciar_magia(m: Mago, k: int) -> void:
	anuncio = Mago.MAGIAS[k].nome.to_upper() + "!"
	anuncio_t = 1.6
	anuncio_k = k
	anuncio_cor = Mago.MAGIAS[k].cor


func outro(m: Mago) -> Mago:
	return magos[1 - m.idx]


func dano(m: Mago, v: float, dono) -> void:
	if not m.vivo or v <= 0.0:
		return
	if dono == m:
		v *= 0.3
	m.hp -= v
	if v >= 3.0:
		textos.append([m.global_position + Vector3(randf_range(-0.5, 0.5), 2.4, 0), str(int(round(v))), 1.0, Color(1, 0.85, 0.3)])
	if m.hp <= 0.0:
		nocaute(m, dono)


func nocaute(m: Mago, _dono) -> void:
	if not m.vivo:
		return
	m.vivo = false
	m.visible = false
	m.velocity = Vector3.ZERO
	var p := m.global_position + Vector3(0, 1, 0)
	feiticos.particulas(p, 150, 1.5, feiticos.grad_cor(m.cor), 4.0, 14.0, 0.6, -6.0, 0.6)
	feiticos.flash(p, m.cor, 8.0, 15.0, 0.8)
	if estado == "luta":
		var o := outro(m)
		placar[o.idx] += 1
		if placar[o.idx] >= VITORIAS:
			aviso("", 0.0)
			estado = "fim"
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return
		aviso(o.nome.to_upper() + " DERRUBOU " + m.nome.to_upper() + "!", 2.5)
	get_tree().create_timer(3.0).timeout.connect(func():
		if estado != "fim":
			m.renascer())


# ------------------------------------------------------------ física do mundo

func liberar(b: RigidBody3D, vel: Vector3) -> void:
	if not is_instance_valid(b):
		return
	cons.tirar_do_lote(b)
	if b.freeze:
		b.freeze = false
		if b.has_meta("pred"):
			var pred: Dictionary = b.get_meta("pred")
			pred.cel.erase(b.get_meta("cel"))
			pred.sujo = true
			b.remove_meta("pred")
	b.sleeping = false
	if vel != Vector3.ZERO:
		b.apply_central_impulse(vel * b.mass)
		var t := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * b.mass * vel.length() * 0.12
		b.apply_torque_impulse(t)


func engolir(b: RigidBody3D) -> void:
	cons.tirar_do_lote(b)
	if b.has_meta("pred"):
		var pred: Dictionary = b.get_meta("pred")
		pred.cel.erase(b.get_meta("cel"))
		pred.sujo = true
	corpos.erase(b)
	b.queue_free()


func _desabar(pred: Dictionary) -> void:
	var cel: Dictionary = pred.cel
	var visto := {}
	var fila := []
	for c in cel:
		if c.y == 0:
			visto[c] = true
			fila.append(c)
	var i := 0
	while i < fila.size():
		var c: Vector3i = fila[i]
		i += 1
		for d in DIRS:
			var n: Vector3i = c + d
			if cel.has(n) and not visto.has(n):
				visto[n] = true
				fila.append(n)
	var soltar := []
	for c in cel:
		if not visto.has(c):
			soltar.append(cel[c])
	for b in soltar:
		liberar(b, Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))


func explosao(c: Vector3, raio: float, forca: float, dano_max: float, dono, cor: Color, fogo: bool, cratera := 0.0) -> void:
	if cratera > 0.0:
		cavar(c, raio * 0.6, cratera, int(raio * 1.2))
	for b in corpos:
		if not is_instance_valid(b):
			continue
		var d: float = b.global_position.distance_to(c)
		if d < raio:
			var f := 1.0 - d / raio
			var dirv: Vector3 = ((b.global_position - c).normalized() + Vector3(0, 0.6, 0)).normalized()
			liberar(b, dirv * forca * f * randf_range(0.6, 1.2))
	for m in magos:
		if not m.vivo:
			continue
		var d: float = (m.global_position + Vector3(0, 1, 0)).distance_to(c)
		if d < raio * 1.25:
			var f := 1.0 - d / (raio * 1.25)
			dano(m, dano_max * f, dono)
			var dirv: Vector3 = (m.global_position - c)
			dirv.y = 0
			m.empurrar(dirv.normalized() * forca * 0.7 * f + Vector3(0, 7.0 * f + 2.0, 0))
	feiticos.vfx_explosao(c, raio, cor, fogo)
	if fogo:
		queimar_grama(c, raio * 0.8)
	tremer_em(c, clampf(raio / 12.0, 0.2, 1.0))


func queimar_grama(c: Vector3, r: float) -> void:
	terreno.pintar(c, r, 1)


## Arranca o chão: cratera, torrões voando e tudo que estava em cima perde o apoio.
func cavar(c: Vector3, raio: float, prof: float, torroes := 0) -> void:
	if c.y > terreno.altura(c.x, c.z) + raio:
		return
	terreno.cavar(c, raio, prof)
	if agua.ativa:
		agua.ler_piso()
	for b in corpos:
		if is_instance_valid(b) and b.freeze and Vector2(b.global_position.x - c.x, b.global_position.z - c.z).length() < raio * 1.05 \
				and (not b.has_meta("pred") or b.get_meta("cel").y == 0):
			liberar(b, Vector3(0, 2, 0))
	for m in magos:
		m.global_position.y = maxf(m.global_position.y, terreno.altura(m.global_position.x, m.global_position.z) + 0.05)
	for k in (torroes / 2 if Arte.leve else torroes):
		var a := randf() * TAU
		var r := sqrt(randf()) * raio * 0.8
		var x := c.x + cos(a) * r
		var z := c.z + sin(a) * r
		var b: RigidBody3D = cons.objeto("torrao%d" % (k % 3), Vector3(x, terreno.altura(x, z) + 1.5, z), a, 3.0, Vector3(0.85, 0.85, 0.85), 0.0, randf_range(0.7, 1.6))
		b.remove_meta("infl")
		liberar(b, Vector3(cos(a), randf_range(1.2, 2.4), sin(a)) * randf_range(7.0, 15.0))


func tremer_em(c: Vector3, forca: float) -> void:
	for i in 2:
		var cam: Camera3D = telas[i][3]
		var d := cam.global_position.distance_to(c)
		tremor[i] = minf(1.2, tremor[i] + forca * clampf(1.0 - d / 120.0, 0.0, 1.0))


# ------------------------------------------------------------ laço

func _physics_process(dt: float) -> void:
	tempo += dt
	msg_t -= dt
	anuncio_t -= dt
	# recalcula no máximo um prédio por quadro, e cada um a cada 0,12 s
	for pred in predios:
		if pred.sujo and tempo > pred.get("prox", 0.0):
			pred.sujo = false
			pred.prox = tempo + 0.12
			_desabar(pred)
			break
	_limpar_t -= dt
	if _limpar_t <= 0.0:
		_limpar_t = 1.0
		var vivos := []
		var soltos := []
		for b in corpos:
			if is_instance_valid(b):
				if b.global_position.y < -30.0:
					b.queue_free()
				else:
					vivos.append(b)
					if not b.freeze:
						soltos.append(b)
		# muitos destroços: os que já pararam viram parte do cenário (continuam destrutíveis)
		if soltos.size() > (110 if Arte.leve else 260):
			for b in soltos:
				if b.linear_velocity.length() < 0.25 and not (agua.ativa and agua.fundura(b.global_position.x, b.global_position.z) > 0.2):
					b.freeze = true
		corpos = vivos
	for m in magos:
		if m.bot and estado != "menu":
			_bot(m, dt)
	_controles(dt)
	var k := 0
	while k < textos.size():
		textos[k][2] -= dt
		textos[k][0].y += 1.2 * dt
		if textos[k][2] <= 0.0:
			textos.remove_at(k)
		else:
			k += 1


func _process(dt: float) -> void:
	for i in 2:
		var cam: Camera3D = telas[i][3]
		tremor[i] = maxf(0.0, tremor[i] - 1.8 * dt)
		var t: Transform3D
		if estado == "menu":
			var a := tempo * 0.08
			var p := Vector3(cos(a) * 62.0, 26.0, sin(a) * 62.0)
			t = Transform3D(Basis(), p).looking_at(Vector3(0, 4, 0), Vector3.UP)
		else:
			t = magos[i].olho.global_transform
		var tr: float = tremor[i] * tremor[i]
		t.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tr * 0.6
		cam.global_transform = t


# ------------------------------------------------------------ controles

func _borda(nome: String, agora: bool) -> bool:
	var antes: bool = _ant.get(nome, false)
	_ant[nome] = agora
	return agora and not antes


## Botão voltar do Android.
func _notification(o: int) -> void:
	if o == NOTIFICATION_WM_GO_BACK_REQUEST:
		match estado:
			"menu":
				get_tree().quit()
			"fim":
				voltar_menu()
			_:
				toque.pedir_saida()
	elif (o == NOTIFICATION_APPLICATION_FOCUS_OUT or o == NOTIFICATION_APPLICATION_PAUSED) and toque:
		toque.soltar()


func _input(ev: InputEvent) -> void:
	if toque and ev is InputEventMouse:
		return      # o Android também manda o toque como mouse
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match estado:
			"menu":
				if ev.physical_keycode in [KEY_1, KEY_KP_1, KEY_ENTER]:
					iniciar(false)
				elif ev.physical_keycode in [KEY_2, KEY_KP_2]:
					iniciar(true)
			"fim":
				if ev.physical_keycode == KEY_ENTER or ev.physical_keycode == KEY_R:
					iniciar(modo_local)
				elif ev.physical_keycode == KEY_ESCAPE:
					voltar_menu()
			"luta":
				if ev.physical_keycode == KEY_ESCAPE:
					if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
						Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					else:
						voltar_menu()
				elif ev.physical_keycode >= KEY_1 and ev.physical_keycode <= KEY_9:
					magos[0].mag = ev.physical_keycode - KEY_1
	if estado != "luta":
		if ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START:
			if estado == "menu":
				iniciar(false)
			else:
				iniciar(modo_local)
		return
	var m: Mago = magos[0]
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		m.yaw -= ev.relative.x * 0.0028
		m.pitch = clampf(m.pitch - ev.relative.y * 0.0028, -1.2, 0.6)
	elif ev is InputEventMouseButton and ev.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			m.tentar_lancar(m.mag, mira(0))
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			m.mag = (m.mag + Mago.MAGIAS.size() - 1) % Mago.MAGIAS.size()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			m.mag = (m.mag + 1) % Mago.MAGIAS.size()


func _controles(dt: float) -> void:
	if estado != "luta":
		return
	# J1: teclado (e o controle 0 quando joga contra o computador)
	var m: Mago = magos[0]
	var mv := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if Input.is_physical_key_pressed(KEY_SPACE):
		m.entrada.pular = true
	var dev_j1 := 0 if not modo_local else 1
	mv += _joy(m, dev_j1, dt, "j1")
	if toque:
		mv += toque.mover
		if toque.pular:
			m.entrada.pular = true
	m.entrada.mover = mv.limit_length(1.0)
	if modo_local:
		var m2: Mago = magos[1]
		m2.entrada.mover = _joy(m2, 0, dt, "j2").limit_length(1.0)


func _joy(m: Mago, dev: int, dt: float, chave: String) -> Vector2:
	if not dev in Input.get_connected_joypads():
		return Vector2.ZERO
	var mv := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y))
	if mv.length() < 0.2:
		mv = Vector2.ZERO
	var ol := Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y))
	if ol.length() > 0.15:
		m.yaw -= ol.x * 2.8 * dt
		m.pitch = clampf(m.pitch - ol.y * 2.0 * dt, -1.2, 0.6)
	if Input.is_joy_button_pressed(dev, JOY_BUTTON_A):
		m.entrada.pular = true
	if _borda(chave + "rt", Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or Input.is_joy_button_pressed(dev, JOY_BUTTON_X)):
		m.tentar_lancar(m.mag, mira(m.idx))
	if _borda(chave + "lb", Input.is_joy_button_pressed(dev, JOY_BUTTON_LEFT_SHOULDER)):
		m.mag = (m.mag + Mago.MAGIAS.size() - 1) % Mago.MAGIAS.size()
	if _borda(chave + "rb", Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER)):
		m.mag = (m.mag + 1) % Mago.MAGIAS.size()
	return mv


## Ponto do mundo no centro da mira do jogador i.
func mira(i: int) -> Vector3:
	var cam: Camera3D = telas[i][3]
	var de := cam.global_position
	var dir := -cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(de, de + dir * 220.0)
	q.exclude = [magos[i].get_rid()]
	var r := mundo.get_world_3d().direct_space_state.intersect_ray(q)
	if r:
		return r.position
	return de + dir * 90.0


# ------------------------------------------------------------ computador

func _bot(m: Mago, dt: float) -> void:
	if not m.vivo or teste_sem_bot:
		m.entrada.mover = Vector2.ZERO
		return
	var o := outro(m)
	var para := o.global_position - m.global_position
	para.y = 0
	var d := para.length()
	m.yaw = lerp_angle(m.yaw, atan2(-para.x, -para.z), 4.0 * dt)
	m.pitch = -0.15
	var quer := Vector3.ZERO
	if d > 30.0:
		quer += para.normalized()
	elif d < 15.0:
		quer -= para.normalized()
	quer += para.normalized().cross(Vector3.UP) * sin(tempo * 0.6 + m.idx * 2.0) * 0.8
	for e in feiticos.ativos:
		var c = e.get("pos", e.get("b", null))
		if c is Vector3 and e.get("dono") != m:
			var fuga: Vector3 = m.global_position - c
			fuga.y = 0
			if fuga.length() < 16.0:
				quer += fuga.normalized() * 2.0
	var local := Basis(Vector3.UP, m.yaw).inverse() * quer
	m.entrada.mover = Vector2(local.x, local.z).limit_length(1.0)
	if m.is_on_wall() or randf() < 0.004:
		m.entrada.pular = true
	m.bot_t -= dt
	if m.bot_t <= 0.0 and o.vivo:
		m.bot_t = randf_range(1.4, 3.0)
		var opcoes := []
		for k in Mago.MAGIAS.size():
			if m.pode_lancar(k):
				opcoes.append(k)
		if opcoes.size() > 0:
			var k: int = opcoes[randi() % opcoes.size()]
			m.mag = k
			var alvo := o.global_position + o.velocity * 0.5 + Vector3(0, 1, 0)
			m.tentar_lancar(k, alvo)


func circulo_conjurar(m: Mago, k: int) -> void:
	var cor: Color = Mago.MAGIAS[k].cor
	feiticos.circulo(Vector3(0, 1.5, -1.6), 1.3, cor, 0.7, 3.0, m.visual, true)
	feiticos.circulo(Vector3(0, 0.08, 0), 2.4, cor, 0.7, 1.5, m.visual)
	feiticos.particulas(m.ponta_cajado(), 40, 0.6, feiticos.grad_cor(cor), 1.0, 4.0, 0.3, 0.0, 0.3)
