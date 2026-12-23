extends Node
class_name SocialCliente
# ENTRE JOGADORES NO APARELHO (src/ui/hudSocial.js do HTML): só mostra e pede; quem decide é o servidor (servidor/social_servidor.gd).
#   • guarda o que o servidor mandou: amigos, pedidos, grupo, guilda, convites, troca, bloqueados ("social:estado" ao entrar e os avisos
#     "social:amigos", "grupo", "guilda", "social:convite", "troca:estado", "troca:fim");
#   • CONVITES (troca, grupo, guilda) em cartões no alto da tela com Aceitar / Recusar (somem quando vencem);
#   • CHAT por canais: os atalhos /g (global) /p (grupo) /gu (guilda) /l (local) /w Nome (privado) /r (responder) /j (júri).

signal mudou

const CANAL := {"local": "Local", "global": "Global", "grupo": "Grupo", "guilda": "Guilda", "privado": "Privado", "juri": "Júri"}
const COR := {"local": Color.WHITE, "global": Color("#ffd27a"), "guilda": Color("#7cf0a0"), "grupo": Color("#8fd0ff"), "privado": Color("#f3a6ff"), "juri": Color("#ff9a8a")}
const PAPEL := {"reu": "RÉU", "juiz": "JUIZ", "juri": "JÚRI"}
const RANK := {"lider": 4, "oficial": 3, "veterano": 2, "membro": 1}

var jogo: Jogo
var amigos := []
var pedidos := []
var enviados := []
var bloqueados := []
var grupo = null
var guilda = null
var troca = null
var juri = null
var regras := {}
var canal := "local"            # canal do campo de chat (o atalho muda)
var pm_alvo := ""               # com quem é o privado
var pm_ult := ""                # quem mandou o último privado (/r)
var _cartoes: VBoxContainer

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)
	_cartoes = VBoxContainer.new()
	_cartoes.name = "Convites"
	_cartoes.add_theme_constant_override("separation", 6)
	jogo._hud.add_child(_cartoes)
	get_viewport().size_changed.connect(_posicionar)
	_posicionar()

func _posicionar() -> void:
	var tela: Vector2 = get_viewport().get_visible_rect().size
	_cartoes.size = Vector2(minf(420, tela.x * 0.9), 0)
	_cartoes.position = Vector2((tela.x - _cartoes.size.x) / 2, 64)

func sincronizar() -> void:
	if not jogo.online:
		return
	var x := await Rede.pedir("social:estado")
	if x.has("erro"):
		return
	_aplicar(x)
	regras = x.get("regras", {})
	troca = x.get("troca")
	juri = x.get("juri")
	for c in x.get("convites", []):
		_cartao(c)
	mudou.emit()

func _aplicar(x: Dictionary) -> void:
	for k in ["amigos", "pedidos", "enviados", "bloqueados"]:
		if x.has(k):
			set(k, x[k])
	if x.has("grupo"):
		grupo = x.grupo
	if x.has("guilda"):
		guilda = x.guilda

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"social:amigos":
			_aplicar(d)
			mudou.emit()
		"grupo":
			grupo = d.get("grupo")
			if d.get("motivo"):
				jogo.avisar(str(d.motivo))
			mudou.emit()
		"guilda":
			guilda = d.get("guilda")
			mudou.emit()
		"social:convite":
			_cartao(d)
		"troca:estado":
			troca = d
			if not jogo.janela is JanelasSocial.Troca:
				jogo.abrir_troca()
			mudou.emit()
		"troca:fim":
			troca = null
			jogo.avisar(str(d.get("motivo", "Troca encerrada.")))
			if jogo.janela is JanelasSocial.Troca:
				jogo.janela.fechar()
				jogo.janela = null
			mudou.emit()

