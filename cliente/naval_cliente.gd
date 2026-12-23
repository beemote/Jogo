extends Node
class_name NavalCliente
# O MEU BARCO NO APARELHO (como Obras.js / OpenWorldScene.js do HTML — summonBoat, enterBoat, exitBoat, driveBoat, barcoEvocar,
# barcoRetirar, obraBarcoColocar, winVeiculos). O SERVIDOR decide onde o barco está e se você está nele (servidor/naval_servidor.gd);
# aqui só desenha, dirige e pede:
#   • pergaminho de barco (mochila → "Construir na água"): a obra começa no ponto de água mais perto onde o casco cabe ("obra:iniciar")
#   • pronto na obra → o barco aparece lá e você já entra nele
#   • janela de Veículos (V no PC, botão no alto no celular): Chamar (portal na beira da água, construcao.evocarSeg s) / Retirar
#   • F perto do barco = entrar; navegando, F encostado na terra = desembarcar (você desce na terra firme e o barco fica parado)
#   • navegando: o herói some (o personagem não aparece em nenhum barco), o barco anda só na água (BCOL = 0) a
#     ships[].speed × (0,5 + 0,5 × velas/100); a posição vai ao servidor com { t, d, s } (os outros veem o barco)
#   • na barra do veículo: Sair e Retirar (cliente/ui/barra_habilidades.gd → veic)
# PARTE 2 (server/src/naval.js + Naval.js do HTML): navio de alguém do grupo perto → "Embarcar no navio de X (F)" abre os LUGARES (leme se o
# dono permitir, cada canhão, o radar, o convés); a bordo o herói some e vai junto com o navio; tripulante no leme manda a direção ao servidor
# (que repassa ao aparelho do dono); no canhão: Bala de canhão = mira na área de 180° à frente (segura/arrasta e solta, ou clica) — o servidor
# confere tudo e acha o alvo; dano no casco ("navio:dano"), naufrágio ("navio:afundou"), o navio dos outros afundando perto; Aceleração;
# janela do barco (canhões e radar instalados, casco, Kit de Reparo, lugares e tripulação).

signal mudou

const T := 32
var jogo: Jogo
var ship = null           # ch.ship (do servidor)
var barco = null          # ch.barcoEstacionado { x, y, d, dentro, desde }
var dentro := false
var feitos: Array = []
var tipo := ""            # tipo3 do barco fora (bote, pesqueiro, …)
var no: Barco             # o desenho do meu barco no mundo
var _evocando := false
var _andando := false
var _pedindo := false
var a_bordo = null        # no navio de outro jogador: { dono, donoNome, tipo, canhoes, posto }
var meu_posto := "leme"   # no MEU navio: leme / canhao / radar / conves (o servidor decide)
var trip := {}            # navio:tripulacao (o último)
var _remoto := {}         # tripulante no leme pilotando o MEU navio: { ix, iy, t }
var _remo_sig := ""
var _remo_t := 0
var acel_ate := 0
var acel_mult := 0.0
var mira: MiraCanhao
var radar: Radar
var _esperando := false

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

static func ships() -> Dictionary:
	return Dados.obter("items").get("ships", {})

func carregar(n) -> void:   # estado.naval (entrar no jogo) / barco:estado
	if not n is Dictionary:
		return
	ship = n.get("ship") if n.get("ship") is Dictionary else null
	barco = n.get("barco") if n.get("barco") is Dictionary else null
	feitos = n.get("feitos", []) if n.get("feitos") is Array else []
	tipo = str(n.get("tipo", "")) if ship else ""
	_desenhar()
	if n.get("dentro") and no:
		_por_dentro(true)
	mudou.emit()

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"barco:fora":   # o servidor tirou você do barco (teleporte): ele fica parado onde estava
			if d.get("barco") is Dictionary:
				barco = d.barco
			_por_dentro(false)
			_desenhar()
			mudou.emit()
		"navio:tripulacao":
			trip = d
			if a_bordo is Dictionary and d.get("dono") == a_bordo.dono:
				a_bordo.canhoes = int(d.get("canhoes", 0))
				if d.get("meu"):
					a_bordo.posto = str(d.meu)
			elif dentro and d.get("dono") == jogo.jid and d.get("meu"):
				meu_posto = str(d.meu)
			_barra()
			mudou.emit()
		"navio:fora":
			if a_bordo != null:
				jogo.avisar(str(d.get("motivo", "Você saiu do navio.")))
				_sair_bordo(d)
		"navio:remo":
			_remoto = {"ix": float(d.get("ix", 0)), "iy": float(d.get("iy", 0)), "t": Time.get_ticks_msec()}
		"navio:dano":
			if ship is Dictionary:
				ship.hp = int(d.get("hp", ship.get("hp", 0)))
			if no:
				TextoFlutuante.mostrar(no.get_parent(), no.position - Vector2(0, 30), "-%d casco" % int(d.get("dano", 0)), Color("#ffb37a"))
			jogo.avisar("%s acertou o seu navio com o canhão (−%d de casco)." % [d.get("nome", "?"), int(d.get("dano", 0))])
			mudou.emit()
		"navio:afundou":
			_afundou(d)
		"navio:afundouPerto":
			afundando(str(d.get("tipo", "")), Vector2(float(d.x), float(d.y)), str(d.get("d", "S")))
			jogo.avisar("O navio de %s afundou!" % d.get("nome", "?"))
		"barco:guardado":
			ship = null
			barco = null
			_por_dentro(false)
			_desenhar()
			jogo.avisar(str(d.get("motivo", "Seu barco voltou para a janela de Veículos.")))
			mudou.emit()

# ---------------------------------------------------------------- o desenho
func _desenhar() -> void:
	if barco == null or tipo == "":
		if no:
			no.get_parent().remove_child(no)
			no.queue_free()
			no = null
		return
	if no == null or no.tipo != tipo:
		if no:
			no.get_parent().remove_child(no)
			no.queue_free()
		no = Barco.new()
		no.name = "MeuBarco"
		no.montar(tipo)
		jogo.mundo.objetos.add_child(no)
	no.position = Vector2(float(barco.x), float(barco.y))
	if barco.get("d"):
		no.dir = str(barco.d)
	no.tocar("parado", true)

func _por_dentro(sim: bool) -> void:
	dentro = sim
	var h := jogo.heroi
	h.visible = not sim
	h.parado = sim
	h.collision_mask = 0 if sim else Mundo.CAMADA_MAPA
	if sim and no:
		h.por_em(no.position)
		h.boneco.dir = "down"
		h.boneco.tocar("idle", true)
	_barra()

