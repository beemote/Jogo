extends Node
class_name SocialServidor
# ENTRE JOGADORES, TUDO NO SERVIDOR — portado de server/src/social.js do HTML (S5). O aparelho só pede; aqui se decide e se guarda:
#   • TROCA entre dois jogadores online e perto: pedir → aceitar → cada um põe itens e dinheiro → os dois confirmam → o servidor troca
#     numa transação só (os dois personagens gravados juntos: tudo ou nada, nada duplica). Qualquer mudança na oferta (ou na mochila de
#     um dos dois) desfaz as confirmações; quem sai cancela a troca.
#   • AMIGOS (amigos, amigos_pedidos): pedir, aceitar, recusar, remover; lista com online; aviso quando um amigo entra.
#   • BLOQUEAR: nada de quem eu bloqueei chega para mim (chat de todos os canais, privado, convites, pedido de amizade, carta).
#   • CHATS: local (servidor/mundo_servidor.gd), global, guilda, grupo, privado (pelo nome) e júri. Texto limpo, tamanho e velocidade por
#     canal (servidor.json → social.chat); silenciado (contas.mudoAte) não fala; preso só no júri.
#   • MENU DO JOGADOR: informações, inspecionar (equipamento em uso, nunca o inventário), denunciar e reportar (painel /admin).
#   • GRUPO: convidar, aceitar, sair, expulsar, passar a liderança, até social.grupo.max; lista com a vida (a do servidor) dos membros.
#   • GUILDA (guildas, guilda_membros, guilda_bau): criar (o servidor cobra), nome e tag únicos, convidar, sair, expulsar, cargos,
#     baú da guilda numa transação com o personagem e permissão por cargo. O nome da guilda sobre o personagem vem daqui.
# Convites (troca, grupo, guilda) valem social.conviteSegundos e se respondem com social:responder.

const RANK := {"lider": 4, "oficial": 3, "veterano": 2, "membro": 1}
const CANAIS := ["local", "global", "guilda", "grupo", "privado", "juri"]

var banco: Banco
var mundo: MundoServidor
var vivo: Vivo
var vida_de := Callable()            # persId → {hp, max} (servidor/vida.gd)
var evo = null                       # evolução da guilda (Etapa 8 parte 2)
var H := {}                          # pedidos

var convites := {}
var _n_conv := 0
var grupos := {}
var grupo_de := {}
var _n_grupo := 0
var offline_desde := {}
var trocas := {}
var troca_de := {}
var _n_troca := 0
var _blq := {}
var salas := {}                      # júri: salaId → {persId: papel}
var sala_de := {}
var _t := 0.0
var _rx_inv := RegEx.create_from_string("[\\x{0000}-\\x{001f}\\x{007f}-\\x{009f}\\x{200b}-\\x{200f}\\x{202a}-\\x{202e}\\x{2060}-\\x{2069}\\x{feff}]")
var _rx_esp := RegEx.create_from_string("\\s+")

func _init(b: Banco, m: MundoServidor, v: Vivo) -> void:
	banco = b
	mundo = m
	vivo = v
	_pedidos()

static func S() -> Dictionary:
	return Dados.obter("servidor").get("social", {})

static func G() -> Dictionary:
	return S().get("guilda", {})

static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

static func _e(t: String) -> Dictionary:
	return {"erro": t}

func limpar(s, maximo: int) -> String:
	var t := str(s if s != null else "")
	t = _rx_inv.sub(t, "", true)
	t = _rx_esp.sub(t, " ", true).strip_edges()
	return t.left(maximo)

func on() -> Array:
	return mundo.conexoes.values().filter(func(c): return c.get("pers") != null and c.get("ch") != null)

func cx_de(pid) -> Variant:
	for c in mundo.conexoes.values():
		if c.get("pers") != null and int(c.pers.id) == int(pid):
			return c
	return null

func por_nome(nome) -> Variant:
	var n := str(nome if nome != null else "").strip_edges().to_lower()
	if n == "":
		return null
	for c in on():
		if str(c.pers.nome).to_lower() == n:
			return c
	return null

func pers_db(id) -> Variant:
	return banco.linha("SELECT id, nome, classe, nivel, contaId FROM personagens WHERE id = ? AND apagado = 0", [int(id) if (id is int or id is float or str(id).is_valid_int()) else 0])

func alvo_de(m: Dictionary) -> Variant:   # persId, jid ("p12") ou nome
	if m.get("persId") != null:
		return pers_db(m.persId)
	if m.get("jid") is String and m.jid.begins_with("p") and m.jid.substr(1).is_valid_int():
		return pers_db(int(m.jid.substr(1)))
	if m.get("nome"):
		return banco.linha("SELECT id, nome, classe, nivel, contaId FROM personagens WHERE nome = ? COLLATE NOCASE AND apagado = 0", [str(m.nome).strip_edges()])
	return null

func aviso(cx, texto: String) -> void:
	if cx is Dictionary:
		Rede.avisar(cx.id, "aviso", {"texto": texto})

func empurra(pid, t: String, msg: Dictionary) -> void:
	var c = cx_de(pid)
	if c != null:
		Rede.avisar(c.id, t, msg)

static func nivel_de(cx) -> int:
	return int(cx.ch.get("level", 1)) if cx is Dictionary and cx.get("ch") is Dictionary else int(cx.pers.nivel) if cx is Dictionary else 1

static func preso(cx) -> bool:
	return cx is Dictionary and cx.get("ch") is Dictionary and float(cx.ch.get("jailedUntil", 0) if cx.ch.get("jailedUntil") != null else 0) > agora()

static func mapa_de(cx) -> String:
	return str(cx.pos.mapa) if cx is Dictionary and cx.get("pos") is Dictionary else ""

static func perto(a, b, px: float) -> bool:
	return a is Dictionary and b is Dictionary and a.get("pos") is Dictionary and b.get("pos") is Dictionary and a.pos.mapa == b.pos.mapa \
		and Vector2(float(a.pos.x) - float(b.pos.x), float(a.pos.y) - float(b.pos.y)).length() <= px

func dist_troca() -> float:
	return float(S().get("troca", {}).get("distanciaPx", 320))

func _log(cx, tipo: String, detalhe: String) -> void:
	banco.registrar(tipo, cx.conta.id if cx is Dictionary and cx.get("conta") is Dictionary else null, cx.get("ip") if cx is Dictionary else null, detalhe)

func proibido(id) -> bool:   # o que não pode ser trocado nem ir para o baú da guilda (social.troca.proibidos)
	var d = Dados.tabelas.items.items.get(id)
	var P: Dictionary = S().get("troca", {}).get("proibidos", {})
	if not d is Dictionary:
		return true
	if d.get("use") in P.get("uses", []) or id in P.get("ids", []):
		return true
	for k in P.get("campos", []):
		if Combate._b(d.get(k)):
			return true
	return false

static func mesmo(a, b) -> bool:
	return JSON.stringify(a) == JSON.stringify(b)

func nome_item(id) -> String:
	return str(Dados.tabelas.items.items.get(id, {}).get("name", id))

# ================================================================ CONVITES
func _limpar_convites() -> void:
	for k in convites.keys():
		if int(convites[k].expira) <= agora():
			convites.erase(k)

func convidar(tipo: String, de: Dictionary, para: Dictionary, extra := {}) -> Dictionary:
	_limpar_convites()
	var b := nao_bloqueado(de.pers, para.pers, "convites")
	if b != "":
		return _e(b)
	for v in convites.values():
		if v.tipo == tipo and int(v.de) == int(de.pers.id) and int(v.para) == int(para.pers.id):
			return _e("Você já mandou esse convite: espere a resposta.")
	_n_conv += 1
	var v := {"id": _n_conv, "tipo": tipo, "de": int(de.pers.id), "deNome": de.pers.nome, "para": int(para.pers.id), "expira": agora() + int(S().get("conviteSegundos", 60)) * 1000}
	v.merge(extra)
	convites[_n_conv] = v
	var msg := {"id": v.id, "tipo": tipo, "de": {"persId": v.de, "nome": v.deNome}, "expira": v.expira}
	if extra.has("guilda"):
		msg.guilda = extra.guilda
	Rede.avisar(para.id, "social:convite", msg)
	return {"ok": true, "convite": v.id}

func convites_para(pid: int) -> Array:
	var out := []
	for v in convites.values():
		if int(v.para) == pid and int(v.expira) > agora():
			out.append({"id": v.id, "tipo": v.tipo, "de": {"persId": v.de, "nome": v.deNome}, "expira": v.expira, "guilda": v.get("guilda")})
	return out

# ================================================================ AMIGOS
func amigos_de(pid: int) -> Array:
	return banco.linhas("SELECT a.amigoId id, p.nome, p.classe, p.nivel FROM amigos a JOIN personagens p ON p.id = a.amigoId WHERE a.persId = ? AND p.apagado = 0 ORDER BY p.nome", [pid])

func eh_amigo(a: int, b: int) -> bool:
	return banco.linha("SELECT 1 x FROM amigos WHERE persId = ? AND amigoId = ?", [a, b]) != null

func lista_amigos(pid: int) -> Dictionary:
	var am := []
	for a in amigos_de(pid):
		var c = cx_de(a.id)
		am.append({"persId": int(a.id), "nome": a.nome, "classe": a.classe, "nivel": nivel_de(c) if c != null else int(a.nivel), "online": c != null})
	return {"amigos": am,
		"pedidos": banco.linhas("SELECT p.id persId, p.nome FROM amigos_pedidos q JOIN personagens p ON p.id = q.deId WHERE q.paraId = ? AND p.apagado = 0 ORDER BY q.criado", [pid]),
		"enviados": banco.linhas("SELECT p.id persId, p.nome FROM amigos_pedidos q JOIN personagens p ON p.id = q.paraId WHERE q.deId = ? AND p.apagado = 0 ORDER BY q.criado", [pid])}

