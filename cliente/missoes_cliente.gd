extends Node
class_name MissoesCliente
# MISSÕES E CONQUISTAS NO JOGO (src/core/Missoes.js do HTML). O SERVIDOR é o dono (servidor/progresso_servidor.gd): aceitas, pagas, a contagem
# dos objetivos que ele vê (matar, coletar, pescar…), os contadores das conquistas. O jogo só mostra e pede; os objetivos que só o jogo vê
# (abrir uma janela, equipou…) ele avisa com "missao:jogo" (o servidor guarda, como o HTML guardava no personagem).
#   • etapa atual = a 1ª com objetivo faltando; pronta = todas cumpridas → volte ao NPC (marca "?" em cima dele).
#   • conquistas: quando o contador chega, pede "conquista:resgatar" (uma por vez, com folga).

signal mudou   # a lista/a contagem mudou (o rastreador e as janelas redesenham)
signal mensagem(t: String)

const DE_ESTADO := ["ter", "equipar", "nivel", "profissao", "barco", "terreno", "bronze", "missao", "regiao", "cristal", "cercado"]
var jogo: Jogo
var aceitas: Array = []
var pagas: Array = []
var prog := {}        # do servidor: id → { "e:i": n }
var prog_jogo := {}   # os que só o jogo vê: id → { "e:i": n }
var stats := {}
var conquistas: Array = []
var tutorial := false
var _fila: Array = []
var _fila_t := 0.0
var _recusa := {}
var _pedindo := {}

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(func(t, d):
		if t == "missao:prog":
			prog = d.get("prog", prog)
			conferir()
		elif t == "pers:itens" or t == "mob:mortes" or t == "jog:vida":
			agendar())   # depois que o jogo guardou os itens/o nível
	if jogo.online:
		sincronizar()

static func D() -> Dictionary:
	return Dados.tabelas
static func lista() -> Array:
	return D().get("quests", {}).get("quests", [])
static func por_id(id) -> Dictionary:
	for q in lista():
		if q.id == id:
			return q
	return {}
static func npc(id) -> Dictionary:
	return D().get("quests", {}).get("npcs", {}).get(id, {})

func sincronizar() -> void:
	var x := await Rede.pedir("missao:progresso")
	if x.has("erro"):
		return
	aceitas = x.get("aceitas", [])
	pagas = x.get("pagas", [])
	prog = x.get("prog", {})
	prog_jogo = x.get("progJogo", {})
	stats = x.get("stats", {})
	conquistas = x.get("conquistas", [])
	tutorial = Combate._b(x.get("tutorial"))
	conferir()

func lado() -> String:
	var F: Dictionary = D().game.get("faccoes", {})
	return str(F.get("lista", {}).get(jogo.faccao, {}).get("nome", "Aerith")) if F.get("ativo") else "Aerith"

func feita(id) -> bool:
	return id in pagas
func ativa(id) -> bool:
	return id in aceitas
func visivel(q: Dictionary) -> bool:
	return RegrasMissoes.visivel(q, tutorial)
func requer_ok(r) -> bool:
	return RegrasMissoes.requer_feito(lista(), r, tutorial, feita)

func do_outro_lado(q: Dictionary, fundo := 0) -> bool:
	if q.get("soLado") and q.get("lado") and q.lado != lado():
		return true
	return fundo < 12 and q.get("requer", []).any(func(r): return not feita(r) and not por_id(r).is_empty() and do_outro_lado(por_id(r), fundo + 1))

func liberada(q: Dictionary) -> bool:   # pode aceitar agora?
	if feita(q.id) or ativa(q.id) or do_outro_lado(q) or not visivel(q):
		return false
	if D().game.get("missoesSequencia") != false and not RegrasMissoes.anterior_pendente(lista(), q, lado(), feita, tutorial).is_empty():
		return false
	return q.get("requer", []).all(requer_ok)

