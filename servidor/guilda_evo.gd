extends RefCounted
class_name GuildaEvo
# EVOLUÇÃO DA GUILDA — portado de server/src/guildaEvo.js do HTML (dono 24/10, docs/PLANO_GUILDA.md). Tudo no servidor, configurado em
# dados/servidor.json → social.guilda:
#   • NÍVEL 1–20: a XP da guilda é a contribuição dos membros; cada nível dá vagas, espaço no baú e 1 ponto de talento (niveis); a COR do
#     nome da guilda sobre o personagem vem do nível (niveis.cores).
#   • CONTRIBUIÇÃO: cada ação vista no servidor (progresso: matar, coletar, pescar, fazenda, craft, chefe, missão) dá pontos (contrib.pontos),
#     com limite por dia nos automáticos; doar ouro e os Pedidos da Semana não têm limite. Ponto = XP da guilda + 1 Moeda da Guilda (pessoal).
#   • TALENTOS (o líder distribui): bônus para todos os membros — entram como buffs do servidor (buffsServidor, guilda: true).
#   • TESOURO (Fundos): doações e Pedidos da Semana → Estandartes (bônus de 1 h para todos) e trocar os talentos.
#   • LOJA DA GUILDA (Mestre da Guilda): compra com as Moedas; os pets pedem nível de contribuição e 1 por dia.
#   • Depois do nível máximo: RENOME (ranking da temporada = mês) e MAESTRIA (bônus pequeno sem fim, com teto).
# Diferença do HTML: o sorteio dos Pedidos da Semana usa o mesmo gerador, mas embaralha com Fisher–Yates (no HTML era sort() com comparação
# aleatória, que depende do navegador) — continua igual para a guilda inteira a semana toda.

const LONGE := 4102444800000   # "para sempre" (2100): bônus de talento/maestria valem enquanto o jogador está na guilda

var s: SocialServidor
var banco: Banco

func _init(so: SocialServidor) -> void:
	s = so
	banco = so.banco

static func G() -> Dictionary:
	return SocialServidor.G()

static func N() -> Dictionary:
	var n := {"max": 20, "xpBase": 2000, "cresce": 1.4, "vagasBase": 20, "vagasPorNivel": 2}
	n.merge(G().get("niveis", {}), true)
	return n

static func CT() -> Dictionary:
	var c := {"limiteDia": 400, "pontos": {}}
	c.merge(G().get("contrib", {}), true)
	return c

static func TAL() -> Array:
	return G().get("talentos", [])

static func agora() -> int:
	return SocialServidor.agora()

static func dia_de(t: int) -> String:
	return Time.get_date_string_from_unix_time(t / 1000)

static func semana_de(t: int) -> int:   # semanas desde 1970 (segunda a domingo, UTC)
	return floori((float(t) / 86400000.0 + 3) / 7)

static func temporada_de(t: int) -> String:   # mês
	return dia_de(t).left(7)

static func xp_para(n: int) -> int:
	return roundi(float(N().xpBase) * pow(float(N().cresce), n - 1))

static func _json(v, padrao):
	if not v is String or v == "":
		return padrao
	var x = JSON.parse_string(v)
	return x if x != null else padrao

func linha(gid) -> Variant:
	var g = banco.linha("SELECT * FROM guildas WHERE id = ?", [int(gid)])
	if not g is Dictionary:
		return null
	g.talentos = _json(g.talentos, {})
	g.estandarte = _json(g.estandarte, null)
	g.pedidos = _json(g.pedidos, null)
	g.nivel = int(g.nivel) if g.nivel else 1
	g.xp = float(g.xp) if g.xp else 0.0
	g.fundos = float(g.fundos) if g.fundos else 0.0
	g.renome = float(g.renome) if g.renome else 0.0
	return g

static func talento(id) -> Dictionary:
	for t in TAL():
		if t.id == id:
			return t
	return {}

static func grau(g: Dictionary, id) -> int:
	return clampi(int(g.talentos.get(id, 0)), 0, int(talento(id).get("max", 0)))

