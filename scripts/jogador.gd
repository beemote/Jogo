class_name Jogador extends Ator
## O personagem de quem joga: roupas, arma na mão, ordens (andar, bater, coletar, usar).
const CABELO := [Color("4a3226"), Color("1e1a1c"), Color("8a5a2e"), Color("d8a850"), Color("a83e22"), Color("9a9aa4"), Color("3a5a8a"), Color("7a3a6a")]
const PELES := [Color(1.12, 1.22, 1.32), Color(1, 1, 1), Color("d8a884"), Color("a8714c"), Color("6e4632")]
var pecas = {}
var esq: Skeleton3D
var mao = {}
var montaria: Node3D
var ordem = {}          ## {tipo: bater|coletar|usar|pegar, alvo}
var direcao = Vector3.ZERO
var colhendo = {}
var fora_combate = 9.0
var volta = -1.0
var montando = -1.0
var passo_t = 0.0
var _regen_t = 0.0
var num = {}
var golpe_n = 0
var anda_agora = false

func montar() -> void:
	corpo = Pecas.cena("gente").instantiate(); add_child(corpo); esq = corpo.find_children("*", "Skeleton3D", true, false)[0]; anim = Pecas.anima(corpo); lado = 0; nome = Jogo.nome; vestir(); vida = Jogo.vida_salva if Jogo.vida_salva > 0 else vida_max; vida = minf(vida, vida_max); energia = energia_max
static func pinta(raiz: Node, visual: Dictionary, eq: Dictionary) -> Array:
	var usa = {"rosto": 0, visual.cabelo: 0}
	if visual.barba: usa["barba"] = 0
	var cor := {}
	for s in ["cabeca", "peito", "pes", "capa"]:
		if not eq.has(s): continue
		var id: String = eq[s].id; var ma := Itens.malha_de(id); usa[ma] = eq[s].t
		if s == "capa":
			if id != "capa": cor[ma] = Itens.CAPAS[id][1]
		elif Itens.conj(id) > 0: cor[ma] = Itens.COR_CONJ[id.get_slice("_", 1)][Itens.conj(id)]
	if not eq.has("peito"): usa["peito_nu"] = 0
	if not eq.has("pes"): usa["pes_nu"] = 0
	if eq.has("cabeca"): usa.erase(visual.cabelo) if not eq.cabeca.id.begins_with("cabeca_pano") else null
	if visual.has("extra"): for x in visual.extra: usa[x] = visual.get("t", 1)
	var r = []
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		var n = String(m.name)
		m.visible = usa.has(n)
		if not usa.has(n): continue
		var b = m.mesh.surface_get_material(0); var s = ShaderMaterial.new(); s.shader = load("res://shaders/gente.gdshader"); s.set_shader_parameter("tex", b.albedo_texture)
		s.set_shader_parameter("tinta", Dados.TINTA[int(usa[n])]); s.set_shader_parameter("pele", PELES[int(visual.pele)]); s.set_shader_parameter("tem_pele", 0.0 if String(n).begins_with("cabelo") or n in ["barba", "capa"] else 1.0)
		if n.begins_with("cabelo") or n == "barba": s.set_shader_parameter("geral", _cab(int(visual.cor_cabelo)))
		if cor.has(n): s.set_shader_parameter("geral", cor[n]); s.set_shader_parameter("forca_tinta", 0.55 if n != "capa" else 0.12)
		if visual.has("roupa") and (n.begins_with("peito") or n.begins_with("cabeca")): s.set_shader_parameter("geral", visual.roupa)
		m.material_override = s; r.append(s)
	return r
static func _cab(k: int) -> Color: var c: Color = CABELO[k]; return Color(c.r / 0.29, c.g / 0.196, c.b / 0.149)
func vestir() -> void:
	mats = Jogador.pinta(corpo, Jogo.visual, Jogo.equip); _est_cor = Color(0, 0, 0, 0)
	num = Jogo.numeros(); var f = vida / maxf(vida_max, 1); vida_max = num.vida; vida = vida_max * f; energia_max = num.energia; energia = minf(energia, energia_max); atk = num.ataque; defesa = num.defesa; b_recarga = num.recarga; b_cura = num.cura; vel_base = 5.0 * (1.0 + num.vel)
	segura(""); if Jogo.montado and not Jogo.equip.has("montaria"): desmontar()
