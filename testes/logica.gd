extends "res://testes/roteiro.gd"
## Confere as regras sem desenhar nada: testes/logica.sh
var ruins := 0
func ok(c: bool, t: String) -> void: if not c: ruins += 1; print("FALHOU ", t)
func limpa() -> void: for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
func p1() -> void: await _cria(0)
func p16() -> void: await _cria(1)
func p17() -> void: await _cria(2)
func p18() -> void: await _cria(3)
func _cria(resto: int) -> void:  # cria e veste de tudo
	comeca(); await espera(0.3); limpa(); var tem := {}
	for r in P.mundo.recursos: tem["%s%d" % [r.id, r.t]] = tem.get("%s%d" % [r.id, r.t], 0) + 1
	print(tem); Jogo.talentos.clear(); for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [60, 0.0]
	for of in Dados.OFICINAS: for id in Dados.criaveis(of): if absi(hash(id)) % 4 == resto: for t in ([Dados.nivel_min(id)] if Dados.tipo(id) == "montaria" else [Dados.nivel_min(id), 7 + (hash(id) % 2)]):
		Jogo.mochila.clear(); Jogo.reis = 1e6; var r = Dados.receita(id, t); var custo := 0.0
		for m in r: Jogo.por(m, t, r[m]); custo += Jogo.preco({"id": m, "t": t}, true) * r[m]
		var i = Jogo.criar(id, t); ok(not i.is_empty(), "criar %s %d: %s" % [id, t, Jogo.pode_criar(id, t)])
		if i.is_empty(): continue
		ok(Dados.icone(i) != null, "icone " + id); var v = Jogo.preco({"id": id, "t": t, "e": 0, "q": 0}, false) * i.n
		if v > custo and Dados.tipo(id) != "montaria": print("LUCRO FACIL ", id, " ", t, " gasta ", custo, " vende ", v)
		var k = -1; for x in Jogo.mochila.size(): if Jogo.mochila[x].id == id: k = x
		if Dados.tipo(id) == "mao2": Jogo.equip.arma = Jogo.it("espada_a", 1)
		if not Dados.empilha(id): ok(Jogo.equipar(k), "equipar " + id); for h in Jogo.habilidades().values(): ok(Dados.HAB.has(h), "hab " + str(h)); 
		var n = Jogo.numeros(); for y in n: ok(not (n[y] is float) or is_finite(n[y]), "numero " + y)
	print("RUINS ", ruins); fim()
func p14() -> void:  # refino, encanto, banco, salvar e missões
	comeca(); await espera(0.3); limpa(); for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [60, 0.0]
	Jogo.reis = 1e6
	for m in Dados.REFINO: for t in range(1, 9): Jogo.mochila.clear(); Jogo.por(m, t, 20); Jogo.por(Dados.REFINO[m], t - 1, 20) if t > 1 else null; ok(Jogo.refinar(m, t, 5) == 5, "refinar %s %d" % [m, t])
	Jogo.mochila.clear(); Jogo.por("essencia", 4, 130); var a = Jogo.it("espada_a", 4); for k in 4: ok(Jogo.encantar(a), "encantar")
	ok(not Jogo.encantar(a), "encanto 5 deveria negar")
	Jogo.reis = 500.0; ok(Jogo.comprar({"id": "madeira", "t": 1}, 10), "comprar"); Jogo.vender(Jogo.mochila.size() - 1, 10); ok(Jogo.reis < 500, "comprar e vender dá lucro")
	Jogo.banco = [{"id": "couro", "t": 2, "n": 7, "e": 0, "q": 0}]; Jogo.jogando = true; P.salva_tudo(); var antes = JSON.stringify([Jogo.mochila, Jogo.banco, Jogo.equip, Jogo.talentos, snappedf(Jogo.reis, 0.01)], "", true); Jogo.novo("X", Jogo.visual); ok(Jogo.carregar(9), "carregar"); ok(JSON.parse_string(antes) == JSON.parse_string(JSON.stringify([Jogo.mochila, Jogo.banco, Jogo.equip, Jogo.talentos, snappedf(Jogo.reis, 0.01)], "", true)), "salvo diferente")
	Jogo.missao = 0; Jogo.missao_n = 0; Jogo.equip = {"arma": Jogo.it("espada_a", 1)}; Jogo.mochila.clear()
	for m in Dados.MISSOES:
		if m.t in ["equipar"]: Jogo.equip[m.a] = Jogo.it({"arma": "espada_a", "peito": "peito_couro", "pes": "pes_couro"}.get(m.a, m.a), 1); Jogo.confere_missao()
		if m.t.begins_with("ter"): Jogo.por(m.a, 1, m.q)
		var ant = Jogo.missao; if m.t == "equipar": ant -= 1
		elif m.t == "arma": Jogo.equip.arma = Jogo.it("espada_a", m.q); Jogo.confere_missao()
		elif m.t == "capa": Jogo.equip.capa = Jogo.it("capa_lumiar", 4); Jogo.confere_missao()
		elif m.t == "renome": Jogo.fama(60)
		elif m.t == "montaria": Jogo.equip.montaria = Jogo.it("cavalo", 3); Jogo.confere_missao()
		elif m.t == "sitio": Jogo.reis = 1e6; ok(Jogo.sitio_sobe(), "comprar sítio")
		else: var niv = int(m.t.right(1)) if m.t.right(1).is_valid_int() else 1; Jogo.conta(m.t.rstrip("0123456789"), m.a if m.a != "" else "x", m.q, niv)
		await espera(0.15); ok(Jogo.missao > ant, "missao " + m.n)
	for c in Jogo.contratos.duplicate(): c.feito = c.q
	for k in 3: Jogo.receber(k)
	ok(Jogo.contratos.size() == 3 and not Jogo.contratos[0].pago, "contratos novos"); print("RUINS ", ruins); fim()
func p2() -> void: await _habs(0)
func p4() -> void: await _habs(1)
func p5() -> void: await _habs(2)
func _habs(resto: int) -> void:
	await arena("espada_a", 5, "placa"); var J = P.jogador; var zero := []; var nn := -1
	for id in Dados.HAB:
		nn += 1; if nn % 3 != resto: continue
		if id.begins_with("m_") or id.begins_with("c_"): continue
		vai(100, 60); limpa(); J.vida_max = 9000; J.vida = 5000; J.energia = 0.0; J.energia_max = 999; J.recarga.clear(); J.prep = {}; J.tr_anim = 0; J.efeitos.clear() if "efeitos" in J else null
		var sup: bool = Dados.HAB[id].t == "suprema"; var L = bicho("golem", 3, J.position.x + (maxf(Dados.HAB[id].alc, 2.5) if sup else 2.5), J.position.z + (0.0 if sup else 0.5), {"n": 2, "r": 0.5}); for c in L: c.vida_max = 1e6; c.vida = 1e6; c.atk = 0
		await espera(0.1); J.energia = 900; var v0 = L[0].vida + L[1].vida; var jv = J.vida; J.lancar(id, L[0].position); await espera(2.8 if sup else 2.4); var h = Dados.HAB[id]; var dano = v0 - L[0].vida - L[1].vida
		if (sup or h.get("dano", 0) > 0) and dano <= 0: zero.append(id)
		if h.get("cura", 0) > 0 and J.vida <= jv: zero.append(id + "(cura)")
	print("SEM EFEITO ", zero); ruins += zero.size(); print("RUINS ", ruins); fim()
func p6() -> void: await _bichos(0)
func p15() -> void: await _bichos(1)
func _bichos(resto: int) -> void:  # bichos batem
	var i := 0
	await arena("espada_a", 5, "placa"); var J = P.jogador; J.vida_max = 1e6
	for tp in Dados.BICHOS:
		if not Dados.BICHOS[tp][9] or tp in ["rainha_raiz", "rival"]: continue
		i += 1; if i % 2 != resto: continue
		vai(100, 60); limpa(); J.vida = 1e6; var c = bicho(tp, 4, J.position.x + 5, J.position.z)[0]; c.vida_max = 1e6; c.vida = 1e6; await espera(4.5); ok(J.vida < 1e6 and c.alvo == J, "bicho não ataca: " + tp)
	print("RUINS ", ruins); fim()
