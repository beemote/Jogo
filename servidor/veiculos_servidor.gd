extends Node
class_name VeiculosServidor
# VEÍCULOS DE TERRA NO SERVIDOR (no HTML ficavam no aparelho: OpenWorldScene.js → toggleVehicle/veicEntrar/veicSair/veicGuardar, Obras.js →
# janela de Veículos; os passageiros em server/src/naval.js). Aqui o SERVIDOR decide:
#   • ch.veiculos = os liberados (pergaminho lido — veiculo:aprender); um veículo por vez (barco OU terra)
#   • invocar (veiculo:invocar): sai do portal na sua frente, sempre na terra (ch.veicEstacionado = { vid, x, y, desde }); nível do veículo
#   • entrar (perto, entrarTiles) → ch.vehicle; Sair = desce e ele fica parado onde está; Retirar = volta para a janela (de longe também;
#     a carga fica guardada nele); parado e esquecido game.json → veiculosJanela.esquecidoMin minutos volta sozinho
#   • dirigindo: "vis" leva o veículo (os outros veem) e o desgaste (game.json → vehicleWear.perTile por ladrilho, até min) sai da distância
#     que o SERVIDOR viu; o conserto é no Mestre de Montaria (servicos_servidor.gd)
#   • PASSAGEIROS (dono 18/10: "carroça no máximo 2, só gente do mesmo grupo entra, como no navio"): veiculo:embarcar/descer/passageiros;
#     a posição do passageiro é a de quem dirige
#   • CARGA E PORÃO (carga:mover): pacotes e peixes entre a mochila e a carga do veículo (packages), o porão do barco (ships[].packages) e o
#     porão de peixes do barco de pesca (barcos3.tipos[].porao) — perto do veículo/barco
const T := 32
var mundo: MundoServidor
var vivo: Vivo
var banco: Banco
var naval: NavalServidor
var social = null
var caronas := {}         # jid de quem dirige → [jid dos passageiros]

func _init(m: MundoServidor, v: Vivo, b: Banco, n: NavalServidor) -> void:
	mundo = m
	vivo = v
	banco = b
	naval = n

func _ready() -> void:
	var t := Timer.new()   # veículo parado e esquecido volta para a janela de Veículos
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
static func def(id) -> Dictionary:
	for v in G().get("vehicles", []):
		if v.get("id") == id and id != "personagem":
			return v
	return {}
static func VE() -> Dictionary:
	return G().get("veiculoEstacionar", {})

func estacionado(ch) -> Variant:
	var e = ch.get("veicEstacionado") if ch is Dictionary else null
	return e if e is Dictionary and def(e.get("vid")).size() else null

func dirigindo(cx) -> String:
	var v = cx.get("ch", {}).get("vehicle") if cx.get("ch") is Dictionary else null
	return str(v) if v is String and def(v).size() else ""

func _perto(cx: Dictionary, p: Vector2, tiles: float) -> bool:
	return cx.get("pos") is Dictionary and cx.pos.mapa == "mundo" and Vector2(float(cx.pos.x), float(cx.pos.y)).distance_to(p) <= tiles * T * float(NavalServidor.S().embarcarFolga) + T

# ---------------------------------------------------------------- posição (mundo_servidor.posicao)
func na_posicao(cx: Dictionary, novo: Dictionary, m: Dictionary) -> void:   # dirigindo: o veículo vai junto; o desgaste sai da distância andada
	var v := dirigindo(cx)
	if v == "" or novo.mapa != "mundo":
		return
	if m.get("veic") == v:
		novo.veic = v
	var ant = cx.get("pos")
	if ant is Dictionary and ant.mapa == "mundo":
		var d := Vector2(float(novo.x) - float(ant.x), float(novo.y) - float(ant.y)).length()
		if d > 0 and d < 900:
			var VW: Dictionary = G().get("vehicleWear", {})
			cx.ch.vehicleWear = maxf(float(VW.get("min", 0.6)), float(cx.ch.get("vehicleWear", 1)) - float(VW.get("perTile", 0.0004)) * d / T)
	for j in caronas.get(cx.jid, []):   # os passageiros vão junto
		var c = naval.por_jid(j)
		if c and c.get("pos") is Dictionary:
			c.pos = {"mapa": novo.mapa, "x": novo.x, "y": novo.y, "dir": novo.dir, "anim": "idle", "carona": cx.jid}
			if c.get("mov") is Dictionary:
				c.mov.ult = {"mapa": novo.mapa, "x": novo.x, "y": novo.y, "t": Time.get_ticks_msec()}
				c.mov.janela = []

