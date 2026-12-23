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

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; var f = ColorRect.new(); f.color = Color(0.02, 0.01, 0.03, 0.5); f.set_anchors_and_offsets_preset(PRESET_FULL_RECT); f.mouse_filter = MOUSE_FILTER_IGNORE; add_child(f)
	var c = CenterContainer.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); painel = Estilo.painel(); c.add_child(painel); nivel = int(Jogo.equip.arma.t) if Jogo.equip.has("arma") else 1
	if extra is String: aba = "refinar" if Dados.REFINA_EM.has(extra) else "criar"
	refaz(); painel.pivot_offset = painel.size / 2; painel.scale = Vector2.ONE * 0.94; painel.modulate.a = 0; var t = create_tween().set_parallel(); t.tween_property(painel, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT); t.tween_property(painel, "modulate:a", 1.0, 0.12)
func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and not tipo in ["morte", "fala"] and not painel.get_global_rect().has_point(e.global_position): H.fechar()
func refaz() -> void:
	if _rol and is_instance_valid(_rol): rolagem = _rol.scroll_vertical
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
	if _rol: await get_tree().process_frame; if is_instance_valid(_rol): _rol.scroll_vertical = int(rolagem)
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
	n.add_child(Estilo.rot("Nível %s%s" % [Dados.NIVEIS[int(i.t)], " · " + Dados.QUALIDADE[int(i.get("q", 0))] if not Dados.empilha(i.id) and tp != "montaria" else ""], 15, Estilo.FRACO)); h.add_child(n); v.add_child(h); var L = []
	var f = Jogo.forca_de(i)
	match tp:
		"arma":
			L = ["Força %d" % f, "Ataque %d" % Dados.ataque(f), "Uma mão" if not Jogo.duas_maos(i) else "Duas mãos (+8% de dano)"]; var a: Dictionary = Dados.ARMAS[Dados.linha(i.id)]; L.append("Q: %s ou %s" % [Dados.HAB[a.q[0]].n, Dados.HAB[a.q[1]].n]); L.append("W: %s ou %s" % [Dados.HAB[a.w[0]].n, Dados.HAB[a.w[1]].n]); L.append("E: %s" % Dados.HAB[a.e[0 if i.id.ends_with("a") else 1]].n)
		"cabeca", "peito", "pes": var tt: Array = Dados.TIPOS_ARM[i.id.get_slice("_", 1)]; var p = 2 if tp == "peito" else 1; L = ["Força %d" % f, "Vida +%d" % (Dados.corpo(f) * p * tt[4]), "Defesa +%.1f%%" % (tt[3] * p * (0.75 + f / 1600.0) * 100), Dados.HAB[Dados.HAB_ARM[i.id]].n + ": " + Dados.HAB[Dados.HAB_ARM[i.id]].d]
		"mao2": L = ["Força %d" % f, "Vida +%d" % (Dados.corpo(f) * 0.9), "Defesa +5%"]
		"capa": L = ["Vida +%d" % (Dados.corpo(f) * 0.6), "Energia +%d" % (6 * int(i.t))]
		"bolsa": L = ["+%d espaços na mochila" % (4 * int(i.t))]
		"kit": L = ["Coleta até o nível %s" % Dados.NIVEIS[mini(6, int(i.t) + 1)], "Trabalha mais rápido no mesmo nível"]
		"montaria": var m: Array = Dados.MONTARIAS[i.id]; L = ["Velocidade +%d%%" % ((m[2] - 1) * 100), "+%d espaços" % m[3] if m[3] > 0 else "Aperte G para montar"]
		"consumo": L = [{"comida": "Recupera vida e energia por 12 segundos.", "pocao_vida": "Recupera muita vida na hora.", "pocao_energia": "Recupera energia na hora."}[i.id]]
		"material": L = ["Refine nas oficinas da cidade." if Dados.REFINO.has(i.id) else ("Usada para encantar e para armas raras." if i.id == "essencia" else "Material de criação.")]
	for x in L: v.add_child(Estilo.texto(x, larg, 15))
	var k = Dados.talento_de(i.id); if k != "" and Dados.PEDE[int(i.t)] > 0: v.add_child(Estilo.rot("Pede talento %d (você: %d)" % [Dados.PEDE[int(i.t)], Jogo.niv(k)], 15, Color("a8f08a") if Jogo.pode_usar(i) else Color("ff8a6a")))
	return v

