extends Node
class_name ProgressoServidor
# MISSÕES, CONQUISTAS E CONTADORES NO SERVIDOR — portado de server/src/progresso.js do HTML (S4: "nada fica no aparelho do jogador").
#   • MISSÕES: aceitar (o kit e o ouro do NPC) e entregar (a recompensa) são decididos aqui com quests.json: missão não paga antes, fila
#     única por lado, pré-requisitos, itens pedidos na mochila (e tirados), profissão/equipamento/nível/ouro conferidos. Os objetivos que o
#     servidor vê acontecer (matar, coletar, pescar, comprar, produzir… — RegrasMissoes.CONTA_SERVIDOR) ele mesmo conta (missoesSrv.prog) e
#     confere na entrega; os do jogo (abrir uma janela, equipou, barra…) vêm do aparelho (o HTML também não confere esses).
#   • CONQUISTAS: o aparelho pede "resgatar"; o servidor confere o contador (statsSrv, nível, profissões, missões, ouro) e paga o prêmio.
#   • ch.missoesSrv = { aceitas, pagas, kits, conquistas, prog, tutorial } ({ id: quando }); ch.statsSrv = contadores da vida toda.
#   • TUTORIAL: quem nasceu numa classe inicial faz as missões "tutorial"; até entregar a missão que destrava, o nível para em tutorial.nivelMax.
#   • O servidor vê a região (a cada 2 s pela posição) e o "chegar" ao ponto marcado.

signal pago(cx: Dictionary, q: Dictionary)

var banco: Banco
var mundo: MundoServidor
var vivo: Vivo
var mapa: Mapa
var lojas: LojasServidor

func _init(b: Banco, m: MundoServidor, v: Vivo, mp: Mapa, l: LojasServidor) -> void:
	banco = b
	mundo = m
	vivo = v
	mapa = mp
	lojas = l

func _ready() -> void:
	var t := Timer.new()   # região e "chegar" pela posição que o servidor conhece
	t.wait_time = 2.0
	t.timeout.connect(_vigiar)
	add_child(t)
	t.start()

static func D() -> Dictionary:
	return Dados.tabelas
static func G() -> Dictionary:
	return D().get("game", {})
static func I() -> Dictionary:
	return D().items.items
static func lista() -> Array:
	return D().get("quests", {}).get("quests", [])
static func quest(id) -> Dictionary:
	for q in lista():
		if q.id == id:
			return q
	return {}
static func conq(id) -> Dictionary:
	for a in D().get("achievements", {}).get("conquistas", []):
		if a.id == id:
			return a
	return {}
static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

class Recusa:
	var msg: String
	func _init(m: String) -> void:
		msg = m

# ---- os campos do servidor (personagem novo nasce vazio; o tutorial vale para quem nasceu numa classe inicial)
func garantir(c: Dictionary) -> void:
	if not c.get("missoesSrv") is Dictionary:
		c.missoesSrv = {}
	for k in ["aceitas", "pagas", "kits", "conquistas", "prog"]:
		if not c.missoesSrv.get(k) is Dictionary:
			c.missoesSrv[k] = {}
	if c.missoesSrv.get("tutorial") == null and Classes.inicial(D(), c.get("classId", "")):
		c.missoesSrv.tutorial = true
	if not c.get("statsSrv") is Dictionary:
		c.statsSrv = {}
	if not c.get("professions") is Dictionary:
		c.professions = Coleta.profs_padrao(G())
	travar(c)

static func tut(c: Dictionary) -> bool:
	return Combate._b(c.get("missoesSrv", {}).get("tutorial"))

