extends RefCounted
class_name JanelasMissoes
# JANELAS DAS MISSÕES (hudMissoes.js / dialog do NPC de missão do HTML): a CONVERSA com o NPC de missão (fala, missões para aceitar com a
# descrição e a recompensa, as prontas para entregar, as em andamento), a janela MISSÕES (J: ativas com os objetivos, concluídas,
# conquistas com a barra) e o RASTREADOR no canto (as missões ativas e o que falta).

static func _rot(t: String, cor = null, apagado := false, largura := 0) -> Label:
	var l := JanelasOficina._rotulo(t, cor, apagado)
	if largura > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = largura
	return l

class ConversaMissao extends Janela:
	var jogo: Jogo
	var n: Dictionary   # o NPC do mapa (com "quest" = id do NPC de missão)
	var falando := ""   # missão escolhida para ver a fala/descrição
	func _init(j: Jogo, npc: Dictionary, nome: String) -> void:
		super(nome)
		jogo = j
		n = npc
	func montar() -> void:
		var M: MissoesCliente = jogo.missoes
		var qid := str(n.get("quest", ""))
		var info := MissoesCliente.npc(qid)
		var m := M.do_npc(qid)
		if falando != "":
			_detalhe(MissoesCliente.por_id(falando))
			return
		var falas: Array = info.get("falas", [])
		corpo.add_child(JanelasMissoes._rot(str(falas[randi() % falas.size()]) if falas.size() else "Olá, %s." % jogo.hud.nome, null, false, 600))
		for q in m.prontas:
			_linha(q, "Entregar", Color("#7dff9a"))
		for q in m.disponiveis:
			_linha(q, "Ver missão", Color("#ffd24a"))
		for q in m.ativas:
			var obs := M.objetivos(q, M.etapa(q))
			corpo.add_child(JanelasMissoes._rot("%s — %s" % [q.nome, " · ".join(obs.map(func(o): return "%s %d/%d" % [o.texto, o.n, o.qtd]))], Color("#b9c4d8"), false, 600))
		var h := JanelasOficina._linha()
		corpo.add_child(h)
		var shop = Dados.obter("items").get("shops", {}).get(str(n.get("shop", "")))
		if shop is Dictionary:
			h.add_child(JanelasOficina._botao("Loja", func(): jogo.abrir_loja(str(n.shop), n), false, "abrir_loja"))
		h.add_child(JanelasOficina._botao("Fechar", fechar))
	func _linha(q: Dictionary, acao: String, cor: Color) -> void:
		var h := JanelasOficina._linha()
		corpo.add_child(h)
		h.add_child(JanelasMissoes._rot(("? " if acao == "Entregar" else "! ") + str(q.nome), cor, false, 380))
		var id: String = q.id
		h.add_child(JanelasOficina._botao(acao, func():
			falando = id
			atualizar(), acao == "Entregar", ("entregar_" if acao == "Entregar" else "ver_") + id))
	func _detalhe(q: Dictionary) -> void:
		var M: MissoesCliente = jogo.missoes
		var pr := M.pronta(q)
		corpo.add_child(JanelasMissoes._rot(str(q.nome), Tema.OURO))
		for f in (q.get("falaFim", []) if pr else q.get("falaInicio", [])):
			corpo.add_child(JanelasMissoes._rot(str(f), null, false, 620))
		if not pr and q.get("desc"):
			corpo.add_child(JanelasMissoes._rot(str(q.desc), Color("#b9c4d8"), false, 620))
		if not pr:
			for e in q.etapas.size():
				for o in M.objetivos(q, e):
					corpo.add_child(JanelasMissoes._rot("• " + o.texto, null, true, 620))
		corpo.add_child(JanelasMissoes._rot("Recompensa: " + M.texto_recompensa(q), Color("#9fe39f"), false, 620))
		var h := JanelasOficina._linha()
		corpo.add_child(h)
		var id: String = q.id
		if pr:
			h.add_child(JanelasOficina._botao("Entregar", func():
				fechar()
				M.entregar(id), true, "confirmar_entregar"))
		else:
			h.add_child(JanelasOficina._botao("Aceitar", func():
				fechar()
				M.aceitar(id), true, "aceitar"))
		h.add_child(JanelasOficina._botao("Voltar", func():
			falando = ""
			atualizar()))

