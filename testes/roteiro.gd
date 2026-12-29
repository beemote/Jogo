extends Node
## Tira fotos de vários momentos. Escolhe a parte com --parte=N
var P
var out := ""
var parte := "1"
func arg(n: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + n + "="): return a.get_slice("=", 1)
	return d
func espera(s: float) -> void:
	var t := 0.0
	while t < s: await get_tree().process_frame; t += minf(get_process_delta_time(), 0.1)
func foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png"); print("foto ", n, " fps ", Engine.get_frames_per_second(), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func comeca(arma := "espada_a", t := 1, tp := "placa") -> void:
	Jogo.vaga = 9; Jogo.visto_fim = true; Jogo.novo("Aurora", {"cabelo": "cabelo_longo", "cor_cabelo": 4, "barba": false, "pele": 1})
	Jogo.contagem["fim2"] = 1; Jogo.equip = {"arma": Jogo.it(arma, t), "cabeca": Jogo.it("cabeca_" + tp, t), "peito": Jogo.it("peito_" + tp, t), "pes": Jogo.it("pes_" + tp, t), "capa": Jogo.it("capa", t), "comida": {"id": "comida", "t": t, "e": 0, "q": 0, "n": 5}, "pocao": {"id": "pocao_vida", "t": t, "e": 0, "q": 0, "n": 5}, "montaria": Jogo.it("cavalo", 3), "kit": Jogo.it("kit", t)}
	for k in Dados.TALENTOS.Combate: Jogo.talentos[k] = [Dados.PEDE[t] + 2, 0.0]
	Jogo.zona = Mundo.zona.id; Jogo.cidade = "porto_ipe"; Jogo.lugar = [0.0, 9.0]; if Mundo.zona.tipo != "cidade": Jogo.chega = "="; Jogo.lugar = P.mundo.dados.centro
	Jogo.visto_fim = true; Jogo.tempo = float(arg("hora", "0.45")); P.inicio.entra()
func vai(x: float, z: float) -> void: var p: Vector3 = P.mundo.perto_livre(Vector3(x, 0, z)); p.y = P.mundo.chao(p.x, p.z); P.jogador.position = p; P.foco = p; P.jogador.parar()
func _ready() -> void:
	out = arg("out", "/tmp"); parte = arg("parte", "1"); await espera(0.6); call("p" + parte); 
func fim() -> void: Jogo.jogando = false; get_tree().quit()
func p1() -> void:
	await foto("1menu"); P.inicio.criar(); await espera(0.7); await foto("1criar"); comeca(); await espera(1.5); await foto("1cidade"); vai(-13, 18); await espera(1.0); await foto("1forja"); vai(0, -52); await espera(1.0); await foto("1portao"); fim()
func p2() -> void:
	comeca("fogo_a", 4, "pano"); await espera(0.3); vai(-10, -95); await espera(1.5); await foto("2mata"); vai(150, 5); await espera(1.5); await foto("2chapada"); vai(-8, 150); await espera(1.5); await foto("2brejo"); vai(-190, 5); await espera(1.5); await foto("2serra"); vai(-150, -38); await espera(1.0); await foto("2rio"); fim()
func bicho(tp: String, t: int, x: float, z: float, o := {}) -> Array:
	var g := {"tipo": tp, "t": t, "x": x, "z": z, "n": 1, "r": 3.0, "vivos": 0, "volta": 0.0, "ativo": false, "i": P.grupos.size()}; g.merge(o, true); P.grupos.append(g); P._nasce(g); return P.criaturas.slice(-int(g.n))
func lanca(id: String, p: Vector3, atrasos: Array, nome: String) -> void:
	P.jogador.recarga.clear(); P.jogador.prep = {}; P.jogador.tr_anim = 0; P.jogador.energia = 999; P.jogador.lancar(id, p); var a := 0.0
	for k in atrasos.size(): await espera(atrasos[k] - a); a = atrasos[k]; await foto("%s_%d" % [nome, k])
	await espera(1.2)
func arena(arma: String, t: int, tp: String) -> void:
	comeca(arma, t, tp); await espera(0.3); vai(100, 60); for g in P.grupos: g.ativo = true
	P.zoom = 11.0; P.zoom_v = 11.0; Jogo.missao = 99; P.hud._missao(); await espera(0.4)
func feras(tp: String, t: int, n := 4) -> Vector3:
	var J: Vector3 = P.jogador.position; for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
	bicho(tp, t, J.x + 4.5, J.z + 1.5, {"n": n}); for c in P.criaturas: c.vida_max *= 40; c.vida = c.vida_max; c.atk = 1
	await espera(0.4); return P.criaturas[0].position
func magias(L: Array, tp: String) -> void:
	for x in L: var p: Vector3 = await feras(tp, 3); await lanca(x[0], p, x[1], x[0])
func p3() -> void: await arena("fogo_a", 5, "pano"); await magias([["fog_bola", [0.55]], ["fog_sopro", [0.35]], ["fog_muralha", [0.9]], ["fog_explosao", [0.3]], ["fog_meteoro", [1.1, 1.45]], ["fog_fenix", [0.75]]], "lobo"); fim()
func p4() -> void: await arena("gelo_b", 5, "pano"); await magias([["gel_lasca", [0.4]], ["gel_prisao", [0.5]], ["gel_nevasca", [1.5]], ["gel_estrela", [0.8]], ["rai_raio", [0.36]], ["rai_corrente", [0.34]], ["rai_tempestade", [1.5]], ["rai_esfera", [0.8]]], "javali"); fim()
func p5() -> void: await arena("espada_a", 5, "placa"); await magias([["esp_corte", [0.24]], ["esp_giro", [0.3]], ["esp_luz", [0.62, 0.8]], ["mac_salto", [0.2, 0.5]], ["mar_onda", [0.6]], ["mar_terremoto", [0.9]], ["cab_escudo", [0.2]], ["vid_florescer", [0.65]]], "bandido"); fim()
func p6() -> void: await arena("arco_a", 4, "couro"); await magias([["arc_tiro", [0.32]], ["arc_triplo", [0.35]], ["arc_chuva", [1.6]], ["ada_leque", [0.25]], ["vid_raizes", [0.6]], ["vid_espiritos", [0.8]], ["mac_tornado", [1.0]]], "esqueleto"); fim()
func p7() -> void:
	comeca("espada_a", 3, "couro"); for m in [["madeira", 40], ["tabua", 30], ["barra", 40], ["essencia", 20], ["fibra", 12], ["couro", 9]]: Jogo.por(m[0], 3, m[1]); Jogo.por(m[0], 2, m[1])
	for e in ["machado_a", "gelo_a", "arco_b", "cabeca_placa", "peito_pano", "capa", "bolsa"]: Jogo.por(e, randi_range(1, 6), 1, randi() % 4, randi() % 5)
	await espera(0.5)
	for j in ["mochila", "talentos", "mapa", "missoes", "habilidades", "opcoes"]:
		P.hud.janela(j); await espera(0.4)
		if j == "mochila": P.hud.jan.sel = 8; P.hud.jan.refaz(); await espera(0.2)
		await foto("7" + j)
	for of in ["forja", "serraria", "mercado", "banco", "casa_torre", "prefeitura", "estabulo"]:
		P.hud.abre_oficina(of); await espera(0.4)
		if of == "mercado": P.hud.jan.filtro = "arma"; P.hud.jan.sel = 2; P.hud.jan.refaz(); await espera(0.2)
		await foto("7" + of)
	fim()