func p7() -> void:  # chefes, morte e túmulo
	await arena("espada_a", 5, "placa"); var J = P.jogador; J.vida_max = 1e6; limpa(); for g in P.grupos: g.ativo = false
	for q in [["rainha_raiz", 0, -276], ["golem_brasa", 276, 0], ["sapo", 0, 278], ["golem_gelo", -276, 0]]:
		vai(q[1], q[2]); J.vida_max = 1e6; J.vida = 1e6; await espera(2.5); var b = null; for c in P.criaturas: if c.chefe != "": b = c
		ok(b != null, "chefe ausente " + q[0]); if b == null: continue
		await espera(7.0); ok(J.vida < 1e6, "chefe não fere " + q[0]); var r0 = Jogo.reis; b.vida = 1; P.jogador.bater(b, 5.0); await espera(0.5); ok(b.morto and Jogo.reis > r0, "chefe não morre/paga " + q[0]); print(q[0], " mochila ", Jogo.mochila.size(), " dano ", int(1e6 - J.vida)); limpa()
	Jogo.mochila.clear(); for k in 30: Jogo.por("espada_a", 1)
	vai(-250, 0); J.vida = 1; var m = bicho("golem", 6, J.position.x + 2, J.position.z)[0]; await espera(6); ok(J.morto, "não morreu"); ok(Jogo.mochila.is_empty() and Jogo.tumulo.has("itens"), "tumulo"); P.hud.fechar(); P.renascer(); await espera(0.5); ok(not J.morto and P.mundo.na_cidade(J.position), "renascer")
	for k in 10: Jogo.por("espada_a", 1)
	var lim = Jogo.vagas(); P.usa({"tipo": "tumulo"}); ok(Jogo.mochila.size() == mini(lim, 40), "recuperou %d" % Jogo.mochila.size()); ok(Jogo.tumulo.is_empty() == (lim >= 40), "resto do tumulo"); print("RUINS ", ruins); fim()
func p3() -> void:  # sai andando da cidade e colhe cada recurso de nível 1 e 2; vai a cada oficina
	comeca("espada_a", 2, "couro"); await espera(0.3); var J = P.jogador; J.vida_max = 1e6; J.vida = 1e6; Jogo.missao = 99; J.position = P.mundo.perto_livre(Vector3(0, 2, 6.5))
	for n in P.npcs:
		if n.get("of", "") == "": continue
		J.mandar({"tipo": "usar", "alvo": n}); var t = 0.0; while P.hud.jan == null and t < 25: await espera(0.25); t += 0.25
		ok(P.hud.jan != null, "não chegou em " + n.of); if P.hud.jan: P.hud.fechar()
	for id in ["madeira", "pedra", "minerio", "fibra", "couro"]: for t in [1, 2]:
		var m = null; for r in P.mundo.recursos: if r.id == id and r.t == t and r.cheio > 0 and (m == null or r.p.length() < m.p.length()): m = r
		if m == null: print("sem ", id, t); continue
		if J.position.length() > 90: vai(0, 9)
		var a = Jogo.tem(id, t); J.mandar({"tipo": "coletar", "alvo": m}); var s = 0.0; while Jogo.tem(id, t) == a and s < 40: await espera(0.25); s += 0.25; J.vida = 1e6; if J.ordem.is_empty(): J.mandar({"tipo": "coletar", "alvo": m})
		ok(Jogo.tem(id, t) > a, "não colheu %s %d em %s (parou %s)" % [id, t, m.p, J.position]); print(id, t, " em ", s, "s")
	print("RUINS ", ruins); fim()
func dedo(p: Vector2, baixo: bool, i := 0) -> void: var e = InputEventScreenTouch.new(); e.index = i; e.position = get_viewport().get_final_transform() * p; e.pressed = baixo; Input.parse_input_event(e); await espera(0.1)
func arrasta(p: Vector2, i := 0) -> void: var e = InputEventScreenDrag.new(); e.index = i; e.position = get_viewport().get_final_transform() * p; Input.parse_input_event(e); await espera(0.1)
func toca(p: Vector2, i := 0) -> void: await dedo(p, true, i); await dedo(p, false, i); await espera(0.3)
func meio(c: Control) -> Vector2: return c.get_global_rect().get_center()
func acha(raiz: Node, t: String) -> Control:
	for b in raiz.find_children("*", "Button", true, false): if b.text == t and b.is_visible_in_tree(): return b
	return null
func p8() -> void:  # dedos (EXTRA=--toque)
	Jogo.apagar(0) if FileAccess.file_exists(Jogo.ARQ % 0) else null; await espera(1.0); ok(P.toque, "modo toque"); await toca(meio(acha(P, "Novo personagem"))); ok(P.inicio.fase == "criar", "toque em novo personagem"); await espera(0.4)
	P.inicio.nome.text = "Teste"; var b = acha(P, "Começar"); ok(b != null, "botão começar"); await toca(meio(b)); await espera(1.2); ok(Jogo.jogando and P.jogador != null, "não entrou no jogo"); if P.jogador == null: fim(); return
	ok(H_().jan_nome == "fala", "abertura"); for k in 3: await toca(meio(acha(P, "Entendi" if k == 2 else "Continuar"))); await espera(0.2)
	ok(H_().jan == null, "abertura não fechou"); Jogo.equip = {"arma": Jogo.it("espada_a", 1), "peito": Jogo.it("peito_couro", 1), "pes": Jogo.it("pes_couro", 1), "pocao": {"id": "pocao_vida", "t": 1, "e": 0, "q": 0, "n": 3}}; P.jogador.vestir()
	var J = P.jogador; var H = P.hud; var p0 = J.position; var j = meio(H.joy); await dedo(j, true, 1); await arrasta(j + Vector2(60, 10), 1); await espera(1.5); ok(J.position.distance_to(p0) > 3, "direcional andou %.1f" % J.position.distance_to(p0)); var p1x = J.position
	var cx = {}; for x in H.bots: cx[x.rotulo if x.rotulo != "" else x.tipo] = x
	await toca(meio(cx["Q"]), 2); await espera(0.5); ok(J.recarga.size() > 0, "Q com o outro dedo"); await dedo(j, false, 1); var parou = J.position; await espera(0.6); ok(J.position.distance_to(parou) < 1.0, "não parou ao soltar")
	await dedo(meio(cx["E"]), true); await arrasta(meio(cx["E"]) + Vector2(-70, -40)); ok(P.mira_no.visible, "mira ao arrastar"); await dedo(meio(cx["E"]) + Vector2(-70, -40), false); await espera(0.4); ok(not P.mira_no.visible, "mira some"); ok(J.recarga.size() > 1, "E mirado")
	var menus = H.find_children("*", "TextureButton", true, false); for m in menus.filter(func(b): return b.is_visible_in_tree()): await espera(0.2); await toca(meio(m)); ok(H.jan != null, "menu " + m.tooltip_text); if H.jan: var x = acha(H.jan, "X"); ok(x != null, "sem X em " + m.tooltip_text); if x: await toca(meio(x)); ok(H.jan == null, "X não fecha " + m.tooltip_text); H.fechar()
	var alvo = bicho("javali", 1, J.position.x + 5, J.position.z)[0]; await espera(0.3); for k in 40: if is_instance_valid(alvo) and not alvo.morto: await toca(meio(cx["acao"]))
	ok(not is_instance_valid(alvo) or alvo.morto, "botão atacar mata"); var v = J.vida; J.vida = 50; await toca(meio(cx["pocao"])) if Jogo.equip.has("pocao") else null
	J.fora_combate = 99; Jogo.equip.montaria = Jogo.it("cavalo", 3); await toca(meio(cx["montar"])); await espera(1.8); ok(Jogo.montado, "montar pelo botão"); print("RUINS ", ruins); fim()
