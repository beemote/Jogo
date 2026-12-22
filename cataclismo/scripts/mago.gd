class_name Mago
extends CharacterBody3D
## Um mago em terceira pessoa: anda, pula, mira com a câmera e conjura.

const MAGIAS := [
	{"nome": "Bola de Fogo Colossal", "custo": 25, "recarga": 1.2, "cor": Color(1.0, 0.5, 0.1)},
	{"nome": "Inverno Eterno", "custo": 35, "recarga": 4.0, "cor": Color(0.45, 0.85, 1.0)},
	{"nome": "Sopro do Titã", "custo": 20, "recarga": 2.0, "cor": Color(0.85, 1.0, 0.95)},
	{"nome": "Floresta Instantânea", "custo": 35, "recarga": 5.0, "cor": Color(0.35, 0.95, 0.3)},
	{"nome": "Meteoro", "custo": 55, "recarga": 8.0, "cor": Color(1.0, 0.35, 0.1)},
	{"nome": "Buraco Negro", "custo": 70, "recarga": 12.0, "cor": Color(0.7, 0.3, 1.0)},
	{"nome": "Tornado", "custo": 50, "recarga": 10.0, "cor": Color(0.8, 0.85, 0.9)},
	{"nome": "Fúria do Céu", "custo": 40, "recarga": 6.0, "cor": Color(0.7, 0.85, 1.0)},
	{"nome": "Dilúvio", "custo": 60, "recarga": 11.0, "cor": Color(0.25, 0.65, 1.0)},
]
## Área atingida por cada magia, para a marca no chão: raio do círculo, ou [comprimento, meia largura no fim].
const AREAS := [13.0, 18.0, [58.0, 32.0], 16.0, 24.0, 20.0, 10.0, 13.0, [62.0, 24.0]]
## Quanto a mira automática adianta o alvo que está andando (segundos).
const ADIANTA := [0.45, 1.0, 0.5, 0.9, 2.4, 0.8, 0.5, 1.1, 0.5]
const ALCANCE := 70.0
const VEL := 7.5
const PULO := 9.0
const GRAV := 22.0
const TEMPO_CONJURAR := 0.45

var idx := 0
var jogo
var cor := Color.WHITE
var nome := ""
var hp := 100.0
var mana := 100.0
var vivo := true
var mag := 0
var recargas := []
var yaw := 0.0
var pitch := -0.3
var congelado := 0.0
var conjurando := -1
var conj_t := 0.0
var conj_alvo := Vector3.ZERO
var bot := false
var bot_t := 1.0
var entrada := {"mover": Vector2.ZERO, "pular": false}
var olho: Node3D           # onde fica a câmera (seguida pela Camera3D da tela)
var braco: SpringArm3D
var visual: Node3D
var cristal: Node3D          # ponta do cajado (presa ao osso)
var corpo_vis: MeshInstance3D
var sup_cristal := -1
var arvore_anim: AnimationTree
var luz: OmniLight3D
var gelo_vis: MeshInstance3D
var _mov := 0.0
var _voo := 0.0
var pos_ant := Vector3.ZERO    # posição no passo de física anterior (para suavizar o desenho)
var spawn := Vector3.ZERO