static func ef_guilda(g: Dictionary, k: String) -> float:
	var t := 0.0
	for x in TAL():
		if x.get("guilda") == k:
			t += grau(g, x.id) * float(x.v)
	return t

static func _vagas(g: Dictionary) -> int:
	return int(N().vagasBase) + int(N().vagasPorNivel) * (int(g.nivel) - 1) + roundi(ef_guilda(g, "vagas"))

static func _bau(g: Dictionary) -> int:
	return int(N().get("bauBase", G().get("bauEspacos", 40))) + int(N().get("bauPor5Niveis", 10)) * floori(int(g.nivel) / 5.0) + roundi(ef_guilda(g, "bau"))

static func pontos_total(g: Dictionary) -> int:
	return maxi(0, int(g.nivel) - 1)

static func pontos_usados(g: Dictionary) -> int:
	var t := 0
	for k in g.talentos:
		t += int(g.talentos[k])
	return t

static func _cor(g: Dictionary) -> String:
	var c := "#b9c2cc"
	for par in N().get("cores", []):
		if int(g.nivel) >= int(par[0]):
			c = str(par[1])
	return c

static func maestria(g: Dictionary) -> float:
	var R: Dictionary = G().get("renome", {})
	return minf(float(R.get("maestriaMax", 0.1)), floorf(float(g.renome) / float(R.get("maestriaCada", 20000))) * float(R.get("maestriaV", 0.001)))

# ---- o que o servidor social usa (pelo id da guilda)
func vagas(gid: int) -> int:
	var g = linha(gid)
	return _vagas(g) if g is Dictionary else int(N().vagasBase)

func bau_espacos(gid: int) -> int:
	var g = linha(gid)
	return _bau(g) if g is Dictionary else int(G().get("bauEspacos", 40))

func cor(gid: int) -> String:
	var g = linha(gid)
	return _cor(g) if g is Dictionary else "#b9c2cc"

# ---------------------------------------------------------------- contribuição
func contrib_de(pid: int, gid: int, t: int) -> Dictionary:
	var c = banco.linha("SELECT * FROM guilda_contrib WHERE persId = ?", [pid])
	if not c is Dictionary:
		banco.executar("INSERT INTO guilda_contrib (persId, guildaId, total, semana, semanaId, hoje, dia, moedas) VALUES (?, ?, 0, 0, ?, 0, ?, 0)", [pid, gid, semana_de(t), dia_de(t)])
		c = banco.linha("SELECT * FROM guilda_contrib WHERE persId = ?", [pid])
	if int(c.guildaId) != gid:   # mudou de guilda: as Moedas são dele, o resto recomeça
		banco.executar("UPDATE guilda_contrib SET guildaId = ?, total = 0, semana = 0 WHERE persId = ?", [gid, pid])
		c.guildaId = gid
		c.total = 0
		c.semana = 0
	if str(c.dia) != dia_de(t):
		c.dia = dia_de(t)
		c.hoje = 0
	if c.semanaId == null or int(c.semanaId) != semana_de(t):
		c.semanaId = semana_de(t)
		c.semana = 0
	return c

