class_name Ator extends Node3D
## Base de quem anda, briga e lança magias (jogador e criaturas).
var P  ## Principal
var nome = ""
var vida = 100.0
var vida_max = 100.0
var energia = 100.0
var energia_max = 100.0
var atk = 10.0
var defesa = 0.0
var vel_base = 4.8
var raio = 0.45
var lado = 0
var estados = {}
var recarga = {}
var prep = {}
var caminho = PackedVector3Array()
var corpo: Node3D
var anim: AnimationPlayer
var mats: Array = []
var morto = false
var tr_anim = 0.0       ## tempo em que uma animação de ação não pode ser trocada
var espera_atk = 0.0
var pulo = {}
var _clarao = 0.0
var tufao = {}
var alt_corpo = 1.8
var _est_cor = Color(0, 0, 0, 0)
var b_recarga = 0.0    ## recarga mais curta (capas, grimório)
var b_cura = 0.0

var vel_v := Vector3.ZERO   ## velocidade de verdade agora (arranca e freia, não liga e desliga)
var _vq := 0               ## quadro do último passo
var _giro := 0.0           ## quanto o corpo ainda falta virar para onde a lógica já olha
var _rot := 1e9
var _incl := Vector2.ZERO
var arranque := 13.0

func velocidade() -> float:
	var v = vel_base
	if estados.has("pressa"): v *= 1.0 + estados.pressa[1]
	if estados.has("veloz"): v *= 1.0 + estados.veloz[1]
	if estados.has("lento"): v *= 1.0 - estados.lento[1]
	return v
func travado() -> bool: return morto or estados.has("atordoado") or not pulo.is_empty()
var pega := ""   ## jeito de segurar a arma: "" uma mão, _l livre, _2 duas mãos, _h haste, _c cajado, _a arco, _b besta
func gesto_de(n: String) -> String: return n + pega if pega != "" and anim.has_animation(n + pega) else n
func tocando() -> String: return anim.current_animation.trim_suffix(pega) if pega != "" else String(anim.current_animation)
func toca(n: String, esp := 1.0, trava := 0.0, mist := 0.12) -> void:
	if anim == null: return
	n = gesto_de(n)
	if not anim.has_animation(n): return
	if trava <= 0 and (tr_anim > 0 or anim.current_animation == n): 
		if tr_anim <= 0: anim.speed_scale = esp
		return
	if trava > 0: tr_anim = trava
	if trava > 0 and anim.current_animation == n: anim.stop(true)   # o mesmo golpe outra vez recomeça; golpe diferente entra misturado, sem estalo
	anim.play(n, mist, 1.0); anim.speed_scale = esp
	if trava > 0: anim.seek(0, true)

func estado(n: String, dur: float, val: float, de: Ator = null) -> void:
	if morto: return
	if n in ["sangra", "veneno", "queima"] and de: val *= de.atk
	if n in ["escudo", "regen"]: val *= atk
	if n == "atordoado":
		if estados.has("firme"): return
		estados["firme"] = [dur + 2.5, 0]; prep = {}; tufao = {}
		if self is Criatura: dur *= 0.35 if self.chefe != "" else 1.0
	estados[n] = [maxf(dur, estados.get(n, [0, 0])[0]), val, de]
	if n == "energia": estados[n] = [dur, val]
func _cor_estado() -> void:
	var c = Color(0, 0, 0, 0)
	if estados.has("preso"): c = Color(0.45, 0.8, 1.0, 0.45)
	elif estados.has("queima"): c = Color(1.0, 0.45, 0.15, 0.30)
	elif estados.has("veneno"): c = Color(0.5, 0.85, 0.1, 0.35)
	elif estados.has("lento"): c = Color(0.55, 0.75, 1.0, 0.28)
	elif estados.has("furia"): c = Color(1.0, 0.5, 0.3, 0.14)
	if c != _est_cor: _est_cor = c; for m in mats: m.set_shader_parameter("estado", c)

func _vira_corpo(d: float) -> void:   ## a lógica vira na hora; o corpo acompanha com peso e se inclina na curva e na arrancada
	if corpo == null: return
	if _rot > 1e8: _rot = rotation.y
	var dg := angle_difference(_rot, rotation.y); _rot = rotation.y; if absf(dg) > 0.30: _giro = wrapf(_giro - dg, -PI, PI)
	_giro *= exp(-15.0 * d); if Engine.get_process_frames() - _vq > 1: vel_v *= exp(-16.0 * d)
	var corre := clampf(vel_v.length() / 5.0, 0.0, 1.4); _incl = _incl.lerp(Vector2(0.05 * corre, clampf(-dg / maxf(d, 0.004) * 0.035, -0.20, 0.20) * corre), 1.0 - exp(-9.0 * d))
	corpo.rotation = Vector3(_incl.x, _giro, _incl.y); var mo = get("montaria"); if is_instance_valid(mo): mo.rotation = Vector3(0, _giro, _incl.y * 0.6)
