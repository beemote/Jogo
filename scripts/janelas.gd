extends Control
## Todas as janelas: mochila, oficinas, mercado, banco, talentos, mapa, missões, habilidades, opções, morte.
var H
var P
var tipo = ""
var extra = null
var cx: VBoxContainer
var painel: PanelContainer
var sel = -1
var sel_eq = ""
var nivel = 1
var aba = "criar"
var receita_sel = ""
var qtd = 1
var filtro = "material"
var rolagem = 0.0
var _rol: ScrollContainer
var boneco: Boneco   # fica entre uma troca e outra, para a roupa mudar sem piscar

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; var f = ColorRect.new(); f.color = Color(0.02, 0.01, 0.03, 0.5); f.set_anchors_and_offsets_preset(PRESET_FULL_RECT); f.mouse_filter = MOUSE_FILTER_IGNORE; add_child(f)
	var c = CenterContainer.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); painel = Estilo.painel(); c.add_child(painel); nivel = int(Jogo.equip.arma.t) if Jogo.equip.has("arma") else 1
	if extra is String: aba = "refinar" if Dados.REFINA_EM.has(extra) else "criar"
	refaz(); painel.pivot_offset = painel.size / 2; painel.scale = Vector2.ONE * 0.94; painel.modulate.a = 0; var t = create_tween().set_parallel(); t.tween_property(painel, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT); t.tween_property(painel, "modulate:a", 1.0, 0.12)
func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and not tipo in ["morte", "fala"] and not painel.get_global_rect().has_point(e.global_position): H.fechar()
func _exit_tree() -> void: if boneco and not boneco.get_parent(): boneco.queue_free()
func refaz() -> void:
	if _rol and is_instance_valid(_rol): rolagem = _rol.scroll_vertical
	if boneco and boneco.get_parent(): boneco.get_parent().remove_child(boneco)
	for c in painel.get_children(): painel.remove_child(c); c.queue_free()
	cx = Estilo.v(10); painel.add_child(cx); _rol = null
	match tipo:
		"mochila": _mochila()
		"oficina": _oficina()
		"talentos": _talentos()
		"mapa": _mapa()
		"missoes": _missoes()
		"habilidades": _habilidades()
		"opcoes": _opcoes()
		"morte": _morte()
		"fala": _fala()
		"entrada": _entrada()
		"sitio": _sitio()
		"mortal": _mortal()
		_: _outra()
	if _rol: await get_tree().process_frame; if is_instance_valid(_rol): _rol.scroll_vertical = int(rolagem)
func _outra() -> void: pass
func topo(t: String, sub := "") -> HBoxContainer:
	var h = Estilo.h(12); cx.add_child(h); var v = Estilo.v(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); v.add_child(Estilo.rot(t, 27, Estilo.OURO, false, true)); if sub != "": v.add_child(Estilo.rot(sub, 15, Estilo.FRACO))
	var r = Estilo.h(5); r.add_child(Estilo.im(Estilo.tex("res://icones/reis.png"), 26)); r.add_child(Estilo.rot(Dados.dinheiro(Jogo.reis), 19, Color("ffd76a"))); h.add_child(r); var x = Estilo.bot("X", H.fechar); x.custom_minimum_size = Vector2(48, 46); h.add_child(x); return h
func abas(L: Array, atual: String, f: Callable) -> void:
	var h = Estilo.h(6); cx.add_child(h)
	for a in L: var b = Estilo.bot(a[1], func(): f.call(a[0]); rolagem = 0; refaz(), a[0] == atual, 17); h.add_child(b)
func grade(L: Array, col: int, tam: float, alt: float, f: Callable, dup: Callable, total := 0, marcado := -1) -> void:
	var g = GridContainer.new(); g.columns = col; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); _rol = Estilo.rola(g, Vector2(col * (tam + 6) + 12, alt))
	for k in maxi(total, L.size()):
		var c = Estilo.Casa.new(L[k] if k < L.size() else null, tam); c.sel = k == marcado; c.mouse_filter = MOUSE_FILTER_PASS; if k < L.size(): c.toque.connect(func(): f.call(k)); c.duplo.connect(func(): dup.call(k))
		g.add_child(c)
func ficha(i: Dictionary, larg := 300.0) -> VBoxContainer:
	var v = Estilo.v(5); v.custom_minimum_size.x = larg; var h = Estilo.h(10); h.add_child(Estilo.Casa.new(i, 74)); var n = Estilo.v(0); var l = Estilo.texto(Dados.nome(i), larg - 90, 19, Dados.COR_NIVEL[int(i.t)].lightened(0.3)); n.add_child(l); var tp = Dados.tipo(i.id)
	n.add_child(Estilo.rot("Mercadoria" if i.id == "carga" else "Nível %s%s" % [Dados.NIVEIS[int(i.t)], " · " + Dados.QUALIDADE[int(i.get("q", 0))] if not Dados.empilha(i.id) and tp != "montaria" else ""], 15, Estilo.FRACO)); h.add_child(n); v.add_child(h); var L = []
	var f = Jogo.forca_de(i)
	match tp:
		"arma":
			L = ["Força %d" % f, "Ataque %d" % Dados.ataque(f), "Uma mão" if not Jogo.duas_maos(i) else "Duas mãos (+8% de dano)"]; var a: Dictionary = Dados.ARMAS[Dados.linha(i.id)]; L.append("Q: %s ou %s" % [Dados.HAB[a.q[0]].n, Dados.HAB[a.q[1]].n]); L.append("W: %s ou %s" % [Dados.HAB[a.w[0]].n, Dados.HAB[a.w[1]].n]); L.append("E: %s" % Dados.HAB[a.e[Dados.var_de(i.id)]].n)
		"cabeca", "peito", "pes": var tt: Array = Dados.TIPOS_ARM[i.id.get_slice("_", 1)]; var p = 2 if tp == "peito" else 1; L = ["Força %d" % f, "Vida +%d" % (Dados.corpo(f) * p * tt[4]), "Defesa +%.1f%%" % (tt[3] * p * (0.75 + f / 1600.0) * 100), Dados.HAB[Dados.HAB_ARM[i.id]].n + ": " + Dados.HAB[Dados.HAB_ARM[i.id]].d]
		"mao2", "capa": L = ["Força %d" % f] + Dados.bonus_txt(i.id, int(i.t), f)
		"bolsa": L = ["+%d espaços na mochila" % (4 * int(i.t))]
		"kit": L = ["Coleta até o nível %s" % Dados.NIVEIS[mini(8, int(i.t) + 1)], "Trabalha mais rápido no mesmo nível"]
		"montaria": var m: Array = Dados.MONTARIAS[i.id]; L = ["Velocidade +%d%%" % ((m[2] - 1) * 100), "+%d espaços" % m[3] if m[3] > 0 else "Aperte G para montar"]
		"consumo":
			var c = Itens.COMIDAS.get(i.id); L = ["Recupera vida e energia por 12 segundos."] if i.id == "comida" else ([Itens.POCOES[i.id][1]] if c == null else ["Por 7 minutos, " + c[4] % roundi((c[2] + c[3] * int(i.t)) * 100) + ". Também recupera vida."])
		"material": L = ["Mercadoria de %s. Vale mais quanto mais longe for vendida. Não viaja de caravana." % Mundo.zonas[Dados.CIDADES.keys()[int(i.t) - 1]].nome] if i.id == "carga" else ["Refine nas oficinas da cidade." if Dados.REFINO.has(i.id) else {"essencia": "Usada para encantar e para armas raras.", "reliquia": "Forja armas e roupas de relíquia. Vem dos guardiões de masmorra, das fendas e da arena.", "peixe": "Vai em pratos da Taverna.", "colheita": "Alimenta os animais do sítio e vai em quase todo prato.", "criacao": "Vai em pratos da Taverna."}.get(i.id, "Material de criação.")]
	for x in L: v.add_child(Estilo.texto(x, larg, 15))
	var k = Dados.talento_de(i.id); if k != "" and Dados.PEDE[int(i.t)] > 0: v.add_child(Estilo.rot("Pede talento %d (você: %d)" % [Dados.PEDE[int(i.t)], Jogo.niv(k)], 15, Color("a8f08a") if Jogo.pode_usar(i) else Color("ff8a6a")))
	return v

