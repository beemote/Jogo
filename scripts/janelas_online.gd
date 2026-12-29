extends "res://scripts/janelas.gd"
## Janelas do mundo compartilhado: gente, grupo, guilda, correio, conversa, feira e troca.
var onde := "perto"
var fala_em := "mapa"
var para := ""
var texto := ""
var f1 := ""
var f2 := ""
var f3 := ""
var caixa_tx: LineEdit
var _velho := ""
var _seus := []
var _seu_ok := false
var _seu_reis := 0

func _ready() -> void:
	if tipo == "social": Rede.manda(["quem"]); onde = extra if extra is String else "perto"
	if tipo == "feira": Rede.manda(["feira", "ver"]); aba = "comprar"; filtro = "tudo"
	if tipo == "conversa" and extra is String: fala_em = "sussurro"; para = extra
	if tipo == "conversa": Rede.falou.connect(func(_a, _b, _c): if is_inside_tree(): _historia())
	super._ready()
func da_rede() -> void:   ## chegou novidade: refaz sem roubar o teclado de quem está digitando
	if get_viewport().gui_get_focus_owner() is LineEdit: if tipo != "troca" or Rede.troca.get("seus", []) == _seus and Rede.troca.get("seu_ok", false) == _seu_ok and Rede.troca.get("seu_reis", 0) == _seu_reis: return
	var n := str([Rede.quem, Rede.membros.map(func(m): return [m[0], m[3]]), Rede.guilda, Rede.correio, Rede.ofertas, Rede.rank, Rede.troca, Rede.dominios, Rede.duelo, Rede.livre, Rede.rival, Rede.codigo, Rede.servidor.ponte.estado if Rede.servidor and Rede.servidor.ponte else ""]); if n == _velho: return
	_velho = n; _seus = Rede.troca.get("seus", []); _seu_ok = Rede.troca.get("seu_ok", false); _seu_reis = Rede.troca.get("seu_reis", 0); refaz()
func _outra() -> void:
	match tipo:
		"amigos": topo("Jogar com amigos"); cx.add_child(PainelCoop.new())
		"social": (_coop if Rede.coop else _social).call()
		"pessoa": _pessoa(int(extra))
		"conversa": _conversa()
		"feira": _feira()
		"troca": _troca()
func campo(dica: String, atual: String, larg: float, f: Callable, maxi_ := 24) -> LineEdit:
	var l := LineEdit.new(); l.placeholder_text = dica; l.text = atual; l.max_length = maxi_; l.custom_minimum_size = Vector2(larg, 46); l.text_changed.connect(f); return l
func vazio(t: String) -> void: cx.add_child(Estilo.texto(t, 700, 17, Estilo.FRACO))
func zona_nome(z: String) -> String: return Mundo.zonas[z].nome if Mundo.zonas.has(z) else "viajando"
func _lista(alt := 380.0, larg := 760.0) -> VBoxContainer: var v = Estilo.v(6); _rol = Estilo.rola(v, Vector2(larg, alt)); cx.add_child(_rol); return v
func _linha(v: Control, a: String, b: String, cor := Estilo.TEXTO) -> HBoxContainer:
	var p = Estilo.painel("painel_claro", 18, 8); v.add_child(p); var h = Estilo.h(8); p.add_child(h); var t = Estilo.v(0); t.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(t); t.add_child(Estilo.rot(a, 17, cor)); if b != "": t.add_child(Estilo.rot(b, 14, Estilo.FRACO))
	return h

# ----------------------------------------------------------------- cooperativo
func _estado_mundo() -> String:
	match Rede.servidor.ponte.estado:
		"abrindo": return "Preparando o código..."
		"perto": return "Sem ligação pela internet agora. Quem estiver no mesmo Wi-Fi já vê o seu mundo na lista."
	return "Passe este código para os amigos. Ele vale enquanto você estiver jogando."