# a barra do veículo (veicModo do HTML — parte 1: o meu barco)
func modo() -> Array:
	var VB: Dictionary = Dados.obter("game").get("veiculoBarra", {})
	if a_bordo is Dictionary:   # tripulante: o lugar vem do servidor
		match str(a_bordo.get("posto", "conves")):
			"canhao": return ["canhao", "lugares"]
			"radar": return ["lugares", "radar"]
			"leme": return ["lugares", "comando"]
		return ["lugares", "passageiro"]
	if not dentro:
		return []
	match meu_posto:
		"canhao":
			if int(ship.get("canhoes", 0)) > 0:
				return ["canhao", "lugares"]
		"radar": return ["lugares", "radar"]
		"conves": return ["lugares", "passageiro"]   # um tripulante está pilotando
	var l := []
	if not tipo in VB.get("aceleracao", {}).get("semBarcos", []):
		l.append("acelerar")
	l.append_array(["sair", "guardar", "lugares"])
	if not tipo in VB.get("semComando", []):
		l.append("comando")
	return l

func _barra() -> void:
	if jogo.combate and jogo.combate.barra:
		jogo.combate.barra.veiculo(modo())
	var ver := modo().has("radar")   # no radar (ou no leme sozinho com o radar instalado e o lugar vazio — postos.radarNoLemeSemNinguem)
	if not ver and dentro and meu_posto == "leme" and ship is Dictionary and ship.get("slots", {}).get("radar") == true and Dados.obter("game").get("naval", {}).get("postos", {}).get("radarNoLemeSemNinguem", true):
		ver = not (trip.get("postos") is Dictionary and trip.postos.get("radar"))
	if ver and radar == null:
		radar = Radar.new(self)
		radar.name = "Radar"
		jogo.hud.add_child(radar)
	elif not ver and radar:
		radar.queue_free()
		radar = null
	if mira and modo().find("canhao") < 0:
		mira.cancelar()

func acao(k: String) -> void:   # tocou numa habilidade da barra do veículo
	var hb: Dictionary = Dados.obter("game").get("veiculoBarra", {}).get("habilidades", {}).get(k, {})
	match k:
		"sair": sair()
		"guardar": retirar()
		"acelerar": acelerar()
		"canhao": mirar()
		"lugares": jogo._por_janela(JanelaLugares.new(jogo, str(a_bordo.dono) if a_bordo is Dictionary else jogo.jid))
		_:
			if hb.get("posto"):
				posto(str(hb.posto))
			else:
				jogo.avisar(str(hb.get("texto", "Dentro de veículo não dá para usar habilidades.")))

# ---------------------------------------------------------------- a água e a terra (no mapa do aparelho; o servidor confere com o dele)
func _mapa() -> Mapa:
	return jogo.mundo.mapa

func agua(x: float, y: float) -> bool:
	return _mapa().agua_aberta(x, y)

func terra(x: float, y: float) -> bool:
	return not _mapa().bloqueado(x, y) and not _mapa().agua_aberta(x, y)

func casco_cabe(x: float, y: float, t: String) -> bool:   # obraAguaOk do HTML: o casco inteiro em água navegável
	var c := NavalServidor.corpo(t)
	var dy := -c.y
	while dy <= c.y:
		var dx := -c.x
		while dx <= c.x:
			if not agua(x + dx, y + dy):
				return false
			dx += 12
		dy += 12
	return true

func agua_perto(p: Vector2, t: String, r: int) -> Variant:   # obraAguaPerto do HTML
	var tx := floori(p.x / T)
	var ty := floori(p.y / T)
	for k in r + 1:
		for dy in range(-k, k + 1):
			for dx in range(-k, k + 1):
				if maxi(absi(dx), absi(dy)) != k:
					continue
				var q := Vector2((tx + dx) * T + T / 2.0, (ty + dy) * T + T / 2.0)
				if casco_cabe(q.x, q.y, t):
					return q
	return null

func terra_perto(p: Vector2, r: int) -> Variant:   # landNear do HTML (prefere terra firme)
	var tx := floori(p.x / T)
	var ty := floori(p.y / T)
	var best = null
	var bd := INF
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := Vector2((tx + dx) * T + T / 2.0, (ty + dy) * T + T / 2.0)
			if not terra(q.x, q.y):
				continue
			var firme := 0
			for v in [Vector2(T, 0), Vector2(-T, 0), Vector2(0, T), Vector2(0, -T)]:
				if terra(q.x + v.x, q.y + v.y):
					firme += 1
			var d := Vector2(dx, dy).length() + (0.0 if firme >= 3 else 1000.0)
			if d < bd:
				bd = d
				best = q
	return best

func _livre(p: Vector2) -> bool:   # o casco (corpo) não entra na terra
	var c := NavalServidor.corpo(tipo) / 2
	for v in [Vector2.ZERO, Vector2(c.x, c.y), Vector2(-c.x, c.y), Vector2(c.x, -c.y), Vector2(-c.x, -c.y), Vector2(c.x, 0), Vector2(-c.x, 0), Vector2(0, c.y), Vector2(0, -c.y)]:
		if not agua(p.x + v.x, p.y + v.y):
			return false
	return true

# ---------------------------------------------------------------- navegando (driveBoat do HTML)
func velocidade() -> float:
	var S: Dictionary = ships().get(str(ship.get("type", "")), {}) if ship is Dictionary else {}
	var vel := float(S.get("speed", Barco.def(tipo).get("velocidade", 190)))
	var mult := 1.0 + (acel_mult if Time.get_ticks_msec() < acel_ate else 0.0)   # Aceleração +30%
	return vel * (0.5 + 0.5 * float(ship.get("velas", 100)) / 100.0) * mult if ship is Dictionary else vel * mult

func _physics_process(d: float) -> void:
	if a_bordo != null:
		_tick_bordo()
		return
	if not dentro or no == null or jogo.sala != null:
		return
	if jogo.heroi.pos().distance_to(no.position) > 4 * T:   # o jogo levou o herói para longe (viagem, evento, prisão): o barco fica parado
		_por_dentro(false)
		if barco is Dictionary:
			barco.dentro = false
		mudou.emit()
		return
	var v := Controles.vetor() if not Controles.travado else Vector2.ZERO
	if meu_posto != "leme":   # fora do leme: anda só se um tripulante estiver no leme (a direção dele vem do servidor); senão parado
		var vivo: bool = _remoto.size() > 0 and Time.get_ticks_msec() - int(_remoto.t) < 700
		v = Vector2(float(_remoto.ix), float(_remoto.iy)) if vivo else Vector2.ZERO
	var tam := minf(1.0, v.length())
	_andando = tam > 0.1
	if _andando:
		var passo := v.normalized() * velocidade() * tam * minf(d, 0.1)
		var p := no.position
		if _livre(p + passo):
			p += passo
		elif _livre(p + Vector2(passo.x, 0)):
			p += Vector2(passo.x, 0)
		elif _livre(p + Vector2(0, passo.y)):
			p += Vector2(0, passo.y)
		no.position = p
		no.dir = Barco.dir_de(v)
	no.tocar("navegando" if _andando else "parado")
	jogo.heroi.por_em(no.position)
	if barco is Dictionary:
		barco.x = roundi(no.position.x)
		barco.y = roundi(no.position.y)
		barco.d = no.dir

