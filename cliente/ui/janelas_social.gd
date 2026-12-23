extends RefCounted
class_name JanelasSocial
# AS JANELAS ENTRE JOGADORES (winSocial / winTroca / menu do jogador / winInspecionar / winDenuncia / winReporte do HTML, hudSocial.js).
# Só mostram o que o servidor mandou e pedem; o servidor decide tudo (servidor/social_servidor.gd).
#   • SOCIAL (tecla O): Amigos (online/offline, pedidos, bloqueados), Grupo (vida dos membros, líder), Guilda (criar, membros, cargos,
#     baú), Perto (quem está perto: abre o menu do jogador);
#   • MENU DO JOGADOR: nível, Inspecionar, Privado, Trocar, Amigo, Grupo, Guilda, Bloquear, Denunciar;
#   • TROCA: a minha oferta (toque na mochila para pôr/tirar) e a do outro, dinheiro, Confirmar — qualquer mudança desfaz as confirmações.

static func _rot(t: String, cor = null, apagado := false) -> Label:
	var l := JanelasOficina._rotulo(t, cor, apagado)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 260
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func _bt(t: String, f: Callable, ligado := false, nome := "") -> Button:
	var b := JanelasOficina._botao(t, f, ligado, nome)
	b.custom_minimum_size.y = 38
	return b

static func _campo(dica: String, nome: String, maximo := 40) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = dica
	e.name = nome
	e.max_length = maximo
	e.custom_minimum_size = Vector2(180, 40)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.focus_entered.connect(func(): Controles.travado = true)   # digitar não anda com o personagem
	e.focus_exited.connect(func(): Controles.travado = false)
	return e

static func classe_nome(id) -> String:
	return str(Classes.cls(Dados.tabelas, str(id)).get("name", id)) if id else ""