class Missoes extends Janela:
	var jogo: Jogo
	var aba := "ativas"
	func _init(j: Jogo) -> void:
		super("Missões e conquistas")
		jogo = j
	func montar() -> void:
		var M: MissoesCliente = jogo.missoes
		var h := JanelasOficina._linha()
		corpo.add_child(h)
		var todas := MissoesCliente.lista()
		var disp := todas.filter(func(q): return M.liberada(q))
		var nconq: int = M.conquistas.size()
		for par in [["ativas", "Ativas (%d)" % M.aceitas.size()], ["disp", "Disponíveis (%d)" % disp.size()], ["feitas", "Concluídas (%d)" % M.pagas.size()],
				["conquistas", "Conquistas (%d/%d)" % [nconq, Dados.tabelas.get("achievements", {}).get("conquistas", []).size()]]]:
			var a: String = par[0]
			h.add_child(JanelasOficina._botao(par[1], func():
				aba = a
				atualizar(), aba == a, "aba_" + a))
		match aba:
			"ativas":
				if M.aceitas.is_empty():
					corpo.add_child(JanelasMissoes._rot("Nenhuma missão ativa. Procure os NPCs com ! em cima da cabeça.", null, true))
				for id in M.aceitas:
					var q := MissoesCliente.por_id(id)
					if q.is_empty():
						continue
					var pr := M.pronta(q)
					corpo.add_child(JanelasMissoes._rot("%s%s" % [q.nome, "  — PRONTA: volte a %s" % MissoesCliente.npc(q.get("npcFim", q.get("npc"))).get("nome", "quem pediu") if pr else ""], Color("#7dff9a") if pr else Tema.OURO))
					for o in M.objetivos(q, M.etapa(q)):
						corpo.add_child(JanelasMissoes._rot("   %s %s (%d/%d)" % ["✔" if o.ok else "•", o.texto, o.n, o.qtd], Color("#9fe39f") if o.ok else null, false, 600))
					var qid: String = id
					var hb := JanelasOficina._linha()
					corpo.add_child(hb)
					hb.add_child(JanelasMissoes._rot("Recompensa: " + M.texto_recompensa(q), null, true, 460))
					hb.add_child(JanelasOficina._botao("Abandonar", func(): M.abandonar(qid), false, "abandonar_" + id))
			"disp":   # o que você pode aceitar agora, com quem falar (winQuests → disp do HTML)
				if disp.is_empty():
					corpo.add_child(JanelasMissoes._rot("Nenhuma missão nova no seu nível agora.", null, true))
				for q in disp:
					corpo.add_child(JanelasMissoes._rot("%s  ·  Nv %d" % [q.nome, int(q.get("nivel", 1))], Tema.OURO))
					corpo.add_child(JanelasMissoes._rot("   " + str(q.get("desc", "")), null, true, 600))
					corpo.add_child(JanelasMissoes._rot("   Fale com %s · Recompensa: %s" % [MissoesCliente.npc(q.get("npc")).get("nome", "quem dá a missão"), M.texto_recompensa(q)], Tema.APAGADO, true, 600))
			"feitas":
				corpo.add_child(JanelasMissoes._rot("%d missões concluídas." % M.pagas.size(), null, true))
				var nomes: Array = M.pagas.map(func(id): return MissoesCliente.por_id(id).get("nome", id))
				corpo.add_child(JanelasMissoes._rot(", ".join(nomes), null, false, 600))
			"conquistas":
				var lista: Array = Dados.tabelas.get("achievements", {}).get("conquistas", [])
				corpo.add_child(JanelasMissoes._rot("%d de %d conquistas." % [M.conquistas.size(), lista.size()], Tema.OURO))
				for a2 in lista:
					var feita: bool = a2.id in M.conquistas
					var v := mini(M.valor(a2), int(a2.get("qtd", 1)))
					corpo.add_child(JanelasMissoes._rot("%s %s — %s (%d/%d)" % ["🏆" if feita else "·", a2.get("nome", a2.id), a2.get("desc", ""), v, int(a2.get("qtd", 1))], Color("#ffd24a") if feita else null, not feita, 620))
					if a2.get("titulo"):   # Título: <nome> (bônus) — "Usar" quando a conquista foi resgatada
						var lt := HBoxContainer.new()
						corpo.add_child(lt)
						var B: Dictionary = a2.get("tituloBonus", {}) if a2.get("tituloBonus") is Dictionary else {}
						var bt := ", ".join(B.keys().map(func(k): return "+%s%% %s" % [str(snappedf(float(B[k]) * 100, 0.1)), str(Dados.obter("game").get("atributos", {}).get(k, {}).get("nome", k)) if Dados.obter("game").get("atributos", {}).get(k) is Dictionary else k]))
						lt.add_child(JanelasMissoes._rot("    Título: %s%s" % [a2.titulo, (" (" + bt + ")") if bt != "" else ""], Tema.OURO if feita else null, not feita, 460))
						if feita:
							var tt: String = a2.titulo
							var bu := Button.new()
							bu.text = "Tirar" if jogo.titulo == tt else "Usar"
							bu.focus_mode = Control.FOCUS_NONE
							bu.pressed.connect(func(): jogo.usar_titulo(tt))
							lt.add_child(bu)

