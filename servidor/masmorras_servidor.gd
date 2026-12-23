extends Node
class_name MasmorrasServidor
# MASMORRAS E CHEFES NO SERVIDOR (Masmorras.js, server/src/monstros.js → salas, chefes.js e chefeDiretor.js do HTML; dados/masmorras.json e bosses.json).
#   • ENTRADAS: cada masmorra abre num lugar sorteado do continente dela; fica ABERTA geral.abertaMin minutos, some e só volta geral.fechadaMin minutos
#     depois em outro lugar (o ciclo usa o relógio: o mesmo para todos). No HTML cada aparelho sorteava; aqui o SERVIDOR sorteia e manda a todos
#     ("masm:entradas"). A do mar (redemoinho) é em mar aberto e se entra de barco.
#   • MASMORRA DA MISSÃO (tutorial, quests.json → masmorraMissao): com a missão aceita aparece um portal só para quem tem a missão, sempre aberto;
#     lá dentro é uma cópia só dele ("masm:<id>_q<persId>") com a força do nível da missão, sem relógio e sem saque.
#   • ENTRAR (masm:entrar): perto da entrada (ou do redemoinho, de barco), aberta, nível mínimo, sem pacote, fora de veículo; o servidor leva para
#     a sala (servidor/monstros.gd → sala) e guarda de onde veio. Lá dentro: geral.dentroMin minutos (relógio; acabou = volta para fora).
#   • PORTÃO da sala do chefe: abre quando não sobra monstro vivo. SAÍDA: aparece quando o chefe cai (ou se ele já caiu neste ciclo).
#   • CHEFE (um por sala): uma vida para todos (é um monstro do servidor com chefe = id); quem deu dano OU curou recebe o saque (bolsinhas, saque
#     do chefe, equipamento com raridade, o item do nível do chefe da masmorra), 1 saque por masmorra a cada abertura. O DIRETOR decide onde ele
#     anda (estilo), quando acorda/desiste/fase 2, o alvo e qual habilidade usa; o aparelho desenha ("chefe:acao") e avisa quando o golpe o acertou
#     ("chefe:acerto"): o servidor confere que esse dano existe nas habilidades do chefe e calcula com a defesa/esquiva (como o HTML).
const T := 32
var mundo: MundoServidor
var mapa: Mapa
var monstros: Monstros
var banco: Banco
var vivo: Vivo
var vida: Vida
var social = null
var progresso = null
var liberar_salto := Callable()
var entradas := {}        # id → { x, y, mar, regiao, ciclo }
var _aberta_ant = null
var lutas := {}           # mapa → B (o diretor de cada chefe)
var _t5 := 0.0
var _t1 := 0.0
var _tb := 0.0
var _tpos := 0.0

func _init(mu: MundoServidor, mp: Mapa, mo: Monstros, b: Banco, v: Vivo, vi: Vida) -> void:
	mundo = mu
	mapa = mp
	monstros = mo
	banco = b
	vivo = v
	vida = vi

static func M() -> Dictionary:
	return Dados.tabelas.get("masmorras", {})
static func G() -> Dictionary:
	return M().get("geral", {})
static func BO() -> Dictionary:
	return Dados.tabelas.get("bosses", {})
static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)
static func ciclo_ms() -> int:
	var g := G()
	return int((float(g.abertaMin) + float(g.get("fechadaMin", 60))) * 60000) if g.get("abertaMin") != null else int(float(g.get("trocaMin", 60)) * 60000)
static func ciclo() -> int:
	return agora() / ciclo_ms()
var forcar := false       # ferramenta de teste (masm:forcar): abre todas agora
func aberta() -> bool:
	return forcar or G().get("abertaMin") == null or agora() % ciclo_ms() < int(float(G().abertaMin) * 60000)

func online() -> Array:
	return mundo.conexoes.values().filter(func(c): return c.get("pers") != null and c.get("ch") is Dictionary and c.get("pos") is Dictionary)

func _process(d: float) -> void:
	_t5 += d
	_t1 += d
	_tb += d
	_tpos += d
	if _t5 >= 5.0:
		_t5 = 0.0
		atualizar()
		for cx in online():
			missao_portal(cx)
	if _t1 >= 1.0:
		_t1 = 0.0
		relogios()
	if _tb >= 0.1:
		diretor(_tb * 1000.0)
		_tb = 0.0

# ---------------------------------------------------------------- entradas no mundo (masmSortear do HTML)
func atualizar(forca := false) -> void:
	var ab := aberta()
	var c := ciclo()
	var mudou := false
	var ids: Array = M().get("masmorras", {}).keys()
	for idx in ids.size():
		var k: String = ids[idx]
		var e = entradas.get(k)
		if not ab:
			if e != null:
				entradas.erase(k)
				mudou = true
			continue
		if e != null and int(e.ciclo) == c and not forca:
			continue
		var p = sortear(k, c * 31 + idx * 7919 + 1)
		if p is Dictionary:
			p.ciclo = c
			entradas[k] = p
			mudou = true
	if mudou or ab != _aberta_ant:
		_aberta_ant = ab
		for cx in online():
			Rede.avisar(cx.id, "masm:entradas", pub_entradas())

func pub_entradas() -> Dictionary:
	var g := G()
	var fecha := (ciclo() * ciclo_ms() + int(float(g.get("abertaMin", 10)) * 60000)) if g.get("abertaMin") != null else 0
	return {"l": entradas, "aberta": aberta(), "fecha": fecha, "abre": (ciclo() + 1) * ciclo_ms()}