func montar(jogo_, i: int, cor_: Color, nome_: String) -> void:
	jogo = jogo_
	idx = i
	cor = cor_
	nome = nome_
	for k in MAGIAS.size():
		recargas.append(0.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.4
	_montar_visual()
	var piv := Node3D.new()
	piv.name = "piv"
	piv.position = Vector3(0, 1.7, 0)
	add_child(piv)
	braco = SpringArm3D.new()
	braco.spring_length = 9.0
	braco.collision_mask = 2
	braco.margin = 0.3
	braco.position = Vector3(1.0, 0.35, 0)
	braco.add_excluded_object(get_rid())
	piv.add_child(braco)
	olho = Node3D.new()
	braco.add_child(olho)


## Personagem modelado e animado no Blender (arte/mago_blender.py).
func _montar_visual() -> void:
	visual = load("res://modelos/%s%s.glb" % [["mago_jade", "mago_rubra"][idx], "_leve" if Arte.leve else ""]).instantiate()
	add_child(visual)
	corpo_vis = visual.find_children("*", "MeshInstance3D", true, false)[0]
	for k in corpo_vis.mesh.get_surface_count():
		var m: StandardMaterial3D = corpo_vis.mesh.surface_get_material(k)
		m.vertex_color_use_as_albedo = true
		m.metallic = minf(m.metallic, 0.25)
		if m.resource_name == "cristal":
			sup_cristal = k
	var esq: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0]
	var preso := BoneAttachment3D.new()
	esq.add_child(preso)
	preso.bone_name = "cajado"
	cristal = Node3D.new()
	cristal.position = Vector3(0, 0.92, 0)
	preso.add_child(cristal)
	luz = OmniLight3D.new()
	luz.omni_range = 3.5
	cristal.add_child(luz)
	_montar_animacao(esq)
	# cristal de gelo (aparece quando congelado)
	gelo_vis = Modelos.peca("prisao")
	var gmat := Arte.shader("gelo_claro")
	gelo_vis.material_override = gmat
	gelo_vis.visible = false
	add_child(gelo_vis)


## Mistura: parado <-> correr <-> no ar, e a conjuração por cima só do tronco para cima.
func _montar_animacao(esq: Skeleton3D) -> void:
	var ap: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ["parado", "correr", "ar"]:
		ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var t := AnimationNodeBlendTree.new()
	for n in ["parado", "correr", "ar", "magia"]:
		var no := AnimationNodeAnimation.new()
		no.animation = n
		t.add_node(n, no)
	t.add_node("mover", AnimationNodeBlend2.new())
	t.add_node("voo", AnimationNodeBlend2.new())
	var tiro := AnimationNodeOneShot.new()
	tiro.fadein_time = 0.08
	tiro.fadeout_time = 0.25
	tiro.filter_enabled = true
	var a := ap.get_animation("magia")
	for k in a.get_track_count():
		var c := a.track_get_path(k)
		var osso := String(c.get_concatenated_subnames())
		if not (osso.begins_with("coxa") or osso.begins_with("canela") or osso.begins_with("pe_") or osso == "quadril"):
			tiro.set_filter_path(c, true)
	t.add_node("conjurar", tiro)
	t.connect_node("mover", 0, "parado")
	t.connect_node("mover", 1, "correr")
	t.connect_node("voo", 0, "mover")
	t.connect_node("voo", 1, "ar")
	t.connect_node("conjurar", 0, "voo")
	t.connect_node("conjurar", 1, "magia")
	t.connect_node("output", 0, "conjurar")
	arvore_anim = AnimationTree.new()
	arvore_anim.tree_root = t
	arvore_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	ap.get_parent().add_child(arvore_anim)
	arvore_anim.anim_player = arvore_anim.get_path_to(ap)
	arvore_anim.active = true


func renascer() -> void:
	global_position = spawn
	velocity = Vector3.ZERO
	hp = 100.0
	mana = 100.0
	vivo = true
	congelado = 0.0
	conjurando = -1
	visible = true
	for k in recargas.size():
		recargas[k] = 0.0


func empurrar(v: Vector3) -> void:
	velocity += v


func pode_lancar(k: int) -> bool:
	return vivo and conjurando < 0 and congelado <= 0.0 and recargas[k] <= 0.0 and mana >= MAGIAS[k].custo