func _coop() -> void:
	topo(Rede.mundo_nome, "%d de %d jogadores · %d ms" % [maxi(1, Rede.quem.size()), Servidor.MAX_COOP, Rede.lat])
	if Rede.dono_aqui:
		var h = Estilo.h(12); cx.add_child(h); if Rede.codigo != "": h.add_child(Estilo.rot(Ponte.bonito(Rede.codigo), 38, Color("a8f0b8"), false, true))
		var e = Estilo.texto(_estado_mundo(), 300 if Rede.codigo != "" else 720, 15, Estilo.FRACO); h.add_child(e)
		if Rede.codigo != "":
			h.add_child(Estilo.bot("Copiar", func(): DisplayServer.clipboard_set(Ponte.bonito(Rede.codigo)); H.avisa("Código copiado", Color("a8f08a")), true, 16))
			h.add_child(Estilo.bot("WhatsApp", func(): OS.shell_open("https://wa.me/?text=" + ("Entra no meu mundo do Ferrovento! Código: " + Ponte.bonito(Rede.codigo)).uri_encode()), false, 16))
	var f = Estilo.h(10); cx.add_child(f)
	var l = Estilo.texto("Luta livre: fora das cidades, todos podem se ferir, inclusive companheiros." if Rede.livre else ("Você é rival: fora das cidades pode lutar com todos." if Rede.rival else "Companheiros não se ferem. Para lutar com um deles, toque em Ver e chame para um duelo."), 500, 15, Estilo.FRACO); l.size_flags_horizontal = SIZE_EXPAND_FILL; f.add_child(l)
	if Rede.dono_aqui: f.add_child(Estilo.bot("Desligar luta livre" if Rede.livre else "Ligar luta livre", func(): Rede.manda(["livre", not Rede.livre]), not Rede.livre, 16))
	else: f.add_child(Estilo.bot("Virar companheiro" if Rede.rival else "Virar rival", _vira, false, 16))
	var v = _lista(250 if Rede.dono_aqui else 310)
	for x in Rede.quem:
		if x[0] == Rede.eu: continue
		var rival: bool = x.size() > 5 and x[5]; var q = _linha(v, x[1] + ("  (anfitrião)" if x.size() > 6 and x[6] else ("  (rival)" if rival else "")), zona_nome(x[3]) + (" · aqui" if x[4] else ""), Color("ff9a86") if rival else (Color("a8f0b8") if x[4] else Estilo.TEXTO))
		if not Rede.rival: q.add_child(Estilo.bot("Ir até lá", func(): Rede.manda(["onde", x[0]]), true, 15))
		q.add_child(Estilo.bot("Falar", func(): H.janela("conversa", x[1]), false, 15)); q.add_child(Estilo.bot("Ver", func(): H.janela("pessoa", x[0]), false, 15))
		if Rede.dono_aqui: q.add_child(Estilo.bot("Tirar", func(): Rede.fala("mundo", "/expulsar " + x[1]); Rede.manda(["quem"]), false, 15))
	if Rede.quem.size() < 2: v.add_child(Estilo.texto("Ninguém entrou ainda.", 720, 17, Estilo.FRACO))
	cx.add_child(Estilo.bot("Fechar meu mundo" if Rede.dono_aqui else "Voltar para o meu mundo", func(): P.salva_tudo(); P.sai_do_mundo(), false, 16))
func _vira() -> void:
	if P.jogador.fora_combate < 6: Jogo.aviso.emit("Em combate!", Color("ff8a6a")); return
	Rede.manda(["papel", not Rede.rival]); Rede.manda(["quem"])