# soma pontos do jogador e XP/Renome na guilda dele; auto = conta no limite do dia. Devolve os pontos que valeram.
func contribuir(pid: int, pts: float, auto := true, fundos := 0.0) -> float:
	var m = s.membro_de(pid)
	if not m is Dictionary or not pts > 0:
		return 0.0
	var t := agora()
	var c := contrib_de(pid, int(m.guildaId), t)
	if auto:
		pts = minf(pts, maxf(0.0, float(CT().limiteDia) - float(c.hoje)))
	if not pts > 0 and not fundos:
		return 0.0
	banco.executar("UPDATE guilda_contrib SET total = ?, semana = ?, semanaId = ?, hoje = ?, dia = ?, moedas = ? WHERE persId = ?",
		[float(c.total) + pts, float(c.semana) + pts, c.semanaId, float(c.hoje) + (pts if auto else 0.0), c.dia, float(c.moedas) + pts, pid])
	var g: Dictionary = linha(int(m.guildaId))
	var mx := int(N().max)
	var nivel := int(g.nivel)
	var xp := float(g.xp)
	var ren := 0.0
	var subiu := 0
	if nivel >= mx:
		ren = pts
	else:
		xp += pts
		while nivel < mx and xp >= xp_para(nivel):
			xp -= xp_para(nivel)
			nivel += 1
			subiu += 1
		if nivel >= mx:
			ren = xp
			xp = 0
	var temp := temporada_de(t)
	var rt := float(g.renomeTemp) if g.get("temporada") == temp else 0.0
	banco.executar("UPDATE guildas SET nivel = ?, xp = ?, renome = ?, renomeTemp = ?, temporada = ?, fundos = ? WHERE id = ?", [nivel, xp, float(g.renome) + ren, rt + ren, temp, float(g.fundos) + fundos, int(g.id)])
	if subiu:
		banco.registrar("guilda:nivel", null, null, "%s [%s] subiu para o nível %d" % [g.nome, g.tag, nivel])
		for cx in s.on():
			var x = s.membro_de(cx.pers.id)
			if x is Dictionary and int(x.guildaId) == int(g.id):
				s.aviso(cx, "★ A guilda %s subiu para o nível %d! +%d vagas e +%d ponto(s) de talento." % [g.nome, nivel, int(N().vagasPorNivel) * subiu, subiu])
				s.atualizar_tag(cx.pers.id)
	return pts

# ação vista no servidor (progresso.evento) → pontos
func evento(pid: int, d: Dictionary) -> void:
	var P: Dictionary = CT().get("pontos", {})
	var p := 0.0
	match str(d.get("t", "")):
		"matar": p = float(P.get("matarElite", 3)) if Combate._b(d.get("elite")) else float(P.get("matar", 1))
		"chefe": p = float(P.get("chefe", 30))
		"coletar": p = float(P.get("coletar", 0.5))
		"pescar": p = float(P.get("pescar", 1))
		"fazenda": p = float(P.get("fazenda", 0.5))
		"animal": p = float(P.get("animal", 1))
		"craft": p = float(P.get("craft", 2)) + float(Dados.tabelas.items.items.get(d.get("item"), {}).get("level", 0)) * float(P.get("craftPorNivel", 0.1))
		"missaoFeita": p = float(P.get("missao", 10))
	if p > 0:
		contribuir(pid, p, true)

# ---------------------------------------------------------------- bônus (talentos, estandarte, maestria) → buffs do servidor
func bonus(gid: int) -> Array:
	var g = linha(gid)
	if not g is Dictionary:
		return []
	var t := agora()
	var B := func(id: String, nome: String, ef: Dictionary, v: float, ate: int) -> Dictionary:
		return {"nome": nome, "comida": "g_" + id, "talentBuff": "guilda_" + id, "bonus": ef.get("bonus"), "stats": ef.get("stats"), "soma": ef.get("soma"), "value": v, "until": ate, "guilda": true, "oculto": true}
	var out := []
	for x in TAL():
		var n := grau(g, x.id)
		if n and not x.get("guilda"):
			out.append(B.call(str(x.id), "Guilda: %s %d" % [x.nome, n], x, snappedf(float(x.v) * n, 0.0001), LONGE))
	var E = g.estandarte
	if E is Dictionary and int(E.get("ate", 0)) > t:
		for e in G().get("estandartes", []):
			if e.id == E.id:
				var b: Dictionary = B.call("est_" + str(e.id), str(e.nome), e, float(e.v), int(E.ate))
				b.oculto = false
				out.append(b)
	var mz := maestria(g)
	if mz > 0:
		for k in ["xp", "drop", "coleta"]:
			out.append(B.call("maestria_" + k, "Maestria da guilda", {"bonus": k}, mz, LONGE))
	return out