func base(d: float) -> void:
	if not morto: _vira_corpo(d)
	tr_anim = maxf(0, tr_anim - d); espera_atk = maxf(0, espera_atk - d * (1.0 + (estados.ligeiro[1] if estados.has("ligeiro") else 0.0) + (estados.agil[1] if estados.has("agil") else 0.0)))
	for k in recarga.keys():
		recarga[k] -= d
		if recarga[k] <= 0: recarga.erase(k)
	if _clarao > 0: _clarao = maxf(0, _clarao - d * 5); for m in mats: m.set_shader_parameter("clarao", _clarao * (0.12 if lado == 0 else 0.32))
	if morto: return
	for k in estados.keys():
		var e: Array = estados[k]; e[0] -= d
		if k in ["sangra", "veneno", "queima"]:
			e.resize(4); e[3] = (e[3] if e[3] != null else 0.0) + d
			if e[3] >= 0.5: e[3] -= 0.5; ferir(e[1] * 0.5, e[2] if is_instance_valid(e[2]) else null, {"mudo": true, "el": {"sangra": "sangue", "veneno": "veneno", "queima": "fogo"}[k]})
			if morto: return
		if k == "regen": curar(e[1] * d, false)
		if k == "energia": energia = minf(energia_max, energia + e[1] * d)
		if e[0] <= 0 or (k == "escudo" and e[1] <= 0): estados.erase(k)
	_cor_estado()
	if not pulo.is_empty(): _pular(d); return
	if not tufao.is_empty():
		tufao.t -= d; tufao.p -= d
		if tufao.p <= 0:
			tufao.p = 0.35; P.atinge_circulo(self, position, tufao.h.r, tufao.h); Som.toca("golpe_0", 0.6, position)
		toca("girar", 2.0)
		if tufao.t <= 0: tufao = {}
	if not prep.is_empty():
		prep.t -= d
		if prep.t <= 0: var h = prep; prep = {}; _soltar(h.id, h.p)

func andar(dir: Vector3, d: float, forca := 1.0) -> bool:
	if dir.length() < 0.01 or estados.has("preso"): return false
	dir.y = 0; dir = dir.normalized(); _vq = Engine.get_process_frames(); vel_v = vel_v.lerp(dir * velocidade() * forca, 1.0 - exp(-arranque * d)); rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-14 * d)); return _desliza(vel_v * d)
func _desliza(v: Vector3) -> bool:   ## anda; se bate, escorrega pela parede no ângulo mais próximo em vez de travar
	if P.mundo.cabe(position + v) or not P.mundo.cabe(position): position += v; return true
	for g in [0.35, 0.7, 1.05, 1.4]:
		for s in [_lado_p, -_lado_p]:
			var u: Vector3 = v.rotated(Vector3.UP, g * s) * maxf(0.30, cos(g)); if P.mundo.cabe(position + u): position += u; _lado_p = s; return true
	vel_v = Vector3.ZERO; return false
var _lado_p := 1.0
func seguir(d: float) -> bool:
	if caminho.is_empty(): return false
	var a = caminho[0]; var v = Vector3(a.x - position.x, 0, a.z - position.z); var passo = velocidade() * d
	if v.length() <= maxf(passo * 1.2, 0.12): caminho.remove_at(0); return not caminho.is_empty()
	if not andar(v, d): caminho.clear(); return false
	return true
func olha(p: Vector3) -> void: var v = p - position; if Vector2(v.x, v.z).length() > 0.05: rotation.y = atan2(v.x, v.z)
func dist(o: Node3D) -> float: return Vector2(position.x - o.position.x, position.z - o.position.z).length()

# ------------------------------------------------------------------- magias
func pode_lancar(id: String) -> String:
	var h: Dictionary = Dados.HAB[id]
	if morto or travado(): return "x"
	if recarga.has(id): return "Recarregando"
	if estados.has("silencio") and not h.get("limpa", false): return "Silenciado"
	if energia < h.get("en", 0): return "Sem energia"
	if h.t in ["investida", "piscar"] and estados.has("preso"): return "Preso no lugar"
	if not prep.is_empty(): return "x"
	return ""