const VAZIOS := {"cabeca": "cabeca_placa", "peito": "peito_placa", "pes": "pes_placa", "arma": "arma_espada_a", "mao2": "arma_escudo_a", "capa": "capa", "bolsa": "bolsa_1", "kit": "kit_1", "montaria": "cavalo", "comida": "comida_1", "pocao": "pocao_vida"}
func _mochila() -> void:
	topo("Mochila", "%d de %d espaços · toque duas vezes para usar ou guardar" % [Jogo.mochila.size(), Jogo.vagas()]); var h = Estilo.h(16); cx.add_child(h); var e = Estilo.v(8); h.add_child(e); var ge = GridContainer.new(); ge.columns = 3; ge.add_theme_constant_override("h_separation", 8); ge.add_theme_constant_override("v_separation", 8); e.add_child(ge)
	for s in ["bolsa", "cabeca", "capa", "arma", "peito", "mao2", "comida", "pes", "pocao", "kit", "montaria"]:
		var c = Estilo.Casa.new(Jogo.equip.get(s), 74); c.vazio = Estilo.tex("res://icones/%s.png" % VAZIOS[s]); c.sel = sel_eq == s; c.toque.connect(func(): sel_eq = s if Jogo.equip.has(s) else ""; sel = -1; refaz()); c.duplo.connect(func(): Jogo.desequipar(s)); ge.add_child(c)
	var n = Jogo.numeros(); e.add_child(Estilo.rot("Força média %d" % n.forca, 17, Estilo.OURO)); e.add_child(Estilo.rot("Vida %d   Energia %d" % [n.vida, n.energia], 15)); e.add_child(Estilo.rot("Ataque %d   Defesa %d%%" % [n.ataque, n.defesa * 100], 15))
	grade(Jogo.mochila, 6, 66, 400, func(k): sel = k; sel_eq = ""; refaz(), func(k): sel = -1; Jogo.equipar(k), Jogo.vagas(), sel); h.add_child(_rol); var v = Estilo.v(8); v.custom_minimum_size.x = 290; h.add_child(v)
	if sel >= 0 and sel < Jogo.mochila.size():
		var i: Dictionary = Jogo.mochila[sel]; v.add_child(ficha(i, 290)); if Dados.tipo(i.id) != "material": v.add_child(Estilo.bot("Equipar", func(): var k = sel; sel = -1; Jogo.equipar(k), true))
		v.add_child(Estilo.bot("Jogar fora", func(): Jogo.mochila.remove_at(sel); sel = -1; Som.toca("item"); Jogo.mudou.emit()))
	elif sel_eq != "" and Jogo.equip.has(sel_eq): v.add_child(ficha(Jogo.equip[sel_eq], 290)); v.add_child(Estilo.bot("Guardar", func(): var s = sel_eq; sel_eq = ""; Jogo.desequipar(s)))
	else: v.add_child(Estilo.texto("Escolha um item para ver os detalhes.", 290, 16, Estilo.FRACO)); v.add_child(Estilo.bot("Organizar", func(): Jogo.mochila.sort_custom(func(a, b): return [Dados.tipo(a.id), a.id, -a.t] < [Dados.tipo(b.id), b.id, -b.t]); Jogo.mudou.emit()))

func niveis(minimo := 1) -> void:
	var h = Estilo.h(5); cx.add_child(h); h.add_child(Estilo.rot("Nível", 16, Estilo.FRACO)); nivel = maxi(nivel, minimo)
	for t in range(minimo, 7): var b = Estilo.bot(Dados.NIVEIS[t], func(): nivel = t; refaz(), t == nivel); b.custom_minimum_size = Vector2(56, 42); b.add_theme_color_override("font_color", Dados.COR_NIVEL[t].lightened(0.35)); h.add_child(b)