# põe (ou tira) os bônus da guilda no personagem e avisa o aparelho
func aplicar(pid: int, sempre := false) -> void:
	var m = s.membro_de(pid)
	var lista := bonus(int(m.guildaId)) if m is Dictionary else []
	var cx = s.cx_de(pid)
	if cx == null:
		return
	var meus: Array = (cx.ch.get("buffsServidor", []) if cx.ch.get("buffsServidor") is Array else []).filter(func(b): return Combate._b(b.get("guilda")))
	if JSON.stringify(meus) == JSON.stringify(lista):
		if sempre:
			Rede.avisar(cx.id, "guilda:bonus", {"bonus": lista})
		return
	var outros: Array = (cx.ch.get("buffsServidor", []) if cx.ch.get("buffsServidor") is Array else []).filter(func(b): return not Combate._b(b.get("guilda")))
	cx.ch.buffsServidor = outros + lista
	cx.sujo = true
	Rede.avisar(cx.id, "guilda:bonus", {"bonus": lista})

func aplicar_todos(gid: int) -> void:   # bônus e o nome/cor sobre o personagem
	for cx in s.on():
		var x = s.membro_de(cx.pers.id)
		if x is Dictionary and int(x.guildaId) == gid:
			s.atualizar_tag(cx.pers.id)

# ---------------------------------------------------------------- Pedidos da Semana (sorteados pela semana e nível da guilda)
func pedidos(g: Dictionary) -> Dictionary:
	var PD: Dictionary = G().get("pedidos", {})
	var sem := semana_de(agora())
	if g.pedidos is Dictionary and int(g.pedidos.get("semana", -1)) == sem:
		return g.pedidos
	var L: Array = PD.get("lista", []).filter(func(p): return int(p.get("nivelMin", 1)) <= int(g.nivel) and Dados.tabelas.items.items.has(p.item))
	var sd := [(int(g.id) * 9301 + sem * 49297) % 233280]
	var rnd := func() -> float:
		sd[0] = (sd[0] * 9301 + 49297) % 233280
		return sd[0] / 233280.0
	for i in range(L.size() - 1, 0, -1):
		var j := floori(rnd.call() * (i + 1))
		var x = L[i]
		L[i] = L[j]
		L[j] = x
	var esc := []
	for p in L.slice(0, int(PD.get("porSemana", 4))):
		esc.append({"item": p.item, "qtd": int(p.qtd), "pontos": float(p.pontos), "feito": 0})
	var novo := {"semana": sem, "lista": esc}
	banco.executar("UPDATE guildas SET pedidos = ? WHERE id = ?", [JSON.stringify(novo), int(g.id)])
	g.pedidos = novo
	return novo

# ---------------------------------------------------------------- informações para a janela
static func pet_de(item) -> Dictionary:
	for p in Dados.obter("game").get("petsGuilda", {}).get("lista", []):
		if p.get("item") == item:
			return p
	return {}

func pets_hoje(pid: int) -> int:
	var cx = s.cx_de(pid)
	var pc = cx.ch.get("petCompras") if cx != null else null
	return int(pc.get("n", 0)) if pc is Dictionary and pc.get("dia") == dia_de(agora()) else 0

static func CN() -> Array:
	return G().get("contribNiveis", {}).get("totais", [0])

static func nivel_contrib(total: float) -> int:
	var n := 1
	var T := CN()
	for i in T.size():
		if total >= float(T[i]):
			n = i + 1
	return n

static func contrib_nivel_info(total: float) -> Dictionary:
	var n := nivel_contrib(total)
	var T := CN()
	return {"nivel": n, "max": T.size(), "total": floori(total), "prox": T[n] if n < T.size() else null}

func moedas_de(pid: int) -> int:
	return floori(float(banco.valor("SELECT moedas FROM guilda_contrib WHERE persId = ?", [pid]) if banco.valor("SELECT moedas FROM guilda_contrib WHERE persId = ?", [pid]) != null else 0))