func _flags(tx: int, ty: int) -> Variant:   # [COL, BCOL, nomob] do ladrilho
	var p = mapa.pedaco(floori(float(tx) / mapa.CH), floori(float(ty) / mapa.CH))
	if p == null:
		return null
	var i := (ty - int(p.y0)) * mapa.CH + (tx - int(p.x0))
	if i < 0 or i >= p.COL.size():
		return null
	return [p.COL[i], p.BCOL[i], p.nomob[i] if p.nomob.size() > i else 0, p]

func sortear(k: String, semente: int) -> Variant:   # lugar aleatório (repetível) no continente: terra livre longe de vila/fazenda, ou mar aberto
	var def: Dictionary = M().masmorras[k]
	var R := RandomNumberGenerator.new()
	R.seed = semente
	var mar: bool = def.get("entrada", {}).get("tipo") == "redemoinho_mar"
	var W: Dictionary = Dados.tabelas.get("world", {}).get("regions", {})
	var regs: Array = def.get("regioes", []).filter(func(r): return W.has(r))
	if regs.is_empty():
		return null
	for tent in 80:
		var rid: String = regs[R.randi() % regs.size()]
		var wr: Dictionary = W[rid]
		var tx := floori(float(wr.tileX) + 3 + R.randf() * maxf(1, float(wr.widthTiles) - 6))
		var ty := floori(float(wr.tileY) + 3 + R.randf() * maxf(1, float(wr.heightTiles) - 6))
		if tx < 4 or ty < 4 or tx >= mapa.largura_tiles() - 4 or ty >= mapa.altura_tiles() - 4 or mapa.regiao(tx * T + 16, ty * T + 16) != rid:
			continue
		var r := 3 if mar else 1
		var ok := true
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				var f = _flags(tx + i, ty + j)
				if f == null:
					ok = false
				elif mar:
					ok = ok and f[1] == 0
				else:
					ok = ok and f[0] == 0 and f[1] != 0 and f[2] == 0
				if not ok:
					break
			if not ok:
				break
		if not ok:
			continue
		var px := tx * T + T / 2.0
		var py := ty * T + T
		if not mar:
			if mapa.vilas().any(func(v): return Vector2(float(v.x) - tx, float(v.y) - ty).length() < float(v.get("area", 20)) + 6):
				continue
			if mapa.perto_fazenda(px, py, 3):
				continue
			var f0 = _flags(tx, ty)
			if (f0[3].get("props", []) as Array).any(func(p): return absf(float(p.x) - px) < 2 * T and absf(float(p.y) - py) < 2 * T):
				continue   # nada de árvore/pedra em cima da porta
		return {"x": px, "y": py, "mar": mar, "regiao": rid}
	return null

# ---------------------------------------------------------------- masmorra da missão (tutorial): um portal só para quem tem a missão aceita
func missao_cfg(ch) -> Variant:
	if not ch is Dictionary:
		return null
	var ac: Dictionary = ch.get("missoesSrv", {}).get("aceitas", {}) if ch.get("missoesSrv") is Dictionary else {}
	for q in Dados.tabelas.get("quests", {}).get("quests", []):
		if q.get("masmorraMissao") is Dictionary and ac.has(q.id):
			return q.masmorraMissao
	return null

func missao_portal(cx: Dictionary) -> void:
	var cfg = missao_cfg(cx.ch)
	var e = cx.get("masmMis")
	if e != null and (cfg == null or e.k != cfg.id):
		cx.masmMis = null
		Rede.avisar(cx.id, "masm:missao", {"e": null})
		e = null
	if cfg == null or e != null or not M().get("masmorras", {}).has(cfg.id) or not cfg.get("ponto") is Array:
		return
	var p = livre_perto(int(cfg.ponto[0]), int(cfg.ponto[1]))
	if p == null:
		return
	cx.masmMis = {"k": cfg.id, "x": p.x, "y": p.y, "missao": true, "nivel": int(cfg.get("nivel", 40))}
	Rede.avisar(cx.id, "masm:missao", {"e": cx.masmMis})

func livre_perto(tx0: int, ty0: int) -> Variant:
	for r in 31:
		var n := maxi(1, r * 8)
		for k in n:
			var tx := roundi(tx0 + cos(float(k) / n * TAU) * r)
			var ty := roundi(ty0 + sin(float(k) / n * TAU) * r)
			var ok := true
			for j in range(-1, 2):
				for i in range(-1, 2):
					var f = _flags(tx + i, ty + j)
					if f == null or f[0] != 0 or f[1] == 0 or f[2] != 0:
						ok = false
			if ok and not mapa.vilas().any(func(v): return Vector2(float(v.x) - tx, float(v.y) - ty).length() < float(v.get("area", 20)) + 2):
				return {"x": tx * T + T / 2.0, "y": ty * T + T}
	return null