func _oficina() -> void:
	var of: String = extra; topo(Dados.OFICINAS[of][0], Dados.OFICINAS[of][1])
	match of:
		"mercado": _mercado(); return
		"banco": _banco(); return
		"casa_torre": _encanto(); return
		"prefeitura": _contratos(); return
	if Dados.REFINA_EM.has(of) and not Dados.criaveis(of).is_empty(): abas([["refinar", "Refinar"], ["criar", "Criar"]], aba, func(a): aba = a)
	if aba == "refinar" and Dados.REFINA_EM.has(of): _refinar(Dados.REFINA_EM[of])
	else: _criar(of)
func linha_mat(r: Dictionary, t: int, vezes := 1) -> HBoxContainer:
	var h = Estilo.h(8)
	for k in r: var v = Estilo.v(2); var c = Estilo.Casa.new({"id": k, "t": t, "n": 1}, 62); v.add_child(c); var q = Jogo.tem(k, t); v.add_child(Estilo.rot("%d/%d" % [q, r[k] * vezes], 15, Color("a8f08a") if q >= r[k] * vezes else Color("ff8a6a"), true)); h.add_child(v)
	return h
func _refinar(m: String) -> void:
	var out: String = Dados.REFINO[m]; niveis(2); cx.add_child(Estilo.texto("Dois de %s viram um refinado. Do nível III em diante entra também um refinado do nível anterior. Bônus de Porto Ipê: %d%% de chance de economizar." % [Dados.MAT[m][0].to_lower(), int(Jogo.devolve() * 100)], 620, 15, Estilo.FRACO))
	var h = Estilo.h(16); h.alignment = BoxContainer.ALIGNMENT_CENTER; cx.add_child(h); h.add_child(linha_mat({m: 2}, nivel)); if nivel > 2: h.add_child(linha_mat({out: 1}, nivel - 1))
	h.add_child(Estilo.rot("→", 40, Estilo.OURO)); var v = Estilo.v(2); v.add_child(Estilo.Casa.new({"id": out, "t": nivel, "n": 1}, 78)); h.add_child(v); v.add_child(Estilo.rot(Dados.MAT[out][1][nivel], 15, Dados.COR_NIVEL[nivel].lightened(0.3), true)); var b = Estilo.h(8); b.alignment = BoxContainer.ALIGNMENT_CENTER; cx.add_child(b); var mx = Jogo.tem(m, nivel) / 2; if nivel > 2: mx = mini(mx, Jogo.tem(out, nivel - 1))
	for q in [1, 10]: var x = Estilo.bot("Fazer %d" % q, func(): Jogo.refinar(m, nivel, q)); x.disabled = mx < 1; b.add_child(x)
	var x = Estilo.bot("Fazer tudo (%d)" % mx, func(): Jogo.refinar(m, nivel, 999), true); x.disabled = mx < 1; b.add_child(x); cx.add_child(Estilo.rot("Custo: %d réis cada · Refino nível %d" % [nivel, Jogo.niv("o_refino")], 15, Estilo.FRACO, true))
