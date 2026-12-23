extends Janela
class_name JanelaMapa
# MAPA DO MUNDO (M — winMap do HTML): o mundo inteiro (assets/world/world_detail.png, a mesma imagem do HTML), onde você está, os nomes das
# regiões, das vilas e as entradas das masmorras abertas agora; arrastar move, rodinha/+/− aproximam; tocar numa região mostra nome, nível
# e zona. BUSCA (dono 17/10): monstros por faixa de nível, minérios, árvores, ervas e peixes (lago/mar) → as regiões/spots onde tem ficam marcados.

var jogo: Jogo
var mapa: VistaMapa
var info: Label
var tipo := ""
var item := ""
var sel_item: OptionButton

func _init(j: Jogo) -> void:
	super("Mapa do mundo")
	jogo = j

func montar() -> void:
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 6)
	var st := OptionButton.new()
	st.name = "busca_tipo"
	for par in [["", "Procurar…"], ["monstros", "Monstros"], ["mining", "Minérios"], ["lumber", "Árvores"], ["herbs", "Ervas"], ["lago", "Peixes de lago"], ["mar", "Peixes do mar"]]:
		st.add_item(par[1])
		st.set_item_metadata(st.item_count - 1, par[0])
	st.item_selected.connect(func(i):
		tipo = str(st.get_item_metadata(i))
		item = ""
		_opcoes()
		mapa.queue_redraw())
	barra.add_child(st)
	sel_item = OptionButton.new()
	sel_item.name = "busca_item"
	sel_item.item_selected.connect(func(i):
		item = str(sel_item.get_item_metadata(i))
		mapa.queue_redraw()
		_achados_texto())
	barra.add_child(sel_item)
	for par in [["+", 1.4], ["−", 1 / 1.4]]:
		var f: float = par[1]
		barra.add_child(JanelasSocial._bt(par[0], func(): mapa.zoom_em(f, mapa.size / 2), false, "zoom_" + ("mais" if f > 1 else "menos")))
	barra.add_child(JanelasSocial._bt("Onde estou", func(): mapa.centrar(jogo.heroi.pos()), false, "onde_estou"))
	corpo.add_child(barra)
	mapa = VistaMapa.new(self)
	mapa.name = "mapa"
	var tela := jogo.get_viewport_rect().size
	mapa.custom_minimum_size = Vector2(minf(820, tela.x - 120), minf(470, tela.y - 220))
	corpo.add_child(mapa)
	info = JanelasSocial._rot("Toque numa região para ver o nome, o nível e a zona.", Tema.APAGADO, true)
	info.name = "info"
	corpo.add_child(info)
	_opcoes()
	mapa.centrar.call_deferred(jogo.heroi.pos() if jogo.masm.dentro == null else Vector2(float(jogo.masm.dentro.get("x", 0)), 0))

func _opcoes() -> void:
	sel_item.clear()
	sel_item.visible = tipo != ""
	var D: Dictionary = Dados.tabelas
	var ops := []
	match tipo:
		"monstros":
			var mx := 1
			for r in D.regions.regions:
				for m in r.get("monsters", []):
					mx = maxi(mx, int(m.get("level", 1)))
			for a in range(1, mx + 1, 5):
				ops.append(["%d-%d" % [a, a + 4], "Nível %d a %d" % [a, a + 4]])
		"mining", "lumber", "herbs":
			var RS: Dictionary = D.get("resources", {}).get(tipo, {})
			var l := RS.keys().filter(func(n): return RS[n] is Dictionary and RS[n].get("level") != null)
			l.sort_custom(func(a, b): return int(RS[a].level) < int(RS[b].level))
			for n in l:
				ops.append([n, "%s (Nv %d)" % [n, int(RS[n].level)]])
		"lago", "mar":
			ops.append(["todos", "Todos os lagos" if tipo == "lago" else "Todos os spots do mar"])
			for f in D.get("fishing", {}).get("fish", []):
				if bool(f.get("material")) == (tipo == "lago"):
					ops.append([f.id, "%s (Pesca %d)" % [f.name, int(f.get("fishLevel", [1])[0])]])
	sel_item.add_item("Escolha…")
	sel_item.set_item_metadata(0, "")
	for o in ops:
		sel_item.add_item(o[1])
		sel_item.set_item_metadata(sel_item.item_count - 1, o[0])