# o rastreador no canto (as missões ativas e o que falta — até 3)
class Rastreador extends VBoxContainer:   # as missões embaixo do minimapa (#r-missao do HTML): nome, o que falta com x/y em ciano e a barrinha
	var jogo: Jogo
	const LARG := 176.0
	func _init(j: Jogo) -> void:
		jogo = j
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", 2)
	func _ready() -> void:
		jogo.missoes.mudou.connect(montar)
		montar()
	func _draw() -> void:
		if get_child_count():
			Tema.quadro(self, Rect2(Vector2(-10, -8), size + Vector2(20, 16)))
	func montar() -> void:
		for c in get_children():
			remove_child(c)
			c.queue_free()
		var M: MissoesCliente = jogo.missoes
		var n := 0
		for id in M.aceitas:
			var q := MissoesCliente.por_id(id)
			if q.is_empty() or n >= 3:
				continue
			if n == 0:
				var t := _l("MISSÕES", Tema.OURO, 10)
				t.add_theme_font_override("font", Tema.fonte_titulo())
				add_child(t)
			n += 1
			var pr := M.pronta(q)
			add_child(_l(("✔ " if pr else "") + str(q.nome), Color("#7dff9a") if pr else Tema.TEXTO, 12))
			if pr:
				add_child(_l("Volte a %s" % MissoesCliente.npc(q.get("npcFim", q.get("npc"))).get("nome", "quem pediu"), Tema.CIANO, 11))
			else:
				for o in M.objetivos(q, M.etapa(q)):
					if not o.ok:
						add_child(_l("%s  %d/%d" % [o.texto, o.n, o.qtd], Tema.CIANO, 11))
						add_child(_barra(float(o.n) / maxf(1.0, float(o.qtd))))
		reset_size()
		queue_redraw()
	func _barra(p: float) -> Control:
		var c := Control.new()
		c.custom_minimum_size = Vector2(LARG, 5)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.draw.connect(func():
			c.draw_rect(Rect2(Vector2.ZERO, c.size), Tema.BORDA)
			c.draw_rect(Rect2(1, 1, c.size.x - 2, c.size.y - 2), Color8(0x05, 0x07, 0x0c))
			c.draw_rect(Rect2(1, 1, (c.size.x - 2) * clampf(p, 0, 1), c.size.y - 2), Tema.CIANO))
		return c
	func _l(t: String, cor: Color, tam: int) -> Label:
		var l := Label.new()
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = LARG
		l.add_theme_font_override("font", Nome.fonte(true))
		l.add_theme_font_size_override("font_size", tam)
		l.add_theme_color_override("font_color", cor)
		l.add_theme_color_override("font_outline_color", Nome.BORDA)
		l.add_theme_constant_override("outline_size", 3)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l

# a seta do objetivo: na beira da tela apontando para onde ir (some quando o alvo está na tela)
class Seta extends Control:
	var jogo: Jogo
	var alvo = null
	var _t := 0.0
	func _init(j: Jogo) -> void:
		jogo = j
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
	func _process(d: float) -> void:
		_t -= d
		if _t <= 0:
			_t = 0.5
			alvo = jogo.missoes.alvo_seta() if jogo.sala == null else null
		queue_redraw()
	func _draw() -> void:
		if alvo == null:
			return
		var vp := get_viewport()
		var tela := get_viewport_rect().size
		var p: Vector2 = vp.get_canvas_transform() * alvo
		var m := 46.0
		if Rect2(Vector2(m, m), tela - Vector2(m, m) * 2).has_point(p):
			return
		var c := tela / 2
		var dirv := (p - c).normalized()
		var k := minf((tela.x / 2 - m) / maxf(0.001, absf(dirv.x)), (tela.y / 2 - m) / maxf(0.001, absf(dirv.y)))
		var q := c + dirv * k
		var lado := dirv.orthogonal() * 14
		draw_colored_polygon(PackedVector2Array([q + dirv * 22, q - dirv * 8 + lado, q - dirv * 8 - lado]), Color("#ffd24a"))
		draw_polyline(PackedVector2Array([q + dirv * 22, q - dirv * 8 + lado, q - dirv * 8 - lado, q + dirv * 22]), Color("#2a160b"), 3)

