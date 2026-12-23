extends RefCounted
class_name JanelasOficina
# OFICINAS E SERVIÇOS DOS NPCs (shopCraft / craftPlano / shopCozinha / Fornalha / Curandeiro / Teleportador do HTML, src/ui/hud.js).
# A janela só MOSTRA as receitas e o que você tem; o pedido vai ao servidor (servidor/servicos_servidor.gd), que confere materiais, nível,
# martelo e ouro, sorteia a raridade e põe o item na mochila. Abas pela loja (items.json → shops.<loja>): craft com receitas do plano
# (Ferreiro) = FORJA (tipo → classe/conjunto → nível → receita → CRIAR); craft simples (Alquimista, Carpintaria, Tecelagem, Estaleiro,
# Mago Escriba, Fogueira) = PRODUZIR; fundir = FORNALHA (barras, pós, tábuas, couro: 1 vez ou todos).

static func D() -> Dictionary:
	return Dados.tabelas

static func I() -> Dictionary:
	return D().items.items

static func _rotulo(t: String, cor = null, apagado := false) -> Label:
	var l := Label.new()
	l.text = t
	if apagado:
		l.theme_type_variation = "Apagado"
	if cor is Color:
		l.add_theme_color_override("font_color", cor)
	return l

static func _botao(t: String, f: Callable, ligado := false, nome := "") -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 44
	if ligado:
		b.theme_type_variation = "Principal"
	if nome != "":
		b.name = nome
	b.pressed.connect(f)
	return b

static func _linha() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	return h

# os materiais de uma receita: [{ id, qty, has, def }]
static func materiais(inv: Array, need: Dictionary) -> Array:
	var out := []
	for id in need:
		out.append({"id": id, "qty": int(need[id]), "has": Regras.contar_need(D(), inv, id), "def": I().get(id, {})})
	return out