# quanto o personagem já tem de um objetivo de estado
func estado(o: Dictionary) -> int:
	var a = o.get("alvo")
	var it: Dictionary = jogo.itens
	match str(o.t):
		"ter": return ProgressoServidor.contar_alvo(it.get("inventory", []), a)
		"equipar":
			var eq: Dictionary = it.get("equipment", {})
			if eq.has(a):
				return 1 if eq[a] else 0
			return 1 if eq.values().any(func(id): return id and ProgressoServidor.casa_alvo(id, a)) else 0
		"nivel": return int(jogo.hud.nivel)
		"profissao": return int(it.get("professions", {}).get(a, {}).get("level", 0)) if it.get("professions") is Dictionary else 0
		"barco": return 1 if stats.get("barco:%s" % a if a else "barcos") else 0
		"terreno": return int(stats.get("terrenos", 0))
		"bronze": return int(it.get("bronze", 0))
		"missao": return 1 if feita(a) else 0
		"regiao": return 1 if stats.get(str(a) if str(a).begins_with("cont:") else "regiao:%s" % a) else 0
		"cristal": return Talentos.cristais_postos({"talents": jogo.talents})
		"cercado": return 1 if jogo.fazendas.fazendas.values().any(func(f): return jogo.fazendas.minha(f) and (f.get("quadras", {}) as Dictionary).values().has("cercado")) else 0
	return 0

# objetivos de uma etapa: [{ texto, n, qtd, ok }]
func objetivos(q: Dictionary, e: int) -> Array:
	var out := []
	var P: Dictionary = prog.get(q.id, {})
	var PJ: Dictionary = prog_jogo.get(q.id, {})
	var objs: Array = q.etapas[e].objetivos
	for i in objs.size():
		var o: Dictionary = objs[i]
		var qtd := int(o.get("qtd", 1))
		var k := "%d:%d" % [e, i]
		var n := 0
		if o.t in DE_ESTADO:
			n = estado(o)
		elif o.t in RegrasMissoes.CONTA_SERVIDOR:
			n = maxi(int(P.get(k, 0)), RegrasMissoes.no_inventario(o, jogo.itens.get("inventory", []), D().items.items, D().get("farm", {})))
		else:
			n = int(PJ.get(k, 0))
		n = mini(qtd, n)
		out.append({"texto": texto_obj(o), "n": n, "qtd": qtd, "ok": n >= qtd, "o": o})
	return out

func etapa(q: Dictionary) -> int:   # a 1ª etapa com objetivo faltando (a última se todas cumpridas)
	for e in q.etapas.size():
		if not objetivos(q, e).all(func(x): return x.ok):
			return e
	return q.etapas.size() - 1

func pronta(q: Dictionary) -> bool:
	if not ativa(q.id):
		return false
	for e in q.etapas.size():
		if not objetivos(q, e).all(func(x): return x.ok):
			return false
	return true

static func texto_obj(o: Dictionary) -> String:
	if o.get("texto"):
		return str(o.texto)
	var q := int(o.get("qtd", 1))
	var a = o.get("alvo")
	match str(o.t):
		"matar": return "Derrote %d× %s" % [q, "monstro de elite" if a == "elite" else (("monstros da família %s" % str(a).substr(8)) if str(a).begins_with("familia:") else (a if a else "monstros"))]
		"ter": return "Tenha %d× %s" % [q, D().items.items.get(a, {}).get("name", a)]
		"nivel": return "Chegue ao nível %d" % q
		"profissao": return "%s no nível %d" % [str(a).capitalize(), q]
	return "%s %s ×%d" % [o.t, a if a else "", q]

func recompensa(q: Dictionary) -> Dictionary:
	var r: Dictionary = q.get("recompensa", {}) if q.get("recompensa") is Dictionary else {}
	var out := {"xp": ProgressoServidor.xp_rec(r.get("xp", 0)), "bronze": int(r.get("bronze", 0)), "itens": (r.get("itens", {}) as Dictionary).duplicate()}
	var pc: Dictionary = r.get("porClasse", {}) if r.get("porClasse") is Dictionary else {}
	var pcl: Dictionary = pc.get(jogo.classe, pc.get(Classes.base(D(), jogo.classe), {}))
	for id in pcl:
		out.itens[id] = int(out.itens.get(id, 0)) + int(pcl[id])
	return out

func texto_recompensa(q: Dictionary) -> String:
	var r := recompensa(q)
	var l := []
	if r.xp:
		l.append("%d XP" % r.xp)
	if r.bronze:
		l.append("%d ouro" % r.bronze)
	for id in r.itens:
		l.append("%d× %s" % [int(r.itens[id]), D().items.items.get(id, {}).get("name", id)])
	return " · ".join(l)