func p8() -> void:
	comeca("martelo_a", 6, "placa"); await espera(0.3); P.jogador.vida_max = 99999; P.jogador.vida = 99999; Jogo.missao = 99; P.hud._missao(); P.zoom = 14.0; P.zoom_v = 14.0
	for q in [["rainha", 0, -276], ["brasa", 276, 0], ["sapo", 0, 278], ["golem", -276, 0]]: vai(q[1], q[2]); await espera(3.6); await foto("8" + q[0])
	fim()
func p9() -> void:
	comeca("arco_b", 5, "couro"); await espera(0.3); P.zoom = 10.0; P.zoom_v = 10.0; var r = null
	for x in P.mundo.recursos: if x.id == "madeira" and x.t == 3: r = x; break
	Jogo.equip.kit.t = 5; Jogo.talentos["c_madeira"] = [30, 0]; vai(r.p.x + 3, r.p.z + 1); await espera(0.4); P.jogador.mandar({"tipo": "coletar", "alvo": r}); await espera(2.2); await foto("9lenha"); print("madeira ", Jogo.tem("madeira", 3))
	for m in ["cavalo", "onca_selada", "capivara", "cavalo_guerra"]:
		vai(20, -100); Jogo.equip.montaria = Jogo.it(m, 5); P.jogador.vestir(); P.jogador._monta_ja(); P.jogador.mandar({"tipo": "ir", "p": P.jogador.position + Vector3(9, 0, -9)}); await espera(0.7); await foto("9m_" + m); P.jogador.direcao = Vector3.ZERO; P.jogador.desmontar()
	Jogo.tempo = 0.9; vai(4, 9); await espera(0.8); await foto("9noite"); vai(-14, 20); Jogo.tempo = 0.745; await espera(0.8); await foto("9tarde"); fim()
func p10() -> void:  # celular (usar EXTRA=--toque) e peles
	comeca("fogo_a", 4, "couro"); Jogo.equip.erase("cabeca"); Jogo.visual.pele = 4; Jogo.visual.cabelo = "cabelo_curto"; P.jogador.vestir(); await espera(0.3); vai(100, 60); P.zoom = 9.0; P.zoom_v = 9.0; await feras("onca", 4, 2); P.mira(P.criaturas[0]); await espera(0.6); await foto("10toque")
	P.hud.janela("mochila"); await espera(0.4); await foto("10mochila"); P.hud.fechar(); P.jogador.vida = 1; P.criaturas[0].bater(P.jogador, 500.0); await espera(3.5); await foto("10morte"); fim()
func p11() -> void:
	await espera(0.3); P.inicio.criar(); await espera(0.5); P.inicio.visual.pele = 4; P.inicio.criar(); await espera(0.7); await foto("11criar"); fim()
func p12() -> void:  # começo do jogo
	Jogo.vaga = 9; Jogo.novo("Nina", {"cabelo": "cabelo_coque", "cor_cabelo": 1, "barba": false, "pele": 2}); Jogo.equip = {}; Jogo.mochila = []; Jogo.reis = 0.0; Jogo.no_pouso = true; Jogo.lugar = [Mundo.pouso.x - 3.0, Mundo.pouso.y + 1.5]; Jogo.tempo = 0.36; P.inicio.entra(); await espera(1.2); await foto("12abertura"); P.hud.fechar(); await espera(2.6); await foto("12pouso"); Jogo.missao = 1; P.hud._missao(); P.zoom = 17; await espera(1.0); await foto("12guia")
	Jogo.por("madeira", 1, 10); Jogo.por("pedra", 1, 10); Jogo.missao = 5; P.hud._missao(); P.hud.abre_oficina("bancada"); await espera(0.4); await foto("12bancada"); P.hud.janela("fala", {"q": "bancada", "fim": func(): pass}); await espera(0.4); await foto("12damiao"); P.hud.fechar()
	Jogo.equip = {"arma": Jogo.it("espada_a", 1), "peito": Jogo.it("peito_couro", 1)}; P.jogador.vestir(); Jogo.missao = 12; P.hud._missao(); var g = P._acha_guia(); vai(g.p.x - 5, g.p.z + 3); P.zoom = 12; await espera(1.0); await foto("12queixada"); fim()
func p13() -> void:
	comeca("espada_a", 3, "placa"); Jogo.talentos = {"espada": [12, 300.0], "placa": [5, 50.0], "c_madeira": [18, 100.0], "c_minerio": [7, 90.0], "o_forja": [10, 10.0]}; await espera(0.4); P.hud.janela("talentos"); await espera(0.5); await foto("13tabuleiro"); P.hud.janela("mapa"); await espera(0.4); await foto("13mapa"); P.hud.fechar(); vai(-270, 4); await espera(3.0); await foto("13colosso")
	var b = P.mundo.dados.baus[-3]; vai(b[0] + 3, b[1] + 3); P.zoom = 17; await espera(1.5); await foto("13ruina"); fim()

func _porta(n: String) -> Dictionary:
	for e in P.mundo.dados.entradas: if e.nome == n: return e
	return {}
func p14() -> void:  # masmorras
	comeca("espada_c", 5, "placa"); await espera(0.3); Jogo.missao = 99; P.hud._missao(); var e = _porta("Forno dos Antigos"); vai(e.x + 1, e.z + 6); P.zoom = 14.0; P.zoom_v = 14.0; await espera(1.2); await foto("14porta"); P.hud.janela("entrada", e); await espera(0.4); await foto("14janela"); P.hud.fechar()
	for n in ["Forno dos Antigos", "Gruta do Sincelo", "Toca das Raízes", "Templo Submerso"]:
		P.entrar(_porta(n)); P.jogador.vida_max = 99999; P.jogador.vida = 99999; await espera(0.8)
		if n[0] == "F": await foto("14entrada")
		var g = P.mundo.inst.grupos[0]; vai(g.x - 4, g.z + 3); await espera(1.3); await foto("14sala_" + n.left(4)); 
	fim()
func p19() -> void:
	comeca("fogo_c", 5, "pano"); await espera(0.3); Jogo.missao = 99; P.hud._missao(); P.zoom = 14.0; P.zoom_v = 14.0; P.entrar(_porta("Forno dos Antigos")); P.jogador.vida_max = 99999; P.jogador.vida = 99999; await espera(0.3)
	var i = P.mundo.inst; vai(i.fim.x - 5, i.fim.z + 4); await espera(1.6); await foto("14guardiao"); for c in P.criaturas.duplicate(): if c.chefe != "": c.vida = 1; P.jogador.bater(c, 5.0)
	await espera(0.9); await foto("14tesouro"); P.hud.janela("mapa"); await espera(0.4); await foto("14mapa"); fim()