class Producao extends JanelasNpc.Loja:
	var shop := {}
	var F := {"cat": "arma"}   # filtros da forja (como craftF do HTML)
	func _init(j: Jogo, id: String) -> void:
		super(j, id)
		shop = Dados.obter("items").get("shops", {}).get(id, {})
		aba = todas_abas()[0][0] if todas_abas().size() else ""
	func abas_extras() -> Array:
		var out := []
		var rec: Array = JanelasOficina.D().get("crafting", {}).get("recipes", {}).get(str(shop.get("craft", "")), [])
		if rec.any(func(r): return r.get("armaPlano")):
			out.append(["forja", str(shop.get("craftNome", "Forja"))])   # dono 30/10 (HTML 8.427): no Ferreiro a aba se chama Itens
		if rec.any(func(r): return not r.get("armaPlano") and not r.get("guardado")):
			out.append(["produzir", "Produzir"])
		if shop.get("fundir"):
			out.append(["fornalha", str(shop.get("fundirNome", "Fornalha"))])
		if loja == "ferreiro":
			out.append(["reforjar", "Reforjar"])
		if loja in JanelasOficina.D().game.get("destruir", {}).get("lojas", []):
			out.append(["destruir", "Destruir"])
		if shop.get("gemas"):
			out.append_array([["gemas", "Gemas"], ["encantamentos", "Encantamentos"], ["engastar", "Engastar"]])   # como o HTML (Engastar põe gema e encantamento)
		if shop.get("troca"):
			out.append(["trocar", "Trocar"])
		return out
	func conteudo_extra() -> void:
		match aba:
			"forja": _forja()
			"produzir": _produzir()
			"fornalha": _fornalha()
			"reforjar": _reforjar()
			"destruir": _destruir()
			"gemas": _joia("gema")
			"encantamentos": _joia("encantamento")
			"engastar": _engastar()
			"trocar": _trocar()
	# os equipamentos (no corpo e na mochila) para escolher: [[ref, id, meta], …]
	func _equipamentos(so_mochila := false) -> Array:
		var out := []
		if not so_mochila:
			var eq: Dictionary = jogo.itens.get("equipment", {})
			for sl in eq:
				if eq[sl] and JanelasOficina.I().get(eq[sl], {}).get("use") == "equip" and not JanelasOficina.I()[eq[sl]].get("ferramenta"):
					out.append(["eq:" + sl, eq[sl], jogo.itens.get("equipMeta", {}).get(sl)])
		var inv: Array = jogo.itens.get("inventory", [])
		for i in inv.size():
			var s2 = inv[i]
			if s2 is Dictionary and JanelasOficina.I().get(s2.id, {}).get("use") == "equip":
				out.append(["inv:%d" % i, s2.id, s2.get("meta")])
		return out
	func _escolher_item(lista: Array) -> Array:   # a fileira de itens; devolve o escolhido (F.ref)
		var g := HFlowContainer.new()
		corpo.add_child(g)
		var sel := []
		for x in lista:
			if x[0] == F.get("ref"):
				sel = x
		if sel.is_empty() and lista.size():
			sel = lista[0]
			F.ref = sel[0]
		for x in lista:
			var sl := ItensUI.slot(JanelasOficina.I().get(x[1], {}), {"id": x[1], "qty": 1, "meta": x[2]}, 52)
			if x == sel:
				sl.modulate = Color(1.25, 1.25, 1.0)
			var ref: String = x[0]
			sl.name = "item_" + ref.replace(":", "_")
			sl.pressed.connect(func():
				F.ref = ref
				atualizar())
			g.add_child(sl)
		if lista.is_empty():
			corpo.add_child(JanelasOficina._rotulo("Nenhum equipamento.", null, true))
		return sel
	# ---- REFORJAR: troca 1 atributo por outro sorteado no servidor (barras + ouro)
	func _reforjar() -> void:
		corpo.add_child(JanelasOficina._rotulo("Escolha o equipamento e a linha: o servidor sorteia um atributo novo no lugar.", null, true))
		var sel := _escolher_item(_equipamentos())
		if sel.is_empty():
			return
		var custo := Regras.reforjar_custo(JanelasOficina.D(), sel[1])
		var tem := Regras.contar(jogo.itens.get("inventory", []), custo.barra)
		corpo.add_child(JanelasOficina._rotulo("%s — custo: %d× %s (%d/%d) + %d ouro" % [JanelasOficina.I()[sel[1]].name, int(custo.qtd), JanelasOficina.I().get(custo.barra, {}).get("name", custo.barra), tem, int(custo.qtd), int(custo.bronze)], Color("#9fe39f") if tem >= int(custo.qtd) else Color("#ff9b8a")))
		var linhas := ItensUI.linhas_status({}, sel[2])
		var attrs: Array = sel[2].get("attrs", []) if sel[2] is Dictionary else []
		for i in attrs.size():
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			var l := JanelasOficina._rotulo(linhas[i][0] if i < linhas.size() else str(attrs[i]), linhas[i][1] if i < linhas.size() else null)
			l.custom_minimum_size.x = 360
			h.add_child(l)
			var idx := i
			var ref: String = sel[0]
			var b := JanelasOficina._botao("Reforjar", func(): pedir("npc:reforjar", {"ref": ref, "idx": idx}, func(x): return "Atributo novo sorteado!"), false, "reforjar_%d" % i)
			b.disabled = attrs[i].get("conj") or tem < int(custo.qtd) or int(custo.bronze) > int(jogo.itens.get("bronze", 0))
			h.add_child(b)
		if attrs.is_empty():
			corpo.add_child(JanelasOficina._rotulo("Este item não tem atributos para reforjar.", null, true))
	# ---- DESTRUIR: equipamento da mochila → parte dos materiais da receita
	func _destruir() -> void:
		var pct := roundi(float(JanelasOficina.D().game.get("destruir", {}).get("pct", 0.2)) * 100)
		corpo.add_child(JanelasOficina._rotulo("Destrói um equipamento da mochila e devolve %d%% de cada material da receita (o item anterior e a taxa não voltam)." % pct, null, true))
		var sel := _escolher_item(_equipamentos(true))
		if sel.is_empty():
			return
		var dv := Regras.destruir(JanelasOficina.D(), sel[1])
		if dv.is_empty():
			corpo.add_child(JanelasOficina._rotulo("Esse item não tem receita no Ferreiro: não dá para destruir.", Color("#ff9b8a")))
			return
		corpo.add_child(JanelasOficina._rotulo("Volta: " + ", ".join(dv.itens.keys().map(func(id): return "%d× %s" % [int(dv.itens[id]), JanelasOficina.I().get(id, {}).get("name", id)]))))
		var ref: String = sel[0]
		var nome: String = JanelasOficina.I()[sel[1]].name
		var b := JanelasOficina._botao("Destruir %s" % nome, func():
			if F.get("confirma") != ref:
				F.confirma = ref
				atualizar()
				return
			F.erase("confirma")
			pedir("npc:destruir", {"ref": ref}, func(x): return "%s destruído." % nome), false, "destruir")
		if F.get("confirma") == ref:
			b.text = "Confirmar: destruir %s" % nome
		corpo.add_child(b)
	# ---- GEMAS e ENCANTAMENTOS (game.json → gemas.receitas): no molde da janela de criar do Ferreiro (HTML 8.436, dono 31/10 "os das
	# gemas também, mesma coisa") — a régua de NÍVEL, os ícones do nível, e a gema escolhida com os MATERIAIS e o ⚒ CRIAR.
	# game.json → craftGrade.gemasLista true volta a lista de antes.
	func _joia(tipo: String) -> void:
		var Ii := JanelasOficina.I()
		var inv: Array = jogo.itens.get("inventory", [])
		var R: Array = JanelasOficina.D().game.get("gemas", {}).get("receitas", []).filter(func(r): return r.get("tipo") == tipo)
		var faz := func(r) -> bool: return JanelasOficina.materiais(inv, r.need).all(func(x): return x.has >= x.qty)
		if JanelasOficina.D().game.get("craftGrade", {}).get("gemasLista"):
			_joia_lista(R, faz, inv)
			return
		var niveis := []
		for r in R:
			if not int(r.nivel) in niveis:
				niveis.append(int(r.nivel))
		niveis.sort()
		var lv := int(jogo.hud.nivel)
		var ck := "jn_" + tipo
		if not F.get(ck) in niveis:   # abre no nível em que dá para fazer (dono 24/10), senão o maior que você já tem
			var pode := niveis.filter(func(n): return n <= lv and R.any(func(r): return int(r.nivel) == n and faz.call(r)))
			var meu := niveis.filter(func(n): return n <= lv)
			F[ck] = pode[-1] if pode.size() else (meu[-1] if meu.size() else (niveis[0] if niveis.size() else 0))
		var lista: Array = R.filter(func(r): return int(r.nivel) == F[ck])
		var sel = null
		for r in lista:
			if r.out == F.get("js_" + tipo):
				sel = r
		if sel == null and lista.size():
			sel = lista[0]
		F["js_" + tipo] = sel.out if sel else null
		var h3 := JanelasOficina._linha()
		corpo.add_child(h3)
		h3.add_child(JanelasOficina._rotulo("NÍVEL", Tema.OURO))
		for n in niveis:
			var nn: int = n
			var b := JanelasOficina._botao(str(n), func():
				F[ck] = nn
				F["js_" + tipo] = null
				atualizar(), F[ck] == n, "jn_%d" % n)
			b.custom_minimum_size.x = 48
			h3.add_child(b)
		corpo.add_child(JanelasOficina._rotulo("GEMAS" if tipo == "gema" else "ENCANTAMENTOS", Tema.OURO))
		var h4 := HFlowContainer.new()
		corpo.add_child(h4)
		for r in lista:
			var sl := ItensUI.slot(Ii.get(r.out, {}), {"id": r.out, "qty": 1}, 56)
			if r == sel:
				sl.modulate = Color(1.25, 1.25, 1.0)
			var oid: String = r.out
			sl.name = "js_" + oid
			sl.pressed.connect(func():
				F["js_" + tipo] = oid
				atualizar())
			h4.add_child(sl)
		corpo.add_child(JanelasOficina._rotulo(("Gemas encaixam no Engastar: Raro 1, Épico 2 e Heroico 3 encaixes." if tipo == "gema" else "Encantamento: 1 por item (o novo substitui o antigo).") + " As Magias só valem para as classes delas.", null, true))
		if sel == null:
			corpo.add_child(JanelasOficina._rotulo("Nenhuma receita nesse nível.", null, true))
			return
		var d: Dictionary = Ii.get(sel.out, {})
		var h5 := JanelasOficina._linha()
		corpo.add_child(h5)
		var sl2 := ItensUI.slot(d, {"id": sel.out, "qty": 1}, 64)
		var o2: String = sel.out
		sl2.pressed.connect(func(): ItensUI.cartao(self, o2, null))
		h5.add_child(sl2)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h5.add_child(v)
		v.add_child(JanelasOficina._rotulo(str(d.get("name", sel.out))))
		var ds := JanelasOficina._rotulo(str(d.get("desc", "")), null, true)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size.x = 420
		v.add_child(ds)
		var custo := int(sel.get("bronze", 0))
		var sem_ouro := custo > int(jogo.itens.get("bronze", 0))
		corpo.add_child(JanelasOficina._rotulo("MATERIAIS   Custo: %d ouro" % custo, Color("#ff8a7a") if sem_ouro else Tema.OURO))
		var mats := JanelasOficina.materiais(inv, sel.need)
		var g := GridContainer.new()
		g.columns = 2
		corpo.add_child(g)
		for x in mats:
			var hm := JanelasOficina._linha()
			var sm := ItensUI.slot(x.def, {"id": x.id, "qty": 1}, 40)
			var mid: String = x.id
			sm.pressed.connect(func(): ItensUI.cartao(self, mid, null))
			hm.add_child(sm)
			var vm := VBoxContainer.new()
			vm.add_child(JanelasOficina._rotulo(str(x.def.get("name", x.id))))
			var pb := ProgressBar.new()   # a barrinha de quanto você já tem (fj-mn do HTML)
			pb.show_percentage = false
			pb.custom_minimum_size = Vector2(150, 6)
			pb.max_value = 100
			pb.value = minf(100, 100.0 * x.has / maxf(1, x.qty))
			pb.modulate = Color("#9fe39f") if x.has >= x.qty else Color("#e8c25a")
			vm.add_child(pb)
			hm.add_child(vm)
			hm.add_child(JanelasOficina._rotulo("%d/%d" % [x.has, x.qty], Color("#9fe39f") if x.has >= x.qty else Color("#ff9b8a")))
			hm.custom_minimum_size.x = 300
			g.add_child(hm)
		var falta := ""
		for x in mats:
			if x.has < x.qty and falta == "":
				falta = "Falta %s" % x.def.get("name", x.id)
		if falta == "" and sem_ouro:
			falta = "Custo: %d ouro" % custo
		var h6 := JanelasOficina._linha()
		corpo.add_child(h6)
		var nome: String = d.get("name", sel.out)
		var b6 := JanelasOficina._botao("⚒ CRIAR", func():
			pedir("npc:joia", {"out": o2}, func(_x): return "Criou %s!" % nome), true, "joia_" + o2)
		b6.disabled = falta != ""
		b6.custom_minimum_size.x = 180
		h6.add_child(b6)
		h6.add_child(JanelasOficina._rotulo(falta, Color("#ff8a7a")))
	func _joia_lista(R: Array, faz: Callable, inv: Array) -> void:   # a lista de antes (craftGrade.gemasLista)
		for r in R:
			var d: Dictionary = JanelasOficina.I().get(r.out, {})
			var mats := JanelasOficina.materiais(inv, r.need)
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			var out_id: String = r.out
			var sl := ItensUI.slot(d, {"id": r.out, "qty": 1}, 48)
			sl.pressed.connect(func(): ItensUI.cartao(self, out_id, null))
			h.add_child(sl)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.custom_minimum_size.x = 420
			h.add_child(v)
			v.add_child(JanelasOficina._rotulo("%s  (%d ouro)" % [d.get("name", r.out), int(r.get("bronze", 0))]))
			v.add_child(JanelasOficina._rotulo(" · ".join(mats.map(func(x): return "%s %d/%d" % [x.def.get("name", x.id), x.has, x.qty])), Color("#9fe39f") if faz.call(r) else Color("#ff9b8a")))
			var nome: String = d.get("name", r.out)
			var b := JanelasOficina._botao("Criar", func(): pedir("npc:joia", {"out": out_id}, func(_x): return "Criou %s!" % nome), false, "joia_" + out_id)
			b.disabled = not faz.call(r) or int(r.get("bronze", 0)) > int(jogo.itens.get("bronze", 0))
			h.add_child(b)
	# ---- ENGASTAR (como o HTML): escolhe o item, encaixa gemas (pela raridade) e aplica 1 encantamento — encaixar por cima destrói o que estava
	func _engastar() -> void:
		var Ii := JanelasOficina.I()
		var sel := _escolher_item(_equipamentos())
		if sel.is_empty():
			return
		var meta = sel[2]
		var inv: Array = jogo.itens.get("inventory", [])
		var gemas_inv := []
		var enc_inv := []
		for s2 in inv:
			if s2 is Dictionary and Ii.get(s2.id, {}).get("gema") and not s2.id in gemas_inv:
				gemas_inv.append(s2.id)
			if s2 is Dictionary and Ii.get(s2.id, {}).get("encant") and not s2.id in enc_inv:
				enc_inv.append(s2.id)
		var ref: String = sel[0]
		var n := Regras.encaixes(JanelasOficina.D(), meta)
		var rar := str(meta.get("rarity", "Comum")) if meta is Dictionary and meta.get("rarity") else "Comum"
		corpo.add_child(JanelasOficina._rotulo("%s · %s · %d encaixe(s) de gema · %s" % [Ii.get(sel[1], {}).get("name", sel[1]), rar, n, "equipado" if ref.begins_with("eq:") else "mochila"], Tema.OURO))
		if n == 0:
			corpo.add_child(JanelasOficina._rotulo("Só itens Raro (1), Épico (2) e Heroico (3) têm encaixe de gema.", null, true))
		var gs: Array = meta.get("gemas", []) if meta is Dictionary else []
		var AT: Dictionary = JanelasOficina.D().game.get("atributos", {})
		for i in n:
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			var atual = gs[i] if i < gs.size() else null
			var gn := "vazio"
			if atual and Ii.get(atual, {}).get("gema") is Dictionary:
				var gm: Dictionary = Ii[atual].gema
				gn = "%s (+%s %s)" % [Ii[atual].name, (str(snappedf(float(gm.get("v", 0)) * 100, 0.1)) + "%").replace(".", ","), AT.get(str(gm.get("k", "")), {}).get("nome", "")]
			elif atual:
				gn = str(Ii.get(atual, {}).get("name", atual))
			h.add_child(JanelasOficina._rotulo("◆ " + gn))
			if gemas_inv.is_empty():
				h.add_child(JanelasOficina._rotulo("Sem gemas na mochila", null, true))
			for gid in gemas_inv:
				var idx := i
				var g2: String = gid
				var sl := ItensUI.slot(Ii[gid], {"id": gid, "qty": Regras.contar(inv, gid)}, 44)
				sl.name = "gema_%d_%s" % [i, gid]
				sl.pressed.connect(func(): pedir("npc:engastar", {"ref": ref, "idx": idx, "gema": g2}, func(_x): return "Gema encaixada: %s." % Ii[g2].name))
				h.add_child(sl)
		var atual2 = meta.get("encant") if meta is Dictionary else null
		var he := JanelasOficina._linha()
		corpo.add_child(he)
		he.add_child(JanelasOficina._rotulo("✦ " + (str(Ii.get(atual2, {}).get("name", atual2)) if atual2 else "Sem encantamento"), Color("#b98cff")))
		if enc_inv.is_empty():
			he.add_child(JanelasOficina._rotulo("Sem encantamentos na mochila", null, true))
		for eid in enc_inv:
			var e2: String = eid
			var sl2 := ItensUI.slot(Ii[eid], {"id": eid, "qty": Regras.contar(inv, eid)}, 44)
			sl2.name = "encant_" + eid
			sl2.pressed.connect(func(): pedir("npc:encantarItem", {"ref": ref, "enc": e2}, func(_x): return "Encantamento aplicado: %s." % Ii[e2].name))
			he.add_child(sl2)
		corpo.add_child(JanelasOficina._rotulo("Encaixar por cima destrói a gema ou o encantamento que estava lá.", null, true))
	# ---- TROCADOR: material de Aerith ⇄ Karun do mesmo nível, 1 por 1
	func _trocar() -> void:
		var inv: Array = jogo.itens.get("inventory", [])
		var pares: Array = JanelasOficina.D().game.get("trocaMateriais", {}).get("pares", [])
		var algum := false
		for k in pares.size():
			var p: Dictionary = pares[k]
			for dir in [["ae", p.aerith, p.karun], ["ka", p.karun, p.aerith]]:
				var n := Regras.contar(inv, dir[1])
				if n <= 0:
					continue
				algum = true
				var h := JanelasOficina._linha()
				corpo.add_child(h)
				h.add_child(ItensUI.slot(JanelasOficina.I().get(dir[1], {}), {"id": dir[1], "qty": n}, 44))
				h.add_child(JanelasOficina._rotulo("→", null))
				h.add_child(ItensUI.slot(JanelasOficina.I().get(dir[2], {}), {"id": dir[2], "qty": 1}, 44))
				var l := JanelasOficina._rotulo("%s → %s" % [JanelasOficina.I().get(dir[1], {}).get("name", dir[1]), JanelasOficina.I().get(dir[2], {}).get("name", dir[2])])
				l.custom_minimum_size.x = 300
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(l)
				var kk := k
				var dd: String = dir[0]
				h.add_child(JanelasOficina._botao("1", func(): pedir("npc:trocar", {"par": kk, "dir": dd, "n": 1}, func(x): return "Trocou %d." % int(x.qtd)), false, "trocar_%d_%s" % [k, dd]))
				h.add_child(JanelasOficina._botao("Todos (%d)" % n, func(): pedir("npc:trocar", {"par": kk, "dir": dd, "n": "todos"}, func(x): return "Trocou %d." % int(x.qtd))))
		if not algum:
			corpo.add_child(JanelasOficina._rotulo("Nada para trocar: traga materiais de monstros de Aerith ou de Karun.", null, true))
	func _prof(id: String) -> int:
		var p = jogo.itens.get("professions", {})
		return int(p.get(id, {}).get("level", 1)) if p is Dictionary else 1
	func pedir(t: String, m: Dictionary, ok_msg: Callable) -> void:
		m.loja = loja
		var x := await Rede.pedir(t, m)
		if x.has("erro"):
			jogo.avisar(str(x.erro))
			return
		jogo.avisar(str(ok_msg.call(x)))
		var pf = x.get("prof")
		if pf is Dictionary and int(pf.get("subiu", 0)) > 0:
			jogo.avisar("%s subiu para o nível %d!" % [str(pf.id).capitalize(), int(pf.nivel)])
		if is_instance_valid(self):
			atualizar()
	# ---- PRODUZIR: receitas simples (lista com materiais e o botão)
	func _produzir() -> void:
		var inv: Array = jogo.itens.get("inventory", [])
		var rec: Array = JanelasOficina.D().crafting.recipes.get(str(shop.craft), []).filter(func(r): return not r.get("armaPlano") and not r.get("guardado"))
		rec.sort_custom(func(a, b): return int(a.get("nivelCraft", a.get("nivelPers", 1))) < int(b.get("nivelCraft", b.get("nivelPers", 1))))
		for r in rec:
			var d: Dictionary = JanelasOficina.I().get(r.out, {})
			var mats := JanelasOficina.materiais(inv, r.need)
			var nc := int(r.get("nivelCraft", 1))
			var lv := _prof(str(r.get("profissao", "")))
			var falta_nv: bool = r.get("nivelCraft") != null and lv < nc
			var falta_pers: bool = r.get("nivelPers") != null and int(jogo.hud.nivel) < int(r.nivelPers)
			var falta_ouro: bool = int(r.get("bronze", 0)) > int(jogo.itens.get("bronze", 0))
			var pode: bool = mats.all(func(x): return x.has >= x.qty) and not falta_nv and not falta_pers and not falta_ouro
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			var sl := ItensUI.slot(d, {"id": r.out, "qty": int(r.get("qty", 1))}, 52)
			var out_id: String = r.out
			sl.pressed.connect(func(): ItensUI.cartao(self, out_id, null))
			h.add_child(sl)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.custom_minimum_size.x = 420
			h.add_child(v)
			var extra := ""
			if r.get("nivelCraft") != null:
				extra += "  %s Nv %d" % [str(r.get("profissao", "")).capitalize(), nc]
			if r.get("nivelPers") != null:
				extra += "  Nível %d" % int(r.nivelPers)
			if r.get("bronze"):
				extra += "  Custo: %d ouro" % int(r.bronze)
			v.add_child(JanelasOficina._rotulo("%s ×%d%s" % [d.get("name", r.get("name", r.out)), int(r.get("qty", 1)), extra], Color("#ff8a7a") if falta_nv or falta_pers or falta_ouro else null))
			v.add_child(JanelasOficina._rotulo(" · ".join(mats.map(func(x): return "%s %d/%d" % [x.def.get("name", x.id), x.has, x.qty])), Color("#9fe39f") if mats.all(func(x): return x.has >= x.qty) else Color("#ff9b8a")))
			var rid: String = r.id
			var nome: String = d.get("name", r.out)
			var b := JanelasOficina._botao("Produzir", func(): pedir("npc:produzir", {"receita": rid}, func(x): return "Produzido: %d× %s." % [int(x.get("qtd", 1)), nome]), false, "produzir_" + rid)
			b.disabled = not pode
			h.add_child(b)
	# ---- FORNALHA: recipes.fundicao do tipo da loja (abas por tipo quando game.json → fornalhaAbas.todas)
	func _fornalha() -> void:
		var inv: Array = jogo.itens.get("inventory", [])
		var FA = JanelasOficina.D().game.get("fornalhaAbas")
		var tipos := [str(shop.fundir)]
		if FA is Dictionary and FA.get("todas") and not shop.get("fundirSo"):
			tipos = FA.get("abas", []).map(func(a): return str(a.tipo))
		if not F.has("tipo") or not F.tipo in tipos:
			F.tipo = str(shop.fundir) if str(shop.fundir) in tipos else tipos[0]
		if tipos.size() > 1:
			var h0 := JanelasOficina._linha()
			corpo.add_child(h0)
			for a in FA.get("abas", []):
				var t: String = a.tipo
				h0.add_child(JanelasOficina._botao(str(a.get("nome", t)), func():
					F.tipo = t
					atualizar(), F.tipo == t))
		for r in JanelasOficina.D().crafting.recipes.get("fundicao", []):
			if str(r.get("tipo", "minerio")) != F.tipo:
				continue
			var d: Dictionary = JanelasOficina.I().get(r.out, {})
			var mats := JanelasOficina.materiais(inv, r.need)
			var vezes := 999999
			for x in mats:
				vezes = mini(vezes, int(x.has) / int(x.qty))
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			h.add_child(ItensUI.slot(d, {"id": r.out, "qty": int(r.get("qty", 1))}, 52))
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.custom_minimum_size.x = 380
			h.add_child(v)
			v.add_child(JanelasOficina._rotulo(str(d.get("name", r.name))))
			v.add_child(JanelasOficina._rotulo(" · ".join(mats.map(func(x): return "%s %d/%d" % [x.def.get("name", x.id), x.has, x.qty])), Color("#9fe39f") if vezes > 0 else Color("#ff9b8a")))
			var rid: String = r.id
			var nome: String = d.get("name", r.out)
			# dono 30/10 (HTML 8.425): a fundição pede o nível do Ferreiro (o mesmo da forja) — crafting.json → fundicao.nivelCraft
			var PN := {"ferreiro": "Ferreiro", "carpinteiro": "Carpinteiro", "alquimista": "Alquimista", "coureiro": "Coureiro"}
			var plv := _prof(str(r.get("profissao", "")))
			var nc := int(r.get("nivelCraft", 0))
			if nc:
				v.add_child(JanelasOficina._rotulo("%s Nv %d (você: %d)" % [PN.get(r.get("profissao"), str(r.get("profissao", ""))), nc, plv], Color("#5fd36a") if plv >= nc else Color("#ff8a7a")))
			var b1 := JanelasOficina._botao("CRIAR", func(): pedir("npc:fundir", {"receita": rid, "vezes": 1}, func(x): return "Fundição: +%d %s." % [int(x.qtd), nome]), false, "fundir_" + rid)
			b1.disabled = vezes <= 0 or plv < nc
			h.add_child(b1)
			var b2 := JanelasOficina._botao("Todos (%d)" % maxi(0, vezes), func(): pedir("npc:fundir", {"receita": rid, "vezes": "todos"}, func(x): return "Fundição: +%d %s." % [int(x.qtd), nome]))
			b2.disabled = vezes <= 1 or plv < nc
			h.add_child(b2)
	# ---- FORJA do Ferreiro: tipo → classe/conjunto → nível → receita → CRIAR (raridade e atributos sorteados no servidor)
	func _forja() -> void:
		var Dd := JanelasOficina.D()
		var Ii := JanelasOficina.I()
		var ch := {"classId": jogo.classe, "level": int(jogo.hud.nivel), "equipment": jogo.itens.get("equipment", {}), "inventory": jogo.itens.get("inventory", [])}
		var inv: Array = jogo.itens.get("inventory", [])
		var recs: Array = Dd.crafting.recipes.get(str(shop.craft), []).filter(func(r): return r.get("armaPlano"))
		var CLS: Array = Dd.classes.classes
		var flv := _prof("ferreiro")
		var cat_de := func(r) -> String: return str(Ii.get(r.out, {}).get("grupo", "arma"))
		var da_cat: Array = recs.filter(func(r): return cat_de.call(r) == F.cat)
		var subs := []
		if F.cat == "arma":
			for c in CLS:
				if c.get("habilitada") != false and not c.get("armasDe") and not c.get("inicial"):
					subs.append([c.id, c.name])
		else:
			var vis := {}
			for r in da_cat:
				var cj = Ii[r.out].get("conjunto")
				if cj != null and not vis.has(cj):
					vis[cj] = true
					subs.append([cj, str(Ii[r.out].get("conjuntoNome", cj))])
		var chave := "classe" if F.cat == "arma" else "sub_" + str(F.cat)
		if not subs.any(func(s): return s[0] == F.get(chave)):
			var base := Classes.base(Dd, jogo.classe)
			for c in CLS:
				if c.id == base and c.get("armasDe"):
					base = c.armasDe
			F[chave] = base if F.cat == "arma" else (subs[0][0] if subs.size() else null)
		var do_sub := func(r) -> bool: return Ii[r.out].get("class") == F[chave] if F.cat == "arma" else Ii[r.out].get("conjunto") == F[chave]
		var niveis := []
		for r in da_cat:
			if do_sub.call(r) and not int(r.nivel) in niveis:
				niveis.append(int(r.nivel))
		niveis.sort()
		if not F.get("nivel") in niveis:
			F.nivel = niveis[0] if niveis.size() else 0
		var lista: Array = da_cat.filter(func(r): return int(r.nivel) == F.nivel and do_sub.call(r))
		var sel = null
		for r in lista:
			if r.id == F.get("sel"):
				sel = r
		if sel == null and lista.size():
			sel = lista[0]
		F.sel = sel.id if sel else null
		# tipo
		var h1 := JanelasOficina._linha()
		corpo.add_child(h1)
		for par in [["arma", "Arma"], ["armadura", "Armadura"], ["acessorio", "Acessório"], ["ferramenta", "Ferramenta"]]:
			var k: String = par[0]
			h1.add_child(JanelasOficina._botao(par[1], func():
				F.cat = k
				F.sel = null
				atualizar(), F.cat == k, "cat_" + k))
		h1.add_child(JanelasOficina._rotulo("  Ferreiro Nv %d" % flv, Tema.OURO))
		# classe / conjunto
		var h2 := HFlowContainer.new()
		corpo.add_child(h2)
		for s in subs:
			var k2 = s[0]
			h2.add_child(JanelasOficina._botao(str(s[1]), func():
				F[chave] = k2
				F.sel = null
				atualizar(), F[chave] == k2))
		# nível
		var h3 := JanelasOficina._linha()
		corpo.add_child(h3)
		h3.add_child(JanelasOficina._rotulo("Nível:", null, true))
		for n in Coleta.FAIXAS:
			var nn: int = n
			var b := JanelasOficina._botao(str(n), func():
				F.nivel = nn
				F.sel = null
				atualizar(), F.nivel == n)
			b.custom_minimum_size.x = 48
			b.disabled = not n in niveis
			h3.add_child(b)
		# receitas
		var h4 := HFlowContainer.new()
		corpo.add_child(h4)
		for r in lista:
			var d: Dictionary = Ii[r.out]
			var sl := ItensUI.slot(d, {"id": r.out, "qty": 1}, 56)
			if r == sel:
				sl.modulate = Color(1.25, 1.25, 1.0)
			if int(r.get("nivelCraft", 1)) > flv:
				sl.modulate.a = 0.5
			var rid: String = r.id
			sl.pressed.connect(func():
				F.sel = rid
				atualizar())
			h4.add_child(sl)
		if sel == null:
			corpo.add_child(JanelasOficina._rotulo("Escolha uma receita.", null, true))
			return
		# detalhe da receita escolhida
		var d2: Dictionary = Ii[sel.out]
		var nc := int(sel.get("nivelCraft", 1))
		var mats := JanelasOficina.materiais(inv, sel.need)
		var mf := Regras.martelo_falta(Dd, ch, sel)
		var taxa := Regras.taxa_craft(Dd, sel)
		var sem_ouro := taxa > int(jogo.itens.get("bronze", 0))
		var bonus := minf(3, 1 + maxf(0, flv - nc) * 0.05)
		var h5 := JanelasOficina._linha()
		corpo.add_child(h5)
		var sl2 := ItensUI.slot(d2, {"id": sel.out, "qty": 1}, 64)
		var oid: String = sel.out
		sl2.pressed.connect(func(): ItensUI.cartao(self, oid, null))
		h5.add_child(sl2)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h5.add_child(v)
		v.add_child(JanelasOficina._rotulo("%s — Nv %d" % [d2.get("name", sel.out), int(d2.get("level", 1))]))
		v.add_child(JanelasOficina._rotulo("Ferreiro Nv %d (você: %d)" % [nc, flv], Color("#5fd36a") if flv >= nc else Color("#ff8a7a")))
		if Dd.game.get("martelo", {}).get("exigido"):
			v.add_child(JanelasOficina._rotulo(mf if mf != "" else "Martelo equipado ✓", Color("#ff8a7a") if mf != "" else Color("#5fd36a")))
		v.add_child(JanelasOficina._rotulo("Ferramenta: sem raridade." if d2.get("ferramenta") else "Chance de raridade: +%d%% (sobe 5%% por nível de Ferreiro acima do item)" % roundi((bonus - 1) * 100), null, true))
		corpo.add_child(JanelasOficina._rotulo("MATERIAIS" + ("   Taxa: %d ouro" % taxa if taxa else ""), Color("#ff8a7a") if sem_ouro else Tema.OURO))
		var g := GridContainer.new()
		g.columns = 2
		corpo.add_child(g)
		for x in mats:
			var hm := JanelasOficina._linha()
			hm.add_child(ItensUI.slot(x.def, {"id": x.id, "qty": 1}, 40))
			hm.add_child(JanelasOficina._rotulo("%s  %d/%d" % [x.def.get("name", x.id), x.has, x.qty], Color("#9fe39f") if x.has >= x.qty else Color("#ff9b8a")))
			hm.custom_minimum_size.x = 300
			g.add_child(hm)
		var falta := ""
		if flv < nc:
			falta = "Precisa Ferreiro Nv %d" % nc
		elif mf != "":
			falta = mf
		elif sem_ouro:
			falta = "Taxa do craft: %d ouro (você tem %d)" % [taxa, int(jogo.itens.get("bronze", 0))]
		else:
			for x in mats:
				if x.has < x.qty and falta == "":
					falta = "Falta %d %s" % [x.qty - x.has, x.def.get("name", x.id)]
		var h6 := JanelasOficina._linha()
		corpo.add_child(h6)
		var sid: String = sel.id
		var b6 := JanelasOficina._botao("⚒ CRIAR", func(): pedir("npc:produzir", {"receita": sid}, func(x): return "Criou %s%s!" % [Ii.get(x.out, {}).get("name", x.out), (" (%s)" % x.rarity) if x.get("rarity") else ""]), true, "criar")
		b6.disabled = falta != ""
		b6.custom_minimum_size.x = 180
		h6.add_child(b6)
		h6.add_child(JanelasOficina._rotulo(falta, Color("#ff8a7a")))

