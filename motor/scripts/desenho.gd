class_name Desenho
## O desenho de todas as habilidades do jogo, feito com as peças de Supremo e shaders/sup.
## DES liga cada habilidade ao seu desenho; quem não está na tabela usa o que combina com o tipo e o elemento (_padrao).
## Tempo em quadros (30 por segundo), medidas em metros, frente em +Z. Aqui só se desenha: dano e alcance continuam em Dados.HAB.
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
## elemento: cor principal, cor clara, fumaça, estilhaço, luz
const T := {
	"aco": ["aco", "prata", "cinza", "prata", "b8c8ff"], "fogo": ["rubro", "brasa", "braseiro", "rubro", "ff5a18"], "gelo": ["gelo", "espuma", "neve", "gelo", "70c8ff"],
	"raio": ["anil", "azulado", "nevoa_v", "azulado", "6a70ff"], "vida": ["folha", "verde", "gas", "folha", "70f060"], "sangue": ["sangue", "carmim", "tinta", "carmim", "ff2838"],
	"terra": ["terra", "ouro", "poeira", "poeira", "ff9a48"], "vento": ["vento", "teal", "neve", "vento", "60f0d8"], "sombra": ["breu", "violeta", "fumo_b", "breu", "9048ff"],
	"luz": ["ouro", "ouro", "poeira", "ouro", "ffd060"], "veneno": ["peste", "peste", "gas", "peste", "a0e030"], "arcano": ["orla", "violeta", "nevoa_v", "orla", "ff60d0"]}
const DES := {
	# do segundo estudo (Estudo), em quem não tinha desenho próprio
	"martelo_h": "n_mira", "c_gelo": "n_dragao", "martelo_g": "n_vidro", "sombra_h": "n_vidro", "luz_d": "n_orbital", "fera_c": "n_fendas", "ada_ceifa": "n_fim", "maca_d": "n_estrela", "raio_g": "n_globo", "foice_g": "n_vidro",
	# giros e golpes em volta
	"esp_coroa": "suga giro", "vid_mata": "raizes", "c_vento": "suga giro", "mar_puxar": "correntes", "fog_explosao": "chamas", "vid_florescer": "n_lotus", "m_tremor": "pedras", "c_esmaga": "pedras", "machado_f": "n_coroa", "martelo_e": "grito", "fogo_g": "sol", "gelo_g": "n_relogio", "raio_d": "descarga", "vida_g": "n_carta", "lanca_c": "n_mares", "lanca_f": "giro chamas",
	"maca_w1": "correntes", "maca_a": "pilares", "maca_c": "grito", "maca_g": "pilares", "bastao_b": "pedras", "luvas_w2": "grito", "luvas_d": "pedras", "foice_w1": "suga giro", "foice_a": "laminas", "foice_b": "flor", "foice_e": "mandibula", "boleadeira_b": "correntes", "luz_b": "sol", "luz_c": "n_asas", "arcano_a": "suga", "arcano_e": "n_prisma", "sombra_w1": "grito", "sombra_c": "suga", "sombra_f": "nuvem", "fera_g": "grito",
	"cabeca_placa_c": "pedras", "cabeca_placa_d": "chamas", "cabeca_placa_f": "grito", "cabeca_couro_d": "nuvem", "cabeca_pano_d": "n_estrela", "peito_placa_e": "cristais", "peito_pano_d": "n_vulcao", "peito_pano_e": "n_astrolabio", "pes_placa_c": "pedras", "pes_pano_c": "raizes", "c_urro": "cristais", "c_foice": "n_fim",
	# no ponto mirado
	"mar_golpe": "pedras", "arc_armadilha": "mandibula", "rai_campo": "suga", "m_veneno": "mancha", "m_brasa": "vulcao", "arco_f": "flechaceu", "besta_w2": "rede", "besta_d": "n_lancas", "maca_q2": "clarao", "luvas_f": "n_vulcao", "boleadeira_w1": "rede", "boleadeira_d": "flechaceu", "luz_q2": "clarao", "luz_w2": "clarao", "arcano_w2": "jaula", "sombra_q2": "mancha", "sombra_d": "guilhotina", "fera_e": "gaviao", "m_aperta": "rede",
	# golpes à frente
	"esp_estocada": "estoca", "mac_corte": "pesado", "mac_execucao": "pesado garras", "ada_corte": "cruz", "ada_veneno": "corte", "m_patada": "garras", "m_corte": "corte", "espada_d": "corte onda_f", "machado_e": "mordida", "adagas_g": "cruz estoca", "lanca_q1": "estoca", "besta_g": "n_punho", "maca_q1": "pesado", "maca_f": "pesado", "bastao_q1": "cruz", "bastao_g": "soco cruz", "luvas_q1": "soco", "luvas_q2": "soco", "luvas_h": "soco", "foice_q1": "corte", "foice_c": "n_vazio", "m_abocanha": "mordida", "m_ferrao": "estoca", "c_chifrada": "estoca soco", "lanca_d": "estoca3",
	# por alguns segundos
	"vida_h": "z_jardim", "lanca_e": "z_espinhos", "maca_h": "z_runas", "arcano_b": "z_runas", "fera_h": "z_luz", "luz_f": "z_luz", "m_cova": "z_maos", "sombra_w2": "z_maos", "sombra_a": "z_maos", "arco_h": "z_aurora", "gel_nevasca": "z_neve", "boleadeira_c": "z_neve", "c_marezao": "z_mar",
	# arremessos
	"machado_g": "machado", "adagas_f": "lamina", "fogo_h": "lanca", "raio_h": "prisma", "lanca_a": "lanca", "besta_h": "prisma", "maca_e": "lanca", "bastao_c": "lamina", "bastao_f": "machado", "foice_q2": "lamina", "foice_f": "lamina", "foice_h": "lamina", "boleadeira_q1": "lanca_p", "boleadeira_e": "prisma", "luz_q1": "cometa", "arcano_q1": "prisma", "arcano_q2": "prisma", "arcano_c": "lamina", "arcano_g": "estrela", "sombra_q1": "cometa", "sombra_e": "ave_p", "sombra_g": "lanca", "fera_q1": "garra", "fera_q2": "lanca_p", "arco_e": "espirito", "fogo_e": "espirito", "vida_f": "espirito", "vid_espiritos": "espirito", "luz_e": "espirito", "sombra_b": "espirito", "fera_b": "espirito", "c_vultos": "espirito", "fera_f": "cobra", "gelo_e": "espirito", "m_teia": "teia",
	# bênçãos e auras
	"esp_brado": "a_grito", "mac_sede": "a_furia", "ada_sombra": "a_sombra", "gel_armadura": "a_cristal", "vid_renovar": "a_vida", "cab_escudo": "a_escudo", "cab_olho": "a_olho", "cab_purifica": "a_luz", "pei_reflete": "a_espinho", "pei_furia": "a_furia", "pei_foco": "a_descarga", "pes_vento": "a_vento", "espada_g": "a_luz", "gelo_d": "a_cristal", "vida_d": "a_vida", "lanca_w2": "a_escudo", "lanca_g": "a_grito", "besta_b": "a_olho", "maca_w2": "a_pedra", "maca_b": "a_luz", "bastao_w2": "a_vento", "luvas_g": "a_luz", "foice_w2": "a_furia", "boleadeira_w2": "a_vento", "luz_w1": "a_luz", "arcano_h": "a_runas", "fera_w1": "a_furia", "fera_a": "a_garras",
	"cabeca_placa_b": "a_grito", "cabeca_placa_e": "a_cristal", "cabeca_couro_b": "a_olho", "cabeca_couro_c": "a_furia", "cabeca_couro_e": "a_olho", "cabeca_couro_f": "a_cristal", "cabeca_pano_b": "a_runas", "cabeca_pano_c": "a_vida", "cabeca_pano_e": "a_runas", "cabeca_pano_f": "a_luz", "peito_placa_b": "a_escudo", "peito_placa_c": "a_pedra", "peito_placa_d": "a_furia", "peito_placa_f": "a_grito", "peito_couro_b": "a_vida", "peito_couro_c": "a_garras", "peito_couro_f": "a_vento", "peito_pano_b": "a_runas", "peito_pano_c": "a_raiz", "pes_placa_b": "a_vento", "pes_couro_d": "a_fumaca", "pes_couro_f": "a_vento", "pes_pano_e": "a_vento", "pes_pano_f": "a_vida", "c_couraca": "a_pedra"}
static func _padrao(h: Dictionary) -> String:
	var fx: String = h.get("fx", "")
	match String(h.get("t", "")):
		"golpe": return "cone" if fx == "cone" else ("estoca" if h.get("ang", 60) < 25 else "corte")
		"volta": return "giro"
		"area": return {"espada": "espada", "meteoro": "meteoro", "raio": "raio", "espinhos": "cristais", "raizes": "raizes"}.get(fx, "estouro")
		"zona": return {"chamas": "z_chamas", "neve": "z_neve", "raios": "z_raios", "flechas": "z_flechas", "tremor": "z_tremor"}.get(fx, "z_runas")
		"tiro": return {"flecha": "flecha", "faca": "faca", "lasca": "lasca", "folha": "folha", "orbe": "cometa", "bola": "cometa", "fenix": "ave", "pedras": "pedra"}.get(fx, "cometa")
		"buff": return "a_luz"
	return "estouro"
static func desenho(h: Dictionary) -> String: return DES.get(h.get("k", ""), "") if DES.has(h.get("k", "")) else _padrao(h)

# ================================================================ quem solta e quem guarda
static var guarda := {}      # desenhos prontos, por nome
static var acesos := []      # em cena
static var modelos := {}     # arremessos: um só material para todos os iguais
static var _raiz := {}       # caules já feitos, de tamanho 1
## solta um desenho no mundo. chave: nome para reaproveitar; fim: quadros; monta: func(S)
static func solta(P, chave: String, p: Vector3, yaw: float, raio: float, monta: Callable, o := {}) -> Supremo:
	if DisplayServer.get_name() == "headless" and not P.teste.has("desenha"): return null
	if Vector2(p.x - P.foco.x, p.z - P.foco.z).length() > 26.0 + raio: return null
	acesos = acesos.filter(func(x): return is_instance_valid(x) and x.anda)
	if acesos.size() > (22 if o.get("miudo", false) else 44): return null
	var leve: bool = Jogo.opcoes.get("efeitos", 1.0) < 0.7; if leve: chave += "_l"
	var S: Supremo = null; var L: Array = guarda.get(chave, [])
	while S == null and not L.is_empty(): var x = L.pop_back(); if is_instance_valid(x): S = x
	var novo := S == null
	if novo: S = Supremo.new(); S.leve = leve; P.add_child(S)
	S.position = p; S.rotation = Vector3(0, yaw, 0); S.dono = o.get("dono"); S.segue = o.has("dono"); S.visible = true
	if o.get("chao", true): S.terreno(P.mundo.chao, raio * 1.35 + 1.0, 8 if raio < 3 else 16)
	if novo: S.F0 = 0; S.F1 = 30; monta.call(S); S.ao_fim = _volta.bind(chave)
	else: S.assenta()
	S.set_process(true); S.vai(0); S.anda = true; acesos.append(S)
	return S
static func _volta(S: Supremo, chave: String) -> void:
	S.anda = false; S.visible = false; S.dono = null; S.set_process(false)
	if not guarda.has(chave): guarda[chave] = []
	var L: Array = guarda[chave]; for k in range(L.size() - 1, -1, -1): if not is_instance_valid(L[k]): L.remove_at(k)
	if L.size() >= 4: S.queue_free()
	else: L.append(S)
static func _faz(S: Supremo, nomes: String, el: String, r: float, a := 0.0, h := {}) -> void:
	for n in nomes.split(" "): (Callable(Estudo, n) if n.begins_with("n_") else Callable(Desenho, "d_" + n)).call(S, T[el], r, a, h)
static func _k(h: Dictionary) -> String: return h.get("k", "%s_%s" % [h.get("t", ""), h.get("fx", "")]) + "_" + h.el

static func golpe(P, a: Node3D, h: Dictionary) -> void:
	solta(P, "%s_%.1f" % [_k(h), h.alc], a.position, a.rotation.y, h.alc, func(S): S.F1 = 32; _faz(S, desenho(h), h.el, h.alc, 0.0, h))
static func volta(P, p: Vector3, r: float, h: Dictionary, yaw := 0.0) -> void:
	solta(P, "%s_%.1f" % [_k(h), r], p, yaw, r, func(S): S.F1 = 42; _faz(S, desenho(h), h.el, r, 0.0, h))
## o que se vê antes de cair (espada, meteoro) e a queda são um desenho só; "antes" em segundos
static func cai(P, p: Vector3, h: Dictionary, antes: float) -> void:
	var a := roundf(antes * 30.0); solta(P, "%s_%.1f" % [_k(h), h.r], p, 0.0, h.r, func(S): S.F1 = a + 44; _faz(S, desenho(h), h.el, h.r, a, h))
static func estouro(P, p: Vector3, r: float, el: String) -> void:
	solta(P, "estouro_%s_%.1f" % [el, r], p, 0.0, r, func(S): S.F1 = 36; d_estouro(S, T[el], r, 0.0, {}))
static func chega(P, p: Vector3, h: Dictionary) -> void:   ## fim de um salto ou investida
	var m: String = {"terra": "pedras", "gelo": "cristais", "sangue": "mandibula" if h.n in ["Banquete", "Bocarra", "Bote", "Bote da Pajé"] else "garras_v", "fogo": "chamas", "vento": "laminas", "sombra": "laminas", "luz": "sol", "veneno": "mancha", "raio": "descarga", "aco": "laminas"}.get(h.el, "estouro"); if DES.has(h.get("k", "")): m = DES[h.k]
	solta(P, "fim_" + _k(h), p, 0.0, h.r, func(S): S.F1 = 40; _faz(S, m, h.el, h.r, 0.0, h))
static func trilha(P, de: Vector3, ate: Vector3, h: Dictionary) -> void:
	var c := maxf(2.0, roundf(de.distance_to(ate) / 2.0) * 2.0); solta(P, "trilha_%s_%s_%d" % [h.el, h.get("salto", false), int(c)], de, atan2(ate.x - de.x, ate.z - de.z), c, func(S): S.F1 = 30; _trilha(S, T[h.el], h.el, c, h.get("salto", false)))
static func zona(P, p: Vector3, h: Dictionary) -> void:
	solta(P, _k(h), p, 0.0, h.r, func(S): var D: float = h.dur * 30.0; S.F1 = D + 12; _faz(S, desenho(h), h.el, h.r, D, h))
static func tufao(P, a: Node3D, h: Dictionary) -> void:
	solta(P, _k(h), a.position, 0.0, h.r, func(S): var D: float = h.dur * 30.0; S.F1 = D + 10; _tufao(S, T[h.el], h.el, h.r, D), {"dono": a})
static func aura(P, a: Node3D, el: String, h := {}) -> void:
	var m: String = desenho(h) if h.has("k") and h.t == "buff" else {"vida": "a_vida", "sangue": "a_furia", "fogo": "a_furia", "aco": "a_escudo", "vento": "a_vento", "sombra": "a_sombra", "gelo": "a_runas", "terra": "a_pedra"}.get(el, "a_luz")
	solta(P, "%s_%s" % [m, el], a.position, 0.0, 2.0, func(S): S.F1 = 36; _faz(S, m, el, clampf(a.get("alt_corpo") / 1.8 if a.get("alt_corpo") else 1.0, 0.8, 3.0)), {"dono": a})
static func cura(P, p: Vector3, r: float, el := "vida") -> void:
	r = snappedf(r, 0.4); solta(P, "cura_%s_%.1f" % [el, r], p, 0.0, r, func(S): S.F1 = 38; d_cura(S, T[el], r, 0.0, {}))
static func some(P, p: Vector3, el: String, saiu: bool) -> void:
	solta(P, "some_%s_%s" % [el, saiu], p, 0.0, 1.5, func(S): S.F1 = 26; _some(S, T[el], saiu))
static func bate(P, p: Vector3, el: String, t := 1.0) -> void:   ## acerto em alguém
	t = snappedf(clampf(t, 0.6, 1.8), 0.4); solta(P, "bate_%s_%.1f" % [el, t], p, randf() * TAU, 1.0, func(S): S.F1 = 16; _bate(S, T[el], el, t), {"chao": false, "miudo": true})
static func basico(P, p: Vector3, yaw: float, alc: float, vira: float) -> void:   ## ataque comum com arma de perto
	var i := 0.12 * signf(vira) + randi_range(-1, 1) * 0.12; solta(P, "basico_%.1f_%.2f" % [alc, i], p, yaw, alc, func(S): S.F1 = 12; _arco(S, "aco", 0, 10, alc, i, 1.0, vira), {"chao": false})
static func relampago(P, de: Vector3, ate: Vector3, el: String, larg: float) -> void:   ## liga dois pontos; o mesmo desenho serve para qualquer distância
	var S := solta(P, "elo_%s_%.2f" % [el, larg], de, 0.0, 1.0, func(S): _elo(S, T[el], larg), {"chao": false})
	if S == null: return
	for k in 3: S.L[k].m.set_shader_parameter("ate", ate - de)
	for k in [3, 4]: S.L[k].n.position = ate - de

static func _elo(S: Supremo, t: Array, larg: float) -> void:
	S.F1 = 12; for k in 3: S.raio([t[0], "prata", t[1]][k], k, 10 + k, V(0, 0, 0), V(0, 0, 1), larg * [0.42, 0.18, 0.12][k], {"torto": [0.10, 0.10, 0.22][k], "semente": 0.0 if k < 2 else 5.0, "ritmo": 14.0, "forca": 1.5}, {"alfa": [[k, 1], [6, 1], [10 + k, 0]]})
	S.c("raios", "pe", t[1], 0, 9, {"esc": 0.9, "qtd": 6.0, "fino": 7.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.0}, {"alfa": [[0, 1], [9, 0]]}); S.c("halo", "pe", t[0], 0, 11, {"esc": 1.0, "duro": 2.4, "forca": 0.8}, {"alfa": [[0, 1], [11, 0]]})

