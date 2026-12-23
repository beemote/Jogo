extends Node2D
class_name Barco
# O DESENHO DO BARCO (como makeBoat3/boatAnim de src/scenes/OpenWorldScene.js do HTML): folhas de 8 direções (game.json → barcos3).
#   • tipo = bote / pesqueiro / exploracao / mercante / galeao (items.json → ships[].tipo3); a aparência nova (barcos3.visuais, "pixel") vale
#     quando o tipo tem visual e visualLigado não é false — senão o desenho antigo (barcos_v3)
#   • estado = parado / navegando / afundando / atirando (atirando0 bombordo, atirando1 estibordo); dir = N, NE, L, SE, S, SO, O, NO
#   • a folha tem `quadros` quadros por direção, em fila (linha da direção × quadros), `cols` por linha do arquivo
# O nó fica no MEIO do casco (a posição do barco no servidor). Usado pelo meu barco (cliente/naval_cliente.gd) e pelo dos outros (outros.gd).

const FPS := {"navegando": 8, "parado": 4, "afundando": 6, "atirando": 9}
static var _tex := {}

var tipo := ""
var E := {}               # a definição do tipo (com a aparência nova por cima)
var dir := "S"
var estado := ""
var lado := 0             # 0 bombordo, 1 estibordo (tiro)
var sprite: Sprite2D
var _q := 0.0
var _folha := {}
var acabou := Callable()  # chamado quando uma animação que não repete termina (afundando, atirando)

static func B() -> Dictionary:
	return Dados.obter("game").get("barcos3", {})

# a definição do tipo com a aparência (barco3 do HTML: src/core/DataStore.js)
static func def(t: String) -> Dictionary:
	var e = B().get("tipos", {}).get(t)
	if not e is Dictionary:
		return {}
	var out: Dictionary = e.duplicate(true)
	var V = B().get("visuais", {}).get(str(e.get("visual", ""))) if B().get("visualLigado", true) != false and e.get("visual") else null
	if V is Dictionary:
		for k in V:
			if k != "nome" and k != "pacote":
				out[k] = V[k]
		out.visualNome = V.get("nome")
	return out

static func escala(e: Dictionary) -> float:   # tamanho do desenho na tela (o casco usa só escala)
	return float(e.get("escala", 1)) * float(e.get("pixel", 1))

static func extra(t: String) -> float:   # alcance a mais (px) dos barcos maiores (boatExtra do HTML)
	var c: Array = B().get("tipos", {}).get(t, {}).get("corpo", [40, 30])
	return maxf(float(c[0]), float(c[1])) * float(B().get("tipos", {}).get(t, {}).get("escala", 1))

static func tipo_do_navio(item: String) -> String:   # items.json → ships[item].tipo3
	return str(Dados.obter("items").get("ships", {}).get(item, {}).get("tipo3", ""))

static func _textura(cam: String) -> Texture2D:
	if not _tex.has(cam):
		_tex[cam] = load("res://" + cam) if ResourceLoader.exists("res://" + cam) else null
	return _tex[cam]

func montar(t: String) -> void:
	tipo = t
	E = def(t)
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
	sprite.scale = Vector2.ONE * escala(E)
	estado = ""
	tocar("parado", true)

func tocar(st: String, forcar := false) -> void:
	var nome := st
	if st == "atirando":
		nome = "atirando%d" % lado if E.get("folhas", {}).has("atirando0") else ""
		if nome == "":
			return
	if nome == estado and not forcar:
		return
	var f = E.get("folhas", {}).get(nome)
	if not f is Dictionary:
		return
	var tex := _textura(str(f.image))
	if tex == null:
		return
	estado = nome
	_folha = f
	_q = 0.0
	var fw := int(E.get("fw", E.get("quadro", 96)))
	var fh := int(E.get("fh", E.get("quadro", 96)))
	sprite.texture = tex
	sprite.hframes = int(f.get("cols", 1))
	sprite.vframes = maxi(1, tex.get_height() / fh)
	var o: Array = E.get("origem", [0.5, 0.5])
	sprite.offset = -Vector2(fw * float(o[0]), fh * float(o[1]))
	_quadro()

func linha() -> int:
	return maxi(0, (B().get("dirs", []) as Array).find(dir))

func _quadro() -> void:
	if _folha.is_empty():
		return
	var n := int(_folha.get("quadros", 1))
	var k := mini(int(_q), n - 1)
	sprite.frame = clampi(linha() * n + k, 0, sprite.hframes * sprite.vframes - 1)