func pos_extra(m: Dictionary) -> void:   # junto da posição que vai ao servidor
	if dentro and no:
		m.barco = {"t": tipo, "d": no.dir, "s": "n" if _andando else "p"}

func corrigir(p: Vector2) -> void:   # pos:corrigir navegando: o barco volta para a última boa
	if dentro and no:
		no.position = p

# ---------------------------------------------------------------- F: entrar / desembarcar
func perto() -> Variant:
	if jogo.sala != null:
		return null
	if a_bordo != null:
		return {"role": "barco", "acao": "desembarcar"} if terra_perto(jogo.heroi.pos(), 4) != null else null
	if not dentro:
		var o = navio_perto()
		if o != null and (no == null or jogo.heroi.pos().distance_to(no.position) >= 2.8 * T + Barco.extra(tipo)):
			return o
	if no == null:
		return null
	if dentro:
		return {"role": "barco", "acao": "sair"} if terra_perto(no.position, NavalServidor.raio_descer_t(tipo)) != null else null
	if jogo.heroi.pos().distance_to(no.position) < 2.8 * T + Barco.extra(tipo):
		return {"role": "barco", "acao": "entrar"}
	return null

func dica(a: Dictionary) -> String:
	match a.acao:
		"sair", "desembarcar": return "Desembarcar (F)"
		"embarcar": return "Embarcar no navio de %s (F)" % a.nome
	return "Entrar no barco (F)"

func usar(a: Dictionary) -> void:
	match a.acao:
		"sair": sair()
		"desembarcar": desembarcar()
		"embarcar": jogo._por_janela(JanelaLugares.new(jogo, str(a.dono)))
		_: entrar()

func entrar() -> void:
	if _pedindo or dentro:
		return
	_pedindo = true
	var x := await Rede.pedir("barco:entrar")
	_pedindo = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	ship = x.ship
	barco.dentro = true
	if no:
		no.position = Vector2(float(x.x), float(x.y))
	meu_posto = "leme"
	_por_dentro(true)
	jogo.mandar_pos(true)
	jogo.avisar("Você está navegando (casco %d/%d). Encoste na terra ou no cais e aperte F para desembarcar." % [int(ship.get("hp", 0)), int(ship.get("maxHp", 0))])
	mudou.emit()

func sair() -> void:
	if _pedindo or not dentro or no == null:
		return
	var l = terra_perto(no.position, NavalServidor.raio_descer_t(tipo))
	if l == null:
		jogo.avisar("No meio do mar não dá: encoste na terra ou no cais.")
		return
	_pedindo = true
	var x := await Rede.pedir("barco:sair", {"x": l.x, "y": l.y})
	_pedindo = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	_desceu(x)
	jogo.avisar("Você desceu. O barco fica parado aqui: entre de novo com F (ou tocando nele); Retirar faz ele voltar para a janela de Veículos.")

func _desceu(x: Dictionary) -> void:
	if x.get("barco") is Dictionary:
		barco = x.barco
	_por_dentro(false)
	jogo.heroi.por_em(Vector2(float(x.x), float(x.y)))
	if no:
		no.tocar("parado", true)
	jogo.mandar_pos(true)
	mudou.emit()