const VAZIOS := {"cabeca": "cabeca_placa", "peito": "peito_placa", "pes": "pes_placa", "arma": "arma_espada_a", "mao2": "arma_escudo_a", "capa": "capa", "bolsa": "bolsa_1", "kit": "kit_1", "montaria": "cavalo", "comida": "comida_1", "pocao": "pocao_vida"}
func _mochila() -> void:
	topo("Mochila", "%d de %d espaços · toque duas vezes para usar ou guardar" % [Jogo.mochila.size(), Jogo.vagas()]); var h = Estilo.h(14); cx.add_child(h)
	if boneco == null: boneco = Boneco.new()
	h.add_child(boneco); boneco.veste(Jogo.visual, Jogo.equip); var e = Estilo.v(8); h.add_child(e); var ge = GridContainer.new(); ge.columns = 3; ge.add_theme_constant_override("h_separation", 8); ge.add_theme_constant_override("v_separation", 8); e.add_child(ge)
	for s in ["bolsa", "cabeca", "capa", "arma", "peito", "mao2", "comida", "pes", "pocao", "kit", "montaria"]:
		var c = Estilo.Casa.new(Jogo.equip.get(s), 68); c.vazio = Estilo.tex("res://icones/%s.png" % VAZIOS[s]); c.sel = sel_eq == s; c.toque.connect(func(): sel_eq = s if Jogo.equip.has(s) else ""; sel = -1; refaz()); c.duplo.connect(func(): Jogo.desequipar(s)); ge.add_child(c)
	var n = Jogo.numeros(); e.add_child(Estilo.rot("Força média %d" % n.forca, 17, Estilo.OURO)); e.add_child(Estilo.rot("Vida %d   Energia %d" % [n.vida, n.energia], 15)); e.add_child(Estilo.rot("Ataque %d   Defesa %d%%" % [n.ataque, n.defesa * 100], 15))
	grade(Jogo.mochila, 6, 62, 400, func(k): sel = k; sel_eq = ""; refaz(), func(k): sel = -1; Jogo.equipar(k), Jogo.vagas(), sel); h.add_child(_rol); var v = Estilo.v(8); v.custom_minimum_size.x = 270; h.add_child(v)
	if sel >= 0 and sel < Jogo.mochila.size():
		var i: Dictionary = Jogo.mochila[sel]; v.add_child(ficha(i, 270)); if Dados.tipo(i.id) != "material": v.add_child(Estilo.bot("Equipar", func(): var k = sel; sel = -1; Jogo.equipar(k), true))
		v.add_child(Estilo.bot("Jogar fora", func(): Jogo.mochila.remove_at(sel); sel = -1; Som.toca("item"); Jogo.mudou.emit()))
	elif sel_eq != "" and Jogo.equip.has(sel_eq): v.add_child(ficha(Jogo.equip[sel_eq], 270)); v.add_child(Estilo.bot("Guardar", func(): var s = sel_eq; sel_eq = ""; Jogo.desequipar(s)))
	else: v.add_child(Estilo.texto("Escolha um item para ver os detalhes.", 270, 16, Estilo.FRACO)); v.add_child(Estilo.bot("Organizar", func(): Jogo.mochila.sort_custom(func(a, b): return [Dados.tipo(a.id), a.id, -a.t] < [Dados.tipo(b.id), b.id, -b.t]); Jogo.mudou.emit()))

func niveis(minimo := 1) -> void:
	var h = Estilo.h(5); cx.add_child(h); h.add_child(Estilo.rot("Nível", 16, Estilo.FRACO)); nivel = maxi(nivel, minimo)
	for t in range(minimo, 9): var b = Estilo.bot(Dados.NIVEIS[t], func(): nivel = t; refaz(), t == nivel); b.custom_minimum_size = Vector2(56, 42); b.add_theme_color_override("font_color", Dados.COR_NIVEL[t].lightened(0.35)); h.add_child(b)
func _oficina() -> void:
	var of: String = extra; topo(Dados.OFICINAS[of][0], Dados.pessoa(Mundo.zona.id, of)[0] + " · " + Mundo.zona.nome)
	match of:
		"mercado": _mercado(); return
		"banco": _banco(); return
		"casa_torre": _encanto(); return
		"prefeitura": _contratos(); return
		"sitio": _sitio_nv(); return
		"arena": _arena(); return
	if Dados.REFINA_EM.has(of) and not Dados.criaveis(of).is_empty(): abas([["refinar", "Refinar"], ["criar", "Criar"]], aba, func(a): aba = a)
	if aba == "refinar" and Dados.REFINA_EM.has(of): _refinar(Dados.REFINA_EM[of])
	else: _criar(of)
func linha_mat(r: Dictionary, t: int, vezes := 1) -> HBoxContainer:
	var h = Estilo.h(8)
	for k in r: var v = Estilo.v(2); var c = Estilo.Casa.new({"id": k, "t": t, "n": 1}, 62); v.add_child(c); var q = Jogo.tem(k, t); v.add_child(Estilo.rot("%d/%d" % [q, r[k] * vezes], 15, Color("a8f08a") if q >= r[k] * vezes else Color("ff8a6a"), true)); h.add_child(v)
	return h
func _refinar(m: String) -> void:
	var out: String = Dados.REFINO[m]; niveis(2); cx.add_child(Estilo.texto("Dois de %s viram um refinado. Do nível III em diante entra também um refinado do nível anterior. Aqui em %s: %d%% de chance de economizar%s." % [Dados.MAT[m][0].to_lower(), Mundo.zona.nome, int(Jogo.devolve(m) * 100), " (especialidade da cidade)" if Dados.CIDADES[Jogo.cidade_aqui()].esp == m else ""], 620, 15, Estilo.FRACO))
	var h = Estilo.h(16); h.alignment = BoxContainer.ALIGNMENT_CENTER; cx.add_child(h); h.add_child(linha_mat({m: 2}, nivel)); if nivel > 2: h.add_child(linha_mat({out: 1}, nivel - 1))
	h.add_child(Estilo.rot("→", 40, Estilo.OURO)); var v = Estilo.v(2); v.add_child(Estilo.Casa.new({"id": out, "t": nivel, "n": 1}, 78)); h.add_child(v); v.add_child(Estilo.rot(Dados.MAT[out][1][nivel], 15, Dados.COR_NIVEL[nivel].lightened(0.3), true)); var b = Estilo.h(8); b.alignment = BoxContainer.ALIGNMENT_CENTER; cx.add_child(b); var mx = Jogo.tem(m, nivel) / 2; if nivel > 2: mx = mini(mx, Jogo.tem(out, nivel - 1))
	for q in [1, 10]: var x = Estilo.bot("Fazer %d" % q, func(): Jogo.refinar(m, nivel, q)); x.disabled = mx < 1; b.add_child(x)
	var x = Estilo.bot("Fazer tudo (%d)" % mx, func(): Jogo.refinar(m, nivel, 999), true); x.disabled = mx < 1; b.add_child(x); _foco(Jogo.custo_foco(nivel, "o_refino")); cx.add_child(Estilo.rot("Custo: %d réis cada · Refino nível %d" % [nivel, Jogo.niv("o_refino")], 15, Estilo.FRACO, true))
var grupo := ""
func grupos(L: Array) -> void:   ## fileira de ícones que filtra a lista
	if L.size() < 2: return
	var h = HFlowContainer.new(); h.custom_minimum_size.x = 700; cx.add_child(h)
	for g in L:
		var c = Estilo.Casa.new({"id": g + "_a" if Dados.ARMAS.has(g) else ("peito_" + g if Dados.TIPOS_ARM.has(g) else g), "t": 1, "n": 1}, 48); c.sel = g == grupo; c.tooltip_text = Dados.ARMAS[g].n[0] if Dados.ARMAS.has(g) else ""; c.toque.connect(func(): grupo = g; sel = -1; receita_sel = ""; rolagem = 0; refaz()); h.add_child(c)
func _criar(of: String) -> void:
	var L = Dados.criaveis(of); var G = []
	for id in L:
		var g = Dados.grupo_de(id)
		if g == "outros": g = L.filter(func(x): return Dados.grupo_de(x) == "outros")[0]
		if not G.has(g): G.append(g)
	if of != "bancada" and G.size() > 1:
		if not G.has(grupo): grupo = G[0]
		grupos(G); L = L.filter(func(x): return Dados.grupo_de(x) == grupo or (Dados.grupo_de(x) == "outros" and not Dados.ARMAS.has(grupo) and not Dados.TIPOS_ARM.has(grupo)))
	var mont = of == "estabulo"; var banc = of == "bancada"
	if banc: nivel = 1; cx.add_child(Estilo.texto("Aqui se faz o básico, com material bruto. Na cidade há oficinas melhores.", 620, 15, Estilo.FRACO))
	elif not mont: niveis()
	if receita_sel == "" or not L.has(receita_sel): receita_sel = L[0]; var mi = Dados.MISSOES[Jogo.missao] if Jogo.missao < Dados.MISSOES.size() else {}; if banc and mi.has("faz"): receita_sel = {"arma": Jogo.primeira + "_a", "peito": "peito_couro", "pes": "pes_couro"}.get(mi.faz, mi.faz)
	var h = Estilo.h(16); cx.add_child(h); var its = []; for id in L: its.append({"id": id, "t": Dados.MONTARIAS[id][1] if mont else maxi(nivel, Dados.nivel_min(id)), "n": 1})
	grade(its, 4, 76, 380, func(k): receita_sel = L[k]; refaz(), func(_k): pass, 0, L.find(receita_sel)); h.add_child(_rol); var v = Estilo.v(8); h.add_child(v); var t: int = Dados.MONTARIAS[receita_sel][1] if mont else maxi(nivel, Dados.nivel_min(receita_sel)); var i = {"id": receita_sel, "t": t, "e": 0, "q": 0, "n": 1}; v.add_child(ficha(i, 360)); v.add_child(linha_mat(Dados.receita(receita_sel, t), t)); var falta = Jogo.pode_criar(receita_sel, t)
	var b = Estilo.bot(("Criar  (%d réis)" % Dados.taxa(t) if t > 1 else "Criar") if falta == "" else falta, func(): var r = Jogo.criar(receita_sel, t); if not r.is_empty(): H.avisa("Criado: %s · %s" % [Dados.nome(r), Dados.QUALIDADE[r.q]], Color("ffe08a")); Jogo.ganhou.emit(r, r.n), true); b.disabled = falta != ""; v.add_child(b)
	if not mont and not banc: _foco(Jogo.custo_foco(t, Jogo.pede_oficio(receita_sel), true))
	if mont: var pr = int(Dados.valor(i)); var c = Estilo.bot("Comprar pronto por %s" % Dados.dinheiro(pr), func(): if Jogo.reis >= pr and Jogo.por(receita_sel, t, 1) > 0: Jogo.reis -= pr; Som.toca("moeda"); Jogo.confere_missao(); Jogo.mudou.emit()); c.disabled = Jogo.reis < pr; v.add_child(c)
