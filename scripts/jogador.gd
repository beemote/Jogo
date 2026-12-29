class_name Jogador extends Ator
## O personagem de quem joga: roupas, arma na mão, ordens (andar, bater, coletar, usar).
const CABELO := [Color("4a3226"), Color("1e1a1c"), Color("8a5a2e"), Color("d8a850"), Color("a83e22"), Color("9a9aa4"), Color("3a5a8a"), Color("7a3a6a")]
const PELES := [Vector3(1.20, 1.32, 1.40), Vector3(1.0, 1.0, 0.98), Vector3(0.72, 0.66, 0.60), Vector3(0.42, 0.35, 0.30), Vector3(0.22, 0.18, 0.155)]
var pecas = {}
var _vestido := ""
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
const COM_CABELO := ["cabeca_couro_f", "cabeca_pano_b", "cabeca_pano_f"]
static func pinta(raiz: Node, visual: Dictionary, eq: Dictionary) -> Array:
	var usa = {visual.cabelo: 0}
	if visual.barba: usa["barba"] = 0
	for s in ["cabeca", "peito", "pes", "capa"]: if eq.has(s): usa["capa" if s == "capa" else String(eq[s].id)] = eq[s].t
	if not eq.has("peito"): usa["peito_nu"] = 0
	if not eq.has("pes"): usa["pes_nu"] = 0
	var elmo: String = eq.cabeca.id if eq.has("cabeca") else ""
	if elmo != "" and elmo != "cabeca_pano_c": usa.erase(visual.cabelo)   # a coroa de folhas é aberta: fica o cabelo escolhido
	if elmo in COM_CABELO: usa["cabelo_base"] = 0   # chapéu e coroa deixam ver o cabelo dos lados
	if elmo in ["cabeca_placa_d", "cabeca_placa_e", "cabeca_placa_f"]: usa.erase("barba")   # elmo fechado
	else: usa["rosto"] = 0
	if visual.has("extra"): for x in visual.extra: if x != "mascara" or elmo == "": usa[x] = visual.get("t", 1)
	var r = []; var e: Skeleton3D = raiz.find_children("*", "Skeleton3D", true, false)[0]
	for m in e.get_children(): if m is MeshInstance3D: m.free()   # fica só o que está vestido
	for n in usa:
		var m := MeshInstance3D.new(); var q: Array = Pecas.roupa(n); m.name = n; m.mesh = q[0]; m.skin = q[1]; e.add_child(m); m.skeleton = NodePath("..")
		var s := Pecas.vivo("gente_" + n); s.set_shader_parameter("tinta", Dados.TINTA[int(usa[n])] if int(usa[n]) > 0 else Color(0.52, 0.50, 0.47)); s.set_shader_parameter("pele", PELES[int(visual.pele)]); s.set_shader_parameter("poder", [0.0, 0.0, 0.0, 0.0, 0.10, 0.22, 0.36, 0.50, 0.65][clampi(int(usa[n]), 0, 8)])
		if n.begins_with("cabelo") or n == "barba": s.set_shader_parameter("geral", _cab(int(visual.cor_cabelo)))
		elif n == "capa": s.set_shader_parameter("frente", 0.17); s.set_shader_parameter("geral", _cor(Itens.CAPAS[eq.capa.id][1] if eq.capa.id != "capa" else Color(0.92, 0.30, 0.26), 0.62))
		elif visual.has("roupa") and (n.begins_with("peito") or n.begins_with("cabeca")): s.set_shader_parameter("geral", _cor(visual.roupa, 1.0))
		m.material_override = s; r.append(s)
	return r