func info(gid: int, pid := 0) -> Variant:
	var g = linha(gid)
	if not g is Dictionary:
		return null
	var t := agora()
	var c = contrib_de(pid, gid, t) if pid else null
	var mx := int(N().max)
	var sem := semana_de(t)
	var dia := dia_de(t)
	var contrib := []
	for x in banco.linhas("SELECT c.persId, c.total, c.semana, c.semanaId, c.hoje, c.dia FROM guilda_contrib c JOIN guilda_membros m ON m.persId = c.persId WHERE m.guildaId = ?", [gid]):
		contrib.append({"persId": int(x.persId), "total": floori(float(x.total)), "semana": floori(float(x.semana)) if x.semanaId != null and int(x.semanaId) == sem else 0, "hoje": floori(float(x.hoje)) if str(x.dia) == dia else 0})
	var E = g.estandarte if g.estandarte is Dictionary and int(g.estandarte.get("ate", 0)) > t else null
	return {"nivel": g.nivel, "max": mx, "xp": floori(g.xp), "xpProx": 0 if g.nivel >= mx else xp_para(g.nivel), "fundos": floori(g.fundos), "renome": floori(g.renome),
		"renomeTemp": floori(float(g.renomeTemp)) if g.get("temporada") == temporada_de(t) else 0, "temporada": temporada_de(t), "maestria": maestria(g), "cor": _cor(g),
		"vagas": _vagas(g), "bauEspacos": _bau(g), "talentos": g.talentos, "pontos": pontos_total(g), "pontosLivres": pontos_total(g) - pontos_usados(g), "estandarte": E,
		"pedidos": pedidos(g), "contrib": contrib, "limiteDia": int(CT().limiteDia),
		"eu": {"total": floori(float(c.total)), "semana": floori(float(c.semana)), "hoje": floori(float(c.hoje)), "moedas": floori(float(c.moedas)), "nivelContrib": contrib_nivel_info(float(c.total)), "petsHoje": pets_hoje(pid)} if c is Dictionary else null}

# ---------------------------------------------------------------- líder sumido: passa para o oficial (ou veterano) que mais contribuiu
func lider_inativo(gid: int) -> bool:
	var g = linha(gid)
	if not g is Dictionary:
		return false
	var dias := float(CT().get("liderInativoDias", 14))
	var ult = banco.valor("SELECT atualizado FROM personagens WHERE id = ?", [int(g.liderId)])
	if s.cx_de(g.liderId) != null or agora() - (int(ult) if ult != null else 0) < dias * 86400000:
		return false
	var novo = banco.linha("""SELECT m.persId FROM guilda_membros m LEFT JOIN guilda_contrib c ON c.persId = m.persId JOIN personagens p ON p.id = m.persId
		WHERE m.guildaId = ? AND m.persId != ? AND m.cargo IN ('oficial','veterano','membro') AND p.atualizado > ? ORDER BY m.cargo = 'oficial' DESC, m.cargo = 'veterano' DESC, COALESCE(c.total, 0) DESC LIMIT 1""",
		[gid, int(g.liderId), agora() - int(dias * 86400000)])
	if not novo is Dictionary:
		return false
	banco.transacao(func():
		banco.executar("UPDATE guilda_membros SET cargo = ? WHERE persId = ?", ["oficial", int(g.liderId)])
		banco.executar("UPDATE guilda_membros SET cargo = ? WHERE persId = ?", ["lider", int(novo.persId)])
		return banco.executar("UPDATE guildas SET liderId = ? WHERE id = ?", [int(novo.persId), gid]))
	banco.registrar("guilda:lider-auto", null, null, "%s: líder %d ficou %d dias fora; agora é %d" % [g.nome, int(g.liderId), int(dias), int(novo.persId)])
	return true

