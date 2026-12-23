extends Node
class_name PvpServidor
# PvP, PK, DENÚNCIA, JULGAMENTO E PRISÃO — portado de server/src/pvp.js do HTML (regras do dono: docs/SISTEMAS_JULGAMENTO_BARCOS_FAZENDAS.md).
#   • Botão PK (pvp:estado): ligado = pode atacar e ser atacado; a COR do nome vai para os outros (rosa = flag por flagSegundos depois do
#     último golpe; vermelho = tem pecado). Com o nome rosa não desliga.
#   • ZONAS: verde (cidades/vilas e regiões verdes: ninguém ataca jogador), amarela (PvP com PK, sangue e julgamento), vermelha (PvP livre;
#     masmorras). GUERRA DAS FACÇÕES: Aerith × Karun sempre podem se atacar, sem PK e sem crime.
#   • GOLPE EM JOGADOR: MELHORIA sobre o HTML — o servidor calcula o golpe (o mesmo ataque básico do combate, com a Bravura) e a defesa do
#     alvo (no HTML o aparelho mandava o valor do golpe). O alvo leva o dano na vida do servidor.
#   • MORTE por jogador: o próprio servidor sabe quem deu o último golpe (no HTML o aparelho dizia "jogador:morri" com o assassino): matou
#     quem estava rosa/vermelho ou em zona vermelha = PvP sem punição; matou quem não revidou = PK: contagem +1 e pecado += contagem × XP de
#     um monstro comum do nível; nasce a POÇA DE SANGUE onde o outro morreu. O pecado sai com o XP dos monstros.
#   • DENÚNCIA na poça (1 por jogador por poça); denunciasParaMarcar → MARCADO; na próxima morte vai a JULGAMENTO: fila de jurados, convoca
#     jurados + 1 juiz sorteado, sala com o chat do júri (servidor/social_servidor.gd), conversa, votação, suborno, decisão e pena → PRISÃO
#     (jailedUntil/jailCity: preso não ataca, não troca, só fala no júri). Recompensa para jurados e juiz. Estatísticas dos juízes.
# Tudo configurável em dados/servidor.json → pvp e game.json → pvp.

var banco: Banco
var mundo: MundoServidor
var social: SocialServidor
var vida: Vida
var mapa: Mapa
var vivo: Vivo
var pocas := {}
var _seq_poca := 0
var julgs := {}
var _seq_j := 0
var _t := 0.0
var _t_preso := 0.0
var eventos = null                # EventosServidor: dentro do evento o PvP é só entre adversários, sem PK
var liberar_salto := Callable()   # (cx): o servidor autoriza o teleporte (soltar da prisão)
const CELA := "int:cela"

func _init(b: Banco, mu: MundoServidor, so: SocialServidor, vi: Vida, ma: Mapa, vv: Vivo) -> void:
	banco = b
	mundo = mu
	social = so
	vida = vi
	mapa = ma
	vivo = vv

static func P() -> Dictionary:
	var base := {"distanciaPx": 192, "lembraGolpeSeg": 20, "pocaMin": 30, "pocaDistanciaPx": 96, "denunciasParaMarcar": 10, "mapas": ["mundo"], "zonaMasmorra": "vermelha", "zonaMar": "amarela", "cidadeSeguraTiles": 7.5,
		"juri": {"jurados": 10, "aceitarSeg": 60, "conversaSeg": 240, "votoSeg": 60, "ofertaSeg": 30, "subornoSeg": 60, "decidirSeg": 60, "penasMin": [30, 60, 120], "semJuriPenaMin": 30, "recompensaJurado": 1000, "recompensaJuiz": 2000}}
	var d: Dictionary = Dados.obter("servidor").get("pvp", {})
	var juri: Dictionary = base.juri
	juri.merge(d.get("juri", {}), true)
	base.merge(d, true)
	var t = JSON.parse_string(OS.get_environment("ELY_PVP_TESTE")) if OS.get_environment("ELY_PVP_TESTE") != "" else null   # só os testes automáticos (pvpTeste do HTML)
	if t is Dictionary:
		juri.merge(t.get("juri", {}), true)
		base.merge(t, true)
	base.juri = juri
	return base

static func G() -> Dictionary:
	return Dados.obter("game").get("pvp", {})

static func agora() -> int:
	return SocialServidor.agora()

func online() -> Array:
	return social.on()

func por_jid(jid) -> Variant:
	for c in online():
		if c.get("jid") == str(jid):
			return c
	return null

static func pk(ch: Dictionary) -> Dictionary:
	if not ch.get("pkSrv") is Dictionary:
		ch.pkSrv = {"mortes": 0, "pecado": 0, "pvp": 0, "denuncias": 0, "marcado": false}
	return ch.pkSrv

func vv(cx: Dictionary) -> Dictionary:
	if not cx.get("pvp") is Dictionary:
		cx.pvp = {"on": false, "flagAte": 0, "golpes": {}}
	return cx.pvp

static func preso(ch) -> bool:
	return ch is Dictionary and float(ch.get("jailedUntil", 0) if ch.get("jailedUntil") != null else 0) > agora()

# ---------------------------------------------------------------- zonas
func zona_de(cx) -> String:
	var p = cx.get("pos") if cx is Dictionary else null
	if not p is Dictionary:
		return "verde"
	if p.get("barco") or p.get("bordo"):
		return str(P().zonaMar)
	if str(p.mapa).begins_with("masm:"):
		return str(P().zonaMasmorra)
	if p.mapa != "mundo":
		return "verde"
	var tx := float(p.x) / 32
	var ty := float(p.y) / 32
	for t in Dados.obter("world").get("net", {}).get("towns", {}).values():
		if Vector2(float(t[0]) - tx, float(t[1]) - ty).length() < float(P().cidadeSeguraTiles):
			return "verde"
	var rid := mapa.regiao(float(p.x), float(p.y)) if mapa else ""
	for r in Dados.obter("regions").get("regions", []):
		if r.get("id") == rid and r.get("zone"):
			return str(r.zone)
	return "amarela"