# ================================================================ SOCIAL
class Social extends Janela:
	var jogo: Jogo
	var aba := "amigos"
	var _sub := "membros"           # dentro da Guilda: membros, bau, evo
	var evo = null                  # a evolução da guilda (guilda:evo)
	var moedas := 0
	func _init(j: Jogo, a := "amigos") -> void:
		super("Social")
		jogo = j
		aba = a
	func _ready() -> void:
		super()
		jogo.social.mudou.connect(_mudou)
		jogo.social.sincronizar()
		if _sub == "evo":
			_pedir_evo()
	func _mudou() -> void:
		if is_instance_valid(self) and not _digitando():
			atualizar()
	func _digitando() -> bool:
		var f := get_viewport().gui_get_focus_owner()
		return f is LineEdit and is_ancestor_of(f)
	func montar() -> void:
		var h := HFlowContainer.new()
		corpo.add_child(h)
		for par in [["amigos", "Amigos"], ["grupo", "Grupo"], ["guilda", "Guilda"], ["perto", "Perto"], ["juri", "Júri"]]:
			var id: String = par[0]
			h.add_child(JanelasSocial._bt(par[1], func(): aba = id; atualizar(), aba == id, "aba_" + id))
		match aba:
			"grupo": _grupo()
			"guilda": _guilda()
			"perto": _perto()
			"juri": _juri()
			_: _amigos()
	func _linha(texto: String, cor = null) -> HBoxContainer:
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 6)
		var r := JanelasSocial._rot(texto, cor)
		l.add_child(r)
		corpo.add_child(l)
		return l
	func _amigos() -> void:
		var S: SocialCliente = jogo.social
		var f := HBoxContainer.new()
		corpo.add_child(f)
		var e := JanelasSocial._campo("Nome do jogador", "nome_amigo", 24)
		f.add_child(e)
		f.add_child(JanelasSocial._bt("Adicionar", func(): S.pedir("amigos:pedir", {"nome": e.text}), true, "adicionar"))
		if S.pedidos.size():
			corpo.add_child(JanelasSocial._rot("Pedidos de amizade", Tema.OURO))
			for p in S.pedidos:
				var pid := int(p.persId)
				var l := _linha(str(p.nome))
				l.add_child(JanelasSocial._bt("Aceitar", func(): S.pedir("amigos:responder", {"persId": pid, "aceitar": true}), true, "aceitar_%d" % pid))
				l.add_child(JanelasSocial._bt("Recusar", func(): S.pedir("amigos:responder", {"persId": pid, "aceitar": false}), false, "recusar_%d" % pid))
		corpo.add_child(JanelasSocial._rot("Amigos (%d)" % S.amigos.size(), Tema.OURO))
		if S.amigos.is_empty():
			corpo.add_child(JanelasSocial._rot("Ninguém ainda: adicione pelo nome ou pelo menu do jogador.", null, true))
		for a in S.amigos:
			var aid := int(a.persId)
			var nome := str(a.nome)
			var l := _linha("%s — %s Nv %d · %s" % [a.nome, JanelasSocial.classe_nome(a.classe), int(a.nivel), "online" if a.online else "offline"], Color("#6fd69a") if a.online else Color("#7d8aa3"))
			l.name = "amigo_%d" % aid
			if a.online:
				l.add_child(JanelasSocial._bt("Privado", func(): jogo.privado_com(nome), false))
			l.add_child(JanelasSocial._bt("Menu", func(): jogo.menu_jogador({"persId": aid}), false))
			l.add_child(JanelasSocial._bt("Remover", func(): S.pedir("amigos:remover", {"persId": aid}), false, "remover_%d" % aid))
		if S.enviados.size():
			corpo.add_child(JanelasSocial._rot("Esperando resposta: " + ", ".join(S.enviados.map(func(x): return str(x.nome))), null, true))
		if S.bloqueados.size():
			corpo.add_child(JanelasSocial._rot("Bloqueados", Tema.OURO))
			for b in S.bloqueados:
				var bid := int(b.persId)
				var l := _linha(str(b.nome))
				l.add_child(JanelasSocial._bt("Desbloquear", func(): S.pedir("social:desbloquear", {"persId": bid}), false, "desbloquear_%d" % bid))
	func _grupo() -> void:
		var S: SocialCliente = jogo.social
		var g = S.grupo
		if not g is Dictionary:
			corpo.add_child(JanelasSocial._rot("Você não está num grupo. Convide alguém pelo menu do jogador (aba Perto ou Amigos).", null, true))
			return
		var eu_lider := "p%d" % int(g.lider) == jogo.jid
		corpo.add_child(JanelasSocial._rot("Grupo (%d/%d)" % [g.membros.size(), int(g.max)], Tema.OURO))
		for x in g.membros:
			var id := int(x.persId)
			var hp := "%d/%d" % [int(x.hp), int(x.hpMax)] if x.get("hp") != null and x.get("hpMax") != null else "—"
			var l := _linha("%s%s — %s Nv %d · vida %s%s" % ["★ " if int(x.persId) == int(g.lider) else "", x.nome, JanelasSocial.classe_nome(x.classe), int(x.nivel), hp, "" if x.online else " (offline)"],
				Color("#6fd69a") if x.online else Color("#7d8aa3"))
			l.name = "membro_%d" % id
			if eu_lider and str(x.jid) != jogo.jid:
				l.add_child(JanelasSocial._bt("Líder", func(): S.pedir("grupo:lider", {"persId": id}), false, "lider_%d" % id))
				l.add_child(JanelasSocial._bt("Tirar", func(): S.pedir("grupo:expulsar", {"persId": id}), false, "tirar_%d" % id))
		corpo.add_child(JanelasSocial._bt("Sair do grupo", func(): S.pedir("grupo:sair"), false, "sair_grupo"))
	func _guilda() -> void:
		var S: SocialCliente = jogo.social
		var g = S.guilda
		if not g is Dictionary:
			corpo.add_child(JanelasSocial._rot("Você não está numa guilda. Crie uma (custa %d de ouro) ou aceite um convite." % int(S.regras.get("guildaCusto", 0)), null, true))
			var f := HBoxContainer.new()
			corpo.add_child(f)
			var n := JanelasSocial._campo("Nome da guilda", "guilda_nome", 20)
			var t := JanelasSocial._campo("Tag", "guilda_tag", 5)
			t.custom_minimum_size.x = 90
			f.add_child(n)
			f.add_child(t)
			f.add_child(JanelasSocial._bt("Criar", func(): S.pedir("guilda:criar", {"nome": n.text, "tag": t.text}), true, "criar_guilda"))
			return
		var cargos: Dictionary = g.get("cargos", {})
		corpo.add_child(JanelasSocial._rot("%s [%s] — você é %s · %d/%d membros" % [g.nome, g.tag, cargos.get(g.meuCargo, g.meuCargo), g.membros.size(), int(g.membrosMax)], Tema.OURO))
		var h := HFlowContainer.new()
		corpo.add_child(h)
		h.add_child(JanelasSocial._bt("Membros", func(): _sub = "membros"; atualizar(), _sub == "membros", "guilda_membros"))
		h.add_child(JanelasSocial._bt("Evolução", func(): _sub = "evo"; _pedir_evo(), _sub == "evo", "guilda_evo"))
		h.add_child(JanelasSocial._bt("Baú", func(): _sub = "bau"; atualizar(), _sub == "bau", "guilda_bau"))
		h.add_child(JanelasSocial._bt("Sair da guilda", func(): S.pedir("guilda:sair"), false, "sair_guilda"))
		if _sub == "bau":
			_guilda_bau(g)
			return
		if _sub == "evo":
			_guilda_evo(g)
			return
		var eu_rank := int(SocialCliente.RANK.get(g.meuCargo, 0))
		for x in g.membros:
			var id := int(x.persId)
			var l := _linha("%s — %s · Nv %d%s%s" % [x.nome, cargos.get(x.cargo, x.cargo), int(x.nivel), "" if x.online else " (offline)", " · retira do baú" if x.bauRetirar and x.cargo != "lider" else ""],
				Color("#6fd69a") if x.online else Color("#7d8aa3"))
			l.name = "gm_%d" % id
			if "p%d" % id == jogo.jid:
				continue
			if S.pode("cargos"):
				var op := OptionButton.new()
				op.name = "cargo_%d" % id
				var ks := cargos.keys()
				for k in ks:
					op.add_item(str(cargos[k]))
				op.select(ks.find(x.cargo))
				op.item_selected.connect(func(i): S.pedir("guilda:cargo", {"persId": id, "cargo": ks[i]}))
				l.add_child(op)
			if S.pode("expulsar") and int(SocialCliente.RANK.get(x.cargo, 0)) < eu_rank:
				l.add_child(JanelasSocial._bt("Tirar", func(): S.pedir("guilda:expulsar", {"persId": id}), false, "expulsar_%d" % id))
			if g.meuCargo == "lider" and x.cargo != "lider":
				var pode := not Combate._b(x.bauRetirar)
				l.add_child(JanelasSocial._bt("Baú: %s" % ("dar" if pode else "tirar"), func(): S.pedir("guilda:bauPermissao", {"persId": id, "pode": pode}), false, "bau_perm_%d" % id))
	func _pedir_evo() -> void:
		var x := await Rede.pedir("guilda:evo")
		if not x.has("erro") and is_instance_valid(self):
			evo = x.get("evo")
			moedas = int(x.get("moedas", 0))
			atualizar()
	func _evo_pedido(t: String, m := {}) -> void:   # um pedido da evolução: mostra o erro ou recarrega
		var x := await Rede.pedir(t, m)
		if x.has("erro"):
			jogo.avisar(str(x.erro))
			return
		if x.get("evo") is Dictionary:
			evo = x.evo
		if is_instance_valid(self):
			atualizar()
	func _guilda_evo(g: Dictionary) -> void:
		var S: SocialCliente = jogo.social
		var E = evo if evo is Dictionary else g.get("evo")
		if not E is Dictionary:
			corpo.add_child(JanelasSocial._rot("Carregando…", null, true))
			if evo == null:
				_pedir_evo()
			return
		var GD: Dictionary = Dados.obter("servidor").get("social", {}).get("guilda", {})
		var nv := "Nível %d/%d — %s" % [int(E.nivel), int(E.max), "XP %d/%d" % [int(E.xp), int(E.xpProx)] if int(E.xpProx) > 0 else "Renome %d (temporada %s: %d)" % [int(E.renome), E.temporada, int(E.renomeTemp)]]
		corpo.add_child(JanelasSocial._rot(nv, Color.html(str(E.get("cor", "#b9c2cc")))))
		if int(E.xpProx) > 0:
			var b := ProgressBar.new()
			b.name = "xp_guilda"
			b.max_value = int(E.xpProx)
			b.value = int(E.xp)
			b.show_percentage = false
			b.custom_minimum_size = Vector2(260, 12)
			corpo.add_child(b)
		corpo.add_child(JanelasSocial._rot("Vagas %d · Baú %d espaços · Fundos %d%s" % [int(E.vagas), int(E.bauEspacos), int(E.fundos), " · Maestria +%.1f%%" % (float(E.maestria) * 100) if float(E.maestria) > 0 else ""], null, true))
		var eu = E.get("eu")
		if eu is Dictionary:
			var nc: Dictionary = eu.get("nivelContrib", {})
			corpo.add_child(JanelasSocial._rot("Sua contribuição: hoje %d/%d · semana %d · total %d (nível %d/%d) · %s: %d" % [int(eu.hoje), int(E.limiteDia), int(eu.semana), int(eu.total), int(nc.get("nivel", 1)), int(nc.get("max", 1)), GD.get("moedaNome", "Moedas"), int(eu.moedas)], Tema.OURO))
		# talentos
		corpo.add_child(JanelasSocial._rot("Talentos — pontos livres: %d de %d" % [int(E.pontosLivres), int(E.pontos)], Tema.OURO))
		var lider := S.pode("talentos")
		for t in GD.get("talentos", []):
			var n := int(E.talentos.get(t.id, 0))
			var tid: String = t.id
			var l := _linha("%s %d/%d — %s%s" % [t.nome, n, int(t.max), t.desc, "" if int(E.nivel) >= int(t.nivel) else " (nível %d)" % int(t.nivel)], null if int(E.nivel) >= int(t.nivel) else Color("#7d8aa3"))
			if lider and int(E.pontosLivres) > 0 and n < int(t.max) and int(E.nivel) >= int(t.nivel):
				l.add_child(JanelasSocial._bt("+1", func(): _evo_pedido("guilda:talento", {"id": tid}), false, "talento_" + tid))
		if lider and int(E.pontos) - int(E.pontosLivres) > 0:
			corpo.add_child(JanelasSocial._bt("Trocar talentos (%d Fundos)" % int(GD.get("trocarTalentosFundos", 1000)), func(): _evo_pedido("guilda:talentosTrocar"), false, "trocar_talentos"))
		# tesouro: doar ouro e estandartes
		corpo.add_child(JanelasSocial._rot("Tesouro", Tema.OURO))
		var f := HBoxContainer.new()
		corpo.add_child(f)
		var o := JanelasSocial._campo("Ouro para doar", "doar_ouro", 9)
		f.add_child(o)
		f.add_child(JanelasSocial._bt("Doar", func(): _evo_pedido("guilda:doar", {"bronze": int(o.text) if o.text.is_valid_int() else 0}), false, "doar"))
		var est = E.get("estandarte")
		if est is Dictionary:
			corpo.add_child(JanelasSocial._rot("⚑ Estandarte erguido por %s" % est.get("por", "?"), Color("#7cf0a0")))
		elif S.pode("estandarte"):
			for e in GD.get("estandartes", []):
				var eid: String = e.id
				var l2 := _linha("%s — %s (%d Fundos)" % [e.nome, e.desc, int(e.fundos)])
				l2.add_child(JanelasSocial._bt("Erguer", func(): _evo_pedido("guilda:estandarte", {"id": eid}), false, "estandarte_" + eid))
		# Pedidos da Semana
		corpo.add_child(JanelasSocial._rot("Pedidos da Semana", Tema.OURO))
		var P = E.get("pedidos")
		var lp: Array = P.get("lista", []) if P is Dictionary else []
		for i in lp.size():
			var p: Dictionary = lp[i]
			var k := i
			var tem := Regras.contar(jogo.itens.get("inventory", []), p.item)
			var l3 := _linha("%s %d/%d (%.1f pontos cada) — você tem %d" % [Regras.item(Dados.tabelas, p.item).get("name", p.item), int(p.feito), int(p.qtd), float(p.pontos), tem])
			if tem > 0 and int(p.feito) < int(p.qtd):
				l3.add_child(JanelasSocial._bt("Entregar", func(): _evo_pedido("guilda:pedido", {"i": k}), false, "pedido_%d" % k))
	func _guilda_bau(g: Dictionary) -> void:
		var S: SocialCliente = jogo.social
		corpo.add_child(JanelasSocial._rot("Baú da guilda (toque para retirar%s)" % ("" if S.pode("retirar") else " — só quem o líder escolher"), null, true))
		var gb := GridContainer.new()
		gb.columns = 10
		corpo.add_child(gb)
		var bau: Array = g.get("bau", [])
		for j in bau.size():
			var s = bau[j]
			var d := Regras.item(Dados.tabelas, s.id) if s is Dictionary else {}
			var b := ItensUI.slot(d, s, 46)
			b.name = "bau_%d" % j
			var k := j
			if s is Dictionary:
				b.pressed.connect(func(): S.pedir("guilda:bauRetirar", {"j": k}))
			gb.add_child(b)
		corpo.add_child(JanelasSocial._rot("Mochila (toque para guardar)", null, true))
		var gm := GridContainer.new()
		gm.columns = 10
		corpo.add_child(gm)
		var inv: Array = jogo.itens.get("inventory", [])
		for i in inv.size():
			var s = inv[i]
			if not s is Dictionary:
				continue
			var b := ItensUI.slot(Regras.item(Dados.tabelas, s.id), s, 46)
			b.name = "inv_%d" % i
			var k := i
			b.pressed.connect(func(): S.pedir("guilda:bauGuardar", {"slot": k}))
			gm.add_child(b)
		for r in g.get("bauLog", []).slice(0, 8):
			corpo.add_child(JanelasSocial._rot("%s %s %s ×%d" % [r.persNome, r.acao, Regras.item(Dados.tabelas, r.itemId).get("name", r.itemId), int(r.qtd)], null, true))
	var _juri_info := {}
	func _juri() -> void:   # fila de jurados e os juízes (honestos e corruptos)
		if _juri_info.is_empty():
			corpo.add_child(JanelasSocial._rot("Carregando…", null, true))
			_pedir_juri()
			return
		var f: Dictionary = _juri_info.fila
		corpo.add_child(JanelasSocial._rot("Fila de jurados: %s" % (("você é o %dº de %d" % [int(f.posicao), int(f.total)]) if int(f.posicao) else "%d na fila (você não está)" % int(f.total)), Tema.OURO))
		if int(f.posicao):
			corpo.add_child(JanelasSocial._bt("Sair da fila", func(): _juri_acao("juri:sairFila"), false, "juri_sair"))
		else:
			corpo.add_child(JanelasSocial._bt("Entrar na fila de jurados", func(): _juri_acao("juri:cadastrar"), true, "juri_cadastrar"))
		corpo.add_child(JanelasSocial._rot("Quando alguém marcado morre, os primeiros da fila são chamados (jurados + 1 juiz sorteado). Recompensa em ouro.", null, true))
		var e: Dictionary = _juri_info.est
		for par in [["Juízes honestos", "honestos"], ["Juízes corruptos", "corruptos"]]:
			corpo.add_child(JanelasSocial._rot(par[0], Tema.OURO))
			var l: Array = e.get(par[1], [])
			if l.is_empty():
				corpo.add_child(JanelasSocial._rot("Ninguém ainda.", null, true))
			for x in l:
				corpo.add_child(JanelasSocial._rot("%s — %d julgamento(s), %d suborno(s)" % [x.nome, int(x.vezes), int(x.subornos)]))
	func _pedir_juri() -> void:
		var f := await Rede.pedir("juri:fila")
		var e := await Rede.pedir("juri:estatisticas")
		if is_instance_valid(self) and not f.has("erro"):
			_juri_info = {"fila": f, "est": e if not e.has("erro") else {}}
			atualizar()
	func _juri_acao(t: String) -> void:
		var x := await Rede.pedir(t)
		if x.has("erro"):
			jogo.avisar(str(x.erro))
			return
		jogo.avisar("Você entrou na fila de jurados (%dº)." % int(x.posicao) if t == "juri:cadastrar" else "Você saiu da fila de jurados.")
		_juri_info = {}
		_pedir_juri()
	func _perto() -> void:
		var n := 0
		for id in jogo.outros.jogadores:
			var o = jogo.outros.jogadores[id]
			if not o.no.visible or o.no.position.distance_to(jogo.heroi.position) > 640:
				continue
			n += 1
			var info: Dictionary = o.info
			var jid := str(id)
			var l := _linha("%s — %s Nv %d" % [info.get("nome", "?"), JanelasSocial.classe_nome(info.get("classe")), int(info.get("nivel", 1))])
			l.add_child(JanelasSocial._bt("Menu", func(): jogo.menu_jogador({"jid": jid}), false, "menu_" + jid))
		if n == 0:
			corpo.add_child(JanelasSocial._rot("Ninguém perto.", null, true))