# ---------------------------------------------------------------- pedidos do jogador
func pedidos_rede() -> Dictionary:
	var H := {}
	H["guilda:evo"] = func(cx, _m):
		var m = s.membro_de(cx.pers.id)
		return {"evo": info(int(m.guildaId), int(cx.pers.id)) if m is Dictionary else null, "moedas": moedas_de(int(cx.pers.id))}
	H["guilda:talento"] = func(cx, m):   # o líder põe 1 ponto num talento
		var eu = s.membro_de(cx.pers.id)
		if not eu is Dictionary or not SocialServidor.pode(eu.cargo, "talentos"):
			return SocialServidor._e("Só o líder distribui os talentos.")
		var t := talento(m.get("id"))
		if t.is_empty():
			return SocialServidor._e("Talento desconhecido.")
		var g: Dictionary = linha(int(eu.guildaId))
		if int(g.nivel) < int(t.get("nivel", 1)):
			return SocialServidor._e("%s libera no nível %d da guilda." % [t.nome, int(t.nivel)])
		if pontos_total(g) - pontos_usados(g) < 1:
			return SocialServidor._e("Sem pontos de talento: a guilda ganha 1 por nível.")
		if grau(g, t.id) >= int(t.get("max", 5)):
			return SocialServidor._e("%s já está no máximo." % t.nome)
		g.talentos[t.id] = grau(g, t.id) + 1
		banco.executar("UPDATE guildas SET talentos = ? WHERE id = ?", [JSON.stringify(g.talentos), int(g.id)])
		s._log(cx, "guilda:talento", "%s: %s %d em %s" % [cx.pers.nome, t.nome, g.talentos[t.id], g.nome])
		aplicar_todos(int(g.id))
		s.avisar_guilda(int(g.id))
		return {"ok": true, "evo": info(int(g.id), int(cx.pers.id))}
	H["guilda:talentosTrocar"] = func(cx, _m):   # devolve todos os pontos (custa Fundos)
		var eu = s.membro_de(cx.pers.id)
		if not eu is Dictionary or not SocialServidor.pode(eu.cargo, "talentos"):
			return SocialServidor._e("Só o líder troca os talentos.")
		var g: Dictionary = linha(int(eu.guildaId))
		var custo := float(G().get("trocarTalentosFundos", 1000))
		if g.fundos < custo:
			return SocialServidor._e("Trocar os talentos custa %d Fundos (a guilda tem %d)." % [int(custo), floori(g.fundos)])
		banco.executar("UPDATE guildas SET talentos = ?, fundos = ? WHERE id = ?", ["{}", g.fundos - custo, int(g.id)])
		s._log(cx, "guilda:talentos-trocar", "%s devolveu os talentos de %s (%d Fundos)" % [cx.pers.nome, g.nome, int(custo)])
		aplicar_todos(int(g.id))
		s.avisar_guilda(int(g.id))
		return {"ok": true, "evo": info(int(g.id), int(cx.pers.id))}
	H["guilda:doar"] = func(cx, m):   # ouro para o Tesouro: Fundos (+Tesoureiro) e pontos sem limite
		var eu = s.membro_de(cx.pers.id)
		if not eu is Dictionary:
			return SocialServidor._e("Você não está numa guilda.")
		var b = m.get("bronze")
		var v := floori(float(b)) if (b is int or b is float) else 0
		if v < 1:
			return SocialServidor._e("Quanto de ouro?")
		if int(cx.ch.get("currency", {}).get("bronze", 0)) < v:
			return SocialServidor._e("Você não tem esse ouro.")
		var pid := int(cx.pers.id)
		var erro := s.em_transacao([pid], func(): return s.mexer(pid, func(ch):
			var bz := int(ch.get("currency", {}).get("bronze", 0))
			if bz < v:
				return "Você não tem esse ouro."
			ch.currency.bronze = bz - v
			return ""))
		if erro != "":
			return SocialServidor._e(erro)
		var g: Dictionary = linha(int(eu.guildaId))
		var f := roundf(v * (1 + ef_guilda(g, "fundos")))
		var pts := v / float(CT().get("ouroPorPonto", 2))
		contribuir(pid, pts, false, f)
		s._log(cx, "guilda:doar", "%s doou %d de ouro para %s (+%d Fundos)" % [cx.pers.nome, v, g.nome, int(f)])
		s.avisar_guilda(int(g.id))
		return {"ok": true, "fundos": f, "pontos": pts, "evo": info(int(g.id), pid)}
	H["guilda:pedido"] = func(cx, m):   # entregar material de um Pedido da Semana
		var eu = s.membro_de(cx.pers.id)
		if not eu is Dictionary or not SocialServidor.pode(eu.cargo, "pedidos"):
			return SocialServidor._e("Você não está numa guilda.")
		var g: Dictionary = linha(int(eu.guildaId))
		var P := pedidos(g)
		var i := int(m.get("i", -1)) if (m.get("i") is int or m.get("i") is float) else -1
		if i < 0 or i >= P.lista.size():
			return SocialServidor._e("Pedido não encontrado.")
		var p: Dictionary = P.lista[i]
		var falta := int(p.qtd) - int(p.feito)
		if falta <= 0:
			return SocialServidor._e("Esse pedido já foi completado.")
		var tem := Regras.contar(cx.ch.get("inventory", []), p.item)
		var pedido_q := floori(float(m.qtd)) if (m.get("qtd") is int or m.get("qtd") is float) and float(m.qtd) >= 1 else tem
		var q := mini(falta, mini(tem, maxi(1, pedido_q)))
		if q < 1:
			return SocialServidor._e("Você não tem %s." % s.nome_item(p.item))
		var pid := int(cx.pers.id)
		var erro := s.em_transacao([pid], func(): return s.mexer(pid, func(ch): return "" if Regras.tirar(ch.inventory, p.item, q) else "A mochila mudou: tente de novo."))
		if erro != "":
			return SocialServidor._e(erro)
		p.feito = int(p.feito) + q
		banco.executar("UPDATE guildas SET pedidos = ? WHERE id = ?", [JSON.stringify(P), int(g.id)])
		var pts := q * float(p.get("pontos", 1))
		var f := roundf(pts * float(G().get("pedidos", {}).get("fundosPorPonto", 1)) * (1 + ef_guilda(g, "fundos")))
		contribuir(pid, pts, false, f)
		s._log(cx, "guilda:pedido", "%s entregou %d× %s para %s" % [cx.pers.nome, q, p.item, g.nome])
		s.avisar_guilda(int(g.id))
		return {"ok": true, "qtd": q, "pontos": pts, "fundos": f, "evo": info(int(g.id), pid)}
	H["guilda:estandarte"] = func(cx, m):   # gasta Fundos: bônus de 1 h para todos da guilda
		var eu = s.membro_de(cx.pers.id)
		if not eu is Dictionary or not SocialServidor.pode(eu.cargo, "estandarte"):
			return SocialServidor._e("Só o líder e os oficiais erguem estandartes.")
		var e := {}
		for x in G().get("estandartes", []):
			if x.id == m.get("id"):
				e = x
		if e.is_empty():
			return SocialServidor._e("Estandarte desconhecido.")
		var g: Dictionary = linha(int(eu.guildaId))
		var t := agora()
		if g.estandarte is Dictionary and int(g.estandarte.get("ate", 0)) > t:
			return SocialServidor._e("Já tem um estandarte erguido (mais %d min)." % ceili((int(g.estandarte.ate) - t) / 60000.0))
		if g.fundos < float(e.fundos):
			return SocialServidor._e("%s custa %d Fundos (a guilda tem %d)." % [e.nome, int(e.fundos), floori(g.fundos)])
		banco.executar("UPDATE guildas SET fundos = ?, estandarte = ? WHERE id = ?", [g.fundos - float(e.fundos), JSON.stringify({"id": e.id, "ate": t + int(e.get("min", 60)) * 60000, "por": cx.pers.nome}), int(g.id)])
		s._log(cx, "guilda:estandarte", "%s ergueu %s em %s" % [cx.pers.nome, e.nome, g.nome])
		aplicar_todos(int(g.id))
		for c in s.on():
			var x = s.membro_de(c.pers.id)
			if x is Dictionary and int(x.guildaId) == int(g.id):
				s.aviso(c, "⚑ %s ergueu o %s: %s." % [cx.pers.nome, e.nome, e.get("desc", "")])
		s.avisar_guilda(int(g.id))
		return {"ok": true, "evo": info(int(g.id), int(cx.pers.id))}
	H["guilda:lojaComprar"] = func(cx, m):   # Loja da Guilda: Moedas da Guilda do jogador
		var eu = s.membro_de(cx.pers.id)
		if not eu is Dictionary:
			return SocialServidor._e("Só quem está numa guilda compra na Loja da Guilda.")
		var o := {}
		for x in G().get("loja", {}).get("itens", []):
			if x.item == m.get("item"):
				o = x
		if o.is_empty():
			return SocialServidor._e("Esse item não está na Loja da Guilda.")
		var g: Dictionary = linha(int(eu.guildaId))
		if int(g.nivel) < int(o.get("nivel", 1)):
			return SocialServidor._e("Libera no nível %d da guilda." % int(o.nivel))
		var pet := pet_de(o.item)
		var t := agora()
		var dia := dia_de(t)
		var pid := int(cx.pers.id)
		var q := clampi(floori(float(m.qtd)) if (m.get("qtd") is int or m.get("qtd") is float) else 1, 1, 99)
		if not pet.is_empty():   # pet: nível de contribuição do jogador, no máximo petsPorDia por dia, não compra o que já tem
			q = 1
			var nv := nivel_contrib(float(contrib_de(pid, int(eu.guildaId), t).total))
			if nv < int(o.get("contribNivel", 1)):
				return SocialServidor._e("%s pede o nível de contribuição %d (você está no %d). Contribua com a guilda para subir." % [pet.get("nome", o.item), int(o.contribNivel), nv])
			var lim := int(G().get("petsPorDia", 1))
			if pets_hoje(pid) >= lim:
				return SocialServidor._e("Você já comprou %d pet hoje. Volte amanhã." % lim)
			for k in ["inventory", "bankItems", "houseChest"]:
				if cx.ch.get(k) is Array and Regras.contar(cx.ch[k], o.item) > 0:
					return SocialServidor._e("Você já tem %s." % pet.get("nome", o.item))
		var custo := int(o.moedas) * q
		var tem := moedas_de(pid)
		var MN := str(G().get("moedaNome", "Moedas da Guilda"))
		if tem < custo:
			return SocialServidor._e("Custa %d %s (você tem %d)." % [custo, MN, tem])
		if not Regras.cabe(Dados.tabelas, cx.ch.get("inventory", []), o.item, q):
			return SocialServidor._e("Mochila sem espaço.")
		var eh_pet := not pet.is_empty()
		var erro := s.em_transacao([pid], func():
			if not banco.executar("UPDATE guilda_contrib SET moedas = moedas - ? WHERE persId = ?", [custo, pid]):
				return "Erro no servidor."
			return s.mexer(pid, func(ch):
				if Regras.por(Dados.tabelas, ch.inventory, o.item, q) != q:
					return "Mochila sem espaço."
				if eh_pet:
					var pc = ch.get("petCompras")
					ch.petCompras = {"dia": dia, "n": (int(pc.get("n", 0)) if pc is Dictionary and pc.get("dia") == dia else 0) + 1}
				return ""))
		if erro != "":
			return SocialServidor._e(erro)
		s._log(cx, "guilda:loja", "%s comprou %d× %s por %d %s" % [cx.pers.nome, q, o.item, custo, MN])
		return {"ok": true, "item": o.item, "qtd": q, "moedas": moedas_de(pid)}
	H["guilda:ranking"] = func(_cx, _m):   # guildas da temporada (Renome do mês) e por nível
		var temp := temporada_de(agora())
		var L := []
		for g in banco.linhas("SELECT id, nome, tag, nivel, xp, renome, renomeTemp, temporada, (SELECT COUNT(*) FROM guilda_membros m WHERE m.guildaId = g.id) membros FROM guildas g"):
			L.append({"nome": g.nome, "tag": g.tag, "nivel": int(g.nivel) if g.nivel else 1, "membros": int(g.membros), "renome": floori(float(g.renomeTemp)) if g.temporada == temp else 0, "cor": _cor({"nivel": int(g.nivel) if g.nivel else 1})})
		L.sort_custom(func(a, b): return a.renome > b.renome or (a.renome == b.renome and a.nivel > b.nivel))
		return {"temporada": temp, "guildas": L.slice(0, 50)}
	return H