func _criar(of: String) -> void:
	var L = Dados.criaveis(of); var mont = of == "estabulo"; var banc = of == "bancada"
	if banc: nivel = 1; cx.add_child(Estilo.texto("Aqui se faz o básico, com material bruto. Na cidade há oficinas melhores.", 620, 15, Estilo.FRACO))
	elif not mont: niveis()
	if receita_sel == "" or not L.has(receita_sel): receita_sel = L[0]; var mi = Dados.MISSOES[Jogo.missao] if Jogo.missao < Dados.MISSOES.size() else {}; if banc and mi.has("faz"): receita_sel = {"arma": Jogo.primeira + "_a", "peito": "peito_couro", "pes": "pes_couro"}.get(mi.faz, mi.faz)
	var h = Estilo.h(16); cx.add_child(h); var its = []; for id in L: its.append({"id": id, "t": Dados.MONTARIAS[id][1] if mont else nivel, "n": 1})
	grade(its, 4, 76, 380, func(k): receita_sel = L[k]; refaz(), func(_k): pass, 0, L.find(receita_sel)); h.add_child(_rol); var v = Estilo.v(8); h.add_child(v); var t: int = Dados.MONTARIAS[receita_sel][1] if mont else nivel; var i = {"id": receita_sel, "t": t, "e": 0, "q": 0, "n": 1}; v.add_child(ficha(i, 360)); v.add_child(linha_mat(Dados.receita(receita_sel, t), t)); var falta = Jogo.pode_criar(receita_sel, t)
	var b = Estilo.bot(("Criar  (%d réis)" % Dados.taxa(t) if t > 1 else "Criar") if falta == "" else falta, func(): var r = Jogo.criar(receita_sel, t); if not r.is_empty(): H.avisa("Criado: %s · %s" % [Dados.nome(r), Dados.QUALIDADE[r.q]], Color("ffe08a")); Jogo.ganhou.emit(r, r.n), true); b.disabled = falta != ""; v.add_child(b)
	if mont: var pr = int(Dados.valor(i)); var c = Estilo.bot("Comprar pronto por %s" % Dados.dinheiro(pr), func(): if Jogo.reis >= pr and Jogo.por(receita_sel, t, 1) > 0: Jogo.reis -= pr; Som.toca("moeda"); Jogo.confere_missao(); Jogo.mudou.emit()); c.disabled = Jogo.reis < pr; v.add_child(c)
const CATS := [["vender", "Vender"], ["material", "Materiais"], ["arma", "Armas"], ["arm", "Armaduras"], ["resto", "Outros"]]
func _mercado() -> void:
	if filtro == "material" and aba == "criar": filtro = "vender"; aba = "m"
	abas(CATS, filtro, func(a): filtro = a; sel = -1; qtd = 1); var L = []
	if filtro != "vender": niveis()
	match filtro:
		"vender": L = Jogo.mochila
		"material": for k in Dados.MAT: if not (nivel == 1 and (k == "minerio" or Dados.REFINO.values().has(k))): L.append({"id": k, "t": nivel, "n": 1, "e": 0, "q": 0})
		"arma": for l in Dados.ARMAS: for e in 2: L.append({"id": l + "_a", "t": nivel, "e": e, "q": 1, "n": 1})
		"arm": for p in Dados.PARTES: for m in Dados.TIPOS_ARM: L.append({"id": p + "_" + m, "t": nivel, "e": 0, "q": 1, "n": 1})
		_: for k in ["escudo_a", "capa", "bolsa", "kit", "comida", "pocao_vida", "pocao_energia"]: L.append({"id": k, "t": nivel, "e": 0, "q": 0, "n": 1})
	var h = Estilo.h(16); cx.add_child(h); grade(L, 6, 66, 330, func(k): sel = k; qtd = 1; refaz(), func(_k): pass, 24, sel); h.add_child(_rol); var v = Estilo.v(8); v.custom_minimum_size.x = 320; h.add_child(v)
	if sel < 0 or sel >= L.size(): v.add_child(Estilo.texto("Os preços mudam: cada venda baixa um pouco o preço e cada compra sobe. Com os dias eles voltam ao normal.", 320, 16, Estilo.FRACO)); return
	var i: Dictionary = L[sel]; var venda = filtro == "vender"; v.add_child(ficha(i, 320)); var p = Jogo.preco(i, not venda); var f: float = Jogo.mercado.get(Jogo.chave(i), 1.0); v.add_child(Estilo.rot("%s réis cada  %s" % [Dados.dinheiro(p), "▲ em alta" if f > 1.08 else ("▼ em baixa" if f < 0.92 else "")], 18, Color("ffd76a")))
	if Dados.empilha(i.id):
		var b = Estilo.h(5); v.add_child(b)
		for q in [1, 10, 50, 999]:
			if q < 999 or venda: b.add_child(Estilo.bot("Tudo" if q == 999 else str(q), func(): qtd = q; refaz(), qtd == q))
	var q = mini(qtd, int(i.n)) if venda else qtd; v.add_child(Estilo.bot("%s %d por %s" % ["Vender" if venda else "Comprar", q, Dados.dinheiro(p * q)], func(): Jogo.vender(sel, q) if venda else Jogo.comprar(i, q); if venda and sel >= Jogo.mochila.size(): sel = -1, true))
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
	cx.add_child(Estilo.texto("Essências dão magia ao equipamento (até 3 vezes): +34 de força por encanto. Elas caem de líderes, chefes e baús. A essência precisa ser do mesmo nível do item.", 700, 15, Estilo.FRACO)); var L = Jogo.equip.values().filter(func(i): return Dados.talento_de(i.id) != "" or i.id == "capa") + Jogo.mochila.filter(func(i): return Dados.talento_de(i.id) != "" or i.id == "capa"); var h = Estilo.h(16); cx.add_child(h); grade(L, 5, 70, 330, func(k): sel = k; refaz(), func(_k): pass, 20, sel); h.add_child(_rol); var v = Estilo.v(8); v.custom_minimum_size.x = 320; h.add_child(v)
	if sel < 0 or sel >= L.size(): v.add_child(Estilo.texto("Escolha um equipamento.", 320, 16, Estilo.FRACO)); return
	var i: Dictionary = L[sel]; v.add_child(ficha(i, 320)); var c: int = [6, 14, 30, 0][mini(int(i.e), 3)]
	if i.e >= 3: v.add_child(Estilo.rot("Encanto no máximo", 17, Color("8affc8")))
	else: v.add_child(linha_mat({"essencia": c}, int(i.t))); var b = Estilo.bot("Encantar para +%d" % (i.e + 1), func(): if Jogo.encantar(i): H.avisa("Encanto feito!", Color("8affc8")), true); b.disabled = Jogo.tem("essencia", int(i.t)) < c; v.add_child(b)