static func pvp_mapa(m) -> bool:
	return str(m) in P().mapas or str(m).begins_with("masm:")

static func inimigos(a, b) -> bool:   # guerra das facções (game.json → faccoes.guerra)
	var F: Dictionary = Dados.obter("game").get("faccoes", {})
	if not a is Dictionary or not b is Dictionary:
		return false
	var fa = a.pers.get("faccao")
	var fb = b.pers.get("faccao")
	return Combate._b(F.get("ativo")) and F.get("guerra") != false and fa and fb and fa != fb

func cor(cx: Dictionary) -> String:
	return "pk" if float(pk(cx.ch).get("pecado", 0)) > 0 else ("flag" if int(vv(cx).flagAte) > agora() else "")

static func xp_ref(lv: int) -> int:   # XP de um monstro comum do nível (o mais perto que existir)
	var best := 0
	var d := 1e9
	for r in Dados.obter("regions").get("regions", []):
		for m in r.get("monsters", []):
			if m.get("category") and m.category != "comum":
				continue
			var k := absf(float(m.level) - lv)
			if k < d or (k == d and int(m.xp) < best):
				d = k
				best = int(m.xp)
	return best if best else 100

func mostrar(cx: Dictionary) -> void:   # muda a cor do nome para quem vê
	var c := cor(cx)
	if cx.get("cor", "") != c:
		cx.cor = c
		mundo.anunciar(cx)

func enviar_pk(cx: Dictionary, extra := {}) -> void:
	var m := {"pk": pk(cx.ch).duplicate(), "on": vv(cx).on, "flagAte": vv(cx).flagAte, "cor": cor(cx)}
	m.merge(extra)
	Rede.avisar(cx.id, "pvp:pk", m)

# o personagem muda (online na memória e gravado; offline no banco)
func mexer(pid, f: Callable) -> void:
	social.em_transacao([pid], func(): return social.mexer(pid, func(ch):
		f.call(ch)
		return ""))

# ---------------------------------------------------------------- poças de sangue (memória)
static func poca_pub(p: Dictionary) -> Dictionary:
	return {"id": p.id, "x": roundi(p.x), "y": roundi(p.y), "nome": p.nome, "ate": p.ate, "n": p.den.size(), "tipo": p.get("tipo", "sangue")}

func pocas_do(m: String, quem = null) -> Array:   # quem: cada um recebe a lista marcando as mortes dele (meu — dono 30/10, 8.423: quem matou não vê o "!")
	var out := []
	for p in pocas.values():
		if p.mapa == m and int(p.ate) > agora():
			var pp := poca_pub(p)
			if quem != null and int(p.assassino) == int(quem):
				pp.meu = true
			out.append(pp)
	return out

func avisar_pocas(m: String) -> void:
	for o in online():
		if o.get("pos") is Dictionary and o.pos.mapa == m:
			Rede.avisar(o.id, "pvp:pocas", {"l": pocas_do(m, o.pers.id)})

# ---------------------------------------------------------------- PvP
# as regras de quem pode atacar quem; "" = pode
func pode_atacar(cx: Dictionary, alvo, dist_max := -1.0, mar := false) -> String:   # mar: canhão contra navio (o alvo não precisa estar com o PK ligado)
	if dist_max < 0:
		dist_max = float(P().distanciaPx)
	if not alvo is Dictionary or alvo.id == cx.id:
		return "Jogador não encontrado."
	var ev = eventos.permite(cx, alvo) if eventos != null else null
	if ev is bool and ev == false:
		return "No evento você só ataca o seu adversário."
	var longe: bool = not cx.get("pos") is Dictionary or not alvo.get("pos") is Dictionary or cx.pos.mapa != alvo.pos.mapa or Vector2(float(cx.pos.x) - float(alvo.pos.x), float(cx.pos.y) - float(alvo.pos.y)).length() > dist_max
	if ev is bool and ev == true:
		return "Longe demais." if longe else ""
	if inimigos(cx, alvo):   # guerra das facções: o outro lado sempre pode ser atacado (em qualquer lugar)
		if preso(cx.ch):
			return "Preso não ataca."
		if longe:
			return "Longe demais."
		return "Esse jogador está preso." if preso(alvo.ch) else ""
	if not vv(cx).on:
		return "Ative o PK (botão PK) para atacar jogadores."
	if preso(cx.ch):
		return "Preso não ataca."
	if not cx.get("pos") is Dictionary or not alvo.get("pos") is Dictionary or cx.pos.mapa != alvo.pos.mapa or not pvp_mapa(cx.pos.mapa):
		return "Aqui não há PvP."
	if longe:
		return "Longe demais."
	if zona_de(cx) == "verde" or zona_de(alvo) == "verde":
		return "Zona verde: aqui ninguém ataca jogador."
	if not mar and not vv(alvo).on and not float(pk(alvo.ch).get("pecado", 0)) > 0:
		return "%s está com o PK desligado." % alvo.pers.nome
	if preso(alvo.ch):
		return "Esse jogador está preso."
	return ""

# quem bateu fica rosa (menos batendo em PK vermelho) e o alvo lembra quem bateu (para a regra do PK na morte)
func marcar_golpe(cx: Dictionary, alvo: Dictionary) -> void:
	vv(alvo).golpes[int(cx.pers.id)] = agora()
	if eventos != null and eventos.permite(cx, alvo) is bool and eventos.permite(cx, alvo):   # evento: sem flag
		return
	if inimigos(cx, alvo):
		return
	if cor(alvo) != "pk":
		vv(cx).flagAte = agora() + int(G().get("flagSegundos", 30)) * 1000
	mostrar(cx)