# ----------------------------------------------------------------- gente
func _social() -> void:
	topo("Gente", "%s · %d jogando agora" % [Rede.mundo_nome, maxi(1, Rede.quem.size())]); abas([["perto", "Jogadores"], ["grupo", "Grupo"], ["guilda", "Guilda"], ["correio", "Correio%s" % (" (%d)" % Rede.correio.size() if Rede.correio.size() > 0 else "")], ["rank", "Ranking"]], onde, func(a): onde = a; f1 = ""; f2 = ""; Rede.manda(["quem"]); if a == "rank": Rede.manda(["rank"]))
	match onde:
		"perto":
			var h = Estilo.h(10); cx.add_child(h); var l = Estilo.texto("Modo hostil ligado: nas terras arriscadas você pode atacar qualquer pessoa, e qualquer pessoa pode atacar você." if P.on.pvp else "Nas terras arriscadas (níveis III e IV) só há luta entre pessoas se alguém estiver no modo hostil. Nas mortais vale sempre.", 520, 15, Estilo.FRACO); h.add_child(l)
			h.add_child(Estilo.bot("Desligar hostil" if P.on.pvp else "Ligar modo hostil", func(): _hostil(), not P.on.pvp, 16)); var v = _lista(340)
			for x in Rede.quem:
				if x[0] == Rede.eu: continue
				var q = _linha(v, ("[%s] " % x[2] if x[2] != "" else "") + x[1], zona_nome(x[3]) + (" · aqui" if x[4] else ""), Color("a8f0b8") if x[4] else Estilo.TEXTO); q.add_child(Estilo.bot("Falar", func(): H.janela("conversa", x[1]), false, 15)); q.add_child(Estilo.bot("Ver", func(): H.janela("pessoa", x[0]), true, 15))
			if Rede.quem.size() < 2: v.add_child(Estilo.texto("Só você está neste mundo agora. Passe o endereço dele para os amigos.", 720, 17, Estilo.FRACO))
		"grupo":
			if Rede.membros.is_empty(): vazio("Você está sozinho. Chame alguém pela aba Jogadores. Grupos têm até dez pessoas, dividem as recompensas, entram juntos na mesma masmorra e não se ferem."); return
			var v = _lista(); var lider: bool = Rede.membros[0][0] == Rede.eu
			for m in Rede.membros:
				var q = _linha(v, m[1] + ("  (líder)" if m == Rede.membros[0] else ""), "%s · vida %d%%" % [zona_nome(m[3]), m[2] * 100]); if lider and m[0] != Rede.eu: q.add_child(Estilo.bot("Tirar", func(): Rede.manda(["grupo", "tira", m[0]]), false, 15))
			cx.add_child(Estilo.bot("Sair do grupo", func(): Rede.manda(["grupo", "sai"])))
		"guilda": _guilda()
		"correio":
			if Rede.correio.is_empty(): vazio("Nenhuma carta. O dinheiro das vendas na feira e as compras chegam aqui."); return
			var v = _lista()
			for c in Rede.correio:
				var q = _linha(v, c.tx, "%s réis" % Dados.dinheiro(c.reis) if c.reis > 0 else ""); for i in c.itens: q.add_child(Estilo.Casa.new(Rede._int(i), 44))
				q.add_child(Estilo.bot("Pegar", func(): Rede.manda(["carta", int(c.id), Jogo.vagas() - Jogo.mochila.size()]), true, 15))
		"rank":
			if Rede.rank.is_empty(): vazio("Buscando..."); return
			var h = Estilo.h(12); cx.add_child(h)
			for q in [[2, "Mais experientes", "%d talentos"], [3, "Mais temidos", "%d vitórias"]]:
				var v = Estilo.v(3); v.custom_minimum_size.x = 250; h.add_child(v); v.add_child(Estilo.rot(q[1], 19, Estilo.OURO, false, true)); var k := 0; for x in Rede.rank[0][q[0]].slice(0, 12): k += 1; v.add_child(Estilo.rot("%d. %s%s · %s" % [k, "[%s] " % x[1] if x[1] != "" else "", x[0], q[2] % x[q[0]]], 15))
			var g = Estilo.v(3); g.custom_minimum_size.x = 250; h.add_child(g); g.add_child(Estilo.rot("Guildas", 19, Estilo.OURO, false, true)); for x in Rede.rank[1]: g.add_child(Estilo.rot("[%s] %s · %d terras" % [x[1], x[0], x[3]], 15))
func _silencia(n: String) -> void:
	if Rede.mudos.has(n): Rede.mudos.erase(n)
	else: Rede.mudos[n] = 1
func _hostil() -> void:
	if P.jogador.fora_combate < 6: Jogo.aviso.emit("Em combate!", Color("ff8a6a")); return
	P.on.pvp = not P.on.pvp; Som.toca("voz_chefe" if P.on.pvp else "clique", 0.6); refaz()
