extends Node
class_name NavalServidor
# BARCOS NO SERVIDOR — o meu barco (S6 do HTML: Obras.js/OpenWorldScene.js, que lá ficavam no aparelho) e o navio com tripulação
# (server/src/naval.js). Aqui o SERVIDOR decide:
#   • onde o barco está (ch.barcoEstacionado = { x, y, dentro, desde }): fica pronto na obra, sai do portal na beira da água ("barco:chamar"),
#     fica parado onde você desceu; parado e esquecido game.json → veiculosJanela.esquecidoMin minutos (sem carga) volta para a janela
#   • entrar ("barco:entrar": perto do barco, casco > 0) e descer ("barco:sair": só encostado na terra, o lugar onde desce é terra firme)
#   • navegando (cx.noBarco): a posição tem de ser ÁGUA navegável (mapa → BCOL = 0); o tipo/direção que vai para os outros jogadores
#     é o do navio do personagem (ch.ship.type → items.json → ships[].tipo3) — "vis" leva { t, d, s } junto da posição
#   • um teleporte que o servidor autorizou (viagem, morte, evento, prisão) tira do barco: ele fica parado onde estava
# A tripulação, os lugares (leme/canhão/radar), o canhão e o naufrágio estão na parte 2 (mais abaixo).

const T := 32
const DIR8 := ["N", "NE", "L", "SE", "S", "SO", "O", "NO"]
var mundo: MundoServidor
var mapa: Mapa
var vivo: Vivo
var banco: Banco
var fazendas = null       # FazendasServidor (retirar o barco = barco:remover)
var progresso = null      # ProgressoServidor (missões: embarcar)

func _init(m: MundoServidor, mp: Mapa, v: Vivo, b: Banco) -> void:
	mundo = m
	mapa = mp
	vivo = v
	banco = b

func _ready() -> void:
	aoMover = func(cx):   # o capitão parou de navegar: a tripulação desce
		encerrar(cx, "O capitão desembarcou.")
	var t := Timer.new()   # barco parado e esquecido volta para a janela de Veículos
	t.wait_time = 20.0
	t.timeout.connect(func():
		for cx in mundo.conexoes.values():
			esquecido(cx))
	add_child(t)
	t.start()

static func G() -> Dictionary:
	return Dados.tabelas.get("game", {})
static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)
static func S() -> Dictionary:   # limites (dados/servidor.json → naval)
	var s := {"alcanceFolga": 1.3, "recargaFolgaMs": 400, "embarcarFolga": 1.5}
	s.merge(Dados.obter("servidor").get("naval", {}), true)
	return s

static func def_navio(ch) -> Dictionary:
	if not ch is Dictionary or not ch.get("ship") is Dictionary:
		return {}
	var d = Dados.tabelas.items.get("ships", {}).get(str(ch.ship.get("type", "")))
	return d if d is Dictionary else {}
static func tipo3(ch) -> String:
	return str(def_navio(ch).get("tipo3", ""))
static func corpo(t: String) -> Vector2:
	var E: Dictionary = G().get("barcos3", {}).get("tipos", {}).get(t, {})
	var c: Array = E.get("corpo", [40, 30])
	return Vector2(float(c[0]), float(c[1])) * float(E.get("escala", 1))
static func extra(t: String) -> float:
	var c := corpo(t)
	return maxf(c.x, c.y)

func estacionado(ch) -> Variant:
	var e = ch.get("barcoEstacionado") if ch is Dictionary else null
	return e if e is Dictionary and (e.get("x") is float or e.get("x") is int) else null

# ---------------------------------------------------------------- o chão e a água (landNear / obraAguaOk do HTML)
func agua(x: float, y: float) -> bool:
	return mapa.agua_aberta(x, y)

func terra(x: float, y: float) -> bool:   # chão de verdade (sem colisão a pé e não é água navegável)
	return not mapa.bloqueado(x, y) and not mapa.agua_aberta(x, y)

func casco_cabe(x: float, y: float, t: String) -> bool:   # o casco inteiro em água navegável
	var c := corpo(t)
	var dy := -c.y
	while dy <= c.y:
		var dx := -c.x
		while dx <= c.x:
			if not agua(x + dx, y + dy):
				return false
			dx += 12
		dy += 12
	return true

func terra_perto(x: float, y: float, r: int) -> Variant:   # o chão firme mais perto (até r ladrilhos)
	var tx := floori(x / T)
	var ty := floori(y / T)
	var best = null
	var bd := INF
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var px := (tx + dx) * T + T / 2.0
			var py := (ty + dy) * T + T / 2.0
			if not terra(px, py):
				continue
			var firme := 0
			for v in [Vector2(T, 0), Vector2(-T, 0), Vector2(0, T), Vector2(0, -T)]:
				if terra(px + v.x, py + v.y):
					firme += 1
			var d := Vector2(dx, dy).length() + (0.0 if firme >= 3 else 1000.0)
			if d < bd:
				bd = d
				best = Vector2(px, py)
	return best

static func raio_descer_t(t: String) -> int:   # até quantos ladrilhos procura a terra para descer
	return 2 + ceili(extra(t) / T)
func raio_descer(t: String) -> int:
	return raio_descer_t(t)

# ---------------------------------------------------------------- a posição navegando (chamado por mundo_servidor.posicao)
# devolve o barco {t, d, s} para a posição nova, "" para "não vale" (o aparelho volta) ou null (não está no barco)
func na_posicao(cx: Dictionary, novo: Dictionary, m: Dictionary) -> Variant:
	if not cx.get("noBarco"):
		return null
	var t := tipo3(cx.get("ch"))
	var e = estacionado(cx.get("ch"))
	if t == "" or e == null:
		cx.noBarco = false
		return null
	if novo.mapa != "mundo" or not agua(float(novo.x), float(novo.y)):
		var longe := Vector2(float(novo.x) - float(e.x), float(novo.y) - float(e.y)).length() > (raio_descer(t) + 2) * T * float(S().embarcarFolga)
		if novo.mapa != "mundo" or longe:   # teleporte autorizado (viagem, morte, evento): sai do barco, ele fica parado onde estava
			_parar(cx, "teleporte")
			return null
		return ""
	var b = m.get("barco")
	var d: String = b.get("d") if b is Dictionary and b.get("d") in DIR8 else str(e.get("d", "S"))
	var s: String = b.get("s") if b is Dictionary and b.get("s") in ["n", "p", "a"] else "p"
	e.x = roundi(float(novo.x))
	e.y = roundi(float(novo.y))
	e.d = d
	e.dentro = true
	e.desde = agora()
	_seguir(cx, novo)
	return {"t": t, "d": d, "s": s}