# o canhão de outro jogador afundou o navio (servidor/naval_servidor.gd): o PK e a denúncia caem sobre o DONO do navio que atirou
func navio_afundado(dono: Dictionary, por: Dictionary) -> Dictionary:
	if dono == por or not vv(dono).golpes.has(int(por.pers.id)):
		return {}
	if agora() - int(vv(dono).golpes[int(por.pers.id)]) > int(P().lembraGolpeSeg) * 1000:
		return {}
	var r := julgar(por, dono, cor(dono), "destrocos")
	vv(dono).golpes.erase(int(por.pers.id))
	return r

# golpe em jogador decidido no servidor (ataque básico): raw = o golpe do atacante; a Bravura (arma PvP) e a defesa, esquiva e Resiliência
# do alvo entram AQUI (no HTML o aparelho mandava o valor). calcular() na hora do ataque; aplicar() quando o golpe chega.
func calcular(cx: Dictionary, alvo: Dictionary, raw: float, magico: bool) -> Dictionary:
	var dd := Dados.tabelas
	var brav := minf(0.6, float(Combate.status(dd, cx.ch).get("bravura", 0)))
	var srv := Combate.dano_recebido(dd, alvo.ch, raw * (1 + brav) * fator_pvp(cx.ch), {"magico": magico, "nivel": int(cx.ch.get("level", 1)), "jogador": true})
	var pct := float(BAL().get("golpeMaxPctVida", 0))
	if not Combate._b(srv.get("esquivou")) and pct > 0:   # nenhum golpe sozinho tira mais que isso da vida (sem morte de um golpe só)
		var mx := float(Combate.status(dd, alvo.ch).get("maxHp", 0))
		if mx > 0:
			srv.dano = mini(int(srv.get("dano", 0)), maxi(1, roundi(mx * pct)))
	return srv

# BALANÇO DO PvP (dono 29–30/10, 8.424): golpe em jogador = fração do golpe em monstro pelo nível de quem bate (game.json → pvp.balanco.danoPorNivel,
# reta entre os pontos) × o papel da classe (danoPorClasse: cura e tanque dão menos). Não muda nada contra monstros.
static func BAL() -> Dictionary:
	var b = Dados.obter("game").get("pvp", {}).get("balanco")
	return b if b is Dictionary else {}

static func fator_pvp(ch: Dictionary) -> float:
	var lv := float(ch.get("level", 1))
	var T: Array = BAL().get("danoPorNivel", []).filter(func(p): return p is Array and p.size() >= 2)
	T.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var f := 1.0
	if T.size():
		f = float(T[-1][1])
		if lv <= float(T[0][0]):
			f = float(T[0][1])
		else:
			for k in range(1, T.size()):
				if lv <= float(T[k][0]):
					var a := float(T[k - 1][0])
					var fa := float(T[k - 1][1])
					f = fa + (float(T[k][1]) - fa) * (lv - a) / (float(T[k][0]) - a)
					break
	return f * float(BAL().get("danoPorClasse", {}).get(ch.get("classId"), 1))

func aplicar(cx: Dictionary, alvo: Dictionary, srv: Dictionary, magico: bool) -> void:
	if not mundo.conexoes.has(alvo.id) or vida.morto(alvo) or vida.morto(cx):
		return
	marcar_golpe(cx, alvo)
	vida.marcar_pvp(cx)   # os dois em luta de PvP: cura reduzida (vida.gd → cura_pvp)
	vida.marcar_pvp(alvo)
	var gid = vida.golpe(alvo, srv, "p%d" % int(cx.pers.id)) if not srv.get("esquivou") else null   # a vida do alvo sai no servidor (fonte = quem bateu)
	Rede.avisar(alvo.id, "jog:golpe", {"de": cx.jid, "nome": cx.pers.nome, "dano": int(srv.get("dano", 0)), "esquivou": Combate._b(srv.get("esquivou")), "bloqueou": Combate._b(srv.get("bloqueou")), "golpeId": gid, "pvp": true, "magico": magico})

func julgar(por: Dictionary, cx: Dictionary, cor_morto: String, tipo: String) -> Dictionary:
	var res := {}
	if inimigos(por, cx):   # guerra das facções: matar o outro lado não é crime
		mexer(por.pers.id, func(c):
			var k := pk(c)
			k.pvp = int(k.get("pvp", 0)) + 1
			k.faccao = int(k.get("faccao", 0)) + 1)
		enviar_pk(por, {"matou": {"nome": cx.pers.nome, "pk": false, "faccao": true}})
		res = {"pvp": true, "faccao": true}
		banco.registrar("pvp:faccao", por.conta.id, null, "%s (%s) matou %s (%s)" % [por.pers.nome, por.pers.get("faccao"), cx.pers.nome, cx.pers.get("faccao")])
	elif cor_morto in ["flag", "pk"] or zona_de(cx) == "vermelha":   # revidou, era PK ou zona vermelha: PvP sem punição
		mexer(por.pers.id, func(c): pk(c).pvp = int(pk(c).get("pvp", 0)) + 1)
		enviar_pk(por, {"matou": {"nome": cx.pers.nome, "pk": false}})
		res = {"pvp": true}
	else:
		var add := [0]
		mexer(por.pers.id, func(c):
			var k := pk(c)
			k.mortes = int(k.get("mortes", 0)) + 1
			add[0] = int(k.mortes) * xp_ref(int(c.get("level", 1)))
			k.pecado = int(k.get("pecado", 0)) + add[0])
		_seq_poca += 1
		var p := {"id": _seq_poca, "mapa": str(cx.pos.mapa) if cx.get("pos") is Dictionary else "mundo", "x": float(cx.pos.x) if cx.get("pos") is Dictionary else 0.0, "y": float(cx.pos.y) if cx.get("pos") is Dictionary else 0.0,
			"tipo": tipo, "assassino": int(por.pers.id), "nome": por.pers.nome, "ate": agora() + int(P().pocaMin) * 60000, "den": {}}
		pocas[p.id] = p
		avisar_pocas(p.mapa)
		mostrar(por)
		enviar_pk(por, {"matou": {"nome": cx.pers.nome, "pk": true, "add": add[0]}})
		res = {"pk": true}
		banco.registrar("pvp:pk", por.conta.id, null, "%s matou %s (PK nº %d, pecado +%d)" % [por.pers.nome, cx.pers.nome, int(pk(por.ch).mortes), add[0]])
	return res

