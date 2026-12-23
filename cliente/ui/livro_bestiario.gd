extends Janela
class_name LivroBestiario
# BESTIÁRIO EM LIVRO — porte de src/ui/hudBestiario.js do HTML (dono 22/10: "quero que fique igualzinho, veja pixel a pixel onde está cada
# objeto dentro desse livro"; "abre direto o livro, sem a janela de fundo"). As telas do exemplo (fundo + frente, 302 × 207 px) são montadas
# no tamanho real e ampliadas inteiras; o que muda (ícones, nomes, barra do escolhido, marcador, monstro, números) vai nas MESMAS posições
# do exemplo (POS, medidas no Bestiary.tmx). O texto é desenhado já no tamanho da tela (nítido).
#   • COMPÊNDIO: 24 ícones por vez (3 × 4 em cada página), setas vermelhas viram a página, "REGISTRO ▸".
#   • REGISTRO: lista de 7 nomes (barra vinho = o escolhido; o marcador mostra a página da lista), "◂ COMPÊNDIO"; à direita a placa com o
#     nome, o monstro e as 4 linhas (vida, defesa, ataque, nível) — a seta da direita vira para DROPS (chance de verdade, simulando o saque
#     do servidor) e MARCOS. Quem conta os abates e paga os marcos é o servidor (bestiario:ver).

const W := 302.0
const H := 207.0
const POS := {
	"slotX": [53, 84, 115, 167, 198, 229], "slotY": [48, 79, 110, 141], "slot": 28, "ico": 22,
	"setaE": [40, 99, 14, 20], "setaD": [256, 99, 14, 20],
	"tituloC": [52, 30, 94, 12], "botaoReg": [204, 34, 58, 13],
	"tituloR": [60, 30, 78, 12], "placa": [174, 30, 88, 22],
	"lista": {"x": 58, "y": 53, "w": 82, "h": 12, "passo": 15, "n": 7}, "slider": {"x": 50, "y": 55, "fim": 143},
	"botaoComp": [46, 160, 74, 13], "listaSetas": [124, 160],
	"monstro": {"cx": 184, "base": 119, "w": 60, "h": 62}, "info": [221, 68, 44, 50],
	"linhas": [121, 135, 148, 161], "barra": [197, 62, 11],
	"dir": {"x": 171, "y": 70, "passo": 14, "w": 82, "h": 12},
}
const ICONES := ["GOLEM", "GNOLL", "BEHOLDER", "ESQUELETO", "LAGARTO", "ZUMBI", "DIABRETE", "RATO", "GOBLIN", "VAMPIRO", "COGUMELO", "ORC", "FANTASMA", "DEMONIO", "PLANTA", "LICH", "ENT"]
const MONSTROS := ["BEHOLDER", "LAGARTO", "DEMONIO", "DIABRETE", "GNOLL", "ESQUELETO", "VAMPIRO", "COGUMELO", "ORC", "FANTASMA", "GOBLIN", "ZUMBI", "RATO", "GOLEM"]
const CLARO := Color("#fff3d6")

var jogo: Jogo
var modo := "compendio"
var lado := "ficha"
var sel := ""
var pag_c := 0
var pag_l := -1
var lista: Array = []
var _k := 3.0
var _o := Vector2.ZERO
var _alvos: Array = []         # [Rect2 na tela, Callable]
var _anim = null               # { folha, n, cols, q, t, fim }
var _tela: Control
static var _drops := {}
static var _tex := {}

func _init(j: Jogo) -> void:
	super("Bestiário")
	jogo = j

func _ready() -> void:   # sem a janela de fundo: só o livro (dono 22/10)
	Som.tocar("ui_open")
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	corpo = VBoxContainer.new()   # (a Janela espera um corpo; o livro desenha por cima)
	_tela = Control.new()
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	add_child(_tela)
	lista = _lista(Dados.tabelas)
	for e in lista:
		if sel == "" and kills(e.nome) > 0:
			sel = e.nome
	if sel == "" and lista.size():
		sel = lista[0].nome
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	_animar("LIVRO_ABRIR", 12, 4, Callable())

