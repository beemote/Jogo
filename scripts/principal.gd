class_name Principal extends Node3D
## Liga tudo: mundo, câmera, jogador, criaturas por perto, magias no ar, comandos e janelas.
var mundo: Mundo
var efe: Efeitos
var hud  ## Hud
var cam: Camera3D
var jogador: Jogador
var criaturas: Array = []
var grupos: Array = []
var npcs: Array = []
var baus: Array = []
var tiros: Array = []
var zonas: Array = []
var quedas: Array = []
var zoom = 16.0
var dedos := {}           ## dedos na tela (fora dos botões): dois = pinça de aproximar
var zoom_v = 16.0
var tremor = 0.0
var foco = Vector3.ZERO
var mira_mundo = Vector3.ZERO
var alvo: Ator = null
var segura_mouse = false
var tecla_mira = ""
var mira_no: MeshInstance3D
var anel_alvo: MeshInstance3D
var rel = 0.0
var luz_pool: Array = []
var lampiao: OmniLight3D
var pronto = false
var toque = false
var inicio  ## tela inicial
var teste = {}
var on: Online = null      ## só existe no mundo compartilhado

func _ready() -> void:
	Rede.P = self; if Rede.dedicado: return
	process_priority = 1   # a câmera anda depois do herói (senão ele treme na tela)
	toque = OS.has_feature("mobile") or "--toque" in OS.get_cmdline_user_args()
	cam = Camera3D.new(); cam.fov = 38; cam.near = 1.0; cam.far = 140; add_child(cam); cam.current = true
	efe = Efeitos.new(); add_child(efe); Desenho.efe = efe; Desenho.guarda = {}; Desenho.acesos = []; Desenho.modelos = {}; hud = load("res://scripts/hud.gd").new(); hud.P = self; hud.process_priority = 2; add_child(hud)
	inicio = load("res://scripts/inicio.gd").new(); inicio.P = self; add_child(inicio)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--zona=") and not Jogo.viajando: Jogo.zona = a.get_slice("=", 1)
	mundo = Mundo.new(); mundo.name = "Mundo"; add_child(mundo)
	await inicio.passo(0.02, "Acordando"); await mundo.montar(inicio.passo)
	_npcs(); _recursos(); _grupos(); _entradas(); _saidas(); await inicio.passo(0.85, "Chamando as criaturas")
	for n in ["gente", "efeitos", "cavalo", "javali", "cervo", "lobo"]: Pecas.cena(n); await inicio.passo(0.9, "Chamando as criaturas")
	var vi = CanvasLayer.new(); vi.layer = -1; add_child(vi); var vr = TextureRect.new(); var vg = GradientTexture2D.new(); vg.fill = GradientTexture2D.FILL_RADIAL; vg.fill_from = Vector2(0.5, 0.5); vg.fill_to = Vector2(1.06, 1.0); vg.width = 128; vg.height = 128; vg.gradient = Gradient.new(); vg.gradient.set_color(0, Color(0.01, 0.01, 0.025, 0)); vg.gradient.set_offset(0, 0.42); vg.gradient.set_color(1, Color(0.01, 0.01, 0.025, 0.72))
	vr.texture = vg; vr.stretch_mode = TextureRect.STRETCH_SCALE; vr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; vr.set_anchors_preset(Control.PRESET_FULL_RECT); vr.mouse_filter = Control.MOUSE_FILTER_IGNORE; vi.add_child(vr)   # bordas escuras
	lampiao = OmniLight3D.new(); lampiao.light_color = Color("ffd2a0"); lampiao.omni_range = 7.5; lampiao.omni_attenuation = 1.3; lampiao.shadow_enabled = false; add_child(lampiao)
	mira_no = efe.aviso(Vector3.ZERO, 1, 0, 0, 0, Color("7fd8ff")); mira_no.visible = false
	anel_alvo = efe.en("anel", "sangue", Vector3.ZERO, Vector3.ONE, 0, {"forca": 1.3}); anel_alvo.visible = false
	for k in 5: var l = OmniLight3D.new(); l.omni_range = 9; l.light_energy = 0; l.shadow_enabled = false; add_child(l); luz_pool.append(l)
	pronto = true; foco = Vector3(2, 2, 6); get_tree().auto_accept_quit = false
	Jogo.mudou.connect(func(): if jogador: jogador.vestir())
	if Jogo.viajando: Jogo.viajando = false; hud.escurece(); inicio.queue_free(); comecar()
	else: inicio.menu()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--roteiro="): var s = load(a.get_slice("=", 1)).new(); s.P = self; add_child(s)

func comecar() -> void:
	Jogo.jogando = true; jogador = Jogador.new(); jogador.P = self; add_child(jogador); jogador.montar(); var p = Vector3(Jogo.lugar[0], 0, Jogo.lugar[1]) if Jogo.chega in ["", "="] else mundo.chegada(Jogo.chega); _negada = Jogo.chega; Jogo.chega = ""; p = mundo.perto_livre(p); p.y = mundo.chao(p.x, p.z); jogador.position = p; foco = p; Jogo.montado = false
	Jogo.zona = Mundo.zona.id; Jogo.vistas[Jogo.zona] = 1; if Mundo.eh_cidade(): Jogo.cidade = Jogo.zona; if not Jogo.visitadas.has(Jogo.zona): Jogo.visitadas.append(Jogo.zona); Jogo.aviso.emit("Cidade descoberta: " + Mundo.zona.nome, Color("ffd76a"))
	if Jogo.rumo == Jogo.zona: Jogo.rumo = ""
	if not Jogo.leva.is_empty(): jogador.energia = minf(Jogo.leva.energia, jogador.energia_max); jogador.estados = Jogo.leva.estados; jogador.recarga = Jogo.leva.recarga; if Jogo.leva.montado: jogador._monta_ja()
	Jogo.leva = {}
	if Rede.online: on = Online.new(); on.P = self; add_child(on); Rede.joga(Jogo.vaga); on.entra_base(); call_deferred("salva_tudo")
	else: salva_tudo()
	if Rede.motivo != "" and not Rede.online: Jogo.aviso.emit(Rede.motivo, Color("ff9a7a")); Rede.motivo = ""
	hud.entrar(); Jogo.confere_missao(); if Jogo.no_pouso and Jogo.missao == 0: hud.janela("fala", {"q": "abertura", "fim": func(): pass})
	lugar_atual = ""; if DisplayServer.get_name() != "headless": aquece_supremas([Jogo.habilidades().X])
func _notification(o: int) -> void:
	if o in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]: salva_tudo(); if o == NOTIFICATION_WM_CLOSE_REQUEST: Rede.encerra(); get_tree().quit()
	if o == NOTIFICATION_WM_GO_BACK_REQUEST:   # o botão Voltar do celular nunca fecha o jogo no meio da partida
		salva_tudo()
		if Jogo.jogando and hud: hud.voltar()
		elif is_instance_valid(inicio): inicio.voltar()
func salva_tudo() -> void:
	if not (jogador and Jogo.jogando) or Jogo.viajando: return
	var p: Vector3 = casa() if jogador.morto else (mundo.inst.volta if mundo.inst else jogador.position); Jogo.lugar = [p.x, p.z]; Jogo.zona = Jogo.cidade if jogador.morto else Mundo.zona.id; Jogo.vida_salva = jogador.vida if not jogador.morto else -1.0; Jogo.salvar()

func entra_coop(onde: Array) -> void:   ## o mundo cooperativo abriu ou me aceitou: recarrega o mapa já com os outros
	if jogador: Rede.casa = {}; salva_tudo()
	elif not Jogo.jogando: Jogo.carregar(Jogo.vaga)
	Rede.casa = {} if Rede.dono_aqui else {"zona": Jogo.zona, "lugar": Jogo.lugar.duplicate(), "chega": "=", "cidade": Jogo.cidade, "no_pouso": Jogo.no_pouso, "vida_salva": Jogo.vida_salva, "tempo": Jogo.tempo, "dia": Jogo.dia}
	if onde.size() == 3: Jogo.no_pouso = false; Jogo.zona = onde[0]; var a := randf() * TAU; var r := 28.0 if Rede.rival else 2.5; Jogo.lugar = [onde[1] + cos(a) * r, onde[2] + sin(a) * r]
	_recarrega()
func _recarrega() -> void: Jogo.chega = "="; Jogo.leva = {}; Jogo.jogando = false; Jogo.viajando = true; pronto = false; get_tree().call_deferred("reload_current_scene")
func vai_ate(nome: String, o: Array) -> void:   ## companheiro: aparece ao lado de quem está em outro lugar
	if jogador.morto or Jogo.viajando: return
	if jogador.fora_combate < 6: Jogo.aviso.emit("Em combate!", Color("ff8a6a")); return
	if hud.jan: hud.fechar()
	Jogo.no_pouso = false; if o[0] != Mundo.zona.id: Jogo.lugar = [o[1] + 2.0, o[2] + 1.5]; viajar(o[0], "="); return
	var era = mundo.inst != null; _fecha_inst(); hud.escurece(); jogador.parar(); jogador.position = mundo.perto_livre(Vector3(o[1] + 2.0, 0, o[2] + 1.5)); jogador.position.y = mundo.chao(jogador.position.x, jogador.position.z); foco = jogador.position; efe.chegada(jogador.position, "luz"); Som.toca("salto", 0.7); Jogo.aviso.emit("Você chegou até " + nome, Color("c8e8ff")); if era: on.entra_base()
func sai_do_mundo() -> void:
	if Rede.coop:   # volta para o próprio mundo, no lugar onde estava
		if jogador and Jogo.jogando and not Jogo.viajando: salva_tudo()
		Jogo.jogando = false; Rede.desliga(); Rede.fecha_mundo(); Jogo.carregar(Jogo.vaga); _recarrega(); return
	Jogo.jogando = false; Jogo.viajando = false; Rede.desliga(); Jogo.zona = "porto_ipe"; pronto = false; get_tree().call_deferred("reload_current_scene")   ## a ligação acabou: volta para a tela inicial
func troca_personagem() -> void:
	if Rede.coop: salva_tudo(); Rede.encerra()
	salva_tudo(); Jogo.jogando = false; Jogo.zona = "porto_ipe"; if Rede.online: Rede.manda(["larga"]); Rede._vaga = -1; Rede.fase = "conta"; Rede.grupo = 0; Rede.membros = []; Rede.guilda = {}
	get_tree().reload_current_scene()

