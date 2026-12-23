extends Node
class_name EventosServidor
# EVENTOS DIÁRIOS — portado de server/src/eventos.js do HTML (dono 14/10: "dois horários, todo dia, com premiações"), configurados em
# dados/eventos.json:
#   • CAÇADA: metade dos inscritos vira caçador e metade presa; cada caçador recebe UMA presa. A presa ganha pontos a cada pontosSeg pela
#     distância do centro do campo e perde enquanto está caída; o caçador ganha pontosAbate quando derruba a sua presa. Vence o par quem
#     tiver mais pontos (empate: a presa escapou).
#   • GUERRA DE TIMES: Vermelho × Azul; cada adversário derrubado vale 1 ponto para o time; quem cai volta no lado do time.
# Fases: fechado → inscrição (inscricaoMin minutos antes do horário; Mestre da Arena nas capitais) → contagem → jogando → fim (ouro e XP para
# todos, vencedor e perdedor). Sem o mínimo de inscritos online, cancela. Durante o evento: PvP só entre adversários, sem PK nem flag e sem
# poça (servidor/pvp_servidor.gd consulta permite() e morreu()); quem cai volta sozinho depois de renascerSeg. O servidor teleporta (salto
# liberado) para o campo e de volta.
# Diferença do HTML: o horário usa um fuso fixo (America/Sao_Paulo = UTC−3, sem horário de verão desde 2019) — o Godot não tem a base de fusos.

const T := 32.0
const FUSOS := {"America/Sao_Paulo": -3, "America/Manaus": -4, "America/Recife": -3, "UTC": 0}

var banco: Banco
var social: SocialServidor
var vida: Vida
var combate: CombateServidor
var seg: Seguranca
var est := {}
var _t := 0.0

func _init(b: Banco, so: SocialServidor, vi: Vida, co: CombateServidor, sg: Seguranca) -> void:
	banco = b
	social = so
	vida = vi
	combate = co
	seg = sg

static func E() -> Dictionary:
	return Dados.obter("eventos")

static func agora() -> int:
	return SocialServidor.agora()

func de(tipo: String) -> Dictionary:
	if not est.has(tipo):
		est[tipo] = {"fase": "fechado", "ate": 0, "inscritos": {}, "jogadores": {}, "placar": {"vermelho": 0, "azul": 0}, "dia": "", "forcado": false}
	return est[tipo]

static func relogio() -> Dictionary:   # a hora no fuso dos eventos: { min (minutos do dia), dia "AAAA-MM-DD" }
	var off := int(FUSOS.get(str(E().get("fuso", "America/Sao_Paulo")), -3))
	var t := int(Time.get_unix_time_from_system()) + off * 3600
	var d := Time.get_datetime_dict_from_unix_time(t)
	return {"min": int(d.hour) * 60 + int(d.minute), "dia": "%04d-%02d-%02d" % [d.year, d.month, d.day]}

static func min_de(hm) -> int:
	var p := str(hm if hm != null else "0:0").split(":")
	return int(p[0]) * 60 + (int(p[1]) if p.size() > 1 else 0)

func avisar_todos(texto: String) -> void:
	for c in social.on():
		Rede.avisar(c.id, "aviso", {"texto": texto})

static func centro() -> Vector2:
	var cp: Dictionary = E().get("campo", {})
	var c: Array = cp.get("centro", [0, 0])
	return Vector2(float(c[0]) * T + T / 2, float(c[1]) * T + T / 2)

static func ponto(lista, k: int) -> Vector2:
	var l: Array = lista if lista is Array and lista.size() else [[0, 0]]
	var p: Array = l[k % l.size()]
	return centro() + Vector2(float(p[0]), float(p[1])) * T

func nascer_de(tipo: String, j: Dictionary, k := 0) -> Vector2:
	var N: Dictionary = E().get("eventos", {}).get(tipo, {}).get("nascer", {})
	return ponto(N.get(j.get("papel") if tipo == "cacada" else j.get("time")), k)

