extends CanvasLayer
class_name PainelAdmin
# PAINEL DO ADMINISTRADOR (o /admin do HTML — admin/index.html), aberto de dentro do jogo por uma conta de administrador (Configurações →
# "Painel do administrador"). Tudo é pedido ao servidor (servidor/admin_servidor.gd), que confere se a conta é de administrador e anota.
# Abas: Resumo · Jogadores (buscar, ver mochila/banco/porões, dar/tirar item, ouro, nível, banir/desbanir, silenciar, expulsar) · Denúncias ·
# Reportes · Registros · Banco (backups, reset dos jogadores, restaurar) · Regras (editar um arquivo de dados/ e publicar para todos).

var jogo: Jogo
var aba := "resumo"
var raiz: PanelContainer
var corpo: VBoxContainer
var _abas: HBoxContainer
var pers_sel = null

func _init(j: Jogo) -> void:
	jogo = j
	layer = 70

func _ready() -> void:
	raiz = PanelContainer.new()
	raiz.theme = Tema.tema()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.offset_left = 12
	raiz.offset_top = 12
	raiz.offset_right = -12
	raiz.offset_bottom = -12
	add_child(raiz)
	var v := VBoxContainer.new()
	raiz.add_child(v)
	var topo := HBoxContainer.new()
	var t := Label.new()
	t.text = "Painel do administrador"
	t.add_theme_font_override("font", Nome.fonte(true))
	t.add_theme_font_size_override("font_size", 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	var x := Button.new()
	x.name = "Fechar"
	x.text = "✕"
	x.custom_minimum_size = Vector2(36, 34)
	x.pressed.connect(fechar)
	topo.add_child(x)
	v.add_child(topo)
	_abas = HBoxContainer.new()
	for par in [["resumo", "Resumo"], ["jogadores", "Jogadores"], ["denuncias", "Denúncias"], ["reportes", "Reportes"], ["registros", "Registros"], ["banco", "Banco"], ["regras", "Regras do jogo"]]:
		var a: String = par[0]
		var b := Button.new()
		b.name = "aba_" + a
		b.text = par[1]
		b.toggle_mode = true
		b.pressed.connect(func(): ir(a))
		_abas.add_child(b)
	v.add_child(_abas)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	corpo = VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 6)
	rol.add_child(corpo)
	ir("resumo")

func fechar() -> void:
	queue_free()

func ir(a: String) -> void:
	aba = a
	for b in _abas.get_children():
		b.button_pressed = b.name == "aba_" + a
	_limpar()
	match a:
		"resumo": _resumo()
		"jogadores": _jogadores()
		"denuncias": _denuncias()
		"reportes": _reportes()
		"registros": _registros()
		"banco": _banco()
		"regras": _regras()

func _limpar() -> void:
	for c in corpo.get_children():
		corpo.remove_child(c)
		c.queue_free()

func _rot(t: String, cor = null) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if cor != null:
		l.add_theme_color_override("font_color", cor)
	corpo.add_child(l)
	return l

func _bt(t: String, f: Callable, nome := "", onde: Node = null) -> Button:
	var b := Button.new()
	b.text = t
	if nome != "":
		b.name = nome
	b.pressed.connect(f)
	(onde if onde else corpo).add_child(b)
	return b

func _campo(dica: String, nome: String, onde: Node, larg := 140.0) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = dica
	e.name = nome
	e.custom_minimum_size = Vector2(larg, 30)
	onde.add_child(e)
	return e

func _linha() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	corpo.add_child(h)
	return h

func _pedir(t: String, m := {}) -> Dictionary:
	var x := await Rede.pedir(t, m)
	if x.has("erro"):
		jogo.avisar(str(x.erro))
	return x

static func publicar(arq: String, texto: String) -> Dictionary:   # manda o texto em partes; a última publica
	var P := DadosJogo.PARTE_ENVIO
	var n := maxi(1, ceili(texto.length() / float(P)))
	var r := {}
	for i in n:
		r = await Rede.pedir("admin:dados:publicar", {"arquivo": arq, "parte": i, "partes": n, "conteudo": texto.substr(i * P, P)})
		if r.has("erro"):
			return r
	return r

static func data(ms) -> String:
	return Time.get_datetime_string_from_unix_time(int(ms) / 1000, true) if ms != null else "—"