# ================================================================ peças
static func aro(S: Supremo, pal: String, a: float, d: float, r: float, o := {}, de := 0.2) -> void:   ## aro rasgado que abre no chão
	S.c("anel", "chao", pal, a, a + d, {"pos": V(0, 0.09, 0), "raio": 0.82, "larg": 0.15, "fa": 2.0, "fr": 1.0, "filete": 0.7, "turb": 0.08, "gira": 0.3, "forca": 1.05}.merged(o, true), {"esc": [[a, r * de], [a + d * 0.35, r * 1.1], [a + d, r * 1.24]], "come": [[a, 0.0], [a + d * 0.4, 0.2], [a + d, 1.0]]})
static func piso(S: Supremo, pal: String, a: float, b: float, r: float, f := 0.5, o := {}) -> void:   ## mancha de energia rodando no chão
	S.c("anel", "chao", pal, a, b, {"pos": V(0, 0.06, 0), "raio": 0.45, "larg": 0.42, "assim": 1.3, "fa": 2.0, "fr": 1.4, "espiral": -1.1, "gira": 0.4, "turb": 0.08, "fibra": 0.9, "cheio": 0.2, "opaco": 0.5, "forca": f, "ord": -1.0}.merged(o, true), {"esc": [[a, r * 0.4], [a + 5, r * 1.08], [b, r * 1.12]], "alfa": [[a, 0], [a + 3, 1], [lerpf(a, b, 0.6), 0.85], [b, 0]]})
static func halo(S: Supremo, pal: String, a: float, d: float, pos: Vector3, t: float, f := 0.7) -> void:
	S.c("halo", "pe", pal, a, a + d, {"pos": pos, "duro": 1.9}, {"esc": [[a, t * 0.5], [a + 2, t], [a + d, t * 1.1]], "forca": [[a, f], [a + 3, f * 0.7], [a + d, 0]]})
static func raia(S: Supremo, pal: String, a: float, d: float, pos: Vector3, t: float, o := {}) -> void:   ## estrela de riscos do impacto
	S.c("raios", "pe", pal, a, a + d, {"pos": pos, "esc": t, "qtd": 7.0, "fino": 6.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.0}.merged(o, true), {"alcance": [[a, 0.45], [a + 2, 1.0], [a + d, 0.7]], "alfa": [[a, 1], [a + d * 0.4, 1], [a + d, 0]]})
static func fag(S: Supremo, pal: String, n: int, a: float, vida: float, pos: Vector3, area: float, vel: float, o := {}) -> void:   ## fagulhas riscadas para fora
	S.p(n, 1, pal, a, a + vida + 2, {"pos": pos, "area": Vector3.ONE * area, "radial": 1.0, "vel": vel, "vida": vida, "tam": 0.06, "tam2": 0.02, "estica": 0.05, "forca": 1.6, "grav": -7.0, "freio": 1.5}.merged(o, true))
static func cacos(S: Supremo, pal: String, n: int, a: float, vida: float, pos: Vector3, area: float, vel: float, o := {}) -> void:
	S.p(n, 5, pal, a, a + vida + 2, {"pos": pos, "area": Vector3.ONE * area, "radial": 1.0, "vel": vel, "vida": vida, "tam": 0.17, "tam2": 0.05, "forca": 1.1, "opaco": 0.8, "grav": -9.0, "abre": 0.3, "freio": 1.0}.merged(o, true))
static func fumo(S: Supremo, pal: String, n: int, a: float, vida: float, r: float, vel := 1.6, o := {}) -> void:
	S.p(n, 2, pal, a, a + vida + 4, {"pos": V(0, 0.35, 0), "forma": 2, "area": V(r, 0.3, r), "radial": 0.8, "vel": vel, "freio": 1.4, "vida": vida, "atraso": 3, "tam": 0.55 + r * 0.12, "tam2": 1.0 + r * 0.22, "forca": 0.7, "opaco": 0.42, "some": 0.3, "macio": 0.6}.merged(o, true))
static func gotas(S: Supremo, pal: String, n: int, a: float, vida: float, pos: Vector3, area: float, vel: float, o := {}) -> void:
	S.p(n, 6, pal, a, a + vida + 3, {"pos": pos, "forma": 1, "area": V(area, 0.2, area), "vel": vel, "abre": 0.6, "vida": vida, "atraso": 2, "tam": 0.26, "tam2": 0.4, "estica": 0.02, "grav": -13.0, "forca": 0.8, "opaco": 0.9}.merged(o, true))
static func linguas(S: Supremo, pal: String, n: int, a: float, b: float, pos: Vector3, r: float, t: float, o := {}) -> void:   ## línguas de fogo subindo
	S.p(n, 3, pal, a, b, {"pos": pos, "forma": 1, "area": V(r, 0.1, r), "vel": 1.8, "abre": 0.2, "grav": 1.5, "vida": 14, "atraso": maxf(b - a - 16, 1), "tam": t, "tam2": t * 0.35, "forca": 1.15, "opaco": 0.45}.merged(o, true))
static func facho(S: Supremo, pal: String, a: float, d: float, pos: Vector3, r: float, alt: float, o := {}) -> void:   ## coluna de luz riscada
	S.c("coluna", "tubo", pal, a, a + d, {"pos": pos, "reps": 2.0, "sobe": 2.2, "forca": 0.8, "topo": 1.4}.merged(o, true), {"esc": [[a, V(r * 0.2, alt * 0.3, r * 0.2)], [a + 3, V(r, alt, r)], [a + d, V(r * 0.5, alt, r * 0.5)]], "alfa": [[a, 1], [a + d * 0.5, 1], [a + d, 0]]})
static func bola(S: Supremo, pal: String, a: float, d: float, pos: Vector3, r: float, o := {}) -> void:   ## bolha de energia que estoura em filetes
	S.c("esfera", "bola", pal, a, a + d, {"pos": pos, "borda": 1.8, "fb": 0.8, "filete": 0.9, "teia": 0.5, "rep": Vector2(4, 2), "turb": 0.4, "forca": 0.65, "opaco": 0.5}.merged(o, true), {"esc": [[a, r * 0.3], [a + d * 0.35, r * 0.9], [a + d, r * 1.1]], "come": [[a, 0.0], [a + d * 0.35, 0.2], [a + d, 1.0]]})
static func luz(S: Supremo, t: Array, a: float, d: float, r: float, f := 4.0, pos := Vector3(0, 1.8, 0)) -> void: S.luz(t[4], a, a + d, pos, r * 1.4 + 3.5, {"luz": [[a, f], [a + d * 0.3, f * 0.6], [a + d, 0]]})
static func selo(S: Supremo, pal: String, a: float, b: float, r: float, mapa := "arcano", f := 0.9) -> void:   ## círculo de magia escrito no chão
	S.c("marca", "chao", pal, a, b, {"mapa": mapa, "pos": V(0, 0.05, 0), "gira": 0.25, "forca": f, "opaco": 0.35, "pulsa": 0.3}, {"esc": [[a, r * 0.6], [a + 5, r * 1.05]], "alfa": [[a, 0], [a + 4, 1], [b - 9, 0.9], [b, 0]]})
static func _arco(S: Supremo, pal: String, a: float, d: float, e: float, inc := 0.0, alt := 1.0, vira := 1.0, larg := 0.2, ar := 0.42) -> void:   ## corte à frente: corpo riscado, fio branco e sombra do golpe
	var g := V(0, 0, 0) if vira > 0 else V(PI, 0, 0); var z := 0.75 if vira > 0 else 0.25; Supremas._corte(S, a, d, V(0, alt, 0), g + V(0, 0, inc), e / 0.9, larg, {"pal": pal, "arco": ar, "g0": z - ar * 1.05, "volta": ar * 0.62, "fio": 1.5, "f": 1.5, "tubo": 0.02})
static func solido(S: Supremo, malha: String, el: String, a: float, b: float, pos: Vector3, esc: float, rot: Vector3, br := 0.6, sobe := true) -> Node3D:   ## pedra de verdade, com sombra e fendas acesas
	var i := MeshInstance3D.new(); i.mesh = Pecas.efeito(malha); i.material_override = efe.mat_solido(el, br); var cur := {"esc": [[a, V(esc, 0.05, esc)], [a + 4, V(esc, esc * 1.1, esc)], [b - 7, V(esc, esc, esc)], [b, V(esc * 0.8, 0.02, esc * 0.8)]]} if sobe else {}
	S._poe(i, a, b, {"pos": pos, "rot": rot, "esc": esc}, cur); S.L[-1].m = null; return i
static var efe: Efeitos
static func cristal(S: Supremo, pal: String, a: float, b: float, pos: Vector3, esc: float, rot: Vector3, malha := "espinho") -> void:   ## prisma de vidro aceso por dentro: corpo e brilho
	var o := {"pos": pos, "rot": rot, "borda": 1.3, "fb": 0.75, "teia": 0.35, "filete": 0.22, "veu": 0.16, "rep": Vector2(1.5, 1.5), "turb": 0.0, "preto": 0.62, "forca": 1.0, "ord": 0.5}
	S.c("esfera", Pecas.efeito(malha), pal, a, b, o, {"esc": [[a, V(esc * 0.7, 0.02, esc * 0.7)], [a + 3, V(esc, esc * 1.15, esc)], [a + 5, Vector3.ONE * esc], [b, Vector3.ONE * esc]], "come": [[a, 0.0], [b - 9, 0.0], [b, 1.0]]})
static func caule(k: int) -> Mesh:   ## raiz de comprimento 1, rente ao chão; k muda o jeito
	k = k % 5; if not _raiz.has(k):
		var r := RandomNumberGenerator.new(); r.seed = 31 + k * 7; var pts := Supremas._trepa(r, V(0, 0.01, 0), 0.0, 1.0, 0.14, 7, 0.45); Supremo._lote = ""; _raiz[k] = Supremo.tubo(pts, func(x): return 0.026 * (1.08 - x), 1, 0, 0, 30, 7)
	return _raiz[k]
static func mao(k: int) -> Mesh:   ## tentáculo de altura 1, com a ponta curvada
	k = 10 + k % 3; if not _raiz.has(k): var s := 1.0 - (k - 10) * 0.8; Supremo._lote = ""; _raiz[k] = Supremo.tubo([V(0, -0.1, 0), V(0.05 * s, 0.25, 0.04), V(-0.10 * s, 0.55, 0.0), V(0.04 * s, 0.85, 0.12), V(0.22 * s, 0.95, 0.26), V(0.26 * s, 0.78, 0.36)], func(x): return 0.075 * (1.06 - x), 1, 0, 0, 26, 8)
	return _raiz[k]
static func raizes(S: Supremo, pal: String, a: float, b: float, r: float, n: int, o := V(0, 0, 0)) -> void:
	for k in n:
		var e := r * (0.85 + 0.25 * fmod(k * 0.618, 1.0)); var i := a + k % 3; S.c("tubo", caule(k), ["cipo", pal][k % 2] if pal == "sangue" else pal, i, b, {"pos": o + V(0, 0.04, 0), "rot": V(0, k * TAU / n + 0.3 * sin(k * 5.0), 0), "esc": V(e, minf(e, 3.5), e), "modo": 0, "compr": e, "opaco": 1.0, "forca": 0.9, "pl": 0.25, "afina": 0.8, "ord": 0.2}, {"fim": [[i, 0.05], [i + 7, 1.0]], "ini": [[i, -0.1], [b - 10, -0.1], [b, 1.0]], "pulso": [[i, -0.2], [i + 6, -0.2], [i + 16, 1.2]], "acesa": [[i, 0.8], [i + 9, 0.3], [b, 0.1]]})

# ================================================================ o miolo de cada elemento: o que faz fogo parecer fogo
static func miolo(S: Supremo, t: Array, r: float, a: float, p := Vector3.ZERO) -> void:
	var g := clampf(r / 3.0, 0.5, 2.0); var n := clampf(r / 3.0, 0.5, 1.6)
	match String(t[0]):
		"rubro": bola(S, "rubro", a, 13, p + V(0, 0.7 * g, 0), r * 0.55, {"forca": 0.5, "opaco": 0.7}); linguas(S, "brasa", int(26 * n), a + 1, a + 32, p, r * 0.7, 0.5 * sqrt(g), {"forca": 0.8}); cacos(S, "rubro", int(36 * n), a, 13, p + V(0, 0.7, 0), 0.5 * g, 7.0 * g, {"estica": 0.06, "tam": 0.17 * sqrt(g), "grav": -3.0, "forca": 0.85}); fumo(S, "braseiro", int(16 * n), a + 4, 28, r * 0.5, 1.0, {"grav": 1.4, "opaco": 0.5, "forca": 0.45})
		"gelo":
			for k in 7: var an := k * TAU / 7 + 0.4; var d := V(sin(an), 0, cos(an)); cristal(S, "gelo", a + k % 2, a + 27 + k % 4, p + d * r * (0.28 + 0.34 * (k % 2)), (0.5 + 0.22 * (k % 3)) * g, V(d.z * 0.45, k * 1.3, -d.x * 0.45))
			cacos(S, "gelo", int(44 * n), a, 18, p + V(0, 0.5, 0), 0.6 * g, 7.0 * g); fumo(S, "neve", int(20 * n), a, 26, r * 0.55, 2.2)
		"anil":
			for k in 6: var an := k * TAU / 6 + 0.2; S.raio(["anil", "azulado", "prata"][k % 3], a + k % 3, a + 11 + k % 4, p + V(0, 0.5, 0), p + V(sin(an) * r, 0.12, cos(an) * r), 0.05 * g, {"torto": 0.16, "forca": 1.4}, {"alfa": [[a, 1], [a + 7, 0.9], [a + 13, 0]]})
			bola(S, "azulado", a, 10, p + V(0, 0.8 * g, 0), r * 0.42); S.p(int(50 * n), 7, "anil", a, a + 20, {"pos": p + V(0, 0.6, 0), "area": Vector3.ONE * 0.5, "radial": 1.0, "vel": 7.0 * g, "freio": 2.0, "vida": 18, "tam": 0.09, "tam2": 0.04, "forca": 1.2, "grav": -4.0, "opaco": 0.4})
		"folha": raizes(S, "folha", a, a + 32, r * 0.9, 6, p); cacos(S, "folha", int(50 * n), a, 26, p + V(0, 0.6, 0), 0.6 * g, 4.5 * g, {"grav": -2.0, "orbita": 0.2, "tam": 0.2}); halo(S, "verde", a, 14, p + V(0, 0.8, 0), r * 0.7, 0.5)
		"sangue": gotas(S, "sangue", int(56 * n), a, 20, p, r * 0.3, 6.0 * g, {"tam": 0.34 * g}); bola(S, "sangue", a, 11, p + V(0, 0.7 * g, 0), r * 0.5); cacos(S, "carmim", int(30 * n), a, 14, p + V(0, 0.6, 0), 0.4, 7.0 * g)
		"terra": S.p(int(24 * n), 0, "terra", a, a + 28, {"pos": p + V(0, 0.2, 0), "pedra": true, "forma": 1, "area": V(r * 0.5, 0.2, r * 0.5), "vel": 6.0 * sqrt(g), "abre": 0.6, "grav": -15.0, "vida": 27, "atraso": 2, "tam": 0.26 * g, "brasa": 0.5}); fumo(S, "poeira", int(24 * n), a, 26, r * 0.55, 3.0, {"opaco": 0.5}); halo(S, "terra", a, 10, p + V(0, 0.4, 0), r * 0.7, 0.55)
		"vento":
			for k in 3: S.c("anel", "chao", ["vento", "prata", "teal"][k], a + k, a + 16 + k, {"pos": p + V(0, 0.35 + 0.45 * k, 0), "rot": V(0.10 * (k - 1), k * 1.9, 0.08), "raio": 0.8, "larg": 0.12, "arco": 0.8, "filete": 0.0, "fr": 1.0, "fa": 1.0, "gira": 0.6, "forca": 1.1}, {"esc": [[a + k, r * 0.4], [a + 8 + k, r * (1.0 - 0.2 * k)], [a + 16 + k, r * (1.1 - 0.2 * k)]], "inicio": [[a, 0.2 * k], [a + 18, 0.2 * k + 1.5]], "alfa": [[a + k, 1], [a + 9, 0.8], [a + 16 + k, 0]]})
			fumo(S, "neve", int(16 * n), a, 20, r * 0.5, 3.0, {"opaco": 0.25})
		"breu": bola(S, "breu", a, 14, p + V(0, 0.8 * g, 0), r * 0.55, {"preto": 0.9, "borda": 2.4, "fb": 1.4}); fumo(S, "fumo_b", int(26 * n), a, 28, r * 0.6, 1.8, {"opaco": 0.7, "grav": 0.8}); cacos(S, "violeta", int(36 * n), a, 17, p + V(0, 0.7, 0), 0.5, 7.0 * g)
		"ouro": facho(S, "ouro", a, 17, p, r * 0.32, 5.0 * sqrt(g)); facho(S, "prata", a, 12, p, r * 0.14, 6.5 * sqrt(g), {"forca": 0.7}); raia(S, "ouro", a, 11, p + V(0, 0.9, 0), r * 0.9, {"baixo": 0.4}); S.p(int(46 * n), 0, "ouro", a, a + 32, {"pos": p, "forma": 1, "area": V(r * 0.7, 0.3, r * 0.7), "vel": 2.6, "abre": 0.2, "vida": 26, "atraso": 6, "tam": 0.10, "tam2": 0.04, "forca": 1.4})
		"peste": gotas(S, "peste", int(46 * n), a, 20, p, r * 0.35, 5.5 * g); fumo(S, "gas", int(26 * n), a, 32, r * 0.6, 1.6, {"opaco": 0.55, "grav": 0.7}); S.p(int(30 * n), 0, "peste", a + 2, a + 36, {"pos": p + V(0, 0.2, 0), "forma": 1, "area": V(r * 0.7, 0.2, r * 0.7), "vel": 1.6, "vida": 18, "atraso": 14, "tam": 0.13, "tam2": 0.2, "forca": 1.1})
		"orla": bola(S, "orla", a, 13, p + V(0, 0.8 * g, 0), r * 0.5, {"borda": 2.4, "fb": 1.3}); S.p(int(44 * n), 7, "orla", a, a + 22, {"pos": p + V(0, 0.7, 0), "area": Vector3.ONE * 0.6, "radial": 1.0, "vel": 6.0 * g, "freio": 1.8, "vida": 20, "tam": 0.12, "tam2": 0.05, "forca": 1.1, "opaco": 0.4}); cacos(S, "violeta", int(26 * n), a, 17, p + V(0, 0.7, 0), 0.5, 6.0 * g)
		_:
			for k in 3: S.raio("prata", a + k, a + 7 + k, p + V(sin(k * 2.1) * r * 0.7, 0.4 + 0.5 * k, cos(k * 2.1) * r * 0.7), p - V(sin(k * 2.1) * r * 0.7, -1.2 + 0.4 * k, cos(k * 2.1) * r * 0.7), 0.03, {"ritmo": 0.0, "forca": 1.3}, {"alfa": [[a + k, 1], [a + 7 + k, 0]]})
			raia(S, "prata", a, 9, p + V(0, 0.8, 0), r * 0.6)

