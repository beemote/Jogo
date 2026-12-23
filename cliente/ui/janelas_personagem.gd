extends RefCounted
class_name JanelasPersonagem
# AS JANELAS DO PERSONAGEM (winInventory / winCharacter do HTML): a MOCHILA (100 espaços, tocar = cartão com Equipar/Usar/Abrir) e o
# PERSONAGEM (equipamento em volta do herói — esquerda colar, brinco, anel, capa; direita cabeça, peito, luvas, botas; embaixo as 2 armas
# e as ferramentas — e a aba de status com os atributos calculados pelas mesmas regras do servidor). Tudo é pedido ao servidor.

# ---------------------------------------------------------------- mochila
class Mochila extends Janela:
	var jogo: Jogo
	func _init(j: Jogo) -> void:
		super("Inventário")
		jogo = j
	func montar() -> void:
		var inv: Array = jogo.itens.get("inventory", [])
		var lado := 62.0
		var g := GridContainer.new()
		g.columns = 5   # 5 por linha, como a mochila do HTML (rola para ver o resto)
		g.add_theme_constant_override("h_separation", 4)
		g.add_theme_constant_override("v_separation", 4)
		corpo.add_child(g)
		for i in inv.size():
			var s = inv[i]
			var def := Regras.item(Dados.tabelas, s.id) if s is Dictionary else {}
			var b := ItensUI.slot(def, s, lado)
			var k := i
			if not def.is_empty():
				b.pressed.connect(func(): _cartao(k))
			g.add_child(b)
		var ec := Regras.espaco_custo(Dados.tabelas, "mochila", inv.size())   # o + no fim compra 1 espaço (HTML 8.437: 31º = 1 ouro… até 60)
		if not ec.has("erro"):
			var mais := Button.new()
			mais.name = "mais_espaco"
			mais.text = "+\n%d" % int(ec.custo)
			mais.tooltip_text = "Comprar 1 espaço (%d ouro)" % int(ec.custo)
			mais.custom_minimum_size = Vector2(lado, lado)
			mais.focus_mode = Control.FOCUS_NONE
			mais.pressed.connect(func(): jogo.pedir_itens("mochila:espaco", {}))
			g.add_child(mais)
		var o := Label.new()
		o.text = "Ouro: %d" % int(jogo.itens.get("bronze", 0))
		o.add_theme_color_override("font_color", Tema.OURO)
		o.add_theme_font_override("font", Nome.fonte(true))
		corpo.add_child(o)
	func _cartao(i: int) -> void:
		var s = jogo.itens.inventory[i]
		if not s is Dictionary:
			return
		var def := Regras.item(Dados.tabelas, s.id)
		var acoes := []
		match str(def.get("use", "")):
			"equip": acoes.append(["Equipar", func(): jogo.pedir_itens("inv:equipar", {"i": i})])
			"bolsa":
				acoes.append(["Abrir", func(): jogo.pedir_itens("bolsa:abrir", {"id": s.id, "vezes": 1})])
				acoes.append(["Abrir todas (%d)" % Regras.contar(jogo.itens.inventory, s.id), func(): jogo.pedir_itens("bolsa:abrir", {"id": s.id, "vezes": Regras.contar(jogo.itens.inventory, s.id)})])
			"potion", "comida", "pergBuff": acoes.append(["Usar", func(): jogo.pedir_itens("item:usar", {"id": s.id})])
			"placeAnimal": acoes.append(["Soltar na fazenda", func(): jogo.fazendas.soltar_animal(s.id)])
			"claimPlot": acoes.append(["Construir aqui", func(): jogo.fazendas.iniciar_obra(s.id)])   # obra da fazenda no terreno onde está
			"vehicle": acoes.append(["Ler (liberar na janela de Veículos)", func(): jogo.veiculos.aprender(s.id)])   # veículo de terra
			"petGuilda": acoes.append(["Invocar", func(): jogo.pets.invocar(s.id)])   # pet slime da guilda (o item some)
			"repairShip": acoes.append(["Usar", func(): jogo.naval.kit(s.id)])   # Kit de Reparo Naval: cura o casco
			"summonBoat": acoes.append(["Construir na água", func(): jogo.naval.iniciar_obra(s.id)])   # obra do barco na água mais perto
			_:
				if def.get("comida"):
					acoes.append(["Usar", func(): jogo.pedir_itens("item:usar", {"id": s.id})])
		if def.get("comida"):   # comida com bônus: nas bolinhas R / G
			for k in 2:
				var kk: int = k
				acoes.append(["Pôr na bolinha %s" % ["R", "G"][k], func(): jogo.pedir_itens("comida:atalho", {"i": kk, "id": s.id})])
		ItensUI.cartao(self, s.id, s.get("meta"), acoes)