static func anexa(e: Skeleton3D, osso: String) -> BoneAttachment3D: var b = BoneAttachment3D.new(); b.bone_name = osso; e.add_child(b); return b
func segura(ferramenta: String) -> void:
	for k in mao: mao[k].queue_free()
	mao = {}
	if ferramenta != "": mao["R"] = Jogador.anexa(esq, "arma.R"); mao.R.add_child(Pecas.inst("arma_" + ferramenta, Dados.TINTA[int(Jogo.equip.kit.t) if Jogo.equip.has("kit") else 1])); return
	Jogador.arma(esq, Jogo.equip, mao)
static func arma(e: Skeleton3D, eq: Dictionary, m: Dictionary) -> void:
	if eq.has("arma"):
		var id: String = eq.arma.id; var t: Color = Dados.TINTA[int(eq.arma.t)]; var osso = "L" if id.begins_with("arco") or id.begins_with("besta") else "R"
		m[osso] = anexa(e, "arma." + osso); var no = Pecas.inst("arma_" + id, t); m[osso].add_child(no); if id.begins_with("besta"): no.rotation.x = -PI / 2
		if id.begins_with("adagas") or id.begins_with("luvas"): m["L"] = anexa(e, "arma.L"); m.L.add_child(Pecas.inst("arma_" + id, t))
		if int(eq.arma.get("e", 0)) > 0:
			var s = ShaderMaterial.new(); s.shader = load("res://shaders/encanto.gdshader"); s.set_shader_parameter("ruido", Efeitos.RU); s.set_shader_parameter("forca", 0.35 + 0.25 * eq.arma.e); s.set_shader_parameter("cor", [Color.WHITE, Color("5affa0"), Color("5ab4ff"), Color("d070ff"), Color("ffc84a")][eq.arma.e])
			for k in ["R", "L"]:
				if m.has(k): for g in m[k].get_children(): g.material_overlay = s
	for q in [["cabeca", ["cabeca"]], ["peito", ["braco.L", "braco.R"]]]:   # enfeites dos conjuntos: chifres, penas, ombreiras
		if not eq.has(q[0]) or Itens.conj(eq[q[0]].id) == 0: continue
		for o in q[1]:
			var b = anexa(e, o); m["_" + o] = b; var x = Pecas.inst("enf_%s_%s" % [eq[q[0]].id.get_slice("_", 0), eq[q[0]].id.right(1)], Dados.TINTA[int(eq[q[0]].t)]); b.add_child(x)
			if q[0] == "cabeca": x.position.y = {"placa": 0.02, "couro": 0.0, "pano": 0.05}[eq.cabeca.id.get_slice("_", 1)]
			elif o == "braco.R": x.scale.x = -1
	if eq.has("mao2"): m["L"] = anexa(e, "arma.L"); var i = Pecas.inst("arma_" + eq.mao2.id, Dados.TINTA[int(eq.mao2.t)]); m.L.add_child(i)

func linha() -> Dictionary: return Dados.ARMAS[Dados.linha(Jogo.equip.arma.id)] if Jogo.equip.has("arma") else {"alc": 1.6, "anim": ["golpe1", "golpe2"], "vel": 0.9}
func mandar(o: Dictionary) -> void:
	if morto: return
	ordem = o; colhendo_para(); volta = -1; montando = -1
	if o.get("tipo", "") == "andar": caminho = P.mundo.rota(position, o.p)
func colhendo_para() -> void:
	if is_instance_valid(boia_no): boia_no.queue_free()
	if not colhendo.is_empty(): colhendo = {}; segura(""); tr_anim = 0; P.hud.barra_acao("", 0)
func parar() -> void: caminho.clear(); ordem = {}; colhendo_para()
func velocidade() -> float: return super.velocidade() * (Dados.MONTARIAS[Jogo.equip.montaria.id][2] if Jogo.montado and Jogo.equip.has("montaria") else 1.0)

func montar_animal() -> void:
	if Jogo.montado: desmontar(); return
	if not Jogo.equip.has("montaria"): Jogo.aviso.emit("Você não tem montaria equipada", Color("ff8a6a")); return
	if fora_combate < 4: Jogo.aviso.emit("Em combate!", Color("ff8a6a")); return
	parar(); colhendo_para(); volta = -1; montando = 1.4; toca("invocar", 0.8, 1.3); Som.toca("salto", 0.6)