func lancar(id: String, p: Vector3) -> bool:
	if pode_lancar(id) != "": return false
	var h: Dictionary = Dados.HAB[id]; if P.on: P.on.lancou(self, id, p)
	energia -= h.get("en", 0); recarga[id] = h.cd * (1.0 - b_recarga); if h.t != "suprema": caminho.clear()
	var alc: float = h.get("alc", 0.0); var v = Vector3(p.x - position.x, 0, p.z - position.z)
	if h.t != "buff" and h.t != "tufao" and v.length() > 0.1: rotation.y = atan2(v.x, v.z)
	if h.get("re", false): v = -v.normalized() * alc
	if alc > 0 and v.length() > alc: v = v.normalized() * alc
	if h.t == "area" and alc < 3.5: v = Vector3(sin(rotation.y), 0, cos(rotation.y)) * alc
	if h.t == "zona" and alc == 0: v = Vector3.ZERO
	p = position + v; p.y = P.mundo.chao(p.x, p.z); var c: float = h.get("c", 0.0)
	if h.has("anim"): var cp = 0.55 if anim and anim.has_animation(h.anim) else 0.0; toca(h.anim, 1.0 if c < 0.5 else clampf(0.55 / c, 0.55, 1.0), maxf(c + 0.22, cp) if h.t != "suprema" else 0.29, 0.06)
	if lado == 1 and c > 0:
		match h.t:
			"golpe": P.efe.aviso(position, h.alc, c, h.ang, rotation.y)
			"volta": P.efe.aviso(position, h.r, c)
			"area", "zona", "investida": P.efe.aviso(p, h.r, c + (0.3 if h.t == "investida" else 0.0))
			"tiro": if h.get("qtd", 1) < 3: P.efe.aviso(position, h.alc * 0.8, c, 5.0, rotation.y)
	if h.el != "aco" and h.t != "buff" or c >= 0.5: P.efe.canaliza(self, h, maxf(c, 0.12))
	if c <= 0: _soltar(id, p)
	else: prep = {"id": id, "t": c, "p": p, "c": c}
	return true
func _self(L, h) -> void:
	for e in L: estado(e[0], e[1], e[2], self)
	P.efe.aura(self, h.el, h)
func _soltar(id: String, p: Vector3) -> void:
	var h: Dictionary = Dados.HAB[id]; Som.toca(h.get("som", ""), 0.9, position)
	if self is Jogador: P.jogador.gastou(id)
	match h.t:
		"golpe": P.efe.corte(self, h); P.atinge_cone(self, h)
		"volta":
			if h.has("cura"): curar(atk * h.cura); P.cura_aliado(self, h.r, atk * h.cura); P.efe.cura(position, h.r * 0.6)
			P.efe.volta(position, h, rotation.y)
			if h.r >= 6.5 and h.el == "terra": P.treme(0.5)
			P.atinge_circulo(self, position, h.r, h)
		"area": P.cai_area(self, p, h)
		"tiro":
			var n: int = h.get("qtd", 1); var v = p - position; var y = atan2(v.x, v.z) if Vector2(v.x, v.z).length() > 0.1 else rotation.y
			for k in n: P.atira(self, y + deg_to_rad(h.get("abre", 0.0)) * ((k + 0.5) / n - 0.5) if n > 1 else y, h)
		"investida", "piscar":
			if h.t == "piscar":
				P.efe.chegada(position, h.el, true); var de = position
				var v = p - position; var q = p; var k = 1.0
				while k > 0 and not P.mundo.cabe(q): k -= 0.08; q = position + v * maxf(k, 0)
				position = Vector3(q.x, P.mundo.chao(q.x, q.z), q.z); P.efe.chegada(position, h.el)
				if h.el == "raio": P.efe.relampago(de + Vector3(0, 1, 0), position + Vector3(0, 1, 0))
				if h.has("dano"): P.efe.estouro(position, h.r, h.el); P.atinge_circulo(self, position, h.r, h)
				if h.has("est"): _self(h.est, h)
			else:
				var v = p - position; var q = p; var k = 1.0
				while k > 0 and not (P.mundo.cabe(q) and (h.get("salto", false) or P.mundo.reta(position, q))): k -= 0.06; q = position + v * maxf(k, 0)
				var dd = position.distance_to(q); pulo = {"de": position, "a": q, "t": 0.0, "d": clampf(dd / (17.0 if h.get("salto", false) else 24.0), 0.12, 0.6), "alt": minf(dd * 0.3, 2.4) if h.get("salto", false) else 0.0, "h": h, "ja": {}, "id": id}
				if h.has("est_p"): _self(h.est_p, h)
				Desenho.trilha(P, position, q, h)
		"buff":
			if h.get("limpa", false): for k in ["lento", "preso", "sangra", "veneno", "queima", "silencio"]: estados.erase(k)
			_self(h.est, h)
		"cura": curar(atk * h.cura); P.cura_aliado(self, 6.0, atk * h.cura * 0.7); Desenho.cura(P, position, 1.6, h.el)
		"zona": P.zona(self, p, h)
		"corrente": P.corrente(self, p, h)
		"suprema": P.suprema(self, h, p)
		"tufao": tufao = {"t": h.dur, "p": 0.0, "h": h}; Desenho.tufao(P, self, h)