const CATS := [["vender", "Vender"], ["material", "Materiais"], ["arma", "Armas"], ["arm", "Armaduras"], ["resto", "Outros"], ["carga", "Comércio"]]
func _mercado() -> void:
	if P.on and not Rede.coop: cx.add_child(Estilo.bot("Abrir a feira: comprar e vender com outros jogadores", func(): H.janela("feira"), true, 17))
	if filtro == "material" and aba == "criar": filtro = "vender"; aba = "m"
	abas(CATS, filtro, func(a): filtro = a; sel = -1; qtd = 1); var L = []
	if filtro == "carga": _comercio(); return
	if filtro != "vender": niveis()
	if filtro == "arma": if not Dados.ARMAS.has(grupo): grupo = Jogo.primeira
	if filtro == "arm": if not Dados.TIPOS_ARM.has(grupo): grupo = "couro"
	if filtro == "arma": grupos(Dados.ARMAS.keys())
	if filtro == "arm": grupos(Dados.TIPOS_ARM.keys())
	match filtro:
		"vender": L = Jogo.mochila
		"material": for k in Dados.MAT: if Dados.MAT[k][1][nivel] != "" and not k in ["reliquia", "carga"] and not (nivel == 1 and (k == "minerio" or Dados.REFINO.values().has(k))): L.append({"id": k, "t": nivel, "n": 1, "e": 0, "q": 0})
		"arma": for e in 3: for v in 8: var id = "%s_%s" % [grupo, Itens.FORMAS[v]]; if nivel >= Dados.nivel_min(id): L.append({"id": id, "t": nivel, "e": e, "q": 1, "n": 1})
		"arm": for e in 2: for p in Dados.PARTES: for id in Dados.conjunto(p, grupo): if nivel >= Dados.nivel_min(id): L.append({"id": id, "t": nivel, "e": e, "q": 1, "n": 1})
		_: for k in Itens.MAO2.keys() + ["capa", "capa_" + Jogo.cidade_aqui(), "bolsa", "kit", "comida"] + Itens.COMIDAS.keys() + Itens.POCOES.keys(): if nivel >= Dados.nivel_min(k): L.append({"id": k, "t": nivel, "e": 0, "q": 0, "n": 1})
	var h = Estilo.h(16); cx.add_child(h); grade(L, 6, 66, 330, func(k): sel = k; qtd = 1; refaz(), func(_k): pass, 24, sel); h.add_child(_rol); var v = Estilo.v(8); v.custom_minimum_size.x = 320; h.add_child(v)
	if sel < 0 or sel >= L.size(): v.add_child(Estilo.texto("Os preços mudam: cada venda baixa um pouco o preço e cada compra sobe. Com os dias eles voltam ao normal.", 320, 16, Estilo.FRACO)); return
	var i: Dictionary = L[sel]; var venda = filtro == "vender"; v.add_child(ficha(i, 320)); var p = Jogo.preco(i, not venda); var f: float = Jogo.mercado.get(Jogo.chave(i), 1.0); v.add_child(Estilo.rot("%s réis cada  %s" % [Dados.dinheiro(p), "▲ em alta" if f > 1.08 else ("▼ em baixa" if f < 0.92 else "")], 18, Color("ffd76a")))
	if Dados.empilha(i.id):
		var b = Estilo.h(5); v.add_child(b)
		for q in [1, 10, 50, 999]:
			if q < 999 or venda: b.add_child(Estilo.bot("Tudo" if q == 999 else str(q), func(): qtd = q; refaz(), qtd == q))
	var q = mini(qtd, int(i.n)) if venda else qtd; v.add_child(Estilo.bot("%s %d por %s" % ["Vender" if venda else "Comprar", q, Dados.dinheiro(p * q)], func(): Jogo.vender(sel, q) if venda else Jogo.comprar(i, q); if venda and sel >= Jogo.mochila.size(): sel = -1, true))
func _comercio() -> void:   ## compra a mercadoria daqui e mostra quanto ela vale nas outras cidades
	var cid = Jogo.cidade_aqui(); var t: int = Dados.CIDADES.keys().find(cid) + 1; var i = {"id": "carga", "t": t, "e": 0, "q": 0, "n": 1}; var h = Estilo.h(18); cx.add_child(h); var v = Estilo.v(8); v.custom_minimum_size.x = 330; h.add_child(v); v.add_child(ficha(i, 330)); var p = Jogo.preco(i, true); v.add_child(Estilo.rot("%s réis cada" % Dados.dinheiro(p), 20, Color("ffd76a")))
	for q in [1, 5, 10]: var b = Estilo.bot("Comprar %d por %s" % [q, Dados.dinheiro(p * q)], func(): Jogo.comprar(i, q), true); b.disabled = Jogo.reis < p * q; v.add_child(b)
	v.add_child(Estilo.texto("Cada mercadoria ocupa um espaço da mochila. Quem cai em terra mortal perde a carga.", 330, 15, Estilo.FRACO)); var w = Estilo.v(5); h.add_child(w); w.add_child(Estilo.rot("Quanto pagam por ela", 19, Estilo.OURO, false, true)); var L = Dados.CIDADES.keys().filter(func(c): return c != cid)
	var vende = func(c): return int(Dados.valor(i) * Jogo.mercado.get("%s|carga|%d|0|0" % [c, t], 1.0) * Jogo.fator_cidade(i, c) * 0.72)
	L.sort_custom(func(a, b): return vende.call(a) > vende.call(b))
	for c in L: var l = Estilo.h(10); w.add_child(l); var n = Estilo.rot(Mundo.zonas[c].nome, 17); n.custom_minimum_size.x = 190; l.add_child(n); var d = Estilo.rot("%d mapas" % (Mundo.caminho_zonas(cid, c).size() - 1), 15, Estilo.FRACO); d.custom_minimum_size.x = 80; l.add_child(d); l.add_child(Estilo.rot(Dados.dinheiro(vende.call(c)) + " réis", 17, Color("a8f08a") if vende.call(c) > p else Color("ff8a6a")))
	w.add_child(Estilo.texto("Venda na aba Vender do mercado de lá. Muita venda seguida derruba o preço.", 340, 15, Estilo.FRACO))
func _banco() -> void:
	cx.add_child(Estilo.rot("Toque duas vezes para guardar ou retirar. O que está no banco nunca se perde.", 15, Estilo.FRACO)); var h = Estilo.h(18); cx.add_child(h)
	for lado in 2:
		var v = Estilo.v(6); h.add_child(v); var de: Array = Jogo.mochila if lado == 0 else Jogo.banco; v.add_child(Estilo.rot("Mochila  %d/%d" % [Jogo.mochila.size(), Jogo.vagas()] if lado == 0 else "Banco  %d/96" % Jogo.banco.size(), 18, Estilo.OURO))
		var passa = _passa.bind(lado)
		grade(de, 6, 64, 400, func(_k): pass, passa, Jogo.vagas() if lado == 0 else 96); v.add_child(_rol)
		if lado == 0: v.add_child(Estilo.bot("Guardar todos os materiais", _guarda_mats))
func _passa(k: int, lado: int) -> void:
	var de: Array = Jogo.mochila if lado == 0 else Jogo.banco
	if k >= de.size(): return
	var i: Dictionary = de[k]; var n = Jogo.por(i.id, int(i.t), int(i.n), int(i.e), int(i.q), Jogo.banco if lado == 0 else null); i.n = int(i.n) - n
	if i.n <= 0: de.remove_at(k)
	Som.toca("item"); Jogo.mudou.emit()
func _guarda_mats() -> void:
	for k in range(Jogo.mochila.size() - 1, -1, -1):
		var i: Dictionary = Jogo.mochila[k]
		if Dados.tipo(i.id) == "material":
			i.n = int(i.n) - Jogo.por(i.id, int(i.t), int(i.n), 0, 0, Jogo.banco)
			if i.n <= 0: Jogo.mochila.remove_at(k)
	Som.toca("item"); Jogo.mudou.emit()