static func _cor(c: Color, f: float) -> Vector3: return Vector3(c.r, c.g, c.b) * f
static func _cab(k: int) -> Vector3: var c: Color = CABELO[k].srgb_to_linear(); var y := c.get_luminance(); c = c.lerp(Color(y, y, y), 0.30); return Vector3(c.r, c.g, c.b) / 0.44
func vestir() -> void:
	var ago := var_to_str([Jogo.visual, ["cabeca", "peito", "pes", "capa", "arma", "mao2", "kit"].map(func(s): return [Jogo.equip[s].id, Jogo.equip[s].t, Jogo.equip[s].get("e", 0)] if Jogo.equip.has(s) else 0)]); var trocou := ago != _vestido; _vestido = ago
	if trocou: mats = Jogador.pinta(corpo, Jogo.visual, Jogo.equip); _est_cor = Color(0, 0, 0, 0)
	num = Jogo.numeros(); var f = vida / maxf(vida_max, 1); vida_max = num.vida; vida = vida_max * f; energia_max = num.energia; energia = minf(energia, energia_max); atk = num.ataque; defesa = num.defesa; b_recarga = num.recarga; b_cura = num.cura; vel_base = 5.0 * (1.0 + num.vel)
	if trocou:
		segura(colhendo.get("fer", ""))
		if anim and tr_anim <= 0 and not morto and not Jogo.montado and colhendo.is_empty(): toca(tocando().get_slice("_", 0) if tocando().get_slice("_", 0) in ["andar", "correr"] else "parado", 1.0, 0.0, 0.18)   # muda o jeito de segurar na hora
	if Jogo.montado and not Jogo.equip.has("montaria"): desmontar()
static func anexa(e: Skeleton3D, osso: String) -> BoneAttachment3D: var b = BoneAttachment3D.new(); b.bone_name = osso; e.add_child(b); return b
func segura(ferramenta: String) -> void:
	for k in mao: mao[k].queue_free()
	mao = {}; pega = "" if ferramenta != "" else Jogador.pegada(Jogo.equip)
	if ferramenta != "": mao["R"] = Jogador.anexa(esq, "arma.R"); mao.R.add_child(Pecas.inst("arma_" + ferramenta, Dados.TINTA[int(Jogo.equip.kit.t) if Jogo.equip.has("kit") else 1])); mao.R.set_meta("nome", ferramenta); return
	Jogador.arma(esq, Jogo.equip, mao)
## família de pegada da arma equipada (escolhe o jogo de animações)
static func pegada(eq: Dictionary) -> String:
	if not eq.has("arma"): return "_l"
	var id: String = eq.arma.id; var l := Dados.linha(id)
	if l == "arco": return "_a"
	if l == "besta": return "_b"
	if l in ["lanca", "bastao", "foice"]: return "_h"
	if Dados.ARMAS[l].anim[0] == "conjurar": return "_c"
	return "_2" if l in ["espada", "machado", "martelo", "maca"] and Jogo.duas_maos(eq.arma) else ""
static func arma(e: Skeleton3D, eq: Dictionary, m: Dictionary) -> void:
	if eq.has("arma"):
		var id: String = eq.arma.id; var t: Color = Dados.TINTA[int(eq.arma.t)]; var osso = "L" if id.begins_with("arco") or id.begins_with("besta") else "R"
		m[osso] = anexa(e, "arma." + osso); var no = Pecas.inst("arma_" + id, t); m[osso].add_child(no); m[osso].set_meta("nome", id); if id.begins_with("besta"): no.rotation.x = -PI / 2
		if id.begins_with("adagas") or id.begins_with("luvas"): m["L"] = anexa(e, "arma.L"); m.L.add_child(Pecas.inst("arma_" + id, t))
		if int(eq.arma.get("e", 0)) > 0:
			var s = ShaderMaterial.new(); s.shader = load("res://shaders/encanto.gdshader"); s.set_shader_parameter("ruido", Efeitos.RU); s.set_shader_parameter("forca", 0.35 + 0.25 * eq.arma.e); s.set_shader_parameter("cor", [Color.WHITE, Color("5affa0"), Color("5ab4ff"), Color("d070ff"), Color("ffc84a")][eq.arma.e])
			for k in ["R", "L"]:
				if m.has(k): for g in m[k].get_children(): g.material_overlay = s
	if eq.has("mao2"): m["L"] = anexa(e, "arma.L"); var i = Pecas.inst("arma_" + eq.mao2.id, Dados.TINTA[int(eq.mao2.t)]); m.L.add_child(i)