func _contratos() -> void:
	cx.add_child(Estilo.texto("A cidade paga por trabalho feito. Quando terminar os três, a Prefeita prepara outros.", 640, 15, Estilo.FRACO))
	for k in Jogo.contratos.size():
		var c: Dictionary = Jogo.contratos[k]; var p = Estilo.painel("painel_claro", 18, 12); cx.add_child(p); var h = Estilo.h(12); p.add_child(h); var v = Estilo.v(3); v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); v.add_child(Estilo.rot(c.n, 19, Estilo.OURO)); v.add_child(Estilo.rot(("Derrote %d criaturas de nível %s ou mais" if c.t == "matar" else "Colete %d de nível %s ou mais") % [c.q, Dados.NIVEIS[int(c.niv)]], 15)); var b = Estilo.barra("b_xp", 380, 14); b.poe(float(c.feito) / c.q, "%d / %d" % [c.feito, c.q]); v.add_child(b)
		var x = Estilo.bot("Recebido" if c.pago else "%s réis" % Dados.dinheiro(c.r), func(): Jogo.receber(k), true); x.disabled = c.pago or c.feito < c.q; h.add_child(x)

func _talentos() -> void:
	topo("Tabuleiro de talentos", "Você evolui no que faz. Arraste para andar e toque num ícone para ver."); var h = Estilo.h(14); cx.add_child(h); var t = load("res://scripts/tabuleiro.gd").new(); t.custom_minimum_size = Vector2(790, 490); h.add_child(t); var lado = Estilo.v(8); lado.custom_minimum_size.x = 280; h.add_child(lado)
	var k0 = Dados.linha(Jogo.equip.arma.id) if Jogo.equip.has("arma") else "c_madeira"; var mostra = func(k): _um_talento(lado, k, t)
	t.escolheu.connect(mostra); t.sel = k0; mostra.call(k0)
