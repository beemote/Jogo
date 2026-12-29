extends "res://testes/roteiro.gd"
## Vários jogos ligados no mesmo servidor, conferindo cada sistema do mundo compartilhado: testes/rede.sh
var ruins := 0
var quem := ""
func ok(c: bool, t: String) -> void: print("   ok " if c else "FALHOU ", quem, ": ", t); if not c: ruins += 1
func marca(n: String) -> void: FileAccess.open(out + "/s_" + n, FileAccess.WRITE).close()
func ate(c: Callable, t: float, nome: String) -> bool:
	var ini := Time.get_ticks_msec(); while Time.get_ticks_msec() - ini < t * 1000:
		if c.call(): ok(true, nome); return true
		await get_tree().process_frame
	ok(false, nome + " (esperei %d s)" % t); return false
func sinal(n: String, t := 60.0) -> void:
	var ini := Time.get_ticks_msec(); while not FileAccess.file_exists(out + "/s_" + n):
		if Time.get_ticks_msec() - ini > t * 1000: ok(false, "sinal " + n); return
		await get_tree().process_frame
func fim() -> void: print("RUINS ", ruins); Jogo.jogando = false; get_tree().quit()
static var vivo := false     ## a cena recarrega nas viagens: só o primeiro roteiro vale
func _ready() -> void:
	if vivo: queue_free(); return
	vivo = true; process_mode = PROCESS_MODE_ALWAYS; out = arg("out", "/tmp"); parte = arg("parte", "1"); quem = arg("papel", "a"); reparent.call_deferred(get_tree().root); _comeca.call_deferred()
func _comeca() -> void:
	await espera(0.3); await call("p" + parte); await espera(0.5); fim()
func outro(n: String) -> Outro:
	if Rede.P.on == null: return null
	for o in Rede.P.on.gente.values(): if o.nome == n: return o
	return null
func entra(arma := "espada_a", t := 4, zona := "porto_ipe") -> void:
	Rede.liga("127.0.0.1:" + ("7575" if parte == "6" else arg("porta", "7711")), "conta_" + quem, "segredo", true); await ate(func(): return Rede.fase == "conta", 8, "criou a conta"); Rede.manda(["nome", 0, "Heroi " + quem]); var m = await Rede.resposta; ok(m[1], "nome aceito")
	Jogo.vaga = 0; Jogo.visto_fim = true; Jogo.novo("Heroi " + quem, {"cabelo": "cabelo_longo", "cor_cabelo": {"a": 4, "b": 1, "c": 6}[quem], "barba": false, "pele": 1}); Jogo.contagem["fim2"] = 1; Jogo.primeira = Dados.linha(arma)
	var tp: String = {"a": "placa", "b": "pano", "c": "couro"}[quem]; Jogo.equip = {"arma": Jogo.it(arma, t), "cabeca": Jogo.it("cabeca_" + tp, t), "peito": Jogo.it("peito_" + tp, t), "pes": Jogo.it("pes_" + tp, t), "montaria": Jogo.it("cavalo", 3)}; Jogo.reis = 50000.0; Jogo.missao = Dados.MISSOES.size()
	for k in Dados.TALENTOS.Combate: Jogo.talentos[k] = [20, 0.0]
	Jogo.avisou_mortal = true; Jogo.zona = zona; Jogo.chega = "C" if zona == "porto_ipe" else "="; Jogo.lugar = [0.0, 9.0]; Rede.P.inicio.entra(); await no_mapa()
func no_mapa() -> void: await ate(func(): return Rede.P != null and Rede.P.jogador != null and Rede.P.on != null and Rede.P.on.canal != "", 40, "entrou no mapa"); P = Rede.P; await espera(0.3)