func achados() -> Array:   # [[posição em tiles, texto]] do que foi procurado
	var out := []
	if tipo == "" or item == "":
		return out
	var D: Dictionary = Dados.tabelas
	var W: Dictionary = D.get("world", {}).get("regions", {})
	if tipo in ["lago", "mar"]:
		for sp in D.get("fishing", {}).get("spots", []):
			if (sp.get("env") != "Mar") == (tipo == "lago") and (item == "todos" or item in sp.get("species", [])):
				out.append([Vector2(float(sp.get("x", 0)) + float(sp.get("w", 16)) / 2, float(sp.get("y", 0))), str(sp.get("name", ""))])
		return out
	for r in D.regions.regions:
		var w = W.get(r.id)
		if not w is Dictionary:
			continue
		var c := Vector2(float(w.tileX) + float(w.widthTiles) / 2, float(w.tileY) + float(w.heightTiles) / 2)
		if tipo == "monstros":
			var ab: PackedStringArray = item.split("-")
			var ms: Array = r.get("monsters", []).filter(func(m): return int(m.get("level", 1)) >= int(ab[0]) and int(m.get("level", 1)) <= int(ab[1]))
			if ms.size():
				out.append([c, "%s: %s" % [r.name, ", ".join(ms.slice(0, 3).map(func(m): return "%s %d" % [m.name, int(m.get("level", 1))]))]])
		elif item in r.get("resources", {}).get(tipo, []):
			out.append([c, r.name])
	return out

func _achados_texto() -> void:
	var a := achados()
	info.text = ("Achou em %d lugar(es): %s" % [a.size(), ", ".join(a.slice(0, 6).map(func(x): return x[1]))]) if a.size() else ("Nada encontrado." if item != "" else "")

func mostrar_regiao(t: Vector2) -> void:   # tocou no mapa: a região daquele ponto
	var rid := jogo.mundo.mapa.regiao(t.x * 32, t.y * 32)
	var r := Combate.reg(Dados.tabelas, rid)
	if r.is_empty():
		info.text = "Mar aberto (%d, %d)." % [t.x, t.y]
		return
	info.text = "%s (%s) — nível %d a %d · zona %s · %d, %d" % [r.name, r.get("continent", ""), int(r.get("levelMin", 1)), int(r.get("levelMax", 1)), r.get("zone", ""), t.x, t.y]

