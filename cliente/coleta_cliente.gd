extends Node2D
class_name ColetaCliente
# COLETA NO MAPA, NO JOGO (gather / nodeNear / nodeShow do OpenWorldScene do HTML): o ponto de coleta (minério, árvore, erva) mais perto
# (até 1,6 casa), a dica "Cortar/Minerar/Colher (F)", a barra de progresso em cima do herói pelo tempo de coleta (mesmas regras:
# comum/regras/coleta.gd) e, no fim, o PEDIDO ao servidor — quem sorteia e põe na mochila é o servidor (servidor/coleta_servidor.gd).
# O ponto sem carga some para todos ("coleta:sumiu") e volta sozinho quando a 1ª carga volta.

signal mensagem(t: String)

const LABEL := {"lumber": "Cortando", "mining": "Minerando", "herbs": "Colhendo"}
const VERBO := {"lumber": "Cortar", "mining": "Minerar", "herbs": "Colher"}
const PN := {"lumber": "Lenhador", "mining": "Mineração", "herbs": "Herbalismo"}
const FERR_NOME := {"mining": "uma picareta", "lumber": "um machadinho", "herbs": "uma foice"}
const T := 32.0

var jogo: Jogo
var sumidos := {}       # oid → até quando (ms, relógio do servidor ~ Unix)
var coletando := {}     # { no, kind, t, dur, esperando }
var _tipo := {}         # peça → tipo (cache)
var _vis_t := 0.0

func _init(j: Jogo) -> void:
	jogo = j
	z_index = 20

func _ready() -> void:
	Rede.mensagem.connect(func(t, d):
		if t == "coleta:sumiu":
			sumidos[str(d.oid)] = int(d.ate)
			_esconder_sumidos())
	if jogo.online:
		var x := await Rede.pedir("coleta:sumidos")
		for oid in x.get("sumidos", {}):
			sumidos[oid] = int(x.sumidos[oid])

static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

func tipo(o: Node2D) -> String:
	var p := str(o.get_meta("peca", ""))
	if not _tipo.has(p):
		_tipo[p] = ColetaServidor.tipo_da_peca(p)
	return _tipo[p]

# o ponto mais perto do herói (nodeNear): { no, kind } ou null
func perto() -> Variant:
	if not coletando.is_empty() or jogo.sala != null or jogo.mundo == null:
		return null
	var ag := agora()
	var l: Array = jogo.mundo.objetos_perto(jogo.heroi.pos(), 1.6 * T, func(o): return o.visible and tipo(o) != "" and int(sumidos.get(str(o.get_meta("oid")), 0)) <= ag)
	return {"role": "coleta", "no": l[0][1], "kind": tipo(l[0][1])} if l.size() else null

func dica(a: Dictionary) -> String:
	return "%s (F)" % VERBO.get(a.kind, "Coletar")

func _prof(kind: String) -> Dictionary:
	return jogo.itens.get("professions", {}).get(Coleta.PROF[kind], {"level": 1}) if jogo.itens.get("professions") is Dictionary else {"level": 1}

# o que sai daqui e o nível (nodeInfo) — para conferir antes de começar (o servidor confere de novo)
func _no(o: Node2D, kind: String, prof_lv: int) -> Dictionary:
	var D: Dictionary = Dados.tabelas
	var rid: String = jogo.mundo.mapa.regiao_res(o.position.x, float(o.get_meta("pe_y")))
	var reg := {}
	for r in D.get("regions", {}).get("regions", []):
		if r.id == rid:
			reg = r
	return Coleta.no_de(D.resources, reg, kind, o.get_meta("peca"), prof_lv)