func linha() -> Dictionary: return Dados.ARMAS[Dados.linha(Jogo.equip.arma.id)] if Jogo.equip.has("arma") else {"alc": 1.6, "anim": ["golpe1", "golpe2"], "vel": 0.9}
func mandar(o: Dictionary) -> void:
	if morto: return
	ordem = o; pede_t = 1.3 if o.get("tipo", "") == "bater" else 0.0; colhendo_para(); volta = -1; montando = -1
	if o.get("tipo", "") == "andar": caminho = P.mundo.rota(position, o.p)
func colhendo_para() -> void:
	if is_instance_valid(boia_no): boia_no.queue_free()
	if is_instance_valid(linha_no): linha_no.queue_free()
	if not colhendo.is_empty(): colhendo = {}; segura(""); tr_anim = 0; P.hud.barra_acao("", 0)
func parar() -> void: caminho.clear(); ordem = {}; colhendo_para()
func velocidade() -> float: return super.velocidade() * (Dados.MONTARIAS[Jogo.equip.montaria.id][2] if Jogo.montado and Jogo.equip.has("montaria") else 1.0)

func montar_animal() -> void:
	if Jogo.montado: desmontar(); return
	if not Jogo.equip.has("montaria"): Jogo.aviso.emit("Você não tem montaria equipada", Color("ff8a6a")); return
	if fora_combate < 4: Jogo.aviso.emit("Em combate!", Color("ff8a6a")); return
	parar(); colhendo_para(); volta = -1; montando = 1.4; toca("invocar", 0.8, 1.3); Som.toca("salto", 0.6)
func _monta_ja() -> void:
	Jogo.montado = true; var id: String = Jogo.equip.montaria.id; var M: Array = Dados.MONTARIAS[id]; montaria = Pecas.cena(M[5]).instantiate(); add_child(montaria); var ms: Array = Pecas.veste(montaria); if M[6] != null: for x in ms: x.set_shader_parameter("pele", Vector3(M[6].r, M[6].g, M[6].b))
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
	golpe_t = maxf(0.0, golpe_t - d); pede_t = maxf(0.0, pede_t - d)
	if direcao.length() > 0.12 and _bate_andando(): pass
	elif direcao.length() > 0.12:
		if tr_anim > 0 and tr_anim < 0.42: tr_anim = 0
		caminho.clear(); if ordem.get("tipo", "") != "bater" or pede_t <= 0: ordem = {}
		colhendo_para(); andou = andar(direcao, d, 0.36 if direcao.length() < 0.45 else clampf(remap(direcao.length(), 0.45, 0.85, 0.62, 1.0), 0.62, 1.0))   # manche pouco puxado anda devagar
	elif not ordem.is_empty() and tufao.is_empty(): andou = _cumpre(d)
	else: andou = seguir(d)
	if not andou and colhendo.is_empty() and ordem.is_empty() and tr_anim <= 0 and vel_v.length() > 1.2: _desliza(vel_v * d); andou = vel_v.length() > 2.6   # freia em vez de parar seco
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
	var v := vel_v.length(); var passeia := v < (2.9 if tocando() == "andar" else 2.3)
	if not andou: toca("parado", 1.0, 0.0, 0.20); passo_t = 0.12; return
	var ant := tocando(); var f := anim.current_animation_position / maxf(anim.current_animation_length, 0.1) if ant in ["andar", "correr"] else 0.0
	toca("andar" if passeia else "correr", clampf(v / 1.45, 0.7, 2.0) if passeia else clampf(v / PASSADA, 0.75, 1.9), 0.0, 0.16)
	if tocando() != ant and tocando() in ["andar", "correr"] and ant in ["andar", "correr"]: anim.seek(f * anim.current_animation_length)   # troca de passo no mesmo pé
	passo_t -= d * anim.speed_scale / maxf(anim.current_animation_length, 0.1)
	if passo_t <= 0 and tr_anim <= 0: passo_t += 0.5; Som.toca("passo_%d" % (randi() % 3), 0.28 if passeia else 0.45); if not passeia and P.efe: P.efe.poeira(position, 2, 0.30)