# ---------------------------------------------------------------- entrar / sair
const H := ["masm:entrar", "masm:sair", "masm:estado", "masm:forcar", "chefe:acerto"]

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	match t:
		"masm:entrar": return entrar(cx, m)
		"masm:sair": return _sair_pedido(cx)
		"masm:estado": return {"ok": true, "entradas": pub_entradas(), "missao": cx.get("masmMis"), "dentro": _pub_dentro(cx)}
		"masm:forcar":   # administrador (testes): abre todas agora; "tempo" encurta o relógio de quem está dentro
			if not cx.conta.get("admin", false):
				return {"erro": "Só o administrador."}
			if m.has("tempo") and cx.get("masm") is Dictionary:
				cx.masm.fimEm = agora() + int(m.tempo) * 1000
				return {"ok": true}
			var S = monstros.salas.get(cx.masm.mapa) if cx.get("masm") is Dictionary else null
			if S != null and m.get("matar"):   # derruba os monstros da sala (não o chefe)
				for id in S.mobs:
					var mb = monstros.mob(id)
					if mb != null and not mb.morto and not mb.get("chefe"):
						mb.hp = 0
						monstros.morreu(mb, null)   # sem saque (é ferramenta de teste)
				return {"ok": true}
			var B = lutas.get(cx.masm.mapa) if cx.get("masm") is Dictionary else null
			if B != null and m.has("chefeHp"):
				B.mob.hp = float(m.chefeHp)
				return {"ok": true, "mob": B.mob.id}
			if S != null and m.get("ir"):   # leva para perto do chefe ou da saída (dentro da sala)
				var def: Dictionary = S.def
				var q: Dictionary = def.get("saidaPos", def.chefePos) if m.ir == "saida" else {"x": B.mob.x - float(S.ox) - 40, "y": B.mob.y - float(S.oy)}
				cx.pos.x = float(S.ox) + float(q.x)
				cx.pos.y = float(S.oy) + float(q.y)
				if cx.get("mov") is Dictionary:
					cx.mov.ult = {"mapa": cx.pos.mapa, "x": cx.pos.x, "y": cx.pos.y, "t": Time.get_ticks_msec()}
					cx.mov.janela = []
				return {"ok": true, "x": cx.pos.x, "y": cx.pos.y}
			forcar = true
			entradas = {}
			atualizar(true)
			return {"ok": true, "entradas": pub_entradas()}
		"chefe:acerto": return acerto(cx, m)
	return {"erro": "Pedido desconhecido."}

func entrar(cx: Dictionary, m: Dictionary) -> Dictionary:
	var k := str(m.get("id", ""))
	var def = M().get("masmorras", {}).get(k)
	if not def is Dictionary:
		return {"erro": "Masmorra desconhecida."}
	if cx.get("masm") != null:
		return {"erro": "Você já está numa masmorra."}
	if not cx.pos is Dictionary or cx.pos.mapa != "mundo":
		return {"erro": "Só do mundo aberto."}
	var missao: bool = m.get("missao") is bool and m.missao
	var e = cx.get("masmMis") if missao else entradas.get(k)
	if missao and (e == null or e.k != k):
		return {"erro": "Você não tem a masmorra dessa missão."}
	if e == null:
		return {"erro": "A entrada de %s está fechada agora." % def.nome}
	var ch: Dictionary = cx.ch
	if ch.get("vehicle") is String or cx.get("carona") != null or cx.get("aBordo") != null:
		return {"erro": "Desça do veículo/montaria para entrar na masmorra."}
	if ch.inventory.any(func(s): return s is Dictionary and s.id == "ITM_PACOTE_v01"):
		return {"erro": "Não dá para entrar na masmorra carregando um pacote."}
	var nv := int(def.get("nivel", [1])[0])
	if not missao and int(ch.get("level", 1)) < nv and not cx.conta.get("admin", false):
		return {"erro": "Esta masmorra é para o nível %d ou mais." % nv}
	var p := Vector2(float(cx.pos.x), float(cx.pos.y))
	var barco: bool = cx.get("noBarco", false)
	if e.get("mar"):
		if not barco or p.distance_to(Vector2(float(e.x), float(e.y) - T)) > (3 * T + NavalServidor.extra(NavalServidor.tipo3(ch))) * 1.5:
			return {"erro": "Entre no redemoinho com o barco."}
	elif barco or p.distance_to(Vector2(float(e.x), float(e.y))) > float(G().get("raioEntrada", 1.6)) * T * 1.6 + 16:
		return {"erro": "Chegue mais perto da entrada."}
	var ids: Array = M().masmorras.keys()
	var mapa_k := ("masm:%s_q%d" % [k, int(cx.pers.id)]) if missao else ("masm:" + k)
	var S := monstros.sala(mapa_k, def, k, ids.find(k), 0 if missao else ciclo(), {"nivel": int(e.get("nivel", 40))} if missao else null)
	var volta := {"x": float(e.x), "y": float(e.y) + T} if not barco else {"x": p.x, "y": p.y}
	if barco:   # sai do barco por dentro do redemoinho (o barco fica parado em cima dele)
		cx.noBarco = false
		var bE = ch.get("barcoEstacionado")
		if bE is Dictionary:
			bE.dentro = false
	var C := float(S.C)
	var dentro := {"x": float(S.ox) + float(def.spawn.x), "y": float(S.oy) + float(def.spawn.y) - C}
	cx.masm = {"id": k, "mapa": mapa_k, "volta": volta, "barco": barco, "missao": missao, "ciclo": S.ciclo,
		"fimEm": 0 if missao else agora() + int(float(G().get("dentroMin", 30)) * 60000), "avisados": []}
	cx.pos = {"mapa": mapa_k, "x": dentro.x, "y": dentro.y, "dir": "up", "anim": "idle"}
	cx.ultMundo = volta
	if cx.get("mov") is Dictionary:
		cx.mov.ult = {"mapa": mapa_k, "x": dentro.x, "y": dentro.y, "t": Time.get_ticks_msec()}
		cx.mov.janela = []
	if progresso:
		progresso.evento(cx, {"t": "masmorra", "alvo": def.id})
	banco.registrar("masm:entrar", cx.conta.get("id"), cx.get("ip"), "%s entrou em %s%s" % [cx.pers.nome, def.nome, " (missão)" if missao else ""])
	var r: Dictionary = _pub_dentro(cx)
	r.ok = true
	return r

