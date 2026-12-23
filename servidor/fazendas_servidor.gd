extends Node
class_name FazendasServidor
# FAZENDAS, CONSTRUÇÕES (OBRAS) E LEILÃO DE FAZENDAS — portado de server/src/fazendas.js do HTML (S6; regras: docs/SISTEMAS_JULGAMENTO_BARCOS_FAZENDAS.md §3).
#   • OBRAS (barco e fazenda): obra:iniciar tira o pergaminho (confere o certo e que o terreno não encosta noutra fazenda/obra); obra:entregar
#     tira os materiais da fase (game.json → construcao) e passa de fase; na 3ª o barco fica pronto (ch.ship) ou a fazenda nasce no registro.
#   • REGISTRO (tabela fazendas): dono, lugar, tamanho, autorizados, quadras, taxa. Todos recebem a lista ("fazenda:lista" / "fazenda:mudou").
#     O personagem do dono guarda a cópia em ch.homes (o servidor reconcilia).
#   • TAXA SEMANAL (fazenda:taxa); vencido o prazo, a fazenda é perdida e o MESMO pergaminho volta (mochila ou banco), mesmo offline.
#   • LEILÃO: lote com lance mínimo e duração; o lance guarda o ouro no servidor (quem é superado recebe de volta); o dono aceita o maior →
#     numa transação a fazenda muda de dono e o ouro (menos a taxa) vai ao vendedor; sem decisão, o lance volta.
# Personagem offline (lance superado, fazenda perdida, comprador) é mudado direto no banco (mexer).

const DIA := 86400000
var banco: Banco
var mundo: MundoServidor
var vivo: Vivo
var correio = null   # CorreioServidor: o pergaminho da obra vencida vai pelo Correio quando a mochila está cheia
var _id_rx := RegEx.create_from_string("^[A-Za-z0-9_:-]{1,60}$")

func _init(b: Banco, m: MundoServidor, v: Vivo) -> void:
	banco = b
	mundo = m
	vivo = v

func _ready() -> void:
	var t := Timer.new()   # relógio: taxa vencida, leilão sem decisão, barco não terminado
	t.wait_time = 60.0
	t.timeout.connect(func():
		vencer()
		for cx in online():
			expirar_obras(cx))
	add_child(t)
	t.start()

static func F() -> Dictionary:
	return Dados.tabelas.get("farm", {})
static func G() -> Dictionary:
	return Dados.tabelas.get("game", {})
static func I() -> Dictionary:
	return Dados.tabelas.items.items
static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)
static func L() -> Dictionary:
	var l := {"distanciaObraPx": 2600}
	l.merge(Dados.obter("servidor").get("fazendas", {}), true)
	return l

func online() -> Array:
	return mundo.conexoes.values().filter(func(c): return c.get("pers") != null and c.get("ch") is Dictionary)

func por_id(pid) -> Variant:
	for c in online():
		if int(c.pers.id) == int(pid):
			return c
	return null

func todos(t: String, msg: Dictionary) -> void:
	for o in online():
		Rede.avisar(o.id, t, msg)

# muda o personagem (online: na memória e gravado já; offline: direto no banco). f(ch) devolve false para desistir
func mexer(pid, f: Callable) -> bool:
	var cx = por_id(pid)
	if cx != null:
		if f.call(cx.ch) == false:
			return false
		vivo.gravar(cx)
		Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
		return true
	var r = banco.linha("SELECT dados, nivel FROM personagens WHERE id = ?", [int(pid)])
	if not r is Dictionary:
		return false
	var d = JSON.parse_string(r.dados) if r.dados is String else null
	if not d is Dictionary or not d.get("character") is Dictionary:
		return false
	if f.call(d.character) == false:
		return false
	return banco.executar("UPDATE personagens SET dados = ?, atualizado = ? WHERE id = ?", [JSON.stringify(d), Banco.agora(), int(pid)])

# ---------------------------------------------------------------- registro
func ler(r) -> Variant:
	if not r is Dictionary:
		return null
	var d = JSON.parse_string(str(r.dados)) if r.get("dados") else {}
	var f: Dictionary = d if d is Dictionary else {}
	f.merge({"id": r.id, "kind": r.kind, "x": int(r.x), "y": int(r.y), "size": int(r.size), "ownerId": "p%d" % int(r.donoId), "ownerNick": r.donoNome, "donoId": int(r.donoId)}, true)
	return f

func todas() -> Array:
	return banco.linhas("SELECT * FROM fazendas").map(ler)

func fazenda(id) -> Variant:
	return ler(banco.linha("SELECT * FROM fazendas WHERE id = ?", [str(id)]))

func salvar(f: Dictionary) -> void:
	var resto := {}
	for k in f:
		if not k in ["id", "kind", "x", "y", "size", "ownerId", "ownerNick", "donoId", "cells"]:
			resto[k] = f[k]
	banco.executar("INSERT INTO fazendas (id, donoId, donoNome, kind, x, y, size, dados, criado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(id) DO UPDATE SET donoId = excluded.donoId, donoNome = excluded.donoNome, dados = excluded.dados",
		[f.id, int(f.donoId), f.ownerNick, f.kind, int(f.x), int(f.y), int(f.size), JSON.stringify(resto), int(f.get("criadaEm", agora()))])

