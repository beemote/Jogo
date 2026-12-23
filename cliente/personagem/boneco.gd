extends Node2D
class_name Boneco
# O DESENHO DE UM PERSONAGEM (jogador, NPC, bicho, monstro, veículo) — como createCharacterAnims/Actor do HTML (src/scenes/Actors.js).
# dados/characters.json → characters.<cid>: folhas por animação (idle, walk, run, attack, hurt, death…) com `frame` (altura do quadro),
# `frameW` (largura, se diferente), `bbox` (onde o corpo está dentro do quadro), `scale`, `oneRow` (uma linha só: a mesma animação nas
# 4 direções), `dirOrder: "DULR"` (linhas baixo/cima/esquerda/direita), `dirs` (8 direções dos veículos), `framesPorLinha` (linha com
# menos quadros) e `ordemLinhas` (folha com as linhas noutra ordem).
# ELYNDRA 3D: o desenho virou um modelo 3D (Ator3D, cliente/mundo3d/ator.gd), mas quem usa o Boneco não mudou: montar, tocar, virar, dir,
# altura… O AnimatedSprite2D continua aqui invisível, só marcando o tempo dos golpes. Nome da animação: "<anim>:<direção>" (ex.: "walk:left").
# O ponto (0, 0) do nó é o PÉ do personagem (a origem do HTML: meio do bbox na largura, embaixo do bbox na altura).

const DIRS := ["down", "left", "right", "up"]

var cid := ""
var c: Dictionary = {}
var dir := "down"
var anim := ""
var sprite: AnimatedSprite2D
var altura := 0.0           # altura do corpo na tela (bbox × escala) — para pôr nome, barra de fôlego, balão
static var _cache := {}     # cid → SpriteFrames

static func dados(id: String) -> Dictionary:
	var d = Dados.obter("characters").get("characters", {}).get(id)
	if d is Dictionary:
		return d
	if not _so3d.has(id):   # criatura que só existe no 3D (montarias novas): os tempos padrão e a altura do modelo
		var f := Ator3D.ficha(id)
		var q := float(f.get("alt", 1.6)) * 16.0
		_so3d[id] = {} if f.is_empty() else {"frame": q, "bbox": [0, 0, q, q], "anims": {"idle": {"frames": 6, "fps": 6}, "walk": {"frames": 6, "fps": 10}, "run": {"frames": 6, "fps": 12}}}
	return _so3d[id]
static var _so3d := {}

static func existe(id: String) -> bool:
	return not dados(id).get("anims", {}).is_empty()

# as direções da folha (veículos v2: as 8 dos barcos e carroças, uma linha cada)
static func direcoes(cc: Dictionary) -> Array:
	return cc.get("dirs", DIRS)

# os TEMPOS das animações (a folha 2D dizia quantos quadros e a velocidade): um SpriteFrames sem desenho, só para saber quando um golpe
# termina. O desenho de verdade é o Ator3D (cliente/mundo3d/ator.gd).
static var _vazio: Texture2D
static func quadros(id: String) -> SpriteFrames:
	if _cache.has(id):
		return _cache[id]
	var cc := dados(id)
	if cc.is_empty():
		_cache[id] = null
		return null
	if _vazio == null:
		_vazio = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for nome in cc.get("anims", {}):
		var a: Dictionary = cc.anims[nome]
		for d in direcoes(cc):
			var k := "%s:%s" % [nome, d]
			sf.add_animation(k)
			sf.set_animation_speed(k, float(a.get("fps", 8)))
			sf.set_animation_loop(k, int(a.get("repeat", -1)) == -1)
			for q in maxi(1, int(a.get("frames", 1))):
				sf.add_frame(k, _vazio)
	_cache[id] = sf
	return sf

