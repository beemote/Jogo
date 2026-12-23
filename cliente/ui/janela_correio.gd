extends Janela
class_name JanelaCorreio
# CAIXA DE CORREIO (winCorreio do HTML): abas Caixa (cartas recebidas: ler, retirar anexos, devolver, apagar), Escrever (para quem — os
# amigos aparecem para tocar —, assunto, texto, ouro e até anexosMax itens da mochila; o selo aparece antes de mandar) e Enviadas.
# Só mostra e pede: o servidor (servidor/correio_servidor.gd) confere, cobra o selo e guarda os anexos até quem recebe retirar.

var jogo: Jogo
var aba := "caixa"
var caixa := {}
var regras := {}
var lendo = null                 # a carta aberta
var anexos := {}                 # escrevendo: espaço da mochila → quantidade
var _para: LineEdit
var _assunto: LineEdit
var _texto: TextEdit
var _ouro: LineEdit

func _init(j: Jogo) -> void:
	super("Correio")
	jogo = j

func _ready() -> void:
	super()
	var r := await Rede.pedir("correio:regras")
	if not r.has("erro"):
		regras = r
	carregar()

func carregar() -> void:
	var x := await Rede.pedir("correio:caixa")
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	caixa = x
	if is_instance_valid(self):
		atualizar()

func montar() -> void:
	var h := HFlowContainer.new()
	corpo.add_child(h)
	var n := int(caixa.get("naoLidas", 0))
	for par in [["caixa", "Caixa%s" % (" (%d)" % n if n else "")], ["escrever", "Escrever"], ["enviadas", "Enviadas"]]:
		var id: String = par[0]
		h.add_child(JanelasSocial._bt(par[1], func(): _guardar_rascunho(); aba = id; lendo = null; atualizar(), aba == id, "aba_" + id))
	match aba:
		"escrever": _escrever()
		"enviadas": _enviadas()
		_: _caixa()

func _caixa() -> void:
	if lendo is Dictionary:
		_ler(lendo)
		return
	var l: Array = caixa.get("cartas", [])
	if l.is_empty():
		corpo.add_child(JanelasSocial._rot("Nenhuma carta.", null, true))
	for c in l:
		var linha := HBoxContainer.new()
		linha.name = "carta_%d" % int(c.id)
		corpo.add_child(linha)
		var tem: bool = int(c.ouro) > 0 or c.anexos.size() > 0
		linha.add_child(JanelasSocial._rot("%s%s — %s%s" % ["● " if not c.lida else "", c.de, c.assunto, " 📦" if tem else ""], Tema.OURO if not c.lida else null))
		var cid := int(c.id)
		linha.add_child(JanelasSocial._bt("Abrir", func(): _abrir(cid), false, "abrir_%d" % cid))

func _abrir(id: int) -> void:
	var x := await Rede.pedir("correio:ler", {"id": id})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	lendo = x.carta
	caixa.naoLidas = int(x.get("naoLidas", 0))
	for c in caixa.get("cartas", []):
		if int(c.id) == id:
			c.lida = true
	if is_instance_valid(self):
		atualizar()

func _ler(c: Dictionary) -> void:
	corpo.add_child(JanelasSocial._rot("De %s — %s" % [c.de, c.assunto], Tema.OURO))
	if str(c.texto) != "":
		corpo.add_child(JanelasSocial._rot(str(c.texto)))
	var g := HFlowContainer.new()
	corpo.add_child(g)
	for a in c.get("anexos", []):
		var s := {"id": a.itemId, "qty": int(a.qtd)}
		if a.get("meta") is Dictionary:
			s.meta = a.meta
		var b := ItensUI.slot(Regras.item(Dados.tabelas, a.itemId), s, 46)
		b.pressed.connect(func(): ItensUI.cartao(self, s.id, s.get("meta"), []))
		g.add_child(b)
	if int(c.ouro) > 0:
		corpo.add_child(JanelasSocial._rot("Ouro: %d" % int(c.ouro), Tema.OURO))
	var h := HBoxContainer.new()
	corpo.add_child(h)
	var cid := int(c.id)
	h.add_child(JanelasSocial._bt("Voltar", func(): lendo = null; atualizar(), false, "voltar"))
	var pend: bool = int(c.ouro) > 0 or c.get("anexos", []).size() > 0
	if pend:
		h.add_child(JanelasSocial._bt("Retirar", func(): _acao("correio:retirar", cid, "Retirado!"), true, "retirar"))
		if int(c.deId) != 0 and not c.devolvida:
			h.add_child(JanelasSocial._bt("Devolver", func(): _acao("correio:devolver", cid, "Carta devolvida."), false, "devolver"))
	else:
		h.add_child(JanelasSocial._bt("Apagar", func(): _acao("correio:apagar", cid, "Carta apagada."), false, "apagar"))
	if str(c.de) != "" and int(c.deId) != 0:
		var de := str(c.de)
		h.add_child(JanelasSocial._bt("Responder", func(): aba = "escrever"; lendo = null; atualizar(); _para.text = de; _assunto.text = ("Re: " + str(c.assunto)).left(int(regras.get("assuntoMax", 40))), false, "responder"))