func _chefe_morto_ciclo(cx: Dictionary) -> bool:
	var M2 = cx.get("masm")
	if not M2 is Dictionary or M2.missao:
		return false
	return int(cx.ch.get("masmChefes", {}).get(M2.id, -1)) == int(M2.ciclo) if cx.ch.get("masmChefes") is Dictionary else false

func _pub_dentro(cx: Dictionary) -> Variant:
	var M2 = cx.get("masm")
	if not M2 is Dictionary:
		return null
	var S = monstros.salas.get(M2.mapa)
	var B = lutas.get(M2.mapa)
	return {"id": M2.id, "mapa": M2.mapa, "missao": M2.missao, "x": cx.pos.x, "y": cx.pos.y, "ox": S.ox if S else 0, "oy": S.oy if S else 0, "fimEm": M2.fimEm,
		"portaoAberto": S.portaoAberto if S else true, "vivos": monstros.vivos_sala(S) if S else 0, "saida": _chefe_morto_ciclo(cx) or (B != null and B.morto)}

func _sair_pedido(cx: Dictionary) -> Dictionary:   # F na saída (aparece quando o chefe cai)
	var M2 = cx.get("masm")
	if not M2 is Dictionary:
		return {"erro": "Você não está numa masmorra."}
	var S = monstros.salas.get(M2.mapa)
	var B = lutas.get(M2.mapa)
	if not (_chefe_morto_ciclo(cx) or (B != null and B.morto)):
		return {"erro": "A saída só aparece quando o chefe cair."}
	var def: Dictionary = M().masmorras[M2.id]
	var sp: Dictionary = def.get("saidaPos", def.chefePos)
	if S and Vector2(float(cx.pos.x), float(cx.pos.y)).distance_to(Vector2(float(S.ox) + float(sp.x), float(S.oy) + float(sp.y))) > 2.5 * float(S.C):
		return {"erro": "Chegue perto da saída."}
	return sair(cx, "Você saiu de %s." % def.nome)

func sair(cx: Dictionary, motivo: String, morte := false) -> Dictionary:   # volta para fora (onde entrou)
	var M2 = cx.get("masm")
	if not M2 is Dictionary:
		return {"erro": "Você não está numa masmorra."}
	cx.masm = null
	var v: Dictionary = M2.volta
	if not morte:
		if liberar_salto.is_valid():
			liberar_salto.call(cx)
		cx.pos = {"mapa": "mundo", "x": float(v.x), "y": float(v.y), "dir": "down", "anim": "idle"}
		cx.ultMundo = {"x": float(v.x), "y": float(v.y)}
		if cx.get("mov") is Dictionary:
			cx.mov.ult = {"mapa": "mundo", "x": float(v.x), "y": float(v.y), "t": Time.get_ticks_msec()}
			cx.mov.janela = []
		if M2.barco and cx.ch.get("barcoEstacionado") is Dictionary:   # volta para dentro do barco parado em cima do redemoinho
			cx.noBarco = true
			cx.ch.barcoEstacionado.dentro = true
			cx.pos.x = float(cx.ch.barcoEstacionado.x)
			cx.pos.y = float(cx.ch.barcoEstacionado.y)
	Rede.avisar(cx.id, "masm:fora", {"motivo": motivo, "x": cx.pos.x if cx.pos is Dictionary else v.x, "y": cx.pos.y if cx.pos is Dictionary else v.y, "barco": M2.barco and not morte, "morte": morte})
	return {"ok": true, "x": v.x, "y": v.y}

func morreu(cx: Dictionary) -> void:   # caiu na masmorra: renasce fora (a vida decide onde); a masmorra acaba para ele
	if cx.get("masm") is Dictionary:
		sair(cx, "Você caiu na masmorra.", true)

func relogios() -> void:   # tempo lá dentro: avisos e, acabou, volta para fora
	for cx in online():
		var M2 = cx.get("masm")
		if not M2 is Dictionary:
			continue
		if not cx.pos.mapa == M2.mapa:   # saiu de outro jeito (teleporte do servidor)
			cx.masm = null
			continue
		if int(M2.fimEm) <= 0:
			continue
		var falta := int(M2.fimEm) - agora()
		for a in G().get("avisosMin", []):
			if falta <= int(a) * 60000 and falta > 0 and not int(a) in M2.avisados:
				M2.avisados.append(int(a))
				Rede.avisar(cx.id, "aviso", {"texto": "Falta%s %d minuto%s na masmorra." % ["m" if int(a) > 1 else "", int(a), "s" if int(a) > 1 else ""]})
		if falta <= 0:
			sair(cx, "O tempo em %s acabou: você voltou para fora." % M().masmorras[M2.id].nome)

func portao(S: Dictionary) -> void:   # (servidor/monstros.gd) não sobrou monstro: o portão da sala do chefe abre
	for cx in online():
		if cx.pos.mapa == S.mapa:
			Rede.avisar(cx.id, "masm:portao", {"id": S.id, "aberto": true, "vivos": 0})
	banco.registrar("masm:portao", null, "", "%s: portão aberto" % S.def.nome)

