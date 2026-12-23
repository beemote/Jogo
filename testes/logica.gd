extends "res://testes/roteiro.gd"
## Confere as regras sem desenhar nada: testes/logica.sh
var ruins := 0
func ok(c: bool, t: String) -> void: if not c: ruins += 1; print("FALHOU ", t)
func limpa() -> void: for c in P.criaturas.duplicate(): P.criaturas.erase(c); c.queue_free()
func p1() -> void:  # economia, salvar, missões
	comeca(); await espera(0.3); limpa(); var tem := {}
	for r in P.mundo.recursos: tem["%s%d" % [r.id, r.t]] = tem.get("%s%d" % [r.id, r.t], 0) + 1
	print(tem); Jogo.talentos.clear(); for g in Dados.TALENTOS: for k in Dados.TALENTOS[g]: Jogo.talentos[k] = [60, 0.0]
	for of in Dados.OFICINAS: for id in Dados.criaveis(of): for t in range(1, 7):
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
	for m in Dados.REFINO: for t in range(1, 7): Jogo.mochila.clear(); Jogo.por(m, t, 20); Jogo.por(Dados.REFINO[m], t - 1, 20) if t > 1 else null; ok(Jogo.refinar(m, t, 5) == 5, "refinar %s %d" % [m, t])
	Jogo.mochila.clear(); Jogo.por("essencia", 4, 60); var a = Jogo.it("espada_a", 4); for k in 3: ok(Jogo.encantar(a), "encantar")
	ok(not Jogo.encantar(a), "encanto 4 deveria negar")
	Jogo.reis = 500.0; ok(Jogo.comprar({"id": "madeira", "t": 1}, 10), "comprar"); Jogo.vender(Jogo.mochila.size() - 1, 10); ok(Jogo.reis < 500, "comprar e vender dá lucro")
	Jogo.banco = [{"id": "couro", "t": 2, "n": 7, "e": 0, "q": 0}]; Jogo.jogando = true; P.salva_tudo(); var antes = JSON.stringify([Jogo.mochila, Jogo.banco, Jogo.equip, Jogo.talentos, snappedf(Jogo.reis, 0.01)], "", true); Jogo.novo("X", Jogo.visual); ok(Jogo.carregar(9), "carregar"); ok(JSON.parse_string(antes) == JSON.parse_string(JSON.stringify([Jogo.mochila, Jogo.banco, Jogo.equip, Jogo.talentos, snappedf(Jogo.reis, 0.01)], "", true)), "salvo diferente")
	Jogo.missao = 0; Jogo.missao_n = 0; Jogo.equip = {"arma": Jogo.it("espada_a", 1)}; Jogo.mochila.clear()
	for m in Dados.MISSOES:
		var ant = Jogo.missao; if m.t == "arma": Jogo.equip.arma = Jogo.it("espada_a", m.q); Jogo.confere_missao()
		elif m.t == "montaria": Jogo.equip.montaria = Jogo.it("cavalo", 3); Jogo.confere_missao()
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
		var L = bicho("golem", 3, J.position.x + 2.5, J.position.z + 0.5, {"n": 2, "r": 0.5}); for c in L: c.vida_max = 1e6; c.vida = 1e6; c.atk = 0
		await espera(0.1); J.energia = 900; var v0 = L[0].vida + L[1].vida; var jv = J.vida; J.lancar(id, L[0].position); await espera(2.4); var h = Dados.HAB[id]; var dano = v0 - L[0].vida - L[1].vida
		if h.get("dano", 0) > 0 and dano <= 0: zero.append(id)
		if h.get("cura", 0) > 0 and J.vida <= jv: zero.append(id + "(cura)")
	print("SEM EFEITO ", zero); ruins += zero.size(); print("RUINS ", ruins); fim()
func p6() -> void:  # bichos batem
	await arena("espada_a", 5, "placa"); var J = P.jogador; J.vida_max = 1e6
	for tp in Dados.BICHOS:
		if not Dados.BICHOS[tp][9] or tp == "rainha_raiz": continue
		vai(100, 60); limpa(); J.vida = 1e6; var c = bicho(tp, 4, J.position.x + 5, J.position.z)[0]; c.vida_max = 1e6; c.vida = 1e6; await espera(4.5); ok(J.vida < 1e6 and c.alvo == J, "bicho não ataca: " + tp)
	print("RUINS ", ruins); fim()
func p7() -> void:  # chefes, morte e túmulo
	await arena("espada_a", 5, "placa"); var J = P.jogador; J.vida_max = 1e6; limpa(); for g in P.grupos: g.ativo = false
	for q in [["rainha_raiz", 0, -276], ["golem_brasa", 276, 0], ["sapo", 0, 278], ["golem", -276, 0]]:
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
	var J = P.jogador; var H = P.hud; var p0 = J.position; var j = meio(H.joy); await dedo(j, true, 1); await arrasta(j + Vector2(60, 10), 1); await espera(1.5); ok(J.position.distance_to(p0) > 3, "direcional andou %.1f" % J.position.distance_to(p0)); var p1x = J.position
	var cx = {}; for x in H.bots: cx[x.rotulo if x.rotulo != "" else x.tipo] = x
	await toca(meio(cx["Q"]), 2); await espera(0.5); ok(J.recarga.size() > 0, "Q com o outro dedo"); await dedo(j, false, 1); var parou = J.position; await espera(0.6); ok(J.position.distance_to(parou) < 1.0, "não parou ao soltar")
	await dedo(meio(cx["E"]), true); await arrasta(meio(cx["E"]) + Vector2(-70, -40)); ok(P.mira_no.visible, "mira ao arrastar"); await dedo(meio(cx["E"]) + Vector2(-70, -40), false); await espera(0.4); ok(not P.mira_no.visible, "mira some"); ok(J.recarga.size() > 1, "E mirado")
	var menus = H.find_children("*", "TextureButton", true, false); for m in menus: await espera(0.2); await toca(meio(m)); ok(H.jan != null, "menu " + m.tooltip_text); if H.jan: var x = acha(H.jan, "X"); ok(x != null, "sem X em " + m.tooltip_text); if x: await toca(meio(x)); ok(H.jan == null, "X não fecha " + m.tooltip_text); H.fechar()
	var alvo = bicho("javali", 1, J.position.x + 5, J.position.z)[0]; await espera(0.3); for k in 40: if is_instance_valid(alvo) and not alvo.morto: await toca(meio(cx["acao"]))
	ok(not is_instance_valid(alvo) or alvo.morto, "botão atacar mata"); var v = J.vida; J.vida = 50; await toca(meio(cx["pocao"])) if Jogo.equip.has("pocao") else null
	J.fora_combate = 99; Jogo.equip.montaria = Jogo.it("cavalo", 3); await toca(meio(cx["montar"])); await espera(1.8); ok(Jogo.montado, "montar pelo botão"); print("RUINS ", ruins); fim()