func _parar(cx: Dictionary, motivo: String) -> void:   # sai do barco: ele fica parado onde estava
	cx.noBarco = false
	var e = estacionado(cx.ch)
	if e != null:
		e.dentro = false
		e.desde = agora()
	if cx.get("pos") is Dictionary:
		cx.pos.erase("barco")
	cx.sujo = true
	Rede.avisar(cx.id, "barco:fora", {"motivo": motivo, "barco": e})
	if aoMover.is_valid():
		aoMover.call(cx)

var aoMover := Callable()   # (cx) o capitão parou de navegar: a tripulação desce (parte 2)

# ---------------------------------------------------------------- entrou no jogo / esquecido
func entrou(cx: Dictionary) -> void:
	var ch: Dictionary = cx.ch
	cx.noBarco = false
	if not ch.get("ship") is Dictionary or tipo3(ch) == "":
		if ch.get("barcoEstacionado") != null:
			ch.barcoEstacionado = null
		return
	var e = estacionado(ch)
	var carga: bool = (ch.get("shipHold", []) as Array).size() > 0 if ch.get("shipHold") is Array else false
	if e == null:   # o barco estava fora mas não na água: volta para a janela (com carga, fica esperando ser chamado)
		if not carga:
			_guardar(cx)
		return
	if e.get("dentro") and agua(float(e.x), float(e.y)) and Vector2(float(cx.pos.x) - float(e.x), float(cx.pos.y) - float(e.y)).length() < 4 * T:
		cx.noBarco = true   # saiu do jogo navegando: volta navegando
		cx.pos.barco = {"t": tipo3(ch), "d": str(e.get("d", "S")), "s": "p"}
	else:
		e.dentro = false
	esquecido(cx)

func esquecido(cx: Dictionary) -> void:
	var ch = cx.get("ch")
	var e = estacionado(ch)
	var mn := float(G().get("veiculosJanela", {}).get("esquecidoMin", 30))
	if G().get("veiculosJanela", {}).get("voltaSozinho") == false:   # HTML 8.439: o barco parado não volta mais sozinho (retira-se pela janela)
		return
	if e == null or e.get("dentro") or cx.get("noBarco") or mn <= 0:
		return
	if ch.get("shipHold") is Array and ch.shipHold.size():
		return   # com pacote no porão o barco não volta sozinho
	if agora() - int(e.get("desde", agora())) < mn * 60000:
		return
	_guardar(cx)
	Rede.avisar(cx.id, "barco:guardado", {"motivo": "Seu barco ficou parado mais de %d minutos e voltou para a janela de Veículos." % int(mn)})

func _guardar(cx: Dictionary) -> void:   # volta para a janela de Veículos (o casco, as velas… ficam guardados)
	if fazendas:
		fazendas._barco_remover(cx, {})
	else:
		cx.ch.ship = null
		cx.ch.barcoEstacionado = null

# ---------------------------------------------------------------- pedidos
const H := ["barco:estado", "barco:chamar", "barco:entrar", "barco:sair", "barco:guardar"]

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	match t:
		"barco:estado": return estado(cx)
		"barco:chamar": return _chamar(cx, m)
		"barco:entrar": return _entrar(cx, m)
		"barco:sair": return _sair(cx, m)
		"barco:guardar": return _guardar_pedido(cx, m)
	return tratar2(cx, m, t)

func estado(cx: Dictionary) -> Dictionary:
	var ch: Dictionary = cx.ch
	garantir_slots(ch)
	return {"ok": true, "ship": ch.get("ship"), "barco": estacionado(ch), "dentro": bool(cx.get("noBarco", false)), "feitos": ch.get("barcosFeitos", []), "tipo": tipo3(ch)}

func _mundo_ok(cx: Dictionary) -> String:
	if not cx.get("pos") is Dictionary or cx.pos.mapa != "mundo":
		return "Só no mundo aberto."
	return ""

# o barco já construído sai do portal na beira da água, perto de você (o ponto vem do aparelho; o servidor confere)
func _chamar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var ch: Dictionary = cx.ch
	var e := _mundo_ok(cx)
	if e != "":
		return {"erro": e}
	if not ch.get("ship") is Dictionary or tipo3(ch) == "":
		return {"erro": "Você não tem barco fora: escolha um na janela de Veículos."}
	if ch.get("vehicle") or ch.get("veicEstacionado") != null:
		return {"erro": "Você já tem um veículo fora: retire ele antes (janela de Veículos)."}
	if estacionado(ch) != null:
		return {"erro": "Seu barco já está na água. Retire ele antes (janela de Veículos) para chamar de novo aqui."}
	if not (m.get("x") is float or m.get("x") is int) or not (m.get("y") is float or m.get("y") is int):
		return {"erro": "Lugar inválido."}
	var p := Vector2(float(m.x), float(m.y))
	var t := tipo3(ch)
	if p.distance_to(Vector2(float(cx.pos.x), float(cx.pos.y))) > (6 + 1.5) * T + extra(t):
		return {"erro": "Fique na beira da água para chamar o barco."}
	if not casco_cabe(p.x, p.y, t):
		return {"erro": "Fique na beira da água (com espaço para o barco) para chamar o barco."}
	ch.barcoEstacionado = {"x": roundi(p.x), "y": roundi(p.y), "d": "S", "dentro": false, "desde": agora()}
	garantir_slots(ch)
	cx.sujo = true
	banco.registrar("barco:chamar", cx.conta.get("id"), cx.get("ip"), "%s chamou o %s em %d,%d" % [cx.pers.nome, t, roundi(p.x), roundi(p.y)])
	return {"ok": true, "barco": ch.barcoEstacionado, "ship": ch.ship, "tipo": t}

