extends CanvasLayer
class_name Hud
# HUD DO JOGO — a do HTML (src/ui/hud.js + hud.css, tema "V3"), com as mesmas medidas (o HTML escala a HUD na proporção de 1280×720 e o
# Godot já trabalha nesse espaço: as medidas do CSS valem direto aqui):
#   • RETRATO (290×84 no canto de cima à esquerda): rosto do herói recortado do 1º quadro "parado" no círculo, nível na bolinha dourada,
#     nome e classe (ciano), barras de vida (vermelha) e mana (azul) com os números à direita;
#   • REGIÃO (196 de largura, canto de cima à direita): nome da região, botões (notas, reportar, configurações), MINIMAPA redondo com +/− e
#     a bolinha do PK, a zona (segura / PvP) e as coordenadas, a vila/estrada e os níveis da região. O minimapa é uma segunda câmera do Godot
#     (SubViewport) desenhando o MESMO mundo em miniatura, recortado em círculo — no HTML era redesenhado à mão;
#   • MENU: botões redondos com os ícones do jogo — no celular em fila no alto (à esquerda da região); no PC numa grade 4× embaixo à direita;
#   • XP fina no rodapé (roxo → ciano); a tela de MORTE com o botão Renascer.
# A barra de habilidades (arco do celular / fila do PC), as poções, o ataque e o correr ficam em cliente/ui/barra_habilidades.gd.

signal espada
signal renascer
signal menu(qual: String)
signal pk
signal reportar
signal alvo_eu    # tocou no seu retrato/nome: você selecionado (cura e buff em área saem em você — dono 30/10, HTML 8.433)
var alvo_eu_on := false

const MENU := [["personagem", "PERSONAGEM", "Personagem", "C"], ["mochila", "INVENTARIO", "Inventário", "I"], ["habilidades", "SKILLS", "Habilidades", "K"], ["profissoes", "PROFISSOES", "Profissões", "P"],
	["missoes", "QUESTS", "Missões e conquistas", "J"], ["bestiario", "BESTIARIO", "Bestiário", "B"], ["mapa", "MAPA", "Mapa do mundo", "M"], ["social", "CHAT", "Social", "O"], ["veiculos", "", "Veículos", "V"], ["config", "CONFIG", "Configurações", "Esc"]]
const HP := Color8(0xe5, 0x53, 0x4b)
const MANA := Color8(0x4a, 0xa8, 0xff)
const ANEL := Color8(0x96, 0x76, 0x59)

var jogo = null                  # Jogo (posição do herói, mapa, mundo para o minimapa)
var nome := ""
var classe_nome := ""
var nivel := 1
var hp := 1.0
var hp_max := 1.0
var mana := 0.0
var mana_max := 1.0
var xp := 0
var xp_prox := 1
var ouro := 0
var buffs: Array = []            # os bônus ativos (jog:vida → buffs): ícone com o tempo que falta, embaixo das barras
var pk_on := false
var pk_cor := ""
var mm_span := 40.0              # ladrilhos de lado no minimapa (+/−)
var _unit: Control
var _regiao: Control
var _mm_vp: SubViewport
var _mm_mapa: Node2D
var _mm_mundo: Texture2D
var _mm_tex: TextureRect
var _mm_t := 0.0
var _info := {"nome": "—", "zona": "", "verde": true, "coords": "0, 0", "sub": "", "lv": ""}
var _menu: Control
var _xp: Control
var _morte: Control
var _botao_renascer: Button
var _morreu_t := 0
var _rosto: Texture2D
var _rosto_cid := ""
var botao_pk: Button