const PASSADA := 4.0   ## metros por segundo que o pé cobre na corrida em velocidade 1
func _cumpre(d: float) -> bool:
	var a = ordem.get("alvo")
	match ordem.tipo:
		"andar": if not seguir(d): ordem = {}; return false
		"bater":
			if not is_instance_valid(a) or a.morto: ordem = {}; return false
			var alc: float = linha().alc + a.raio
			if dist(a) <= alc and (alc < 4 or P.mundo.reta(position, a.position) or true):
				caminho.clear(); olha(a.position)
				if espera_atk <= 0 and tr_anim <= 0.12: ordem = {}; _bate(a)   # um toque, um golpe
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
var _rt := 0.0
func _ate(p: Vector3, d: float) -> bool:
	if caminho.is_empty() or Vector2(caminho[-1].x - p.x, caminho[-1].z - p.z).length() > 2.6: caminho = P.mundo.rota(position, p)
	if caminho.is_empty(): return false
	_rt -= d; if _rt <= 0: _rt = 0.4; caminho = P.mundo.rota(position, p)
	return seguir(d)
## Golpe básico: cada toque dá um golpe. Tocar antes da hora guarda UM golpe, que sai assim que a arma volta (l.vel, perto de 1 segundo)
var golpe_t := 0.0   ## parado no lugar enquanto a arma desce
var pede_t := 0.0    ## quanto o toque ainda vale com o direcional puxado
func _bate_andando() -> bool:
	if golpe_t > 0: return true
	if ordem.get("tipo", "") != "bater" or pede_t <= 0: return false
	var a = ordem.alvo; if not is_instance_valid(a) or a.morto: ordem = {}; return false
	if espera_atk > 0 or dist(a) > linha().alc + a.raio: return false
	caminho.clear(); ordem = {}; olha(a.position); _bate(a); return true
func golpe_no_ar() -> void:   ## ninguém por perto: a arma responde ao toque do mesmo jeito
	if espera_atk > 0 or tr_anim > 0.12 or not prep.is_empty() or travado(): return
	colhendo_para(); caminho.clear(); ordem = {}; _bate(null)
func _bate(a: Ator) -> void:
	if Jogo.montado: desmontar()
	golpe_t = 0.36; var no_ar := a == null
	var l = linha(); espera_atk = l.vel; if not no_ar: fora_combate = 0
	golpe_n += 1; var an: String = l.anim[golpe_n % l.anim.size()]; toca(an, 1.0 if l.vel > 0.9 else 1.35, 0.5, 0.05); if P.on: P.on.golpeou(an, self if no_ar else a)
	await get_tree().create_timer(0.2 if not l.has("tiro") else 0.3).timeout
	if morto: return
	if no_ar:
		Som.toca("golpe_%d" % (randi() % 3), 0.55); if not l.has("tiro"): Desenho.basico(P, position, rotation.y, l.alc, 1.0 if golpe_n % 2 else -1.0)
		return
	if not is_instance_valid(a) or a.morto: return
	if l.has("tiro"): P.atira(self, rotation.y, {"n": "", "el": "vento" if l.tiro == "flecha" else l.tiro, "t": "tiro", "dano": 1.0, "alc": 13, "vel": 24, "fx": "flecha" if l.tiro == "flecha" else "", "guia": true, "est": ["lento", 1.4, 0.3], "alvo": a}); Som.toca("flecha" if l.tiro == "flecha" else "golpe_2", 0.7)
	else: Som.toca("golpe_%d" % (randi() % 3), 0.7); Desenho.basico(P, position, rotation.y, l.alc, 1.0 if golpe_n % 2 else -1.0); bater(a, 1.0)