# ---------------------------------------------------------------- abas
func _resumo() -> void:
	var x := await _pedir("admin:resumo")
	if x.has("erro") or aba != "resumo":
		return
	_rot("Online agora: %d · contas: %d · personagens: %d · banidos: %d · itens no jogo: %d" % [x.online.size(), int(x.contas), int(x.personagens), int(x.banidos), int(x.itens)], Tema.OURO)
	_rot("Denúncias abertas: %d · reportes abertos: %d · alertas de segurança (24 h): %d" % [int(x.denunciasAbertas), int(x.reportesAbertos), int(x.seguranca24h)])
	for s in x.get("seguranca24hTipos", []):
		_rot("   %s: %d vezes, %d contas" % [s.tipo, int(s.n), int(s.contas)], Tema.APAGADO)
	for o in x.online:
		var h := _linha()
		var l := Label.new()
		l.text = "%s (%s, Nv %d) — %s %d,%d — %s" % [o.nome, o.classe, int(o.nivel), o.mapa, int(o.x), int(o.y), o.conta]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var pid: int = int(o.persId)
		_bt("Ver", func(): _ver(pid), "ver_%d" % pid, h)

func _jogadores() -> void:
	var h := _linha()
	var busca := _campo("nome do personagem ou e-mail", "busca", h, 300)
	var lista := VBoxContainer.new()
	lista.name = "lista"
	var procurar := func():
		var x := await _pedir("admin:buscar", {"texto": busca.text})
		for c in lista.get_children():
			c.queue_free()
		for p in x.get("personagens", []):
			var hl := HBoxContainer.new()
			var l := Label.new()
			l.text = "%s%s — %s Nv %d — %s%s" % ["● " if p.online else "", p.nome, p.classe, int(p.nivel), str(p.email) if p.email else "convidado", "  [BANIDO]" if int(p.bloqueado) else ""]
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hl.add_child(l)
			var pid: int = int(p.id)
			_bt("Ver", func(): _ver(pid), "ver_%d" % pid, hl)
			lista.add_child(hl)
	_bt("Procurar", procurar, "procurar", h)
	busca.text_submitted.connect(func(_t): procurar.call())
	corpo.add_child(lista)
	procurar.call()

func _ver(pid: int) -> void:   # o personagem: dados, ações e o que ele carrega
	aba = "pers"
	_limpar()
	var x := await _pedir("admin:personagem", {"id": pid})
	if x.has("erro"):
		return
	var p: Dictionary = x.personagem
	var ch = x.character
	pers_sel = pid
	_bt("← Voltar à busca", func(): ir("jogadores"), "voltar")
	_rot("%s — %s, nível %d — conta %s (%s)%s" % [p.nome, p.classe, int(p.nivel), str(p.contaId), str(p.email) if p.email else "convidado", " — ONLINE" if p.online else ""], Tema.OURO)
	if int(p.bloqueado) or p.bloqueado == true:
		_rot("BANIDO até %s: %s" % [data(p.banAte) if p.banAte else "sempre", str(p.banMotivo)], Color("#ff7a7a"))
	if p.get("mudoAte") and int(p.mudoAte) > int(Time.get_unix_time_from_system() * 1000):
		_rot("Silenciado até %s" % data(p.mudoAte), Color("#ffb37a"))
	if ch is Dictionary:
		_rot("Ouro: %d · XP: %s" % [int(ch.get("currency", {}).get("bronze", 0)), str(ch.get("xp"))])
	var h1 := _linha()
	var it := _campo("id do item (ITM_…)", "item", h1, 260)
	var q := _campo("qtd", "qtd", h1, 60)
	_bt("Dar item", func():
		var r := await _pedir("admin:darItem", {"id": pid, "itemId": it.text.strip_edges(), "qtd": int(q.text) if q.text.is_valid_int() else 1})
		if r.get("ok"):
			jogo.avisar("Entregues: %d%s" % [int(r.entregues), (" (sobrou %d: mochila cheia)" % int(r.sobrou)) if int(r.sobrou) else ""])
			_ver(pid), "dar", h1)
	var h2 := _linha()
	var ouro := _campo("ouro", "ouro", h2, 100)
	_bt("Definir ouro", func():
		if (await _pedir("admin:dinheiro", {"id": pid, "bronze": int(ouro.text) if ouro.text.is_valid_int() else -1})).get("ok"):
			_ver(pid), "def_ouro", h2)
	var niv := _campo("nível", "nivel", h2, 70)
	_bt("Definir nível", func():
		if (await _pedir("admin:nivelPers", {"id": pid, "nivel": int(niv.text) if niv.text.is_valid_int() else 0})).get("ok"):
			_ver(pid), "def_nivel", h2)
	var h3 := _linha()
	var horas := _campo("horas (vazio = sempre)", "horas", h3, 170)
	var mot := _campo("motivo", "motivo", h3, 220)
	var cid: int = int(p.contaId)
	_bt("Banir", func():
		if (await _pedir("admin:banir", {"contaId": cid, "horas": float(horas.text) if horas.text.is_valid_float() else 0.0, "motivo": mot.text})).get("ok"):
			_ver(pid), "banir", h3)
	_bt("Desbanir", func():
		if (await _pedir("admin:desbanir", {"contaId": cid})).get("ok"):
			_ver(pid), "desbanir", h3)
	var h4 := _linha()
	var mins := _campo("minutos (0 = liberar)", "minutos", h4, 170)
	_bt("Silenciar no chat", func():
		if (await _pedir("admin:silenciar", {"contaId": cid, "minutos": float(mins.text) if mins.text.is_valid_float() else 0.0, "motivo": mot.text})).get("ok"):
			_ver(pid), "silenciar", h4)
	if p.online:
		_bt("Expulsar (desconectar)", func():
			if (await _pedir("admin:expulsar", {"id": pid, "motivo": mot.text})).get("ok"):
				_ver(pid), "expulsar", h4)
	if not ch is Dictionary:
		return
	var I: Dictionary = Dados.tabelas.items.items
	for par in [["inventory", "Mochila"], ["bankItems", "Banco"], ["vehicleCargo", "Carga do veículo"], ["shipHold", "Porão do barco"], ["boatFish", "Porão de peixes"]]:
		var arr: Array = ch.get(par[0], []) if ch.get(par[0]) is Array else []
		var cheios := []
		for i in arr.size():
			if arr[i] is Dictionary:
				cheios.append(i)
		if cheios.is_empty():
			continue
		_rot("%s (%d):" % [par[1], cheios.size()], Tema.CIANO)
		for i in cheios:
			var s: Dictionary = arr[i]
			var hl := _linha()
			var l := Label.new()
			l.text = "   %s ×%d%s" % [I.get(s.id, {}).get("name", s.id), int(s.get("qty", 1)), (" (%s)" % s.meta.get("rarity")) if s.get("meta") is Dictionary and s.meta.get("rarity") else ""]
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hl.add_child(l)
			var lugar: String = par[0]
			var k: int = i
			_bt("Tirar", func():
				if (await _pedir("admin:tirarItem", {"id": pid, "lugar": lugar, "slot": k, "qtd": int(s.get("qty", 1))})).get("ok"):
					_ver(pid), "tirar_%s_%d" % [lugar, i], hl)