func mudou_amigos(pid) -> void:
	var c = cx_de(pid)
	if c != null:
		var l := lista_amigos(int(pid))
		l.t = "social:amigos"
		Rede.avisar(c.id, "social:amigos", l)

func fazer_amizade(a: int, b: int) -> bool:
	var t := agora()
	return banco.transacao(func():
		banco.executar("DELETE FROM amigos_pedidos WHERE (deId = ? AND paraId = ?) OR (deId = ? AND paraId = ?)", [a, b, b, a])
		return banco.executar("INSERT OR IGNORE INTO amigos (persId, amigoId, desde) VALUES (?, ?, ?), (?, ?, ?)", [a, b, t, b, a, t]))

# ================================================================ BLOQUEIOS
func bloqueados_de(pid: int) -> Dictionary:
	if not _blq.has(pid):
		var l := {}
		for r in banco.linhas("SELECT bloqueadoId FROM bloqueios WHERE persId = ?", [pid]):
			l[int(r.bloqueadoId)] = true
		_blq[pid] = l
	return _blq[pid]

func bloqueou(a, b) -> bool:   # a bloqueou b?
	return a != null and b != null and bloqueados_de(int(a)).has(int(b))

func lista_bloqueados(pid: int) -> Array:
	return banco.linhas("SELECT b.bloqueadoId persId, p.nome FROM bloqueios b JOIN personagens p ON p.id = b.bloqueadoId WHERE b.persId = ? ORDER BY p.nome", [pid])

func nao_bloqueado(de: Dictionary, para: Dictionary, o_que := "mensagens") -> String:   # "" = pode
	var nome := str(para.get("nome", "Esse jogador"))
	if bloqueou(para.id, de.id):
		return "%s não aceita %s suas." % [nome, o_que]
	if bloqueou(de.id, para.id):
		return "Você bloqueou %s: desbloqueie para isso (Social → Amigos → Bloqueados)." % nome
	return ""

# ================================================================ GRUPO (na memória do servidor)
func meu_grupo(cx) -> Variant:
	return grupos.get(grupo_de.get(int(cx.pers.id)))

func info_grupo(g) -> Variant:
	if not g is Dictionary:
		return null
	var ms := []
	for id in g.membros:
		var c = cx_de(id)
		var p = null if c != null else pers_db(id)
		var v = vida_de.call(c) if c != null and vida_de.is_valid() else null
		ms.append({"persId": id, "jid": "p%d" % id, "nome": c.pers.nome if c != null else (p.nome if p != null else "?"), "classe": c.pers.classe if c != null else (p.classe if p != null else null),
			"nivel": nivel_de(c) if c != null else (int(p.nivel) if p != null else 1), "online": c != null, "hp": v.hp if v is Dictionary else null, "hpMax": v.max if v is Dictionary else null,
			"mapa": mapa_de(c) if c != null else null})
	return {"id": g.id, "lider": g.lider, "max": int(S().get("grupo", {}).get("max", 6)), "membros": ms}

func avisar_grupo(g: Dictionary) -> void:
	var info = info_grupo(g)
	for id in g.membros:
		empurra(id, "grupo", {"grupo": info})
	g.sujo = false
	g.vidas = _vidas(g)

func _vidas(g: Dictionary) -> String:
	var s := ""
	for id in g.membros:
		var c = cx_de(id)
		var v = vida_de.call(c) if c != null and vida_de.is_valid() else null
		s += "%d:%s;" % [id, "%d/%d" % [v.hp, v.max] if v is Dictionary else "-"]
	return s

func tirar_do_grupo(pid: int, motivo: String) -> void:
	var g = grupos.get(grupo_de.get(pid))
	if not g is Dictionary:
		return
	g.membros.erase(pid)
	grupo_de.erase(pid)
	offline_desde.erase(pid)
	empurra(pid, "grupo", {"grupo": null, "motivo": motivo})
	if g.membros.size() <= 1:   # sozinho não é grupo
		for x in g.membros:
			grupo_de.erase(x)
			offline_desde.erase(x)
			empurra(x, "grupo", {"grupo": null, "motivo": "O grupo acabou."})
		grupos.erase(g.id)
		return
	if g.lider == pid:
		g.lider = g.membros[0]
		for x in g.membros:
			if cx_de(x) != null:
				g.lider = x
				break
	avisar_grupo(g)

func _process(d: float) -> void:   # vida dos membros e quem ficou offline tempo demais
	_t += d
	if _t < maxf(0.25, float(S().get("grupo", {}).get("vidaMs", 1000)) / 1000.0):
		return
	_t = 0.0
	var lim := float(S().get("grupo", {}).get("offlineMinutos", 10)) * 60000.0
	for id in offline_desde.keys():
		if agora() - int(offline_desde[id]) > lim:
			tirar_do_grupo(id, "Ficou offline tempo demais.")
	for g in grupos.values():
		if g.get("sujo") or g.get("vidas") != _vidas(g):
			avisar_grupo(g)

# ================================================================ GUILDA (no banco)
func membro_de(pid) -> Variant:
	return banco.linha("SELECT m.*, g.nome, g.tag, g.liderId FROM guilda_membros m JOIN guildas g ON g.id = m.guildaId WHERE m.persId = ?", [int(pid)])

static func pode(cargo, acao: String) -> bool:
	return str(cargo) in G().get("permissoes", {}).get(acao, [])

func pode_retirar(m) -> bool:
	return m is Dictionary and (pode(m.cargo, "retirar") or (G().get("bauRetirarEscolhido", true) != false and int(m.get("bauRetirar", 0)) != 0))

func espacos_bau(gid: int) -> int:
	return evo.bau_espacos(gid) if evo != null else int(G().get("bauEspacos", 40))

func vagas_de(gid: int) -> int:
	return evo.vagas(gid) if evo != null else int(G().get("membrosMax", 50))

func n_membros(gid: int) -> int:
	return int(banco.valor("SELECT COUNT(*) FROM guilda_membros WHERE guildaId = ?", [gid]))

func ler_bau(gid: int) -> Array:
	var mx = banco.valor("SELECT MAX(slot) FROM guilda_bau WHERE guildaId = ?", [gid])
	var b := []
	b.resize(maxi(espacos_bau(gid), (int(mx) if mx != null else -1) + 1))
	for r in banco.linhas("SELECT * FROM guilda_bau WHERE guildaId = ?", [gid]):
		if int(r.slot) < b.size():
			var s := {"id": r.itemId, "qty": int(r.qtd)}
			if r.get("meta") is String and r.meta != "":
				s.meta = JSON.parse_string(r.meta)
			b[int(r.slot)] = s
	return b

func gravar_bau(gid: int, b: Array) -> bool:
	banco.executar("DELETE FROM guilda_bau WHERE guildaId = ?", [gid])
	for i in b.size():
		var s = b[i]
		if s is Dictionary and not banco.executar("INSERT INTO guilda_bau (guildaId, slot, itemId, qtd, meta) VALUES (?, ?, ?, ?, ?)", [gid, i, s.id, int(s.get("qty", 1)), JSON.stringify(s.meta) if s.get("meta") != null else null]):
			return false
	return true

func info_guilda(pid) -> Variant:
	var m = membro_de(pid)
	if not m is Dictionary:
		return null
	if evo != null and evo.lider_inativo(int(m.guildaId)):
		m = membro_de(pid)
	var gid := int(m.guildaId)
	var ms := []
	for x in banco.linhas("SELECT m.persId, m.cargo, m.desde, m.bauRetirar, p.nome, p.classe, p.nivel FROM guilda_membros m JOIN personagens p ON p.id = m.persId WHERE m.guildaId = ? ORDER BY m.cargo = 'lider' DESC, m.cargo = 'oficial' DESC, m.cargo = 'veterano' DESC, p.nome", [gid]):
		var c = cx_de(x.persId)
		ms.append({"persId": int(x.persId), "nome": x.nome, "classe": x.classe, "nivel": nivel_de(c) if c != null else int(x.nivel), "cargo": x.cargo, "online": c != null,
			"bauRetirar": x.cargo == "lider" or pode(x.cargo, "retirar") or int(x.bauRetirar) != 0})
	var perms := {}
	for k in G().get("permissoes", {}):
		perms[k] = pode(m.cargo, k)
	perms.retirar = pode_retirar(m)
	return {"id": gid, "nome": m.nome, "tag": m.tag, "liderId": int(m.liderId), "meuCargo": m.cargo, "cargos": G().get("cargos", {}), "permissoes": perms, "membros": ms,
		"membrosMax": vagas_de(gid), "evo": evo.info(gid, int(pid)) if evo != null else null, "bau": ler_bau(gid),
		"bauLog": banco.linhas("SELECT quando, persNome, acao, itemId, qtd FROM guilda_bau_log WHERE guildaId = ? ORDER BY id DESC LIMIT ?", [gid, int(G().get("bauLog", 30))])}