func _ready() -> void:
	layer = 45
	_unit = Control.new()
	_unit.name = "Retrato"
	_unit.mouse_filter = Control.MOUSE_FILTER_PASS
	_unit.size = Vector2(290, 84)
	_unit.draw.connect(_desenhar_unit)
	_unit.gui_input.connect(func(e):   # o rosto e o nome (#u-face, #u-name)
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			if e.position.x < 82 or (e.position.x < 210 and e.position.y < 30):
				alvo_eu.emit()
				_unit.accept_event())
	add_child(_unit)
	_montar_regiao()
	_menu = Control.new()
	_menu.name = "Menu"
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.draw.connect(func(): pass)
	add_child(_menu)
	for par in MENU:
		var b := Button.new()
		b.name = par[0]
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "%s (%s)" % [par[2], par[3]]
		var t := "res://assets/ui/UI_ICONE_%s_v01.png" % par[1] if par[1] != "" else "res://" + str(Dados.obter("game").get("veiculosJanela", {}).get("icone", "assets/items/ITM_VEICULO_CARROCA_LEVE_ICONE_v01.png"))   # Veículos: o ícone do game.json
		if ResourceLoader.exists("res://assets/ui/v4/ic_%s.png" % par[0]):
			t = "res://assets/ui/v4/ic_%s.png" % par[0]
		var tex: Texture2D = load(t) if ResourceLoader.exists(t) else null
		var tecla: String = par[3]
		b.draw.connect(func(): Tema.bolinha(b, tex, 0.0, tecla if not Controles.toque else ""))
		var q: String = par[0]
		b.pressed.connect(func(): menu.emit(q))
		_menu.add_child(b)
	_xp = Control.new()
	_xp.name = "XP"
	_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp.draw.connect(_desenhar_xp)
	add_child(_xp)
	_montar_morte()
	get_viewport().size_changed.connect(_posicionar)
	_posicionar()

# ---------------------------------------------------------------- região + minimapa
func _montar_regiao() -> void:
	_regiao = Control.new()
	_regiao.name = "Regiao"
	_regiao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_regiao.draw.connect(_desenhar_regiao)
	add_child(_regiao)
	_mm_vp = SubViewport.new()
	_mm_vp.name = "MinimapaVista"
	_mm_vp.size = Vector2i(172, 172)
	_mm_vp.transparent_bg = false
	_mm_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_mm_mapa = Node2D.new()   # o mundo pintado (assets/mapa/mundo.webp) e, por cima, as fotos dos pedaços em volta
	_mm_mapa.draw.connect(_desenhar_mapinha)
	_mm_vp.add_child(_mm_mapa)
	add_child(_mm_vp)
	_mm_tex = TextureRect.new()
	_mm_tex.name = "Minimapa"
	_mm_tex.texture = _mm_vp.get_texture()
	_mm_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mm_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_mm_tex.tooltip_text = "Minimapa (rodinha ou +/− aproxima)"
	var sh := Shader.new()   # recorta em losango
	sh.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float d = abs(UV.x - 0.5) + abs(UV.y - 0.5); COLOR = vec4(c.rgb * mix(1.0, 0.72, smoothstep(0.36, 0.5, d)), c.a * step(d, 0.497)); }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_mm_tex.material = mat
	_mm_tex.draw.connect(_desenhar_mm)
	_mm_tex.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(e.button_index == MOUSE_BUTTON_WHEEL_UP))
	_regiao.add_child(_mm_tex)
	var md := TextureRect.new()   # a moldura de bronze por cima
	md.name = "Moldura"
	md.texture = Tema.figura("losango")
	md.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	md.mouse_filter = Control.MOUSE_FILTER_IGNORE
	md.set_anchors_preset(Control.PRESET_FULL_RECT)
	for l in ["left", "top"]:
		md.set("offset_" + l, -9.0)
	for l in ["right", "bottom"]:
		md.set("offset_" + l, 9.0)
	_mm_tex.add_child(md)
	for par in [["+", true, "mm_mais"], ["−", false, "mm_menos"]]:
		var b := Button.new()
		b.name = par[2]
		b.text = par[0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Tema.fonte_titulo())
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_stylebox_override("normal", Tema.pintura("botao", 14, Vector2(2, 0)))
		b.add_theme_stylebox_override("hover", Tema.pintura("botao_sobre", 14, Vector2(2, 0)))
		b.add_theme_stylebox_override("pressed", Tema.pintura("botao_aperta", 14, Vector2(2, 0)))
		var mais: bool = par[1]
		b.pressed.connect(func(): _zoom(mais))
		_regiao.add_child(b)
	botao_pk = Button.new()   # a bolinha do PK (cliente/pvp_cliente.gd liga)
	botao_pk.name = "PK"
	botao_pk.flat = true
	botao_pk.focus_mode = Control.FOCUS_NONE
	botao_pk.tooltip_text = "Ligar/desligar o PvP (atacar e ser atacado)"
	botao_pk.draw.connect(_desenhar_pk)
	botao_pk.pressed.connect(func(): pk.emit())
	_regiao.add_child(botao_pk)
	for par in [["notas", "📰", "Notas de atualização"], ["reporte", "", "Reportar bug ou melhoria"], ["config", "", "Configurações"]]:
		var b2 := Button.new()
		b2.name = "b_" + par[0]
		b2.flat = true
		b2.focus_mode = Control.FOCUS_NONE
		b2.tooltip_text = par[2]
		var tex := Tema.figura("ic_" + str(par[0]))
		b2.draw.connect(func():
			Tema.bolinha(b2, tex))
		var q: String = par[0]
		b2.pressed.connect(func():
			if q == "reporte":
				reportar.emit()
			elif q == "config":
				menu.emit("config")
			else:
				menu.emit("notas"))
		_regiao.add_child(b2)

