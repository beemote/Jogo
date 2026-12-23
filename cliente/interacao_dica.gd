extends Node2D
class_name InteracaoDica
# BOLINHA DE INTERAÇÃO NO CELULAR — porte de src/scenes/InteracaoDica.js do HTML (dono 25/10: "tudo pelo celular tem que aparecer aquela
# bolinha em cima… caldeirão, fogueira, correio, tudo que tiver interação"). Chegou perto de algo que o F faria, aparece uma bolinha redonda
# com um ícone EM CIMA dele; tocar nela = apertar o F. Cada NPC/estação perto ganha a sua (até game.json → interacaoDica.maximo); sem NPC,
# a bolinha vai no que o F faria (obra, esfolar, fazenda, masmorra…). A caixinha de baixo deixa de mostrar o que já tem bolinha.
# No PC nada muda (lá é o F). Ícones (emoji, pela fonte de emoji do aparelho) e tamanho em data/game.json → interacaoDica.

const PADRAO := {"npc": "💬", "missao": "❗", "porta": "🚪", "vendedor": "🛒", "caldeirao": "⚗️", "cozinha": "🍳", "correio": "✉️", "banco": "💰",
	"teleporte": "🌀", "pacotes": "📦", "troca": "🔄", "obras": "🔨", "obra": "🔨", "esfolar": "🔪", "fazenda": "🌱", "pesca": "🎣", "masmorra": "🕳️", "barco": "⛵",
	"pacote": "📦", "peixe": "🐟", "padrao": "✋"}
var jogo: Jogo
var _pool: Array = []
var ativa := false          # mostrando alguma bolinha agora (a caixinha esconde o que tem bolinha)
static var _emoji: SystemFont

static func D() -> Dictionary:
	return Dados.obter("game").get("interacaoDica", {})

func _init(j: Jogo) -> void:
	jogo = j
	z_index = 95

static func fonte() -> Font:
	if _emoji == null:
		_emoji = SystemFont.new()
		_emoji.font_names = PackedStringArray(["Noto Color Emoji", "Apple Color Emoji", "Segoe UI Emoji", "Twemoji", "sans-serif"])
	return _emoji

func icone(n: Dictionary) -> String:   # qual ícone vai na bolinha de um NPC/estação
	var I := PADRAO.duplicate()
	I.merge(D().get("icones", {}), true)
	var ch := Boneco.dados(str(n.get("cid", "")))
	var shop := str(n.get("shop", "")) if n.get("shop") else ""
	if n.get("door"):
		return I.porta
	if n.get("quest") and jogo.missoes and jogo.missoes.marca(n.quest) not in ["", "…"]:
		return I.missao
	if shop == "caldeirao":
		return I.caldeirao
	if shop == "troca":   # o Trocador tem ícone de troca (HTML 8.443)
		return I.troca
	if shop == "cozinha":   # a Cozinheira (só ela cozinha)
		return I.cozinha
	if shop == "correio" or ch.get("role") == "correio":
		return I.correio
	if shop == "banco":
		return I.banco
	if shop == "pacotes":
		return I.pacotes
	if shop == "obras":
		return I.obras
	if n.get("teleporte") or shop.begins_with("teleporte"):
		return I.teleporte
	if shop != "":   # carrinho só para quem vende (HTML 8.443); o resto é conversa
		return I.vendedor
	return I.npc

func _bolinha() -> Button:
	var R := float(D().get("raioPx", 19))
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(R * 2 + 8, R * 2 + 8)
	b.add_theme_font_override("font", fonte())
	b.add_theme_font_size_override("font_size", roundi(R * 1.05))
	b.draw.connect(func():
		var c := b.size / 2
		b.draw_circle(c, R, Color(0.06, 0.11, 0.19, 0.88))
		b.draw_arc(c, R, 0, TAU, 40, Color8(0xe3, 0xc4, 0x6f), 2.0, true))
	b.pressed.connect(func():
		var f = b.get_meta("acao", null)
		if f is Callable and f.is_valid():
			f.call())
	add_child(b)
	return b

func _process(_d: float) -> void:
	var usar := []
	var pai: Node = jogo.sala if jogo.sala != null else jogo.mundo   # dentro dos prédios a bolinha também aparece (HTML 8.443): vai junto da sala
	if pai != null and get_parent() != pai:
		reparent(pai, false)
	if Controles.toque and D().get("ativo", true) != false and jogo.sala != null and jogo.heroi:
		var o = jogo.perto_na_sala()
		if o != null:
			var I0 := PADRAO.duplicate()
			I0.merge(D().get("icones", {}), true)
			var ROLE := {"cama": "padrao", "bau": "banco", "escada": "porta", "saida": "porta", "caldeirao": "caldeirao"}
			var ic0: String = icone(o.npc) if str(o.get("role")) == "npc" and o.get("npc") is Dictionary else str(I0.get(ROLE.get(str(o.get("role")), "padrao"), I0.padrao))
			usar.append({"p": Vector2(float(o.x), float(o.y) - 56 * float(D().get("salaAltura", 1.65)) + 24), "ico": ic0, "acao": jogo.interagir})
	if Controles.toque and D().get("ativo", true) != false and jogo.sala == null and jogo.heroi:
		for o in jogo.npcs_perto().slice(0, int(D().get("maximo", 4))):
			var n: Dictionary = o.get_meta("npc")
			var no: Node2D = o
			var bo = no.get_node_or_null("Boneco")
			var alt: float = bo.altura if bo != null else 24.0
			var pp: Vector2 = no.position + Vector2(0, -alt)
			if n.get("door") and D().get("portaAcimaPx") != null:   # o ícone de entrar exatamente na porta (HTML 8.443)
				pp = no.position - Vector2(0, float(D().portaAcimaPx) - float(D().get("raioPx", 19)) - float(D().get("acimaPx", 6)))
			usar.append({"p": pp, "ico": icone(n), "acao": func(): (jogo.entrar(n) if n.get("door") else jogo.falar(n))})
		if usar.is_empty():   # sem NPC: no que o F faria (em cima dele, ou do herói)
			var a = jogo._alvo_agora()
			if a != null and not a is Node2D:
				var ico := "padrao"
				var p := jogo.heroi.pos() + Vector2(0, -64)
				match str(a.role):
					"corpo":
						ico = "esfolar"
						p = a.mob.no.position + Vector2(0, -40)
					"fazenda", "espantalho", "animal": ico = "fazenda"
					"obra": ico = "obra"
					"fazporta": ico = "porta"
					"pesca": ico = "pesca"
					"masm": ico = "masmorra"
					"barco": ico = "barco"
					"chao": ico = "pacote"
				var I := PADRAO.duplicate()
				I.merge(D().get("icones", {}), true)
				usar.append({"p": p, "ico": I.get(ico, I.padrao), "acao": jogo.interagir})
	ativa = not usar.is_empty()
	var R := float(D().get("raioPx", 19))
	for i in maxi(usar.size(), _pool.size()):
		if i >= _pool.size():
			_pool.append(_bolinha())
		var b: Button = _pool[i]
		b.visible = i < usar.size()
		if b.visible:
			var ic: String = usar[i].ico
			b.text = ic if fonte().has_char(ic.unicode_at(0)) else "F"   # aparelho sem fonte de emoji: o F (o mesmo que a tecla)
			b.set_meta("acao", usar[i].acao)
			b.position = (usar[i].p - Vector2(0, R + float(D().get("acimaPx", 6)))).round() - b.size / 2