func H_(): return P.hud
func _exit_tree() -> void: if parte == "9" and Jogo.viajando: print("SAIU DO MAPA rumo a ", Jogo.zona, " de ", P.jogador.position, " ordem ", str(P.jogador.ordem).left(120), " caminho ", P.jogador.caminho); OS.kill(OS.get_process_id())
func p9() -> void:  # joga o começo inteiro de verdade, seguindo só a guia da tela
	Jogo.vaga = 9; Jogo.novo("Nina", {"cabelo": "cabelo_coque", "cor_cabelo": 1, "barba": false, "pele": 2}); Jogo.primeira = arg("arma", "gelo"); Jogo.equip = {}; Jogo.mochila = []; Jogo.reis = 0.0; Jogo.no_pouso = true; Jogo.lugar = [Mundo.pouso.x - 3.0, Mundo.pouso.y + 1.5]; await espera(0.3); P.inicio.entra(); await espera(0.6)
	var J = P.jogador; var t = 0.0; var ult = -1; var quando = 0.0; var ate = int(arg("ate", "20")); var de = int(arg("de", "0"))
	if de > 0: _pronto_para(de)
	var quedas = 0
	while Jogo.missao < ate and t < 2400:
		await espera(0.25); t += 0.25
		if Jogo.missao != ult:
			if ult >= 0: print("%2d %-24s %4d s  réis %d  vida %d%%" % [ult, Dados.MISSOES[ult].n, t - quando, Jogo.reis, 100 * J.vida / J.vida_max])
			ult = Jogo.missao; quando = t; if de > 0 and ult < ate: _pronto_para(ult)
		if t - quando > 420: ok(false, "travou em " + Dados.MISSOES[Jogo.missao].n + " guia " + str(P.guia) + " em " + str(J.position)); break
		if J.morto:
			quedas += 1; print("   caiu em ", Dados.MISSOES[Jogo.missao].n, " aos ", int(t - quando), " s, chefe com ", P.criaturas.filter(func(c): return c.chefe != "" and not c.morto).map(func(c): return "%d%%" % (100 * c.vida / c.vida_max))); await espera(2.0); P.hud.fechar(true); P.renascer(); await espera(0.3); if de > 0: _pronto_para(Jogo.missao)
			continue
		if P.hud.jan: await _janela_bot(); continue
		if J.vida < J.vida_max * 0.5: J.consumir("pocao"); J.consumir("comida")
		if P.alvo and is_instance_valid(P.alvo) and not P.alvo.morto and J.dist(P.alvo) < (10 if J.linha().has("tiro") else 5): for q in ["Q", "W", "E", "R", "D", "F"]: if P.alvo and is_instance_valid(P.alvo) and J.prep.is_empty(): J.usar(q, P.alvo.position if Dados.HAB[Jogo.habilidades().get(q, "arc_tiro")].t != "piscar" else J.position * 2 - P.alvo.position)
		if _esquiva(): continue
		if not J.ordem.is_empty() and J.ordem.tipo != "andar": continue
		if J.vida < J.vida_max * 0.6 and J.fora_combate > 3: J.parar(); continue
		_segue()
	if Jogo.missao >= ate: print("%2d %-24s %4d s  réis %d" % [ult, Dados.MISSOES[mini(ult, Dados.MISSOES.size() - 1)].n, t - quando, Jogo.reis])
	ok(Jogo.missao >= ate, "não terminou"); print("tempo de jogo %d min, quedas %d, mochila %d" % [t / 60, quedas, Jogo.mochila.size()]); print("RUINS ", ruins); fim()
func _segue() -> void:
	var g = P._acha_guia(); var J = P.jogador
	if J.fisgar(): return
	if P.mundo.inst or Jogo.missao >= 27:
		var mx = null; for c in P.criaturas: if not c.morto and J.dist(c) < 13 and (c.bravo or c.alvo == J) and (mx == null or J.dist(c) < J.dist(mx)): mx = c
		if mx: P.mira(mx); J.mandar({"tipo": "bater", "alvo": mx}); return
	if g.has("abre"): 
		var m = Dados.MISSOES[Jogo.missao]
		for k in Jogo.mochila.size(): if Jogo.vaga_de(Jogo.mochila[k].id) == m.get("a", "arma") or (m.t == "arma" and Jogo.vaga_de(Jogo.mochila[k].id) == "arma" and Jogo.mochila[k].t >= m.q): Jogo.equipar(k); return
	if not g.has("p"): return
	if J.position.distance_to(g.p) > 5: if J.ordem.is_empty(): J.mandar({"tipo": "andar", "p": P.mundo.perto_livre(Vector3(g.p.x, 0, g.p.z))})
	if J.position.distance_to(g.p) > 8: return
	for n in P.npcs + P.baus: if n.p.distance_to(g.p) < 0.1 and n.get("cheio", true): J.mandar({"tipo": "usar", "alvo": n}); return
	for r in P.mundo.recursos: if r.p.distance_to(g.p) < 0.1 and r.cheio > 0: J.mandar({"tipo": "coletar", "alvo": r}); return
	for c in P.criaturas:
		if c.position.distance_to(g.p) > 4: continue
		if not c.morto: P.mira(c); J.mandar({"tipo": "bater", "alvo": c}); return
		elif c.couro > 0: J.mandar({"tipo": "esfolar", "alvo": c}); return
func _janela_bot() -> void:
	var j = P.hud.jan
	if P.hud.jan_nome == "fala": await espera(0.1); j._fala_segue(); return
	if P.hud.jan_nome == "entrada": P.hud.fechar(); P.entrar(j.extra); return
	var m = Dados.MISSOES[mini(Jogo.missao, Dados.MISSOES.size() - 1)]; var of = j.extra
	if m.t == "sitio" and str(of) == "sitio": Jogo.sitio_sobe()
	if m.t == "plantar" and P.hud.jan_nome == "sitio" and of[0] == "lote": Jogo.plantar(of[1], 2)
	if m.t == "arena" and str(of) == "arena": P.hud.fechar(); P.duelo(Jogo.arena); return
	if m.t == "vender" and str(of) == "mercado": Jogo.vender(Jogo.mochila.size() - 1, 1)
	if m.t == "encantar" and str(of) == "casa_torre": Jogo.encantar(Jogo.equip.arma)
	if m.t == "reliquia" and of is String: print("forja: ", Jogo.pode_criar(Dados.linha(Jogo.equip.arma.id) + "_c", 6)); Jogo.criar(Dados.linha(Jogo.equip.arma.id) + "_c", 6)
	if str(of) == "prefeitura": for k in 3: Jogo.receber(k)
	if m.t == "montaria" and str(of) == "estabulo": Jogo.equip.montaria = Jogo.it("cavalo", 3); Jogo.confere_missao()
	if of is String and Dados.REFINA_EM.has(of): Jogo.refinar(Dados.REFINA_EM[of], 2, 999)
	if m.has("faz"):
		var t = 1 if m.t in ["criar", "equipar"] else int(m.q); var id = {"arma": Jogo.primeira + "_a", "peito": "peito_couro", "pes": "pes_couro"}.get(m.faz, m.faz); Jogo.criar(id, t) if Jogo.pode_criar(id, t) == "" else null
		if m.t == "criar" and m.a == "comida": for k in Jogo.mochila.size(): if Jogo.mochila[k].id == "comida": Jogo.equipar(k); break
	P.hud.fechar()

