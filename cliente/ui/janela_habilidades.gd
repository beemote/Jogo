extends Janela
class_name JanelaHabilidades
# JANELA DE HABILIDADES (K) — winSkills / grLeft / grBar / skillDetail do HTML (src/ui/hud.js): os conjuntos I/II/III, as 3 bolinhas de
# passiva e a barra de 5 quadrados; as habilidades da classe (liberada colorida, presa com o nível); tocar = o que ela faz, em qual quadrado
# da barra fica e os CRISTAIS (verde 1, roxo 2, vermelho 3 Fragmentos do Caos — 2 opções por cor); aba Passiva; rodapé com os Fragmentos e
# o reset. Tudo pedido ao servidor (servidor/livro_servidor.gd); a resposta volta para a barra da HUD.

var jogo: Jogo
var livro := {}       # o que o servidor mandou (barra, barSet, passBar, talents, fragmentos, gastos)
var aba := "ativa"
var sel := ""         # habilidade escolhida (detalhe)
var sel_pas := ""
static var _icones := {}

func _init(j: Jogo) -> void:
	super("Habilidades")
	jogo = j

func _ready() -> void:
	super()
	_carregar()

func _carregar() -> void:
	var x := await Rede.pedir("hab:ver")
	if not x.has("erro"):
		livro = x
		atualizar()

static func icone(id: String) -> Texture2D:
	if not _icones.has(id):
		var c = Dados.obter("assets_catalog").get("props", {}).get(id)
		_icones[id] = load("res://" + str(c.image)) if c is Dictionary and ResourceLoader.exists("res://" + str(c.image)) else null
	return _icones[id]

func _ch() -> Dictionary:
	return {"classId": jogo.classe, "specId": jogo.spec if jogo.spec != "" else null, "level": int(jogo.hud.nivel)}

func _bt_icone(id_icone: String, texto: String, lado: float, f: Callable, ligado := false, apagado := false, nome := "") -> Button:
	var b := BotaoArrasta.new()
	b.custom_minimum_size = Vector2(lado, lado)
	b.focus_mode = Control.FOCUS_NONE
	b.icon = icone(id_icone) if id_icone != "" else null
	b.expand_icon = true
	b.text = "" if b.icon else texto
	b.tooltip_text = texto
	if ligado:
		b.theme_type_variation = "Principal"
	if apagado:
		b.modulate = Color(0.5, 0.5, 0.5)
	if nome != "":
		b.name = nome
	b.pressed.connect(f)
	return b

# ARRASTAR (HTML grArrastar, dono 31/10: "é só clicar em cima da skill, segurar e arrastar até o quadrado dela"): com o dedo ou o mouse,
# pelo arrastar e soltar do Godot — uma cópia do ícone acompanha; soltou no quadrado (ativa) ou na bolinha (passiva), equipa. Só tocar
# continua mostrando o que ela faz (o Godot cancela o toque quando o arrastar começa).
func _arrastavel(b: Button, tipo: String, id: String) -> void:
	_dnd(b, tipo, id, Callable())

func _alvo(b: Button, tipo: String, soltar: Callable, id_arrasta := "") -> void:
	_dnd(b, tipo, id_arrasta, soltar)

func _dnd(b: Button, tipo: String, id: String, soltar: Callable) -> void:
	b.set_meta("arr_tipo", tipo)
	b.set_meta("arr_id", id)
	if soltar.is_valid():
		b.set_meta("arr_soltar", soltar)
		b.mouse_exited.connect(func(): b.modulate = Color.WHITE)

class BotaoArrasta extends Button:   # o botão das habilidades: arrasta (o ícone vai junto) e/ou recebe (quadrado, bolinha)
	func _get_drag_data(_p: Vector2) -> Variant:
		var id := str(get_meta("arr_id", ""))
		if id == "":
			return null
		if get_viewport().gui_is_dragging():   # (o Godot já marcou o arrastar quando pede os dados)
			_previa()
		return {"hab_t": str(get_meta("arr_tipo", "")), "id": id}
	func _previa() -> void:
		var pv := Control.new()
		pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tr := TextureRect.new()
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture = icon
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = size
		tr.position = -size / 2
		tr.modulate.a = 0.85
		pv.add_child(tr)
		set_drag_preview(pv)
	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		var pode: bool = has_meta("arr_soltar") and d is Dictionary and d.get("hab_t") == get_meta("arr_tipo", "")
		modulate = Color(1.3, 1.3, 0.9) if pode else Color.WHITE   # o quadrado de destino acende (gr-alvo)
		return pode
	func _drop_data(_p: Vector2, d: Variant) -> void:
		modulate = Color.WHITE
		(get_meta("arr_soltar") as Callable).call(str(d.id))