# ---------------------------------------------------------------- personagem
class Personagem extends Janela:
	var jogo: Jogo
	var aba := "equip"
	func _init(j: Jogo) -> void:
		super("Personagem")
		jogo = j
	func montar() -> void:
		var abas := HBoxContainer.new()
		corpo.add_child(abas)
		for par in [["equip", "Equipamentos"], ["status", "Status"]]:
			var b := Button.new()
			b.text = par[1]
			b.toggle_mode = true
			b.button_pressed = aba == par[0]
			var a: String = par[0]
			b.pressed.connect(func():
				aba = a
				atualizar())
			abas.add_child(b)
		if aba == "equip":
			_equip()
		else:
			_status()
	func _slot(sl: String, lado := 64.0) -> Button:
		var eq: Dictionary = jogo.itens.get("equipment", {})
		var id = eq.get(sl)
		var meta = jogo.itens.get("equipMeta", {}).get(sl)
		var def := Regras.item(Dados.tabelas, id) if id else {}
		var b := ItensUI.slot(def, {"id": id, "qty": 1, "meta": meta} if id else null, lado)
		var SL := {}
		for s in Dados.obter("game").get("equipmentSlots", []):
			SL[s.id] = s.name
		b.tooltip_text = str(SL.get(sl, sl))
		if id:
			b.pressed.connect(func(): ItensUI.cartao(self, id, meta, [["Tirar", func(): jogo.pedir_itens("inv:desequipar", {"slot": sl})]]))
		return b
	func _equip() -> void:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		corpo.add_child(h)
		var esq := VBoxContainer.new()
		for sl in ["colar", "brinco1", "anel1", "capa"]:
			esq.add_child(_slot(sl))
		h.add_child(esq)
		var meio := Control.new()
		meio.custom_minimum_size = Vector2(220, 290)
		var bon := Boneco.new()
		bon.montar(jogo.heroi.boneco.cid, 1.0, 2.0)
		bon.scale = Vector2(2.2, 2.2)
		bon.position = Vector2(110, 250)
		meio.add_child(bon)
		h.add_child(meio)
		var dir := VBoxContainer.new()
		for sl in ["cabeca", "peito", "luvas", "botas"]:
			dir.add_child(_slot(sl))
		h.add_child(dir)
		var armas := HBoxContainer.new()
		armas.alignment = BoxContainer.ALIGNMENT_CENTER
		armas.add_child(_slot("arma"))
		armas.add_child(_slot("offhand"))
		corpo.add_child(armas)
		var ferr := HBoxContainer.new()
		ferr.alignment = BoxContainer.ALIGNMENT_CENTER
		for sl in ["picareta", "machado", "foice", "vara", "faca", "martelo"]:
			ferr.add_child(_slot(sl, 52))
		corpo.add_child(ferr)
	func _status() -> void:
		var ch := {"classId": jogo.classe, "specId": jogo.spec if jogo.spec != "" else null, "level": jogo.combate.nivel, "equipment": jogo.itens.get("equipment", {}), "equipMeta": jogo.itens.get("equipMeta", {})}
		var s := Combate.total(Dados.tabelas, ch)
		var pc := func(v) -> String: return "%s%%" % str(snappedf(float(v) * 100, 0.1))
		var linhas := [["Vida", str(int(s.maxHp))], ["Mana", str(int(s.maxMana))], ["Poder de Ataque", str(int(s.atq))], ["Poder da Habilidade", str(int(s.mag))],
			["Armadura", str(int(s.def))], ["Resistência", str(int(s.mdef))], ["Acerto Crítico", pc.call(s.crit)], ["Poder de Acerto Crítico", "%d%%" % roundi(float(s.critDmg) * 100)],
			["Precisão", pc.call(s.precisao)], ["Velocidade de Ataque", "+" + pc.call(s.velAtaque)], ["Penetração de Armadura", pc.call(s.penetracao)],
			["Combate Corpo a Corpo", pc.call(s.corpoACorpo)], ["Combate à Distância", pc.call(s.distancia)], ["Compostura", pc.call(s.compostura)]]
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 40)
		corpo.add_child(g)
		for l in linhas:
			var a := Label.new()
			a.text = l[0]
			a.theme_type_variation = "Apagado"
			g.add_child(a)
			var b := Label.new()
			b.text = l[1]
			g.add_child(b)
