extends CharacterBody2D
class_name Heroi
# O PERSONAGEM DO JOGADOR andando (como o update() de src/scenes/OpenWorldScene.js e InteriorScene.js do HTML), com a física do Godot:
#   • corpo = caixinha de 14×10 px nos pés (a "zone" do HTML); bate nas paredes do mapa (camada COL de cada pedaço), nos NPCs e nas
#     paredes/móveis da sala — tudo StaticBody2D/TileMapLayer na camada de física Mundo.CAMADA_MAPA; move_and_slide desliza na parede
#   • velocidade = dados/game.json → player.speedPx (dentro do prédio × 0,8, como o HTML); joystick puxado pela metade = metade da velocidade
#   • CORRIDA COM FÔLEGO (src/scenes/Corrida.js): Shift (PC) ou botão 🏃 (celular) corre player.corrida.mult × mais rápido; o fôlego cheio
#     dura duracaoMs correndo, recupera em recuperaMs; se acaba, só corre de novo cheio. Barrinha acima da cabeça enquanto não está cheia.
#   • COLISÃO MACIA (src/scenes/Colisao.js, dono 17/10): não entra em outro jogador (nem em monstro, Etapa 5) — quem encosta é
#     empurrado devagar para o lado; o empurrão nunca passa da velocidade normal (o servidor confere a velocidade). game.json → colisao
# Posição: o nó fica no PÉ do desenho (Y-sort certo); `pos()` devolve o meio da caixinha = a posição do jogador no HTML e no servidor.

signal andou(pos: Vector2)

const CAIXA := Vector2(14, 10)
var boneco: Boneco
var dentro := false          # dentro de um prédio (anda 0,8×, sempre na frente dos móveis)
var folego := 1.0
var cansado := false
var correndo := false
var parado := false          # morto, conversando, julgamento… (não anda)
var mult := 1.0              # outros efeitos de velocidade (Etapas 5–9: carga, comida, lentidão, Pressa…)
var limite := Rect2()
var voando := false          # montaria voadora: sem colisão com o mapa (só a beirada dele)
var montado := false         # num veículo de terra: sem corrida (a velocidade vem do veículo — cliente/veiculos_cliente.gd)
var circulos := Callable()   # quem está perto para a colisão macia: () -> [[posição, raio, id], …] (cliente/personagem/outros.gd)
var jid := ""                # o meu id no servidor (desempate de quem vai para que lado)
var _barra: Node2D

func _init() -> void:
	collision_layer = 0                 # ninguém bate no herói pela física (os outros usam a colisão macia — src/scenes/Colisao.js)
	collision_mask = Mundo.CAMADA_MAPA
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var f := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = CAIXA
	f.shape = s
	f.position = Vector2(0, -CAIXA.y / 2)
	add_child(f)
	boneco = Boneco.new()
	boneco.name = "Boneco"
	add_child(boneco)
	_barra = Node2D.new()
	_barra.z_index = 20
	_barra.draw.connect(_desenhar_barra)
	add_child(_barra)

func vestir(cid: String) -> void:
	boneco.montar(cid, 1.0, 2.0)   # herói: pé 2 px acima do fim do bbox (Actor do HTML)

# posição do jogador (meio da caixinha do pé) — a mesma conta do HTML/servidor
func pos() -> Vector2:
	return position - Vector2(0, CAIXA.y / 2)

func por_em(p: Vector2) -> void:
	position = p + Vector2(0, CAIXA.y / 2)
	velocity = Vector2.ZERO

static func cfg_corrida() -> Dictionary:
	return Dados.obter("game").get("player", {}).get("corrida", {})

func velocidade_base() -> float:
	return float(Dados.obter("game").get("player", {}).get("speedPx", 140)) * (0.8 if dentro else 1.0) * mult

func _physics_process(d: float) -> void:
	var v := Controles.vetor() if not parado else Vector2.ZERO
	var tam := minf(1.0, v.length())
	var manual := tam > 0.0
	var corre := _corrida(manual and not dentro and not montado, d)
	var vel := velocidade_base() * (float(cfg_corrida().get("mult", 1.6)) if corre else 1.0)
	var K3 := CorpoVivo.cfg()   # ganha e perde velocidade em um instante, em vez de ligar e desligar
	velocity = velocity.move_toward(v.normalized() * vel * tam if manual else Vector2.ZERO, vel * d / maxf(0.001, float(K3.get("arrancaS" if manual else "freiaS", 0.1)))) if not parado else Vector2.ZERO
	_colisao_macia(velocidade_base(), d)
	var antes := position
	_desencalhar(d)
	move_and_slide()
	if voando and limite.size.x > 0:
		position = position.clamp(limite.position, limite.end)
	if manual:
		boneco.virar(v.x, v.y)
		if not boneco.ocupado():
			boneco.tocar("run" if corre else "walk")
	elif not boneco.ocupado() and not parado:
		boneco.tocar("idle")
	if position != antes:
		andou.emit(pos())

