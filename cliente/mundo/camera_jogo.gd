extends Camera2D
class_name CameraJogo
# CÂMERA DO MUNDO (como o zoom do HTML: src/scenes/OpenWorldScene.js → zoomPixel/applyZoom, dados/game.json → camera.zoomPixel):
# 3 níveis (perto / médio / longe) dizem quantos pontos da tela cada pixel do mundo ocupa (perto 2, médio 1,5, longe 1 — o desenho tem
# pixels de 2 px do mundo, então perto = 4 pontos por quadradinho). Telas bem maiores que alturaBase (1080) ampliam por um número INTEIRO
# (4K = 2×). Assim o pixel fica sempre do mesmo tamanho na tela: nítido, sem quadradinhos de tamanhos diferentes.
# Segue o "alvo" (o jogador) colada, sem atraso (dono 26/10: câmera colada, sem desfoque ao andar), e não passa da borda do mundo.
# No PC a rodinha do mouse troca o nível (como no HTML). O nível escolhido é guardado no servidor (configurações — Etapa 10).

signal nivel_mudou(nivel: String)

const ORDEM := ["longe", "medio", "perto"]
var alvo: Node2D
var nivel := ""
var desvio := Vector2.ZERO   # o herói fica no pé; a câmera do HTML segue o meio da caixinha (5 px acima)
var sala: Node2D = null   # dentro de um prédio: a sala enquadrada (Sala.enquadrar) no lugar do zoom do mundo

func _ready() -> void:
	var P := cfg()
	if nivel == "":
		nivel = str(P.get("padrao", "perto"))
	position_smoothing_enabled = false
	limites_mundo()
	get_viewport().size_changed.connect(aplicar)
	aplicar()

# não passa da borda do mundo (no prédio: sem limite, a sala é enquadrada)
func limites_mundo() -> void:
	var mapa_ind: Dictionary = Mapa.new().indice
	limit_left = 0
	limit_top = 0
	limit_right = int(mapa_ind.get("larguraTiles", 4608)) * 32
	limit_bottom = int(mapa_ind.get("alturaTiles", 4096)) * 32

func limites(r: Rect2) -> void:   # a sala da masmorra: a câmera fica dentro dela (setBounds do HTML)
	limit_left = int(r.position.x)
	limit_top = int(r.position.y)
	limit_right = int(r.end.x)
	limit_bottom = int(r.end.y)

func enquadrar_sala(s: Node2D) -> void:
	sala = s
	alvo = null
	limit_left = -10000000
	limit_top = -10000000
	limit_right = 10000000
	limit_bottom = 10000000
	aplicar()

func voltar_mundo(a: Node2D) -> void:
	sala = null
	alvo = a
	limites_mundo()
	aplicar()
	global_position = a.global_position + desvio

static func cfg() -> Dictionary:
	return Dados.obter("game").get("camera", {}).get("zoomPixel", {"niveis": {"perto": 2, "medio": 1.5, "longe": 1}, "padrao": "perto", "alturaBase": 1080})

# pontos da tela (pixels de verdade) por pixel do mundo, para este nível nesta tela
func pontos_por_pixel(altura := -1.0) -> float:
	var P := cfg()
	var niv: Dictionary = P.get("niveis", {})
	var n := float(niv.get(nivel, niv.get(str(P.get("padrao", "perto")), 1.5)))
	if altura < 0:
		altura = float(DisplayServer.window_get_size().y) if DisplayServer.get_name() != "headless" else 1080.0
	var fator := maxf(1.0, roundf(altura / float(P.get("alturaBase", 1080))))
	return n * fator

func aplicar() -> void:
	if is_instance_valid(sala):
		sala.enquadrar(self)
		return
	# a tela do jogo pode estar esticada (stretch "canvas_items" do projeto): desfaz para o pixel do mundo ficar com os pontos certos
	var esticada: float = get_viewport().get_final_transform().get_scale().x if get_viewport() else 1.0
	var z := pontos_por_pixel() / maxf(0.0001, esticada)
	zoom = Vector2(z, z)

func trocar(n: String) -> void:
	if not cfg().get("niveis", {}).has(n) or n == nivel:
		return
	nivel = n
	aplicar()
	nivel_mudou.emit(n)

func _process(_d: float) -> void:
	if is_instance_valid(alvo):
		global_position = alvo.global_position + desvio

func _unhandled_input(e: InputEvent) -> void:
	if is_instance_valid(sala):
		return
	if e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var ord := ORDEM.filter(func(n): return cfg().get("niveis", {}).has(n))
		var i := maxi(0, ord.find(nivel))
		var j := clampi(i + (1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1), 0, ord.size() - 1)
		trocar(ord[j])
