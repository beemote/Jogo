class_name Sitio extends Node3D
## O terreno do jogador fora do portão norte: canteiros, currais, casa. Desenha o que está em Jogo.sitio.
var P
var c := Vector3.ZERO
var nos: Array = []
var coisas: Array = []
var bichos: Array = []
var _t := 0.0
var _marca := ""
const LOTE := [Vector2(-1.0, -10.5), Vector2(2.6, -10.5), Vector2(6.2, -10.5), Vector2(9.8, -10.5), Vector2(-1.0, -6.6), Vector2(2.6, -6.6), Vector2(6.2, -6.6), Vector2(9.8, -6.6)]
const CURRAL := [Vector2(-10.2, 3.0), Vector2(-10.2, 9.8), Vector2(9.8, 3.0), Vector2(9.8, 9.8)]
func _ready() -> void: c = Vector3(P.mundo.dados.sitio[0], 0, P.mundo.dados.sitio[1]); Jogo.sitio_mudou.connect(func(): _marca = "")
func _y(p: Vector3) -> Vector3: return Vector3(p.x, P.mundo.h(p.x, p.z), p.z)
func lote(k: int) -> Vector3: return _y(c + Vector3(LOTE[k].x, 0, LOTE[k].y))
func curral(k: int) -> Vector3: return _y(c + Vector3(CURRAL[k].x, 0, CURRAL[k].y))
func casa() -> Vector3: return _y(c + Vector3(-9, 0, -9))
func _no(n: String, p: Vector3, g := 0.0, e := 1.0) -> Node3D: var i := Pecas.inst(n); i.position = p; i.rotation.y = g; i.scale = Vector3.ONE * e; add_child(i); nos.append(i); return i
func _coisa(d: Dictionary) -> void: var x := {"t": 1, "cheio": true, "r": 2.3}.merged(d, true); coisas.append(x); P.baus.append(x)
func _process(d: float) -> void:
	_t -= d
	if _t <= 0 and Jogo.jogando:
		_t = 1.0; var m := ""
		for l in Jogo.sitio.lotes: m += "%d%s," % [l.t, l.t > 0 and Jogo.falta(l, Dados.T_PLANTA[int(l.t)]) <= 0]
		for q in Jogo.sitio.currais: m += "%s%d%s%s," % [q.a, q.t, q.come, q.come and Jogo.falta(q, Jogo.dur_curral(q)) <= 0]
		m = "%s|%s" % [Jogo.sitio.nv, m]
		if m != _marca: _marca = m; _refaz()
	for b in bichos:  # passeiam um pouco no cercado
		b.t -= d
		if b.t <= 0: b.t = randf_range(1.5, 5.0); b.alvo = b.lar + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.3, 1.3)) if randf() < 0.6 else b.no.position
		var v: Vector3 = b.alvo - b.no.position; v.y = 0; var anda := v.length() > 0.1
		if anda: b.no.position += v.normalized() * d * 0.6; b.no.rotation.y = lerp_angle(b.no.rotation.y, atan2(v.x, v.z), minf(1, d * 5))
		if b.anim: var n := "andar" if anda else "parado"; if b.anim.current_animation != n: b.anim.play(n, 0.2)
		if not b.anim: b.no.rotation.x = 0.0 if anda else maxf(0, sin(Time.get_ticks_msec() * 0.006 + b.f)) * 0.5
		if randf() < d * 0.03 and P.jogador and P.jogador.position.distance_to(b.no.position) < 14: Som.toca(b.som, 0.5, b.no.position)
func _refaz() -> void:
	for n in nos: n.queue_free()
	for x in coisas: P.baus.erase(x)
	nos = []; coisas = []; bichos = []; var S: Dictionary = Jogo.sitio
	if S.nv == 0: _no("placa_venda", _y(c + Vector3(0, 0, 4)), 0, 1.25); return
	_no("casa_c" if S.nv == 1 else "casa_a", casa(), 0.0, 0.85); for j in range(-2, 3): for i in range(-2, 3): P.mundo.solida(casa() + Vector3(i, 0, j), true)
	_coisa({"p": casa() + Vector3(0, 0, 3.0), "tipo": "sitio", "q": ["casa", 0], "titulo": "Casa", "alt": 1.8, "rr": 1.0})
	for k in S.lotes.size():
		var l: Dictionary = S.lotes[k]; var p := lote(k); _no("canteiro", p, 0, 1.25); var pronto: bool = l.t > 0 and Jogo.falta(l, Dados.T_PLANTA[int(l.t)]) <= 0
		if l.t > 0: _no("planta_%d" % l.t if pronto else "broto", p, 0, 1.25)
		_coisa({"p": p, "tipo": "sitio", "q": ["lote", k], "titulo": "Colher" if pronto else "", "alt": 0.6, "rr": 1.3})
	for k in S.currais.size():
		var q: Dictionary = S.currais[k]; var p := curral(k); _no("cocho", p + Vector3(0, 0, -1.7)); for i in [-1, 1]: _no("cerca", p + Vector3(i * 1.1, 0, -2.5)); for s in [-1, 1]: _no("cerca", p + Vector3(s * 2.3, 0, i * 1.1 - 0.3), PI / 2)
		var pronto: bool = q.come and Jogo.falta(q, Jogo.dur_curral(q)) <= 0; _coisa({"p": p + Vector3(0, 0, 1.6), "tipo": "sitio", "q": ["curral", k], "titulo": "Recolher" if pronto else ("Alimentar" if q.a != "" and not q.come else ("Curral vazio" if q.a == "" else "")), "alt": 1.0, "rr": 1.8})
		if q.a == "": continue
		if q.t == 5:
			for i in 2: _no("colmeia", p + Vector3(i * 1.6 - 0.8, 0, -0.3))
			continue
		for i in (4 if q.t == 2 and q.a != "potro" else 2 if q.a != "potro" else 1):
			var n: String = "cavalo" if q.a == "potro" else {2: "galinha", 3: "cabra", 4: "vaca", 6: "ema"}[int(q.t)]; var lar := p + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1, 1)); var no: Node3D; var an = null
			if n in ["galinha", "ema"]: no = _no(n, lar, randf() * TAU)
			else: no = Pecas.cena(n).instantiate(); add_child(no); nos.append(no); Pecas.veste(no); an = Pecas.anima(no); no.position = lar; no.scale = Vector3.ONE * (0.62 if q.a == "potro" else (0.82 if n == "vaca" else 1.0)); an.play("parado"); an.seek(randf(), true)
			bichos.append({"no": no, "lar": lar, "alvo": lar, "t": randf() * 3, "anim": an, "f": randf() * 6, "som": {"galinha": "cacarejo", "ema": "cacarejo", "vaca": "mugido"}.get(n, "")})