# ---- CURANDEIRO: curar (o preço o servidor conta pelo que falta) e as bênçãos do padre
class Curandeiro extends Janela:
	var jogo: Jogo
	var loja := ""
	func _init(j: Jogo, id: String) -> void:
		var shop: Dictionary = Dados.obter("items").get("shops", {}).get(id, {})
		super(str(shop.get("name", id)))
		jogo = j
		loja = id
	func montar() -> void:
		var shop: Dictionary = Dados.obter("items").get("shops", {}).get(loja, {})
		corpo.add_child(JanelasOficina._rotulo("Ouro: %d" % int(jogo.itens.get("bronze", 0)), Tema.OURO))
		if shop.get("heal"):
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			h.add_child(JanelasOficina._botao("Curar vida e mana", func(): _pedir("npc:pagar", {"servico": "curar"}, func(x): return "Curado por %d ouro." % int(x.pago)), true, "curar"))
			h.add_child(JanelasOficina._rotulo("O preço depende do que falta.", null, true))
		if shop.get("bencao"):
			var B: Dictionary = JanelasOficina.D().game.get("bencaoPadre", {})
			var P: Dictionary = JanelasOficina.D().game.get("pergaminhosBuff", {})
			corpo.add_child(JanelasOficina._rotulo("Bênçãos (%d min — o mesmo bônus do pergaminho; o mesmo tipo renova)" % int(B.get("duracaoMin", 30)), null, true))
			var g := GridContainer.new()
			g.columns = 2
			corpo.add_child(g)
			for k in B.get("precos", {}):
				var kk: String = k
				var nome := str(P.get(k, {}).get("nome", k)).replace("Pergaminho de", "Bênção de")
				var b := JanelasOficina._botao("%s — %d ouro" % [nome, int(B.precos[k])], func(): _pedir("npc:bencao", {"perg": kk}, func(x): return "%s por %d min." % [x.buff.nome, int(x.segundos) / 60]), false, "bencao_" + kk)
				b.custom_minimum_size.x = 300
				g.add_child(b)
	func _pedir(t: String, m: Dictionary, ok_msg: Callable) -> void:
		m.loja = loja
		var x := await Rede.pedir(t, m)
		jogo.avisar(str(x.erro) if x.has("erro") else ok_msg.call(x))
		if is_instance_valid(self):
			atualizar()

