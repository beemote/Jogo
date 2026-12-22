class_name Hud
extends Control
## Interface de uma tela: mira, vida, mana, barra de magias, placar e avisos.

var j
var idx := 0
var cam: Camera3D
var fonte: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fonte = ThemeDB.fallback_font


func _process(_d: float) -> void:
	queue_redraw()


func texto(p: Vector2, t: String, tam: int, cor: Color, alinh := HORIZONTAL_ALIGNMENT_CENTER, borda := 6) -> void:
	var x := p.x - 1500.0 if alinh == HORIZONTAL_ALIGNMENT_CENTER else p.x
	var w := 3000.0 if alinh == HORIZONTAL_ALIGNMENT_CENTER else -1.0
	draw_string_outline(fonte, Vector2(x, p.y), t, alinh, w, tam, borda, Color(0.05, 0.02, 0.1, 0.85 * cor.a))
	draw_string(fonte, Vector2(x, p.y), t, alinh, w, tam, cor)


## Quadrado da magia k na barra de baixo (também usado pelo toque).
func caixa(k: int) -> Rect2:
	var e: float = clampf(size.y / 900.0, 0.55, 1.5)
	var lado := (84.0 if j.toque else 74.0) * e
	var esp := 10.0 * e
	var n := Mago.MAGIAS.size()
	return Rect2(size.x / 2 - (n * lado + (n - 1) * esp) / 2 + k * (lado + esp), size.y - lado - 24 * e, lado, lado)