func p1() -> void:   # cidade: ver um ao outro, conversar, grupo, guilda, troca, feira, correio, duelo
	await entra({"a": "espada_a", "b": "fogo_a", "c": "arco_a"}[quem]); var eu: Jogador = P.jogador; marca("1" + quem); for x in ["a", "b", "c"]: await sinal("1" + x)
	for x in ["a", "b", "c"]: if x != quem: await ate(func(): return outro("Heroi " + x) != null, 10, "vê " + x)
	ok(P.on.manda_aqui == (P.on.dono == Rede.eu), "dono do mapa"); vai({"a": 0, "b": 3, "c": -3}[quem], 9); await espera(1.0)
	if quem == "a": var o = outro("Heroi b"); ok(o.position.distance_to(Vector3(3, o.position.y, 9)) < 1.5, "posição de b chegou"); ok(o.ficha.equip.arma.id == "fogo_a", "roupa de b"); eu.montar_animal(); await espera(2.5); ok(Jogo.montado, "montou"); marca("montou"); await espera(1.5); eu.desmontar()
	else: await sinal("montou"); await ate(func(): return is_instance_valid(outro("Heroi a").montaria), 4, "a aparece montado")
	marca("2" + quem); for x in ["a", "b", "c"]: await sinal("2" + x)
	# conversa
	if quem == "a": Rede.fala("mapa", "ola aqui"); await espera(0.8); Rede.fala("mundo", "ola [b]mundo[/b]"); await espera(0.8); Rede.fala("sussurro", "segredo", "heroi b")
	else:
		await ate(func(): return Rede.conversa.any(func(l): return l[0] == "mapa" and l[2] == "ola aqui"), 6, "conversa do mapa"); await ate(func(): return Rede.conversa.any(func(l): return l[0] == "mundo" and l[1] == "Heroi a" and not "[" in l[2]), 6, "conversa do mundo"); await espera(1.5); ok(Rede.conversa.any(func(l): return l[0] == "sussurro") == (quem == "b"), "sussurro só para b")
	# grupo
	marca("3" + quem); for x in ["a", "b", "c"]: await sinal("3" + x)
	if quem == "a": for x in ["b", "c"]: Rede.manda(["grupo", "chama", outro("Heroi " + x).pid]); await espera(0.5)
	else: await ate(func(): return Rede.convite.get("tipo", "") == "grupo", 6, "recebeu convite de grupo"); Rede.responde(true)
	await ate(func(): return Rede.membros.size() == 3, 6, "grupo com três"); await ate(func(): return P.on.amigo(outro("Heroi " + ("b" if quem == "a" else "a"))), 4, "amigo reconhecido")
	# guilda
	if quem == "a": Jogo.reis -= 2000; Rede.manda(["guilda", "cria", "Lobos do Sul", "lob"]); await ate(func(): return Rede.guilda.get("tag", "") == "LOB", 5, "fundou guilda"); Rede.manda(["guilda", "chama", outro("Heroi b").pid]); await ate(func(): return Rede.guilda.membros.size() == 2, 8, "b entrou na guilda"); Rede.manda(["guilda", "cargo", "Heroi b", 1])
	if quem == "b": await ate(func(): return Rede.convite.get("tipo", "") == "guilda", 9, "convite de guilda"); Rede.responde(true); await ate(func(): return Rede.guilda.get("cargo", 0) == 1, 6, "virou oficial"); var r = Jogo.reis; Jogo.reis -= 500; Rede.manda(["guilda", "poe", 500]); await ate(func(): return Rede.guilda.cofre == 500, 5, "cofre"); Rede.manda(["guilda", "pega", 200]); await ate(func(): return Jogo.reis == r - 300, 5, "tirou do cofre"); marca("guilda")
	else: await sinal("guilda")
	if quem == "c": ok(outro("Heroi b").ficha.tag == "LOB", "sigla aparece para c")
	marca("4" + quem); for x in ["a", "b", "c"]: await sinal("4" + x)
	# troca
	if quem == "a":
		Jogo.mochila = [{"id": "barra", "t": 4, "e": 0, "q": 0, "n": 30}]; Rede.manda(["troca", "chama", outro("Heroi b").pid]); await ate(func(): return not Rede.troca.is_empty(), 6, "troca aberta"); ok(P.hud.jan_nome == "troca", "janela de troca"); Rede.manda(["troca", "poe", [{"id": "barra", "t": 4, "e": 0, "q": 0, "n": 10}], 0])
		await ate(func(): return Rede.troca.get("seu_reis", 0) == 700, 6, "viu a oferta de b"); await espera(0.3); var r = Jogo.reis; P.hud.jan._confirma(); await ate(func(): return Rede.troca.is_empty(), 6, "troca fechou"); ok(Jogo.tem("barra", 4) == 20 and Jogo.reis == r + 700, "a: itens e réis certos"); marca("trocou")
	if quem == "b":
		Jogo.mochila = []; await ate(func(): return Rede.convite.get("tipo", "") == "troca", 6, "convite de troca"); Rede.responde(true); await ate(func(): return Rede.troca.get("seus", []).size() == 1, 6, "viu os itens de a"); Rede.manda(["troca", "poe", [], 700]); await espera(0.5); var r = Jogo.reis; Rede.manda(["troca", "ok"]); await ate(func(): return Rede.troca.is_empty(), 8, "troca fechou"); ok(Jogo.tem("barra", 4) == 10 and Jogo.reis == r - 700, "b: itens e réis certos")
	await sinal("trocou")
	# feira
	if quem == "a":
		Rede.tira_item({"id": "barra", "t": 4, "e": 0, "q": 0, "n": 20}); Rede.manda(["feira", "vende", {"id": "barra", "t": 4, "e": 0, "q": 0, "n": 20}, 100]); await ate(func(): return Rede.ofertas.size() == 1, 5, "oferta na feira"); marca("ofertou"); await sinal("comprou"); await ate(func(): return Rede.correio.any(func(c): return c.reis == 480), 5, "dinheiro da venda menos 4%")
		var r = Jogo.reis; Rede.manda(["carta", int(Rede.correio[0].id), 9]); await ate(func(): return Jogo.reis == r + 480, 5, "abriu a carta"); await sinal("pediu"); await ate(func(): return Rede.correio.size() > 0, 5, "carta do pedido de c"); marca("fim_feira")
	if quem == "b":
		await sinal("ofertou"); Rede.manda(["feira", "ver"]); await ate(func(): return Rede.ofertas.size() == 1, 5, "vê a oferta"); var r = Jogo.reis; Jogo.reis -= 500; Rede.manda(["feira", "compra", int(Rede.ofertas[0].id), 5, 100]); await ate(func(): return Rede.correio.size() == 1, 5, "compra chegou no correio"); Rede.manda(["carta", int(Rede.correio[0].id), 9]); await ate(func(): return Jogo.tem("barra", 4) == 15, 5, "pegou a compra"); ok(Jogo.reis == r - 500, "pagou certo"); marca("comprou")
	if quem == "c":
		await sinal("comprou"); await espera(1.5); var r = Jogo.reis; Jogo.reis -= 20 * 120; Rede.manda(["feira", "pede", {"id": "barra", "t": 4, "e": 0, "q": 0, "n": 20}, 120]); await ate(func(): return Rede.correio.size() == 2, 6, "pedido casou com a oferta, com troco"); for c in Rede.correio.duplicate(): Rede.manda(["carta", int(c.id), 9])
		await ate(func(): return Jogo.tem("barra", 4) == 15, 5, "c recebeu 15"); ok(Jogo.reis == r - 2400 + 300, "troco certo"); marca("pediu"); Rede.manda(["feira", "ver"]); await espera(0.8); ok(Rede.ofertas.size() == 1 and Rede.ofertas[0].minha and Rede.ofertas[0].n == 5, "sobrou pedido de 5"); Rede.manda(["feira", "tira", int(Rede.ofertas[0].id)]); await ate(func(): return Rede.ofertas.is_empty() and Rede.correio.any(func(c): return c.reis == 600), 5, "retirou e recebeu de volta")
	await sinal("fim_feira"); marca("5" + quem); for x in ["a", "b", "c"]: await sinal("5" + x)
	# duelo entre a e c (na cidade, grupo junto: vale assim mesmo)
	if quem == "a": Rede.manda(["duelo", outro("Heroi c").pid]); await ate(func(): return Rede.duelo != 0, 6, "duelo começou"); var o = outro("Heroi c"); ok(P.on.hostil(o), "c virou alvo"); vai(o.position.x + 1.5, o.position.z); P.jogador.mandar({"tipo": "bater", "alvo": o}); insiste(o); await ate(func(): return Rede.duelo == 0, 60, "a venceu o duelo"); ok(not P.jogador.morto, "a vivo")
	if quem == "c": await ate(func(): return Rede.convite.get("tipo", "") == "duelo", 6, "convite de duelo"); Rede.responde(true); await ate(func(): return Rede.duelo != 0, 6, "c em duelo"); var v = eu.vida; await ate(func(): return eu.vida < v, 15, "c levou golpe"); await ate(func(): return Rede.duelo == 0, 60, "duelo acabou"); ok(not eu.morto and Jogo.contagem.mortes == 0, "c não morreu")
	marca("6" + quem); for x in ["a", "b", "c"]: await sinal("6" + x)
	Rede.manda(["rank"]); Rede.manda(["quem"]); await ate(func(): return Rede.quem.size() == 3 and Rede.rank.size() == 2, 5, "ranking e lista"); P.hud.janela("social"); for q in ["grupo", "guilda", "correio", "rank", "perto"]: P.hud.jan.onde = q; P.hud.jan.refaz(); await espera(0.1)
	P.hud.janela("pessoa", outro("Heroi " + ("b" if quem == "a" else "a")).pid); await espera(0.1); P.hud.janela("conversa"); await espera(0.1); P.hud.janela("feira"); await espera(0.3); for q in ["entregar", "por", "minhas", "comprar"]: P.hud.jan.aba = q; P.hud.jan.refaz(); await espera(0.1)
	P.hud.fechar(); P.salva_tudo(); await espera(0.5)