func da_conta(r: Dictionary) -> bool: return r.t <= maxi(Jogo.equip.kit.t if Jogo.equip.has("kit") else 0, 1) + 1 and (r.t <= 2 or Jogo.niv("c_" + r.id) >= Dados.PEDE[r.t] - 2)   ## tem ferramenta e talento para colher isto
func _colhe(r: Dictionary, d: float) -> void:
	if Jogo.montado: desmontar()
	var t: int = r.t; var kit: int = Jogo.equip.kit.t if Jogo.equip.has("kit") else 0; var tal = Jogo.niv("c_" + r.id)
	if not da_conta(r): Jogo.aviso.emit("Precisa de ferramentas %s e talento %d" % [Dados.NIVEIS[t - 1], maxi(0, Dados.PEDE[t] - 2)], Color("ff8a6a")); Som.toca("erro"); ordem = {}; return
	var of: Array = OFICIO[r.id]
	if colhendo.is_empty():
		colhendo = {"t": 0.0, "d": maxf(0.7, 1.9 * (1.0 + 0.12 * (t - kit)) / (1.0 + 0.012 * tal) / (1.0 + (estados.farto[1] if estados.has("farto") else 0.0))), "q": 0.0, "fer": of[1]}
		if r.id == "peixe": colhendo.d *= 2.2; colhendo["f"] = randf_range(0.4, 0.75); toca("lancar_vara", 1.0, 0.92, 0.12); Som.toca("golpe_1", 0.35)
		else: colhendo["b"] = maxi(1, roundi(colhendo.d / of[2])); colhendo["v"] = (of[3] + (colhendo.b - 1) * of[2]) / colhendo.d; tr_anim = 0
		segura(of[1]); if P.on: P.on.gesto(of[0], of[1])
	if r.id == "peixe": _pesca(r, d, kit, tal); return
	toca(of[0], colhendo.v, 0.0, 0.14); colhendo.t += d; var ant: float = colhendo.q; colhendo.q += d * colhendo.v; P.hud.barra_acao(Dados.MAT[r.id][1][t] + (" encantad%s +%d" % ["o" if r.id in ["minerio", "couro"] else "a", r.enc] if r.get("enc", 0) > 0 else ""), colhendo.t / colhendo.d)
	if floorf((ant - of[3]) / of[2]) != floorf((colhendo.q - of[3]) / of[2]): _pancada(r)   # som, lasca e tremida no instante em que a ferramenta encosta
	if colhendo.t >= colhendo.d:
		colhendo.t = 0.0; colhendo.v = colhendo.b * of[2] / colhendo.d; var n = 1 + (1 if randf() < 0.10 + tal * 0.008 + (0.2 if estados.has("farto") else 0.0) + (0.15 if kit > t else 0.0) + (0.2 if P.on and P.on.domina() else 0.0) else 0); var k = Jogo.por(r.id, t, n)
		if k == 0: Jogo.aviso.emit("Mochila cheia", Color("ff8a6a")); ordem = {}; colhendo_para(); P.hud.barra_acao("", 0); return
		Som.toca("item", 0.7); Jogo.ganhou.emit({"id": r.id, "t": t}, k); var en: int = r.get("enc", 0); Jogo.xp("c_" + r.id, 5.0 * pow(1.7, t - 1) * (1.0 + 0.5 * en)); Jogo.conta("coletar", r.id, k, t); if en > 0: P.ganha("essencia", t, en)
		if r.has("bicho"): r.bicho.couro -= 1
		else: P.colheu(r)
		if (r.bicho.couro if r.has("bicho") else r.cheio) <= 0: ordem = {}; colhendo_para(); P.hud.barra_acao("", 0)
const OFICIO := {"minerio": ["minerar", "picareta", 1.10, 0.55], "pedra": ["minerar", "picareta", 1.10, 0.55], "madeira": ["cortar", "machadinha", 1.10, 0.55], "fibra": ["ceifar", "foice", 1.0, 0.50], "couro": ["esfolar", "faca", 0.90, 0.34], "peixe": ["pescar", "vara", 2.4, 1.2]}   ## gesto, ferramenta, duração do gesto, instante do golpe
func _pancada(r: Dictionary) -> void:
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var no: Node3D = r.get("no"); var k: int = randi() % 3
	match r.id:
		"madeira": Som.toca("madeira_%d" % k, 0.8); P.efe.cavacos(position + f * 1.05 + Vector3(0, 0.95, 0), Color("c79a62"), 7, -f); P.efe.poeira(position + f * 1.1 + Vector3(0, 0.8, 0), 2, 0.35, Color("8a6a48"))
		"minerio", "pedra": Som.toca("pedra_%d" % k, 0.8); var p := position + f * 1.12 + Vector3(0, 0.55, 0); P.efe.faiscas(p, Color("ffd08a"), 9, 4.2, 0.35, 0.10, {"dir": -f + Vector3.UP}); P.efe.cavacos(p, Color("8d8880") if r.id == "pedra" else Dados.TINTA[r.t].lerp(Color("6a665f"), 0.6), 7, -f); P.efe.poeira(p, 3, 0.45, Color("6d6760")); P.treme(0.10)
		"fibra": Som.toca("fibra_%d" % k, 0.7); P.efe.cavacos(position + f * 0.9 + Vector3(0, 0.4, 0), Color("7fa03c"), 6, Vector3.UP * 0.4)
		"couro": Som.toca("fibra_%d" % k, 0.5)
	if no and is_instance_valid(no) and r.id != "couro":   # o recurso sente a pancada
		var b := Basis(Vector3.UP, r.g); var ex := Vector3.UP.cross(f).normalized(); var am: float = {"madeira": 0.022, "fibra": 0.10}.get(r.id, 0.012); var tw := create_tween(); tw.tween_method(func(x: float): if is_instance_valid(no): no.basis = (Basis(ex, sin(x * 22.0) * am * (1.0 - x)) * b).scaled(Vector3.ONE * r.e), 0.0, 1.0, 0.45)