# ================================================================ o CHEFE da sala
func sala_nova(S: Dictionary) -> void:   # a sala acabou de ser montada: o chefe nasce (se ainda não caiu neste ciclo para todos)
	var def: Dictionary = S.def
	var cd = BO().get("chefes", {}).get(def.get("chefe"))
	if not cd is Dictionary:
		return
	var mb := monstros.criar({"ch": def.chefe}, float(S.ox) + float(def.chefePos.x), float(S.oy) + float(def.chefePos.y), {"k": S.mapa, "mapa": S.mapa, "fixo": true, "masm": true, "chefe": def.chefe, "part": {}})
	if mb.is_empty():
		return
	if S.missao is Dictionary:   # a da missão: força do nível da missão e menos vida
		var mq = null
		for q in Dados.tabelas.get("quests", {}).get("quests", []):
			if q.get("masmorraMissao") is Dictionary and q.masmorraMissao.id == S.id:
				mq = q.masmorraMissao
		mb.t = Combate.escalar_para(Dados.tabelas, mb.t, int(S.missao.get("nivel", 40)))
		mb.hp = maxf(1, roundf(float(mb.t.hp) * float(mq.get("vidaChefe", 0.5) if mq else 0.5)))
		mb.maxHp = mb.hp
		mb.missao = true
	S.mobs[mb.id] = true
	var a: Dictionary = def.arena
	var arena := {"x0": float(S.ox) + float(a.x0), "y0": float(S.oy) + float(a.y0), "x1": float(S.ox) + float(a.x1), "y1": float(S.oy) + float(a.y1)}
	arena.cx = (arena.x0 + arena.x1) / 2
	arena.cy = (arena.y0 + arena.y1) / 2
	lutas[S.mapa] = {"mapa": S.mapa, "sala": S, "id": def.chefe, "def": cd, "mob": mb, "casa": Vector2(mb.x, mb.y), "arena": arena, "agg": false, "fase": 1, "alvo": null,
		"cd": cd.habilidades.map(func(_h): return 0), "gcd": 0, "baAt": 0, "stunAte": 0, "chanAte": 0, "lancando": null, "range": float(cd.get("alcance", 2)) * T,
		"agenda": [], "seq": 0, "morto": false}

func _no_mapa(mp: String) -> Array:
	return online().filter(func(c): return c.pos.mapa == mp)

func _manda(mp: String, t: String, msg: Dictionary) -> void:
	for c in _no_mapa(mp):
		Rede.avisar(c.id, t, msg)

func _pos(B: Dictionary, ev := "") -> void:
	var ag := agora()
	var msg := {"chefe": B.id, "mob": B.mob.id, "x": roundi(B.mob.x), "y": roundi(B.mob.y), "agg": B.agg, "fase": B.fase, "stun": int(B.stunAte) > ag,
		"lan": B.lancando if int(B.chanAte) > ag else null, "alvo": B.alvo.jid if B.alvo is Dictionary else null, "vivo": not B.morto, "hp": roundi(maxf(0, B.mob.hp)), "max": roundi(B.mob.maxHp)}
	if ev != "":
		msg.ev = ev
	_manda(B.mapa, "chefe:pos", msg)

func _acao(B: Dictionary, i: int, extra := {}) -> void:   # manda a habilidade i (−1 = ataque básico) para todos da sala
	B.seq = int(B.seq) + 1
	var msg := {"chefe": B.id, "i": i, "seed": randi() % 2147483647, "bx": roundi(B.mob.x), "by": roundi(B.mob.y), "fase": B.fase, "n": B.seq,
		"alvo": B.alvo.jid, "ax": roundi(float(B.alvo.pos.x)), "ay": roundi(float(B.alvo.pos.y))}
	msg.merge(extra, true)
	_manda(B.mapa, "chefe:acao", msg)

func _andar(B: Dictionary, x: float, y: float, vel: float, dt: float) -> void:
	var ar: Dictionary = B.arena
	x = clampf(x, ar.x0 + T, ar.x1 - T)
	y = clampf(y, ar.y0 + T, ar.y1 - T)
	var d := Vector2(x - B.mob.x, y - B.mob.y)
	if d.length() < 4:
		return
	var s := minf(d.length(), vel * T * dt / 1000.0)
	B.mob.x += d.x / d.length() * s
	B.mob.y += d.y / d.length() * s
	B.mob.dir = ("left" if d.x < 0 else "right") if absf(d.x) > absf(d.y) else ("up" if d.y < 0 else "down")
	B.mob.st = "chase"

func _desistir(B: Dictionary) -> void:   # todos caíram ou fugiram: volta para casa e recupera a vida
	B.agg = false
	B.fase = 1
	B.alvo = null
	B.mob.x = B.casa.x
	B.mob.y = B.casa.y
	B.mob.st = "idle"
	B.stunAte = 0
	B.chanAte = 0
	B.agenda = []
	B.mob.hp = B.mob.maxHp
	B.mob.part = {}
	B.mob.agg = false
	_pos(B, "desistiu")