var ator: Ator3D            # o corpo em 3D (null = sem tela)
var sobe := 0.0             # metros acima do chão (voando, em cima do muro)
var montado: Boneco = null  # em cima de qual montaria está sentado
var pose := ""              # pose forçada (sentado, pescando, dormindo…): vale enquanto o personagem está parado
var pisca_ate := 0          # clarão do golpe até este instante
var golpe := ""              # o próximo golpe usa este movimento (golpe_giro, golpe_pesado, conjurar…)
var _vet := Vector2.ZERO    # direção exata do último virar()
var _vet_dir := ""
var _extra := 1.0
var _retrato: SubViewport   # numa janela: o corpo num visor próprio
const ANG := {"down": 0.0, "up": PI, "left": -PI / 2, "right": PI / 2, "S": 0.0, "N": PI, "O": -PI / 2, "L": PI / 2, "SE": PI / 4, "NE": 3 * PI / 4, "SO": -PI / 4, "NO": -3 * PI / 4}

# id = personagem; escala = 2 × scale do personagem × extra (escala da sala); pe = quantos pixels do quadro acima do fim do bbox fica o pé
func montar(id: String, extra := 1.0, pe := 1.0) -> bool:
	cid = id
	c = dados(id)
	_extra = extra
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		sprite.centered = false
		sprite.visible = false
		add_child(sprite)
	var sf := quadros(id)
	if sf == null:
		return false
	sprite.sprite_frames = sf
	var f := float(c.get("frame", 32))
	var fw := float(c.get("frameW", f))
	var b: Array = c.get("bbox", [0, 0, fw, f])
	var esc := float(Dados.obter("characters").get("scale", 2)) * float(c.get("scale", 1)) * extra
	sprite.scale = Vector2(esc, esc)
	sprite.offset = Vector2(-(float(b[0]) + float(b[2])) / 2.0, -(float(b[3]) - pe))
	altura = (float(b[3]) - float(b[1])) * esc
	if not direcoes(c).has(dir):
		dir = direcoes(c)[0] if not direcoes(c).has("S") else "S"
	anim = ""
	if is_inside_tree():
		_corpo()
	tocar("idle", true)
	return true

func _enter_tree() -> void:
	if cid != "":
		_corpo()

func _exit_tree() -> void:
	if ator and _retrato == null:
		Vista.soltar(self)
		ator = null

func _corpo() -> void:   # no mundo: um Ator3D na cena; numa janela (Control ou CanvasLayer acima): um visor só dele
	var p := get_parent()
	while p != null and not p is Control and not p is CanvasLayer:
		p = p.get_parent()
	if p != null:
		_montar_retrato()
		return
	ator = Vista.ator(self, cid, _extra)
	_tocar3d(true)

func _montar_retrato() -> void:
	if not Vista.ativo:
		return
	if _retrato == null:
		_retrato = Retrato3D.visor(Vector2i(320, 400))
		add_child(_retrato)
		var s := Sprite2D.new()
		s.name = "Visor"
		s.texture = _retrato.get_texture()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.centered = false
		add_child(s)
		ator = Ator3D.new()
		_retrato.add_child(ator)
	ator.montar(cid, 1.0)
	Retrato3D.enquadrar(_retrato, ator)
	var v: Sprite2D = get_node("Visor")
	var k := altura * 1.28 / 400.0
	v.scale = Vector2(k, k)
	v.position = Vector2(-160 * k, -400 * k * 0.90)
	_tocar3d(true)

func angulo() -> float:   # para onde o corpo 3D olha (0 = para o sul)
	if _vet_dir == dir and _vet != Vector2.ZERO:
		return atan2(_vet.x, _vet.y)
	return float(ANG.get(dir, 0.0))

func _tocar3d(de_novo := false) -> void:
	if ator == null or not is_instance_valid(ator):
		return
	var nome := anim.get_slice(":", 0) if anim != "" else "idle"
	if montado != null:
		ator.tocar("montado")
		return
	if nome == "idle" and pose != "":
		ator.tocar(pose)
		return
	var vel := 1.0
	var a = c.get("anims", {}).get(nome)
	if a is Dictionary and int(a.get("repeat", -1)) != -1:   # golpe/dor/morte: dura o mesmo tempo da folha 2D
		var t := float(a.get("frames", 1)) / maxf(1.0, float(a.get("fps", 8)))
		vel = t if ator.cv else clampf(ator.dur(nome) / maxf(0.1, t), 0.4, 3.0)   # gente: recebe a duração e cuida do ritmo (corpo_vivo.gd)
		if nome == "attack" and golpe != "":
			nome = golpe
			golpe = ""
	ator.tocar(nome, vel, de_novo)