# o que este NPC tem para o jogador agora
func do_npc(npc_id) -> Dictionary:
	var out := {"prontas": [], "disponiveis": [], "ativas": []}
	if not npc_id:
		return out
	for q in lista():
		if ativa(q.id):
			if q.get("npcFim", q.get("npc")) == npc_id:
				(out.prontas if pronta(q) else out.ativas).append(q)
		elif q.get("npc") == npc_id and liberada(q):
			out.disponiveis.append(q)
	return out

func marca(npc_id) -> String:
	var m := do_npc(npc_id)
	return "?" if m.prontas.size() else ("!" if m.disponiveis.size() else ("…" if m.ativas.size() else ""))

# ---------------------------------------------------------------- ações (o servidor decide)
func aceitar(id: String) -> void:
	if _pedindo.has(id):
		return
	_pedindo[id] = true
	var x := await Rede.pedir("missao:aceitar", {"id": id})
	_pedindo.erase(id)
	if x.has("erro"):
		mensagem.emit("Missão: %s" % x.erro)
		return
	if not id in aceitas:
		aceitas.append(id)
	prog[id] = {}
	prog_jogo[id] = {}
	mensagem.emit("Missão aceita: %s." % por_id(id).get("nome", id))
	conferir()

func abandonar(id: String) -> void:
	var x := await Rede.pedir("missao:abandonar", {"id": id})
	if x.has("erro"):
		mensagem.emit(str(x.erro))
		return
	aceitas.erase(id)
	prog.erase(id)
	mensagem.emit("Missão abandonada: %s." % por_id(id).get("nome", id))
	mudou.emit()

func entregar(id: String) -> void:
	if _pedindo.has(id):
		return
	_pedindo[id] = true
	var q := por_id(id)
	var x := await Rede.pedir("missao:entregar", {"id": id})
	_pedindo.erase(id)
	if x.has("erro"):
		mensagem.emit("Missão: %s" % x.erro)
		if "ainda não viu" in str(x.erro):
			sincronizar()
		return
	aceitas.erase(id)
	prog.erase(id)
	if not id in pagas:
		pagas.append(id)
	mensagem.emit("Missão concluída: %s! %s" % [q.get("nome", id), texto_recompensa(q)])
	if x.get("barcosFeitos") is Array:   # missão de barco paga: o barco já está no V (HTML 8.459)
		if jogo.naval:
			jogo.naval.feitos = x.barcosFeitos
			jogo.naval.mudou.emit()
		mensagem.emit("Seu barco está na janela de Veículos (V): abra e toque em Invocar perto da água.")
	if x.get("subclasse"):
		jogo._ver_subclasse(int(x.get("nivel", jogo.hud.nivel)))
	conferir()

# o jogo viu acontecer (abrir janela, equipou…): soma nos objetivos que só o jogo vê e avisa o servidor
func evento(tipo: String, d := {}) -> void:
	Som.evento("q:" + tipo, d)   # o som do acontecimento (audio.json → eventos)
	for id in aceitas:
		var q := por_id(id)
		if q.is_empty():
			continue
		for e in q.etapas.size():
			var objs: Array = q.etapas[e].objetivos
			for i in objs.size():
				var o: Dictionary = objs[i]
				if o.t in DE_ESTADO or o.t in RegrasMissoes.CONTA_SERVIDOR:
					continue
				var n := RegrasMissoes.casa(o, tipo, d)
				if n:
					if not prog_jogo.get(id) is Dictionary:
						prog_jogo[id] = {}
					var k := "%d:%d" % [e, i]
					var v := mini(int(o.get("qtd", 1)), int(prog_jogo[id].get(k, 0)) + n)
					if v != int(prog_jogo[id].get(k, 0)):
						prog_jogo[id][k] = v
						if jogo.online:
							Rede.pedir("missao:jogo", {"id": id, "k": k, "n": v})
	conferir()

var _agendado := false
func agendar() -> void:   # várias mudanças no mesmo quadro = uma conferida só
	if _agendado:
		return
	_agendado = true
	await get_tree().process_frame
	_agendado = false
	conferir()

var _prontas := {}
func conferir() -> void:   # avisa missão pronta e confere as conquistas
	for id in aceitas:
		var q := por_id(id)
		if q.is_empty():
			continue
		var pr := pronta(q)
		if pr and not _prontas.has(id):
			_prontas[id] = true
			mensagem.emit("Missão pronta: %s. Volte a falar com %s." % [q.nome, npc(q.get("npcFim", q.get("npc"))).get("nome", "quem pediu")])
		elif not pr:
			_prontas.erase(id)
	_conquistas()
	mudou.emit()