func de_carona(cx: Dictionary) -> Variant:   # passageiro: a posição é a do veículo de quem dirige (chamado antes de tudo)
	if cx.get("carona") == null:
		return null
	var dono = naval.por_jid(cx.carona)
	if dono == null or dirigindo(dono) == "":
		descer(cx, "O veículo parou: você desceu.")
		return null
	return {"mapa": dono.pos.mapa, "x": dono.pos.x, "y": dono.pos.y, "dir": dono.pos.dir, "anim": "idle", "carona": dono.jid}

# ---------------------------------------------------------------- entrou / esquecido / saiu
func entrou(cx: Dictionary) -> void:
	var ch: Dictionary = cx.ch
	if ch.get("vehicle") and def(ch.vehicle).is_empty():
		ch.vehicle = null
	if ch.get("veicEstacionado") != null and estacionado(ch) == null:
		ch.veicEstacionado = null
	esquecido(cx)

func esquecido(cx: Dictionary) -> void:
	var ch = cx.get("ch")
	var e = estacionado(ch)
	var mn := float(G().get("veiculosJanela", {}).get("esquecidoMin", 30))
	if G().get("veiculosJanela", {}).get("voltaSozinho") == false:   # HTML 8.439: não volta mais sozinho
		return
	if e == null or mn <= 0 or agora() - int(e.get("desde", agora())) < mn * 60000:
		return
	ch.veicEstacionado = null
	cx.sujo = true
	Rede.avisar(cx.id, "veiculo:guardado", {"motivo": "Seu veículo ficou parado mais de %d minutos e voltou para a janela de Veículos." % int(mn)})

func saiu(cx: Dictionary) -> void:
	descer(cx, "saiu do jogo")
	encerrar(cx, "Quem dirigia saiu do jogo: você desceu.")

# ---------------------------------------------------------------- pedidos
const H := ["veiculo:invocar", "veiculo:entrar", "veiculo:sair", "veiculo:guardar", "veiculo:estado", "veiculo:embarcar", "veiculo:descer",
	"veiculo:passageiros", "carga:mover"]

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	match t:
		"veiculo:estado": return estado(cx)
		"veiculo:invocar": return _invocar(cx, m)
		"veiculo:entrar": return _entrar(cx)
		"veiculo:sair": return _sair(cx)
		"veiculo:guardar": return _guardar(cx)
		"veiculo:embarcar": return _embarcar(cx, m)
		"veiculo:descer":
			if not descer(cx, "Você desceu do veículo."):
				return {"erro": "Você não está de passageiro."}
			return {"ok": true, "x": cx.pos.x, "y": cx.pos.y}
		"veiculo:passageiros":
			var dono = naval.por_jid(cx.carona) if cx.get("carona") != null else cx
			return {"ok": true, "dono": dono.jid if dono else null, "lugares": lugares(dono) if dono else 0, "l": _lista(dono) if dono else []}
		"carga:mover": return _mover(cx, m)
	return {"erro": "Pedido desconhecido."}

func estado(cx: Dictionary) -> Dictionary:
	var ch: Dictionary = cx.ch
	return {"ok": true, "veiculos": ch.get("veiculos", []), "vehicle": dirigindo(cx), "est": estacionado(ch), "wear": float(ch.get("vehicleWear", 1)),
		"carga": ch.get("vehicleCargo", []) if ch.get("vehicleCargo") is Array else [], "carona": cx.get("carona")}

func _fora(cx: Dictionary) -> String:   # um veículo por vez (barco ou terra)
	var ch: Dictionary = cx.ch
	if ch.get("ship") is Dictionary and ch.ship.get("type"):
		return "Você já tem um veículo fora: retire ele antes (janela de Veículos)."
	return ""

