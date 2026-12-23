extends RefCounted
class_name JanelasNpc
# CONVERSA, LOJA E BANCO DOS NPCs (dialog / winShop / banco do HTML, src/ui/hud.js). A 1ª vez que você fala com um tipo de NPC na sessão
# abre a conversa (dialogues.json → shops.<loja> ou generic, com {nome} e {regiao}); depois vai direto para a loja. A LOJA tem as abas
# Comprar (o que o NPC vende, com o preço) e Vender (o que ele compra da sua mochila). O BANCO guarda itens e ouro. Tudo pedido ao servidor.

class Conversa extends Janela:
	var jogo: Jogo
	var npc: Dictionary
	func _init(j: Jogo, n: Dictionary, nome: String) -> void:
		super(nome)
		jogo = j
		npc = n
	func montar() -> void:
		var D: Dictionary = Dados.obter("dialogues")
		var falas: Array = D.get("shops", {}).get(str(npc.get("shop", "")), D.get("generic", []))
		if falas.is_empty():
			falas = D.get("generic", ["Olá, {nome}."])
		var reg := Combate.reg(Dados.tabelas, npc.get("region", ""))
		var t := str(falas[randi() % falas.size()]).replace("{nome}", jogo.hud.nome).replace("{regiao}", str(reg.get("name", "Elyndra")))
		var l := Label.new()
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 560
		corpo.add_child(l)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		corpo.add_child(h)
		var shop = Dados.obter("items").get("shops", {}).get(str(npc.get("shop", "")))
		if shop is Dictionary:
			var b := Button.new()
			b.text = "Banco" if shop.get("bank") else ("Oficina" if shop.get("craft") or shop.get("fundir") or shop.get("gemas") or shop.get("troca") else ("Serviços" if shop.get("heal") or shop.get("bencao") else ("Viajar" if shop.get("regioes") else ("Ranking" if shop.get("ranking") else ("Guilda" if shop.get("guildaMestre") else ("Correio" if shop.get("correio") else ("Eventos" if shop.get("eventos") else ("Baú" if shop.get("bauKey") == "guildChest" else ("Pacotes" if shop.get("packages") else ("Entregar" if shop.get("delivery") else ("Loja" if shop.get("items", []).size() or shop.get("buys", []).size() else "Ok")))))))))))
			b.theme_type_variation = "Principal"
			b.name = "abrir_loja"
			b.custom_minimum_size.y = 52
			b.pressed.connect(func(): jogo.abrir_loja(str(npc.shop), npc))
			h.add_child(b)
		var f := Button.new()
		f.text = "Fechar"
		f.custom_minimum_size.y = 52
		f.pressed.connect(fechar)
		h.add_child(f)

