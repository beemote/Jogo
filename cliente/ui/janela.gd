extends PanelContainer
class_name Janela
# JANELA DO JOGO (as .win do HTML, src/ui/hud.js): painel azul-escuro com a linha por dentro e os cantinhos dourados (tema v3), título,
# botão ✕; abre centralizada, cabe na tela deitada do celular (rola por dentro se precisar). Cada janela (mochila, personagem…) herda
# desta e monta o seu conteúdo em `corpo`.

signal fechou

var titulo := ""
var tecla := ""              # a tecla de atalho mostrada ao lado do título (como o HTML: "Personagem C")
var corpo: VBoxContainer
var _rolar: ScrollContainer
var _titulo_l: Label

func _init(t := "") -> void:
	titulo = t

func _ready() -> void:
	Som.tocar("ui_open")
	theme = Tema.tema()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_theme_constant_override("separation", 8)
	_titulo_l = Label.new()   # título pequeno e forte (header da .win do HTML)
	_titulo_l.text = titulo
	_titulo_l.add_theme_font_override("font", Nome.fonte(true))
	_titulo_l.add_theme_font_size_override("font_size", 20)
	_titulo_l.add_theme_color_override("font_color", Color("#e8eefb"))
	topo.add_child(_titulo_l)
	var tk := Label.new()
	tk.name = "Tecla"
	tk.text = tecla
	tk.add_theme_font_size_override("font_size", 14)
	tk.add_theme_color_override("font_color", Tema.APAGADO)
	tk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topo.add_child(tk)
	var x := Button.new()   # o ✕ num quadradinho vermelho
	x.name = "Fechar"
	x.text = "✕"
	x.custom_minimum_size = Vector2(36, 34)
	x.add_theme_font_size_override("font_size", 16)
	x.add_theme_color_override("font_color", Color.WHITE)
	x.add_theme_stylebox_override("normal", Tema.caixa(Color("#7a1c26"), Color("#c24a52"), 2, 2))
	x.add_theme_stylebox_override("hover", Tema.caixa(Color("#9a2632"), Color("#e06a72"), 2, 2))
	x.add_theme_stylebox_override("pressed", Tema.caixa(Color("#5a141c"), Color("#c24a52"), 2, 2))
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(fechar)
	topo.add_child(x)
	_rolar = ScrollContainer.new()
	_rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_rolar)
	corpo = VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 8)
	_rolar.add_child(corpo)
	montar()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar.call_deferred()

func montar() -> void:   # as janelas filhas preenchem `corpo`
	pass

func atualizar() -> void:   # dados mudaram: monta de novo
	for c in corpo.get_children():   # sai da árvore já (o queue_free só apaga no fim do quadro e os nomes novos ficariam repetidos)
		corpo.remove_child(c)
		c.queue_free()
	montar()
	_ajustar.call_deferred()

func _ajustar() -> void:
	var tela := get_viewport_rect().size
	_rolar.custom_minimum_size = Vector2.ZERO   # mede a moldura (título, margens) sem a área que rola — antes era 90 px fixos e a janela crescia a cada atualização
	var moldura: float = get_combined_minimum_size().y - _rolar.get_combined_minimum_size().y
	var quer := corpo.get_combined_minimum_size() + Vector2(60, moldura)
	# celular: a janela fica entre a HUD de cima e o arco de habilidades (como o HTML); PC: quase a tela toda
	var max_h := tela.y - (250.0 if Controles.toque else 110.0)
	var alvo := Vector2(minf(quer.x, tela.x - 24), minf(quer.y, max_h))
	_rolar.custom_minimum_size = Vector2(alvo.x - 52, alvo.y - moldura)
	size = alvo
	reset_size()
	position = Vector2((tela.x - size.x) / 2, (tela.y - size.y) / 2 + (-10.0 if Controles.toque else 0.0)).round()
	position.y = maxf(position.y, 108.0 if Controles.toque else 12.0)

func fechar() -> void:
	Som.tocar("ui_close")
	fechou.emit()
	queue_free()

func _gui_input(e: InputEvent) -> void:   # arrastar a janela pelo painel (PC)
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		position += e.relative