# ----------------------------------------------------------------- viagem entre os mapas
var _negada := ""          ## saída recusada ou por onde se chegou: só vale de novo depois de se afastar
func _cor_zona(z: Dictionary) -> String: return "gelo" if z.tipo == "cidade" else ("vida" if z.t <= 2 else ("luz" if z.t <= 4 else "sangue"))
func _saidas() -> void:
	for s in mundo.saidas:
		var z: Dictionary = Mundo.zonas[s.para]; var d: Vector2 = Mundo.LADOS[s.l]; var p = Vector3(s.x, mundo.h(s.x, s.z), s.z); var no = Node3D.new(); add_child(no); no.position = p
		for q in [-2.3, 2.3]: var c = Pecas.inst("coluna_inteira"); c.position = Vector3(-d.y * q, mundo.h(s.x - d.y * q, s.z + d.x * q) - p.y, d.x * q); c.scale = Vector3.ONE * 0.85; no.add_child(c)
		efe.en("disco", _cor_zona(z), Vector3(0, 0.14, 0), Vector3(2.0, 1, 2.0), 0, {"pai": no, "forca": 0.9}); efe.en("coluna", _cor_zona(z), Vector3.ZERO, Vector3(1.7, 1.8, 1.7), 0, {"pai": no, "forca": 0.28}); mundo.luzes.append([p + Vector3(0, 1.6, 0), Dados.EL[_cor_zona(z)][0], false])
		baus.append({"no": no, "p": p, "t": z.t, "cheio": true, "tipo": "viagem", "r": 1.2, "s": s, "titulo": z.nome, "sub": "Cidade" if z.tipo == "cidade" else "Nível %s · %s" % [Dados.NIVEIS[z.t], Dados.PERIGO[z.t][0]], "cor": Dados.PERIGO[1 if z.tipo == "cidade" else z.t][1], "alt": 3.0, "rr": 1.4})
func _quer_passar(s: Dictionary) -> bool:   ## só cruzar a passagem a caminho de outro ponto não leva ninguém embora
	if jogador.ordem.get("tipo", "") in ["coletar", "bater", "esfolar", "pegar"]: return false
	return jogador.caminho.is_empty() or Vector2(jogador.caminho[-1].x - s.x, jogador.caminho[-1].z - s.z).length() < 3.0
func passa(s: Dictionary) -> void:
	var z: Dictionary = Mundo.zonas[s.para]; _negada = s.l
	if Jogo.no_pouso: Jogo.aviso.emit("Primeiro siga a estrada até Porto Ipê", Color("ffd0a0")); return
	if z.t >= 5 and z.tipo != "cidade" and not Jogo.avisou_mortal: jogador.parar(); hud.janela("mortal", s); return
	viajar(s.para, Mundo.OPOSTO[s.l])
func viajar(para: String, lado := "C") -> void:
	if Jogo.viajando: return
	_fecha_inst(); if not jogador.morto: Jogo.leva = {"energia": jogador.energia, "estados": jogador.estados.duplicate(true), "recarga": jogador.recarga.duplicate(), "montado": Jogo.montado}; for k in Jogo.leva.estados: Jogo.leva.estados[k] = [Jogo.leva.estados[k][0], Jogo.leva.estados[k][1], null]
	Jogo.vida_salva = jogador.vida; Jogo.zona = para; Jogo.chega = lado; Jogo.salvar(); Rede.manda(["fora"]); Jogo.viajando = true; pronto = false; Som.toca("galope" if Jogo.montado else "salto", 0.7); get_tree().call_deferred("reload_current_scene")
func preco_viagem(para: String) -> int: return 40 + 30 * (Mundo.caminho_zonas(Mundo.zona.id, para).size() - 1)
func viagem_paga(para: String) -> void:
	var p = preco_viagem(para)
	if Jogo.leva_carga(): Jogo.aviso.emit("Carga de comércio só viaja a pé ou montada", Color("ff8a6a")); Som.toca("erro"); return
	if not mundo.na_cidade(jogador.position): Jogo.aviso.emit("As caravanas saem das cidades", Color("ff8a6a")); Som.toca("erro"); return
	if Jogo.reis < p: Jogo.aviso.emit("Réis insuficientes", Color("ff8a6a")); Som.toca("erro"); return
	Jogo.reis -= p; Som.toca("moeda"); viajar(para)
func _leva_ate(para: String) -> Dictionary:   ## saída que aproxima da zona pedida
	var c = Mundo.caminho_zonas(Mundo.zona.id, para); if c.size() < 2: return {}
	for s in mundo.saidas: if s.para == c[1]: return {"p": Vector3(s.x, mundo.h(s.x, s.z), s.z), "alt": 3.4}
	return {}

# ----------------------------------------------------------------- povoar
const ROUPAS := {"bancada": ["peito_couro", "couro", "", 3], "forja": ["peito_nu", "couro", "avental", 3], "fornalha": ["peito_couro", "couro", "avental", 2], "serraria": ["peito_couro", "couro", "avental", 2], "curtume": ["peito_couro", "couro", "avental", 3], "tear": ["peito_pano", "pano", "", 4], "cantaria": ["peito_couro", "couro", "avental", 1], "estabulo": ["peito_couro", "couro", "", 2], "casa_c": ["peito_pano", "pano", "avental", 2], "sitio": ["peito_couro", "pano", "", 3], "arena": ["peito_placa", "placa", "", 4], "mercado": ["peito_pano", "pano", "", 5], "banco": ["peito_pano", "pano", "", 6], "casa_torre": ["peito_pano", "pano", "", 5], "prefeitura": ["peito_pano", "pano", "", 6]}
func fora_npc(of: String) -> Array:
	if of == "bancada": return [Mundo.pouso.x + 2.0, Mundo.pouso.y + 2.6, 0.7]
	if of == "sitio": return [mundo.dados.sitio[0] + 3.4, mundo.dados.sitio[1] + 16.6, 0.3]
	for e in mundo.dados.entradas: if e.tipo == "arena": return [e.x + 1.0, e.z + 3.2, 0.4]
	return [0, 0, 0]
