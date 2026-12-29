class_name Online extends Node
## O mapa compartilhado: quem está aqui, quem cuida das criaturas e o que cada um vê.
## Um aparelho (o dono do mapa) move as criaturas; os outros recebem. Cada um sabe da própria vida.
const FATOR_PVP := 0.85      ## golpes entre pessoas doem menos que em criaturas
var P
var canal := ""
var dono := 0
var gente := {}              ## id -> Outro
var bichos := {}             ## número -> Criatura
var tumulos := {}            ## id -> baú no chão
var torre: Array = []        ## [ponto, guilda dona, guilda que disputa, quanto falta]
var torre_no: Node3D
var semente := 0
var pvp := false
var ponto := Vector3.ZERO    ## de onde vem o puxão do golpe atual
var _t := 0.0
var _tc := 0.0
var _tl := 0.0
var _gesto := ["", ""]
var _mandei := {}
var _espera_inst = null
var manda_aqui: bool:
	get: return dono == Rede.eu

func ficha() -> Dictionary:
	var eq := {}
	for s in ["arma", "mao2", "cabeca", "peito", "pes", "capa", "montaria"]: if Jogo.equip.has(s): eq[s] = {"id": Jogo.equip[s].id, "t": Jogo.equip[s].t, "e": Jogo.equip[s].get("e", 0)}
	return {"visual": Jogo.visual, "equip": eq, "forca": int(Jogo.numeros().forca)}
func estado() -> PackedFloat32Array:
	var J: Jogador = P.jogador; var s := 0; if J.morto: s |= 1
	if Jogo.montado: s |= 2
	if J.estados.has("oculto"): s |= 4
	if pvp: s |= 8
	if J.anda_agora and not J.travado() and J.prep.is_empty(): s |= 16
	for q in [[32, "preso"], [64, "queima"], [128, "veneno"], [256, "lento"], [512, "atordoado"]]: if J.estados.has(q[1]): s |= q[0]
	return PackedFloat32Array([J.position.x, J.position.y, J.position.z, J.rotation.y, J.vida, J.vida_max, J.energia, s, J.velocidade(), 0 if P.mundo.na_cidade(J.position) else Mundo.faixa(J.position.x, J.position.z), J.atk, J.defesa])
func entra_base() -> void:
	if Rede.coop: pvp = Rede.rival
	limpa(); var tp: Vector3 = P.mundo.perto_livre(Vector3.ZERO, 12); Rede.manda(["canal", Mundo.zona.id, ficha(), estado(), [tp.x, tp.z] if Mundo.zona.tipo != "cidade" else []])
func pede_inst(e: Dictionary) -> void:
	_espera_inst = e; var k: int = P.mundo.dados.entradas.find(e); for i in P.mundo.dados.entradas.size(): if k < 0 and P.mundo.dados.entradas[i].nome == e.nome: k = i
	Rede.manda(["inst", maxi(k, 0), e.tipo == "arena", ficha(), estado()])
func solta() -> void: canal = ""; limpa()
func limpa() -> void:
	for i in gente: gente[i].queue_free()
	gente = {}; bichos = {}; canal = ""; dono = 0; P.alvo = null
	for c in P.criaturas: c.queue_free()
	P.criaturas.clear(); for g in P.grupos: g.ativo = false; g.vivos = 0
	for k in tumulos.keys(): _tira_tumulo(k)
	if torre_no: torre_no.queue_free(); torre_no = null
	torre = []
	for x in P.tiros: if is_instance_valid(x.no): x.no.queue_free()
	for x in P.tiros: if x.get("fx") != null and is_instance_valid(x.fx): x.fx.queue_free()
	P.tiros.clear(); P.zonas.clear(); P.quedas.clear()

# ----------------------------------------------------------------- quem é quem
func amigo(o) -> bool: return o is Outro and (Rede.grupo > 0 and int(o.ficha.get("grupo", 0)) == Rede.grupo or not Rede.guilda.is_empty() and o.ficha.get("guilda", "") == Rede.guilda.nome)
func hostil(o) -> bool:
	if not o is Outro: return false
	if Rede.duelo == o.pid: return true
	if P.jogador == null or P.jogador.morto: return false
	if Rede.coop:
		if o.perigo <= 0 or P.mundo.na_cidade(P.jogador.position): return false
		return Rede.livre or not amigo(o) and not P.mundo.inst and (Rede.rival or o.sinais & 8 != 0)
	if amigo(o) or P.jogador == null or P.mundo.inst: return false
	var f: int = mini(0 if P.mundo.na_cidade(P.jogador.position) else Mundo.faixa(P.jogador.position.x, P.jogador.position.z), o.perigo); return f >= 5 or f >= 3 and (pvp or o.sinais & 8 != 0)