## Equipa o robô como estaria alguém nesse ponto da história (só com --de=N; o resto ele joga)
func _pronto_para(n: int) -> void:
	var m = Dados.MISSOES[mini(n, Dados.MISSOES.size() - 1)]; var t: int = 2 if n < 28 else (3 if n < 32 else (4 if n < 33 else (5 if n < 35 else 6))); var a = Jogo.primeira; var tp = {"espada": "placa", "machado": "placa", "martelo": "placa", "arco": "couro", "adagas": "couro"}.get(a, "pano")
	Jogo.no_pouso = false; for k in Dados.TALENTOS.Combate: Jogo.talentos[k] = [Dados.PEDE[t] + 4, 0.0]
	for k in Dados.TALENTOS["Ofício"]: Jogo.talentos[k] = [40, 0.0]
	if m.t != "arma": Jogo.equip = {"arma": Jogo.it(a + "_a", t), "cabeca": Jogo.it("cabeca_" + tp, t), "peito": Jogo.it("peito_" + tp, t), "pes": Jogo.it("pes_" + tp, t), "capa": Jogo.it("capa", t), "kit": Jogo.it("kit", t), "comida": {"id": "comida", "t": t, "e": 0, "q": 0, "n": 9}, "pocao": {"id": "pocao_vida", "t": t, "e": 0, "q": 0, "n": 9}}
	else: Jogo.por(a + "_a", int(m.q))
	Jogo.mochila = Jogo.mochila.filter(func(x): return Jogo.vaga_de(x.id) == "arma"); Jogo.reis = maxf(Jogo.reis, 3000); Jogo.por("madeira", 2, 5)
	if m.t == "encantar": Jogo.por("essencia", t, 60)
	if m.t == "reliquia": for q in Dados.receita(a + "_c", 6): Jogo.por(q, 6, 40)
	if Jogo.missao < n: Jogo.missao = n; Jogo.missao_n = 0; Jogo.lugar = [0, 9]; vai(0, 9) if P.jogador else null
	if n >= 33: for q in ["arma", "cabeca", "peito", "pes"]: Jogo.equip[q].e = 1   # a missão 31 já ensinou a encantar
	if P.jogador:
		P.jogador.vestir(); P.jogador.vida = P.jogador.vida_max; var g = P._acha_guia()
		if n >= 33 and g.has("p") and P.mundo.inst == null: var q = g.p - (Vector3(g.p.x, 0, g.p.z).normalized() * 30); vai(q.x, q.z); P.jogador.vida = P.jogador.vida_max   # poupa a caminhada
func p10() -> void:  # masmorras: planta sempre ligada, criaturas, guardião, tesouro, saída, queda
	await arena("espada_a", 6, "placa"); var J = P.jogador; J.vida_max = 1e7; var E = P.mundo.dados.entradas; ok(E.size() == 14, "entradas %d" % E.size())
	for b in P.baus: if b.tipo == "entrada": var M = P.mundo; ok(M.grade.get_point_path(M.cel(M.perto_livre(Vector3(0, 0, 9))), M.cel(M.perto_livre(b.p))).size() > 1, "não se chega em " + b.titulo)
	for k in 60:
		var i = Instancia.new(); i.P = P; add_child(i); i.montar(E.filter(func(e): return e.tipo != "arena")[k % 13]); P.mundo.inst = i; var r = P.mundo.rota(i.comeco, i.fim); ok(r.size() > 0 and r[-1].distance_to(P.mundo.perto_livre(i.fim)) < 3, "planta partida %d" % k)
		for g in i.grupos: ok(i.livre(g.x, g.z) or i.livre(g.x + 2, g.z + 2), "grupo na parede")
		for c in i.coisas: r = P.mundo.rota(i.comeco, c.p); ok(r.size() > 0 and r[-1].distance_to(c.p) < 3.2, "coisa fora de alcance"); 
		i.desfaz(); P.mundo.inst = null
	var ng = P.grupos.size(); var nb = P.baus.size()
	for e in E:
		if e.tipo == "arena" or (e.tipo == "masmorra" and int(e.t) in [3, 4] and e.reg != 2): continue
		J.vida = 1e7; Jogo.mochila.clear(); P.entrar(e); var i = P.mundo.inst; await espera(0.4); ok(J.position.x > 500, "não entrou"); J.position = i.fim + Vector3(0, 0, 5); J.position.y = 2; await espera(1.2); var c = null; for x in P.criaturas: if x.chefe != "": c = x
		ok(c != null, "sem guardião em " + e.nome); if c == null: P.sair(); continue
		var hp = c.vida_max; await espera(5.0); ok(J.vida < 1e7, "guardião não fere " + e.nome); c.vida = 1; J.bater(c, 5.0); await espera(0.6); ok(i.venceu, "não venceu " + e.nome); print("%s nv %d  guardião %d de vida, bateu %d em 5 s" % [e.nome, e.t, hp, 1e7 - J.vida])
		for x in i.coisas.duplicate(): if x.get("premio", false): P.usa(x)
		await espera(0.2); ok(Jogo.tem("reliquia", int(e.t)) > 0, "sem relíquia"); P.salva_tudo(); ok(Jogo.lugar[0] < 400, "salvou dentro"); P.usa(i.coisas[-1] if i.coisas[-1].tipo == "saida" else i.coisas[0]); await espera(0.4); ok(P.mundo.inst == null and J.position.distance_to(Vector3(e.x, J.position.y, e.z)) < 14, "saída"); ok(P.criaturas.all(func(x): return x.position.x < 500), "sobrou bicho")
	ok(P.grupos.size() == ng and P.baus.size() == nb, "sobrou grupo ou baú"); Jogo.mochila.clear(); Jogo.por("espada_a", 5); P.entrar(E[6]); await espera(0.3); J.bater(J, 9e9); await espera(0.5); ok(J.morto, "não caiu na masmorra"); ok(E[6].t < 5 or Jogo.tumulo.has("x") and Jogo.tumulo.x < 400, "túmulo fora"); P.hud.fechar(true); P.renascer(); await espera(0.4); ok(P.mundo.inst == null and P.mundo.na_cidade(J.position), "renascer"); print("feitos ", Jogo.feitos); print("RUINS ", ruins); fim()
func p11() -> void:  # arena, sítio, comidas, pesca, save antigo
	await arena("espada_b", 6, "placa"); var J = P.jogador; Jogo.reis = 0
	for k in Dados.RIVAIS.size():
		J.vida_max = 1e6; P.duelo(k); J.vida_max = 1e6; J.vida = 1e6; var i = P.mundo.inst; await espera(1.5); var a0 = J.vida; ok(a0 == 1e6, "bateu na contagem"); await espera(7.5); ok(J.vida < 1e6, "rival não luta: " + Dados.RIVAIS[k][0]); var dn = 1e6 - J.vida; var L = P.criaturas.filter(func(c): return c.tipo == "rival" and not c.morto); ok(L.size() > 0, "rival sumiu"); var hv = L[0].vida_max if L.size() > 0 else 0
		for c in L: c.vida = 1; J.bater(c, 5.0)
		await espera(0.5); ok(i.venceu and Jogo.arena == k + 1, "vitória %d" % k); print("%-20s vida %d  dano em 7 s %d  réis %d" % [Dados.RIVAIS[k][0], hv, dn, Jogo.reis]); P.sair(); await espera(0.2)
	ok(Jogo.feitos.has("Campeão do Ipê"), "feito da liga"); P.duelo(0); await espera(0.3); Jogo.por("madeira", 1, 3); J.bater(J, 9e9); await espera(0.5); ok(J.morto and Jogo.tem("madeira", 1) >= 3 and Jogo.tumulo.is_empty(), "arena não deveria tirar nada"); P.hud.fechar(true); P.renascer(); await espera(0.4)
	Jogo.reis = 1e6; for k in 3: ok(Jogo.sitio_sobe(), "sítio sobe"); await espera(1.2); 
	ok(not Jogo.sitio_sobe() and Jogo.sitio.lotes.size() == 8, "sítio máximo"); Jogo.talentos.c_sitio = [60, 0.0]; Jogo.mochila.clear()
	for k in 8: ok(Jogo.plantar(k, 2 + k % 5), "plantar"); ok(Jogo.colher(k) == 0, "colheu verde")
	for t in range(2, 7): Jogo.por("colheita", t, 20)
	for k in 4: ok(Jogo.comprar_cria(k, "bicho" if k > 0 else "potro", [2, 3, 5, 6][k]) and Jogo.alimentar(k) and not Jogo.recolher(k), "curral %d" % k)
	for k in 3: Jogo.ajuda_manda(k, "madeira")
	Jogo.jogando = true; P.salva_tudo(); ok(Jogo.carregar(9), "carregar sítio"); for l in Jogo.sitio.lotes + Jogo.sitio.currais + Jogo.sitio.ajuda: l.em -= 1e5
	Jogo.mochila.clear(); for k in 8: ok(Jogo.colher(k) > 0, "colher"); 
	for k in 4: ok(Jogo.recolher(k), "recolher")
	for k in 3: ok(Jogo.ajuda_n(k) == 240, "ajudante %d" % Jogo.ajuda_n(k)); Jogo.ajuda_pega(k)
	ok(Jogo.tem("cavalo", 3) == 1 and Jogo.tem("madeira", 4) > 0, "potro/ajudante"); await espera(1.2)
	for id in ["moqueca", "bolo"]: Jogo.equip.comida = {"id": id, "t": 4, "e": 0, "q": 0, "n": 2}; J.recarga.clear(); J.consumir("comida"); ok(J.estados.has("forte" if id == "moqueca" else "farto"), id)
	Jogo.missao = 99; Jogo.talentos.c_peixe = [60, 0.0]; for t in range(1, 7):
		var r = null; for x in P.mundo.recursos: if x.id == "peixe" and x.t == t and (r == null or x.p.length() < r.p.length()): r = x
		ok(r != null, "sem peixe %d" % t); if r == null: continue
		Jogo.equip.kit = Jogo.it("kit", 6); vai(r.p.x, r.p.z); for g in P.grupos: g.ativo = true
		limpa(); var a = Jogo.tem("peixe", t); J.mandar({"tipo": "coletar", "alvo": r}); var s = 0.0
		while Jogo.tem("peixe", t) < a + 3 and s < 45: await espera(0.1); s += 0.1; J.vida = 1e6; J.fisgar(); if J.ordem.is_empty(): J.mandar({"tipo": "coletar", "alvo": r})
		ok(Jogo.tem("peixe", t) >= a + 3, "não pescou %d em %s, está em %s" % [t, r.p, J.position]); print("peixe ", t, " 3 em ", snappedf(s, 0.1), " s"); J.parar()
	for q in [[2, 28, 32], [2, 34, 40], [2, 5, 5]]:
		Jogo.missao = q[1]; P.salva_tudo(); var f; var d = Arquivo.le(Jogo.ARQ % 9); Arquivo.apaga(Jogo.ARQ % 9); d.versao = q[0]; d.missao = q[1]; for k in ["sitio", "arena", "feitos", "chefes", "visto_fim"]: d.erase(k)
		f = FileAccess.open(Jogo.ARQ % 9, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); ok(Jogo.carregar(9), "save 0.2"); print("save 0.2 na missão ", q[1], " -> ", Jogo.missao, " ", Dados.MISSOES[mini(Jogo.missao, Dados.MISSOES.size() - 1)].n)
	print("RUINS ", ruins); fim()