func _um_talento(v: Control, k: String, tb) -> void:
	for c in v.get_children(): v.remove_child(c); c.queue_free()
	var n = Jogo.niv(k); var a: Array = Jogo.talentos.get(k, [0, 0.0]); var g = ""; for x in Dados.TALENTOS: if Dados.TALENTOS[x].has(k): g = x
	var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.im(tb.icone(k, 0), 64)); var q = Estilo.v(0); h.add_child(q); q.add_child(Estilo.rot(Dados.TALENTOS[g][k], 22, Estilo.OURO, false, true)); q.add_child(Estilo.rot("Nível %d" % n, 17)); var b = Estilo.barra("b_xp", 276, 18); b.poe(a[1] / Dados.xp_para(n), "%d / %d" % [a[1], Dados.xp_para(n)]); v.add_child(b)
	v.add_child(Estilo.texto({"Combate": "Sobe quando você derrota criaturas usando este equipamento. Cada nível dá mais força a ele.", "Coleta": "Sobe quando você colhe. Cada nível deixa a coleta mais rápida e rende mais.", "Ofício": "Sobe quando você trabalha na oficina. Cada nível melhora a qualidade e economiza material."}[g], 276, 15, Estilo.FRACO))
	for t in range(3, 7): var pede = Dados.PEDE[t] if g == "Combate" else (maxi(0, Dados.PEDE[t] - 2) if g == "Coleta" else int(Dados.PEDE[t] * 0.8)); v.add_child(Estilo.rot("%s Nível %s  ·  talento %d" % ["✓" if n >= pede else "–", Dados.NIVEIS[t], pede], 16, Dados.COR_NIVEL[t].lightened(0.35) if n >= pede else Estilo.FRACO))
	var z = Estilo.h(8); v.add_child(z); z.add_child(Estilo.bot("+", func(): tb.muda_zoom(1.25))); z.add_child(Estilo.bot("−", func(): tb.muda_zoom(0.8)))
var _pg = 0
func _fala() -> void:
	var f: Array = Dados.FALAS[extra.q]; if f[0] != "": cx.add_child(Estilo.rot(f[0], 25, Estilo.OURO, false, true))
	var t = Estilo.texto(f[1][_pg], 620, 20); t.custom_minimum_size.y = 96; cx.add_child(t); var h = Estilo.h(10); h.alignment = BoxContainer.ALIGNMENT_END; cx.add_child(h); h.add_child(Estilo.rot("%d de %d" % [_pg + 1, f[1].size()], 14, Estilo.FRACO)); var fim = _pg >= f[1].size() - 1
	h.add_child(Estilo.bot("Entendi" if fim else "Continuar", _fala_segue, true, 19))
func _fala_segue() -> void:
	if _pg < Dados.FALAS[extra.q][1].size() - 1: _pg += 1; refaz(); return
	var c: Callable = extra.fim; H.fechar(); c.call()
func _mapa() -> void:
	topo("Mapa do Ferrovento", "Verde é seguro, amarelo é arriscado e vermelho é mortal"); var m = MapaG.new(); m.P = P; m.custom_minimum_size = Vector2(560, 560) if get_viewport_rect().size.y > 690 else Vector2(500, 500); var c = Estilo.h(16); cx.add_child(c); c.add_child(m); var v = Estilo.v(8); v.custom_minimum_size.x = 250; c.add_child(v); v.add_child(Estilo.rot("Chefes", 19, Estilo.OURO, false, true))
	for g in P.grupos: if g.has("chefe"): v.add_child(Estilo.rot("%s %s" % [g.chefe, "(volta em %d min)" % ceil(g.volta / 60) if g.volta > 0 else ""], 15))
	v.add_child(Estilo.texto("Quanto mais longe da cidade, melhores os recursos e mais fortes as criaturas. Nas terras mortais, quem cai deixa a mochila no chão.", 250, 15, Estilo.FRACO)); v.add_child(Estilo.bot("Voltar à cidade (H)", func(): H.fechar(); P.voltar_cidade(), true))