func _entrar(cx: Dictionary, _m: Dictionary) -> Dictionary:
	var ch: Dictionary = cx.ch
	var er := _mundo_ok(cx)
	if er != "":
		return {"erro": er}
	if cx.get("noBarco"):
		return {"erro": "Você já está no barco."}
	if cx.get("aBordo") or cx.get("carona"):
		return {"erro": "Desça antes."}
	var e = estacionado(ch)
	if e == null:
		return {"erro": "Seu barco não está na água."}
	var t := tipo3(ch)
	var livre: bool = cx.get("entrarBarcoLivre", false)   # o barco acabou de ficar pronto: você já entra nele
	cx.erase("entrarBarcoLivre")
	if not livre and Vector2(float(cx.pos.x) - float(e.x), float(cx.pos.y) - float(e.y)).length() > (3 * T + extra(t)) * float(S().embarcarFolga):
		return {"erro": "Chegue mais perto do barco."}
	garantir_slots(ch)
	var sh: Dictionary = ch.ship
	if float(sh.get("hp", 1)) <= 0:
		return {"erro": "Casco destruído: use um Kit de Reparo ou repare no Construtor Naval antes de navegar."}
	cx.noBarco = true
	e.dentro = true
	e.desde = agora()
	sh.posto = "leme"   # quem entra no próprio barco começa no leme
	cx.pos = {"mapa": "mundo", "x": float(e.x), "y": float(e.y), "dir": "down", "anim": "idle", "barco": {"t": t, "d": str(e.get("d", "S")), "s": "p"}}
	if cx.get("mov") is Dictionary:   # a posição pulou para o barco: não conta como salto
		cx.mov.ult = {"mapa": "mundo", "x": cx.pos.x, "y": cx.pos.y, "t": Time.get_ticks_msec()}
		cx.mov.janela = []
	cx.ultMundo = {"x": cx.pos.x, "y": cx.pos.y}
	cx.sujo = true
	if progresso:
		progresso.evento(cx, {"t": "embarcar", "alvo": t})
	banco.registrar("barco:entrar", cx.conta.get("id"), cx.get("ip"), "%s entrou no %s" % [cx.pers.nome, t])
	return {"ok": true, "x": e.x, "y": e.y, "ship": sh, "tipo": t, "d": str(e.get("d", "S"))}

# descer: só encostado na terra; o aparelho diz onde desce (terra firme perto do barco), o servidor confere
func _sair(cx: Dictionary, m: Dictionary) -> Dictionary:
	if not cx.get("noBarco"):
		return {"erro": "Você não está no barco."}
	var e = estacionado(cx.ch)
	var t := tipo3(cx.ch)
	var b := Vector2(float(e.x), float(e.y))
	var l = null
	if (m.get("x") is float or m.get("x") is int) and (m.get("y") is float or m.get("y") is int):
		var p := Vector2(float(m.x), float(m.y))
		if terra(p.x, p.y) and p.distance_to(b) <= (raio_descer(t) + 1) * T * float(S().embarcarFolga):
			l = p
	if l == null:
		l = terra_perto(b.x, b.y, raio_descer(t))
	if l == null:
		return {"erro": "Encoste na terra ou no cais para desembarcar."}
	cx.noBarco = false
	e.dentro = false
	e.desde = agora()
	cx.pos = {"mapa": "mundo", "x": l.x, "y": l.y, "dir": "down", "anim": "idle"}
	if cx.get("mov") is Dictionary:
		cx.mov.ult = {"mapa": "mundo", "x": l.x, "y": l.y, "t": Time.get_ticks_msec()}
		cx.mov.janela = []
	cx.ultMundo = {"x": l.x, "y": l.y}
	cx.sujo = true
	if aoMover.is_valid():
		aoMover.call(cx)
	vivo.gravar(cx)
	return {"ok": true, "x": l.x, "y": l.y, "barco": e}