func _pessoa(id: int) -> void:
	var o = P.on.gente.get(id); var n := ""; for x in Rede.quem: if x[0] == id: n = x[1]
	if o: n = o.nome
	if n == "": topo("Saiu"); vazio("Essa pessoa não está mais aqui."); return
	topo(n, "%s%s" % ["Força %d" % int(o.ficha.get("forca", 0)) if o else "Em outro mapa", " · " + o.ficha.guilda if o and o.ficha.get("guilda", "") != "" else ""]); if o: var eq = Estilo.h(6); cx.add_child(eq); for s in ["arma", "mao2", "cabeca", "peito", "pes", "capa", "montaria"]: if o.ficha.equip.has(s): eq.add_child(Estilo.Casa.new(Rede._int(o.ficha.equip[s]), 58))
	var g = GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); cx.add_child(g); var L := [["Conversar", func(): H.janela("conversa", n)]]
	if not Rede.coop: L.append(["Chamar para o grupo", func(): Rede.manda(["grupo", "chama", id])])
	elif not Rede.rival: L.append(["Ir até lá", func(): Rede.manda(["onde", id])])
	if Rede.guilda.get("cargo", 0) >= 1 and not (o and o.ficha.get("guilda", "") != ""): L.append(["Chamar para a guilda", func(): Rede.manda(["guilda", "chama", id])])
	if o: L.append(["Trocar itens", func(): Rede.manda(["troca", "chama", id]); H.fechar()]); L.append(["Duelo", func(): Rede.manda(["duelo", id]); H.fechar()])
	L.append(["Ouvir de novo" if Rede.mudos.has(n) else "Silenciar", _silencia.bind(n)])
	for q in L: var b = Estilo.bot(q[0], func(): q[1].call(); if is_inside_tree() and tipo == "pessoa": refaz(), false, 16); b.custom_minimum_size.x = 210; g.add_child(b)

# ----------------------------------------------------------------- guilda
func _guilda() -> void:
	var u := Rede.guilda
	if u.is_empty():
		vazio("Uma guilda junta gente sob um nome só: cofre em comum, conversa própria e domínio de terras. Fundar custa %s réis. Para entrar em uma, peça um convite." % Dados.dinheiro(Servidor.CUSTO_GUILDA)); var h = Estilo.h(8); cx.add_child(h); h.add_child(campo("Nome da guilda", f1, 300, func(t): f1 = t, 22)); h.add_child(campo("Sigla", f2, 110, func(t): f2 = t, 4))
		h.add_child(Estilo.bot("Fundar", func():
			if Jogo.reis < Servidor.CUSTO_GUILDA: Jogo.aviso.emit("Réis insuficientes", Color("ff8a6a")); return
			Jogo.reis -= Servidor.CUSTO_GUILDA; Rede.manda(["guilda", "cria", f1, f2]); Jogo.mudou.emit(), true)); return
	cx.add_child(Estilo.rot("[%s] %s" % [u.tag, u.nome], 23, Estilo.OURO, false, true)); if u.lema != "": cx.add_child(Estilo.texto(u.lema, 740, 16)); 
	cx.add_child(Estilo.texto("Cofre: %s réis   ·   Terras: %s" % [Dados.dinheiro(u.cofre), ", ".join(u.terras.map(zona_nome)) if u.terras.size() > 0 else "nenhuma ainda (tome a torre de uma terra mortal)"], 740, 16, Color("ffd76a"))); var v = _lista(230)
	for m in u.membros:
		var q = _linha(v, m[0], ["Membro", "Oficial", "Mestre"][m[1]] + (" · " + zona_nome(m[3]) if m[2] else " · fora"), Color("a8f0b8") if m[2] else Estilo.FRACO)
		if u.cargo == 2 and m[1] < 2: q.add_child(Estilo.bot("Rebaixar" if m[1] == 1 else "Promover", func(): Rede.manda(["guilda", "cargo", m[0], 1 - m[1]]), false, 14)); q.add_child(Estilo.bot("Passar o comando", func(): Rede.manda(["guilda", "cargo", m[0], 2]), false, 14))
		if u.cargo > m[1]: q.add_child(Estilo.bot("Tirar", func(): Rede.manda(["guilda", "tira", m[0]]), false, 14))
	var h = Estilo.h(8); cx.add_child(h); h.add_child(campo("Quantia", f3, 140, func(t): f3 = t, 9)); h.add_child(Estilo.bot("Guardar no cofre", func(): var n := mini(int(f3), int(Jogo.reis)); if n > 0: Jogo.reis -= n; Rede.manda(["guilda", "poe", n]); Jogo.mudou.emit(), true, 15))
	if u.cargo >= 1: h.add_child(Estilo.bot("Tirar do cofre", func(): if int(f3) > 0: Rede.manda(["guilda", "pega", int(f3)]), false, 15)); h.add_child(Estilo.bot("Usar o texto como lema", func(): Rede.manda(["guilda", "lema", f3]), false, 15))
	h.add_child(Estilo.bot("Certeza? Sair" if f2 == "sair" else "Sair da guilda", _sai_guilda, false, 15))