func p15() -> void:  # trono e arena
	comeca("espada_c", 6, "placa"); await espera(0.3); Jogo.missao = 99; P.hud._missao(); P.zoom = 14.0; P.zoom_v = 14.0; var e = _porta("Trono de Ferro"); vai(e.x + 1, e.z + 6); await espera(1.2); await foto("15porta"); P.entrar(e); P.jogador.vida_max = 99999; P.jogador.vida = 99999; await espera(0.4); var i = P.mundo.inst; vai(i.fim.x + 1, i.fim.z + 7); await espera(1.0); await foto("15trono"); await espera(2.2); await foto("15luta")
	P.sair(); P.hud.abre_oficina("arena"); await espera(0.4); await foto("15lista"); P.hud.fechar(); var a = P.fora_npc("arena"); vai(a[0] + 1, a[1] + 4); await espera(1.0); await foto("15portaarena"); fim()
func p20() -> void:
	comeca("gelo_c", 6, "pano"); await espera(0.3); Jogo.missao = 99; P.hud._missao(); P.zoom = 15.0; P.zoom_v = 15.0; P.duelo(10); P.jogador.vida_max = 99999; P.jogador.vida = 99999; await espera(1.0); await foto("15conta"); await espera(3.4); P.jogador.lancar("gel_lanca", P.criaturas[-1].position); await espera(0.7); await foto("15duelo"); fim()
func p16() -> void:  # sítio, pesca, feitos
	comeca("arco_c", 3, "couro"); await espera(0.3); Jogo.missao = 99; P.hud._missao(); var s = P.mundo.dados.sitio; vai(s[0] + 1, s[1] + 13); P.zoom = 15.0; P.zoom_v = 15.0; await espera(1.4); await foto("16venda"); Jogo.reis = 1e6; for k in 3: Jogo.sitio_sobe()
	Jogo.talentos.c_sitio = [60, 0.0]; for k in 7: Jogo.plantar(k, 2 + k % 5); Jogo.sitio.lotes[k].em -= 1e5 if k != 5 else 0.0
	for k in 4: Jogo.comprar_cria(k, "bicho", [2, 4, 3, 5][k])
	Jogo.sitio.currais[0].come = true; vai(s[0] + 3, s[1] - 3); P.zoom = 17.0; P.zoom_v = 17.0; await espera(1.6); await foto("16sitio"); vai(s[0] + 7, s[1] + 5); P.zoom = 11.0; P.zoom_v = 11.0; await espera(1.2); await foto("16curral"); vai(s[0] - 7, s[1] + 5); await espera(1.0); await foto("16curral2"); vai(s[0] + 4, s[1] - 5); await espera(1.0); await foto("16lavoura")
	P.hud.janela("sitio", ["lote", 7]); await espera(0.4); await foto("16plantar"); P.hud.janela("sitio", ["casa", 0]); await espera(0.4); await foto("16casa"); P.hud.janela("missoes"); P.hud.jan.aba = "feitos"; P.hud.jan.refaz(); await espera(0.4); await foto("16feitos"); P.hud.fechar()
	var r = null; for x in P.mundo.recursos: if x.id == "peixe" and x.t == 1: r = x
	fim()
func p21() -> void:  # vai andando até o peixe, como o jogador
	comeca("arco_c", 3, "couro"); await espera(0.3); Jogo.missao = 99; P.hud._missao(); P.grupos.clear(); var r = null; for x in P.mundo.recursos: if x.id == "peixe" and x.t == 1: r = x
	var q = Vector3(r.p.x, 0, r.p.z); while P.mundo.h(q.x, q.z) < P.mundo.agua + 0.4 or not P.mundo.cabe(q): q = q.move_toward(Vector3.ZERO, 1.0)
	vai(q.x, q.z); P.zoom = 11.0; P.zoom_v = 11.0; P.jogador.mandar({"tipo": "coletar", "alvo": r}); await espera(4.0); await foto("16pesca"); print("jogador ", P.jogador.position, " peixe ", r.p, " água ", P.mundo.agua); fim()
func limpa_() -> void: for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
func p17() -> void:  # armas de relíquia na mão
	comeca("espada_c", 5, "placa"); await espera(0.2); Jogo.missao = 99; P.hud._missao(); vai(4, 9); P.zoom = 8.0; P.zoom_v = 8.0; P.hud.visible = false
	for a in Dados.ARMAS: Jogo.equip.arma = Jogo.it(a + "_c", 5); P.jogador.vestir(); P.jogador.rotation.y = PI * 0.25; await espera(0.5); await foto("17" + a)
	fim()
func p18() -> void:  # habilidades das relíquias
	await arena("espada_c", 5, "placa"); await magias([["esp_coroa", [0.45]], ["mac_fome", [0.5]], ["mar_vulcao", [1.4]], ["ada_breu", [0.8]], ["arc_encanto", [0.6]], ["fog_sol", [1.0, 1.5]], ["gel_lanca", [0.7]], ["rai_ceu", [0.42]], ["vid_mata", [0.6]]], "esqueleto"); fim()
func pz() -> void:   # um mapa do continente: praça/centro, saída e mapas
	var z: String = Mundo.zona.id; comeca("espada_b", mini(8, Mundo.zona.t), "placa"); await espera(1.2); await foto(z + "_a"); var s: Dictionary = P.mundo.saidas[0]; var d: Vector2 = Mundo.LADOS[s.l]
	vai(s.x - d.x * 5, s.z - d.y * 5); await espera(1.4); await foto(z + "_saida")
	if Mundo.zona.tipo != "cidade": var r = P.mundo.recursos[P.mundo.recursos.size() / 2]; vai(r.p.x + 2, r.p.z + 2); await espera(1.2); await foto(z + "_mato")
	if "--janelas" in OS.get_cmdline_user_args(): P.hud.janela("mapa"); await espera(0.5); await foto(z + "_mapa"); P.hud.janela("mapa", "continente"); await espera(0.5); await foto(z + "_cont")
	fim()