func nome_sobre(c: Dictionary) -> void:   # o NOME da guilda em cima do nome do jogador (cor pelo nível da guilda)
	var m = membro_de(c.pers.id)
	c.guilda = m.tag if m is Dictionary else null
	c.guildaNome = m.nome if m is Dictionary else null
	c.guildaCor = evo.cor(int(m.guildaId)) if m is Dictionary and evo != null else ("#b9c2cc" if m is Dictionary else null)

func atualizar_tag(pid) -> void:
	var c = cx_de(pid)
	if c == null:
		return
	nome_sobre(c)
	mundo.anunciar(c)
	if evo != null:
		evo.aplicar(int(pid))

func avisar_guilda(gid: int) -> void:
	for c in on():
		var m = membro_de(c.pers.id)
		if m is Dictionary and int(m.guildaId) == gid:
			Rede.avisar(c.id, "guilda", {"guilda": info_guilda(c.pers.id)})

# o personagem muda: online na memória e gravado; offline no banco. f(ch) devolve "" (ok) ou o motivo da recusa. Dentro de uma transação.
func mexer(pid, f: Callable) -> String:
	var c = cx_de(pid)
	if c != null:
		var novo: Dictionary = c.ch.duplicate(true)
		var r: String = f.call(novo)
		if r != "":
			return r
		var antes: Dictionary = c.ch
		c.ch = novo
		if not vivo.gravar(c):
			c.ch = antes
			return "Erro no servidor."
		c._mexido = antes
		return ""
	var linha = banco.linha("SELECT dados FROM personagens WHERE id = ?", [int(pid)])
	var d = JSON.parse_string(str(linha.dados)) if linha is Dictionary and linha.get("dados") else null
	if not d is Dictionary or not d.get("character") is Dictionary:
		return "Personagem não encontrado."
	var r2: String = f.call(d.character)
	if r2 != "":
		return r2
	return "" if banco.executar("UPDATE personagens SET dados = ?, atualizado = ? WHERE id = ?", [JSON.stringify(d), Banco.agora(), int(pid)]) else "Erro no servidor."

# roda f() (que usa mexer) numa transação; se falhar, a memória dos online volta a ser a de antes
func em_transacao(pids: Array, f: Callable) -> String:
	var res := [""]
	var ok := banco.transacao(func():
		res[0] = f.call()
		return res[0] == "")
	for pid in pids:
		var c = cx_de(pid)
		if c != null and c.has("_mexido"):
			if not ok:
				c.ch = c._mexido
				vivo.gravar(c)
			c.erase("_mexido")
			Rede.avisar(c.id, "pers:itens", ItensServidor.foto(c.ch))
	if ok:
		return ""
	return res[0] if res[0] != "" else "Erro no servidor."

# ================================================================ JÚRI (a sala do julgamento — canal "juri"; o PvP/prisão usa)
func juri_abrir(sala, membros: Array) -> void:
	juri_fechar(sala)
	salas[sala] = {}
	for x in membros:
		var id := int(x.persId if x is Dictionary else x)
		salas[sala][id] = x.get("papel", "juri") if x is Dictionary else "juri"
		sala_de[id] = sala

func juri_entrar(sala, pid: int, papel := "juri") -> bool:
	if not salas.has(sala):
		return false
	salas[sala][pid] = papel
	sala_de[pid] = sala
	return true

func juri_sair(pid: int) -> void:
	if sala_de.has(pid):
		salas.get(sala_de[pid], {}).erase(pid)
		sala_de.erase(pid)

func juri_fechar(sala) -> void:
	for id in salas.get(sala, {}):
		sala_de.erase(id)
	salas.erase(sala)

# ================================================================ CHAT
func filtrar(t: String) -> String:
	for p in S().get("chat", {}).get("filtro", []):
		var w := str(p)
		if w == "":
			continue
		var i := t.findn(w)
		while i >= 0:
			t = t.left(i) + "*".repeat(w.length()) + t.substr(i + w.length())
			i = t.findn(w, i + w.length())
	return t

func mudo(cx) -> Variant:
	var c = banco.linha("SELECT mudoAte, mudoMotivo FROM contas WHERE id = ?", [int(cx.conta.id)])
	return c if c is Dictionary and c.mudoAte != null and int(c.mudoAte) > agora() else null

func lembrar(cx: Dictionary, canal: String, texto: String) -> void:
	if not cx.get("falas") is Array:
		cx.falas = []
	cx.falas.append({"t": agora(), "canal": canal, "texto": texto})
	while cx.falas.size() > int(S().get("chat", {}).get("historico", 20)):
		cx.falas.pop_front()

func ritmo(cx: Dictionary, canal: String) -> String:   # espera mínima entre mensagens e máximo por minuto (por canal)
	var R: Dictionary = S().get("chat", {}).get(canal, {})
	var t := Time.get_ticks_msec()
	if not cx.get("ritmo") is Dictionary:
		cx.ritmo = {}
	var l: Array = cx.ritmo.get(canal, []).filter(func(x): return t - int(x) < 60000)
	cx.ritmo[canal] = l
	if l.size() and t - int(l[-1]) < int(R.get("intervaloMs", 0)):
		return "Calma: espere um pouco para mandar outra mensagem."
	if l.size() >= int(R.get("porMinuto", 30)):
		return "Mensagens demais neste canal: espere um pouco."
	l.append(t)
	return ""

func chat(cx: Dictionary, m: Dictionary) -> Dictionary:
	if not mundo.conexoes.has(cx.id):
		return _e("Entre no mundo primeiro.")
	var canal := str(m.get("canal", "local")) if m.get("canal") in CANAIS else "local"
	var mu = mudo(cx)
	if mu != null:
		return _e("Você está silenciado até %s%s" % [Time.get_datetime_string_from_unix_time(int(mu.mudoAte) / 1000, true), ": %s" % mu.mudoMotivo if mu.get("mudoMotivo") else "."])
	if preso(cx) and canal != "juri":
		return _e("Preso: você não pode usar o chat nem mandar mensagens privadas.")
	if canal == "local":
		var tl := filtrar(limpar(m.get("texto"), int(mundo.R.get("chatMax", 200))))
		if tl == "":
			return _e("Mensagem vazia.")
		lembrar(cx, "local", tl)
		var eu := int(cx.pers.id)
		return mundo.chat(cx, {"texto": tl}, func(o): return not bloqueou(o.pers.id, eu))
	var texto := filtrar(limpar(m.get("texto"), int(S().get("chat", {}).get(canal, {}).get("max", 200))))
	if texto == "":
		return _e("Mensagem vazia.")
	var base := {"canal": canal, "de": cx.jid, "deId": int(cx.pers.id), "nome": cx.pers.nome, "texto": texto}
	if cx.get("guilda"):
		base.tag = cx.guilda
	var alvos := []
	match canal:
		"global":
			alvos = on()
		"guilda":
			var g = membro_de(cx.pers.id)
			if not g is Dictionary:
				return _e("Você não está numa guilda.")
			for c in on():
				var x = membro_de(c.pers.id)
				if x is Dictionary and int(x.guildaId) == int(g.guildaId):
					alvos.append(c)
		"grupo":
			var g2 = meu_grupo(cx)
			if not g2 is Dictionary:
				return _e("Você não está num grupo.")
			for id in g2.membros:
				var c2 = cx_de(id)
				if c2 != null:
					alvos.append(c2)
		"juri":
			var s = salas.get(sala_de.get(int(cx.pers.id)))
			if not s is Dictionary:
				return _e("Você não está num julgamento.")
			base.papel = s.get(int(cx.pers.id))
			for id in s:
				var c3 = cx_de(id)
				if c3 != null:
					alvos.append(c3)
		_:   # privado (pelo nome)
			var a = por_nome(m.get("para"))
			if a == null:
				return _e("%s não está online." % (limpar(m.get("para"), 24) if limpar(m.get("para"), 24) != "" else "Esse jogador"))
			if int(a.pers.id) == int(cx.pers.id):
				return _e("Você não pode mandar mensagem privada para você mesmo.")
			var b := nao_bloqueado(cx.pers, a.pers)
			if b != "":
				return _e(b)
			base.para = a.pers.nome
			base.paraId = int(a.pers.id)
			alvos = [a]
	var r := ritmo(cx, canal)
	if r != "":
		return _e(r)
	lembrar(cx, canal, texto)
	Rede.avisar(cx.id, "chat", base)
	var ja := {cx.id: true}
	for c in alvos:
		if not ja.has(c.id) and not bloqueou(c.pers.id, cx.pers.id):   # quem bloqueou não recebe
			ja[c.id] = true
			Rede.avisar(c.id, "chat", base)
	return {"ok": true}

# ================================================================ TROCA
func lado(T: Dictionary, pid: int) -> Dictionary:
	return T.lados[0] if int(T.lados[0].persId) == pid else T.lados[1]

func outro(T: Dictionary, pid: int) -> Dictionary:
	return T.lados[1] if int(T.lados[0].persId) == pid else T.lados[0]

static func oferta_pub(l: Dictionary) -> Dictionary:
	return {"persId": l.persId, "nome": l.nome, "itens": l.itens.map(func(x): return {"slot": x.slot, "id": x.id, "qtd": x.qtd, "meta": x.get("meta")}), "bronze": l.bronze, "ok": l.ok}

func estado_troca(T: Dictionary, pid: int) -> Dictionary:
	return {"id": T.id, "ver": T.ver, "eu": oferta_pub(lado(T, pid)), "outro": oferta_pub(outro(T, pid))}

func avisar_troca(T: Dictionary, texto := "") -> void:
	for l in T.lados:
		var c = cx_de(l.persId)
		if c != null:
			Rede.avisar(c.id, "troca:estado", estado_troca(T, int(l.persId)))
			if texto != "":
				aviso(c, texto)