func _sai_guilda() -> void:
	if f2 == "sair": f2 = ""; Rede.manda(["guilda", "sai"])
	else: f2 = "sair"; refaz()

# ----------------------------------------------------------------- conversa
var _hist: VBoxContainer
func _conversa() -> void:
	topo("Conversa"); abas([["mapa", "Aqui"], ["mundo", "Mundo"], ["grupo", "Grupo"], ["guilda", "Guilda"], ["sussurro", "Sussurro"]], fala_em, func(a): fala_em = a)
	_hist = Estilo.v(2); _rol = Estilo.rola(_hist, Vector2(720, 330)); cx.add_child(_rol); if fala_em == "sussurro": cx.add_child(campo("Para quem", para, 300, func(t): para = t, 16))
	var h = Estilo.h(8); cx.add_child(h); caixa_tx = campo("Escreva e aperte Enter", texto, 590, func(t): texto = t, 160); h.add_child(caixa_tx); caixa_tx.text_submitted.connect(func(_t): _envia()); h.add_child(Estilo.bot("Enviar", _envia, true, 17)); if not P.toque: caixa_tx.call_deferred("grab_focus")
	_historia()
func _historia() -> void:
	if _hist == null or not is_instance_valid(_hist): return
	for c in _hist.get_children(): _hist.remove_child(c); c.queue_free()
	for l in Rede.conversa.slice(-60): _hist.add_child(Estilo.texto(H.rede_v.frase(l[0], l[1], l[2]), 700, 16, H.rede_v.COR.get(l[0], Color.WHITE) if l[1] != "" else Color("b8b0c8")))
	await get_tree().process_frame; if is_instance_valid(_rol): _rol.scroll_vertical = 100000
func _envia() -> void:
	if texto.strip_edges() == "": H.fechar(); return
	Rede.fala(fala_em, texto, para); texto = ""; caixa_tx.text = ""; if not P.toque: caixa_tx.grab_focus()

