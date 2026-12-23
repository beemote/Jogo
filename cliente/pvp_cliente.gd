extends Node
class_name PvpCliente
# PvP NO APARELHO (o que o HTML fazia em hudSocial/Sistemas/InteriorScene): só mostra e pede; quem decide é o servidor (servidor/pvp_servidor.gd).
#   • botão PK (ligar/desligar; a cor do nome vem do servidor: rosa = flag, vermelho = pecado) e a zona onde está;
#   • POÇAS DE SANGUE no chão (onde alguém morreu por PK): chegar perto e F = Denunciar;
#   • PRISÃO: condenado vai para a cela (a porta não abre até a pena acabar); o servidor solta na cidade do julgamento;
#   • JÚRI: convite em cartão (Aceitar/Recusar) e a janela do julgamento (votar, oferecer suborno, aceitar/recusar, decidir a pena).

signal mudou

var jogo: Jogo
var on := false
var cor := ""
var pk := {}
var pocas := {}                 # id → { d, no }
var juri = null                 # o julgamento de que participa (juri:estado)
var papel := ""
var preso_ate := 0

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)
	jogo.hud.pk.connect(alternar)   # a bolinha PK fica no minimapa (cliente/ui/hud.gd), como no HTML
	_pintar()

func _pintar() -> void:
	jogo.hud.pk_estado(on, cor)

func alternar() -> void:
	if not jogo.online:
		return
	var x := await Rede.pedir("pvp:estado", {"on": not on})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	on = Combate._b(x.on)
	cor = str(x.get("cor", ""))
	_pintar()
	jogo.avisar(("PK ligado — %s" % PvpServidor.G().get("zonasTexto", {}).get(str(x.get("zona", "")), "")) if on else "PK desligado.")
	mudou.emit()

func preso() -> bool:
	return preso_ate > int(Time.get_unix_time_from_system() * 1000)

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"pvp:pk":
			pk = d.get("pk", {})
			on = Combate._b(d.get("on"))
			cor = str(d.get("cor", ""))
			_pintar()
			if d.get("matou") is Dictionary:
				var mt: Dictionary = d.matou
				jogo.avisar("Você matou %s%s" % [mt.nome, " (guerra das facções)." if mt.get("faccao") else (" — PK! Pecado +%d (o XP dos monstros paga)." % int(mt.get("add", 0)) if mt.get("pk") else " (PvP).")])
			if d.get("aviso"):
				jogo.avisar(str(d.aviso))
			mudou.emit()
		"pvp:pocas":
			_pocas(d.get("l", []))
		"pvp:preso":
			preso_ate = int(d.get("ate", 0))
			if jogo.sala == null or jogo.sala.chave != "cela":
				if jogo.sala != null:
					jogo.sair()
				jogo.entrar({"room": "cela", "label": "Prisão"}, "")
			jogo.avisar("Preso até %s: espere a pena na cela." % Time.get_time_string_from_unix_time(preso_ate / 1000 + Time.get_time_zone_from_system().bias * 60).left(5))
		"pvp:solto":
			preso_ate = 0
			jogo.soltar(Vector2(float(d.x), float(d.y)))
			jogo.avisar("Pena cumprida: você foi solto na cidade do julgamento.")
		"juri:convite":
			if d.get("fim"):
				var c := jogo._hud.find_child("juri_%d" % int(d.id), true, false)
				if c:
					c.queue_free()
			else:
				_convite(d)
		"juri:reu":
			jogo.avisar("Você foi levado a julgamento! O júri está sendo convocado.")
		"juri:inicio", "juri:estado":
			juri = d.get("j")
			papel = str(d.get("papel", papel))
			if d.get("fimJulgamento") is Dictionary:
				var f: Dictionary = d.fimJulgamento
				jogo.avisar("Julgamento encerrado: %s" % (("CULPADO — %d min de prisão." % int(f.pena)) if f.culpado else "INOCENTE."))
				juri = null
			if juri is Dictionary and not jogo.janela is JanelaJuri:
				jogo.trocar_janela(JanelaJuri.new(jogo))
			mudou.emit()

func _convite(d: Dictionary) -> void:
	var p := PanelContainer.new()
	p.name = "juri_%d" % int(d.id)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(JanelasOficina._rotulo("Convocação para o júri: julgamento de %s (%d s para responder)." % [d.get("reu", "?"), int(d.get("seg", 60))]))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	var id := int(d.id)
	h.add_child(JanelasOficina._botao("Recusar", func(): _responder(id, false, p), false, "recusar"))
	h.add_child(JanelasOficina._botao("Aceitar", func(): _responder(id, true, p), true, "aceitar"))
	jogo.social._cartoes.add_child(p)
	get_tree().create_timer(float(d.get("seg", 60))).timeout.connect(func(): if is_instance_valid(p): p.queue_free())

func _responder(id: int, sim: bool, p: Control) -> void:
	if is_instance_valid(p):
		p.queue_free()
	var x := await Rede.pedir("juri:responder", {"id": id, "aceitar": sim})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
	elif not sim:
		jogo.avisar("Você recusou e saiu da fila de jurados.")

# ---------------------------------------------------------------- poças de sangue
func _pocas(l: Array) -> void:
	var vivas := {}
	for x in l:
		vivas[int(x.id)] = true
		var p = pocas.get(int(x.id))
		if p == null:
			var no := Node2D.new()
			no.name = "Poca_%d" % int(x.id)
			no.z_index = -1
			no.draw.connect(func():
				no.draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
				no.draw_circle(Vector2.ZERO, 22, Color(0.45, 0.02, 0.04, 0.75))
				no.draw_circle(Vector2(10, -6), 9, Color(0.55, 0.03, 0.05, 0.7)))
			var n := Nome.new()
			n.position = Vector2(0, -18)
			no.add_child(n)
			jogo.mundo.objetos.add_child(no)
			p = {"no": no, "nome": n}
			pocas[int(x.id)] = p
		p.d = x
		p.no.position = Vector2(float(x.x), float(x.y))
		p.nome.texto("Sangue de %s (%d)" % [x.nome, int(x.n)], 9, Color("#ff8a8a"), 3.0, false)
	for id in pocas.keys():
		if not vivas.has(id):
			pocas[id].no.queue_free()
			pocas.erase(id)

func perto() -> Variant:   # a poça mais perto (para Denunciar com F)
	var p := jogo.heroi.pos()
	var bd := float(PvpServidor.P().pocaDistanciaPx)
	var out = null
	for x in pocas.values():
		var d := Vector2(float(x.d.x), float(x.d.y)).distance_to(p)
		if d <= bd and not x.d.get("meu", false):   # a morte que VOCÊ causou não se denuncia (dono 30/10, 8.423)
			bd = d
			out = {"role": "poca", "id": int(x.d.id), "nome": x.d.nome}
	return out

func denunciar(a: Dictionary) -> void:
	var x := await Rede.pedir("pvp:denunciar", {"poca": a.id})
	jogo.avisar(str(x.erro) if x.has("erro") else ("Denúncia registrada (%d). %s" % [int(x.denuncias), "%s foi MARCADO para julgamento." % a.nome if x.get("marcado") else ""]))