# o jogador morreu (o servidor sabe a fonte): PvP/PK se foi um jogador há pouco; se estava marcado, vai a julgamento
func morreu(cx: Dictionary, fonte: String) -> Dictionary:
	if cx.get("ch") == null or cx.get("pers") == null:
		return {}
	if eventos != null:   # caiu no evento: sem PK, poça nem julgamento
		var ev: Dictionary = eventos.morreu(cx, fonte)
		if not ev.is_empty():
			return ev
	var V := vv(cx)
	var cor_morto := cor(cx)
	var res := {}
	var por = por_jid(fonte) if fonte.begins_with("p") and fonte.substr(1).is_valid_int() else null
	if por != null and por.id != cx.id and agora() - int(V.golpes.get(int(por.pers.id), 0)) <= int(P().lembraGolpeSeg) * 1000:
		res = julgar(por, cx, cor_morto, "sangue")
		V.golpes.erase(int(por.pers.id))
	V.flagAte = 0
	mostrar(cx)
	if Combate._b(pk(cx.ch).get("marcado")) and julgamento_de(int(cx.pers.id)) == null:
		iniciar_julgamento(cx, cidade_perto(cx))
		res.julgamento = true
	return res

func cidade_perto(cx: Dictionary) -> Variant:
	var p = cx.get("ultMundo", cx.get("pos"))
	if not p is Dictionary:
		return null
	var best = null
	var bd := 1e18
	for k in Dados.obter("world").get("net", {}).get("towns", {}):
		var t: Array = Dados.obter("world").net.towns[k]
		var d := Vector2(float(t[0]) * 32 - float(p.x), float(t[1]) * 32 - float(p.y)).length()
		if d < bd:
			bd = d
			best = k
	return best

func denunciar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var p = pocas.get(int(m.get("poca", 0)) if (m.get("poca") is int or m.get("poca") is float) else 0)
	if not p is Dictionary or int(p.ate) <= agora():
		return {"erro": "Essa poça já secou."}
	if not cx.get("pos") is Dictionary or cx.pos.mapa != p.mapa or Vector2(float(cx.pos.x) - p.x, float(cx.pos.y) - p.y).length() > float(P().pocaDistanciaPx):
		return {"erro": "Chegue perto da poça para denunciar."}
	if int(p.assassino) == int(cx.pers.id):
		return {"erro": "Você não pode denunciar a si mesmo."}
	if p.den.has(int(cx.pers.id)):
		return {"erro": "Você já denunciou esta morte."}
	p.den[int(cx.pers.id)] = true
	var r := [false, 0]
	mexer(p.assassino, func(c):
		var k := pk(c)
		k.denuncias = int(k.get("denuncias", 0)) + 1
		r[1] = k.denuncias
		if not Combate._b(k.get("marcado")) and int(k.denuncias) >= int(P().denunciasParaMarcar):
			k.marcado = true
			r[0] = true)
	banco.registrar("pvp:denuncia", cx.conta.id, null, "%s denunciou %s (%d)%s" % [cx.pers.nome, p.nome, r[1], " — MARCADO para julgamento" if r[0] else ""])
	avisar_pocas(p.mapa)
	var ass = social.cx_de(p.assassino)
	if ass != null:
		enviar_pk(ass, {"aviso": "Você foi MARCADO para julgamento: na próxima morte vai direto para o júri."} if r[0] else {})
	return {"ok": true, "denuncias": r[1], "marcado": r[0]}

func redencao(cx: Dictionary, m: Dictionary) -> Dictionary:   # Pergaminho de Redenção: −pergaminhoReduz na contagem de PK
	var id := str(m.get("id", ""))
	if Dados.tabelas.items.items.get(id, {}).get("use") != "redencao":
		return {"erro": "Isso não é Pergaminho de Redenção."}
	if int(pk(cx.ch).get("mortes", 0)) <= 0:
		return {"erro": "Sua contagem de PK já está zerada."}
	var pid := int(cx.pers.id)
	var erro := social.em_transacao([pid], func(): return social.mexer(pid, func(c):
		if not Regras.tirar(c.inventory, id, 1):
			return "A mochila mudou: tente de novo."
		var k := pk(c)
		k.mortes = maxi(0, int(k.mortes) - int(G().get("pergaminhoReduz", 10)))
		return ""))
	if erro != "":
		return {"erro": erro}
	enviar_pk(cx)
	return {"ok": true, "pk": pk(cx.ch).duplicate()}

func estado(cx: Dictionary, m: Dictionary) -> Dictionary:
	var V := vv(cx)
	if preso(cx.ch):
		return {"erro": "Preso não ativa o PK."}
	if not Combate._b(m.get("on")) and int(V.flagAte) > agora():
		return {"erro": "Com o nome rosa não dá para desativar o PK: espere %d s." % ceili((int(V.flagAte) - agora()) / 1000.0)}
	V.on = Combate._b(m.get("on"))
	mostrar(cx)
	return {"ok": true, "on": V.on, "cor": cor(cx), "pk": pk(cx.ch).duplicate(), "zona": zona_de(cx)}

# ---------------------------------------------------------------- JULGAMENTO
func julgamento_de(pid: int) -> Variant:
	for J in julgs.values():
		if J.reu == pid or J.membros.has(pid):
			return J
	return null