func montar() -> void:
	if livro.is_empty():
		corpo.add_child(JanelasOficina._rotulo("Carregando…", null, true))
		return
	var ch := _ch()
	var sp := Hab.spec(Dados.tabelas, ch)
	var conj := int(livro.get("barSet", 0))
	var barra: Array = livro.get("barra", [[], [], []])
	# ---- esquerda (em cima no celular): conjuntos, passivas, barra
	var h := JanelasOficina._linha()
	corpo.add_child(h)
	h.add_child(JanelasOficina._rotulo("Conjunto:", null, true))
	for k in 3:
		var kk := k
		h.add_child(JanelasOficina._botao(["I", "II", "III"][k], func(): _pedir("hab:conjunto", {"conjunto": kk}), conj == k, "conjunto_%d" % k))
	h.add_child(JanelasOficina._rotulo("  Passivas:", null, true))
	var pb: Array = livro.get("passBar", [null, null, null])
	for i in 3:
		var p := _passiva(sp, pb[i]) if pb[i] else {}
		var ii := i
		var bp := _bt_icone(str(p.get("icon", "")), str(p.get("name", "+")) if not p.is_empty() else "+", 44, func():
			if pb[ii]:
				_pedir("hab:passiva", {"i": ii, "id": null})
			else:
				aba = "passiva"
				atualizar(), not p.is_empty(), false, "passiva_bolinha_%d" % i)
		_alvo(bp, "passiva", func(id): _pedir("hab:passiva", {"i": ii, "id": id}), str(pb[i]) if pb[i] else "")
		h.add_child(bp)
	var hb := JanelasOficina._linha()
	corpo.add_child(hb)
	hb.add_child(JanelasOficina._rotulo("Barra:", null, true))
	for i in 5:
		var id = barra[conj][i] if conj < barra.size() and i < barra[conj].size() else null
		var sk := Hab.skill(Dados.tabelas, ch, id) if id else {}
		var ii := i
		var bq := _bt_icone(str(sk.get("icon", "")), str(sk.get("name", str(i + 1))) if not sk.is_empty() else str(i + 1), 48, func():
			if id:
				sel = str(id)
				aba = "ativa"
				atualizar(), false, false, "barra_%d" % i)
		_alvo(bq, "ativa", func(sid):
			await _pedir("hab:barra", {"i": ii, "skill": sid})
			jogo.missoes.evento("barra", {"item": sid}), str(id) if id else "")   # arrastar de um quadrado para outro troca os dois (o servidor troca)
		hb.add_child(bq)
	if sel != "":
		_detalhe(Hab.skill(Dados.tabelas, ch, sel), barra[conj] if conj < barra.size() else [])
	else:
		var ht := JanelasOficina._linha()
		corpo.add_child(ht)
		for par in [["ativa", "Ativa"], ["passiva", "Passiva"]]:
			var a: String = par[0]
			ht.add_child(JanelasOficina._botao(par[1], func():
				aba = a
				sel_pas = ""
				atualizar(), aba == a, "aba_" + a))
		var g := HFlowContainer.new()
		corpo.add_child(g)
		if aba == "ativa":
			for sk in sp.get("skills", []):
				var ok := int(ch.level) >= int(sk.get("unlockLevel", 1))
				var sid: String = sk.id
				var b := _bt_icone(str(sk.get("icon", "")), "%s%s" % [sk.name, "" if ok else " (Nv %d)" % int(sk.get("unlockLevel", 1))], 56, func():
					sel = sid
					atualizar(), false, not ok, "hab_" + sid)
				if ok:
					_arrastavel(b, "ativa", sid)   # dono 31/10 (HTML): segurar e arrastar até o quadrado da barra
				g.add_child(b)
		else:
			_passivas(sp, g, pb)
	var fr := int(livro.get("fragmentos", 0))
	var gs := int(livro.get("gastos", 0))
	var hf := JanelasOficina._linha()
	corpo.add_child(hf)
	hf.add_child(JanelasOficina._rotulo("◆ Fragmentos do Caos: gastos %d · disponíveis %d" % [gs, fr - gs], Tema.OURO))
	var br := JanelasOficina._botao("⟳ Resetar cristais", func():
		if not get_meta("confirma_reset", false):
			set_meta("confirma_reset", true)
			atualizar()
			return
		set_meta("confirma_reset", false)
		await _pedir("hab:resetCristais", {})
		jogo.missoes.evento("resetTalentos", {}), false, "reset")
	if get_meta("confirma_reset", false):
		br.text = "Confirmar: resetar TODOS os cristais"
	hf.add_child(br)