func _denuncias() -> void:
	var x := await _pedir("admin:denuncias", {"estado": "aberta"})
	if aba != "denuncias":
		return
	_rot("Denúncias abertas: %d" % int(x.get("abertas", 0)), Tema.OURO)
	for d in x.get("denuncias", []):
		_rot("#%d %s — %s denunciou %s: %s%s" % [int(d.id), data(d.quando), d.deNome, d.alvoNome, d.motivo, (" — " + str(d.texto)) if d.get("texto") else ""])
		var h := _linha()
		var nota := _campo("anotação", "nota_%d" % int(d.id), h, 260)
		var id: int = int(d.id)
		_bt("Resolver", func():
			if (await _pedir("admin:denuncia:resolver", {"id": id, "nota": nota.text})).get("ok"):
				ir("denuncias"), "resolver_%d" % id, h)
		if d.get("alvoId"):
			var aid: int = int(d.alvoId)
			_bt("Ver o denunciado", func(): _ver(aid), "", h)

func _reportes() -> void:
	var x := await _pedir("admin:reportes", {"estado": "aberto"})
	if aba != "reportes":
		return
	_rot("Reportes abertos: %d" % int(x.get("abertos", 0)), Tema.OURO)
	for r in x.get("reportes", []):
		_rot("#%d %s — %s (%s): %s" % [int(r.id), data(r.quando), str(r.persNome), r.tipo, r.texto])
		var id: int = int(r.id)
		if r.get("resposta"):
			_rot("   ↳ já respondido em %s: %s" % [data(r.get("respondidoEm")), str(r.resposta).left(160)], Color("#9fe39f"))
		var hr := _linha()   # responder: a carta chega no Correio do jogador (e o jogo avisa quando ele entrar)
		var resp := _campo("resposta para o jogador (vai por carta)", "resposta_%d" % id, hr, 420)
		_bt("Responder", func():
			if resp.text.strip_edges() == "":
				jogo.avisar("Escreva a resposta.")
				return
			var rr := await _pedir("admin:reporte:responder", {"id": id, "texto": resp.text})
			if rr.get("ok"):
				jogo.avisar("Carta enviada para %s%s." % [rr.para, " (está online: já foi avisado)" if rr.get("online") else " (vai ver ao entrar)"])
				ir("reportes"), "responder_%d" % id, hr)
		_bt("Responder e corrigir", func():
			if resp.text.strip_edges() == "":
				jogo.avisar("Escreva a resposta.")
				return
			var rr := await _pedir("admin:reporte:responder", {"id": id, "texto": resp.text, "corrigido": true})
			if rr.get("ok"):
				jogo.avisar("Carta enviada para %s e reporte marcado como corrigido." % rr.para)
				ir("reportes"), "responder_corrigir_%d" % id, hr)
		var h := _linha()
		var nota := _campo("anotação (o que foi feito)", "nota_%d" % int(r.id), h, 300)
		_bt("Corrigido", func():
			if (await _pedir("admin:reporte:marcar", {"id": id, "estado": "corrigido", "nota": nota.text})).get("ok"):
				ir("reportes"), "corrigido_%d" % id, h)