func _zoom(mais: bool) -> void:
	mm_span = clampf(mm_span * (0.7 if mais else 1.4), 16.0, 120.0)
	_mm_t = 1.0

func _desenhar_regiao() -> void:
	var f := Nome.fonte(true)
	var ft := Tema.fonte_titulo()
	var mm := Rect2(_mm_tex.position, _mm_tex.size)
	# fundo do minimapa e moldura (a moldura vai por cima, em _desenhar_mm)
	var c := mm.get_center()
	var h := mm.size.x / 2
	_regiao.draw_colored_polygon(PackedVector2Array([c - Vector2(0, h), c + Vector2(h, 0), c + Vector2(0, h), c - Vector2(h, 0)]), Tema.CASA)
	# plaquinha com o nome da região; embaixo a zona, as coordenadas e os níveis
	var y := mm.end.y - 6
	var pl := Rect2(2, y, _regiao.size.x - 4, 28)
	Tema.placa(_regiao, pl)
	var nm := str(_info.nome)
	var tam := 15
	while tam > 10 and ft.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > pl.size.x - 24:
		tam -= 1
	var sz := ft.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
	_regiao.draw_string(ft, Vector2(pl.position.x + (pl.size.x - sz.x) / 2, y + 19), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color8(0x3a, 0x24, 0x12))
	var ponto := Color("#58c86a") if _info.verde else (Color("#ffcf4a") if _info.zona.contains("amarela") or _info.zona.contains("PvP com") else Color("#ff5a4a"))
	_regiao.draw_circle(Vector2(12, y + 39), 5, Tema.BORDA)
	_regiao.draw_circle(Vector2(12, y + 39), 3.6, ponto)
	var zl := _quebrar(f, str(_info.zona), 11, 118)
	for i in zl.size():
		_texto(_regiao, f, Vector2(21, y + 43 + i * 13), zl[i], 11, Tema.TEXTO)
	_texto_dir(_regiao, f, Vector2(_regiao.size.x - 8, y + 43), _info.coords, 11, Tema.APAGADO)
	_texto_dir(_regiao, f, Vector2(_regiao.size.x - 8, y + 56), _info.lv, 11, Tema.OURO)

func _desenhar_mm() -> void:   # o herói no meio (quadradinho branco com borda) e os pontos dos outros jogadores
	var c := _mm_tex.size / 2
	if jogo and jogo.outros:
		var esc := _mm_tex.size.x / (mm_span * 32.0)
		for o in jogo.outros.jogadores.values():
			if o.no.visible:
				var d: Vector2 = (o.no.position - jogo.heroi.position) * esc
				if d.length() < c.x - 4:
					_mm_tex.draw_rect(Rect2(c + d - Vector2(2, 2), Vector2(4, 4)), Color("#ff5a4a") if jogo.outros.inimigo(o.info) else Color("#8fd0ff"))
	_mm_tex.draw_circle(c, 5.5, Color.BLACK)   # você
	_mm_tex.draw_circle(c, 4.0, Tema.OURO)
	_mm_tex.draw_circle(c + Vector2(-1, -1), 1.6, Color.WHITE)

