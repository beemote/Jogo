extends Control
class_name BarraHabilidades
# BARRA DE AÇÃO (#actionbar do HTML, src/ui/hud.js + hud.css, tema V3), com as mesmas medidas:
#   • CELULAR (toque): caixa de 330×310 no canto de baixo à direita — o botão grande da ESPADA (100 px, anel dourado) e as 5 habilidades em
#     ARCO em volta dele (58 px), as 2 poções (44 px, vida e mana, com a quantidade) e o botão de CORRER (segurar corre);
#   • PC (teclado): fila embaixo no meio — espada (62, Espaço), as 5 habilidades (54, teclas 1–5), as poções (46, Q e E).
# Cada habilidade mostra o ícone (assets_catalog → icon), a recarga escurecendo e contando, e a que ainda está presa mostra "Lv N".
# O botão I/II/III troca o conjunto da barra (o servidor guarda). Quem decide tudo é o servidor.

signal usar(sk: Dictionary)
signal atacar
signal pocao(kind: String)
signal veic_acao(k: String)
signal comida(i: int)         # bolinhas de comida com bônus (R/G — game.json → atalhoComida)
signal teleporte              # Teleporte Universal (T)   # dentro de veículo: a habilidade do veículo (game.json → veiculoBarra.habilidades)

const N := 5
const ARCO := [Vector2(106, 248), Vector2(112, 183), Vector2(149, 129), Vector2(208, 102), Vector2(273, 108)]   # hud.css: skill:nth-child(2..6)
var sets: Array = [[], [], []]
var atual := 0
var nivel := 1
var classe := ""
var spec := ""
var pronto := {}        # id → instante (ms) em que volta
var duracao := {}       # id → recarga total (ms)
var contar := Callable()  # (kind) → quantas poções desse tipo há na mochila
var _botoes: Array = []
var _atk: Button
var _pocoes := {}
var pocao_ate := 0   # até quando a poção está em recarga (as 2 bolinhas mostram os segundos, como o HTML)
var _correr: Button
var _troca: Button
var _icones := {}
var _tex_atk: Texture2D
var veic: Array = []
var _comidas: Array = []
var _tele: Button
var atalho_comida := Callable()   # () → [id, id] (ch.atalhoComida, do servidor)    # dentro de veículo: as habilidades do veículo nesta ordem (a barra do personagem some)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := str(Dados.obter("game").get("combat", {}).get("botaoAtaque", {}).get("icone", "assets/ui/UI_ICONE_ESPADA_v01.png"))
	_tex_atk = load("res://" + ic) if ResourceLoader.exists("res://" + ic) else null
	_atk = _novo("atacar", func(): atacar.emit(), _desenhar_atk)
	for i in N:
		var k := i
		var b := _novo("hab_%d" % i, func(): _apertou(k), func(): pass)
		b.draw.connect(func(): _desenhar(b, k))
		_botoes.append(b)
	for kind in ["hp", "mana"]:
		var kk: String = kind
		var p := _novo("pocao_" + kind, func(): pocao.emit(kk), func(): pass)
		p.draw.connect(func(): _desenhar_pocao(p, kk))
		_pocoes[kind] = p
	for i in 2:   # as 2 bolinhas de comida
		var ii := i
		var cb := _novo("comida_%d" % i, func(): comida.emit(ii), func(): pass)
		cb.draw.connect(func(): _desenhar_comida(cb, ii))
		_comidas.append(cb)
	_tele = _novo("teleporte", func(): teleporte.emit(), func(): pass)
	_tele.tooltip_text = "Teleporte (T): carrega 5 s parado e leva você ao Teleportador mais perto"
	_tele.draw.connect(_desenhar_tele)
	_correr = _novo("correr", func(): pass, _desenhar_correr)
	_correr.button_down.connect(func():
		Controles.correr_toque = true
		_correr.queue_redraw())
	_correr.button_up.connect(func():
		Controles.correr_toque = false
		_correr.queue_redraw())
	_troca = Button.new()
	_troca.name = "conjunto"
	_troca.focus_mode = Control.FOCUS_NONE
	_troca.flat = true
	_troca.tooltip_text = "Trocar o conjunto da barra (I, II, III)"
	_troca.draw.connect(func():
		Tema.bolinha(_troca, null)
		var f := Tema.fonte_titulo()
		var t: String = ["I", "II", "III"][atual]
		var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		_troca.draw_string(f, _troca.size / 2 + Vector2(-sz.x / 2, 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tema.OURO))
	_troca.pressed.connect(func():
		atual = (atual + 1) % 3
		if Rede.conectado():
			Rede.pedir("hab:conjunto", {"conjunto": atual})   # o servidor guarda o conjunto em uso
		_atualizar())
	add_child(_troca)
	get_viewport().size_changed.connect(_posicionar)
	_posicionar()

func _novo(nome: String, f: Callable, d: Callable) -> Button:
	var b := Button.new()
	b.name = nome
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.pressed.connect(f)
	b.draw.connect(d)
	add_child(b)
	return b

func configurar(estado: Dictionary, cls: String, sp: String) -> void:
	classe = cls
	spec = sp
	nivel = int(estado.get("nivel", 1))
	if estado.get("barra") is Array:
		sets = estado.barra
	atual = int(estado.get("barSet", 0))
	_atualizar()

func veiculo(l: Array) -> void:   # entrou/saiu de um veículo (veiculo:modo do HTML)
	veic = l
	for b in [_atk, _troca, _tele] + _pocoes.values() + _comidas:
		if b:
			b.visible = l.is_empty()
	_atualizar()

func skill_em(i: int) -> Dictionary:
	if veic.size():
		var k = veic[i] if i < veic.size() else null
		return Dados.obter("game").get("veiculoBarra", {}).get("habilidades", {}).get(k, {}) if k else {}
	var id = sets[atual][i] if atual < sets.size() and i < sets[atual].size() else null
	return Hab.skill(Dados.tabelas, {"classId": classe, "specId": spec if spec != "" else null}, id) if id else {}

func _posicionar() -> void:
	var tela := get_viewport_rect().size
	if Controles.toque:   # caixa 330×310, right 26, bottom 14 (hud.css data-ctrl toque)
		size = Vector2(330, 310)
		position = Vector2(tela.x - 26 - 330, tela.y - 14 - 310)
		_atk.size = Vector2(100, 100)
		_atk.position = Vector2(208, 204)
		for i in N:
			_botoes[i].size = Vector2(58, 58)
			_botoes[i].position = ARCO[i]
		_pocoes.hp.size = Vector2(44, 44)
		_pocoes.hp.position = Vector2(50, 256)
		_pocoes.mana.size = Vector2(44, 44)
		_pocoes.mana.position = Vector2(50, 204)
		_correr.visible = true
		_correr.size = Vector2(44, 44)
		_correr.position = Vector2(-48, 230)
		_troca.size = Vector2(34, 34)
		_troca.position = Vector2(290, 60)
		for i in 2:
			_comidas[i].size = Vector2(40, 40)
			_comidas[i].position = Vector2(4, 258 - i * 52)
		_tele.size = Vector2(40, 40)
		_tele.position = Vector2(-46, 180)
	else:   # PC: fila embaixo no meio (left: 50% + 54px), espada 62, habilidades 54, poções 46, espaço 8
		var w := 62 + N * 54 + 4 * 46 + 46 + 34 + 12 * 8 + 28
		size = Vector2(w, 82)
		position = Vector2(tela.x / 2 + 54 - w / 2.0, tela.y - 18 - 82)
		var x := 12.0
		_atk.size = Vector2(62, 62)
		_atk.position = Vector2(x, 10)
		x += 62 + 8
		for i in N:
			_botoes[i].size = Vector2(54, 54)
			_botoes[i].position = Vector2(x, 14)
			x += 54 + 8
		x += 4
		for kind in ["hp", "mana"]:
			_pocoes[kind].size = Vector2(46, 46)
			_pocoes[kind].position = Vector2(x, 18)
			x += 46 + 8
		for i in 2:
			_comidas[i].size = Vector2(46, 46)
			_comidas[i].position = Vector2(x, 18)
			x += 46 + 8
		_tele.size = Vector2(46, 46)
		_tele.position = Vector2(x, 18)
		x += 46 + 8
		_troca.size = Vector2(34, 34)
		_troca.position = Vector2(x, 24)
		_correr.visible = false
	queue_redraw()
	_atualizar()

func _draw() -> void:
	if not Controles.toque:
		Tema.quadro(self, Rect2(Vector2.ZERO, size))

func _atualizar() -> void:
	if _atk == null:   # configurar() antes de entrar na árvore
		return
	for b in _botoes + [_atk, _correr, _troca, _tele] + _pocoes.values() + _comidas:
		b.queue_redraw()

func pocoes_mudaram() -> void:
	for b in _pocoes.values() + _comidas:
		b.queue_redraw()

func _icone(sk: Dictionary) -> Texture2D:
	var id := str(sk.get("icon", ""))
	if not _icones.has(id):
		var c = Dados.obter("assets_catalog").get("props", {}).get(id)
		var cam := str(c.image) if c is Dictionary else (id if id.begins_with("assets/") else "")
		_icones[id] = load("res://" + cam) if cam != "" and ResourceLoader.exists("res://" + cam) else null
	return _icones[id]

func _process(_d: float) -> void:
	var agora := Time.get_ticks_msec()
	for i in N:
		var sk := skill_em(i)
		if not sk.is_empty() and int(pronto.get(sk.id, 0)) > agora - 200:
			_botoes[i].queue_redraw()
	if _tele and int(pronto.get("TELE_UNI", 0)) > agora - 200:
		_tele.queue_redraw()
	if pocao_ate > agora - 200:
		for p in _pocoes.values():
			p.queue_redraw()

# o fundo de cada botão: bolinha no celular, quadradinho V3 no PC
func _fundo(b: Control, aceso: bool) -> Rect2:
	var r := Rect2(Vector2.ZERO, b.size)
	if Controles.toque:
		Tema.bolinha(b, null, 1.0 if aceso else 0.0)
	else:
		b.draw_rect(r, Tema.BORDA)
		b.draw_rect(r.grow(-2), Tema.CASA)
		b.draw_rect(r.grow(-3), Color8(0x4a, 0x65, 0x96) if aceso else Tema.LINHA, false, 2.0)
	return r

func _desenhar_atk() -> void:
	var c := _atk.size / 2
	var r := c.x
	if Controles.toque:   # anel dourado grosso e brilho (hud.css .slot.atk)
		_atk.draw_circle(c, r + 4, Color(0.95, 0.76, 0.31, 0.18))
		_atk.draw_circle(c, r, Tema.BORDA)
		_atk.draw_arc(c, r - 4, 0, TAU, 64, Tema.OURO, 3.0, true)
		_atk.draw_circle(c, r - 6, Tema.BORDA)
		_atk.draw_circle(c, r - 8, Color8(0x12, 0x1a, 0x2e))
		_atk.draw_circle(c + Vector2(-r * 0.2, -r * 0.25), r * 0.5, Color8(0x1f, 0x2a, 0x44, 0xa0))
		if _tex_atk:
			_atk.draw_texture_rect(_tex_atk, Rect2(c - Vector2(38, 38), Vector2(76, 76)), false)
	else:
		var rr := Rect2(Vector2.ZERO, _atk.size)
		_atk.draw_rect(rr, Tema.BORDA)
		_atk.draw_rect(rr.grow(-2), Tema.CASA)
		_atk.draw_rect(rr.grow(-3), Tema.OURO, false, 2.0)
		if _tex_atk:
			_atk.draw_texture_rect(_tex_atk, Rect2(c - Vector2(23, 23), Vector2(46, 46)), false)
		_tecla(_atk, "Esp")

func _tecla(b: Control, t: String) -> void:   # a tecla no canto de cima (PC)
	var f := Tema.fonte_titulo()
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
	var k := Rect2(Vector2(-4, -10), Vector2(maxf(18, sz.x + 8), 16))
	b.draw_rect(k, Tema.CASA)
	b.draw_rect(k, Color8(0x4a, 0x65, 0x96), false, 2.0)
	b.draw_string(f, Vector2(k.position.x + (k.size.x - sz.x) / 2, k.end.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Tema.OURO)

func _desenhar(b: Button, i: int) -> void:
	var sk := skill_em(i)
	var preso := not sk.is_empty() and nivel < int(sk.get("unlockLevel", 1))
	var falta := int(pronto.get(sk.get("id", ""), 0)) - Time.get_ticks_msec() if not sk.is_empty() else 0
	var r := _fundo(b, not sk.is_empty() and not preso and falta <= 0 and i == 0)
	var f := Nome.fonte(true)
	var c := b.size / 2
	if not sk.is_empty():
		var tex := _icone(sk)
		if tex and not preso:
			var s := b.size.x * (0.62 if Controles.toque else 0.78)
			b.draw_texture_rect(tex, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false)
		if preso:   # ainda presa: "Lv N" (como o HTML)
			if Controles.toque:
				b.draw_circle(c, c.x - 3, Color(0.35, 0.2, 0.15, 0.55))
			var t := "Lv %d" % int(sk.get("unlockLevel", 1))
			var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
			b.draw_string(f, c + Vector2(-sz.x / 2, 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.APAGADO)
		elif falta > 0:   # recarga: escurece e conta
			var tot := maxf(1.0, float(duracao.get(sk.id, falta)))
			var p := clampf(falta / tot, 0, 1)
			if Controles.toque:
				var pts := PackedVector2Array([c])
				for k in 33:
					var a := -PI / 2 + TAU * p * k / 32.0
					pts.append(c + Vector2(cos(a), sin(a)) * (c.x - 3))
				if pts.size() > 2:
					b.draw_colored_polygon(pts, Color(0, 0, 0, 0.6))
			else:
				b.draw_rect(Rect2(2, 2, r.size.x - 4, (r.size.y - 4) * p), Color(0, 0, 0, 0.62))
			var t2 := str(ceili(falta / 1000.0))
			var sz2 := f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
			b.draw_string_outline(f, c + Vector2(-sz2.x / 2, 6), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Tema.BORDA)
			b.draw_string(f, c + Vector2(-sz2.x / 2, 6), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	elif not Controles.toque:
		var sz3 := f.get_string_size("—", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		b.draw_string(f, c + Vector2(-sz3.x / 2, 4), "—", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tema.APAGADO)
	if not Controles.toque:
		_tecla(b, str(i + 1))

func _desenhar_pocao(b: Button, kind: String) -> void:
	_fundo(b, false)
	var id := "ITM_POCAO_VIDA_P_v01" if kind == "hp" else "ITM_POCAO_MANA_P_v01"
	var d := Regras.item(Dados.tabelas, id)
	var q: int = contar.call(kind) if contar.is_valid() else 0
	var tex := ItensUI.icone(str(d.get("icon", "")))
	var s := b.size.x * 0.66
	if tex:
		var cor := Color(1, 1, 1, 1.0 if q > 0 else 0.35)
		b.draw_texture_rect(tex, Rect2(b.size / 2 - Vector2(s, s) / 2, Vector2(s, s)), false, cor)
	if q > 0:
		var f := Nome.fonte(true)
		var t := str(q)
		var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var p := Vector2(b.size.x - sz.x - (6 if Controles.toque else 2), b.size.y - 3)
		b.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Tema.BORDA)
		b.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	if not Controles.toque:
		_tecla(b, "Q" if kind == "hp" else "E")
	var falta := pocao_ate - Time.get_ticks_msec()
	if falta > 0:   # recarga da poção: escurece e mostra os segundos
		var r := Rect2(Vector2.ZERO, b.size)
		if Controles.toque:
			b.draw_circle(b.size / 2, b.size.x / 2 - 2, Color(0, 0, 0, 0.55))
		else:
			b.draw_rect(r.grow(-2), Color(0, 0, 0, 0.55))
		var f2 := Nome.fonte(true)
		var t2 := str(ceili(falta / 1000.0))
		var sz2 := f2.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
		b.draw_string_outline(f2, b.size / 2 + Vector2(-sz2.x / 2, 6), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Tema.BORDA)
		b.draw_string(f2, b.size / 2 + Vector2(-sz2.x / 2, 6), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

func _desenhar_comida(b: Button, i: int) -> void:   # a comida da bolinha (apagada sem nenhuma na mochila); vazia = 🍖 desenhado
	_fundo(b, false)
	var a: Array = atalho_comida.call() if atalho_comida.is_valid() else []
	var id = a[i] if i < a.size() else null
	var c := b.size / 2
	if id:
		var tex := ItensUI.icone(str(Regras.item(Dados.tabelas, id).get("icon", "")))
		var q: int = contar.call("comida:" + str(id)) if contar.is_valid() else 1
		if tex:
			var s := b.size.x * 0.66
			b.draw_texture_rect(tex, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false, Color(1, 1, 1, 1.0 if q > 0 else 0.35))
	else:   # osso com carne (o HTML usa o emoji 🍖)
		b.draw_line(c + Vector2(-8, 7), c + Vector2(4, -5), Color("#f1e3c4"), 4.0)
		b.draw_circle(c + Vector2(4, -4), 6, Color(0.75, 0.32, 0.2, 0.55))
	if not Controles.toque:
		_tecla(b, ["R", "G"][i])

func _desenhar_tele() -> void:
	_fundo(_tele, false)
	var c := _tele.size / 2
	var tex := _icone({"icon": str(Dados.obter("game").get("teleporteUniversal", {}).get("icone", ""))})
	if tex:
		var s := _tele.size.x * 0.72
		_tele.draw_texture_rect(tex, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), false)
	else:
		_tele.draw_arc(c, 12, 0, TAU, 24, Tema.CIANO, 3.0)
	var falta := int(pronto.get("TELE_UNI", 0)) - Time.get_ticks_msec()
	if falta > 0:
		_tele.draw_rect(Rect2(Vector2.ZERO, _tele.size), Color(0, 0, 0, 0.6))
		var f := Nome.fonte(true)
		_tele.draw_string(f, c + Vector2(-8, 5), str(ceili(falta / 1000.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	if not Controles.toque:
		_tecla(_tele, str(Dados.obter("game").get("teleporteUniversal", {}).get("tecla", "T")))

func _desenhar_correr() -> void:   # o bonequinho correndo (o HTML usa o emoji 🏃; a fonte do jogo não tem emoji)
	Tema.bolinha(_correr, null, 1.0 if Controles.correr_toque else 0.0)
	var c := _correr.size / 2
	var cor := Color(1, 1, 1, 1.0 if Controles.correr_toque else 0.65)
	_correr.draw_circle(c + Vector2(3, -10), 3.2, cor)
	for l in [[Vector2(1, -6), Vector2(-2, 3)], [Vector2(0, -4), Vector2(7, -1)], [Vector2(0, -4), Vector2(-7, -2)], [Vector2(-2, 3), Vector2(5, 7)], [Vector2(5, 7), Vector2(4, 12)], [Vector2(-2, 3), Vector2(-7, 8)], [Vector2(-7, 8), Vector2(-11, 7)]]:
		_correr.draw_line(c + l[0], c + l[1], cor, 2.4, true)

func _apertou(i: int) -> void:
	if veic.size():
		if i < veic.size():
			veic_acao.emit(str(veic[i]))
		return
	var sk := skill_em(i)
	if sk.is_empty():
		return
	if nivel < int(sk.get("unlockLevel", 1)):
		return
	usar.emit(sk)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not Controles.travado:
		var k: int = e.physical_keycode - KEY_1
		if k >= 0 and k < N:
			_apertou(k)
			get_viewport().set_input_as_handled()

func recarga(id: String, ms: int) -> void:
	pronto[id] = Time.get_ticks_msec() + ms
	duracao[id] = ms
	_atualizar()