static func _passiva(sp: Dictionary, id) -> Dictionary:
	for p in sp.get("passives", []):
		if p.get("id") == id:
			return p
	return {}

func _passivas(sp: Dictionary, g: HFlowContainer, pb: Array) -> void:
	var lista: Array = sp.get("passives", []).duplicate()
	lista.sort_custom(func(a, b): return int(a.get("seq", a.get("unlockLevel", 0))) < int(b.get("seq", b.get("unlockLevel", 0))))
	if lista.is_empty():
		corpo.add_child(JanelasOficina._rotulo("Sem passivas nesta classe.", null, true))
	var lv := int(jogo.hud.nivel)
	for p in lista:
		var pid: String = p.id
		var ok := lv >= int(p.get("unlockLevel", 1))
		var bpa := _bt_icone(str(p.get("icon", "")), "%s%s" % [p.name, "" if ok else " (Nv %d)" % int(p.get("unlockLevel", 1))], 52, func():
			sel_pas = pid
			atualizar(), pid in pb, not ok, "pas_" + pid)
		if ok:
			_arrastavel(bpa, "passiva", pid)   # dono 31/10 (HTML): segurar e arrastar até a bolinha
		g.add_child(bpa)
	if sel_pas != "":
		var p := _passiva(sp, sel_pas)
		corpo.add_child(JanelasOficina._rotulo("%s — %s" % [p.get("name", ""), str(p.get("text", "")).replace("{dano}", "…")], null, false))
		if not Dados.obter("game").get("skillsJanela", {}).get("fileiraEquiparPassiva", false):   # HTML 31/10: a fileira saiu (agora é arrastando)
			corpo.add_child(JanelasOficina._rotulo("Segure e arraste até uma bolinha de passiva.", null, true))
			return
		var h := JanelasOficina._linha()
		corpo.add_child(h)
		h.add_child(JanelasOficina._rotulo("Equipar na bolinha:", null, true))
		for i in 3:
			var ii := i
			h.add_child(JanelasOficina._botao(str(i + 1), func(): _pedir("hab:passiva", {"i": ii, "id": sel_pas}), pb[i] == sel_pas, "pas_eq_%d" % i))