func fila_lista() -> Array:
	return banco.linhas("SELECT f.persId, p.nome FROM juri_fila f JOIN personagens p ON p.id = f.persId ORDER BY f.desde, f.persId")

func sair_fila(pid: int) -> void:
	banco.executar("DELETE FROM juri_fila WHERE persId = ?", [pid])

func membros_de(J: Dictionary) -> Array:
	var out := []
	for id in J.membros:
		out.append({"persId": id, "nome": J.membros[id].nome, "papel": J.membros[id].papel})
	return out

func pub(J: Dictionary) -> Dictionary:
	var sub = null
	if J.get("suborno") is Dictionary:
		sub = {"bronze": J.suborno.bronze, "itens": J.suborno.itens.map(func(i): return {"id": i.id, "q": i.q, "rarity": i.meta.get("rarity") if i.meta is Dictionary else null}), "aceito": J.suborno.get("aceito")}
	return {"id": J.id, "fase": J.fase, "fim": J.fim, "reu": J.reuNome, "juiz": J.get("juizNome"), "membros": membros_de(J),
		"votos": {"n": J.votos.size()} if J.fase in ["conversa", "voto"] else J.get("placar"), "culpado": J.get("culpado"), "pena": J.get("pena"), "empate": J.get("empate"),
		"suborno": sub, "log": J.log.slice(-30)}

func avisar(J: Dictionary, extra := {}) -> void:
	var ids: Array = [J.reu] + J.membros.keys()
	for id in ids:
		var c = social.cx_de(id)
		if c != null:
			var msg := {"j": pub(J), "papel": "reu" if id == J.reu else J.membros[id].papel}
			msg.merge(extra)
			Rede.avisar(c.id, "juri:estado", msg)

func sis(J: Dictionary, txt: String) -> void:
	J.log.append({"tag": "sis", "txt": txt})

func fase(J: Dictionary, f: String, seg: float) -> void:
	J.fase = f
	J.fim = agora() + int(seg * 1000)
	avisar(J)

# ---------------------------------------------------------------- PRISÃO: preso fica na cela (a posição fora dela não vale); a pena acaba
# pelo relógio real (corre offline) e o servidor solta na cidade do julgamento
func fora_da_cela(cx: Dictionary, m: String) -> bool:
	if cx.get("ch") == null or not preso(cx.ch) or m.begins_with(CELA):
		return false
	if Time.get_ticks_msec() - int(cx.get("presoAviso", 0)) > 2000:   # manda de volta para a cela
		cx.presoAviso = Time.get_ticks_msec()
		Rede.avisar(cx.id, "pvp:preso", {"ate": int(cx.ch.jailedUntil), "cidade": cx.ch.get("jailCity")})
	return true

func _soltar(cx: Dictionary) -> void:
	var t = Dados.obter("world").get("net", {}).get("towns", {}).get(str(cx.ch.get("jailCity", "")))
	if not t is Array:
		t = Vivo.nascer(cx.pers.get("faccao")) / 32.0
		t = [t.x, t.y - 4]
	var x := float(t[0]) * 32
	var y := (float(t[1]) + 4) * 32
	mexer(cx.pers.id, func(c): c.jailedUntil = 0)
	if liberar_salto.is_valid():
		liberar_salto.call(cx)
	cx.ultMundo = {"x": x, "y": y}
	cx.pos = {"mapa": "mundo", "x": x, "y": y, "dir": "down", "anim": "idle"}
	if cx.has("mov"):
		cx.mov.ult = {"mapa": "mundo", "x": x, "y": y, "t": Time.get_ticks_msec()}
	Rede.avisar(cx.id, "pvp:solto", {"x": x, "y": y, "cidade": cx.ch.get("jailCity")})
	banco.registrar("pvp:solto", cx.conta.id, null, "%s cumpriu a pena" % cx.pers.nome)

func _process(d: float) -> void:   # o tempo de cada fase (e as poças que secaram)
	_t_preso += d
	if _t_preso >= 1.0:
		_t_preso = 0.0
		for cx in online():
			var ja = cx.ch.get("jailedUntil")
			if ja != null and int(ja) > 0 and int(ja) <= agora():
				_soltar(cx)
	_t += d
	if _t < 0.25:
		return
	_t = 0.0
	var t := agora()
	for J in julgs.values().duplicate():
		if J.fase != "fim" and int(J.fim) <= t:
			passo(J)
	for id in pocas.keys():
		if int(pocas[id].ate) <= t:
			pocas.erase(id)

func iniciar_julgamento(reu: Dictionary, cidade) -> Dictionary:
	_seq_j += 1
	var J := {"id": _seq_j, "reu": int(reu.pers.id), "reuNome": reu.pers.nome, "cidade": cidade if cidade else reu.ch.get("jailCity"), "membros": {}, "convites": {}, "recusados": {}, "votos": {}, "log": [], "fase": "convocando", "fim": 0}
	julgs[J.id] = J
	sis(J, "%s foi levado a julgamento. Convocando o júri…" % J.reuNome)
	Rede.avisar(reu.id, "juri:reu", {"id": J.id})
	convocar(J)
	fase(J, "convocando", float(P().juri.aceitarSeg))
	banco.registrar("juri:inicio", reu.conta.id, null, "julgamento %d: réu %s" % [J.id, J.reuNome])
	return J

func convocar(J: Dictionary) -> void:   # chama da fila (ordem de cadastro) quem estiver online, até completar jurados + 1 juiz
	var precisa: int = int(P().juri.jurados) + 1 - J.membros.size() - J.convites.size()
	if precisa <= 0:
		return
	var ocupados := {}
	for x in julgs.values():
		ocupados[x.reu] = true
		for k in x.membros:
			ocupados[k] = true
		for k in x.convites:
			ocupados[k] = true
	var n := 0
	for f in fila_lista():
		if n >= precisa:
			break
		var pid := int(f.persId)
		var c = social.cx_de(pid)
		if c == null or ocupados.has(pid) or J.recusados.has(pid) or preso(c.ch):
			continue
		J.convites[pid] = agora() + int(P().juri.aceitarSeg) * 1000
		n += 1
		Rede.avisar(c.id, "juri:convite", {"id": J.id, "reu": J.reuNome, "seg": int(P().juri.aceitarSeg)})