class VistaMapa extends Control:   # o desenho do mapa com arrastar e aproximar
	var J: JanelaMapa
	var tex: Texture2D
	var esc := 0.25             # pixels da tela por tile
	var centro := Vector2.ZERO  # tile no meio
	var _arr := false
	var _ini := Vector2.ZERO
	var _moveu := false
	var WT := 4608.0
	var HT := 4096.0
	func _init(j: JanelaMapa) -> void:
		J = j
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		var cam := "res://assets/world/world_detail.png"
		tex = load(cam) if ResourceLoader.exists(cam) else null
		var w: Dictionary = Dados.obter("world")
		WT = float(w.get("widthTiles", 4608))
		HT = float(w.get("heightTiles", 4096))
		for par in [["Fotos", CanvasItem.TEXTURE_FILTER_LINEAR, _desenhar_fotos], ["Marcas", CanvasItem.TEXTURE_FILTER_NEAREST, _marcas]]:
			var c := Control.new()   # 2 camadas por cima do desenho do mundo: as fotos (suaves, como no HTML) e as marcas
			c.name = par[0]
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.texture_filter = par[1]
			c.set_anchors_preset(Control.PRESET_FULL_RECT)
			c.draw.connect(par[2].bind(c))
			add_child(c)
	# o zoom como o HTML conta (1 = o mundo inteiro na largura do mapa): o detalhe aparece a partir de mapaMundo.detalhe.aPartirDoZoom
	func zoom_html() -> float:
		return esc * WT / maxf(1.0, size.x)
	func _detalhe() -> Dictionary:
		var DT: Dictionary = Dados.obter("game").get("mapaMundo", {}).get("detalhe", {})
		if DT.get("ativo", true) == false or zoom_html() < float(DT.get("aPartirDoZoom", 6)):
			return {}
		return DT
	func _desenhar_fotos(c: Control) -> void:   # dono 31/10: o pedaço com foto aparece como no jogo
		var DT := _detalhe()
		if DT.is_empty() or J.jogo.mundo == null:
			return
		var al := minf(1.0, (zoom_html() - float(DT.get("aPartirDoZoom", 6))) / 2.0 + 0.5)
		var vis := Rect2(Vector2.ZERO, size)
		for f in J.jogo.mundo.fotos.values():
			var r := Rect2(tile_tela(Vector2(f.x0, f.y0)), Vector2(f.n, f.n) * esc + Vector2(0.5, 0.5))
			if f.tex != null and vis.intersects(r):
				c.draw_texture_rect(f.tex, r, false, Color(1, 1, 1, minf(1.0, al * 1.6)))
	func _marcas(c: Control) -> void:
		_desenhar_marcas(c)
		_desenhar_por_cima(c)
	func _desenhar_marcas(c: Control) -> void:
		var DT := _detalhe()
		if DT.is_empty() or J.jogo.mundo == null:
			return
		var COR := {"arvore": Color("#1d4a1f"), "arvoreColeta": Color("#3f8f3a"), "casa": Color("#8a3b22"), "pedra": Color("#8a8f99"), "minerio": Color("#c9a35c"), "erva": Color("#9cf27a")}
		for k in DT.get("cores", {}):
			COR[k] = Color.html(str(DT.cores[k]))
		var vis := Rect2(Vector2.ZERO, size).grow(8)
		var ppt := esc
		var r := maxf(1.5, ppt * float(DT.get("raioArvore", 0.9)))
		var ESC := Color("#2a160b")
		for f in J.jogo.mundo.fotos.values():   # sem foto (ou pontosNaFoto): o desenho de cores de cada coisa
			if f.tex != null and not DT.get("pontosNaFoto", false):
				continue
			for pt in f.pts:
				var q := tile_tela(Vector2(pt[0], pt[1]))
				if not vis.has_point(q):
					continue
				var tp: String = pt[2]
				if tp == "arvore" or tp == "arvoreColeta":
					c.draw_circle(q - Vector2(0, r * 0.6), r, COR[tp])
					if ppt >= 4:
						c.draw_circle(q - Vector2(r * 0.3, r * 0.9), r * 0.45, Color(1, 1, 1, 0.18))
				elif tp == "casa":
					var s2 := maxf(4, ppt * 3)
					var rc := Rect2(q - Vector2(s2 / 2, s2), Vector2(s2, s2))
					c.draw_rect(rc, COR.casa)
					c.draw_rect(Rect2(rc.position, Vector2(s2, s2 * 0.4)), Color("#4a1d10"))
					c.draw_rect(rc, ESC, false, 1.0)
				else:
					var s3 := maxf(2.5, ppt * (0.8 if tp == "pedra" else 1.0))
					var pol := PackedVector2Array([q + Vector2(0, -s3), q + Vector2(s3, 0), q + Vector2(0, s3), q + Vector2(-s3, 0)])
					c.draw_colored_polygon(pol, COR[tp])
					if tp != "pedra":
						c.draw_polyline(pol + PackedVector2Array([pol[0]]), ESC, 1.0)
		for o in J.jogo.mundo.npcs:   # os NPCs carregados (amarelo)
			if is_instance_valid(o):
				var q := tile_tela(o.position / 32.0)
				c.draw_circle(q, 4, ESC)
				c.draw_circle(q, 3, Color("#ffd24a"))
		var fn := Nome.fonte(true)
		if J.jogo.monstros:   # os monstros carregados: vermelho, elite laranja, chefe roxo, bicho amarelo (com o nome bem de perto)
			for m in J.jogo.monstros.mobs.values():
				if m.get("dead") or not is_instance_valid(m.get("no")):
					continue
				var q := tile_tela(m.no.position / 32.0)
				if not vis.has_point(q):
					continue
				var tt: Dictionary = m.get("t", {}) if m.get("t") is Dictionary else {}
				var chefe: bool = tt.get("category") == "boss" or bool(m.get("chefe", false))
				var rr := 6.0 if chefe else (5.0 if m.get("elite") else 3.5)
				c.draw_circle(q, rr + 1.5, ESC)
				c.draw_circle(q, rr, Color("#c04cff") if chefe else (Color("#f2c94c") if tt.get("passive") else (Color("#ff8a3b") if m.get("elite") else Color("#ff3b30"))))
				if ppt >= float(DT.get("nomeMonstroPpt", 7)) and tt.get("name"):
					var t2 := "%s%s" % [tt.name, (" %d" % int(tt.level)) if tt.get("level") else ""]
					var sz := fn.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
					var pt2 := q - Vector2(sz.x / 2, rr + 3)
					c.draw_string_outline(fn, pt2, t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, ESC)
					c.draw_string(fn, pt2, t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#ff7a70"))
		if DT.get("legenda", true) != false:
			var L := [[Color.html(str(Dados.obter("game").get("mapaMundo", {}).get("corJogador", "#e8442b"))), "Você"], [Color("#ff3b30"), "Monstro"], [COR.arvore, "Árvore"], [COR.arvoreColeta, "Madeira"], [COR.casa, "Casa"], [COR.minerio, "Minério"], [COR.erva, "Erva"], [Color("#ffd24a"), "NPC"]]
			var lx := 10.0
			for par in L:
				c.draw_circle(Vector2(lx + 5, 12), 6, ESC)
				c.draw_circle(Vector2(lx + 5, 12), 4.5, par[0])
				c.draw_string_outline(fn, Vector2(lx + 14, 16), par[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, ESC)
				c.draw_string(fn, Vector2(lx + 14, 16), par[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#fff4c9"))
				lx += 22 + fn.get_string_size(par[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	func centrar(p: Vector2) -> void:
		centro = p / 32.0
		esc = maxf(esc, minf(size.x / WT, size.y / HT) * 4)
		queue_redraw()
	func zoom_em(f: float, onde: Vector2) -> void:
		var t := tela_tile(onde)
		esc = clampf(esc * f, minf(size.x / WT, size.y / HT) * 0.9, 4.0)
		centro += t - tela_tile(onde)
		queue_redraw()
	func tile_tela(t: Vector2) -> Vector2:
		return size / 2 + (t - centro) * esc
	func tela_tile(p: Vector2) -> Vector2:
		return centro + (p - size / 2) / esc
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
				zoom_em(1.2, e.position)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
				zoom_em(1 / 1.2, e.position)
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					_arr = true
					_moveu = false
					_ini = e.position
				else:
					_arr = false
					if not _moveu:
						J.mostrar_regiao(tela_tile(e.position).floor())
			accept_event()
		elif e is InputEventMouseMotion and _arr:
			if e.position.distance_to(_ini) > 4:
				_moveu = true
			centro -= e.relative / esc
			queue_redraw()
			accept_event()
		elif e is InputEventMagnifyGesture:
			zoom_em(e.factor, e.position)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color8(0x0c, 0x1a, 0x2c))
		if tex:
			draw_texture_rect(tex, Rect2(tile_tela(Vector2.ZERO), Vector2(WT, HT) * esc), false)
		for c in get_children():
			c.queue_redraw()
	func _desenhar_por_cima(c: Control) -> void:   # nomes, vilas, masmorras, o que foi procurado e você (por cima das fotos)
		var f := Nome.fonte(true)
		var D: Dictionary = Dados.tabelas
		if esc >= 0.18:   # nomes das regiões
			for rid in D.get("world", {}).get("regions", {}):
				var w: Dictionary = D.world.regions[rid]
				var p := tile_tela(Vector2(float(w.tileX) + float(w.widthTiles) / 2, float(w.tileY) + float(w.heightTiles) / 2))
				if Rect2(Vector2.ZERO, size).has_point(p):
					var t := str(w.get("name", rid))
					var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
					c.draw_string_outline(f, p - Vector2(sz.x / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0, 0, 0, 0.8))
					c.draw_string(f, p - Vector2(sz.x / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.85))
		for v in J.jogo.mundo.mapa.vilas():   # vilas e capitais
			var p := tile_tela(Vector2(float(v.x), float(v.y)))
			c.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color("#ffd27a") if v.get("capital") else Color("#e8dcc0"))
			c.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color(0, 0, 0), false, 1.5)
		for k in J.jogo.masm.entradas:   # entradas das masmorras abertas agora
			var e: Dictionary = J.jogo.masm.entradas[k]
			var p := tile_tela(Vector2(float(e.x), float(e.y)) / 32.0)
			c.draw_circle(p, 7, Color("#b84aff"))
			c.draw_string_outline(f, p + Vector2(9, 4), str(MasmorrasCliente.M().masmorras[k].nome), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
			c.draw_string(f, p + Vector2(9, 4), str(MasmorrasCliente.M().masmorras[k].nome), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e6c2ff"))
		var raio := maxf(6, 10 * esc * 4)
		for a in J.achados():   # o que foi procurado
			var p := tile_tela(a[0])
			c.draw_circle(p, raio, Color(1, 0.85, 0.3, 0.25))
			c.draw_arc(p, raio, 0, TAU, 32, Color("#ffd24a"), 2.0, true)
		if J.jogo.masm.dentro == null:   # você
			var pp := tile_tela(J.jogo.heroi.pos() / 32.0)
			c.draw_circle(pp, 6, Color.WHITE)   # você: corJogador com a borda branca (como o HTML)
			c.draw_circle(pp, 4, Color.html(str(Dados.obter("game").get("mapaMundo", {}).get("corJogador", "#e8442b"))))