func fim_troca(T: Dictionary, ok: bool, motivo: String, extra := {}) -> void:
	trocas.erase(T.id)
	for l in T.lados:
		troca_de.erase(int(l.persId))
		var msg := {"id": T.id, "ok": ok, "motivo": motivo}
		msg.merge(extra)
		empurra(l.persId, "troca:fim", msg)

func desconfirmar(T: Dictionary) -> void:
	T.ver += 1
	for l in T.lados:
		l.ok = false

static func oferta_valida(l: Dictionary, ch) -> bool:   # o que está na oferta ainda está na mochila, igualzinho, e o dinheiro existe
	if not ch is Dictionary or int(ch.get("currency", {}).get("bronze", 0)) < int(l.bronze):
		return false
	var inv: Array = ch.get("inventory", [])
	for x in l.itens:
		var s = inv[x.slot] if x.slot < inv.size() else null
		if not s is Dictionary or s.id != x.id or not mesmo(s.get("meta"), x.get("meta")) or int(s.get("qty", 1)) < int(x.qtd):
			return false
	return true

# tira o que eu dou e põe o que eu recebo; "" = deu certo
func aplicar_troca(ch: Dictionary, meu: Dictionary, dele: Dictionary, nome: String) -> String:
	var inv: Array = ch.get("inventory", [])
	for x in meu.itens:
		var s = inv[x.slot] if x.slot < inv.size() else null
		if not s is Dictionary or s.id != x.id or not mesmo(s.get("meta"), x.get("meta")) or int(s.get("qty", 1)) < int(x.qtd):
			return "A mochila de %s mudou: confiram a troca de novo." % nome
		if int(s.get("qty", 1)) > int(x.qtd):
			s.qty = int(s.get("qty", 1)) - int(x.qtd)
		else:
			inv[x.slot] = null
	for x in dele.itens:
		if not Regras.cabe(Dados.tabelas, inv, x.id, int(x.qtd), x.get("meta")) or Regras.por(Dados.tabelas, inv, x.id, int(x.qtd), x.get("meta")) != int(x.qtd):
			return "A mochila de %s não tem espaço para a troca." % nome
	var b := int(ch.get("currency", {}).get("bronze", 0)) - int(meu.bronze) + int(dele.bronze)
	if b < 0:
		return "%s não tem esse dinheiro." % nome
	if b > int(Dados.obter("servidor").get("seguranca", {}).get("save", {}).get("bronzeMax", 2000000000)):
		return "%s passaria do máximo de dinheiro." % nome
	if not ch.get("currency") is Dictionary:
		ch.currency = {}
	ch.currency.bronze = b
	ch.inventory = inv
	return ""

func executar_troca(T: Dictionary) -> Dictionary:
	var A: Dictionary = T.lados[0]
	var B: Dictionary = T.lados[1]
	var cA = cx_de(A.persId)
	var cB = cx_de(B.persId)
	if cA == null or cB == null:
		fim_troca(T, false, "Um dos dois saiu do jogo: troca cancelada.")
		return _e("Troca cancelada.")
	if not perto(cA, cB, dist_troca()):
		desconfirmar(T)
		avisar_troca(T, "Vocês se afastaram: cheguem perto e confirmem de novo.")
		return _e("Longe demais para trocar.")
	for par in [[A, cA], [B, cB]]:
		if not oferta_valida(par[0], par[1].ch):
			desconfirmar(T)
			avisar_troca(T, "A mochila de %s mudou: confiram a troca e confirmem de novo." % par[0].nome)
			return _e("A oferta mudou.")
	for par in [[cA, A, B], [cB, B, A]]:   # ensaio nas cópias: só segue se der certo dos dois lados
		var r := aplicar_troca(par[0].ch.duplicate(true), par[1], par[2], par[1].nome)
		if r != "":
			desconfirmar(T)
			avisar_troca(T, r)
			return _e(r)
	var resumo := func(l: Dictionary) -> String: return JSON.stringify({"itens": l.itens.map(func(x): return {"id": x.id, "qtd": x.qtd, "meta": x.get("meta")}), "bronze": l.bronze})
	var id_troca := [0]
	var erro := em_transacao([A.persId, B.persId], func():
		id_troca[0] = banco.inserir("INSERT INTO trocas (quando, aId, bId, deA, deB) VALUES (?, ?, ?, ?, ?)", [agora(), A.persId, B.persId, resumo.call(A), resumo.call(B)])
		if id_troca[0] == 0:
			return "Erro no servidor."
		for par in [[A, B], [B, A]]:
			var meu: Dictionary = par[0]
			var dele: Dictionary = par[1]
			var r := mexer(meu.persId, func(ch): return aplicar_troca(ch, meu, dele, meu.nome))
			if r != "":
				return r
		return "")
	if erro != "":
		_log(cA, "seguranca:troca-falhou", "%s × %s: %s" % [A.nome, B.nome, erro])
		desconfirmar(T)
		avisar_troca(T, "O servidor não conseguiu gravar a troca: nada mudou. Confirmem de novo.")
		return _e("Não foi possível gravar a troca: nada mudou.")
	var txt := func(l: Dictionary) -> String:
		var p := []
		for x in l.itens:
			p.append("%s ×%d" % [nome_item(x.id), x.qtd])
		if l.bronze:
			p.append("%d ouro" % l.bronze)
		return ", ".join(p) if p.size() else "nada"
	_log(cA, "troca:feita", "troca %d: %s deu %s · %s deu %s" % [id_troca[0], A.nome, txt.call(A), B.nome, txt.call(B)])
	fim_troca(T, true, "Troca feita!", {"trocaId": id_troca[0]})
	troca_feita.emit(cA, cB)
	return {"ok": true, "feita": true, "trocaId": id_troca[0]}

signal troca_feita(a: Dictionary, b: Dictionary)   # missões/conquistas (progresso.evento "troca")

func cancelar_troca(pid: int, motivo: String) -> void:
	var T = trocas.get(troca_de.get(pid))
	if T is Dictionary:
		fim_troca(T, false, motivo)

# ================================================================ PEDIDOS
func precisa_online(a) -> Variant:
	return cx_de(a.id) if a is Dictionary else null

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	var f = H.get(t)
	if f == null:
		return _e("Pedido desconhecido.")
	if cx.get("pers") == null or cx.get("ch") == null:
		return _e("Entre no mundo primeiro.")
	var r = f.call(cx, m)
	return r if r is Dictionary else {"ok": true}