# ----------------------------------------------------------------- feira
const GRUPOS_F := [["tudo", "Tudo"], ["material", "Materiais"], ["arma", "Armas"], ["armadura", "Armaduras"], ["outros", "Outros"]]
func _cat(i: Dictionary) -> String: var t := Dados.tipo(i.id); return t if t in ["material", "arma"] else ("armadura" if t in ["cabeca", "peito", "pes"] else "outros")
func _feira() -> void:
	topo("Feira de " + Mundo.zona.nome, "Ofertas de outros jogadores nesta cidade · a feira fica com 4% de cada venda"); abas([["comprar", "Comprar"], ["entregar", "Pedidos de compra"], ["por", "Colocar oferta"], ["minhas", "Minhas ofertas"]], aba, func(a): aba = a; sel = -1; qtd = 1; f1 = "")
	if aba == "por": _oferta(); return
	if aba == "minhas":
		var M: Array = Rede.ofertas.filter(func(o): return o.minha); if M.is_empty(): vazio("Você não tem ofertas abertas aqui."); return
		var v = _lista(); for o in M: var q = _linha(v, "%s: %d × %s" % ["Vendendo" if o.v else "Querendo comprar", o.n, Dados.nome(o.item)], "%s réis cada" % Dados.dinheiro(o.preco)); q.add_child(Estilo.Casa.new(Rede._int(o.item), 46)); q.add_child(Estilo.bot("Retirar", func(): Rede.manda(["feira", "tira", o.id]), false, 15))
		return
	var venda: bool = aba == "comprar"; abas(GRUPOS_F, filtro, func(a): filtro = a; sel = -1); var h0 = Estilo.h(8); cx.add_child(h0); var c := campo("Buscar pelo nome", f1, 260, func(t): f1 = t); c.text_submitted.connect(func(_t): refaz()); h0.add_child(c); h0.add_child(Estilo.bot("Buscar", func(): refaz(), false, 16))
	for t in range(0, 9): h0.add_child(Estilo.bot("Todos" if t == 0 else Dados.NIVEIS[t], func(): niv_f = t; refaz(), niv_f == t, 14))
	var L: Array = Rede.ofertas.filter(func(o): return o.v == venda and not o.minha and (filtro == "tudo" or _cat(o.item) == filtro) and (niv_f == 0 or int(o.item.t) == niv_f) and (f1 == "" or Dados.nome(o.item).to_lower().contains(f1.to_lower()))); L.sort_custom(func(a, b): return a.preco < b.preco if venda else a.preco > b.preco)
	if L.is_empty(): vazio("Nada aqui por enquanto. Você pode deixar um pedido de compra em Colocar oferta." if venda else "Ninguém está procurando nada disso agora."); return
	var h = Estilo.h(12); cx.add_child(h); var v = Estilo.v(5); _rol = Estilo.rola(v, Vector2(560, 300)); h.add_child(_rol)
	for k in mini(80, L.size()):
		var o: Dictionary = L[k]; var q = _linha(v, "%s  × %d" % [Dados.nome(o.item), o.n], "%s réis cada · %s" % [Dados.dinheiro(o.preco), o.nome], Dados.COR_NIVEL[int(o.item.t)].lightened(0.3)); var it = Rede._int(o.item); it.n = 1; q.add_child(Estilo.Casa.new(it, 46)); q.add_child(Estilo.bot("Ver", func(): sel = o.id; qtd = 1; refaz(), sel == o.id, 15))
	var d = Estilo.v(8); d.custom_minimum_size.x = 300; h.add_child(d); var s = null; for o in L: if o.id == sel: s = o
	if s == null: d.add_child(Estilo.texto("Escolha uma oferta para ver os detalhes.", 300, 16, Estilo.FRACO)); return
	var i: Dictionary = Rede._int(s.item); d.add_child(ficha(i, 300)); var tenho: int = 999 if venda else Rede.conta_item(i); var b = Estilo.h(5); d.add_child(b); for q in [1, 10, 50, 999]: b.add_child(Estilo.bot("Tudo" if q == 999 else str(q), func(): qtd = q; refaz(), qtd == q, 15))
	var n := mini(mini(qtd, s.n), tenho); if n <= 0: d.add_child(Estilo.rot("Você não tem este item", 16, Color("ff8a6a"))); return
	d.add_child(Estilo.bot("%s %d por %s" % ["Comprar" if venda else "Entregar", n, Dados.dinheiro(n * s.preco)], func():
		if venda and Jogo.reis < n * s.preco: Jogo.aviso.emit("Réis insuficientes", Color("ff8a6a")); Som.toca("erro"); return
		var x := i.duplicate(); x.n = n
		if venda: Jogo.reis -= n * s.preco; Rede.manda(["feira", "compra", s.id, n, s.preco])
		else: Rede.tira_item(x); Rede.manda(["feira", "entrega", s.id, n, x])
		Som.toca("moeda"); Jogo.mudou.emit(); Jogo.salvar(), true))
var niv_f := 0
var pedido := false
func _oferta() -> void:
	abas([["v", "Vender da mochila"], ["p", "Pedir para comprar"]], "p" if pedido else "v", func(a): pedido = a == "p"; sel = -1); cx.add_child(Estilo.rot("Pedindo: escolha o que quer e quanto paga" if pedido else "Vendendo: escolha um item da mochila e o preço de cada um", 16, Estilo.FRACO)); var h = Estilo.h(14); cx.add_child(h); var L: Array = Jogo.mochila.filter(func(i): return i.id != "carga")
	if pedido:
		L = []; niveis(); for k in Dados.MAT: if Dados.MAT[k][1][nivel] != "" and k != "carga": L.append({"id": k, "t": nivel, "n": 1, "e": 0, "q": 0})
		for l in Dados.ARMAS: L.append({"id": l + "_a", "t": nivel, "n": 1, "e": 0, "q": 0})
		for p in Dados.PARTES: for m in Dados.TIPOS_ARM: L.append({"id": "%s_%s" % [p, m], "t": nivel, "n": 1, "e": 0, "q": 0})
	if pedido: cx.move_child(h, cx.get_child_count() - 1)
	grade(L, 6, 64, 300, func(k): sel = k; qtd = 1; f3 = str(Jogo.preco(L[k], true)); refaz(), func(_k): pass, 24, sel); h.add_child(_rol); var v = Estilo.v(8); v.custom_minimum_size.x = 330; h.add_child(v); if sel < 0 or sel >= L.size(): v.add_child(Estilo.texto("O item (ou o dinheiro do pedido) fica guardado na feira até alguém fechar negócio ou você retirar a oferta.", 320, 16, Estilo.FRACO)); return
	var i: Dictionary = L[sel]; v.add_child(ficha(i, 320)); v.add_child(Estilo.rot("Preço de cada um", 15, Estilo.FRACO)); v.add_child(campo("Preço", f3, 200, func(t): f3 = t, 9)); var b = Estilo.h(5); v.add_child(b); for q in [1, 10, 50, 999]: if q < 999 or not pedido: b.add_child(Estilo.bot("Tudo" if q == 999 else str(q), func(): qtd = q; refaz(), qtd == q, 15))
	v.add_child(Estilo.bot("Colocar na feira", func():
		var p := int(f3); var x := Rede._int(i); x.n = qtd if pedido else mini(qtd, int(i.n)); if p <= 0: Jogo.aviso.emit("Diga o preço", Color("ff8a6a")); return
		if pedido and Jogo.reis < p * x.n: Jogo.aviso.emit("Réis insuficientes", Color("ff8a6a")); Som.toca("erro"); return
		if pedido: Jogo.reis -= p * x.n
		else: Rede.tira_item(x)
		Rede.manda(["feira", "pede" if pedido else "vende", x, p]); sel = -1; Som.toca("moeda"); Jogo.mudou.emit(); Jogo.salvar(), true))