func _encanto() -> void:
	cx.add_child(Estilo.texto("Essências dão magia ao equipamento (até 4 vezes): +34 de força por encanto. Elas caem de líderes, chefes e baús. A essência precisa ser do mesmo nível do item.", 700, 15, Estilo.FRACO)); var L = Jogo.equip.values().filter(func(i): return Dados.talento_de(i.id) != "" or Dados.tipo(i.id) == "capa") + Jogo.mochila.filter(func(i): return Dados.talento_de(i.id) != "" or Dados.tipo(i.id) == "capa"); var h = Estilo.h(16); cx.add_child(h); grade(L, 5, 70, 330, func(k): sel = k; refaz(), func(_k): pass, 20, sel); h.add_child(_rol); var v = Estilo.v(8); v.custom_minimum_size.x = 320; h.add_child(v)
	if sel < 0 or sel >= L.size(): v.add_child(Estilo.texto("Escolha um equipamento.", 320, 16, Estilo.FRACO)); return
	var i: Dictionary = L[sel]; v.add_child(ficha(i, 320)); var c: int = Jogo.ENC[mini(int(i.e), 4)]
	if i.e >= 4: v.add_child(Estilo.rot("Encanto no máximo", 17, Color("8affc8")))
	else: v.add_child(linha_mat({"essencia": c}, int(i.t))); var b = Estilo.bot("Encantar para +%d" % (i.e + 1), func(): if Jogo.encantar(i): H.avisa("Encanto feito!", Color("8affc8")), true); b.disabled = Jogo.tem("essencia", int(i.t)) < c; v.add_child(b)
func _contratos() -> void:
	cx.add_child(Estilo.texto("A cidade paga por trabalho feito. Quando terminar os três, há outros.", 640, 15, Estilo.FRACO)); var rn: int = Jogo.nivel_renome(); var pt: int = int(Jogo.renome.get(Jogo.cidade_aqui(), 0)); var hr = Estilo.h(12); cx.add_child(hr); hr.add_child(Estilo.rot("Renome %d" % rn, 18, Color("b8e8ff"))); var br = Estilo.barra("b_xp", 200, 14); br.poe(clampf(float(pt - rn * rn * 10) / float((2 * rn + 1) * 10), 0, 1), "%d / %d" % [pt, (rn + 1) * (rn + 1) * 10] if rn < 10 else "máximo"); hr.add_child(br); hr.add_child(Estilo.rot("Oficinas devolvem +%d%% de material, carga vale +%d%%" % [rn, rn * 2], 15, Estilo.FRACO))
	for k in Jogo.contratos.size():
		var c: Dictionary = Jogo.contratos[k]; var p = Estilo.painel("painel_claro", 18, 12); cx.add_child(p); var h = Estilo.h(12); p.add_child(h); var v = Estilo.v(3); v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); v.add_child(Estilo.rot(c.n, 19, Estilo.OURO)); v.add_child(Estilo.rot(("Derrote %d criaturas de nível %s ou mais" if c.t == "matar" else "Colete %d de nível %s ou mais") % [c.q, Dados.NIVEIS[int(c.niv)]], 15)); var b = Estilo.barra("b_xp", 380, 14); b.poe(float(c.feito) / c.q, "%d / %d" % [c.feito, c.q]); v.add_child(b)
		var x = Estilo.bot("Recebido" if c.pago else "%s réis" % Dados.dinheiro(c.r), func(): Jogo.receber(k), true); x.disabled = c.pago or c.feito < c.q; h.add_child(x)

func _tempo(s: float) -> String: return "%d min %02d s" % [int(s / 60), int(s) % 60]
func _entrada() -> void:
	var e: Dictionary = extra; var t: int = int(e.t); var tr: bool = e.tipo in ["trono", "vendaval"]; var fe: bool = e.tipo == "fenda"; topo(e.nome, ("O último lugar" if tr else ("Fenda · " if fe else "Masmorra · ") + Dados.REGIOES[int(e.reg)]) + " · Nível " + Dados.NIVEIS[t]); var f: int = Jogo.numeros().forca
	cx.add_child(Estilo.texto("O ferro range lá embaixo. Quem senta no trono não dorme há cem anos." if e.tipo == "trono" else "Um redemoinho parado no ar. Do outro lado, alguém chora ou canta." if tr else "Um rasgo no chão cheio de saqueadores. Eles lutam como você: armas, magias e poucos escrúpulos. Paga mais que uma masmorra." if fe else "Salas cheias de criaturas e, no fundo, um guardião com um tesouro. As salas mudam a cada visita.", 600, 17)); cx.add_child(Estilo.rot("Força recomendada %d   ·   A sua: %d" % [100 * t + (60 if tr else 20), f], 17, Color("a8f08a") if f >= 100 * t else Color("ff8a6a")))
	cx.add_child(Estilo.texto(["", "Quem cai aqui não perde nada.", "Quem cai aqui não perde nada.", "Quem cai aqui perde 10% dos réis.", "Quem cai aqui perde 10% dos réis.", "Quem cai aqui deixa a mochila na porta.", "Quem cai aqui deixa a mochila na porta."][mini(t, 6)], 600, 15, Dados.PERIGO[t][1]))
	var h = Estilo.h(8); cx.add_child(h); for q in [["reliquia", 4 if fe else 2], ["essencia", 4], ["barra", 5]]: h.add_child(Estilo.Casa.new({"id": q[0], "t": t, "n": q[1]}, 62))
	var CH = Jogo.NOS if e.tipo == "vendaval" else ["sapo", "rainha_raiz", "golem_brasa", "golem_gelo"]; var fal: int = CH.filter(func(x): return not Jogo.chefes.has(x)).size(); var pode: bool = not tr or fal == 0 or Jogo.missao >= (Dados.MISSOES.size() if e.tipo == "vendaval" else P.FIM1) - 1; if not pode: cx.add_child(Estilo.rot("A porta só abre para quem derrubou os %s. Faltam %d." % ["oito guardiões do continente" if e.tipo == "vendaval" else "quatro chefes da serra", fal], 16, Color("ff8a6a")))
	var b = Estilo.bot("Entrar", func(): H.fechar(); P.entrar(e), true, 21); b.disabled = not pode; cx.add_child(b)
func _arena() -> void:
	cx.add_child(Estilo.texto("Vinte rivais, um de cada vez. A primeira vitória sobre cada um paga em dobro e toda vitória dá uma relíquia. Quem perde não perde nada.", 760, 16, Estilo.FRACO)); var g = GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); _rol = Estilo.rola(g, Vector2(800, 380)); cx.add_child(_rol)
	for k in Dados.RIVAIS.size():
		var r: Array = Dados.RIVAIS[k]; var p = Estilo.painel("painel_claro", 18, 8); p.custom_minimum_size = Vector2(388, 70); p.modulate = Color.WHITE if k <= Jogo.arena else Color(0.55, 0.52, 0.56); g.add_child(p); var h = Estilo.h(10); p.add_child(h); h.add_child(Estilo.im(Dados.icone({"id": r[1], "t": r[3]}), 50)); var v = Estilo.v(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); v.add_child(Estilo.rot(r[0] if k <= Jogo.arena else "?", 18, Estilo.OURO)); v.add_child(Estilo.rot("Nível %s%s" % [Dados.NIVEIS[r[3]], " · %d juntos" % r[4] if r[4] > 1 else ""], 14, Estilo.FRACO))
		if k <= Jogo.arena: h.add_child(Estilo.bot("Desafiar" if k == Jogo.arena else "De novo", func(): H.fechar(); P.duelo(k), k == Jogo.arena, 16))
	cx.add_child(Estilo.bot("Treino: rival sorteado do seu nível", func(): H.fechar(); P.duelo(randi() % Dados.RIVAIS.size(), true)))
func _sitio_nv() -> void:
	var nv: int = Jogo.sitio.nv; cx.add_child(Estilo.texto(["Terra boa, cercada, pertinho do portão. É sua por 600 réis, com casa, 4 canteiros e um curral.", "As plantas crescem e os animais produzem até com o jogo fechado.", "Seu sítio já dá gosto de ver.", "Não há sítio maior em Porto Ipê."][nv], 640, 17))
	for k in range(1, 4): var s: Array = Dados.SITIO[k]; cx.add_child(Estilo.rot("%s  Sítio %s: %d canteiros · %d %s · %s" % ["✓" if k <= nv else "–", Dados.NIVEIS[k], s[1], s[2], "curral" if s[2] == 1 else "currais", ["sem ajudantes", "1 ajudante"][s[3]] if s[3] < 2 else "%d ajudantes" % s[3]], 17, Color("a8f08a") if k <= nv else Estilo.TEXTO))
	if nv < 3: var b = Estilo.bot(("Comprar por %s réis" if nv == 0 else "Ampliar por %s réis") % Dados.dinheiro(Dados.SITIO[nv + 1][0]), func(): Jogo.sitio_sobe(), true, 20); b.disabled = Jogo.reis < Dados.SITIO[nv + 1][0]; cx.add_child(b)
	if nv > 0 and Dados.SITIO[nv][3] > 0: _ajudantes()
func _ajudantes() -> void:
	cx.add_child(Estilo.rot("Ajudantes", 20, Estilo.OURO, false, true)); cx.add_child(Estilo.texto("Trazem 5 de material nível %s a cada 10 minutos, por até 8 horas." % Dados.NIVEIS[int(Jogo.sitio.nv) + 1], 640, 15, Estilo.FRACO))
	for k in Jogo.sitio.ajuda.size():
		var a: Dictionary = Jogo.sitio.ajuda[k]; var h = Estilo.h(6); cx.add_child(h); for m in Dados.REFINO: h.add_child(Estilo.bot(Dados.MAT[m][0], func(): Jogo.ajuda_manda(k, m), a.m == m, 15))
		var n = Jogo.ajuda_n(k); var b = Estilo.bot("Pegar %d" % n, func(): Jogo.ajuda_pega(k), true, 15); b.disabled = n == 0; h.add_child(b)