func hostis() -> Array: return gente.values().filter(func(o): return not o.morto and o.visible and hostil(o))
func pessoas() -> Array: return gente.values().filter(func(o): return not o.morto)
func acha(r):   ## [1, id] pessoa, [2, número] criatura
	if not r is Array: return null
	var a = (P.jogador if r[1] == Rede.eu else gente.get(r[1])) if r[0] == 1 else bichos.get(r[1]); return a if a and is_instance_valid(a) else null
func nome_de(a) -> Array: return [1, a.pid] if a is Outro else ([1, Rede.eu] if a is Jogador else [2, a.cid])
static func longe(a: Ator) -> bool: return a is Outro or a is Criatura and a.fantoche

# ----------------------------------------------------------------- o que eu faço vai para os outros
func lancou(a: Ator, id: String, p: Vector3) -> void:
	if canal == "": return
	if a is Jogador: _gesto = ["", ""]; Rede.manda(["r", ["h", id, p]])
	elif a is Criatura and not a.fantoche: Rede.manda(["ch", a.cid, id, p, a.position.x, a.position.z])
func golpeou(an: String, a: Ator) -> void: _gesto = ["", ""]; Rede.manda(["r", ["b", an, nome_de(a)]])
func bebeu(el: String) -> void: Rede.manda(["r", ["p", el]])
func gesto(an: String, ferramenta: String) -> void: if _gesto != [an, ferramenta]: _gesto = [an, ferramenta]; Rede.manda(["r", ["g", an, ferramenta]])
func bicho_golpeou(c: Criatura, a: Ator) -> void: if canal != "": Rede.manda(["cb", c.cid, nome_de(a)])
func bateu(a: Ator, o: Ator, v: float, crit: bool, h: Dictionary) -> float:   ## acertei alguém que é de outro aparelho
	if not a is Jogador: return 0.0
	var est = h.est if h.has("est") and h.est[0] is String else null; var mexe: float = h.get("puxa", 0.0) - h.get("empurra", 0.0); var m := [v, crit, h.get("el", "aco"), est, mexe, ponto]
	if o is Outro: v *= FATOR_PVP; m[0] = v; Rede.manda(["dj", o.pid, m]); a.fora_combate = 0
	else: Rede.manda(["dc", [o.cid, m]]); if o.alvo == null and o.fase == "calmo": o.fase = "caca"
	var f := v * (1.0 - minf(o.defesa, 0.8)); o._clarao = 1.0; P.hud.numero(o.position + Vector3(randf_range(-0.3, 0.3), o.alt_corpo, 0), str(int(maxf(f, 1))), Color("ffd23a") if crit else Color.WHITE, 1.45 if crit else 1.0); o.impacto(h.get("el", "aco")); return f
func bicho_morreu(c: Criatura) -> void: Rede.manda(["cm", c.cid, c.partic.keys()]); bichos.erase(c.cid)
func grupo_caiu(g: Dictionary) -> void: Rede.manda(["gv", g.i, g.volta])
func colheu(r: Dictionary) -> void: Rede.manda(["rec", r.i, r.cheio, r.get("volta", 0.0) if r.cheio <= 0 else 60.0])
func ganho(c: Criatura) -> bool:   ## participei da morte dela, eu ou alguém do meu grupo por perto
	if c.partic.has(Rede.eu): return true
	if P.jogador.morto or P.jogador.dist(c) > 45: return false
	for m in Rede.membros: if c.partic.has(m[0]) and m[4] == canal: return true
	return false

# ----------------------------------------------------------------- quadro
func _process(d: float) -> void:
	if canal == "" or P.jogador == null: return
	_t -= d; _tc -= d; _tl -= d; var J: Jogador = P.jogador
	if _t <= 0: _t = 0.1; Rede.manda(["e", estado()])
	if J.colhendo.is_empty() and _gesto[0] != "" and J.tr_anim <= 0: gesto("", "")
	if manda_aqui and _tc <= 0: _tc = 0.1; if gente.size() > 0: _manda_bichos()
	if manda_aqui and _tl <= 0: _tl = 1.0; if gente.size() > 0: Rede.manda(["cl", PackedInt32Array(bichos.keys())]); _mandei.clear()
func _manda_bichos() -> void:
	var L := PackedFloat32Array()
	for id in bichos:
		var c = bichos[id]; if not is_instance_valid(c) or c.morto: continue
		var s := 0; for q in [[1, "preso"], [2, "queima"], [4, "veneno"], [8, "lento"], [16, "atordoado"], [32, "furia"]]: if c.estados.has(q[1]): s |= q[0]
		if c.fase == "caca": s |= 64
		var x := [snappedf(c.position.x, 0.02), snappedf(c.position.z, 0.02), snappedf(wrapf(c.rotation.y, -PI, PI), 0.05), c.vida, s]; if _mandei.get(id) == x: continue
		_mandei[id] = x; L.append_array(PackedFloat32Array([id, x[0], x[1], x[2], c.vida, c.vida_max, s]))
	if L.size() > 0: Rede.manda(["c", L])
