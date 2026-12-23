extends Control
class_name ChatUI
# O CHAT DA HUD (#chat do HTML, src/ui/hud.js + hudSocial.js, tema V3): abas Geral (tudo), Local, Global, Grupo, Guilda, Privado, Júri e
# Sistema (os avisos do jogo); o registro e o campo de escrever embaixo. Tocar numa aba de canal também escolhe por onde a mensagem vai
# (os atalhos /g /p /gu /l /w /r /j continuam valendo — cliente/social_cliente.gd).
#   • PC: fixo embaixo à esquerda (330 de largura); Enter abre o campo.
#   • Celular: escondido embaixo; a ALÇA no rodapé do meio sobe o chat junto com ela, tocar de novo desce (como o HTML).

signal mandar(texto: String)

const ABAS := [["geral", "Geral"], ["local", "Local"], ["global", "Global"], ["grupo", "Grupo"], ["guilda", "Guilda"], ["privado", "Privado"], ["juri", "Júri"], ["sistema", "Sistema"]]
const MAX := 120

var jogo = null
var aba := "geral"
var aberto := false              # celular: o chat está em cima
var msgs: Array = []             # [{ canal, texto, cor }]
var log_box: VBoxContainer
var campo: LineEdit
var alca: Button
var _rolar: ScrollContainer
var _abas: HBoxContainer
var _y_alvo := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var abas_rolar := ScrollContainer.new()
	abas_rolar.name = "AbasRolar"
	abas_rolar.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	abas_rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(abas_rolar)
	_abas = HBoxContainer.new()
	_abas.add_theme_constant_override("separation", 4)
	abas_rolar.add_child(_abas)
	for par in ABAS:
		var b := Button.new()
		b.name = "aba_" + par[0]
		b.text = par[1]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Tema.fonte_titulo())
		b.add_theme_font_size_override("font_size", 11)
		var id: String = par[0]
		b.pressed.connect(func(): escolher(id))
		_abas.add_child(b)
	_rolar = ScrollContainer.new()
	_rolar.name = "Registro"
	_rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_rolar)
	log_box = VBoxContainer.new()
	log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_box.add_theme_constant_override("separation", 1)
	_rolar.add_child(log_box)
	campo = LineEdit.new()
	campo.name = "Campo"
	campo.max_length = int(Dados.obter("servidor").get("rede", {}).get("chatMax", 200))
	campo.placeholder_text = "Enter para conversar"
	campo.add_theme_font_override("font", Nome.fonte())
	campo.add_theme_font_size_override("font_size", 13)
	campo.add_theme_stylebox_override("normal", Tema.caixa(Color8(0x0c, 0x09, 0x06), Tema.LINHA, 2, 0))
	campo.add_theme_stylebox_override("focus", Tema.caixa(Color8(0x0c, 0x09, 0x06), Tema.CIANO, 2, 0))
	campo.text_submitted.connect(func(t):
		campo.text = ""
		campo.release_focus()
		mandar.emit(t))
	campo.focus_entered.connect(func(): Controles.travado = true)
	campo.focus_exited.connect(func(): Controles.travado = false)
	add_child(campo)
	_pintar_abas()
	get_viewport().size_changed.connect(posicionar)

func _draw() -> void:
	Tema.quadro(self, Rect2(Vector2.ZERO, size))

func escolher(id: String) -> void:
	aba = id
	if jogo and jogo.social and id in ["local", "global", "grupo", "guilda", "privado", "juri"]:
		jogo.social.canal = id
		campo.placeholder_text = jogo.social.dica()
	_pintar_abas()
	_refazer()

func _pintar_abas() -> void:
	for b in _abas.get_children():
		var on: bool = b.name == "aba_" + aba
		b.add_theme_stylebox_override("normal", Tema.caixa(Tema.OURO if on else Color8(0x2e, 0x22, 0x18), Tema.BORDA, 2, 0))
		b.add_theme_stylebox_override("hover", Tema.caixa(Tema.OURO if on else Color8(0x42, 0x32, 0x24), Tema.BORDA, 2, 0))
		b.add_theme_color_override("font_color", Tema.BORDA if on else Tema.APAGADO)
		b.add_theme_color_override("font_hover_color", Tema.BORDA if on else Tema.TEXTO)
		for k in ["normal", "hover"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(k)
			sb.content_margin_left = 6
			sb.content_margin_right = 6
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2

func _passa(m: Dictionary) -> bool:
	return aba == "geral" or m.canal == aba

func adicionar(texto: String, cor := Color.WHITE, canal := "local") -> void:
	var m := {"canal": canal, "texto": texto, "cor": cor}
	msgs.append(m)
	while msgs.size() > MAX:
		msgs.pop_front()
	if _passa(m):
		_linha(m)
		while log_box.get_child_count() > MAX:
			log_box.get_child(0).free()
		_descer.call_deferred()

func _linha(m: Dictionary) -> void:
	var l := Label.new()
	l.name = "linha"
	l.text = m.texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("font", Nome.fonte())
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", m.cor)
	l.add_theme_color_override("font_outline_color", Tema.BORDA)
	l.add_theme_constant_override("outline_size", 3)
	log_box.add_child(l)

func _refazer() -> void:
	for c in log_box.get_children():
		log_box.remove_child(c)
		c.queue_free()
	for m in msgs:
		if _passa(m):
			_linha(m)
	_descer.call_deferred()

func _descer() -> void:
	await get_tree().process_frame
	_rolar.scroll_vertical = int(_rolar.get_v_scroll_bar().max_value)

func alternar() -> void:   # celular: a alça sobe/desce o chat
	aberto = not aberto
	posicionar()
	if aberto:
		campo.grab_focus()

func abrir_campo() -> void:
	if Controles.toque and not aberto:
		alternar()
		return
	campo.grab_focus()

# hud.css: PC = left 12, bottom 18, largura 330, registro 112; celular = embaixo no meio, min(420, 46% da largura), registro 96, escondido
func posicionar() -> void:
	var tela := get_viewport_rect().size
	var C := JanelaConfig.ler()   # tamanho do chat (Configurações: chatW / chatH, como o HTML)
	var reg := (96.0 if Controles.toque else 112.0) * float(C.get("chatH", 1.0))
	var w := minf((minf(420.0, tela.x * 0.46) if Controles.toque else 330.0) * float(C.get("chatW", 1.0)), tela.x - 24)
	reg = minf(reg, tela.y * 0.6)
	size = Vector2(w, 10 + 26 + 4 + reg + 4 + 30 + 8)
	(get_node("AbasRolar") as Control).position = Vector2(8, 8)
	(get_node("AbasRolar") as Control).size = Vector2(w - 16, 28)
	_rolar.position = Vector2(8, 40)
	_rolar.size = Vector2(w - 16, reg)
	campo.position = Vector2(8, 44 + reg)
	campo.size = Vector2(w - 16, 30)
	if Controles.toque:
		position = Vector2((tela.x - w) / 2, tela.y - (size.y if aberto else -12.0))
		visible = true
		if alca:
			alca.visible = true
			alca.position = Vector2((tela.x - 56) / 2, (position.y - 32) if aberto else (tela.y - 10 - 34))
	else:
		position = Vector2(12, tela.y - 18 - size.y)
		visible = true
		if alca:
			alca.visible = false
	queue_redraw()

func tem(trecho: String) -> bool:   # alguma linha do chat tem esse texto (testes)
	return msgs.any(func(m): return trecho in str(m.texto))