func _invocar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var ch: Dictionary = cx.ch
	var vid := str(m.get("id", ""))
	var v := def(vid)
	if v.is_empty():
		return {"erro": "Veículo desconhecido."}
	if not vid in (ch.get("veiculos", []) if ch.get("veiculos") is Array else []):
		return {"erro": "Esse veículo ainda não foi liberado."}
	if cx.get("noBarco") or cx.get("aBordo") != null:
		return {"erro": "Desembarque antes."}
	if cx.get("carona") != null:
		return {"erro": "Você está de passageiro: F para descer antes."}
	if dirigindo(cx) != "":
		return {"erro": "Desça do veículo antes (F)."}
	var e := _fora(cx)
	if e != "":
		return {"erro": e}
	if int(ch.get("level", 1)) < int(v.get("level", 1)):
		return {"erro": "%s exige nível %d." % [v.name, int(v.level)]}
	var est = estacionado(ch)
	if est != null and est.vid != vid and ch.get("vehicleCargo") is Array and ch.vehicleCargo.size():
		return {"erro": "O %s ainda tem carga: tire antes de trocar." % def(est.vid).get("name", "outro veículo")}
	if not cx.get("pos") is Dictionary or cx.pos.mapa != "mundo":
		return {"erro": "Só no mundo aberto."}
	if not (m.get("x") is float or m.get("x") is int) or not (m.get("y") is float or m.get("y") is int):
		return {"erro": "Lugar inválido."}
	var p := Vector2(float(m.x), float(m.y))
	if not _perto(cx, p, (float(VE().get("aFrentePx", 48)) + 3 * T) / T) or not naval.terra(p.x, p.y):
		return {"erro": "Veículo de terra só aparece na terra."}
	ch.veicEstacionado = {"vid": vid, "x": roundi(p.x), "y": roundi(p.y), "desde": agora()}
	cx.sujo = true
	banco.registrar("veiculo:invocar", cx.conta.get("id"), cx.get("ip"), "%s: %s" % [cx.pers.nome, vid])
	return {"ok": true, "est": ch.veicEstacionado}

func _entrar(cx: Dictionary) -> Dictionary:
	var ch: Dictionary = cx.ch
	var e = estacionado(ch)
	if e == null:
		return {"erro": "Seu veículo não está no mapa."}
	if cx.get("noBarco") or cx.get("aBordo") != null or cx.get("carona") != null:
		return {"erro": "Desça antes."}
	var v := def(e.vid)
	if not _perto(cx, Vector2(float(e.x), float(e.y)), float(VE().get("entrarTiles", 2.5))):
		return {"erro": "Chegue mais perto: %s." % v.name}
	ch.vehicle = e.vid
	ch.veicEstacionado = null
	cx.pos = {"mapa": "mundo", "x": float(e.x), "y": float(e.y), "dir": cx.pos.get("dir", "down"), "anim": "idle", "veic": e.vid}
	if cx.get("mov") is Dictionary:
		cx.mov.ult = {"mapa": "mundo", "x": cx.pos.x, "y": cx.pos.y, "t": Time.get_ticks_msec()}
		cx.mov.janela = []
	cx.sujo = true
	banco.registrar("veiculo:entrar", cx.conta.get("id"), cx.get("ip"), "%s: %s" % [cx.pers.nome, e.vid])
	return {"ok": true, "vehicle": e.vid, "x": e.x, "y": e.y, "wear": float(ch.get("vehicleWear", 1))}

func _sair(cx: Dictionary) -> Dictionary:   # desce e o veículo fica parado onde está
	var ch: Dictionary = cx.ch
	var v := dirigindo(cx)
	if v == "":
		return {"erro": "Você não está dirigindo."}
	if def(v).get("voa") and not naval.terra(float(cx.pos.x), float(cx.pos.y)):   # montaria voadora: só pousa em terra firme
		return {"erro": "Pouse em terra firme para descer."}
	ch.veicEstacionado = {"vid": v, "x": roundi(float(cx.pos.x)), "y": roundi(float(cx.pos.y)), "desde": agora()}
	ch.vehicle = null
	cx.pos.erase("veic")
	encerrar(cx, "%s desceu do veículo: você desceu também." % cx.pers.nome)
	cx.sujo = true
	return {"ok": true, "est": ch.veicEstacionado}