# trava de nível do tutorial: até a missão marcada com destrava ser entregue (quests.json → tutorial.nivelMax)
func travar(c: Dictionary) -> void:
	var T = D().get("quests", {}).get("tutorial")
	var S: Dictionary = c.missoesSrv
	var ativa: bool = tut(c) and T is Dictionary and T.get("nivelMax") and not lista().any(func(q): return q.get("destrava") and S.pagas.has(q.id))
	if ativa:
		c.nivelTrava = int(T.nivelMax)
		if int(c.get("level", 1)) > int(T.nivelMax):
			c.nivelTrava = null   # quem já passou do nível não volta
	else:
		c.nivelTrava = null

func lado(cx: Dictionary, c: Dictionary) -> String:
	var F: Dictionary = G().get("faccoes", {})
	if F.get("ativo") and F.get("lista", {}).has(cx.get("pers", {}).get("faccao")):
		return str(F.lista[cx.pers.faccao].get("nome", "Aerith"))
	return str(c.get("lado", "Aerith"))

static func casa_alvo(id, a) -> bool:
	return id == a or (a is String and a.ends_with("*") and str(id).begins_with(a.left(-1)))

static func contar_alvo(inv: Array, a) -> int:
	var n := 0
	for s in inv:
		if s is Dictionary and casa_alvo(s.id, a):
			n += int(s.get("qty", 1))
	return n

static func tirar_alvo(inv: Array, a, q: int) -> bool:
	var f := q
	for i in inv.size():
		if f <= 0:
			break
		var s = inv[i]
		if s is Dictionary and casa_alvo(s.id, a):
			var t := mini(int(s.get("qty", 1)), f)
			s.qty = int(s.get("qty", 1)) - t
			f -= t
			if int(s.qty) <= 0:
				inv[i] = null
	return f == 0

func _dar(c: Dictionary, id, q: int, onde := "a recompensa") -> Variant:
	if not I().has(id):
		return 0
	if not Regras.cabe(D(), c.inventory, id, q):
		return Recusa.new("Inventário cheio: libere espaço para receber %s." % onde)
	return Regras.por(D(), c.inventory, id, q)

static func xp_rec(v) -> int:   # o XP de missão/conquista acompanha o xpMult
	return roundi(float(v if v else 0) * (1.0 if G().get("missoesXpSegueMult") == false else float(G().get("xpMult", 1))))

func _xp_pers(c: Dictionary, v: int) -> Dictionary:
	var antes := int(c.get("level", 1))
	var b := 0.0
	var ag := agora()
	for x in c.get("buffsServidor", []) if c.get("buffsServidor") is Array else []:
		if x.get("perg") == "xp" and int(x.get("until", 0)) > ag:
			b = float(G().get("pergaminhosBuff", {}).get("valor", 0.1))
	var subiu := Combate.somar_xp(D(), c, roundi(v * (1 + b))) if v > 0 else 0
	return {"nivelAntes": antes, "nivel": c.level, "xp": c.xp, "subiu": subiu}