# NPC do RANKING (shopRanking do HTML): as abas e a lista que o servidor monta
class Ranking extends Janela:
	var jogo: Jogo
	var aba := ""
	var dados := {}
	func _init(j: Jogo) -> void:
		super("Ranking")
		jogo = j
	func _ready() -> void:
		super()
		_pedir("")
	func _pedir(a: String) -> void:
		var x := await Rede.pedir("ranking:ver", {"aba": a})
		if x.has("erro"):
			jogo.avisar(str(x.erro))
			return
		dados = x
		aba = str(x.aba)
		if is_instance_valid(self):
			atualizar()
	func montar() -> void:
		if dados.is_empty():
			corpo.add_child(JanelasMissoes._rot("Carregando…", null, true))
			return
		var h := HFlowContainer.new()
		corpo.add_child(h)
		for a in dados.get("abas", []):
			var id: String = a.id
			h.add_child(JanelasOficina._botao(str(a.nome), func(): _pedir(id), aba == id, "aba_" + id))
		for x in dados.get("l", []):
			corpo.add_child(JanelasMissoes._rot("%d. %s — %s (%s, Nv %d)" % [int(x.pos), x.nome, x.extra, str(Classes.cls(Dados.tabelas, x.classe).get("name", x.classe)), int(x.nivel)], Tema.OURO if int(x.pos) <= 3 else null))
		if dados.get("l", []).is_empty():
			corpo.add_child(JanelasMissoes._rot("Ninguém nesta lista ainda.", null, true))
		var eu = dados.get("eu")
		corpo.add_child(JanelasMissoes._rot("Você: %s" % ("%dº de %d — %s" % [int(eu.pos), int(dados.total), eu.extra] if eu is Dictionary else "fora da lista"), Color("#9fe39f")))

# BORDA BRILHANTE DA MISSÃO (destaque.js do HTML, dono 28/10): para a 1ª missão ativa, o objetivo que falta diz qual botão do menu acender
# (abrir uma janela, equipar, pôr na barra, cristal, reset). Só mostra; quem conta é o servidor.
class Destaque extends Control:
	var jogo: Jogo
	var alvo: Control = null
	var _t := 0.0
	const BOTAO := {"janela": {"character": "personagem", "inventory": "mochila", "skills": "habilidades", "bestiary": "bestiario", "quests": "missoes"},
		"equipou": "mochila", "equipar": "mochila", "bolsa": "mochila", "pocao": "mochila", "barra": "habilidades", "cristal": "habilidades", "resetTalentos": "habilidades"}
	func _init(j: Jogo) -> void:
		jogo = j
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
	func _process(d: float) -> void:
		_t += d
		alvo = null
		if not is_instance_valid(jogo.janela):   # com janela aberta, a borda some (o jogador já está lá)
			var nome := qual()
			if nome != "":
				alvo = jogo.hud.find_child(nome, true, false) as Control
		queue_redraw()
	func qual() -> String:
		var M: MissoesCliente = jogo.missoes
		for id in M.aceitas:
			var q := MissoesCliente.por_id(id)
			if q.is_empty() or M.pronta(q):
				continue
			for o in M.objetivos(q, M.etapa(q)):
				if o.ok:
					continue
				var b = BOTAO.get(o.o.t)
				if b is Dictionary:
					return str(b.get(o.o.get("alvo"), ""))
				return str(b) if b else ""
			return ""
		return ""
	func _draw() -> void:
		if alvo == null or not alvo.is_visible_in_tree():
			return
		var r := alvo.get_global_rect().grow(4)
		r.position -= get_global_rect().position
		var a := 0.55 + 0.45 * sin(_t * 6.0)
		draw_rect(r, Color(1, 0.85, 0.3, a), false, 4)
		draw_rect(r.grow(3), Color(1, 0.95, 0.6, a * 0.4), false, 2)