func _draw() -> void:
	var tam := size
	var ce := tam * 0.5
	var e: float = clampf(tam.y / 900.0, 0.55, 1.5)
	if j.estado == "menu":
		if idx == 0:
			_menu(tam, e)
		return
	var m: Mago = j.magos[idx]
	var o: Mago = j.outro(m)
	# textos de dano flutuando
	for t in j.textos:
		if cam and not cam.is_position_behind(t[0]):
			var sp := cam.unproject_position(t[0])
			var a: float = clampf(t[2] / 0.4, 0.0, 1.0)
			texto(sp, t[1], int(30 * e), Color(t[3], a), HORIZONTAL_ALIGNMENT_CENTER, 5)
	# vida do inimigo acima da cabeça
	if o.vivo and cam and not cam.is_position_behind(o.global_position):
		var sp := cam.unproject_position(o.visual.global_position + Vector3(0, 2.6, 0))
		var w := 90.0 * e
		draw_rect(Rect2(sp.x - w / 2, sp.y, w, 9 * e), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(sp.x - w / 2 + 1, sp.y + 1, (w - 2) * clampf(o.hp / 100.0, 0.0, 1.0), 7 * e), Color(1, 0.3, 0.3))
		texto(sp - Vector2(0, 6 * e), "%s  %d m" % [o.nome, int(o.global_position.distance_to(m.global_position))], int(20 * e), o.cor.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, 4)
	if m.vivo and cam and j.estado == "luta":
		_area(m, e)
		_rival(o, e)
	# mira
	if m.vivo and not j.seguindo(idx):
		var cm: Color = Mago.MAGIAS[m.mag].cor
		draw_arc(ce, 9 * e, 0, TAU, 24, Color(1, 1, 1, 0.85), 2.0)
		draw_circle(ce, 2.0 * e, cm)
	# placar
	if j.solo:
		texto(Vector2(ce.x, 42 * e), "TREINO" if j.toque else "TREINO  ·  R reconstrói o vilarejo", int(26 * e), Color(1, 0.92, 0.6))
	else:
		texto(Vector2(ce.x, 46 * e), "%d   x   %d" % [j.placar[0], j.placar[1]], int(40 * e), Color(1, 0.92, 0.6))
		draw_circle(Vector2(ce.x - 90 * e, 32 * e), 10 * e, j.magos[0].cor.lightened(0.3))
		draw_circle(Vector2(ce.x + 90 * e, 32 * e), 10 * e, j.magos[1].cor.lightened(0.3))
	if j.toque:
		texto(Vector2(30 * e, 140 * e), "%d FPS" % Engine.get_frames_per_second(), int(20 * e), Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT, 4)
	# vida e mana
	var x0 := 30.0 * e
	var y0 := (56.0 if j.toque else tam.y / e - 150.0) * e
	texto(Vector2(x0, y0 - 8 * e), m.nome, int(26 * e), m.cor.lightened(0.4), HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(x0, y0, 360 * e, 24 * e), Color(0.05, 0.02, 0.08, 0.75))
	var v: float = clampf(m.hp / 100.0, 0, 1)
	draw_rect(Rect2(x0 + 3, y0 + 3, (360 * e - 6) * v, 24 * e - 6), Color(1, 0.3, 0.3).lerp(Color(0.35, 1, 0.45), v))
	draw_rect(Rect2(x0, y0 + 30 * e, 360 * e, 14 * e), Color(0.05, 0.02, 0.08, 0.75))
	draw_rect(Rect2(x0 + 3, y0 + 33 * e, (360 * e - 6) * clampf(m.mana / 100.0, 0.0, 1.0), 14 * e - 6), Color(0.35, 0.6, 1.0))
	# barra de magias
	var n := Mago.MAGIAS.size()
	var lado := caixa(0).size.x
	var by := caixa(0).position.y
	for k in n:
		var r := caixa(k)
		var mg: Dictionary = Mago.MAGIAS[k]
		var pode := m.pode_lancar(k)
		draw_rect(r, Color(0.08, 0.05, 0.14, 0.82))
		if k == m.mag:
			draw_rect(r.grow(4 * e), Color(mg.cor, 0.95), false, 3.0 * e)
		else:
			draw_rect(r, Color(1, 1, 1, 0.25), false, 1.5)
		icone(k, r.get_center(), lado * 0.36, 1.0 if pode else 0.35)
		if m.recargas[k] > 0.0:
			var f: float = m.recargas[k] / mg.recarga
			draw_rect(Rect2(r.position + Vector2(0, lado * (1.0 - f)), Vector2(lado, lado * f)), Color(0, 0, 0, 0.55))
		texto(r.position + Vector2(10 * e, 22 * e), str(k + 1), int(18 * e), Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 4)
		texto(r.position + Vector2(lado - 24 * e, lado - 6 * e), str(mg.custo), int(15 * e), Color(0.6, 0.8, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 3)
	texto(Vector2(ce.x, by - 14 * e), Mago.MAGIAS[m.mag].nome, int(26 * e), Mago.MAGIAS[m.mag].cor)
	# anúncio da magia lançada
	if j.anuncio_t > 0.0:
		var a := clampf(j.anuncio_t / 0.3, 0.0, 1.0)
		var s := 1.0 + maxf(0.0, j.anuncio_t - 1.0) * 0.6
		var p := Vector2(ce.x, tam.y * 0.135)
		draw_circle(p - Vector2(0, 20 * e), 28 * e * s, Color(0.08, 0.05, 0.14, 0.7 * a))
		draw_arc(p - Vector2(0, 20 * e), 28 * e * s, 0, TAU, 40, Color(j.anuncio_cor, a), 3.0 * e)
		icone(j.anuncio_k, p - Vector2(0, 20 * e), 17 * e * s, a)
		texto(p + Vector2(0, 42 * e), j.anuncio, int(34 * e), Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 8)
	if j.msg_t > 0.0:
		texto(Vector2(ce.x, tam.y * 0.45), j.msg, int(60 * e), Color(1, 0.9, 0.5, clampf(j.msg_t / 0.4, 0, 1)),
			HORIZONTAL_ALIGNMENT_CENTER, 12)
	if not m.vivo and j.estado == "luta":
		texto(Vector2(ce.x, tam.y * 0.58), "Renascendo...", int(34 * e), Color(1, 1, 1, 0.9))
	if m.congelado > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0.5, 0.85, 1.0, 0.18))
		texto(Vector2(ce.x, tam.y * 0.62), "CONGELADO!", int(40 * e), Color(0.7, 0.95, 1.0))
	if j.estado == "fim":
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0.03, 0.0, 0.08, 0.6))
		var venc: Mago = j.magos[0] if j.placar[0] > j.placar[1] else j.magos[1]
		texto(Vector2(ce.x, tam.y * 0.42), venc.nome.to_upper() + " VENCE O DUELO!", int(70 * e), venc.cor.lightened(0.5), HORIZONTAL_ALIGNMENT_CENTER, 14)
		texto(Vector2(ce.x, tam.y * 0.52), "%d  x  %d" % [j.placar[0], j.placar[1]], int(48 * e), Color(1, 0.9, 0.6))
		if not j.toque:
			texto(Vector2(ce.x, tam.y * 0.64), "Enter ou Start — revanche        Esc — menu", int(30 * e), Color(0.9, 0.9, 1.0))