# ---------------------------------------------------------------- conquistas
func valor(a: Dictionary) -> int:
	var c := {"level": int(jogo.hud.nivel), "professions": jogo.itens.get("professions", {}), "currency": {"bronze": int(jogo.itens.get("bronze", 0))},
		"missoesSrv": {"pagas": _dic(pagas), "conquistas": _dic(conquistas)}, "statsSrv": stats}
	var v = ProgressoServidor.valor_conquista(c, a)
	return int(v) if v != null else 0

static func _dic(l: Array) -> Dictionary:
	var d := {}
	for x in l:
		d[x] = 1
	return d

func _conquistas() -> void:
	if not jogo.online:
		return
	var ag := Time.get_ticks_msec()
	for a in D().get("achievements", {}).get("conquistas", []):
		if a.id in conquistas or a.id in _fila or valor(a) < int(a.get("qtd", 1)):
			continue
		if ag - int(_recusa.get(a.id, -999999)) < int(float(D().servidor.get("coleta", {}).get("missoes", {}).get("esperaRecusaS", 30)) * 1000):
			continue
		_fila.append(a.id)

func _process(d: float) -> void:   # um resgate por vez, com folga
	_fila_t -= d
	if _fila.is_empty() or _fila_t > 0:
		return
	_fila_t = 1.5
	var id: String = _fila.pop_front()
	var x := await Rede.pedir("conquista:resgatar", {"id": id})
	if x.has("erro") and not "já foi resgatada" in str(x.erro):
		_recusa[id] = Time.get_ticks_msec()
		return
	if not id in conquistas:
		conquistas.append(id)
	for a in D().get("achievements", {}).get("conquistas", []):
		if a.id == id:
			mensagem.emit("Conquista: %s! %s" % [a.get("nome", id), a.get("desc", "")])
	mudou.emit()

# ---------------------------------------------------------------- marcas em cima dos NPCs de missão (! pegar, ? entregar, … em andamento)
var _marca_t := 0.0
func _physics_process(d: float) -> void:
	_marca_t -= d
	if _marca_t > 0 or jogo.mundo == null:
		return
	_marca_t = 0.8
	for o in jogo.mundo.npcs:
		if not is_instance_valid(o):
			continue
		var n: Dictionary = o.get_meta("npc")
		if not n.get("quest"):
			continue
		var m := marca(n.quest)
		var no = o.get_node_or_null("MarcaMissao")
		if m == "":
			if no:
				o.remove_child(no)
				no.queue_free()
			continue
		if no == null or no.get_meta("m") != m:
			if no:
				o.remove_child(no)   # sai já (senão o novo ficaria com outro nome)
				no.queue_free()
			no = Nome.criar(m, 22, Color("#b9c4d8") if m == "…" else (Color("#7dff9a") if m == "?" else Color("#ffd24a")), 4.0, true)
			no.name = "MarcaMissao"
			no.set_meta("m", m)
			no.position = Vector2(0, -78)
			no.z_index = 50
			o.add_child(no)
			var tw: Tween = no.create_tween().set_loops()
			tw.tween_property(no, "position:y", -84.0, 0.7).set_trans(Tween.TRANS_SINE)
			tw.tween_property(no, "position:y", -78.0, 0.7).set_trans(Tween.TRANS_SINE)

# para onde a seta aponta (px do mundo): o NPC de entregar (pronta) ou o "onde" do objetivo que falta; null = nada
func alvo_seta() -> Variant:
	for id in aceitas:
		var q := por_id(id)
		if q.is_empty():
			continue
		if pronta(q):
			return pos_npc(q.get("npcFim", q.get("npc")))
		for o in objetivos(q, etapa(q)):
			if o.ok:
				continue
			var onde = o.o.get("onde")
			if onde is Dictionary:
				if onde.get("ponto") is Array:
					return Vector2(float(onde.ponto[0]) * 32, float(onde.ponto[1]) * 32)
				if onde.get("npc"):
					return pos_npc(onde.npc)
	return null

static func pos_npc(id) -> Variant:
	var n := npc(id)
	var t = D().get("world", {}).get("net", {}).get("towns", {}).get(n.get("cidade"))
	return Vector2((float(t[0]) + float(n.get("dx", 0))) * 32 + 16, (float(t[1]) + float(n.get("dy", 0))) * 32 + 30) if t is Array else null
