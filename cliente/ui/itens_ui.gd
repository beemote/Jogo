extends RefCounted
class_name ItensUI
# PEDAÇOS DE TELA DOS ITENS (como no HTML, src/ui/hud.js): o quadradinho do item com a moldura da RARIDADE (cinza Comum, verde Incomum,
# azul Raro, roxo Épico, dourado Heroico) e a quantidade; o CARTÃO do item (nome na cor da raridade, nível, classe, lugar, status
# principal, atributos sorteados, gemas, descrição, valor de venda) com os botões de ação.

const RAR_BORDA := {"Comum": Color8(0x96, 0x96, 0x96), "Incomum": Color8(0x46, 0xbe, 0x50), "Raro": Color8(0x3c, 0x82, 0xeb), "Épico": Color8(0xa5, 0x50, 0xe1), "Heroico": Color8(0xf0, 0xc3, 0x32)}
const RAR_NOME := {"Comum": Color8(0xe8, 0xec, 0xf6), "Incomum": Color8(0x5f, 0xd3, 0x6a), "Raro": Color8(0x4a, 0xa3, 0xff), "Épico": Color8(0xc8, 0x90, 0xff), "Heroico": Color8(0xff, 0xb4, 0x3c)}
const ATR_CLASSE := {"frenesi": "Frenesi", "bloqueio": "Bloqueio", "cilada": "Cilada", "concentracao": "Concentração", "energiaCaos": "Energia do Caos", "instinto": "Instinto", "balanco": "Balanço", "ressonancia": "Ressonância"}
const STAT_NOME := {"atq": "Dano Físico", "mag": "Dano Mágico", "def": "Armadura", "mdef": "Resistência", "maxHp": "Vida", "maxMana": "Mana"}
static var _tex := {}

static func icone(caminho: String) -> Texture2D:
	if not _tex.has(caminho):
		_tex[caminho] = load("res://" + caminho) if caminho != "" and ResourceLoader.exists("res://" + caminho) else null
	return _tex[caminho]

static func raridade(def: Dictionary, meta) -> String:
	return str(meta.get("rarity")) if meta is Dictionary and meta.get("rarity") else str(def.get("rarity", "Comum"))

static func nome(def: Dictionary, meta) -> String:
	var r := raridade(def, meta)
	return str(def.get("name", "?")) + (" (%s)" % r if meta is Dictionary and meta.get("rarity") and r != "Comum" else "")