func _desenhar_pk() -> void:
	var cor := Color.html(str(Dados.obter("game").get("pvp", {}).get("corPk", "#ff3b3b"))) if pk_cor == "pk" else (Color.html(str(Dados.obter("game").get("pvp", {}).get("corFlag", "#ff7ad9"))) if pk_cor == "flag" else (Tema.OURO if pk_on else ANEL))
	Tema.bolinha(botao_pk, null, 0.0, "", cor.lerp(Color.WHITE, 0.25) if pk_on or pk_cor != "" else Color.WHITE)
	var c := botao_pk.size / 2
	if pk_on:
		botao_pk.draw_circle(c, c.x * 0.76, Color8(0xa8, 0x24, 0x20, 0xc0))
	var ft := Tema.fonte_titulo()
	var sz := ft.get_string_size("PK", HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	botao_pk.draw_string(ft, c + Vector2(-sz.x / 2, 4), "PK", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE if pk_on else Tema.TEXTO)

func pk_estado(on: bool, cor: String) -> void:
	pk_on = on
	pk_cor = cor
	botao_pk.queue_redraw()

func _process(d: float) -> void:
	if _morte.visible:   # o botão só depois de vidaServidor.renascerMs
		var falta := int(Dados.obter("game").get("vidaServidor", {}).get("renascerMs", 2000)) - (Time.get_ticks_msec() - _morreu_t)
		_botao_renascer.disabled = falta > 0
		_botao_renascer.text = "Renascer na vila" if falta <= 0 else "Renascer em %d…" % ceili(falta / 1000.0)
	if buffs.size() and Engine.get_process_frames() % 30 == 0:   # o tempo dos buffs anda
		_unit.queue_redraw()
	_mm_t += d
	if _mm_t >= 0.15 and jogo and jogo.heroi:   # o minimapa redesenha ~7 vezes por segundo (barato) e o texto da região
		_mm_t = 0.0
		_mm_mapa.queue_redraw()
		_mm_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_mm_tex.queue_redraw()
		_atualizar_regiao()

func _desenhar_mapinha() -> void:
	var lado := float(_mm_vp.size.x)
	_mm_mapa.draw_rect(Rect2(0, 0, lado, lado), Color("#382c21"))
	if jogo == null or jogo.heroi == null:
		return
	var esc := lado / mm_span   # pontos por ladrilho
	var c: Vector2 = jogo.heroi.pos() / 32.0
	var canto := c - Vector2.ONE * mm_span / 2.0
	if jogo.sala != null or jogo.masm.dentro != null:   # dentro: o piso onde dá para andar
		var o := Vector2.ZERO   # canto da grade (px) e o tamanho da casa dela
		var casa := 32.0
		var grade: Array = []
		if jogo.sala != null:
			o = Vector2.ZERO   # na sala a posição do herói já conta do canto dela
			grade = jogo.sala.sala.get("solid", []) if jogo.sala.sala.get("solid") is Array else []
			if grade.is_empty():
				_mm_mapa.draw_rect(Rect2((o / 32.0 - canto) * esc, Vector2(jogo.sala.W, jogo.sala.H) / 32.0 * esc), Color("#a89686"))
		else:
			var def: Dictionary = MasmorrasCliente.M().masmorras.get(str(jogo.masm.dentro.id), {})
			o = Vector2(float(jogo.masm.dentro.ox), float(jogo.masm.dentro.oy))
			casa = float(def.get("casa", 32))
			grade = def.get("solid", [])
		for j in grade.size():
			var y := ((o.y + j * casa) / 32.0 - canto.y) * esc
			if y < -esc * 2 or y > lado:
				continue
			var lin := str(grade[j])
			for i in lin.length():
				if lin[i] != "#":
					_mm_mapa.draw_rect(Rect2(((o.x + i * casa) / 32.0 - canto.x) * esc, y, esc * casa / 32.0 + 0.6, esc * casa / 32.0 + 0.6), Color("#a89686"))
		return
	if _mm_mundo == null and ResourceLoader.exists("res://assets/mapa/mundo.webp"):
		_mm_mundo = load("res://assets/mapa/mundo.webp")
	if _mm_mundo:
		var k := _mm_mundo.get_width() / float(maxi(1, jogo.mundo.mapa.largura_tiles()))
		_mm_mapa.draw_texture_rect_region(_mm_mundo, Rect2(0, 0, lado, lado), Rect2(canto * k, Vector2.ONE * mm_span * k))
	for f in jogo.mundo.fotos.values():
		if f.tex != null:
			_mm_mapa.draw_texture_rect(f.tex, Rect2((Vector2(f.x0, f.y0) - canto) * esc, Vector2(f.n, f.n) * esc + Vector2(0.5, 0.5)), false)

func _atualizar_regiao() -> void:
	var p: Vector2 = jogo.heroi.pos()
	var n := _info.duplicate()
	if jogo.sala != null:
		n.nome = str(jogo.sala.sala.get("name", "Dentro"))
		n.zona = "Zona verde — segura"
		n.verde = true
		n.coords = ""
		n.sub = "Dentro do prédio"
		n.lv = ""
	else:
		var tx := p.x / 32.0
		var ty := p.y / 32.0
		var rid: String = jogo.mundo.mapa.regiao(p.x, p.y) if jogo.mundo and jogo.mundo.mapa else ""
		var reg := {}
		for r in Dados.obter("regions").get("regions", []):
			if r.get("id") == rid:
				reg = r
		var vila := ""
		var raio := float(Dados.obter("servidor").get("pvp", {}).get("cidadeSeguraTiles", 7.5))
		for k in Dados.obter("world").get("net", {}).get("towns", {}):
			var t: Array = Dados.obter("world").net.towns[k]
			if Vector2(float(t[0]) - tx, float(t[1]) - ty).length() < raio:
				vila = k
		var Z: Dictionary = Dados.obter("game").get("pvp", {}).get("zonasTexto", {})
		var z := "verde" if vila != "" else str(reg.get("zone", "amarela"))
		n.nome = str(reg.get("name", "—"))
		n.verde = z == "verde"
		n.zona = ("Vila de %s — segura" % reg.get("name", "")) if vila != "" else str(Z.get(z, z))
		n.coords = "%d, %d" % [floori(tx), floori(ty)]
		n.sub = "Vila" if vila != "" else "Entrada/Estrada"
		n.lv = "Lv %d–%d" % [int(reg.get("levelMin", 1)), int(reg.get("levelMax", 1))] if reg.has("levelMin") else ""
	if n != _info:
		_info = n
		_regiao.queue_redraw()

# ---------------------------------------------------------------- retrato e barras
func heroi(cid: String, classe: String, spec: String) -> void:
	var cl := Classes.cls(Dados.tabelas, classe)
	classe_nome = str(cl.get("name", classe))
	for s in cl.get("specializations", []):
		if s.get("id") == spec:
			classe_nome = str(s.get("name", classe_nome))
	if cid != _rosto_cid:
		_rosto_cid = cid
		_rosto = rosto(cid)
	_unit.queue_redraw()

# o rosto do herói: uma foto do modelo 3D (cliente/mundo3d/retrato.gd)
static func rosto(cid: String) -> Texture2D:
	return Retrato3D.foto(cid, true, 128)

func _desenhar_unit() -> void:
	var f := Nome.fonte(true)
	var ft := Tema.fonte_titulo()
	var c := Vector2(42, 42)
	Tema.placa(_unit, Rect2(62, 2, 226, 28))
	Tema.barra(_unit, Rect2(70, 31, 208, 17), hp / maxf(1, hp_max), HP)
	Tema.barra(_unit, Rect2(72, 48, 190, 15), mana / maxf(1, mana_max), MANA)
	for l in [[Vector2(174, 44), hp, hp_max], [Vector2(170, 60), mana, mana_max]]:
		var tv := "%d / %d" % [roundi(l[1]), roundi(l[2])]
		var zv := f.get_string_size(tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		_unit.draw_string_outline(f, l[0] - Vector2(zv.x / 2, 0), tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.85))
		_unit.draw_string(f, l[0] - Vector2(zv.x / 2, 0), tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	var aro := Tema.figura("aro_ouro" if alvo_eu_on else "aro")   # dourado = você selecionado
	_unit.draw_texture_rect(aro, Rect2(c - Vector2(45, 45), Vector2(90, 90)), false)
	if _rosto:
		_unit.draw_texture_rect(_rosto, Rect2(c - Vector2(32, 32), Vector2(64, 64)), false)
	var lc := Vector2(68, 70)   # nível
	_unit.draw_texture_rect(Tema.figura("aro_ouro"), Rect2(lc - Vector2(16, 16), Vector2(32, 32)), false)
	var t := str(nivel)
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	_unit.draw_string_outline(f, lc + Vector2(-sz.x / 2, 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color.BLACK)
	_unit.draw_string(f, lc + Vector2(-sz.x / 2, 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	var esc := Color8(0x3a, 0x24, 0x12)
	_unit.draw_string(ft, Vector2(92, 21), nome, HORIZONTAL_ALIGNMENT_LEFT, 116, 16, esc)
	var zc := f.get_string_size(classe_nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	_unit.draw_string(f, Vector2(278 - minf(zc.x, 72), 20), classe_nome, HORIZONTAL_ALIGNMENT_LEFT, 72, 11, Color8(0x8a, 0x4c, 0x18))
	_desenhar_buffs()

func _desenhar_buffs() -> void:   # #buffs do HTML: ícone do buff (game.json → buffsTalento.icone, ou o do próprio bônus) com o tempo dentro
	var agora := Time.get_unix_time_from_system() * 1000
	var x := 88.0
	var BT: Dictionary = Dados.obter("game").get("buffsTalento", {})
	var f := Nome.fonte(true)
	for b in buffs:
		if float(b.get("ate", 0)) <= agora or x > 270:
			continue
		var r := Rect2(x, 66, 17, 17)
		_unit.draw_rect(r, Tema.CASA)
		var ic := str(BT.get(str(b.get("tb", "")), {}).get("icone", b.get("icone", "") if b.get("icone") else ""))
		var tex := ItensUI.icone(ic) if ic != "" else null
		if tex:
			_unit.draw_texture_rect(tex, r, false)
		else:
			_unit.draw_string(f, Vector2(x + 4, 79), str(b.get("nome", "?")).left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.OURO)
		_unit.draw_rect(r, ANEL, false, 1.0)
		var s := ceili((float(b.ate) - agora) / 1000.0)
		var t := ("%dm" % ceili(s / 60.0)) if s >= 60 else str(s)
		_unit.draw_string_outline(f, Vector2(x + 1, 82), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Tema.BORDA)
		_unit.draw_string(f, Vector2(x + 1, 82), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
		x += 19

func _desenhar_xp() -> void:
	var r := Rect2(Vector2.ZERO, _xp.size)
	_xp.draw_rect(r, Tema.BORDA)
	_xp.draw_rect(Rect2(0, 0, r.size.x, 1), Tema.LINHA)
	var w := r.size.x * clampf(float(xp) / maxf(1, xp_prox), 0, 1)
	_xp.draw_rect(Rect2(0, 2, w, r.size.y - 2), Color8(0xc8, 0x82, 0x24))
	_xp.draw_rect(Rect2(0, 2, w, 2), Color8(0xff, 0xe0, 0x90))
	for i in range(1, 10):
		_xp.draw_rect(Rect2(r.size.x * i / 10, 1, 1, r.size.y - 1), Color(0, 0, 0, 0.5))
	if not Controles.toque:   # PC: "XP 0 / 1.050 (0,0%)" logo acima da barra (como o HTML)
		var f := Nome.fonte(false)
		var t := "XP %s / %s (%s%%)" % [_milhar(int(xp)), _milhar(int(xp_prox)), String.num(100.0 * float(xp) / maxf(1, xp_prox), 1).replace(".", ",")]
		var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		_xp.draw_string_outline(f, Vector2((r.size.x - sz.x) / 2, -3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Tema.BORDA)
		_xp.draw_string(f, Vector2((r.size.x - sz.x) / 2, -3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.APAGADO)

static func _milhar(n: int) -> String:   # 1050 → "1.050"
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out

static func _quebrar(f: Font, t: String, tam: int, larg: float) -> Array:
	var out := [""]
	for w in t.split(" "):
		var tent: String = (out[-1] + " " + w).strip_edges()
		if f.get_string_size(tent, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg and out[-1] != "" and out.size() < 2:
			out.append(w)
		else:
			out[-1] = tent
	return out

static func _texto(ci: CanvasItem, f: Font, p: Vector2, t: String, tam: int, cor: Color, larg := -1, sombra := 1) -> void:
	ci.draw_string(f, p + Vector2(sombra, sombra), t, HORIZONTAL_ALIGNMENT_LEFT, larg, tam, Color.BLACK)
	ci.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, larg, tam, cor)

static func _texto_dir(ci: CanvasItem, f: Font, p: Vector2, t: String, tam: int, cor: Color) -> void:
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
	_texto(ci, f, p - Vector2(sz.x, 0), t, tam, cor)

# ---------------------------------------------------------------- morte
func _montar_morte() -> void:
	_morte = ColorRect.new()
	(_morte as ColorRect).color = Color(0.15, 0, 0, 0.45)
	_morte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_morte.visible = false
	add_child(_morte)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_morte.add_child(v)
	var t := Label.new()
	t.text = "Você caiu"
	t.theme_type_variation = "Logo"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_botao_renascer = Button.new()
	_botao_renascer.text = "Renascer na vila"
	_botao_renascer.theme_type_variation = "Principal"
	_botao_renascer.custom_minimum_size = Vector2(320, 64)
	_botao_renascer.pressed.connect(func(): renascer.emit())
	v.add_child(_botao_renascer)
	_morte.theme = Tema.tema()

# ---------------------------------------------------------------- posições (as do hud.css: data-ctrl toque / teclado)
func _posicionar() -> void:
	var tela := get_viewport().get_visible_rect().size
	_unit.position = Vector2(12, 12)
	var toque := Controles.toque
	var lado_mm := 176.0 if toque else 196.0
	_regiao.size = Vector2(196, 6 + lado_mm + 56)
	_regiao.position = Vector2(tela.x - 12 - _regiao.size.x, 12)
	_mm_tex.size = Vector2(lado_mm, lado_mm)
	_mm_tex.position = Vector2((196 - lado_mm) / 2, 4)
	_mm_vp.size = Vector2i(int(lado_mm), int(lado_mm))
	var bs := _regiao.get_node("mm_mais") as Button
	var bm := _regiao.get_node("mm_menos") as Button
	bs.size = Vector2(22, 22)
	bm.size = Vector2(22, 22)
	bs.position = Vector2(196 - 24, lado_mm - 36)
	bm.position = Vector2(196 - 48, lado_mm - 16)
	botao_pk.size = Vector2(32, 32)
	botao_pk.position = Vector2(2, lado_mm - 38)
	var lugar := {"b_config": Vector2(170, 4), "b_reporte": Vector2(140, 0), "b_notas": Vector2(2, 4)}   # em volta do losango
	for nome_b in lugar:
		var b := _regiao.get_node(nome_b) as Button
		b.size = Vector2(26, 26)
		b.position = lugar[nome_b]
	var bts := _menu.get_children()
	if toque:   # celular: fila de bolinhas no alto, à esquerda da região (right: 222px)
		var n := bts.size()
		_menu.size = Vector2(n * 40 + (n - 1) * 6, 40)
		_menu.position = Vector2(tela.x - 222 - _menu.size.x, 12)
		for i in n:
			bts[i].size = Vector2(40, 40)
			bts[i].position = Vector2(i * 46, 0)
	else:   # PC: grade 4× de 42 px com 10 de espaço, embaixo à direita
		var cols := 4
		var linhas := ceili(bts.size() / float(cols))
		_menu.size = Vector2(cols * 42 + (cols - 1) * 10 + 20, linhas * 42 + (linhas - 1) * 10 + 20)
		_menu.position = Vector2(tela.x - 12 - _menu.size.x, tela.y - 18 - _menu.size.y)
		for i in bts.size():
			bts[i].size = Vector2(42, 42)
			bts[i].position = Vector2(10 + (i % cols) * 52, 10 + (i / cols) * 52)
	_xp.size = Vector2(tela.x, 8)
	_xp.position = Vector2(0, tela.y - 8)
	var v := _morte.get_child(0) as Control
	v.position = tela / 2 - Vector2(200, 80)
	v.size = Vector2(400, 160)
	for c in [_unit, _regiao, _menu, _xp]:
		c.queue_redraw()
	for b in bts:
		b.queue_redraw()

func atualizar(d: Dictionary) -> void:
	for k in d:
		match k:
			"hp": hp = float(d.hp)
			"max": hp_max = maxf(1, float(d.max))
			"mana": mana = float(d.mana)
			"maxM": mana_max = maxf(1, float(d.maxM))
			"nivel": nivel = int(d.nivel)
			"xp": xp = int(d.xp)
			"xpProx": xp_prox = maxi(1, int(d.xpProx))
			"bronze": ouro = int(d.bronze)
			"nome": nome = str(d.nome)
			"buffs": buffs = d.buffs if d.buffs is Array else []
	_unit.queue_redraw()
	_xp.queue_redraw()

func morreu(sim: bool) -> void:
	_morte.visible = sim
	_morreu_t = Time.get_ticks_msec()