func _sitio() -> void:
	var k: int = extra[1]
	match extra[0]:
		"casa": topo("Casa do sítio", Jogo.nome); _sitio_nv()
		"lote":
			var l: Dictionary = Jogo.sitio.lotes[k]; topo("Canteiro %d" % (k + 1), "Lavrador nível %d" % Jogo.niv("c_sitio"))
			if l.t > 0: var s = Jogo.falta(l, Dados.T_PLANTA[int(l.t)]); cx.add_child(Estilo.rot("%s: %s" % [Dados.MAT.colheita[1][int(l.t)], "pronto para colher" if s <= 0 else "falta " + _tempo(s)], 20)); var x = Estilo.bot("Colher", func(): if Jogo.colher(k) > 0: H.fechar(), true); x.disabled = s > 0; cx.add_child(x); return
			for t in range(2, 9): _opcao({"id": "colheita", "t": t}, Dados.MAT.colheita[1][t], Dados.T_PLANTA[t], Jogo.semente(t), Jogo.pede_lavra(t), func(): if Jogo.plantar(k, t): H.fechar())
		"curral":
			var c: Dictionary = Jogo.sitio.currais[k]; topo("Curral %d" % (k + 1), "Lavrador nível %d" % Jogo.niv("c_sitio"))
			if c.a == "":
				for t in range(2, 9): _opcao({"id": "criacao", "t": t}, Dados.CRIAR[t], Dados.T_CRIAR[t], Jogo.preco_cria("", t), Jogo.pede_lavra(t), func(): if Jogo.comprar_cria(k, "bicho", t): refaz())
				_opcao({"id": "cavalo", "t": 3}, "Potro, que vira cavalo de sela", Dados.T_POTRO, Jogo.preco_cria("potro", 2), 0, func(): if Jogo.comprar_cria(k, "potro", 2): refaz()); return
			var nm: String = "Potro" if c.a == "potro" else Dados.CRIAR[int(c.t)]; var s = Jogo.falta(c, Jogo.dur_curral(c)) if c.come else 0.0; cx.add_child(Estilo.rot("%s: %s" % [nm, ("pronto" if s <= 0 else "falta " + _tempo(s)) if c.come else "com fome"], 20)); var q = 6 if c.a == "potro" else 2
			if not c.come:
				cx.add_child(linha_mat({"colheita": q}, int(c.t))); cx.add_child(Estilo.bot("Alimentar", func(): if Jogo.alimentar(k): H.fechar(), true))
			else:
				var x = Estilo.bot("Recolher", func(): if Jogo.recolher(k): H.fechar(), true); x.disabled = s > 0; cx.add_child(x)
			cx.add_child(Estilo.bot("Soltar os animais", func(): Jogo.soltar_cria(k)))
func _opcao(i: Dictionary, n: String, tempo: float, preco: int, pede: int, f: Callable) -> void:
	var p = Estilo.painel("painel_claro", 18, 8); cx.add_child(p); var h = Estilo.h(12); p.add_child(h); h.add_child(Estilo.Casa.new(i, 54)); var v = Estilo.v(0); v.custom_minimum_size.x = 330; v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); v.add_child(Estilo.rot(n, 18, Dados.COR_NIVEL[int(i.t)].lightened(0.35))); v.add_child(Estilo.rot("%d min%s" % [int(tempo / 60), "  ·  pede Lavrador %d" % pede if pede > 0 else ""], 14, Estilo.FRACO)); var b = Estilo.bot("%s réis" % Dados.dinheiro(preco), f, true, 16); b.disabled = Jogo.reis < preco or Jogo.niv("c_sitio") < pede; h.add_child(b)

func _talentos() -> void:
	topo("Tabuleiro de talentos", "Você evolui no que faz. Arraste para andar e toque num ícone para ver."); var h = Estilo.h(14); cx.add_child(h); var t = load("res://scripts/tabuleiro.gd").new(); t.custom_minimum_size = Vector2(790, 490); h.add_child(t); var lado = Estilo.v(8); lado.custom_minimum_size.x = 280; h.add_child(lado)
	var k0 = Dados.linha(Jogo.equip.arma.id) if Jogo.equip.has("arma") else "c_madeira"; var mostra = func(k): _um_talento(lado, k, t)
	t.escolheu.connect(mostra); t.sel = k0; mostra.call(k0)
func _um_talento(v: Control, k: String, tb) -> void:
	for c in v.get_children(): v.remove_child(c); c.queue_free()
	var n = Jogo.niv(k); var a: Array = Jogo.talentos.get(k, [0, 0.0]); var g = ""; for x in Dados.TALENTOS: if Dados.TALENTOS[x].has(k): g = x
	var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.im(tb.icone(k, 0), 64)); var q = Estilo.v(0); h.add_child(q); q.add_child(Estilo.rot(Dados.TALENTOS[g][k], 22, Estilo.OURO, false, true)); q.add_child(Estilo.rot("Nível %d" % n, 17)); var b = Estilo.barra("b_xp", 276, 18); b.poe(a[1] / Dados.xp_para(n), "%d / %d" % [a[1], Dados.xp_para(n)]); v.add_child(b)
	v.add_child(Estilo.texto({"Combate": "Sobe quando você derrota criaturas usando este equipamento. Cada nível dá mais força a ele.", "Coleta": "Sobe quando você colhe. Cada nível deixa a coleta mais rápida e rende mais.", "Ofício": "Sobe quando você trabalha na oficina. Cada nível melhora a qualidade e economiza material."}[g], 276, 15, Estilo.FRACO))
	for t in range(3, 9): var pede = Dados.PEDE[t] if g == "Combate" else (maxi(0, Dados.PEDE[t] - 2) if g == "Coleta" else int(Dados.PEDE[t] * 0.8)); v.add_child(Estilo.rot("%s Nível %s  ·  talento %d" % ["✓" if n >= pede else "–", Dados.NIVEIS[t], pede], 16, Dados.COR_NIVEL[t].lightened(0.35) if n >= pede else Estilo.FRACO))
	var z = Estilo.h(8); v.add_child(z); z.add_child(Estilo.bot("+", func(): tb.muda_zoom(1.25))); z.add_child(Estilo.bot("−", func(): tb.muda_zoom(0.8)))
var _pg = 0
func _fala() -> void:
	var f: Array = Dados.FALAS[extra.q]; if f[0] != "": cx.add_child(Estilo.rot(f[0], 25, Estilo.OURO, false, true))
	var t = Estilo.texto(f[1][_pg], 620, 20); t.custom_minimum_size.y = 96; cx.add_child(t); var h = Estilo.h(10); h.alignment = BoxContainer.ALIGNMENT_END; cx.add_child(h); h.add_child(Estilo.rot("%d de %d" % [_pg + 1, f[1].size()], 14, Estilo.FRACO)); var fim = _pg >= f[1].size() - 1
	h.add_child(Estilo.bot("Entendi" if fim else "Continuar", _fala_segue, true, 19))
func _fala_segue() -> void:
	if _pg < Dados.FALAS[extra.q][1].size() - 1: _pg += 1; refaz(); return
	var c: Callable = extra.fim; H.fechar(); c.call()
func _mortal() -> void:
	cx.add_child(Estilo.rot("Terra mortal à frente", 30, Color("ff6a5a"), true, true)); cx.add_child(Estilo.texto("%s é nível %s. Nas terras mortais, quem cai deixa a mochila inteira no chão. %s" % [Mundo.zonas[extra.para].nome, Dados.NIVEIS[Mundo.zonas[extra.para].t], "Aqui qualquer pessoa de fora do seu grupo e da sua guilda pode atacar você. Quem é derrotado por outra pessoa também perde o que está vestindo. Só o banco é seguro." if P.on else "O que está vestido e o que está no banco ficam com você."], 560, 18))
	var h = Estilo.h(10); h.alignment = BoxContainer.ALIGNMENT_CENTER; cx.add_child(h); h.add_child(Estilo.bot("Ficar aqui", H.fechar, false, 19)); h.add_child(Estilo.bot("Entendi, vou entrar", func(): Jogo.avisou_mortal = true; H.fechar(); P.passa(extra), true, 19))