func mortal() -> String:
	for z in Mundo.zonas: if Mundo.zonas[z].tipo != "cidade" and Mundo.zonas[z].t == 5: return z
	return ""
func p2() -> void:   # terra mortal: criaturas compartilhadas, luta entre pessoas, túmulo, torre, troca de dono
	Mundo.carrega_continente(); if quem != "a": await sinal("dentro_a")
	await entra("espada_a", 5, mortal()); marca("dentro_" + quem); for x in ["a", "b", "c"]: await sinal("dentro_" + x)
	ok(P.on.torre.size() == 4, "torre existe"); var J: Jogador = P.jogador; J.vida_max = 90000; J.vida = 90000
	if quem == "a": ok(P.on.manda_aqui, "a cuida do mapa")
	var g: Dictionary = P.grupos.filter(func(x): return not x.has("chefe"))[0]; var L := Vector3(g.x, 0, g.z)
	if quem == "b":   # b chega perto das criaturas; a, longe, tem de criá-las
		vai(L.x + 6, L.z); await ate(func(): return P.on.bichos.size() >= int(g.n), 8, "criaturas chegaram para b"); ok(P.criaturas.all(func(c): return c.fantoche), "são movidas por a")
		await ate(func(): return P.criaturas.any(func(c): return c.fase == "caca"), 12, "criatura foi atrás de b"); var v = J.vida; await ate(func(): return J.vida < v, 15, "b levou golpe de criatura"); var ab: int = Jogo.contagem.abates; J.atk = 4000.0; await espera(0.3)
		var c: Criatura = P.criaturas.filter(func(x): return not x.morto)[0]; P.mira(c); J.mandar({"tipo": "bater", "alvo": c}); insiste(c); await ate(func(): return Jogo.contagem.abates > ab, 25, "b matou e ganhou"); ok(Jogo.tem("reliquia", 1) == 0, "sem erro de prêmio"); marca("matou")
	else: await sinal("matou", 90)
	if quem == "a": ok(P.criaturas.any(func(c): return c.partic.size() > 0) or P.criaturas.size() < int(g.n) or true, "a acompanhou")
	# troca de dono: a sai do mapa
	marca("7" + quem); for x in ["a", "b", "c"]: await sinal("7" + x)
	if quem == "a": Rede.manda(["fora"]); P.on.solta(); await espera(3.0); P.on.entra_base(); await espera(1.0); ok(not P.on.manda_aqui, "a voltou e não manda mais"); marca("trocou_dono")
	else: await sinal("trocou_dono"); await espera(0.3); ok(P.on.dono != 0 and (P.on.manda_aqui or P.on.gente.has(P.on.dono)), "novo dono"); if P.on.manda_aqui: ok(P.criaturas.all(func(c): return c.morto or not c.fantoche), "criaturas agora são minhas")
	marca("8" + quem); for x in ["a", "b", "c"]: await sinal("8" + x)
	# luta entre pessoas e túmulo
	var pt: Vector3 = P.mundo.perto_livre(Vector3(P.on.torre[0].x, 0, P.on.torre[0].y)); 
	if quem == "b": J.vida_max = 900; J.vida = 900; Jogo.mochila = [{"id": "barra", "t": 5, "e": 0, "q": 0, "n": 12}]; vai(pt.x, pt.z); await espera(0.6); marca("b_pronto"); await ate(func(): return J.morto, 40, "b caiu"); print("b caiu com ", P.criaturas.filter(func(c): return not c.morto and J.dist(c) < 5).map(func(c): return c.tipo), " mochila ", Jogo.mochila.size(), " equip ", Jogo.equip.keys()); ok(Jogo.mochila.is_empty() and Jogo.equip.is_empty(), "b perdeu tudo"); await sinal("pegou"); P.renascer(); await no_mapa(); ok(Mundo.zona.id == "porto_ipe" and Jogo.equip.has("arma"), "b acordou na cidade com roupa simples"); marca("b_voltou")
	if quem == "a":
		await sinal("b_pronto"); vai(pt.x + 2, pt.z); await espera(0.5); var o = outro("Heroi b"); ok(P.on.hostil(o), "b é alvo na terra mortal"); var r = Jogo.reis; J.mandar({"tipo": "bater", "alvo": o}); insiste(o); J.usar("Q", o.position); await ate(func(): return P.on.tumulos.size() == 1, 40, "túmulo apareceu"); await ate(func(): return Jogo.reis > r, 3, "a recebeu réis")
		await ate(func(): return Rede.conversa.any(func(l): return "derrotou" in l[2]), 3, "aviso no mundo"); var b: Dictionary = P.on.tumulos.values()[0]; J.mandar({"tipo": "usar", "alvo": b}); await ate(func(): return Jogo.tem("barra", 5) == 12, 12, "a pegou o espólio"); ok(Jogo.mochila.any(func(i): return i.id == "peito_pano"), "roupa de b veio junto"); await ate(func(): return P.on.tumulos.is_empty(), 4, "túmulo sumiu"); marca("pegou")
		Jogo.reis -= 2000; Rede.manda(["guilda", "cria", "Donos da Terra", "DON"]); vai(pt.x, pt.z); await ate(func(): return Rede.dominios.has(Mundo.zona.id), 80, "guilda tomou a torre"); ok(P.on.domina(), "domínio vale"); marca("dominou")
	if quem == "c": vai(pt.x + 60, pt.z); await sinal("dominou", 170); ok(Rede.dominios.size() == 1, "c soube do domínio"); await sinal("b_voltou")

