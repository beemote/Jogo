extends Node
class_name MundoServidor
# MUNDO COMPARTILHADO (como server/src/mundo.js do HTML): quem está em qual mapa e onde. Cada jogador manda a própria posição ("pos",
# rápida); o servidor confere (servidor/seguranca.gd) e, posHz vezes por segundo, manda para cada um só os jogadores do MESMO mapa a até
# raioVisaoPx ("vis"); quem entra na visão chega com nome, classe, nível e aparência ("jog+"); quem sai, "jog-". Chat local também
# respeita mapa e distância. Mapa = "mundo", "masm:<id>" (masmorra) ou "int:<sala>_<porta>" (dentro de um prédio).
# A APARÊNCIA (o desenho do herói) é decidida aqui, pela classe do personagem (Boneco.do_heroi) — o aparelho não escolhe.

signal violou(cx: Dictionary, v: Dictionary)

const DIRS := ["up", "down", "left", "right"]
var R: Dictionary                 # dados/servidor.json → rede
var seg: Seguranca
var conexoes := {}                # id da conexão → cx (só quem está no mundo, com personagem)
var _mapa := RegEx.create_from_string("^(mundo|masm:[a-z0-9_]{1,24}|int:[A-Za-z0-9_]{1,40})$")
var _anim := RegEx.create_from_string("^[a-z_]{1,16}$")
var _t := 0.0
var preso_fora := Callable()      # (cx, mapa) → true = preso tentando sair da cela (servidor/pvp_servidor.gd): a posição não vale
var masm_ok := Callable()         # (cx, mapa) → false = mapa de masmorra que o servidor não deu (ou saindo dela sem a saída) — servidor/masmorras_servidor.gd
var naval_bordo := Callable()     # (cx) → tripulante: a posição é a do navio do dono (servidor/naval_servidor.gd) / null
var veic_pos := Callable()        # (cx, novo, m) dirigindo: o veículo vai junto e desgasta (servidor/veiculos_servidor.gd)
var veic_carona := Callable()     # (cx) → passageiro: a posição é a do veículo de quem dirige / null
var naval_pos := Callable()       # (cx, novo, m) → navegando: {t, d, s} / "" = não vale (fora da água) / null (servidor/naval_servidor.gd)

func _init(rede: Dictionary, s: Seguranca) -> void:
	R = rede
	seg = s

func pub(cx: Dictionary) -> Dictionary:
	var p: Dictionary = cx.pers
	return {"id": cx.jid, "nome": p.nome, "classe": p.classe, "nivel": int(p.nivel), "skin": cx.get("skin", ""), "faccao": p.get("faccao"), "cor": cx.get("cor", ""),
		"guilda": cx.get("guilda"), "guildaNome": cx.get("guildaNome"), "guildaCor": cx.get("guildaCor"),
		"titulo": cx.ch.get("titulo") if cx.get("ch") is Dictionary else null}   # a guilda vem do servidor social (Etapa 8)

func perto(a: Dictionary, b: Dictionary) -> bool:
	return a != b and a.get("pos") != null and b.get("pos") != null and a.pos.mapa == b.pos.mapa and Vector2(float(a.pos.x) - float(b.pos.x), float(a.pos.y) - float(b.pos.y)).length() <= float(R.get("raioVisaoPx", 1800))

func _process(d: float) -> void:
	_t += d
	var passo := 1.0 / float(R.get("posHz", 10))
	if _t < passo:
		return
	_t = fmod(_t, passo)
	tick()