var escolhida := ""
func _mapa() -> void:
	if extra == "continente": aba = "continente"; extra = null
	topo(Mundo.zona.nome if aba != "continente" else "O continente", "Verde é seguro, amarelo é arriscado e vermelho é mortal"); abas([["criar", "Este lugar"], ["continente", "Continente (N)"]], aba, func(a): aba = a); var alto: bool = get_viewport_rect().size.y > 690; var c = Estilo.h(16); cx.add_child(c)
	if aba == "continente": _continente(c, alto); return
	var m = MapaG.new(); m.P = P; m.custom_minimum_size = Vector2(530, 530) if alto else Vector2(470, 470); c.add_child(m); var v = Estilo.v(8); v.custom_minimum_size.x = 260; c.add_child(v)
	var ch = P.grupos.filter(func(g): return g.has("chefe") and not g.has("inst")); if ch.size() > 0: v.add_child(Estilo.rot("Chefes", 19, Estilo.OURO, false, true))
	for g in ch: v.add_child(Estilo.rot("%s %s" % [g.chefe, "(volta em %d min)" % ceil(g.volta / 60) if g.volta > 0 else ""], 15))
	v.add_child(Estilo.rot("Caminhos", 19, Estilo.OURO, false, true)); for s in Mundo.LADOS: if Mundo.zona.viz.has(s): var z: Dictionary = Mundo.zonas[Mundo.zona.viz[s]]; v.add_child(Estilo.rot("%s: %s %s" % [{"N": "Norte", "S": "Sul", "L": "Leste", "O": "Oeste"}[s], z.nome, "" if z.tipo == "cidade" else Dados.NIVEIS[z.t]], 15, Dados.PERIGO[1 if z.tipo == "cidade" else z.t][1]))
	v.add_child(Estilo.texto("Nas terras mortais, quem cai deixa a mochila no chão. Triângulos são masmorras e os círculos nas bordas levam a outros mapas.", 260, 15, Estilo.FRACO)); v.add_child(Estilo.bot("Voltar à cidade (H)", func(): H.fechar(); P.voltar_cidade(), true))
func _continente(c: Control, alto: bool) -> void:
	var m = Continente.new(); m.P = P; m.sel = escolhida if escolhida != "" else Mundo.zona.id; m.custom_minimum_size = Vector2(740, 510) if alto else Vector2(660, 455); c.add_child(m); m.escolheu.connect(func(k): escolhida = k; refaz()); var z: Dictionary = Mundo.zonas[m.sel]; var v = Estilo.v(8); v.custom_minimum_size.x = 250; c.add_child(v)
	v.add_child(Estilo.texto(z.nome, 250, 22, Estilo.OURO)); v.add_child(Estilo.rot("Cidade" if z.tipo == "cidade" else "Nível %s · Terra %s" % [Dados.NIVEIS[z.t], Dados.PERIGO[z.t][0].to_lower()], 17, Dados.PERIGO[1 if z.tipo == "cidade" else z.t][1])); v.add_child(Estilo.rot(Dados.BIOMAS[z.bio], 15, Estilo.FRACO)); var q = Mundo.caminho_zonas(Mundo.zona.id, m.sel).size() - 1
	if z.tipo == "cidade": v.add_child(Estilo.texto(Dados.CIDADES[z.id].fala + " Refina melhor: " + Dados.MAT[Dados.CIDADES[z.id].esp][0].to_lower() + ". Vende: " + Dados.CIDADES[z.id].carga + ".", 250, 15)); var bk = Jogo.bancos.get(z.id, []).size(); if bk > 0: v.add_child(Estilo.rot("No cofre: %d itens" % bk, 15))
	if z.has("covil"): v.add_child(Estilo.texto("Covil de: " + z.covil[0], 250, 16, Color("ff9a5a")))
	v.add_child(Estilo.rot("Você está aqui" if q == 0 else ("Mapa vizinho" if q == 1 else "%d mapas de distância" % q), 15)); if Jogo.tumulo.get("zona", "") == z.id: v.add_child(Estilo.rot("Sua mochila caiu aqui", 15, Color("fff0a0")))
	if q > 0: v.add_child(Estilo.bot("Desmarcar rota" if Jogo.rumo == z.id else "Marcar rota", func(): Jogo.rumo = "" if Jogo.rumo == z.id else z.id; P._tg = 0; refaz(), true))
	if q > 0 and Jogo.visitadas.has(z.id) and Mundo.eh_cidade(): var pr = P.preco_viagem(z.id); var b = Estilo.bot("Ir de caravana (%s réis)" % Dados.dinheiro(pr), func(): H.fechar(); P.viagem_paga(z.id)); b.disabled = Jogo.reis < pr; v.add_child(b)
	v.add_child(Estilo.texto("Arraste para andar e use a roda ou os botões para aproximar.", 250, 14, Estilo.FRACO)); var zz = Estilo.h(8); v.add_child(zz); zz.add_child(Estilo.bot("+", func(): m.muda(1.3))); zz.add_child(Estilo.bot("−", func(): m.muda(0.77))); zz.add_child(Estilo.bot("Eu", func(): m.centra(Mundo.zona.id)))
class Continente extends Control:   ## 19 x 13 mapas costurados
	signal escolheu(k)
	const CX := 96.0
	static var zoom := 0.62
	static var desvio = null
	var P
	var sel := ""
	var _ini = null
	var _andou = 0.0
	var _r: Array = []
	func _ready() -> void: clip_contents = true; mouse_filter = MOUSE_FILTER_STOP; if desvio == null: centra(Mundo.zona.id)
	func centra(k: String) -> void: var z: Dictionary = Mundo.zonas[k]; desvio = Vector2(z.gx + 0.5, z.gy + 0.5) * CX; _prende(); queue_redraw()
	func _prende() -> void: var m = size / 2 / zoom if size.x > 0 else custom_minimum_size / 2 / zoom; var t = Vector2(19, 13) * CX; desvio = Vector2(clampf(desvio.x, minf(m.x, t.x / 2), maxf(t.x - m.x, t.x / 2)), clampf(desvio.y, minf(m.y, t.y / 2), maxf(t.y - m.y, t.y / 2)))
	func muda(f: float) -> void: zoom = clampf(zoom * f, 0.36, 2.4); _prende(); queue_redraw()
	func _process(_d: float) -> void: queue_redraw()
	func pt(z: Dictionary) -> Vector2: return size / 2 + (Vector2(z.gx + 0.5, z.gy + 0.5) * CX - desvio) * zoom
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _ini = e.position; _andou = 0.0
			else:
				if _ini != null and _andou < 12: for k in Mundo.zonas: if Rect2(pt(Mundo.zonas[k]) - Vector2.ONE * CX * zoom / 2, Vector2.ONE * CX * zoom).has_point(e.position): Som.toca("clique", 0.6); escolheu.emit(k); break
				_ini = null
			accept_event()
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: muda(1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89); accept_event()
		elif e is InputEventMouseMotion and _ini != null: _andou += e.relative.length(); desvio -= e.relative / zoom; _prende()
	func _t(fo: Font, p: Vector2, s: String, fs: int, c: Color) -> void: var w = fo.get_string_size(s, 0, -1, fs).x; draw_string_outline(fo, p - Vector2(w / 2, 0), s, 0, -1, fs, 6, Color(0.08, 0.05, 0.04)); draw_string(fo, p - Vector2(w / 2, 0), s, 0, -1, fs, c)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1a2430")); var o = size / 2 - desvio * zoom; draw_texture_rect(Estilo.tex("res://dados/continente.png"), Rect2(o, Vector2(19, 13) * CX * zoom), false); var fo = get_theme_default_font(); var l = CX * zoom
		for k in Mundo.zonas:
			var z: Dictionary = Mundo.zonas[k]; var p = pt(z); if not Rect2(-l, -l, size.x + 2 * l, size.y + 2 * l).has_point(p): continue
			for s in ["L", "S"]: if z.viz.has(s): var q = p + Mundo.LADOS[s] * l / 2; draw_line(q - Mundo.LADOS[s] * l * 0.09, q + Mundo.LADOS[s] * l * 0.09, Color("f4e2b0"), maxf(2.0, l * 0.06), true)
			var c: Color = Dados.PERIGO[1 if z.tipo == "cidade" else z.t][1]
			if z.tipo == "cidade": draw_circle(p, maxf(8, l * 0.17), Color("1a1008")); draw_circle(p, maxf(6.5, l * 0.14), Color(z.get("cor", [0.8, 0.4, 0.3])[0], z.get("cor", [0.8, 0.4, 0.3])[1], z.get("cor", [0.8, 0.4, 0.3])[2]) if k != "porto_ipe" else Color("c8553a")); draw_arc(p, maxf(8, l * 0.17), 0, TAU, 32, Color("ffe6ae"), 2, true)
			else:
				draw_circle(p, clampf(l * 0.11, 5.5, 12), Color(0, 0, 0, 0.62)); draw_arc(p, clampf(l * 0.11, 5.5, 12), 0, TAU, 24, c, 1.6, true); if l > 44: _t(fo, p + Vector2(0, 4), Dados.NIVEIS[z.t], 11, c.lightened(0.45))
				if z.has("covil"): var q = p + Vector2(l * 0.26, -l * 0.26); draw_circle(q, 6, Color("2a0a0a")); draw_circle(q, 4.5, Color("ff4a3a"))
				if l > 84 and Jogo.vistas.has(k): _t(fo, p + Vector2(0, l * 0.36), z.nome, 11, Color("ffeec8"))
			if not Jogo.vistas.has(k): draw_rect(Rect2(p - Vector2.ONE * l * 0.5, Vector2.ONE * l), Color(0.05, 0.05, 0.09, 0.28))
			if k == sel: draw_rect(Rect2(p - Vector2.ONE * l * 0.47, Vector2.ONE * l * 0.94), Color.WHITE, false, 2)
		if Jogo.rumo != "":
			if _r.is_empty() or _r[-1] != Jogo.rumo: _r = Mundo.caminho_zonas(Mundo.zona.id, Jogo.rumo)
			for i in _r.size() - 1: draw_line(pt(Mundo.zonas[_r[i]]), pt(Mundo.zonas[_r[i + 1]]), Color("ffd14a"), 4, true)
		for k in Mundo.zonas: var z: Dictionary = Mundo.zonas[k]; if z.tipo == "cidade": _t(fo, pt(z) + Vector2(0, -maxf(12, l * 0.2)), z.nome, 15, Color("ffe6ae"))
		if Jogo.tumulo.has("x"): draw_circle(pt(Mundo.zonas[Jogo.tumulo.get("zona", "porto_ipe")]) + Vector2(-l * 0.25, l * 0.2), 5, Color("fff0a0"))
		var e = pt(Mundo.zona); draw_arc(e, l * 0.24 + 3 * sin(Time.get_ticks_msec() * 0.005), 0, TAU, 32, Color.WHITE, 3, true); draw_rect(Rect2(Vector2.ZERO, size), Color("b98a3c"), false, 3)