func novo_bicho(c: Criatura, g: Dictionary, k: int) -> void: c.cid = int(g.i) * 32 + k; bichos[c.cid] = c
func vida_extra(g: Dictionary) -> float: return 1.0 + 0.65 * gente.size() if g.has("inst") and not g.has("rival") else 1.0   ## masmorra em grupo: mais vida

# ----------------------------------------------------------------- o que chega
func chegou(m: Array) -> void:
	if m[0] == "canal": _canal(m); return
	if canal == "" or P.jogador == null: return
	match m[0]:
		"e": for x in m[1]: if gente.has(x[0]): gente[x[0]].estado_novo(x[1])
		"chegou": _novo(m[1], m[2], m[3]); if P.efe: P.efe.chegada(gente[m[1]].position, "luz")
		"foi": if gente.has(m[1]): if P.alvo == gente[m[1]]: P.alvo = null
		"ficha": if gente.has(m[1]): gente[m[1]].veste(m[2])
		"dono": dono = m[1]; _assume()
		"r": if gente.has(m[1]): gente[m[1]].faz(m[2])
		"c": _bichos(m[1])
		"cl": for id in bichos.keys(): if not m[1].has(id): var c = bichos[id]; bichos.erase(id); if is_instance_valid(c) and not c.morto: P.criaturas.erase(c); c.queue_free()
		"ch": var c = bichos.get(m[1]); if c and is_instance_valid(c) and not c.morto and Dados.HAB.has(m[2]): c.position.x = m[4]; c.position.z = m[5]; c.recarga.clear(); c.prep = {}; c.pulo = {}; c.estados.erase("atordoado"); c.estados.erase("silencio"); c.energia = 1e9; c.lancar(m[2], m[3])
		"cb": var c = bichos.get(m[1]); var a = acha(m[2]); if c and is_instance_valid(c) and not c.morto and a: c.alvo = a; c.olha(a.position); c._golpe()
		"cm": var c = bichos.get(m[1]); bichos.erase(m[1]); if c and is_instance_valid(c) and not c.morto: for i in m[2]: c.partic[i] = 1
		"dc": _fere_bicho(m[1], m[2][0], m[2][1])
		"dj": _me_feriu(m[1], m[2])
		"gv": if m[1] < P.grupos.size(): P.grupos[m[1]].volta = m[2]; P.grupos[m[1]].ativo = false
		"rec": _recurso(m[1], m[2], m[3])
		"tumulo": _poe_tumulo(m[1])
		"tumulo_foi": _tira_tumulo(m[1])
		"torre": torre = m[1]; _torre()
	if m[0] == "foi" and gente.has(m[1]): gente[m[1]].queue_free(); gente.erase(m[1])
	if m[0] == "cm": for c in P.criaturas: if c.cid == m[1] and c.fantoche and not c.morto: c.morrer(null); break
func _canal(m: Array) -> void:
	if _espera_inst != null and "/" in m[1]: var e = _espera_inst; _espera_inst = null; limpa(); semente = m[4]; P.entra_ja(e)
	canal = m[1]; dono = m[2]; semente = m[4]; for x in m[3]: _novo(x[0], x[1], x[2])
	for i in m[5]: _recurso(i, m[5][i][0], m[5][i][1])
	for i in m[6]: if i < P.grupos.size(): P.grupos[i].volta = m[6][i]
	for x in m[7]: _poe_tumulo(x)
	Jogo.tempo = m[8]; torre = m[9]; _torre()
func _novo(id: int, f: Dictionary, e: PackedFloat32Array) -> void:
	if id == Rede.eu: return
	if gente.has(id): gente[id].queue_free()
	var o := Outro.new(); o.P = P; P.add_child(o); gente[id] = o; o.montar(id, f, e)
func _assume() -> void:   ## passei a cuidar das criaturas (ou deixei de cuidar)
	for id in bichos:
		var c = bichos[id]; if not is_instance_valid(c): continue
		c.fantoche = not manda_aqui; c.caminho.clear(); c.alvo = null; if manda_aqui and c.fase == "caca": c.fase = "volta"
	if not manda_aqui: return
	for g in P.grupos: g.vivos = 0
	for id in bichos: if is_instance_valid(bichos[id]) and not bichos[id].morto: bichos[id].grupo.vivos += 1; bichos[id].grupo.ativo = true
	for g in P.grupos: if g.vivos == 0: g.ativo = false