class MapaG extends Control:
	var P
	func _process(_d: float) -> void: queue_redraw()
	func _pt(x: float, z: float) -> Vector2: return Vector2((x + 320) / 640, (z + 320) / 640) * size
	func _draw() -> void:
		draw_texture_rect(P.mundo.mapa_tex, Rect2(Vector2.ZERO, size), false); draw_rect(Rect2(Vector2.ZERO, size), Color("b98a3c"), false, 3); var fo = get_theme_default_font()
		for r in [[112, "6fd06a"], [220, "f0c23a"], [300, "ff5a48"]]: draw_arc(size / 2, r[0] / 640.0 * size.x if r[0] < 300 else 0.0, 0, TAU, 96, Color(Color(r[1]), 0.8), 2, true)
		for q in [["Porto Ipê", 0, -58], ["Pouso", Mundo.pouso.x, Mundo.pouso.y - 8], [Dados.REGIOES[0], 0, -170], [Dados.REGIOES[1], 175, 0], [Dados.REGIOES[2], 0, 175], [Dados.REGIOES[3], -175, 0]]: var p = _pt(q[1], q[2]); var w = fo.get_string_size(q[0], 0, -1, 17).x; draw_string_outline(fo, p - Vector2(w / 2, 0), q[0], 0, -1, 17, 7, Color(0.1, 0.06, 0.04)); draw_string(fo, p - Vector2(w / 2, 0), q[0], 0, -1, 17, Color("ffeec8"))
		for g in P.grupos: if g.has("chefe"): var p = _pt(g.x, g.z); draw_circle(p, 9, Color("2a0a0a")); draw_circle(p, 7, Color("ff4a3a") if g.volta <= 0 else Color("777777"))
		if not Jogo.tumulo.is_empty(): draw_circle(_pt(Jogo.tumulo.x, Jogo.tumulo.z), 6, Color("fff0a0"))
		if P.guia.has("p"): var p = _pt(P.guia.p.x, P.guia.p.z); draw_circle(p, 8, Color("2a1804")); draw_circle(p, 6, Color("ffd14a"))
		if P.jogador: var p = _pt(P.jogador.position.x, P.jogador.position.z); draw_circle(p, 8 + 2 * sin(Time.get_ticks_msec() * 0.006), Color(1, 1, 1, 0.4)); draw_circle(p, 5, Color.WHITE)
func _missoes() -> void:
	topo("Missões"); var v = Estilo.v(6); _rol = Estilo.rola(v, Vector2(640, 440)); cx.add_child(_rol)
	for k in Dados.MISSOES.size():
		var m: Dictionary = Dados.MISSOES[k]; if k > Jogo.missao + 1: break
		var p = Estilo.painel("painel_claro", 18, 10); p.size_flags_horizontal = SIZE_EXPAND_FILL; var q = Estilo.v(2); p.add_child(q); v.add_child(p); v.move_child(p, 0); var feito = k < Jogo.missao; q.add_child(Estilo.rot(("✓ " if feito else "") + m.n, 18, Color("a8f08a") if feito else (Estilo.OURO if k == Jogo.missao else Estilo.FRACO))); if k == Jogo.missao: q.add_child(Estilo.texto(m.d, 560, 15)); q.add_child(Estilo.rot("%d / %d   ·   Prêmio: %s réis" % [mini(Jogo.missao_n, m.q), m.q, Dados.dinheiro(m.r)], 15, Color("ffd76a")))
func _habilidades() -> void:
	topo("Habilidades", "A arma define Q, W e E. A roupa define R, D e F."); var v = Estilo.v(8); _rol = Estilo.rola(v, Vector2(820, 470)); cx.add_child(_rol)
	if Jogo.equip.has("arma"):
		var l = Dados.linha(Jogo.equip.arma.id); var a: Dictionary = Dados.ARMAS[l]; var e: Array = Jogo.escolha.get(l, [0, 0])
		for q in 2:
			var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.rot("QW"[q], 26, Estilo.OURO, false, true)); var ids: Array = a.q if q == 0 else a.w
			for k in 2: h.add_child(_hab(ids[k], int(e[q]) == k, func(): var n = [int(e[0]), int(e[1])]; n[q] = k; Jogo.escolha[l] = n; Som.toca("equipar"); refaz()))
		var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.rot("E", 26, Estilo.OURO, false, true)); h.add_child(_hab(a.e[0 if Jogo.equip.arma.id.ends_with("a") else 1], true, func(): pass))
	var hs = Jogo.habilidades()
	for t in ["R", "D", "F"]: if hs.has(t): var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.rot(t, 26, Estilo.OURO, false, true)); h.add_child(_hab(hs[t], true, func(): pass))