# ---------------------------------------------------------------- janela de Veículos: chamar / retirar
func chamar(item: String) -> void:
	if _evocando or _pedindo:
		return
	if dentro or jogo.sala != null:
		jogo.avisar("Desça antes.")
		return
	if ship is Dictionary and ship.get("type") != item:
		jogo.avisar("Você já tem um veículo fora: retire ele antes (janela de Veículos).")
		return
	if barco != null:
		jogo.avisar("Seu barco já está na água.")
		return
	var t := Barco.tipo_do_navio(item)
	var w = agua_perto(jogo.heroi.pos(), t, 6)
	if w == null:
		jogo.avisar("Barco só pode ser invocado na beira da água (com espaço para ele).")
		return
	_evocando = true
	if ship == null:
		var u := await Rede.pedir("barco:usar", {"item": item})
		if u.has("erro"):
			_evocando = false
			jogo.avisar(str(u.erro))
			return
		ship = u.ship
		tipo = t
		mudou.emit()
	var seg := float(Dados.obter("game").get("construcao", {}).get("evocarSeg", 5))
	jogo.avisar("Chamando o barco… (%d s)" % int(seg))
	await get_tree().create_timer(seg).timeout
	var x := await Rede.pedir("barco:chamar", {"x": w.x, "y": w.y})
	_evocando = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	ship = x.ship
	tipo = str(x.tipo)
	barco = x.barco
	_desenhar()
	if no:   # sai do portal crescendo
		no.scale = Vector2(0.15, 0.15)
		no.modulate.a = 0
		var tw := no.create_tween().set_parallel()
		tw.tween_property(no, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(no, "modulate:a", 1.0, 0.9)
	jogo.avisar("O barco saiu do portal. Aperte F perto dele para entrar.")
	mudou.emit()

func retirar() -> void:
	if _pedindo or ship == null:
		return
	var m := {}
	if dentro:
		var l = terra_perto(no.position, NavalServidor.raio_descer_t(tipo)) if no else null
		if l == null:
			jogo.avisar("No meio do mar não dá: encoste na terra ou no cais.")
			return
		m = {"x": l.x, "y": l.y}
	_pedindo = true
	var x := await Rede.pedir("barco:guardar", m)
	_pedindo = false
	if x.has("desceu"):
		_desceu(x)
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	if ship is Dictionary and not ship.get("type") in feitos:
		feitos.append(ship.type)
	ship = null
	barco = null
	if no:   # entra no portal
		var velho := no
		no = null
		var tw := velho.create_tween().set_parallel()
		tw.tween_property(velho, "scale", Vector2(0.1, 0.1), float(Dados.obter("game").get("construcao", {}).get("guardarSeg", 1.5)))
		tw.tween_property(velho, "modulate:a", 0.0, float(Dados.obter("game").get("construcao", {}).get("guardarSeg", 1.5)))
		tw.chain().tween_callback(velho.queue_free)
	tipo = ""
	jogo.avisar("Barco retirado: voltou para a janela de Veículos.")
	mudou.emit()

# ---------------------------------------------------------------- a obra do barco (pergaminho) e o barco pronto
func iniciar_obra(item: String) -> void:
	if item in feitos or (ship is Dictionary and ship.get("type") == item):
		jogo.avisar("Esse barco já está na sua janela de Veículos: toque em Invocar perto da água.")
		jogo.abrir_janela("veiculos")   # dono 01/11 (HTML 8.464): já abre a janela V (o parceiro não achava o barco)
		return
	if dentro:
		jogo.avisar("Desembarque antes de começar a construção.")
		return
	if jogo.fazendas.obras.any(func(o): return o.get("kind") == "barco"):
		jogo.avisar("Você já tem um barco em construção. Termine ele primeiro.")
		return
	var t := Barco.tipo_do_navio(item)
	var w = agua_perto(jogo.heroi.pos(), t, 10)
	if w == null:
		jogo.avisar("Chegue na beira do mar ou de um lago (com espaço para o barco) para começar a construção.")
		return
	var x := await Rede.pedir("obra:iniciar", {"kind": "barco", "item": item, "x": roundi(w.x), "y": roundi(w.y)})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	jogo.fazendas.obras.append(x.obra)
	jogo.fazendas.desenhar()
	if is_instance_valid(jogo.janela):
		jogo.janela.fechar()
	jogo.avisar("Construção do %s começou! Chegue perto e aperte F para entregar os materiais da fase 1." % Barco.def(t).get("nome", "barco"))

func pronto(o: Dictionary, sh: Dictionary) -> void:   # a 3ª fase da obra terminou: o barco aparece e você já entra nele
	ship = sh
	tipo = Barco.tipo_do_navio(str(sh.get("type", "")))
	if not sh.type in feitos:
		feitos.append(sh.type)
	barco = {"x": int(o.x), "y": int(o.y), "d": "L", "dentro": false}
	_desenhar()
	if no:
		no.modulate.a = 0
		no.create_tween().tween_property(no, "modulate:a", 1.0, 0.7)
	jogo.avisar("%s pronto! Você já está nele — e ele entrou na sua janela de Veículos (%s)." % [Barco.def(tipo).get("nome", "Barco"), "botão Veículos" if Controles.toque else "V"])
	await get_tree().create_timer(0.8).timeout
	entrar()
	mudou.emit()

# ---------------------------------------------------------------- PARTE 2: o navio dos outros (tripulação)
func navio_perto() -> Variant:   # navio de outro jogador (que leva tripulação) perto de mim: { role, acao: embarcar, dono, nome }
	if not jogo.online or dentro or a_bordo != null:
		return null
	var N: Dictionary = Dados.obter("game").get("naval", {})
	var lim := float(N.get("embarcarTiles", 5)) * T
	var best = null
	var bd := INF
	for id in jogo.outros.jogadores:
		var o = jogo.outros.jogadores[id]
		if not o.bd is Dictionary or not o.no.visible or int(N.get("tripulacao", {}).get(str(o.bd.get("t", "")), 0)) <= 0:
			continue
		var d: float = (o.no.position - Vector2(0, Heroi.CAIXA.y / 2)).distance_to(jogo.heroi.pos())
		if d <= lim and d < bd:
			bd = d
			best = {"role": "barco", "acao": "embarcar", "dono": id, "nome": str(o.info.get("nome", "?"))}
	return best

func embarcar(dono: String, posto_q := "", k = null) -> void:
	var m := {"dono": dono}
	if posto_q != "":
		m.posto = posto_q
	if k != null:
		m.k = k
	var x := await Rede.pedir("navio:embarcar", m)
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	a_bordo = {"dono": str(x.dono), "donoNome": str(x.donoNome), "tipo": str(x.tipo), "canhoes": int(x.canhoes), "posto": str(x.posto)}
	var h := jogo.heroi
	h.visible = false
	h.parado = true
	h.collision_mask = 0
	h.por_em(Vector2(float(x.x), float(x.y)))
	_barra()
	jogo.avisar(str(x.aviso) if x.get("aviso") else "Você embarcou no %s de %s (%s)." % [Barco.def(str(x.tipo)).get("nome", "navio"), x.donoNome, {"leme": "no leme", "canhao": "num canhão", "radar": "no radar"}.get(str(x.posto), "no convés")])
	mudou.emit()

func _tick_bordo() -> void:   # a bordo: o herói vai junto com o navio do capitão (a posição de verdade é a do servidor)
	var o = jogo.outros.jogadores.get(str(a_bordo.dono))
	if o == null:
		jogo.avisar("O navio sumiu de vista: você desembarcou.")
		Rede.pedir("navio:desembarcar")
		_sair_bordo({})
		return
	jogo.heroi.por_em(o.no.position - Vector2(0, Heroi.CAIXA.y / 2))
	if str(a_bordo.get("posto", "")) == "leme":   # tripulante no leme: a direção vai ao servidor, que repassa ao aparelho do dono
		var v := Controles.vetor() if not Controles.travado else Vector2.ZERO
		var sig := "%.2f,%.2f" % [v.x, v.y]
		var agora := Time.get_ticks_msec()
		if sig != _remo_sig or agora - _remo_t > 250:
			_remo_sig = sig
			_remo_t = agora
			Rede.mandar_rapido("navio:remo", {"ix": snappedf(v.x, 0.01), "iy": snappedf(v.y, 0.01)})

func desembarcar() -> void:
	if a_bordo == null:
		return
	if terra_perto(jogo.heroi.pos(), 4) == null:
		jogo.avisar("Espere o navio encostar na terra ou no cais para desembarcar.")
		return
	var x := await Rede.pedir("navio:desembarcar")
	if x.has("erro"):
		jogo.avisar(str(x.erro))
	_sair_bordo(x)

func _sair_bordo(d: Dictionary) -> void:   # volta a andar a pé (o servidor diz onde: a terra mais perto)
	if a_bordo == null:
		return
	a_bordo = null
	var h := jogo.heroi
	h.visible = true
	h.parado = false
	h.collision_mask = Mundo.CAMADA_MAPA
	if d.get("x") != null and d.get("y") != null:
		h.por_em(Vector2(float(d.x), float(d.y)))
	_barra()
	jogo.mandar_pos(true)
	mudou.emit()

func posto(quer: String, k = null) -> void:   # trocar de lugar no navio (o meu ou o de quem estou a bordo)
	var m := {"posto": quer}
	if k != null:
		m.k = k
	var x := await Rede.pedir("navio:posto", m)
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	if a_bordo is Dictionary:
		a_bordo.posto = str(x.posto)
	else:
		meu_posto = str(x.posto)
	_barra()
	mudou.emit()

func acelerar() -> void:
	if _esperando:
		return
	_esperando = true
	var x := await Rede.pedir("veiculo:acelerar")
	_esperando = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		if x.get("recarga"):
			jogo.combate.barra.recarga("VEIC_ACELERAR", int(x.recarga))
		return
	acel_ate = Time.get_ticks_msec() + int(x.segundos) * 1000
	acel_mult = float(x.mult)
	jogo.combate.barra.recarga("VEIC_ACELERAR", int(x.recargaMs))
	jogo.avisar("Aceleração: +%d%% de velocidade por %d s (sobram %d)." % [roundi(acel_mult * 100), int(x.segundos), int(x.pocoes)])

# ---------------------------------------------------------------- o canhão: mira na área de 180° à frente do navio
func centro() -> Variant:   # de onde o canhão atira e para onde o navio aponta
	if a_bordo is Dictionary:
		var o = jogo.outros.jogadores.get(str(a_bordo.dono))
		return {"p": o.no.position - Vector2(0, Heroi.CAIXA.y / 2), "d": str(o.bd.get("d", "S")) if o.bd is Dictionary else "S"} if o else null
	return {"p": no.position, "d": no.dir} if no else null

func mirar() -> void:
	if is_instance_valid(mira):
		mira.cancelar()
		jogo.avisar("Bala de canhão: cancelado.")
		return
	if _esperando:
		return
	if centro() == null:
		return
	mira = MiraCanhao.new(self)
	mira.name = "MiraCanhao"
	jogo.mundo.objetos.add_child(mira)
	jogo.avisar("Bala de canhão: %s onde a bala cai (na área à frente do navio)." % ("toque" if Controles.toque else "clique"))

func disparar(p: Vector2) -> void:
	_esperando = true
	var x := await Rede.pedir("navio:disparo", {"ponto": {"x": roundi(p.x), "y": roundi(p.y)}})
	_esperando = false
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		if x.get("recarga"):
			jogo.combate.barra.recarga("VEIC_CANHAO", int(x.recarga))
		return
	jogo.combate.barra.recarga("VEIC_CANHAO", int(x.recargaMs))
	var de := Vector2(float(x.de.x), float(x.de.y))
	var ponto := Vector2(float(x.ponto.x), float(x.ponto.y))
	if no and not a_bordo and no.E.get("folhas", {}).has("atirando0"):   # o galeão atira pelo lado do ponto
		var f: Vector2 = NavalServidor.DIRV.get(no.dir, Vector2(0, 1))
		no.lado = 1 if f.cross(ponto - de) > 0 else 0
		no.tocar("atirando", true)
		no.acabou = func(): if no: no.tocar("parado", true)
	_bala(de, ponto, x.get("agua", false))
	if int(x.get("dano", 0)) > 0:
		TextoFlutuante.mostrar(jogo.mundo.objetos, ponto - Vector2(0, 24), "-%d" % int(x.dano), Color("#ffe38a"))
	jogo.avisar("Canhão: %s (munição: %d)." % ["a bala caiu na água" if x.get("agua") else ("o monstro afundou!" if x.get("morto") else "acertou! −%d" % int(x.dano)), int(x.municao)])

func _bala(de: Vector2, para: Vector2, agua: bool) -> void:   # a bala voa e cai (água ou impacto) — FX do barcos3.fx
	var FX: Dictionary = Barco.B().get("fx", {})
	var b := _fx(str(FX.get("bala", "")), de, 2.0, true)
	if b == null:
		_fx(str(FX.get("agua" if agua else "impacto", "")), para, 1.6)
		return
	var tw := b.create_tween()
	tw.tween_property(b, "position", para, clampf(de.distance_to(para) / 600.0, 0.15, 0.6))
	tw.tween_callback(func():
		b.queue_free()
		_fx(str(FX.get("agua" if agua else "impacto", "")), para, 1.6))

func _fx(id: String, p: Vector2, esc := 1.0, laco := false) -> AnimatedSprite2D:   # efeito do catálogo (folha em fila: frames × fw)
	var c = Dados.obter("assets_catalog").get("effects", {}).get(id)
	if not c is Dictionary or not ResourceLoader.exists("res://" + str(c.image)):
		return null
	var tex: Texture2D = load("res://" + str(c.image))
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", float(c.get("fps", 12)) if float(c.get("fps", 12)) > 1 else 8.0)
	sf.set_animation_loop("default", laco)
	for i in int(c.get("frames", 1)):
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = Rect2(i * float(c.fw), 0, float(c.fw), float(c.fh))
		sf.add_frame("default", a)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = sf
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * esc
	s.position = p
	s.z_index = 30
	jogo.mundo.objetos.add_child(s)
	s.play("default")
	if not laco:
		s.animation_finished.connect(s.queue_free)
	return s

# ---------------------------------------------------------------- naufrágio
func afundando(t: String, p: Vector2, d: String) -> void:   # o desenho do navio afundando (e some)
	if t == "" or Barco.def(t).is_empty():
		return
	var b := Barco.new()
	b.montar(t)
	b.dir = d
	b.position = p
	jogo.mundo.objetos.add_child(b)
	b.tocar("afundando", true)
	b.acabou = func(): b.create_tween().tween_interval(0.8).finished.connect(b.queue_free)

func _afundou(d: Dictionary) -> void:   # o MEU navio afundou (o servidor decidiu): a carga caiu boiando, acordo na terra mais perto
	if mira:
		mira.cancelar()
	var t := tipo
	var bx := Vector2(float(d.get("bx", 0)), float(d.get("by", 0)))
	if no:
		no.get_parent().remove_child(no)
		no.queue_free()
		no = null
	afundando(t, bx, str(d.get("d", "S")))
	ship = d.get("ship") if d.get("ship") is Dictionary else ship
	barco = null
	_por_dentro(false)
	jogo.heroi.por_em(Vector2(float(d.x), float(d.y)))
	jogo.mundo.centro = jogo.heroi.position
	jogo.mundo.atualizar(true)
	jogo.mandar_pos(true)
	jogo.avisar("%s Você foi resgatado na terra mais perto. Conserte o casco (Kit de Reparo) para chamar o barco de novo." % str(d.get("motivo", "O navio afundou!")))
	mudou.emit()

func kit(id: String) -> void:   # Kit de Reparo Naval (mochila)
	var x := await Rede.pedir("barco:kit", {"id": id})
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	if ship is Dictionary:
		ship.hp = int(x.hp)
	jogo.avisar("Casco reparado: %d/%d." % [int(x.hp), int(x.maxHp)])
	mudou.emit()

func slot(m: Dictionary) -> void:   # instalar/tirar canhão ou radar (janela do barco)
	var x := await Rede.pedir("barco:slot", m)
	if x.has("erro"):
		jogo.avisar(str(x.erro))
		return
	ship = x.ship
	if meu_posto == "canhao" and int(ship.get("canhoes", 0)) == 0:
		meu_posto = "leme"
	_barra()
	mudou.emit()

# ================================================================ a janela de Veículos (winVeiculos do HTML)
class JanelaVeiculos extends Janela:
	var jogo: Jogo
	func _init(j: Jogo) -> void:
		super("Veículos")
		jogo = j
	func _ready() -> void:
		super()
		jogo.naval.mudou.connect(func(): if is_instance_valid(self): atualizar())
		jogo.veiculos.mudou.connect(func(): if is_instance_valid(self): atualizar())
	func _linha(icone: String, ok: bool, titulo: String, info_t: String) -> HBoxContainer:   # o cartão de um veículo (ícone + textos)
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = ItensUI.icone(icone)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not ok:
			ic.modulate = Color(0.5, 0.5, 0.5, 0.45)
		linha.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(JanelasSocial._rot(titulo, Color.WHITE if ok else Tema.APAGADO))
		info.add_child(JanelasSocial._rot(info_t, Tema.APAGADO))
		linha.add_child(info)
		return linha
	func montar() -> void:
		var N: NavalCliente = jogo.naval
		var I: Dictionary = Dados.obter("items").get("items", {})
		var mn := int(Dados.obter("game").get("veiculosJanela", {}).get("esquecidoMin", 30))
		var VJ: Dictionary = Dados.obter("game").get("veiculosJanela", {})
		var regra := ("Parado e esquecido mais de %d min, ele volta sozinho." % mn) if VJ.get("voltaSozinho") != false else ("Dentro dele, Retirar é na hora; de longe, libera %d min depois que o último saiu (ele não some sozinho)." % int(VJ.get("retirarLongeMin", 10)))
		corpo.add_child(JanelasSocial._rot("Um veículo por vez. Terra: invoca na terra · Barco: invoca na beira da água. Sair (na barra do veículo, ou F) = você desce e ele fica parado; Retirar = ele some e volta para cá. " + regra, null, true))
		var V: VeiculosCliente = jogo.veiculos
		var fora: String = str(N.ship.get("type", "")) if N.ship is Dictionary else ""
		var fora_t: String = V.vehicle if V.vehicle != "" else (str(V.est.vid) if V.est is Dictionary else "")
		corpo.add_child(JanelasSocial._rot("Terra", Tema.OURO))
		for v in Dados.obter("game").get("vehicles", []):
			if v.id == "personagem":
				continue
			var vid: String = v.id
			var ok: bool = vid in V.liberados or vid == fora_t
			var item_icon := ""
			for k in I:
				if I[k].get("use") == "vehicle" and I[k].get("vehicle") == vid:
					item_icon = str(I[k].get("icon", ""))
					break
			var linha := _linha(item_icon, ok, "%s  Nv %d" % [v.name, int(v.get("level", 1))], "%d pacote(s) · velocidade ×%s%s" % [int(v.get("packages", 0)), str(v.get("speedMult", 1)), (" · %d passageiro(s)" % int(v.passageiros)) if v.get("passageiros") else ""])
			var est := "Leia o pergaminho deste veículo para liberar."
			if ok and vid == fora_t:
				est = "Você está nele" if V.vehicle == vid else "Parado no mapa"
			elif ok:
				est = "Outro veículo está fora" if fora_t != "" or fora != "" else "Pronto para invocar"
			linha.get_child(1).add_child(JanelasSocial._rot(est, Color8(0x9f, 0xe3, 0x9f) if ok and vid == fora_t else Tema.APAGADO, true))
			if ok and vid == fora_t:
				linha.add_child(JanelasSocial._bt("Retirar", func(): V.retirar(), false, "retirar_" + vid))
				if V.vehicle != vid:   # parado no mapa: Rastrear (a seta azul até ele — HTML 8.439)
					var rs: bool = jogo.guia.rastreio is Dictionary and jogo.guia.rastreio.get("tipo") == "terra"
					linha.add_child(JanelasSocial._bt("Parar" if rs else "Rastrear", func():
						jogo.guia.rastrear(null if rs else "terra")
						atualizar(), false, "rastrear_" + vid))
				linha.add_child(JanelasSocial._bt("Carga", func(): jogo._por_janela(VeiculosCliente.JanelaCarga.new(jogo, "vehicleCargo")), false, "carga_" + vid))
			elif ok:
				var b := JanelasSocial._bt("Invocar", func(): V.invocar(vid), true, "invocar_" + vid)
				b.disabled = fora_t != "" or fora != ""
				linha.add_child(b)
			corpo.add_child(linha)
		corpo.add_child(JanelasSocial._rot("Água", Tema.OURO))
		for id in NavalCliente.ships():
			var S: Dictionary = NavalCliente.ships()[id]
			var E := Barco.def(str(S.get("tipo3", "")))
			var ok: bool = id in N.feitos or id == fora
			var linha := HBoxContainer.new()
			linha.add_theme_constant_override("separation", 8)
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(36, 36)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = ItensUI.icone(str(I.get(id, {}).get("icon", "")))
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if not ok:
				ic.modulate = Color(0.5, 0.5, 0.5, 0.45)
			linha.add_child(ic)
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(JanelasSocial._rot("%s  Nv %d" % [E.get("nome", I.get(id, {}).get("name", id)), int(I.get(id, {}).get("level", 1))], Color.WHITE if ok else Tema.APAGADO))
			info.add_child(JanelasSocial._rot("casco %d%s%s" % [int(S.get("hp", 0)), (" · %d canhões" % int(S.cannonSlots)) if S.get("cannonSlots") else "", (" · %d pacote(s)" % int(S.packages)) if S.get("packages") else ""], Tema.APAGADO))
			var est := "Use o pergaminho e termine a construção na água para liberar."
			if ok and id == fora:
				est = "Você está nele" if N.dentro else ("Parado no mapa" if N.barco != null else "Fora, esperando ser chamado")
			elif ok:
				est = "Outro veículo está fora" if fora != "" else "Pronto para invocar"
			info.add_child(JanelasSocial._rot(est, Color8(0x9f, 0xe3, 0x9f) if ok and id == fora else Tema.APAGADO, true))
			linha.add_child(info)
			var it: String = id
			if ok and id == fora:
				if N.barco == null:
					linha.add_child(JanelasSocial._bt("Chamar", func(): N.chamar(it), true, "chamar_" + it))
				linha.add_child(JanelasSocial._bt("Retirar", func(): N.retirar(), false, "retirar_" + it))
				if N.barco != null and not N.dentro:   # parado no mapa: Rastrear (HTML 8.439)
					var rb: bool = jogo.guia.rastreio is Dictionary and jogo.guia.rastreio.get("tipo") == "barco"
					linha.add_child(JanelasSocial._bt("Parar" if rb else "Rastrear", func():
						jogo.guia.rastrear(null if rb else "barco")
						atualizar(), false, "rastrear_" + it))
			elif ok:
				var b := JanelasSocial._bt("Invocar", func(): N.chamar(it), true, "invocar_" + it)
				b.disabled = fora != "" or fora_t != ""
				linha.add_child(b)
			if ok and id == fora:
				linha.add_child(JanelasSocial._bt("Barco", func(): jogo._por_janela(JanelaBarco.new(jogo)), false, "barco_" + it))
			corpo.add_child(linha)

# ================================================================ os lugares do navio (winLugares do HTML)
class JanelaLugares extends Janela:
	var jogo: Jogo
	var dono := ""
	var info := {}
	func _init(j: Jogo, d: String) -> void:
		super("Lugares do navio")
		jogo = j
		dono = d
	func _ready() -> void:
		super()
		jogo.naval.mudou.connect(func(): if is_instance_valid(self): _carregar())
		_carregar()
	func _carregar() -> void:
		var x := await Rede.pedir("navio:lugares", {"dono": dono})
		info = x
		if is_instance_valid(self):
			atualizar()
	func montar() -> void:
		if info.is_empty():
			corpo.add_child(JanelasSocial._rot("Carregando…", null, true))
			return
		if info.has("erro"):
			corpo.add_child(JanelasSocial._rot(str(info.erro), Tema.APAGADO, true))
			return
		var P: Dictionary = info.postos
		var dentro: bool = info.get("meu") != null
		var N: NavalCliente = jogo.naval
		corpo.add_child(JanelasSocial._rot("%s de %s · tripulantes %d/%d" % [Barco.def(str(info.tipo)).get("nome", "Navio"), info.donoNome, int(P.tripulantes), int(P.vagas)], Tema.OURO))
		if dentro:
			corpo.add_child(JanelasSocial._rot("Você está: %s" % {"leme": "no leme", "canhao": "num canhão", "radar": "no radar", "conves": "no convés"}.get(str(info.meu), str(info.meu)), Tema.CIANO))
		var ir := func(q: String, k = null):
			if dentro:
				N.posto(q, k)
			else:
				N.embarcar(dono, q, k)
				fechar()
		var lm := "Leme — %s" % (P.leme if P.leme else "livre")
		var bl := JanelasSocial._bt(lm, func(): ir.call("leme"), info.meu != "leme", "lugar_leme")
		bl.disabled = not info.get("eDono", false) and not P.lemeLivre
		corpo.add_child(bl)
		for i in (P.canhao as Array).size():
			var k: int = i
			corpo.add_child(JanelasSocial._bt("Canhão %d — %s" % [i + 1, P.canhao[i] if P.canhao[i] else "livre"], func(): ir.call("canhao", k), true, "lugar_canhao_%d" % i))
		if P.temRadar:
			corpo.add_child(JanelasSocial._bt("Radar — %s" % (P.radar if P.radar else "livre"), func(): ir.call("radar"), true, "lugar_radar"))
		corpo.add_child(JanelasSocial._bt("Convés (tripulante)" if not dentro else "Ir para o convés", func(): ir.call("conves"), false, "lugar_conves"))
		if info.get("eDono", false):
			corpo.add_child(JanelasSocial._bt("Deixar a tripulação pilotar: %s" % ("SIM" if P.lemeLivre else "NÃO"), func():
				var x := await Rede.pedir("navio:permitirLeme", {"on": not P.lemeLivre})
				if x.has("erro"):
					jogo.avisar(str(x.erro))
				_carregar(), false, "permitir_leme"))

# ================================================================ a janela do barco (winBarco do HTML): casco, canhões, radar, porão
class JanelaBarco extends Janela:
	var jogo: Jogo
	func _init(j: Jogo) -> void:
		super("Barco")
		jogo = j
	func _ready() -> void:
		super()
		jogo.naval.mudou.connect(func(): if is_instance_valid(self): atualizar())
	func montar() -> void:
		var N: NavalCliente = jogo.naval
		var sh = N.ship
		if not sh is Dictionary:
			corpo.add_child(JanelasSocial._rot("Você não tem barco fora. Escolha um na janela de Veículos.", Tema.APAGADO, true))
			return
		var S: Dictionary = NavalCliente.ships().get(str(sh.type), {})
		var E := Barco.def(str(S.get("tipo3", "")))
		var sl: Dictionary = sh.get("slots", {}) if sh.get("slots") is Dictionary else {}
		var cs: Array = sl.get("canhoes", []) if sl.get("canhoes") is Array else []
		var hold: Array = jogo.itens.get("shipHold", []) if jogo.itens.get("shipHold") is Array else []
		corpo.add_child(JanelasSocial._rot("%s · casco %d/%d%s%s" % [E.get("nome", "Barco"), int(sh.get("hp", 0)), int(sh.get("maxHp", 0)), (" · canhões %d/%d" % [cs.count(true), cs.size()]) if cs.size() else "",
			(" · pacotes %d/%d" % [hold.size(), int(S.get("packages", 0))]) if int(S.get("packages", 0)) else ""], Tema.OURO))
		corpo.add_child(JanelasSocial._rot("O barco está na água." if N.barco != null else "O barco está fora, mas não na água: chame pela janela de Veículos.", null, true))
		for i in cs.size():
			var k: int = i
			corpo.add_child(JanelasSocial._bt("Canhão %d: %s" % [i + 1, "instalado (tirar)" if cs[i] else "vazio (instalar Canhão Naval)"], func(): N.slot({"canhao": k}), not cs[i], "slot_canhao_%d" % i))
		if S.get("radar"):
			corpo.add_child(JanelasSocial._bt("Radar: %s" % ("instalado (tirar)" if sl.get("radar") else "vazio (instalar Radar Naval)"), func(): N.slot({"radar": true}), not sl.get("radar"), "slot_radar"))
		if N.dentro and (cs.count(true) or sl.get("radar")):
			corpo.add_child(JanelasSocial._bt("Lugares do navio e tripulação", func(): jogo._por_janela(JanelaLugares.new(jogo, jogo.jid)), false, "lugares"))
		if int(S.get("packages", 0)) > 0:
			corpo.add_child(JanelasSocial._bt("Porão (pacotes)", func(): jogo._por_janela(VeiculosCliente.JanelaCarga.new(jogo, "shipHold")), false, "porao"))
		if E.get("porao", {}).get("tipo") == "peixe":
			corpo.add_child(JanelasSocial._bt("Porão de peixes (%d/%d)" % [(jogo.itens.get("boatFish", []) as Array).size(), int(E.porao.get("cap", 0))], func(): jogo._por_janela(VeiculosCliente.JanelaCarga.new(jogo, "boatFish")), false, "porao_peixe"))
		if int(sh.get("hp", 0)) < int(sh.get("maxHp", 0)):
			corpo.add_child(JanelasSocial._bt("Usar Kit de Reparo Naval (%d na mochila)" % Regras.contar(jogo.itens.get("inventory", []), "ITM_KIT_REPARO_NAVAL_v01"), func(): N.kit("ITM_KIT_REPARO_NAVAL_v01"), true, "kit"))
		corpo.add_child(JanelasSocial._rot("Cada Canhão Naval instalado é 1 lugar (1 jogador atira com ele); o leme é de quem dirige; sem ninguém no leme o navio não anda. Radar instalado = 1 lugar no radar: mostra os barcos por perto (aliado azul, inimigo vermelho).", Tema.APAGADO, true))

# ================================================================ a mira do canhão (navalMirar do HTML)
class MiraCanhao extends Node2D:
	var N: NavalCliente
	var ponto := Vector2.ZERO
	var _arrastando := false
	func _init(n: NavalCliente) -> void:
		N = n
		z_index = 40
	func _cfg() -> Array:
		var NC: Dictionary = Dados.obter("game").get("naval", {}).get("cannon", {})
		var VB: Dictionary = Dados.obter("game").get("veiculoBarra", {})
		return [float(NC.get("rangeTiles", 8)) * 32.0, float(VB.get("canhao", {}).get("raioImpactoTiles", 2.5)) * 32.0, deg_to_rad(float(VB.get("canhao", {}).get("anguloGraus", 180)) / 2.0)]
	func _ready() -> void:
		var c = N.centro()
		if c == null:
			queue_free()
			return
		var f: Vector2 = NavalServidor.DIRV.get(str(c.d), Vector2(0, 1)).normalized()
		ponto = c.p + f * _cfg()[0] * 0.6
	func dentro(c: Dictionary, p: Vector2) -> Vector2:   # o ponto preso na área (alcance e 180° à frente)
		var C := _cfg()
		var f: Vector2 = NavalServidor.DIRV.get(str(c.d), Vector2(0, 1)).normalized()
		var v: Vector2 = p - c.p
		if v.length() > C[0]:
			v = v.normalized() * C[0]
		var a: float = f.angle_to(v)
		var meio: float = C[2]
		if absf(a) > meio:
			v = f.rotated(signf(a) * meio) * v.length()
		return c.p + v
	func _process(_d: float) -> void:
		var c = N.centro()
		if c == null or N.modo().find("canhao") < 0:
			cancelar()
			return
		if not Controles.toque:
			ponto = dentro(c, get_global_mouse_position())
		else:
			ponto = dentro(c, ponto)
		queue_redraw()
	func _unhandled_input(e: InputEvent) -> void:
		var c = N.centro()
		if c == null:
			return
		if e is InputEventScreenTouch or e is InputEventScreenDrag:
			ponto = dentro(c, get_canvas_transform().affine_inverse() * e.position)
			if e is InputEventScreenTouch:
				if e.pressed:
					_arrastando = true
				elif _arrastando:
					_arrastando = false
					_atirar()
			get_viewport().set_input_as_handled()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not Controles.toque:
			ponto = dentro(c, get_global_mouse_position())
			_atirar()
			get_viewport().set_input_as_handled()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			cancelar()
			get_viewport().set_input_as_handled()
		elif e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			cancelar()
			get_viewport().set_input_as_handled()
	func _atirar() -> void:
		var p := ponto
		cancelar()
		N.disparar(p)
	func cancelar() -> void:
		if is_instance_valid(self) and not is_queued_for_deletion():
			queue_free()
		if N.mira == self:
			N.mira = null
	func _draw() -> void:
		var c = N.centro()
		if c == null:
			return
		var C := _cfg()
		var f: Vector2 = NavalServidor.DIRV.get(str(c.d), Vector2(0, 1)).normalized()
		var meio: float = C[2]
		var alc: float = C[0]
		var a0: float = f.angle() - meio
		var pts := PackedVector2Array([c.p])
		for k in 33:
			pts.append(c.p + Vector2.from_angle(a0 + 2 * meio * k / 32.0) * alc)
		draw_colored_polygon(pts, Color(1, 0.85, 0.4, 0.10))
		draw_polyline(pts + PackedVector2Array([c.p]), Color(1, 0.85, 0.4, 0.55), 2.0, true)
		draw_circle(ponto, C[1], Color(1, 0.35, 0.25, 0.18))
		draw_arc(ponto, C[1], 0, TAU, 40, Color(1, 0.45, 0.3, 0.9), 2.0, true)
		draw_line(ponto - Vector2(8, 0), ponto + Vector2(8, 0), Color.WHITE, 2.0)
		draw_line(ponto - Vector2(0, 8), ponto + Vector2(0, 8), Color.WHITE, 2.0)

# ================================================================ o radar (luneta): os barcos por perto — aliado (do grupo) azul, os outros vermelho
class Radar extends Control:
	const RAIO_TILES := 40.0
	var N: NavalCliente
	func _init(n: NavalCliente) -> void:
		N = n
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(132, 132)
		position = Vector2(12, 108)
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var c := size / 2
		var r := c.x - 4
		draw_circle(c, r + 3, Tema.BORDA)
		draw_circle(c, r, Color8(0x0b, 0x22, 0x2c, 0xe0))
		for k in [0.33, 0.66]:
			draw_arc(c, r * k, 0, TAU, 32, Color(0.4, 0.9, 0.7, 0.25), 1.0)
		draw_arc(c, r, 0, TAU, 48, Color(0.4, 0.9, 0.7, 0.7), 2.0, true)
		var eu: Vector2 = N.jogo.heroi.pos()
		var g = N.jogo.social.grupo if N.jogo.social else null
		var meus := []
		if g is Dictionary:
			for x in g.get("membros", []):
				meus.append(str(x.get("jid", "")))
		for id in N.jogo.outros.jogadores:
			var o = N.jogo.outros.jogadores[id]
			if not o.bd is Dictionary:
				continue
			var v: Vector2 = (o.no.position - eu) / (RAIO_TILES * 32.0)
			if v.length() > 1:
				continue
			draw_circle(c + v * r, 4, Color8(0x5a, 0xa8, 0xff) if id in meus else Color8(0xff, 0x4a, 0x4a))
		draw_circle(c, 3, Color.WHITE)
		var f := Nome.fonte(true)
		draw_string_outline(f, Vector2(6, 14), "Radar", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Tema.BORDA)
		draw_string(f, Vector2(6, 14), "Radar", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.CIANO)