func _pular(d: float) -> void:
	var q = pulo; q.t += d / q.d; var k: float = minf(q.t, 1.0); var a: Vector3 = q.de; var b: Vector3 = q.a; var r = a.lerp(b, k)
	position = Vector3(r.x, lerpf(P.mundo.chao(a.x, a.z), P.mundo.chao(b.x, b.z), k) + sin(k * PI) * q.alt, r.z)
	if q.h.get("caminho", false) or q.id == "ada_ceifa": P.atinge_circulo(self, position, 1.5, q.h, q.ja); pass
	if k >= 1.0:
		var h: Dictionary = q.h; pulo = {}
		if h.get("r", 0) > 0 and h.has("dano"):
			Desenho.chega(P, position, h); P.efe._marca_chao(position, h.r, h.el)
			if h.get("salto", false): P.treme(0.35); Som.toca("terra", 0.8, position)
			P.atinge_circulo(self, position, h.r, h, q.ja)
		else: P.efe.poeira(position, 5)

# ------------------------------------------------------------------- vida
func curar(v: float, mostra := true) -> void:
	if morto: return
	v = minf(v * (1.0 + b_cura), vida_max - vida); vida += v
	if mostra and v >= 1: P.hud.numero(position + Vector3(0, alt_corpo, 0), "+%d" % v, Color("7dff7a"), 1.0)
func bater(o: Ator, mult: float, h := {}) -> void:  ## calcula e aplica dano em outro
	if o.morto: return
	var v = atk * mult * randf_range(0.93, 1.07)
	if estados.has("furia"): v *= 1.0 + estados.furia[1]
	if estados.has("forte"): v *= 1.0 + estados.forte[1]
	if estados.has("oculto"): estados.erase("oculto")
	if h.has("final") and o.vida < o.vida_max * 0.35: v *= 1.0 + h.final
	var crit = randf() < 0.08
	if crit: v *= 1.6
	var longe = P.on != null and Online.longe(o); var f = o.ferir(v, self, {"crit": crit, "el": h.get("el", "aco")}) if not longe else P.on.bateu(self, o, v, crit, h)
	if h.has("suga"): curar(f * h.suga)
	if estados.has("sede"): curar(f * estados.sede[1])
	if estados.has("sanguineo"): curar(f * estados.sanguineo[1], false)
	if h.has("est") and not longe and not o.morto and h.est[0] is String: o.estado(h.est[0], h.est[1], h.est[2], self)
	if f > 0 and is_instance_valid(o) and o.estados.has("reflete"): ferir(f * o.estados.reflete[1], null, {"mudo": true, "el": "luz"})
func ferir(v: float, de: Ator, o := {}) -> float:
	if morto or v <= 0: return 0.0
	var df = defesa + (estados.defesa[1] if estados.has("defesa") else 0.0) + (estados.robusto[1] if estados.has("robusto") else 0.0); v *= 1.0 - minf(df, 0.8)
	if estados.has("escudo"):
		var a: float = minf(v, estados.escudo[1]); estados.escudo[1] -= a; v -= a
		if a > 0 and v <= 0: P.hud.numero(position + Vector3(0, alt_corpo, 0), "bloqueou", Color("a8d8ff"), 0.8); return 0.0
	vida -= v; _clarao = 1.0
	if not o.get("quieto", false): P.hud.numero(position + Vector3(randf_range(-0.3, 0.3), alt_corpo, 0), str(int(maxf(v, 1))), (Color("ff6a5a") if lado == 0 else (Color("ffd23a") if o.get("crit", false) else Color.WHITE)) if not o.get("mudo", false) else Dados.EL[o.el][0], 1.45 if o.get("crit", false) else (0.8 if o.get("mudo", false) else 1.0))
	if not o.get("mudo", false):
		impacto(o.get("el", "aco"))
		if tr_anim <= 0 and prep.is_empty() and v > vida_max * 0.06: toca("dano", 1.4, 0.25)
	levou(de, v)
	if vida <= 0: vida = 0; morrer(de)
	return v
func impacto(eb: String) -> void:   ## som, faísca e brasa de quem levou um golpe
	Som.toca("acerto_%d" % (randi() % 3) if eb in ["aco", "sangue", "vento", "vida"] else "bate_" + ("luz" if eb == "arcano" else eb), 0.75, position); Desenho.bate(P, position + Vector3(0, alt_corpo * 0.6, 0), eb, alt_corpo / 1.8)
	if eb != "aco": P.efe.brasa(self, eb, (1.7 if eb == "fogo" else 0.9) * (0.45 if P.no_golpe else 1.0), 0.32 if P.no_golpe else 0.95)
func levou(_de: Ator, _v: float) -> void: pass
func morrer(_de: Ator) -> void:
	morto = true; estados.clear(); _cor_estado(); prep = {}; tufao = {}; pulo = {}; caminho.clear(); tr_anim = 0; toca("morrer", 1.0, 2.0)