func _usar(B: Dictionary, i: int, ag: int) -> void:   # efeitos da habilidade que mudam o chefe (o resto o aparelho desenha)
	var sk: Dictionary = B.def.habilidades[i]
	var A: Dictionary = B.alvo
	var extra := {}
	if sk.get("canaliza"):
		B.chanAte = ag + int(sk.canaliza)
		B.lancando = sk.nome
	var ar: Dictionary = B.arena
	if sk.tipo == "investida":   # linha de aviso; depois o chefe atravessa até perto de onde o alvo estava
		var ang := atan2(float(A.pos.y) - B.mob.y, float(A.pos.x) - B.mob.x)
		var d0 := Vector2(float(A.pos.x) - B.mob.x, float(A.pos.y) - B.mob.y).length()
		var d := minf(float(sk.comprimento) * T, d0 + 2 * T)
		var nx := clampf(B.mob.x + cos(ang) * d, ar.x0 + T, ar.x1 - T)
		var ny := clampf(B.mob.y + sin(ang) * d, ar.y0 + T, ar.y1 - T)
		B.chanAte = maxi(int(B.chanAte), ag + int(sk.aviso) + 350)
		B.lancando = sk.nome
		extra.dest = [roundi(nx), roundi(ny)]
		var mob: Dictionary = B.mob
		B.agenda.append({"em": ag + int(sk.aviso), "fn": func():
			mob.x = nx
			mob.y = ny})
	if sk.tipo == "ilusoes":   # o chefe troca de lugar e aparecem cópias (lugares sorteados aqui, iguais para todos)
		var pts := []
		for k in 60:
			if pts.size() >= int(sk.n) + 1:
				break
			var p := Vector2(roundf(ar.x0 + 3 * T + randf() * (ar.x1 - ar.x0 - 6 * T)), roundf(ar.y0 + 3 * T + randf() * (ar.y1 - ar.y0 - 5 * T)))
			if pts.all(func(q): return q.distance_to(p) > 3 * T) and p.distance_to(Vector2(float(A.pos.x), float(A.pos.y))) > 2.5 * T:
				pts.append(p)
		if pts.size():
			B.mob.x = pts[0].x
			B.mob.y = pts[0].y
		extra.pts = pts.map(func(q): return [roundi(q.x), roundi(q.y)])
	if sk.tipo == "cone" and sk.get("atordoaSi"):   # punho preso: janela de dano em dobro
		B.stunAte = ag + int(sk.aviso) + int(sk.atordoaSi)
	_acao(B, i, extra)

func diretor(dt: float) -> void:   # chefeDiretor.tick do HTML
	var ag := agora()
	for mp in lutas.keys():
		var B: Dictionary = lutas[mp]
		if not monstros.salas.has(mp) or monstros.salas[mp] != B.sala:
			lutas.erase(mp)
			continue
		if _no_mapa(mp).is_empty() or B.morto:
			continue
		_luta(B, ag, dt)
	_tpos += 0.0
	if _tpos >= 0.2:
		_tpos = 0.0
		for B in lutas.values():
			if not _no_mapa(B.mapa).is_empty():
				_pos(B)

func _luta(B: Dictionary, ag: int, dt: float) -> void:
	var mob: Dictionary = B.mob
	if mob.morto:
		B.morto = true
		_pos(B)
		return
	for a in B.agenda.filter(func(x): return ag >= int(x.em)):
		a.fn.call()
	B.agenda = B.agenda.filter(func(x): return ag < int(x.em))
	var g: Dictionary = BO().get("geral", {})
	var def: Dictionary = B.def
	var F2: Dictionary = def.get("fase2", {}) if def.get("fase2") is Dictionary else {}
	var jogs := _no_mapa(B.mapa).filter(func(c): return not vida.morto(c) and int(c.get("furtivoAte", 0)) <= Time.get_ticks_msec())
	var best = null
	var bd := 1e9
	for c in jogs:
		var d := Vector2(float(c.pos.x) - mob.x, float(c.pos.y) - mob.y).length()
		if d < bd:
			bd = d
			best = c
	if not B.agg:
		if (best != null and bd < float(g.get("perceber", 9)) * T) or (not mob.part.is_empty() and jogs.size()):
			B.agg = true
			mob.agg = true
			B.alvo = best
			B.cd = def.habilidades.map(func(_h): return ag + 2500 + randi() % 2500)
			B.gcd = ag + 1500
			B.baAt = ag + 1200
			_pos(B, "acordou")
		return
	var ar: Dictionary = B.arena
	var mg := float(g.get("desistirArenaMargem", 2)) * T
	var na_arena := func(c): return float(c.pos.x) >= ar.x0 - mg and float(c.pos.x) <= ar.x1 + mg and float(c.pos.y) >= ar.y0 - mg and float(c.pos.y) <= ar.y1 + mg
	if best == null or (bd > float(g.get("desistir", 22)) * T and not jogs.any(na_arena)):
		_desistir(B)
		return
	if B.alvo == null or not B.alvo in jogs or Vector2(float(B.alvo.pos.x) - mob.x, float(B.alvo.pos.y) - mob.y).length() > float(g.get("desistir", 22)) * T:
		B.alvo = best
	if int(B.fase) == 1 and mob.hp <= mob.maxHp * float(g.get("fase2", 0.5)):
		B.fase = 2
		_pos(B, "fase2")
	var A: Dictionary = B.alvo
	var dv := Vector2(float(A.pos.x) - mob.x, float(A.pos.y) - mob.y)
	var d := maxf(1, dv.length())
	var f2: bool = int(B.fase) >= 2
	if int(B.stunAte) > ag or int(B.chanAte) > ag:
		return
	B.lancando = null
	var vel := float(F2.get("velocidade", def.velocidade)) if f2 and F2.get("velocidade") else float(def.velocidade)
	match str(def.get("estilo", "")):
		"distancia":
			if d < float(def.get("manterDe", 4.5)) * T:
				_andar(B, mob.x - dv.x, mob.y - dv.y, vel, dt)
			elif d > float(def.get("manterAte", 7.5)) * T:
				_andar(B, float(A.pos.x), float(A.pos.y), vel, dt)
		"corpo":
			if d > float(B.range) * 0.85:
				_andar(B, float(A.pos.x), float(A.pos.y), vel, dt)
		"centro":
			_andar(B, ar.cx + sin(ag / 3000.0) * 5 * T, ar.cy - (ar.y1 - ar.y0) * 0.22 + sin(ag / 2200.0) * 1.2 * T, vel, dt)
	var mul_cd := float(F2.get("recarga", 1)) if f2 and F2.get("recarga") else 1.0
	if ag >= int(B.gcd):
		var prontas := []
		for i in def.habilidades.size():
			if int(def.habilidades[i].get("fase", 1)) <= int(B.fase) and ag >= int(B.cd[i]):
				prontas.append(i)
		if prontas.size():
			var i: int = prontas[randi() % prontas.size()]
			_usar(B, i, ag)
			B.cd[i] = ag + int(float(def.habilidades[i].recarga) * mul_cd)
			B.gcd = ag + int(g.get("esperaEntreHabilidades", 1600))
			return
	var ba = def.get("basico")
	if ba is Dictionary and ag >= int(B.baAt):
		if ba.get("tipo") == "projetil":
			B.baAt = ag + int(ba.recarga)
			_acao(B, -1)
			mob.atacou = ag
		elif d <= float(B.range) * 1.15:
			B.baAt = ag + int(float(ba.recarga) * (float(F2.get("basico", 1)) if f2 and F2.get("basico") else 1.0))
			_acao(B, -1)
			mob.atacou = ag