func responder(cx: Dictionary, m: Dictionary) -> Dictionary:
	var J = julgs.get(int(m.get("id", 0)) if (m.get("id") is int or m.get("id") is float) else 0)
	var pid := int(cx.pers.id)
	if not J is Dictionary or not J.convites.has(pid):
		return {"erro": "Convite vencido."}
	J.convites.erase(pid)
	if not Combate._b(m.get("aceitar")):   # recusar = sai da fila
		J.recusados[pid] = true
		sair_fila(pid)
		convocar(J)
		return {"ok": true, "saiuDaFila": true}
	J.membros[pid] = {"nome": cx.pers.nome, "papel": "juri"}
	sair_fila(pid)
	sis(J, "%s aceitou a convocação." % cx.pers.nome)
	if J.membros.size() >= int(P().juri.jurados) + 1:
		comecar(J)
	else:
		avisar(J)
	return {"ok": true}

func comecar(J: Dictionary) -> void:   # júri completo (ou o tempo de convocação acabou): sorteia o juiz e abre a sala
	for id in J.convites:   # não respondeu a tempo = recusou
		J.recusados[id] = true
		sair_fila(id)
		social.empurra(id, "juri:convite", {"id": J.id, "fim": true})
	J.convites.clear()
	var ids: Array = J.membros.keys()
	if ids.is_empty():   # ninguém na fila: o carcereiro aplica a pena mínima
		sis(J, "Ninguém aceitou ser jurado: o carcereiro aplica a pena mínima.")
		J.culpado = true
		J.pena = int(P().juri.semJuriPenaMin)
		terminar(J)
		return
	var juiz: int = ids[randi() % ids.size()]
	J.membros[juiz].papel = "juiz"
	J.juiz = juiz
	J.juizNome = J.membros[juiz].nome
	var sala := [{"persId": J.reu, "papel": "reu"}]
	for id in ids:
		sala.append({"persId": id, "papel": J.membros[id].papel})
	social.juri_abrir("j%d" % J.id, sala)
	var cs := float(P().juri.conversaSeg)
	sis(J, "Sessão aberta. Juiz: %s. %d jurado(s). Conversa por %s." % [J.juizNome, ids.size() - 1, ("%d min" % roundi(cs / 60)) if cs >= 60 else ("%d s" % int(cs))])
	for id in [J.reu] + ids:
		social.empurra(id, "juri:inicio", {"id": J.id, "papel": "reu" if id == J.reu else J.membros[id].papel, "j": pub(J)})
	fase(J, "conversa", cs)

func apurar(J: Dictionary) -> void:
	var c := 0
	var i := 0
	for id in J.membros:
		if J.membros[id].papel == "juri" and J.votos.has(id):
			if J.votos[id]:
				c += 1
			else:
				i += 1
	J.placar = {"culpado": c, "inocente": i}
	sis(J, "Votação dos jurados: %d CULPADO × %d INOCENTE." % [c, i])
	if i > c:
		J.culpado = false
		sis(J, "Maioria INOCENTE: o réu está liberado.")
		terminar(J)
		return
	J.empate = c == i
	sis(J, "EMPATE: o juiz decide o resultado." if J.empate else "Maioria CULPADO: o juiz define a pena.")
	sis(J, "O réu pode oferecer um suborno ao juiz.")
	fase(J, "oferta", float(P().juri.ofertaSeg))

func passo(J: Dictionary) -> void:   # fim do tempo de cada fase
	if not julgs.has(J.id):
		return
	match str(J.fase):
		"convocando": comecar(J)
		"conversa":
			sis(J, "Fim da conversa: os jurados votam.")
			fase(J, "voto", float(P().juri.votoSeg))
		"voto": apurar(J)
		"oferta":
			sis(J, "O réu não ofereceu suborno.")
			fase(J, "decide", float(P().juri.decidirSeg))
		"suborno":
			J.suborno.aceito = false
			sis(J, "O juiz não respondeu: suborno recusado.")
			fase(J, "decide", float(P().juri.decidirSeg))
		"decide":   # o juiz não decidiu: empate = inocente; culpado = a menor pena
			if J.get("empate"):
				J.culpado = false
				sis(J, "O juiz não decidiu: o réu é liberado.")
			else:
				J.culpado = true
				J.pena = int(P().juri.penasMin.min())
				sis(J, "O juiz não escolheu: pena mínima de %d min." % J.pena)
			terminar(J)

func votar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var pid := int(cx.pers.id)
	var J = julgamento_de(pid)
	if not J is Dictionary or J.fase != "voto":
		return {"erro": "Não é hora de votar."}
	if not J.membros.has(pid) or J.membros[pid].papel != "juri":
		return {"erro": "Só os jurados votam."}
	if J.votos.has(pid):
		return {"erro": "Você já votou."}
	J.votos[pid] = Combate._b(m.get("culpado"))
	avisar(J)
	var jur := 0
	for id in J.membros:
		if J.membros[id].papel == "juri":
			jur += 1
	if J.votos.size() >= jur:
		apurar(J)
	return {"ok": true}