func _ajustar() -> void:
	var tela := get_viewport_rect().size
	var k0 := minf(tela.x * 0.96 / W, tela.y * 0.94 / H)
	_k = floorf(k0) if k0 >= 2 else k0   # inteiro quando dá: pixel limpo
	position = Vector2.ZERO
	size = tela
	_tela.size = tela
	_o = ((tela - Vector2(W, H) * _k) / 2).round()
	_tela.queue_redraw()

func atualizar() -> void:
	_tela.queue_redraw()

func kills(nome: String) -> int:
	return int(jogo.missoes.stats.get("best:" + nome, 0)) if jogo and jogo.missoes else 0

static func _lista(D: Dictionary) -> Array:   # cada monstro uma vez (o menor nível em que aparece), na ordem de nível
	var por := {}
	for r in D.get("regions", {}).get("regions", []):
		for m in r.get("monsters", []):
			if not m is Dictionary or not m.get("name") or m.get("boss"):
				continue
			var e: Dictionary = por.get(m.name, {"nome": m.name, "familia": m.get("familia"), "elite": m.get("category") == "elite", "niveis": [], "ref": null})
			e.niveis.append(int(m.get("level", 1)))
			if e.ref == null or int(m.get("level", 1)) < int(e.ref.m.get("level", 1)):
				e.ref = {"rid": r.id, "m": m}
			por[m.name] = e
	var out: Array = por.values()
	out.sort_custom(func(a, b):
		var la: int = a.niveis.min()
		var lb: int = b.niveis.min()
		if la != lb:
			return la < lb
		if a.elite != b.elite:
			return not a.elite
		return str(a.nome) < str(b.nome))
	return out

static func _t(caminho: String) -> Texture2D:
	if not _tex.has(caminho):
		_tex[caminho] = load("res://" + caminho) if ResourceLoader.exists("res://" + caminho) else null
	return _tex[caminho]

static func UI(k: String) -> Texture2D:
	return _t("assets/ui/bestiario/UI_BES_%s_v01.png" % k)

