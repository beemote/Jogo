extends Node
class_name VeiculosCliente
# VEÍCULOS DE TERRA NO APARELHO (OpenWorldScene.js do HTML: toggleVehicle, veicEntrar, veicSair, veicGuardar, syncParked, updateVehicle,
# seatHero; Naval.js: caronas). O SERVIDOR decide (servidor/veiculos_servidor.gd); aqui só desenha e pede:
#   • janela de Veículos → Invocar: sai do portal na sua frente (sempre na terra); F perto (ou tocar nele) = entrar; dentro, F = descer
#     (ele fica parado); Retirar (barra do veículo ou janela) = volta para a janela
#   • dirigindo: o personagem vai SENTADO em cima (characters.json → seat por direção, cortado na cintura em riderCrop); veículos de 8
#     direções viram com o movimento; velocidade = player.speedPx × speedMult × desgaste (vehicleWear) × arrancada (accelMs) × Aceleração;
#     sem corrida; a etiqueta em cima mostra a carga (pacotes/peixes)
#   • passageiro no veículo de alguém do grupo: "Entrar no veículo de X (F)"; dentro o personagem some e vai junto; F desce
#   • os veículos dos outros jogadores aparecem (cliente/personagem/outros.gd)

signal mudou

const T := 32
var jogo: Jogo
var liberados: Array = []
var vehicle := ""          # o que estou dirigindo
var est = null             # estacionado { vid, x, y, desde }
var wear := 1.0
var carona = null          # passageiro: { dono, donoNome, veic, nome }
var parado: Boneco         # o veículo estacionado no mapa
var montaria: Boneco       # o veículo/montaria debaixo do herói
var etiqueta: Nome
var _arranque := 0.4
var _pedindo := false
var _dir8 := ""

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

static func def(id) -> Dictionary:
	return VeiculosServidor.def(id)

func carregar(v) -> void:   # estado.veiculos (entrar no jogo)
	if not v is Dictionary:
		return
	liberados = v.get("veiculos", []) if v.get("veiculos") is Array else []
	vehicle = str(v.get("vehicle", ""))
	est = v.get("est") if v.get("est") is Dictionary else null
	wear = float(v.get("wear", 1))
	_parado()
	_montar()
	mudou.emit()

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"veiculo:guardado":
			est = null
			_parado()
			jogo.avisar(str(d.get("motivo", "")))
			mudou.emit()
		"veiculo:fora":
			if carona != null:
				jogo.avisar(str(d.get("motivo", "Você desceu do veículo.")))
				_sair_carona(d)
		"veiculo:passageiros":
			if d.get("dono") == jogo.jid:
				jogo.avisar("Passageiros: %d/%d." % [(d.get("l", []) as Array).size(), int(d.get("lugares", 0))])

# ---------------------------------------------------------------- desenho: estacionado e montado
func _parado() -> void:
	if est == null or jogo.sala != null:
		if parado:
			parado.get_parent().remove_child(parado)
			parado.queue_free()
			parado = null
		return
	var v := def(est.vid)
	if parado == null or parado.cid != str(v.get("sprite", "")):
		if parado:
			parado.get_parent().remove_child(parado)
			parado.queue_free()
		parado = Boneco.new()
		parado.name = "VeiculoParado"
		parado.montar(str(v.get("sprite", "")), 1.0, 2.0)
		jogo.mundo.objetos.add_child(parado)
	parado.position = Vector2(float(est.x), float(est.y)) + Vector2(0, Heroi.CAIXA.y / 2)
	parado.tocar("idle", true)

func _montar() -> void:   # o veículo debaixo do herói (ou nenhum)
	var h := jogo.heroi
	var v := def(vehicle)
	if montaria and (v.is_empty() or montaria.cid != str(v.get("sprite", ""))):
		h.remove_child(montaria)
		montaria.queue_free()
		montaria = null
		_descer_heroi()
	if etiqueta and v.is_empty():
		etiqueta.queue_free()
		etiqueta = null
	h.montado = not v.is_empty()
	if v.is_empty():
		h.mult = 1.0
		_barra()
		return
	if montaria == null and Boneco.existe(str(v.get("sprite", ""))):
		montaria = Boneco.new()
		montaria.name = "Montaria"
		montaria.montar(str(v.sprite), 1.0, 2.0)
		h.add_child(montaria)
		h.move_child(montaria, 0)   # atrás do personagem
	if etiqueta == null:
		etiqueta = Nome.new()
		etiqueta.z_index = 12
		h.add_child(etiqueta)
	_etiqueta()
	_barra()