func oferecer(cx: Dictionary, m: Dictionary) -> Dictionary:   # o réu põe ouro e itens na negociação (nada sai ainda)
	var pid := int(cx.pers.id)
	var J = julgamento_de(pid)
	if not J is Dictionary or J.reu != pid or J.fase != "oferta":
		return {"erro": "Não é hora de oferecer."}
	var bz = m.get("bronze", 0)
	var bronze := clampi(floori(float(bz)) if (bz is int or bz is float) else 0, 0, 1000000000)
	if bronze > int(cx.ch.get("currency", {}).get("bronze", 0)):
		return {"erro": "Ouro insuficiente."}
	var itens := []
	for x in (m.itens if m.get("itens") is Array else []).slice(0, 12):
		var sl := int(x.get("slot", -1)) if x is Dictionary and (x.get("slot") is int or x.get("slot") is float) else -1
		var s = cx.ch.inventory[sl] if sl >= 0 and sl < cx.ch.inventory.size() else null
		var q := maxi(1, floori(float(x.get("qtd", 1)))) if x is Dictionary and (x.get("qtd") is int or x.get("qtd") is float) else 1
		if not s is Dictionary or not Dados.tabelas.items.items.has(s.id) or q > int(s.get("qty", 1)):
			return {"erro": "Item inválido na oferta."}
		itens.append({"slot": sl, "id": s.id, "q": q, "meta": s.get("meta")})
	if bronze == 0 and itens.is_empty():
		sis(J, "Nenhum ouro ou item na negociação: não houve suborno.")
		fase(J, "decide", float(P().juri.decidirSeg))
		return {"ok": true, "nada": true}
	J.suborno = {"bronze": bronze, "itens": itens, "aceito": null}
	sis(J, "O réu ofereceu uma negociação ao juiz.")
	fase(J, "suborno", float(P().juri.subornoSeg))
	return {"ok": true}

func responder_suborno(cx: Dictionary, m: Dictionary) -> Dictionary:   # o juiz aceita (recebe tudo, numa transação) ou recusa — aceitar NÃO obriga
	var pid := int(cx.pers.id)
	var J = julgamento_de(pid)
	if not J is Dictionary or J.get("juiz") != pid or J.fase != "suborno":
		return {"erro": "Não há negociação."}
	if Combate._b(m.get("aceitar")):
		var S: Dictionary = J.suborno
		var erro := social.em_transacao([J.reu, J.juiz], func():
			var r := social.mexer(J.reu, func(c):   # o réu paga (o que ofereceu tem de continuar lá)
				if int(c.get("currency", {}).get("bronze", 0)) < int(S.bronze):
					return "O réu não tem mais o que ofereceu."
				c.currency.bronze = int(c.currency.bronze) - int(S.bronze)
				for it in S.itens:
					var s = c.inventory[it.slot] if it.slot < c.inventory.size() else null
					if not s is Dictionary or s.id != it.id or int(s.get("qty", 1)) < it.q or not SocialServidor.mesmo(s.get("meta"), it.meta):
						return "O réu não tem mais o que ofereceu."
					s.qty = int(s.get("qty", 1)) - it.q
					if s.qty <= 0:
						c.inventory[it.slot] = null
				return "")
			if r != "":
				return r
			return social.mexer(J.juiz, func(c):
				c.currency.bronze = int(c.get("currency", {}).get("bronze", 0)) + int(S.bronze)
				for it in S.itens:
					if not Regras.cabe(Dados.tabelas, c.inventory, it.id, it.q, it.meta):
						return "Sua mochila não tem espaço."
					Regras.por(Dados.tabelas, c.inventory, it.id, it.q, it.meta)
				return ""))
		if erro != "":
			return {"erro": erro}
		S.aceito = true
		sis(J, "%s (JUIZ): Aceito. Mas a decisão continua sendo minha." % J.juizNome)
	else:
		J.suborno.aceito = false
		sis(J, "%s (JUIZ): Recuso. Isto não muda nada." % J.juizNome)
	fase(J, "decide", float(P().juri.decidirSeg))
	return {"ok": true}

func decidir(cx: Dictionary, m: Dictionary) -> Dictionary:
	var pid := int(cx.pers.id)
	var J = julgamento_de(pid)
	if not J is Dictionary or J.get("juiz") != pid or J.fase != "decide":
		return {"erro": "Não é hora de decidir."}
	var penas: Array = P().juri.penasMin
	var culpado: bool = Combate._b(m.get("culpado")) if J.get("empate") else true
	var pena := int(m.get("pena", 0)) if (m.get("pena") is int or m.get("pena") is float) else 0
	if culpado and not penas.any(func(x): return int(x) == pena):
		return {"erro": "Escolha a pena: %s min." % ", ".join(penas.map(func(x): return str(int(x))))}
	J.culpado = culpado
	J.pena = pena if culpado else 0
	sis(J, "%s (JUIZ): %s" % [J.juizNome, ("Culpado. Pena: %s de prisão." % (("%d hora(s)" % (pena / 60)) if pena >= 60 else ("%d minutos" % pena))) if culpado else "Decido pela inocência. Réu liberado."])
	terminar(J)
	return {"ok": true}