# Apareceu dentro de uma peça (saiu do jogo ali antes, desceu da montaria, porta colada no prédio): vai para o lugar livre mais perto.
var _t_encalhe := 0.0
func _preso(em: Vector2, folga := -3.0) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var s := RectangleShape2D.new()
	s.size = CAIXA + Vector2(folga, folga)
	q.shape = s
	q.collision_mask = Mundo.CAMADA_MAPA
	q.transform = Transform2D(0, em - Vector2(0, CAIXA.y / 2))
	return get_world_2d().direct_space_state.intersect_shape(q, 1).size() > 0

func _desencalhar(d: float) -> void:
	_t_encalhe -= d
	if _t_encalhe > 0.0 or voando or parado or not visible or collision_mask == 0:
		return
	_t_encalhe = 0.25
	if not _preso(position):
		return
	for anel in range(1, 26):
		for a in 16:
			var p := position + Vector2.from_angle(PI / 2 + TAU * a / 16.0) * anel * 8.0
			if not _preso(p, 2.0):
				position = p
				return

# ---------------------------------------------------------------- colisão macia (colisaoEmpurrao / colisaoAplicar / colisaoAntecipa)
static func cfg_colisao() -> Dictionary:
	return Dados.obter("game").get("colisao", {})

func _colisao_macia(vel_max: float, d: float) -> void:
	var K := cfg_colisao()
	if K.get("ativo", true) == false or K.get("jogadores", true) == false or not circulos.is_valid() or parado:
		return
	var r := float(K.get("raioPersonagem", 10))
	var eu := pos()
	var lista: Array = circulos.call()
	var emp := Vector2.ZERO
	var n := 0
	for c in lista:
		if c.size() > 3 and c[3]:   # monstro sólido: não empurra (só barra o passo, abaixo)
			continue
		var dd: Vector2 = eu - c[0]
		var dist := dd.length()
		var mn: float = r + float(c[1])
		if dist >= mn:
			continue
		var u: Vector2
		if dist > 0.5:
			u = dd / dist
		else:   # exatamente no mesmo ponto: cada um vai para um lado (pela ordem dos ids)
			u = Vector2(-1 if jid < str(c[2]) else 1, 0)
		emp += u * (mn - dist)
		n += 1
	if n:   # sai da sobreposição em ~1/4 s, sem passar da velocidade máxima
		var e := emp * float(K.get("ganho", 4))
		var lim := float(K.get("empurraoMax", 140))
		if e.length() > lim:
			e = e.normalized() * lim
		velocity += e
		if vel_max > 0 and velocity.length() > vel_max:
			velocity = velocity.normalized() * vel_max
	if K.get("antecipar", true) == false or velocity == Vector2.ZERO:
		return
	var dt := minf(0.5, d)
	for c in lista:   # anda só até encostar (com o jogo lento o herói pulava por cima do outro num quadro)
		var dd: Vector2 = c[0] - eu
		var dist := dd.length()
		var mn: float = r + float(c[1])
		if dist < 0.5 or dist > mn + velocity.length() * dt:
			continue
		var u := dd / dist
		var ida := velocity.dot(u)
		if ida <= 0:
			continue
		var livre := maxf(0.0, dist - mn) / dt
		if ida <= livre:
			continue
		velocity -= u * (ida - livre)

# fôlego (src/scenes/Corrida.js → corridaTick); devolve se está correndo neste quadro
func _corrida(andando: bool, d: float) -> bool:
	var C := cfg_corrida()
	if C.get("ligado", true) == false:
		correndo = false
		_barra.visible = false
		return false
	var quer := andando and Controles.quer_correr()
	var corre := quer and not cansado and folego > 0
	if corre:
		folego = maxf(0.0, folego - d * 1000.0 / float(C.get("duracaoMs", 3000)))
		if folego <= 0:
			cansado = true
	else:
		folego = minf(1.0, folego + d * 1000.0 / float(C.get("recuperaMs", 4000)))
		if folego >= 1:
			cansado = false
	correndo = corre
	_barra.visible = folego < 1.0 and not parado
	_barra.queue_redraw()
	return corre

func _desenhar_barra() -> void:
	var B: Dictionary = cfg_corrida().get("barra", {})
	var w := float(B.get("larguraPx", 30))
	var h := float(B.get("alturaPx", 4))
	var alto := float(boneco.c.get("frame", 64)) * boneco.sprite.scale.y if boneco.sprite else 64.0
	var x := roundf(-w / 2)
	var y := roundf(-alto * float(B.get("alturaRel", 0.52)) - float(B.get("acimaPx", 4)))
	var cor := Color.hex((int(B.get("corCansado", 0xd0583a)) << 8) | 0xff) if cansado else Color.hex((int(B.get("cor", 0x7ad0f0)) << 8) | 0xff)
	_barra.draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), Color(0, 0, 0, 0.65))
	_barra.draw_rect(Rect2(x, y, w, h), Color8(0x1c, 0x24, 0x30))
	_barra.draw_rect(Rect2(x, y, roundf(w * folego), h), cor)