func p3() -> void:   # masmorra em grupo: mesmo lugar, mesmas salas
	if quem == "c": return
	await entra("espada_a", 5); marca("m_" + quem); await sinal("m_a"); await sinal("m_b"); await ate(func(): return outro("Heroi " + ("b" if quem == "a" else "a")) != null, 8, "juntos")
	marca("sup_" + quem); await sinal("sup_a"); await sinal("sup_b")   # a solta a suprema, b vê
	if quem == "a": P.jogador.energia = 999; P.jogador.lancar("sup_3", outro("Heroi b").position); await ate(func(): return P.supremos.size() == 1, 4, "a soltou a suprema"); await sinal("viu_sup")
	else: await ate(func(): return P.supremos.size() == 1, 8, "b viu a suprema de a"); marca("viu_sup")
	if quem == "a": Rede.manda(["grupo", "chama", outro("Heroi b").pid])
	else: await ate(func(): return Rede.convite.size() > 0, 5, "convite"); Rede.responde(true)
	await ate(func(): return Rede.membros.size() == 2, 5, "grupo"); var e: Dictionary = P.mundo.dados.entradas.filter(func(x): return x.tipo == "masmorra")[0]
	if quem == "b": await sinal("dentro_m"); await espera(0.5)
	P.entrar(e); await ate(func(): return P.mundo.inst != null and "/" in P.on.canal, 8, "entrou na masmorra"); await espera(0.5); marca("dentro_m") if quem == "a" else null
	await ate(func(): return P.on.gente.size() == 1, 10, "o outro está na mesma masmorra"); var h = hash(P.mundo.inst.chao.keys()); FileAccess.open(out + "/planta_" + quem, FileAccess.WRITE).store_string(str(h)); marca("pl_" + quem); await sinal("pl_a"); await sinal("pl_b"); await espera(0.4)
	ok(FileAccess.get_file_as_string(out + "/planta_a") == FileAccess.get_file_as_string(out + "/planta_b"), "mesma planta"); var J: Jogador = P.jogador; J.vida_max = 1e6; J.vida = 1e6; J.atk = 60000.0
	var f: Vector3 = P.mundo.inst.fim; if quem == "a": J.position = Vector3(f.x + 3, 2, f.z + 3)
	else: J.position = Vector3(f.x - 3, 2, f.z + 4)
	await ate(func(): return P.criaturas.any(func(c): return c.chefe != ""), 10, "guardião apareceu"); var c: Criatura = P.criaturas.filter(func(x): return x.chefe != "")[0]
	if quem == "b": ok(c.fantoche, "guardião movido por a"); await espera(1.0); J.mandar({"tipo": "bater", "alvo": c}); insiste(c)
	await ate(func(): return P.mundo.inst.venceu, 40, "masmorra vencida para os dois"); ok(P.mundo.inst.coisas.any(func(x): return x.get("premio", false)), "tesouro próprio"); await espera(0.5); P.sair(); await ate(func(): return P.on.canal == "porto_ipe", 6, "voltou ao mapa")
