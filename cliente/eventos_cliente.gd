extends Node
class_name EventosCliente
# EVENTOS DIÁRIOS NO APARELHO (Caçada e Guerra de Times — servidor/eventos_servidor.gd decide tudo): a janela do Mestre da Arena (inscrever/
# sair, horário, inscritos, prêmios), o teleporte para o campo e de volta ("evento:ir"), voltar a viver no lado do time, o papel/alvo/placar
# durante o jogo (no aviso e na janela) e o resultado com o prêmio ("evento:fim").

signal mudou

var jogo: Jogo
var eventos := {}            # tipo → estado (evento:estado)
var _papel := ""

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

func sincronizar() -> void:
	var x := await Rede.pedir("evento:estado")
	if x.has("erro"):
		return
	for e in x.get("l", []):
		eventos[str(e.tipo)] = e
	mudou.emit()

func meu() -> Variant:   # o evento em que estou jogando agora
	for e in eventos.values():
		if e.get("fase") == "jogando" and e.get("eu") is Dictionary:
			return e
	return null

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"evento:estado":
			eventos[str(d.tipo)] = d
			var eu = d.get("eu")
			if d.get("fase") == "jogando" and eu is Dictionary:
				var p := "%s:%s:%s" % [eu.get("papel"), eu.get("time"), eu.get("alvo")]
				if p != _papel:
					_papel = p
					if d.tipo == "cacada":
						jogo.avisar(("CAÇADOR — derrube a sua presa: %s" if eu.papel == "cacador" else "PRESA — fuja de %s e fique longe do centro!") % eu.get("alvoNome", "?"))
					else:
						jogo.avisar("Guerra de Times: você é do time %s." % ("VERMELHO" if eu.time == "vermelho" else "AZUL"))
			mudou.emit()
		"evento:ir":
			var p := Vector2(float(d.x), float(d.y))
			if d.get("renascer") or jogo.combate.morto:   # voltou a viver no lado do time
				jogo.combate.morto = false
				jogo.heroi.parado = false
				jogo.heroi.boneco.tocar("idle", true)
				jogo.hud.morreu(false)
			if jogo.sala != null:
				jogo.sair()
			jogo.heroi.por_em(p)
			jogo.mundo.centro = jogo.heroi.position
			jogo.mundo.atualizar(true)
			jogo.mandar_pos(true)
			if d.get("inicio"):
				jogo.avisar("O evento começou! Você foi levado ao campo.")
		"evento:fim":
			_papel = ""
			var pr: Dictionary = d.get("premio", {}) if d.get("premio") is Dictionary else {}
			var r: String = {"vencedor": "VITÓRIA", "perdedor": "Derrota", "empate": "Empate"}.get(str(d.get("resultado")), str(d.get("resultado")))
			jogo.avisar("%s — %s! +%d ouro, +%d XP%s" % [d.get("nome", "Evento"), r, int(pr.get("ouro", 0)), int(pr.get("xp", 0)), (" (Vermelho %d × %d Azul)" % [int(d.placar.vermelho), int(d.placar.azul)]) if d.get("placar") is Dictionary else ""])
			if eventos.has(str(d.tipo)):
				eventos[str(d.tipo)].fase = "fechado"
				eventos[str(d.tipo)].eu = null
			mudou.emit()

# ================================================================ a janela do Mestre da Arena
class JanelaArena extends Janela:
	const FASES := {"fechado": "Fechado", "inscricao": "Inscrições abertas", "contagem": "Começando…", "jogando": "Em andamento"}
	var jogo: Jogo
	func _init(j: Jogo) -> void:
		super("Mestre da Arena")
		jogo = j
	func _ready() -> void:
		super()
		jogo.eventos.mudou.connect(func(): if is_instance_valid(self): atualizar())
		jogo.eventos.sincronizar()
	func montar() -> void:
		var E: Dictionary = jogo.eventos.eventos
		if E.is_empty():
			corpo.add_child(JanelasSocial._rot("Carregando…", null, true))
			return
		corpo.add_child(JanelasSocial._rot("Eventos diários: inscreva-se até a hora marcada. Dentro do evento o PvP é só entre adversários, sem PK e sem perder nada.", null, true))
		for tipo in E:
			var e: Dictionary = E[tipo]
			corpo.add_child(JanelasSocial._rot("%s — todo dia às %s · %s" % [e.nome, e.horario, FASES.get(str(e.fase), e.fase)], Tema.OURO))
			corpo.add_child(JanelasSocial._rot(str(e.get("texto", "")), null, true))
			var pr: Dictionary = e.get("premios", {}) if e.get("premios") is Dictionary else {}
			corpo.add_child(JanelasSocial._rot("Prêmios: vencedor %d ouro + %d XP · perdedor %d ouro + %d XP · inscritos %d/%d (mínimo %d)" % [int(pr.get("vencedor", {}).get("ouro", 0)), int(pr.get("vencedor", {}).get("xp", 0)),
				int(pr.get("perdedor", {}).get("ouro", 0)), int(pr.get("perdedor", {}).get("xp", 0)), int(e.inscritos), int(e.get("max", 0)), int(e.get("min", 0))]))
			var eu = e.get("eu")
			if e.fase == "jogando" and eu is Dictionary:
				var t: String = ("Você é %s · alvo: %s · %d pontos" % ["CAÇADOR" if eu.papel == "cacador" else "PRESA", eu.get("alvoNome", "?"), int(eu.pontos)]) if tipo == "cacada" else ("Time %s · placar Vermelho %d × %d Azul" % [str(eu.time).to_upper(), int(e.placar.vermelho), int(e.placar.azul)])
				corpo.add_child(JanelasSocial._rot(t, Tema.CIANO))
			var tp: String = tipo
			if e.fase in ["inscricao", "contagem"]:
				if e.inscrito:
					corpo.add_child(JanelasSocial._bt("Sair da inscrição", func(): _pedir("evento:sair", tp), false, "sair_" + tp))
				else:
					corpo.add_child(JanelasSocial._bt("Inscrever-se", func(): _pedir("evento:entrar", tp), true, "entrar_" + tp))
	func _pedir(t: String, tipo: String) -> void:
		var x := await Rede.pedir(t, {"tipo": tipo})
		if x.has("erro"):
			jogo.avisar(str(x.erro))
			return
		jogo.eventos.eventos[tipo] = x
		jogo.avisar("Inscrito! Fique online até a hora do evento." if t == "evento:entrar" else "Você saiu da inscrição.")
		atualizar()