func _bichos(L: PackedFloat32Array) -> void:
	if manda_aqui: return
	for k in range(0, L.size(), 7):
		var id := int(L[k]); var c = bichos.get(id)
		if c == null or not is_instance_valid(c):
			var gi := id / 32; if gi >= P.grupos.size(): continue
			var g: Dictionary = P.grupos[gi]; c = Criatura.new(); c.P = P; c.fantoche = true; c.position = Vector3(L[k + 1], P.mundo.chao(L[k + 1], L[k + 2]), L[k + 2]); c.rotation.y = L[k + 3]; P.add_child(c); c.montar(g.tipo, int(g.t), g, id % 32); c.lar = Vector3(g.x, 0, g.z); c.cid = id; bichos[id] = c; P.criaturas.append(c); g.ativo = true
		c.rede(L[k + 1], L[k + 2], L[k + 3], L[k + 4], L[k + 5], int(L[k + 6]))
func _fere_bicho(de: int, id: int, m: Array) -> void:   ## alguém acertou uma criatura que é minha
	var c = bichos.get(id); if not manda_aqui or c == null or not is_instance_valid(c) or c.morto or c.fase == "volta": return
	var o = gente.get(de); if o == null: return
	c.partic[de] = 1; if m[3] != null: c.estado(m[3][0], m[3][1], m[3][2], o)
	c.ferir(clampf(m[0], 0, o.atk * 30.0), o, {"crit": m[1], "el": m[2], "quieto": true}); if is_instance_valid(c) and not c.morto and m[4] != 0.0: _mexe(c, m[5], m[4])
func _mexe(o: Ator, p: Vector3, n: float) -> void:
	if n > 0: P.desloca(o, p, n)
	else: P.desloca(o, o.position * 2 - p, -n)
func _me_feriu(de: int, m: Array) -> void:
	var J: Jogador = P.jogador; var o = gente.get(de); if J.morto or o == null: return
	if m[3] != null: J.estado(m[3][0], m[3][1] * 0.7, m[3][2] * (FATOR_PVP if m[3][0] in ["sangra", "veneno", "queima"] else 1.0), o)
	J.ferir(m[0], o, {"crit": m[1], "el": m[2]}); if not J.morto and m[4] != 0.0: _mexe(J, m[5], m[4])
func _recurso(i: int, cheio: int, volta: float) -> void:
	if i < 0 or i >= P.mundo.recursos.size(): return
	var r: Dictionary = P.mundo.recursos[i]; r.cheio = cheio; if cheio <= 0: r.volta = volta; P.esgota(r)
func _poe_tumulo(x: Array) -> void:
	if tumulos.has(x[0]): return
	var p := Vector3(x[1], P.mundo.h(x[1], x[2]), x[2]); var n = Pecas.inst("bau"); P.add_child(n); n.position = p; P.efe.en("coluna", "luz", Vector3.ZERO, Vector3(0.6, 4, 0.6), 0, {"pai": n, "forca": 0.6}); var b := {"no": n, "p": p, "t": 1, "cheio": true, "volta": 0.0, "tipo": "espolio", "r": 2.0, "id": x[0], "titulo": "Espólio de " + x[3]}; tumulos[x[0]] = b; P.baus.append(b)
func _tira_tumulo(k: int) -> void: if tumulos.has(k): P.baus.erase(tumulos[k]); tumulos[k].no.queue_free(); tumulos.erase(k)
func _torre() -> void:
	if torre.is_empty(): return
	if torre_no == null:
		var p := Vector3(torre[0].x, P.mundo.h(torre[0].x, torre[0].y), torre[0].y); torre_no = Node3D.new(); P.add_child(torre_no); torre_no.position = p; var c = Pecas.inst("torre"); c.scale = Vector3.ONE * 0.8; torre_no.add_child(c); P.mundo.solida(p, true); P.efe.en("disco", "luz", Vector3(0, 0.12, 0), Vector3(9, 1, 9), 0, {"pai": torre_no, "forca": 0.14})
		for k in 6: var a := k * TAU / 6 + 0.5; var q := p + Vector3(cos(a), 0, sin(a)) * 8.4; var b = Pecas.inst("m_braseiro"); torre_no.add_child(b); b.position = Vector3(q.x - p.x, P.mundo.h(q.x, q.z) - p.y, q.z - p.z); if k % 2 == 0: P.mundo.luzes.append([q + Vector3(0, 1.7, 0), Color("ffb060"), true])
func domina() -> bool: return not Rede.guilda.is_empty() and Rede.dominios.has(Mundo.zona.id) and Rede.dominios[Mundo.zona.id][0] == Rede.guilda.nome