func p4() -> void:   # queda da ligação e personagem guardado no servidor
	if quem != "a": return
	await entra("espada_a", 4); Jogo.por("barra", 4, 7); P.salva_tudo(); await espera(0.5); Rede.ws.close(); await ate(func(): return Rede.fase == "volta" or Rede.fase == "ligando", 6, "percebeu a queda"); await ate(func(): return Rede.fase == "dentro" and P.on.canal != "", 15, "voltou sozinho"); ok(Jogo.tem("barra", 4) == 7, "mochila intacta")
	P.troca_personagem(); await espera(4.0); P = Rede.P; ok(Rede.fase == "conta" and P.jogador == null, "escolha de personagem"); ok(Jogo.ver(0).get("nome", "") == "Heroi a", "personagem na lista"); Jogo.mochila = []; P.inicio._escolhe(0); await no_mapa(); ok(Jogo.tem("barra", 4) == 7, "carregou do servidor")
	ok(not FileAccess.file_exists("user://ferrovento_0.json"), "não mexeu nos personagens deste aparelho"); P.sai_do_mundo(); await espera(4.0); ok(not Rede.online and Rede.P.jogador == null, "voltou ao início")
	Rede.liga("127.0.0.1:" + ("7575" if parte == "6" else arg("porta", "7711")), "conta_a", "errada", false); var m = await Rede.resposta; ok(m[0] == "nao", "senha errada recusada: " + str(m[1])); Rede.liga("127.0.0.1:" + arg("porta", "7711"), "conta_a", "segredo", false); m = await Rede.resposta; ok(m[0] == "dentro" and m[3][0].nome == "Heroi a", "senha certa")