var _fuga := 0.0
func _esquiva() -> bool:  ## recua e sai das áreas marcadas, como faz um jogador
	var J = P.jogador; var agora = Time.get_ticks_msec() * 0.0 + Jogo.contagem.segundos; if agora < _fuga: return true
	var v := Vector3.ZERO; var longe: bool = J.linha().has("tiro")
	for c in P.criaturas:
		if c.morto or c.alvo != J: continue
		var o: Vector3 = J.position - c.position; o.y = 0; var d: float = o.length()
		if not c.prep.is_empty() and d < 14: var h = Dados.HAB[c.prep.id]; if h.get("cd", 0) > 0 and h.t in ["area", "volta", "tiro", "zona", "golpe"]: var q: Vector3 = J.position - (c.prep.p if h.t in ["area", "zona"] else c.position); q.y = 0; if h.t == "tiro": q = o.cross(Vector3.UP); if q.length() < h.get("r", 3.0) + 1.5 or h.t == "tiro": v += (q.normalized() if q.length() > 0.2 else o.cross(Vector3.UP).normalized()) * 3
		elif longe and c.chefe == "" and d < 3.2 and J.tr_anim <= 0.05 and J.espera_atk > 0.25: v += o.normalized()
	for z in P.zonas: if z.get("a") != J and z.has("p") and z.has("h"): var q: Vector3 = J.position - z.p; q.y = 0; if q.length() < z.h.get("r", 3.0) + 0.6: v += (q.normalized() if q.length() > 0.2 else Vector3.RIGHT) * 3
	if v.length() < 0.1: return false
	if not P.mundo.cabe(J.position): print("PRESO em ", J.position, " cel ", P.mundo.cel(J.position))
	for g in [0, 45, -45, 90, -90]:
		var p: Vector3 = J.position + v.normalized().rotated(Vector3.UP, deg_to_rad(g)) * 3.6
		if P.mundo.cabe(p) and P.mundo.reta(J.position, p): J.mandar({"tipo": "andar", "p": p}); _fuga = agora + 0.55; return true
	return false
func p12() -> void:  # equilíbrio: cada arma contra um bando do mesmo nível (--nv=N)
	var t = int(arg("nv", "5")); await arena("espada_a", t, "placa"); var J = P.jogador; var caiu := []; P.grupos.clear(); limpa()
	var kk := -1; var fo := arg("forma", "a")
	for a in (Array(arg("so").split(",")) if arg("so") != "" else Dados.ARMAS.keys()):
		kk += 1; if kk % int(arg("passo", "1")) != int(arg("de", "0")): continue
		var tp = "pano" if Dados.ARMAS[a].anim[0] == "conjurar" else ("placa" if a in ["espada", "machado", "martelo", "lanca", "maca"] else "couro"); var l = "%-8s nv%d" % [a, t]
		for b in [["lobo", 3, false], ["golem", 2, false], ["esqueleto", 3, true]]:
			P.grupos.clear(); limpa(); await espera(0.1); if J.morto: P.hud.fechar(true); P.renascer(); await espera(0.3)
			Jogo.equip = {"arma": Jogo.it(a + "_" + fo, t), "cabeca": Jogo.it("cabeca_" + tp, t), "peito": Jogo.it("peito_" + tp, t), "pes": Jogo.it("pes_" + tp, t), "capa": Jogo.it("capa", t), "pocao": {"id": "pocao_vida", "t": t, "e": 0, "q": 0, "n": 5}, "comida": {"id": "comida", "t": t, "e": 0, "q": 0, "n": 5}}
			J.vestir(); vai(100, 60); J.estados.clear(); J.recarga.clear(); J.vida = J.vida_max; J.energia = J.energia_max; for c in bicho(b[0], t, J.position.x + 8, J.position.z, {"n": b[1], "lider": b[2]}): c.agro(J)
			var s := 0.0; var mn := 1.0
			while s < 90 and not J.morto and P.criaturas.any(func(c): return not c.morto):
				await espera(0.1); s += 0.1; mn = minf(mn, J.vida / J.vida_max); if J.morto: break
				if J.vida < J.vida_max * 0.5: J.consumir("pocao"); J.consumir("comida")
				if _esquiva(): continue
				if P.alvo and is_instance_valid(P.alvo) and not P.alvo.morto and J.dist(P.alvo) < (9 if J.linha().has("tiro") else 4): for q in ["Q", "W", "E", "R", "D", "F"]: J.usar(q, P.alvo.position)
				if J.ordem.get("tipo", "") != "bater": var m = null; for c in P.criaturas: if not c.morto and (m == null or J.dist(c) < J.dist(m)): m = c
				if J.ordem.get("tipo", "") != "bater" and P.criaturas.size() > 0: var m = P.criaturas.filter(func(c): return not c.morto); if m.size() > 0: m.sort_custom(func(x, y): return J.dist(x) < J.dist(y)); P.mira(m[0]); J.mandar({"tipo": "bater", "alvo": m[0]})
			l += "  | %s %2.0fs %s" % [b[0], s, "CAIU" if J.morto else "mín %d%%" % (mn * 100)]; if J.morto: caiu.append(a + " " + b[0])
		print(l, "  vida ", int(J.vida_max), " atk ", int(J.atk))
	print("caiu ", caiu.size(), ""); fim()