func _npcs() -> void:
	if not Mundo.eh_cidade(): _baus_mundo(); return
	var k = 0; var ar: bool = mundo.dados.entradas.any(func(e): return e.tipo == "arena")
	for of in Dados.OFICINAS:
		if not Mundo.eh_porto() and of in ["bancada", "sitio"] or of == "arena" and not ar: continue
		var o: Array = fora_npc(of) if of in ["bancada", "sitio", "arena"] else mundo.dados.objetos[of][0]; var y: float = o[2]; var d = {"casa_torre": 4.6, "prefeitura": 5.2, "banco": 5.4, "mercado": 3.4, "bancada": 0.0, "sitio": 0.0, "arena": 0.0}.get(of, 3.6) as float; var p = Vector3(o[0] + sin(y) * d, 2, o[1] + cos(y) * d); p = mundo.perto_livre(p)
		var n = Node3D.new(); p.y = mundo.chao(p.x, p.z); n.position = p; n.rotation.y = y; add_child(n); var c = Pecas.cena("gente").instantiate(); n.add_child(c); var r: Array = ROUPAS[of]; var pe = Dados.pessoa(Mundo.zona.id, of); var fem: bool = pe[1]; var mx = k + Mundo.zona.gx * 3
		var v = {"cabelo": (["cabelo_coque", "cabelo_longo"][mx % 2] if fem else "cabelo_curto"), "cor_cabelo": [1, 0, 5, 2, 4, 1, 0, 5][mx % 8], "barba": not fem and mx % 3 != 0, "pele": [1, 3, 2, 0, 4][mx % 5], "extra": [r[2]] if r[2] != "" else [], "t": 1}
		var eq = {"pes": {"id": "pes_" + r[1], "t": r[3]}}; if r[0] != "peito_nu": eq["peito"] = {"id": r[0], "t": r[3]}
		if of == "casa_torre": eq["cabeca"] = {"id": "cabeca_pano", "t": 5}
		Jogador.pinta(c, v, eq); var a = Pecas.anima(c); a.play("parado_l"); a.seek(k * 0.37, true); mundo.solida(p, true); npcs.append({"no": n, "of": of, "p": p, "r": 2.4, "anim": a, "nome": pe[0], "titulo": Dados.OFICINAS[of][0] if of != "arena" or Mundo.eh_porto() else "Arena"}); k += 1
	for g in [[4.0, 40.5, 0], [-4.0, 40.5, 0], [4.0, -40.5, PI], [-4.0, -40.5, PI], [40.5, 4.0, PI / 2], [40.5, -4.0, PI / 2], [-40.5, 4.0, -PI / 2], [-40.5, -4.0, -PI / 2]]:
		var n = Node3D.new(); n.position = Vector3(g[0], 2, g[1]); n.rotation.y = g[2]; add_child(n); var c = Pecas.cena("gente").instantiate(); n.add_child(c); var eq = {"cabeca": {"id": "cabeca_placa", "t": 4}, "peito": {"id": "peito_placa", "t": 4}, "pes": {"id": "pes_placa", "t": 4}, "capa": {"id": "capa", "t": 4}, "arma": {"id": "espada_a", "t": 3}, "mao2": {"id": "escudo_b", "t": 4}}
		Jogador.pinta(c, {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": false, "pele": 1}, eq); Jogador.arma(c.find_children("*", "Skeleton3D", true, false)[0], eq, {}); var a = Pecas.anima(c); a.play("parado" + Jogador.pegada(eq)); a.seek(randf(), true); npcs.append({"no": n, "of": "", "p": n.position, "r": 2.4, "anim": a, "nome": "Guarda", "titulo": ""})
	_baus_mundo()
func _baus_mundo() -> void:
	for b in mundo.dados.baus: var i = Pecas.inst("bau"); i.position = Vector3(b[0], mundo.h(b[0], b[1]), b[1]); i.rotation.y = randf() * TAU; add_child(i); baus.append({"no": i, "p": i.position, "t": int(b[2]), "cheio": true, "volta": 0.0, "tipo": "bau", "r": 1.7})
var _ri = 0
func _recursos() -> void:
	mundo.recursos = mundo.recursos.filter(func(r): return mundo.saidas.all(func(s): return Vector2(s.x - r.p.x, s.z - r.p.z).length() > 5.0))   # nada para colher em cima da passagem: ninguém viaja sem querer
	for r in mundo.recursos:
		r["i"] = _ri; _ri += 1
		r.tot = 4 + (2 if r.id == "madeira" else 0); r.cheio = r.tot; var n = MeshInstance3D.new(); n.mesh = malha_rec(r); n.position = r.p; n.rotation.y = r.g; n.scale = Vector3.ONE * r.e; n.visibility_range_end = 75; mundo.add_child(n); r.no = n; _veio(r); if r.id == "peixe": n.create_tween().set_loops().tween_property(n, "rotation:y", TAU, 9.0).as_relative()
const COR_ENC := [Color.WHITE, Color("5affa0"), Color("5ab4ff"), Color("d070ff"), Color("ffc84a")]
func _veio(r: Dictionary) -> void:   ## de vez em quando nasce encantado: rende essência e mais aprendizado. O sorteio muda a cada hora e é igual para todos no mapa
	r["enc"] = 0; if r.id == "peixe" or r.t < 2: return
	var s: float = absi(hash([Mundo.zona.id, r.i, int(Jogo.agora() / 3600.0)])) % 10000 / 10000.0; r.enc = 4 if s < 0.002 else (3 if s < 0.010 else (2 if s < 0.035 else (1 if s < 0.10 else 0))); _brilha(r)
func _brilha(r: Dictionary) -> void:
	var no: MeshInstance3D = r.no; if is_instance_valid(r.get("fx")): r.fx.queue_free()
	r["fx"] = null; if r.enc == 0 or r.cheio <= 0: no.material_overlay = null; return
	var c: Color = COR_ENC[r.enc]; var s = ShaderMaterial.new(); s.shader = load("res://shaders/encanto.gdshader"); s.set_shader_parameter("ruido", Efeitos.RU); s.set_shader_parameter("forca", 0.30 + 0.12 * r.enc); s.set_shader_parameter("cor", c); no.material_overlay = s
	var f: CPUParticles3D = efe.faiscas(Vector3(0, 0.6, 0), c, 5 + 2 * r.enc, 0.9, 2.2, 0.12, {"laco": true, "junto": 0.0, "grav": 0.5, "raio": 0.9, "pai": no}); f.visibility_range_end = 40; r.fx = f
func malha_rec(r: Dictionary) -> Mesh: return Pecas.malha("cardume" if r.id == "peixe" else "%s_%d" % [r.id, r.t])
func colheu(r: Dictionary) -> void:
	r.cheio -= 1; if r.id == "peixe": if r.cheio <= 0: r.volta = 120.0; r.no.visible = false
	if r.id == "peixe" and on: on.colheu(r)
	if r.id == "peixe": return
	var t = create_tween(); t.tween_property(r.no, "scale", Vector3.ONE * r.e * 0.94, 0.06); t.tween_property(r.no, "scale", Vector3.ONE * r.e, 0.14)
	if r.cheio <= 0: r.volta = 90.0 + 25.0 * r.t; esgota(r); efe.poeira(r.p, 8, 1.0); Som.toca("madeira_2" if r.id == "madeira" else "pedra_2", 0.9)
	if on: on.colheu(r)
func esgota(r: Dictionary) -> void:
	if r.get("enc", 0) > 0: _brilha(r)
	if r.id == "peixe": r.no.visible = false
	else: r.no.mesh = Pecas.malha({"madeira": "toco", "fibra": "fibra_vazia"}.get(r.id, "pedra_vazia"))
func _grupos() -> void:
	for m in mundo.dados.criaturas:
		var g: Dictionary = m.merged({"vivos": 0, "volta": 0.0, "ativo": false}); if g.has("chefe") and not g.get("mini", false) and not Mundo.eh_porto(): g.t = mini(8, Mundo.zona.t + 1)   # guardiões acompanham o mapa
		g["i"] = grupos.size(); grupos.append(g)
func _nasce(g: Dictionary) -> void:
	g.ativo = true
	for k in int(g.n):
		var c = Criatura.new(); c.P = self; var p = Vector3(g.x, 0, g.z)
		if not g.has("chefe"): var a = k * TAU / g.n + g.x; p += Vector3(cos(a), 0, sin(a)) * randf_range(1.5, g.r * 0.6); p = mundo.perto_livre(p, 4)
		p.y = mundo.chao(p.x, p.z); c.position = p; c.rotation.y = randf() * TAU; add_child(c); c.montar(g.tipo, int(g.t), g, k); criaturas.append(c); if on: on.novo_bicho(c, g, k); c.vida_max *= on.vida_extra(g); c.vida = c.vida_max
	g.vivos = int(g.n)
func criatura_caiu(c: Criatura) -> void:
	var g = c.grupo; g.vivos -= 1; if g.vivos <= 0: g.volta = (75.0 if c.chefe == "" else 420.0) if not g.has("inst") else 1e9
	if on and not c.fantoche: on.bicho_morreu(c); if g.vivos <= 0: on.grupo_caiu(g)
	var era: bool = alvo == c; if era: alvo = null
	if mundo.inst and g.has("inst"): mundo.inst.caiu(c)
	if c.tipo == "rival": jogador.ordem = {}; return
	if on and not on.ganho(c): return
	var parte: float = 1.0 / maxf(1.0, c.partic.size()) if on else 1.0; var mini: bool = g.get("mini", false)
	var J = jogador; var t = c.t; Jogo.conta("matar", c.tipo, 1, t); var x = 9.0 * pow(1.62, t - 1) * (5.0 if c.lider else ((30.0 if not mini else 10.0) if c.chefe != "" else 1.0)); if Jogo.equip.has("arma"): Jogo.xp(Dados.linha(Jogo.equip.arma.id), x)
	for s in ["cabeca", "peito", "pes"]: if Jogo.equip.has(s): Jogo.xp(Dados.talento_de(Jogo.equip[s].id), x * 0.4)
	var r = 4.0 * pow(1.9, t - 1) * randf_range(0.7, 1.4) * (6.0 if c.lider else ((60.0 if not mini else 16.0) if c.chefe != "" else 1.0)) * parte; Jogo.reis += r; hud.numero(c.position + Vector3(0, 1.2, 0), "+%d réis" % r, Color("ffd76a"), 0.9)
	if c.lider and c.grupo.has("id"): Jogo.conta("lider", c.grupo.id, 1, t)
	if c.lider: ganha("essencia", t, randi_range(2, 4))
	elif randf() < 0.10: ganha("essencia", t, 1)
	if randf() < (0.05 if not c.lider else 0.5): _peca(t, 0)
	if randf() < 0.07: ganha(["comida", "pocao_vida"].pick_random(), t, 1)
	if c.tipo == "cacador" and randf() < 0.4: _peca(t, 1 if randf() < 0.3 else 0)
	if c.chefe != "" and not mini:
		Jogo.conta("chefe", c.tipo if Mundo.eh_porto() else "g_" + c.tipo, 1, t); var tp = 6 if Mundo.eh_porto() else t; ganha("essencia", tp, 12); if not Mundo.eh_porto(): ganha("reliquia", tp, randi_range(2, 4))
		for k in 2: _peca(tp - (randi() % 2), randi_range(1, 2))
		Jogo.fama(25); Som.toca("missao"); treme(1.0); Jogo.aviso.emit("%s foi derrotado!" % c.chefe, Color("ffd76a"))
	if era:   # caiu quem eu mirava: o próximo já fica marcado, mas só apanha quando eu tocar
		if J.ordem.has("alvo") and is_same(J.ordem.alvo, c): J.ordem = {}
		var pr: Criatura = null; for o in criaturas: if not o.morto and o.alvo == J and (pr == null or J.dist(o) < J.dist(pr)) and J.dist(o) < 12: pr = o
		if pr: mira(pr)
func ganha(id: String, t: int, n: int) -> void: var k = Jogo.por(id, t, n); if k > 0: Jogo.ganhou.emit({"id": id, "t": t}, k)
func _peca(t: int, e: int) -> void:
	var L = []; var rara = randf() < 0.22 + 0.12 * e
	for l in Dados.ARMAS: for v in 8: var x = "%s_%s" % [l, Itens.FORMAS[v]]; if (v > 0) == rara and Dados.nivel_min(x) <= t: L.append(x)
	for p in Dados.PARTES: for m in Dados.TIPOS_ARM: for x in Dados.conjunto(p, m): if (Itens.conj(x) > 0) == rara and Dados.nivel_min(x) <= t: L.append(x)
	if L.is_empty(): L = ["espada_a"]
	var id: String = L.pick_random(); var q = 2 if randf() < 0.12 else (1 if randf() < 0.4 else 0); if Jogo.por(id, t, 1, e, q) > 0: Jogo.ganhou.emit({"id": id, "t": t, "e": e, "q": q}, 1); Som.toca("item")

func cura_aliado(a: Ator, r: float, v: float) -> void:   ## magia de cura de alguém do grupo ou da guilda
	if on and a is Outro and jogador and not jogador.morto and on.amigo(a) and jogador.dist(a) <= r + 0.5: jogador.curar(v); efe.cura(jogador.position, 0.8)
func perto_pessoa(c: Node3D) -> Ator:
	var m: Ator = null if jogador.morto or mundo.na_cidade(jogador.position) or jogador.estados.has("oculto") else jogador
	for o in on.gente.values(): if not o.morto and not o.estados.has("oculto") and not mundo.na_cidade(o.position) and (m == null or c.dist(o) < c.dist(m)): m = o
	return m
func _caiu_online(de: Ator) -> void:   ## no mundo compartilhado o que cai fica no chão para quem chegar primeiro
	Jogo.contagem.mortes += 1; var t = 0 if mundo.na_cidade(jogador.position) else Mundo.faixa(jogador.position.x, jogador.position.z); var perdeu = ""; var reis = 0.0; var L = []; var onde = mundo.inst.volta if mundo.inst else jogador.position; var gente: bool = de is Outro
	if mundo.inst and mundo.inst.tipo == "arena": perdeu = "Na arena ninguém perde nada. Tente de novo quando quiser."; t = 0
	if t >= 3: reis = floorf(Jogo.reis * (0.1 if t < 5 else 0.2)); if t < 5 or gente: Jogo.reis -= reis
	if t in [3, 4]: perdeu = "Você perdeu %s réis." % Dados.dinheiro(reis)
	if t >= 5:
		L = Jogo.mochila.duplicate(true); Jogo.mochila.clear(); perdeu = "Sua mochila ficou %s. Qualquer um pode pegar." % ("na porta da masmorra" if mundo.inst else "onde você caiu")
		if gente: L.append_array(Jogo.equip.values().duplicate(true)); Jogo.equip = {}; perdeu = "%s levou %s réis e tudo o que você vestia ficou no chão." % [de.nome, Dados.dinheiro(reis)]
	Rede.manda(["morri", reis if gente else 0, L, Mundo.zona.id, onde.x, onde.z]); hud.morreu(de.nome if is_instance_valid(de) else "", perdeu); Jogo.mudou.emit(); Jogo.salvar()
func _caiu_coop(de: Ator) -> void:   ## entre amigos ninguém perde a mochila: contra gente não se perde nada, contra criaturas só um pouco de réis
	Jogo.contagem.mortes += 1; var gente: bool = de is Outro; var perdeu = "Luta entre jogadores: nada foi perdido." if gente else ""; var t = Mundo.faixa(jogador.position.x, jogador.position.z)
	if not gente and t >= 3 and not (mundo.inst and mundo.inst.tipo == "arena"): var v = floorf(Jogo.reis * 0.1); Jogo.reis -= v; perdeu = "Você perdeu %s réis." % Dados.dinheiro(v)
	Rede.manda(["morri", 0, [], Mundo.zona.id, jogador.position.x, jogador.position.z]); hud.morreu(de.nome if is_instance_valid(de) else "", perdeu); Jogo.mudou.emit(); Jogo.salvar()
func jogador_caiu(de: Ator) -> void:
	if on and Rede.coop: _caiu_coop(de); return
	if on: _caiu_online(de); return
	Jogo.contagem.mortes += 1; var t = Mundo.faixa(jogador.position.x, jogador.position.z); var perdeu = ""
	if mundo.inst and mundo.inst.tipo == "arena": perdeu = "Na arena ninguém perde nada. Tente de novo quando quiser."
	if t in [3, 4]: var v = Jogo.reis * 0.1; Jogo.reis -= v; perdeu = "Você perdeu %s réis." % Dados.dinheiro(v)
	if t >= 5 and Jogo.mochila.size() > 0: var onde = mundo.inst.volta if mundo.inst else jogador.position; Jogo.tumulo = {"x": onde.x, "z": onde.z, "itens": Jogo.mochila.duplicate(true), "zona": Mundo.zona.id}; Jogo.mochila.clear(); perdeu = "Sua mochila ficou %s." % ("na porta da masmorra" if mundo.inst else "onde você caiu") + " Volte para buscá-la!"; _tumulo()
	hud.morreu(de.nome if is_instance_valid(de) else "", perdeu); Jogo.mudou.emit()
var tumulo_no: Node3D
func _tumulo() -> void:
	if tumulo_no: tumulo_no.queue_free(); tumulo_no = null
	if not Jogo.tumulo_aqui(): return
	tumulo_no = Pecas.inst("bau"); tumulo_no.position = Vector3(Jogo.tumulo.x, mundo.h(Jogo.tumulo.x, Jogo.tumulo.z), Jogo.tumulo.z); add_child(tumulo_no); efe.en("coluna", "luz", Vector3.ZERO, Vector3(0.7, 5, 0.7), 0, {"pai": tumulo_no, "forca": 0.8})
func renascer() -> void:
	if on and not Jogo.equip.has("arma"): Jogo.equip["arma"] = Jogo.it(Jogo.primeira + "_a", 1); Jogo.equip["peito"] = Jogo.it("peito_couro", 1); Jogo.equip["pes"] = Jogo.it("pes_couro", 1); Jogo.mudou.emit()   # ninguém recomeça de mãos vazias
	jogador.morto = false; jogador.vida = jogador.vida_max * 0.6; jogador.energia = jogador.energia_max; jogador.anim.play(jogador.gesto_de("parado")); ir_cidade()
func renasce_junto() -> void:
	var o := 0; for x in Rede.quem: if x[0] != Rede.eu and not x[5] and (o == 0 or x[6]): o = x[0]
	if o == 0: renascer(); return
	jogador.morto = false; jogador.vida = jogador.vida_max * 0.6; jogador.energia = jogador.energia_max; jogador.anim.play(jogador.gesto_de("parado")); jogador.fora_combate = 99; Rede.manda(["onde", o])
func casa() -> Vector3: return Vector3(Mundo.pouso.x - 2.5, 0, Mundo.pouso.y + 1.5) if Jogo.no_pouso else Vector3(0, 0, 6.5)
func ir_cidade() -> void:
	var era = mundo.inst != null; _fecha_inst(); if Mundo.zona.id != Jogo.cidade: viajar(Jogo.cidade); return
	hud.escurece(); hud.barra_acao("", 0); jogador.position = mundo.perto_livre(casa()); jogador.position.y = mundo.chao(jogador.position.x, jogador.position.z); jogador.parar(); foco = jogador.position; efe.chegada(jogador.position, "luz"); Som.toca("vida"); if on and era: on.entra_base()

# ----------------------------------------------------------------- masmorras, arena e sítio
var sitio: Sitio
var FIM1: int = Dados.MISSOES.size() - Saga.MISSOES.size()
const VENDAVAL := Vector2(-52, -98)
func _entradas() -> void:
	if Mundo.eh_porto(): sitio = Sitio.new(); sitio.P = self; add_child(sitio)
	if Mundo.zona.id == "lumiar" and not mundo.dados.entradas.any(func(e): return e.tipo == "vendaval"): mundo.dados.entradas.append({"tipo": "vendaval", "nome": "Olho do Vendaval", "t": 8, "reg": 3, "x": VENDAVAL.x, "z": VENDAVAL.y})
	for e in mundo.dados.entradas:
		var p = Vector3(e.x, mundo.h(e.x, e.z), e.z); var n: Node3D = Pecas.inst("arquibancada" if e.tipo == "arena" else "entrada", Dados.TEMAS[int(e.get("reg", 0))].cor if e.tipo != "trono" else Color("4a4654")); n.position = p + (Vector3(0, 0, -1.4) if e.tipo == "arena" else Vector3.ZERO); add_child(n)
		if e.tipo == "arena": continue
		mundo.luzes.append([p + Vector3(0, 2.0, 1.2), Color("a07aff") if e.tipo != "trono" else Color("ff5a3a"), false])
		baus.append({"no": n, "p": p + Vector3(0, 0, 2.4), "t": int(e.t), "cheio": true, "tipo": "entrada", "r": 2.0, "e": e, "titulo": e.nome, "alt": 3.4, "rr": 1.6})
func entrar(e: Dictionary) -> void:
	if on: jogador.parar(); on.pede_inst(e)
	else: entra_ja(e)
func entra_ja(e: Dictionary) -> void:
	jogador.parar(); if Jogo.montado: jogador.desmontar()
	_fecha_inst(); var i = Instancia.new(); i.P = self; add_child(i); mundo.inst = i; Mundo.nivel_inst = int(e.t) if e.tipo != "arena" else 1; i.volta = mundo.perto_livre(Vector3(e.x, 0, e.z + 4.5)); if on: seed(on.semente)
	i.montar(e); randomize(); hud.escurece(); jogador.position = Vector3(i.comeco.x, 2, i.comeco.z); foco = jogador.position; Som.toca("terra", 0.7); hud.lugar(i.nome, "Arena" if e.tipo == "arena" else ("Fenda" if e.tipo == "fenda" else "Masmorra") + " · Nível " + Dados.NIVEIS[int(e.t)], Color("ffd76a")); lugar_atual = nome_lugar(jogador.position) + Dados.PERIGO[Mundo.nivel_inst][0]; _g = 0
	if e.tipo == "arena": jogador.estados.clear(); jogador.vida = jogador.vida_max; jogador.energia = jogador.energia_max; jogador.recarga.clear()
func sair() -> void:
	if mundo.inst == null: return
	var v: Vector3 = mundo.inst.volta; _fecha_inst(); hud.escurece(); jogador.parar(); jogador.position = Vector3(v.x, mundo.chao(v.x, v.z), v.z); foco = jogador.position; Som.toca("terra", 0.6); lugar_atual = ""; salva_tudo(); if on: on.entra_base()
func _fecha_inst() -> void: if mundo.inst: mundo.inst.desfaz(); mundo.inst = null; Mundo.nivel_inst = 1
func duelo(k: int, treino := false) -> void:
	var R: Array = Dados.RIVAIS[k]; for e in mundo.dados.entradas: if e.tipo == "arena": entrar({"tipo": "arena", "nome": R[0], "t": clampi(int(Jogo.numeros().forca / 100.0), 1, 8) if treino else R[3], "x": e.x, "z": e.z, "rival": k, "treino": treino}); return

# ----------------------------------------------------------------- combate
func contra(a: Ator) -> Array:
	if a.lado == 1: return [jogador] if jogador and not jogador.morto and not mundo.na_cidade(jogador.position) else []
	if a is Outro: return []
	return criaturas.filter(func(c): return not c.morto and c.fase != "volta") + (on.hostis() if on else [])
func _acerta(a: Ator, o: Ator, h: Dictionary, p: Vector3) -> void:
	if on: on.ponto = p
	a.bater(o, h.get("dano", 1.0), h); if on and Online.longe(o): return
	if o.morto or not is_instance_valid(o): return
	if h.has("puxa"): desloca(o, p, h.puxa)
	if h.has("empurra"): desloca(o, o.position * 2 - p, h.empurra)
func desloca(o: Ator, p: Vector3, n: float) -> void:
	if o is Criatura and o.chefe != "": return
	var v = p - o.position; v.y = 0; v = v.limit_length(minf(n, maxf(0, v.length() - 0.8))); var q = o.position + v; if not mundo.cabe(q): return
	var t = create_tween(); t.tween_property(o, "position:x", q.x, 0.22).set_ease(Tween.EASE_OUT); t.parallel().tween_property(o, "position:z", q.z, 0.22).set_ease(Tween.EASE_OUT)
func atinge_circulo(a: Ator, p: Vector3, r: float, h: Dictionary, ja = null) -> int:
	var n = 0
	for o in contra(a):
		if ja != null and ja.has(o): continue
		if Vector2(o.position.x - p.x, o.position.z - p.z).length() <= r + o.raio:
			n += 1
			if ja != null: ja[o] = 1
			_acerta(a, o, h, p)
	return n
func atinge_cone(a: Ator, h: Dictionary) -> void:
	for o in contra(a):
		var v = Vector2(o.position.x - a.position.x, o.position.z - a.position.z); var d = v.length()
		if d > h.alc + o.raio: continue
		if d < 1.0 + o.raio or absf(angle_difference(atan2(v.x, v.y), a.rotation.y)) < deg_to_rad(h.ang) + atan2(o.raio, d): _acerta(a, o, h, a.position)
# ----------------------------------------------------------------- habilidades supremas
var supremos: Array = []
func suprema(a: Ator, h: Dictionary, p: Vector3) -> void:   ## habilidade do botão X: solta e segue o jogo, sem câmera nem trava
	var t0 = Time.get_ticks_msec(); var J: Dictionary = Golpes.jogo(h.sup); var S = Supremo.new(); S.dono = a; S.segue = J.get("segue", false); S.position = p if J.get("alvo", false) else a.position; S.rotation.y = a.rotation.y
	S.perto = Vector3(sin(PI / 4), 0, cos(PI / 4)).rotated(Vector3.UP, -a.rotation.y); S.leve = Jogo.opcoes.get("efeitos", 1.0) < 0.7
	S.terreno(mundo.chao, 11.0, 24); add_child(S); Golpes.monta(S, h.sup, Vector2(p.x - a.position.x, p.z - a.position.z).length() / h.alc if h.alc > 0 else 1.0); var lg: float = Golpes.longe; supremos = supremos.filter(func(x): return is_instance_valid(x)); supremos.append(S)
	if supremos.size() > 6: supremos.pop_front().queue_free()
	var lugar = func(x: float, z: float) -> Vector3: var q: Vector3 = S.global_transform * Vector3(x, 0, z); q.y = mundo.chao(q.x, q.z); return q
	for g in J.golpes: S.marca(g[0], func():
		var q: Vector3 = lugar.call(g[1], g[2] * lg); if g[4] >= 1.2 and jogador and Vector2(q.x - jogador.position.x, q.z - jogador.position.z).length() < 14: treme(0.35)
		if not is_instance_valid(a): return
		var f := {"el": h.el, "dano": g[4]}; if g[5] != null: f["est"] = g[5]
		if g[6] > 0: f["puxa"] = g[6]
		elif g[6] < 0: f["empurra"] = -g[6]
		if g.size() > 7: f["suga"] = g[7]
		no_golpe = true; atinge_circulo(a, q, g[3], f); no_golpe = false)
	for x in J.sons: S.marca(x[0], func(): Som.toca(x[1], x[2], lugar.call(0, h.alc * 0.6 * lg if not J.get("alvo", false) and not S.segue else 0.0), 0.05))
	S.vai(S.F0); S.anda = true
	if teste.has("tempo"): print("golpe ", h.sup, " montado em ", Time.get_ticks_msec() - t0, " ms, camadas ", S.L.size())
func aquece_supremas(so: Array) -> void:   ## desenha um pouco da habilidade atrás da tela de carga, para não engasgar na primeira vez
	for id in so:
		var h: Dictionary = Dados.HAB[id]; var S = Supremo.new(); S.leve = true; S.position = foco; S.scale = Vector3.ONE * 0.02; S.terreno(mundo.chao, 6.0, 4); add_child(S); Golpes.monta(S, h.sup)
		for l in S.find_children("*", "OmniLight3D", true, false): l.light_color = Color.BLACK
		for k in 5:
			S.vai(lerpf(S.F0 + 2, S.F1 - 8, k / 4.0)); await get_tree().process_frame
			if not is_instance_valid(S): return
		S.free()

func cai_area(a: Ator, p: Vector3, h: Dictionary) -> void:
	var fx: String = h.get("fx", ""); var atraso: float = 0.22 if fx == "espada" else h.get("atraso", 0.0)
	Desenho.cai(self, p, h, atraso)
	if atraso > 0:
		if a.lado == 0 and fx != "meteoro": efe.aviso(p, h.r, atraso, 0, 0, Dados.EL[h.el][0])
		quedas.append({"t": atraso, "a": a, "p": p, "h": h}); return
	_cai(a, p, h)
func _cai(a: Ator, p: Vector3, h: Dictionary) -> void:
	efe._marca_chao(p, h.r, h.el); atinge_circulo(a, p, h.r, h)
	if h.r > 3: treme(0.6)
	if h.get("atraso", 0) > 0: Som.toca("explosao" if h.el == "fogo" else h.som, 1.0, p)
func atira(a: Ator, y: float, h: Dictionary) -> void:
	var n = Desenho.tiro(self, h); n.position = a.position + Vector3(sin(y) * 0.6, 0.25 if h.get("fx", "") == "pedras" else 1.1, cos(y) * 0.6); n.rotation.y = y
	var fx = null; if h.get("fura", false) and (h.get("tam", 0.35) >= 1.2 or h.get("grande", false)) and h.vel > 16: fx = Desenho.feixe(self, n.position, h.el, clampf(h.tam * 0.75, 0.6, 1.8)); Desenho.bate(self, n.position, h.el, 1.8); treme(0.5); Som.toca("feixe", 1.0, n.position)
	tiros.append({"no": n, "fx": fx, "de": a.position, "a": a, "y": y, "h": h, "d": 0.0, "ja": {}, "p": 0.0, "lado": a.lado})
func corrente(a: Ator, p: Vector3, h: Dictionary) -> void:
	var de = a.position + Vector3(0, 1.2, 0); var ja = {}; var c = p; var r: float = 3.5
	for k in int(h.saltos) + 1:
		var m: Ator = null; for o in contra(a): if not ja.has(o) and Vector2(o.position.x - c.x, o.position.z - c.z).length() < r and (m == null or o.position.distance_to(c) < m.position.distance_to(c)): m = o
		if m == null: break
		ja[m] = 1; var q = m.position + Vector3(0, m.alt_corpo * 0.6, 0); efe.relampago(de, q, h.el); de = q; c = m.position; r = h.r; _acerta(a, m, h, c)
	if ja.is_empty(): efe.relampago(de, p, h.el); efe.estouro(p, 1.0, h.el)
func zona(a: Ator, p: Vector3, h: Dictionary) -> void:
	Desenho.zona(self, p, h); zonas.append({"a": a, "p": p, "h": h, "t": h.dur, "q": 0.1, "fx": 0.0})
func treme(v: float) -> void: tremor = maxf(tremor, v)
func _combate(d: float) -> void:
	for q in quedas.duplicate(): q.t -= d; if q.t <= 0: quedas.erase(q); if is_instance_valid(q.a): _cai(q.a, q.p, q.h)
	for z in zonas.duplicate():
		z.t -= d; z.q -= d; z.fx -= d; var h: Dictionary = z.h; if not is_instance_valid(z.a): zonas.erase(z); continue
		if z.fx <= 0:
			z.fx = 0.5
			match h.get("fx", ""):
				"raios": Som.toca("raio", 0.4, z.p)
				"tremor": tremor = maxf(tremor, 0.22)
		if z.q <= 0: z.q += h.passo; atinge_circulo(z.a, z.p, h.r, h)
		if z.t <= 0: zonas.erase(z)
	for t in tiros.duplicate():
		var h: Dictionary = t.h; var n: Node3D = t.no; if not is_instance_valid(t.a): if t.get("fx") != null and is_instance_valid(t.fx): t.fx.queue_free()
		if not is_instance_valid(t.a): n.queue_free(); tiros.erase(t); continue
		if h.get("guia", false):
			var m = h.get("alvo"); if m == null or not is_instance_valid(m) or m.morto: m = null; if not h.has("alvo"): for o in contra(t.a): if not t.ja.has(o) and n.position.distance_to(o.position) < 9 and (m == null or n.position.distance_to(o.position) < n.position.distance_to(m.position)): m = o
			if m: t.y = rotate_toward(t.y, atan2(m.position.x - n.position.x, m.position.z - n.position.z), d * (30.0 if h.has("alvo") else 5.0))
		var passo: float = h.vel * d; t.d += passo; Desenho.passa(n, d); n.position += Vector3(sin(t.y), 0, cos(t.y)) * passo; n.rotation.y = t.y; n.position.y = lerpf(n.position.y, mundo.chao(n.position.x, n.position.z) + (0.1 if h.get("fx", "") == "pedras" else 1.1), minf(1, d * 8)); var fim: bool = t.d > h.alc
		if t.get("fx") != null and is_instance_valid(t.fx): Desenho.estica(t.fx, n.position)
		if h.get("fx", "") == "pedras": t.p -= passo; if t.p <= 0: t.p = 0.85; Desenho.passo_chao(self, n.position - Vector3(0, 0.1, 0), h.el, t.y)
		if t.a is Outro and not h.get("fura", false): for o in [h.alvo] if h.get("alvo") != null and is_instance_valid(h.alvo) else criaturas + [jogador]: if not o.morto and Vector2(o.position.x - n.position.x, o.position.z - n.position.z).length() < o.raio + 0.4: fim = true; break
		for o in contra(t.a):
			if t.ja.has(o) or fim and not h.get("fura", false): continue
			if Vector2(o.position.x - n.position.x, o.position.z - n.position.z).length() < o.raio + h.get("tam", 0.35):
				t.ja[o] = 1
				if h.has("exp"): fim = true; break
				_acerta(t.a, o, h, n.position); if not h.get("fura", false): fim = true; break
		if h.get("alvo") == null and not mundo.livre(n.position.x, n.position.z) and mundo.h(n.position.x, n.position.z) > mundo.agua and not h.get("fura", false): fim = true
		if fim:
			if h.has("exp"): efe.estouro(Vector3(n.position.x, mundo.chao(n.position.x, n.position.z), n.position.z), h.exp, h.el); atinge_circulo(t.a, n.position, h.exp, h); Som.toca("fogo", 0.6, n.position)
			elif h.n != "": Desenho.bate(self, n.position, h.el, 1.4 if h.get("grande", false) else 1.0)
			if t.get("fx") != null and is_instance_valid(t.fx): Desenho.apaga(t.fx); efe.racha(t.de, h.tam * 1.1, h.el, 3.8, 1.0, t.y, maxf(t.d, 1.0))
			elif h.get("fura", false) and h.get("tam", 0.35) >= 0.9 and h.get("fx", "") != "flecha": efe.racha(t.de, h.tam * 1.1, h.el, 3.4, 1.0, t.y, maxf(t.d, 1.0))
			n.queue_free(); tiros.erase(t)

# ----------------------------------------------------------------- comandos
func no_chao(s: Vector2) -> Vector3:
	var o = cam.project_ray_origin(s); var v = cam.project_ray_normal(s); var y = jogador.position.y if jogador else 2.0; var p = o
	for k in 4: p = o + v * ((y - o.y) / minf(v.y, -0.05)); y = mundo.chao(p.x, p.z)
	return Vector3(p.x, y, p.z)
func mira(a: Ator) -> void: alvo = a
var _cauda := Vector2.ZERO
var _passo := Vector2.ZERO
func _pisa(d: float) -> void:   ## o capim tomba na passagem e levanta uns instantes depois
	var j := Vector2(jogador.position.x, jogador.position.z); var v := Vector2(jogador.vel_v.x, jogador.vel_v.z) / 5.0
	if _cauda.distance_to(j) > 6.0: _cauda = j
	_cauda = _cauda.lerp(j, 1.0 - exp(-1.9 * d)); _passo = _passo.lerp(v.limit_length(1.0), 1.0 - exp(-7.0 * d)); RenderingServer.global_shader_parameter_set("rastro", Vector4(_cauda.x, _cauda.y, _passo.x, _passo.y))
func sob(s: Vector2) -> Dictionary:  ## o que está debaixo do dedo/ponteiro
	var folga = 1.55 if toque else 1.0; var m = {}; var md = 1e9
	var testa = func(p: Vector3, alt: float, r: float, o: Dictionary):
		if jogador.position.distance_to(p) > 45: return
		var a = cam.unproject_position(p); var b = cam.unproject_position(p + Vector3(0, alt, 0)); var q = Geometry2D.get_closest_point_to_segment(s, a, b); var px = cam.unproject_position(p + cam.global_basis.x * r).distance_to(a) * folga; var dd = q.distance_to(s)
		if dd < maxf(px, 22 * folga) and dd - o.get("peso", 0) < md: md = dd - o.get("peso", 0); m = o
		return
	for c in criaturas:
		if not c.morto: testa.call(c.position, c.alt_corpo, c.raio + 0.2, {"tipo": "bater", "alvo": c, "peso": 30})
		elif c.couro > 0: testa.call(c.position, 0.5, 0.9, {"tipo": "esfolar", "alvo": c})
	for n in npcs: if n.of != "": testa.call(n.p, 1.9, 0.6, {"tipo": "usar", "alvo": n, "peso": 12})
	for b in baus: if b.cheio: testa.call(b.p, b.get("alt", 0.8), b.get("rr", 0.8), {"tipo": "usar", "alvo": b, "peso": 10})
	if on:
		for o in on.pessoas(): if o.visible: testa.call(o.position, 1.8, 0.6, {"tipo": "bater", "alvo": o, "peso": 26} if on.hostil(o) else {"tipo": "pessoa", "alvo": o, "peso": 3})
	if tumulo_no: testa.call(tumulo_no.position, 0.8, 1.0, {"tipo": "usar", "alvo": {"p": tumulo_no.position, "r": 2.0, "tipo": "tumulo"}, "peso": 30})
	for r in mundo.recursos: if r.cheio > 0 and absf(r.p.x - jogador.position.x) < 32 and absf(r.p.z - jogador.position.z) < 32: testa.call(r.p, 2.2 if r.id == "madeira" else 0.7, 0.8 if r.id != "peixe" else 1.1, {"tipo": "coletar", "alvo": r})
	return m
func clique(s: Vector2, novo: bool) -> void:
	if jogador == null or jogador.morto: return
	if novo and jogador.fisgar(): return
	if novo:
		var o = sob(s)
		if not o.is_empty():
			if o.tipo == "pessoa": hud.janela("pessoa", o.alvo.pid)
			elif o.tipo == "bater": alvo = o.alvo; jogador.mandar(o)
			else: jogador.mandar(o)
			segura_mouse = false; return
		var p = no_chao(s); if not mundo.cabe(p): p = mundo.perto_livre(p)
		efe.en("anel", "luz", p + Vector3(0, 0.15, 0), Vector3(0.7, 1, 0.7), 0.35, {"de": 1.4, "forca": 1.0}); jogador.mandar({"tipo": "andar", "p": p})
	else: jogador.mandar({"tipo": "andar", "p": no_chao(s)})
func usa(a: Dictionary) -> void:
	if a.get("tipo", "") == "entrada": hud.janela("entrada", a.e); return
	if a.get("tipo", "") == "espolio": Rede.manda(["pega", a.id, Jogo.vagas() - Jogo.mochila.size()]); return
	if a.get("tipo", "") == "saida": sair(); return
	if a.get("tipo", "") == "viagem": passa(a.s); return
	if a.get("tipo", "") == "sitio":
		if a.q[0] == "lote" and Jogo.colher(a.q[1]) > 0 or a.q[0] == "curral" and Jogo.recolher(a.q[1]): return
		hud.janela("sitio", a.q); return
	if a.get("tipo", "") == "bau":
		if not a.cheio: return
		if a.get("premio", false): ganha("reliquia", maxi(2, int(a.t)), 1 + (1 if randf() < 0.4 else 0)); ganha("essencia", int(a.t), randi_range(3, 6)); _peca(int(a.t), 1); if a.t == 6 and mundo.inst and mundo.inst.tipo == "trono": ganha("reliquia", 6, 6)
		Jogo.conta("bau", "", 1, int(a.t)); a.cheio = false; a.volta = 300.0 if not a.has("premio") else 1e9; a.no.mesh = Pecas.malha("bau_aberto"); Som.toca("bau"); var t: int = a.t; var r = 25.0 * pow(1.9, t - 1) * randf_range(0.8, 1.4); Jogo.reis += r; hud.numero(a.p + Vector3(0, 1.2, 0), "+%d réis" % r, Color("ffd76a"), 1.0); efe.faiscas(a.p + Vector3(0, 0.7, 0), Color("ffd76a"), 26, 5, 0.9, 0.25); ganha("essencia", t, randi_range(1, 3)); ganha(Dados.REFINO.values().pick_random(), t, randi_range(3, 8)); if randf() < 0.5: _peca(t, 1 if randf() < 0.2 else 0)
		return
	if a.get("tipo", "") == "tumulo":
		var resto = []; 
		for i in Jogo.tumulo.itens:
			if Jogo.mochila.size() < Jogo.vagas(): Jogo.mochila.append(i)
			else: resto.append(i)
		if resto.is_empty(): Jogo.tumulo = {}; _tumulo()
		else: Jogo.tumulo.itens = resto
		Som.toca("item"); Jogo.aviso.emit("Você recuperou suas coisas" if resto.is_empty() else "Mochila cheia: %d itens ficaram aqui" % resto.size(), Color("c8f0a0")); Jogo.mudou.emit(); return
	if fala_da_missao(a.of): a.no.look_at(Vector3(jogador.position.x, a.no.position.y, jogador.position.z), Vector3.UP, true); return
	hud.abre_oficina(a.of); Som.toca("abrir"); a.no.look_at(Vector3(jogador.position.x, a.no.position.y, jogador.position.z), Vector3.UP, true)
func fala_da_missao(of: String) -> bool:  ## a missão manda falar com esta pessoa?
	if Jogo.missao >= Dados.MISSOES.size(): return false
	var m: Dictionary = Dados.MISSOES[Jogo.missao]; if m.t != "falar" or m.a != of or m.get("zona", "porto_ipe") != Mundo.zona.id: return false
	hud.janela("fala", {"q": m.get("fala", of), "fim": func(): Jogo.conta("falar", of, 1); if of != "bancada": hud.abre_oficina(of)}); return true

# ------------------------------------------------------------------- guia: aonde a missão manda ir
var guia = {}
var _tg = 0.0
func _npc(of: String) -> Dictionary:
	for n in npcs: if n.of == of: return {"p": n.p, "alt": 2.9}
	return {}
func _perto_rec(id: String, t: int, mais := false) -> Dictionary:
	var m = {}; var md = 1e9
	for r in mundo.recursos:
		if r.id != id or r.cheio <= 0 or (r.t < t if mais else r.t != t): continue
		if r.t > t and not jogador.da_conta(r): continue
		var d = r.p.distance_squared_to(jogador.position); if d < md: md = d; m = {"p": r.p, "alt": 3.0 if id == "madeira" else 1.7}
	return m
func _perto_bicho(t: int, mais := true, ident := "") -> Dictionary:
	var m = {}; var md = 1e9
	for c in criaturas:
		if c.chefe != "" or (c.t < t if mais else c.t != t) or (ident != "" and not (c.lider and c.grupo.get("id", "") == ident)): continue
		if c.morto and (ident != "" or mais or c.couro <= 0): continue
		var d = c.position.distance_squared_to(jogador.position) * (0.1 if c.morto else 1.0); if d < md: md = d; m = {"p": c.position, "alt": c.alt_corpo + 0.9}
	if not m.is_empty(): return m
	for g in grupos:
		if g.has("chefe") or g.volta > 0 or (int(g.t) < t if mais else int(g.t) != t) or (ident != "" and g.get("id", "") != ident): continue
		if not mais and Dados.BICHOS[g.tipo][7] <= 0: continue
		var p = Vector3(g.x, 0, g.z); var d = Vector2(g.x - jogador.position.x, g.z - jogador.position.z).length_squared(); if d < md: md = d; m = {"p": Vector3(g.x, mundo.h(g.x, g.z), g.z), "alt": 2.0}
	return m
func _porta(t: int, tp := "masmorra") -> Dictionary:  ## entrada mais perto, de preferência do nível certo
	var m = {}; var md = 1e12
	for b in baus:
		if b.tipo != "entrada" or b.e.tipo != tp: continue
		var d = b.p.distance_to(jogador.position) + absf(b.t - maxi(2, t)) * 900; if d < md: md = d; m = {"p": b.p, "alt": 3.6}
	return m
func _onde_material(id: String, t: int) -> Dictionary:
	if id == "couro": return _perto_bicho(t, false)
	if id == "essencia": return _perto_bicho(t, true)
	for bruto in Dados.REFINO:
		if Dados.REFINO[bruto] == id:
			if Jogo.tem(bruto, t) >= 2:
				for of in Dados.REFINA_EM: if Dados.REFINA_EM[of] == bruto: return _npc(of)
			return _onde_material(bruto, t)
	return _perto_rec(id, t)
func _onde_criar(m: Dictionary) -> Dictionary:
	var t = 1 if m.t in ["criar", "equipar"] else int(m.q); var id: String = m.faz
	if id == "arma": id = Dados.linha(Jogo.equip.arma.id) + "_a" if Jogo.equip.has("arma") else Jogo.primeira + "_a"
	if id in ["peito", "pes"]: id += "_couro"
	if m.t != "criar":
		for i in Jogo.mochila: if Jogo.vaga_de(i.id) == Jogo.vaga_de(id) and i.t >= t and Jogo.pode_usar(i): return {"abre": "mochila"}
	var r = Dados.receita(id, t)
	for k in r: if Jogo.tem(k, t) < r[k]: return _onde_material(k, t)
	return _npc("bancada") if t == 1 and Jogo.no_pouso else _npc(Dados.oficina_de(id))
func _acha_guia() -> Dictionary:
	if mundo.inst: return mundo.inst.guia()
	if Jogo.rumo != "": return _leva_ate(Jogo.rumo)
	if Jogo.missao >= Dados.MISSOES.size(): return {}
	var m: Dictionary = Dados.MISSOES[Jogo.missao]; var tt: String = m.t.rstrip("0123456789"); var dest: String = m.get("zona", "porto_ipe" if tt in ["falar", "ir", "sitio", "plantar", "lider", "chefe"] else "")
	if dest != "" and dest != Mundo.zona.id: return _leva_ate(dest)
	var g = _guia_aqui(m, tt); if g.is_empty() and dest == "": g = _leva_ate(_zona_boa(m, tt))
	return g
func _zona_boa(m: Dictionary, tt: String) -> String:   ## onde continuar quando não há o que a missão pede neste mapa
	var n = int(m.t.right(1)) if m.t.right(1).is_valid_int() else 1; if tt in ["matar", "coletar", "ter"] and n >= 5: return _zona_nivel(n)
	if m.t == "arma": return _zona_nivel(int(m.q))
	return Jogo.cidade if Jogo.cidade != Mundo.zona.id else "porto_ipe"
func _zona_nivel(t: int) -> String:
	var vi = {Mundo.zona.id: 1}; var fila = [Mundo.zona.id]
	while fila.size() > 0:
		var a: String = fila.pop_front(); if Mundo.zonas[a].tipo != "cidade" and Mundo.zonas[a].t >= t: return a
		for v in Mundo.zonas[a].viz.values(): if not vi.has(v): vi[v] = 1; fila.append(v)
	return "porto_ipe"
func _guia_aqui(m: Dictionary, tt: String) -> Dictionary:
	var n = int(m.t.right(1)) if m.t.right(1).is_valid_int() else 1
	if m.has("faz"): return _onde_criar(m)
	if m.has("onde"):
		if m.t in ["contrato", "renome"] and not Jogo.contratos.any(func(c): return c.feito >= c.q and not c.pago):  # aponta para o alvo do contrato mais fácil
			var L = Jogo.contratos.filter(func(c): return not c.pago); L.sort_custom(func(a, b): return a.niv * 100 + a.q - a.feito < b.niv * 100 + b.q - b.feito)
			if L.is_empty(): return _npc(m.onde)
			var gc: Dictionary = _perto_bicho(int(L[0].niv)) if L[0].t == "matar" else _perto_rec(L[0].a, int(L[0].niv), true)
			return gc if not gc.is_empty() else _npc(m.onde)
		return _npc(m.onde)
	match tt:
		"falar": return _npc(m.a)
		"plantar": return {"p": sitio.lote(0), "alt": 1.6} if Jogo.sitio.nv > 0 else _npc("sitio")
		"masmorra": return _porta(1)
		"reliquia":
			var l = Dados.linha(Jogo.equip.arma.id) if Jogo.equip.has("arma") else Jogo.primeira; for q in range(8, 1, -1): if Jogo.tem("reliquia", q) >= 3: return _npc(Dados.ARMAS[l].of)
			return _porta(int(Jogo.equip.arma.t) if Jogo.equip.has("arma") else 2)
		"ir": return {"p": Vector3(38, 2, 0), "alt": 3.0}
		"ter": return _onde_material(m.a, n)
		"coletar": return _perto_rec(m.a, n, true)
		"refinar": return _onde_material(m.a, n)
		"matar": return _perto_bicho(n)
		"lider": return _perto_bicho(1, true, m.a)
		"fenda": return _porta(1, "fenda")
		"frete":
			var c = Jogo.mochila.filter(func(i): return i.id == "carga"); var aqui = Mundo.zona.id
			if c.is_empty(): return _npc("mercado")
			var or_: String = Dados.CIDADES.keys()[int(c[0].t) - 1]; if Mundo.eh_cidade() and or_ != aqui: return _npc("mercado")
			var L = Dados.CIDADES.keys().filter(func(x): return x != or_); L.sort_custom(func(a, b): return Mundo.caminho_zonas(aqui, a).size() < Mundo.caminho_zonas(aqui, b).size()); return _leva_ate(L[0])
		"chefe" when m.a == "rei_ferro": return _porta(6, "trono")
		"chefe" when m.a == "g_ventania": return _porta(8, "vendaval")
		"chefe": for g in grupos: if g.has("chefe") and not g.get("mini", false) and g.tipo == m.a.trim_prefix("g_"): return {"p": Vector3(g.x, mundo.h(g.x, g.z), g.z), "alt": 5.0}
	return {}
func inimigo_perto(r := 14.0) -> Dictionary:
	var m = {}; var md = r
	for c in criaturas: if not c.morto and (c.bravo or c.alvo == jogador): var d = jogador.dist(c) - (4 if c.alvo == jogador else 0); if d < md: md = d; m = {"tipo": "bater", "alvo": c}
	if on: for o in on.hostis(): var d = jogador.dist(o) + (9 if on.amigo(o) else -3); if d < md: md = d; m = {"tipo": "bater", "alvo": o}
	return m
func perto_de_mim() -> Dictionary:  ## botão de ação: quem me ataca vem primeiro; fora isso, SEMPRE o que está mais perto (minério, couro, árvore, bicho, baú ou gente)
	var i := inimigo_perto(9.0); if not i.is_empty() and (i.alvo is Outro or i.alvo.alvo == jogador): return i
	var m := i; var md := 1e9 if i.is_empty() else jogador.dist(i.alvo); var j := jogador.position; var plano := func(p: Vector3) -> float: return Vector2(p.x - j.x, p.z - j.z).length()
	md = minf(md, 9.0 if not i.is_empty() else 7.0); var longe := {}; var ml := 7.0
	for c in criaturas: if c.morto and c.couro > 0: var d: float = plano.call(c.position); if d < md: md = d; m = {"tipo": "esfolar", "alvo": c}
	for n in npcs + baus: if n.get("of", "x") != "" and n.get("cheio", true): var d: float = plano.call(n.p); if d < md: md = d; m = {"tipo": "usar", "alvo": n}
	for q in mundo.recursos:
		if q.cheio <= 0 or absf(q.p.x - j.x) > 7: continue
		var d: float = plano.call(q.p)
		if jogador.da_conta(q): if d < md: md = d; m = {"tipo": "coletar", "alvo": q}
		if not jogador.da_conta(q) and d < ml: ml = d; longe = {"tipo": "coletar", "alvo": q}
	return m if not m.is_empty() else longe   # o que ainda não sei colher só quando não há mais nada
func acao() -> void:
	if jogador == null or jogador.morto: return
	if jogador.fisgar(): return
	var tem: bool = alvo != null and is_instance_valid(alvo) and not alvo.morto; var al: float = jogador.linha().alc
	if tem and jogador.dist(alvo) < maxf(8.0, al + 1.5): jogador.mandar({"tipo": "bater", "alvo": alvo}); return
	var m = perto_de_mim()
	if m.is_empty() and tem and jogador.dist(alvo) < 16: m = {"tipo": "bater", "alvo": alvo}
	if m.is_empty(): jogador.golpe_no_ar(); return
	if m.tipo == "bater": alvo = m.alvo
	jogador.mandar(m)
func ponto_auto(id: String) -> Vector3:  ## mira automática
	var h: Dictionary = Dados.HAB[id]; var a = alvo if alvo and is_instance_valid(alvo) and not alvo.morto and jogador.dist(alvo) < 18 else null
	if a == null: var m = inimigo_perto(16); if not m.is_empty(): a = m.alvo; alvo = a
	if a:
		if h.get("re", false) or h.t == "piscar" and jogador.vida < jogador.vida_max * 0.3: return a.position if h.get("re", false) else jogador.position * 2 - a.position
		return a.position
	return jogador.position + Vector3(sin(jogador.rotation.y), 0, cos(jogador.rotation.y)) * h.get("alc", 3.0)
func mostra_mira(tecla: String, p: Vector3) -> void:
	var hs = Jogo.habilidades(); mira_no.visible = hs.has(tecla); if not mira_no.visible: return
	var h: Dictionary = Dados.HAB[hs[tecla]]; var alc: float = h.get("alc", 0.0); var v = p - jogador.position; v.y = 0; var y = atan2(v.x, v.z); if h.get("re", false): y += PI
	if h.t in ["golpe", "tiro"]:
		var ang: float = h.get("ang", maxf(5.0, h.get("abre", 0.0) * 0.5)); mira_no.mesh = Pecas.efeito("cone"); mira_no.position = jogador.position + Vector3(0, 0.15, 0); mira_no.rotation.y = y; mira_no.scale = Vector3(alc * minf(ang, 80) / 35.0, 1, alc)
	else:
		mira_no.mesh = Pecas.efeito("disco"); var q = jogador.position + (v.limit_length(alc) if not h.get("re", false) else -v.normalized() * alc); if h.t in ["buff", "cura", "volta", "tufao"] or alc == 0: q = jogador.position
		var r: float = maxf(h.get("r", 1.0), 0.8); mira_no.position = Vector3(q.x, mundo.chao(q.x, q.z) + 0.15, q.z); mira_no.scale = Vector3(r, 1, r); mira_no.rotation.y = 0
func solta_mira(tecla: String, p: Vector3) -> void: mira_no.visible = false; if jogador: jogador.usar(tecla, p)
const TECLAS := {KEY_Q: "Q", KEY_W: "W", KEY_E: "E", KEY_R: "R", KEY_D: "D", KEY_F: "F", KEY_X: "X"}
func _input(e: InputEvent) -> void: if e is InputEventScreenTouch and not e.pressed: dedos.erase(e.index)   # soltar vale mesmo em cima de botão
func _unhandled_input(e: InputEvent) -> void:
	if not Jogo.jogando or jogador == null: return
	if e is InputEventScreenTouch:
		if e.pressed: dedos[e.index] = e.position
		if toque and e.pressed and dedos.size() < 2: clique(e.position, true)
		if toque: return
	if e is InputEventScreenDrag and dedos.has(e.index):
		if dedos.size() == 2: var o: Vector2 = dedos[dedos.keys()[1 if dedos.keys()[0] == e.index else 0]]; zoom = clampf(zoom * maxf(o.distance_to(dedos[e.index]), 40.0) / maxf(o.distance_to(e.position), 40.0), 8.0, 21.0)
		dedos[e.index] = e.position
	if e is InputEventMouseButton:
		if toque and e.device == InputEvent.DEVICE_ID_EMULATION: return
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if e.pressed: segura_mouse = true; rel = 0.0; clique(e.position, true)
			else: segura_mouse = false
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(8, zoom - 1.0)
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(21, zoom + 1.0)
	if e is InputEventKey and not e.echo:
		if TECLAS.has(e.keycode):
			if e.pressed: tecla_mira = TECLAS[e.keycode]
			elif tecla_mira == TECLAS[e.keycode]: solta_mira(tecla_mira, mira_mundo); tecla_mira = ""
		if not e.pressed: return
		match e.keycode:
			KEY_1: jogador.consumir("pocao")
			KEY_2: jogador.consumir("comida")
			KEY_A, KEY_SPACE: acao()
			KEY_G: jogador.montar_animal()
			KEY_H: voltar_cidade()
			KEY_S: jogador.parar()
			KEY_I, KEY_B: hud.janela("mochila")
			KEY_K, KEY_T: hud.janela("talentos")
			KEY_M: hud.janela("mapa")
			KEY_N: hud.janela("mapa", "continente")
			KEY_J: hud.janela("missoes")
			KEY_P: hud.janela("habilidades")
			KEY_O: hud.janela("opcoes")
			KEY_ENTER, KEY_KP_ENTER: if on: hud.janela("conversa")
			KEY_L: hud.janela("social" if on else "amigos")
			KEY_ESCAPE: tecla_mira = ""; mira_no.visible = false; hud.voltar()
func voltar_cidade() -> void:
	if Jogo.leva_carga() and not mundo.na_cidade(jogador.position): Jogo.aviso.emit("Carga de comércio só viaja a pé ou montada", Color("ff8a6a")); return
	if jogador.fora_combate < 5: Jogo.aviso.emit("Em combate!", Color("ff8a6a")); return
	jogador.parar(); jogador.volta = 6.0

# ----------------------------------------------------------------- quadro
var _t = 0.0
var no_golpe = false   ## golpe de suprema: o corpo do atingido brilha pouco, para não esconder o efeito
var _auto = 0.0
func alivia() -> void: mundo.sol.shadow_enabled = Jogo.opcoes.sombras and Jogo.alivio() < 3; for k in mundo._grama.keys(): mundo._grama[k].queue_free(); mundo._grama.erase(k)
var _ritmo := [0.0, 0, 0]   ## [segundos medidos, quadros, medições ruins seguidas]
var mede_ritmo := DisplayServer.get_name() != "headless" and not "--roteiro" in " ".join(OS.get_cmdline_user_args())
func ritmo(d: float) -> void:   ## engasgou por 9 segundos seguidos: alivia um degrau do gráfico e guarda
	if d > 0.5 or _t < 8.0 or not DisplayServer.window_is_focused(): _ritmo = [0.0, 0, 0]; return   # carregando ou em segundo plano não conta
	_ritmo[0] += d; _ritmo[1] += 1
	if _ritmo[0] < 3.0: return
	var q: float = _ritmo[1] / _ritmo[0]; _ritmo[0] = 0.0; _ritmo[1] = 0; _ritmo[2] = _ritmo[2] + 1 if q < minf(60.0, Engine.max_fps if Engine.max_fps > 0 else 60) * 0.62 else 0
	if _ritmo[2] < 3 or not Jogo.opcoes.auto or Jogo.alivio() >= 4: return
	_ritmo[2] = 0; Jogo.opcoes.ajuste = Jogo.alivio() + 1; Jogo.guarda_opcoes(); alivia(); hud.avisa("Gráfico ajustado para o jogo correr liso", Color("b8e8ff"))
func _process(d: float) -> void:
	if not pronto: return
	if mede_ritmo and jogador and Jogo.jogando: ritmo(d)
	_t += d; RenderingServer.global_shader_parameter_set("vento_t", fmod(_t, 3600.0))
	if Jogo.jogando: Jogo.tempo += d / 960.0; Jogo.contagem.segundos += d; _auto += d
	if _auto > ((8.0 if Rede.grande else maxf(1.5, Jogo.custo * 0.15)) if Jogo.sujo else (25.0 if Rede.grande else 8.0)) and jogador and not Jogo.viajando: _auto = 0.0; Jogo.sujo = false; salva_tudo()   # mudou algo: salva logo; andando: a cada 8 segundos
	if Jogo.tempo >= 1: Jogo.tempo -= 1; Jogo.dia += 1; for k in Jogo.mercado: Jogo.mercado[k] = lerpf(Jogo.mercado[k], randf_range(0.85, 1.2), 0.35)
	var noite = mundo.hora((Jogo.tempo if mundo.inst == null else (0.62 if mundo.inst.tipo == "arena" else 0.0)) if Jogo.jogando else 0.71)
	if jogador:
		if not hud.tapado(): mira_mundo = no_chao(get_viewport().get_mouse_position())
		if not toque:
			var v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down"); jogador.direcao = (Vector3(v.x, 0, v.y)).rotated(Vector3.UP, PI / 4) if v.length() > 0.1 else Vector3.ZERO
			if segura_mouse: rel += d; if rel > 0.18: rel = 0.06; clique(get_viewport().get_mouse_position(), false)
			if tecla_mira != "": mostra_mira(tecla_mira, mira_mundo)
		_tg -= d; if _tg <= 0: _tg = 0.4; guia = _acha_guia(); if Jogo.missao < Dados.MISSOES.size() and Dados.MISSOES[Jogo.missao].t == "ir" and mundo.na_cidade(jogador.position): Jogo.conta("ir", "cidade", 1)
		_combate(d); _perto(d, noite); var olha = jogador.position; if is_instance_valid(alvo) and alvo is Criatura and not alvo.morto and alvo.chefe != "" and jogador.dist(alvo) < 16: olha = olha.lerp(alvo.position, 0.36)   # contra chefe a câmera enquadra os dois
		var segue: float = 9.0 if olha == jogador.position else 5.0; foco = foco.lerp(olha + jogador.vel_v * 0.10, 1.0 - exp(-segue * d)); Som.ouvido = jogador.position; RenderingServer.global_shader_parameter_set("jogador_pos", jogador.position); _pisa(d)
		var a = alvo if alvo and is_instance_valid(alvo) and not alvo.morto and jogador.dist(alvo) < 26 else null; alvo = a; anel_alvo.visible = a != null
		if a: anel_alvo.position = a.position + Vector3(0, 0.12, 0); anel_alvo.scale = Vector3(a.raio * 2, 1, a.raio * 2)
	else: foco = Vector3(3 * sin(_t * 0.05), 2, 5 + 2 * cos(_t * 0.04)); zoom = 13.5; mundo.grama(foco); RenderingServer.global_shader_parameter_set("jogador_pos", foco); _luzes(noite)
	zoom_v = lerpf(zoom_v, zoom, 1.0 - exp(-8 * d)); tremor = maxf(0, tremor - d * 2.2); var tq = Vector3(sin(_t * 71), sin(_t * 83), 0) * tremor * tremor * 0.3
	var ang = deg_to_rad(52 if zoom_v > 11 else 52 - (11 - zoom_v) * 3.0); var dir = Vector3(sin(PI / 4) * cos(ang), sin(ang), cos(PI / 4) * cos(ang)); cam.position = foco + Vector3(0, 0.9, 0) + dir * zoom_v * 1.25; cam.look_at(foco + Vector3(0, 0.9, 0)); cam.position += cam.basis * tq
var _g = 0.0
func _perto(d: float, noite: float) -> void:
	_g -= d
	if _g > 0: return
	_g = 0.25; var p = jogador.position; mundo.grama(p); _luzes(noite);
	for g in grupos:
		var dd = Vector2(g.x - p.x, g.z - p.z).length(); if on: for o in on.gente.values(): dd = minf(dd, Vector2(g.x - o.position.x, g.z - o.position.z).length())
		if on and not on.manda_aqui: g.volta = maxf(0, g.volta - 0.25); continue
		if g.volta > 0: g.volta -= 0.25
		elif not g.ativo and dd < 44: _nasce(g); return
		elif g.ativo and g.vivos <= 0 and g.volta <= 0: g.ativo = false
		if g.ativo and dd > 62:
			for c in criaturas.duplicate(): if c.grupo == g: criaturas.erase(c); c.queue_free(); if on: on.bichos.erase(c.cid)
			g.ativo = false; if g.vivos > 0: g.volta = 0
	if mundo.inst == null and not jogador.morto:
		for s in mundo.saidas:
			var ds = Vector2(s.x - p.x, s.z - p.z).length()
			if _negada == s.l:
				if ds > 4.5: _negada = ""
			elif ds < 1.7 and _quer_passar(s): passa(s); return
	for r in mundo.recursos: if r.cheio <= 0: r.volta -= 0.25; if r.volta <= 0: r.cheio = r.tot; r.no.visible = true; r.no.mesh = malha_rec(r); _veio(r); r.no.scale = Vector3.ONE * 0.05; create_tween().tween_property(r.no, "scale", Vector3.ONE * r.e, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for b in baus: if not b.cheio: b.volta -= 0.25; if b.volta <= 0: b.cheio = true; b.no.mesh = Pecas.malha("bau")
	if tumulo_no == null and Jogo.tumulo_aqui(): _tumulo()
	_trilha_sonora(p, noite); if mundo.inst == null and not hud.tapado():
		if Jogo.missao >= FIM1 and not Jogo.visto_fim: Jogo.visto_fim = true; hud.janela("fala", {"q": "fim", "fim": func(): salva_tudo()})
		elif Jogo.missao >= Dados.MISSOES.size() and not Jogo.contagem.get("fim2", 0): Jogo.contagem["fim2"] = 1; hud.janela("fala", {"q": "fim2", "fim": func(): salva_tudo()})
	var c = mundo.na_cidade(p); var f = 1 if c else Mundo.faixa(p.x, p.z); var ch = nome_lugar(p) + Dados.PERIGO[f][0]
	if ch != lugar_atual: lugar_atual = ch; hud.lugar(nome_lugar(p), "Cidade" if c else ("Arredores" if Mundo.eh_cidade() and not Mundo.eh_porto() else (Dados.BIOMAS[Mundo.zona.bio] + " · " if not Mundo.eh_porto() else "") + "Terra " + Dados.PERIGO[f][0].to_lower()) + " · Nível " + Dados.NIVEIS[f], Dados.PERIGO[f][1])
var lugar_atual = ""
func _trilha_sonora(p: Vector3, noite: float) -> void:
	var briga = criaturas.any(func(c): return c.chefe != "" and not c.morto and c.fase == "caca"); var i = mundo.inst
	Som.musica("mus_chefe" if briga or i and i.tipo == "arena" and not i.venceu else ("mus_masmorra" if i else ("mus_cidade" if mundo.na_cidade(p) else ("mus_perigo" if Mundo.faixa(p.x, p.z) >= 5 else ("mus_noite" if noite > 0.55 else "mus_campo")))))
	Som.ambiente(("amb_arena" if i.tipo == "arena" else "amb_masmorra") if i else ("amb_cidade" if mundo.na_cidade(p) else ["amb_mata", "amb_chapada", "amb_brejo", "amb_serra"][clampi(mundo.reg(p.x, p.z), 0, 3)]))
func nome_lugar(p: Vector3) -> String: return mundo.inst.nome if mundo.inst and p.x > 500 else Mundo.zona.nome if mundo.na_cidade(p) or not Mundo.eh_porto() else ("Pouso do Tropeiro" if Mundo.perto_pouso(p.x, p.z, 34) else Dados.REGIOES[mundo.reg(p.x, p.z)])
func _luzes(n: float) -> void:
	lampiao.position = foco + Vector3(0, 2.6, 0); lampiao.light_energy = 0.9 if mundo.inst and mundo.inst.tipo != "arena" else 0.35 + 0.5 * n   # o herói nunca some no escuro
	var L = mundo.inst.luzes.duplicate() if mundo.inst else mundo.luzes.duplicate(); L.sort_custom(func(a, b): return a[0].distance_squared_to(foco) < b[0].distance_squared_to(foco))
	for k in luz_pool.size():
		var l: OmniLight3D = luz_pool[k]
		if k >= L.size(): l.light_energy = 0; continue
		l.position = L[k][0]; l.light_color = L[k][1]; l.light_energy = 2.6 * maxf(n, 0.6) if not L[k][2] else 0.8 + 1.6 * n