func _monta_ja() -> void:
	Jogo.montado = true; var id: String = Jogo.equip.montaria.id; var M: Array = Dados.MONTARIAS[id]; montaria = Pecas.cena(M[5]).instantiate(); add_child(montaria); var ms: Array = Pecas.veste(montaria); if M[6] != null: for x in ms: x.set_shader_parameter("geral", M[6])
	montaria.set_meta("anim", Pecas.anima(montaria)); corpo.position = Vector3(0, Itens.ASSENTO.get(M[5], [0.36, -0.02])[0], Itens.ASSENTO.get(M[5], [0.36, -0.02])[1]); for k in mao: mao[k].visible = false
	P.efe.poeira(position, 10); Som.toca("galope")
func desmontar() -> void:
	Jogo.montado = false; if is_instance_valid(montaria): montaria.queue_free()
	montaria = null; corpo.position = Vector3.ZERO; for k in mao: mao[k].visible = true
	tr_anim = 0; if P.efe: P.efe.poeira(position, 6)

func usar(tecla: String, p: Vector3) -> void:
	var hs = Jogo.habilidades()
	if not hs.has(tecla): return
	if Jogo.montado: desmontar()
	var m = pode_lancar(hs[tecla])
	if m == "x": return
	if m != "": Jogo.aviso.emit(m, Color("ff8a6a")); return
	colhendo_para(); volta = -1; montando = -1
	if ordem.get("tipo", "") != "bater": ordem = {}
	if lancar(hs[tecla], p): espera_atk = maxf(espera_atk, Dados.HAB[hs[tecla]].get("c", 0.0) + 0.25)
func gastou(_id: String) -> void: fora_combate = minf(fora_combate, 3.0)

func consumir(s: String) -> void:
	if morto or not Jogo.equip.has(s) or recarga.has(s): return
	var i: Dictionary = Jogo.equip[s]; var t: int = i.t
	if s == "comida":
		if Itens.COMIDAS.has(i.id): for q in Itens.COMIDAS: estados.erase(Itens.COMIDAS[q][1])
		if Itens.COMIDAS.has(i.id): estado(Itens.COMIDAS[i.id][1], 420, Itens.COMIDAS[i.id][2] + Itens.COMIDAS[i.id][3] * t)
		else: estado("energia", 12, 2.0 + t)
		estado("regen", 12, vida_max * (0.022 + 0.003 * t) / atk); recarga[s] = 25.0; P.efe.cura(position, 0.8)
	else:
		recarga[s] = 40.0
		match i.id:
			"pocao_vida": curar(vida_max * 0.25 + 60 * pow(1.4, t)); P.efe.cura(position)
			"pocao_energia": energia = minf(energia_max, energia + 40 + 12 * t); P.efe.aura(self, "gelo")
			"pocao_furia": estado("furia", 10, 0.30 + 0.02 * t); P.efe.aura(self, "sangue")
			"pocao_ferro": estado("defesa", 10, 0.22 + 0.02 * t); P.efe.aura(self, "aco")
			"pocao_vento": estado("pressa", 10, 0.35 + 0.02 * t); P.efe.aura(self, "vento")
			"pocao_sombra": estado("oculto", 7, 0); P.efe.aura(self, "sombra")
			"pocao_antidoto": for k in ["lento", "preso", "sangra", "veneno", "queima", "silencio"]: estados.erase(k)
		if P.on: P.on.bebeu({"pocao_vida": "vida", "pocao_energia": "gelo", "pocao_furia": "sangue", "pocao_ferro": "aco", "pocao_vento": "vento", "pocao_sombra": "sombra"}.get(i.id, "vida"))
		if i.id == "pocao_antidoto": curar(vida_max * 0.12); P.efe.aura(self, "vida")
	Som.toca("vida", 0.8); i.n = int(i.n) - 1
	if i.n <= 0:
		Jogo.equip.erase(s)
		for k in Jogo.mochila.size(): if Jogo.vaga_de(Jogo.mochila[k].id) == s: Jogo.equip[s] = Jogo.mochila[k]; Jogo.mochila.remove_at(k); break
	Jogo.mudou.emit()