# golpe do chefe que ACERTOU o jogador (o aparelho vê o círculo/cone/linha/tiro em cima dele): o servidor confere que esse dano existe nas
# habilidades do chefe e calcula com a defesa e a esquiva do personagem (como chefeDiretor.acerto do HTML)
func acerto(cx: Dictionary, m: Dictionary) -> Dictionary:
	var B = lutas.get(cx.pos.mapa if cx.pos is Dictionary else "")
	if B == null or B.morto or not B.agg or B.id != str(m.get("chefe", "")):
		return {"erro": "Sem luta com esse chefe aqui."}
	var ag := Time.get_ticks_msec()
	var bal: Dictionary = cx.get("chefeAcertos", {"v": 12.0, "t": ag})
	bal.v = minf(12, float(bal.v) + (ag - int(bal.t)) / 1000.0 * 8)
	bal.t = ag
	cx.chefeAcertos = bal
	if float(bal.v) < 1:
		return {"erro": "Golpes demais."}
	bal.v = float(bal.v) - 1
	var mult := float(m.get("mult", 0)) if (m.get("mult") is float or m.get("mult") is int) else -1.0
	var ok := {}
	var junta := func(f: Callable, o) -> void:
		if not o is Dictionary:
			return
		for k in o:
			var v = o[k]
			if (v is float or v is int) and str(k).begins_with("dano"):
				ok[float(v)] = true
				if k == "danoPorSegundo":
					ok[float(v) / 2] = true
			elif v is Dictionary:
				f.call(f, v)
	for h in B.def.get("habilidades", []):
		junta.call(junta, h)
	junta.call(junta, B.def.get("basico"))
	for a in BO().get("ajudantes", {}).values():
		junta.call(junta, a)
	if not ok.keys().any(func(v): return absf(float(v) - mult) < 1e-6):
		return {"erro": "Golpe que o chefe não tem."}
	var atq := float(B.mob.t.get("atq", B.def.ataque))
	var r := Combate.dano_recebido(Dados.tabelas, cx.ch, atq * mult / float(BO().get("geral", {}).get("danoBase", 4.5)), {"magico": m.get("magico") is bool and m.magico, "nivel": int(B.def.nivel), "naoBloqueavel": true})
	var gid = vida.golpe(cx, r, str(B.def.nome)) if not r.get("esquivou", false) else null
	r.ok = true
	r.golpeId = gid
	return r