func _guardar(cx: Dictionary) -> Dictionary:   # Retirar: some e volta para a janela (de longe também); a carga fica guardada nele
	var ch: Dictionary = cx.ch
	var v := dirigindo(cx)
	if v == "" and estacionado(ch) == null:
		return {"erro": "Nenhum veículo fora."}
	if v == "" and naval != null:   # de longe (HTML 8.439): só depois de retirarLongeMin minutos parado
		var falta: int = naval._retirar_longe_falta(estacionado(ch))
		if falta > 0:
			return {"erro": "Retirar de longe libera em %d min (ou monte nele e retire na hora)." % ceili(falta / 60000.0)}
	if v != "" and def(v).get("voa") and not naval.terra(float(cx.pos.x), float(cx.pos.y)):
		return {"erro": "Pouse em terra firme para retirar."}
	if v != "":
		encerrar(cx, "%s retirou o veículo: você desceu." % cx.pers.nome)
		cx.pos.erase("veic")
	var nome: String = def(v if v != "" else ch.veicEstacionado.vid).get("name", "Veículo")
	ch.vehicle = null
	ch.veicEstacionado = null
	cx.sujo = true
	return {"ok": true, "nome": nome, "carga": (ch.vehicleCargo as Array).size() if ch.get("vehicleCargo") is Array else 0}

# ---------------------------------------------------------------- passageiros
func lugares(dono) -> int:
	return maxi(0, int(def(dirigindo(dono)).get("passageiros", 0))) if dono is Dictionary else 0

func _lista(dono: Dictionary) -> Array:
	var out := []
	for j in caronas.get(dono.jid, []):
		var c = naval.por_jid(j)
		if c:
			out.append({"id": c.jid, "nome": c.pers.nome})
	return out

func avisar_veic(dono: Dictionary) -> void:
	var msg := {"dono": dono.jid, "donoNome": dono.pers.nome, "veic": dirigindo(dono), "lugares": lugares(dono), "l": _lista(dono)}
	Rede.avisar(dono.id, "veiculo:passageiros", msg)
	for x in msg.l:
		var c = naval.por_jid(x.id)
		if c:
			Rede.avisar(c.id, "veiculo:passageiros", msg)

func descer(cx: Dictionary, motivo: String) -> bool:
	var d = cx.get("carona")
	if d == null:
		return false
	cx.carona = null
	var P: Array = caronas.get(d, [])
	P.erase(cx.jid)
	if P.is_empty():
		caronas.erase(d)
	if cx.get("pos") is Dictionary:
		cx.pos.erase("carona")
		if cx.get("mov") is Dictionary:   # desceu onde o veículo estava: não conta como salto
			cx.mov.ult = {"mapa": cx.pos.mapa, "x": cx.pos.x, "y": cx.pos.y, "t": Time.get_ticks_msec()}
			cx.mov.janela = []
	if mundo.conexoes.has(cx.id):
		Rede.avisar(cx.id, "veiculo:fora", {"motivo": motivo, "x": cx.pos.x if cx.get("pos") is Dictionary else null, "y": cx.pos.y if cx.get("pos") is Dictionary else null})
	var dono = naval.por_jid(d)
	if dono:
		avisar_veic(dono)
	return true

func encerrar(dono: Dictionary, motivo: String) -> void:
	for j in caronas.get(dono.jid, []).duplicate():
		var c = naval.por_jid(j)
		if c:
			descer(c, motivo)
	caronas.erase(dono.jid)

func _embarcar(cx: Dictionary, m: Dictionary) -> Dictionary:   # entrar como passageiro no veículo de terra de alguém do grupo
	var dono = naval.por_jid(m.get("dono", ""))
	if dono == null or dono.jid == cx.jid:
		return {"erro": "Veículo não encontrado."}
	if cx.get("carona") != null or cx.get("aBordo") != null:
		return {"erro": "Você já está dentro de um veículo."}
	if dirigindo(cx) != "" or cx.get("noBarco"):
		return {"erro": "Desça do seu veículo antes."}
	var v := def(dirigindo(dono))
	if v.is_empty():
		return {"erro": "%s não está dirigindo um veículo." % dono.pers.nome}
	if not _perto(cx, Vector2(float(dono.pos.x), float(dono.pos.y)), float(VE().get("entrarTiles", 2.5))):
		return {"erro": "Chegue mais perto do veículo."}
	var n := lugares(dono)
	if n <= 0:
		return {"erro": "%s não leva passageiros." % v.name}
	if not (social and social.mesmo_grupo(cx.pers.id, dono.pers.id)):
		return {"erro": "Só quem é do grupo de %s pode entrar no veículo dele." % dono.pers.nome}
	var P: Array = caronas.get(dono.jid, [])
	if P.size() >= n:
		return {"erro": "%s está cheio (%d passageiro%s)." % [v.name, n, "s" if n > 1 else ""]}
	P.append(cx.jid)
	caronas[dono.jid] = P
	cx.carona = dono.jid
	var p = de_carona(cx)
	if p is Dictionary:
		cx.pos = p
		if cx.get("mov") is Dictionary:
			cx.mov.ult = {"mapa": p.mapa, "x": p.x, "y": p.y, "t": Time.get_ticks_msec()}
			cx.mov.janela = []
	banco.registrar("veiculo:embarcar", cx.conta.get("id"), cx.get("ip"), "%s entrou no %s de %s (%d/%d)" % [cx.pers.nome, v.id, dono.pers.nome, P.size(), n])
	avisar_veic(dono)
	return {"ok": true, "dono": dono.jid, "donoNome": dono.pers.nome, "veic": v.id, "nome": v.name, "lugares": n, "x": dono.pos.x, "y": dono.pos.y}