# ================================================================ MENU DO JOGADOR
class MenuJogador extends Janela:
	var jogo: Jogo
	var alvo := {}
	var d := {}
	func _init(j: Jogo, a: Dictionary) -> void:
		super("Jogador")
		jogo = j
		alvo = a
	func _ready() -> void:
		super()
		var x := await Rede.pedir("social:jogador", alvo)
		if x.has("erro"):
			jogo.avisar(str(x.erro))
			fechar()
			return
		d = x
		if is_instance_valid(self):
			atualizar()
	func montar() -> void:
		if d.is_empty():
			corpo.add_child(JanelasSocial._rot("Carregando…", null, true))
			return
		var S: SocialCliente = jogo.social
		var g = d.get("guilda")
		corpo.add_child(JanelasSocial._rot("%s — %s Nv %d%s" % [d.nome, JanelasSocial.classe_nome(d.classe), int(d.nivel), " · %s [%s]" % [g.nome, g.tag] if g is Dictionary else ""], Tema.OURO))
		corpo.add_child(JanelasSocial._rot("online" if d.online else "offline", Color("#6fd69a") if d.online else Color("#7d8aa3")))
		var pid := int(d.persId)
		var nome := str(d.nome)
		var f := HFlowContainer.new()
		corpo.add_child(f)
		f.add_child(JanelasSocial._bt("Inspecionar", func(): jogo.inspecionar(pid), false, "inspecionar"))
		if d.online:
			f.add_child(JanelasSocial._bt("Privado", func(): fechar(); jogo.janela = null; jogo.privado_com(nome), false, "privado"))
			f.add_child(JanelasSocial._bt("Trocar", func(): _f("troca:pedir"), false, "trocar"))
			var jid := str(d.jid)
			f.add_child(JanelasSocial._bt("Atacar", func():   # PvP: o servidor confere PK, zona, facção e distância
				jogo.combate.selecionar_jogador(jid)
				fechar()
				jogo.janela = null, false, "atacar"))
			if not d.mesmoGrupo:
				f.add_child(JanelasSocial._bt("Convidar p/ grupo", func(): _f("grupo:convidar"), false, "grupo"))
			if d.podeConvidarGuilda:
				f.add_child(JanelasSocial._bt("Convidar p/ guilda", func(): _f("guilda:convidar"), false, "guilda"))
		if not d.amigo and not d.pedidoEnviado:
			f.add_child(JanelasSocial._bt("Adicionar amigo", func(): _f("amigos:pedir"), false, "amigo"))
		elif d.amigo:
			f.add_child(JanelasSocial._bt("Remover amigo", func(): _f("amigos:remover"), false, "remover"))
		f.add_child(JanelasSocial._bt("Desbloquear" if d.bloqueado else "Bloquear", func(): _f("social:desbloquear" if d.bloqueado else "social:bloquear"), false, "bloquear"))
		f.add_child(JanelasSocial._bt("Denunciar", func(): jogo.trocar_janela(JanelasSocial.Denuncia.new(jogo, d)), false, "denunciar"))
		S.regras = S.regras   # (nada a mudar: só mostra)
	func _f(t: String) -> void:
		var x := await jogo.social.pedir(t, {"persId": int(d.persId)})
		if x.has("erro"):
			return
		var ok := {"troca:pedir": "Pedido de troca enviado.", "grupo:convidar": "Convite para o grupo enviado.", "guilda:convidar": "Convite para a guilda enviado.",
			"amigos:pedir": "Agora vocês são amigos." if x.get("amigos") else "Pedido de amizade enviado.", "amigos:remover": "Amigo removido.",
			"social:bloquear": "Jogador bloqueado.", "social:desbloquear": "Jogador desbloqueado."}
		jogo.avisar(str(ok.get(t, "Feito.")))
		var y := await Rede.pedir("social:jogador", {"persId": int(d.persId)})
		if not y.has("erro") and is_instance_valid(self):
			d = y
			atualizar()