func p13() -> void:  # "Trocar personagem": sai para o menu e volta, de vários lugares
	var k: int = Jogo.get_meta("voltas", 0); var a = Dados.ARMAS.keys()[k % 9]; comeca(a + "_c", 5, "placa"); await espera(0.3); vai(4 + k, 9); await espera(0.5)
	if k % 3 == 1: P.entrar(P.mundo.dados.entradas[2]); await espera(0.4)
	if k % 3 == 2: Jogo.reis = 1e6; Jogo.sitio_sobe(); await espera(1.1)
	P.salva_tudo(); ok(Jogo.lugar[0] < 400 and Jogo.carregar(9), "save da volta %d" % k); print("volta ", k, " em ", Jogo.lugar)
	if k >= 8: print("RUINS ", ruins); fim(); return
	Jogo.set_meta("voltas", k + 1); Jogo.jogando = false; get_tree().reload_current_scene()

static var et := 0
static var maus := 0
static var fila := []
func _alcanca(p: Vector3, n: String, tol := 3.0) -> void:
	var M = P.mundo; var c = M.dados.get("centro", [0, 9]); var a: Vector3 = M.perto_livre(p); ok(Vector2(a.x - p.x, a.z - p.z).length() < tol, "%s: %s tapada" % [Mundo.zona.id, n]); ok(M.grade.get_point_path(M.cel(M.perto_livre(Vector3(c[0], 0, c[1]))), M.cel(a)).size() > 1, "%s: não se chega em %s" % [Mundo.zona.id, n])
func p19() -> void:  # viagem a pé, chegada, morte longe, caravana, carga, guia
	maus += ruins; ruins = 0; et += 1; await espera(0.5); var J = P.jogador
	match et:
		1:
			comeca("espada_b", 6, "placa"); await espera(0.4); J = P.jogador; Jogo.no_pouso = false; Jogo.visto_fim = true; Jogo.missao = Dados.MISSOES.size() - 1; for s in P.mundo.saidas: _alcanca(Vector3(s.x, 0, s.z), "saída " + s.para)
			var s = P.mundo.saidas[0]; fila = [s.para, Mundo.OPOSTO[s.l]]; J.estado("forte", 100, 0.2); Jogo.por("madeira", 3, 9); P.hud.fechar(true); vai(s.x * 0.86, s.z * 0.86); J.mandar({"tipo": "andar", "p": Vector3(s.x, 0, s.z)}); await espera(12); ok(false, "não saiu de Porto Ipê"); fim()
		2:
			ok(Mundo.zona.id == fila[0], "mapa errado"); var L = P.mundo.saidas.filter(func(s): return s.l == fila[1]); ok(L.size() == 1 and J.position.distance_to(Vector3(L[0].x, J.position.y, L[0].z)) < 16, "chegou longe da saída"); ok(J.estados.has("forte"), "perdeu o efeito"); ok(Jogo.tem("madeira", 3) == 9, "perdeu a mochila"); await espera(3.0); ok(Mundo.zona.id == fila[0], "voltou sozinho")
			J.bater(J, 9e9); await espera(0.6); ok(J.morto, "não caiu"); P.hud.fechar(true); P.renascer(); await espera(4); ok(false, "não voltou para a cidade"); fim()
		3:
			ok(Mundo.zona.id == "porto_ipe" and P.mundo.na_cidade(J.position), "renasceu em " + Mundo.zona.id); ok(not J.morto and J.vida > 0, "voltou caído"); Jogo.reis = 1e5; ok(Jogo.comprar({"id": "carga", "t": 1, "e": 0, "q": 0}, 5), "comprar carga"); Jogo.visitadas.append("lumiar"); P.viagem_paga("lumiar"); await espera(0.5); ok(Mundo.zona.id == "porto_ipe" and not Jogo.viajando, "caravana levou carga"); fila = [Jogo.reis]
			P.viajar("lumiar"); await espera(4); fim()
		4:
			ok(Mundo.zona.id == "lumiar" and P.mundo.na_cidade(J.position), "Lumiar"); for n in 5: for x in Jogo.mochila.size(): if Jogo.mochila[x].id == "carga": Jogo.vender(x, 1); break
			pass; ok(Jogo.reis > fila[0] + 5 * 390 * 1.6, "carga rendeu pouco: %d" % (Jogo.reis - fila[0])); ok(Jogo.contagem.get("fretes", 0) == 5, "frete"); print("lucro ", Jogo.reis - fila[0] - 5 * 390)
			for b in P.baus: if b.tipo == "entrada": _alcanca(b.p, b.titulo)
			var g = P._acha_guia(); ok(g.has("p"), "sem guia para Ventania"); var e = P.mundo.dados.entradas.filter(func(x): return x.tipo == "vendaval")[0]; J.vida_max = 1e7; J.vida = 1e7; P.entrar(e); var i = P.mundo.inst; await espera(0.4); J.vida_max = 1e7; J.vida = 1e7; J.position = i.fim + Vector3(0, 0, 5); J.position.y = 2; await espera(6); var c = null; for x in P.criaturas: if x.chefe == "Ventania": c = x
			ok(c != null and J.vida < 1e7, "Ventania não fere"); print("Ventania ", c.vida_max, " tirou ", 1e7 - J.vida); c.vida = 1; J.bater(c, 9.0); await espera(0.6); ok(i.venceu and Jogo.missao == Dados.MISSOES.size(), "fim do capítulo II"); P.sair(); await espera(0.3)
			ok(Jogo.bancos is Dictionary, "bancos"); vai(0, 9); P.viagem_paga("porto_ipe"); await espera(4); ok(false, "caravana parada"); fim()
		5:
			ok(Mundo.zona.id == "porto_ipe", "caravana"); for z in ["z0706", "z1105", "palafitas"]: ok(P._leva_ate(z).has("p"), "guia para " + z)
			Jogo.missao = P.FIM1 + 1; ok(P._acha_guia().has("p"), "guia do frete"); print("feitos ", Jogo.feitos); ruins += maus; print("RUINS ", ruins); fim()
func p20() -> void:  # abre os mapas do continente, um por um (--de=, --passo=)
	maus += ruins; ruins = 0; await espera(0.15)
	if et == 0:
		comeca("espada_b", 6, "placa"); await espera(0.3); Jogo.missao = 99; Jogo.contagem.fim2 = 1; var k := 0
		for z in Mundo.zonas: k += 1; if k % int(arg("passo", "4")) == int(arg("de", "0")): fila.append(z)
	else:
		var z = Mundo.zona.id; ok(z == fila[et - 1], "mapa " + z); for s in P.mundo.saidas: _alcanca(Vector3(s.x, 0, s.z), "saída " + s.para)
		ok(P.mundo.saidas.size() == Mundo.zona.viz.size(), z + " saídas")
		for b in P.baus: if b.tipo == "entrada": _alcanca(b.p, b.titulo)
		for r in P.mundo.recursos: for s in P.mundo.saidas: ok(Vector2(s.x - r.p.x, s.z - r.p.z).length() > 5, z + " " + r.id + " na passagem")
		for g in P.grupos: if g.has("chefe"): _alcanca(Vector3(g.x, 0, g.z), g.chefe, 6.0)
		if z != "porto_ipe": ok(P.mundo.recursos.size() > 20 or Mundo.zona.tipo == "cidade", z + " recursos"); ok(P.grupos.size() > 5 or Mundo.zona.tipo == "cidade", z + " grupos %d" % P.grupos.size())
		await espera(0.1)
	et += 1; if et > fila.size(): print("mapas ", fila.size(), " RUINS ", ruins + maus); fim(); return
	if et % 10 == 0: print(et, " ", Time.get_ticks_msec() / 1000, " s")
	P.viajar(fila[et - 1])
