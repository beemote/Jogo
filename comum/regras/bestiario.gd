extends RefCounted
class_name Bestiario
# BESTIÁRIO (dono 22/10) — portado de src/regras/bestiario.js: cada monstro tem marcos de abate (game.json → bestiario.marcos: 1, 10, 100…).
# O 1º abate ativa o monstro no livro; os outros dão bônus contra ELE (dano, drop), XP extra e título. O servidor conta
# (ch.statsSrv["best:<nome>"]) e dá as recompensas; o jogo usa as mesmas contas para mostrar. A janela do livro entra na Etapa 7.

static func marcos(D: Dictionary) -> Array:
	return D.get("game", {}).get("bestiario", {}).get("marcos", [])

# bônus somados dos marcos já alcançados: { dano, drop } (frações: 0,03 = +3%)
static func bonus(D: Dictionary, kills: float) -> Dictionary:
	var dano := 0.0
	var drop := 0.0
	for m in marcos(D):
		if kills >= float(m.kills):
			dano += float(m.get("dano", 0))
			drop += float(m.get("drop", 0))
	return {"dano": dano, "drop": drop}

# marcos atravessados entre antes e depois (a recompensa vem uma vez só)
static func cruzou(D: Dictionary, antes: float, depois: float) -> Array:
	return marcos(D).filter(func(m): return antes < float(m.kills) and depois >= float(m.kills))

static func texto(m: Dictionary, nome: String) -> String:
	return str(m.get("texto", "")).replace("{monstro}", nome)

static func titulo(m: Dictionary, nome: String) -> Variant:
	return str(m.titulo).replace("{monstro}", nome) if m.get("titulo") else null