func _pedidos() -> void:
	H["social:estado"] = func(cx, _m):
		var pid := int(cx.pers.id)
		var T = trocas.get(troca_de.get(pid))
		var x := lista_amigos(pid)
		x.merge({"grupo": info_grupo(meu_grupo(cx)), "guilda": info_guilda(pid), "convites": convites_para(pid), "troca": estado_troca(T, pid) if T is Dictionary else null,
			"juri": sala_de.get(pid), "bloqueados": lista_bloqueados(pid),
			"regras": {"canais": CANAIS, "guildaCusto": int(G().get("custoBronze", 0)), "guildaCargos": G().get("cargos", {}), "grupoMax": int(S().get("grupo", {}).get("max", 6)),
				"trocaItensMax": int(S().get("troca", {}).get("itensMax", 12)), "motivos": S().get("denuncia", {}).get("motivos", [])}})
		return x
	H["social:jogador"] = func(cx, m):   # menu do jogador: o que o servidor sabe dele
		var a = alvo_de(m)
		if not a is Dictionary:
			return _e("Jogador não encontrado.")
		var c = cx_de(a.id)
		var gm = membro_de(a.id)
		var eu = membro_de(cx.pers.id)
		var g = meu_grupo(cx)
		return {"persId": int(a.id), "jid": "p%d" % int(a.id), "nome": a.nome, "classe": a.classe, "nivel": nivel_de(c) if c != null else int(a.nivel), "online": c != null,
			"guilda": {"nome": gm.nome, "tag": gm.tag, "cargo": gm.cargo} if gm is Dictionary else null, "amigo": eh_amigo(int(cx.pers.id), int(a.id)),
			"pedidoEnviado": banco.linha("SELECT 1 x FROM amigos_pedidos WHERE deId = ? AND paraId = ?", [int(cx.pers.id), int(a.id)]) != null,
			"mesmoGrupo": g is Dictionary and int(a.id) in g.membros, "mesmaGuilda": eu is Dictionary and gm is Dictionary and int(eu.guildaId) == int(gm.guildaId),
			"bloqueado": bloqueou(cx.pers.id, a.id), "podeConvidarGuilda": eu is Dictionary and pode(eu.cargo, "convidar") and not gm is Dictionary,
			"perto": c != null and perto(cx, c, dist_troca())}
	H["social:inspecionar"] = func(cx, m):   # só o equipamento em uso, nunca o inventário
		var a = alvo_de(m)
		if not a is Dictionary:
			return _e("Jogador não encontrado.")
		var c = cx_de(a.id)
		var ch = c.ch if c != null else null
		if ch == null:
			var p = banco.linha("SELECT dados FROM personagens WHERE id = ?", [int(a.id)])
			var d = JSON.parse_string(str(p.dados)) if p is Dictionary and p.get("dados") else null
			ch = d.get("character") if d is Dictionary else null
		var gm = membro_de(a.id)
		return {"persId": int(a.id), "nome": a.nome, "classe": a.classe, "nivel": nivel_de(c) if c != null else int(a.nivel), "online": c != null,
			"guilda": {"nome": gm.nome, "tag": gm.tag} if gm is Dictionary else null, "specId": ch.get("specId") if ch is Dictionary else null,
			"equipment": ch.get("equipment", {}).duplicate(true) if ch is Dictionary else {}, "equipMeta": ch.get("equipMeta", {}).duplicate(true) if ch is Dictionary else {}}
	H["social:responder"] = func(cx, m):   # aceitar ou recusar convite (troca, grupo, guilda)
		var v = convites.get(int(m.get("id", 0)))
		if not v is Dictionary or int(v.para) != int(cx.pers.id):
			return _e("Esse convite não existe mais.")
		convites.erase(v.id)
		if int(v.expira) <= agora():
			return _e("O convite venceu.")
		var de = cx_de(v.de)
		if not Combate._b(m.get("aceitar")):
			if de != null:
				aviso(de, "%s recusou o seu convite%s." % [cx.pers.nome, " de troca" if v.tipo == "troca" else (" para o grupo" if v.tipo == "grupo" else " para a guilda")])
			return {"ok": true, "recusado": true}
		match str(v.tipo):
			"troca":
				if de == null:
					return _e("%s não está mais online." % v.deNome)
				if troca_de.has(int(cx.pers.id)) or troca_de.has(int(de.pers.id)):
					return _e("Um dos dois já está numa troca.")
				if not perto(cx, de, dist_troca()):
					return _e("Chegue perto de %s para trocar." % de.pers.nome)
				if preso(cx) or preso(de):
					return _e("Preso não troca.")
				_n_troca += 1
				var T := {"id": _n_troca, "ver": 1, "lados": [de, cx].map(func(c): return {"persId": int(c.pers.id), "nome": c.pers.nome, "itens": [], "bronze": 0, "ok": false})}
				trocas[T.id] = T
				for l in T.lados:
					troca_de[int(l.persId)] = T.id
				avisar_troca(T)
				_log(cx, "troca:abrir", "%s × %s" % [de.pers.nome, cx.pers.nome])
				return {"ok": true, "troca": T.id}
			"grupo":
				if grupo_de.has(int(cx.pers.id)):
					return _e("Você já está num grupo: saia dele primeiro.")
				var g = grupos.get(grupo_de.get(int(v.de)))
				if g is Dictionary and int(g.lider) != int(v.de):
					return _e("%s não é mais o líder do grupo." % v.deNome)
				if not g is Dictionary:
					if de == null:
						return _e("%s não está mais online." % v.deNome)
					_n_grupo += 1
					g = {"id": _n_grupo, "lider": int(v.de), "membros": [int(v.de)]}
					grupos[g.id] = g
					grupo_de[int(v.de)] = g.id
				if g.membros.size() >= int(S().get("grupo", {}).get("max", 6)):
					return _e("O grupo está cheio.")
				g.membros.append(int(cx.pers.id))
				grupo_de[int(cx.pers.id)] = g.id
				avisar_grupo(g)
				_log(cx, "grupo:entrar", "%s no grupo de %s" % [cx.pers.nome, v.deNome])
				return {"ok": true, "grupo": info_grupo(g)}
			"guilda":
				if membro_de(cx.pers.id) is Dictionary:
					return _e("Você já está numa guilda.")
				var gg = banco.linha("SELECT * FROM guildas WHERE id = ?", [int(v.guildaId)])
				if not gg is Dictionary:
					return _e("Essa guilda não existe mais.")
				if n_membros(int(gg.id)) >= vagas_de(int(gg.id)):
					return _e("A guilda está cheia.")
				banco.executar("INSERT INTO guilda_membros (persId, guildaId, cargo, desde) VALUES (?, ?, ?, ?)", [int(cx.pers.id), int(gg.id), "membro", agora()])
				_log(cx, "guilda:entrar", "%s entrou em %s [%s] (convite de %s)" % [cx.pers.nome, gg.nome, gg.tag, v.deNome])
				atualizar_tag(cx.pers.id)
				avisar_guilda(int(gg.id))
				return {"ok": true, "guilda": info_guilda(cx.pers.id)}
		return _e("Convite desconhecido.")
	# ---------- TROCA
	H["troca:pedir"] = func(cx, m):
		var a = alvo_de(m)
		var c = precisa_online(a)
		if c == null:
			return _e("%s não está online." % (a.nome if a is Dictionary else "Esse jogador"))
		if int(c.pers.id) == int(cx.pers.id):
			return _e("Você não pode trocar com você mesmo.")
		if preso(cx) or preso(c):
			return _e("Preso não troca.")
		if troca_de.has(int(cx.pers.id)):
			return _e("Você já está numa troca.")
		if troca_de.has(int(c.pers.id)):
			return _e("%s já está numa troca." % c.pers.nome)
		if not perto(cx, c, dist_troca()):
			return _e("Chegue perto de %s para trocar." % c.pers.nome)
		return convidar("troca", cx, c)
	H["troca:oferta"] = func(cx, m):   # a oferta inteira de um lado; qualquer mudança desfaz as confirmações
		var T = trocas.get(troca_de.get(int(cx.pers.id)))
		if not T is Dictionary:
			return _e("Você não está numa troca.")
		var inv: Array = cx.ch.get("inventory", [])
		var lista: Array = m.itens if m.get("itens") is Array else []
		var mx := int(S().get("troca", {}).get("itensMax", 12))
		if lista.size() > mx:
			return _e("No máximo %d itens de cada lado." % mx)
		var vistos := {}
		var itens := []
		for x in lista:
			if not x is Dictionary or not (x.get("slot") is int or x.get("slot") is float) or float(x.slot) != floorf(float(x.slot)) or vistos.has(int(x.slot)):
				return _e("Oferta inválida.")
			var slot := int(x.slot)
			vistos[slot] = true
			var s = inv[slot] if slot >= 0 and slot < inv.size() else null
			if not s is Dictionary or not s.get("id") is String:
				return _e("Esse espaço da mochila está vazio.")
			var q = x.get("qtd")
			if not (q is int or q is float) or float(q) != floorf(float(q)) or int(q) < 1 or int(q) > int(s.get("qty", 1)):
				return _e("Quantidade inválida de %s." % nome_item(s.id))
			if proibido(s.id):
				return _e("%s não pode ser trocado." % nome_item(s.id))
			itens.append({"slot": slot, "id": s.id, "qtd": int(q), "meta": s.meta.duplicate(true) if s.get("meta") is Dictionary else s.get("meta")})
		var bz = m.get("bronze", 0)
		if bz == null:
			bz = 0
		if not (bz is int or bz is float) or float(bz) != floorf(float(bz)) or int(bz) < 0:
			return _e("Dinheiro inválido.")
		if int(bz) > int(cx.ch.get("currency", {}).get("bronze", 0)):
			return _e("Você não tem esse dinheiro.")
		var l := lado(T, int(cx.pers.id))
		l.itens = itens
		l.bronze = int(bz)
		desconfirmar(T)
		avisar_troca(T)
		return {"ok": true, "ver": T.ver}
	H["troca:confirmar"] = func(cx, m):
		var T = trocas.get(troca_de.get(int(cx.pers.id)))
		if not T is Dictionary:
			return _e("Você não está numa troca.")
		if int(m.get("ver", -1)) != int(T.ver):
			avisar_troca(T)
			return _e("A troca mudou: confira de novo antes de confirmar.")
		var l := lado(T, int(cx.pers.id))
		if not oferta_valida(l, cx.ch):
			desconfirmar(T)
			avisar_troca(T, "A mochila de %s mudou: confiram a troca de novo." % l.nome)
			return _e("A sua mochila mudou: confira a oferta.")
		l.ok = true
		if T.lados.all(func(x): return x.ok):
			return executar_troca(T)
		avisar_troca(T)
		return {"ok": true, "esperando": true}
	H["troca:cancelar"] = func(cx, _m):
		var T = trocas.get(troca_de.get(int(cx.pers.id)))
		if not T is Dictionary:
			return _e("Você não está numa troca.")
		fim_troca(T, false, "%s cancelou a troca." % cx.pers.nome)
		return {"ok": true}
	# ---------- AMIGOS
	H["amigos:lista"] = func(cx, _m): return lista_amigos(int(cx.pers.id))
	H["amigos:pedir"] = func(cx, m):
		var a = alvo_de(m)
		var eu := int(cx.pers.id)
		if not a is Dictionary:
			return _e("Jogador não encontrado.")
		var aid := int(a.id)
		if aid == eu:
			return _e("Você não pode ser seu próprio amigo.")
		if eh_amigo(eu, aid):
			return _e("%s já é seu amigo." % a.nome)
		var b := nao_bloqueado(cx.pers, a, "pedidos de amizade")
		if b != "":
			return _e(b)
		var mx := int(S().get("amigos", {}).get("max", 100))
		if amigos_de(eu).size() >= mx:
			return _e("Você já tem %d amigos (o máximo)." % mx)
		if banco.linha("SELECT 1 x FROM amigos_pedidos WHERE deId = ? AND paraId = ?", [aid, eu]) != null:   # ele já tinha pedido: viram amigos
			fazer_amizade(eu, aid)
			_log(cx, "amigos:aceitar", "%s + %s" % [cx.pers.nome, a.nome])
			mudou_amigos(eu)
			mudou_amigos(aid)
			aviso(cx_de(aid), "%s agora é seu amigo." % cx.pers.nome)
			return {"ok": true, "amigos": true}
		if int(banco.valor("SELECT COUNT(*) FROM amigos_pedidos WHERE paraId = ?", [aid])) >= int(S().get("amigos", {}).get("pedidosMax", 50)):
			return _e("%s tem pedidos de amizade demais esperando." % a.nome)
		banco.executar("INSERT OR IGNORE INTO amigos_pedidos (deId, paraId, criado) VALUES (?, ?, ?)", [eu, aid, agora()])
		_log(cx, "amigos:pedir", "%s → %s" % [cx.pers.nome, a.nome])
		aviso(cx_de(aid), "%s quer ser seu amigo (Social → Amigos)." % cx.pers.nome)
		mudou_amigos(aid)
		return {"ok": true, "pedido": true}
	H["amigos:responder"] = func(cx, m):
		var a = alvo_de(m)
		var eu := int(cx.pers.id)
		if not a is Dictionary or banco.linha("SELECT 1 x FROM amigos_pedidos WHERE deId = ? AND paraId = ?", [int(a.id), eu]) == null:
			return _e("Pedido de amizade não encontrado.")
		var sim := Combate._b(m.get("aceitar"))
		if sim:
			if amigos_de(eu).size() >= int(S().get("amigos", {}).get("max", 100)):
				return _e("Você já tem amigos demais.")
			fazer_amizade(eu, int(a.id))
			aviso(cx_de(a.id), "%s aceitou ser seu amigo." % cx.pers.nome)
		else:
			banco.executar("DELETE FROM amigos_pedidos WHERE deId = ? AND paraId = ?", [int(a.id), eu])
		_log(cx, "amigos:aceitar" if sim else "amigos:recusar", "%s ← %s" % [cx.pers.nome, a.nome])
		mudou_amigos(eu)
		mudou_amigos(a.id)
		var r := lista_amigos(eu)
		r.ok = true
		return r
	H["amigos:remover"] = func(cx, m):
		var a = alvo_de(m)
		var eu := int(cx.pers.id)
		if not a is Dictionary:
			return _e("Jogador não encontrado.")
		banco.executar("DELETE FROM amigos WHERE (persId = ? AND amigoId = ?) OR (persId = ? AND amigoId = ?)", [eu, int(a.id), int(a.id), eu])
		banco.executar("DELETE FROM amigos_pedidos WHERE (deId = ? AND paraId = ?) OR (deId = ? AND paraId = ?)", [eu, int(a.id), int(a.id), eu])
		_log(cx, "amigos:remover", "%s × %s" % [cx.pers.nome, a.nome])
		mudou_amigos(a.id)
		var r := lista_amigos(eu)
		r.ok = true
		return r
	# ---------- BLOQUEAR
	H["social:bloqueados"] = func(cx, _m): return {"bloqueados": lista_bloqueados(int(cx.pers.id))}
	H["social:bloquear"] = func(cx, m):
		var a = alvo_de(m)
		var eu := int(cx.pers.id)
		if not a is Dictionary:
			return _e("Jogador não encontrado.")
		var aid := int(a.id)
		if aid == eu:
			return _e("Você não pode bloquear você mesmo.")
		if bloqueou(eu, aid):
			return _e("%s já está bloqueado." % a.nome)
		if lista_bloqueados(eu).size() >= int(S().get("bloqueiosMax", 200)):
			return _e("Você já bloqueou %d jogadores (o máximo)." % int(S().get("bloqueiosMax", 200)))
		var t := agora()
		var ok := banco.transacao(func():
			banco.executar("INSERT OR IGNORE INTO bloqueios (persId, bloqueadoId, desde) VALUES (?, ?, ?)", [eu, aid, t])
			banco.executar("DELETE FROM amigos WHERE (persId = ? AND amigoId = ?) OR (persId = ? AND amigoId = ?)", [eu, aid, aid, eu])
			return banco.executar("DELETE FROM amigos_pedidos WHERE (deId = ? AND paraId = ?) OR (deId = ? AND paraId = ?)", [eu, aid, aid, eu]))
		if not ok:
			return _e("Erro no servidor.")
		bloqueados_de(eu)[aid] = true
		for k in convites.keys():
			var v: Dictionary = convites[k]
			if (int(v.de) == aid and int(v.para) == eu) or (int(v.de) == eu and int(v.para) == aid):
				convites.erase(k)
		var T = trocas.get(troca_de.get(eu))
		if T is Dictionary and T.lados.any(func(l): return int(l.persId) == aid):
			fim_troca(T, false, "Troca cancelada.")
		_log(cx, "social:bloquear", "%s bloqueou %s" % [cx.pers.nome, a.nome])
		mudou_amigos(aid)
		var r := lista_amigos(eu)
		r.merge({"ok": true, "bloqueados": lista_bloqueados(eu)})
		return r
	H["social:desbloquear"] = func(cx, m):
		var a = alvo_de(m)
		var eu := int(cx.pers.id)
		if not a is Dictionary:
			return _e("Jogador não encontrado.")
		if not bloqueou(eu, a.id):
			return _e("%s não está bloqueado." % a.nome)
		banco.executar("DELETE FROM bloqueios WHERE persId = ? AND bloqueadoId = ?", [eu, int(a.id)])
		bloqueados_de(eu).erase(int(a.id))
		_log(cx, "social:desbloquear", "%s desbloqueou %s" % [cx.pers.nome, a.nome])
		return {"ok": true, "bloqueados": lista_bloqueados(eu)}
	# ---------- GRUPO
	H["grupo:info"] = func(cx, _m): return {"grupo": info_grupo(meu_grupo(cx))}
	H["grupo:convidar"] = func(cx, m):
		var a = alvo_de(m)
		var c = precisa_online(a)
		if c == null:
			return _e("%s não está online." % (a.nome if a is Dictionary else "Esse jogador"))
		if int(c.pers.id) == int(cx.pers.id):
			return _e("Você não pode convidar você mesmo.")
		var g = meu_grupo(cx)
		if g is Dictionary and int(g.lider) != int(cx.pers.id):
			return _e("Só o líder do grupo convida.")
		if g is Dictionary and g.membros.size() >= int(S().get("grupo", {}).get("max", 6)):
			return _e("O grupo está cheio.")
		if grupo_de.has(int(c.pers.id)):
			return _e("%s já está num grupo." % c.pers.nome)
		return convidar("grupo", cx, c)
	H["grupo:sair"] = func(cx, _m):
		var g = meu_grupo(cx)
		if not g is Dictionary:
			return _e("Você não está num grupo.")
		tirar_do_grupo(int(cx.pers.id), "Você saiu do grupo.")
		_log(cx, "grupo:sair", "%s (grupo %d)" % [cx.pers.nome, g.id])
		return {"ok": true}
	H["grupo:expulsar"] = func(cx, m):
		var g = meu_grupo(cx)
		var id := int(m.get("persId", 0))
		if not g is Dictionary or int(g.lider) != int(cx.pers.id):
			return _e("Só o líder do grupo expulsa.")
		if not id in g.membros or id == int(cx.pers.id):
			return _e("Essa pessoa não está no seu grupo.")
		tirar_do_grupo(id, "%s tirou você do grupo." % cx.pers.nome)
		_log(cx, "grupo:expulsar", "%s tirou %d" % [cx.pers.nome, id])
		return {"ok": true}
	H["grupo:lider"] = func(cx, m):
		var g = meu_grupo(cx)
		var id := int(m.get("persId", 0))
		if not g is Dictionary or int(g.lider) != int(cx.pers.id):
			return _e("Só o líder passa a liderança.")
		if not id in g.membros or id == int(cx.pers.id):
			return _e("Essa pessoa não está no seu grupo.")
		g.lider = id
		avisar_grupo(g)
		_log(cx, "grupo:lider", "%s → %d" % [cx.pers.nome, id])
		return {"ok": true}
	# ---------- GUILDA
	H["guilda:info"] = func(cx, _m): return {"guilda": info_guilda(cx.pers.id)}
	H["guilda:criar"] = func(cx, m):
		var g := G()
		if membro_de(cx.pers.id) is Dictionary:
			return _e("Você já está numa guilda.")
		var nome := limpar(m.get("nome"), 60)
		var tag := limpar(m.get("tag"), 20)
		var rn := RegEx.create_from_string(str(g.get("nomeRegex", ".*")))
		var rt := RegEx.create_from_string(str(g.get("tagRegex", ".*")))
		if nome.length() < int(g.get("nomeMin", 3)) or nome.length() > int(g.get("nomeMax", 20)) or rn.search(nome) == null:
			return _e("Nome da guilda: de %d a %d letras ou números." % [int(g.get("nomeMin", 3)), int(g.get("nomeMax", 20))])
		if tag.length() < int(g.get("tagMin", 2)) or tag.length() > int(g.get("tagMax", 5)) or rt.search(tag) == null:
			return _e("Tag: de %d a %d letras ou números, sem espaço." % [int(g.get("tagMin", 2)), int(g.get("tagMax", 5))])
		if banco.linha("SELECT 1 x FROM guildas WHERE nome = ? COLLATE NOCASE", [nome]) != null:
			return _e("Já existe uma guilda com esse nome.")
		if banco.linha("SELECT 1 x FROM guildas WHERE tag = ? COLLATE NOCASE", [tag]) != null:
			return _e("Já existe uma guilda com essa tag.")
		var custo := maxi(0, int(g.get("custoBronze", 0)))
		if int(cx.ch.get("currency", {}).get("bronze", 0)) < custo:
			return _e("Criar uma guilda custa %d de ouro." % custo)
		var pid := int(cx.pers.id)
		var erro := em_transacao([pid], func():
			var id := banco.inserir("INSERT INTO guildas (nome, tag, liderId, criado, custo) VALUES (?, ?, ?, ?, ?)", [nome, tag, pid, agora(), custo])
			if id == 0:
				return "Nome ou tag de guilda já usados."
			if not banco.executar("INSERT INTO guilda_membros (persId, guildaId, cargo, desde) VALUES (?, ?, ?, ?)", [pid, id, "lider", agora()]):
				return "Erro no servidor."
			return mexer(pid, func(ch):
				var b := int(ch.get("currency", {}).get("bronze", 0))
				if b < custo:
					return "Criar uma guilda custa %d de ouro." % custo
				ch.currency.bronze = b - custo
				return ""))
		if erro != "":
			return _e(erro)
		_log(cx, "guilda:criar", "%s criou %s [%s] por %d de ouro" % [cx.pers.nome, nome, tag, custo])
		atualizar_tag(pid)
		return {"ok": true, "guilda": info_guilda(pid)}
	H["guilda:convidar"] = func(cx, m):
		var eu = membro_de(cx.pers.id)
		if not eu is Dictionary:
			return _e("Você não está numa guilda.")
		if not pode(eu.cargo, "convidar"):
			return _e("O seu cargo não pode convidar.")
		var a = alvo_de(m)
		var c = precisa_online(a)
		if c == null:
			return _e("%s não está online." % (a.nome if a is Dictionary else "Esse jogador"))
		if membro_de(c.pers.id) is Dictionary:
			return _e("%s já está numa guilda." % c.pers.nome)
		if n_membros(int(eu.guildaId)) >= vagas_de(int(eu.guildaId)):
			return _e("A guilda está cheia (%d vagas: sobe com o nível da guilda)." % vagas_de(int(eu.guildaId)))
		return convidar("guilda", cx, c, {"guildaId": int(eu.guildaId), "guilda": {"nome": eu.nome, "tag": eu.tag}})
	H["guilda:sair"] = func(cx, _m):
		var eu = membro_de(cx.pers.id)
		if not eu is Dictionary:
			return _e("Você não está numa guilda.")
		var gid := int(eu.guildaId)
		var n := n_membros(gid)
		if eu.cargo == "lider" and n > 1:
			return _e("Passe a liderança para outra pessoa antes de sair.")
		if eu.cargo == "lider":   # sozinho: a guilda acaba (o nome e a tag ficam livres)
			if int(banco.valor("SELECT COUNT(*) FROM guilda_bau WHERE guildaId = ?", [gid])) > 0:
				return _e("Retire os itens do baú da guilda antes de desfazer a guilda.")
			banco.transacao(func():
				banco.executar("DELETE FROM guilda_membros WHERE guildaId = ?", [gid])
				return banco.executar("DELETE FROM guildas WHERE id = ?", [gid]))
			_log(cx, "guilda:desfazer", "%s desfez %s [%s]" % [cx.pers.nome, eu.nome, eu.tag])
		else:
			banco.executar("DELETE FROM guilda_membros WHERE persId = ?", [int(cx.pers.id)])
			_log(cx, "guilda:sair", "%s saiu de %s" % [cx.pers.nome, eu.nome])
		atualizar_tag(cx.pers.id)
		avisar_guilda(gid)
		Rede.avisar(cx.id, "guilda", {"guilda": null})
		return {"ok": true}
	H["guilda:expulsar"] = func(cx, m):
		var eu = membro_de(cx.pers.id)
		var id := int(m.get("persId", 0))
		var ele = membro_de(id)
		if not eu is Dictionary or not pode(eu.cargo, "expulsar"):
			return _e("O seu cargo não pode expulsar.")
		if not ele is Dictionary or int(ele.guildaId) != int(eu.guildaId) or id == int(cx.pers.id):
			return _e("Essa pessoa não está na sua guilda.")
		if int(RANK.get(ele.cargo, 0)) >= int(RANK.get(eu.cargo, 0)):
			return _e("Você só expulsa quem tem cargo menor que o seu.")
		banco.executar("DELETE FROM guilda_membros WHERE persId = ?", [id])
		_log(cx, "guilda:expulsar", "%s tirou %d de %s" % [cx.pers.nome, id, eu.nome])
		atualizar_tag(id)
		avisar_guilda(int(eu.guildaId))
		empurra(id, "guilda", {"guilda": null})
		aviso(cx_de(id), "Você foi tirado da guilda %s." % eu.nome)
		return {"ok": true}
	H["guilda:cargo"] = func(cx, m):   # o líder muda o cargo de alguém; "lider" passa a liderança (o antigo vira oficial)
		var eu = membro_de(cx.pers.id)
		var id := int(m.get("persId", 0))
		var ele = membro_de(id)
		var cargo := str(m.get("cargo", ""))
		if not eu is Dictionary or not pode(eu.cargo, "cargos"):
			return _e("Só o líder muda cargos.")
		if not ele is Dictionary or int(ele.guildaId) != int(eu.guildaId) or id == int(cx.pers.id):
			return _e("Essa pessoa não está na sua guilda.")
		if not RANK.has(cargo):
			return _e("Cargo inválido.")
		var gid := int(eu.guildaId)
		var eu_id := int(cx.pers.id)
		banco.transacao(func():
			if cargo == "lider":
				banco.executar("UPDATE guilda_membros SET cargo = ? WHERE persId = ?", ["oficial", eu_id])
				banco.executar("UPDATE guildas SET liderId = ? WHERE id = ?", [id, gid])
			return banco.executar("UPDATE guilda_membros SET cargo = ? WHERE persId = ?", [cargo, id]))
		_log(cx, "guilda:cargo", "%s: %d agora é %s em %s" % [cx.pers.nome, id, cargo, eu.nome])
		avisar_guilda(gid)
		return {"ok": true}
	H["guilda:bauGuardar"] = func(cx, m):   # da mochila para o baú da guilda (uma transação: baú e personagem juntos)
		var eu = membro_de(cx.pers.id)
		if not eu is Dictionary:
			return _e("Você não está numa guilda.")
		if not pode(eu.cargo, "guardar"):
			return _e("O seu cargo não pode guardar no baú.")
		var inv: Array = cx.ch.get("inventory", [])
		var slot := int(m.get("slot", -1)) if (m.get("slot") is int or m.get("slot") is float) else -1
		var s = inv[slot] if slot >= 0 and slot < inv.size() else null
		if not s is Dictionary:
			return _e("Esse espaço da mochila está vazio.")
		var qtd := int(s.get("qty", 1)) if m.get("qtd") == null else int(m.qtd)
		if qtd < 1 or qtd > int(s.get("qty", 1)):
			return _e("Quantidade inválida.")
		if proibido(s.id):
			return _e("%s não pode ir para o baú da guilda." % nome_item(s.id))
		var gid := int(eu.guildaId)
		var bau := ler_bau(gid)
		if not Regras.cabe(Dados.tabelas, bau, s.id, qtd, s.get("meta")):
			return _e("O baú da guilda está cheio.")
		Regras.por(Dados.tabelas, bau, s.id, qtd, s.get("meta"))
		var meta = s.get("meta")
		var sid: String = s.id
		var pid := int(cx.pers.id)
		var erro := em_transacao([pid], func():
			if not gravar_bau(gid, bau):
				return "Erro no servidor."
			banco.executar("INSERT INTO guilda_bau_log (guildaId, quando, persId, persNome, acao, itemId, qtd) VALUES (?, ?, ?, ?, ?, ?, ?)", [gid, agora(), pid, cx.pers.nome, "guardou", sid, qtd])
			return mexer(pid, func(ch):
				var x = ch.inventory[slot] if slot < ch.inventory.size() else null
				if not x is Dictionary or x.id != sid or not mesmo(x.get("meta"), meta) or int(x.get("qty", 1)) < qtd:
					return "A mochila mudou: tente de novo."
				if int(x.get("qty", 1)) > qtd:
					x.qty = int(x.get("qty", 1)) - qtd
				else:
					ch.inventory[slot] = null
				return ""))
		if erro != "":
			return _e(erro)
		_log(cx, "guilda:bau-guardar", "%s guardou %s ×%d no baú de %s" % [cx.pers.nome, sid, qtd, eu.nome])
		avisar_guilda(gid)
		return {"ok": true}
	H["guilda:bauPermissao"] = func(cx, m):   # o líder escolhe quem pode retirar do baú da guilda (todos guardam)
		var eu = membro_de(cx.pers.id)
		var id := int(m.get("persId", 0))
		var ele = membro_de(id)
		if not eu is Dictionary or eu.cargo != "lider":
			return _e("Só o líder escolhe quem retira do baú da guilda.")
		if not ele is Dictionary or int(ele.guildaId) != int(eu.guildaId) or id == int(cx.pers.id):
			return _e("Essa pessoa não está na sua guilda.")
		var sim := Combate._b(m.get("pode"))
		banco.executar("UPDATE guilda_membros SET bauRetirar = ? WHERE persId = ?", [1 if sim else 0, id])
		_log(cx, "guilda:bau-permissao", "%s: %d %s retirar do baú de %s" % [cx.pers.nome, id, "pode" if sim else "não pode", eu.nome])
		if sim:
			aviso(cx_de(id), "O líder deixou você retirar do baú da guilda %s." % eu.nome)
		avisar_guilda(int(eu.guildaId))
		return {"ok": true, "persId": id, "pode": sim}
	H["guilda:bauRetirar"] = func(cx, m):   # do baú da guilda para a mochila (o líder e quem ele escolheu)
		var eu = membro_de(cx.pers.id)
		if not eu is Dictionary:
			return _e("Você não está numa guilda.")
		if not pode_retirar(eu):
			return _e("Você não pode retirar do baú da guilda: só quem o líder escolher.")
		var gid := int(eu.guildaId)
		var bau := ler_bau(gid)
		var j := int(m.get("j", -1)) if (m.get("j") is int or m.get("j") is float) else -1
		var x = bau[j] if j >= 0 and j < bau.size() else null
		if not x is Dictionary:
			return _e("Esse espaço do baú está vazio.")
		var qtd := int(x.get("qty", 1)) if m.get("qtd") == null else int(m.qtd)
		if qtd < 1 or qtd > int(x.get("qty", 1)):
			return _e("Quantidade inválida.")
		if not Regras.cabe(Dados.tabelas, cx.ch.get("inventory", []), x.id, qtd, x.get("meta")):
			return _e("Mochila sem espaço.")
		if int(x.get("qty", 1)) > qtd:
			x.qty = int(x.get("qty", 1)) - qtd
		else:
			bau[j] = null
		var pid := int(cx.pers.id)
		var erro := em_transacao([pid], func():
			if not gravar_bau(gid, bau):
				return "Erro no servidor."
			banco.executar("INSERT INTO guilda_bau_log (guildaId, quando, persId, persNome, acao, itemId, qtd) VALUES (?, ?, ?, ?, ?, ?, ?)", [gid, agora(), pid, cx.pers.nome, "retirou", x.id, qtd])
			return mexer(pid, func(ch): return "" if Regras.por(Dados.tabelas, ch.inventory, x.id, qtd, x.get("meta")) == qtd else "Mochila sem espaço."))
		if erro != "":
			return _e(erro)
		_log(cx, "guilda:bau-retirar", "%s retirou %s ×%d do baú de %s" % [cx.pers.nome, x.id, qtd, eu.nome])
		avisar_guilda(gid)
		return {"ok": true}
	# ---------- REPORTE de bug ou melhoria (painel /admin → Reportes)
	H["social:reportar"] = func(cx, m):
		var R: Dictionary = S().get("reporte", {})
		var tipo := str(m.get("tipo", ""))
		if not tipo in ["bug", "melhoria"]:
			return _e("Escolha: bug ou melhoria.")
		var texto := limpar(m.get("texto"), int(R.get("textoMax", 1000)))
		if texto.length() < int(R.get("textoMin", 10)):
			return _e("Escreva um pouco mais (mínimo %d letras)." % int(R.get("textoMin", 10)))
		if int(banco.valor("SELECT COUNT(*) FROM reportes WHERE contaId = ? AND quando > ?", [int(cx.conta.id), agora() - 3600000])) >= int(R.get("porHora", 10)):
			return _e("Você já mandou muitos reportes nesta hora: espere um pouco.")
		var p = cx.get("pos")
		var onde := {"mapa": p.mapa if p is Dictionary else null, "x": roundi(float(p.x) / 32) if p is Dictionary else null, "y": roundi(float(p.y) / 32) if p is Dictionary else null,
			"nivel": nivel_de(cx), "classe": cx.pers.classe, "aparelho": limpar(m.get("aparelho"), 120), "versao": limpar(m.get("versao"), 40)}
		var id := banco.inserir("INSERT INTO reportes (quando, contaId, persId, persNome, tipo, texto, onde) VALUES (?, ?, ?, ?, ?, ?, ?)", [agora(), int(cx.conta.id), int(cx.pers.id), cx.pers.nome, tipo, texto, JSON.stringify(onde)])
		_log(cx, "social:reporte", "%s mandou %s nº %d: %s" % [cx.pers.nome, tipo, id, texto.left(120)])
		return {"ok": true, "id": id}
	# ---------- DENÚNCIA (painel /admin → Denúncias)
	H["social:denunciar"] = func(cx, m):
		var a = alvo_de(m)
		if not a is Dictionary:
			return _e("Jogador não encontrado.")
		if int(a.id) == int(cx.pers.id):
			return _e("Você não pode denunciar você mesmo.")
		var R: Dictionary = S().get("denuncia", {})
		var motivo := str(m.get("motivo", ""))
		if not motivo in R.get("motivos", []):
			return _e("Escolha o motivo da denúncia.")
		var texto := limpar(m.get("texto"), int(R.get("textoMax", 300)))
		if int(banco.valor("SELECT COUNT(*) FROM denuncias WHERE deId = ? AND quando > ?", [int(cx.pers.id), agora() - 3600000])) >= int(R.get("porHora", 6)):
			return _e("Você já fez denúncias demais nesta hora: espere um pouco.")
		if banco.linha("SELECT 1 x FROM denuncias WHERE deId = ? AND alvoId = ? AND quando > ?", [int(cx.pers.id), int(a.id), agora() - int(R.get("repetirMinutos", 10)) * 60000]) != null:
			return _e("Você já denunciou %s agora há pouco." % a.nome)
		var c = cx_de(a.id)
		var pos := func(x): return {"mapa": x.pos.mapa, "x": roundi(float(x.pos.x) / 32), "y": roundi(float(x.pos.y) / 32)} if x is Dictionary and x.get("pos") is Dictionary else null
		var falas: Array = c.get("falas", []) if c != null else []
		var provas := {"denunciante": pos.call(cx), "denunciado": pos.call(c), "online": c != null, "nivel": nivel_de(c) if c != null else int(a.nivel), "falas": falas.slice(-10)}   # o que o servidor viu
		var id := banco.inserir("INSERT INTO denuncias (quando, deId, deNome, deContaId, alvoId, alvoNome, alvoContaId, motivo, texto, provas) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
			[agora(), int(cx.pers.id), cx.pers.nome, int(cx.conta.id), int(a.id), a.nome, int(a.contaId), motivo, texto, JSON.stringify(provas)])
		_log(cx, "social:denuncia", "%s denunciou %s: %s%s (nº %d)" % [cx.pers.nome, a.nome, motivo, " — %s" % texto if texto != "" else "", id])
		return {"ok": true, "id": id}