func _r(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(_o + Vector2(x, y) * _k, Vector2(w, h) * _k)

func _img(tex: Texture2D, x: float, y: float, cor := Color.WHITE) -> void:
	if tex:
		_tela.draw_texture_rect(tex, _r(x, y, tex.get_width(), tex.get_height()), false, cor)

func _txt(t: String, r: Array, px: float, cor := CLARO, centro := true, sombra := Color(0, 0, 0, 0), dir := false) -> void:
	var f := Tema.fonte_titulo()
	var tam := maxi(6, roundi(px * _k))
	var R := _r(r[0], r[1], r[2], r[3])
	var al := HORIZONTAL_ALIGNMENT_CENTER if centro else (HORIZONTAL_ALIGNMENT_RIGHT if dir else HORIZONTAL_ALIGNMENT_LEFT)
	var y := R.position.y + R.size.y / 2 + tam * 0.36
	if sombra.a > 0:
		_tela.draw_string(f, Vector2(R.position.x, y + _k), t, al, R.size.x, tam, sombra)
	_tela.draw_string(f, Vector2(R.position.x, y), t, al, R.size.x, tam, cor)

func _alvo(r: Array, f: Callable) -> void:
	_alvos.append([_r(r[0], r[1], r[2], r[3]), f])

# ---------------------------------------------------------------- desenho
func _desenhar() -> void:
	_alvos.clear()
	_tela.draw_rect(Rect2(Vector2.ZERO, _tela.size), Color(0, 0, 0, 0.45))
	if _anim != null:   # a animação do pacote por cima (quadros de 272 px; o livro aberto fica em 13,84 de cada quadro = 32,16 da tela)
		var tex := UI(_anim.folha)
		if tex:
			var q: int = _anim.q
			var src := Rect2((q % int(_anim.cols)) * 272, (q / int(_anim.cols)) * 272, 272, 272)
			_tela.draw_texture_rect_region(tex, _r(19, -68, 272, 272), src)
		if _anim.folha == "LIVRO_ABRIR":
			return
	var reg := modo == "registro"
	var tela := ("REG" if lado == "ficha" else "REG2") if reg else "COMP"
	_img(UI("FUNDO_" + tela), 0, 0)
	if reg:
		_registro()
	else:
		_compendio()
	_img(UI("FRENTE_" + ("REG" if reg else "COMP")), 0, 0)
	_textos(reg)
	_txt("✕", [272, 12, 14, 12], 9)
	_alvo([272, 12, 14, 12], fechar)

func _icone(e: Dictionary, x: float, y: float, on: bool) -> void:
	var tex: Texture2D = _t("assets/ui/bestiario/icones/UI_BES_ICO_%s_v01.png" % e.familia) if e.familia in ICONES else null
	var R := _r(x, y, POS.ico, POS.ico)
	if tex:
		_tela.draw_texture_rect(tex, R, false, Color.WHITE if on else Color(0.2, 0.2, 0.22))
	else:   # quem não tem arte no pacote: o 1º quadro do monstro do jogo
		_tela.draw_rect(R, Color8(0x8b, 0x8d, 0x97) if on else Color8(0x2a, 0x2b, 0x30))
		_retrato(e, R.grow(-_k), on)

func _retrato(e: Dictionary, R: Rect2, on: bool) -> void:
	var d := MonstrosCliente.desenho(str(e.nome), int(e.ref.m.get("level", 1)), e.ref.rid)
	var C := Boneco.dados(str(d.get("id", "")))
	var A = C.get("anims", {}).get("idle") if C.get("anims", {}).get("idle") else (C.get("anims", {}).values()[0] if C.get("anims", {}).size() else null)
	var tex: Texture2D = _t(str(A.image)) if A is Dictionary else null
	if tex == null:
		return
	var n := maxi(1, int(A.get("frames", 1)))
	var lin := str(C.get("dirOrder", "DULR")).length()
	var fw := tex.get_width() / float(n)
	var fh := tex.get_height() / float(lin)
	var s := minf(R.size.x / fw, R.size.y / fh)
	var dst := Rect2(R.position + Vector2((R.size.x - fw * s) / 2, R.size.y - fh * s), Vector2(fw, fh) * s)
	_tela.draw_texture_rect_region(tex, dst, Rect2(0, 0, fw, fh), Color.WHITE if on else Color(0, 0, 0, 0.35))

func _compendio() -> void:
	var por := 24
	var mx := maxi(0, ceili(lista.size() / float(por)) - 1)
	pag_c = clampi(pag_c, 0, mx)
	for i in por:
		var idx := pag_c * por + i
		if idx >= lista.size():
			break
		var e: Dictionary = lista[idx]
		var c := i % 12
		var x: float = POS.slotX[(i / 12) * 3 + c % 3]
		var y: float = POS.slotY[c / 3]
		var on := kills(e.nome) > 0
		_icone(e, x + 3, y + 3, on)
		if e.nome == sel:
			_tela.draw_rect(_r(x + 3, y + 3, POS.ico, POS.ico), CLARO, false, maxf(1, _k * 0.6))
		var nm: String = e.nome
		_alvo([x + 3, y + 3, POS.ico, POS.ico], func(): _escolher(nm))
	if pag_c > 0:
		_alvo(POS.setaE, func():
			pag_c -= 1
			_virar("E"))
	if pag_c < mx:
		_alvo(POS.setaD, func():
			pag_c += 1
			_virar("D"))

func _registro() -> void:
	var L: Dictionary = POS.lista
	var i_sel := maxi(0, lista.map(func(e): return e.nome).find(sel))
	var max_l := maxi(0, ceili(lista.size() / float(L.n)) - 1)
	if pag_l < 0:
		pag_l = i_sel / int(L.n)
	pag_l = clampi(pag_l, 0, max_l)
	var y_s := roundf(POS.slider.y + ((POS.slider.fim - POS.slider.y) * pag_l / float(max_l) if max_l else 0.0))
	_img(UI("SLIDER"), POS.slider.x, y_s)
	_img(UI("SETA_D"), 260, 103)
	_img(UI("SETA_E"), POS.listaSetas[0] + 1, 160, Color(1, 1, 1, 1.0 if pag_l > 0 else 0.3))
	_img(UI("SETA_D"), POS.listaSetas[0] + 12, 160, Color(1, 1, 1, 1.0 if pag_l < max_l else 0.3))
	var ini := pag_l * int(L.n)
	for j in L.n:
		if ini + j >= lista.size():
			break
		if lista[ini + j].nome == sel:
			_img(UI("SEL"), L.x, L.y + j * L.passo)
	var e: Dictionary = lista[i_sel] if lista.size() else {}
	if e.is_empty():
		return
	var on := kills(e.nome) > 0
	if lado == "ficha":
		var M: Dictionary = POS.monstro
		var R := _r(M.cx - M.w / 2.0, M.base - M.h, M.w, M.h)
		var tex: Texture2D = _t("assets/ui/bestiario/monstros/UI_BES_MON_%s_v01.png" % e.familia) if e.familia in MONSTROS else (_t(str(Dados.obter("game").get("bestiario", {}).get("retratos", {}).get(e.familia, ""))) if Dados.obter("game").get("bestiario", {}).get("retratos", {}).get(e.familia) else null)
		if tex:
			var s := minf(R.size.x / tex.get_width(), R.size.y / tex.get_height())
			_tela.draw_texture_rect(tex, Rect2(R.position + Vector2((R.size.x - tex.get_width() * s) / 2, R.size.y - tex.get_height() * s), tex.get_size() * s), false, Color.WHITE if on else Color(0, 0, 0, 0.35))
		else:
			_retrato(e, R, on)
	else:
		var Dd: Dictionary = POS.dir
		var k := kills(e.nome)
		var Ms := Bestiario.marcos(Dados.tabelas)
		for j in 7:
			var ok: bool = lado == "marcos" and j < Ms.size() and k >= int(Ms[j].kills)
			if lado == "drops" or j < Ms.size():
				_img(UI("SEL" if ok else "BARRA"), Dd.x, Dd.y + j * Dd.passo)

func _textos(reg: bool) -> void:
	if not reg:
		_txt("COMPÊNDIO", POS.tituloC, 9, CLARO, true, Color("#7a2412"))
		_txt("REGISTRO ▸", POS.botaoReg, 6)
		_alvo(POS.botaoReg, func():
			modo = "registro"
			lado = "ficha"
			_virar("D"))
		return
	var L: Dictionary = POS.lista
	_txt("REGISTRO", POS.tituloR, 9, CLARO, true, Color("#7a2412"))
	var ini := pag_l * int(L.n)
	for j in L.n:
		if ini + j >= lista.size():
			break
		var x: Dictionary = lista[ini + j]
		var conhece := kills(x.nome) > 0
		var nm: String = x.nome
		_txt(nm.to_upper() if conhece else "???", [L.x + 2, L.y + j * L.passo, L.w - 4, L.h], 6, CLARO if conhece else Color("#ead8b6"), false, Color("#3a1420") if nm == sel else Color("#6b4a33"))
		_alvo([L.x, L.y + j * L.passo, L.w, L.h], func(): _escolher(nm))
	_txt("◂ COMPÊNDIO", POS.botaoComp, 6)
	_alvo(POS.botaoComp, func():
		modo = "compendio"
		lado = "ficha"
		_virar("E"))
	_alvo([POS.listaSetas[0] - 1, 158, 10, 16], func():
		pag_l = maxi(0, pag_l - 1)
		_tela.queue_redraw())
	_alvo([POS.listaSetas[0] + 10, 158, 10, 16], func():
		pag_l += 1
		_tela.queue_redraw())
	var e: Dictionary = {}
	for x in lista:
		if x.nome == sel:
			e = x
	if e.is_empty():
		return
	var k := kills(e.nome)
	var on := k > 0
	var nome_p: String = e.nome.to_upper() if on else "???"
	_txt(nome_p, POS.placa, 8 if nome_p.length() <= 14 else 7, CLARO, true, Color("#2a0c14"))
	_alvo(POS.setaD, func():
		lado = {"ficha": "drops", "drops": "marcos", "marcos": "ficha"}.get(lado, "ficha")
		_virar("D"))
	var D := Dados.tabelas
	if lado == "ficha":
		var st = Combate.efetivo(D, e.ref.m) if on else null
		var nv := [e.niveis.min(), e.niveis.max()]
		var lin := [["VIDA", str(int(st.hp)) if on else "?"], ["DEFESA", str(int(st.get("def", 0))) if on else "?"], ["ATAQUE", str(int(st.get("atq", 0))) if on else "?"],
			["NÍVEL", (str(nv[0]) if nv[0] == nv[1] else "%d-%d" % nv) if on else "?"]]
		for j in 4:
			var r := [POS.barra[0] + 3, POS.linhas[j], POS.barra[1] - 6, POS.barra[2]]
			_txt(lin[j][0], [r[0] - 30, r[1], 36, r[3]], 5.5, CLARO, false, Color("#8a6a4a"))
			_txt(lin[j][1], [r[0] - 30, r[1], 36 + r[2], r[3]], 5.5, CLARO, false, Color("#8a6a4a"), true)
		var I: Array = POS.info
		if on:
			var prox = null
			for m in Bestiario.marcos(D):
				if prox == null and k < int(m.kills):
					prox = m
			var bn := Bestiario.bonus(D, k)
			var ls := ["ABATES", str(k), ("PRÓX. %d" % int(prox.kills)) if prox else "COMPLETO!"]
			if float(bn.get("dano", 0)) > 0:
				ls.append("+%d%% DANO" % roundi(float(bn.dano) * 100))
			if float(bn.get("drop", 0)) > 0:
				ls.append("+%d%% DROP" % roundi(float(bn.drop) * 100))
			if e.elite:
				ls.append("ELITE")
			for j in ls.size():
				_txt(ls[j], [I[0], I[1] + j * 7, I[2], 7], 7 if j == 1 else 5, Color("#6b2a35") if j == 1 else (Color("#2f6b2a") if "%" in str(ls[j]) else Color("#6b3a2a")), false)
		else:
			for j in 3:
				_txt(["DERROTE 1", "PARA", "ATIVAR"][j], [I[0], I[1] + j * 7, I[2], 7], 5, Color("#6b3a2a"), false)
	elif lado == "drops":
		var Dd: Dictionary = POS.dir
		_txt("DROPS", [Dd.x, 57, Dd.w, 9], 6, Color("#6b2a35"))
		var L2: Array = _lista_drops(e) if on else []
		var II: Dictionary = D.items.items
		L2 = L2.filter(func(x): return II.has(x.id))
		for j in 7:
			var y: float = Dd.y + j * Dd.passo
			if j < L2.size():
				var it: Dictionary = II[L2[j].id]
				var ic := ItensUI.icone(str(it.get("icon", "")))
				if ic:
					_tela.draw_texture_rect(ic, _r(Dd.x + 3, y + 1.5, 9, 9), false)
				_txt(str(it.name).to_upper(), [Dd.x + 14, y, Dd.w - 36, Dd.h], 5, CLARO, false, Color("#6b4a33"))
				_txt(_pct(float(L2[j].chance)), [Dd.x, y, Dd.w - 3, Dd.h], 5, CLARO, false, Color("#6b4a33"), true)
			elif j == 0:
				_txt("NADA" if on else "DERROTE 1 PARA VER", [Dd.x + 3, y, Dd.w - 6, Dd.h], 5, CLARO, false, Color("#6b4a33"))
	else:
		var Dd2: Dictionary = POS.dir
		_txt("MARCOS · %d" % k, [Dd2.x, 57, Dd2.w, 9], 6, Color("#6b2a35"))
		var Ms := Bestiario.marcos(D)
		for j in mini(7, Ms.size()):
			var y2: float = Dd2.y + j * Dd2.passo
			_txt(str(int(Ms[j].kills)), [Dd2.x, y2, 22, Dd2.h], 5, CLARO, false, Color("#6b4a33"), true)
			_txt(str(Ms[j].get("curto", Ms[j].get("texto", ""))).replace("{monstro}", e.nome).to_upper(), [Dd2.x + 25, y2, Dd2.w - 28, Dd2.h], 5, CLARO, false, Color("#6b4a33"))
			var tit = Bestiario.titulo(Ms[j], e.nome) if k >= int(Ms[j].kills) else null
			if tit != null:   # marco alcançado com título: tocar usa (ou tira) o título
				var tt: String = tit
				_alvo([Dd2.x, y2, Dd2.w, Dd2.h], func(): jogo.usar_titulo(tt))

static func _pct(c: float) -> String:
	if c >= 0.995:
		return "100%"
	if c >= 0.1:
		return "%d%%" % roundi(c * 100)
	if c >= 0.01:
		return ("%.1f%%" % (c * 100)).replace(".", ",")
	if c >= 0.001:
		return ("%.2f%%" % (c * 100)).replace(".", ",")
	return "RARO"

func _lista_drops(e: Dictionary) -> Array:   # simula o saque do servidor (Combate.saque) e conta a chance por abate de cada item
	if _drops.has(e.nome):
		return _drops[e.nome]
	var D := Dados.tabelas
	var mob := Combate.tipo(D, {"r": e.ref.rid, "n": e.nome})
	var out := []
	if not mob.is_empty():
		var n := 800
		var cont := {}
		for i in n:
			var vistos := {}
			for it in Combate.saque(D, mob, {}).get("itens", []):
				if not vistos.has(it.id):
					vistos[it.id] = true
					cont[it.id] = int(cont.get(it.id, 0)) + 1
		for id in cont:
			out.append({"id": id, "chance": float(cont[id]) / n})
		out.sort_custom(func(a, b): return a.chance > b.chance)
	_drops[e.nome] = out
	return out

# ---------------------------------------------------------------- toque e animações
func _escolher(nm: String) -> void:
	sel = nm
	pag_l = lista.map(func(e): return e.nome).find(nm) / int(POS.lista.n)
	if modo == "compendio":
		modo = "registro"
		lado = "ficha"
		_virar("D")
	else:
		_tela.queue_redraw()

func _virar(l: String) -> void:
	Som.tocar("ui_click")
	_animar("VIRAR_" + l, 15, 4, Callable())

func _animar(folha: String, n: int, cols: int, fim: Callable) -> void:
	if UI(folha) == null:
		_tela.queue_redraw()
		return
	_anim = {"folha": folha, "n": n, "cols": cols, "q": 0, "t": 0.0, "ms": 45.0 if folha == "LIVRO_ABRIR" else 34.0, "fim": fim}
	_tela.queue_redraw()

func _process(d: float) -> void:
	if _anim == null:
		return
	_anim.t += d * 1000
	if _anim.t >= _anim.ms:
		_anim.t = 0.0
		_anim.q += 1
		if _anim.q >= _anim.n:
			_anim = null
		_tela.queue_redraw()

func _gui_input(e: InputEvent) -> void:
	var p := Vector2.INF
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		p = e.position
	elif e is InputEventScreenTouch and e.pressed:
		p = e.position
	if p == Vector2.INF or _anim != null:
		return
	for a in _alvos:
		if a[0].has_point(p):
			a[1].call()
			_tela.queue_redraw()
			accept_event()
			return
	if not Rect2(_o, Vector2(W, H) * _k).has_point(p):   # tocou fora do livro: fecha
		fechar()