func terminar(J: Dictionary) -> void:
	J.fase = "fim"
	J.fim = agora()
	var Jc: Dictionary = P().juri
	var preso_ate: int = (agora() + int(J.pena) * 60000) if J.get("culpado") else 0
	mexer(J.reu, func(c):
		var k := pk(c)
		k.marcado = false
		k.denuncias = 0
		if J.get("culpado"):
			c.jailedUntil = preso_ate
			c.jailCity = J.cidade if J.cidade else c.get("jailCity"))
	for id in J.membros:
		var rec := int(Jc.recompensaJuiz) if J.membros[id].papel == "juiz" else int(Jc.recompensaJurado)
		mexer(id, func(c): c.currency.bronze = int(c.get("currency", {}).get("bronze", 0)) + rec)
	var jurados := []
	for id in J.membros:
		if J.membros[id].papel == "juri":
			jurados.append({"persId": id, "nome": J.membros[id].nome, "voto": ("culpado" if J.votos[id] else "inocente") if J.votos.has(id) else null})
	var sub_ok: bool = J.get("suborno") is Dictionary and J.suborno.get("aceito") == true
	banco.executar("INSERT INTO julgamentos (quando, reuId, reuNome, juizId, juizNome, jurados, resultado, penaMin, subornoBronze, subornoItens, subornoAceito, cidade) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
		[agora(), J.reu, J.reuNome, J.get("juiz"), J.get("juizNome"), JSON.stringify(jurados), "culpado" if J.get("culpado") else "inocente", int(J.get("pena", 0)),
		int(J.suborno.bronze) if sub_ok else 0, JSON.stringify(J.suborno.itens.map(func(i): return {"id": i.id, "q": i.q})) if sub_ok else null, 1 if sub_ok else 0, J.cidade])
	banco.registrar("juri:fim", null, null, "julgamento %d: %s %s" % [J.id, J.reuNome, ("CULPADO (%d min)" % int(J.pena)) if J.get("culpado") else "inocente"])
	avisar(J, {"fimJulgamento": {"culpado": Combate._b(J.get("culpado")), "pena": int(J.get("pena", 0)), "presoAte": preso_ate, "cidade": J.cidade, "recompensa": {"juri": int(Jc.recompensaJurado), "juiz": int(Jc.recompensaJuiz)}}})
	var reu = social.cx_de(J.reu)
	if reu != null and J.get("culpado"):
		Rede.avisar(reu.id, "pvp:preso", {"ate": preso_ate, "cidade": J.cidade})
	social.juri_fechar("j%d" % J.id)
	julgs.erase(J.id)

func estatisticas() -> Dictionary:   # NPC da prisão: juízes, subornos e rankings
	var L := banco.linhas("SELECT juizId, juizNome, COUNT(*) vezes, SUM(subornoAceito) subornos, SUM(subornoBronze) ouro FROM julgamentos WHERE juizId IS NOT NULL GROUP BY juizId ORDER BY vezes DESC").map(func(r):
		var s := int(r.subornos) if r.subornos != null else 0
		return {"nome": r.juizNome, "vezes": int(r.vezes), "subornos": s, "bronze": int(r.ouro) if r.ouro != null else 0, "honesto": int(r.vezes) - s})
	var hon := L.duplicate()
	hon.sort_custom(func(a, b): return a.honesto > b.honesto or (a.honesto == b.honesto and a.vezes > b.vezes))
	var cor_ := L.filter(func(x): return x.subornos > 0)
	cor_.sort_custom(func(a, b): return a.subornos > b.subornos or (a.subornos == b.subornos and a.bronze > b.bronze))
	return {"ok": true, "juizes": L, "honestos": hon.slice(0, 10), "corruptos": cor_.slice(0, 10), "participacao": L.slice(0, 10),
		"total": banco.linha("SELECT COUNT(*) n, SUM(subornoAceito) s, SUM(subornoBronze) b FROM julgamentos")}

func fila_info(pid: int) -> Dictionary:
	var l := fila_lista()
	var pos := 0
	for i in l.size():
		if int(l[i].persId) == pid:
			pos = i + 1
	return {"ok": true, "posicao": pos, "total": l.size()}

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	var pid := int(cx.pers.id)
	match t:
		"pvp:estado": return estado(cx, m)
		"pvp:denunciar": return denunciar(cx, m)
		"pvp:redencao": return redencao(cx, m)
		"pvp:pocas": return {"ok": true, "l": pocas_do(str(cx.pos.mapa) if cx.get("pos") is Dictionary else "mundo", cx.pers.id)}
		"juri:cadastrar":
			if preso(cx.ch):
				return {"erro": "Preso não pode ser jurado."}
			var mx = banco.valor("SELECT MAX(desde) FROM juri_fila")
			banco.executar("INSERT OR IGNORE INTO juri_fila (persId, desde) VALUES (?, ?)", [pid, maxi(agora(), (int(mx) if mx != null else 0) + 1)])
			return fila_info(pid)
		"juri:sairFila":
			sair_fila(pid)
			return {"ok": true}
		"juri:fila": return fila_info(pid)
		"juri:responder": return responder(cx, m)
		"juri:votar": return votar(cx, m)
		"juri:oferecer": return oferecer(cx, m)
		"juri:suborno": return responder_suborno(cx, m)
		"juri:decidir": return decidir(cx, m)
		"juri:estatisticas": return estatisticas()
		"juri:estado":
			var J = julgamento_de(pid)
			return {"ok": true, "j": pub(J), "papel": "reu" if J.reu == pid else J.membros[pid].papel} if J is Dictionary else {"ok": true, "j": null}
	return {"erro": "Pedido desconhecido."}

const TIPOS := ["pvp:estado", "pvp:denunciar", "pvp:redencao", "pvp:pocas", "juri:cadastrar", "juri:sairFila", "juri:fila", "juri:responder", "juri:votar", "juri:oferecer", "juri:suborno", "juri:decidir", "juri:estatisticas", "juri:estado"]

func entrou(cx: Dictionary) -> void:
	if cx.get("ch") == null:
		return
	vv(cx)
	cx.cor = cor(cx)
	enviar_pk(cx)
	Rede.avisar(cx.id, "pvp:pocas", {"l": pocas_do("mundo", cx.pers.id)})
	if preso(cx.ch):   # entrou ainda preso: vai para a cela
		Rede.avisar(cx.id, "pvp:preso", {"ate": int(cx.ch.jailedUntil), "cidade": cx.ch.get("jailCity")})
	var J = julgamento_de(int(cx.pers.id))
	if J is Dictionary:
		avisar(J)

func saiu(cx: Dictionary) -> void:   # quem cai no meio do julgamento: o júri continua; convite pendente vira recusa
	if cx.get("pers") == null:
		return
	for J in julgs.values():
		if J.convites.has(int(cx.pers.id)):
			J.convites.erase(int(cx.pers.id))
			convocar(J)