# ================================================================ entrar / sair
func entrou(cx: Dictionary) -> void:   # nome da guilda (do servidor), volta ao grupo, avisa os amigos
	nome_sobre(cx)
	if evo != null:
		evo.aplicar(int(cx.pers.id), true)
	var id := int(cx.pers.id)
	if offline_desde.has(id):
		offline_desde.erase(id)
		var g = grupos.get(grupo_de.get(id))
		if g is Dictionary:
			g.sujo = true
	for a in amigos_de(id):
		var c = cx_de(a.id)
		if c != null and c.id != cx.id:
			aviso(c, "Seu amigo %s entrou no jogo." % cx.pers.nome)
			mudou_amigos(a.id)
	var gm = membro_de(id)
	if gm is Dictionary:
		for c in on():
			if c.id != cx.id:
				var x = membro_de(c.pers.id)
				if x is Dictionary and int(x.guildaId) == int(gm.guildaId):
					Rede.avisar(c.id, "guilda", {"guilda": info_guilda(c.pers.id)})

func saiu(cx: Dictionary) -> void:   # cancela a troca, fica offline no grupo, avisa os amigos (chamado depois de sair do mundo)
	if cx.get("pers") == null:
		return
	var id := int(cx.pers.id)
	cancelar_troca(id, "%s saiu do jogo: troca cancelada." % cx.pers.nome)
	for k in convites.keys():
		if int(convites[k].de) == id or int(convites[k].para) == id:
			convites.erase(k)
	var g = grupos.get(grupo_de.get(id))
	if g is Dictionary:
		offline_desde[id] = agora()
		if int(g.lider) == id:
			for x in g.membros:
				if x != id and cx_de(x) != null:
					g.lider = x
					break
		g.sujo = true
	juri_sair(id)
	for a in amigos_de(id):
		mudou_amigos(a.id)
	var gm = membro_de(id)
	if gm is Dictionary:
		avisar_guilda(int(gm.guildaId))