# ---------------------------------------------------------------- carga do veículo e porões do barco
func _cap(cx: Dictionary, lugar: String) -> int:
	var ch: Dictionary = cx.ch
	match lugar:
		"vehicleCargo":
			var v := dirigindo(cx)
			var e = estacionado(ch)
			return int(def(v if v != "" else (e.vid if e != null else "")).get("packages", 0))
		"shipHold":
			return int(NavalServidor.def_navio(ch).get("packages", 0))
		"boatFish":
			var P: Dictionary = G().get("barcos3", {}).get("tipos", {}).get(NavalServidor.tipo3(ch), {}).get("porao", {})
			return int(P.get("cap", 0)) if P.get("tipo") == "peixe" else 0
	return 0

func _perto_do(cx: Dictionary, lugar: String) -> bool:
	var ch: Dictionary = cx.ch
	if lugar == "vehicleCargo":
		if dirigindo(cx) != "":
			return true
		var e = estacionado(ch)
		return e != null and _perto(cx, Vector2(float(e.x), float(e.y)), 3.0)
	if cx.get("noBarco"):
		return true
	var b = naval.estacionado(ch)
	return b != null and _perto(cx, Vector2(float(b.x), float(b.y)), 3.0 + NavalServidor.extra(NavalServidor.tipo3(ch)) / T)

# carga:mover { de: inventory|vehicleCargo|shipHold|boatFish, idx, para } — só pacotes e peixes (no porão de peixes, só peixe)
func _mover(cx: Dictionary, m: Dictionary) -> Dictionary:
	var L := ["inventory", "vehicleCargo", "shipHold", "boatFish"]
	var de := str(m.get("de", ""))
	var para := str(m.get("para", ""))
	if not de in L or not para in L or de == para or (de != "inventory" and para != "inventory"):
		return {"erro": "Lugar inválido."}
	var fora := de if de != "inventory" else para
	if _cap(cx, fora) <= 0:
		return {"erro": "Esse veículo/barco não leva carga aqui."}
	if not _perto_do(cx, fora):
		return {"erro": "Chegue perto do veículo/barco."}
	var ch: Dictionary = cx.ch
	var arr = ch.get(de)
	var i := int(m.get("idx", -1)) if (m.get("idx") is int or m.get("idx") is float) else -1
	if not arr is Array or i < 0 or i >= arr.size() or not arr[i] is Dictionary:
		return {"erro": "Nada aí."}
	var s: Dictionary = arr[i]
	if not ChaoServidor.pode(s.id) or (fora == "boatFish" and not Dados.tabelas.items.items.get(s.id, {}).get("fish")):
		return {"erro": "Aí só vão pacotes e peixes." if fora != "boatFish" else "No porão de peixes só vão peixes."}
	if para == "inventory":
		var lv := -1
		for k in ch.inventory.size():
			if ch.inventory[k] == null:
				lv = k
				break
		if lv < 0:
			return {"erro": "Mochila cheia."}
		arr.remove_at(i)
		ch.inventory[lv] = s
	else:
		if not ch.get(para) is Array:
			ch[para] = []
		if ch[para].size() >= _cap(cx, para):
			return {"erro": "Cheio (%d/%d)." % [ch[para].size(), _cap(cx, para)]}
		arr[i] = null
		ch[para].append(s)
	cx.sujo = true
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(ch))
	return {"ok": true, "vehicleCargo": ch.get("vehicleCargo", []), "shipHold": ch.get("shipHold", []), "boatFish": ch.get("boatFish", [])}