class MapaG extends Control:
	var P
	func _nv(fo, p: Vector2, s: String) -> void: var w = fo.get_string_size(s, 0, -1, 12).x; draw_string_outline(fo, p - Vector2(w / 2, 0), s, 0, -1, 12, 5, Color(0.08, 0.05, 0.1)); draw_string(fo, p - Vector2(w / 2, 0), s, 0, -1, 12, Color("ffeec8"))
	func _process(_d: float) -> void: queue_redraw()
	func _pt(x: float, z: float) -> Vector2: return Vector2((x + Mundo.M) / Mundo.T, (z + Mundo.M) / Mundo.T) * size
	func _draw() -> void:
		draw_texture_rect(P.mundo.mapa_tex, Rect2(Vector2.ZERO, size), false); draw_rect(Rect2(Vector2.ZERO, size), Color("b98a3c"), false, 3); var fo = get_theme_default_font()
		if Mundo.eh_porto(): for r in [[112, "6fd06a"], [220, "f0c23a"], [300, "ff5a48"]]: draw_arc(size / 2, r[0] / 640.0 * size.x if r[0] < 300 else 0.0, 0, TAU, 96, Color(Color(r[1]), 0.8), 2, true)
		if Mundo.eh_cidade() and not Mundo.eh_porto(): _nv(fo, _pt(0, -54), Mundo.zona.nome)
		if Mundo.eh_porto(): for q in [["Porto Ipê", 0, -58], ["Pouso", Mundo.pouso.x, Mundo.pouso.y - 8], [Dados.REGIOES[0], 0, -170], [Dados.REGIOES[1], 175, 0], [Dados.REGIOES[2], 0, 175], [Dados.REGIOES[3], -175, 0]]: var p = _pt(q[1], q[2]); var w = fo.get_string_size(q[0], 0, -1, 17).x; draw_string_outline(fo, p - Vector2(w / 2, 0), q[0], 0, -1, 17, 7, Color(0.1, 0.06, 0.04)); draw_string(fo, p - Vector2(w / 2, 0), q[0], 0, -1, 17, Color("ffeec8"))
		for b in P.baus: if b.tipo == "entrada": var p = _pt(b.p.x, b.p.z); var u: bool = b.e.tipo == "trono"; draw_colored_polygon([p + Vector2(0, -9), p + Vector2(8, 6), p + Vector2(-8, 6)], Color("1a1024")); draw_colored_polygon([p + Vector2(0, -6), p + Vector2(5.5, 4.5), p + Vector2(-5.5, 4.5)], Color("ff6a4a") if u else Color("b08aff")); _nv(fo, p + Vector2(0, 17), Dados.NIVEIS[b.t])
		for b in P.baus: if b.tipo == "viagem": var p = _pt(b.p.x, b.p.z); draw_circle(p, 7, Color("101418")); draw_circle(p, 5.5, b.cor); var w: Vector2 = Mundo.LADOS[b.s.l]; _nv(fo, Vector2(clampf(p.x - w.x * 14, 50, size.x - 50), p.y - w.y * 16 + (0 if w.x == 0 else 18)), b.titulo)
		var pin = [["Arena", P.fora_npc("arena")]] if Mundo.eh_cidade() else []; if Mundo.eh_porto(): pin.append(["Sítio", P.mundo.dados.sitio])
		for q in pin: var p = _pt(q[1][0], q[1][1]); draw_circle(p, 5, Color("1a1024")); draw_circle(p, 3.8, Color("7fe0ff")); _nv(fo, p + (Vector2(0, -8) if q[0] == "Sítio" else Vector2(-24, 4)), q[0])
		for g in P.grupos: if g.has("chefe") and not g.has("inst"): var p = _pt(g.x, g.z); draw_circle(p, 9, Color("2a0a0a")); draw_circle(p, 7, Color("ff4a3a") if g.volta <= 0 else Color("777777"))
		if Jogo.tumulo_aqui(): draw_circle(_pt(Jogo.tumulo.x, Jogo.tumulo.z), 6, Color("fff0a0"))
		if P.guia.has("p") and P.guia.p.x < 500: var p = _pt(P.guia.p.x, P.guia.p.z); draw_circle(p, 8, Color("2a1804")); draw_circle(p, 6, Color("ffd14a"))
		if P.jogador: var o = P.mundo.inst.volta if P.mundo.inst else P.jogador.position; var p = _pt(o.x, o.z); draw_circle(p, 8 + 2 * sin(Time.get_ticks_msec() * 0.006), Color(1, 1, 1, 0.4)); draw_circle(p, 5, Color.WHITE)
func _foco(custo: float) -> void:   ## liga e desliga o foco; mostra quanto há e quanto gasta
	var h = Estilo.h(10); h.alignment = BoxContainer.ALIGNMENT_CENTER; cx.add_child(h); var f: float = Jogo.foco_agora(); h.add_child(Estilo.bot("Foco: %s" % ("ligado" if Jogo.usa_foco else "desligado"), func(): Jogo.usa_foco = not Jogo.usa_foco; refaz(), Jogo.usa_foco, 15))
	var b = Estilo.barra("b_energia", 190, 14); b.poe(f / Jogo.FOCO_MAX, "%d / %d" % [f, Jogo.FOCO_MAX]); b.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(b); h.add_child(Estilo.rot("+40%% de chance de economizar · gasta %d por peça" % maxi(1, ceili(custo)), 14, Estilo.FRACO))
func _temporada() -> void:
	Jogo.confere_mes(); var d = Time.get_date_dict_from_system(); var fim = Time.get_unix_time_from_datetime_dict({"year": d.year + (1 if d.month == 12 else 0), "month": d.month % 12 + 1, "day": 1, "hour": 0, "minute": 0, "second": 0}); var dias = int(ceil((fim - Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day, "hour": 0, "minute": 0, "second": 0})) / 86400.0))
	cx.add_child(Estilo.texto("Tudo o que você faz vale pontos: caçar, coletar, criar, masmorras, arena, guardiões. Os prêmios seguem o nível da sua arma. Recomeça em %d dia%s." % [dias, "" if dias == 1 else "s"], 640, 15, Estilo.FRACO)); cx.add_child(Estilo.rot("%d pontos neste mês" % Jogo.temporada.p, 20, Color("ffd76a")))
	var v = Estilo.v(6); _rol = Estilo.rola(v, Vector2(640, 360)); cx.add_child(_rol)
	for k in Jogo.PASSOS.size():
		var pg: bool = Jogo.temporada.pegou.has(k); var p = Estilo.painel("painel_claro", 18, 8); p.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(p); var h = Estilo.h(10); p.add_child(h); var pr: Array = Jogo.premio(k); var q = Estilo.v(2); q.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(q); q.add_child(Estilo.rot("%s%d pontos" % ["✓ " if pg else "", Jogo.PASSOS[k]], 17, Color("a8f08a") if pg else Estilo.OURO)); q.add_child(Estilo.rot("%s réis" % Dados.dinheiro(pr[0]), 15, Color("ffd76a")))
		for x in pr.slice(1): h.add_child(Estilo.Casa.new({"id": x[0], "t": Jogo.nivel_premio(), "n": x[1]}, 48))
		var b = Estilo.bot("Recebido" if pg else "Receber", func(): if Jogo.pega_premio(k): refaz(), true, 15); b.disabled = pg or Jogo.temporada.p < Jogo.PASSOS[k]; b.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(b)