func _etiqueta() -> void:
	var v := def(vehicle)
	if etiqueta == null or v.is_empty():
		return
	var n: int = (jogo.itens.get("vehicleCargo", []) as Array).size() if jogo.itens.get("vehicleCargo") is Array else 0
	etiqueta.texto("%s %d/%d" % [v.name, n, int(v.get("packages", 0))], 11, Color("#fff4c9"), 3.0, false)

func _barra() -> void:
	if jogo.combate and jogo.combate.barra and not jogo.naval.dentro and jogo.naval.a_bordo == null:
		jogo.combate.barra.veiculo(modo())

func modo() -> Array:
	if carona != null:
		return ["passageiro"]
	if vehicle != "":
		return ["acelerar", "sair", "guardar", "comando"]
	return []

func acao(k: String) -> void:
	match k:
		"acelerar": jogo.naval.acelerar()
		"sair": sair()
		"guardar": retirar()
		"passageiro": jogo.avisar("Passageiro não usa habilidades: F desce do veículo.")
		_:
			var hb: Dictionary = Dados.obter("game").get("veiculoBarra", {}).get("habilidades", {}).get(k, {})
			jogo.avisar(str(hb.get("texto", "Dentro de veículo não dá para usar habilidades.")))

# o personagem sentado em cima (sentarAtor do HTML): seat do veículo na direção, cortado na cintura em riderCrop (usado também pelos outros jogadores)
static func sentar(hb_: Boneco, m: Boneco, dir4: String) -> void:
	var c: Dictionary = m.c
	var seat = c.get("seat", {}).get(m.dir) if c.has("dirs") else null
	if seat == null:
		seat = c.get("seat", {}).get(dir4, c.get("seat", {}).get(m.dir))
	if seat == null or c.get("hideRider", false):
		hb_.visible = not c.get("hideRider", false)
		return
	var sc: float = m.sprite.scale.x
	var b: Array = c.get("bbox", [0, 0, 32, 32])
	var X := (float(seat[0]) - (float(b[0]) + float(b[2])) / 2.0) * sc
	var Y := (float(seat[1]) - (float(b[3]) - 2)) * sc
	var hb: Array = hb_.c.get("bbox", [0, 22, 32, 47])
	var hs: float = hb_.sprite.scale.y
	var crop := roundf(float(hb[1]) + (float(c.get("riderCrop", 42)) - 22.0) / 25.0 * (float(hb[3]) - float(hb[1])))
	hb_.position = m.position + Vector2(X, Y + ((float(hb[3]) - 2) - crop) * hs)
	if not hb_.sprite.material is ShaderMaterial:
		var sh := Shader.new()   # corta o personagem na cintura (o resto fica escondido dentro do veículo)
		sh.code = "shader_type canvas_item;\nuniform float corte = 9999.0;\nvarying float ly;\nvoid vertex(){ ly = VERTEX.y; }\nvoid fragment(){ if (ly > corte) discard; }"
		var mat := ShaderMaterial.new()
		mat.shader = sh
		hb_.sprite.material = mat
	(hb_.sprite.material as ShaderMaterial).set_shader_parameter("corte", hb_.sprite.offset.y + crop)
	hb_.z_index = 1
	hb_.visible = true

static func desmontar(hb_: Boneco) -> void:
	hb_.position = Vector2.ZERO
	hb_.z_index = 0
	hb_.visible = true
	if hb_.sprite:
		hb_.sprite.material = null

func _descer_heroi() -> void:
	desmontar(jogo.heroi.boneco)