# Retirar de dentro do barco: só encostado na terra — você desce e o barco volta para a janela de Veículos
func _guardar_pedido(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("noBarco"):
		var r := _sair(cx, m)
		if r.has("erro"):
			return {"erro": "No meio do mar não dá: encoste na terra ou no cais."}
		var g: Dictionary = fazendas._barco_remover(cx, {}) if fazendas else {"ok": true}
		if g.has("erro"):
			return g.merged({"x": r.x, "y": r.y, "desceu": true})
		return {"ok": true, "x": r.x, "y": r.y, "desceu": true}
	var falta := _retirar_longe_falta(estacionado(cx.ch))   # de longe (HTML 8.439): só depois de retirarLongeMin minutos sem ninguém dentro
	if falta > 0:
		return {"erro": "Retirar de longe libera em %d min (ou entre no barco e retire na hora)." % ceili(falta / 60000.0)}
	return fazendas._barco_remover(cx, {}) if fazendas else {"erro": "Indisponível."}

# quanto falta (ms) para poder retirar de longe o barco/veículo parado (game.json → veiculosJanela.retirarLongeMin, contado de quando o último saiu)
func _retirar_longe_falta(e) -> int:
	var J: Dictionary = G().get("veiculosJanela", {})
	var mn := float(J.get("retirarLongeMin", 0))
	if not e is Dictionary or J.get("voltaSozinho") != false or mn <= 0:
		return 0
	return maxi(0, int(mn * 60000) - (agora() - int(e.get("desde", agora()))))

# ================================================================ PARTE 2 — o navio com tripulação (server/src/naval.js)
#   • tripulação (navio:embarcar / navio:desembarcar): só quem é do GRUPO do dono, perto do navio, enquanto houver vaga
#     (game.json → naval.tripulacao, por tipo). A posição do tripulante é a do navio (decidida aqui: o aparelho dele não move)
#   • LUGARES: o leme é de quem dirige (o dono; um tripulante só se o dono permitir — lemeLivre); cada Canhão Naval instalado é 1 lugar
#     (no canhão atira); o Radar Naval instalado é 1 lugar; o resto fica no convés. Tripulante no leme: a direção vai ao aparelho do dono
#   • canhão (navio:disparo): quem está num canhão; recarga de cada atirador e da salva (1 tiro por canhão a cada recarga); o ponto no alcance
#     e nos 180° à frente; munição tirada AQUI; o servidor acha o alvo onde a bala cai (navio de outro jogador → regras de PvP no mar, dano no
#     casco guardado aqui, casco zero = naufrágio; monstro → a vida do servidor, com o saque e o XP de sempre)
#   • naufrágio: a carga (peixes e pacotes do porão e da mochila) cai boiando onde o navio estava, a tripulação desce, o capitão acorda na terra
#     mais perto; o casco fica em zero (Kit de Reparo antes de chamar de novo)
#   • Aceleração (veiculo:acelerar): só quem dirige; gasta 1 Combustível; +mult por segundos; recarga
var social = null         # SocialServidor (mesmo_grupo)
var pvp = null            # PvpServidor (regras no mar)
var monstros = null       # Monstros (alvo do canhão)
var chao = null           # ChaoServidor (a carga cai boiando)
var liberar_salto := Callable()   # (cx) o servidor levou o capitão para a terra
var tripulacao := {}      # jid do dono → [jid dos tripulantes]
var postos := {}          # jid do dono → { canhao: [jid|null…], radar, leme, lemeLivre }
const DIRV := {"N": Vector2(0, -1), "NE": Vector2(1, -1), "L": Vector2(1, 0), "SE": Vector2(1, 1), "S": Vector2(0, 1), "SO": Vector2(-1, 1), "O": Vector2(-1, 0), "NO": Vector2(-1, -1)}
const H2 := ["navio:embarcar", "navio:posto", "navio:permitirLeme", "navio:lugares", "navio:desembarcar", "navio:tripulacao", "navio:disparo",
	"veiculo:acelerar", "barco:slot", "barco:kit"]

static func NV() -> Dictionary:
	return G().get("naval", {})

func por_jid(j) -> Variant:
	for c in mundo.conexoes.values():
		if c.get("jid") == str(j):
			return c
	return null

func nome_de(j) -> Variant:
	var c = por_jid(j)
	return c.pers.nome if c else null

func navegando(cx) -> bool:
	return cx is Dictionary and bool(cx.get("noBarco", false)) and cx.get("pos") is Dictionary and cx.pos.get("barco") is Dictionary

static func garantir_slots(ch: Dictionary) -> void:   # State.navio() do HTML: um encaixe por canhão do tipo + o radar
	var sh = ch.get("ship")
	if not sh is Dictionary:
		return
	var n := int(def_navio(ch).get("cannonSlots", 0))
	if not sh.get("slots") is Dictionary:
		sh.slots = {"canhoes": [], "radar": false}
	var c: Array = sh.slots.get("canhoes", []) if sh.slots.get("canhoes") is Array else []
	var out := []
	for i in n:
		out.append(i < c.size() and c[i] is bool and c[i])
	sh.slots.canhoes = out
	sh.slots.radar = sh.slots.get("radar") is bool and sh.slots.radar
	sh.canhoes = out.count(true)
	sh.maxCanhoes = n

func vagas(ch) -> int:
	return maxi(0, int(NV().get("tripulacao", {}).get(tipo3(ch), 0)))

func canhoes_de(ch) -> int:
	if not ch is Dictionary or not ch.get("ship") is Dictionary:
		return 0
	garantir_slots(ch)
	return int(ch.ship.canhoes)

func radar_de(ch) -> bool:
	return bool(def_navio(ch).get("radar", false)) and ch.ship.get("slots", {}).get("radar") == true

func postos_de(dono: Dictionary) -> Dictionary:
	var P: Dictionary = postos.get(dono.jid, {"canhao": [], "radar": null, "leme": null, "lemeLivre": false})
	var n := canhoes_de(dono.ch)
	var c := []
	for i in n:
		c.append(P.canhao[i] if i < P.canhao.size() else null)   # canhão tirado: o lugar some (quem estava vai para o convés)
	P.canhao = c
	if not radar_de(dono.ch):
		P.radar = null
	if P.leme != null and (not P.lemeLivre or not P.leme in tripulacao.get(dono.jid, [])):
		P.leme = null
	postos[dono.jid] = P
	return P

func posto_de(dono: Dictionary, jid: String) -> String:
	var P := postos_de(dono)
	if jid in P.canhao:
		return "canhao"
	if P.radar == jid:
		return "radar"
	if P.leme == jid:
		return "leme"
	if jid == dono.jid:
		return "conves" if P.leme != null else "leme"
	return "conves"

func liberar(dono: Dictionary, jid: String) -> void:
	var P := postos_de(dono)
	P.canhao = P.canhao.map(func(j): return null if j == jid else j)
	if P.radar == jid:
		P.radar = null
	if P.leme == jid:
		P.leme = null

# ocupar um lugar (para quem já está a bordo e para quem embarca escolhendo o lugar): "" = ok, senão o erro
func ocupar(dono: Dictionary, cx: Dictionary, quer: String, k = null) -> String:
	var P := postos_de(dono)
	var e_dono: bool = dono.jid == cx.jid
	match quer:
		"leme":
			if e_dono:
				if P.leme != null:
					var t = por_jid(P.leme)
					P.leme = null
					if t:
						Rede.avisar(t.id, "aviso", {"texto": "%s voltou ao leme: você foi para o convés." % dono.pers.nome})
				liberar(dono, cx.jid)
				return ""
			if not P.lemeLivre:
				return "O leme é de %s: só com a permissão dele (janela do barco → \"Deixar a tripulação pilotar\")." % dono.pers.nome
			if P.leme != null and P.leme != cx.jid:
				return "O leme está com %s." % str(nome_de(P.leme) if nome_de(P.leme) else "outro tripulante")
			liberar(dono, cx.jid)
			P.leme = cx.jid
			return ""
		"conves":
			liberar(dono, cx.jid)
			return ""
		"canhao":
			if P.canhao.is_empty():
				return "Este navio não tem canhões instalados (instale na janela do barco)."
			var i: int = int(k) if (k is int or k is float) else (P.canhao.find(cx.jid) if cx.jid in P.canhao else P.canhao.find(null))
			if i < 0:
				return "Os %d canhões estão ocupados." % P.canhao.size()
			if i >= P.canhao.size():
				return "Esse canhão não existe."
			if P.canhao[i] != null and P.canhao[i] != cx.jid:
				return "O canhão %d está com %s." % [i + 1, str(nome_de(P.canhao[i]) if nome_de(P.canhao[i]) else "outro jogador")]
			liberar(dono, cx.jid)
			P.canhao[i] = cx.jid
			return ""
		"radar":
			if not radar_de(dono.ch):
				return "Este navio não tem radar (luneta) instalado."
			if P.radar != null and P.radar != cx.jid:
				return "O radar está com %s." % str(nome_de(P.radar) if nome_de(P.radar) else "outro jogador")
			liberar(dono, cx.jid)
			P.radar = cx.jid
			return ""
	return "Lugar desconhecido."

func lugares_pub(dono: Dictionary) -> Dictionary:
	var P := postos_de(dono)
	var leme_dono: bool = P.leme == null and not dono.jid in P.canhao and P.radar != dono.jid
	return {"leme": nome_de(P.leme) if P.leme != null else (dono.pers.nome if leme_dono else null), "lemeLivre": P.lemeLivre,
		"canhao": P.canhao.map(func(j): return nome_de(j) if j != null else null), "radar": nome_de(P.radar) if P.radar != null else null,
		"temRadar": radar_de(dono.ch), "tripulantes": tripulacao.get(dono.jid, []).size(), "vagas": vagas(dono.ch)}

func _lista(dono: Dictionary) -> Array:
	var out := []
	for j in tripulacao.get(dono.jid, []):
		var c = por_jid(j)
		if c:
			out.append({"id": c.jid, "nome": c.pers.nome})
	return out

func avisar_trip(dono: Dictionary) -> void:   # dono e tripulantes ficam sabendo quem está a bordo e onde
	var l := _lista(dono)
	var base := {"dono": dono.jid, "donoNome": dono.pers.nome, "tipo": tipo3(dono.ch), "vagas": vagas(dono.ch), "canhoes": canhoes_de(dono.ch), "l": l, "postos": lugares_pub(dono)}
	var md := base.duplicate()
	md.meu = posto_de(dono, dono.jid)
	Rede.avisar(dono.id, "navio:tripulacao", md)
	for x in l:
		var c = por_jid(x.id)
		if c:
			var mc := base.duplicate()
			mc.meu = posto_de(dono, c.jid)
			Rede.avisar(c.id, "navio:tripulacao", mc)

func desembarcar(cx: Dictionary, motivo: String) -> bool:
	var d = cx.get("aBordo")
	if d == null:
		return false
	cx.aBordo = null
	var T2: Array = tripulacao.get(d, [])
	T2.erase(cx.jid)
	if T2.is_empty():
		tripulacao.erase(d)
	var dono = por_jid(d)
	if dono:
		liberar(dono, cx.jid)
	if cx.get("pos") is Dictionary:   # desce na terra mais perto do navio (no meio do mar: na terra mais perto que achar)
		cx.pos.erase("bordo")
		var l = terra_perto(float(cx.pos.x), float(cx.pos.y), 5)
		if l == null:
			l = terra_perto(float(cx.pos.x), float(cx.pos.y), 24)
		if l != null:
			cx.pos.x = l.x
			cx.pos.y = l.y
		if cx.get("mov") is Dictionary:
			cx.mov.ult = {"mapa": cx.pos.mapa, "x": cx.pos.x, "y": cx.pos.y, "t": Time.get_ticks_msec()}
			cx.mov.janela = []
		cx.ultMundo = {"x": cx.pos.x, "y": cx.pos.y}
	if mundo.conexoes.has(cx.id):
		Rede.avisar(cx.id, "navio:fora", {"motivo": motivo, "x": cx.pos.x if cx.get("pos") is Dictionary else null, "y": cx.pos.y if cx.get("pos") is Dictionary else null})
	if dono:
		avisar_trip(dono)
	banco.registrar("navio:desembarcar", cx.conta.get("id") if cx.get("conta") else null, cx.get("ip"), "%s: %s" % [cx.pers.nome if cx.get("pers") else "?", motivo])
	return true

func encerrar(dono: Dictionary, motivo: String) -> void:   # o capitão parou de navegar / saiu / afundou: todos desembarcam
	postos.erase(dono.jid)
	for j in tripulacao.get(dono.jid, []).duplicate():
		var c = por_jid(j)
		if c:
			desembarcar(c, motivo)
	tripulacao.erase(dono.jid)

func saiu(cx: Dictionary) -> void:   # saiu do jogo
	desembarcar(cx, "saiu do jogo")
	encerrar(cx, "O capitão saiu do jogo.")

# tripulante: a posição é a do navio do dono (chamado por mundo_servidor.posicao antes de tudo)
func a_bordo(cx: Dictionary) -> Variant:
	if cx.get("aBordo") == null:
		return null
	var dono = por_jid(cx.aBordo)
	if not navegando(dono):
		desembarcar(cx, "O navio parou de navegar.")
		return null
	return {"mapa": dono.pos.mapa, "x": dono.pos.x, "y": dono.pos.y, "dir": dono.pos.dir, "anim": "idle", "bordo": dono.jid}

func _seguir(dono: Dictionary, p: Dictionary) -> void:   # o navio andou: os tripulantes vão junto
	for j in tripulacao.get(dono.jid, []):
		var c = por_jid(j)
		if c and c.get("pos") is Dictionary:
			c.pos = {"mapa": p.mapa, "x": p.x, "y": p.y, "dir": p.dir, "anim": "idle", "bordo": dono.jid}
			if c.get("mov") is Dictionary:
				c.mov.ult = {"mapa": c.pos.mapa, "x": c.pos.x, "y": c.pos.y, "t": Time.get_ticks_msec()}
				c.mov.janela = []

func _perto_navio(cx: Dictionary, dono: Dictionary) -> bool:
	var lim := float(NV().get("embarcarTiles", 5)) * T * float(S().embarcarFolga)
	return cx.get("pos") is Dictionary and cx.pos.mapa == dono.pos.mapa and Vector2(float(cx.pos.x) - float(dono.pos.x), float(cx.pos.y) - float(dono.pos.y)).length() <= lim

func tratar2(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	match t:
		"navio:embarcar": return _embarcar(cx, m)
		"navio:posto":
			var dono = por_jid(cx.aBordo) if cx.get("aBordo") != null else cx
			if not navegando(dono):
				return {"erro": "Você não está num navio."}
			var quer := str(m.get("posto", ""))
			var e := ocupar(dono, cx, quer, m.get("k"))
			if e != "":
				return {"erro": e}
			banco.registrar("navio:posto", cx.conta.get("id"), cx.get("ip"), "%s: %s no %s de %s" % [cx.pers.nome, quer, tipo3(dono.ch), dono.pers.nome])
			avisar_trip(dono)
			return {"ok": true, "posto": posto_de(dono, cx.jid), "postos": lugares_pub(dono)}
		"navio:permitirLeme":
			if cx.get("aBordo") != null or not navegando(cx):
				return {"erro": "Só quem dirige o próprio navio decide quem pilota."}
			var P := postos_de(cx)
			P.lemeLivre = m.get("on") is bool and m.on
			if not P.lemeLivre and P.leme != null:
				var tt = por_jid(P.leme)
				P.leme = null
				if tt:
					Rede.avisar(tt.id, "aviso", {"texto": "%s tirou a permissão do leme: você foi para o convés." % cx.pers.nome})
			avisar_trip(cx)
			return {"ok": true, "lemeLivre": P.lemeLivre}
		"navio:lugares":
			var dono = por_jid(m.get("dono", "")) if m.get("dono") else (por_jid(cx.aBordo) if cx.get("aBordo") != null else cx)
			if not navegando(dono):
				return {"erro": "Navio não encontrado."}
			if dono.jid != cx.jid and cx.get("aBordo") != dono.jid:
				if not (social and social.mesmo_grupo(cx.pers.id, dono.pers.id)):
					return {"erro": "Só quem é do grupo de %s pode embarcar no navio dele." % dono.pers.nome}
				if not _perto_navio(cx, dono):
					return {"erro": "Chegue mais perto do navio."}
			return {"ok": true, "dono": dono.jid, "donoNome": dono.pers.nome, "tipo": tipo3(dono.ch), "postos": lugares_pub(dono),
				"meu": posto_de(dono, cx.jid) if dono.jid == cx.jid or cx.get("aBordo") == dono.jid else null, "eDono": dono.jid == cx.jid}
		"navio:desembarcar":
			if not desembarcar(cx, "Você desembarcou."):
				return {"erro": "Você não está a bordo de outro navio."}
			return {"ok": true, "x": cx.pos.x, "y": cx.pos.y}
		"navio:tripulacao":
			var dono = por_jid(cx.aBordo) if cx.get("aBordo") != null else cx
			return {"ok": true, "dono": dono.jid, "vagas": vagas(dono.ch), "canhoes": canhoes_de(dono.ch), "l": _lista(dono),
				"postos": lugares_pub(dono) if navegando(dono) else null, "meu": posto_de(dono, cx.jid) if navegando(dono) else null}
		"navio:disparo": return _disparo(cx, m)
		"veiculo:acelerar": return _acelerar(cx)
		"barco:slot": return _slot(cx, m)
		"barco:kit": return _kit(cx, m)
	return {"erro": "Pedido desconhecido."}

func remo(cx: Dictionary, m: Dictionary) -> void:   # tripulante no leme: a direção vai ao aparelho do dono (que move o navio)
	var dono = por_jid(cx.aBordo) if cx.get("aBordo") != null else null
	if dono == null or posto_de(dono, cx.jid) != "leme":
		return
	Rede.avisar_rapido(dono.id, "navio:remo", {"ix": clampf(float(m.get("ix", 0)) if (m.get("ix") is float or m.get("ix") is int) else 0.0, -1, 1),
		"iy": clampf(float(m.get("iy", 0)) if (m.get("iy") is float or m.get("iy") is int) else 0.0, -1, 1), "de": cx.jid})

func _embarcar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var dono = por_jid(m.get("dono", ""))
	if dono == null or dono.jid == cx.jid:
		return {"erro": "Navio não encontrado."}
	if cx.get("aBordo") != null:
		return {"erro": "Você já está a bordo de um navio."}
	if cx.get("noBarco"):
		return {"erro": "Saia do seu barco antes de embarcar em outro."}
	if not navegando(dono):
		return {"erro": "%s não está navegando." % dono.pers.nome}
	if not _perto_navio(cx, dono):
		return {"erro": "Chegue mais perto do navio."}
	var v := vagas(dono.ch)
	if v <= 0:
		return {"erro": "Este navio não leva tripulação."}
	if not (social and social.mesmo_grupo(cx.pers.id, dono.pers.id)):
		return {"erro": "Só quem é do grupo de %s pode embarcar no navio dele." % dono.pers.nome}
	var T2: Array = tripulacao.get(dono.jid, [])
	if T2.size() >= v:
		return {"erro": "O navio está cheio (%d tripulantes)." % v}
	T2.append(cx.jid)
	tripulacao[dono.jid] = T2
	cx.aBordo = dono.jid
	var aviso = null
	if m.get("posto") and str(m.posto) != "conves":   # escolheu o lugar antes de embarcar; ocupado → tripulante (convés)
		var e := ocupar(dono, cx, str(m.posto), m.get("k"))
		if e != "":
			aviso = "%s Você entrou como tripulante (convés)." % e
	var p = a_bordo(cx)
	if p is Dictionary:
		cx.pos = p
		if cx.get("mov") is Dictionary:
			cx.mov.ult = {"mapa": p.mapa, "x": p.x, "y": p.y, "t": Time.get_ticks_msec()}
			cx.mov.janela = []
	if progresso:
		progresso.evento(cx, {"t": "embarcar", "alvo": tipo3(dono.ch)})
	banco.registrar("navio:embarcar", cx.conta.get("id"), cx.get("ip"), "%s embarcou no %s de %s (%d/%d)" % [cx.pers.nome, tipo3(dono.ch), dono.pers.nome, T2.size(), v])
	avisar_trip(dono)
	var P := postos_de(dono)
	return {"ok": true, "dono": dono.jid, "donoNome": dono.pers.nome, "tipo": tipo3(dono.ch), "canhoes": canhoes_de(dono.ch), "x": dono.pos.x, "y": dono.pos.y,
		"posto": posto_de(dono, cx.jid), "aviso": aviso, "postos": lugares_pub(dono), "livres": {"canhao": P.canhao.count(null), "radar": radar_de(dono.ch) and P.radar == null}}

# ---------------------------------------------------------------- o canhão
func _disparo(cx: Dictionary, m: Dictionary) -> Dictionary:
	var dono = por_jid(cx.aBordo) if cx.get("aBordo") != null else cx
	var NC: Dictionary = NV().get("cannon", {})
	var Sv := S()
	var agora_t := Time.get_ticks_msec()
	if not navegando(dono):
		return {"erro": "Você não está num navio."}
	var can := canhoes_de(dono.ch)
	if can <= 0:
		return {"erro": "Este navio não tem canhões instalados."}
	if posto_de(dono, cx.jid) != "canhao":
		return {"erro": "Você está no leme: vá para um canhão para atirar (quem está no leme não atira)." if dono.jid == cx.jid else "Vá para um canhão livre para atirar (você está no convés)."}
	if int(cx.get("navalPronto", 0)) - int(Sv.recargaFolgaMs) > agora_t:
		return {"erro": "Canhão recarregando (%d s)." % ceili((int(cx.navalPronto) - agora_t) / 1000.0), "recarga": int(cx.navalPronto) - agora_t}
	var recarga := int(NC.get("reloadMs", 7000))
	var salvas: Array = dono.get("navalSalvas", []).filter(func(x): return agora_t - int(x) < recarga - int(Sv.recargaFolgaMs))
	dono.navalSalvas = salvas
	if salvas.size() >= can:
		return {"erro": "Todos os canhões do navio estão recarregando."}
	var VB: Dictionary = G().get("veiculoBarra", {})
	var alcance := float(NC.get("rangeTiles", 8)) * T * float(Sv.alcanceFolga)
	var pt = m.get("ponto")
	if not pt is Dictionary or not (pt.get("x") is float or pt.get("x") is int) or not (pt.get("y") is float or pt.get("y") is int):
		return {"erro": "Escolha onde a bala cai."}
	var c := Vector2(float(dono.pos.x), float(dono.pos.y))
	var p := Vector2(float(pt.x), float(pt.y))
	var dv := p - c
	if dv.length() > alcance:
		return {"erro": "Fora do alcance do canhão (%d tiles)." % int(NC.get("rangeTiles", 8))}
	var frente: Vector2 = DIRV.get(str(dono.pos.barco.get("d", "S")), Vector2(0, 1)).normalized()
	var meio := deg_to_rad(float(VB.get("canhao", {}).get("anguloGraus", 180)) / 2.0)
	if dv.length() > 8 and dv.normalized().dot(frente) < cos(meio) - 0.05:
		return {"erro": "O canhão só atira para a frente do navio (%d°)." % int(VB.get("canhao", {}).get("anguloGraus", 180))}
	var raio := float(VB.get("canhao", {}).get("raioImpactoTiles", 2.5)) * T * float(Sv.alcanceFolga) + 48
	# o alvo é o que está onde a bala cai: o navio de outro jogador mais perto do ponto; senão o monstro mais perto
	var alvo_j = null
	var bd := INF
	for o in mundo.conexoes.values():
		if o.jid == dono.jid or not navegando(o) or o.pos.mapa != dono.pos.mapa:
			continue
		var dd := Vector2(float(o.pos.x), float(o.pos.y)).distance_to(p)
		if dd <= raio and dd < bd:
			bd = dd
			alvo_j = o
	var alvo_m = null
	if alvo_j == null and monstros:
		bd = INF
		for o in monstros.mobs.values():
			if o.morto or o.mapa != dono.pos.mapa:
				continue
			var dd := Vector2(o.x, o.y).distance_to(p)
			if dd <= raio and dd < bd:
				bd = dd
				alvo_m = o
	if alvo_j != null:
		if not dono.pos.barco.t in VB.get("pvpNavalTipos", ["galeao"]):
			return {"erro": "PvP no mar só com o Galeão."}
		if pvp:
			var e: String = pvp.pode_atacar(cx, alvo_j, alcance + raio, true)
			if e != "":
				return {"erro": e}
	var mun := str(NC.get("ammo", "ITM_MUNICAO_CANHAO_v01"))
	if Regras.contar(cx.ch.inventory, mun) < 1:
		return {"erro": "Sem munição de canhão (compre no Mestre do Porto ou no Construtor Naval)."}
	Regras.tirar(cx.ch.inventory, mun, 1)
	cx.sujo = true
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	cx.navalPronto = agora_t + recarga
	salvas.append(agora_t)
	var lv := int(cx.ch.get("level", 1))
	var mn := float(NC.get("dmgMin", 150))
	var dano := roundi((mn + randf() * (float(NC.get("dmgMax", 300)) - mn)) * (1 + lv * float(NC.get("levelScale", 0.05))) * (1 + 0.15 * (can - 1)))   # mais canhões = salva mais forte
	var restam := Regras.contar(cx.ch.inventory, mun)
	var de := {"x": c.x, "y": c.y}
	if alvo_j != null:
		if pvp:
			pvp.marcar_golpe(cx, alvo_j)
			if dono.jid != cx.jid:
				pvp.marcar_golpe(dono, alvo_j)   # o tiro conta para o dono do navio também
		var sh: Dictionary = alvo_j.ch.ship
		var mx := float(sh.get("maxHp", def_navio(alvo_j.ch).get("hp", 1000)))
		sh.hp = maxi(0, roundi(float(sh.get("hp", mx)) - dano))
		alvo_j.sujo = true
		Rede.avisar(alvo_j.id, "navio:dano", {"de": cx.jid, "nome": cx.pers.nome, "dano": dano, "x": c.x, "y": c.y, "hp": sh.hp, "max": roundi(mx)})
		banco.registrar("navio:disparo", cx.conta.get("id"), cx.get("ip"), "%s → navio de %s: %d" % [cx.pers.nome, alvo_j.pers.nome, dano])
		if int(sh.hp) <= 0:
			if pvp:
				pvp.navio_afundado(alvo_j, dono)
			afundar(alvo_j, "O navio afundou com o canhão de %s!" % cx.pers.nome, cx.pers.nome)
		return {"ok": true, "dano": dano, "jogador": alvo_j.jid, "hp": sh.hp, "recargaMs": recarga, "municao": restam, "de": de, "ponto": {"x": p.x, "y": p.y}}
	if alvo_m == null:
		banco.registrar("navio:disparo", cx.conta.get("id"), cx.get("ip"), "%s → água" % cx.pers.nome)
		return {"ok": true, "dano": 0, "agua": true, "recargaMs": recarga, "municao": restam, "de": de, "ponto": {"x": p.x, "y": p.y}}
	alvo_m.hp -= float(dano)
	monstros.atingido(alvo_m, cx, float(dano))
	var morto := false
	if alvo_m.hp <= 0:
		monstros.morreu(alvo_m, cx)
		morto = true
	banco.registrar("navio:disparo", cx.conta.get("id"), cx.get("ip"), "%s → monstro %s: %d%s" % [cx.pers.nome, alvo_m.id, dano, " (morreu)" if morto else ""])
	return {"ok": true, "dano": dano, "mob": alvo_m.id, "hp": maxi(0, roundi(alvo_m.hp)), "maxHp": roundi(float(alvo_m.get("maxHp", 1))), "morto": morto, "recargaMs": recarga, "municao": restam, "de": de, "ponto": {"x": p.x, "y": p.y}}

# o casco chegou a zero: a carga cai boiando, a tripulação desce, o capitão acorda na terra mais perto
func afundar(dono: Dictionary, motivo: String, por := "") -> void:
	var e = estacionado(dono.ch)
	var bx := float(dono.pos.x)
	var by := float(dono.pos.y)
	var d := str(dono.pos.get("barco", {}).get("d", "S")) if dono.pos.get("barco") is Dictionary else "S"
	var tp := tipo3(dono.ch)
	var r := float(NV().get("afundouVerPx", 1600))
	for o in mundo.conexoes.values():   # quem está perto vê o navio afundar
		if o.jid != dono.jid and o.get("pos") is Dictionary and o.pos.mapa == dono.pos.mapa and Vector2(float(o.pos.x) - bx, float(o.pos.y) - by).length() <= r:
			Rede.avisar(o.id, "navio:afundouPerto", {"jid": dono.jid, "tipo": tp, "d": d, "x": bx, "y": by, "nome": dono.pers.nome})
	encerrar(dono, motivo)
	if chao:
		chao.soltar_tudo(dono, bx, by, true)
	dono.noBarco = false
	dono.ch.barcoEstacionado = null
	if dono.ch.get("ship") is Dictionary:
		dono.ch.ship.hp = 0
	var l = terra_perto(bx, by, 12)
	if l == null:
		l = terra_perto(bx, by, 40)
	if l == null:
		l = Vivo.nascer(dono.pers.get("faccao"))
	if liberar_salto.is_valid():
		liberar_salto.call(dono)
	dono.pos = {"mapa": "mundo", "x": l.x, "y": l.y, "dir": "down", "anim": "idle"}
	dono.ultMundo = {"x": l.x, "y": l.y}
	if dono.get("mov") is Dictionary:
		dono.mov.ult = {"mapa": "mundo", "x": l.x, "y": l.y, "t": Time.get_ticks_msec()}
		dono.mov.janela = []
	vivo.gravar(dono)
	Rede.avisar(dono.id, "pers:itens", ItensServidor.foto(dono.ch))
	Rede.avisar(dono.id, "navio:afundou", {"por": por, "motivo": motivo, "x": l.x, "y": l.y, "bx": bx, "by": by, "d": d, "ship": dono.ch.ship})
	banco.registrar("navio:afundou", dono.conta.get("id"), dono.get("ip"), "%s: %s" % [dono.pers.nome, motivo])

# ---------------------------------------------------------------- aceleração, encaixes e kit de reparo
func _acelerar(cx: Dictionary) -> Dictionary:
	var A: Dictionary = G().get("veiculoBarra", {}).get("aceleracao", {})
	var t := agora()
	if cx.get("aBordo") != null:
		return {"erro": "Só quem está no comando acelera o navio."}
	if cx.get("carona") != null:
		return {"erro": "Só quem dirige acelera o veículo."}
	var barco_t: String = str(cx.pos.barco.t) if navegando(cx) else ""
	var veic: bool = barco_t == "" and cx.ch.get("vehicle") is String and VeiculosServidor.def(cx.ch.vehicle).size() > 0
	if barco_t == "" and not veic:
		return {"erro": "Só dá para acelerar dirigindo um veículo."}
	if barco_t != "" and barco_t in A.get("semBarcos", []):
		return {"erro": "O bote não tem aceleração."}
	if int(cx.get("acelPronto", 0)) > t:
		return {"erro": "Aceleração recarregando (%d s)." % ceili((int(cx.acelPronto) - t) / 1000.0), "recarga": int(cx.acelPronto) - t}
	var it := str(A.get("item", "ITM_POCAO_ACELERACAO_v01"))
	if Regras.contar(cx.ch.inventory, it) < 1:
		return {"erro": "Precisa de %s na mochila%s." % [Regras.item(Dados.tabelas, it).get("name", "Combustível"), " (Esterco + Tábua na Carpintaria)" if it == "ITM_COMBUSTIVEL_v01" else ""]}
	Regras.tirar(cx.ch.inventory, it, 1)
	cx.sujo = true
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	var seg := int(A.get("segundos", 30))
	var rec := int(A.get("recargaSeg", 90)) * 1000
	cx.acelAte = t + seg * 1000
	cx.acelPronto = t + rec
	banco.registrar("veiculo:acelerar", cx.conta.get("id"), cx.get("ip"), "%s: %s" % [cx.pers.nome, barco_t if barco_t != "" else str(cx.ch.vehicle)])
	return {"ok": true, "segundos": seg, "mult": float(A.get("mult", 0.3)), "recargaMs": rec, "pocoes": Regras.contar(cx.ch.inventory, it)}

func _slot(cx: Dictionary, m: Dictionary) -> Dictionary:   # instalar/tirar um Canhão Naval ou o Radar Naval (janela do barco)
	var ch: Dictionary = cx.ch
	if not ch.get("ship") is Dictionary:
		return {"erro": "Você não tem barco fora."}
	garantir_slots(ch)
	var sl: Dictionary = ch.ship.slots
	if m.has("canhao"):
		var k := int(m.canhao) if (m.canhao is int or m.canhao is float) else -1
		if k < 0 or k >= sl.canhoes.size():
			return {"erro": "Este barco não tem canhões."}
		var id := "ITM_CANHAO_NAVAL_v01"
		if sl.canhoes[k]:
			if not Regras.por(Dados.tabelas, ch.inventory, id, 1):
				return {"erro": "Mochila cheia."}
			sl.canhoes[k] = false
		else:
			if not Regras.tirar(ch.inventory, id, 1):
				return {"erro": "Você não tem Canhão Naval (craft no Estaleiro)."}
			sl.canhoes[k] = true
	elif m.get("radar"):
		if not def_navio(ch).get("radar"):
			return {"erro": "Este barco não leva radar."}
		var id2 := "ITM_RADAR_NAVAL_v01"
		if sl.radar:
			if not Regras.por(Dados.tabelas, ch.inventory, id2, 1):
				return {"erro": "Mochila cheia."}
			sl.radar = false
		else:
			if not Regras.tirar(ch.inventory, id2, 1):
				return {"erro": "Você não tem Radar Naval (craft no Estaleiro)."}
			sl.radar = true
	else:
		return {"erro": "Escolha o encaixe."}
	garantir_slots(ch)
	if ch.ship.get("posto") == "canhao" and int(ch.ship.canhoes) == 0:
		ch.ship.posto = "leme"
	cx.sujo = true
	vivo.gravar(cx)
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(ch))
	if navegando(cx):
		avisar_trip(cx)
	return {"ok": true, "ship": ch.ship}

func _kit(cx: Dictionary, m: Dictionary) -> Dictionary:   # Kit de Reparo Naval: cura naval.kit.pct do casco, em qualquer lugar
	var ch: Dictionary = cx.ch
	var id := str(m.get("id", "ITM_KIT_REPARO_NAVAL_v01"))
	if Regras.item(Dados.tabelas, id).get("use") != "repairShip":
		return {"erro": "Isso não é kit de reparo."}
	if not ch.get("ship") is Dictionary:
		return {"erro": "Você não tem navio."}
	var sh: Dictionary = ch.ship
	if float(sh.get("hp", 0)) >= float(sh.get("maxHp", 1)):
		return {"erro": "Casco já está cheio."}
	var K: Dictionary = NV().get("kit", {"pct": 0.2, "cooldownMs": 60000})
	var t := agora()
	if t < int(ch.get("kitReady", 0)):
		return {"erro": "Kit em recarga (%d s)." % ceili((int(ch.kitReady) - t) / 1000.0)}
	if not Regras.tirar(ch.inventory, id, 1):
		return {"erro": "Você não tem esse kit."}
	ch.kitReady = t + int(K.get("cooldownMs", 60000))
	sh.hp = mini(int(sh.maxHp), int(sh.get("hp", 0)) + roundi(float(sh.maxHp) * float(K.get("pct", 0.2))))
	cx.sujo = true
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(ch))
	return {"ok": true, "hp": sh.hp, "maxHp": sh.maxHp}