## Marca no chão, por cima de tudo, a área que a magia escolhida vai atingir (vermelha = pega o rival).
func _area(m: Mago, e: float) -> void:
	var alvo: Vector3 = j.alvos[idx]
	var area = Mago.AREAS[m.mag]
	var cor := Color(1.0, 0.22, 0.15) if j.na_mira[idx] else Color(Mago.MAGIAS[m.mag].cor).lightened(0.3)
	cor.a = 0.95 if m.pode_lancar(m.mag) else 0.4
	var pts := []
	if area is float:
		for k in 49:
			var a := k * TAU / 48.0
			pts.append(alvo + Vector3(cos(a), 0, sin(a)) * area)
		for q in [Vector3(1.2, 0, 0), Vector3(0, 0, 1.2)]:
			_risco([alvo - q, alvo + q], cor, 3.0 * e)
	else:
		var dir := alvo - m.global_position
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.1 else m.frente()
		var lado := dir.cross(Vector3.UP)
		var o := m.global_position + dir * 3.0
		var l0: float = 20.0 if m.mag == 8 else 4.0
		for k in 13:
			pts.append(o + dir * area[0] * k / 12.0 - lado * lerpf(l0, area[1], k / 12.0))
		for k in 13:
			pts.append(o + dir * area[0] * (12 - k) / 12.0 + lado * lerpf(l0, area[1], (12 - k) / 12.0))
	_risco(pts, cor, 4.0 * e)


func _risco(pts: Array, cor: Color, larg: float) -> void:
	var ant = null
	for p in pts:
		var q := Vector3(p.x, j.cons.altura(p.x, p.z) + 0.3, p.z)
		var s = null
		if (q - cam.global_position).dot(-cam.global_basis.z) > 1.0:
			s = cam.unproject_position(q)
		if s != null and ant != null:
			draw_line(ant, s, Color(0, 0, 0, 0.45 * cor.a), larg * 2.0)
			draw_line(ant, s, cor, larg)
		ant = s