func _detalhe(sk: Dictionary, conj_atual: Array) -> void:
	if sk.is_empty():
		sel = ""
		return
	var ok := int(jogo.hud.nivel) >= int(sk.get("unlockLevel", 1))
	var h := JanelasOficina._linha()
	corpo.add_child(h)
	h.add_child(_bt_icone(str(sk.get("icon", "")), str(sk.name), 64, func(): pass))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(JanelasOficina._rotulo(str(sk.name), Tema.OURO))
	v.add_child(JanelasOficina._rotulo("Recarga %ss · %s · alcance %s" % [str(float(sk.get("cooldownMs", 0)) / 1000.0), str(sk.get("type", "")), str(sk.get("rangeTiles", 3))], null, true))
	h.add_child(JanelasOficina._botao("Voltar", func():
		sel = ""
		atualizar(), false, "voltar"))
	var d := JanelasOficina._rotulo(descricao(sk), null, false)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 620
	corpo.add_child(d)
	if not ok:
		corpo.add_child(JanelasOficina._rotulo("Libera no nível %d." % int(sk.get("unlockLevel", 1)), Color("#ff8a7a")))
		return
	var hq := JanelasOficina._linha()
	corpo.add_child(hq)
	hq.add_child(JanelasOficina._rotulo("Equipar no quadrado:", null, true))
	for i in 5:
		var ii := i
		hq.add_child(JanelasOficina._botao(str(i + 1), func():
			await _pedir("hab:barra", {"i": ii, "skill": sk.id})
			jogo.missoes.evento("barra", {"item": sk.id}), i < conj_atual.size() and conj_atual[i] == sk.id, "equipar_%d" % i))
	var tal: Dictionary = livro.get("talents", {}).get(sk.id, {}) if livro.get("talents", {}).get(sk.id) is Dictionary else {}
	var cores := {"verde": Color("#5fd36a"), "roxo": Color("#b98cff"), "vermelha": Color("#ff6b5a")}
	for g in Talentos.grupos(sk):
		if g.options.is_empty():
			continue
		corpo.add_child(JanelasOficina._rotulo("Cristal %s (%d Fragmento%s)" % [g.color, int(g.cost), "" if int(g.cost) == 1 else "s"], cores.get(g.color, Color.WHITE)))
		for o in g.options:
			var ho := JanelasOficina._linha()
			corpo.add_child(ho)
			var cor: String = g.color
			var key: String = o.key
			var bo := JanelasOficina._botao(str(o.get("name", key)), func(): _pedir("hab:cristal", {"skill": sk.id, "cor": cor, "key": key}), tal.get(cor) == key, "cristal_%s_%s" % [cor, key])
			bo.custom_minimum_size.x = 220
			ho.add_child(bo)
			var l := JanelasOficina._rotulo(str(o.get("effect", "")), null, true)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 400
			ho.add_child(l)

func _pedir(t: String, m: Dictionary) -> void:
	var x := await Rede.pedir(t, m)
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	livro = x
	jogo.livro_mudou(x)
	if is_instance_valid(self):
		atualizar()

# o texto da habilidade com o {dano} de agora (skillDesc do HTML: base60 × stat/stat60 + stat × coeficiente, estágio pelo nível, cristal de poder)
func descricao(sk: Dictionary) -> String:
	var t := str(sk.get("description", ""))
	if sk.get("atordoaMs") != null or "{atordoa}" in t:
		t = t.replace("{atordoa}", str(float(sk.get("atordoaMs", 2000)) / 1000.0).replace(".", ","))
	if not "{dano}" in t or sk.get("coefficient") == null:
		return t
	var D: Dictionary = Dados.tabelas
	var ch := _ch()
	ch.equipment = jogo.itens.get("equipment", {})
	ch.equipMeta = jogo.itens.get("equipMeta", {})
	ch.talents = livro.get("talents", {})
	var st := Combate.total(D, ch)
	var a: Dictionary = Hab.spec(D, ch).get("attributes", {})
	var mag: bool = sk.get("damageType") == "magico"
	var agora := float(st.get("mag" if mag else "atq", 0))
	var s60 := maxf(1.0, float(a.get("mag60" if mag else "atq60", 1)))
	var lv := int(ch.level)
	var stg := 1.58 if lv >= 60 else (1.40 if lv >= 50 else (1.25 if lv >= 40 else (1.12 if lv >= 30 else 1.0)))
	var pw := 0.0
	var pk: Dictionary = ch.talents.get(sk.id, {}) if ch.talents.get(sk.id) is Dictionary else {}
	for g in Talentos.grupos(sk):
		for o in g.options:
			if o.key == pk.get(g.color) and o.get("mod") is Dictionary and o.mod.get("stat") == "power":
				pw += float(o.mod.get("value", 0))
	var v := (float(sk.get("base60", 0)) * (agora / s60) + agora * float(sk.coefficient)) * (1 + pw) * stg
	for k in sk.get("descFatores", {}):
		t = t.replace("{%s}" % k, ("%.1f" % (v * float(sk.descFatores[k]))).replace(".", ","))
	return t.replace("{dano}", ("%.1f" % v).replace(".", ","))
