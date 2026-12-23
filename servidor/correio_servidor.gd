extends RefCounted
class_name CorreioServidor
# CORREIO — portado de server/src/correio.js do HTML (dono 15/10: "uma caixinha de correio em cada cidade principal, em cada vilarejo").
# Na caixa de correio o jogador escreve uma carta para outro personagem (pelo nome; os amigos aparecem para escolher), com uma mensagem e,
# se quiser, itens da mochila (com raridade e atributos) e ouro. Tudo é decidido AQUI, numa transação só: os anexos e o ouro saem de quem
# manda na hora e ficam guardados na carta (tabela correio) até quem recebe RETIRAR — vale mesmo offline. Quem recebe pode retirar, devolver
# (os anexos voltam para quem mandou) ou apagar (só sem anexos pendentes). Carta com anexos que vence volta sozinha para quem mandou (nada se
# perde); carta só com texto some. Regras: dados/servidor.json → correio. Quem bloqueou não recebe carta (servidor/social_servidor.gd).

const PADRAO := {"ativo": true, "soAmigos": false, "mesmaFaccao": false, "taxa": 5, "taxaPorAnexo": 2, "assuntoMax": 40, "textoMax": 400, "anexosMax": 4, "ouroMax": 1000000000,
	"validadeDias": 30, "caixaMax": 100, "enviadasMostrar": 30, "porMinuto": 6, "proibidos": {"uses": ["claimPlot", "summonBoat", "vehicle"], "ids": [], "campos": []}}

var banco: Banco
var social: SocialServidor
var H := {}
var _rx_ctrl := RegEx.create_from_string("[\\x{0000}-\\x{001f}\\x{007f}]")
var _rx_ctrl_texto := RegEx.create_from_string("[\\x{0000}-\\x{0009}\\x{000b}-\\x{001f}\\x{007f}]")
var _rx_esp := RegEx.create_from_string("\\s+")
var _rx_linhas := RegEx.create_from_string("\\n{3,}")

func _init(b: Banco, s: SocialServidor) -> void:
	banco = b
	social = s
	_pedidos()

static func R() -> Dictionary:
	var r := PADRAO.duplicate(true)
	r.merge(Dados.obter("servidor").get("correio", {}), true)
	return r

static func agora() -> int:
	return SocialServidor.agora()

static func proibido(id, d) -> bool:
	var P: Dictionary = R().get("proibidos", {})
	if not d is Dictionary:
		return true
	if d.get("use") in P.get("uses", []) or id in P.get("ids", []):
		return true
	for k in P.get("campos", []):
		if Combate._b(d.get(k)):
			return true
	return false

func limpa(s, n: int) -> String:
	var t := _rx_ctrl.sub(str(s if s != null else ""), " ", true)
	return _rx_esp.sub(t, " ", true).strip_edges().left(n)

func limpa_texto(s, n: int) -> String:
	var t := str(s if s != null else "").replace("\r", "")
	t = _rx_ctrl_texto.sub(t, " ", true)
	t = _rx_linhas.sub(t, "\n\n", true)
	return t.strip_edges().left(n)

# põe na mochila (item com atributos não empilha); devolve quanto entrou
static func por(inv: Array, id, meta, qtd: int) -> int:
	var d = Dados.tabelas.items.items.get(id, {})
	var st := 1 if meta != null else maxi(1, int(d.get("stack", 1)))
	var q := qtd
	if meta == null:
		for s in inv:
			if q > 0 and s is Dictionary and s.id == id and s.get("meta") == null and int(s.get("qty", 1)) < st:
				var a := mini(st - int(s.get("qty", 1)), q)
				s.qty = int(s.get("qty", 1)) + a
				q -= a
	for i in inv.size():
		if q <= 0:
			break
		if inv[i] == null:
			var a := mini(st, q)
			inv[i] = {"id": id, "qty": 1, "meta": meta.duplicate(true)} if meta != null else {"id": id, "qty": a}
			q -= a
	return qtd - q

func avisar(pid, t: String, m: Dictionary) -> void:
	social.empurra(pid, t, m)