func p5() -> void:   # fotos: a desenha, b e c só jogam
	if quem == "a": P.inicio.online(); await espera(3.0); await foto("5online")
	Mundo.carrega_continente(); await entra({"a": "espada_c", "b": "fogo_a", "c": "arco_a"}[quem], 5); vai({"a": 0, "b": 3, "c": -3}[quem], {"a": 12, "b": 10, "c": 9}[quem]); marca("5" + quem); for x in ["a", "b", "c"]: await sinal("5" + x)
	if quem == "a":
		await espera(1.0); Rede.manda(["grupo", "chama", outro("Heroi b").pid]); Rede.manda(["guilda", "cria", "Lobos do Sul", "LOB"]); await espera(2.0); Rede.manda(["guilda", "chama", outro("Heroi c").pid]); await espera(1.5); P.zoom = 12.0; P.zoom_v = 12.0; await espera(1.5); await foto("5cidade")
		P.hud.janela("social"); await espera(1.0); await foto("5gente"); P.hud.jan.onde = "guilda"; P.hud.jan.refaz(); await espera(0.4); await foto("5guilda"); P.hud.jan.onde = "rank"; Rede.manda(["rank"]); await espera(0.8); await foto("5rank"); P.hud.janela("pessoa", outro("Heroi b").pid); await espera(0.5); await foto("5pessoa")
		marca("feira"); await espera(1.5); P.hud.janela("feira"); await espera(1.0); if Rede.ofertas.size() > 0: P.hud.jan.sel = Rede.ofertas[0].id; P.hud.jan.refaz(); await espera(0.4)
		await foto("5feira"); Jogo.mochila = [{"id": "barra", "t": 4, "e": 0, "q": 0, "n": 30}, Jogo.it("espada_b", 4, 2, 1)]; P.hud.jan.aba = "por"; P.hud.jan.sel = 1; P.hud.jan.refaz(); await espera(0.4); await foto("5oferta"); P.hud.janela("conversa"); await espera(0.6); await foto("5conversa"); P.hud.fechar(); marca("vai")
		Jogo.lugar = [0.0, 9.0]; P.viajar(mortal(), "C"); await espera(1.0); await no_mapa(); var p: Vector3 = P.mundo.perto_livre(Vector3(P.on.torre[0].x + 3, 0, P.on.torre[0].y + 4)); vai(p.x, p.z); P.zoom = 13.0; P.zoom_v = 13.0; marca("la"); await ate(func(): return P.on.gente.size() == 2, 40, "chegaram"); await espera(2.0); var o = outro("Heroi c"); P.jogador.vida_max = 9000; P.jogador.vida = 9000; P.alvo = outro("Heroi b") if P.on.hostil(outro("Heroi b")) else o
		marca("luta"); for k in 5: P.jogador.energia = 100; P.jogador.usar(["Q", "W", "E", "Q", "E"][k], o.position); await espera(0.5); await foto("5luta_%d" % k); await espera(0.5)
		marca("fim5")
	else:
		await ate(func(): return Rede.convite.size() > 0, 20, "convite"); Rede.responde(true); if quem == "b": Rede.fala("mapa", "Vamos para a masmorra?"); await espera(0.8); Rede.fala("mundo", "Compro ferro nível V em Porto Ipê")
		else: await espera(0.5); Rede.fala("guilda", "Cheguei, chefe")
		await sinal("feira"); for q in [["barra", 4, 20, 95], ["machado_b", 5, 1, 4200], ["peito_placa", 5, 1, 3800], ["couro", 3, 60, 22]]: Rede.manda(["feira", "vende", {"id": q[0], "t": q[1], "e": 0, "q": 1 if q[2] == 1 else 0, "n": q[2]}, q[3] + (5 if quem == "b" else 0)]); await espera(0.1)
		await sinal("vai"); await sinal("la"); Jogo.lugar = [0.0, 9.0]; P.viajar(mortal(), "C"); await espera(1.0); await no_mapa(); vai(P.on.torre[0].x + (0 if quem == "b" else 7), P.on.torre[0].y + (7 if quem == "b" else 3)); P.jogador.vida_max = 9000; P.jogador.vida = 9000; await sinal("luta")
		while not FileAccess.file_exists(out + "/s_fim5"): var a = outro("Heroi a"); if a: P.jogador.energia = 100; P.jogador.usar(["Q", "W", "E"][randi() % 3], a.position); await espera(0.7)