# ---- MESTRE DE MONTARIA (shopMontaria do HTML): consertar o veículo, o estado agora e as montarias/veículos (data/game.json → vehicles) —
# comprar a que se compra (npc:montaria); Cavalo e Burro vêm das missões, carroças e carros da Carpintaria. O servidor confere e cobra.
class Montaria extends Janela:
	var jogo: Jogo
	var loja := ""
	func _init(j: Jogo, id: String) -> void:
		super(str(Dados.obter("items").get("shops", {}).get(id, {}).get("name", "Mestre do Estábulo")))
		jogo = j
		loja = id
	func montar() -> void:
		var G: Dictionary = JanelasOficina.D().game
		var it: Dictionary = jogo.itens
		corpo.add_child(JanelasOficina._rotulo("Ouro: %d" % int(it.get("bronze", 0)), Tema.OURO))
		var shop: Dictionary = Dados.obter("items").get("shops", {}).get(loja, {})
		if shop.get("items", []).size():   # HTML 8.443: o Mestre do Estábulo também vende os animais da fazenda (e a ração)
			corpo.add_child(JanelasOficina._rotulo(str(shop.get("comprarNome", "Comprar")), Tema.OURO))
			var ga := GridContainer.new()
			ga.columns = 2
			corpo.add_child(ga)
			for iid in shop.items:
				var d0: Dictionary = JanelasOficina.I().get(iid, {})
				if d0.is_empty():
					continue
				var h0 := JanelasOficina._linha()
				h0.add_child(ItensUI.slot(d0, {"id": iid, "qty": 1}, 40))
				var ii: String = iid
				h0.add_child(JanelasOficina._botao("%s — %d" % [d0.get("name", iid), int(d0.get("price", 0))], func(): _pedir("loja:comprar", {"itemId": ii, "qtd": 1}, func(_x): return "Comprou 1× %s." % d0.get("name", ii)), false, "comprar_" + ii))
				ga.add_child(h0)
			corpo.add_child(JanelasOficina._rotulo("Montarias e veículos", Tema.OURO))
		var wear := roundi(float(it.get("vehicleWear", 1)) * 100)
		if wear < 100:
			var custo := maxi(1, roundi((100 - wear) * float(G.get("vehicleWear", {}).get("repairCostPerPct", 0.06))))
			corpo.add_child(JanelasOficina._botao("Consertar veículo (%d%% → 100%%, %d ouro)" % [wear, custo], func(): _pedir("npc:pagar", {"servico": "consertar"}, func(_x): return "Veículo consertado."), true, "consertar"))
		var cur = it.get("vehicle")
		var nome_cur := "a pé"
		for v in G.get("vehicles", []):
			if v.get("id") == cur:
				nome_cur = str(v.name)
		corpo.add_child(JanelasOficina._rotulo("Agora: %s • estado %d%%. A pé cabe 1 pacote e anda 25%% mais devagar com ele; em veículo não pesa." % [nome_cur, wear], null, true))
		corpo.add_child(JanelasOficina._rotulo("Cavalo e Burro vêm das missões. As carroças e carros são feitos na Carpintaria com Tronco Energizado (cai do raio nas árvores): quanto maior o veículo, mais troncos.", null, true))
		var inv: Array = it.get("inventory", [])
		for v in G.get("vehicles", []).filter(func(x): return x.get("item")):
			var idef: Dictionary = JanelasOficina.I().get(v.item, {})
			var tem: bool = Regras.contar(inv, v.item) > 0 or v.id in it.get("veiculos", [])
			var trava: bool = int(jogo.hud.nivel) < int(v.get("level", 1))
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			h.add_child(ItensUI.slot(idef, {"id": v.item, "qty": 1}, 44))
			var l := JanelasOficina._rotulo("%s • %d pacote(s) • vel. ×%s%s" % [v.name, int(v.get("packages", 0)), str(v.get("speedMult", 1)), (" • Nv %d" % int(v.level)) if int(v.get("level", 1)) > 1 else ""])
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.custom_minimum_size.x = 360
			h.add_child(l)
			if tem:
				h.add_child(JanelasOficina._rotulo("já tem", null, true))
			elif v.get("obter") == "missao":
				h.add_child(JanelasOficina._rotulo("vem de missão", null, true))
			elif v.get("obter") == "craft":
				h.add_child(JanelasOficina._rotulo("Carpintaria", null, true))
			else:
				var vid: String = v.id
				var vn: String = v.name
				var b := JanelasOficina._botao("Comprar (%d)" % int(idef.get("price", 0)), func(): _pedir("npc:montaria", {"veiculo": vid}, func(_x): return "%s comprado! Use pelo inventário." % vn), false, "montaria_" + vid)
				b.disabled = trava
				h.add_child(b)
	func _pedir(t: String, m: Dictionary, ok_msg: Callable) -> void:
		m.loja = loja
		var x := await Rede.pedir(t, m)
		jogo.avisar(str(x.erro) if x.has("erro") else ok_msg.call(x))
		if is_instance_valid(self):
			atualizar()