# a visão de cada um: quem está perto, quem entrou e quem saiu
func tick() -> void:
	for a in conexoes.values():
		if a.get("pos") == null:
			continue
		var agora := {}
		var lista := []
		for b in conexoes.values():
			if perto(a, b):
				agora[b.jid] = b
				lista.append([b.jid, roundi(float(b.pos.x)), roundi(float(b.pos.y)), b.pos.dir, b.pos.anim, b.pos.get("barco", 0), b.pos.get("bordo", 0), b.pos.get("veic", 0), b.pos.get("carona", 0)])   # barco: { t, d, s } (o navio que ele pilota); bordo: o dono do navio em que ele é tripulante
		for id in agora:
			if not a.vendo.has(id):
				Rede.avisar(a.id, "jog+", pub(agora[id]))
		for id in a.vendo:
			if not agora.has(id):
				Rede.avisar(a.id, "jog-", {"id": id})
		a.vendo = agora.keys()
		if lista.size():
			Rede.avisar_rapido(a.id, "vis", {"j": lista})

func entrar(cx: Dictionary, pos: Dictionary) -> void:
	cx.jid = "p%d" % int(cx.pers.id)
	cx.vendo = []
	cx.chat = []
	cx.erase("mov")
	cx.skin = Boneco.do_heroi(str(cx.pers.classe), str(cx.get("ch", {}).get("specId", "") if cx.get("ch") else ""))
	cx.pos = {"mapa": "mundo", "x": float(pos.x), "y": float(pos.y), "dir": str(pos.get("dir", "down")), "anim": "idle"}
	cx.ultMundo = {"x": cx.pos.x, "y": cx.pos.y}   # último lugar no mapa aberto (dentro de casa vale a porta)
	seg.conferir_pos(cx, cx.pos, Time.get_ticks_msec())
	conexoes[cx.id] = cx

func sair(cx: Dictionary) -> void:
	if not conexoes.has(cx.id):
		return
	conexoes.erase(cx.id)
	for o in conexoes.values():
		if cx.jid in o.vendo:
			o.vendo.erase(cx.jid)
			Rede.avisar(o.id, "jog-", {"id": cx.jid})
	cx.pos = null

func _num(v) -> bool:
	return (v is float or v is int) and absf(float(v)) <= 1e7

func posicao(cx: Dictionary, m: Dictionary) -> void:
	if not conexoes.has(cx.id) or not _num(m.get("x")) or not _num(m.get("y")):
		return
	var mapa := str(m.get("mapa", "mundo"))
	if _mapa.search(mapa) == null:
		return
	if preso_fora.is_valid() and preso_fora.call(cx, mapa):
		return
	if masm_ok.is_valid() and not masm_ok.call(cx, mapa):   # entrar/sair da masmorra é decidido pelo servidor
		Rede.avisar(cx.id, "pos:corrigir", {"x": cx.pos.x, "y": cx.pos.y, "mapa": cx.pos.mapa})
		return
	if naval_bordo.is_valid():
		var pb = naval_bordo.call(cx)
		if pb is Dictionary:   # tripulante: a posição é a do navio (o aparelho dele não move)
			cx.pos = pb
			return
	if veic_carona.is_valid():
		var pc = veic_carona.call(cx)
		if pc is Dictionary:   # passageiro: a posição é a do veículo
			cx.pos = pc
			return
	var novo := {"mapa": mapa, "x": float(m.x), "y": float(m.y), "dir": m.dir if m.get("dir") in DIRS else "down", "anim": m.anim if m.get("anim") is String and _anim.search(m.anim) != null else "idle"}
	if not cx.conta.get("admin", false):
		var v := seg.conferir_pos(cx, novo, Time.get_ticks_msec(), bool(cx.get("noBarco", false)) or (cx.get("ch") is Dictionary and cx.ch.get("vehicle") is String))
		# saiu de um prédio/masmorra de volta ao mundo: tem de reaparecer perto de onde entrou (senão a troca de mapa seria um teleporte)
		if v.is_empty() and mapa == "mundo" and cx.pos.mapa != "mundo" and Vector2(novo.x - float(cx.ultMundo.x), novo.y - float(cx.ultMundo.y)).length() > float(seg.MV.get("saltoPx", 900)):
			if Time.get_ticks_msec() < int(cx.get("saltoLivreAte", 0)):
				cx.saltoLivreAte = 0
			else:
				v = {"tipo": "salto", "detalhe": "voltou ao mundo longe da porta"}
		if not v.is_empty():
			violou.emit(cx, v)
			if not conexoes.has(cx.id):
				return   # expulso agora mesmo
			if v.tipo == "velocidade" or v.tipo == "salto":   # posição impossível: não vale — o aparelho volta para a última boa
				if mapa == "mundo" and cx.pos.mapa != "mundo":
					cx.pos = {"mapa": "mundo", "x": float(cx.ultMundo.x), "y": float(cx.ultMundo.y), "dir": novo.dir, "anim": "idle"}
				cx.mov.ult = {"mapa": cx.pos.mapa, "x": cx.pos.x, "y": cx.pos.y, "t": Time.get_ticks_msec()}
				Rede.avisar(cx.id, "pos:corrigir", {"x": cx.pos.x, "y": cx.pos.y, "mapa": cx.pos.mapa})
				return
	if naval_pos.is_valid():
		var b = naval_pos.call(cx, novo, m)
		if b is String:   # navegando fora da água: não vale
			if cx.get("mov") is Dictionary:
				cx.mov.ult = {"mapa": cx.pos.mapa, "x": cx.pos.x, "y": cx.pos.y, "t": Time.get_ticks_msec()}
			Rede.avisar(cx.id, "pos:corrigir", {"x": cx.pos.x, "y": cx.pos.y, "mapa": cx.pos.mapa})
			return
		if b is Dictionary:
			novo.barco = b
	if veic_pos.is_valid():
		veic_pos.call(cx, novo, m)
	cx.pos = novo
	if mapa == "mundo":
		cx.ultMundo = {"x": novo.x, "y": novo.y}