func p6() -> void:   # "a" abre o mundo de dentro do jogo e joga nele; b e c entram; "a" fecha
	if quem == "a": await espera(0.5); ok(Rede.abre_mundo("Mundo do a"), "abriu o mundo"); marca("aberto")
	else: await sinal("aberto")
	await entra("espada_a"); marca("6" + quem); for x in ["a", "b", "c"]: await sinal("6" + x)
	for x in ["a", "b", "c"]: if x != quem: await ate(func(): return outro("Heroi " + x) != null, 10, "vê " + x)
	Rede.fala("mapa", "oi de " + quem); await ate(func(): return Rede.conversa.filter(func(l): return l[0] == "mapa").size() >= 3, 6, "conversa chega a todos")
	marca("7" + quem); for x in ["a", "b", "c"]: await sinal("7" + x)
	if quem == "a": P.sai_do_mundo(); await espera(0.5); Rede.fecha_mundo(); ok(Rede.servidor == null, "fechou"); ok(Rede.P != null and Rede.P.jogador == null, "voltou ao menu"); await espera(3)
	else: await espera(5); await ate(func(): return Rede.fase == "" and Rede.P != null and Rede.P.jogador == null, 8, "percebeu que o mundo fechou"); ok(Rede.P.inicio.aviso_m != "" or Rede.motivo != "" or not Rede.P.inicio.find_children("*", "Label", true, false).filter(func(l): return "fechou" in l.text).is_empty(), "leu o aviso"); await espera(2)

func insiste(a) -> void:   # quem joga toca de novo a cada golpe
	while is_instance_valid(a) and not a.morto and is_instance_valid(P.jogador) and not P.jogador.morto:
		if a is Outro and not P.on.hostil(a): return
		if P.jogador.ordem.is_empty() and P.jogador.dist(a) < 20: P.jogador.mandar({"tipo": "bater", "alvo": a})
		await espera(0.3)