static func pub(f: Dictionary) -> Dictionary:
	var o := f.duplicate(true)
	o.erase("donoId")
	return o

func avisar(id, f) -> void:
	todos("fazenda:mudou", {"id": id, "f": pub(f) if f is Dictionary else null})

func minhas(pid) -> Array:
	return todas().filter(func(f): return int(f.donoId) == int(pid))

# a cópia do dono (homes): identidade do servidor, células do aparelho; extra(ch) muda mais coisas junto
func sincronizar_homes(pid, extra := Callable()) -> bool:
	var lista := minhas(pid)
	return mexer(pid, func(c):
		var antes := {}
		for h in c.get("homes", []) if c.get("homes") is Array else []:
			if h is Dictionary:
				antes[h.get("id")] = h
		var novas := []
		for f in lista:
			var h2 := pub(f)
			h2.cells = antes.get(f.id, {}).get("cells", {})
			novas.append(h2)
		c.homes = novas
		if extra.is_valid():
			return extra.call(c)
		return true)

# nenhuma fazenda nem obra a menos de 1 tile (a cerca)
func encosta(x: int, y: int, n: int, ignorar = null, obra_ignorar = null) -> bool:
	var bate := func(h) -> bool: return x - 1 < int(h.x) + int(h.size) + 1 and x + n + 1 > int(h.x) - 1 and y - 1 < int(h.y) + int(h.size) + 1 and y + n + 1 > int(h.y) - 1
	for h in todas():
		if h.id != ignorar and bate.call(h):
			return true
	for c in online():
		for o in c.ch.get("obras", []) if c.ch.get("obras") is Array else []:
			if o.get("kind") == "fazenda" and o.get("id") != obra_ignorar and bate.call(o):
				return true
	return false

static func pergaminho_de(kind) -> Variant:
	var p = F().get("pergaminhos", {}).get(kind)
	if p:
		return p
	for k in I():
		if I()[k].get("use") == "claimPlot" and I()[k].get("plot") == kind:
			return k
	return null

static func devolver_item(c: Dictionary, id) -> void:   # mochila; cheia → banco
	if Regras.cabe(Dados.tabelas, c.get("inventory", []), id, 1):
		Regras.por(Dados.tabelas, c.inventory, id, 1)
		return
	if not c.get("bankItems") is Array:
		c.bankItems = []
	var k: int = c.bankItems.find(null)
	if k >= 0:
		c.bankItems[k] = {"id": id, "qty": 1}
	else:
		c.bankItems.append({"id": id, "qty": 1})

static func _novo_id(p: String) -> String:
	return p + String.num_int64(agora(), 36) + String.num_int64(randi() % 1679616, 36)