func estado(tipo: String, pid: int) -> Dictionary:
	var s := de(tipo)
	var D: Dictionary = E().eventos[tipo]
	var j = s.jogadores.get(pid)
	var eu = null
	if j is Dictionary:
		var inimigos := []
		for id in s.jogadores:
			if id != pid and (id == j.get("alvo") if tipo == "cacada" else s.jogadores[id].get("time") != j.get("time")):
				var c = social.cx_de(id)
				if c != null:
					inimigos.append(c.jid)
		var ca = social.cx_de(j.get("alvo")) if j.get("alvo") != null else null
		eu = {"papel": j.get("papel"), "time": j.get("time"), "alvo": ca.jid if ca != null else null, "alvoNome": ca.pers.nome if ca != null else null, "pontos": j.pontos, "inimigos": inimigos}
	return {"tipo": tipo, "nome": D.get("nome"), "horario": D.get("horario"), "texto": D.get("texto"), "fase": s.fase, "ate": s.ate, "inscritos": s.inscritos.size(),
		"min": D.get("min"), "max": D.get("max"), "inscrito": s.inscritos.has(pid), "placar": s.placar if tipo == "guerra" else null, "eu": eu, "premios": D.get("premios"), "jogadores": s.jogadores.size()}

func mandar_estado(tipo: String) -> void:
	var s := de(tipo)
	var ids: Array = s.inscritos.keys()
	for id in s.jogadores:
		if not id in ids:
			ids.append(id)
	for id in ids:
		var c = social.cx_de(id)
		if c != null:
			Rede.avisar(c.id, "evento:estado", estado(tipo, id))

func levar(cx: Dictionary, p: Vector2, extra := {}) -> void:   # o servidor leva o jogador (salto liberado) e manda a posição
	seg.liberar_salto(cx, 20000)
	cx.pos = {"mapa": "mundo", "x": p.x, "y": p.y, "dir": "down", "anim": "idle"}
	cx.ultMundo = {"x": p.x, "y": p.y}
	if cx.has("mov"):
		cx.mov.ult = {"mapa": "mundo", "x": p.x, "y": p.y, "t": Time.get_ticks_msec()}
	var m := {"x": roundi(p.x), "y": roundi(p.y)}
	m.merge(extra)
	Rede.avisar(cx.id, "evento:ir", m)

func abrir(tipo: String, ate: int) -> void:
	var s := de(tipo)
	var D: Dictionary = E().eventos[tipo]
	s.fase = "inscricao"
	s.ate = ate
	s.inscritos.clear()
	s.jogadores.clear()
	s.placar = {"vermelho": 0, "azul": 0}
	avisar_todos("Evento %s: inscrições abertas com o Mestre da Arena nas capitais (começa às %s)." % [D.nome, D.horario])
	banco.registrar("evento:abrir", null, null, "%s (%s)" % [D.nome, D.horario])

func comecar(tipo: String) -> void:
	var s := de(tipo)
	var D: Dictionary = E().eventos[tipo]
	var vivos := []
	for id in s.inscritos:
		var c = social.cx_de(id)
		if c != null and vivos.size() < int(D.get("max", 30)):
			vivos.append(c)
	if vivos.size() < int(D.get("min", 2)):
		for c in vivos:
			Rede.avisar(c.id, "aviso", {"texto": "%s cancelado: precisa de pelo menos %d inscritos online." % [D.nome, int(D.get("min", 2))]})
		banco.registrar("evento:cancelado", null, null, "%s: %d inscritos" % [D.nome, vivos.size()])
		s.fase = "fechado"
		s.inscritos.clear()
		for c in vivos:
			Rede.avisar(c.id, "evento:estado", estado(tipo, int(c.pers.id)))
		return
	vivos.shuffle()   # sorteia os lados
	s.jogadores.clear()
	s.placar = {"vermelho": 0, "azul": 0}
	if tipo == "cacada":
		var n := vivos.size() / 2
		for i in n:   # em número ímpar, o último fica de fora (como no Kaetram)
			var cac: Dictionary = vivos[i]
			var pre: Dictionary = vivos[n + i]
			s.jogadores[int(cac.pers.id)] = {"papel": "cacador", "alvo": int(pre.pers.id), "pontos": 0, "caido": 0}
			s.jogadores[int(pre.pers.id)] = {"papel": "presa", "alvo": int(cac.pers.id), "pontos": 0, "caido": 0}
		for c in vivos.slice(2 * n):
			Rede.avisar(c.id, "aviso", {"texto": "%s: número ímpar de inscritos, você ficou de fora desta rodada." % D.nome})
	else:
		for i in vivos.size():
			s.jogadores[int(vivos[i].pers.id)] = {"time": "azul" if i % 2 else "vermelho", "pontos": 0, "caido": 0}
	s.fase = "jogando"
	s.inicio = agora()
	s.ate = s.inicio + int(s.get("duracaoSeg", D.get("duracaoSeg", 300))) * 1000
	s.tickPontos = s.inicio
	var k := 0
	for id in s.jogadores:
		var c = social.cx_de(id)
		if c == null:
			continue
		var j: Dictionary = s.jogadores[id]
		var w = c.get("ultMundo", c.get("pos"))
		j.volta = {"x": float(w.x), "y": float(w.y)} if w is Dictionary else null
		c.evento = {"tipo": tipo}
		levar(c, nascer_de(tipo, j, k), {"inicio": true, "tipo": tipo})
		k += 1
	banco.registrar("evento:comecar", null, null, "%s: %d jogadores" % [D.nome, s.jogadores.size()])
	mandar_estado(tipo)

