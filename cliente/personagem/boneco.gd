extends Node2D
class_name Boneco
# O DESENHO DE UM PERSONAGEM (jogador, NPC, bicho, monstro, veículo) — como createCharacterAnims/Actor do HTML (src/scenes/Actors.js).
# dados/characters.json → characters.<cid>: folhas por animação (idle, walk, run, attack, hurt, death…) com `frame` (altura do quadro),
# `frameW` (largura, se diferente), `bbox` (onde o corpo está dentro do quadro), `scale`, `oneRow` (uma linha só: a mesma animação nas
# 4 direções), `dirOrder: "DULR"` (linhas baixo/cima/esquerda/direita), `dirs` (8 direções dos veículos), `framesPorLinha` (linha com
# menos quadros) e `ordemLinhas` (folha com as linhas noutra ordem).
# Com o que o Godot tem pronto: AnimatedSprite2D com um SpriteFrames por personagem, montado UMA vez e reaproveitado por todos
# (no HTML cada animação era criada no Phaser). Nome da animação no SpriteFrames: "<anim>:<direção>" (ex.: "walk:left").
# O ponto (0, 0) do nó é o PÉ do personagem (a origem do HTML: meio do bbox na largura, embaixo do bbox na altura).

const DIRS := ["down", "left", "right", "up"]

var cid := ""
var c: Dictionary = {}
var dir := "down"
var anim := ""
var sprite: AnimatedSprite2D
var altura := 0.0           # altura do corpo na tela (bbox × escala) — para pôr nome, barra de fôlego, balão
static var _cache := {}     # cid → SpriteFrames
static var _tex := {}

static func dados(id: String) -> Dictionary:
	return Dados.obter("characters").get("characters", {}).get(id, {})

static func existe(id: String) -> bool:
	return not dados(id).get("anims", {}).is_empty()

static func _textura(caminho: String) -> Texture2D:
	if not _tex.has(caminho):
		_tex[caminho] = load("res://" + caminho) if ResourceLoader.exists("res://" + caminho) else null
	return _tex[caminho]

# as direções da folha (veículos v2: as 8 dos barcos e carroças, uma linha cada)
static func direcoes(cc: Dictionary) -> Array:
	return cc.get("dirs", DIRS)

# todas as animações de um personagem, uma por direção (null = personagem sem desenho)
static func quadros(id: String) -> SpriteFrames:
	if _cache.has(id):
		return _cache[id]
	var cc := dados(id)
	if cc.is_empty():
		_cache[id] = null
		return null
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var f := int(cc.get("frame", 32))
	var fw := int(cc.get("frameW", f))
	for nome in cc.get("anims", {}):
		var a: Dictionary = cc.anims[nome]
		var tex := _textura(str(a.get("image", "")))
		if tex == null:
			continue
		var cols := maxi(1, tex.get_width() / fw)
		var linhas := maxi(1, tex.get_height() / f)
		var n := int(a.get("frames", 1))
		var dd := direcoes(cc)
		for row in dd.size():
			var d: String = dd[row]
			var r0 := row
			if cc.get("oneRow", false):
				r0 = 0
			elif not cc.has("dirs"):
				if cc.get("dirOrder") == "DULR":
					r0 = {"down": 0, "up": 1, "left": 2, "right": 3}[d]
				var ol = a.get("ordemLinhas")
				if ol is Array and d in ol:
					r0 = ol.find(d)
			var fpl = a.get("framesPorLinha")
			var nr := n
			if fpl is Array and r0 < fpl.size():
				nr = int(fpl[r0])
			nr = maxi(1, mini(n, nr))
			var k := "%s:%s" % [nome, d]
			sf.add_animation(k)
			sf.set_animation_speed(k, float(a.get("fps", 8)))
			sf.set_animation_loop(k, int(a.get("repeat", -1)) == -1)
			for q in nr:
				var i := r0 * n + q
				var x := (i % cols) * fw
				var y := (i / cols) * f
				if i / cols >= linhas:
					break
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(x, y, fw, f)
				sf.add_frame(k, at)
	_cache[id] = sf
	return sf

# id = personagem; escala = 2 × scale do personagem × extra (escala da sala); pe = quantos pixels do quadro acima do fim do bbox fica o pé
# (o herói do HTML usa 2, os NPCs 1)
func montar(id: String, extra := 1.0, pe := 1.0) -> bool:
	cid = id
	c = dados(id)
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		sprite.centered = false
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
	tocar("idle", true)
	return true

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

# virar para onde está andando (o eixo maior decide, como faceTo do HTML)
func virar(dx: float, dy: float) -> void:
	if dx == 0 and dy == 0:
		return
	if absf(dx) > absf(dy):
		dir = "left" if dx < 0 else "right"
	else:
		dir = "up" if dy < 0 else "down"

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
