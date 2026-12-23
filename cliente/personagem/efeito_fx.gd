extends RefCounted
class_name EfeitoFx
# EFEITOS DAS HABILIDADES NA TELA (playSkillFx/playEffectAt do HTML, src/scenes/WorldScene.js): os quadros de cada habilidade
# (classes.json → effectFrames; desenhos do catálogo assets_catalog.props) tocados no herói, no alvo (acompanhando o monstro), no ponto da
# área, ou voando como projétil (fxAt "projectile", fxProjectileSpeed, fxImpactFrames). Escala 1,4 × fxScale, fxFrameMs por quadro,
# fxOffsetX/Y, fxLoops. Quem decide o golpe é o servidor — aqui é só o desenho.

const TS := 29
static var _cache := {}

static func quadros(ids: Array, fps := 1000.0 / 70.0, loop := false) -> SpriteFrames:
	var k := ",".join(ids) + "|%d|%s" % [roundi(fps), loop]
	if _cache.has(k):
		return _cache[k]
	var sf := SpriteFrames.new()
	sf.add_animation("fx")
	sf.set_animation_speed("fx", fps)
	sf.set_animation_loop("fx", loop)
	var cat: Dictionary = Dados.obter("assets_catalog").get("props", {})
	for id in ids:
		var c = cat.get(str(id).strip_edges())
		if c is Dictionary and ResourceLoader.exists("res://" + str(c.image)):
			sf.add_frame("fx", load("res://" + str(c.image)))
	_cache[k] = sf if sf.get_frame_count("fx") > 0 else null
	return _cache[k]

# toca os quadros uma vez (ou fxLoops vezes) em pos; seguir = nó que o efeito acompanha
static func tocar(onde: Node2D, ids: Array, pos: Vector2, escala := 1.4, frame_ms := 70.0, seguir: Node2D = null, desvio := Vector2.ZERO, voltas := 1, espelhar := false) -> void:
	var sf := quadros(ids, 1000.0 / maxf(10.0, frame_ms))
	if sf == null or onde == null or not onde.is_inside_tree():
		return
	var s := AnimatedSprite2D.new()
	s.sprite_frames = sf
	s.scale = Vector2(escala, escala)
	s.flip_h = espelhar
	s.z_index = 30
	s.position = (seguir.position if is_instance_valid(seguir) else pos) + desvio
	onde.add_child(s)
	var resta := [maxi(1, voltas)]
	s.animation_finished.connect(func():
		resta[0] -= 1
		if resta[0] > 0:
			s.play("fx")
		else:
			s.queue_free())
	if is_instance_valid(seguir):
		s.set_meta("seguir", seguir)
		s.set_process(true)
		var t := Timer.new()
		t.wait_time = 0.03
		t.autostart = true
		t.timeout.connect(func(): if is_instance_valid(seguir) and is_instance_valid(s): s.position = seguir.position + desvio)
		s.add_child(t)
	s.play("fx")

# projétil que sai de "de" e vai até o nó/ponto, depois o impacto
static func voar(onde: Node2D, ids: Array, de: Vector2, para, escala := 1.4, vel_m := 10.0, frame_ms := 70.0, girar := true, impacto := [], esc_impacto := 1.4) -> void:
	var sf := quadros(ids, 1000.0 / maxf(10.0, frame_ms), true)
	if sf == null or onde == null or not onde.is_inside_tree():
		return
	var s := AnimatedSprite2D.new()
	s.sprite_frames = sf
	s.scale = Vector2(escala, escala)
	s.z_index = 30
	s.position = de
	onde.add_child(s)
	s.play("fx")
	var destino := func() -> Vector2: return (para.position - Vector2(0, 24)) if para is Node2D and is_instance_valid(para) else (para if para is Vector2 else de)
	var tw := s.create_tween()
	var dist: float = de.distance_to(destino.call())
	var dur := maxf(0.05, dist / (vel_m * TS))
	if girar:
		s.rotation = (destino.call() - de).angle()
	tw.tween_method(func(q: float):
		if is_instance_valid(s):
			s.position = de.lerp(destino.call(), q), 0.0, 1.0, dur)
	tw.tween_callback(func():
		var fim: Vector2 = destino.call()
		s.queue_free()
		if impacto.size():
			tocar(onde, impacto, fim, esc_impacto, frame_ms))

# a habilidade inteira, como o HTML: onde tocar (fxAt / o tipo de mira) e com quais números do Estúdio de Habilidades
static func habilidade(onde: Node2D, sk: Dictionary, heroi: Node2D, alvo: Node2D, ponto: Vector2, olhando_esquerda := false) -> void:
	var frames: Array = sk.get("effectFrames", []) if sk.get("effectFrames") is Array and sk.effectFrames.size() else ([sk.icon] if sk.get("icon") else [])
	var at := str(sk.get("fxAt")) if sk.get("fxAt") is String else "auto"
	if at == "auto" or at == "":
		match Hab.mira(sk):
			"alvo": at = "target"
			"area": at = "area"
			"direcao": at = "area"
			_: at = "hero"
	var esp: bool = Combate._b(sk.get("fxFlip")) and olhando_esquerda
	var desvio := Vector2(Hab.n(sk, "fxOffsetX", 0) * (-1 if esp else 1), Hab.n(sk, "fxOffsetY", 0))
	var esc := 1.4 * Hab.n(sk, "fxScale", 1) * Hab.n(sk, "fxAreaEscala", 1)
	var fms := Hab.n(sk, "fxFrameMs", 70)
	var voltas := int(sk.get("fxLoops", 1) if sk.get("fxLoops") != null else 1)
	match at:
		"projectile":
			voar(onde, frames, heroi.position - Vector2(0, 30), alvo if is_instance_valid(alvo) else ponto, esc, Hab.n(sk, "fxProjectileSpeed", 10), fms, sk.get("fxRotate", true) != false, sk.get("fxImpactFrames", []) if sk.get("fxImpactFrames") is Array else [], 1.4 * float(sk.get("fxImpactScale", sk.get("fxScale", 1)) if sk.get("fxImpactScale", sk.get("fxScale")) != null else 1))
		"hero":
			tocar(onde, frames, heroi.position - Vector2(0, 20), esc, fms, heroi, desvio - Vector2(0, 20), voltas, esp)
		"target":
			if is_instance_valid(alvo):
				tocar(onde, frames, alvo.position, esc, fms, alvo, desvio - Vector2(0, 30), voltas, esp)
			else:
				tocar(onde, frames, ponto, esc, fms, null, desvio, voltas, esp)
		_:
			tocar(onde, frames, ponto, esc, fms, null, desvio, voltas, esp)