func _hab(id: String, on: bool, f: Callable) -> Control:
	var d: Dictionary = Dados.HAB[id]; var p = Estilo.painel("painel_claro", 18, 10); p.custom_minimum_size = Vector2(370, 92); p.modulate = Color.WHITE if on else Color(0.6, 0.58, 0.62); p.mouse_filter = MOUSE_FILTER_PASS; var h = Estilo.h(10); h.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(h); h.add_child(Estilo.im(Estilo.tex("res://hud/magias/%s.png" % d.ic), 66)); var v = Estilo.v(1); v.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(v); v.add_child(Estilo.rot(d.n, 18, Dados.EL[d.el][0].lightened(0.35))); v.add_child(Estilo.texto(d.d, 262, 14)); v.add_child(Estilo.rot("Recarga %ss · Energia %d%s" % [d.cd, d.get("en", 0), " · Dano %d" % (P.jogador.atk * d.dano) if d.has("dano") else ""], 13, Estilo.FRACO)); p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: f.call()); return p
func _opcoes() -> void:
	topo("Opções"); var o = Jogo.opcoes; var v = Estilo.v(10); v.custom_minimum_size.x = 560; cx.add_child(v)
	for q in [["musica", "Música"], ["sons", "Sons"]]: var h = Estilo.h(12); v.add_child(h); var l = Estilo.rot(q[1], 18); l.custom_minimum_size.x = 170; h.add_child(l); var s = HSlider.new(); s.max_value = 1; s.step = 0.05; s.value = o[q[0]]; s.size_flags_horizontal = SIZE_EXPAND_FILL; s.size_flags_vertical = SIZE_SHRINK_CENTER; s.custom_minimum_size.y = 36; s.value_changed.connect(func(x): o[q[0]] = x; Jogo.guarda_opcoes()); h.add_child(s)
	for q in [["escala", "Resolução 3D", [[0.6, "Baixa"], [0.8, "Média"], [1.0, "Alta"]]], ["fps", "Quadros por segundo", [[30, "30"], [60, "60"], [120, "120"]]], ["sombras", "Sombras", [[false, "Não"], [true, "Sim"]]], ["grama", "Capim", [[false, "Não"], [true, "Sim"]]], ["nomes", "Nomes das criaturas", [[false, "Não"], [true, "Sim"]]]]:
		var h = Estilo.h(8); v.add_child(h); var l = Estilo.rot(q[1], 18); l.custom_minimum_size.x = 210; h.add_child(l); for x in q[2]: h.add_child(Estilo.bot(x[1], func(): o[q[0]] = x[0]; Jogo.guarda_opcoes(); P.mundo.sol.shadow_enabled = o.sombras; refaz(), o[q[0]] == x[0], 16))
	if Jogo.jogando:
		var h = Estilo.h(10); v.add_child(h); h.add_child(Estilo.bot("Salvar agora", func(): P.salva_tudo(); H.avisa("Jogo salvo", Color("a8f08a")), true)); h.add_child(Estilo.bot("Trocar de personagem", func(): P.salva_tudo(); Jogo.jogando = false; get_tree().reload_current_scene())); if not P.toque: h.add_child(Estilo.bot("Sair", func(): P.salva_tudo(); get_tree().quit()))
		var c: Dictionary = Jogo.contagem; v.add_child(Estilo.rot("Tempo jogado %dh%02d · Abates %d · Coletas %d · Mortes %d" % [int(c.segundos / 3600), int(c.segundos / 60) % 60, c.abates, c.coletas, c.mortes], 14, Estilo.FRACO))
		if not P.toque: v.add_child(Estilo.texto("Mouse anda e ataca · Q W E R D F magias (segure para mirar) · 1 poção · 2 comida · Espaço ação · G montaria · H cidade", 560, 14, Estilo.FRACO))
func _morte() -> void:
	cx.add_child(Estilo.rot("Você caiu", 38, Color("ff6a5a"), true, true)); cx.add_child(Estilo.rot("Derrotado por %s" % extra[0] if extra[0] != "" else "", 18, Estilo.TEXTO, true)); if extra[1] != "": cx.add_child(Estilo.rot(extra[1], 17, Color("ffd76a"), true))
	cx.add_child(Estilo.bot("Acordar no Pouso" if Jogo.no_pouso else "Acordar em Porto Ipê", func(): H.fechar(); P.renascer(), true, 21))
