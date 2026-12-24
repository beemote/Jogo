extends Node
## Viaja sem parar por mapas vizinhos com o roteiro FORA do mapa, como quem joga: nada pode cair. --parte=1 --n=30
static var vivo := false
var P
var n := 0
var t := 0.0
func _ready() -> void:
	if vivo: queue_free(); return
	vivo = true; reparent.call_deferred(get_tree().root)
	Jogo.vaga = 9; Jogo.novo("Nina", {"cabelo": "cabelo_coque", "cor_cabelo": 1, "barba": false, "pele": 2}); Jogo.no_pouso = false; Jogo.avisou_mortal = true; Jogo.missao = 30; P.inicio.entra.call_deferred()
func _process(d: float) -> void:
	var c = get_tree().current_scene; if c == null or not c.get("pronto") or c.jogador == null or Jogo.viajando: t = 0; return
	t += d; c.jogador.vida = c.jogador.vida_max
	if t < 1.5: return
	t = 0; n += 1; if n > 40: print("VIAGENS ", n - 1, " sem queda"); get_tree().quit(); set_process(false); return
	var s = c.mundo.saidas[randi() % c.mundo.saidas.size()]; print(n, " ", Mundo.zona.id, " -> ", s.para); c.jogador.bater(c.criaturas[0], 1) if c.criaturas.size() else null; c.passa(s)
