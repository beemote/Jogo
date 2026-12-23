extends Node2D
class_name ChaoCliente
# PACOTES E PEIXES NO CHÃO, NO JOGO (drops do HTML): o servidor manda a lista ao entrar e "chao:add"/"chao:del" depois; aqui só se
# desenha o ícone do item no lugar (boiando de leve na água) e, perto, a dica "Pegar … (F)" — quem decide quem leva é o servidor.

signal mensagem(t: String)

var jogo: Jogo
var itens := {}   # id → { d (dados do servidor), no (Sprite2D) }

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"chao:add":
			for x in d.get("l", []):
				por(x)
		"chao:del":
			tirar(int(d.get("id", 0)))
		"chao:lista":
			for id in itens.keys():
				tirar(id)
			for x in d.get("l", []):
				por(x)

func por(x: Dictionary) -> void:
	var id := int(x.id)
	tirar(id)
	var def := Regras.item(Dados.tabelas, x.slot.id)
	var s := Sprite2D.new()
	s.texture = ItensUI.icone(str(def.get("icon", "")))
	if s.texture:
		s.scale = Vector2.ONE * (22.0 / maxf(s.texture.get_width(), s.texture.get_height()))
	s.offset = Vector2(0, -s.texture.get_height() / 2.0) if s.texture else Vector2.ZERO
	s.position = Vector2(float(x.x), float(x.y))
	s.set_meta("chao", id)
	jogo.mundo.objetos.add_child(s)
	if x.get("agua"):   # boiando
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "offset:y", s.offset.y - 3, 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "offset:y", s.offset.y, 0.9).set_trans(Tween.TRANS_SINE)
	itens[id] = {"d": x, "no": s}

func tirar(id: int) -> void:
	var r = itens.get(id)
	if r is Dictionary and is_instance_valid(r.no):
		r.no.queue_free()
	itens.erase(id)

func _process(_d: float) -> void:   # vencidos somem
	var ag := int(Time.get_unix_time_from_system() * 1000)
	for id in itens.keys():
		if int(itens[id].d.get("until", 0)) <= ag:
			tirar(id)

# o item do chão mais perto (até 2 casas): { role: "chao", id, nome } ou null
func perto() -> Variant:
	if jogo.sala != null:
		return null
	var p := jogo.heroi.pos()
	var melhor = null
	var md := float(ChaoServidor.L().pegarDistanciaPx) - 8
	for id in itens:
		var d: float = Vector2(float(itens[id].d.x), float(itens[id].d.y)).distance_to(p)
		if d < md:
			md = d
			melhor = {"role": "chao", "id": id, "nome": str(Regras.item(Dados.tabelas, itens[id].d.slot.id).get("name", "item"))}
	return melhor

func pegar(a: Dictionary) -> void:
	var x := await Rede.pedir("chao:pegar", {"id": a.id})
	if x.has("erro"):
		mensagem.emit(str(x.erro))
		return
	tirar(int(a.id))
	mensagem.emit("Pegou: %s." % a.nome)