func _acao(t: String, id: int, ok: String) -> void:
	var x := await Rede.pedir(t, {"id": id})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	jogo.avisar(ok)
	lendo = null
	carregar()

func _escrever() -> void:
	_para = JanelasSocial._campo("Para (nome do personagem)", "para", 24)
	_assunto = JanelasSocial._campo("Assunto", "assunto", int(regras.get("assuntoMax", 40)))
	_texto = TextEdit.new()
	_texto.name = "texto"
	_texto.placeholder_text = "Mensagem"
	_texto.custom_minimum_size = Vector2(320, 80)
	_texto.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_texto.focus_entered.connect(func(): Controles.travado = true)
	_texto.focus_exited.connect(func(): Controles.travado = false)
	_ouro = JanelasSocial._campo("Ouro (opcional)", "ouro", 10)
	var r = get_meta("rascunho", {})
	_para.text = str(r.get("para", ""))
	_assunto.text = str(r.get("assunto", ""))
	_texto.text = str(r.get("texto", ""))
	_ouro.text = str(r.get("ouro", ""))
	corpo.add_child(_para)
	var am := HFlowContainer.new()
	corpo.add_child(am)
	for a in jogo.social.amigos if jogo.social else []:
		var nome := str(a.nome)
		am.add_child(JanelasSocial._bt(nome, func(): _para.text = nome, false, "amigo_" + nome))
	corpo.add_child(_assunto)
	corpo.add_child(_texto)
	corpo.add_child(_ouro)
	corpo.add_child(JanelasSocial._rot("Anexos (toque na mochila; até %d):" % int(regras.get("anexosMax", 4)), null, true))
	var g := GridContainer.new()
	g.columns = 10
	corpo.add_child(g)
	var inv: Array = jogo.itens.get("inventory", [])
	for i in inv.size():
		var s = inv[i]
		if not s is Dictionary:
			continue
		var b := ItensUI.slot(Regras.item(Dados.tabelas, s.id), s, 44)
		b.name = "inv_%d" % i
		var k := i
		var q := int(s.get("qty", 1))
		if anexos.has(i):
			b.modulate = Color(0.6, 1.0, 0.6)
		b.pressed.connect(func():
			_guardar_rascunho()
			if anexos.has(k):
				anexos.erase(k)
			elif anexos.size() < int(regras.get("anexosMax", 4)):
				anexos[k] = q
			atualizar())
		g.add_child(b)
	var selo := int(regras.get("taxa", 0)) + int(regras.get("taxaPorAnexo", 0)) * anexos.size()
	corpo.add_child(JanelasSocial._rot("Selo: %d de ouro (%d por carta + %d por anexo)" % [selo, int(regras.get("taxa", 0)), int(regras.get("taxaPorAnexo", 0))], Tema.OURO))
	corpo.add_child(JanelasSocial._bt("Enviar", func(): _enviar(), true, "enviar"))

func _guardar_rascunho() -> void:
	if is_instance_valid(_para) and aba == "escrever":
		set_meta("rascunho", {"para": _para.text, "assunto": _assunto.text, "texto": _texto.text, "ouro": _ouro.text})

func _enviar() -> void:
	var l := []
	for k in anexos:
		l.append({"slot": k, "qtd": anexos[k]})
	var x := await Rede.pedir("correio:enviar", {"para": _para.text, "assunto": _assunto.text, "texto": _texto.text, "ouro": int(_ouro.text) if _ouro.text.is_valid_int() else 0, "anexos": l})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	jogo.avisar("Carta enviada para %s (selo %d)." % [x.para, int(x.taxa)])
	anexos.clear()
	set_meta("rascunho", {})
	aba = "enviadas"
	carregar()

func _enviadas() -> void:
	var l: Array = caixa.get("enviadas", [])
	if l.is_empty():
		corpo.add_child(JanelasSocial._rot("Nenhuma carta enviada.", null, true))
	for c in l:
		corpo.add_child(JanelasSocial._rot("Para %s — %s · %s%s" % [c.para, c.assunto, "lida" if c.lida else "não lida", " · retirada" if c.retirada else (" · com anexos" if c.temAnexo else "")], null if c.lida else Tema.OURO))