func _process(d: float) -> void:
	if carona != null:
		_tick_carona()
		return
	if vehicle == "" or montaria == null:
		return
	var h := jogo.heroi
	var v := def(vehicle)
	var VW: Dictionary = Dados.obter("game").get("vehicleWear", {})
	var mv: bool = h.velocity.length() > 5
	_arranque = minf(1.0, _arranque + d * 1000.0 / float(VW.get("accelMs", 600))) if mv else 0.4
	if mv:   # o desgaste (o servidor guarda o dele; aqui é a mesma conta para a velocidade)
		wear = maxf(float(VW.get("min", 0.6)), wear - float(VW.get("perTile", 0.0004)) * h.velocity.length() * d / T)
	var acel := 1.0 + (jogo.naval.acel_mult if Time.get_ticks_msec() < jogo.naval.acel_ate else 0.0)
	h.mult = float(v.get("speedMult", 1)) * wear * _arranque * acel
	if montaria.c.has("dirs"):   # veículo de 8 direções: vira com o movimento (só se a direção nova durar 90 ms)
		if mv:
			var nd := Barco.dir_de(h.velocity)
			if nd != _dir8:
				_dir8 = nd
			montaria.dir = _dir8
		elif _dir8 == "":
			montaria.dir = Boneco.dir8(h.boneco.dir)
	else:
		montaria.dir = h.boneco.dir
	montaria.tocar("walk" if mv else "idle")
	if h.boneco.anim.begins_with("walk") or h.boneco.anim.begins_with("run"):
		h.boneco.tocar("idle")
	sentar(h.boneco, montaria, h.boneco.dir)
	if etiqueta:
		etiqueta.position = Vector2(0, h.boneco.position.y - h.boneco.altura - 12)
		_etiqueta()

func pos_extra(m: Dictionary) -> void:
	if vehicle != "":
		m.veic = vehicle

# ---------------------------------------------------------------- F
func perto() -> Variant:
	if jogo.sala != null or jogo.naval.dentro or jogo.naval.a_bordo != null:
		return null
	if carona != null:
		return {"role": "veiculo", "acao": "descer_carona"}
	if vehicle != "":
		return {"role": "veiculo", "acao": "sair"}
	if est != null and jogo.heroi.pos().distance_to(Vector2(float(est.x), float(est.y))) <= float(VeiculosServidor.VE().get("entrarTiles", 2.5)) * T:
		return {"role": "veiculo", "acao": "entrar", "nome": def(est.vid).get("name", "veículo")}
	var c = carona_perto()
	return c

func dica(a: Dictionary) -> String:
	match a.acao:
		"sair": return "Descer (F)"
		"descer_carona": return "Descer do veículo (F)"
		"entrar": return "Entrar: %s (F)" % a.nome
		"carona": return "Entrar no veículo de %s (F)" % a.nome
	return ""

func usar(a: Dictionary) -> void:
	match a.acao:
		"sair": sair()
		"descer_carona": descer()
		"entrar": entrar()
		"carona": embarcar(str(a.dono))

func aprender(item: String) -> void:   # 1º clique no pergaminho de veículo: lê (o pergaminho some) e o veículo entra na janela
	var x := await Rede.pedir("veiculo:aprender", {"item": item})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	if not x.veiculo in liberados:
		liberados.append(x.veiculo)
	var nome: String = def(x.veiculo).get("name", "veículo")
	var tecla := "toque no botão Veículos lá em cima" if Controles.toque else "aperte V"
	jogo.avisar(("%s já está na sua janela de Veículos: %s." if x.get("ja") else "Você acabou de obter: %s! Para invocar, %s (Veículos).") % [nome, tecla])
	if is_instance_valid(jogo.janela):
		jogo.janela.fechar()
	mudou.emit()