# a mochila mudou por fora: se a oferta da troca não bate mais, as confirmações caem
func mudou_mochila(cx: Dictionary) -> void:
	if cx.get("pers") == null:
		return
	var T = trocas.get(troca_de.get(int(cx.pers.id)))
	if not T is Dictionary:
		return
	var l := lado(T, int(cx.pers.id))
	if not oferta_valida(l, cx.ch) and T.lados.any(func(x): return x.ok):
		desconfirmar(T)
		avisar_troca(T, "A mochila de %s mudou: confiram a troca de novo." % l.nome)

# ---- para os outros sistemas (XP do grupo, chefes, PvP, correio)
func party_de(pid) -> Variant:
	var g = grupos.get(grupo_de.get(int(pid)))
	if not g is Dictionary:
		return null
	return {"id": g.id, "lider": g.lider, "membros": g.membros.duplicate(), "online": g.membros.filter(func(x): return cx_de(x) != null)}

func mesmo_grupo(a, b) -> bool:
	return grupo_de.has(int(a)) and grupo_de.get(int(a)) == grupo_de.get(int(b))

func guilda_de(pid) -> Variant:
	var m = membro_de(pid)
	return {"id": int(m.guildaId), "nome": m.nome, "tag": m.tag, "cargo": m.cargo} if m is Dictionary else null