# ================================================================ INSPECIONAR (só o equipamento em uso)
class Inspecionar extends Janela:
	var d := {}
	func _init(x: Dictionary) -> void:
		super("Inspecionar")
		d = x
	func montar() -> void:
		var g = d.get("guilda")
		corpo.add_child(JanelasSocial._rot("%s — %s Nv %d%s" % [d.nome, JanelasSocial.classe_nome(d.classe), int(d.nivel), " · %s [%s]" % [g.nome, g.tag] if g is Dictionary else ""], Tema.OURO))
		var gr := GridContainer.new()
		gr.columns = 6
		corpo.add_child(gr)
		var eq: Dictionary = d.get("equipment", {})
		var meta: Dictionary = d.get("equipMeta", {})
		for slot in eq:
			if eq[slot] == null:
				continue
			var s := {"id": eq[slot], "qty": 1}
			if meta.get(slot) is Dictionary:
				s.meta = meta[slot]
			var b := ItensUI.slot(Regras.item(Dados.tabelas, eq[slot]), s, 54)
			b.tooltip_text = str(Regras.item(Dados.tabelas, eq[slot]).get("name", eq[slot]))
			b.pressed.connect(func(): ItensUI.cartao(self, s.id, s.get("meta"), []))
			gr.add_child(b)
		if eq.values().all(func(v): return v == null):
			corpo.add_child(JanelasSocial._rot("Sem equipamento.", null, true))