func vence(tipo: String, s: Dictionary, j: Dictionary) -> String:
	if tipo == "cacada":
		var o = s.jogadores.get(j.alvo)
		if not o is Dictionary or j.pontos > o.pontos:
			return "vencedor"
		if j.pontos == o.pontos:
			return "vencedor" if j.papel == "presa" else "perdedor"   # empate no par: a presa escapou
		return "perdedor"
	if s.placar.vermelho == s.placar.azul:
		return "empate"
	var outro := "azul" if j.time == "vermelho" else "vermelho"
	return "vencedor" if s.placar[j.time] > s.placar[outro] else "perdedor"

func terminar(tipo: String) -> void:
	var s := de(tipo)
	var D: Dictionary = E().eventos[tipo]
	var P: Dictionary = D.get("premios", {})
	var res := []
	for id in s.jogadores:
		var j: Dictionary = s.jogadores[id]
		var r := vence(tipo, s, j)
		var pr: Dictionary = P.get(r, P.get("perdedor", {}))
		var c = social.cx_de(id)
		var ouro := int(pr.get("ouro", 0))
		var xp := int(pr.get("xp", 0))
		social.em_transacao([id], func(): return social.mexer(id, func(ch):
			ch.currency.bronze = int(ch.get("currency", {}).get("bronze", 0)) + ouro
			if not ch.get("eventosSrv") is Dictionary:
				ch.eventosSrv = {"vitorias": 0, "participacoes": 0}
			ch.eventosSrv.participacoes = int(ch.eventosSrv.get("participacoes", 0)) + 1
			if r == "vencedor":
				ch.eventosSrv.vitorias = int(ch.eventosSrv.get("vitorias", 0)) + 1
			return ""))
		if c != null and xp > 0 and int(c.ch.get("level", 1)) < int(Dados.tabelas.game.get("levelCap", 60)):
			if Combate.somar_xp(Dados.tabelas, c.ch, xp):
				combate._subiu(c)
			c.sujo = true
			Rede.avisar(c.id, "mob:mortes", {"nivel": c.ch.level, "xp": c.ch.xp, "xpProx": Combate.xp_nivel(Dados.tabelas, int(c.ch.level)), "bronze": int(c.ch.currency.get("bronze", 0)), "l": []})
		res.append("%s=%s" % [c.pers.nome if c != null else str(id), r])
		if c != null:
			c.evento = null
			if vida.morto(c):
				vida.renascer(c, true)
			Rede.avisar(c.id, "evento:fim", {"tipo": tipo, "nome": D.nome, "resultado": r, "premio": pr, "pontos": j.pontos, "placar": s.placar if tipo == "guerra" else null})
			if j.get("volta") is Dictionary:
				levar(c, Vector2(float(j.volta.x), float(j.volta.y)), {"fim": true})
	banco.registrar("evento:fim", null, null, "%s: %s%s" % [D.nome, ", ".join(res), (" (Vermelho %d × %d Azul)" % [s.placar.vermelho, s.placar.azul]) if tipo == "guerra" else ""])
	s.fase = "fechado"
	s.jogadores.clear()
	s.inscritos.clear()

