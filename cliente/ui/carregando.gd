extends CanvasLayer
class_name Carregando
# TELA DE CARREGAMENTO DO MUNDO — porte de src/ui/carregando.js do HTML (dono 17/10: "faça uma tela de carregamento para o jogo, para mostrar o
# que estiver pronto"): do momento em que o personagem entra até o mapa em volta dele estar montado, a arte de fundo, a lista do que já
# ficou pronto (✔ pronto, ● agora, ○ falta) e a barra; demorando (game.json → carregando.avisoSeg / avisoTotalSeg) avisa; no máximo
# esperaMaxSeg ela some assim mesmo. No Godot as imagens carregam sob demanda, então os passos andam pelo que o jogo já montou de verdade.

const PASSOS := [["conta", "Conta e personagem confirmados"], ["motor", "Preparando o motor do jogo"], ["terreno", "Carregando as imagens do jogo (personagens, objetos, efeitos)"],
	["mapa", "Desenhando o mapa à sua volta"], ["mundo", "Chamando monstros e jogadores"]]
const PESO := {"conta": 2, "motor": 3, "terreno": 78, "mapa": 8, "mundo": 9}
var jogo: Jogo
var t0 := 0
var feito := false
var _caixa: Control
var _ok := {}

func _init(j: Jogo) -> void:
	jogo = j
	layer = 120
	t0 = Time.get_ticks_msec()

func _ready() -> void:
	var fundo := TextureRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.texture = load("res://assets/ui/carregamento_fundo.jpg") if ResourceLoader.exists("res://assets/ui/carregamento_fundo.jpg") else null
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cor := ColorRect.new()
	cor.color = Color8(0x07, 0x10, 0x1c)
	cor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cor)
	add_child(fundo)
	_caixa = Control.new()
	_caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa.draw.connect(_desenhar)
	add_child(_caixa)

func _process(_d: float) -> void:
	if feito:
		return
	var N: Dictionary = Dados.obter("game").get("carregando", {})
	var npd: int = jogo.mundo.carregados() if jogo.mundo else 0
	_ok = {"conta": true, "motor": jogo.mundo != null, "terreno": jogo.heroi != null and jogo.hud != null, "mapa": npd >= 1, "mundo": npd >= int(N.get("pedacosMin", 4)) and jogo.heroi != null}
	_caixa.queue_redraw()
	var seg := (Time.get_ticks_msec() - t0) / 1000.0
	var todos := PASSOS.all(func(p): return _ok[p[0]])
	if (todos and seg > 0.4) or (_ok.mapa and seg > float(N.get("esperaMaxSeg", 12))):
		feito = true
		var tw := create_tween()
		for c in get_children():
			tw.parallel().tween_property(c, "modulate:a", 0.0, 0.5)
		tw.tween_callback(queue_free)

func _desenhar() -> void:
	var tela := _caixa.get_viewport_rect().size
	var w := minf(720.0, tela.x - 16)
	var f := Nome.fonte(false)
	var h := 118.0
	var r := Rect2((tela.x - w) / 2, tela.y - h - 8, w, h)
	_caixa.draw_rect(r, Color(0.027, 0.05, 0.11, 0.86))
	_caixa.draw_rect(r, Color8(0xc7, 0x9a, 0x3c), false, 2.0)
	var soma := 0.0
	var atual := ""
	for p in PASSOS:
		if _ok.get(p[0], false):
			soma += PESO[p[0]]
		elif atual == "":
			atual = p[0]
	var pct := mini(100, roundi(soma))
	_caixa.draw_string(f, r.position + Vector2(16, 24), "Entrando no mundo…", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffe9a8"))
	_caixa.draw_string(f, Vector2(r.end.x - 60, r.position.y + 24), "%d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#93a6c0"))
	var bar := Rect2(r.position.x + 16, r.position.y + 32, w - 32, 12)
	_caixa.draw_rect(bar, Color8(0x06, 0x0b, 0x16))
	_caixa.draw_rect(Rect2(bar.position, Vector2(bar.size.x * pct / 100.0, bar.size.y)), Color8(0xe0, 0xa9, 0x3a))
	_caixa.draw_rect(bar, Color8(0x3a, 0x4f, 0x86), false, 2.0)
	var x := r.position.x + 16
	var y := r.position.y + 64
	for p in PASSOS:
		var ok: bool = _ok.get(p[0], false)
		var t: String = str(p[1])
		var cor: Color = Color("#9ee493") if ok else (Color("#ffe9a8") if p[0] == atual else Color("#6b7b96"))
		var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		if x + sz.x + 14 > r.end.x - 16:
			x = r.position.x + 16
			y += 18
		if ok:   # ✔ pronto · ● agora · ○ falta (desenhados: a fonte do jogo não tem esses símbolos)
			_caixa.draw_polyline(PackedVector2Array([Vector2(x, y - 5), Vector2(x + 3, y - 2), Vector2(x + 9, y - 9)]), cor, 2.0)
		elif p[0] == atual:
			_caixa.draw_circle(Vector2(x + 4, y - 5), 4, cor)
		else:
			_caixa.draw_arc(Vector2(x + 4, y - 5), 4, 0, TAU, 16, cor, 1.5)
		_caixa.draw_string(f, Vector2(x + 13, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, cor)
		x += sz.x + 27
	var seg := (Time.get_ticks_msec() - t0) / 1000.0
	var N: Dictionary = Dados.obter("game").get("carregando", {})
	if seg > float(N.get("avisoSeg", 20)) or seg > float(N.get("avisoTotalSeg", 150)):
		_caixa.draw_string(f, Vector2(r.position.x + 16, r.end.y - 8), "Está demorando mais que o normal (a conexão pode estar lenta). Aguarde mais um pouco.", HORIZONTAL_ALIGNMENT_LEFT, w - 32, 12, Color("#ffcf8a"))