# ================================================================ DENUNCIAR (painel /admin → Denúncias)
class Denuncia extends Janela:
	var jogo: Jogo
	var d := {}
	func _init(j: Jogo, x: Dictionary) -> void:
		super("Denunciar")
		jogo = j
		d = x
	func montar() -> void:
		corpo.add_child(JanelasSocial._rot("Denunciar %s" % d.get("nome", "?"), Tema.OURO))
		var op := OptionButton.new()
		op.name = "motivo"
		var ms: Array = jogo.social.regras.get("motivos", Dados.obter("servidor").get("social", {}).get("denuncia", {}).get("motivos", []))
		for mo in ms:
			op.add_item(str(mo))
		corpo.add_child(op)
		var t := JanelasSocial._campo("O que aconteceu (opcional)", "texto", 300)
		corpo.add_child(t)
		var pid := int(d.get("persId", 0))
		corpo.add_child(JanelasSocial._bt("Enviar denúncia", func():
			var x := await Rede.pedir("social:denunciar", {"persId": pid, "motivo": ms[op.selected] if op.selected >= 0 else "", "texto": t.text})
			jogo.avisar(str(x.erro) if x.has("erro") else "Denúncia enviada. Obrigado!")
			if not x.has("erro"):
				fechar(), true, "enviar"))