func _missoes() -> void:
	topo({"feitos": "Feitos", "temporada": "Temporada"}.get(aba, "Missões"), "%d de %d feitos" % [Jogo.feitos.size(), Dados.FEITOS.size()]); abas([["criar", "Trilha"], ["temporada", "Temporada"], ["feitos", "Feitos"]], aba, func(a): aba = a)
	if aba == "feitos":
		var w = Estilo.v(6); _rol = Estilo.rola(w, Vector2(640, 420)); cx.add_child(_rol)
		for f in Dados.FEITOS: var ok: bool = Jogo.feitos.has(f[0]); var p = Estilo.painel("painel_claro", 18, 8); w.add_child(p); var h = Estilo.h(10); p.add_child(h); var q = Estilo.v(2); q.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(q); q.add_child(Estilo.rot(("✓ " if ok else "") + f[0], 18, Color("a8f08a") if ok else Estilo.OURO)); q.add_child(Estilo.rot(f[1], 15)); var b = Estilo.barra("b_xp", 200, 14); var n: int = mini(int(Jogo.contagem.get(f[2], 0)), f[3]); b.poe(float(n) / f[3], "%d / %d" % [n, f[3]]); b.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(b); var pr = Estilo.rot(Dados.dinheiro(f[4]), 15, Color("ffd76a")); pr.custom_minimum_size.x = 62; pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(pr)
		return
	if aba == "temporada": _temporada(); return
	var v = Estilo.v(6); _rol = Estilo.rola(v, Vector2(640, 440)); cx.add_child(_rol)
	for k in Dados.MISSOES.size():
		var m: Dictionary = Dados.MISSOES[k]; if k > Jogo.missao + 1: break
		var p = Estilo.painel("painel_claro", 18, 10); p.size_flags_horizontal = SIZE_EXPAND_FILL; var q = Estilo.v(2); p.add_child(q); v.add_child(p); v.move_child(p, 0); var feito = k < Jogo.missao; q.add_child(Estilo.rot(("✓ " if feito else "") + m.n, 18, Color("a8f08a") if feito else (Estilo.OURO if k == Jogo.missao else Estilo.FRACO))); if k == Jogo.missao: q.add_child(Estilo.texto(m.d, 560, 15)); q.add_child(Estilo.rot("%d / %d   ·   Prêmio: %s réis" % [mini(Jogo.missao_n, m.q), m.q, Dados.dinheiro(m.r)], 15, Color("ffd76a")))
func _habilidades() -> void:
	topo("Habilidades", "A arma define Q, W e E. A roupa define R, D e F. X é uma habilidade à sua escolha."); var v = Estilo.v(8); _rol = Estilo.rola(v, Vector2(820, 470)); cx.add_child(_rol)
	if Jogo.equip.has("arma"):
		var l = Dados.linha(Jogo.equip.arma.id); var a: Dictionary = Dados.ARMAS[l]; var e: Array = Jogo.escolha.get(l, [0, 0])
		for q in 2:
			var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.rot("QW"[q], 26, Estilo.OURO, false, true)); var ids: Array = a.q if q == 0 else a.w
			for k in 2: h.add_child(_hab(ids[k], int(e[q]) == k, func(): var n = [int(e[0]), int(e[1])]; n[q] = k; Jogo.escolha[l] = n; Som.toca("equipar"); refaz()))
		var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.rot("E", 26, Estilo.OURO, false, true)); h.add_child(_hab(a.e[Dados.var_de(Jogo.equip.arma.id)], true, func(): pass))
	var hs = Jogo.habilidades()
	for t in ["R", "D", "F"]: if hs.has(t): var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.rot(t, 26, Estilo.OURO, false, true)); h.add_child(_hab(hs[t], true, func(): pass))
	if hs.has("X"):
		for k in Dados.SUPREMAS.size() / 2:
			var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.rot("X", 26, Estilo.OURO, false, true))
			for j in 2: var i: int = k * 2 + j; h.add_child(_hab(Dados.SUPREMAS[i], hs.X == Dados.SUPREMAS[i], func(): Jogo.escolha["suprema"] = i; P.aquece_supremas([Dados.SUPREMAS[i]]); Som.toca("equipar"); refaz()))
func _hab(id: String, on: bool, f: Callable) -> Control:
	var d: Dictionary = Dados.HAB[id]; var p = Estilo.painel("painel_claro", 18, 10); p.custom_minimum_size = Vector2(370, 92); p.modulate = Color.WHITE if on else Color(0.6, 0.58, 0.62); p.mouse_filter = MOUSE_FILTER_PASS; var h = Estilo.h(10); h.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(h); h.add_child(Estilo.im(Estilo.tex("res://hud/magias/%s.png" % d.ic), 66)); var v = Estilo.v(1); v.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(v); v.add_child(Estilo.rot(d.n, 18, Dados.EL[d.el][0].lightened(0.35))); v.add_child(Estilo.texto(d.d, 262, 14)); v.add_child(Estilo.rot("Recarga %ss · Energia %d%s" % [d.cd, d.get("en", 0), " · Dano %d" % (P.jogador.atk * d.dano) if d.has("dano") else ""], 13, Estilo.FRACO)); p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: f.call()); return p
func _opcoes() -> void:
	topo("Opções"); var o = Jogo.opcoes; var v = Estilo.v(10); v.custom_minimum_size.x = 560; cx.add_child(v)
	for q in [["musica", "Música"], ["sons", "Sons"]]: var h = Estilo.h(12); v.add_child(h); var l = Estilo.rot(q[1], 18); l.custom_minimum_size.x = 170; h.add_child(l); var s = HSlider.new(); s.max_value = 1; s.step = 0.05; s.value = o[q[0]]; s.size_flags_horizontal = SIZE_EXPAND_FILL; s.size_flags_vertical = SIZE_SHRINK_CENTER; s.custom_minimum_size.y = 36; s.value_changed.connect(func(x): o[q[0]] = x; Jogo.guarda_opcoes()); h.add_child(s)
	for q in [["escala", "Resolução 3D", [[0.6, "Baixa"], [0.8, "Média"], [1.0, "Alta"]]], ["fps", "Quadros por segundo", [[30, "30"], [60, "60"], [120, "120"]]], ["auto", "Ajuste automático", [[true, "Sim"], [false, "Não"]]], ["sombras", "Sombras", [[false, "Não"], [true, "Sim"]]], ["grama", "Capim", [[false, "Não"], [true, "Sim"]]], ["efeitos", "Efeitos das magias", [[0.5, "Leves"], [1.0, "Completos"]]], ["nomes", "Nomes das criaturas", [[false, "Não"], [true, "Sim"]]]]:
		var h = Estilo.h(8); v.add_child(h); var l = Estilo.rot(q[1], 18); l.custom_minimum_size.x = 210; h.add_child(l); for x in q[2]: h.add_child(Estilo.bot(x[1], func(): o[q[0]] = x[0]; o.ajuste = 0; Jogo.guarda_opcoes(); P.alivia(); refaz(), o[q[0]] == x[0], 16))
	if Jogo.jogando:
		var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.bot("Salvar agora", func(): P.salva_tudo(); if Jogo.salvou(): H.avisa("Jogo salvo", Color("a8f08a")); refaz(), true)); h.add_child(Estilo.bot("Trocar de personagem", func(): P.troca_personagem())); h.add_child(Estilo.bot("Sair", func(): P.salva_tudo(); Rede.encerra(); get_tree().quit()))
		if not Rede.online: h.add_child(Estilo.bot("Amigos", func(): H.janela("amigos")))
		if not Rede.online or not Jogo.salvou(): v.add_child(Estilo.rot("O jogo salva sozinho a cada conquista e quando você sai." if Jogo.salvou() else "Atenção: o aparelho não está deixando salvar. Libere espaço e toque em Salvar agora.", 15, Color("a8f08a") if Jogo.salvou() else Color("ff8a6a")))
		if Rede.online:
			var w = Estilo.h(10); v.add_child(w); var l = Estilo.rot("%s · %d ms%s" % [Rede.mundo_nome, Rede.lat, (" · código " + Ponte.bonito(Rede.codigo) if Rede.coop and Rede.codigo != "" else " · aberto aqui: " + ", ".join(Rede.meus_enderecos())) if Rede.servidor else ""], 15, Estilo.FRACO); l.size_flags_horizontal = SIZE_EXPAND_FILL; w.add_child(l); w.add_child(Estilo.bot("Sair do mundo" if not Rede.coop else ("Fechar meu mundo" if Rede.dono_aqui else "Voltar ao meu mundo"), func(): P.salva_tudo(); P.sai_do_mundo(), false, 16))
		var c: Dictionary = Jogo.contagem; v.add_child(Estilo.rot("Tempo jogado %dh%02d · Abates %d · Coletas %d · Mortes %d" % [int(c.segundos / 3600), int(c.segundos / 60) % 60, c.abates, c.coletas, c.mortes], 14, Estilo.FRACO))
		if not P.toque: v.add_child(Estilo.texto("Mouse anda e ataca · Q W E R D F magias (segure para mirar) · 1 poção · 2 comida · Espaço ação · G montaria · H cidade", 560, 14, Estilo.FRACO))
	v.add_child(Estilo.texto("Corpos a partir do MakeHuman (CC0). Movimentos: mocap.cs.cmu.edu, base criada com apoio da NSF EIA-0196217.", 560, 12, Estilo.FRACO))
func _morte() -> void:
	cx.add_child(Estilo.rot("Você caiu", 38, Color("ff6a5a"), true, true)); cx.add_child(Estilo.rot("Derrotado por %s" % extra[0] if extra[0] != "" else "", 18, Estilo.TEXTO, true)); if extra[1] != "": cx.add_child(Estilo.rot(extra[1], 17, Color("ffd76a"), true))
	cx.add_child(Estilo.bot("Acordar no Pouso" if Jogo.no_pouso else "Acordar em " + Mundo.zonas[Jogo.cidade].nome, func(): H.fechar(); P.renascer(), true, 21))
	if P.on and Rede.coop and not Rede.rival and Rede.quem.size() > 1: cx.add_child(Estilo.bot("Voltar para junto dos companheiros", func(): H.fechar(); P.renasce_junto(), false, 18))