# ---------------------------------------------------------------- o pedido
func tratar(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	if m.get("id") != null and not _id_rx.search(str(m.id)):
		return {"erro": "Pedido inválido."}
	var f := Callable(self, "_" + str(m.get("t", "")).replace(":", "_"))
	if not f.is_valid():
		return {"erro": "Pedido desconhecido."}
	return f.call(cx, m)

func _obra_iniciar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var item := str(m.get("item", ""))
	var def: Dictionary = I().get(item, {})
	var kind := "barco" if str(m.get("kind")) == "barco" else "fazenda"
	var obras: Array = cx.ch.get("obras", []) if cx.ch.get("obras") is Array else []
	if Regras.contar(cx.ch.inventory, item) < 1:
		return {"erro": "Você não tem esse pergaminho."}
	var x := roundi(float(m.get("x", NAN)))
	var y := roundi(float(m.get("y", NAN)))
	if is_nan(float(m.get("x", NAN))) or is_nan(float(m.get("y", NAN))):
		return {"erro": "Lugar inválido."}
	var o := {}
	if kind == "barco":
		var tipo = Dados.tabelas.items.get("ships", {}).get(item, {}).get("tipo3")
		if not tipo:
			return {"erro": "Isso não é pergaminho de barco."}
		if obras.any(func(z): return z.get("kind") == "barco"):
			return {"erro": "Você já tem um barco em construção. Termine ele primeiro."}
		o = {"id": _novo_id("obra"), "kind": kind, "ship": item, "tipo": tipo, "x": x, "y": y, "fase": 1, "entregue": {}, "criadaEm": agora()}
	else:
		var P = F().get("plots", {}).get(def.get("plot"))
		if def.get("use") != "claimPlot" or not P is Dictionary:
			return {"erro": "Isso não é pergaminho de fazenda."}
		var n := int(P.size)
		if encosta(x, y, n):
			return {"erro": "Já tem uma fazenda (ou uma construção) aqui. Ande para um espaço livre."}
		o = {"id": _novo_id("obra"), "kind": kind, "plot": def.plot, "scroll": item, "x": x, "y": y, "size": n, "area": str(m.get("area", "")).left(40) if m.get("area") else null,
			"guildId": m.get("guildId") if P.get("guilda") else null, "fase": 1, "entregue": {}, "criadaEm": agora()}
	var c := Vector2(o.x, o.y) if kind == "barco" else Vector2((o.x + o.size / 2.0) * 32, (o.y + o.size / 2.0) * 32)
	var p = cx.get("pos")
	if p is Dictionary and c.distance_to(Vector2(float(p.x), float(p.y))) > float(L().distanciaObraPx):
		return {"erro": "Longe demais."}
	if not Regras.tirar(cx.ch.inventory, item, 1):
		return {"erro": "A mochila mudou: tente de novo."}
	if not cx.ch.get("obras") is Array:
		cx.ch.obras = []
	cx.ch.obras.append(o)
	vivo.gravar(cx)
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	banco.registrar("obra:iniciar", cx.conta.get("id"), cx.get("ip"), "%s: %s %s em %d,%d" % [cx.pers.nome, kind, o.get("tipo", o.get("plot")), o.x, o.y])
	return {"ok": true, "obra": o}

func _obra_entregar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var ob = null
	for x in cx.ch.get("obras", []) if cx.ch.get("obras") is Array else []:
		if x.get("id") == m.get("id"):
			ob = x
	if ob == null:
		return {"erro": "Construção não encontrada."}
	var cons: Dictionary = G().get("construcao", {})
	var def = cons.get("barcos", {}).get(ob.get("tipo")) if ob.kind == "barco" else cons.get("fazendas", {}).get(ob.get("plot"))
	var fases: Array = def.get("fases", []) if def is Dictionary else []
	if int(ob.fase) - 1 >= fases.size():
		return {"erro": "Construção inválida."}
	var fase: Dictionary = fases[int(ob.fase) - 1]
	var c := Vector2(float(ob.x), float(ob.y)) if ob.kind == "barco" else Vector2((float(ob.x) + float(ob.size) / 2) * 32, (float(ob.y) + float(ob.size) / 2) * 32)
	var p = cx.get("pos")
	if p is Dictionary and c.distance_to(Vector2(float(p.x), float(p.y))) > (600.0 if ob.kind == "barco" else (float(ob.size) / 2 + 6) * 32):
		return {"erro": "Chegue perto da construção para entregar os materiais."}
	var ch: Dictionary = cx.ch
	if not ob.get("entregue") is Dictionary:
		ob.entregue = {}
	var deu := 0
	var tirou := {}
	for id in fase:
		var falta := int(fase[id]) - int(ob.entregue.get(id, 0))
		var n := mini(falta, Regras.contar(ch.inventory, id))
		if n > 0 and Regras.tirar(ch.inventory, id, n):
			ob.entregue[id] = int(ob.entregue.get(id, 0)) + n
			tirou[id] = n
			deu += n
	if deu == 0:
		return {"erro": "Você não tem nenhum dos materiais que faltam."}
	var pronto = null
	var farm = null
	var ship = null
	if fase.keys().all(func(id): return int(ob.entregue.get(id, 0)) >= int(fase[id])):
		if int(ob.fase) < 3:
			ob.fase = int(ob.fase) + 1
			ob.entregue = {}
		else:
			if ob.kind == "fazenda":
				var T: Dictionary = F().get("taxa", {"cicloDias": 7})
				farm = {"id": _novo_id("faz"), "kind": ob.plot, "x": int(ob.x), "y": int(ob.y), "size": int(ob.size), "area": ob.get("area"), "v2": true, "ownerId": "p%d" % int(cx.pers.id),
					"ownerNick": cx.pers.nome, "donoId": int(cx.pers.id), "auth": [], "guildId": ob.get("guildId"), "criadaEm": agora(), "taxaVence": agora() + int(T.get("cicloDias", 7)) * DIA}
				if encosta(farm.x, farm.y, farm.size, null, ob.id):
					for id in tirou:   # desfaz: o terreno foi ocupado
						Regras.por(Dados.tabelas, ch.inventory, id, int(tirou[id]))
						ob.entregue[id] = int(ob.entregue[id]) - int(tirou[id])
					return {"erro": "O terreno foi ocupado por outra fazenda."}
				salvar(farm)
				var h := pub(farm)
				h.cells = {}
				ch.homes = (ch.get("homes", []) if ch.get("homes") is Array else []).filter(func(z): return z is Dictionary and z.get("id") != farm.id) + [h]
			else:
				var S: Dictionary = Dados.tabelas.items.get("ships", {}).get(ob.ship, {})
				var mx := int(S.get("hp", 1000))
				ship = {"type": ob.ship, "hp": mx, "maxHp": mx, "leme": 100, "velas": 100, "canhoes": 0, "maxCanhoes": int(S.get("cannonSlots", 0)), "packages": int(S.get("packages", 0))}
				if ch.get("ship") is Dictionary and ch.ship.get("type") == ob.ship and ch.ship.get("slots"):
					ship.slots = ch.ship.slots
				ch.ship = ship
				ch.barcoEstacionado = {"x": int(ob.x), "y": int(ob.y), "d": "L", "dentro": false, "desde": agora()}   # pronto na obra (mesmo lado da estrutura)
				cx.entrarBarcoLivre = true   # na 1ª construção você já entra no barco sozinho
				var feitos: Array = ch.get("barcosFeitos", []) if ch.get("barcosFeitos") is Array else []
				if not ob.ship in feitos:
					feitos.append(ob.ship)
				ch.barcosFeitos = feitos
			ch.obras = ch.obras.filter(func(z): return z.get("id") != ob.id)
			pronto = ob.kind
	vivo.gravar(cx)
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	if farm != null:
		avisar(farm.id, farm)
	banco.registrar("obra:entregar", cx.conta.get("id"), cx.get("ip"), "%s: %d materiais em %s %s%s" % [cx.pers.nome, deu, ob.kind, ob.get("tipo", ob.get("plot")), " — PRONTO" if pronto else " (fase %d)" % int(ob.fase)])
	return {"ok": true, "deu": deu, "fase": int(ob.fase), "pronto": pronto, "farm": pub(farm) if farm != null else null, "ship": ship}

# janela de veículos: o veículo de terra é liberado lendo o pergaminho (Etapa 9 usa); o barco quando termina a construção
func _veiculo_aprender(cx: Dictionary, m: Dictionary) -> Dictionary:
	var id := str(m.get("item", ""))
	var def: Dictionary = I().get(id, {})
	if def.get("use") != "vehicle" or not def.get("vehicle"):
		return {"erro": "Isso não é pergaminho de veículo."}
	var v: Array = cx.ch.get("veiculos", []) if cx.ch.get("veiculos") is Array else []
	if def.vehicle in v:
		return {"ok": true, "ja": true, "veiculo": def.vehicle}
	if not Regras.tirar(cx.ch.inventory, id, 1):
		return {"erro": "Você não tem esse pergaminho."}
	v.append(def.vehicle)
	cx.ch.veiculos = v
	vivo.gravar(cx)
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	return {"ok": true, "veiculo": def.vehicle}

func _barco_remover(cx: Dictionary, _m: Dictionary) -> Dictionary:
	if cx.get("noBarco"):
		return {"erro": "Você está no barco: encoste na terra e use Retirar na barra do barco."}
	var sh = cx.ch.get("ship")
	if not sh is Dictionary or not sh.get("type"):
		return {"ok": true, "ja": true}
	if cx.ch.get("shipHold", []).size():
		return {"erro": "Tire os pacotes do porão antes de retirar o barco."}
	var g: Dictionary = cx.ch.get("barcosGuardados", {}) if cx.ch.get("barcosGuardados") is Dictionary else {}
	var guarda := {}
	for k in ["hp", "maxHp", "leme", "velas", "canhoes", "maxCanhoes", "packages", "slots"]:
		if sh.get(k) != null:
			guarda[k] = sh[k]
	g[sh.type] = guarda
	cx.ch.barcosGuardados = g
	var feitos: Array = cx.ch.get("barcosFeitos", []) if cx.ch.get("barcosFeitos") is Array else []
	if not sh.type in feitos:
		feitos.append(sh.type)
	cx.ch.barcosFeitos = feitos
	cx.ch.ship = null
	cx.ch.barcoEstacionado = null
	vivo.gravar(cx)
	return {"ok": true}

func _barco_usar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var id := str(m.get("item", ""))
	var S = Dados.tabelas.items.get("ships", {}).get(id)
	if not S is Dictionary:
		return {"erro": "Barco desconhecido."}
	if not id in (cx.ch.get("barcosFeitos", []) if cx.ch.get("barcosFeitos") is Array else []):
		return {"erro": "Esse barco ainda não foi construído.", "construir": true}
	if cx.ch.get("vehicle") or cx.ch.get("veicEstacionado") != null:   # um veículo por vez (barco ou terra)
		return {"erro": "Você já tem um veículo fora: retire ele antes (janela de Veículos)."}
	if cx.ch.get("ship") is Dictionary and cx.ch.ship.get("type"):
		if cx.ch.ship.type == id:
			return {"ok": true, "ship": cx.ch.ship, "ja": true}
		return {"erro": "Você já tem um veículo fora: retire ele antes (janela de Veículos)."}
	var mx := int(S.get("hp", 1000))
	var ship := {"type": id, "hp": mx, "maxHp": mx, "leme": 100, "velas": 100, "canhoes": 0, "maxCanhoes": int(S.get("cannonSlots", 0)), "packages": int(S.get("packages", 0))}
	ship.merge(cx.ch.get("barcosGuardados", {}).get(id, {}) if cx.ch.get("barcosGuardados") is Dictionary else {}, true)
	ship.type = id
	cx.ch.ship = ship
	vivo.gravar(cx)
	return {"ok": true, "ship": ship}

# ---------------------------------------------------------------- fazenda: remover, autorizar, quadras, cercado, taxa
func _pode_mexer(cx: Dictionary, f) -> bool:
	if not f is Dictionary:
		return false
	var n := str(cx.pers.nome).to_lower()
	return int(f.donoId) == int(cx.pers.id) or f.get("auth", []).any(func(a): return str(a).to_lower() == n)

func _fazenda_remover(cx: Dictionary, m: Dictionary) -> Dictionary:
	var f = fazenda(m.get("id"))
	if not f is Dictionary or int(f.donoId) != int(cx.pers.id):
		return {"erro": "Só o dono remove a fazenda."}
	if lotes_de(f.id).size():
		return {"erro": "Ela está no leilão: cancele o leilão antes de remover."}
	var id = pergaminho_de(f.kind)
	if not id:
		return {"erro": "Pergaminho não encontrado."}
	if not Regras.cabe(Dados.tabelas, cx.ch.get("inventory", []), id, 1):
		return {"erro": "Mochila cheia: libere 1 espaço para o pergaminho voltar."}
	var ok := banco.transacao(func():
		banco.executar("DELETE FROM fazendas WHERE id = ?", [f.id])
		return sincronizar_homes(cx.pers.id, func(c):
			Regras.por(Dados.tabelas, c.inventory, id, 1)
			c.animals = (c.get("animals", []) if c.get("animals") is Array else []).filter(func(a): return a.get("home") != f.id)
			return true))
	if not ok:
		return {"erro": "Erro no servidor."}
	avisar(f.id, null)
	banco.registrar("fazenda:remover", cx.conta.get("id"), cx.get("ip"), "%s: %s %s" % [cx.pers.nome, f.kind, f.id])
	return {"ok": true, "pergaminho": id}

func _fazenda_autorizar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var f = fazenda(m.get("id"))
	if not f is Dictionary or int(f.donoId) != int(cx.pers.id):
		return {"erro": "Só o dono da fazenda autoriza."}
	var nick := str(m.get("nick", "")).strip_edges().left(24)
	if nick == "":
		return {"erro": "Digite o nick do jogador."}
	if nick.to_lower() == str(cx.pers.nome).to_lower():
		return {"erro": "Você já é o dono."}
	f.auth = f.get("auth", []).filter(func(a): return str(a).to_lower() != nick.to_lower())
	if Combate._b(m.get("add")):
		f.auth.append(nick)
	salvar(f)
	sincronizar_homes(cx.pers.id)
	avisar(f.id, f)
	return {"ok": true, "auth": f.auth}

func _fazenda_quadra(cx: Dictionary, m: Dictionary) -> Dictionary:
	var f = fazenda(m.get("id"))
	if not f is Dictionary:
		return {"erro": "Fazenda não encontrada."}
	if not _pode_mexer(cx, f):
		return {"erro": "Sem autorização nesta fazenda."}
	var key := str(m.get("key", ""))
	if not RegEx.create_from_string("^\\d{1,3},\\d{1,3}$").search(key):
		return {"erro": "Quadra inválida."}
	if not f.get("quadras") is Dictionary:
		f.quadras = {}
	if str(m.get("val")) == "plantacao":
		f.quadras.erase(key)
	else:
		f.quadras[key] = "cercado"
	salvar(f)
	sincronizar_homes(f.donoId)
	avisar(f.id, f)
	return {"ok": true}

func _fazenda_cercado(cx: Dictionary, m: Dictionary) -> Dictionary:
	var f = fazenda(m.get("id"))
	if not f is Dictionary:
		return {"erro": "Fazenda não encontrada."}
	if not _pode_mexer(cx, f):
		return {"erro": "Sem autorização nesta fazenda."}
	var frac := float(m.get("frac", -1))
	if not RegrasCercado.cfg(F()).opcoes.get(f.kind, []).any(func(o): return absf(float(o) - frac) < 1e-6):
		return {"erro": "Quantidade inválida para esse tamanho de fazenda."}
	var novas := RegrasCercado.quadras(F(), f.kind, f.size, frac)
	var Ly := RegrasCercado.layout(F(), f.kind, f.size)
	var q0: Dictionary = f.get("quadras", {}) if f.get("quadras") is Dictionary else {}
	for k in cx.ch.get("fazendaSrv", {}).get("plantas", {}) if cx.ch.get("fazendaSrv") is Dictionary else {}:
		if str(k).begins_with(str(f.id) + "|"):
			var ij := str(k).split("|")[1].split(",")
			var qk := "%d,%d" % [floori(float(ij[0]) / Ly.s), floori(float(ij[1]) / Ly.s)]
			if qk in novas and q0.get(qk) != "cercado":
				return {"erro": "Tem planta onde vai ficar o cercado: colha (ou espere secar) antes."}
	f.quadras = {}
	for k in novas:
		f.quadras[k] = "cercado"
	salvar(f)
	sincronizar_homes(f.donoId)
	avisar(f.id, f)
	banco.registrar("fazenda:cercado", cx.conta.get("id"), cx.get("ip"), "%s: %s %s → %s" % [cx.pers.nome, f.kind, f.id, RegrasCercado.nome(frac)])
	return {"ok": true, "quadras": f.quadras}

func _fazenda_taxa(cx: Dictionary, m: Dictionary) -> Dictionary:
	var f = fazenda(m.get("id"))
	if not f is Dictionary or int(f.donoId) != int(cx.pers.id):
		return {"erro": "Só o dono paga a taxa."}
	var T: Dictionary = F().get("taxa", {"valor": {}, "cicloDias": 7})
	var v := int(T.get("valor", {}).get(f.kind, 1000))
	if agora() < int(f.get("taxaVence", 0)):
		return {"erro": "A taxa desta fazenda já está paga."}
	if int(cx.ch.get("currency", {}).get("bronze", 0)) < v:
		return {"erro": "Ouro insuficiente (a taxa é %d)." % v}
	while int(f.taxaVence) <= agora():   # pagar atrasado não muda o dia da cobrança
		f.taxaVence = int(f.taxaVence) + int(T.get("cicloDias", 7)) * DIA
	var ok := banco.transacao(func():
		salvar(f)
		return sincronizar_homes(cx.pers.id, func(c):
			c.currency.bronze = int(c.currency.bronze) - v
			return true))
	if not ok:
		return {"erro": "Erro no servidor."}
	avisar(f.id, f)
	return {"ok": true, "taxaVence": f.taxaVence, "valor": v}

func _fazenda_lista(_cx: Dictionary, _m: Dictionary) -> Dictionary:
	return {"ok": true, "l": todas().map(pub), "lotes": lotes_pub()}

# ---------------------------------------------------------------- leilão de fazendas
func lote(id) -> Variant:
	return banco.linha("SELECT * FROM fazenda_lotes WHERE id = ?", [int(id) if (id is int or id is float or str(id).is_valid_int()) else 0])

func lotes_de(fid) -> Array:
	return banco.linhas("SELECT * FROM fazenda_lotes WHERE fazendaId = ? AND estado = 'aberto'", [str(fid)])

func topo(lid) -> Variant:
	return banco.linha("SELECT * FROM fazenda_lances WHERE loteId = ? ORDER BY valor DESC, id ASC LIMIT 1", [int(lid)])

func lotes_pub() -> Array:
	var out := []
	for l in banco.linhas("SELECT * FROM fazenda_lotes WHERE estado = 'aberto'"):
		var f = fazenda(l.fazendaId)
		var t = topo(l.id)
		out.append({"id": int(l.id), "farmId": l.fazendaId, "farm": pub(f) if f is Dictionary else null, "sellerId": "p%d" % int(l.vendedorId), "sellerNick": l.vendedorNome,
			"minimo": int(l.minimo), "inicio": int(l.inicio), "until": int(l.ate), "horas": roundi(float(int(l.ate) - int(l.inicio)) / 3600000.0),
			"lances": banco.linhas("SELECT compradorId, nome, valor, t FROM fazenda_lances WHERE loteId = ? ORDER BY valor", [int(l.id)]).map(func(b): return {"bidderId": "p%d" % int(b.compradorId), "nick": b.nome, "valor": int(b.valor), "t": int(b.t)}),
			"topo": int(t.valor) if t is Dictionary else null})
	return out

func avisar_lotes() -> void:
	todos("fazenda:lotes", {"l": lotes_pub()})

func _dar_ouro(pid, v: int) -> bool:
	return mexer(pid, func(c):
		if not c.get("currency") is Dictionary:
			c.currency = {}
		c.currency.bronze = int(c.currency.get("bronze", 0)) + v
		return true)

func _fazenda_leiloar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var LL: Dictionary = F().get("leilao", {})
	var f = fazenda(m.get("id"))
	var minimo := roundi(float(m.get("minimo", 0)))
	var horas := float(m.get("horas", 0))
	if not f is Dictionary or int(f.donoId) != int(cx.pers.id):
		return {"erro": "Só o dono põe a fazenda no leilão."}
	if minimo < int(LL.get("precoMin", 1)):
		return {"erro": "Lance mínimo de pelo menos %d de ouro." % int(LL.get("precoMin", 1))}
	if not LL.get("duracoesHoras", [24]).any(func(h): return absf(float(h) - horas) < 1e-6):
		return {"erro": "Duração inválida."}
	if lotes_de(f.id).size():
		return {"erro": "Essa fazenda já está no leilão."}
	banco.executar("INSERT INTO fazenda_lotes (fazendaId, vendedorId, vendedorNome, minimo, inicio, ate, estado) VALUES (?, ?, ?, ?, ?, ?, 'aberto')", [f.id, int(cx.pers.id), cx.pers.nome, minimo, agora(), agora() + int(horas * 3600000)])
	avisar_lotes()
	banco.registrar("fazenda:leiloar", cx.conta.get("id"), cx.get("ip"), "%s: %s %s por no mínimo %d" % [cx.pers.nome, f.kind, f.id, minimo])
	return {"ok": true}

func _fazenda_lance(cx: Dictionary, m: Dictionary) -> Dictionary:
	var l = lote(m.get("lote"))
	var valor := roundi(float(m.get("valor", 0)))
	var LL: Dictionary = F().get("leilao", {})
	if not l is Dictionary or l.estado != "aberto":
		return {"erro": "Esse leilão acabou."}
	if int(l.vendedorId) == int(cx.pers.id):
		return {"erro": "Essa fazenda é sua."}
	if agora() > int(l.ate):
		return {"erro": "Os lances já encerraram: o dono está decidindo."}
	var t = topo(l.id)
	var mn := ceili(float(t.valor) * (1 + float(LL.get("passo", 0.05)))) if t is Dictionary else int(l.minimo)
	if valor < mn:
		return {"erro": "O lance precisa ser de pelo menos %d de ouro." % mn}
	var meu := int(t.valor) if t is Dictionary and int(t.compradorId) == int(cx.pers.id) else 0   # se o maior já é seu, guarda só a diferença
	if int(cx.ch.get("currency", {}).get("bronze", 0)) < valor - meu:
		return {"erro": "Dinheiro insuficiente (o valor do lance fica guardado até o leilão acabar)."}
	var superado: bool = t is Dictionary and int(t.compradorId) != int(cx.pers.id)
	var ok := banco.transacao(func():
		if not _dar_ouro(cx.pers.id, -(valor - meu)):
			return false
		if superado and not _dar_ouro(t.compradorId, int(t.valor)):   # superado: volta
			return false
		return banco.executar("INSERT INTO fazenda_lances (loteId, compradorId, nome, valor, t) VALUES (?, ?, ?, ?, ?)", [int(l.id), int(cx.pers.id), cx.pers.nome, valor, agora()]))
	if not ok:
		return {"erro": "Erro no servidor."}
	if superado:
		var o = por_id(t.compradorId)
		if o != null:
			Rede.avisar(o.id, "aviso", {"texto": "Seu lance na fazenda de %s foi superado: %d de ouro voltaram." % [l.vendedorNome, int(t.valor)]})
	avisar_lotes()
	return {"ok": true}

func _fazenda_aceitar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var l = lote(m.get("lote"))
	if not l is Dictionary or int(l.vendedorId) != int(cx.pers.id) or l.estado != "aberto":
		return {"erro": "Leilão não encontrado."}
	var t = topo(l.id)
	if not t is Dictionary:
		return {"erro": "Ninguém deu lance ainda."}
	var f = fazenda(l.fazendaId)
	if not f is Dictionary or int(f.donoId) != int(cx.pers.id):
		return {"erro": "A fazenda não está mais com você."}
	var liquido := roundi(float(t.valor) * (1 - float(F().get("leilao", {}).get("taxa", 0))))
	f.merge({"donoId": int(t.compradorId), "ownerId": "p%d" % int(t.compradorId), "ownerNick": t.nome, "auth": [], "viaLeilao": true, "quadras": f.get("quadras", {})}, true)
	f.erase("leilao")
	var ok := banco.transacao(func():
		salvar(f)
		banco.executar("UPDATE fazenda_lotes SET estado = 'vendido' WHERE id = ?", [int(l.id)])
		if not sincronizar_homes(cx.pers.id, func(c):   # o vendedor perde a fazenda e recebe o ouro
				c.currency.bronze = int(c.currency.get("bronze", 0)) + liquido
				c.animals = (c.get("animals", []) if c.get("animals") is Array else []).filter(func(a): return a.get("home") != f.id)
				return true):
			return false
		return sincronizar_homes(t.compradorId))
	if not ok:
		return {"erro": "Erro no servidor."}
	avisar(f.id, f)
	avisar_lotes()
	var o = por_id(t.compradorId)
	if o != null:
		Rede.avisar(o.id, "aviso", {"texto": "%s aceitou seu lance: a fazenda é sua por %d de ouro! Ela já está no mapa." % [l.vendedorNome, int(t.valor)]})
	banco.registrar("fazenda:vendida", cx.conta.get("id"), cx.get("ip"), "%s → %s: %s %s por %d (líquido %d)" % [l.vendedorNome, t.nome, f.kind, f.id, int(t.valor), liquido])
	return {"ok": true, "comprador": t.nome, "valor": int(t.valor), "liquido": liquido}

func _fazenda_cancelarLeilao(cx: Dictionary, m: Dictionary) -> Dictionary:
	var l = lote(m.get("lote"))
	if not l is Dictionary or int(l.vendedorId) != int(cx.pers.id) or l.estado != "aberto":
		return {"erro": "Leilão não encontrado."}
	fechar_sem_venda(l, "cancelado")
	return {"ok": true}

func fechar_sem_venda(l: Dictionary, estado: String) -> void:   # cancelado ou venceu sem decisão: o maior lance volta para quem deu
	var t = topo(l.id)
	banco.transacao(func():
		banco.executar("UPDATE fazenda_lotes SET estado = ? WHERE id = ?", [estado, int(l.id)])
		return _dar_ouro(t.compradorId, int(t.valor)) if t is Dictionary else true)
	if t is Dictionary:
		var o = por_id(t.compradorId)
		if o != null:
			Rede.avisar(o.id, "aviso", {"texto": "O leilão da fazenda de %s acabou sem venda: seu lance de %d de ouro voltou." % [l.vendedorNome, int(t.valor)]})
	avisar_lotes()

# ---------------------------------------------------------------- relógio
func vencer() -> void:
	var T: Dictionary = F().get("taxa", {"prazoDias": 7})
	var decidir := int(float(F().get("leilao", {}).get("decidirHoras", 24)) * 3600000)
	for l in banco.linhas("SELECT * FROM fazenda_lotes WHERE estado = 'aberto' AND ate + ? < ?", [decidir, agora()]):
		fechar_sem_venda(l, "vencido")
	for f in todas():
		if not f.get("taxaVence") or agora() < int(f.taxaVence) + int(T.get("prazoDias", 7)) * DIA:
			continue
		for l in lotes_de(f.id):
			fechar_sem_venda(l, "cancelado")
		var ok := banco.transacao(func():
			banco.executar("DELETE FROM fazendas WHERE id = ?", [f.id])
			return sincronizar_homes(f.donoId, func(c):
				var id = pergaminho_de(f.kind)
				if id:
					devolver_item(c, id)
				c.animals = (c.get("animals", []) if c.get("animals") is Array else []).filter(func(a): return a.get("home") != f.id)
				return true))
		if not ok:
			continue
		avisar(f.id, null)
		var o = por_id(f.donoId)
		if o != null:
			Rede.avisar(o.id, "aviso", {"texto": "Uma fazenda sua foi perdida por falta da taxa semanal. O pergaminho voltou (mochila ou banco)."})
		banco.registrar("fazenda:perdida", null, null, "%s: %s %s (taxa)" % [f.ownerNick, f.kind, f.id])

# barco posto na água e não terminado em construcao.barcoExpiraMin some; os materiais se perdem e o pergaminho volta (mochila; cheia → banco)
func expirar_obras(cx: Dictionary) -> int:
	var mn := float(G().get("construcao", {}).get("barcoExpiraMin", 30))
	if mn <= 0 or not cx.get("ch") is Dictionary or not cx.ch.get("obras") is Array:
		return 0
	var velhas: Array = cx.ch.obras.filter(func(o): return o.get("kind") == "barco" and o.get("criadaEm") and agora() - int(o.criadaEm) >= mn * 60000)
	if velhas.is_empty():
		return 0
	var ids := velhas.map(func(o): return o.id)
	var pela_correio := []   # mochila cheia → o pergaminho vai pelo Correio (carta do sistema)
	for o in velhas:
		if I().has(o.get("ship")):
			if Regras.cabe(Dados.tabelas, cx.ch.get("inventory", []), o.ship, 1):
				Regras.por(Dados.tabelas, cx.ch.inventory, o.ship, 1)
			elif correio != null:
				pela_correio.append(o.ship)
			else:
				devolver_item(cx.ch, o.ship)
	cx.ch.obras = cx.ch.obras.filter(func(o): return not o.id in ids)
	vivo.gravar(cx)
	for id in pela_correio:
		correio.sistema({"id": cx.pers.id, "nome": cx.pers.nome}, "Pergaminho do barco", "A construção do barco não foi terminada em %d minutos. Os materiais entregues foram perdidos; o pergaminho volta para você (a mochila estava cheia)." % int(mn), [{"itemId": id, "meta": null, "qtd": 1}], "Mestre de Obras")
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	Rede.avisar(cx.id, "aviso", {"texto": ("A construção do barco não foi terminada em %d minutos: ela sumiu (os materiais se perderam). Sua mochila estava cheia: o pergaminho foi para o Correio — retire em qualquer caixa de correio das cidades." if pela_correio.size() else "A construção do barco não foi terminada em %d minutos: ela sumiu (os materiais se perderam) e o pergaminho voltou para a sua mochila.") % int(mn)})
	return velhas.size()

# ao entrar: a lista de fazendas e leilões; homes reconciliadas com o registro
func entrou(cx: Dictionary) -> void:
	if not cx.get("ch") is Dictionary:
		return
	if (cx.ch.get("homes", []) if cx.ch.get("homes") is Array else []).size() != minhas(cx.pers.id).size():
		sincronizar_homes(cx.pers.id)
	expirar_obras(cx)