# ---- TELEPORTADOR de região: escolhe a região (o servidor confere se está perto e leva)
class Teleporte extends Janela:
	var jogo: Jogo
	func _init(j: Jogo) -> void:
		super("Teleportador")
		jogo = j
	func montar() -> void:
		var P: Dictionary = JanelasOficina.D().game.get("teleporteRegioes", {})
		corpo.add_child(JanelasOficina._rotulo("Viagem para o Teleportador de qualquer região: %d ouro." % int(P.get("preco", 30)), Tema.OURO))
		var aqui: String = jogo.mundo.mapa.regiao(jogo.heroi.pos().x, jogo.heroi.pos().y) if jogo.mundo else ""
		var g := GridContainer.new()
		g.columns = 3
		corpo.add_child(g)
		for rid in JanelasOficina.D().get("cities", {}).get("teleportadores", {}).get("pos", {}):
			var r := Combate.reg(JanelasOficina.D(), rid)
			var id: String = rid
			var b := JanelasOficina._botao(str(r.get("name", rid)), func(): jogo.teleportar(id, aqui), false, "tp_" + id)
			b.disabled = rid == aqui
			b.custom_minimum_size.x = 250
			g.add_child(b)

# a cidade mais perto do herói (a mesma conta do servidor: ServicosServidor.cidade_aqui)
static func cidade_do(jogo: Jogo) -> String:
	return ServicosServidor.cidade_aqui({"ultMundo": {"x": jogo.heroi.pos().x, "y": jogo.heroi.pos().y}}, {})