# ================================================================ REPORTAR bug ou melhoria (painel /admin → Reportes)
class Reporte extends Janela:
	var jogo: Jogo
	var tipo := "bug"
	func _init(j: Jogo) -> void:
		super("Reportar")
		jogo = j
	func montar() -> void:
		var h := HBoxContainer.new()
		corpo.add_child(h)
		h.add_child(JanelasSocial._bt("Bug", func(): tipo = "bug"; atualizar(), tipo == "bug", "bug"))
		h.add_child(JanelasSocial._bt("Melhoria", func(): tipo = "melhoria"; atualizar(), tipo == "melhoria", "melhoria"))
		var t := JanelasSocial._campo("Conte o que aconteceu ou a sua ideia", "texto", 1000)
		corpo.add_child(t)
		corpo.add_child(JanelasSocial._bt("Enviar", func():
			var x := await Rede.pedir("social:reportar", {"tipo": tipo, "texto": t.text, "aparelho": OS.get_name(), "versao": str(ProjectSettings.get_setting("application/config/version", ""))})
			jogo.avisar(str(x.erro) if x.has("erro") else "Recebido (nº %d). Obrigado!" % int(x.id))
			if not x.has("erro"):
				fechar(), true, "enviar"))

# ================================================================ TROCA
class Troca extends Janela:
	var jogo: Jogo
	var _din: LineEdit
	func _init(j: Jogo) -> void:
		super("Troca")
		jogo = j
	func _ready() -> void:
		super()
		jogo.social.mudou.connect(func(): if is_instance_valid(self) and not (is_instance_valid(_din) and _din.has_focus()): atualizar())
	func fechar() -> void:
		if jogo.social.troca is Dictionary:   # fechar a janela cancela a troca
			Rede.pedir("troca:cancelar")
		super()
	func montar() -> void:
		var T = jogo.social.troca
		if not T is Dictionary:
			corpo.add_child(JanelasSocial._rot("A troca acabou.", null, true))
			return
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		corpo.add_child(h)
		for par in [[T.eu, "Você oferece", true], [T.outro, "%s oferece" % T.outro.nome, false]]:
			var l: Dictionary = par[0]
			var v := VBoxContainer.new()
			v.name = "minha" if par[2] else "dele"
			h.add_child(v)
			v.add_child(JanelasSocial._rot("%s%s" % [par[1], " ✔" if l.ok else ""], Color("#6fd69a") if l.ok else Tema.OURO))
			var g := GridContainer.new()
			g.columns = 4
			v.add_child(g)
			for x in l.itens:
				var s := {"id": x.id, "qty": int(x.qtd)}
				if x.get("meta") is Dictionary:
					s.meta = x.meta
				var b := ItensUI.slot(Regras.item(Dados.tabelas, x.id), s, 46)
				var slot := int(x.slot)
				if par[2]:
					b.pressed.connect(func(): _tirar(slot))
				else:
					b.pressed.connect(func(): ItensUI.cartao(self, s.id, s.get("meta"), []))
				g.add_child(b)
			if l.itens.is_empty():
				v.add_child(JanelasSocial._rot("nada", null, true))
			v.add_child(JanelasSocial._rot("Ouro: %d" % int(l.bronze), Tema.OURO))
		var d := HBoxContainer.new()
		corpo.add_child(d)
		_din = JanelasSocial._campo("Ouro", "ouro", 12)
		_din.text = str(int(T.eu.bronze)) if int(T.eu.bronze) else ""
		d.add_child(_din)
		d.add_child(JanelasSocial._bt("Pôr ouro", func(): _oferta(T.eu.itens, int(_din.text) if _din.text.is_valid_int() else 0), false, "por_ouro"))
		corpo.add_child(JanelasSocial._rot("Mochila (toque para oferecer)", null, true))
		var gm := GridContainer.new()
		gm.columns = 10
		corpo.add_child(gm)
		var inv: Array = jogo.itens.get("inventory", [])
		var na_oferta := {}
		for x in T.eu.itens:
			na_oferta[int(x.slot)] = true
		for i in inv.size():
			var s = inv[i]
			if not s is Dictionary or na_oferta.has(i):
				continue
			var b := ItensUI.slot(Regras.item(Dados.tabelas, s.id), s, 46)
			b.name = "inv_%d" % i
			var k := i
			var q := int(s.get("qty", 1))
			b.pressed.connect(func(): _por(k, q))
			gm.add_child(b)
		var a := HBoxContainer.new()
		a.alignment = BoxContainer.ALIGNMENT_END
		corpo.add_child(a)
		a.add_child(JanelasSocial._bt("Cancelar", func(): fechar(), false, "cancelar"))
		a.add_child(JanelasSocial._bt("Confirmar" if not T.eu.ok else "Esperando…", func(): _confirmar(), true, "confirmar"))
	func _itens_pedido(l: Array) -> Array:
		return l.map(func(x): return {"slot": int(x.slot), "qtd": int(x.qtd)})
	func _oferta(l: Array, bronze: int) -> void:
		var x := await Rede.pedir("troca:oferta", {"itens": _itens_pedido(l), "bronze": bronze})
		if x.has("erro"):
			jogo.avisar(str(x.erro))
	func _por(slot: int, q: int) -> void:
		var T = jogo.social.troca
		var l := _itens_pedido(T.eu.itens)
		l.append({"slot": slot, "qtd": q})
		_oferta(l, int(T.eu.bronze))
	func _tirar(slot: int) -> void:
		var T = jogo.social.troca
		_oferta(_itens_pedido(T.eu.itens).filter(func(x): return x.slot != slot), int(T.eu.bronze))
	func _confirmar() -> void:
		var T = jogo.social.troca
		var x := await Rede.pedir("troca:confirmar", {"ver": int(T.ver)})
		if x.has("erro"):
			jogo.avisar(str(x.erro))