func coletar(a: Dictionary) -> void:
	if not coletando.is_empty():
		return
	var D: Dictionary = Dados.tabelas
	var o: Node2D = a.no
	var kind: String = a.kind
	var lv := int(_prof(kind).get("level", 1))
	var no := _no(o, kind, lv)
	if no.has("erro"):
		mensagem.emit(no.erro)
		return
	var slot: String = Coleta.SLOT[kind]
	var ferr = jogo.itens.get("equipment", {}).get(slot)
	if not ferr:
		mensagem.emit("Equipe %s para %s (Ferreiro vende as de Nv 1 e 7)." % [FERR_NOME[kind], VERBO[kind].to_lower()])
		return
	var falta := Coleta.ferr_falta(D.resources, D.items.items, ferr, no.resLv)
	if falta != "":
		mensagem.emit(falta)
		return
	var mf := Coleta.ferr_lenta(D.resources, D.items.items, ferr, lv)
	if mf > 1:
		mensagem.emit("%s está atrasada pro seu nível de %s: +%d%% de tempo. Faça uma melhor no Ferreiro." % [D.items.items[ferr].name, PN[kind], roundi((mf - 1) * 100)])
	else:
		mensagem.emit("%s…" % LABEL[kind])
	coletando = {"no": o, "kind": kind, "t": Time.get_ticks_msec(), "dur": float(Coleta.work_time(D.resources, kind, no.resLv, lv)) * mf, "esperando": false, "de": jogo.heroi.pos()}
	jogo.heroi.boneco.tocar("attack")
	queue_redraw()

func _process(d: float) -> void:
	_vis_t += d
	if _vis_t > 0.5:
		_vis_t = 0.0
		_esconder_sumidos()
	if coletando.is_empty():
		return
	if not is_instance_valid(coletando.no) or jogo.heroi.pos().distance_to(coletando.de) > 12 or jogo.combate.morto:
		coletando = {}   # andou (ou morreu): a coleta para
		queue_redraw()
		return
	position = jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 16)
	queue_redraw()
	if coletando.esperando or Time.get_ticks_msec() - int(coletando.t) < float(coletando.dur):
		return
	coletando.esperando = true
	_pedir(coletando.duplicate())

func _pedir(g: Dictionary) -> void:
	var o: Node2D = g.no
	var oid := str(o.get_meta("oid"))
	var x := await Rede.pedir("coleta:coletar", {"tipo": g.kind, "oid": oid})
	if x.has("erro"):
		mensagem.emit(str(x.erro) + (" (%d min)" % maxi(1, roundi((float(x.ate) - agora()) / 60000.0)) if x.get("ate") else ""))
		if x.get("ate"):
			sumidos[oid] = int(x.ate)
			_esconder_sumidos()
	else:
		TextoFlutuante.mostrar(jogo.mundo.objetos, jogo.heroi.position - Vector2(0, jogo.heroi.boneco.altura + 20), "+%d %s" % [int(x.qtd), x.nome], Color("#b9f5cf"))
		var msg := "+%d %s" % [int(x.qtd), x.nome]
		if x.get("ate"):
			sumidos[oid] = int(x.ate)
			_esconder_sumidos()
			msg += " — o ponto ficou sem carga: volta em %d min." % maxi(1, roundi((float(x.ate) - agora()) / 60000.0))
		elif int(x.get("restam", 0)) > 0 and x.get("max"):
			msg += " — cargas do ponto: %d/%d." % [int(x.restam), int(x.max)]
		var pf = x.get("prof")
		if pf is Dictionary and int(pf.get("subiu", 0)) > 0:
			msg += " %s subiu para o nível %d!" % [PN.get(g.kind, ""), int(pf.nivel)]
		mensagem.emit(msg)
	if coletando.get("no") == o:
		coletando = {}
		queue_redraw()
		if jogo.heroi.boneco.anim.begins_with("attack"):
			jogo.heroi.boneco.tocar("idle")

func _esconder_sumidos() -> void:
	if jogo.mundo == null:
		return
	var ag := agora()
	for reg in jogo.mundo._pedacos.values():
		for o in reg.objetos:
			if not is_instance_valid(o) or not o.has_meta("oid"):
				continue
			var oid := str(o.get_meta("oid"))
			if sumidos.has(oid):
				var some := int(sumidos[oid]) > ag
				jogo.mundo.mostrar_objeto(o, not some)
				if not some:
					sumidos.erase(oid)

# a barra de progresso em cima do herói (verde no fundo marrom, como o HTML)
func _draw() -> void:
	if coletando.is_empty():
		return
	var f := clampf((Time.get_ticks_msec() - int(coletando.t)) / float(coletando.dur), 0, 1)
	draw_rect(Rect2(-21, -1, 42, 6), Color8(0x2a, 0x16, 0x0b))
	draw_rect(Rect2(-20, 0, 40 * f, 4), Color8(0x50, 0xa9, 0x78))
