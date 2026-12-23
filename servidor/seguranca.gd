extends RefCounted
class_name Seguranca
# SEGURANÇA DO MOVIMENTO (como conferirPos de server/src/seguranca.js do HTML): o aparelho diz onde está, o servidor não aceita o
# impossível. Números em dados/servidor.json → seguranca.movimento:
#   • salto maior que saltoPx no mesmo mapa = teleporte (anotado; o servidor libera 1 salto quando ele mesmo manda: viagem, morte…)
#   • velocidade numa janela de janelaMs acima de velocidadeMaxPx = violação; violacoesParaAgir seguidas com acao "expulsar" derrubam
#   • corrida: o servidor refaz o fôlego pelo que vê (acima de corrida.velPx gasta); passar muito do fôlego só é anotado
# A conferência do resto do personagem (itens, ouro, nível) entra com cada sistema (Etapas 5–6: lá o próprio servidor calcula os ganhos).

var MV: Dictionary

func _init(cfg: Dictionary) -> void:
	MV = cfg.get("movimento", {})

# devolve {} (ok) ou { tipo: "velocidade"|"salto"|"corrida", detalhe, violacoes }
func conferir_pos(cx: Dictionary, pos: Dictionary, agora: int, veic := false) -> Dictionary:
	if not cx.has("mov"):
		cx.mov = {"ult": null, "janela": [], "violacoes": 0.0, "folego": 1.0}
	var h: Dictionary = cx.mov
	var u = h.ult
	h.ult = {"mapa": pos.mapa, "x": pos.x, "y": pos.y, "t": agora}
	if u == null or u.mapa != pos.mapa:
		h.janela = []
		return {}   # mudou de mapa (casa, masmorra): não conta
	var d := Vector2(float(pos.x) - float(u.x), float(pos.y) - float(u.y)).length()
	if d > float(MV.get("saltoPx", 900)):
		h.janela = []
		if agora < int(cx.get("saltoLivreAte", 0)):
			cx.saltoLivreAte = 0
			return {}
		return {"tipo": "salto", "detalhe": "%d px" % roundi(d)}
	var jm := int(MV.get("janelaMs", 3000))
	h.janela.append({"t": agora, "d": d})
	h.janela = h.janela.filter(func(j): return agora - int(j.t) <= jm)
	var dist := 0.0
	for j in h.janela:
		dist += float(j.d)
	var seg := maxf(0.5, (agora - int(h.janela[0].t)) / 1000.0 + 0.1)
	if h.janela.size() >= 4 and dist / seg > float(MV.get("velocidadeMaxPx", 420)):
		h.violacoes += 1
		h.janela = []
		return {"tipo": "velocidade", "detalhe": "%d px/s" % roundi(dist / seg), "violacoes": h.violacoes}
	if h.janela.size() >= 4:
		h.violacoes = maxf(0.0, h.violacoes - 0.25)
	var CR: Dictionary = MV.get("corrida", {})
	if CR.get("velPx") and agora > int(u.t):
		var dt := mini(2000, agora - int(u.t))
		if veic:
			h.folego = minf(1.0, h.folego + dt / float(CR.get("recuperaMs", 4000)))
		else:
			var v := d / (dt / 1000.0)
			if v > float(CR.velPx):
				h.folego -= dt / float(CR.get("duracaoMs", 3000))
			else:
				h.folego = minf(1.0, h.folego + dt / float(CR.get("recuperaMs", 4000)))
			if h.folego < -float(CR.get("folgaMs", 2000)) / float(CR.get("duracaoMs", 3000)):
				h.folego = 0.0
				return {"tipo": "corrida", "detalhe": "correu além do fôlego (%d px/s)" % roundi(v)}
	return {}

func liberar_salto(cx: Dictionary, ms := 15000) -> void:   # o servidor autorizou um teleporte (viagem paga, morte, prisão)
	cx.saltoLivreAte = Time.get_ticks_msec() + ms