# ----------------------------------------------------------------- troca direta
func _troca() -> void:
	var T := Rede.troca; if T.is_empty(): vazio("A troca acabou."); return
	topo("Troca com " + T.nome, "Os dois precisam confirmar. Se alguém mudar algo, a confirmação cai."); var h = Estilo.h(14); cx.add_child(h)
	for q in [["Você dá", T.meus, T.meu_reis, T.meu_ok, true], ["Você recebe", T.seus, T.seu_reis, T.seu_ok, false]]:
		var p = Estilo.painel("painel_claro", 18, 10); h.add_child(p); var v = Estilo.v(6); v.custom_minimum_size = Vector2(290, 0); p.add_child(v); v.add_child(Estilo.rot(q[0] + ("  ✓" if q[3] else ""), 18, Color("a8f08a") if q[3] else Estilo.OURO)); var g = GridContainer.new(); g.columns = 4; v.add_child(g)
		for k in 8: var i = Rede._int(q[1][k]) if k < q[1].size() else null; var c = Estilo.Casa.new(i, 64); g.add_child(c); if q[4] and i: c.toque.connect(func(): var L: Array = T.meus.duplicate(); L.remove_at(k); Rede.manda(["troca", "poe", L, T.meu_reis]))
		if q[4]:
			var c := campo("Réis", str(T.meu_reis) if T.meu_reis > 0 else "", 160, func(t): _reis_troca(t, T.meus), 9); v.add_child(c)
		else: v.add_child(Estilo.rot("%s réis" % Dados.dinheiro(T.seu_reis), 18, Color("ffd76a")))
	cx.add_child(Estilo.rot("Toque em um item da mochila para oferecer", 15, Estilo.FRACO)); var L: Array = Jogo.mochila.filter(func(i): return i.id != "carga"); grade(L, 9, 58, 190, func(k): _oferece(L[k]), func(_k): pass, 18); cx.add_child(_rol)
	var b = Estilo.h(10); cx.add_child(b); b.add_child(Estilo.bot("Confirmar", func(): _confirma(), true)); b.add_child(Estilo.bot("Cancelar", func(): Rede.manda(["troca", "sai"]); H.fechar()))
func _reis_troca(t: String, itens: Array) -> void: Rede.manda(["troca", "poe", itens, mini(int(t), int(Jogo.reis))])
func _oferece(i: Dictionary) -> void:
	var L: Array = Rede.troca.meus.duplicate(); var x := Rede._int(i); var ja := 0; for y in L: if y.id == x.id and y.t == x.t and y.e == x.e and y.q == x.q: ja += int(y.n)
	if L.size() >= 8 or ja + x.n > Rede.conta_item(x): return
	L.append(x); Rede.manda(["troca", "poe", L, Rede.troca.meu_reis])
func _confirma() -> void:
	var T := Rede.troca; if Jogo.reis < T.meu_reis: Jogo.aviso.emit("Réis insuficientes", Color("ff8a6a")); return
	if Jogo.mochila.size() - T.meus.size() + T.seus.size() > Jogo.vagas(): Jogo.aviso.emit("Sua mochila não tem espaço", Color("ff8a6a")); return
	Rede.manda(["troca", "ok"])