func _process(d: float) -> void:
	if P == null: return
	base(d); position.y = lerpf(position.y, P.mundo.chao(position.x, position.z), 1.0 - exp(-18 * d)) if pulo.is_empty() else position.y
	if morto: return
	fora_combate += d; energia = minf(energia_max, energia + d * (3.2 + energia_max * 0.018) * (2.0 if fora_combate > 6 else 1.0) * (1.0 + (estados.vigor[1] if estados.has("vigor") else 0.0)))
	if fora_combate > 6 and vida < vida_max: vida = minf(vida_max, vida + vida_max * 0.035 * d)
	if travado(): return
	if volta > 0:
		volta -= d; toca("invocar", 0.5)
		if volta <= 0: volta = -1; P.ir_cidade()
		elif direcao.length() > 0.1: volta = -1; P.hud.barra_acao("", 0)
		else: P.hud.barra_acao("Voltando para " + Mundo.zonas[Jogo.cidade].nome, 1.0 - volta / 6.0)
		return
	if montando > 0:
		montando -= d; P.hud.barra_acao("Montando", 1.0 - montando / 1.4)
		if montando <= 0: montando = -1; P.hud.barra_acao("", 0); _monta_ja()
		if direcao.length() > 0.1: montando = -1; P.hud.barra_acao("", 0)
		return
	if not prep.is_empty() and tufao.is_empty(): return
	var andou = false
	if direcao.length() > 0.12: 
		if tr_anim > 0 and tr_anim < 0.3: tr_anim = 0
		caminho.clear(); ordem = {}
		colhendo_para(); andou = andar(direcao, d)
	elif not ordem.is_empty() and tufao.is_empty(): andou = _cumpre(d)
	else: andou = seguir(d)
	_mexe(andou, d)
func _mexe(andou: bool, d: float) -> void:
	anda_agora = andou
	if Jogo.montado and is_instance_valid(montaria):
		toca("montado"); var a: AnimationPlayer = montaria.get_meta("anim"); var n = "correr" if andou else "parado"
		if a.current_animation != n: a.play(n, 0.2)
		a.speed_scale = velocidade() / 8.0 if andou else 1.0; passo_t -= d
		if andou and passo_t <= 0: passo_t = 0.42; Som.toca("galope", 0.55, null); P.efe.poeira(position, 3, 0.5)
		return
	if not colhendo.is_empty(): return
	toca("correr" if andou else "parado", velocidade() / 5.0 if andou else 1.0)
	if andou:
		passo_t -= d * velocidade() / 5.0
		if passo_t <= 0: passo_t = 0.31; Som.toca("passo_%d" % (randi() % 3), 0.45)
func _cumpre(d: float) -> bool:
	var a = ordem.get("alvo")
	match ordem.tipo:
		"andar": if not seguir(d): ordem = {}; return false
		"bater":
			if not is_instance_valid(a) or a.morto: ordem = {}; return false
			var alc: float = linha().alc + a.raio
			if dist(a) <= alc and (alc < 4 or P.mundo.reta(position, a.position) or true):
				caminho.clear(); olha(a.position)
				if espera_atk <= 0 and tr_anim <= 0.12: _bate(a)
				return false
			return _ate(a.position, d)
		"coletar":
			var r: Dictionary = a
			if r.cheio <= 0: ordem = {}; return false
			if Vector2(position.x - r.p.x, position.z - r.p.z).length() > (5.6 if r.id == "peixe" else 2.0): return _ate(r.p, d)
			olha(r.p); _colhe(r, d); return false
		"esfolar":
			if not is_instance_valid(a) or a.couro <= 0: ordem = {}; return false
			if dist(a) > 1.7: return _ate(a.position, d)
			olha(a.position); _colhe({"id": "couro", "t": a.t, "cheio": a.couro, "bicho": a, "p": a.position}, d); return false
		"usar":
			if Vector2(position.x - a.p.x, position.z - a.p.z).length() > a.get("r", 2.6): return _ate(a.p, d)
			olha(a.p); parar(); P.usa(a); return false
	return true
func _ate(p: Vector3, d: float) -> bool:
	if caminho.is_empty() or Vector2(caminho[-1].x - p.x, caminho[-1].z - p.z).length() > 2.6: caminho = P.mundo.rota(position, p)
	if caminho.is_empty(): return false
	if Engine.get_process_frames() % 20 == 0: caminho = P.mundo.rota(position, p)
	return seguir(d)