# o quadradinho (um Button) com o ícone, a moldura e a quantidade
static func slot(def: Dictionary, s, lado: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(lado, lado)
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	var meta = s.get("meta") if s is Dictionary else null
	var qtd := int(s.get("qty", 1)) if s is Dictionary else 0
	var tex := icone(str(meta.get("box")) if meta is Dictionary and meta.get("box") else str(def.get("icon", ""))) if not def.is_empty() else null
	var borda: Color = RAR_BORDA.get(raridade(def, meta), RAR_BORDA.Comum) if not def.is_empty() else Tema.LINHA
	var item: bool = not def.is_empty() and def.get("use") != "equip"   # HTML 8.437: o que não se equipa usa o fundo escuro quente de item (rar-item)
	if item:
		borda = Color("#cbb89d")
	b.draw.connect(func():
		var r := Rect2(Vector2.ZERO, b.size)
		if not def.is_empty():   # cantos arredondados (HTML 8.438)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#261f1d") if item else Tema.CASA.lerp(borda, 0.18)
			sb.border_color = borda
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(7)
			b.draw_style_box(sb, r)
		else:
			b.draw_rect(r, Tema.CASA)
		if not def.is_empty():
			if tex:
				b.draw_texture_rect(tex, r.grow(-5), false)
			if qtd > 1:
				var f := Nome.fonte(true)
				var t := str(qtd)
				var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
				b.draw_string_outline(f, Vector2(b.size.x - sz.x - 3, b.size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Tema.BORDA)
				b.draw_string(f, Vector2(b.size.x - sz.x - 3, b.size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		if def.is_empty():
			b.draw_rect(r, Tema.LINHA, false, 2.0))
	return b

static func linhas_status(def: Dictionary, meta) -> Array:
	var out := []
	for k in def.get("stats", {}):
		out.append(["+%s %s" % [def.stats[k], STAT_NOME.get(k, k)], Tema.TEXTO])
	var A: Dictionary = Dados.obter("game").get("atributos", {})
	if meta is Dictionary:
		for l in meta.get("attrs", []):
			var nm: String = str(A.get(l.k, {}).get("nome", ATR_CLASSE.get(l.k, l.k))) if l.k != "classe" else str(ATR_CLASSE.get(l.get("c", ""), l.get("c", "")))
			out.append(["+%s%% %s" % [str(snappedf(Regras.attr_linha_v(Dados.tabelas, l, def) * 100, 0.1)), nm], Tema.OURO if l.get("conj") else Color8(0x9f, 0xd6, 0xff)])
		for g in meta.get("gemas", []):
			if g:
				out.append(["◆ " + str(Regras.item(Dados.tabelas, g).get("name", g)), Color8(0xc8, 0x90, 0xff)])
	return out

# cartão do item com os botões (acoes = [[texto, Callable], …]); fecha ao tocar fora
static func cartao(pai: Node, id, meta, acoes := []) -> PanelContainer:
	var def := Regras.item(Dados.tabelas, id)
	var p := PanelContainer.new()
	p.theme = Tema.tema()
	p.custom_minimum_size.x = 380
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(slot(def, {"id": id, "qty": 1, "meta": meta}, 64))
	var tv := VBoxContainer.new()
	topo.add_child(tv)
	var n := Label.new()
	n.text = str(def.get("name", id))
	n.add_theme_color_override("font_color", RAR_NOME.get(raridade(def, meta), Tema.TEXTO))
	n.add_theme_font_override("font", Nome.fonte(true))
	tv.add_child(n)
	var eq: bool = def.get("use") == "equip"
	var SL := {}
	for s in Dados.obter("game").get("equipmentSlots", []):
		SL[s.id] = s.name
	var sub := []
	if eq:
		sub.append(raridade(def, meta))
	if def.get("level"):
		sub.append("Nv %d" % int(def.level))
	if def.get("class"):
		sub.append(str(Classes.cls(Dados.tabelas, def.class).get("name", def.class)))
	elif def.get("conjuntoNome"):
		sub.append(str(def.conjuntoNome))
	if eq:
		sub.append(str(SL.get(def.get("slot", ""), def.get("slot", ""))))
	if sub.size():
		var s2 := Label.new()
		s2.text = " • ".join(sub)
		s2.theme_type_variation = "Apagado"
		tv.add_child(s2)
	for l in linhas_status(def, meta):
		var ll := Label.new()
		ll.text = l[0]
		ll.add_theme_color_override("font_color", l[1])
		v.add_child(ll)
	if def.get("desc"):
		var d := Label.new()
		d.text = str(def.desc)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 360
		d.add_theme_font_size_override("font_size", 19)
		d.theme_type_variation = "Apagado"
		v.add_child(d)
	var venda := roundi(float(def.get("sell", 0)) * float(Dados.obter("items").get("raridade", {}).get("venda", {}).get(raridade(def, meta), 1)))
	if venda > 0:
		var vl := Label.new()
		vl.text = "Vende por %d ouro" % venda
		vl.add_theme_color_override("font_color", Tema.OURO)
		vl.add_theme_font_size_override("font_size", 19)
		v.add_child(vl)
	if acoes.size():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		v.add_child(h)
		for a in acoes:
			var b := Button.new()
			b.text = a[0]
			b.custom_minimum_size.y = 48
			var f: Callable = a[1]
			b.pressed.connect(func():
				p.queue_free()
				f.call())
			h.add_child(b)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.pressed.connect(p.queue_free)
	v.add_child(fechar)
	pai.add_child(p)
	p.reset_size.call_deferred()
	(func():
		var tela := p.get_viewport_rect().size
		p.position = ((tela - p.size) / 2).round()).call_deferred()
	return p