func _registros() -> void:
	var h := _linha()
	var tipo := _campo("tipo (ex.: admin, seguranca, navio)", "tipo", h, 300)
	var lista := VBoxContainer.new()
	var carregar := func():
		var x := await _pedir("admin:registros", {"tipo": tipo.text if tipo.text != "" else null, "limite": 200})
		for c in lista.get_children():
			c.queue_free()
		for g in x.get("registros", []):
			var l := Label.new()
			l.text = "%s · %s · %s" % [data(g.quando), g.tipo, str(g.detalhe)]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lista.add_child(l)
	_bt("Mostrar", carregar, "mostrar", h)
	corpo.add_child(lista)
	carregar.call()

func _banco() -> void:
	var x := await _pedir("admin:backups")
	if aba != "banco":
		return
	_rot("Backups: a cada %d min · guarda %d h e 1 por dia por %d dias" % [int(x.get("intervaloMin", 60)), int(x.get("manterHoras", 48)), int(x.get("manterDias", 30))], Tema.OURO)
	_rot("Jogadores agora: %s" % JSON.stringify(x.get("jogadores", {})))
	_bt("Fazer backup agora", func():
		var r := await _pedir("admin:backupFazer")
		if r.get("ok"):
			jogo.avisar("Backup feito: %s" % r.get("arquivo", ""))
			ir("banco"), "backup_agora")
	var h := _linha()
	var conf := _campo("escreva RESETAR JOGADORES ou RESTAURAR", "confirmar", h, 360)
	_bt("Resetar SÓ os jogadores", func():
		var r := await _pedir("admin:resetJogadores", {"confirmar": conf.text})
		if r.get("ok"):
			jogo.avisar("Jogadores apagados (backup antes: %s)." % str(r.get("backup")))
			ir("banco"), "resetar", h)
	for b in x.get("backups", []):
		var hb := _linha()
		var l := Label.new()
		l.text = "%s — %s" % [str(b.get("arquivo", b)), str(b.get("tipo", ""))]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l)
		var arq := str(b.get("arquivo", b))
		_bt("Restaurar jogadores", func():
			var r := await _pedir("admin:restaurarJogadores", {"arquivo": arq, "confirmar": conf.text})
			if r.get("ok"):
				jogo.avisar("Jogadores restaurados de %s." % arq), "", hb)

func _regras() -> void:
	var x := await _pedir("admin:dados:lista")
	if aba != "regras":
		return
	_rot("Escolha um arquivo de regras, edite o texto (JSON) e publique: vale na hora no servidor e os jogadores recebem ao entrar de novo.", Tema.APAGADO)
	var h := _linha()
	var sel := OptionButton.new()
	sel.name = "arquivo"
	for a in x.get("arquivos", []):
		sel.add_item("%s%s" % [a.arquivo, "  (editado)" if a.editado else ""])
		sel.set_item_metadata(sel.item_count - 1, a.arquivo)
	h.add_child(sel)
	var tx := TextEdit.new()
	tx.name = "texto"
	tx.custom_minimum_size = Vector2(0, 420)
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var abrir := func():
		var arq: String = sel.get_item_metadata(sel.selected)
		var t = await DadosJogo.juntar(func(i): return await Rede.pedir("admin:dados:ler", {"arquivo": arq, "parte": i}))
		tx.text = t if t is String else str(t.get("erro", ""))
	_bt("Abrir", abrir, "abrir", h)
	_bt("Publicar", func():
		var r := await PainelAdmin.publicar(sel.get_item_metadata(sel.selected), tx.text)
		if r.has("erro"):
			jogo.avisar(str(r.erro))
		if r.get("ok"):
			jogo.avisar("Publicado: %s." % sel.get_item_metadata(sel.selected)), "publicar", h)
	_bt("Voltar ao original", func():
		if (await _pedir("admin:dados:voltar", {"arquivo": sel.get_item_metadata(sel.selected)})).get("ok"):
			abrir.call()
			jogo.avisar("Voltou ao arquivo original do jogo."), "original", h)
	corpo.add_child(tx)
	if sel.item_count:
		abrir.call()