# ---- MÁQUINA DE PACOTES: os pacotes desta cidade (receita), produzir (poucos segundos), retirar quando pronto
class Pacotes extends Janela:
	var jogo: Jogo
	var loja := ""
	func _init(j: Jogo, id: String) -> void:
		super("Máquina de Pacotes")
		jogo = j
		loja = id
	var sel := ""   # o pacote com as rotas abertas
	var _t := 0.0
	func _process(d: float) -> void:   # o relógio da fila (de segundo em segundo enquanto algo embala)
		_t += d
		if _t < 1.0:
			return
		_t = 0.0
		var ag := int(Time.get_unix_time_from_system() * 1000)
		if jogo.itens.get("pkgQueue", []).any(func(x): return int(x.ready) > ag - 1500):
			atualizar()
	func montar() -> void:
		var Dd := JanelasOficina.D()
		var aqui := JanelasOficina.cidade_do(jogo)
		var inv: Array = jogo.itens.get("inventory", [])
		corpo.add_child(JanelasOficina._rotulo("%s — entregue em qualquer Guilda de Transportes de outra cidade (quanto mais longe, mais paga). Ouro: %d" % [Combate.reg(Dd, aqui).get("name", aqui), int(jogo.itens.get("bronze", 0))], Tema.OURO))
		var q: Array = jogo.itens.get("pkgQueue", [])
		var ag := int(Time.get_unix_time_from_system() * 1000)
		for x in q:
			var pk := {}
			for p in Dd.packages.packages:
				if p.id == x.pkg:
					pk = p
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			var pronto := int(x.ready) <= ag
			h.add_child(JanelasOficina._rotulo("📦 %s — %s" % [pk.get("name", x.pkg), "pronto!" if pronto else "embalando… %d s" % ceili((int(x.ready) - ag) / 1000.0)], Color("#9fe39f") if pronto else null))
			var pid: String = x.pkg
			var b := JanelasOficina._botao("Retirar", func(): _pedir("npc:pacoteRetirar", {"pkg": pid}, func(r): return "Pacote %s pronto: entregue em qualquer Guilda de Transportes de outra cidade. Teleporte bloqueado enquanto carregar." % r.nome), true, "retirar_" + pid)
			b.disabled = not pronto
			h.add_child(b)
		var lista := RegrasPacotes.da_maquina(Dd, aqui)
		if lista.is_empty():
			corpo.add_child(JanelasOficina._rotulo("Esta cidade não produz pacotes.", null, true))
		for p in lista:
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.custom_minimum_size.x = 460
			h.add_child(v)
			v.add_child(JanelasOficina._rotulo("%s  (dificuldade %d · custo %d ouro)" % [p.name, int(p.get("difficulty", 1)), int(p.get("costGold", 0))]))
			var pode := true
			if p.get("receita", []).size():
				var cf := RegrasPacotes.confere(p, inv)
				pode = cf.ok
				v.add_child(JanelasOficina._rotulo(" · ".join(cf.linhas.map(func(l): return "%s %d/%d" % ["Peixe" if l.get("grupo") == "peixe" else JanelasOficina.I().get(l.get("item"), {}).get("name", l.get("item")), int(l.tem), int(l.qtd)])), Color("#9fe39f") if cf.ok else Color("#ff9b8a")))
			else:
				var tem := 0
				for s in inv:
					if s is Dictionary and s.get("meta") == null and ServicosServidor.insumo(s.id):
						tem += int(s.get("qty", 1))
				pode = tem >= int(p.get("inputs", 0))
				v.add_child(JanelasOficina._rotulo("Insumos (colheita, produtos, recursos): %d/%d" % [tem, int(p.get("inputs", 0))], Color("#9fe39f") if pode else Color("#ff9b8a")))
			var pid2: String = p.id
			var nome: String = p.name
			var br := JanelasOficina._botao("Rotas", func():
				sel = "" if sel == pid2 else pid2
				atualizar(), sel == pid2, "rotas_" + pid2)
			h.add_child(br)
			if sel == pid2:   # ROTAS com o valor de cada uma (HTML 8.443/8.445: distância × zona do destino); tocar escolhe o destino e a seta leva até lá
				var ZN := {"verde": "paz", "amarela": "neutra", "vermelha": "PvP"}
				var rotas := []
				for r in RegrasPacotes.cidades_entrega(Dd):
					if r == aqui:
						continue
					var val = RegrasPacotes.valor_ouro(Dd, p, aqui, r)
					if val != null:
						rotas.append([int(val), r, RegrasPacotes.viagem(Dd, aqui, r)])
				rotas.sort_custom(func(a, b): return a[0] > b[0])
				var gr := GridContainer.new()
				gr.columns = 2
				v.add_child(gr)
				for rt in rotas:
					var rid: String = rt[1]
					var esc: bool = jogo.guia.pacote_destino == rid
					var bt := JanelasOficina._botao("%s%s — %d ouro (%s, zona %s)" % ["➜ " if esc else "", Combate.reg(Dd, rid).get("name", rid), rt[0], rt[2].get("rota", ""), ZN.get(rt[2].get("zona"), str(rt[2].get("zona", "?")))], func():
						jogo.guia.pacote_destino = "" if jogo.guia.pacote_destino == rid else rid
						jogo.avisar("Destino do pacote: %s — siga a seta até a Guilda de Transportes." % Combate.reg(Dd, rid).get("name", rid) if jogo.guia.pacote_destino != "" else "Destino do pacote apagado.")
						atualizar(), esc, "rota_" + rid)
					bt.custom_minimum_size.x = 300
					gr.add_child(bt)
			var b2 := JanelasOficina._botao("Produzir", func(): _pedir("npc:pacoteProduzir", {"pkg": pid2}, func(r): return "Embalando %s… pronto em %d s." % [nome, int(r.get("segundos", 5))]), false, "produzir_" + pid2)
			b2.disabled = not pode or int(p.get("costGold", 0)) > int(jogo.itens.get("bronze", 0))
			h.add_child(b2)
	func _pedir(t: String, m: Dictionary, ok_msg: Callable) -> void:
		m.loja = loja
		var x := await Rede.pedir(t, m)
		jogo.avisar(str(x.erro) if x.has("erro") else ok_msg.call(x))
		if is_instance_valid(self):
			atualizar()