# o chefe caiu (servidor/monstros.gd → morreu): o saque de CADA um que deu dano ou curou; a saída aparece
func chefe_morreu(mob: Dictionary) -> void:
	var B = lutas.get(mob.mapa)
	if B is Dictionary:
		B.morto = true
		_pos(B, "morreu")
	var S = monstros.salas.get(mob.mapa)
	var masm := str(S.id) if S is Dictionary and S.missao == null else ""
	var c0 := ciclo()
	var cd: Dictionary = BO().get("chefes", {}).get(mob.chefe, {})
	var ganhos := {}
	for pid in mob.get("part", {}):
		var p: Dictionary = mob.part[pid]
		if not (float(p.get("dano", 0)) > 0 or float(p.get("cura", 0)) > 0):
			continue   # regra do dono: recebe quem deu dano OU curou
		var res := {}
		var e: String = social.mexer(pid, func(c):
			if masm != "" and c.get("masmSaque") is Dictionary and int(c.masmSaque.get(masm, -1)) == c0:
				return "já recebeu"   # 1 saque por masmorra a cada abertura
			var s := {"itens": [], "bronze": 0, "xp": 0} if mob.get("missao") else saque_de(mob, c)
			var itens := []
			for it in s.itens:
				var meta = it.get("meta")
				var di := Regras.item(Dados.tabelas, it.id)
				if di.get("use") == "equip" and not di.get("ferramenta") and int(di.get("stack", 1)) == 1:
					meta = Regras.garantir_attrs(Dados.tabelas, it.id, meta)
				if Regras.cabe(Dados.tabelas, c.inventory, it.id, int(it.q), meta):
					Regras.por(Dados.tabelas, c.inventory, it.id, int(it.q), meta)
					itens.append({"id": it.id, "q": it.q, "meta": meta})
				else:   # mochila cheia: guardado até abrir espaço
					if not c.get("saqueChefe") is Array:
						c.saqueChefe = []
					c.saqueChefe.append({"id": it.id, "q": it.q, "meta": meta})
					itens.append({"id": it.id, "q": it.q, "meta": meta, "guardado": true})
			Combate.somar_xp(Dados.tabelas, c, 0 if int(c.get("level", 1)) >= int(Dados.tabelas.game.get("levelCap", 60)) else int(s.xp))
			if not c.get("currency") is Dictionary:
				c.currency = {"bronze": 0}
			c.currency.bronze = int(c.currency.get("bronze", 0)) + int(s.bronze)
			if not c.get("chefes") is Dictionary:
				c.chefes = {}
			c.chefes[mob.chefe] = int(c.chefes.get(mob.chefe, 0)) + 1
			if masm != "":
				if not c.get("masmSaque") is Dictionary:
					c.masmSaque = {}
				c.masmSaque[masm] = c0
				if not c.get("masmChefes") is Dictionary:
					c.masmChefes = {}
				c.masmChefes[masm] = c0
			res.merge({"itens": itens, "bronze": int(s.bronze), "xp": int(s.xp)})
			return "")
		if e != "":
			continue
		ganhos[pid] = res
		var cx = _cx_de(pid)
		if cx:
			if progresso:
				progresso.evento(cx, {"t": "chefe", "alvo": mob.chefe, "nome": cd.get("nome")})
				progresso.evento(cx, {"t": "matar", "nome": cd.get("nome"), "familia": "CHEFE", "nivel": cd.get("nivel")})
			Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
			var msg := {"chefe": mob.chefe, "dano": roundi(float(p.dano)), "cura": roundi(float(p.get("cura", 0))), "nivel": cx.ch.get("level"), "xp": cx.ch.get("xp")}
			msg.merge(res)
			Rede.avisar(cx.id, "chefe:morte", msg)
		banco.registrar("chefe:morte", null, "", "%s: %s (%s) → dano %d, +%d XP, +%d ouro" % [p.nome, cd.get("nome"), mob.mapa, roundi(float(p.dano)), int(res.get("xp", 0)), int(res.get("bronze", 0))])
	for cx in _no_mapa(mob.mapa):
		if not ganhos.has(int(cx.pers.id)):
			Rede.avisar(cx.id, "chefe:morte", {"chefe": mob.chefe, "semSaque": true})
		Rede.avisar(cx.id, "masm:saida", {"id": S.id if S is Dictionary else ""})

func _cx_de(pid) -> Variant:
	for c in online():
		if int(c.pers.id) == int(pid):
			return c
	return null

static func sortear_peso(R: Dictionary) -> String:
	var tot := 0.0
	for k in R:
		tot += float(R[k])
	var r := randf() * tot
	for k in R:
		r -= float(R[k])
		if r < 0:
			return k
	return R.keys()[0] if R.size() else "Comum"

func saque_de(mob: Dictionary, c: Dictionary) -> Dictionary:   # o que UM participante ganha (saqueDe do HTML)
	var D := Dados.tabelas
	var cd: Dictionary = BO().get("chefes", {}).get(mob.chefe, {})
	var g: Dictionary = BO().get("geral", {})
	var ag := agora()
	var s := Combate.saque(D, {"t": mob.t, "elite": false, "naval": false}, {"bonusDrop": Combate.bonus_perg(D, c.get("buffsServidor"), "drop", ag)})
	var out: Array = s.get("itens", []).duplicate()
	if cd.get("bolsa") and int(cd.get("bolsas", 1)) > 1:
		out.append({"id": cd.bolsa, "q": int(cd.bolsas) - 1})
	for x in cd.get("saque", []):
		if randf() >= float(x.chance):
			continue
		var it := Regras.item(D, x.item)
		var q := int(x.qtd[0]) + randi() % (int(x.qtd[1]) - int(x.qtd[0]) + 1)
		if it.get("use") == "equip":
			out.append({"id": x.item, "q": 1, "meta": {"rarity": sortear_peso(g.get("raridadeEquip", {"Incomum": 1}))}})
		else:
			out.append({"id": x.item, "q": q})
	var S = monstros.salas.get(mob.mapa)
	var SC = G().get("saqueChefe") if S is Dictionary and S.def.get("chefe") == mob.chefe else null
	if SC is Dictionary and randf() < float(SC.get("chance", 1)):   # chefe de masmorra: 1 equipamento do nível dele, raridade sorteada
		var eq := []
		var top := 0
		for id in D.items.items:
			var it: Dictionary = D.items.items[id]
			if it.get("use") == "equip" and not it.get("legacy") and not it.get("slot") in SC.get("semTipos", []) and int(it.get("level", 1)) <= int(cd.get("nivel", 1)):
				eq.append(id)
				top = maxi(top, int(it.get("level", 1)))
		var L := eq.filter(func(id): return int(D.items.items[id].get("level", 1)) == top)
		if L.size():
			out.append({"id": L[randi() % L.size()], "q": 1, "meta": {"rarity": sortear_peso(SC.get("raridade", {"Comum": 1}))}})
	var bX := Combate.bonus_perg(D, c.get("buffsServidor"), "xp", ag)
	return {"itens": out, "bronze": int(s.get("bronze", 0)), "xp": roundi(float(s.get("xp", 0)) * (1 + bX))}