## Colchetes em volta do rival, ou seta na borda da tela quando ele está fora de vista.
func _rival(o: Mago, e: float) -> void:
	if not o.vivo:
		return
	var p := o.visual.global_position + Vector3(0, 1.0, 0)
	var local := cam.global_transform.affine_inverse() * p
	var s := cam.unproject_position(p) if local.z < -0.5 else Vector2(-1, -1)
	var cor := Color(1.0, 0.25, 0.2)
	if Rect2(Vector2.ZERO, size).has_point(s):
		if j.travado[idx] or j.na_mira[idx]:
			var r := maxf(20.0 * e, size.y * 1.1 / maxf(1.0, -local.z))
			for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var c: Vector2 = s + q * r
				draw_line(c, c - Vector2(q.x * r * 0.5, 0), cor, 4.0 * e)
				draw_line(c, c - Vector2(0, q.y * r * 0.5), cor, 4.0 * e)
			if not j.na_mira[idx]:
				var longe: bool = o.global_position.distance_to(j.magos[idx].global_position) > 55.0
				texto(s + Vector2(0, r + 26 * e), "LONGE: CHEGUE PERTO" if longe else "TEM ALGO NA FRENTE" if j.magos[idx].mag == 0 else "", int(20 * e), Color(1, 0.85, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 4)
		return
	var d := Vector2(local.x, -local.y if local.z < 0.0 else 0.6 * absf(local.x) + 1.0).normalized()
	var c := size * 0.5 + d * Vector2(size.x * 0.36, size.y * 0.3)
	draw_colored_polygon(PackedVector2Array([c + d * 34 * e, c + d.orthogonal() * 20 * e - d * 10 * e, c - d.orthogonal() * 20 * e - d * 10 * e]), cor)


func _menu(tam: Vector2, e: float) -> void:
	var ce := tam * 0.5
	draw_rect(Rect2(Vector2.ZERO, tam), Color(0.02, 0.0, 0.08, 0.25))
	var pulso := 0.5 + 0.5 * sin(j.tempo * 2.0)
	texto(Vector2(ce.x, tam.y * 0.24), "CATACLISMO ARCANO", int(110 * e), Color(1, 0.85, 0.45).lerp(Color(1, 0.6, 1.0), pulso),
		HORIZONTAL_ALIGNMENT_CENTER, 22)
	texto(Vector2(ce.x, tam.y * 0.24 + 56 * e), "Duelo de magos. Magias gigantes. Nem o chão sobrevive.", int(30 * e), Color(1, 1, 1))
	if not j.toque:
		texto(Vector2(ce.x, tam.y * 0.42), "[1]  Contra o computador", int(42 * e), Color(1, 1, 1))
		texto(Vector2(ce.x, tam.y * 0.42 + 58 * e), "[2]  Duelo local — tela dividida (J2 no controle)", int(42 * e), Color(1, 1, 1))
		texto(Vector2(ce.x, tam.y * 0.42 + 116 * e), "[3]  Treino sozinho — sem rival, magias à vontade", int(42 * e), Color(1, 1, 1))
	var n := Mago.MAGIAS.size()
	var lado := 64.0 * e
	var esp := 16.0 * e
	var bx := ce.x - (n * lado + (n - 1) * esp) / 2
	for k in n:
		var r := Rect2(bx + k * (lado + esp), tam.y * 0.68, lado, lado)
		draw_rect(r, Color(0.08, 0.05, 0.14, 0.8))
		draw_rect(r, Color(Mago.MAGIAS[k].cor, 0.8), false, 2.0)
		icone(k, r.get_center(), lado * 0.36, 1.0)
	if j.toque:
		texto(Vector2(ce.x, tam.y * 0.68 + lado + 44 * e), "Esquerda: andar · Direita: mirar · Dois dedos: zoom · Círculo vermelho no chão = vai acertar",
			int(24 * e), Color(0.95, 0.95, 1.0))
		return
	texto(Vector2(ce.x, tam.y * 0.68 + lado + 36 * e), "WASD andar · mouse mirar · clique lançar · 1-9 ou roda trocar magia · espaço pular · Q travar a mira · + e − zoom",
		int(24 * e), Color(0.95, 0.95, 1.0))
	texto(Vector2(ce.x, tam.y * 0.68 + lado + 68 * e), "Controle: analógicos · A pular · RT lançar · LB/RB trocar magia · R3 travar a mira · direcional zoom",
		int(24 * e), Color(0.95, 0.95, 1.0))


func icone(k: int, c: Vector2, s: float, a: float, em: CanvasItem = self) -> void:
	var cor: Color = Mago.MAGIAS[k].cor
	cor.a = a
	match k:
		0:
			var pts := PackedVector2Array()
			for q in 24:
				var t := q / 23.0 * TAU
				var r := s * (0.55 + 0.45 * absf(sin(t * 0.5)))
				pts.append(c + Vector2(sin(t) * r * 0.75, -cos(t) * r * 1.1 + s * 0.2))
			em.draw_colored_polygon(pts, cor)
			em.draw_circle(c + Vector2(0, s * 0.35), s * 0.35, Color(1, 0.95, 0.5, a))
		1:
			for q in 3:
				var d := Vector2.from_angle(q * PI / 3.0) * s
				em.draw_line(c - d, c + d, cor, 3.0)
				for lado in [-1, 1]:
					var p: Vector2 = c + d * 0.6 * lado
					em.draw_line(p, p + d.rotated(0.7 * lado).normalized() * s * 0.3 * -lado, cor, 2.0)
		2:
			for q in 3:
				em.draw_arc(c + Vector2(-s * 0.1, (q - 1) * s * 0.5), s * (0.8 - q * 0.15), PI * 1.1, PI * 2.2, 16, cor, 3.0)
		3:
			em.draw_rect(Rect2(c + Vector2(-s * 0.12, s * 0.2), Vector2(s * 0.24, s * 0.8)), Color(0.5, 0.33, 0.2, a))
			em.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, s * 0.3), c + Vector2(-s * 0.8, s * 0.3)]), cor)
		4:
			for q in 3:
				em.draw_line(c + Vector2(s * 0.2 + q * s * 0.2, -s * 0.2 - q * s * 0.2), c + Vector2(s, -s), Color(1, 0.7, 0.2, a), 3.0)
			em.draw_circle(c + Vector2(-s * 0.15, s * 0.15), s * 0.6, Color(0.45, 0.25, 0.15, a))
			em.draw_arc(c + Vector2(-s * 0.15, s * 0.15), s * 0.6, 0, TAU, 20, cor, 2.0)
		5:
			em.draw_arc(c, s * 0.95, 0, TAU, 32, cor, 3.0)
			em.draw_arc(c, s * 0.7, 0.5, 4.5, 24, Color(1, 0.7, 1, a), 2.0)
			em.draw_circle(c, s * 0.5, Color(0, 0, 0, a))
		6:
			for q in 5:
				var w := s * (1.0 - q * 0.17)
				var y := c.y - s * 0.8 + q * s * 0.4
				em.draw_line(Vector2(c.x - w + q * s * 0.08, y), Vector2(c.x + w + q * s * 0.08, y), cor, 3.0)
		7:
			em.draw_polyline(PackedVector2Array([c + Vector2(s * 0.3, -s), c + Vector2(-s * 0.3, -s * 0.05), c + Vector2(s * 0.25, s * 0.05),
				c + Vector2(-s * 0.35, s)]), Color(1, 0.95, 0.5, a), 4.0)
		8:
			for q in 3:
				var y := c.y - s * 0.1 + q * s * 0.42
				var pts := PackedVector2Array()
				for i in 13:
					pts.append(Vector2(c.x - s + i * s / 6.0, y + sin(i * 1.05) * s * 0.16))
				em.draw_polyline(pts, cor, 3.0)
			em.draw_arc(c + Vector2(s * 0.1, -s * 0.35), s * 0.5, PI * 0.9, PI * 2.1, 18, Color(0.9, 0.98, 1.0, a), 4.0)