func _process(d: float) -> void:
	_t += d
	if _t < 1.0:
		return
	_t = 0.0
	tick()

func tick() -> void:
	var R := relogio()
	var t := agora()
	var Ev: Dictionary = E().get("eventos", {})
	for tipo in Ev:
		if str(tipo).begins_with("_"):
			continue
		var D: Dictionary = Ev[tipo]
		var s := de(tipo)
		var h := min_de(D.get("horario"))
		var abre := h - int(E().get("inscricaoMin", 15))
		if s.fase == "fechado" and not s.forcado and s.dia != R.dia and R.min >= abre and R.min < h:
			s.dia = R.dia
			abrir(tipo, t + (h - R.min) * 60000)
		elif s.fase == "inscricao" and t >= int(s.ate):
			s.fase = "contagem"
			s.ate = t + int(s.get("contagemSeg", D.get("contagemSeg", 30))) * 1000
			mandar_estado(tipo)
			for id in s.inscritos:
				social.empurra(id, "aviso", {"texto": "%s começa em %d s!" % [D.nome, int(D.get("contagemSeg", 30))]})
		elif s.fase == "contagem" and t >= int(s.ate):
			s.forcado = false
			comecar(tipo)
		elif s.fase == "jogando":
			for id in s.jogadores:
				var j: Dictionary = s.jogadores[id]
				var c = social.cx_de(id)
				if c != null and j.caido and t >= int(j.caido):   # quem caiu volta sozinho no lado dele
					j.caido = 0
					vida.renascer(c, true)
					levar(c, nascer_de(tipo, j, randi() % 4), {"renascer": true})
			if tipo == "cacada" and t - int(s.tickPontos) >= int(D.get("pontosSeg", 4)) * 1000:   # a presa pontua pela distância do centro; caída, perde
				s.tickPontos = t
				var c0 := centro()
				var cp: Dictionary = E().get("campo", {})
				for id in s.jogadores:
					var j2: Dictionary = s.jogadores[id]
					var c2 = social.cx_de(id)
					if j2.papel != "presa" or c2 == null or not c2.get("pos") is Dictionary:
						continue
					var dist := minf(Vector2(float(c2.pos.x), float(c2.pos.y)).distance_to(c0) / T, float(cp.get("raioTiles", 16)) + float(cp.get("raioFolgaTiles", 6)))
					j2.pontos = maxi(0, int(j2.pontos) + (int(D.get("pontosMorto", -10)) if j2.caido else floori(dist / float(D.get("pontosDivisor", 10)))))
				mandar_estado(tipo)
			var algum := false
			for id in s.jogadores:
				if social.cx_de(id) != null:
					algum = true
			if t >= int(s.ate) or not algum:
				terminar(tipo)

# pvp: dentro do evento, quem pode bater em quem (true = pode, sem PK/flag; false = não pode; null = não é caso de evento)
func permite(a, b) -> Variant:
	var ea = a.get("evento") if a is Dictionary else null
	var eb = b.get("evento") if b is Dictionary else null
	if ea == null and eb == null:
		return null
	if ea == null or eb == null or ea.tipo != eb.tipo:
		return false
	var s := de(ea.tipo)
	if s.fase != "jogando":
		return false
	var ja = s.jogadores.get(int(a.pers.id))
	var jb = s.jogadores.get(int(b.pers.id))
	if not ja is Dictionary or not jb is Dictionary or ja.caido or jb.caido:
		return false
	return ja.get("alvo") == int(b.pers.id) if ea.tipo == "cacada" else ja.get("time") != jb.get("time")

