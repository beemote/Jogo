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
var fantoche = false      ## quem move é o aparelho de outra pessoa
var cid = -1              ## número dela no mapa compartilhado
var partic = {}           ## quem ajudou a derrubar
var rp = Vector3.ZERO
var rg = 0.0
const GENTE := ["rival", "cacador", "rei_ferro", "monge", "druida", "cavaleiro", "encantado", "ventania"]
## facções: armas, armadura, cor da roupa, cor da pele que brilha
const FACCAO := {"monge": [["maca_a", "bastao_b", "luz_a", "luz_b"], "pano_f", Color(1.05, 0.95, 0.80)], "druida": [["vida_b", "fera_a", "fera_b", "vida_a"], "pano_c", Color(0.80, 1.25, 0.62)], "cavaleiro": [["espada_b", "lanca_b", "maca_b", "machado_b"], "placa_c", Color(0.95, 0.78, 0.80)], "encantado": [["arcano_b", "gelo_b", "arcano_a", "luvas_h"], "pano_e", Color(0.95, 1.0, 1.5)]}
const VISUAL := [{"cabelo": "cabelo_curto", "cor_cabelo": 1, "barba": true, "pele": 2, "extra": ["mascara"]}, {"cabelo": "cabelo_longo", "cor_cabelo": 2, "barba": false, "pele": 1, "extra": ["mascara"]}, {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": true, "pele": 3}]
func montar(tp: String, nivel: int, g: Dictionary, k: int) -> void:
	tipo = tp; t = nivel; grupo = g; lado = 1; var b: Array = Dados.BICHOS[tp]; nome = b[0]; chefe = g.get("chefe", ""); lider = g.get("lider", false) and k == 0
	var e: float = g.get("esc", 1.0); if lider: e *= 1.22
	var tinta: Color = Dados.TINTA[t]
	if tp in GENTE: _gente(tp, k)
	elif tp == "bandido":
		corpo = Pecas.cena("gente").instantiate(); add_child(corpo); var v: Dictionary = VISUAL[k % 3].duplicate(); v["roupa"] = Color(0.85, 0.62, 0.5); v["t"] = t
		var tr: String = ["", "_b", "_c"][(k + t) % 3]; var eq = {"peito": {"id": "peito_couro" + tr, "t": t}, "pes": {"id": "pes_couro" + tr, "t": t}, "arma": {"id": ["espada_a", "machado_a", "adagas_a"][k % 3], "t": t}}
		if lider: eq.peito.id = "peito_placa_c"; eq.pes.id = "pes_placa_c"; eq["cabeca"] = {"id": "cabeca_placa_c", "t": t}; eq["capa"] = {"id": "capa", "t": t}; eq.arma.id = "machado_b"
		mats = Jogador.pinta(corpo, v, eq); pega = Jogador.pegada(eq); Jogador.arma(corpo.find_children("*", "Skeleton3D", true, false)[0], eq, {})
	else:
		corpo = Pecas.cena("esqueleto" if tp.begins_with("esqueleto") else tp).instantiate(); add_child(corpo); mats = Pecas.veste(corpo, tinta)
		if tp.begins_with("esqueleto"): Jogador.arma(corpo.find_children("*", "Skeleton3D", true, false)[0], {"arma": {"id": "gelo_b" if tp.ends_with("mago") else ["espada_a", "machado_a"][k % 2], "t": t}, "mao2": {"id": "escudo_a", "t": t}} if tp == "esqueleto" and k % 2 == 0 else {"arma": {"id": "raio_a" if tp.ends_with("mago") else "machado_a", "t": t}}, {})
	anim = Pecas.anima(corpo); anim.play(gesto_de("parado")); anim.seek(randf() * 2, true); corpo.scale = Vector3.ONE * e * (1.0 + 0.04 * (k % 3))
	var mv = 1.0; var md = 1.0
	if lider: mv = 3.2; md = 1.25
	if tp == "rival": mv = 4.4 / (1.0 + 0.45 * (int(g.n) - 1)); md = 1.0
	if tp == "cacador": mv = 2.6; md = 1.1
	if chefe != "": nome = chefe; mv = 16.0 if not g.get("mini", false) else 7.5; md = 1.12 if not g.get("mini", false) else 1.1; habs = Dados.HAB_CHEFE.get(tp, b[6] + ["c_esmaga"]) if tp != "cacador" else habs + ["c_laminas"]
	elif habs.is_empty(): habs = b[6]
	if tp == "rival": nome = Dados.RIVAIS[int(g.rival)][0]
	if lider: nome = g.get("nome", "Líder " + nome)
	var gr: bool = chefe != "" and not g.get("mini", false)
	vida_max = 105.0 * pow(1.50, t - 1) * (minf(b[1], 1.25) if gr else b[1]) * mv; vida = vida_max; atk = 10.0 * pow(1.42, t - 1) * (minf(b[2], 1.1) if gr else b[2]) * md; defesa = 0.03 * t; vel_base = b[3]; alcance = (arma.alc * (0.85 if arma.has("tiro") else 1.0) if not arma.is_empty() else b[4] * (e if chefe != "" else 1.0)); raio = b[5] * e; bravo = b[9]; energia = 1e9; alt_corpo = {"golem": 2.4, "golem_brasa": 2.4, "ente": 2.6, "rainha_raiz": 2.6, "urso_neve": 1.6, "sapo": 1.2, "aranha": 1.2, "capivara": 1.0, "lobo": 1.2, "lobo_neve": 1.2, "javali": 1.2, "onca": 1.2, "cervo": 1.8, "tatu": 0.9, "jacare": 0.9, "sucuri": 1.3, "boitata": 1.4, "touro": 1.6, "vespa": 1.6, "escorpiao": 1.1}.get(tp, 1.9) * e
	couro = int(ceil(b[7] * (2 + (3 if lider else 0)))); lar = position; pensa = randf() * 3; for h in habs: recarga[h] = randf_range(1.5, 5.0)
var arma := {}            ## linha de arma de quem luta como gente
func _gente(tp: String, k: int) -> void:
	corpo = Pecas.cena("gente").instantiate(); add_child(corpo); var s: int = abs(hash([grupo.x, grupo.z, k])); var ar := "martelo_c"; var tipo_a := "placa"; var v := {"cabelo": ["cabelo_curto", "cabelo_longo", "cabelo_coque"][s % 3], "cor_cabelo": (s / 3) % 8, "barba": s % 5 == 0, "pele": (s / 7) % 5}
	if tp == "rival": var R: Array = Dados.RIVAIS[int(grupo.rival)]; ar = R[1]; tipo_a = R[2]
	if tp == "cacador": ar = Dados.ARMAS.keys()[s % Dados.ARMAS.size()] + "_" + Itens.FORMAS[[0, 0, 1, 3][(s / 29) % 4] if t < 5 else [0, 1, 3, 4, 5, 2][(s / 29) % 6]]; tipo_a = ["placa", "couro", "pano"][(s / 18) % 3]; v["extra"] = ["mascara"]; v["t"] = t
	if FACCAO.has(tp): var f: Array = FACCAO[tp]; ar = f[0][k % 4]; tipo_a = f[1]; v["roupa"] = f[2]; if tp == "encantado": v.cor_cabelo = 6; v["fada"] = 1
	var cj := tipo_a   # cada um com o seu conjunto: quanto maior o nível, mais variedade
	if tp in ["rival", "cacador"]: cj += ["", "_b", "_c", "_d", "_e", "_f"][(s / 11) % clampi(t, 1, 6)]
	var eq := {"arma": {"id": ar, "t": t, "e": 1 if t > 3 else 0}, "peito": {"id": "peito_" + cj, "t": t}, "pes": {"id": "pes_" + cj, "t": t}, "capa": {"id": "capa", "t": t}}
	if tp == "rei_ferro": v["roupa"] = Color(0.80, 0.72, 0.78); v.barba = true; v.cabelo = "cabelo_longo"; v.cor_cabelo = 5; eq.capa.t = 5; eq.peito = {"id": "peito_placa_d", "t": 6}; eq.pes = {"id": "pes_placa_d", "t": 6}; eq["cabeca"] = {"id": "cabeca_placa_d", "t": 6}
	elif tp == "ventania": v.cabelo = "cabelo_longo"; v.cor_cabelo = 6; v.barba = false; v.pele = 0; v["fada"] = 1; eq.peito.id = "peito_pano_e"; eq.pes.id = "pes_pano_e"; eq.arma.id = "luz_h"; eq.arma.e = 4; eq.capa.id = "capa_lumiar"
	elif FACCAO.has(tp):
		eq["cabeca"] = {"id": "cabeca_" + cj, "t": t}
		if tp != "cavaleiro" and k > 0: eq.erase("capa")
	elif s % 2 == 0: eq["cabeca"] = {"id": "cabeca_" + cj, "t": t}
	mats = Jogador.pinta(corpo, v, eq); pega = Jogador.pegada(eq); var esq: Skeleton3D = corpo.find_children("*", "Skeleton3D", true, false)[0]; Jogador.arma(esq, eq, {})
	if tp == "rei_ferro": return
	if tp == "ventania": var b := Jogador.anexa(esq, "cabeca"); var c := Pecas.inst("coroa"); b.add_child(c); c.position.y = 0.21; c.scale = Vector3.ONE * 1.12; return
	var l := Dados.linha(ar); arma = Dados.ARMAS[l]; habs = [arma.q[s % 2], arma.w[(s / 2) % 2], arma.e[Dados.var_de(ar)], Dados.HAB_ARM["peito_" + tipo_a]]; if FACCAO.has(tp): habs = [habs[0], habs[1]]
	if k == 0 and tp == "rival": grupo["nome"] = Dados.RIVAIS[int(grupo.rival)][0]
func agro(a: Ator, chama := true) -> void:
	if morto or fase == "volta" or a.morto: return
	if alvo == null and chama: voz("voz")
	alvo = a; fase = "caca"
	if chama: for c in P.criaturas: if c != self and c.grupo == grupo and c.fase == "calmo": c.agro(a, false)
func levou(de: Ator, _v: float) -> void:
	if de is Outro: partic[de.pid] = 1
	elif de is Jogador: partic[Rede.eu] = 1
	if de and de.lado == 0: agro(de)
	if chefe != "" and not enfurecido and vida < vida_max * 0.4 and vida > 0: enfurecido = true; estado("furia", 999, 0.25); estado("ligeiro", 999, 0.3); P.efe.aura(self, "sangue"); P.treme(0.5); Som.toca("voz_chefe", 1.0); Jogo.aviso.emit(chefe + " se enfureceu!", Color("ff6a4a"))
func _process(d: float) -> void:
	if P == null: return
	if grupo.has("rival") and P.mundo.inst and P.mundo.inst.conta > 0: toca("parado"); return   # espera a contagem da arena
	base(d); if fantoche and not morto: _segue_rede(d); return
	if morto:
		some += d
		if some > 1.6 and couro <= 0 or some > 40: var k = (some - (1.6 if couro <= 0 else 40.0)) if some > 40 or some < 6 else 1.0; for m in mats: m.set_shader_parameter("some", clampf(k / 0.9, 0, 1)); if k > 0.95 or some > 41: P.criaturas.erase(self); queue_free()
		return
	if pulo.is_empty(): position.y = lerpf(position.y, P.mundo.chao(position.x, position.z), 1.0 - exp(-14 * d))
	if travado() or not prep.is_empty() or tr_anim > 0.05 and not tufao.is_empty(): return
	var andou = false; var J: Ator = P.perto_pessoa(self) if P.on else P.jogador; pensa -= d
	match fase:
		"calmo":
			if not caminho.is_empty(): vel_base *= 0.42; andou = seguir(d); vel_base /= 0.42; toca("andar" if andou else "parado", 1.0); 
			else: toca("parado")
			if pensa <= 0:
				pensa = randf_range(2.5, 7.0); if chefe == "": var q = lar + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * grupo.r; if P.mundo.cabe(q, 0.6) and P.mundo.reta(position, q): caminho = PackedVector3Array([q])
			if bravo and J and not J.morto and dist(J) < (7.0 if chefe == "" else 13.0) * (0.55 if J.vida_max > vida_max * 6 and t < 4 else 1.0) and not J.estados.has("oculto") and not P.mundo.na_cidade(J.position): agro(J)
			return
		"volta":
			vida = minf(vida_max, vida + vida_max * 0.35 * d); vel_base *= 1.5
			if caminho.is_empty(): caminho = P.mundo.rota(position, lar)
			andou = seguir(d); vel_base /= 1.5; toca("correr" if andou else "parado", 1.2)
			if Vector2(position.x - lar.x, position.z - lar.z).length() < 1.5 or not andou: fase = "calmo"; caminho.clear(); enfurecido = false; estados.clear()
			return
		"caca":
			if not is_instance_valid(alvo) or alvo.morto or alvo.estados.has("oculto") or Vector2(position.x - lar.x, position.z - lar.z).length() > (26.0 if chefe == "" else 38.0) or P.mundo.na_cidade(position): alvo = null; fase = "volta"; caminho.clear(); return
			if not bravo and vida > vida_max * 0.0 and t <= 1 and tipo == "cervo" and pensa < -4: fase = "volta"; alvo = null; return
			var dd = dist(alvo) - alvo.raio
			if tr_anim > 0.1: return
			for h in habs:
				var H: Dictionary = Dados.HAB[h]
				if not recarga.has(h) and dd < (9.0 if H.t in ["buff", "cura"] else H.get("alc", H.get("r", 3.0))) * 0.92 + (raio if chefe != "" else 0.0) and (H.t != "investida" or dd > 2.2) and energia > 0:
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
	if P.on and not fantoche: P.on.bicho_golpeou(self, a)
	if tipo == "esqueleto_mago": toca("conjurar", 1.0, 0.6, 0.06); await get_tree().create_timer(0.35).timeout; if not morto and is_instance_valid(a): P.atira(self, rotation.y, {"n": "", "el": "sombra", "t": "tiro", "dano": 0.8, "alc": 12, "vel": 13, "fx": "orbe"}); return
	if arma.has("tiro"):
		toca(arma.anim[0], 1.0, 0.6, 0.06); await get_tree().create_timer(0.32).timeout
		if not morto and is_instance_valid(a) and not estados.has("atordoado"): P.atira(self, rotation.y, {"n": "", "el": "vento" if arma.tiro == "flecha" else arma.tiro, "t": "tiro", "dano": 0.8, "alc": 13, "vel": 17, "fx": "flecha" if arma.tiro == "flecha" else ""}); Som.toca("flecha" if arma.tiro == "flecha" else "golpe_2", 0.6, position)
		return
	toca(n, 1.0, 0.6, 0.06); await get_tree().create_timer(0.32).timeout
	if morto or not is_instance_valid(a) or estados.has("atordoado"): return
	if dist(a) - a.raio <= alcance + 0.8: bater(a, 1.0)
	Som.toca("golpe_%d" % (randi() % 3), 0.5, position)
func voz(q: String) -> void:
	var v: String = Dados.VOZ.get(tipo, tipo); if v != "": Som.toca("%s_%s" % [q, v], 0.8 if chefe == "" else 1.0, position, 0.09)
func morrer(de: Ator) -> void: super.morrer(de); voz("fim"); P.criatura_caiu(self)
# ------------------------------------------------------------------- movida por outro aparelho
func rede(x: float, z: float, g: float, v: float, vm: float, s: int) -> void:
	if rp == Vector3.ZERO: position.x = x; position.z = z; rotation.y = g
	rp = Vector3(x, 0, z); rg = g; vida = maxf(v, 1); vida_max = vm; for q in [[1, "preso"], [2, "queima"], [4, "veneno"], [8, "lento"], [16, "atordoado"], [32, "furia"]]:
		if s & q[0]: estados[q[1]] = [1.2, 0.0, null]
		else: estados.erase(q[1])
	fase = "caca" if s & 64 else "calmo"; if fase == "calmo": alvo = null
func _segue_rede(d: float) -> void:
	if not pulo.is_empty(): return
	var v = Vector3(rp.x - position.x, 0, rp.z - position.z); var l = v.length(); if l > 12: position.x = rp.x; position.z = rp.z; l = 0.0
	var k = 1.0 - exp(-10.0 * d); position.x += v.x * k if l > 0 else 0.0; position.z += v.z * k if l > 0 else 0.0; position.y = lerpf(position.y, P.mundo.chao(position.x, position.z), 1.0 - exp(-14 * d)); if tr_anim > 0 or not prep.is_empty() or estados.has("atordoado"): return
	rotation.y = lerp_angle(rotation.y, rg, 1.0 - exp(-12 * d)); if l > 0.12: toca("correr" if fase == "caca" else "andar", clampf(velocidade() / 5.0, 0.7, 1.4) if fase == "caca" else 1.0)
	else: toca("parado")