func invocar(vid: String) -> void:
	if _pedindo:
		return
	var v := def(vid)
	var VE := VeiculosServidor.VE()
	var h := jogo.heroi
	var dd: Vector2 = {"left": Vector2(-1, 0), "right": Vector2(1, 0), "up": Vector2(0, -1), "down": Vector2(0, 1)}.get(h.boneco.dir, Vector2(0, 1))
	var p := h.pos() + dd * float(VE.get("aFrentePx", 48))
	if not jogo.naval.terra(p.x, p.y):   # nunca dentro da água
		var l = jogo.naval.terra_perto(h.pos(), 3)
		if l == null:
			jogo.avisar("Veículo de terra só aparece na terra.")
			return
		p = l
	_pedindo = true
	var x := await Rede.pedir("veiculo:invocar", {"id": vid, "x": roundi(p.x), "y": roundi(p.y)})
	_pedindo = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	await get_tree().create_timer(float(VE.get("portalMs", 600)) / 1000.0).timeout
	est = x.est
	_parado()
	if parado:   # sai do portal crescendo
		var s0 := parado.scale
		parado.scale = s0 * 0.15
		parado.modulate.a = 0
		var tw := parado.create_tween().set_parallel()
		tw.tween_property(parado, "scale", s0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(parado, "modulate:a", 1.0, 0.8)
	jogo.avisar("%s saiu do portal: aperte F (ou toque nele) para entrar." % v.get("name", "Veículo"))
	mudou.emit()

func entrar() -> void:
	if _pedindo:
		return
	_pedindo = true
	var x := await Rede.pedir("veiculo:entrar")
	_pedindo = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	vehicle = str(x.vehicle)
	wear = float(x.get("wear", 1))
	est = null
	_parado()
	jogo.heroi.por_em(Vector2(float(x.x), float(x.y)))
	_dir8 = ""
	_montar()
	jogo.missoes.evento("montaria", {"alvo": vehicle})   # missão do tutorial: montou
	var v := def(vehicle)
	jogo.avisar("%s: leva %d pacote(s) na carga, velocidade ×%s. F = descer." % [v.name, int(v.get("packages", 0)), str(v.get("speedMult", 1))])
	jogo.mandar_pos(true)
	mudou.emit()

func sair() -> void:
	if _pedindo or vehicle == "":
		return
	_pedindo = true
	var x := await Rede.pedir("veiculo:sair")
	_pedindo = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	var nome: String = def(vehicle).get("name", "Veículo")
	vehicle = ""
	est = x.est
	_montar()
	_parado()
	jogo.heroi.por_em(jogo.heroi.pos() + Vector2(30, 6))
	jogo.mandar_pos(true)
	jogo.avisar("Desceu: %s. Ele fica parado aqui: F (ou toque) para entrar de novo; Retirar (na barra dele ou na janela de Veículos) faz ele voltar para a janela." % nome)
	mudou.emit()

func retirar() -> void:
	if _pedindo:
		return
	_pedindo = true
	var x := await Rede.pedir("veiculo:guardar")
	_pedindo = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	var velho := parado
	parado = null
	if velho:   # entra no portal
		var tw := velho.create_tween().set_parallel()
		tw.tween_property(velho, "scale", velho.scale * 0.1, 0.9)
		tw.tween_property(velho, "modulate:a", 0.0, 0.9)
		tw.chain().tween_callback(velho.queue_free)
	if vehicle != "":
		jogo.heroi.por_em(jogo.heroi.pos() + Vector2(34, 6))
	vehicle = ""
	est = null
	_montar()
	jogo.mandar_pos(true)
	jogo.avisar("%s retirado%s: voltou para a janela de Veículos." % [x.get("nome", "Veículo"), (" (a carga de %d fica guardada nele)" % int(x.carga)) if int(x.get("carga", 0)) else ""])
	mudou.emit()

# ---------------------------------------------------------------- passageiro
func carona_perto() -> Variant:
	if not jogo.online or vehicle != "":
		return null
	var lim := float(VeiculosServidor.VE().get("entrarTiles", 2.5)) * T
	for id in jogo.outros.jogadores:
		var o = jogo.outros.jogadores[id]
		if str(o.get("veic", "")) == "" or not o.no.visible or int(def(o.veic).get("passageiros", 0)) <= 0:
			continue
		if (o.no.position - Vector2(0, Heroi.CAIXA.y / 2)).distance_to(jogo.heroi.pos()) <= lim:
			return {"role": "veiculo", "acao": "carona", "dono": id, "nome": str(o.info.get("nome", "?"))}
	return null

func embarcar(dono: String) -> void:
	var x := await Rede.pedir("veiculo:embarcar", {"dono": dono})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	carona = {"dono": str(x.dono), "donoNome": str(x.donoNome), "veic": str(x.veic), "nome": str(x.nome)}
	var h := jogo.heroi
	h.visible = false
	h.parado = true
	h.collision_mask = 0
	_barra()
	jogo.avisar("Você entrou de passageiro no %s de %s. F = descer." % [x.nome, x.donoNome])
	mudou.emit()

func _tick_carona() -> void:
	var o = jogo.outros.jogadores.get(str(carona.dono))
	if o == null or str(o.get("veic", "")) == "":
		jogo.avisar("O veículo parou: você desceu.")
		Rede.pedir("veiculo:descer")
		_sair_carona({})
		return
	jogo.heroi.por_em(o.no.position - Vector2(0, Heroi.CAIXA.y / 2))

func descer() -> void:
	var x := await Rede.pedir("veiculo:descer")
	if x.has("erro"):
		jogo.avisar(str(x.erro))
	_sair_carona(x)

func _sair_carona(d: Dictionary) -> void:
	if carona == null:
		return
	carona = null
	var h := jogo.heroi
	h.visible = true
	h.parado = false
	h.collision_mask = Mundo.CAMADA_MAPA
	if d.get("x") != null:
		h.por_em(Vector2(float(d.x), float(d.y)) + Vector2(24, 6))
	_barra()
	jogo.mandar_pos(true)
	mudou.emit()

# ---------------------------------------------------------------- carga (pacotes/peixes) e porões
func mover(de: String, idx: int, para: String) -> void:
	var x := await Rede.pedir("carga:mover", {"de": de, "idx": idx, "para": para})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	_etiqueta()
	mudou.emit()

# ================================================================ a janela da carga (winCarga do HTML) — carga do veículo, porão do barco, porão de peixes
class JanelaCarga extends Janela:
	var jogo: Jogo
	var lugar := "vehicleCargo"
	func _init(j: Jogo, l := "vehicleCargo") -> void:
		super({"vehicleCargo": "Carga do veículo", "shipHold": "Porão do barco", "boatFish": "Porão de peixes"}.get(l, "Carga"))
		jogo = j
		lugar = l
	func _ready() -> void:
		super()
		jogo.veiculos.mudou.connect(func(): if is_instance_valid(self): atualizar())
	func montar() -> void:
		var V: VeiculosCliente = jogo.veiculos
		var I: Dictionary = Dados.obter("items").get("items", {})
		var dentro: Array = jogo.itens.get(lugar, []) if jogo.itens.get(lugar) is Array else []
		corpo.add_child(JanelasSocial._rot("Guardados (%d): toque para pegar." % dentro.size(), Tema.OURO))
		for i in dentro.size():
			var k: int = i
			if dentro[i] is Dictionary:
				corpo.add_child(JanelasSocial._bt("%s ×%d — pegar" % [I.get(dentro[i].id, {}).get("name", dentro[i].id), int(dentro[i].get("qty", 1))], func(): V.mover(lugar, k, "inventory"), false, "pegar_%d" % i))
		corpo.add_child(JanelasSocial._rot("Na mochila (pacotes e peixes): toque para guardar.", Tema.OURO))
		var inv: Array = jogo.itens.get("inventory", [])
		for i in inv.size():
			var k: int = i
			if inv[i] is Dictionary and ChaoServidor.pode(inv[i].id) and (lugar != "boatFish" or I.get(inv[i].id, {}).get("fish")):
				corpo.add_child(JanelasSocial._bt("%s ×%d — guardar" % [I.get(inv[i].id, {}).get("name", inv[i].id), int(inv[i].get("qty", 1))], func(): V.mover("inventory", k, lugar), true, "guardar_%d" % i))