var boia_no: Node3D
var linha_no: MeshInstance3D
func _boia(p: Vector3) -> void:
	if is_instance_valid(boia_no): boia_no.queue_free()
	boia_no = Pecas.inst("boia"); P.add_child(boia_no); boia_no.position = p + Vector3(0, 0.05, 0); boia_no.scale = Vector3.ONE * 1.8; Som.toca("agua", 0.6, p)
func _linha() -> void:   ## fio da vara até a boia
	if not is_instance_valid(boia_no) or not mao.has("R"): return
	if not is_instance_valid(linha_no): linha_no = MeshInstance3D.new(); linha_no.mesh = ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.85, 0.88, 0.9, 0.55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; linha_no.material_override = m; linha_no.top_level = true; add_child(linha_no); linha_no.global_transform = Transform3D.IDENTITY
	var im: ImmediateMesh = linha_no.mesh; var a: Vector3 = mao.R.global_transform * Vector3(0.2, 2.08, 0); var b: Vector3 = boia_no.position; im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 9: var k := i / 8.0; im.surface_add_vertex(a.lerp(b, k) - Vector3(0, sin(k * PI) * 0.5, 0))
	im.surface_end()
func _pesca(r: Dictionary, d: float, kit: int, tal: int) -> void:  ## a boia afunda num momento sorteado; tocar de novo fisga
	var f: float = colhendo.t / colhendo.d; var antes: bool = f < colhendo.f; colhendo.t += d; f = colhendo.t / colhendo.d; if tr_anim < 0.45 and not is_instance_valid(boia_no): _boia(r.p)
	toca("pescar" if f < colhendo.f else "fisgar", 1.0, 0.0, 0.18); P.hud.barra_acao("Pescando" if f < colhendo.f else "Puxe!", f)
	var mordeu: bool = f >= colhendo.f; if mordeu and antes: Som.toca("fisgou"); P.hud.numero(r.p + Vector3(0, 1.0, 0), "!", Color("ffe060"), 2.2); P.efe.faiscas(r.p + Vector3(0, 0.1, 0), Color("d8f4ff"), 14, 3.0, 0.5, 0.2)
	if is_instance_valid(boia_no): boia_no.position.y = r.p.y + 0.05 + sin(Time.get_ticks_msec() * 0.004) * 0.04 - (0.28 if mordeu else 0.0)
	_linha()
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
	if de is Criatura and (P.alvo == null or not is_instance_valid(P.alvo) or P.alvo.morto): P.mira(de)   # só marca quem bateu; atacar é com o toque
func morrer(de: Ator) -> void:
	if P.on and Rede.duelo and de is Outro and de.pid == Rede.duelo: vida = maxf(1.0, vida_max * 0.15); estados.clear(); Rede.duelo = 0; Rede.manda(["perdi"]); return   # duelo não mata
	anda_agora = false
	if Jogo.montado: desmontar()
	super.morrer(de); ordem = {}; colhendo = {}; Som.toca("morte"); P.jogador_caiu(de)