func posar(p: String) -> void:   # pose parada ("" = nenhuma): sentado, pescando, martelando, dormindo…
	if pose == p:
		return
	pose = p
	_tocar3d()

func tem(nome: String) -> bool:
	return c.get("anims", {}).has(nome)

func tocar(nome: String, forcar := false) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not tem(nome):
		nome = "idle"
	var d := dir
	if c.has("dirs") and not c.dirs.has(d):
		d = Boneco.dir8(d)
	var k := "%s:%s" % [nome, d]
	if not sprite.sprite_frames.has_animation(k):
		return
	if not forcar and anim == k and sprite.is_playing():
		return
	anim = k
	sprite.play(k)
	_tocar3d(forcar)

# virar para onde está andando (o eixo maior decide, como faceTo do HTML)
func virar(dx: float, dy: float) -> void:
	if dx == 0 and dy == 0:
		return
	if absf(dx) > absf(dy):
		dir = "left" if dx < 0 else "right"
	else:
		dir = "up" if dy < 0 else "down"
	_vet = Vector2(dx, dy)
	_vet_dir = dir

static func dir_de(dx: float, dy: float, padrao := "down") -> String:   # a direção (das 4) de um vetor
	if dx == 0 and dy == 0:
		return padrao
	if absf(dx) > absf(dy):
		return "left" if dx < 0 else "right"
	return "up" if dy < 0 else "down"

func ocupado() -> bool:   # golpe, dor ou morte tocando: andar não interrompe
	return sprite != null and sprite.is_playing() and (anim.begins_with("attack:") or anim.begins_with("hurt:") or anim.begins_with("death:"))

static func dir8(d: String) -> String:
	return {"down": "S", "up": "N", "left": "O", "right": "L"}.get(d, "S")

# o desenho do herói pela classe/especialização (heroSkinOf do HTML, src/core/DataStore.js): desenho novo da especialização, da classe,
# os antigos, e o herói genérico se nada existir
static func do_heroi(classe: String, spec := "") -> String:
	var cl := {}
	for c in Dados.obter("classes").get("classes", []):
		if c.get("id") == classe:
			cl = c
	var sps: Array = cl.get("specializations", [])
	if spec == "":
		for s in sps:
			if not s.get("guardada"):
				spec = str(s.id)
				break
	var sp := {}
	for c in Dados.obter("classes").get("classes", []):
		for s in c.get("specializations", []):
			if s.get("id") == spec and sp.is_empty():
				sp = s
	var viva_nova = null
	for s in sps:
		if not s.get("guardada") and s.get("heroSkinNovo"):
			viva_nova = s.heroSkinNovo
			break
	var lista := []
	if Dados.obter("game").get("heroisNovos", {}).get("ligado", true) != false:
		lista.append(sp.get("heroSkinNovo"))
		lista.append(null if not sp.get("heroSkin") or sp.get("guardada") else cl.get("heroSkinNovo"))
		lista.append((cl.get("heroSkinNovo") if cl.get("heroSkinNovo") else viva_nova) if sp.get("guardada") else null)
	var S := spec.to_upper()
	lista.append_array([sp.get("heroSkin"), "CHR_HEROI_%s_v02" % S if S != "" else null, "CHR_HEROI_%s_v01" % S if S != "" else null, cl.get("heroSkin"), "CHR_HEROI_ESPADA_v01"])
	for id in lista:
		if id and existe(str(id)):
			return str(id)
	return "CHR_HEROI_ESPADA_v01"
