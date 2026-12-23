extends RefCounted
class_name EfeitoFx
# EFEITOS DAS HABILIDADES: onde e quando tocar (classes.json → fxAt, fxScale × fxAreaEscala, fxFrameMs × quadros, fxOffsetX/Y, fxLoops,
# fxProjectileSpeed, fxImpactFrames), como no 2D. O desenho é 3D: o id dos quadros escolhe a receita em dados/efeitos3d.json (Efeito3D).
# Quem decide o golpe é o servidor — aqui é só o desenho.

const TS := 29

static func tocar(onde: Node2D, ids: Array, pos: Vector2, escala := 1.4, frame_ms := 70.0, seguir: Node2D = null, _desvio := Vector2.ZERO, voltas := 1, _espelhar := false) -> void:
	if onde == null or not onde.is_inside_tree() or not Vista.pronto():
		return
	Efeito3D.tocar(Efeito3D.receita(ids), onde.get_global_transform() * pos, escala / 1.4, ids.size() * frame_ms * maxi(1, voltas) / 1000.0, seguir)

# projétil que sai de "de" e vai até o nó/ponto, depois o impacto (o mesmo tempo de voo do 2D)
static func voar(onde: Node2D, ids: Array, de: Vector2, para, escala := 1.4, vel_m := 10.0, frame_ms := 70.0, _girar := true, impacto := [], esc_impacto := 1.4) -> void:
	if onde == null or not onde.is_inside_tree() or not Vista.pronto():
		return
	var t := onde.get_global_transform()
	var destino: Vector2 = para.global_position if para is Node2D and is_instance_valid(para) else (t * para if para is Vector2 else t * de)
	var dur := maxf(0.05, (t * de).distance_to(destino) / (vel_m * TS))
	var r := Efeito3D.receita(ids)
	Efeito3D.voar(r, t * de, para if para is Node2D else destino, escala / 1.4, dur, func(fim: Vector2):
		Efeito3D.tocar(Efeito3D.receita(impacto) if impacto.size() else r, fim, esc_impacto / 1.4, maxf(6, impacto.size()) * frame_ms / 1000.0))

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
			voar(onde, frames, heroi.position, alvo if is_instance_valid(alvo) else ponto, esc, Hab.n(sk, "fxProjectileSpeed", 10), fms, sk.get("fxRotate", true) != false, sk.get("fxImpactFrames", []) if sk.get("fxImpactFrames") is Array else [], 1.4 * float(sk.get("fxImpactScale", sk.get("fxScale", 1)) if sk.get("fxImpactScale", sk.get("fxScale")) != null else 1))
		"hero":
			tocar(onde, frames, heroi.position, esc, fms, heroi, desvio, voltas, esp)
		"target":
			if is_instance_valid(alvo):
				tocar(onde, frames, alvo.position, esc, fms, alvo, desvio, voltas, esp)
			else:
				tocar(onde, frames, ponto, esc, fms, null, desvio, voltas, esp)
		_:
			tocar(onde, frames, ponto, esc, fms, null, desvio, voltas, esp)