func p21() -> void:   # a guia existe em cada missão do capítulo II: em Porto Ipê e no mapa da missão
	maus += ruins; ruins = 0; await espera(0.2); var a: int = P.FIM1
	if et == 0: comeca("espada_a", 6, "placa"); await espera(0.3); Jogo.no_pouso = false; Jogo.visto_fim = true; Jogo.contagem["fim2"] = 1; for k in Saga.MISSOES.size(): Jogo.missao = a + k; Jogo.missao_n = 0; ok(not P._acha_guia().is_empty(), "sem guia em Porto Ipê: " + Saga.MISSOES[k].n)
	else:
		var k: int = fila[et - 1]; var m = Saga.MISSOES[k]; Jogo.missao = a + k; Jogo.missao_n = 0; var g = P._acha_guia(); ok(g.has("p"), "sem guia no lugar: " + m.n)
		if m.t == "falar": ok(P.fala_da_missao("prefeitura"), "ninguém fala: " + m.n); ok(P.hud.jan != null, "sem janela"); P.hud.fechar(true); Jogo.conta("falar", "prefeitura", 1); ok(Jogo.missao == a + k + 1, "não contou: " + m.n)
		if m.t == "chefe" and m.a != "g_ventania" and g.has("p"):
			P.jogador.vida_max = 1e7; P.jogador.vida = 1e7; vai(g.p.x + 6, g.p.z + 6); await espera(1.6); var c = null; for x in P.criaturas: if x.chefe != "" and not x.grupo.get("mini", false): c = x
			ok(c != null, "guardião ausente: " + m.n)
			if c: P.jogador.vida = 1e7; var n = c.chefe; var vm = c.vida_max; await espera(4.0); print(n, " nv ", c.t, " vida ", int(vm), " tirou ", int(1e7 - P.jogador.vida)); c.vida = 1; P.jogador.bater(c, 9.0); await espera(0.4); ok(Jogo.missao > a + k, "morte não contou: " + n)
	if et == 0: for k in Saga.MISSOES.size(): if Saga.MISSOES[k].has("zona") and k % 2 == int(arg("de", "0")): fila.append(k)
	et += 1; if et > fila.size(): print("missões ", fila.size(), " RUINS ", ruins + maus); fim(); return
	P.viajar(Saga.MISSOES[fila[et - 1]].zona)
func p22() -> void:   # luta entre pessoas: quantos segundos dura, por nível e armadura
	for tp in ["placa", "couro", "pano"]:
		var L := []
		for t in [1, 3, 5, 8]:
			for k in Dados.TALENTOS.Combate: Jogo.talentos[k] = [Dados.PEDE[t], 0.0]
			Jogo.equip = {"arma": Jogo.it("espada_a", t), "cabeca": Jogo.it("cabeca_" + tp, t), "peito": Jogo.it("peito_" + tp, t), "pes": Jogo.it("pes_" + tp, t), "capa": Jogo.it("capa", t)}; var n = Jogo.numeros()
			L.append("%s: vida %d ataque %d defesa %.2f" % [Dados.NIVEIS[t], n.vida, n.ataque, n.defesa]); L.append("%.0f golpes" % (n.vida / (n.ataque * Online.FATOR_PVP * (1 - n.defesa))))
		print(tp, "  ", L)
	print("RUINS ", ruins); fim()
func p23() -> void:   # botão de ação: sempre o mais perto; coleta com a ferramenta certa na mão até o fim; movimento sem travar
	comeca("espada_b", 6, "placa"); await espera(0.3); limpa(); var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7; for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [100, 0.0]
	Jogo.equip.kit = Jogo.it("kit", 6); J.vestir(); for g in P.grupos: g.volta = 1e6
	for id in ["minerio", "pedra", "madeira", "fibra"]:
		var r = null; for q in P.mundo.recursos: if q.id == id and q.cheio > 0 and not P.mundo.na_cidade(q.p): r = q; break
		if r == null: print("sem ", id); continue
		var p: Vector3 = P.mundo.perto_livre(r.p + Vector3(1.6, 0, 1.6)); vai(p.x, p.z); await espera(0.2); limpa()
		var c = await _lobo(J.position + (J.position - r.p).normalized() * 3.5); c.vida = 1; J.bater(c, 9.0); await espera(0.3); ok(c.morto and c.couro > 0, "lobo não morreu")
		var m = P.perto_de_mim(); ok(m.get("tipo") == "coletar" and m.alvo == r, "%s mais perto que o couro, mas foi %s" % [id, m.get("tipo")])
		c.position = J.position + (J.position - r.p).normalized() * 0.4; m = P.perto_de_mim(); ok(m.get("tipo") == "esfolar", "couro mais perto que %s, mas foi %s" % [id, m.get("tipo")])
		c.position = J.position + (J.position - r.p).normalized() * 3.5
		var antes := conta(id); r.cheio = r.tot; P.acao(); var t := 0.0; var fer := {}; var gestos := {}
		while t < 25 and r.cheio > 0: await espera(0.1); t += 0.1; if not J.colhendo.is_empty(): fer[ferramenta(J)] = 1; gestos[String(J.anim.current_animation)] = 1
		ok(r.cheio == 0, "%s não terminou: %d" % [id, r.cheio]); ok(conta(id) >= antes + r.tot, id + " não entrou na mochila"); ok(fer.keys() == [J.OFICIO[id][1]], "%s com %s" % [id, fer.keys()]); ok(gestos.has(J.OFICIO[id][0]), "%s gesto %s" % [id, gestos.keys()]); print(id, " ", r.tot, " em %.1f s " % t, fer.keys(), " ", gestos.keys())
		await espera(0.1); ok(ferramenta(J).begins_with("espada"), "arma não voltou: " + ferramenta(J)); P.acao(); t = 0.0; while t < 12 and is_instance_valid(c) and c.couro > 0: await espera(0.1); t += 0.1
		ok(conta("couro") > 0, "couro fora da mochila")
		var b = await _lobo(J.position + Vector3(4, 0, 0)); b.alvo = J; m = P.perto_de_mim(); ok(m.get("tipo") == "bater", "quem ataca vem primeiro"); limpa()
	# corrida contra paredes: nunca parado mais de meio segundo enquanto há por onde escorregar
	vai(0, 0); var pres := 0.0; var pior := 0.0; seed(5)
	for k in 40:
		var a := randf() * TAU; for i in 10: var p0: Vector3 = J.position; J.direcao = Vector3(cos(a), 0, sin(a)); J._process(0.05); pres = pres + 0.05 if J.position.distance_to(p0) < 0.01 else 0.0; pior = maxf(pior, pres)
	ok(P.mundo.cabe(J.position), "entrou na parede"); print("maior tempo preso ", pior, " s"); print("RUINS ", ruins); fim()
func conta(id: String) -> int: return Jogo.mochila.reduce(func(a, i): return a + (int(i.n) if i.id == id else 0), 0)
func ferramenta(J) -> String: return "" if not J.mao.has("R") or not is_instance_valid(J.mao.R) else String(J.mao.R.get_meta("nome", "?"))
func _lobo(p: Vector3): var c = bicho("lobo", 1, p.x, p.z)[0]; await espera(0.05); return c
func p24() -> void:   # foco, temporada, recurso encantado e salvamento deles
	comeca("espada_b", 5, "placa"); await espera(0.3); limpa(); for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [100, 0.0]
	var economia := func(liga: bool) -> int: Jogo.foco = [1000.0, Jogo.agora()]; Jogo.usa_foco = liga; Jogo.mochila.clear(); Jogo.reis = 1e6; Jogo.por("minerio", 2, 800); seed(3); Jogo.refinar("minerio", 2, 200); return Jogo.tem("minerio", 2)
	var sem: int = economia.call(false); var com: int = economia.call(true); ok(com > sem + 40, "foco não economiza: %d x %d" % [com, sem]); ok(Jogo.foco_agora() < 900, "foco não gastou"); Jogo.foco = [0.0, Jogo.agora() - 43200.0]; ok(absf(Jogo.foco_agora() - 500.0) < 2, "foco não recarrega: %f" % Jogo.foco_agora()); print("sobra sem foco ", sem, " com foco ", com)
	Jogo.temporada = {"id": Jogo.mes(), "p": 0, "pegou": []}; Jogo.conta("chefe", "g_touro", 1); ok(Jogo.temporada.p == 80, "chefe não pontuou"); Jogo.conta("masmorra", "", 1); ok(Jogo.pega_premio(0), "não pegou o prêmio"); ok(not Jogo.pega_premio(0), "pegou duas vezes"); ok(not Jogo.pega_premio(1), "pegou antes da hora"); Jogo.temporada.id = "2000-01"; Jogo.confere_mes(); ok(Jogo.temporada.p == 0, "o mês não virou")
	for a in ["criar", "temporada", "feitos"]: P.hud.janela("missoes"); P.hud.jan.aba = a; P.hud.jan.refaz(); await espera(0.1); P.hud.fechar(true)
	var q := [0, 0, 0, 0, 0]; for r in P.mundo.recursos: q[r.enc] += 1
	print("veios por encanto ", q, " de ", P.mundo.recursos.size()); ok(q[1] > 0 and q[0] > q[1] * 3, "sorteio dos veios")
	var J = P.jogador; Jogo.equip.kit = Jogo.it("kit", 6); J.vestir(); var r = null; for x in P.mundo.recursos: if x.enc > 0 and x.t <= 6: r = x; break
	if r: Jogo.mochila.clear(); var pz: Vector3 = P.mundo.perto_livre(r.p + Vector3(1.6, 0, 1.6)); vai(pz.x, pz.z); for g in P.grupos: g.volta = 1e6
	if r: limpa(); J.vida_max = 1e7; J.vida = 1e7; J.mandar({"tipo": "coletar", "alvo": r}); await espera(9.0); ok(conta("essencia") >= r.tot * r.enc, "veio não deu essência: %d" % conta("essencia")); ok(r.no.material_overlay == null, "brilho ficou no veio vazio")
	Jogo.foco = [321.0, Jogo.agora()]; Jogo.usa_foco = true; Jogo.temporada.p = 777; Jogo.temporada.pegou = [0, 1]; Jogo.salvar(); Jogo.foco = [1.0, 0.0]; Jogo.temporada = {}; Jogo.usa_foco = false; ok(Jogo.carregar(Jogo.vaga), "não carregou"); ok(absf(Jogo.foco_agora() - 321) < 3 and Jogo.usa_foco and Jogo.temporada.p == 777 and Jogo.temporada.pegou == [0, 1], "não salvou foco ou temporada: %s %s" % [Jogo.foco, Jogo.temporada])
	print("RUINS ", ruins); fim()