func _bate(a: Ator) -> void:
	if Jogo.montado: desmontar(); return
	var l = linha(); espera_atk = l.vel; fora_combate = 0; golpe_n += 1; var an: String = l.anim[golpe_n % l.anim.size()]; toca(an, 1.0 if l.vel > 0.9 else 1.35, 0.5, 0.05); if P.on: P.on.golpeou(an, a)
	await get_tree().create_timer(0.2 if not l.has("tiro") else 0.3).timeout
	if morto or not is_instance_valid(a) or a.morto: return
	if l.has("tiro"): P.atira(self, rotation.y, {"n": "", "el": "vento" if l.tiro == "flecha" else l.tiro, "t": "tiro", "dano": 1.0, "alc": 13, "vel": 24, "fx": "flecha" if l.tiro == "flecha" else "", "guia": true, "est": ["lento", 1.4, 0.3], "alvo": a}); Som.toca("flecha" if l.tiro == "flecha" else "golpe_2", 0.7)
	else: Som.toca("golpe_%d" % (randi() % 3), 0.7); P.efe.en("corte", "aco", position + Vector3(0, 1.0, 0), Vector3((1 if golpe_n % 2 else -1) * l.alc, 1.4, l.alc), 0.24, {"rot": Vector3(0, rotation.y, randf_range(-0.3, 0.3)), "forca": 1.1}); bater(a, 1.0)
func da_conta(r: Dictionary) -> bool: return r.t <= maxi(Jogo.equip.kit.t if Jogo.equip.has("kit") else 0, 1) + 1 and (r.t <= 2 or Jogo.niv("c_" + r.id) >= Dados.PEDE[r.t] - 2)   ## tem ferramenta e talento para colher isto
func _colhe(r: Dictionary, d: float) -> void:
	if Jogo.montado: desmontar()
	var t: int = r.t; var kit: int = Jogo.equip.kit.t if Jogo.equip.has("kit") else 0; var tal = Jogo.niv("c_" + r.id)
	if not da_conta(r): Jogo.aviso.emit("Precisa de ferramentas %s e talento %d" % [Dados.NIVEIS[t - 1], maxi(0, Dados.PEDE[t] - 2)], Color("ff8a6a")); Som.toca("erro"); ordem = {}; return
	if colhendo.is_empty():
		colhendo = {"t": 0.0, "d": maxf(0.7, 1.9 * (1.0 + 0.12 * (t - kit)) / (1.0 + 0.012 * tal) / (1.0 + (estados.farto[1] if estados.has("farto") else 0.0))), "s": 0.0, "f": randf_range(0.4, 0.75)}; if r.id == "peixe": colhendo.d *= 2.2; _boia(r.p)
		var fer: String = {"madeira": "machadinha", "pedra": "picareta", "minerio": "picareta", "fibra": "foice", "couro": "faca", "peixe": "vara"}[r.id]; segura(fer); tr_anim = 0
		if P.on: P.on.gesto({"madeira": "cortar", "pedra": "minerar", "minerio": "minerar", "peixe": "parado"}.get(r.id, "colher"), fer)
	if r.id == "peixe": _pesca(r, d, kit, tal); return
	toca({"madeira": "cortar", "pedra": "minerar", "minerio": "minerar"}.get(r.id, "colher"), 1.0 / minf(colhendo.d, 1.4) + 0.2); colhendo.t += d; colhendo.s -= d; P.hud.barra_acao(Dados.MAT[r.id][1][t], colhendo.t / colhendo.d)
	if colhendo.s <= 0:
		colhendo.s = 0.75; Som.toca(("madeira_%d" if r.id == "madeira" else ("fibra_%d" if r.id in ["fibra", "couro"] else "pedra_%d")) % (randi() % 3), 0.7); P.efe.faiscas(r.p + Vector3(0, 0.9 if r.id == "madeira" else 0.5, 0), Color("c8a070") if r.id == "madeira" else (Color("9acb5a") if r.id == "fibra" else Color("ffd8a0")), 7, 3.2, 0.5, 0.15)
	if colhendo.t >= colhendo.d:
		colhendo.t = 0.0; var n = 1 + (1 if randf() < 0.10 + tal * 0.008 + (0.2 if estados.has("farto") else 0.0) + (0.15 if kit > t else 0.0) + (0.2 if P.on and P.on.domina() else 0.0) else 0); var k = Jogo.por(r.id, t, n)
		if k == 0: Jogo.aviso.emit("Mochila cheia", Color("ff8a6a")); ordem = {}; colhendo_para(); P.hud.barra_acao("", 0); return
		Som.toca("item", 0.7); Jogo.ganhou.emit({"id": r.id, "t": t}, k); Jogo.xp("c_" + r.id, 5.0 * pow(1.7, t - 1)); Jogo.conta("coletar", r.id, k, t)
		if r.has("bicho"): r.bicho.couro -= 1
		else: P.colheu(r)
		if (r.bicho.couro if r.has("bicho") else r.cheio) <= 0: ordem = {}; colhendo_para(); P.hud.barra_acao("", 0)