func _boneco(arma: String, conj: String, t: int, p: Vector3, capa := "capa", enc := 0) -> void:
	var c = Pecas.cena("gente").instantiate(); P.add_child(c); p.y = P.mundo.chao(p.x, p.z); c.position = p; c.rotation.y = PI * 0.25; var eq = {"arma": {"id": arma, "t": t, "e": enc}, "capa": {"id": capa, "t": t}}
	for q in ["cabeca", "peito", "pes"]: eq[q] = {"id": q + "_" + conj, "t": t}
	Jogador.pinta(c, {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": false, "pele": 1}, eq); Jogador.arma(c.find_children("*", "Skeleton3D", true, false)[0], eq, {}); Pecas.anima(c).play("parado")
func _fila(L: Array, col: int, d: float) -> void:   ## põe em grade virada para a câmera
	for k in L.size():
		var u = (k % col - (col - 1) / 2.0) * d; var w = (k / col) * d * 1.25; L[k].call(Vector3(100 + (u + w) * 0.707, 0, 60 + (-u + w) * 0.707))
func p22() -> void:   # todas as linhas e conjuntos em fila
	await arena("espada_a", 5, "placa"); limpa_(); P.hud.visible = false; P.jogador.visible = false; P.zoom = 13.0; P.zoom_v = 13.0; var L = []; var A = Dados.ARMAS.keys(); var C = []; for m in ["placa", "couro", "pano"]: for v in ["", "_b", "_c", "_d", "_e", "_f"]: C.append(m + v)
	var capas = Itens.CAPAS.keys(); for k in 20: L.append(_boneco.bind([], []) if false else (func(p): _boneco(A[k] + "_" + "abcdefgh"[(k * 3) % 8], C[k % 18], 3 + k % 6, p, capas[k % 9])))
	_fila(L, 7, 1.5); vai(102, 62); await espera(1.0); await foto("22fila"); fim()
func p23() -> void:   # montarias
	await arena("espada_a", 5, "placa"); limpa_(); P.hud.visible = false; P.jogador.visible = false; P.zoom = 22.0; P.zoom_v = 22.0; var L = []
	for id in Dados.MONTARIAS: L.append(func(p):
		var M = Dados.MONTARIAS[id]; var m = Pecas.cena(M[5]).instantiate(); P.add_child(m); p.y = P.mundo.chao(p.x, p.z); m.position = p; m.rotation.y = PI * 0.6; for x in Pecas.veste(m): if M[6] != null: x.set_shader_parameter("geral", M[6])
		Pecas.anima(m).play("parado"); var c = Pecas.cena("gente").instantiate(); m.add_child(c); var s = Itens.ASSENTO.get(M[5], [0.36, -0.02]); c.position = Vector3(0, s[0], s[1]); var eq = {"peito": {"id": "peito_couro", "t": 3}, "pes": {"id": "pes_couro", "t": 3}}; Jogador.pinta(c, {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": false, "pele": 1}, eq); Pecas.anima(c).play("montado"))
	_fila(L, 7, 2.5); vai(104, 64); await espera(1.0); await foto("23montarias"); fim()
func p24() -> void:   # janelas da 2.0
	comeca("lanca_b", 5, "placa"); await espera(0.3); Jogo.missao = 99; Jogo.reis = 250000.0; Jogo.talentos["o_forja"] = [30, 0.0]; for k in ["lanca_c", "luvas_h", "capa_lumiar", "mao_orbe", "peito_placa_f", "cabeca_pano_e", "luz_g", "besta_f"]: Jogo.por(k, 6, 1, randi() % 5)
	for k in 8: Jogo.por("carga", k + 1, 1); Jogo.por(["feijoada", "churrasco", "pamonha", "canjica", "acaraje", "pocao_furia", "pocao_sombra", "pocao_vento"][k], 3, 4)
	P.hud.janela("mochila"); await espera(0.5); P.hud.jan.sel = 1; P.hud.jan.refaz(); await espera(0.3); await foto("24mochila"); P.hud.abre_oficina("forja"); await espera(0.4); P.hud.jan.nivel = 7; P.hud.jan.grupo = "lanca"; P.hud.jan.refaz(); await espera(0.3); await foto("24forja")
	P.hud.abre_oficina("mercado"); await espera(0.4); P.hud.jan.filtro = "carga"; P.hud.jan.aba = "m"; P.hud.jan.refaz(); await espera(0.3); await foto("24comercio"); P.hud.jan.filtro = "arma"; P.hud.jan.refaz(); await espera(0.3); await foto("24armas"); P.hud.janela("habilidades"); await espera(0.4); await foto("24hab"); P.hud.janela("talentos"); await espera(0.4); await foto("24tal"); fim()
func p25() -> void:   # lumiar: passagem, Ventania, fenda, renome
	comeca("luz_e", 8, "pano"); await espera(0.6); Jogo.missao = Dados.MISSOES.size() - 1; P.hud._missao(); vai(-51, -90); await espera(1.0); await foto("25porta"); var e = P.mundo.dados.entradas.filter(func(x): return x.tipo == "vendaval")[0]; P.hud.janela("entrada", e); await espera(0.4); await foto("25entrada"); P.hud.fechar()
	P.zoom = 13.0; P.zoom_v = 13.0; P.entrar(e); P.jogador.vida_max = 1e6; P.jogador.vida = 1e6; await espera(0.4); var i = P.mundo.inst; vai(i.fim.x + 3, i.fim.z + 4); await espera(2.4); await foto("25ventania"); P.sair(); await espera(0.3)
	P.entrar({"tipo": "fenda", "nome": "Fenda Faminta", "t": 7, "reg": 0, "x": e.x, "z": e.z}); P.jogador.vida_max = 1e6; P.jogador.vida = 1e6; await espera(0.4); i = P.mundo.inst; vai(i.fim.x + 3, i.fim.z + 5); await espera(2.2); await foto("25fenda"); P.sair(); Jogo.renome["lumiar"] = 60; P.hud.abre_oficina("prefeitura"); await espera(0.4); await foto("25renome"); fim()
func p26() -> void:   # habilidades novas em fila (--h=id:atraso,id:atraso)
	await arena("espada_a", 6, "placa"); var L = []; for x in arg("h").split(","): L.append([x.get_slice(":", 0), [float(x.get_slice(":", 1))]])
	await magias(L, "esqueleto"); fim()
func p27() -> void:   # guardião do mapa
	comeca("arcano_g", 8, "pano_e" if false else "pano"); await espera(0.4); Jogo.missao = 99; P.hud._missao(); var g = null; for x in P.grupos: if x.has("chefe") and not x.get("mini", false): g = x
	P.jogador.vida_max = 1e6; P.zoom = 17.0; P.zoom_v = 17.0; vai(g.x + 5, g.z + 2); P.jogador.vida = 1e6; await espera(3.2); for c in P.criaturas: if c.chefe != "": P.mira(c)
	await espera(1.4); await foto(Mundo.zona.id + "_chefe"); fim()
func p28() -> void:   # tira de quadros de uma habilidade: --h=id --t=0.1,0.3 --arma= --bicho= --lim (sem HUD)
	await arena(arg("arma", "fogo_a"), 6, arg("roupa", "placa")); var vr := arg("vai", ""); if vr != "": vai(float(vr.get_slice(",", 0)), float(vr.get_slice(",", 1))); await espera(0.3)
	P.zoom = float(arg("zoom", "11")); P.zoom_v = P.zoom; P.hud.visible = false
	for id in arg("h").split(","):
		var p: Vector3 = await feras(arg("bicho", "esqueleto"), 3, int(arg("n", "3"))); await espera(0.3); P.jogador.recarga.clear(); P.jogador.energia = 9999; P.jogador.lancar(id, p); var t0 := 0.0
		for q in arg("t", "0.1,0.35,0.6,0.9,1.3,2.2").split(","): await espera(float(q) - t0); t0 = float(q); await foto(id + "_" + q)
		await espera(1.5)
	fim()
func p29() -> void:   # chefe usando as habilidades dele: --chefe=golem --h=c_esmaga --t=
	await arena("espada_a", 6, "placa"); var p: Vector3 = await feras(arg("bicho", "golem_brasa"), 6, 1); P.hud.visible = false; var c = P.criaturas[0]; c.corpo.scale *= 1.7; c.alt_corpo *= 1.7; c.chefe = "Teste"; c.set_physics_process(false); c.set_process(false); P.zoom = 12.0; P.zoom_v = 12.0; P.jogador.vida_max = 1e6; P.jogador.vida = 1e6
	for id in arg("h").split(","):
		c.olha(P.jogador.position); c.recarga.clear(); c.lancar(id, P.jogador.position); var t0 := 0.0
		for q in arg("t", "0.2,0.6,0.9,1.2,1.6,2.4").split(","):
			while t0 < float(q) - 0.001: await get_tree().process_frame; var d := 1.0 / Engine.get_frames_per_second() if false else 0.05; c.base(d); t0 += d
			await foto(id + "_" + q)
		await espera(1.0)
	fim()
func p30() -> void:   # vídeo de demonstração (rodar com --write-movie)
	comeca("fogo_h", 7, "placa"); await espera(0.2); P.hud.visible = false; var J = P.jogador; Jogo.missao = 99
	var e: Dictionary = P.mundo.dados.entradas.filter(func(x): return x.tipo == "masmorra")[0] if P.mundo.dados.entradas.any(func(x): return x.tipo == "masmorra") else P.mundo.dados.entradas[0]; P.entrar(e); await espera(0.3); J.vida_max = 1e7; J.vida = 1e7; P.hud.visible = false
	var i = P.mundo.inst; vai(i.fim.x - 2.5, i.fim.z + 2.5); for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
	P.grupos.clear(); bicho("golem", 6, i.fim.x + 2.0, i.fim.z - 1.5, {"n": 1}); var g = P.criaturas[0]; g.corpo.scale *= 1.9; g.alt_corpo *= 1.9; g.chefe = "Colosso"; g.vida_max = 1e7; g.vida = 1e7; g.atk = 1; g.position = Vector3(i.fim.x + 2.0, P.mundo.chao(i.fim.x + 2.0, i.fim.z - 1.5), i.fim.z - 1.5); g.set_process(false); g.set_physics_process(false); P.zoom = 13.0; P.zoom_v = 13.0
	var solta := func(q, id: String, alvo, t: float):
		q.olha(alvo.position); q.recarga.clear(); q.energia = 9999.0; q.lancar(id, alvo.position); var s := 0.0
		while s < t: await get_tree().process_frame; var d := minf(get_process_delta_time(), 0.1); s += d; g.base(d); g.vida = g.vida_max; J.vida = J.vida_max; J.estados.clear(); J.position = Vector3(i.fim.x - 2.5, J.position.y, i.fim.z + 2.5)
	await solta.call(g, "c_esmaga", J, 3.0); await solta.call(J, "fogo_h", g, 2.0); await solta.call(J, "fog_meteoro", g, 2.8); await solta.call(J, "fog_sopro", g, 1.4); await solta.call(J, "gel_lanca", g, 1.8); await solta.call(J, "rai_tempestade", g, 2.4); await solta.call(J, "luz_a", g, 2.6); fim()
func p31() -> void:   # vitrine de corpos: --l=lobo,urso,... (luz do jogo, de perto)
	await arena("espada_a", 6, "placa"); P.hud.visible = false; P.jogador.visible = false; P.zoom = float(arg("zoom", "6")); P.zoom_v = P.zoom
	for id in arg("l").split(","):
		for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
		P.grupos.clear(); var J: Vector3 = P.jogador.position; bicho(id, 6, J.x + 0.6, J.z - 0.6); for c in P.criaturas: c.set_process(false); c.set_physics_process(false); c.position = J; c.rotation.y = 0.5
		P.jogador.vida = P.jogador.vida_max; await espera(0.7); await foto("v_" + id)
	fim()
func p32() -> void:   # vitrine do herói: --l=arma:roupa:nivel,...
	await arena("espada_a", 6, "placa"); P.hud.visible = false; P.jogador.visible = false; P.zoom = float(arg("zoom", "7")); P.zoom_v = P.zoom; var J: Vector3 = P.jogador.position; for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
	var k := 0; for x in arg("l").split(","): var q := x.split(":"); _boneco(q[0], q[1], int(q[2]), J + Vector3((k - 1.5) * 1.25, 0, -(k - 1.5) * 1.25), "capa", int(q[3]) if q.size() > 3 else 0); k += 1
	await espera(0.8); await foto("w_herois"); fim()
func p33() -> void: comeca("espada_a", 4, "placa"); await espera(1.0); vai(8, 14); await espera(1.0); await foto("33_" + arg("hora")); fim()   # como fica cada hora do dia
func p34() -> void:   # suprema no mapa: --h=sup_1 --t= segundos --hora=
	P.teste["tempo"] = 1; await arena("fogo_h", 7, "placa"); var vr := arg("vai", ""); if vr != "": vai(float(vr.get_slice(",", 0)), float(vr.get_slice(",", 1)))
	await espera(0.3); P.hud.visible = arg("hud") != ""; var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7; var id := arg("h", "sup_1"); var H: Dictionary = Dados.HAB[id]; var p: Vector3 = await feras(arg("bicho", "esqueleto"), 5, 4)
	for c in P.criaturas: c.vida_max = 1e7; c.vida = 1e7; c.atk = 0; c.espera_atk = 1e9; c.habs = []
	await espera(0.3); J.recarga.clear(); J.energia = 9999; if arg("anda") != "": Input.action_press(arg("anda")); await espera(0.2)
	J.lancar(id, P.criaturas[0].position); var t0 := 0.0
	for q in arg("t", "0.6,1.5,2.5,3.5,4.5,5.5").split(","): await espera(float(q) - t0); t0 = float(q); await foto("%s_%s" % [id, q])
	var L := []; for c in P.criaturas: L.append(int(1e7 - c.vida))
	print("dano ", L, " atk ", int(J.atk)); fim()
func p35() -> void:   # botão X e cartas das supremas (EXTRA=--toque para o celular)
	comeca("fogo_a", 4, "placa"); await espera(0.3); vai(100, 60); await feras("onca", 4, 2); P.mira(P.criaturas[0]); await espera(0.5); await foto("35barra")
	P.hud.janela("habilidades"); await espera(0.4); await foto("35topo"); for x in P.hud.jan.find_children("*", "ScrollContainer", true, false): x.scroll_vertical = 100000
	await espera(0.2); await foto("35fim"); fim()
func p36() -> void:   # demonstração: habilidades X soltas em sequência, lutando e andando (--hs=1,2,3)
	await arena("fogo_h", 7, "placa"); await espera(0.3); P.hud.visible = false; var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7
	await feras("esqueleto", 5, 5); for c in P.criaturas: c.vida_max = 1e7; c.vida = 1e7; c.vel_base *= 0.8
	var lados := ["ui_right", "ui_down", "ui_left", "ui_up"]; var i := 0
	for n in arg("hs", "1,2,3,4,5,6").split(","):
		var perto = P.criaturas.filter(func(c): return J.dist(c) < 14); if perto.is_empty(): await feras("esqueleto", 5, 5); perto = P.criaturas; for c in perto: c.vida_max = 1e7; c.vida = 1e7
		var l: String = lados[i % 4]; i += 1; J.recarga.clear(); J.energia = 9999; J.lancar("sup_" + n if n.is_valid_int() else n, perto[0].position); await espera(0.12); Input.action_press(l); await espera(1.3); Input.action_release(l); await espera(0.75)
	print("andou ate ", J.position); fim()
func p37() -> void:   # folhas de contato de todas as habilidades: --de= --passo= (ou --h=id,id): duas fotos de cada, 20 por folha
	await arena("espada_a", 7, "placa"); await espera(0.3); P.hud.visible = false; var J = P.jogador; J.vida_max = 1e9; J.vida = 1e9; await feras("esqueleto", 5, 3); var C: Array = P.criaturas.duplicate(); var o: Vector3 = J.position
	var L := []; for id in Dados.HAB: if Dados.HAB[id].t != "suprema": L.append(id)
	if arg("h") != "": L = Array(arg("h").split(","))
	else: L = L.slice(int(arg("de", "0")), int(arg("de", "0")) + int(arg("passo", "20")))
	var F := Image.create(2400, 1000, false, Image.FORMAT_RGB8); var n := 0; var pior := 0
	for id in L:
		var h: Dictionary = Dados.HAB[id]; J.pulo = {}; J.tufao = {}; J.estados.clear(); P.zonas.clear(); J.position = o; J.rotation.y = 0.9; J.vida = 1e9; P.foco = o; J.parar()
		for t in P.tiros: t.no.queue_free(); if t.get("fx") != null and is_instance_valid(t.fx): t.fx.queue_free()
		P.tiros.clear(); for s in Desenho.acesos: if is_instance_valid(s): s.queue_free()
		Desenho.acesos.clear(); var longe: float = clampf(h.get("alc", 3.0) * 0.55, 1.5, 5.0); var d := Vector3(sin(0.9), 0, cos(0.9)); if h.t in ["area", "zona"]: longe = minf(2.6, h.get("alc", 0.0))
		for k in C.size(): var c = C[k]; if is_instance_valid(c): c.vida_max = 1e9; c.vida = 1e9; c.atk = 0; c.espera_atk = 1e9; c.habs = []; c.estados.clear(); c.position = o + d * maxf(longe, 1.8) + Vector3(0.9 * (k - 1), 0, 0.9 * (1 - k)); c.position.y = P.mundo.chao(c.position.x, c.position.z)
		var p: Vector3 = o + d * longe; p.y = P.mundo.chao(p.x, p.z); var t0 := Time.get_ticks_usec(); if h.has("anim"): J.toca(h.anim, 1.0, 0.8, 0.0)
		J._soltar(id, p); var us := Time.get_ticks_usec() - t0; pior = maxi(pior, us); var cam := 0; for s in Desenho.acesos: if is_instance_valid(s): cam += s.L.size()
		var T0: float = h.get("atraso", 0.22 if h.get("fx", "") == "espada" else 0.0); var tt: Array = {"tiro": [0.12, 0.2], "zona": [0.5, 0.9], "tufao": [0.5, 0.6], "buff": [0.25, 0.4], "cura": [0.3, 0.3], "investida": [0.12, 0.3]}.get(h.t, [maxf(0.12, T0 - 0.12) if T0 > 0 else 0.1, 0.28])
		for q in 2:
			await espera(tt[q]); await RenderingServer.frame_post_draw; var im: Image = get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var w := im.get_width(); var al := im.get_height(); im = im.get_region(Rect2i(int(w * 0.19), int(al * 0.17), int(w * 0.62), int(al * 0.735))); im.resize(300, 200, Image.INTERPOLATE_BILINEAR); F.blit_rect(im, Rect2i(0, 0, 300, 200), Vector2i(((n % 4) * 2 + q) * 300, (n / 4) * 200))
		print(n, " ", id, " ", Desenho.desenho(h), " ms ", us / 1000, " camadas ", cam); n += 1
	F.save_png(out + "/folha_" + arg("de", "x") + ".png"); fim()
func p38() -> void:   # folhas das habilidades X: --hs=7,8,9 : oito quadros de cada, uma por linha
	await arena("fogo_h", 7, "placa"); await espera(0.3); P.hud.visible = false; var J = P.jogador; J.vida_max = 1e9; J.vida = 1e9; await feras("esqueleto", 5, 3); var o: Vector3 = J.position; var ls := arg("hs", "7,8,9,10,11").split(",")
	var F := Image.create(8 * 330, ls.size() * 230, false, Image.FORMAT_RGB8); var n := 0
	for x in ls:
		var id := "sup_" + x; var H: Dictionary = Dados.HAB[id]; J.position = o; J.recarga.clear(); J.energia = 9999; J.vida = 1e9; P.foco = o; J.rotation.y = 0.9; J.parar(); var d := Vector3(sin(0.9), 0, cos(0.9)); var dist: float = 3.4 if H.get("sup", 0) not in [14, 26] else 5.6; var tot := 0.0
		for k in P.criaturas.size(): var c = P.criaturas[k]; c.vida_max = 1e9; c.vida = 1e9; c.atk = 0; c.espera_atk = 1e9; c.habs = []; c.estados.clear(); c.position = o + d * dist + Vector3(1.1 * (k - 1), 0, 1.1 * (1 - k)); c.position.y = P.mundo.chao(c.position.x, c.position.z)
		await espera(0.1); var t0 := Time.get_ticks_usec(); J.lancar(id, P.criaturas[1].position); var us := Time.get_ticks_usec() - t0; var ant := 0.0
		for q in 8:
			var tq: float = [0.15, 0.32, 0.45, 0.58, 0.72, 0.95, 1.25, 1.6][q]; await espera(tq - ant); ant = tq; await RenderingServer.frame_post_draw; var im: Image = get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var w := im.get_width(); var al := im.get_height(); im = im.get_region(Rect2i(int(w * 0.15), int(al * 0.05), int(w * 0.70), int(al * 0.87))); im.resize(330, 230, Image.INTERPOLATE_BILINEAR); F.blit_rect(im, Rect2i(0, 0, 330, 230), Vector2i(q * 330, n * 230)); if arg("ic") != "" and absf(tq - float(arg("ic"))) < 0.01: get_viewport().get_texture().get_image().save_png(out + "/ic_" + x + ".png")
		await espera(0.6); for c in P.criaturas: tot = maxf(tot, 1e9 - c.vida)
		print(id, " ms ", us / 1000, " dano/atk ", snappedf(tot / J.atk, 0.01)); n += 1; F.save_png(out + "/x_" + ls[0] + ".png")
	fim()
func p40() -> void:   # versão 4: um mapa em terra firme com bichos em volta (--zona= --l=lobo,urso --arma= --roupa=)
	var L: PackedStringArray = arg("l", "lobo,urso,javali").split(","); comeca(arg("arma", "espada_c"), 4, arg("roupa", "placa")); await espera(0.4); var m = P.mundo; var melhor := Vector3.ZERO; var nota := -1e9; var r := RandomNumberGenerator.new(); r.seed = int(arg("sem", "3"))
	for i in 400:   # lugar seco, com cenário por perto e chão livre no meio
		var p := Vector3(r.randf_range(-85, 85), 0, r.randf_range(-85, 85)); if not m.livre(p.x, p.z) or m.h(p.x, p.z) < m.agua + 0.5: continue
		var n := 0.0; for a in 16: for d in [3.0, 6.0, 9.0]: var q: Vector3 = p + Vector3(cos(a * TAU / 16), 0, sin(a * TAU / 16)) * d; n += (1.0 if m.livre(q.x, q.z) else (-1.2 if d < 5 else 0.9)); if m.h(q.x, q.z) < m.agua: n -= 1.5
		if n > nota: nota = n; melhor = p
	var jt := arg("junto"); if jt != "" and not m.dados.objetos.has(jt): for q in ["carvalho", "acacia", "buriti", "ipe_amarelo", "pinheiro", "pinheiro_neve", "pinheiro_luz", "salgueiro", "morta", "mandacaru"]: if m.dados.objetos.has(q): jt = q; break
	if jt != "": var o: Array = m.dados.objetos[jt][int(arg("sem", "3")) % m.dados.objetos[jt].size()]; melhor = Vector3(o[0] + 1.5, 0, o[1] + 5.0)
	vai(melhor.x, melhor.z); await espera(0.6); for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
	var J: Vector3 = P.jogador.position; Jogo.missao = 99; P.hud._missao(); P.zoom = float(arg("zoom", "13")); P.zoom_v = P.zoom
	for i in L.size(): var a := TAU * (i + 0.35) / L.size(); bicho(L[i], 4, J.x + cos(a) * 4.6, J.z + sin(a) * 4.6)
	for c in P.criaturas: c.vida_max *= 60; c.vida = c.vida_max; c.atk = 1
	await espera(float(arg("t", "1.6"))); await foto("40" + arg("zona", "x")); fim()
func p41() -> void:   # filme da versão 4: anda, luta e segue (--zona= --l=bichos --arma= --roupa= --hs=Q,W,E,X --nv=5 --monta=1)
	comeca(arg("arma", "espada_c"), int(arg("nv", "5")), arg("roupa", "placa")); await espera(0.3); var J = P.jogador; Jogo.missao = 99; J.vida_max = 1e7; J.vida = 1e7; P.zoom = float(arg("zoom", "12")); P.zoom_v = P.zoom; P.hud.visible = false
	if arg("dentro") != "": P.entrar(_porta(arg("dentro"))); await espera(0.3); J.vida_max = 1e7; J.vida = 1e7; var g = P.mundo.inst.grupos[0]; vai(g.x - 5, g.z + 4); P.hud.visible = false
	else:
		var m = P.mundo; var r := RandomNumberGenerator.new(); r.seed = int(arg("sem", "3")); var melhor := Vector3.ZERO; var nota := -1e9
		for i in 400:
			var p := Vector3(r.randf_range(-85, 85), 0, r.randf_range(-85, 85)); var n := 0.0
			for k in 12: for d in [0.0, 3.0, 6.0, 10.0]: var q: Vector3 = p + Vector3(cos(k * TAU / 12), 0, sin(k * TAU / 12)) * d; n += (1.0 if m.livre(q.x, q.z) else (-2.0 if d < 5 else 0.9)) - (4.0 if m.h(q.x, q.z) < m.agua + 0.3 else 0.0)
			if n > nota: nota = n; melhor = p
		if arg("junto") != "": var o: Array = m.dados.objetos[arg("junto")][int(arg("sem", "3")) % m.dados.objetos[arg("junto")].size()]; melhor = Vector3(o[0] - 8.0, 0, o[1] + 3.5)
		vai(melhor.x, melhor.z)
	await espera(0.4); for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
	Input.action_press("ui_right"); await espera(1.1); Input.action_press("ui_down"); await espera(0.8); Input.action_release("ui_right"); Input.action_release("ui_down"); var L: PackedStringArray = arg("l", "lobo,urso_neve,javali").split(","); var c0: Vector3 = J.position
	for i in L.size(): var a := 0.4 + 2.2 * i / L.size(); bicho(L[i], 5, c0.x + cos(a) * 6.5, c0.z + sin(a) * 6.5)
	for c in P.criaturas: c.vida_max *= 30; c.vida = c.vida_max; c.atk = 1
	await espera(1.3)
	for h in arg("hs", "Q,E,W").split(","):
		var v = P.criaturas.filter(func(c): return is_instance_valid(c) and c.vida > 0); if v.is_empty(): break
		J.recarga.clear(); J.energia = 9999; J.vida = J.vida_max
		if h.length() == 1: J.usar(h, v[0].position)
		else: J.lancar(h, v[0].position)
		await espera(1.5); for c in v: if is_instance_valid(c): c.vida = minf(c.vida, c.vida_max * 0.02) if h == arg("hs", "Q,E,W").split(",")[-2 if arg("hs", "Q,E,W").split(",").size() > 1 else -1] else c.vida
	await espera(1.2); fim()
func p42() -> void:   # ações de perto, quadro a quadro: --f=minerio,madeira,fibra,pedra,couro,peixe,anda,para,ataca  --n=quadros --passo=segundos --zoom=
	comeca(arg("arma", "espada_c"), int(arg("nv", "3")), arg("roupa", "placa")); await espera(0.4); P.hud.visible = false; Jogo.missao = 99; var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7; var L := arg("f", "minerio,madeira,fibra,couro").split(","); var n := int(arg("n", "10")); var W := 200; var H := 230
	for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [100, 0.0]
	Jogo.equip["kit"] = Jogo.it("kit", 4); var F := Image.create(n * W, L.size() * H, false, Image.FORMAT_RGB8); P.zoom = float(arg("zoom", "4.6")); P.zoom_v = P.zoom; var o0: Vector3 = J.position
	for li in L.size():
		var q := L[li]; for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
		for g in P.grupos: g.volta = 999.0
		J.parar()
		if q in ["anda", "para", "ataca", "vira"]: vai(o0.x + 9, o0.z + 9); await espera(0.3)
		if q == "ataca": var c = bicho("javali", 3, J.position.x + 1.4, J.position.z + 1.4)[0]; c.vida_max = 1e8; c.vida = 1e8; c.atk = 0; J.mandar({"tipo": "bater", "alvo": c}); await espera(0.5)
		elif q in ["anda", "vira"]: Input.action_press("ui_right"); await espera(0.6)
		elif q == "para": Input.action_press("ui_right"); await espera(0.7); Input.action_release("ui_right")
		elif q == "couro": vai(o0.x + 4, o0.z); var c = bicho("lobo", 3, J.position.x + 1.6, J.position.z + 1.6)[0]; await espera(0.2); c.vida = 0; c.morrer(J); c.couro = 20; J.mandar({"tipo": "esfolar", "alvo": c}); await espera(1.6)
		else:
			var r = null; for x in P.mundo.recursos: if x.id == q and x.t <= 4 and x.cheio > 0 and P.mundo.cabe(x.p + Vector3(1.6, 0, 1.6)) and (r == null or x.p.distance_to(o0) < r.p.distance_to(o0)): r = x
			r.cheio = 50; r.tot = 50; vai(r.p.x + 1.7, r.p.z + 0.6); J.mandar({"tipo": "coletar", "alvo": r}); await espera(1.2)
		for k in n:
			if q == "vira" and k == 3: Input.action_release("ui_right"); Input.action_press("ui_left")
			await RenderingServer.frame_post_draw; var im: Image = get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var w := im.get_width(); var a := im.get_height(); im = im.get_region(Rect2i(int(w * 0.5 - a * 0.35), int(a * 0.12), int(a * 0.70), int(a * 0.80))); im.resize(W, H, Image.INTERPOLATE_LANCZOS); F.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k * W, li * H)); await espera(float(arg("passo", "0.1")))
		Input.action_release("ui_right"); Input.action_release("ui_left"); print(q, " ", J.ordem.get("tipo", "-"), " ", J.anim.current_animation); F.save_png(out + "/acoes_" + arg("nome", "a") + ".png")
	fim()
func p43() -> void:   # veio encantado, foco e temporada
	comeca("espada_c", 5, "placa"); await espera(0.3); Jogo.missao = 99; P.hud._missao(); P.grupos.clear(); P.zoom = 9.0; P.zoom_v = 9.0; var J = P.jogador; for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [100, 0.0]
	Jogo.equip["kit"] = Jogo.it("kit", 6); var L = P.mundo.recursos.filter(func(x): return x.id in ["minerio", "pedra"] and x.t in [2, 3, 4, 5]); var r = L[0]; for k in 3: var x = L[0] if k == 0 else null; if k > 0: for y in L: if y != r and y.enc == 0 and (x == null or y.p.distance_to(r.p) < x.p.distance_to(r.p)): x = y
	r.enc = 3; P._brilha(r); var p = P.mundo.perto_livre(r.p + Vector3(1.8, 0, 1.8)); vai(p.x, p.z); await espera(0.8); J.mandar({"tipo": "coletar", "alvo": r}); await espera(1.4); await foto("43veio"); J.parar()
	Jogo.temporada = {"id": Jogo.mes(), "p": 1234, "pegou": [0, 1]}; P.hud.janela("missoes"); P.hud.jan.aba = "temporada"; P.hud.jan.refaz(); await espera(0.3); await foto("43temporada"); P.hud.fechar(true)
	Jogo.usa_foco = true; Jogo.por("minerio", 4, 80); Jogo.por("barra", 3, 40); P.hud.janela("oficina", "forja"); await espera(0.3); P.hud.jan.nivel = 4; P.hud.jan.aba = "refinar"; P.hud.jan.refaz(); await espera(0.3); await foto("43foco"); fim()
func p44() -> void:   # vídeo da coleta: corre, faz os quatro ofícios e colhe o mais perto depois da luta (rodar com --write-movie)
	comeca("espada_c", 5, "placa"); await espera(0.3); P.hud.visible = false; Jogo.missao = 99; P.zoom = 7.5; P.zoom_v = 7.5; var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7; P.grupos.clear()
	for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [100, 0.0]
	Jogo.equip["kit"] = Jogo.it("kit", 6); await espera(0.8)
	for q in ["madeira", "minerio", "fibra"]:
		limpa_(); var L = P.mundo.recursos.filter(func(x): return x.id == q and x.t <= 5 and x.cheio > 0 and P.mundo.cabe(x.p + Vector3(5, 0, 2))); if L.is_empty(): continue
		var r = L[0]; vai(r.p.x + 5, r.p.z + 2); await espera(0.1)
		if q == "minerio": var c = bicho("lobo", 2, r.p.x + 4.0, r.p.z + 1.0)[0]; c.vida = 30; J.mandar({"tipo": "bater", "alvo": c}); await espera(2.6)
		J.mandar({"tipo": "coletar", "alvo": r}); await espera(4.2)
	limpa_(); Input.action_press("ui_right"); await espera(1.3); Input.action_press("ui_down"); await espera(1.0); Input.action_release("ui_right"); await espera(1.0); Input.action_release("ui_down"); await espera(1.0); fim()
func p45() -> void:   # trocar de equipamento tem de mudar o personagem: do jeito que o dono joga (mochila -> equipar)
	comeca("espada_a", 2, "placa"); await espera(0.5); Jogo.missao = 99; P.hud.visible = false; P.grupos.clear(); var J = P.jogador; P.zoom = 4.6; P.zoom_v = 4.6
	for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [100, 0.0]
	Jogo.equip.erase("capa"); Jogo.mudou.emit(); await espera(0.5); var L := []; var F := Image.create(8 * 250, 420, false, Image.FORMAT_RGB8)
	for q in [[], ["machado_b", 3], ["arco_c", 4], ["fogo_b", 5], ["peito_couro_b", 4], ["cabeca_pano_e", 5], ["pes_couro_c", 3], ["cabeca_placa_f", 6, "peito_placa_f", "pes_placa_f"]]:
		for x in q: if x is String: Jogo.mochila.append(Jogo.it(x, q[1])); print("equipou ", x, " ", Jogo.equipar(Jogo.mochila.size() - 1))
		await espera(0.6); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var c := im.get_size() / 2; F.blit_rect(im, Rect2i(c.x - 125, c.y - 230, 250, 420), Vector2i(L.size() * 250, 0)); L.append(q)
		print("no corpo: ", J.esq.get_children().map(func(m): return m.name), " mao ", J.mao.keys().map(func(k): return J.mao[k].get_meta("nome", "?")))
	F.save_png(out + "/45troca.png"); P.hud.visible = true; P.hud.janela("mochila"); await espera(0.4); await foto("45mochila"); fim()
func p46() -> void:   # monstro novo em luta, de perto: --m=escorpiao
	comeca("espada_c", 5, "placa"); await espera(0.4); P.hud.visible = false; Jogo.missao = 99; P.grupos.clear(); for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
	var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7; P.zoom = 8.0; P.zoom_v = 8.0; vai(20, -60); await espera(0.3); var c = bicho(arg("m", "escorpiao"), 4, J.position.x - 1.6, J.position.z - 1.6)[0]; c.vida_max = 1e8; c.vida = 1e8; J.mandar({"tipo": "bater", "alvo": c})
	for i in 5: await espera(0.55); await foto("46luta%d" % i)
	fim()
func p47() -> void:   # passada na grama, de perto: quadros seguidos num só cartaz
	comeca("espada_c", 5, "placa"); await espera(0.4); P.hud.visible = false; P.grupos.clear(); for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
	var J = P.jogador; P.zoom = 8.0; P.zoom_v = 8.0; var bom := Vector3(20, 0, -60); var mais := -1; seed(11)
	for i in 400: var x := randf_range(-90, 90); var z := randf_range(-90, 90); var n := 0; for a in 10: n += 1 if P.mundo.livre(x + a * 0.6, z) and P.mundo._peso0.get_pixel(int(x + a * 0.6 + P.mundo.M), int(z + P.mundo.M)).r > 0.6 and P.mundo._mancha.get_noise_2d(x + a * 0.6, z) > 0.25 and not P.mundo.na_cidade(Vector3(x, 0, z)) else 0; if n > mais and Vector2(x, z).length() > 60: mais = n; bom = Vector3(x, 0, z)
	vai(bom.x, bom.z); await espera(0.5); var F := Image.create(1500, 1000, false, Image.FORMAT_RGB8)
	for i in 6:
		J.direcao = Vector3(1, 0, 0) if i < 4 else Vector3.ZERO; await espera(0.6 if i < 4 else 0.4); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var c := im.get_size() / 2; F.blit_rect(im, Rect2i(c.x - 250, c.y - 230, 500, 500), Vector2i((i % 3) * 500, (i / 3) * 500))
	F.save_png(out + "/47grama.png")
	var arv := []; for r in P.mundo.recursos: if r.id == "madeira" and not P.mundo.na_cidade(r.p): arv.append(r)
	var v: Vector3 = P.cam.global_position - J.position; v.y = 0; v = v.normalized(); P.zoom = 16.0; P.zoom_v = 16.0; arv.sort_custom(func(x, y): return x.p.length() < y.p.length())
	for i in 4: var q: Vector3 = arv[i * 3].p - v * [1.2, 2.5, 4.0, 5.5][i]; J.position = q; P.foco = q; await espera(1.6); await foto("47copa%d" % i)
	fim()