func p25() -> void:   # trancos: tempo de processador de cada quadro correndo 120 m pelo mapa (sem vídeo)
	comeca("espada_b", 6, "placa"); await espera(0.6); var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7; var L := []; var k := Vector2i(999, 999); var t0 := Time.get_ticks_usec(); P.mundo._contato(); print("sombra de contato %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for i in 8: t0 = Time.get_ticks_usec(); var n = P.mundo._moita(Vector2i(i * 2 - 8, 3)); L.append((Time.get_ticks_usec() - t0) / 1000.0); n.queue_free()
	L.sort(); print("moita média %.1f pior %.1f ms" % [L.reduce(func(a, b): return a + b, 0.0) / L.size(), L[-1]]); L = []
	for i in 600: Input.action_press("ui_right" if i % 300 < 150 else "ui_down"); t0 = Time.get_ticks_usec(); await get_tree().process_frame; L.append((Time.get_ticks_usec() - t0) / 1000.0)
	Input.action_release("ui_right"); Input.action_release("ui_down"); L.sort(); print("quadro mediano %.2f  99%% %.2f  pior %.2f ms" % [L[300], L[594], L[-1]]); fim()
func p26() -> void:   # ajuste automático: 20 quadros por segundo desce degrau a degrau; 60 não mexe; desligado não mexe
	comeca("espada_b", 4, "placa"); await espera(0.4); P._t = 20.0; Jogo.opcoes.ajuste = 0; Jogo.opcoes.auto = true; Jogo.opcoes.fps = 60; P.set_process(false)
	for i in 60 * 30: P.ritmo(1.0 / 60)
	ok(Jogo.opcoes.ajuste == 0, "mexeu a 60 quadros")
	for i in 20 * 10: P.ritmo(0.05)
	ok(Jogo.opcoes.ajuste == 1, "não aliviou: %s" % Jogo.opcoes.ajuste); for i in 20 * 40: P.ritmo(0.05)
	ok(Jogo.opcoes.ajuste == 4 and Engine.max_fps == 30 and not P.mundo.sol.shadow_enabled, "não chegou ao fim: %s" % Jogo.opcoes.ajuste); for i in 30 * 30: P.ritmo(1.0 / 29)
	Jogo.opcoes.auto = false; Jogo.aplica_opcoes(); P.alivia(); ok(Engine.max_fps == 60 and P.mundo.sol.shadow_enabled, "desligar não devolveu"); print("RUINS ", ruins); fim()

func p27() -> void:   # pinça de zoom (EXTRA=--toque): dois dedos aproximam e afastam, um dedo continua valendo
	comeca("espada_b", 4, "placa"); await espera(0.5); ok(P.toque, "modo toque"); P.zoom = 16.0; var a := Vector2(560, 250); var b := Vector2(660, 250)
	await dedo(a, true, 1); await dedo(b, true, 2); await arrasta(b + Vector2(100, 0), 2); ok(P.zoom < 13.0, "não aproximou: %.1f" % P.zoom)
	await arrasta(b, 2); ok(absf(P.zoom - 16.0) < 0.1, "não voltou: %.1f" % P.zoom); await dedo(a, false, 1); await dedo(b, false, 2); ok(P.dedos.is_empty(), "dedo preso")
	P.jogador.parar(); var p0 = P.jogador.position; await toca(Vector2(760, 330)); await espera(1.0); ok(P.jogador.position.distance_to(p0) > 0.5, "um dedo não anda depois da pinça"); print("RUINS ", ruins); fim()
func p29() -> void:   # golpe básico: um toque, um golpe; nunca sozinho; vale com o direcional puxado
	comeca("espada_b", 5, "placa"); await espera(0.4); limpa(); for g in P.grupos: g.volta = 1e6
	var J = P.jogador; J.vida_max = 1e7; J.vida = 1e7; var c = await _lobo(J.position + Vector3(1.6, 0, 0)); c.vida_max = 1e8; c.vida = 1e8; c.atk = 0.0
	await espera(3.0); ok(J.golpe_n == 0, "bateu sem toque: %d" % J.golpe_n)
	P.acao(); var mn := 1e8; for i in 35: await espera(0.1); mn = minf(mn, c.vida)
	ok(J.golpe_n == 1, "um toque deu %d golpes" % J.golpe_n); ok(mn < 1e8, "golpe não feriu")
	var n: int = J.golpe_n; var t0 := Time.get_ticks_msec(); while J.golpe_n < n + 5 and Time.get_ticks_msec() - t0 < 60000: P.acao(); await espera(0.1)
	n = J.golpe_n; await espera(3.0); ok(J.golpe_n <= n + 1, "seguiu sozinho depois de parar de tocar: +%d" % (J.golpe_n - n))
	n = J.golpe_n; var tt := 0.0; while tt < 6.0: P.acao(); await get_tree().process_frame; tt += get_process_delta_time()
	print("tocando sem parar por 6 s: ", J.golpe_n - n, " golpes"); ok(J.golpe_n - n >= 5 and J.golpe_n - n <= 7, "ritmo fora de 1 s")
	await espera(2.0); n = J.golpe_n; vai(J.position.x, J.position.z); c.position = J.position + Vector3(1.5, 0, 0); P.mira(c); P.toque = true; J.direcao = Vector3(1, 0, 0); P.acao(); await espera(0.15); J.direcao = Vector3.ZERO; ok(J.golpe_n == n + 1, "toque ignorado com o direcional puxado"); await espera(1.5)
	c.vida = 1; var d = await _lobo(J.position + Vector3(-2, 0, 0)); d.vida_max = 1e8; d.vida = 1e8; d.alvo = J; c.position = J.position + Vector3(1.5, 0, 0); P.mira(c); P.acao(); await espera(3.0); n = J.golpe_n; ok(c.morto, "não matou"); ok(P.alvo == d, "não marcou o próximo"); await espera(2.5); ok(J.golpe_n == n, "atacou o próximo sozinho")
	limpa(); await espera(1.2); n = J.golpe_n; P.alvo = null; for r in P.mundo.recursos: r.cheio = 0
	vai(30, 40); await espera(0.2); if P.perto_de_mim().is_empty(): P.acao(); await espera(0.4); ok(J.golpe_n == n + 1, "sem ninguém perto a arma não respondeu")
	print("RUINS ", ruins); fim()