# ================================================================ em volta e no ponto mirado
static func d_estouro(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	aro(S, t[1], a, 17, r); if r > 2.4: aro(S, t[0], a + 3, 20, r * 0.8, {"larg": 0.24, "forca": 0.7})
	halo(S, t[0], a, 11, V(0, 0.7, 0), r * 0.9, 0.6); fag(S, t[1], int(26 + r * 12), a, 17, V(0, 0.6, 0), 0.4, 5.0 + r * 1.6); miolo(S, t, r, a); luz(S, t, a, 16, r)
static func d_giro(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	for k in 2: Supremas._corte(S, a + k * 4.0, 13, V(0, 0.8 + 0.25 * k, 0), V(0.09 - 0.18 * k, k * 2.0, 0.07), r / 0.88, 0.2 - 0.04 * k, {"pal": t[0] if k == 0 else t[1], "arco": 0.88, "g0": 0.5 * k, "volta": 1.5, "fio": 1.5, "f": 1.35, "tubo": 0.02})
	S.p(int(50 + r * 12), 1, t[1], a, a + 22, {"pos": V(0, 0.7, 0), "forma": 2, "area": V(r * 0.85, 0.5, r * 0.85), "orbita": 0.8, "radial": 0.6, "vel": 1.2, "vida": 16, "atraso": 6, "tam": 0.055, "tam2": 0.02, "estica": 0.05, "forca": 1.7}); fumo(S, t[2], 22, a + 2, 22, r * 0.8, 2.4, {"opaco": 0.3}); aro(S, t[1], a + 5, 16, r, {"forca": 0.7, "larg": 0.10}, 0.5); luz(S, t, a, 18, r, 3.0)
	match String(t[0]):
		"rubro": linguas(S, "brasa", 40, a, a + 26, V(0, 0.2, 0), r * 0.9, 0.6, {"forma": 2, "area": V(r * 0.85, 0.2, r * 0.85)})
		"breu": fumo(S, "fumo_b", 22, a, 26, r * 0.6, 1.2, {"opaco": 0.65})
		"vento": facho(S, "vento", a, 16, V(0, 0, 0), r * 0.55, 2.6, {"forca": 0.4, "risca": 1.0})
static func d_laminas(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## meias-luas em pé que correm para fora
	for k in 6: Supremas._petala(S, a, a + 17, V(0, 0.05, 0), k * TAU / 6.0 + 0.2, 0.3, r * 0.86, clampf(r * 0.42, 1.0, 2.3), t[1] if t[0] != "aco" else "prata")
	aro(S, t[1], a, 17, r); halo(S, t[0], a, 9, V(0, 0.9, 0), r * 0.8, 0.8); raia(S, t[1], a, 8, V(0, 1.0, 0), r * 0.5); fag(S, t[1], 60, a, 16, V(0, 0.6, 0), 0.5, 6.0 + r * 1.2); piso(S, t[0], a, a + 22, r * 0.9, 0.5); fumo(S, t[2], 20, a, 22, r * 0.5, 3.0); luz(S, t, a, 16, r)
static func d_suga(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## tudo corre para o meio e estoura
	var m := a + 11
	for k in 3: S.c("anel", "chao", [t[0], t[1], "prata"][k], a, m + 2, {"pos": V(0, 0.12 + 0.10 * k, 0), "rot": V(0.02 * k, k * 1.7, 0), "raio": [0.62, 0.50, 0.82][k], "larg": [0.28, 0.22, 0.10][k], "assim": 1.2, "fa": 2.0, "fr": 1.5, "espiral": -1.3, "gira": 0.9 + 0.2 * k, "turb": 0.05, "fibra": 1.0, "forca": [1.0, 0.8, 0.6][k]}, {"esc": [[a, r * 1.15], [a + 4, r * 1.0], [m + 2, r * 0.12]], "alfa": [[a, 0], [a + 2, 1], [m, 1], [m + 2, 0]]})
	S.p(int(40 + r * 14), 1, t[1], a, m + 3, {"pos": V(0, 0.5, 0), "forma": 2, "area": V(r, 0.7, r), "orbita": 0.5, "suga": 7.0, "vel": 0.2, "vida": 13, "atraso": 3, "tam": 0.06, "tam2": 0.03, "estica": 0.05, "forca": 1.5})
	S.c("esfera", "bola", t[1] if t[0] != "aco" else "azulado", a, m, {"pos": V(0, 1.0, 0), "borda": 2.6, "fb": 1.6, "filete": 0.15, "teia": 0.12, "rep": Vector2(6, 3), "preto": 1.0 if t[0] in ["breu", "orla", "anil"] else 0.3, "forca": 1.1, "opaco": 0.5, "ord": 1.5}, {"esc": [[a, 0.1], [a + 5, r * 0.17], [m - 1, r * 0.20], [m, 0.1]]})
	aro(S, t[1], m, 16, r * 0.75); halo(S, t[0], m, 9, V(0, 0.9, 0), r * 0.7, 0.9); raia(S, t[1], m, 9, V(0, 1.0, 0), r * 0.7, {"baixo": 0.4}); fag(S, t[1], 60, m, 16, V(0, 0.8, 0), 0.4, 9.0); cacos(S, t[3], 34, m, 16, V(0, 0.8, 0), 0.4, 7.0); luz(S, t, a, 30, r, 3.5)
static func d_correntes(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## correntes de ferro que voltam trazendo todos
	for k in 7:
		var an := k * TAU / 7.0; var d := V(sin(an), 0, cos(an)); S.corrente(a, a + 14, V(0, 0, 0), d * r * 0.95, 0.3, {"esc": [[a, 0.5], [a + 3, 1.0], [a + 6, 0.95], [a + 13, 0.12]], "pos": [[a, V(0, 0.9, 0)]]}); S.raio(t[0], a, a + 13, V(0, 0.9, 0), d * r * 0.95, 0.035, {"ritmo": 0.0, "forca": 1.0}, {"esc": [[a, 0.5], [a + 3, 1.0], [a + 6, 0.95], [a + 13, 0.12]], "alfa": [[a, 1], [a + 8, 0.7], [a + 13, 0]]})
	aro(S, t[1], a, 14, r); piso(S, t[0], a, a + 20, r, 0.5, {"gira": 0.9}); S.p(60, 1, t[1], a + 2, a + 16, {"pos": V(0, 0.5, 0), "forma": 2, "area": V(r, 0.6, r), "suga": 7.0, "vel": 0.2, "vida": 13, "tam": 0.06, "tam2": 0.03, "estica": 0.05, "forca": 1.5}); fumo(S, t[2], 18, a, 22, r * 0.7, 0.8, {"suga": 1.5}); raia(S, t[1], a + 12, 9, V(0, 1.0, 0), 1.8); halo(S, t[0], a + 11, 10, V(0, 0.9, 0), 1.8, 0.7); luz(S, t, a, 22, r, 3.0)
static func d_pilares(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## selo no chão e uma coroa de colunas de luz
	selo(S, t[0], a, a + 40, r, "arcano", 1.0); aro(S, t[1], a, 18, r)
	for k in 8: var an := k * TAU / 8.0; Supremas._pilar(S, a + k * 0.8, a + 20 + k * 0.8, V(sin(an), 0, cos(an)) * r * 0.78, 0.26, 3.4, t[1], 0.4, 0.8)
	miolo(S, t, r, a + 1); halo(S, t[0], a, 14, V(0, 1.0, 0), r * 0.8, 0.5); fag(S, t[1], 60, a, 18, V(0, 0.5, 0), r * 0.5, 5.0, {"radial": 0.2, "grav": 1.0}); luz(S, t, a, 26, r)
static func d_sol(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## disco solar: ondas douradas e raios baixos
	for k in 3: aro(S, [t[0], "brasa" if t[0] == "ouro" else t[1], t[1]][k], a + k * 4, 17, r * (1.0 - 0.12 * k), {"pos": V(0, 0.09 + 0.05 * k, 0), "larg": 0.2 - 0.05 * k, "forca": 1.15})
	raia(S, t[0], a, 20, V(0, 0.9, 0), r * 1.15, {"qtd": 9.0, "fino": 4.0, "baixo": 0.35}); bola(S, t[0], a, 15, V(0, 1.1, 0), r * 0.4, {"forca": 0.9}); halo(S, t[0], a, 18, V(0, 1.0, 0), r * 1.0, 0.8); piso(S, t[0], a, a + 30, r, 0.7, {"espiral": 0.0, "gira": 0.2, "fa": 4.0})
	for k in 6: Supremas._petala(S, a + 2, a + 19, V(0, 0.05, 0), k * TAU / 6.0, 0.4, r * 0.8, r * 0.34, t[0])
	fag(S, t[0], 90, a, 20, V(0, 0.7, 0), 0.5, 5.0 + r * 1.6); luz(S, t, a, 26, r, 5.0)
static func d_cristais(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## coroas de cristal que brotam do meio para fora
	var i := 0
	for q in [[0.18, 4, 1.25], [0.52, 7, 0.95], [0.86, 10, 0.75]]:
		var n: int = q[1] if r > 3.4 else maxi(3, int(q[1] * 0.7)); var e: float = float(q[2]) * clampf(r / 3.6, 0.65, 1.7); var ini := a + floorf(float(q[0]) * 7.0)
		for k in n: i += 1; var an: float = k * TAU / n + float(q[0]) * 3.0; var d := V(sin(an), 0, cos(an)); var inc := 0.25 + 0.5 * float(q[0]); cristal(S, t[0] if i % 3 else "prata", ini, a + 28 + i % 6, d * r * float(q[0]) - V(0, 0.05, 0), e * (0.8 + 0.4 * fmod(i * 0.618, 1.0)), V(d.z * inc, i * 1.3, -d.x * inc))
	aro(S, t[1], a, 18, r, {"filete": 0.3}); piso(S, t[0], a, a + 38, r, 0.45, {"gira": 0.06, "espiral": 0.2}); fumo(S, t[2], int(18 + r * 5), a, 28, r * 0.6, 2.6, {"opaco": 0.4}); cacos(S, t[3], 40, a, 18, V(0, 0.6, 0), 0.6, 5.0 + r); cacos(S, t[3], 36, a + 26, 14, V(0, 0.6, 0), r * 0.6, 3.0); halo(S, t[0], a, 12, V(0, 0.8, 0), r * 0.8, 0.5); luz(S, t, a, 24, r)
static func d_raizes(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## raízes serpenteiam, sobem e agarram
	raizes(S, t[0], a, a + 40, r * 1.05, 10); for k in 6: var an := k * TAU / 6.0 + 0.5; S.c("tubo", mao(k), t[0], a + 2, a + 38, {"pos": V(sin(an), 0, cos(an)) * r * 0.55, "rot": V(0, an + PI, 0), "esc": clampf(r * 0.42, 0.9, 2.2), "modo": 0, "compr": 1.4, "opaco": 1.0, "forca": 0.9, "afina": 0.8}, {"fim": [[a + 2, 0.05], [a + 9, 1.0]], "ini": [[a, -0.1], [a + 29, -0.1], [a + 38, 1.0]], "acesa": [[a, 0.8], [a + 12, 0.25], [a + 38, 0.1]], "pulso": [[a + 6, -0.2], [a + 18, 1.2]]})
	selo(S, t[1], a, a + 38, r * 0.9, "arcano", 0.55); aro(S, t[1], a, 17, r); cacos(S, t[3], 50, a, 28, V(0, 0.6, 0), r * 0.4, 4.0, {"grav": -2.0, "orbita": 0.2, "tam": 0.2}); fumo(S, "poeira", 18, a, 22, r * 0.6, 1.8); luz(S, t, a, 24, r, 2.6)
static func d_pedras(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## o chão levanta em lajes e racha
	for k in (12 if r > 3.6 else 7): var an := k * TAU / (12 if r > 3.6 else 7); var q := 0.72 if k % 2 == 0 or r < 3.6 else 0.42; solido(S, "placa", "terra", a + (3 if q > 0.5 else 1), a + 30 + k % 5, V(sin(an), 0, cos(an)) * r * q - V(0, 0.08, 0), clampf(r * 0.27, 0.6, 1.8) * (0.8 + 0.4 * fmod(k * 0.618, 1.0)), V(0.25, an + PI, 0.1 * sin(k * 3.0)), 0.35)
	aro(S, t[1], a, 15, r, {"forca": 1.2}); aro(S, "poeira", a + 2, 24, r * 1.1, {"larg": 0.34, "filete": 0.3, "opaco": 0.5, "forca": 0.7}); miolo(S, t if t[0] == "terra" else T.terra, r, a); if t[0] != "terra": miolo(S, t, r * 0.8, a)
	raia(S, t[1], a, 8, V(0, 0.5, 0), r * 0.6, {"baixo": 0.3}); fag(S, "terra", 50, a, 16, V(0, 0.3, 0), 0.5, 5.0 + r); luz(S, t, a, 14, r)
static func d_chamas(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## muralha de fogo que abre em volta
	for k in 2: S.c("coluna", "boca", t[k], a + k * 2, a + 20 + k * 3, {"pos": V(0, 0.02, 0), "chama": 1.0, "base": 0.6, "reps": 5.0, "sobe": 1.6, "opaco": 0.45, "forca": 1.5}, {"esc": [[a + k * 2, V(r * 0.25, 1.2, r * 0.25)], [a + 8, V(r * (0.95 - 0.3 * k), 1.6 + r * 0.12, r * (0.95 - 0.3 * k))], [a + 23, V(r * (1.05 - 0.3 * k), 0.8, r * (1.05 - 0.3 * k))]], "topo": [[a + k * 2, 0.6], [a + 6, 1.0], [a + 23, 0.3]], "alfa": [[a + k * 2, 1], [a + 12, 0.9], [a + 20 + k * 3, 0]]})
	aro(S, t[1], a, 17, r); piso(S, t[0], a, a + 34, r, 0.5); fag(S, t[0], int(50 + r * 12), a, 20, V(0, 0.6, 0), 0.6, 6.0 + r * 1.4); miolo(S, t, r * 0.85, a); halo(S, t[0], a, 12, V(0, 0.8, 0), r * 0.9, 0.5); luz(S, t, a, 22, r, 4.5)
static func d_descarga(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## raios saem do corpo em todas as direções
	for k in 10: var an := k * TAU / 10.0 + 0.15 * sin(k * 4.0); var i := a + (k * 3) % 5; S.raio([t[0], "prata", t[1]][k % 3], i, i + 10, V(0, 1.1, 0), V(sin(an) * r, 0.1, cos(an) * r), 0.07 if k % 3 == 0 else 0.045, {"torto": 0.14, "forca": 1.5}, {"alfa": [[i, 1], [i + 6, 1], [i + 10, 0]]})
	aro(S, t[1], a, 15, r); aro(S, t[0], a + 5, 17, r * 0.9, {"larg": 0.08}); miolo(S, t, r * 0.7, a + 3); halo(S, t[0], a, 12, V(0, 1.0, 0), r * 0.9, 0.8); raia(S, t[1], a, 9, V(0, 1.1, 0), r * 0.6); luz(S, t, a, 18, r, 5.0)
static func d_grito(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## ondas de voz: cúpulas que se abrem uma atrás da outra
	for k in 3: var i := a + k * 4.0; S.c("esfera", "meia", t[k % 2], i, i + 15, {"borda": 2.6, "fb": 1.1, "teia": 0.18, "filete": 0.35, "rep": Vector2(6, 1.5), "corre": Vector2(0.0, 0.4), "turb": 0.05, "forca": 1.0 - 0.15 * k}, {"esc": [[i, V(0.4, 0.4, 0.4)], [i + 15, V(r, r * 0.55, r)]], "alfa": [[i, 1], [i + 8, 0.8], [i + 15, 0]]}); aro(S, t[(k + 1) % 2], i, 15, r, {"filete": 0.0, "fa": 6.0, "fr": 0.4, "larg": 0.12, "gira": 0.0, "turb": 0.02, "pos": V(0, 0.08 + 0.04 * k, 0)}, 0.1)
	S.p(int(40 + r * 8), 1, t[1], a, a + 24, {"pos": V(0, 1.0, 0), "forma": 2, "area": V(0.6, 0.6, 0.6), "radial": 1.0, "vel": 7.0 + r * 1.4, "vida": 14, "atraso": 9, "tam": 0.06, "tam2": 0.03, "estica": 0.08, "forca": 1.4}); fumo(S, t[2], 24, a, 24, r * 0.4, 5.0, {"opaco": 0.35}); raia(S, t[1], a, 12, V(0, 1.4, 0), 1.8); halo(S, t[0], a, 12, V(0, 1.4, 0), 2.0, 0.6); luz(S, t, a, 22, r, 3.0)
static func d_mare(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## parede de água que corre para fora
	for k in 2: S.c("coluna", "boca", ["agua", "espuma"][k], a + k * 2, a + 24, {"chama": 0.7, "base": 0.8, "reps": 3.0 + k, "sobe": 0.9, "opaco": 0.7, "forca": 1.0}, {"esc": [[a, V(r * 0.2, 0.6, r * 0.2)], [a + 9, V(r * (0.9 - 0.12 * k), 2.0, r * (0.9 - 0.12 * k))], [a + 24, V(r * 1.08, 0.3, r * 1.08)]], "topo": [[a, 0.5], [a + 7, 1.0], [a + 24, 0.4]], "alfa": [[a, 1], [a + 14, 0.9], [a + 24, 0]]})
	piso(S, "agua", a, a + 36, r, 0.8, {"opaco": 0.9}); for k in 2: aro(S, "espuma", a + k * 4, 22, r * (1.0 - 0.2 * k), {"opaco": 0.4}); S.p(90, 6, "espuma", a + 1, a + 28, {"pos": V(0, 0.4, 0), "forma": 2, "area": V(r * 0.5, 0.4, r * 0.5), "radial": 0.7, "vel": 7.0, "abre": 0.4, "vida": 22, "atraso": 6, "tam": 0.35, "tam2": 0.6, "grav": -9.0, "forca": 0.7, "opaco": 0.9}); S.p(110, 0, "espuma", a, a + 28, {"pos": V(0, 0.3, 0), "forma": 2, "area": V(r * 0.5, 0.3, r * 0.5), "radial": 0.4, "vel": 7.0, "abre": 0.5, "vida": 24, "atraso": 6, "tam": 0.06, "tam2": 0.03, "grav": -12.0, "forca": 1.1}); luz(S, t, a, 26, r, 3.0)
static func d_flor(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## uma flor gigante abre no chão
	var pet := Supremo._petala_malha(); var i := 0
	for q in [[5, 0.10, 0.50], [7, 0.50, 0.72], [9, 1.05, 0.92]]:
		for k in q[0]: var g: float = k * TAU / float(q[0]) + float(q[1]); i += 1; var e: float = float(q[2]) * r * 0.62; S.c("esfera", pet, "flor" if q[0] < 9 else t[0], a, a + 38, {"pos": V(sin(g), 0.1, cos(g)) * 0.1, "borda": 2.0, "fb": 1.0, "filete": 0.16, "veu": 0.22, "rep": Vector2(0.8, 0.8), "turb": 0.0, "preto": 0.7, "forca": 0.95, "ord": 1.0}, {"rot": [[a, V(0.05, g, 0)], [a + 9 + i % 4, V(q[1] + 0.15, g, 0)]], "esc": [[a, 0.2], [a + 8, e], [a + 38, e * 1.08]], "alfa": [[a, 0], [a + 2, 1], [a + 28, 1], [a + 38, 0]], "come": [[a, 0.0], [a + 26, 0.0], [a + 38, 1.0]]})
	raizes(S, t[0], a, a + 34, r, 7); aro(S, t[1], a, 18, r); S.p(90, 5, "flor", a + 4, a + 42, {"pos": V(0, 0.6, 0), "forma": 1, "area": V(r * 0.7, 0.5, r * 0.7), "vel": 2.6, "abre": 0.7, "orbita": 0.12, "vida": 32, "atraso": 6, "tam": 0.15, "tam2": 0.08, "grav": -1.2, "forca": 1.0, "opaco": 0.8}); S.p(50, 0, "folha", a, a + 40, {"pos": V(0, 0.3, 0), "forma": 1, "area": V(r * 0.8, 0.3, r * 0.8), "vel": 2.0, "vida": 28, "atraso": 10, "tam": 0.1, "tam2": 0.04, "forca": 1.4}); halo(S, "flor", a, 16, V(0, 0.8, 0), r * 0.6, 0.5); luz(S, t, a, 30, r, 3.0)
static func d_mandibula(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## duas fileiras de presas se fecham
	var c := a + 5; var e := clampf(r * 0.30, 0.55, 1.7)
	for k in 9: 
		var an := k * TAU / 9.0; var d := V(sin(an), 0, cos(an))
		for q in 2: S.c("esfera", Pecas.efeito("espinho"), "prata" if t[0] in ["terra", "aco"] else t[1], a, a + 24, {"borda": 1.4, "fb": 0.8, "veu": 0.25, "filete": 0.2, "turb": 0.0, "preto": 0.8, "forca": 1.0, "ord": 0.5}, {"rot": [[a, V(d.z * 0.9, 0, -d.x * 0.9) + V(0, 0, PI * q)], [c, V(-d.z * 0.5, 0, d.x * 0.5) + V(0, 0, PI * q)]], "pos": [[a, d * r * 0.95 + V(0, -0.1 + q * (1.2 + e * 2.2), 0)], [c, d * r * 0.55 + V(0, 0.05 + q * (0.3 + e * 1.7), 0)], [a + 24, d * r * 0.55 + V(0, 0.05 + q * (0.3 + e * 1.7), 0)]], "esc": [[a, e * 0.6], [c, e], [a + 24, e]], "come": [[a, 0], [a + 13, 0], [a + 24, 1]]})
	aro(S, t[1], c, 16, r); raia(S, t[1], c - 1, 9, V(0, 0.8, 0), r * 0.7); miolo(S, t, r * 0.9, c); piso(S, t[0], a, a + 26, r * 0.9, 0.55); fag(S, t[1], 50, c, 16, V(0, 0.8, 0), 0.4, 6.0 + r); luz(S, t, a, 18, r)
static func d_nuvem(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## nuvem que se espalha e fica no ar
	for k in 2: S.p(int(36 + r * 6), 2, t[2] if k == 0 else t[0], a, a + 42, {"pos": V(0, 0.7, 0), "forma": 2, "area": V(r * 0.4, 0.8, r * 0.4), "radial": 1.0, "vel": r * (2.2 - 0.6 * k), "freio": 2.6, "vida": 38, "atraso": 5, "orbita": 0.06, "tam": 0.9, "tam2": 1.9, "forca": 0.7 if k == 0 else 0.45, "opaco": 0.55 if k == 0 else 0.2, "some": 0.3, "macio": 0.5})
	aro(S, t[1], a, 18, r, {"filete": 1.0}); piso(S, t[0], a, a + 40, r, 0.55); S.p(60, 0, t[1], a, a + 42, {"pos": V(0, 0.4, 0), "forma": 1, "area": V(r * 0.85, 0.8, r * 0.85), "vel": 0.9, "vida": 26, "atraso": 14, "tam": 0.10, "tam2": 0.04, "turbi": 0.3, "forca": 1.4}); cacos(S, t[3], 40, a, 18, V(0, 0.7, 0), 0.5, 4.0 + r); halo(S, t[0], a, 12, V(0, 0.8, 0), r * 0.7, 0.6); luz(S, t, a, 28, r, 2.6)

static func d_espada(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## lâmina de luz despenca e fica cravada
	var e := r * 0.72; selo(S, t[0], 0, a + 38, r, "arcano", 1.0); var alto := V(0, e * 2.35, 0)
	for k in 2: S.c("esfera", Pecas.efeito("lamina"), ["prata", t[0]][k], 0, a + 26, {"rot": V(PI, 0.7, 0), "borda": 1.6 + k, "fb": 0.7, "veu": 0.12, "filete": 0.25, "teia": 0.1, "turb": 0.0, "preto": 0.75 * (1 - k), "forca": 1.15, "ord": 0.5 + k * 0.1}, {"pos": [[0, alto + V(0, 5.0, 0)], [a, alto], [a + 26, alto]], "esc": [[0, e * (1.0 + 0.08 * k)], [a + 26, e * (1.0 + 0.08 * k)]], "come": [[0, 0], [a + 13, 0], [a + 26, 1]], "alfa": [[0, 0.4], [a * 0.5, 1], [a + 26, 1]]})
	S.raio(t[0], 0, a + 6, V(0, 9, 0), V(0, 0.2, 0), 0.045, {"ritmo": 0.0}, {"alfa": [[0, 0.3], [a, 1], [a + 6, 0]]}); aro(S, t[1], a, 18, r); aro(S, "prata", a + 2, 16, r * 0.8, {"larg": 0.08}); miolo(S, t, r, a); raia(S, "prata", a, 9, V(0, 0.6, 0), r * 0.8, {"baixo": 0.3}); S.p(16, 0, "poeira", a, a + 26, {"pedra": true, "forma": 1, "area": V(r * 0.4, 0.2, r * 0.4), "vel": 6.0, "abre": 0.6, "grav": -15.0, "vida": 25, "tam": 0.22}); fag(S, t[1], 80, a, 20, V(0, 0.4, 0), 0.4, 6.0 + r * 1.5); fumo(S, "poeira", 18, a, 24, r * 0.5, 3.4); halo(S, t[0], a, 13, V(0, 0.8, 0), r, 0.7); luz(S, t, a, 22, r, 6.0)
static func d_meteoro(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void:   ## rocha acesa cruza o céu e abre uma cratera
	var de := V(-6, 14, -4); var g := Node3D.new(); S._poe(g, 0, a + 1, {}, {"pos": [[0, de], [a, V(0, 0.4, 0)]]}); var e := r * 0.42; var el: String = h.get("el", "fogo")
	var i := MeshInstance3D.new(); i.mesh = Pecas.efeito("rochedo"); i.material_override = efe.mat_solido(el, 0.55); S._poe(i, 0, a + 1, {"pai": g, "esc": e * 1.5}, {"rot": [[0, V(0, 0, 0)], [a + 1, V(5, 3, 2)]]}); S.L[-1].m = null
	bola(S, t[0], 0, a + 1, V(0, 0, 0), 0.01, {"forca": 0.4, "borda": 2.6, "teia": 0.25, "opaco": 0.0}); S.L[-1].cur = {}; S.L[-1].n.reparent(g); S.L[-1].n.scale = Vector3.ONE * e * 1.25; S.L[-1].n.position = Vector3.ZERO
	S.c("halo", "pe", t[0], 0, a + 1, {"pai": g, "esc": e * 3.0, "duro": 2.0, "forca": 0.26}); var d := de.normalized()
	S.p(44, 3, t[0], 0, a + 2, {"pai": g, "pos": d * e * 1.1, "area": Vector3.ONE * e * 0.6, "dir": d, "vel": 13.0, "abre": 0.10, "vida": 10, "laco": true, "tam": 0.62 * e, "tam2": 0.2 * e, "forca": 0.62, "opaco": 0.4}); S.p(60, 1, t[0], 0, a + 2, {"pai": g, "area": Vector3.ONE * e, "dir": d, "vel": 15.0, "abre": 0.25, "vida": 10, "laco": true, "tam": 0.09, "tam2": 0.03, "estica": 0.05, "forca": 1.6})
	selo(S, t[0], 0, a + 4, r, "arcano", 0.8); S.c("anel", "chao", t[0], 0, a, {"pos": V(0, 0.08, 0), "raio": 0.8, "larg": 0.10, "turb": 0.05}, {"esc": [[0, r * 1.8], [a, r * 0.5]], "alfa": [[0, 0], [a, 1]]})
	aro(S, t[1], a, 19, r * 1.05); aro(S, t[0], a + 3, 22, r * 0.85, {"larg": 0.26, "forca": 0.8}); miolo(S, t, r * 0.9, a); S.p(30, 0, "terra", a, a + 32, {"pedra": true, "forma": 1, "area": V(r * 0.4, 0.3, r * 0.4), "vel": 9.0, "abre": 0.7, "grav": -16.0, "vida": 30, "tam": 0.32, "brasa": 0.9}); raia(S, t[1], a, 10, V(0, 1.0, 0), r * 1.1, {"baixo": 0.4}); fag(S, t[0], 110, a, 24, V(0, 0.8, 0), 0.6, 7.0 + r * 2.0); halo(S, t[0], a, 12, V(0, 1.0, 0), r * 0.9, 0.4); luz(S, t, a, 26, r, 4.5)
static func d_raio(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## relâmpago grosso do céu
	for k in 4: var i: float = a + [0, 0, 3, 6][k]; S.raio([t[0], "prata", t[1], "prata"][k], i, i + 8, V([-2.0, -2.0, 1.6, 0.8][k], 9.5, [-1.0, -1.0, 1.0, -1.6][k]), V(0, 0, 0), clampf(r * 0.035, 0.05, 0.12) * [1.7, 0.6, 0.6, 0.4][k], {"torto": 0.06, "semente": [2.0, 2.0, 9.0, 5.0][k], "ritmo": 9.0, "forca": 1.7}, {"alfa": [[i, 1], [i + 5, 1], [i + 8, 0]]})
	aro(S, t[1], a, 15, r); aro(S, t[0], a + 4, 16, r * 0.9, {"larg": 0.08}); miolo(S, t, r, a); if t[0] != "anil": miolo(S, T.raio, r * 0.8, a)
	halo(S, t[0], a, 10, V(0, 0.9, 0), r * 0.8, 0.5); raia(S, "prata", a, 8, V(0, 0.7, 0), r * 0.8); fag(S, t[1], 60, a, 16, V(0, 0.4, 0), 0.3, 7.0 + r); luz(S, t, a, 14, r, 7.0)
static func d_mancha(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## poça que espirra e ferve
	S.c("anel", "chao", t[2] if t[0] != "peste" else "peste", a, a + 40, {"pos": V(0, 0.05, 0), "raio": 0.35, "larg": 0.6, "assim": 1.8, "liso": 0.6, "cheio": 0.8, "turb": 0.22, "fa": 2.0, "gira": 0.08, "forca": 0.5, "opaco": 1.6}, {"esc": [[a, r * 0.3], [a + 4, r * 1.1], [a + 40, r * 1.15]], "alfa": [[a, 1], [a + 24, 0.9], [a + 40, 0]]}); miolo(S, t, r, a); gotas(S, t[0], 40, a, 20, V(0, 0.2, 0), r * 0.4, 5.0, {"radial": 0.5}); aro(S, t[1], a, 17, r); halo(S, t[0], a, 11, V(0, 0.6, 0), r * 0.8, 0.6); luz(S, t, a, 20, r, 2.6)
static func d_vulcao(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## jorro de lava que sobe do chão
	for k in 2: S.c("coluna", "funil", t[k], a, a + 22, {"chama": 1.0, "base": 0.8, "reps": 3.0, "sobe": 2.6, "opaco": 0.5, "forca": 1.6}, {"esc": [[a, V(r * 0.2, 1.0, r * 0.2)], [a + 5, V(r * (0.55 - 0.15 * k), 4.2 + k, r * (0.55 - 0.15 * k))], [a + 22, V(r * 0.5, 1.5, r * 0.5)]], "topo": [[a, 0.6], [a + 5, 1.0], [a + 22, 0.3]], "alfa": [[a, 1], [a + 13, 0.9], [a + 22, 0]]})
	S.p(34, 0, "terra", a, a + 34, {"pedra": true, "forma": 1, "area": V(r * 0.3, 0.2, r * 0.3), "vel": 10.0, "abre": 0.45, "grav": -16.0, "vida": 32, "atraso": 4, "tam": 0.3, "brasa": 1.0}); gotas(S, "rubro", 60, a, 26, V(0, 0.2, 0), r * 0.3, 9.0, {"abre": 0.4}); d_estouro(S, t, r, a, {}); piso(S, t[0], a, a + 38, r, 0.7)
static func d_flechaceu(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void:   ## projétil pesado que cai riscando o céu
	S.raio(t[0], a, a + 9, V(-3.5, 13, -3.5), V(0, 0, 0), 0.24, {"ritmo": 0.0, "forca": 1.4}, {"alfa": [[a, 1], [a + 3, 1], [a + 9, 0]]}); S.raio("prata", a, a + 7, V(-3.5, 13, -3.5), V(0, 0, 0), 0.09, {"ritmo": 0.0, "forca": 1.6}, {"alfa": [[a, 1], [a + 7, 0]]})
	if h.get("el", "") == "aco": bola(S, "aco", a, 22, V(0, 0.7, 0), r * 0.26, {"preto": 1.0, "borda": 2.0}); d_pedras(S, t, r, a, h)
	else: cristal(S, t[1], a, a + 26, V(0, 1.5, 0), 1.3, V(PI + 0.35, 0, -0.35)); (d_pedras if t[0] == "terra" else d_vulcao).call(S, t, r, a, h)
static func d_clarao(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## estrela que cega
	raia(S, "prata", a, 13, V(0, 1.2, 0), r * 1.5, {"qtd": 11.0, "fino": 7.0}); raia(S, t[0], a + 1, 16, V(0, 1.2, 0), r * 1.9, {"qtd": 5.0, "fino": 4.0}); halo(S, t[0], a, 15, V(0, 1.2, 0), r * 1.3, 1.1); aro(S, t[1], a, 17, r); aro(S, "prata", a + 2, 14, r, {"larg": 0.06, "pos": V(0, 1.2, 0)}); miolo(S, t, r, a); fag(S, t[1], 60, a, 18, V(0, 1.2, 0), 0.2, 8.0, {"grav": -2.0}); luz(S, t, a, 16, r, 7.0)
static func d_rede(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## malha de fios que cai e aperta
	var g := Node3D.new(); S._poe(g, a, a + 34, {}, {"pos": [[a, V(0, 1.6, 0)], [a + 4, V(0, 0.18, 0)]], "esc": [[a, 0.4], [a + 3, 1.15], [a + 7, 0.95], [a + 34, 0.9]]}); var al := [[a, 1], [a + 22, 0.9], [a + 34, 0]]
	for k in 8: var an := k * TAU / 8.0; S.raio(t[1], a, a + 34, V(0, 0.35, 0), V(sin(an) * r, 0, cos(an) * r), 0.035, {"pai": g, "torto": 0.03, "ritmo": 0.0, "forca": 1.2}, {"alfa": al})
	for k in 3: S.c("anel", "chao", t[k % 2], a, a + 34, {"pai": g, "pos": V(0, 0.28 - 0.1 * k, 0), "esc": r * (0.38 + 0.33 * k), "raio": 0.9, "larg": 0.05, "liso": 1.0, "cheio": 0.3, "fio": 1.0, "turb": 0.02, "forca": 1.1}, {"alfa": al})
	aro(S, t[1], a + 3, 16, r); piso(S, t[0], a, a + 32, r, 0.4); fumo(S, t[2], 18, a + 3, 22, r * 0.7, 1.8); fag(S, t[1], 40, a + 3, 14, V(0, 0.3, 0), r * 0.5, 4.0); luz(S, t, a, 20, r, 2.6)
static func d_jaula(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## caixa de luz fecha em volta
	var M := r * 0.72; S.c("moldura", "caixa", t[0], a, a + 26, {"linha": 0.03, "vidro": 0.10, "canto": 0.8, "cacos": 0.5}, {"pos": [[a, V(0, 0.1, 0)], [a + 4, V(0, 1.2, 0)]], "esc": [[a, V(2 * M, 0.1, 2 * M)], [a + 4, V(2 * M, 2.4, 2 * M)]], "alfa": [[a, 0.6], [a + 3, 1], [a + 18, 0.8], [a + 26, 0]], "progr": [[a, 0.0], [a + 4, 1.0]]})
	for k in 4: Supremas._pilar(S, a + k, a + 24, V([-M, M, M, -M][k], 0, [-M, -M, M, M][k]), 0.18, 2.6, t[1], 0.0, 0.7)
	selo(S, t[0], a, a + 34, r, "arcano", 0.9); miolo(S, t, r * 0.8, a + 4); aro(S, t[1], a, 17, r); Supremas._pixels(S, 40, a + 16, 18, V(0, 1.2, 0), 4.0, {"pal": t[0], "tam": 0.1}); luz(S, t, a, 26, r, 3.0)
static func d_guilhotina(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## lâmina larga despenca e parte o chão
	var c := a + 3; for k in 2: S.c("esfera", Pecas.efeito("lamina"), ["nanquim", t[1]][k], a, a + 24, {"rot": V(PI, PI * 0.25, 0), "borda": 1.4, "fb": 1.2, "veu": 0.2, "filete": 0.4, "turb": 0.0, "preto": 0.9 * (1 - k), "forca": 1.1, "ord": 0.5 + 0.1 * k}, {"pos": [[a, V(0, 8.5, 0)], [c, V(0, 3.0, 0)], [a + 24, V(0, 2.9, 0)]], "esc": [[a, V(r * 0.95, 1.1, 1.0) * (1.0 + 0.05 * k)]], "come": [[a, 0], [a + 12, 0], [a + 24, 1]]})
	for k in 2: S.parede("coluna", [t[0], t[1]][k], c, c + 20, V(-r, 0, r) * 0.72 + V(k, 0, k) * 0.1, V(r, 0, -r) * 0.72 + V(k, 0, k) * 0.1, 2.2 - 0.5 * k, {"chama": 1.0, "reps": 3.0, "sobe": 2.0, "pontas": 1.0, "opaco": 0.4, "forca": 1.4}, {"topo": [[c, 0.2], [c + 4, 1.0], [c + 20, 0.3]], "alfa": [[c, 1], [c + 11, 0.8], [c + 20, 0]]})
	aro(S, t[1], c, 17, r); miolo(S, t, r, c); Supremas._petala(S, c, c + 15, V(0, 0, 0), PI * 0.75, 0.4, r * 0.8, r * 0.4, t[1]); Supremas._petala(S, c, c + 15, V(0, 0, 0), -PI * 0.25, 0.4, r * 0.8, r * 0.4, t[1]); raia(S, t[1], c, 9, V(0, 0.6, 0), r, {"baixo": 0.3}); fag(S, t[1], 70, c, 18, V(0, 0.4, 0), 0.5, 7.0 + r); luz(S, t, c, 18, r, 5.0)
static func d_gaviao(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## asas de vento mergulham
	Estudo._emblema(S, "asas", t[1], a, a + 20, {"pos": [[a, V(0, 6.0, -2.0)], [a + 4, V(0, 1.0, 0)], [a + 20, V(0, 2.4, 0)]], "esc": [[a, r * 0.35], [a + 4, r * 0.75], [a + 20, r * 0.95]], "alfa": [[a, 0.4], [a + 3, 1], [a + 11, 1], [a + 20, 0]], "come": [[a + 8, 0.0], [a + 20, 1.0]]}, {"forca": 1.4})
	S.raio(t[0], a, a + 9, V(0, 8, -3), V(0, 0.4, 0), 0.10, {"ritmo": 0.0}, {"alfa": [[a, 1], [a + 4, 1], [a + 9, 0]]})
	d_laminas(S, t, r, a + 3, {}); miolo(S, t, r, a + 3)
static func asa(S: Supremo, t: Array, a: float, b: float, g: Node3D, s: float, e: float, bate: Array) -> void:
	S.c("esfera", Pecas.efeito("asa"), t[0], a, b, {"pai": g, "pos": V(0, -e * 1.0, 0), "borda": 0.6, "fb": 0.5, "veu": 0.5, "filete": 0.9, "teia": 0.2, "rep": Vector2(2, 2), "corre": Vector2(0.3, 0.6), "turb": 0.05, "forca": 1.1, "opaco": 0.5, "esc": V(s * e, e, e)}, {"rot": bate.map(func(x): return [x[0], V(0.4, 0, float(x[1]) * s)])})
static func d_garras_v(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## rasgos no chão em volta de quem caiu
	for k in 3: Supremas._corte(S, a + k * 2.0, 13, V(0, 0.5 + 0.35 * k, 0), V(0.35 - 0.3 * k, k * 2.1, 0.3 * (k - 1)), r / 0.88, 0.16, {"pal": t[k % 2], "arco": 0.6, "g0": 0.3 * k, "volta": 0.8, "fio": 1.4, "f": 1.5, "tubo": 0.02})
	aro(S, t[1], a, 16, r); miolo(S, t, r, a); halo(S, t[0], a, 10, V(0, 0.8, 0), r * 0.7, 0.6); fag(S, t[1], 50, a, 15, V(0, 0.6, 0), 0.4, 6.0 + r); luz(S, t, a, 16, r, 3.5)

# ================================================================ golpes à frente (r é o alcance)
static func _fim(S: Supremo, t: Array, e: float, a: float, f := 1.0) -> void:   ## o que salta de um golpe
	var p := V(0, 0.9, e * 0.62); fag(S, t[1], int(34 * f), a + 1, 12, p, e * 0.25, 6.0 + e, {"tam": 0.05}); if e > 3.2: luz(S, t, a, 12, e * 0.7, 3.0, p)
	match String(t[0]):
		"aco": fumo(S, "cinza", 8, a + 1, 15, e * 0.3, 1.5, {"pos": V(0, 0.4, e * 0.55), "opaco": 0.25})
		"rubro": linguas(S, "brasa", int(22 * f), a, a + 22, V(0, 0.3, e * 0.6), e * 0.4, 0.5)
		"sangue", "peste": gotas(S, t[0], int(30 * f), a, 16, V(0, 0.8, e * 0.55), e * 0.3, 4.0, {"tam": 0.22})
		"terra": S.p(int(14 * f), 0, "terra", a, a + 22, {"pos": V(0, 0.2, e * 0.7), "pedra": true, "forma": 1, "area": V(0.6, 0.2, 0.6), "vel": 6.0, "abre": 0.6, "grav": -15.0, "vida": 20, "tam": 0.2, "brasa": 0.5}); fumo(S, "poeira", 12, a, 20, e * 0.3, 2.4, {"pos": V(0, 0.3, e * 0.65)})
		"breu": fumo(S, "fumo_b", int(14 * f), a, 20, e * 0.35, 1.6, {"pos": V(0, 0.6, e * 0.5), "opaco": 0.6})
		_: cacos(S, t[3], int(26 * f), a, 15, p, e * 0.25, 5.0)
static func d_corte(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:
	_arco(S, t[0], a, 12, e, 0.10, 0.95, 1.0, 0.26, 0.46); _arco(S, t[1], a + 2, 11, e * 0.8, -0.06, 1.1, 1.0, 0.14, 0.40); _fim(S, t, e, a)
static func d_cruz(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:   ## dois cortes cruzados
	_arco(S, t[0], a, 10, e, 0.5, 1.0, 1.0, 0.22, 0.42); _arco(S, t[1], a + 4, 11, e, 0.5, 1.0, -1.0, 0.22, 0.42); raia(S, "prata", a + 5, 7, V(0, 1.0, e * 0.6), e * 0.35); _fim(S, t, e, a + 3)
static func d_garras(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:   ## três rasgos lado a lado
	for k in 3: _arco(S, t[k % 2], a + k * 0.7, 11, e * (0.78 + 0.13 * k), 0.35, 0.65 + 0.35 * k, 1.0, 0.11, 0.4)
	_fim(S, t, e, a, 1.4)
static func d_pesado(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:   ## de cima para baixo, abrindo o chão
	Supremas._corte(S, a, 13, V(0, 0.7, 0), V(0, 0, PI / 2), e / 0.92, 0.26, {"pal": t[0], "arco": 0.34, "g0": 0.36, "volta": 0.14, "fio": 1.5, "f": 1.6, "tubo": 0.02}); var c := a + 2
	for k in 2: S.parede("coluna", t[k], c, c + 16, V(0.06 * k, 0, e * 0.3), V(0.06 * k, 0, e * 1.02), 1.1 + e * 0.1, {"chama": 1.0, "reps": 1.6, "sobe": 1.8, "pontas": 1.0, "opaco": 0.35, "forca": 1.4}, {"topo": [[c, 0.2], [c + 3, 1.0], [c + 16, 0.3]], "alfa": [[c, 1], [c + 8, 0.8], [c + 16, 0]]})
	raia(S, t[1], c, 7, V(0, 0.4, e * 0.8), e * 0.4, {"baixo": 0.4}); aro(S, t[1], c, 13, e * 0.4, {"pos": V(0, 0.09, e * 0.75)}); _fim(S, t, e, c, 1.3)
static func d_onda_f(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:   ## meia-lua que sai do golpe e corre para a frente
	for k in 3: Supremas._petala(S, a + 2, a + 17, V(0, 0, 0), (k - 1) * 0.5, 0.8, e * 0.95, e * 0.30, t[1] if t[0] != "aco" else "prata")
	S.c("anel", "chao", t[0], a + 1, a + 18, {"pos": V(0, 0.1, 0), "raio": 0.8, "larg": 0.2, "arco": 0.4, "inicio": 0.55, "fa": 3.0, "turb": 0.05, "forca": 1.1}, {"esc": [[a + 1, e * 0.4], [a + 8, e * 1.1], [a + 18, e * 1.2]], "alfa": [[a + 1, 1], [a + 9, 0.8], [a + 18, 0]]})
static func _anel_f(S: Supremo, pal: String, a: float, d: float, z0: float, z1: float, r: float, alt := 1.0) -> void:   ## aro em pé que voa para a frente
	S.c("anel", "chao", pal, a, a + d, {"rot": V(PI / 2, 0, 0), "raio": 0.8, "larg": 0.12, "filete": 0.3, "fa": 2.0, "turb": 0.05, "forca": 1.2}, {"pos": [[a, V(0, alt, z0)], [a + d, V(0, alt, z1)]], "esc": [[a, r * 0.3], [a + d, r]], "alfa": [[a, 1], [a + d * 0.5, 0.9], [a + d, 0]]})
static func _lancada(S: Supremo, t: Array, e: float, a: float, an: float) -> void:
	var d := V(sin(an), 0, cos(an)); S.raio(t[0], a, a + 11, V(0, 1.0, 0) + d * 0.5, V(0, 1.0, 0) + d * e, 0.16, {"ritmo": 0.0, "forca": 1.5}, {"alfa": [[a, 1], [a + 4, 1], [a + 11, 0]], "cresce": [[a, 0.5], [a + 2, 1.0]]}); S.raio("prata", a, a + 8, V(0, 1.0, 0) + d * 0.5, V(0, 1.0, 0) + d * e, 0.06, {"ritmo": 0.0, "forca": 1.7}, {"alfa": [[a, 1], [a + 8, 0]], "cresce": [[a, 0.5], [a + 2, 1.0]]})
static func d_estoca(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:   ## furo reto com aros de ar
	_lancada(S, t, e, a, 0.0); for k in 3: _anel_f(S, t[1 - k % 2], a + k * 1.5, 10, e * (0.25 + 0.2 * k), e * (0.6 + 0.2 * k), 0.75 - 0.13 * k)
	S.p(40, 1, t[1], a, a + 14, {"pos": V(0, 1.0, e * 0.4), "forma": 6, "area": V(0.25, 0.25, e * 0.35), "dir": V(0, 0, 1), "vel": e * 2.6, "abre": 0.06, "vida": 10, "atraso": 3, "tam": 0.05, "tam2": 0.02, "estica": 0.08, "forca": 1.6}); raia(S, "prata", a + 2, 8, V(0, 1.0, e * 0.95), 0.9 + e * 0.1); halo(S, t[0], a + 1, 9, V(0, 1.0, e * 0.9), 1.0, 0.7); _fim(S, t, e * 1.3, a + 2, 0.7)
static func d_estoca3(S: Supremo, t: Array, e: float, a: float, h: Dictionary) -> void:   ## tridente
	for k in 3: _lancada(S, t, e, a + absf(k - 1), (k - 1) * 0.32)
	for k in 3: var an := (k - 1) * 0.32; raia(S, "prata", a + 2, 8, V(sin(an) * e, 1.0, cos(an) * e), 1.2)
	d_cone(S, t, e, a + 1, h)
static func d_soco(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:   ## punho de ar
	for q in 2: var i := a + q * 4.0; var x := 0.22 - 0.44 * q; for k in 2: _anel_f(S, t[k], i + k, 9, e * 0.45, e * (0.95 + 0.2 * k), 1.0 - 0.3 * k)
	for q in 2: var i := a + q * 4.0; var p := V(0.22 - 0.44 * q, 1.05 + 0.15 * q, e * 0.72); raia(S, "prata", i, 7, p, 1.1 + e * 0.1, {"qtd": 9.0}); halo(S, t[0], i, 8, p, 1.1, 0.9)
	S.p(44, 1, t[1], a, a + 15, {"pos": V(0, 1.0, e * 0.5), "area": Vector3.ONE * 0.35, "dir": V(0, 0, 1), "vel": e * 3.0, "abre": 0.35, "vida": 10, "atraso": 5, "tam": 0.055, "tam2": 0.02, "estica": 0.07, "forca": 1.6}); aro(S, t[1], a + 1, 13, e * 0.5, {"pos": V(0, 0.09, e * 0.6)}); _fim(S, t, e * 1.1, a + 2)
static func d_mordida(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:   ## boca de presas fecha à frente
	var c := a + 4; var m := V(0, 0.9, e * 0.6)
	for k in 7:
		var x := (k - 3) * 0.24 * e * 0.55; var z := -absf(k - 3) * 0.10 * e
		for q in 2: var s := 1.0 - 2.0 * q; S.c("esfera", Pecas.efeito("espinho"), t[1], a, a + 19, {"borda": 1.3, "fb": 0.8, "veu": 0.3, "filete": 0.2, "turb": 0.0, "preto": 0.8, "forca": 1.05}, {"pos": [[a, m + V(x, s * (1.0 + e * 0.12), z)], [c, m + V(x, s * 0.42, z)], [a + 19, m + V(x, s * 0.42, z)]], "rot": [[a, V(s * -0.7, 0, PI * (1 - q))], [c, V(0, 0, PI * (1 - q))]], "esc": [[a, 0.3], [c, 0.28 + e * 0.045]], "come": [[a, 0], [a + 10, 0], [a + 19, 1]]})
	for q in 2: _arco(S, t[0], a, 11, e * 0.95, 0.0, 1.8 - 1.6 * q, 1.0 - 2.0 * q, 0.2, 0.4)
	raia(S, t[1], c - 1, 8, m, e * 0.4); halo(S, t[0], c - 1, 9, m, e * 0.35, 0.8); _fim(S, t, e, c, 1.6)
static func d_cone(S: Supremo, t: Array, e: float, a: float, h: Dictionary) -> void:   ## sopro
	var ang := deg_to_rad(float(h.get("ang", 35))); var ab := tan(ang * 0.7); var tipo: int = {"rubro": 3, "gelo": 2, "peste": 2, "breu": 2}.get(t[0], 5); var f := {"pos": V(0, 1.0, 0.5), "area": Vector3.ONE * 0.2, "dir": V(0, -0.03, 1), "abre": ab, "sorte": 0.35, "freio": 1.4}
	S.p(80, tipo, t[0] if tipo != 2 else t[2], a, a + 28, f.merged({"vel": e * 3.0, "vida": 15, "atraso": 9, "tam": 0.35, "tam2": 1.15 if tipo != 5 else 0.3, "forca": 1.15, "opaco": 0.5, "macio": 0.3})); S.p(60, 2, t[2], a + 1, a + 32, f.merged({"vel": e * 2.4, "vida": 20, "atraso": 8, "tam": 0.4, "tam2": 1.5, "forca": 0.7, "opaco": 0.45, "some": 0.3}))
	S.p(80, 1, t[1], a, a + 24, f.merged({"vel": e * 3.8, "vida": 13, "atraso": 9, "tam": 0.07, "tam2": 0.03, "estica": 0.05, "forca": 1.7})); S.p(40, 5, t[3], a, a + 24, f.merged({"vel": e * 3.2, "vida": 14, "atraso": 8, "tam": 0.2, "tam2": 0.08, "forca": 1.2, "opaco": 0.7}))
	var ar := ang / PI; S.c("anel", "chao", t[0], a, a + 26, {"pos": V(0, 0.07, 0), "raio": 0.6, "larg": 0.5, "arco": minf(ar * 1.15, 0.9), "inicio": 0.75 - ar * 0.6, "fa": 4.0, "fr": 1.5, "espiral": 0.0, "gira": 0.0, "turb": 0.06, "cheio": 0.2, "assim": 2.0, "forca": 0.8, "opaco": 0.3}, {"esc": [[a, e * 0.3], [a + 8, e * 1.05], [a + 26, e * 1.1]], "alfa": [[a, 1], [a + 14, 0.8], [a + 26, 0]]})
	halo(S, t[0], a, 16, V(0, 1.0, 0.8), 1.3, 0.8); raia(S, t[1], a, 9, V(0, 1.0, 0.7), 1.3); S.luz(t[4], a, a + 24, V(0, 1.4, e * 0.5), e, {"luz": [[a, 3.5], [a + 12, 3.0], [a + 24, 0]]})
	if t[0] == "gelo": for k in 7: var an := ((k % 3) - 1) * ang * 0.6; var q := 0.35 + 0.1 * k; cristal(S, "gelo", a + 2 + k, a + 26, V(sin(an), 0, cos(an)) * e * q, 0.4 + 0.06 * k, V(0.5, an, 0))

# ================================================================ deslocamento
static func _trilha(S: Supremo, t: Array, el: String, c: float, salto: bool) -> void:
	aro(S, t[1], 0, 14, 1.4); fumo(S, t[2], 14, 0, 20, 0.6, 2.4); fag(S, t[1], 26, 0, 13, V(0, 0.5, 0), 0.3, 6.0)
	if salto:
		facho(S, t[0], 0, 11, V(0, 0, 0), 0.7, 2.4, {"forca": 0.6}); _anel_f(S, t[1], 1, 10, 0.4, c * 0.4, 0.9, 1.4); S.p(40, 1, t[1], 1, 18, {"pos": V(0, 1.6, c * 0.4), "forma": 6, "area": V(0.3, 0.6, c * 0.35), "dir": V(0, 0.1, -1), "vel": 3.0, "vida": 12, "atraso": 5, "tam": 0.05, "tam2": 0.02, "estica": 0.1, "forca": 1.4}); return
	for k in 5: var x := (k - 2) * 0.24; S.raio([t[0], "prata", t[1]][k % 3], k * 0.7, 12 + k, V(x, 0.45 + 0.28 * ((k * 2) % 5), 0.1 * k), V(x * 0.7, 0.45 + 0.28 * ((k * 2) % 5), c), [0.05, 0.03, 0.10, 0.03, 0.05][k], {"torto": 0.05 if el == "raio" else 0.0, "ritmo": 12.0 if el == "raio" else 0.0, "forca": 1.4}, {"alfa": [[0, 1], [5, 1], [12 + k, 0]], "cresce": [[k * 0.7, 0.3], [5, 1.0]]})
	for k in 3: _anel_f(S, t[1 - k % 2], 1 + k * 2, 11, c * (0.1 + 0.25 * k), c * (0.22 + 0.27 * k), 1.0 - 0.15 * k)
	S.p(int(30 + c * 5), 1, t[1], 0, 22, {"pos": V(0, 0.8, c * 0.5), "forma": 6, "area": V(0.5, 0.7, c * 0.48), "dir": V(0, 0.15, -1), "vel": 3.4, "abre": 0.3, "vida": 14, "atraso": 6, "tam": 0.055, "tam2": 0.02, "estica": 0.09, "forca": 1.6}); fumo(S, t[2], int(10 + c * 2), 1, 24, 0.5, 0.8, {"pos": V(0, 0.3, c * 0.5), "forma": 6, "area": V(0.4, 0.2, c * 0.48), "opaco": 0.4})
	match el:
		"fogo", "sombra", "sangue": for k in 2: S.parede("coluna", t[k], 1 + k * 2, 28, V(0.2 - 0.4 * k, 0, 0.3), V(0.2 - 0.4 * k, 0, c), 1.0, {"chama": 1.0, "base": 0.6, "reps": c * 0.4, "sobe": 1.4, "pontas": 1.0, "opaco": 0.4, "forca": 1.3}, {"topo": [[1, 0.1], [6, 1.0], [28, 0.3]], "alfa": [[1, 0], [4, 1], [16, 0.8], [28, 0]]})
		"gelo": for k in int(c): cristal(S, "gelo", 1 + k * 0.8, 24 + k * 0.6, V(0.5 * (1 - 2 * (k % 2)), -0.05, 0.6 + k), 0.38, V(0, k * 1.7, -0.4 * (1 - 2 * (k % 2))))
		"terra": S.p(int(8 + c * 2), 0, "terra", 1, 26, {"pos": V(0, 0.1, c * 0.5), "pedra": true, "forma": 6, "area": V(0.4, 0.1, c * 0.45), "vel": 4.0, "abre": 0.7, "grav": -13.0, "vida": 20, "atraso": 6, "tam": 0.2, "brasa": 0.4})
static func _some(S: Supremo, t: Array, saiu: bool) -> void:   ## quem pisca: dobra para dentro ao sair, abre ao chegar
	if saiu:
		S.c("esfera", "bola", t[0], 0, 9, {"pos": V(0, 1.0, 0), "borda": 2.2, "fb": 1.4, "filete": 0.3, "teia": 0.2, "preto": 0.8, "forca": 1.0}, {"esc": [[0, V(0.9, 1.3, 0.9)], [4, V(0.5, 1.5, 0.5)], [9, V(0.02, 2.2, 0.02)]]}); S.p(50, 1, t[1], 0, 14, {"pos": V(0, 1.0, 0), "forma": 2, "area": V(1.4, 1.4, 1.4), "suga": 8.0, "vel": 0.3, "vida": 11, "atraso": 2, "tam": 0.06, "tam2": 0.03, "estica": 0.05, "forca": 1.6}); S.c("anel", "chao", t[1], 0, 12, {"pos": V(0, 0.09, 0), "raio": 0.8, "larg": 0.2, "espiral": -1.2, "gira": 1.0, "forca": 1.0}, {"esc": [[0, 1.8], [12, 0.1]]})
	else:
		aro(S, t[1], 0, 15, 1.7); facho(S, t[0], 0, 13, V(0, 0, 0), 0.7, 3.4); _bate_base(S, t, V(0, 1.0, 0), 1.5); cacos(S, t[3], 30, 0, 16, V(0, 1.0, 0), 0.4, 5.0)
	fumo(S, t[2], 14, 0, 22, 0.5, 1.8, {"pos": V(0, 0.8, 0), "opaco": 0.5})
static func _bate_base(S: Supremo, t: Array, p: Vector3, f: float) -> void:
	raia(S, t[1], 0, 8, p, 0.8 * f, {"qtd": 7.0, "fino": 7.0}); halo(S, t[0], 0, 9, p, 0.8 * f, 0.8); fag(S, t[1], int(22 * f), 0, 11, p, 0.08, 6.5 * f, {"tam": 0.05})
static func _bate(S: Supremo, t: Array, el: String, f: float) -> void:
	_bate_base(S, t, Vector3.ZERO, f)
	if el in ["sangue", "veneno", "aco"]: S.p(16, 6, "sangue" if el == "aco" else t[0], 0, 16, {"area": Vector3.ONE * 0.12, "radial": 0.8, "vel": 3.4 * f, "vida": 14, "tam": 0.15 * f, "tam2": 0.05, "forca": 0.8, "opaco": 0.8, "grav": -8.0})
	else: S.p(14, 5, t[3], 0, 16, {"area": Vector3.ONE * 0.12, "radial": 1.0, "vel": 4.0 * f, "vida": 13, "tam": 0.13 * f, "tam2": 0.05, "forca": 1.1, "opaco": 0.7, "grav": -7.0})

# ================================================================ o que dura alguns segundos (D: quadros até acabar)
static func _fica(D: float) -> Array: return [[0, 0], [5, 1], [D - 6, 1], [D + 10, 0]]
static func _chao_z(S: Supremo, t: Array, r: float, D: float, f := 0.55) -> void:
	S.c("anel", "chao", t[0], 0, D + 10, {"pos": V(0, 0.06, 0), "raio": 0.45, "larg": 0.42, "assim": 1.3, "fa": 2.0, "fr": 1.4, "espiral": -0.8, "gira": 0.16, "turb": 0.10, "fibra": 0.9, "cheio": 0.2, "opaco": 0.4, "forca": f, "ord": -1.0}, {"esc": [[0, r * 0.4], [6, r * 1.06]], "alfa": _fica(D)}); S.c("anel", "chao", t[1], 0, D + 10, {"pos": V(0, 0.10, 0), "raio": 0.86, "larg": 0.07, "fa": 3.0, "filete": 0.7, "gira": 0.12, "turb": 0.05, "forca": 0.95}, {"esc": [[0, r * 0.3], [6, r * 1.14]], "alfa": _fica(D)}); aro(S, t[1], 0, 16, r); S.luz(t[4], 0, D + 10, V(0, 1.8, 0), r * 1.3 + 3, {"luz": [[0, 4.0], [10, 2.0], [D, 1.8], [D + 10, 0]]})
static func d_z_chamas(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:
	_chao_z(S, t, r, D); for k in 2: S.p(int(26 + r * 8), 3, t[k], 0, D + 10, {"pos": V(0, 0.1, 0), "forma": 1, "area": V(r * 0.9, 0.1, r * 0.9), "vel": 1.6, "abre": 0.15, "grav": 1.6, "vida": 18, "laco": true, "tam": 0.85 - 0.25 * k, "tam2": 0.25, "forca": 1.15, "opaco": 0.5}, {"alfa": _fica(D)})
	S.c("coluna", "tubo", t[0], 0, D + 10, {"chama": 1.0, "base": 0.6, "reps": 6.0, "sobe": 1.2, "opaco": 0.35, "forca": 1.2, "esc": V(r * 0.96, 1.1, r * 0.96)}, {"topo": [[0, 0.1], [7, 0.9], [D, 0.8], [D + 10, 0.1]], "alfa": _fica(D)}); S.p(60, 1, t[0], 0, D + 10, {"pos": V(0, 0.3, 0), "forma": 1, "area": V(r * 0.9, 0.4, r * 0.9), "vel": 2.6, "turbi": 0.3, "vida": 24, "laco": true, "tam": 0.05, "tam2": 0.02, "estica": 0.03, "forca": 1.7}, {"alfa": _fica(D)}); S.p(18, 2, t[2], 0, D + 10, {"pos": V(0, 0.9, 0), "forma": 1, "area": V(r * 0.7, 0.4, r * 0.7), "vel": 1.4, "vida": 34, "laco": true, "tam": 0.8, "tam2": 1.7, "forca": 0.4, "opaco": 0.4, "some": 0.2}, {"alfa": _fica(D)})
static func d_z_neve(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## redemoinho de neve com cristais no chão
	_chao_z(S, t, r, D); for k in 3: S.c("anel", "chao", ["prata", t[0], t[1]][k], 0, D + 10, {"pos": V(0, 0.6 + 0.8 * k, 0), "rot": V(0.05 * k, 0, 0.06), "esc": r * (1.05 - 0.13 * k), "raio": 0.78, "larg": 0.18, "arco": 0.85, "filete": 0.0, "fr": 1.0, "fa": 1.0, "gira": 0.5, "forca": 0.7}, {"inicio": [[0, k * 0.3], [D + 10, k * 0.3 + D / 30.0 * 1.1]], "alfa": _fica(D)})
	S.p(120, 0, "prata", 0, D + 10, {"pos": V(0, 1.6, 0), "forma": 2, "area": V(r * 0.75, 2.8, r * 0.75), "orbita": 0.7, "vel": 0.8, "dir": V(0, -1, 0), "vida": 26, "laco": true, "tam": 0.07, "tam2": 0.05, "forca": 1.2}, {"alfa": _fica(D)}); S.p(26, 2, t[2], 0, D + 10, {"pos": V(0, 0.8, 0), "forma": 2, "area": V(r * 0.7, 1.2, r * 0.7), "orbita": 0.35, "vel": 0.3, "vida": 30, "laco": true, "tam": 1.1, "tam2": 1.7, "forca": 0.6, "opaco": 0.28, "some": 0.3, "macio": 0.8}, {"alfa": _fica(D)})
	for k in 11: var an := k * 2.4; var i := 3.0 + k * (D - 34) / 11.0; cristal(S, t[0], i, minf(i + 32, D + 10), V(sin(an), 0, cos(an)) * r * sqrt((k + 0.5) / 11.0) * 0.9, 0.55 + 0.2 * (k % 3), V(0.2, k * 1.0, 0.15))
static func d_z_mar(S: Supremo, t: Array, r: float, D: float, h: Dictionary) -> void: d_z_neve(S, ["agua", "espuma", "neve", "gelo", t[4]], r, D, h); S.p(70, 6, "espuma", 0, D + 10, {"pos": V(0, 0.1, 0), "forma": 1, "area": V(r * 0.9, 0.1, r * 0.9), "vel": 5.0, "abre": 0.4, "grav": -11.0, "vida": 22, "laco": true, "tam": 0.3, "tam2": 0.5, "forca": 0.7, "opaco": 0.9}, {"alfa": _fica(D)})
static func d_z_raios(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## nuvem carregada e raios que não param
	_chao_z(S, t, r, D, 0.45); S.p(34, 2, "nevoa_v" if t[0] != "breu" else "fumo_b", 0, D + 10, {"pos": V(0, 5.2, 0), "forma": 1, "area": V(r * 0.95, 0.7, r * 0.95), "orbita": 0.08, "vel": 0.2, "vida": 40, "laco": true, "tam": 1.7, "tam2": 2.3, "forca": 0.5, "opaco": 0.35, "some": 0.4}, {"alfa": _fica(D)})
	var n := int(D / 6.0)
	for k in n:
		var an := k * 2.4; var i := 2.0 + k * (D - 10) / n; var p := V(sin(an), 0, cos(an)) * r * sqrt(fmod(k * 0.618 + 0.2, 1.0)) * 0.9; S.raio([t[0], "prata", t[1]][k % 3], i, i + 7, p + V(0.6, 5.2, 0.4), p, 0.10, {"torto": 0.10, "ritmo": 14.0, "forca": 1.7}, {"alfa": [[i, 1], [i + 4, 1], [i + 7, 0]]})
		if k % 2 == 0: S.c("raios", "pe", t[1], i, i + 7, {"pos": p + V(0, 0.4, 0), "esc": 1.3, "qtd": 7.0, "fino": 6.0, "baixo": 0.5, "mistura": 0.0}, {"alfa": [[i, 1], [i + 7, 0]]})
		else: S.c("anel", "chao", t[1], i, i + 12, {"pos": p + V(0, 0.1, 0), "raio": 0.8, "larg": 0.16}, {"esc": [[i, 0.3], [i + 12, 1.5]], "alfa": [[i, 1], [i + 12, 0]]})
	S.p(60, 7, t[0], 0, D + 10, {"pos": V(0, 0.2, 0), "forma": 1, "area": V(r * 0.9, 0.2, r * 0.9), "vel": 2.4, "vida": 18, "laco": true, "tam": 0.08, "tam2": 0.03, "forca": 1.2}, {"alfa": _fica(D)})
static func d_z_flechas(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## chuva de riscos de luz
	_chao_z(S, t, r, D); S.p(int(60 + r * 12), 1, "prata", 0, D + 6, {"pos": V(1.6, 7.0, 0), "forma": 1, "area": V(r * 0.95, 0.3, r * 0.95), "dir": V(-0.2, -1, 0), "abre": 0.0, "sorte": 0.0, "vel": 24.0, "vida": 9, "laco": true, "tam": 0.10, "tam2": 0.10, "estica": 0.045, "forca": 1.7, "some": 0.95}, {"alfa": _fica(D)}); S.p(50, 1, t[0], 0, D + 8, {"pos": V(0, 0.1, 0), "forma": 1, "area": V(r * 0.9, 0.1, r * 0.9), "vel": 4.0, "abre": 0.7, "grav": -9.0, "vida": 12, "laco": true, "tam": 0.05, "tam2": 0.02, "estica": 0.05, "forca": 1.7}, {"alfa": _fica(D)})
	var n := int(D / 5.0); for k in n: var an := k * 2.4; var i := 2.0 + k * (D - 6) / n; S.c("anel", "chao", t[k % 2], i, i + 12, {"pos": V(sin(an), 0, cos(an)) * r * sqrt(fmod(k * 0.618 + 0.2, 1.0)) * 0.9 + V(0, 0.1, 0), "raio": 0.8, "larg": 0.14}, {"esc": [[i, 0.2], [i + 12, 1.1]], "alfa": [[i, 1], [i + 12, 0]]})
static func d_z_aurora(S: Supremo, t: Array, r: float, D: float, h: Dictionary) -> void:   ## véus de luz dançando, e a chuva de gelo por baixo
	d_z_flechas(S, t, r, D, h); for k in 4: var an := k * 0.8; var d := V(cos(an), 0, sin(an)) * r * 0.85; S.parede("coluna", ["verde", "teal", "violeta", "flor"][k], 2 + k * 3, D + 10, V(0, 0.2, 0) - d, V(0, 0.2, 0) + d, 3.6, {"reps": 2.0, "sobe": 0.4, "pontas": 1.0, "chama": 0.6, "forca": 0.55}, {"topo": [[2, 0.1], [14, 1.0], [D, 0.9], [D + 10, 0.2]], "alfa": _fica(D)})
static func d_z_tremor(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## o chão bate como tambor
	_chao_z(S, t, r, D, 0.4); var n := int(D / 14.0)
	for k in n: var i: float = k * 14.0; aro(S, t[k % 2], i, 16, r, {"pos": V(0, 0.1, 0), "larg": 0.2}, 0.05); for j in 4: var an := j * TAU / 4 + k * 0.8; solido(S, "placa", "terra" if t[0] == "terra" else "sombra", i + 1 + j % 2, i + 20, V(sin(an), 0, cos(an)) * r * (0.35 + 0.16 * ((k + j) % 4)) - V(0, 0.06, 0), 0.9, V(0.2, an + PI, 0), 0.4)
	S.p(20, 0, "terra", 0, D + 6, {"pedra": true, "forma": 1, "area": V(r * 0.9, 0.1, r * 0.9), "vel": 5.0, "abre": 0.4, "grav": -14.0, "vida": 20, "laco": true, "tam": 0.2, "brasa": 0.5}); S.p(30, 2, "poeira" if t[0] == "terra" else t[2], 0, D + 10, {"pos": V(0, 0.3, 0), "forma": 1, "area": V(r * 0.95, 0.2, r * 0.95), "vel": 1.0, "vida": 28, "laco": true, "tam": 0.8, "tam2": 1.6, "forca": 0.7, "opaco": 0.4, "some": 0.3}, {"alfa": _fica(D)})
static func d_z_jardim(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## raízes, flores e pólen
	_chao_z(S, t, r, D); raizes(S, t[0], 0, D + 10, r, 9); var pet := Supremo._petala_malha()
	for f in 5: var an := f * TAU / 5 + 0.4; var c := V(sin(an), 0, cos(an)) * r * (0.62 if f else 0.0); var i := 4.0 + f * 5.0; for k in 5: var g := k * TAU / 5; S.c("esfera", pet, "flor", i, D + 10, {"pos": c + V(0, 0.1, 0), "borda": 2.0, "fb": 1.0, "veu": 0.25, "filete": 0.15, "rep": Vector2(0.8, 0.8), "turb": 0.0, "preto": 0.7}, {"rot": [[i, V(0.05, g, 0)], [i + 10, V(0.85, g, 0)]], "esc": [[i, 0.05], [i + 9, 0.75]], "come": [[0, 0], [D - 2, 0], [D + 10, 1]]})
	S.p(60, 5, "folha", 0, D + 10, {"pos": V(0, 0.5, 0), "forma": 1, "area": V(r * 0.9, 0.8, r * 0.9), "orbita": 0.15, "vel": 0.8, "vida": 34, "laco": true, "tam": 0.14, "tam2": 0.1, "forca": 1.0, "opaco": 0.8}, {"alfa": _fica(D)}); S.p(50, 0, "flor", 0, D + 10, {"pos": V(0, 0.3, 0), "forma": 1, "area": V(r * 0.9, 0.3, r * 0.9), "vel": 1.2, "turbi": 0.3, "vida": 34, "laco": true, "tam": 0.09, "tam2": 0.04, "forca": 1.5}, {"alfa": _fica(D)})
static func d_z_espinhos(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## costelas brotam em ondas
	_chao_z(S, t, r, D); var n := int(D / 4.0); for k in n: var an := k * 2.4; var i := 1.0 + k * (D - 22) / n; cristal(S, t[1] if k % 2 else "prata", i, i + 24, V(sin(an), 0, cos(an)) * r * sqrt(fmod(k * 0.618 + 0.1, 1.0)) * 0.92, 0.7 + 0.25 * (k % 3), V(cos(an) * -0.35, k * 1.1, sin(an) * 0.35))
	S.p(50, 6, t[0], 0, D + 8, {"pos": V(0, 0.1, 0), "forma": 1, "area": V(r * 0.9, 0.1, r * 0.9), "vel": 4.0, "abre": 0.4, "grav": -11.0, "vida": 18, "laco": true, "tam": 0.2, "tam2": 0.3, "forca": 0.9, "opaco": 0.9}, {"alfa": _fica(D)})
static func d_z_runas(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## selos que giram e blocos de luz que sobem e batem
	_chao_z(S, t, r, D, 0.4); selo(S, t[0], 0, D + 10, r, "arcano", 1.1); selo(S, t[1], 3, D + 10, r * 0.55, "arcano", 0.9)
	var n := int(D / 11.0); for k in n: var an := k * 2.4; var i := 3.0 + k * (D - 18) / n; Supremas._pilar(S, i, i + 15, V(sin(an), 0, cos(an)) * r * (0.25 + 0.55 * fmod(k * 0.618, 1.0)), 0.55, 2.4, t[k % 2], 0.6, 0.8)
	S.p(60, 7, t[0], 0, D + 10, {"pos": V(0, 0.2, 0), "forma": 1, "area": V(r * 0.9, 0.2, r * 0.9), "vel": 1.8, "vida": 26, "laco": true, "tam": 0.10, "tam2": 0.05, "forca": 1.2}, {"alfa": _fica(D)})
static func d_z_luz(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## velas: colunas finas e pétalas de luz
	_chao_z(S, t, r, D, 0.6); selo(S, t[0], 0, D + 10, r, "arcano", 0.8)
	for k in 7: var an := k * TAU / 7; S.c("coluna", "tubo", t[0], 2 + k, D + 10, {"pos": V(sin(an), 0, cos(an)) * r * 0.74, "reps": 1.0, "sobe": 1.8, "forca": 0.9, "chama": 0.8}, {"esc": [[2, V(0.05, 0.3, 0.05)], [10 + k, V(0.24, 2.4, 0.24)]], "topo": [[0, 0.2], [12, 1.0], [D, 1.0], [D + 10, 0.2]], "alfa": _fica(D)})
	linguas(S, "brasa" if t[0] == "ouro" else t[1], 40, 0, D + 10, V(0, 0.1, 0), r * 0.85, 0.45, {"laco": true, "atraso": 0.0}); S.p(70, 0, t[0], 0, D + 10, {"pos": V(0, 0.2, 0), "forma": 1, "area": V(r * 0.9, 0.3, r * 0.9), "vel": 1.7, "vida": 30, "laco": true, "tam": 0.10, "tam2": 0.04, "forca": 1.5}, {"alfa": _fica(D)})
static func d_z_maos(S: Supremo, t: Array, r: float, D: float, _h: Dictionary) -> void:   ## tentáculos saem da poça
	_chao_z(S, t, r, D, 0.6); S.c("anel", "chao", "nanquim", 0, D + 10, {"pos": V(0, 0.04, 0), "raio": 0.3, "larg": 0.6, "liso": 1.0, "cheio": 1.0, "turb": 0.18, "assim": 1.8, "opaco": 2.0, "ord": -2.0}, {"esc": [[0, r * 0.3], [6, r * 1.05]], "alfa": _fica(D)})
	for k in int(5 + r): var an := k * 2.4; var i := 2.0 + (k * 7) % 13; var e := 1.5 + 0.35 * (k % 3); var s := k * 1.0; S.c("tubo", mao(k), t[1] if k % 3 == 0 else t[0], i, D + 10, {"pos": V(sin(an), 0, cos(an)) * r * sqrt((k + 0.4) / (5.0 + r)) * 0.92, "esc": e, "modo": 0, "compr": e, "opaco": 1.0, "forca": 0.9, "afina": 0.8, "acesa": 0.35}, {"fim": [[i, 0.05], [i + 8, 1.0], [D, 1.0], [D + 10, 0.05]], "fn": func(n: Node3D, f: float) -> void: n.rotation = V(0.22 * sin(f * 0.17 + s), an + 0.5 * sin(f * 0.09 + s), 0.22 * cos(f * 0.13 + s))})
	S.p(34, 2, t[2], 0, D + 10, {"pos": V(0, 0.3, 0), "forma": 1, "area": V(r * 0.9, 0.2, r * 0.9), "vel": 0.8, "vida": 34, "laco": true, "tam": 0.8, "tam2": 1.5, "forca": 0.6, "opaco": 0.5, "some": 0.3}, {"alfa": _fica(D)}); S.p(50, 0, t[1], 0, D + 10, {"pos": V(0, 0.2, 0), "forma": 1, "area": V(r * 0.9, 0.2, r * 0.9), "vel": 1.4, "vida": 26, "laco": true, "tam": 0.09, "tam2": 0.03, "forca": 1.4}, {"alfa": _fica(D)})
static func _tufao(S: Supremo, t: Array, el: String, r: float, D: float) -> void:   ## giros que acompanham quem lança
	var v := D / 30.0 * 2.3; for k in 4: S.c("anel", "chao", [t[0], "prata", t[1], t[0]][k], 0, D + 10, {"pos": V(0, 0.35 + 0.42 * k, 0), "rot": V(0.10 - 0.07 * k, k, 0.08 * (k % 2)), "raio": 0.84, "larg": [0.22, 0.10, 0.18, 0.14][k], "filete": 0.0, "fa": 0.7, "fr": 0.75, "turb": 0.01, "cheio": 0.04, "assim": 5.0, "arco": 0.8, "forca": 1.35}, {"esc": [[0, r * 0.4], [6, r * [1.12, 1.0, 0.86, 0.66][k]]], "inicio": [[0, 0.27 * k], [D + 10, 0.27 * k + v * (1.0 + 0.12 * k)]], "alfa": _fica(D)})
	S.p(90, 1, t[1], 0, D + 10, {"pos": V(0, 0.8, 0), "forma": 2, "area": V(r * 0.85, 1.3, r * 0.85), "orbita": 1.1, "vel": 0.4, "vida": 15, "laco": true, "tam": 0.055, "tam2": 0.02, "estica": 0.05, "forca": 1.7}, {"alfa": _fica(D)}); S.p(26, 2, t[2], 0, D + 10, {"pos": V(0, 0.4, 0), "forma": 2, "area": V(r * 0.7, 0.5, r * 0.7), "orbita": 0.6, "radial": 0.6, "vel": 1.0, "vida": 22, "laco": true, "tam": 0.7, "tam2": 1.4, "forca": 0.6, "opaco": 0.35, "some": 0.3, "macio": 0.6}, {"alfa": _fica(D)}); S.luz(t[4], 0, D + 10, V(0, 1.6, 0), r + 4, {"luz": [[0, 3.5], [8, 2.2], [D, 2.2], [D + 10, 0]]})
	if el in ["fogo", "sangue", "sombra"]: S.p(46, 3, t[1] if el != "sombra" else t[0], 0, D + 10, {"pos": V(0, 0.3, 0), "forma": 2, "area": V(r * 0.8, 0.4, r * 0.8), "orbita": 0.7, "vel": 1.6, "vida": 15, "laco": true, "tam": 0.6, "tam2": 0.2, "forca": 1.1, "opaco": 0.4}, {"alfa": _fica(D)})
	else: S.p(40, 5, t[3], 0, D + 10, {"pos": V(0, 0.8, 0), "forma": 2, "area": V(r * 0.75, 1.0, r * 0.75), "orbita": 0.9, "vel": 0.6, "vida": 18, "laco": true, "tam": 0.17, "tam2": 0.08, "forca": 1.1, "opaco": 0.7}, {"alfa": _fica(D)})

# ================================================================ auras (r é o tamanho do corpo; acompanham)
static func _corpo(S: Supremo, t: Array, r: float) -> void: aro(S, t[1], 0, 17, 1.8 * r); halo(S, t[0], 0, 16, V(0, 1.0 * r, 0), 1.5 * r, 0.6); S.luz(t[4], 0, 30, V(0, 1.6 * r, 0), 5.0, {"luz": [[0, 3.0], [12, 1.8], [30, 0]]})
static func _espiral(S: Supremo, t: Array, r: float, n := 3) -> void:
	for k in n: S.c("anel", "chao", t[k % 2] if k < 2 else "prata", k * 2, 26 + k * 2, {"rot": V(0.12 * (k - 1), k * 2.0, 0.1), "raio": 0.8, "larg": 0.16, "arco": 0.75, "filete": 0.0, "fr": 0.9, "fa": 1.0, "forca": 1.25}, {"pos": [[k * 2, V(0, 0.1, 0)], [26 + k * 2, V(0, (1.4 + 0.4 * k) * r, 0)]], "esc": [[k * 2, 1.4 * r], [26 + k * 2, 0.8 * r]], "inicio": [[k * 2, k * 0.33], [26 + k * 2, k * 0.33 + 2.0]], "alfa": [[k * 2, 0], [k * 2 + 3, 1], [16 + k * 2, 0.9], [26 + k * 2, 0]]})
static func d_a_luz(S: Supremo, t: Array, r: float, _a: float, _h: Dictionary) -> void:
	_corpo(S, t, r); selo(S, t[0], 0, 34, 1.7 * r, "arcano", 1.1); facho(S, t[0], 0, 26, V(0, 0, 0), 0.9 * r, 3.6 * r, {"forca": 0.6}); raia(S, t[0], 2, 20, V(0, 1.3 * r, 0), 1.9 * r, {"baixo": 0.5}); S.p(50, 0, t[1], 0, 36, {"forma": 1, "area": V(1.1, 0.2, 1.1) * r, "vel": 2.6 * r, "abre": 0.08, "vida": 26, "atraso": 8, "tam": 0.09, "tam2": 0.03, "forca": 1.6})
static func d_a_grito(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_grito(S, t, 3.6 * r, a, h); _espiral(S, t, r, 2); linguas(S, t[1], 24, 0, 30, V(0, 0.1, 0), 0.8 * r, 0.5)
static func d_a_furia(S: Supremo, t: Array, r: float, _a: float, _h: Dictionary) -> void:   ## chama viva em volta do corpo
	_corpo(S, t, r); for k in 2: S.c("coluna", "boca", t[k], 0, 32, {"chama": 1.0, "base": 0.7, "reps": 3.0, "sobe": 2.0, "opaco": 0.25, "forca": 1.2, "esc": V((0.95 - 0.2 * k) * r, (2.3 + 0.4 * k) * r, (0.95 - 0.2 * k) * r)}, {"topo": [[0, 0.1], [6, 1.0], [32, 0.2]], "alfa": [[0, 1], [18, 0.8], [32, 0]]})
	linguas(S, t[1], 40, 0, 34, V(0, 0.2, 0), 0.7 * r, 0.6 * r, {"vel": 3.0}); fag(S, t[1], 50, 0, 26, V(0, 0.4, 0), 0.6 * r, 4.0, {"radial": 0.2, "grav": 1.0, "atraso": 6}); raia(S, t[1], 0, 9, V(0, 1.1 * r, 0), 1.6 * r)
static func d_a_garras(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_a_furia(S, t, r, a, h); for k in 3: Supremas._corte(S, 3 + k * 3, 13, V(0, (0.6 + 0.5 * k) * r, 0), V(0.5 - 0.5 * k, k * 2.1, 0.3), 1.9 * r, 0.14, {"pal": t[k % 2], "arco": 0.6, "g0": 0.3 * k, "volta": 1.0, "fio": 1.4, "f": 1.4, "tubo": 0.02})
static func d_a_vento(S: Supremo, t: Array, r: float, _a: float, _h: Dictionary) -> void: _corpo(S, t, r); _espiral(S, t, r, 4); S.p(60, 1, t[1], 0, 32, {"pos": V(0, 0.9 * r, 0), "forma": 2, "area": V(0.9, 1.6, 0.9) * r, "orbita": 0.9, "vel": 1.4, "vida": 20, "atraso": 9, "tam": 0.05, "tam2": 0.02, "estica": 0.06, "forca": 1.7}); fumo(S, t[2], 14, 0, 24, 0.7 * r, 2.0, {"opaco": 0.25})
static func d_a_vida(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_cura(S, t, 1.5 * r, a, h); _espiral(S, t, r, 2); cacos(S, t[3], 36, 0, 32, V(0, 0.4, 0), 0.7 * r, 1.6, {"radial": 0.1, "grav": 1.2, "orbita": 0.4, "atraso": 8, "tam": 0.16})
static func d_a_raiz(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_a_vida(S, t, r, a, h); raizes(S, t[0], 0, 34, 1.5 * r, 6); d_a_escudo(S, t, r, a, h)
static func d_a_escudo(S: Supremo, t: Array, r: float, _a: float, _h: Dictionary) -> void:   ## bolha e placas que giram
	_corpo(S, t, r); S.c("esfera", "bola", t[0], 0, 36, {"pos": V(0, 1.0 * r, 0), "borda": 3.2, "fb": 0.6, "teia": 0.22, "filete": 0.3, "rep": Vector2(4, 2), "turb": 0.02, "forca": 0.75}, {"esc": [[0, 0.4 * r], [5, 1.5 * r], [8, 1.38 * r]], "alfa": [[0, 1], [20, 0.8], [36, 0]]})
	for k in 6: var an := k * TAU / 6; var g := Node3D.new(); S._poe(g, 1, 34, {"pos": V(0, 1.0 * r, 0)}, {"rot": [[1, V(0, an, 0)], [34, V(0, an + 2.4, 0)]]}); S.c("moldura", "caixa", t[1], 1, 34, {"pai": g, "linha": 0.06, "vidro": 0.35, "canto": 0.5, "forca": 1.1, "opaco": 0.3}, {"pos": [[1, V(0, 0, 0.4)], [6, V(0, 0, 1.4 * r)]], "esc": [[1, 0.1], [6, V(0.6, 1.0, 0.05) * r]], "alfa": [[1, 0], [5, 1], [24, 0.9], [34, 0]]})
	fag(S, t[1], 40, 0, 16, V(0, 1.0 * r, 0), 1.2 * r, 3.0)
static func d_a_cristal(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_a_escudo(S, t, r, a, h); fumo(S, t[2], 16, 0, 28, 1.0 * r, 1.6); for k in 8: var an := k * TAU / 8; cristal(S, t[0], k % 3, 32, V(sin(an), 0, cos(an)) * 1.05 * r, (0.45 + 0.15 * (k % 2)) * r, V(cos(an) * 0.4, k * 1.3, -sin(an) * 0.4))
static func d_a_espinho(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_a_escudo(S, t, r, a, h); for k in 10: var an := k * TAU / 10; cristal(S, t[0], 2 + k % 3, 32, V(sin(an) * 0.7, 0.6 + 0.8 * (k % 2), cos(an) * 0.7) * r, 0.38 * r, V(cos(an) * 1.5, 0, -sin(an) * 1.5))
static func d_a_pedra(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_a_escudo(S, t, r, a, h); fumo(S, "poeira", 18, 0, 24, 1.0 * r, 2.0); for k in 8: var an := k * TAU / 8; solido(S, "placa", "terra", k % 3, 32, V(sin(an), 0, cos(an)) * 1.15 * r - V(0, 0.05, 0), 0.75 * r, V(-0.15, an, 0), 0.6)
static func d_a_sombra(S: Supremo, t: Array, r: float, _a: float, _h: Dictionary) -> void:
	_corpo(S, t, r); S.c("esfera", "bola", t[0], 0, 18, {"pos": V(0, 1.0 * r, 0), "borda": 2.0, "fb": 1.3, "filete": 0.3, "preto": 0.95, "turb": 0.1}, {"esc": [[0, 0.3 * r], [5, 1.4 * r], [18, 1.6 * r]], "come": [[0, 0], [6, 0.1], [18, 1]]}); fumo(S, t[2], 40, 0, 32, 0.8 * r, 1.6, {"pos": V(0, 0.8 * r, 0), "opaco": 0.8, "area": V(0.7, 1.4, 0.7) * r}); _espiral(S, t, r, 2); cacos(S, t[1], 30, 2, 24, V(0, 1.0 * r, 0), 0.5, 4.0, {"grav": -2.0})
static func d_a_fumaca(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_nuvem(S, ["cinza", "prata", "cinza", "cinza", t[4]], 3.0 * r, a, h)
static func d_a_runas(S: Supremo, t: Array, r: float, _a: float, _h: Dictionary) -> void:   ## selos sobem pelo corpo
	_corpo(S, t, r); selo(S, t[0], 0, 34, 1.8 * r, "arcano", 1.2); for k in 3: S.c("marca", "chao", t[k % 2], 2 + k * 5, 24 + k * 5, {"mapa": "arcano", "gira": 0.6, "forca": 1.0}, {"pos": [[2 + k * 5, V(0, 0.1, 0)], [24 + k * 5, V(0, 2.3 * r, 0)]], "esc": [[2 + k * 5, 1.4 * r], [24 + k * 5, 0.6 * r]], "alfa": [[2 + k * 5, 0], [6 + k * 5, 1], [16 + k * 5, 0.8], [24 + k * 5, 0]]})
	Supremas._pixels(S, 50, 0, 32, V(0, 0.8 * r, 0), 1.6, {"pal": t[0], "tam": 0.1, "area": V(1.0, 0.8, 1.0) * r, "radial": 0.0, "dir": V(0, 1, 0)}); facho(S, t[1], 0, 24, V(0, 0, 0), 0.8 * r, 3.0 * r, {"forca": 0.45})
static func d_a_descarga(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void: d_a_runas(S, t, r, a, h); for k in 8: var an := k * 2.4; var i := k * 3.0; S.raio(["prata", t[0]][k % 2], i, i + 9, V(sin(an) * 0.9, 0.1, cos(an) * 0.9) * r, V(-sin(an) * 0.5, 2.0, -cos(an) * 0.5) * r, 0.05, {"torto": 0.18, "forca": 1.6}, {"alfa": [[i, 1], [i + 9, 0]]})
static func d_a_olho(S: Supremo, t: Array, r: float, _a: float, _h: Dictionary) -> void:   ## mira que fecha: foco de caçador
	_corpo(S, t, r); var p := V(0, 2.5 * r, 0); raia(S, "prata", 6, 16, p, 1.1 * r, {"qtd": 4.0, "fino": 9.0}); halo(S, t[0], 4, 22, p, 0.9 * r, 0.8)
	for k in 3: S.c("anel", "pe", t[k % 2], k * 2, 32, {"pos": p, "raio": 0.8, "larg": 0.08, "liso": 0.6, "arco": 0.99 if k == 0 else 0.6, "filete": 0.2, "forca": 1.3, "rot": V(-0.7, PI / 4, 0)}, {"esc": [[k * 2, 2.2 * r], [8 + k * 2, (0.75 - 0.18 * k) * r], [32, (0.7 - 0.18 * k) * r]], "inicio": [[0, 0], [32, 0.8 * (1 - 2 * (k % 2))]], "alfa": [[k * 2, 0], [4 + k * 2, 1], [24, 0.9], [32, 0]]})
	_espiral(S, t, r, 2); fag(S, t[1], 36, 6, 18, p, 0.2, 4.0)
static func d_cura(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:   ## flor de luz verde e vida subindo
	selo(S, t[1], a, a + 36, r, "arcano", 0.9); aro(S, t[1], a, 18, r); facho(S, t[0], a, 28, V(0, 0, 0), r * 0.62, 3.2, {"forca": 0.55}); facho(S, t[1], a + 2, 22, V(0, 0, 0), r * 0.36, 3.8, {"forca": 0.5})
	for k in 2: S.c("anel", "chao", t[k], a + k * 3, a + 28 + k * 3, {"rot": V(0.1, k * 3.0, 0.08), "raio": 0.8, "larg": 0.1, "arco": 0.7, "filete": 0.2, "forca": 1.2}, {"pos": [[a, V(0, 0.2, 0)], [a + 30, V(0, 2.2, 0)]], "esc": [[a, r], [a + 30, r * 0.5]], "inicio": [[a, 0.5 * k], [a + 30, 0.5 * k + 1.6]], "alfa": [[a + k * 3, 0], [a + 5 + k * 3, 1], [a + 28 + k * 3, 0]]})
	S.p(int(40 + r * 14), 0, t[0], a, a + 38, {"forma": 1, "area": V(r * 0.8, 0.2, r * 0.8), "vel": 2.8, "abre": 0.1, "vida": 28, "atraso": 9, "tam": 0.12, "tam2": 0.04, "forca": 1.5}); halo(S, t[1], a, 22, V(0, 1.0, 0), 1.6, 0.6); S.luz(t[4], a, a + 32, V(0, 1.8, 0), r + 4, {"luz": [[a, 3.0], [a + 14, 2.0], [a + 32, 0]]})

# ================================================================ arremessos: um modelo por habilidade, todos os iguais dividem os materiais
static func tiro(P, h: Dictionary) -> Node3D:
	var n := Node3D.new(); P.add_child(n); if DisplayServer.get_name() == "headless": return n
	var ch: String = _k(h) + ("_g" if h.get("grande", false) else ""); var M = modelos.get(ch)
	if M == null or not is_instance_valid(M): M = Supremo.new(); M.F1 = 1e9; P.add_child(M); M.visible = false; _projetil(M, desenho(h), h.el, h); M.vai(1.0); M.set_process(false); modelos[ch] = M
	for d in M.get_children(): var c: Node3D = d.duplicate(); c.visible = true; n.add_child(c)
	n.set_meta("modelo", M); return n
static func passa(n: Node3D, d: float) -> void:   ## o tempo anda uma vez por quadro para cada modelo
	var M = n.get_meta("modelo") if n.has_meta("modelo") else null; if M == null or not is_instance_valid(M) or M.get_meta("qd", -1) == Engine.get_process_frames(): return
	M.set_meta("qd", Engine.get_process_frames()); M.q += d * 30.0; for x in M.L: if x.m: x.m.set_shader_parameter("t", M.q / 30.0)
static func _projetil(S: Supremo, nome: String, el: String, h: Dictionary) -> void:
	var t: Array = T[el]; var g := 1.5 if h.get("grande", false) else 1.0; if h.get("tam", 0.35) > 1.2: g = 1.8
	var v: float = h.get("vel", 18); var f := 1e9; var rastro := {"area": Vector3.ONE * 0.10 * g, "dir": V(0, 0, -1), "vel": v * 0.5, "abre": 0.10, "vida": 9, "laco": true}
	S.p(int(26 * g), 1, t[1], 0, f, rastro.merged({"tam": 0.05 * g, "tam2": 0.015, "estica": 0.07, "forca": 1.6, "abre": 0.2}))
	match nome:
		"cometa", "teia", "estrela", "espirito":
			var r := 0.30 * g; S.c("esfera", "bola", t[1], 0, f, {"esc": V(r, r, r * 1.25), "borda": 1.6, "fb": 0.9, "filete": 0.8, "teia": 0.5, "rep": Vector2(3, 2), "corre": Vector2(0.6, 0.2), "turb": 0.25, "preto": 0.9 if el in ["sombra", "arcano"] else 0.0, "forca": 0.85, "opaco": 0.8}); S.c("halo", "pe", t[0], 0, f, {"esc": r * 2.6, "duro": 2.2, "forca": 0.4})
			S.p(int(30 * g), 3 if el in ["fogo", "raio", "sombra", "arcano", "vida"] else 2, t[0] if el != "terra" else t[2], 0, f, rastro.merged({"area": Vector3.ONE * r * 0.7, "tam": r * 1.2, "tam2": r * 0.3, "forca": 0.6, "opaco": 0.6}))
			if nome == "espirito": for k in 2: S.c("anel", "chao", t[k], 0, f, {"rot": V(0.5 - k, 0, 0.5), "esc": 0.62 * g, "raio": 0.8, "larg": 0.12, "arco": 0.7, "filete": 0.2, "gira": 1.2, "inicio": 0.4 * k, "forca": 1.1})
			if nome == "estrela": S.c("raios", "pe", t[1], 0, f, {"esc": 1.0, "qtd": 5.0, "fino": 6.0, "baixo": 1.0, "mistura": 0.0})
			if nome == "teia": for k in 3: S.c("anel", "chao", "prata", 0, f, {"rot": V(PI / 2, 0, 0), "pos": V(0, 0, 0.05 * k), "esc": 0.25 + 0.2 * k, "raio": 0.85, "larg": 0.07, "liso": 1.0, "fio": 1.0})
			if el == "raio" and g > 1.3: for k in 5: var an := k * TAU / 5; S.raio(["prata", t[1]][k % 2], 0, f, V(0, 0, 0), V(sin(an), cos(an), 0.2) * r * 2.6, 0.05, {"torto": 0.2, "forca": 1.5})
		"flecha", "lanca", "lanca_p":
			var c := (1.0 if nome != "lanca" else 1.7) * g
			if nome == "flecha": var a := Pecas.inst("arma_flecha"); a.rotation.x = PI / 2; a.position.z = -0.4; a.scale = Vector3.ONE * 1.25 * g; S._poe(a, 0, f, {"pos": V(0, 0, -0.4), "rot": V(PI / 2, 0, 0), "esc": 1.25 * g}, {})
			else: S.c("esfera", Pecas.efeito("lasca"), t[1], 0, f, {"esc": V(1.1, 1.1, 1.5) * c, "borda": 1.1, "fb": 0.9, "veu": 0.4, "filete": 0.3, "turb": 0.0, "preto": 0.6, "forca": 1.15})
			S.raio(t[0], 0, f, V(0, 0, 0.5 * c), V(0, 0, -1.7 * c), 0.10 * g, {"ritmo": 0.0, "forca": 1.4}); S.raio("prata", 0, f, V(0, 0, 0.6 * c), V(0, 0, -1.1 * c), 0.04 * g, {"ritmo": 0.0, "forca": 1.5}); S.c("halo", "pe", t[0], 0, f, {"esc": 0.55 * g, "pos": V(0, 0, 0.3), "duro": 2.4, "forca": 0.7})
			for k in (3 if g > 1.2 else 1): S.c("anel", "chao", t[k % 2], 0, f, {"rot": V(PI / 2, 0, 0), "pos": V(0, 0, 0.3 - 0.55 * k), "esc": (0.35 + 0.18 * k) * g, "raio": 0.8, "larg": 0.12, "filete": 0.2, "gira": 1.0, "forca": 1.1})
			if el == "raio": for k in 3: S.raio("prata", 0, f, V(0, 0, 0.5), V(0.3 * (k - 1), 0.25 * (1 - k % 2), -1.6), 0.04, {"torto": 0.2, "forca": 1.5})
		"lasca", "faca", "folha", "prisma":
			S.c("esfera", Pecas.efeito("folha" if nome == "folha" else "lasca"), "prata" if nome == "faca" else t[0], 0, f, {"esc": (2.4 if nome == "folha" else 1.15) * g, "borda": 1.1, "fb": 0.9, "veu": 0.35, "filete": 0.35, "turb": 0.0, "preto": 0.7, "forca": 1.15}); S.raio(t[0], 0, f, V(0, 0, 0.4), V(0, 0, -1.3 * g), 0.05 * g, {"ritmo": 0.0, "forca": 1.0}); S.c("halo", "pe", t[0], 0, f, {"esc": 0.6 * g, "duro": 2.2, "forca": 0.3}); S.p(int(14 * g), 5, t[3], 0, f, rastro.merged({"area": Vector3.ONE * 0.15 * g, "abre": 0.3, "tam": 0.13 * g, "tam2": 0.04, "forca": 1.1, "opaco": 0.7}))
			if nome == "prisma": S.c("raios", "pe", ["orla", "azulado", "ouro"][h.get("k", "").length() % 3], 0, f, {"esc": 0.9 * g, "qtd": 4.0, "fino": 6.0, "baixo": 1.0, "mistura": 0.8})
		"lamina", "garra":
			for k in (3 if nome == "garra" else 1): var y := (k - 1) * 0.38 if nome == "garra" else 0.0; var e := (0.95 if nome == "garra" else 1.35) * g; for q in 3: S.c("anel", "chao", [t[0], t[1], "prata"][q], 0, f, {"pos": V(0, y, -e * 0.55), "rot": V(0, 0, 0.35), "esc": e, "raio": [0.80, 0.68, 0.93][q], "larg": [0.22, 0.24, 0.05][q], "arco": 0.42, "inicio": 0.54, "filete": 0.3, "fa": 2.0, "gira": 0.0, "assim": 3.0, "cheio": 0.3, "forca": [1.6, 0.8, 1.3][q], "opaco": 0.3})
			S.c("halo", "pe", t[0], 0, f, {"esc": 1.1 * g, "duro": 1.8, "forca": 0.45})
			if el in ["fogo", "luz"]: S.p(30, 3, "brasa", 0, f, rastro.merged({"area": V(1.0, 0.1, 0.2) * g, "tam": 0.5 * g, "tam2": 0.15, "forca": 1.1, "opaco": 0.4}))
		"machado":
			for k in 2: S.c("anel", "chao", ["prata", t[0]][k], 0, f, {"rot": V(0, k * 2.0, PI / 2 if g > 1.2 else 0.3), "esc": (0.9 - 0.2 * k) * g, "raio": 0.78, "larg": 0.22, "arco": 0.85, "filete": 0.0, "fa": 1.0, "fr": 0.8, "gira": 3.0, "cheio": 0.15, "forca": 1.5})
			S.c("halo", "pe", t[0], 0, f, {"esc": 1.2 * g, "duro": 2.0, "forca": 0.6}); if el == "fogo": S.p(30, 3, "brasa", 0, f, rastro.merged({"area": Vector3.ONE * 0.35, "tam": 0.45, "tam2": 0.12, "forca": 1.1, "opaco": 0.4}))
		"ave", "ave_p", "cobra":
			var e := (1.15 if nome == "ave" else 0.45) * (g if nome == "ave_p" else 1.0)
			if nome != "cobra": for s in [-1.0, 1.0]: asa(S, t, 0, f, S, s, e, [[0, 0.1]])
			else: S.c("tubo", Supremo.tubo([V(0, 0, 0.4), V(0.35, 0.1, -0.5), V(-0.35, 0.0, -1.4), V(0.3, 0.05, -2.3), V(-0.15, 0, -3.1), V(0, 0, -3.8)], func(x): return 0.24 * (1.05 - x), 1, 0, 0, 50, 10), t[1], 0, f, {"modo": 1, "compr": 4.6, "opaco": 0.85, "forca": 1.1, "ondula": 0.2, "ini": -0.1, "fim": 1.1})
			S.c("esfera", "bola", t[1], 0, f, {"esc": V(0.36, 0.36, 0.95) * (e if nome != "cobra" else 1.0), "borda": 1.3, "fb": 0.9, "filete": 0.8, "veu": 0.3, "turb": 0.15, "forca": 1.1, "opaco": 0.5}); S.c("halo", "pe", t[0], 0, f, {"esc": 1.9 * e if nome != "cobra" else 1.4, "duro": 1.9, "forca": 0.6}); S.p(int(60 * e + 14), 3 if el != "sombra" else 2, t[1] if el != "sombra" else t[2], 0, f, rastro.merged({"area": V(1.3 * e, 0.3, 0.4) if nome != "cobra" else V(0.3, 0.3, 1.2), "tam": 0.7 * e + 0.1, "tam2": 0.2 * e, "forca": 1.15, "opaco": 0.4}))
		"pedra": S.p(34, 2, t[2], 0, f, rastro.merged({"pos": V(0, 0.3, 0), "area": V(0.6, 0.2, 0.4), "vel": v * 0.25, "vida": 16, "tam": 0.6, "tam2": 1.3, "forca": 0.7, "opaco": 0.45})); S.c("halo", "pe", t[0], 0, f, {"esc": 1.1 * g, "pos": V(0, 0.4, 0), "duro": 2.0, "forca": 0.55}); S.p(16, 0, "terra", 0, f, {"pedra": true, "area": V(0.5, 0.1, 0.4), "dir": V(0, 1, -0.6), "vel": 5.0, "abre": 0.5, "grav": -14.0, "vida": 16, "laco": true, "tam": 0.2, "brasa": 0.6})
## por onde uma fileira de pedras ou de gelo passa
static func passo_chao(P, p: Vector3, el: String, yaw: float) -> void: solta(P, "passo_" + el, p, yaw, 1.2, func(S): _passo(S, T[el], el), {"miudo": true})
static func _passo(S: Supremo, t: Array, el: String) -> void:
	S.F1 = 28; fumo(S, t[2], 10, 0, 20, 0.5, 1.8); fag(S, t[1], 14, 0, 12, V(0, 0.2, 0), 0.3, 5.0, {"radial": 0.5}); aro(S, t[1], 0, 13, 0.9)
	for k in 3:
		if el == "gelo": cristal(S, "gelo", k, 24 + k, V((k - 1) * 0.5, 0, 0.2 * k), 0.65 + 0.2 * (k % 2), V(-0.3, k * 1.0, (1 - k) * 0.4))
		else: solido(S, "placa", el, k, 24 + k, V((k - 1) * 0.55, -0.05, 0.2 * k), 0.75 + 0.2 * (k % 2), V(-0.35, PI + (k - 1) * 0.5, 0), 0.7)

# ================================================================ feixe que fica entre quem lançou e a ponta do projétil
static func feixe(P, p: Vector3, el: String, larg: float) -> Node3D:
	var n := Node3D.new(); P.add_child(n); n.position = p; if DisplayServer.get_name() == "headless": return n
	for k in 3: var i := MeshInstance3D.new(); i.mesh = Supremo._malha("fita"); i.material_override = Supremo.mat("eletr", [T[el][0], "prata", T[el][1]][k], {"torto": [0.0, 0.0, 0.05][k], "grossura": larg * [0.34, 0.12, 0.10][k], "ritmo": [0.0, 0.0, 16.0][k], "forca": [1.3, 1.6, 1.3][k], "ate": Vector3(0, 0, 0.1)}); i.extra_cull_margin = 60.0; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(i)
	return n
static func estica(n: Node3D, b: Vector3) -> void: n.set_meta("b", b); for i in n.get_children(): i.material_override.set_shader_parameter("ate", b - n.position + Vector3(0, 0.001, 0)); i.material_override.set_shader_parameter("t", Time.get_ticks_msec() * 0.001)
static func apaga(n: Node3D) -> void:
	if n.get_child_count() == 0: n.queue_free(); return
	var t := n.create_tween(); t.tween_method(func(v): for i in n.get_children(): i.material_override.set_shader_parameter("alfa", v), 1.0, 0.0, 0.35); t.tween_callback(n.queue_free)
## o corpo junta força antes do golpe
static func prepara(P, a: Node3D, el: String, c: float, e: float, alto: float) -> void:
	c = snappedf(c, 0.1); solta(P, "prep_%s_%.1f_%.1f" % [el, c, e], a.position, 0.0, 2.0, func(S): _prepara(S, T[el], c * 30.0, e, V(0, alto, 0)), {"dono": a})
static func _prepara(S: Supremo, t: Array, D: float, e: float, p: Vector3) -> void:
	S.F1 = D + 3; S.c("esfera", "bola", t[1], 0, D, {"pos": p, "borda": 2.0, "fb": 1.1, "filete": 0.6, "teia": 0.3, "rep": Vector2(3, 2), "corre": Vector2(0.6, 0.3), "forca": 1.0}, {"esc": [[0, 0.03], [D, 0.34 * e]]}); S.c("halo", "pe", t[0], 0, D, {"pos": p, "duro": 2.2}, {"esc": [[0, 0.4 * e], [D, 1.2 * e]], "forca": [[0, 0.2], [D, 0.9]]})
	S.p(40, 1, t[1], 0, D, {"pos": p, "forma": 5, "area": Vector3.ONE * 1.5 * e, "radial": 1.0, "vel": -3.4 * e, "abre": 0.0, "vida": 11, "laco": true, "tam": 0.05, "tam2": 0.02, "estica": 0.06, "forca": 1.5})
	S.c("anel", "chao", t[0], 0, D, {"pos": V(0, 0.08, 0), "raio": 0.8, "larg": 0.16, "espiral": -1.0, "gira": 0.9, "forca": 0.8}, {"esc": [[0, 2.2 * e], [D, 0.7 * e]], "alfa": [[0, 0], [D * 0.6, 1], [D, 0.6]]})