func tentar_lancar(k: int, alvo: Vector3) -> bool:
	if not pode_lancar(k):
		return false
	mana -= MAGIAS[k].custo
	recargas[k] = MAGIAS[k].recarga if not jogo.solo else 0.6
	conjurando = k
	conj_t = TEMPO_CONJURAR
	conj_alvo = alvo
	jogo.circulo_conjurar(self, k)
	arvore_anim.set("parameters/conjurar/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	return true


## Desenho suave entre dois passos de física; devolve o deslocamento usado pela câmera.
func suavizar(f: float) -> Vector3:
	get_node("piv").rotation = Vector3(0, yaw, 0)
	braco.rotation.x = pitch
	var d := pos_ant - global_position
	d = d * (1.0 - f) if d.length() < 3.0 else Vector3.ZERO
	visual.position = d
	return d


func ponta_cajado() -> Vector3:
	return cristal.global_position


func frente() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func _physics_process(dt: float) -> void:
	if not vivo:
		return
	mana = minf(100.0, mana + 11.0 * dt) if not jogo.solo else 100.0
	for k in recargas.size():
		recargas[k] = maxf(0.0, recargas[k] - dt)
	congelado = maxf(0.0, congelado - dt)
	gelo_vis.visible = congelado > 0.0
	pos_ant = global_position
	# zoom: quanto mais longe, mais alta e mais atrás do mago fica a câmera
	var z: float = jogo.zoom[idx]
	braco.spring_length = lerpf(braco.spring_length, z, minf(1.0, 10.0 * dt))
	braco.position.y = 0.35 + braco.spring_length * 0.07
	var m: Vector2 = entrada.mover if congelado <= 0.0 else Vector2.ZERO
	var dir := Basis(Vector3.UP, yaw) * Vector3(m.x, 0, m.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var alvo_v := dir * VEL * (0.4 if conjurando >= 0 else 1.0)
	# nadar: a água segura a queda, empurra para cima e deixa lento
	var agua: Agua = jogo.agua
	var fundo := agua.fundura(global_position.x, global_position.z)
	var submerso := agua.superficie(global_position.x, global_position.z) - global_position.y - 1.1 if fundo > 0.5 else 0.0
	if fundo > 0.5 and submerso > -0.6:
		alvo_v *= 0.6
	var hv := Vector2(velocity.x, velocity.z)
	var ac := 45.0 if is_on_floor() else 14.0
	if hv.length() > VEL * 1.3:
		ac = 9.0 if is_on_floor() else 2.0
	hv = hv.move_toward(Vector2(alvo_v.x, alvo_v.z), ac * dt)
	velocity.x = hv.x
	velocity.z = hv.y
	velocity.y -= GRAV * dt
	if submerso > 0.0:
		velocity.y = lerpf(velocity.y + GRAV * dt, minf(submerso * 4.0, 5.0), 5.0 * dt)
		if entrada.pular:
			velocity.y = PULO * 0.8
	if entrada.pular and is_on_floor() and congelado <= 0.0:
		velocity.y = PULO
	entrada.pular = false
	move_and_slide()
	var d2 := Vector2(global_position.x, global_position.z)
	if d2.length() > 74.0:
		d2 = d2.normalized() * 74.0
		global_position.x = d2.x
		global_position.z = d2.y
	# visual: vira para onde mira quando conjura ou anda
	var olhar := yaw
	if dir.length() > 0.1 and conjurando < 0:
		olhar = atan2(-dir.x, -dir.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, olhar, 12.0 * dt)
	var andando := dir.length() > 0.1 and is_on_floor()
	var s12 := minf(1.0, 11.0 * dt)
	_mov = lerpf(_mov, clampf(Vector2(velocity.x, velocity.z).length() / VEL, 0.0, 1.0) if andando else 0.0, s12)
	_voo = lerpf(_voo, 0.0 if is_on_floor() else 1.0, s12)
	arvore_anim.set("parameters/mover/blend_amount", _mov)
	arvore_anim.set("parameters/voo/blend_amount", _voo)
	arvore_anim.active = congelado <= 0.0
	var cor_mag: Color = MAGIAS[mag].cor
	var cmat: StandardMaterial3D = jogo.cons.mat(cor_mag, 0.2, 2.5)
	corpo_vis.set_surface_override_material(sup_cristal, cmat)
	luz.light_color = cor_mag
	if conjurando >= 0:
		luz.light_energy = 4.0
		conj_t -= dt
		if conj_t <= 0.0:
			var k := conjurando
			conjurando = -1
			jogo.feiticos.lancar(self, k, conj_alvo)
	else:
		luz.light_energy = 0.5
	if global_position.y < -25.0:
		jogo.nocaute(self, -1)