# ---------------------------------------------------------------- convites
func _cartao(c: Dictionary) -> void:
	var p := PanelContainer.new()
	p.name = "convite_%d" % int(c.id)
	var v := VBoxContainer.new()
	p.add_child(v)
	var nome := str(c.get("de", {}).get("nome", "?"))
	var txt := {"troca": "%s quer trocar com você." % nome, "grupo": "%s convidou você para o grupo." % nome,
		"guilda": "%s convidou você para a guilda %s." % [nome, ("%s [%s]" % [c.guilda.nome, c.guilda.tag]) if c.get("guilda") is Dictionary else ""]}
	v.add_child(JanelasOficina._rotulo(str(txt.get(str(c.tipo), "Convite de %s." % nome))))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	var id := int(c.id)
	h.add_child(JanelasOficina._botao("Recusar", func(): responder(id, false, p), false, "recusar"))
	h.add_child(JanelasOficina._botao("Aceitar", func(): responder(id, true, p), true, "aceitar"))
	_cartoes.add_child(p)
	var falta := maxf(1.0, (float(c.get("expira", 0)) - Time.get_unix_time_from_system() * 1000) / 1000.0)
	get_tree().create_timer(falta).timeout.connect(func(): if is_instance_valid(p): p.queue_free())

func responder(id: int, aceitar: bool, p: Control = null) -> void:
	if is_instance_valid(p):
		_cartoes.remove_child(p)
		p.queue_free()
	var x := await Rede.pedir("social:responder", {"id": id, "aceitar": aceitar})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	if x.has("grupo"):
		grupo = x.grupo
	if x.has("guilda"):
		guilda = x.guilda
	mudou.emit()

# um pedido social qualquer: mostra o erro, aplica o que voltou
func pedir(t: String, m := {}) -> Dictionary:
	var x := await Rede.pedir(t, m)
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return x
	_aplicar(x)
	mudou.emit()
	return x

# ---------------------------------------------------------------- chat
# o texto digitado → {canal, texto, para} (os atalhos mudam o canal do campo)
func ler_chat(t: String) -> Dictionary:
	var s := t.strip_edges()
	if s.begins_with("/"):
		var p := s.split(" ", false, 1)
		var cmd := p[0].to_lower()
		var resto := p[1] if p.size() > 1 else ""
		match cmd:
			"/g": canal = "global"
			"/p": canal = "grupo"
			"/gu": canal = "guilda"
			"/l": canal = "local"
			"/j": canal = "juri"
			"/w", "/m":
				var q := resto.split(" ", false, 1)
				if q.size() == 0:
					return {}
				pm_alvo = q[0]
				canal = "privado"
				resto = q[1] if q.size() > 1 else ""
			"/r":
				if pm_ult == "":
					jogo.avisar("Ninguém mandou mensagem privada para você ainda.")
					return {}
				pm_alvo = pm_ult
				canal = "privado"
			_:
				jogo.avisar("Atalhos: /g global · /p grupo · /gu guilda · /l local · /w Nome privado · /r responder · /j júri")
				return {}
		s = resto
	if s == "":
		return {}
	var m := {"canal": canal, "texto": s}
	if canal == "privado":
		m.para = pm_alvo
	return m

func dica() -> String:
	return "Privado para %s: Enter para falar" % pm_alvo if canal == "privado" else "%s: Enter para falar (/g /p /gu /l /w Nome)" % CANAL.get(canal, "Local")

# a linha do chat como aparece no registro
func linha(d: Dictionary) -> Array:
	var c := str(d.get("canal", "local"))
	if c == "privado" and str(d.get("de", "")) != jogo.jid:
		pm_ult = str(d.get("nome", ""))
		if pm_alvo == "":
			pm_alvo = pm_ult
	var tag := "[%s] " % d.tag if d.get("tag") else ""
	var pre := ""
	match c:
		"local": pre = ""
		"privado": pre = "[Para %s] " % d.get("para", "") if str(d.get("de", "")) == jogo.jid else "[De %s] " % d.get("nome", "")
		"juri": pre = "[Júri%s] " % (" · " + str(PAPEL.get(str(d.get("papel", "")), "")) if d.get("papel") else "")
		_: pre = "[%s] " % CANAL.get(c, c)
	var texto := "%s%s%s: %s" % [pre, tag, d.get("nome", "?"), d.get("texto", "")] if c != "privado" else "%s%s" % [pre, d.get("texto", "")]
	return [texto, COR.get(c, Color.WHITE)]

# ---------------------------------------------------------------- para os outros sistemas
func meu_cargo() -> String:
	return str(guilda.get("meuCargo", "")) if guilda is Dictionary else ""

func pode(acao: String) -> bool:
	return guilda is Dictionary and Combate._b(guilda.get("permissoes", {}).get(acao))