class Loja extends Janela:
	var jogo: Jogo
	var loja := ""
	var aba := "comprar"
	func _init(j: Jogo, id: String) -> void:
		var shop: Dictionary = Dados.obter("items").get("shops", {}).get(id, {})
		super(str(shop.get("name", id)))
		jogo = j
		loja = id
	# as abas: Comprar/Vender (se o NPC vende ou compra) + as da oficina (JanelasOficina.Producao)
	func todas_abas() -> Array:
		var shop: Dictionary = Dados.obter("items").get("shops", {}).get(loja, {})
		var out := []
		if shop.get("items", []).size() or shop.get("lotes", []).size() or shop.get("buys", []).size():
			out = [["comprar", "Comprar"], ["vender", "Vender"]]
			if shop.get("items", []).is_empty() and shop.get("lotes", []).is_empty():   # dono 01/11 (HTML 8.464): loja que só compra (Padeiro): sem a aba Comprar vazia
				out = [["vender", "Vender"]]
		return out + abas_extras()
	func abas_extras() -> Array:
		return []
	func montar() -> void:
		var lista_abas := todas_abas()
		if not lista_abas.any(func(a): return a[0] == aba) and lista_abas.size():
			aba = lista_abas[0][0]
		var abas := HFlowContainer.new()
		corpo.add_child(abas)
		for par in lista_abas:
			var b := Button.new()
			b.text = par[1]
			b.name = "aba_" + par[0]
			b.focus_mode = Control.FOCUS_NONE
			b.toggle_mode = true
			b.button_pressed = aba == par[0]
			var a: String = par[0]
			b.pressed.connect(func():
				aba = a
				atualizar())
			abas.add_child(b)
		var o := Label.new()
		o.text = "Seu ouro: %d" % int(jogo.itens.get("bronze", 0))
		o.add_theme_color_override("font_color", Tema.OURO)
		abas.add_child(o)
		if aba in ["comprar", "vender"]:
			_loja()
		else:
			conteudo_extra()
	func conteudo_extra() -> void:
		pass
	func _loja() -> void:
		var shop: Dictionary = Dados.obter("items").get("shops", {}).get(loja, {})
		var lista := VBoxContainer.new()
		corpo.add_child(lista)
		if aba == "comprar":
			var ids: Array = shop.get("items", []).duplicate()
			for l in shop.get("lotes", []):
				ids.append(l.id)
			if ids.is_empty():
				_vazio(lista, "Este NPC não vende nada.")
			for id in ids:
				var d := Regras.item(Dados.tabelas, id)
				if d.is_empty():
					continue
				var preco := int(d.get("price", 0))
				for l in shop.get("lotes", []):
					if l.id == id:
						preco = int(l.price)
				_linha(lista, id, null, "%d ouro" % preco, "Comprar", func(): jogo.pedir_loja("loja:comprar", {"loja": loja, "itemId": id, "qtd": 1}))
		else:
			var inv: Array = jogo.itens.get("inventory", [])
			var tem := false
			for i in inv.size():
				var s = inv[i]
				if not s is Dictionary or not LojasServidor.compra(shop, str(s.id)):
					continue
				tem = true
				var v := LojasServidor.valor_venda(s.id, s.get("meta"))
				var k := i
				var q := int(s.get("qty", 1)) if not s.get("meta") is Dictionary else 1
				_linha(lista, s.id, s.get("meta"), "%d ouro%s" % [v, (" (×%d)" % int(s.qty)) if int(s.get("qty", 1)) > 1 else ""], "Vender" if q == 1 else "Vender todos", func(): jogo.pedir_loja("loja:vender", {"loja": loja, "slot": k, "qtd": q}))
			if not tem:
				_vazio(lista, "Nada na sua mochila que este NPC compre.")
	func _vazio(pai: Control, t: String) -> void:
		var l := Label.new()
		l.text = t
		l.theme_type_variation = "Apagado"
		pai.add_child(l)
	func _linha(pai: Control, id, meta, preco: String, acao: String, f: Callable) -> void:
		var d := Regras.item(Dados.tabelas, id)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		pai.add_child(h)
		var sl := ItensUI.slot(d, {"id": id, "qty": 1, "meta": meta}, 52)
		sl.pressed.connect(func(): ItensUI.cartao(self, id, meta))
		h.add_child(sl)
		var n := Label.new()
		n.text = ItensUI.nome(d, meta)
		n.add_theme_color_override("font_color", ItensUI.RAR_NOME.get(ItensUI.raridade(d, meta), Tema.TEXTO))
		n.custom_minimum_size.x = 320
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		var p := Label.new()
		p.text = preco
		p.add_theme_color_override("font_color", Tema.OURO)
		p.custom_minimum_size.x = 130
		h.add_child(p)
		var b := Button.new()
		b.text = acao
		b.custom_minimum_size = Vector2(150, 48)
		b.pressed.connect(f)
		h.add_child(b)

class JanelaBanco extends Janela:
	var jogo: Jogo
	var banco := {}
	func _init(j: Jogo, b: Dictionary) -> void:
		super("Baú da casa" if b.get("bau") else "Banco")
		jogo = j
		banco = b
	func montar() -> void:
		if banco.get("bau"):   # o baú da casa: só os itens (sem ouro)
			_grades([["Mochila (toque para guardar)", jogo.itens.get("inventory", []), "bau:casa", "guardar"], ["Baú (toque para tirar)", banco.get("bankItems", []), "bau:casa", "tirar"]])
			return
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		corpo.add_child(h)
		var o := Label.new()
		o.text = "No bolso: %d ouro · No banco: %d ouro" % [int(jogo.itens.get("bronze", 0)), int(banco.get("bank", 0))]
		o.add_theme_color_override("font_color", Tema.OURO)
		h.add_child(o)
		for par in [["Guardar ouro", "guardar", int(jogo.itens.get("bronze", 0))], ["Tirar ouro", "tirar", int(banco.get("bank", 0))]]:
			var b := Button.new()
			b.text = par[0]
			var k: String = par[1]
			var q: int = par[2]
			b.disabled = q <= 0
			b.pressed.connect(func(): jogo.pedir_banco("banco:ouro", {k: q}))
			h.add_child(b)
		_grades([["Mochila (toque para guardar)", jogo.itens.get("inventory", []), "banco:guardar", ""], ["Banco (toque para tirar)", banco.get("bankItems", []), "banco:tirar", ""]])
	func _grades(lista: Array) -> void:   # lado a lado (HTML 8.437): a mochila à esquerda, o cofre/baú à direita; o + no fim do cofre do Banco
		var lado_h := HBoxContainer.new()
		lado_h.add_theme_constant_override("separation", 18)
		corpo.add_child(lado_h)
		for par2 in lista:
			var col := VBoxContainer.new()
			lado_h.add_child(col)
			var t := Label.new()
			t.text = par2[0]
			t.theme_type_variation = "Apagado"
			col.add_child(t)
			var g := GridContainer.new()
			g.columns = 6
			g.add_theme_constant_override("h_separation", 4)
			g.add_theme_constant_override("v_separation", 4)
			col.add_child(g)
			var l: Array = par2[1]
			var pedido: String = par2[2]
			var acao: String = par2[3]
			for i in l.size():
				var s = l[i]
				var d := Regras.item(Dados.tabelas, s.id) if s is Dictionary else {}
				var b := ItensUI.slot(d, s, 50)
				var k := i
				if not d.is_empty():
					b.pressed.connect(func(): jogo.pedir_banco(pedido, {"i": k, "acao": acao} if acao != "" else {"i": k}))
				g.add_child(b)
			if pedido == "banco:tirar":   # o + no fim do cofre: 1 espaço (31º = 1 ouro, 32º = 2… até 60)
				var ec := Regras.espaco_custo(Dados.tabelas, "cofre", l.size())
				if not ec.has("erro"):
					var mais := Button.new()
					mais.name = "expandir"
					mais.text = "+\n%d" % int(ec.custo)
					mais.custom_minimum_size = Vector2(50, 50)
					mais.focus_mode = Control.FOCUS_NONE
					mais.pressed.connect(func(): jogo.pedir_banco("npc:cofreEspaco", {"loja": "banco"}))
					g.add_child(mais)