var boia_no: Node3D
func _boia(p: Vector3) -> void:
	if is_instance_valid(boia_no): boia_no.queue_free()
	boia_no = Pecas.inst("boia"); P.add_child(boia_no); boia_no.position = p + Vector3(0, 0.05, 0); boia_no.scale = Vector3.ONE * 1.8; Som.toca("agua", 0.6, p)
func _pesca(r: Dictionary, d: float, kit: int, tal: int) -> void:  ## a boia afunda num momento sorteado; tocar de novo fisga
	var f: float = colhendo.t / colhendo.d; var antes: bool = f < colhendo.f; colhendo.t += d; f = colhendo.t / colhendo.d; toca("parado"); P.hud.barra_acao("Pescando" if f < colhendo.f else "Puxe!", f)
	var mordeu: bool = f >= colhendo.f; if mordeu and antes: Som.toca("fisgou"); P.hud.numero(r.p + Vector3(0, 1.0, 0), "!", Color("ffe060"), 2.2); P.efe.faiscas(r.p + Vector3(0, 0.1, 0), Color("d8f4ff"), 14, 3.0, 0.5, 0.2)
	if is_instance_valid(boia_no): boia_no.position.y = r.p.y + 0.05 + sin(Time.get_ticks_msec() * 0.004) * 0.04 - (0.28 if mordeu else 0.0)
	if f < 1.0 and not colhendo.has("puxou"): return
	var bom: bool = colhendo.has("puxou"); var n := (2 if randf() < 0.35 + tal * 0.01 else 1) if bom else (1 if randf() < 0.55 else 0)
	if n > 0:
		var k = Jogo.por("peixe", r.t, n); if k == 0: Jogo.aviso.emit("Mochila cheia", Color("ff8a6a")); ordem = {}; colhendo_para(); return
		Som.toca("agua", 0.7); Som.toca("item", 0.7); Jogo.ganhou.emit({"id": "peixe", "t": r.t}, k); Jogo.xp("c_peixe", (9.0 if bom else 6.0) * pow(1.7, r.t - 1)); Jogo.conta("coletar", "peixe", k, r.t); P.colheu(r)
	else: P.hud.numero(r.p + Vector3(0, 0.8, 0), "escapou", Color("c8d8e0"), 0.9)
	if r.cheio <= 0: ordem = {}; colhendo_para(); return
	colhendo.t = 0.0; colhendo.f = randf_range(0.4, 0.75); colhendo.erase("puxou")
func fisgar() -> bool:  ## tocou enquanto pescava
	if colhendo.is_empty() or not colhendo.has("f") or ordem.get("tipo", "") != "coletar" or ordem.alvo.id != "peixe": return false
	if colhendo.t / colhendo.d >= colhendo.f: colhendo["puxou"] = 1; return true
	return false
func levou(de: Ator, _v: float) -> void:
	fora_combate = 0; volta = -1; if Jogo.montado and randf() < 0.35: desmontar()
	if colhendo.size() > 0: P.hud.barra_acao("", 0); colhendo_para(); ordem = {}
	if de is Criatura and ordem.is_empty() and direcao.length() < 0.1 and caminho.is_empty(): ordem = {"tipo": "bater", "alvo": de}
func morrer(de: Ator) -> void:
	if P.on and Rede.duelo and de is Outro and de.pid == Rede.duelo: vida = maxf(1.0, vida_max * 0.15); estados.clear(); Rede.duelo = 0; Rede.manda(["perdi"]); return   # duelo não mata
	anda_agora = false
	if Jogo.montado: desmontar()
	super.morrer(de); ordem = {}; colhendo = {}; Som.toca("morte"); P.jogador_caiu(de)
