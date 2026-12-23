extends Janela
class_name JanelaJuri
# O JULGAMENTO (janela do júri do HTML, hudSocial.js): fase e tempo, quem é quem (réu, juiz, jurados), o registro da sessão e, conforme o
# papel: jurado vota (culpado/inocente), réu oferece suborno (ouro), juiz aceita/recusa o suborno e decide (empate: culpado ou inocente;
# a pena). A conversa é no chat do júri (/j). Só mostra e pede: o servidor decide (servidor/pvp_servidor.gd).

const FASES := {"convocando": "Convocando o júri", "conversa": "Conversa (use o chat /j)", "voto": "Votação dos jurados", "oferta": "O réu pode oferecer suborno",
	"suborno": "O juiz responde ao suborno", "decide": "O juiz decide", "fim": "Encerrado"}
const PAPEIS := {"reu": "RÉU", "juiz": "JUIZ", "juri": "JURADO"}

var jogo: Jogo
var _t := 0.0

func _init(j: Jogo) -> void:
	super("Julgamento")
	jogo = j

func _ready() -> void:
	super()
	jogo.pvp.mudou.connect(func(): if is_instance_valid(self): atualizar())

func _process(d: float) -> void:   # o relógio da fase
	_t += d
	if _t >= 1.0:
		_t = 0.0
		var r := find_child("tempo", true, false) as Label
		var J = jogo.pvp.juri
		if r and J is Dictionary:
			r.text = "Faltam %d s" % maxi(0, ceili((float(J.fim) - Time.get_unix_time_from_system() * 1000) / 1000.0))

func _bt(t: String, f: Callable, pri := false, nome := "") -> Button:
	return JanelasSocial._bt(t, f, pri, nome)

func _pedir(t: String, m := {}) -> void:
	var x := await Rede.pedir(t, m)
	if x.has("erro"):
		jogo.avisar(str(x.erro))

func montar() -> void:
	var J = jogo.pvp.juri
	if not J is Dictionary:
		corpo.add_child(JanelasSocial._rot("Nenhum julgamento agora.", null, true))
		return
	var papel: String = jogo.pvp.papel
	corpo.add_child(JanelasSocial._rot("Réu: %s · Juiz: %s · Você: %s" % [J.reu, J.juiz if J.get("juiz") else "—", PAPEIS.get(papel, papel)], Tema.OURO))
	corpo.add_child(JanelasSocial._rot(str(FASES.get(str(J.fase), J.fase)), Color("#9fe39f")))
	var t := JanelasSocial._rot("", null, true)
	t.name = "tempo"
	corpo.add_child(t)
	var v = J.get("votos")
	if v is Dictionary and v.has("culpado"):
		corpo.add_child(JanelasSocial._rot("Placar: %d CULPADO × %d INOCENTE" % [int(v.culpado), int(v.inocente)]))
	elif v is Dictionary:
		corpo.add_child(JanelasSocial._rot("Votos: %d" % int(v.get("n", 0)), null, true))
	var s = J.get("suborno")
	if s is Dictionary:
		corpo.add_child(JanelasSocial._rot("Suborno: %d ouro%s%s" % [int(s.bronze), " + %d item(ns)" % s.itens.size() if s.itens.size() else "", "" if s.get("aceito") == null else (" — aceito" if s.aceito else " — recusado")], Tema.OURO))
	var h := HFlowContainer.new()
	corpo.add_child(h)
	match str(J.fase):
		"voto":
			if papel == "juri":
				h.add_child(_bt("Culpado", func(): _pedir("juri:votar", {"culpado": true}), true, "culpado"))
				h.add_child(_bt("Inocente", func(): _pedir("juri:votar", {"culpado": false}), false, "inocente"))
		"oferta":
			if papel == "reu":
				var o := JanelasSocial._campo("Ouro para o juiz", "suborno_ouro", 9)
				h.add_child(o)
				h.add_child(_bt("Oferecer", func(): _pedir("juri:oferecer", {"bronze": int(o.text) if o.text.is_valid_int() else 0}), true, "oferecer"))
				h.add_child(_bt("Não oferecer", func(): _pedir("juri:oferecer", {"bronze": 0}), false, "nao_oferecer"))
		"suborno":
			if papel == "juiz":
				h.add_child(_bt("Aceitar suborno", func(): _pedir("juri:suborno", {"aceitar": true}), false, "aceitar_suborno"))
				h.add_child(_bt("Recusar suborno", func(): _pedir("juri:suborno", {"aceitar": false}), false, "recusar_suborno"))
		"decide":
			if papel == "juiz":
				if J.get("empate"):
					h.add_child(_bt("Inocente", func(): _pedir("juri:decidir", {"culpado": false}), false, "decidir_inocente"))
				for pena in PvpServidor.P().juri.penasMin:
					var pm := int(pena)
					h.add_child(_bt("Culpado: %s" % (("%d h" % (pm / 60)) if pm >= 60 else ("%d min" % pm)), func(): _pedir("juri:decidir", {"culpado": true, "pena": pm}), true, "pena_%d" % pm))
	for l in J.get("log", []).slice(-12):
		corpo.add_child(JanelasSocial._rot(str(l.txt), null, true))
	corpo.add_child(JanelasSocial._rot("Converse no chat do júri: comece a mensagem com /j", null, true))
