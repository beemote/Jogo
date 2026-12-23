class_name Criatura extends Ator
## Bichos, bandidos, mortos-vivos e chefes.
var tipo = ""
var t = 1
var lar = Vector3.ZERO
var alvo: Ator = null
var fase = "calmo"
var pensa = 0.0
var habs: Array = []
var alcance = 1.8
var couro = 0
var chefe = ""
var lider = false
var bravo = true
var grupo = {}
var some = 0.0
var ruido_t = 0.0
var enfurecido = false
const VISUAL := [{"cabelo": "cabelo_curto", "cor_cabelo": 1, "barba": true, "pele": 2, "extra": ["mascara"]}, {"cabelo": "cabelo_longo", "cor_cabelo": 2, "barba": false, "pele": 1, "extra": ["mascara"]}, {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": true, "pele": 3}]
func montar(tp: String, nivel: int, g: Dictionary, k: int) -> void:
	tipo = tp; t = nivel; grupo = g; lado = 1; var b: Array = Dados.BICHOS[tp]; nome = b[0]; chefe = g.get("chefe", ""); lider = g.get("lider", false) and k == 0
	var e: float = g.get("esc", 1.0); if lider: e *= 1.22
	var tinta: Color = Dados.TINTA[t]
	if tp == "bandido":
		corpo = Pecas.cena("gente").instantiate(); add_child(corpo); var v: Dictionary = VISUAL[k % 3].duplicate(); v["roupa"] = Color(0.85, 0.62, 0.5); v["t"] = t
		var eq = {"peito": {"id": "peito_couro", "t": t}, "pes": {"id": "pes_couro", "t": t}, "arma": {"id": ["espada_a", "machado_a", "adagas_a"][k % 3], "t": t}}
		if lider: eq.peito.id = "peito_placa"; eq["cabeca"] = {"id": "cabeca_couro", "t": t}; eq["capa"] = {"id": "capa", "t": t}; eq.arma.id = "machado_b"
		mats = Jogador.pinta(corpo, v, eq); Jogador.arma(corpo.find_children("*", "Skeleton3D", true, false)[0], eq, {})
	else:
		corpo = Pecas.cena("esqueleto" if tp.begins_with("esqueleto") else tp).instantiate(); add_child(corpo); mats = Pecas.veste(corpo, tinta)
		if tp.begins_with("esqueleto"): Jogador.arma(corpo.find_children("*", "Skeleton3D", true, false)[0], {"arma": {"id": "gelo_b" if tp.ends_with("mago") else ["espada_a", "machado_a"][k % 2], "t": t}, "mao2": {"id": "escudo_a", "t": t}} if tp == "esqueleto" and k % 2 == 0 else {"arma": {"id": "raio_a" if tp.ends_with("mago") else "machado_a", "t": t}}, {})
	anim = Pecas.anima(corpo); anim.play("parado"); anim.seek(randf() * 2, true); corpo.scale = Vector3.ONE * e * (1.0 + 0.04 * (k % 3))
	var mv = 1.0; var md = 1.0
	if lider: mv = 3.2; md = 1.25
	if chefe != "": nome = chefe; mv = 26.0; md = 1.45; habs = Dados.HAB_CHEFE[tp]
	else: habs = b[6]
	if lider: nome = g.get("nome", "Líder " + nome)
	vida_max = 105.0 * pow(1.52, t - 1) * b[1] * mv; vida = vida_max; atk = 10.0 * pow(1.44, t - 1) * b[2] * md; defesa = 0.03 * t; vel_base = b[3]; alcance = b[4] * (e if chefe != "" else 1.0); raio = b[5] * e; bravo = b[9]; energia = 1e9; alt_corpo = {"golem": 2.4, "golem_brasa": 2.4, "ente": 2.6, "rainha_raiz": 2.6, "urso_neve": 1.6, "sapo": 1.2, "aranha": 1.2, "capivara": 1.0, "lobo": 1.2, "lobo_neve": 1.2, "javali": 1.2, "onca": 1.2, "cervo": 1.8}.get(tp, 1.9) * e
	couro = int(ceil(b[7] * (2 + (3 if lider else 0)))); lar = position; pensa = randf() * 3; for h in habs: recarga[h] = randf_range(1.5, 5.0)
func agro(a: Ator, chama := true) -> void:
	if morto or fase == "volta" or a.morto: return
	if alvo == null and Dados.BICHOS[tipo][8] != "" and chama: Som.toca(Dados.BICHOS[tipo][8], 0.8, position)
	alvo = a; fase = "caca"
	if chama: for c in P.criaturas: if c != self and c.grupo == grupo and c.fase == "calmo": c.agro(a, false)
func levou(de: Ator, _v: float) -> void:
	if de and de.lado == 0: agro(de)
	if chefe != "" and not enfurecido and vida < vida_max * 0.4 and vida > 0: enfurecido = true; estado("furia", 999, 0.25); estado("ligeiro", 999, 0.3); P.efe.aura(self, "sangue"); P.treme(0.5); Som.toca("urro", 1.0); Jogo.aviso.emit(chefe + " se enfureceu!", Color("ff6a4a"))
func _process(d: float) -> void:
	if P == null: return
	base(d)
	if morto:
		some += d
		if some > 1.6 and couro <= 0 or some > 40: var k = (some - (1.6 if couro <= 0 else 40.0)) if some > 40 or some < 6 else 1.0; for m in mats: m.set_shader_parameter("some", clampf(k / 0.9, 0, 1)); if k > 0.95 or some > 41: P.criaturas.erase(self); queue_free()
		return
	if pulo.is_empty(): position.y = lerpf(position.y, P.mundo.chao(position.x, position.z), 1.0 - exp(-14 * d))
	if travado() or not prep.is_empty() or tr_anim > 0.05 and not tufao.is_empty(): return
	var andou = false; var J: Jogador = P.jogador; pensa -= d
	match fase:
		"calmo":
			if not caminho.is_empty(): vel_base *= 0.42; andou = seguir(d); vel_base /= 0.42; toca("andar" if andou else "parado", 1.0); 
			else: toca("parado")
			if pensa <= 0:
				pensa = randf_range(2.5, 7.0); if chefe == "": var q = lar + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * grupo.r; if P.mundo.cabe(q, 0.6) and P.mundo.reta(position, q): caminho = PackedVector3Array([q])
			if bravo and not J.morto and dist(J) < (7.0 if chefe == "" else 13.0) * (0.55 if J.vida_max > vida_max * 6 and t < 4 else 1.0) and not J.estados.has("oculto") and not P.mundo.na_cidade(J.position): agro(J)
			return
		"volta":
			vida = minf(vida_max, vida + vida_max * 0.35 * d); vel_base *= 1.5
			if caminho.is_empty(): caminho = P.mundo.rota(position, lar)
			andou = seguir(d); vel_base /= 1.5; toca("correr" if andou else "parado", 1.2)
			if Vector2(position.x - lar.x, position.z - lar.z).length() < 1.5 or not andou: fase = "calmo"; caminho.clear(); enfurecido = false; estados.clear()
			return
		"caca":
			if not is_instance_valid(alvo) or alvo.morto or alvo.estados.has("oculto") or Vector2(position.x - lar.x, position.z - lar.z).length() > (26.0 if chefe == "" else 24.0) or P.mundo.na_cidade(position): alvo = null; fase = "volta"; caminho.clear(); return
			if not bravo and vida > vida_max * 0.0 and t <= 1 and tipo == "cervo" and pensa < -4: fase = "volta"; alvo = null; return
			var dd = dist(alvo) - alvo.raio
			if tr_anim > 0.1: return
			for h in habs:
				var H: Dictionary = Dados.HAB[h]
				if not recarga.has(h) and dd < H.get("alc", H.get("r", 3.0)) * 0.92 + (raio if chefe != "" else 0.0) and (H.t != "investida" or dd > 2.2) and energia > 0:
					olha(alvo.position); lancar(h, alvo.position); recarga[h] = H.cd * randf_range(0.85, 1.3) * (0.7 if enfurecido else 1.0); return
			if dd > alcance:
				if P.mundo.reta(position, alvo.position): caminho = PackedVector3Array([alvo.position])
				elif caminho.is_empty() or pensa <= 0: pensa = 0.6; caminho = P.mundo.rota(position, alvo.position)
				var ant = position; andou = seguir(d); _separa(d)
				if andou or position != ant: toca("correr", clampf(velocidade() / 5.0, 0.7, 1.4)); andou = true
				else: toca("parado")
			else:
				caminho.clear(); olha(alvo.position); toca("parado"); _separa(d)
				if espera_atk <= 0: espera_atk = randf_range(1.35, 1.7); _golpe()
func _separa(d: float) -> void:
	for c in P.criaturas:
		if c != self and not c.morto: var v: Vector3 = position - c.position; v.y = 0; var l = v.length(); var m: float = raio + c.raio; if l < m * 1.15 and l > 0.01: var q = position + v / l * (m * 1.15 - l) * minf(1, d * 9); if P.mundo.cabe(q): position = q
func _golpe() -> void:
	var a = alvo; var n = "golpe1" if randf() < 0.6 else "golpe2"
	if tipo == "esqueleto_mago": toca("conjurar", 1.0, 0.6, 0.06); await get_tree().create_timer(0.35).timeout; if not morto and is_instance_valid(a): P.atira(self, rotation.y, {"n": "", "el": "sombra", "t": "tiro", "dano": 0.8, "alc": 12, "vel": 13, "fx": "orbe"}); return
	toca(n, 1.0, 0.6, 0.06); await get_tree().create_timer(0.32).timeout
	if morto or not is_instance_valid(a) or estados.has("atordoado"): return
	if dist(a) - a.raio <= alcance + 0.8: bater(a, 1.0)
	Som.toca("golpe_%d" % (randi() % 3), 0.5, position)
func morrer(de: Ator) -> void: super.morrer(de); P.criatura_caiu(self)