# ---------------------------------------------------------------- LEILOEIRO (leilão de itens entre jogadores + os Lotes do próprio NPC)
# Abas: Leilão (anúncios de todos: busca, categoria, raridade; comprar), Anunciar (item da mochila, quantidade, preço por unidade, duração),
# Meus anúncios (cancelar), Caixa (o dinheiro das vendas e os itens que voltaram: receber) e Lotes (o que o NPC vende). O servidor decide
# tudo (servidor/leilao_servidor.gd).
class JanelaLeilao extends Loja:
	var regras := {}
	var lista := {}
	var meus := {}
	var busca := ""
	var categoria := ""
	var escolhido := -1           # anunciar: espaço da mochila escolhido
	var _busca: LineEdit
	func _init(j: Jogo, id: String) -> void:
		super(j, id)
		aba = "leilao"
	func _ready() -> void:
		super()
		var r := await Rede.pedir("leilao:regras")
		if not r.has("erro"):
			regras = r
		_listar()
	func todas_abas() -> Array:
		return [["leilao", "Leilão"], ["anunciar", "Anunciar"], ["meus", "Meus anúncios"], ["caixa", "Caixa"], ["comprar", "Lotes"]]
	func _listar() -> void:
		var x := await Rede.pedir("leilao:listar", {"busca": busca, "categoria": categoria})
		if not x.has("erro") and is_instance_valid(self):
			lista = x
			atualizar()
	func _meus() -> void:
		var x := await Rede.pedir("leilao:meus")
		if not x.has("erro") and is_instance_valid(self):
			meus = x
			atualizar()
	func _pedir(t: String, m: Dictionary, ok: String) -> Dictionary:
		var x := await Rede.pedir(t, m)
		if x.has("erro"):
			jogo.avisar(str(x.erro))
		elif ok != "":
			jogo.avisar(ok)
		return x
	var _aba_vista := "leilao"
	func montar() -> void:
		super()
		if aba == "comprar":
			_aba_vista = "comprar"
	func conteudo_extra() -> void:
		if aba != _aba_vista:   # entrou numa aba: pede ao servidor o que ela mostra (sempre atual)
			_aba_vista = aba
			if aba in ["meus", "caixa"]:
				_meus()
			elif aba == "leilao":
				_listar()
		match aba:
			"leilao": _aba_leilao()
			"anunciar": _aba_anunciar()
			"meus", "caixa": _aba_meus()
	func _aba_leilao() -> void:
		var f := HBoxContainer.new()
		corpo.add_child(f)
		_busca = JanelasSocial._campo("Buscar pelo nome", "busca", 40)
		_busca.text = busca
		f.add_child(_busca)
		f.add_child(JanelasSocial._bt("Buscar", func(): busca = _busca.text; _listar(), false, "buscar"))
		var cats := HFlowContainer.new()
		corpo.add_child(cats)
		cats.add_child(JanelasSocial._bt("Tudo", func(): categoria = ""; _listar(), categoria == "", "cat_"))
		for c in regras.get("categorias", []):
			var cid := str(c.id)
			cats.add_child(JanelasSocial._bt(str(c.nome), func(): categoria = cid; _listar(), categoria == cid, "cat_" + cid))
		var l: Array = lista.get("anuncios", [])
		if l.is_empty():
			_vazio(corpo, "Nenhum anúncio." if lista.size() else "Carregando…")
		for a in l:
			var aid := int(a.id)
			var q := 1 if a.get("meta") is Dictionary else int(a.qtd)
			_linha(corpo, a.itemId, a.get("meta"), "%d/un ×%d — %s" % [int(a.precoUnit), int(a.qtd), a.vendedor], "Comprar" if q == 1 else "Comprar %d" % q, func():
				var x := await _pedir("leilao:comprar", {"id": aid, "qtd": q}, "Comprado!")
				if not x.has("erro"):
					_listar())
	func _aba_anunciar() -> void:
		var inv: Array = jogo.itens.get("inventory", [])
		_vazio(corpo, "Toque no item da mochila para anunciar (taxa de %d%% sobre a venda)." % int(regras.get("taxaPct", 0)))
		var g := GridContainer.new()
		g.columns = 10
		corpo.add_child(g)
		for i in inv.size():
			var s = inv[i]
			if not s is Dictionary:
				continue
			var b := ItensUI.slot(Regras.item(Dados.tabelas, s.id), s, 46)
			b.name = "inv_%d" % i
			if i == escolhido:
				b.modulate = Color(0.6, 1.0, 0.6)
			var k := i
			b.pressed.connect(func(): escolhido = k; atualizar())
			g.add_child(b)
		var s = inv[escolhido] if escolhido >= 0 and escolhido < inv.size() else null
		if not s is Dictionary:
			return
		var h := HBoxContainer.new()
		corpo.add_child(h)
		var q := JanelasSocial._campo("Quantidade", "qtd", 5)
		q.text = str(int(s.get("qty", 1)))
		q.custom_minimum_size.x = 110
		var p := JanelasSocial._campo("Preço por unidade", "preco", 9)
		p.text = str(maxi(1, int(Regras.item(Dados.tabelas, s.id).get("price", 1))))
		h.add_child(q)
		h.add_child(p)
		var op := OptionButton.new()
		op.name = "horas"
		var hs: Array = regras.get("duracoesHoras", [48])
		for x in hs:
			op.add_item("%d h" % int(x))
		op.select(maxi(0, hs.find(regras.get("duracaoHoras", 48))))
		h.add_child(op)
		var slot := escolhido
		h.add_child(JanelasSocial._bt("Anunciar", func():
			var x := await _pedir("leilao:vender", {"slot": slot, "qtd": int(q.text) if q.text.is_valid_int() else 0, "precoUnit": int(p.text) if p.text.is_valid_int() else 0, "horas": int(hs[op.selected]) if op.selected >= 0 else 48}, "Anúncio publicado!")
			if not x.has("erro"):
				escolhido = -1
				aba = "meus"
				_meus(), true, "anunciar"))
	func _aba_meus() -> void:
		if meus.is_empty():
			_vazio(corpo, "Carregando…")
			_meus()
			return
		if aba == "meus":
			var l: Array = meus.get("anuncios", [])
			if l.is_empty():
				_vazio(corpo, "Você não tem anúncios.")
			for a in l:
				var aid := int(a.id)
				_linha(corpo, a.itemId, a.get("meta"), "%d/un ×%d" % [int(a.precoUnit), int(a.qtd)], "Cancelar", func():
					var x := await _pedir("leilao:cancelar", {"id": aid}, "Anúncio cancelado: o item foi para a caixa.")
					if not x.has("erro"):
						_meus())
			return
		var c: Array = meus.get("caixa", [])
		if c.is_empty():
			_vazio(corpo, "A caixa está vazia.")
			return
		for x in c:
			var t := ("%s ×%d" % [x.nome, int(x.qtd)]) if x.get("itemId") and int(x.qtd) > 0 else ""
			_vazio(corpo, "%s%s%s — %s" % [t, " + " if t != "" and int(x.bronze) > 0 else "", "%d ouro" % int(x.bronze) if int(x.bronze) > 0 else "", x.motivo])
		corpo.add_child(JanelasSocial._bt("Receber tudo", func():
			var x := await _pedir("leilao:receber", {}, "")
			if not x.has("erro"):
				jogo.avisar("Recebido: %d ouro e %d itens%s." % [int(x.bronze), int(x.itens), " (o que não coube ficou na caixa)" if int(x.ficou) else ""])
				_meus(), true, "receber"))