func nao_lidas(pid: int) -> int:
	return int(banco.valor("SELECT COUNT(*) FROM correio WHERE paraId = ? AND apagada = 0 AND lida = 0", [pid]))

static func _anexos(c: Dictionary) -> Array:
	var a = JSON.parse_string(c.anexos) if c.get("anexos") is String and c.anexos != "" else null
	return a if a is Array else []

static func publica(c: Dictionary) -> Dictionary:
	var anexos := _anexos(c)
	var ret := int(c.retirada) != 0
	return {"id": int(c.id), "de": c.deNome, "deId": int(c.deId), "para": c.paraNome, "assunto": c.assunto, "texto": c.texto, "ouro": 0 if ret else int(c.ouro), "anexos": [] if ret else anexos,
		"anexosTinha": anexos.size(), "ouroTinha": int(c.ouro), "lida": int(c.lida) != 0, "retirada": ret, "devolvida": int(c.devolvida) != 0, "criado": int(c.criado), "expira": int(c.expira)}

static func pendente(c: Dictionary) -> bool:
	return int(c.retirada) == 0 and (int(c.ouro) > 0 or _anexos(c).size() > 0)

# carta nova (dentro de uma transação aberta por quem chama)
func inserir(de: Dictionary, para: Dictionary, assunto: String, texto: String, anexos: Array, ouro: int, t: int, devolvida := 0) -> int:
	return banco.inserir("INSERT INTO correio (deId, deNome, paraId, paraNome, assunto, texto, anexos, ouro, criado, expira, devolvida) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
		[int(de.id), str(de.nome), int(para.id), str(para.nome), assunto, texto, JSON.stringify(anexos) if anexos.size() else null, ouro, t, t + int(R().validadeDias) * 86400000, devolvida])

# cartas vencidas: com anexos/ouro voltam para quem mandou (uma vez: a devolvida não volta de novo, fica guardada); só texto some
func vencer() -> void:
	var t := agora()
	var l := banco.linhas("SELECT * FROM correio WHERE apagada = 0 AND expira <= ?", [t])
	if l.is_empty():
		return
	var avisos := []
	banco.transacao(func():
		for c in l:
			if not pendente(c):
				banco.executar("UPDATE correio SET apagada = 1 WHERE id = ?", [int(c.id)])
				continue
			if int(c.devolvida) != 0:   # já voltou uma vez: fica com o dono até ele retirar
				banco.executar("UPDATE correio SET expira = ? WHERE id = ?", [t + int(R().validadeDias) * 86400000, int(c.id)])
				continue
			banco.executar("UPDATE correio SET retirada = 1, apagada = 1 WHERE id = ?", [int(c.id)])
			inserir({"id": c.paraId, "nome": c.paraNome}, {"id": c.deId, "nome": c.deNome}, limpa("Devolvida: %s" % c.assunto, int(R().assuntoMax)), "%s não retirou a carta a tempo: o que você mandou voltou." % c.paraNome, _anexos(c), int(c.ouro), t, 1)
			avisos.append(int(c.deId))
		return true)
	for id in avisos:
		avisar(id, "correio:nova", {"de": "Correio", "assunto": "Carta devolvida", "n": nao_lidas(id)})

func _carta(m: Dictionary, cx: Dictionary) -> Variant:
	var id := int(m.id) if (m.get("id") is int or m.get("id") is float) else 0
	return banco.linha("SELECT * FROM correio WHERE id = ? AND paraId = ? AND apagada = 0", [id, int(cx.pers.id)])

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	var f = H.get(t)
	if f == null:
		return {"erro": "Pedido desconhecido."}
	if cx.get("ch") == null or cx.get("pers") == null:
		return {"erro": "Personagem ainda não carregado."}
	return f.call(m, cx)