# ================================================================ MESTRE DA GUILDA (prédio da Guilda): criar a guilda e a Loja da Guilda
class MestreGuilda extends Janela:
	var jogo: Jogo
	var moedas := 0
	var nivel := 0
	var nivel_contrib := 1
	func _init(j: Jogo) -> void:
		super("Mestre da Guilda")
		jogo = j
	func _ready() -> void:
		super()
		_carregar()
	func _carregar() -> void:
		var x := await Rede.pedir("guilda:evo")
		if x.has("erro") or not is_instance_valid(self):
			return
		moedas = int(x.get("moedas", 0))
		var E = x.get("evo")
		nivel = int(E.nivel) if E is Dictionary else 0
		nivel_contrib = int(E.eu.nivelContrib.nivel) if E is Dictionary and E.get("eu") is Dictionary else 1
		atualizar()
	func montar() -> void:
		var S: SocialCliente = jogo.social
		var GD: Dictionary = Dados.obter("servidor").get("social", {}).get("guilda", {})
		if not S.guilda is Dictionary:
			corpo.add_child(JanelasSocial._rot("Você não está numa guilda. Crie a sua aqui (custa %d de ouro) ou aceite um convite." % int(GD.get("custoBronze", 0)), null, true))
			var f := HBoxContainer.new()
			corpo.add_child(f)
			var n := JanelasSocial._campo("Nome da guilda", "guilda_nome", int(GD.get("nomeMax", 20)))
			var t := JanelasSocial._campo("Tag", "guilda_tag", int(GD.get("tagMax", 5)))
			t.custom_minimum_size.x = 90
			f.add_child(n)
			f.add_child(t)
			f.add_child(JanelasSocial._bt("Criar", func():
				var x := await S.pedir("guilda:criar", {"nome": n.text, "tag": t.text})
				if not x.has("erro"):
					jogo.avisar("Guilda criada!")
					_carregar(), true, "criar_guilda"))
			return
		corpo.add_child(JanelasSocial._rot("Loja da Guilda — %s: %d · guilda nível %d · sua contribuição nível %d" % [GD.get("moedaNome", "Moedas"), moedas, nivel, nivel_contrib], Tema.OURO))
		for o in GD.get("loja", {}).get("itens", []):
			var it := Regras.item(Dados.tabelas, o.item)
			if it.is_empty():
				continue
			var falta := ""
			if nivel < int(o.get("nivel", 1)):
				falta = " (guilda nível %d)" % int(o.nivel)
			elif nivel_contrib < int(o.get("contribNivel", 1)):
				falta = " (contribuição nível %d)" % int(o.contribNivel)
			var l := HBoxContainer.new()
			l.add_theme_constant_override("separation", 6)
			corpo.add_child(l)
			l.add_child(ItensUI.slot(it, {"id": o.item, "qty": 1}, 40))
			l.add_child(JanelasSocial._rot("%s — %d %s%s" % [it.get("name", o.item), int(o.moedas), GD.get("moedaNome", "Moedas"), falta], Color("#7d8aa3") if falta != "" else null))
			var iid: String = o.item
			var b := JanelasSocial._bt("Comprar", func():
				var x := await Rede.pedir("guilda:lojaComprar", {"item": iid, "qtd": 1})
				if x.has("erro"):
					jogo.avisar(str(x.erro))
					return
				jogo.avisar("Comprado: %s." % Regras.item(Dados.tabelas, iid).get("name", iid))
				moedas = int(x.get("moedas", moedas))
				if is_instance_valid(self):
					atualizar(), false, "comprar_" + iid)
			b.disabled = falta != "" or moedas < int(o.moedas)
			l.add_child(b)