# ---- GUILDA DE TRANSPORTES: entregar o pacote (o ouro pela distância vem do servidor)
class Entrega extends Janela:
	var jogo: Jogo
	var loja := ""
	func _init(j: Jogo, id: String) -> void:
		super("Guilda de Transportes")
		jogo = j
		loja = id
	func montar() -> void:
		var Dd := JanelasOficina.D()
		var aqui := JanelasOficina.cidade_do(jogo)
		var inv: Array = jogo.itens.get("inventory", [])
		corpo.add_child(JanelasOficina._rotulo("Entregas em %s. Ouro: %d" % [Combate.reg(Dd, aqui).get("name", aqui), int(jogo.itens.get("bronze", 0))], Tema.OURO))
		var tem := false
		for i in inv.size():
			var s = inv[i]
			if not s is Dictionary or s.id != "ITM_PACOTE_v01":
				continue
			tem = true
			var mt: Dictionary = s.get("meta", {}) if s.get("meta") is Dictionary else {}
			var pk := {}
			for p in Dd.packages.packages:
				if p.id == mt.get("pkg"):
					pk = p
			var origem = mt.get("origin", pk.get("origin"))
			var valor = RegrasPacotes.valor_ouro(Dd, pk, origem, aqui)
			var vg := RegrasPacotes.viagem(Dd, origem, aqui)
			var h := JanelasOficina._linha()
			corpo.add_child(h)
			h.add_child(ItensUI.slot(JanelasOficina.I().get(s.id, {}), s, 52))
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.custom_minimum_size.x = 420
			h.add_child(v)
			v.add_child(JanelasOficina._rotulo("%s (de %s)" % [mt.get("name", "Pacote"), mt.get("originName", origem)]))
			v.add_child(JanelasOficina._rotulo("Feito nesta cidade: entregue em outra." if valor == null else "Rota %s · ×%.2f · paga %d ouro" % [vg.rota, float(vg.mult), int(valor)], Color("#ff9b8a") if valor == null else Color("#9fe39f")))
			var k := i
			var b := JanelasOficina._botao("Entregar", func(): _entregar(k), true, "entregar_%d" % i)
			b.disabled = valor == null
			h.add_child(b)
		if not tem:
			corpo.add_child(JanelasOficina._rotulo("Você não está carregando pacote. Faça um na Máquina de Pacotes de uma cidade.", null, true))
	func _entregar(slot: int) -> void:
		var x := await Rede.pedir("npc:pacoteEntregar", {"loja": loja, "slot": slot})
		jogo.avisar(str(x.erro) if x.has("erro") else "Entregue! Recebeu %d ouro." % int(x.recompensa))
		if is_instance_valid(self):
			atualizar()