# RASTRO NA ÁGUA (BarcoAgua.js do HTML, dono 31/10): espuma em "V" atrás de todos os barcos — quadros FX_CUSTOM_RASTRO_<força>_<quadro> (o barco
# aponta para cima e a espuma sai para baixo; gira para a direção); força pela velocidade, aparece/some aos poucos (game.json → barcos3.agua.rastroFx)
const ANG := {"N": -90, "NE": -45, "L": 0, "SE": 45, "S": 90, "SO": 135, "O": 180, "NO": -135}
var _rastro: AnimatedSprite2D
var _rastro_k := ""
static var _rastros := {}

static func _quadros_rastro(pre: String, forca: int, fps: float) -> SpriteFrames:
	var k := "%s%d" % [pre, forca]
	if not _rastros.has(k):
		var sf := SpriteFrames.new()
		sf.set_animation_speed("default", fps)
		for q in range(1, 7):
			var tex := _textura("assets/effects/custom/FX_CUSTOM_RASTRO_%s%d_%02d_v01.png" % [pre, forca, q])
			if tex:
				sf.add_frame("default", tex)
		_rastros[k] = sf
	return _rastros[k]

func _rastro_tick(d: float) -> void:
	var R: Dictionary = B().get("agua", {}).get("rastroFx", {})
	if B().get("agua", {}).get("ativo") == false or R.get("ativo") == false:
		return
	var navegando := estado == "navegando"
	if _rastro == null:
		if not navegando:
			return
		_rastro = AnimatedSprite2D.new()
		_rastro.centered = false
		_rastro.modulate.a = 0.0
		_rastro.z_index = -1
		add_child(_rastro)
		move_child(_rastro, 0)
	var casco: float = float((E.get("corpo", [56]) as Array)[0]) * float(E.get("escala", 1)) if E.get("corpo") is Array else 56.0 * float(E.get("escala", 1))
	var forca := clampi(ceili(float(E.get("velocidade", 190)) / float(R.get("velPorForca", 60))), 1, 4)
	var esc := casco / float(R.get("cascoPorEscala", 30))
	var fino: bool = esc > float(R.get("finoAcima", 2.5))   # navio grande: o rastro fino (dobro de pixels, metade da escala)
	var pre := "F_" if fino else ""
	var k := "%s%d" % [pre, forca]
	if k != _rastro_k:
		_rastro_k = k
		_rastro.sprite_frames = _quadros_rastro(pre, forca, float(R.get("fps", 10)))
		_rastro.play()
		var t0 = _rastro.sprite_frames.get_frame_texture("default", 0) if _rastro.sprite_frames.get_frame_count("default") else null
		if t0:
			_rastro.offset = -Vector2(t0.get_width() * 0.5, t0.get_height() * 6.0 / 96.0)
	var alvo := float(R.get("alfa", 1)) if navegando else 0.0
	_rastro.modulate.a = move_toward(_rastro.modulate.a, alvo, d * 1000.0 / float(R.get("apareceMs", 250) if navegando else R.get("someMs", 600)))
	var a := deg_to_rad(float(ANG.get(dir, 90)))
	var med = R.get("popaPx", {}).get(tipo, {}).get(dir) if R.get("popaPx", {}).get(tipo) is Dictionary else null
	var popa: float = float(med) * escala(E) * float(R.get("popaFr", 0.85)) if med != null else casco * float(R.get("popa", 0.42))
	_rastro.position = -Vector2(cos(a), sin(a)) * popa + Vector2(0, 0.0 if med != null else casco * float(R.get("linhaAgua", 0.08)))
	_rastro.rotation = a + PI / 2
	_rastro.scale = Vector2.ONE * (esc / 2.0 if fino else esc)

func _process(d: float) -> void:
	_rastro_tick(d)
	if _folha.is_empty():
		return
	var n := int(_folha.get("quadros", 1))
	var repete := estado == "navegando" or estado == "parado"
	_q += d * float(FPS.get(estado.rstrip("01"), 6))
	if _q >= n:
		if repete:
			_q = fmod(_q, n)
		else:
			_q = n - 0.001
			if acabou.is_valid():
				var f := acabou
				acabou = Callable()
				f.call()
	_quadro()

# a direção (das 8) para onde aponta um vetor (driveBoat do HTML)
static func dir_de(v: Vector2) -> String:
	var dirs: Array = B().get("dirs", ["N", "NE", "L", "SE", "S", "SO", "O", "NO"])
	var k := ((roundi(atan2(v.y, v.x) / (PI / 4)) % 8) + 8) % 8
	return dirs[[2, 3, 4, 5, 6, 7, 0, 1][k]]
