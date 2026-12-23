extends Node2D
class_name CameraJogo
# CÂMERA DO JOGO: os níveis (perto / médio / longe) e o que ela segue. O desenho da câmera 3D (girar, inclinar, aproximar) é da Vista
# (cliente/mundo3d/vista.gd; valores em dados/mundo3d.json → camera). O nível escolhido é guardado no servidor (configurações).

signal nivel_mudou(nivel: String)

const ORDEM := ["longe", "medio", "perto"]
var alvo: Node2D
var nivel := ""
var desvio := Vector2.ZERO
var sala: Node2D = null   # dentro de um prédio: a sala enquadrada

func _ready() -> void:
	if nivel == "":
		nivel = str(cfg().get("padrao", "perto"))
	Vista.zoom(nivel)

func limites_mundo() -> void:
	Vista.travar = null

func limites(_r: Rect2) -> void:   # a sala da masmorra: a câmera segue o herói normalmente
	Vista.travar = null

func enquadrar_sala(s: Node2D) -> void:
	sala = s
	alvo = null
	s.enquadrar(self)
	Vista.cortar()

func voltar_mundo(a: Node2D) -> void:
	sala = null
	alvo = a
	limites_mundo()
	global_position = a.global_position + desvio
	Vista.cortar()

static func cfg() -> Dictionary:
	return Dados.obter("game").get("camera", {}).get("zoomPixel", {"niveis": {"perto": 2, "medio": 1.5, "longe": 1}, "padrao": "perto", "alturaBase": 1080})

func trocar(n: String) -> void:
	if not cfg().get("niveis", {}).has(n) or n == nivel:
		return
	nivel = n
	Vista.zoom(n)
	nivel_mudou.emit(n)

func _process(_d: float) -> void:
	if is_instance_valid(alvo):
		global_position = alvo.global_position + desvio