# subiu de nível (ou trocou de classe): quem já vê recebe de novo (nome, nível, desenho)
func anunciar_nivel(cx: Dictionary) -> void:
	if cx.get("ch") == null:
		return
	cx.pers.nivel = int(cx.ch.get("level", 1))
	cx.skin = Boneco.do_heroi(str(cx.ch.get("classId", cx.pers.classe)), str(cx.ch.get("specId", "")) if cx.ch.get("specId") else "")
	for o in conexoes.values():
		if cx.get("jid", "") in o.get("vendo", []):
			Rede.avisar(o.id, "jog+", pub(cx))

# quem já vê recebe de novo (a guilda mudou, por exemplo)
func anunciar(cx: Dictionary) -> void:
	for o in conexoes.values():
		if cx.get("jid", "") in o.get("vendo", []):
			Rede.avisar(o.id, "jog+", pub(cx))

# chat local (perto). quem: quem pode receber (o servidor social tira quem bloqueou quem fala)
func chat(cx: Dictionary, m: Dictionary, quem := Callable()) -> Dictionary:
	if not conexoes.has(cx.id):
		return {"erro": "Entre no mundo primeiro."}
	var texto := ""
	for ch in str(m.get("texto", "")):
		if ch.unicode_at(0) >= 32 and ch.unicode_at(0) != 127:
			texto += ch
	texto = texto.strip_edges().left(int(R.get("chatMax", 200)))
	if texto == "":
		return {"erro": "Mensagem vazia."}
	var agora := Time.get_ticks_msec()
	cx.chat = cx.chat.filter(func(t): return agora - t < 1000)
	if cx.chat.size() >= int(R.get("chatPorSegundo", 2)):
		return {"erro": "Devagar no chat."}
	cx.chat.append(agora)
	var msg := {"de": cx.jid, "nome": cx.pers.nome, "texto": texto, "canal": "local", "deId": int(cx.pers.id)}
	if cx.get("guilda"):
		msg.tag = cx.guilda
	Rede.avisar(cx.id, "chat", msg)
	for o in conexoes.values():
		if perto(cx, o) and (not quem.is_valid() or quem.call(o)):
			Rede.avisar(o.id, "chat", msg)
	return {"ok": true}