# ---------------------------------------------------------------- o pedido (numa cópia; só troca se deu certo)
func tratar(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	var t := str(m.get("t", ""))
	var f := Callable(self, "_" + t.replace(":", "_"))
	if not f.is_valid():
		return {"erro": "Pedido desconhecido."}
	var c: Dictionary = cx.ch.duplicate(true)
	CombateServidor.garantir_mochila(c)
	garantir(c)
	var r = f.call(m, c, cx)
	if r is Recusa:
		return {"erro": r.msg}
	if not r.get("semMudar"):
		cx.ch = c
		cx.sujo = true
		if not r.get("semAviso"):
			Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
		banco.registrar(t, cx.conta.get("id"), cx.get("ip"), "%s: %s" % [cx.pers.nome, JSON.stringify(r).left(300)])
		if r.get("subiu", 0) > 0:
			mundo.anunciar_nivel(cx)
	r.erase("semMudar")
	r.erase("semAviso")
	r.ok = true
	return r

func _missao_aceitar(m: Dictionary, c: Dictionary, cx: Dictionary) -> Variant:
	var q := quest(m.get("id"))
	if q.is_empty():
		return Recusa.new("Missão desconhecida.")
	var S: Dictionary = c.missoesSrv
	if S.pagas.has(q.id):
		return Recusa.new("Essa missão já foi concluída.")
	var ld := lado(cx, c)
	if q.get("soLado") and q.get("lado") and q.lado != ld:
		return Recusa.new("Essa missão é do outro lado.")
	if not RegrasMissoes.visivel(q, tut(c)):
		return Recusa.new("Essa missão é dos personagens antigos." if tut(c) else "Essa missão é do tutorial das classes iniciais.")
	for r in q.get("requer", []):
		if not RegrasMissoes.requer_feito(lista(), r, tut(c), func(id): return S.pagas.has(id)):
			return Recusa.new("Primeiro conclua “%s”." % quest(r).get("nome", r))
	if G().get("missoesSequencia") != false:
		var ant := RegrasMissoes.anterior_pendente(lista(), q, ld, func(id): return S.pagas.has(id), tut(c))
		if not ant.is_empty():
			return Recusa.new("Primeiro conclua “%s”." % ant.nome)
	# kit do NPC: completo na primeira vez; aceitou de novo = só o que falta (nada se duplica)
	var kit := {}
	var AA: Dictionary = q.get("aoAceitar", {}) if q.get("aoAceitar") is Dictionary else {}
	for id in AA.get("itens", {}):
		var v := maxi(0, int(AA.itens[id]) - Regras.contar(c.inventory, id)) if S.kits.has(q.id) else int(AA.itens[id])
		if v > 0:
			kit[id] = v
	for id in kit:
		var e = _dar(c, id, int(kit[id]), "o material da missão")
		if e is Recusa:
			return e
	if not S.kits.has(q.id):
		for x in AA.get("itensMeta", []):
			if not I().has(x.id):
				continue
			if not Regras.cabe(D(), c.inventory, x.id, 1):
				return Recusa.new("Inventário cheio: libere espaço para receber o material da missão.")
			Regras.por(D(), c.inventory, x.id, 1, Regras.garantir_attrs(D(), x.id, (x.get("meta", {}) as Dictionary).duplicate()))
			kit[x.id] = int(kit.get(x.id, 0)) + 1
	var bronze := 0 if S.kits.has(q.id) else int(AA.get("bronze", 0))
	if bronze > 0:
		c.currency.bronze = int(c.currency.get("bronze", 0)) + bronze
	S.aceitas[q.id] = agora()
	if not S.kits.has(q.id):
		S.kits[q.id] = agora()
	S.prog[q.id] = {}   # o servidor conta os objetivos a partir de agora
	return {"id": q.id, "kit": kit, "bronze": bronze}

func _missao_abandonar(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Variant:
	var S: Dictionary = c.missoesSrv
	if not S.aceitas.has(m.get("id")):
		return Recusa.new("Essa missão não está ativa.")
	S.aceitas.erase(m.id)
	S.prog.erase(m.id)
	return {"id": m.id}

const ESTADO := ["ter", "equipar", "nivel", "profissao", "barco", "terreno", "bronze", "missao", "regiao"]

func _missao_entregar(m: Dictionary, c: Dictionary, cx: Dictionary) -> Variant:
	var q := quest(m.get("id"))
	if q.is_empty():
		return Recusa.new("Missão desconhecida.")
	var S: Dictionary = c.missoesSrv
	if S.pagas.has(q.id):
		return Recusa.new("Essa missão já foi entregue.")
	if not S.aceitas.has(q.id):
		return Recusa.new("Essa missão não está ativa.")
	for r in q.get("requer", []):
		if not RegrasMissoes.requer_feito(lista(), r, tut(c), func(id): return S.pagas.has(id)):
			return Recusa.new("Primeiro conclua “%s”." % quest(r).get("nome", r))
	var ult: Array = q.etapas[-1].objetivos
	for o in ult:   # o que dá para conferir no servidor
		var n := int(o.get("qtd", 1))
		var a = o.get("alvo")
		match str(o.t):
			"ter":
				if contar_alvo(c.inventory, a) < n:
					return Recusa.new("Faltam %d× %s." % [n - contar_alvo(c.inventory, a), I().get(a, {}).get("name", a)])
			"profissao":
				if int(c.professions.get(a, {}).get("level", 0)) < n:
					return Recusa.new("Precisa de %s nível %d." % [a, n])
			"missao":
				if not S.pagas.has(a):
					return Recusa.new("Primeiro conclua “%s”." % quest(a).get("nome", a))
			"bronze":
				if int(c.currency.get("bronze", 0)) < n:
					return Recusa.new("Precisa ter %d de ouro." % n)
			"nivel":
				if int(c.get("level", 1)) < n:
					return Recusa.new("Chegue ao nível %d." % n)
			"regiao":
				var k := str(a) if str(a).begins_with("cont:") else "regiao:%s" % a
				if not c.statsSrv.get(k):
					return Recusa.new("O servidor ainda não viu você nesse lugar.")
			"equipar":
				var eq: Dictionary = c.get("equipment", {})
				var tem: bool = eq.get(a) != null if eq.has(a) else eq.values().any(func(id): return id and casa_alvo(id, a))
				if not tem:
					return Recusa.new("Equipe o item pedido.")
	var P = S.prog.get(q.id)
	if P is Dictionary:   # o que o servidor viu acontecer: ele mesmo contou
		for e in q.etapas.size():
			var objs: Array = q.etapas[e].objetivos
			for i in objs.size():
				var o: Dictionary = objs[i]
				if not o.t in RegrasMissoes.CONTA_SERVIDOR or o.t in ESTADO:
					continue
				var n2 := int(o.get("qtd", 1))
				var tem2 := int(P.get("%d:%d" % [e, i], 0))
				if tem2 < n2 and RegrasMissoes.no_inventario(o, c.inventory, I(), D().get("farm", {})) >= n2:
					continue   # o que o objetivo pede já está na mochila
				if tem2 < n2:
					return Recusa.new("O servidor ainda não viu: %s (%d/%d)." % [o.get("texto", o.t), tem2, n2])
	for o in ult:   # o que é entregue sai da mochila
		if o.t == "ter" and o.get("entrega"):
			tirar_alvo(c.inventory, o.alvo, int(o.get("qtd", 1)))
	var r: Dictionary = q.get("recompensa", {}) if q.get("recompensa") is Dictionary else {}
	var itens: Dictionary = (r.get("itens", {}) as Dictionary).duplicate()
	var pc: Dictionary = r.get("porClasse", {}) if r.get("porClasse") is Dictionary else {}
	var pcl: Dictionary = pc.get(cx.pers.classe, pc.get(Classes.base(D(), cx.pers.classe), {}))
	for id in pcl:
		itens[id] = int(itens.get(id, 0)) + int(pcl[id])
	for id in itens:
		var e2 = _dar(c, id, int(itens[id]))
		if e2 is Recusa:
			return e2
	c.currency.bronze = int(c.currency.get("bronze", 0)) + int(r.get("bronze", 0))
	if int(r.get("fragmentos", 0)) > 0:
		c.fragmentosExtra = int(c.get("fragmentosExtra", 0)) + int(r.fragmentos)
	S.pagas[q.id] = agora()
	# dono 01/11 (HTML 8.459, "após ele fazer a Quest, o barco não apareceu na janela de barco"): o objetivo "barco" conta também um barco feito
	# antes — missão de barco paga = o barco dela (alvo, ou o bote) liberado na janela de Veículos (V) na hora
	var ships: Dictionary = D().get("items", {}).get("ships", {})
	var feitos: Array = c.get("barcosFeitos", []) if c.get("barcosFeitos") is Array else []
	var barco_novo := []
	for e in q.get("etapas", []):
		for o in e.get("objetivos", []):
			if o.get("t") == "barco":
				var bid := str(o.get("alvo")) if o.get("alvo") else "ITM_PERGAMINHO_BARCO_v01"
				if ships.has(bid) and not bid in feitos and not bid in barco_novo:
					barco_novo.append(bid)
	if barco_novo.size():
		feitos.append_array(barco_novo)
		c.barcosFeitos = feitos
	if ao_evento.is_valid():   # missão entregue conta para a guilda
		ao_evento.call(cx, {"t": "missaoFeita", "id": q.id})
	S.aceitas.erase(q.id)
	S.prog.erase(q.id)
	if S.get("progJogo") is Dictionary:
		S.progJogo.erase(q.id)
	travar(c)
	var xpr := _xp_pers(c, xp_rec(r.get("xp", 0)))
	travar(c)
	var out := {"id": q.id, "recompensa": {"xp": xp_rec(r.get("xp", 0)), "bronze": int(r.get("bronze", 0)), "itens": itens, "fragmentos": int(r.get("fragmentos", 0))},
		"nivelTrava": c.get("nivelTrava"), "fragmentosExtra": int(c.get("fragmentosExtra", 0)), "subclasse": Combate._b(q.get("subclasse"))}
	out.merge(xpr)
	if barco_novo.size():
		out.barcosFeitos = feitos
		out.barcoNovo = barco_novo
	return out

func _missao_nivel(_m: Dictionary, c: Dictionary, _cx: Dictionary) -> Variant:
	return {"semMudar": true, "nivel": int(c.get("level", 1)), "xp": int(c.get("xp", 0))}

func _bestiario_ver(_m: Dictionary, c: Dictionary, _cx: Dictionary) -> Variant:
	var kills := {}
	for k in c.statsSrv:
		if str(k).begins_with("best:"):
			kills[str(k).substr(5)] = int(c.statsSrv[k])
	return {"semMudar": true, "kills": kills}

func _missao_progresso(_m: Dictionary, c: Dictionary, _cx: Dictionary) -> Variant:
	var S: Dictionary = c.missoesSrv
	return {"semMudar": true, "prog": S.prog.duplicate(true), "progJogo": S.get("progJogo", {}).duplicate(true), "aceitas": S.aceitas.keys(), "pagas": S.pagas.keys(), "conquistas": S.conquistas.keys(), "stats": c.statsSrv.duplicate(), "tutorial": tut(c)}

# objetivo que só o jogo vê (abrir janela, equipou…): o servidor só guarda (não confere, como o HTML) — só de missão aceita e tipo do jogo
func _missao_jogo(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Variant:
	var S: Dictionary = c.missoesSrv
	var q := quest(m.get("id"))
	if q.is_empty() or not S.aceitas.has(q.id):
		return Recusa.new("Essa missão não está ativa.")
	var ei := str(m.get("k", "")).split(":")
	if ei.size() != 2 or not ei[0].is_valid_int() or not ei[1].is_valid_int() or int(ei[0]) >= q.etapas.size() or int(ei[1]) >= q.etapas[int(ei[0])].objetivos.size():
		return Recusa.new("Objetivo inválido.")
	var o: Dictionary = q.etapas[int(ei[0])].objetivos[int(ei[1])]
	if o.t in RegrasMissoes.CONTA_SERVIDOR or o.t in ESTADO:
		return Recusa.new("Esse objetivo o servidor conta.")
	if not S.get("progJogo") is Dictionary:
		S.progJogo = {}
	if not S.progJogo.get(q.id) is Dictionary:
		S.progJogo[q.id] = {}
	S.progJogo[q.id][m.k] = clampi(int(m.get("n", 0)), 0, int(o.get("qtd", 1)))
	return {"semAviso": true}

# falar com o NPC (objetivo "falar"): o servidor confere que você está perto dele
func _missao_falar(m: Dictionary, c: Dictionary, cx: Dictionary) -> Variant:
	var p = cx.get("pos")
	if not p is Dictionary:
		return Recusa.new("Sem posição.")
	var npc = m.get("npc") if m.get("npc") is String else null
	var loja = str(m.get("loja")).left(40) if m.get("loja") is String else null
	if npc:
		var n = D().get("quests", {}).get("npcs", {}).get(npc)
		var tw = D().get("world", {}).get("net", {}).get("towns", {}).get(n.get("cidade")) if n is Dictionary else null
		if not tw is Array:
			return Recusa.new("NPC desconhecido.")
		var alvo := Vector2((float(tw[0]) + float(n.get("dx", 0))) * 32, (float(tw[1]) + float(n.get("dy", 0))) * 32)
		if p.mapa == "mundo" and alvo.distance_to(Vector2(float(p.x), float(p.y))) > 6 * 32:
			banco.registrar("seguranca:falar-longe", cx.conta.get("id"), cx.get("ip"), "%s: falou com %s de longe" % [cx.pers.nome, npc])
			return Recusa.new("Chegue perto do NPC.")
	elif loja:
		if not I().size() or not D().items.get("shops", {}).has(loja):
			return Recusa.new("Loja desconhecida.")
		if lojas.longe_do_npc(cx) != "":
			return Recusa.new("Chegue perto do NPC.")
	else:
		return Recusa.new("Com quem?")
	evento_em(c, {"t": "falar", "npc": npc, "loja": loja})
	return {}

func _conquista_resgatar(m: Dictionary, c: Dictionary, _cx: Dictionary) -> Variant:
	var a := conq(m.get("id"))
	if a.is_empty():
		return Recusa.new("Conquista desconhecida.")
	var S: Dictionary = c.missoesSrv
	if S.conquistas.has(a.id):
		return Recusa.new("Essa conquista já foi resgatada.")
	var vista = valor_conquista(c, a)
	if vista != null and int(vista) < int(a.get("qtd", 1)):
		return Recusa.new("O servidor ainda não vê essa conquista cumprida.")
	var r: Dictionary = a.get("recompensa", {}) if a.get("recompensa") is Dictionary else {}
	for id in r.get("itens", {}):
		var e = _dar(c, id, int(r.itens[id]), "o prêmio da conquista")
		if e is Recusa:
			return e
	c.currency.bronze = int(c.currency.get("bronze", 0)) + int(r.get("bronze", 0))
	S.conquistas[a.id] = agora()
	var out := {"id": a.id, "recompensa": {"xp": xp_rec(r.get("xp", 0)), "bronze": int(r.get("bronze", 0)), "itens": r.get("itens", {})}}
	out.merge(_xp_pers(c, xp_rec(r.get("xp", 0))))
	return out

# o contador de uma conquista que o servidor conhece (null = do jogo)
static func valor_conquista(c: Dictionary, a: Dictionary) -> Variant:
	var k := str(a.get("stat", ""))
	var S: Dictionary = c.get("missoesSrv", {})
	if k == "nivel":
		return int(c.get("level", 1))
	if k.begins_with("prof:"):
		return int(c.get("professions", {}).get(k.substr(5), {}).get("level", 0))
	if k.begins_with("missao:"):
		return 1 if S.get("pagas", {}).has(k.substr(7)) else 0
	if k == "missoes":
		return S.get("pagas", {}).keys().filter(func(id): return not quest(id).is_empty()).size()
	if k == "conquistas":
		return S.get("conquistas", {}).size()
	if k == "bronze":
		return int(c.get("currency", {}).get("bronze", 0))
	if RegrasMissoes.chave_do_servidor(k):
		return int(c.get("statsSrv", {}).get(k, 0))
	return null

# ---------------------------------------------------------------- o servidor viu acontecer (chamar DEPOIS que a ação deu certo)
var ao_evento := Callable()   # (cx, d): a guilda conta a contribuição (servidor/guilda_evo.gd)

func evento(cx: Dictionary, d: Dictionary) -> void:
	if not cx.get("ch") is Dictionary:
		return
	if ao_evento.is_valid() and cx.get("pers") != null:
		ao_evento.call(cx, d)
	if not d.get("t") in RegrasMissoes.CONTA_SERVIDOR:
		return
	garantir(cx.ch)
	if evento_em(cx.ch, d):
		cx.sujo = true
		Rede.avisar(cx.id, "missao:prog", {"prog": cx.ch.missoesSrv.prog, "evento": d.t})
	else:
		cx.sujo = true

# soma nos contadores da vida toda e nos objetivos das missões aceitas; true = algum objetivo andou
func evento_em(c: Dictionary, d: Dictionary) -> bool:
	if not d.get("t") in RegrasMissoes.CONTA_SERVIDOR:
		return false
	garantir(c)
	RegrasMissoes.estatistica(c.statsSrv, d.t, d)
	var S: Dictionary = c.missoesSrv
	var andou := false
	for qid in S.aceitas:
		var q := quest(qid)
		var P = S.prog.get(qid)
		if q.is_empty() or not P is Dictionary:
			continue
		for e in q.etapas.size():
			var objs: Array = q.etapas[e].objetivos
			for i in objs.size():
				var o: Dictionary = objs[i]
				if o.t in ESTADO:
					continue
				var n := RegrasMissoes.casa(o, d.t, d)
				if n:
					var k := "%d:%d" % [e, i]
					P[k] = mini(int(o.get("qtd", 1)), int(P.get(k, 0)) + n)
					andou = true
	return andou

# região e "chegar" pela posição (monstros.aoRegiao / chegouPonto do HTML)
func _vigiar() -> void:
	for cx in mundo.conexoes.values():
		var p = cx.get("pos")
		if cx.get("ch") == null or not p is Dictionary or p.get("mapa") != "mundo":
			continue
		var rid := mapa.regiao(float(p.x), float(p.y)) if mapa != null else ""
		if rid != "" and rid != cx.get("ultRegiao"):
			cx.ultRegiao = rid
			var reg := Combate.reg(D(), rid)
			evento(cx, {"t": "regiao", "id": rid, "continente": reg.get("continent"), "mar": reg.get("zone") == "mar"})
		var S = cx.ch.get("missoesSrv", {}).get("aceitas", {})
		for id in S:
			var q := quest(id)
			for et in q.get("etapas", []):
				for o in et.objetivos:
					if o.t == "chegar" and o.get("ponto") is Array and Vector2(float(p.x) / 32, float(p.y) / 32).distance_to(Vector2(float(o.ponto[0]), float(o.ponto[1]))) <= float(o.get("raio", 4)):
						if not cx.get("chegou") is Dictionary:
							cx.chegou = {}
						var k := "%s:%s:%s" % [id, S[id], o.alvo]
						if not cx.chegou.has(k):
							cx.chegou[k] = true
							evento(cx, {"t": "chegar", "alvo": o.alvo})

# administrador: muda o nível das profissões (painel/testes)
func admin_profissao(cx: Dictionary, m: Dictionary) -> Dictionary:
	var n := int(m.get("nivel", 0))
	var cap := int(G().get("levelCap", 60))
	if n < 1 or n > cap:
		return {"erro": "Nível de 1 a %d." % cap}
	garantir(cx.ch)
	var todas: bool = str(m.get("prof")) == "*"
	var l: Array = Coleta.profs_padrao(G()).keys() if todas else [m.get("prof")]
	for pr in l:
		if not cx.ch.professions.has(pr):
			return {"erro": "Profissão desconhecida."}
		cx.ch.professions[pr] = {"level": n, "xp": 0}
	cx.sujo = true
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	return {"ok": true}