func _pedidos() -> void:
	H["correio:regras"] = func(_m, _cx):
		var r := R()
		return {"taxa": r.taxa, "taxaPorAnexo": r.taxaPorAnexo, "assuntoMax": r.assuntoMax, "textoMax": r.textoMax, "anexosMax": r.anexosMax, "validadeDias": r.validadeDias, "soAmigos": Combate._b(r.soAmigos), "mesmaFaccao": Combate._b(r.mesmaFaccao)}
	H["correio:caixa"] = func(_m, cx):
		vencer()
		var r := R()
		var cartas := banco.linhas("SELECT * FROM correio WHERE paraId = ? AND apagada = 0 ORDER BY id DESC LIMIT ?", [int(cx.pers.id), int(r.caixaMax)]).map(publica)
		var enviadas := banco.linhas("SELECT * FROM correio WHERE deId = ? AND devolvida = 0 ORDER BY id DESC LIMIT ?", [int(cx.pers.id), int(r.enviadasMostrar)]).map(func(c):
			return {"id": int(c.id), "para": c.paraNome, "assunto": c.assunto, "criado": int(c.criado), "lida": int(c.lida) != 0, "retirada": int(c.retirada) != 0, "temAnexo": int(c.ouro) > 0 or c.get("anexos") is String})
		return {"cartas": cartas, "enviadas": enviadas, "naoLidas": cartas.filter(func(c): return not c.lida).size()}
	H["correio:ler"] = func(m, cx):
		var c = _carta(m, cx)
		if not c is Dictionary:
			return {"erro": "Carta não encontrada."}
		if int(c.lida) == 0:
			banco.executar("UPDATE correio SET lida = 1 WHERE id = ?", [int(c.id)])
		c.lida = 1
		return {"ok": true, "carta": publica(c), "naoLidas": nao_lidas(int(cx.pers.id))}
	H["correio:enviar"] = func(m, cx):
		vencer()
		var r := R()
		if not Combate._b(r.ativo):
			return {"erro": "O correio está fechado."}
		var nome := limpa(m.get("para"), 40)
		var assunto := limpa(m.get("assunto"), int(r.assuntoMax))
		if assunto == "":
			assunto = "Sem assunto"
		var texto := limpa_texto(m.get("texto"), int(r.textoMax))
		var ov = m.get("ouro", 0)
		var ouro := int(ov) if (ov is int or ov is float) and float(ov) == floorf(float(ov)) else -1
		if ov == null:
			ouro = 0
		var lista: Array = m.anexos.slice(0, 50) if m.get("anexos") is Array else []
		if nome == "":
			return {"erro": "Escreva para quem é a carta."}
		var dest = banco.linha("SELECT id, nome, faccao FROM personagens WHERE nome = ? AND apagado = 0", [nome])
		if not dest is Dictionary:
			return {"erro": "Ninguém se chama \"%s\"." % nome}
		var pid := int(cx.pers.id)
		var did := int(dest.id)
		if did == pid:
			return {"erro": "Você não pode mandar carta para você mesmo."}
		if social.bloqueou(did, pid):
			return {"erro": "%s não aceita cartas suas." % dest.nome}
		if social.bloqueou(pid, did):
			return {"erro": "Você bloqueou %s: desbloqueie para mandar carta." % dest.nome}
		if Combate._b(r.soAmigos) and not social.eh_amigo(pid, did):
			return {"erro": "%s não é seu amigo: o correio só entrega para amigos." % dest.nome}
		if Combate._b(r.mesmaFaccao) and cx.pers.get("faccao") and dest.get("faccao") and cx.pers.faccao != dest.faccao:
			return {"erro": "%s é do outro lado: o correio não atravessa a guerra." % dest.nome}
		if texto == "" and ouro == 0 and lista.is_empty():
			return {"erro": "A carta está vazia: escreva algo ou anexe um item/ouro."}
		if ouro < 0 or ouro > int(r.ouroMax):
			return {"erro": "Quantidade de ouro inválida."}
		if lista.size() > int(r.anexosMax):
			return {"erro": "No máximo %d anexos por carta." % int(r.anexosMax)}
		var t := agora()
		if int(banco.valor("SELECT COUNT(*) FROM correio WHERE deId = ? AND devolvida = 0 AND criado > ?", [pid, t - 60000])) >= int(r.porMinuto):
			return {"erro": "Calma: espere um pouco para mandar outra carta."}
		if int(banco.valor("SELECT COUNT(*) FROM correio WHERE paraId = ? AND apagada = 0", [did])) >= int(r.caixaMax):
			return {"erro": "A caixa de correio de %s está cheia." % dest.nome}
		var inv: Array = cx.ch.get("inventory", [])
		var vistos := {}
		var anexos := []
		for a in lista:
			var sl = a.get("slot") if a is Dictionary else null
			var slot := int(sl) if (sl is int or sl is float) and float(sl) == floorf(float(sl)) else -1
			var s = inv[slot] if slot >= 0 and slot < inv.size() else null
			if slot < 0 or vistos.has(slot) or not s is Dictionary or not s.get("id") is String:
				return {"erro": "Um dos anexos não está mais na mochila."}
			var d = Dados.tabelas.items.items.get(s.id)
			if proibido(s.id, d):
				return {"erro": "%s não pode ir pelo correio." % (d.get("name", "Esse item") if d is Dictionary else "Esse item")}
			var qv = a.get("qtd")
			if not (qv is int or qv is float) or float(qv) != floorf(float(qv)) or int(qv) < 1 or int(qv) > int(s.get("qty", 1)):
				return {"erro": "Quantidade inválida de %s." % d.get("name", s.id)}
			vistos[slot] = true
			anexos.append({"slot": slot, "itemId": s.id, "meta": s.meta.duplicate(true) if s.get("meta") is Dictionary else s.get("meta"), "qtd": int(qv)})
		var taxa := int(r.taxa) + int(r.taxaPorAnexo) * anexos.size()
		var custo := ouro + taxa
		if int(cx.ch.get("currency", {}).get("bronze", 0)) < custo:
			return {"erro": "Ouro insuficiente: a carta custa %d (%s%d de selo)." % [custo, ("%d anexado + " % ouro) if ouro else "", taxa]}
		var id := [0]
		var erro := social.em_transacao([pid], func():
			id[0] = inserir({"id": pid, "nome": cx.pers.nome}, dest, assunto, texto, anexos.map(func(a): return {"itemId": a.itemId, "meta": a.meta, "qtd": a.qtd}), ouro, t)
			if id[0] == 0:
				return "Erro no servidor."
			return social.mexer(pid, func(ch):   # por último
				var b := int(ch.get("currency", {}).get("bronze", 0))
				if b < custo:
					return "Ouro insuficiente."
				ch.currency.bronze = b - custo
				for a in anexos:
					var s = ch.inventory[a.slot] if a.slot < ch.inventory.size() else null
					if not s is Dictionary or s.id != a.itemId or int(s.get("qty", 1)) < a.qtd or not SocialServidor.mesmo(s.get("meta"), a.meta):
						return "A mochila mudou: tente de novo."
					if int(s.get("qty", 1)) > a.qtd:
						s.qty = int(s.get("qty", 1)) - a.qtd
					else:
						ch.inventory[a.slot] = null
				return ""))
		if erro != "":
			return {"erro": erro}
		banco.registrar("correio:enviar", cx.conta.id, cx.ip, "%s → %s: carta %d, %s%s (selo %d)" % [cx.pers.nome, dest.nome, id[0], ", ".join(anexos.map(func(a): return "%s×%d" % [a.itemId, a.qtd])) if anexos.size() else "sem itens", ", %d ouro" % ouro if ouro else "", taxa])
		avisar(did, "correio:nova", {"de": cx.pers.nome, "assunto": assunto, "n": nao_lidas(did)})
		return {"ok": true, "id": id[0], "taxa": taxa, "para": dest.nome}
	H["correio:retirar"] = func(m, cx):   # anexos → mochila, ouro → bolso (tudo ou nada)
		var c = _carta(m, cx)
		if not c is Dictionary:
			return {"erro": "Carta não encontrada."}
		if not pendente(c):
			return {"erro": "Essa carta não tem nada para retirar."}
		var anexos := _anexos(c)
		var inv: Array = cx.ch.get("inventory", []).duplicate(true)
		for a in anexos:
			if por(inv, a.itemId, a.get("meta"), int(a.qtd)) != int(a.qtd):
				return {"erro": "Mochila sem espaço para os anexos."}
		var pid := int(cx.pers.id)
		var erro := social.em_transacao([pid], func():
			banco.executar("UPDATE correio SET retirada = 1, lida = 1 WHERE id = ? AND retirada = 0", [int(c.id)])
			if int(banco.valor("SELECT changes()")) != 1:
				return "Você já retirou essa carta."
			return social.mexer(pid, func(ch):
				if int(c.ouro) > 0:
					ch.currency.bronze = int(ch.get("currency", {}).get("bronze", 0)) + int(c.ouro)
				for a in anexos:
					if por(ch.inventory, a.itemId, a.get("meta"), int(a.qtd)) != int(a.qtd):
						return "Mochila sem espaço para os anexos."
				return ""))
		if erro != "":
			return {"erro": erro}
		var n := 0
		for a in anexos:
			n += int(a.qtd)
		banco.registrar("correio:retirar", cx.conta.id, cx.ip, "%s: carta %d de %s — %d itens, %d ouro" % [cx.pers.nome, int(c.id), c.deNome, n, int(c.ouro)])
		return {"ok": true, "ouro": int(c.ouro), "itens": n}
	H["correio:devolver"] = func(m, cx):   # devolve a carta com os anexos para quem mandou
		var c = _carta(m, cx)
		if not c is Dictionary:
			return {"erro": "Carta não encontrada."}
		if not pendente(c):
			return {"erro": "Não há nada para devolver nessa carta."}
		if int(c.deId) == 0:
			return {"erro": "Carta do sistema: retire os itens (não tem para quem devolver)."}
		if int(c.devolvida) != 0:
			return {"erro": "Essa carta já é uma devolução: retire os itens."}
		var t := agora()
		var res := [""]
		var ok := banco.transacao(func():
			banco.executar("UPDATE correio SET retirada = 1, lida = 1, apagada = 1 WHERE id = ? AND retirada = 0", [int(c.id)])
			if int(banco.valor("SELECT changes()")) != 1:
				res[0] = "Você já retirou essa carta."
				return false
			return inserir({"id": cx.pers.id, "nome": cx.pers.nome}, {"id": c.deId, "nome": c.deNome}, limpa("Devolvida: %s" % c.assunto, int(R().assuntoMax)), "%s devolveu a sua carta." % cx.pers.nome, _anexos(c), int(c.ouro), t, 1) > 0)
		if not ok:
			return {"erro": res[0] if res[0] != "" else "Erro no servidor."}
		banco.registrar("correio:devolver", cx.conta.id, cx.ip, "%s: carta %d devolvida para %s" % [cx.pers.nome, int(c.id), c.deNome])
		avisar(int(c.deId), "correio:nova", {"de": cx.pers.nome, "assunto": "Carta devolvida", "n": nao_lidas(int(c.deId))})
		return {"ok": true}
	H["correio:apagar"] = func(m, cx):
		var c = _carta(m, cx)
		if not c is Dictionary:
			return {"erro": "Carta não encontrada."}
		if pendente(c):
			return {"erro": "Retire ou devolva os anexos antes de apagar a carta."}
		banco.executar("UPDATE correio SET apagada = 1 WHERE id = ?", [int(c.id)])
		return {"ok": true}

func ao_entrar(cx: Dictionary) -> void:
	vencer()
	var n := nao_lidas(int(cx.pers.id))
	if n:
		Rede.avisar(cx.id, "correio:novas", {"n": n})

# carta do SISTEMA (sem remetente jogador, sem selo) com itens para o personagem — ex.: o pergaminho da obra vencida. Fica com ele até
# retirar (devolvida = 1: não volta para ninguém ao vencer). anexos = [{ itemId, meta, qtd }]
func sistema(para: Dictionary, assunto: String, texto: String, anexos := [], de := "Sistema") -> int:
	var id := inserir({"id": 0, "nome": de}, para, limpa(assunto, maxi(60, int(R().assuntoMax))), limpa_texto(texto, maxi(500, int(R().textoMax))), anexos, 0, agora(), 1)
	banco.registrar("correio:sistema", null, null, "%s → %s: carta %d" % [de, para.nome, id])
	avisar(int(para.id), "correio:nova", {"de": de, "assunto": assunto, "n": nao_lidas(int(para.id))})
	return id