# o jogador caiu no evento: sem PK, poça nem perda; conta ponto e volta depois de renascerSeg. {} = não é caso de evento
func morreu(cx: Dictionary, fonte: String) -> Dictionary:
	var ev = cx.get("evento")
	if ev == null:
		return {}
	var tipo: String = ev.tipo
	var s := de(tipo)
	var D: Dictionary = E().eventos[tipo]
	var j = s.jogadores.get(int(cx.pers.id))
	if not j is Dictionary or s.fase != "jogando":
		return {}
	var por = null
	if fonte.begins_with("p") and fonte.substr(1).is_valid_int():
		por = social.cx_de(int(fonte.substr(1)))
	var jp = s.jogadores.get(int(por.pers.id)) if por != null else null
	var valeu: bool = jp is Dictionary and permite(por, cx) is bool and permite(por, cx)   # confere antes de marcar como caído
	j.caido = agora() + int(D.get("renascerSeg", 5)) * 1000
	if valeu:
		if tipo == "guerra":
			s.placar[jp.time] = int(s.placar.get(jp.time, 0)) + 1
		elif jp.papel == "cacador" and jp.alvo == int(cx.pers.id):
			jp.pontos = int(jp.pontos) + int(D.get("pontosAbate", 150))
		jp.abates = int(jp.get("abates", 0)) + 1
	mandar_estado(tipo)
	return {"ok": true, "evento": true, "renascerSeg": int(D.get("renascerSeg", 5))}

func saiu(cx: Dictionary) -> void:
	if cx.get("pers") == null:
		return
	for s in est.values():
		s.inscritos.erase(int(cx.pers.id))

func ocupado(pid: int) -> bool:
	for s in est.values():
		if s.inscritos.has(pid) or s.jogadores.has(pid):
			return true
	return false

const TIPOS := ["evento:estado", "evento:entrar", "evento:sair", "evento:forcar", "evento:terminar"]

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	var pid := int(cx.pers.id)
	var tipo := str(m.get("tipo", ""))
	var D = E().get("eventos", {}).get(tipo)
	match t:
		"evento:estado":
			var l := []
			for k in E().get("eventos", {}):
				if not str(k).begins_with("_"):
					l.append(estado(k, pid))
			return {"ok": true, "l": l, "fuso": E().get("fuso")}
		"evento:entrar":
			if not D is Dictionary:
				return {"erro": "Evento desconhecido."}
			if ocupado(pid):
				return {"erro": "Você já está inscrito num evento."}
			var s := de(tipo)
			if s.fase != "inscricao" and s.fase != "contagem":
				return {"erro": "As inscrições da %s abrem %d min antes das %s." % [D.nome, int(E().get("inscricaoMin", 15)), D.horario]}
			if PvpServidor.preso(cx.ch):
				return {"erro": "Preso não participa de eventos."}
			if s.inscritos.size() >= int(D.get("max", 30)):
				return {"erro": "O evento está cheio."}
			s.inscritos[pid] = true
			banco.registrar("evento:entrar", cx.conta.id, null, "%s → %s" % [cx.pers.nome, D.nome])
			mandar_estado(tipo)
			var r := estado(tipo, pid)
			r.ok = true
			return r
		"evento:sair":
			var s2 := de(tipo)
			if not s2.inscritos.has(pid):
				return {"erro": "Você não está inscrito nesse evento."}
			s2.inscritos.erase(pid)
			mandar_estado(tipo)
			var r2 := estado(tipo, pid)
			r2.ok = true
			return r2
		"evento:forcar":   # administrador (e testes): abre as inscrições agora e começa depois de inscricaoSeg + contagemSeg
			if not cx.conta.get("admin", false):
				return {"erro": "Só o administrador."}
			if not D is Dictionary:
				return {"erro": "Evento desconhecido."}
			var s3 := de(tipo)
			if s3.fase == "jogando":
				terminar(tipo)
			var isg = m.get("inscricaoSeg", 5)
			abrir(tipo, agora() + maxi(1, int(isg) if (isg is int or isg is float) else 5) * 1000)
			s3.forcado = true
			for k in ["contagemSeg", "duracaoSeg"]:   # o administrador (testes) pode encurtar a contagem e a duração desta rodada
				if m.get(k) is int or m.get(k) is float:
					s3[k] = maxi(1, int(m[k]))
				else:
					s3.erase(k)
			var r3 := estado(tipo, pid)
			r3.ok = true
			return r3
		"evento:terminar":
			if not cx.conta.get("admin", false):
				return {"erro": "Só o administrador."}
			if de(tipo).fase == "jogando":
				terminar(tipo)
			return {"ok": true}
	return {"erro": "Pedido desconhecido."}
