extends RefCounted
class_name ColetaServidor
# COLETA, PESCA E FAZENDA NO SERVIDOR — portado de server/src/coleta.js do HTML (S4, dono 12/10: "nada fica no aparelho do jogador").
# O aparelho só PEDE ("coletei este ponto", "fisguei", "plantei/reguei/colhi", "alimentei/peguei o produto"); o servidor confere e SORTEIA
# com as mesmas tabelas e chances (comum/regras/coleta.gd, porte de src/regras/coleta.js) e põe o que saiu na mochila. XP das profissões aqui.
#   • Coleta (minério, madeira, erva): MELHORIA sobre o HTML — o servidor acha o ponto no MAPA pelo oid (peça, posição e região vêm do mapa
#     assado, não do aparelho); ferramenta certa equipada e do nível; profissão com o nível; perto; cargas do ponto (o mesmo para todos);
#     tempo mínimo entre coletas e limite por minuto.
#   • Pesca: ao lançar, confere vara, nível, ponto e distância e SORTEIA o peixe; o minijogo fica no aparelho, que só diz "fisguei" ou "perdi".
#   • Fazenda: cada planta (plantada/regada) e cada animal (alimento, produção) em ch.fazendaSrv = { plantas: { "<fazenda>|<canteiro>" }, animais }.
# As anti-trapaça (distância, tempo, ritmo) recusam e anotam no registro (seguranca:<tipo>), como o "suspeita" do HTML.

signal evento(cx: Dictionary, ev: Dictionary)   # missões e conquistas (Etapa 7) contam por aqui

var mundo: MundoServidor
var mapa: Mapa
var banco: Banco
var itens: ItensServidor
var cortados := {}    # árvores do raio coletadas: oid → até quando ficam sumidas
var queimadas := {}   # árvores do mapa que o servidor sorteou para voltar atingidas por raio: oid → quando voltam
var cargas := {}      # cargas de cada ponto de coleta: oid → { n, prox } (sem registro = cheio)
var spots: SpotsServidor   # os cardumes vivos (servidor/spots_servidor.gd)
var monstros: Monstros     # os animais mortos para esfolar (servidor/monstros.gd)

func _init(m: MundoServidor, mp: Mapa, b: Banco, i: ItensServidor) -> void:
	mundo = m
	mapa = mp
	banco = b
	itens = i

static func D() -> Dictionary:
	return Dados.tabelas
static func I() -> Dictionary:
	return D().items.items
static func R() -> Dictionary:
	return D().get("resources", {})
static func F() -> Dictionary:
	return D().get("fishing", {})
static func FA() -> Dictionary:
	return D().get("farm", {})
static func AN() -> Dictionary:
	return D().get("animals", {})
static func CF() -> Dictionary:
	return D().get("servidor", {}).get("coleta", {})
static func T() -> float:
	return float(D().game.get("tileSize", 32))
static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)
static func _f(v, p := 0.0) -> float:
	return float(v) if v is float or v is int else p

class Recusa:
	var msg: String
	func _init(m: String) -> void:
		msg = m

# ---- limites e conferências (progresso.js → janela/suspeita)
func janela(cx: Dictionary, nome: String, mx: int, ms: int) -> bool:
	if not cx.get("lim") is Dictionary:
		cx.lim = {}
	var t := Time.get_ticks_msec()
	var l: Array = cx.lim.get(nome, []).filter(func(x): return t - int(x) < ms)
	cx.lim[nome] = l
	if l.size() >= mx:
		return false
	l.append(t)
	return true

func suspeita(cx: Dictionary, tipo: String, msg: String) -> String:
	banco.registrar("seguranca:" + tipo, cx.get("conta", {}).get("id"), cx.get("ip"), "%s: %s" % [cx.get("pers", {}).get("nome", "?"), msg])
	return msg

func dar(c: Dictionary, id, q: int, meta = null) -> String:
	if not I().has(id):
		return "Item desconhecido."
	if not Regras.cabe(D(), c.inventory, id, q, meta):
		return "Inventário cheio."
	Regras.por(D(), c.inventory, id, q, meta)
	return ""

func xp_prof(c: Dictionary, prof, n: float) -> Dictionary:
	return Coleta.dar_xp_prof(c, prof, n, D().game)

func perto(cx: Dictionary, x: float, y: float, mx: float) -> bool:
	var p = cx.get("pos")
	return p is Dictionary and p.get("mapa") == "mundo" and Vector2(float(p.x), float(p.y)).distance_to(Vector2(x, y)) <= mx

func _dist(cx: Dictionary, x: float, y: float) -> String:
	var p = cx.get("pos")
	return str(roundi(Vector2(float(p.x), float(p.y)).distance_to(Vector2(x, y)))) if p is Dictionary else "?"

static func _limpar(m: Dictionary, ate: int) -> void:
	if m.size() > 5000:
		for k in m.keys():
			if int(m[k]) <= ate:
				m.erase(k)

# ---- COUREIRO (esfolar — server/src/monstros.js → esfolar do HTML, dono 14/10 e 24/10): com a faca equipada, tocar no animal selvagem morto
# tira o couro (nível do animal; faca e Coureiro nesse nível). Como a coleta: chance de 2 (profissão + faca acima da faixa + comida de coleta) e
# chance de Esterco (animals.json → faunaEsterco). Monstro não tem couro. O corpo do animal fica no chão até renascer (monstrosServidor.corpoFaunaMs).
func _coureiro_esfolar(m: Dictionary, c: Dictionary, cx: Dictionary, depois: Array):
	var K = D().game.get("coureiro")
	if not K is Dictionary or monstros == null:
		return Recusa.new("Esfolar desligado.")
	var mob = monstros.mob(str(m.get("id", "")))
	if mob == null or not mob.morto:
		return Recusa.new("Só dá para esfolar um animal morto.")
	if mob.get("esfolado"):
		return Recusa.new("Esse já foi esfolado.")
	var w = AN().get("wild", {}).get(mob.get("fauna")) if mob.get("fauna") else null
	if not w is Dictionary or not w.get("couro"):
		return Recusa.new("Monstro não tem couro: o couro vem dos animais selvagens (coelho, lebre, raposa, cervo…).")
	var p = cx.get("pos")
	if not p is Dictionary or str(p.get("mapa", "mundo")) != str(mob.get("mapa", "mundo")) or Vector2(float(p.x), float(p.y)).distance_to(Vector2(float(mob.x), float(mob.y))) > _f(K.get("alcanceTiles"), 2.5) * T():
		return Recusa.new("Chegue mais perto do animal.")
	var N: Array = K.get("niveis", [1])
	var nv := int(w.get("nivel", 1))
	var k := maxi(0, N.filter(func(n): return int(n) <= nv).size() - 1)
	var item := str(w.couro)
	if not I().has(item):
		return Recusa.new("Couro desse animal não existe.")
	var fid = c.get("equipment", {}).get("faca")
	var fd = I().get(fid) if fid else null
	if not fd is Dictionary or fd.get("ferramenta") != "FACA":
		return Recusa.new("Equipe uma faca de esfolar.")
	if int(fd.get("tier", 0)) < k:
		return Recusa.new("%s precisa de uma faca Nv %d (a sua: Nv %d)." % [I()[item].name, int(N[k]), int(fd.get("level", 1))])
	var lv_p := int(c.get("professions", {}).get("coureiro", {}).get("level", 1))
	if lv_p < int(N[k]):
		return Recusa.new("%s precisa do Coureiro Nv %d (você: %d)." % [I()[item].name, int(N[k]), lv_p])
	var q := Coleta.qtd_golpe(Coleta.chance_dobro(R(), I(), lv_p, fid, nv, Combate.bonus_comida(c.get("buffsServidor"), "coleta", agora())))
	var ES = AN().get("faunaEsterco")
	var esterco = ES.item if ES is Dictionary and ES.get("item") and I().has(ES.item) and randf() < _f(ES.get("chance"), 0) else null
	var e := dar(c, item, q)
	if e != "":
		return Recusa.new("Mochila cheia." if "cheio" in e else e)
	if esterco and Regras.cabe(D(), c.inventory, esterco, 1):
		Regras.por(D(), c.inventory, esterco, 1)
	if not c.professions.get("coureiro") is Dictionary:
		c.professions.coureiro = {"level": 1, "xp": 0}
	var prof := xp_prof(c, "coureiro", _f(K.get("xpBase"), 10) + _f(K.get("xpPorNivel"), 8) * float(N[k]))
	depois.append(func(): mob.esfolado = cx.get("jid", true))
	return {"item": item, "nome": I()[item].name, "qtd": q, "esterco": {"item": esterco, "nome": I()[esterco].name, "qtd": 1} if esterco else null, "prof": prof,
		"evento": {"t": "esfolar", "item": item, "alvo": mob.get("fauna"), "qtd": 1}}

# tipo do ponto pela peça (OpenWorldScene.nodeKind): recurso com arte própria, ou categoria do catálogo
static func tipo_da_peca(asset) -> String:
	for kind in ["mining", "lumber", "herbs"]:
		for r in R().get(kind, {}).values():
			if asset in r.get("nodes", []):
				return kind
	var c = D().get("assets_catalog", {}).get("props", {}).get(asset)
	if not c is Dictionary or c.get("category") in ["vila", "construcao"]:
		return ""
	if c.get("category") == "arvore":
		return "lumber"
	var a := str(asset)
	if c.get("category") == "pedra" or "CRISTAL" in a or "CRYSTAL" in a or "ROCHA" in a or "STONE" in a or "ROCK" in a:
		return "" if R().get("minerarEnfeites") == false else "mining"
	if c.get("category") in ["flor", "grama", "cogumelo", "junco", "arbusto"]:
		return "" if R().get("colherEnfeites") == false else "herbs"   # dono 31/10 (HTML 8.443): enfeite não é erva
	return ""

# o ponto do mapa pelo oid ("g<tx>_<ty>" = ladrilho): { id, x, y, oid } ou {}
func ponto(oid: String) -> Dictionary:
	var rx := RegEx.create_from_string("^g(\\d+)_(\\d+)$")
	var m := rx.search(oid)
	if m == null or mapa == null:
		return {}
	var tx := int(m.get_string(1))
	var ty := int(m.get_string(2))
	var p = mapa.pedaco(tx / mapa.CH, ty / mapa.CH)
	if p == null:
		return {}
	for o in p.props:
		if str(o.get("oid", "")) == oid:
			return o
	return {}

# ---------------------------------------------------------------- o pedido
const SO_CONFERE := ["pesca:lancar", "pesca:perder", "coleta:raios", "coleta:sumidos"]   # só confere e sorteia: nada muda no personagem

func tratar(cx: Dictionary, m: Dictionary) -> Dictionary:
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	var t := str(m.get("t", ""))
	var f := Callable(self, "_" + t.replace(":", "_"))
	if not f.is_valid():
		return {"erro": "Pedido desconhecido."}
	var c: Dictionary = cx.ch.duplicate(true)
	CombateServidor.garantir_mochila(c)
	garantir_fazenda(c)
	if not c.get("professions") is Dictionary:
		c.professions = Coleta.profs_padrao(D().game)
	var mm := m.duplicate()
	mm.admin = Combate._b(cx.get("conta", {}).get("admin", false))
	var depois := []
	var r = f.call(mm, c, cx, depois)
	if r is Recusa:
		if t == "coleta:coletar" and "já foi coletado" in r.msg:
			return {"erro": "Esse ponto já foi coletado.", "ate": cortados.get(str(m.get("oid")), 0)}
		return {"erro": r.msg}
	if r.has("erro"):
		return r
	if not t in SO_CONFERE and not r.get("semMudar"):
		cx.ch = c
		cx.sujo = true
		for d in depois:
			d.call()
		itens.avisar(cx)
		banco.registrar(t, cx.get("conta", {}).get("id"), cx.get("ip"), "%s: %s" % [cx.pers.nome, JSON.stringify(r).left(300)])
		var evs = r.get("evento")
		for ev in (evs if evs is Array else ([evs] if evs is Dictionary else [])):
			evento.emit(cx, ev)
	r.erase("semMudar")
	r.erase("evento")
	r.ok = true
	return r

# ---------------------------------------------------------------- coleta no mapa
func _coleta_coletar(m: Dictionary, c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	var kind := str(m.get("tipo", ""))
	if not Coleta.PROF.has(kind):
		return Recusa.new("Tipo de coleta desconhecido.")
	var oid := str(m.get("oid", "")).left(80)
	if oid == "":
		return Recusa.new("Ponto de coleta inválido.")
	var pt := ponto(oid)
	if pt.is_empty():
		return Recusa.new(suspeita(cx, "coleta-ponto", "ponto %s não existe no mapa" % oid))
	var asset = pt.id
	if tipo_da_peca(asset) != kind:
		return Recusa.new(suspeita(cx, "coleta-ponto", "peça %s não é ponto de %s" % [asset, kind]))
	var x := float(pt.x)
	var y := float(pt.y)
	var rid := mapa.regiao_res(x, y)
	var reg = null
	for rr in D().get("regions", {}).get("regions", []):
		if rr.get("id") == rid:
			reg = rr
	if reg == null:
		return Recusa.new("Região desconhecida.")
	var prof: String = Coleta.PROF[kind]
	var prof_lv := int(c.professions.get(prof, {}).get("level", 1))
	var no := Coleta.no_de(R(), reg, kind, asset, prof_lv)
	if no.has("erro"):
		return Recusa.new(no.erro)
	var ferr = c.get("equipment", {}).get(Coleta.SLOT[kind])
	if not ferr or I().get(ferr, {}).get("slot") != Coleta.SLOT[kind]:
		var nomes := {"machado": "o Machado", "picareta": "a Picareta", "foice": "a Foice", "vara": "a Vara de pesca", "faca": "a Faca de esfolar", "martelo": "o Martelo"}
		return Recusa.new("Equipe %s para coletar aqui (Inventário → tocar na ferramenta → Equipar)." % nomes.get(Coleta.SLOT[kind], "a ferramenta certa"))   # dono 30/10 (8.426): diz QUAL ferramenta
	var falta := Coleta.ferr_falta(R(), I(), ferr, no.resLv)
	if falta != "":
		return Recusa.new(falta)
	var ag := agora()
	if not perto(cx, x, y, _f(CF().get("distanciaMaxPx"), 192)):
		return Recusa.new(suspeita(cx, "coleta-longe", "ponto longe demais (%s px)" % _dist(cx, x, y)))
	var cfg := Coleta.cargas_de(R(), no.resLv)
	var rec := Coleta.cargas_agora(cargas.get(oid), cfg, ag)
	if int(rec.n) <= 0:
		return {"erro": "Esse ponto está sem carga. Volta daqui a pouco.", "ate": rec.prox}
	var dur := float(Coleta.work_time(R(), kind, no.resLv, prof_lv)) * Coleta.ferr_lenta(R(), I(), ferr, prof_lv)
	var ult := int(cx.get("ultColeta", 0))
	if ult and ag - ult < dur * _f(CF().get("fatorTempoMin"), 0.6):
		return Recusa.new(suspeita(cx, "coleta-rapida", "coletou em %d ms (mínimo %d ms)" % [ag - ult, roundi(dur * _f(CF().get("fatorTempoMin"), 0.6))]))
	if not janela(cx, "coleta", int(_f(CF().get("porMinuto"), 40)), 60000):
		return Recusa.new(suspeita(cx, "coleta-rapida", "coletas demais por minuto"))
	var it := Coleta.sortear_recurso(R(), kind, no.pool)
	var dobro := Coleta.chance_dobro(R(), I(), prof_lv, ferr, no.resLv, Combate.bonus_comida(c.get("buffsServidor"), "coleta", ag))
	var q := Coleta.qtd_golpe(dobro)
	var e := dar(c, it.id, q)
	if e != "":
		return Recusa.new(e)
	Coleta.gastar_carga(rec, cfg, ag)
	cargas[oid] = rec
	if cargas.size() > 20000:
		for k in cargas.keys():
			if cargas[k].prox == null:
				cargas.erase(k)
	var ate = 0
	if int(rec.n) <= 0:
		ate = rec.prox
		var RZ = R().get("raio")
		if kind == "lumber" and RZ is Dictionary and RZ.get("item") and randf() < _f(RZ.get("chance"), 0.001):   # a árvore pode voltar atingida por raio
			queimadas[oid] = ate
			_limpar(queimadas, ag - 86400000)
	cx.ultColeta = ag
	if ate:   # o ponto sumiu para TODOS até a 1ª carga voltar
		for o in mundo.conexoes.values():
			Rede.avisar(o.id, "coleta:sumiu", {"oid": oid, "ate": ate})
	return {"item": it.id, "nome": I().get(it.id, {}).get("name", it.name), "qtd": q, "ate": ate, "restam": rec.n, "max": cfg.max, "prox": rec.prox, "dobro": dobro,
		"prof": xp_prof(c, prof, Coleta.xp_coleta(it)), "evento": {"t": "coletar", "tipo": kind, "item": it.id, "qtd": q}}

# os pontos sem carga agora (o jogo esconde): oid → quando volta a 1ª carga
func _coleta_sumidos(_m: Dictionary, _c: Dictionary, _cx: Dictionary, _dp: Array) -> Variant:
	var ag := agora()
	var out := {}
	for oid in cargas:
		var r: Dictionary = cargas[oid]
		if int(r.n) <= 0 and r.prox != null and int(r.prox) > ag:
			out[oid] = r.prox
	return {"sumidos": out}

# árvores do mapa atingidas por raio agora (já voltaram queimadas e ninguém coletou): oid → desde quando
func _coleta_raios(_m: Dictionary, _c: Dictionary, _cx: Dictionary, _dp: Array) -> Variant:
	var ag := agora()
	var out := {}
	for oid in queimadas:
		if int(queimadas[oid]) <= ag:
			out[oid] = queimadas[oid]
	return {"raios": out}

# árvore atingida por raio: tronco energizado — só a que o servidor sorteou, uma vez
func _coleta_raio(m: Dictionary, c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	var RZ = R().get("raio")
	var oid := str(m.get("oid", "")).left(80)
	if not RZ is Dictionary or not I().has(RZ.get("item")):
		return Recusa.new("Sem raio nos dados.")
	if oid == "":
		return Recusa.new("Ponto inválido.")
	var ag := agora()
	if not (queimadas.has(oid) and int(queimadas[oid]) <= ag):
		return Recusa.new("Não há tronco energizado aqui.")
	var pt := ponto(oid)
	if pt.is_empty() or not perto(cx, float(pt.x), float(pt.y), _f(CF().get("distanciaMaxPx"), 192)):
		return Recusa.new(suspeita(cx, "raio-longe", "tronco energizado longe demais"))
	if not janela(cx, "raio", int(_f(CF().get("raioPorHora"), 6)), 3600000):
		return Recusa.new(suspeita(cx, "raio-rapido", "troncos energizados demais por hora"))
	var e := dar(c, RZ.item, int(RZ.get("qtd", 1)))
	if e != "":
		return Recusa.new(e)
	queimadas.erase(oid)
	var ate := ag + int(_f(R().get("regrowMin"), 30) * 60000)
	cortados[oid] = ate
	_limpar(cortados, ag)
	return {"item": RZ.item, "nome": I()[RZ.item].name, "qtd": int(RZ.get("qtd", 1)), "ate": ate, "prof": xp_prof(c, "lenhador", _f(RZ.get("xp"), 40)),
		"evento": {"t": "coletar", "tipo": "raio", "item": RZ.item, "qtd": int(RZ.get("qtd", 1))}}

# ---------------------------------------------------------------- pesca
static func _carrega_peixe(c: Dictionary) -> int:
	return c.inventory.filter(func(s): return s is Dictionary and (I().get(s.id, {}).get("fish") or s.id == "ITM_PACOTE_v01")).size()

func _pesca_lancar(m: Dictionary, c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	var FF := F()
	var vara = c.get("equipment", {}).get("vara")
	var rod = I().get(vara) if vara else null
	if not rod is Dictionary:
		return Recusa.new("Equipe uma vara de pesca.")
	var lv := int(c.professions.get("pesca", {}).get("level", 1))
	if lv < int(rod.get("minPesca", 1)):
		return Recusa.new("%s exige Pesca Nv %d (você tem %d)." % [rod.name, int(rod.minPesca), lv])
	var sp = null
	for s in FF.get("spots", []):
		if s.get("id") == m.get("spot"):
			sp = s
	if sp == null:
		return Recusa.new("Ponto de pesca desconhecido.")
	if sp.get("env") == "Mar" and not cx.get("pos", {}).get("barco") and not cx.get("aBordo"):
		return Recusa.new("No mar só se pesca de barco. A pé, pesque nos lagos e rios.")
	var falta := Coleta.ferr_falta(R(), I(), vara, sp.get("minFishing", 1))
	if falta != "":
		return Recusa.new(falta)
	if lv < int(sp.get("minFishing", 1)):
		return Recusa.new("Este spot pede Pesca nível %d (você tem %d)." % [int(sp.minFishing), lv])
	if spots != null and not spots.aberto(sp.id):
		return Recusa.new("Este cardume está fechado (no mar use a Ração para Peixe) ou foi embora.")
	var porao: bool = _porao_peixe(cx) and c.get("boatFish", []).size() < int(FF.get("boat", 6))   # no Barco de Pesca (o servidor sabe o barco) o peixe vai para o porão
	var lago: bool = sp.get("env") != "Mar" and sp.species.any(func(id): return FF.get("fish", []).any(func(x): return x.id == id and x.get("material")))
	if not porao and not lago and _carrega_peixe(c) >= int(FF.get("personal", 1)):
		return Recusa.new("Você já carrega 1 pacote ou peixe (máximo). Guarde no transporte, no barco de pesca ou venda no porto.")
	var raio := (_f(sp.get("radius"), 6) + 3 + _f(CF().get("pesca", {}).get("folgaTiles"), 6)) * T()
	if not Coleta.lugares_spot(FF, sp).any(func(l): return perto(cx, _f(l[0]) * T(), _f(l[1]) * T(), raio)):
		return Recusa.new(suspeita(cx, "pesca-longe", "longe do ponto %s" % sp.id))
	if not janela(cx, "pesca", int(_f(CF().get("porMinuto"), 40)), 60000):
		return Recusa.new(suspeita(cx, "pesca-rapida", "pescarias demais por minuto"))
	var roll := Coleta.roll_fish(FF, sp, lv)
	cx.pesca = {"spot": sp.id, "peixe": roll.fish.id, "kg": roll.kg, "lv": roll.lv, "value": roll.value, "t": Time.get_ticks_msec()}
	return {"peixe": roll.fish.id, "kg": roll.kg, "lv": roll.lv, "value": roll.value}

func _pesca_fisgar(m: Dictionary, c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	var P = cx.get("pesca")
	var FF := F()
	if not P is Dictionary:
		return Recusa.new("Nenhum peixe na linha.")
	var ag := Time.get_ticks_msec()
	var PC: Dictionary = CF().get("pesca", {})
	if ag - int(P.t) > int(_f(PC.get("validadeMs"), 120000)):
		cx.pesca = null
		return Recusa.new("O peixe escapou (tempo demais).")
	if ag - int(P.t) < int(_f(PC.get("tempoMinMs"), 2000)):
		return Recusa.new(suspeita(cx, "pesca-rapida", "fisgou em %d ms" % (ag - int(P.t))))
	var fish = null
	for x in FF.get("fish", []):
		if x.id == P.peixe:
			fish = x
	if fish == null:
		return Recusa.new("Peixe desconhecido.")
	if fish.get("material"):   # peixe de LAGO = material de comida: empilha, sem kg/valor
		var e := dar(c, fish.itemId, 1)
		if e != "":
			return Recusa.new(e)
		cx.pesca = null
		return {"item": fish.itemId, "nome": fish.name, "raridade": fish.rarity, "material": true, "onde": "inv", "prof": xp_prof(c, "pesca", Coleta.xp_pesca(FF, fish.rarity)),
			"evento": {"t": "pescar", "item": fish.itemId, "raridade": fish.rarity, "kg": 0}}
	var tem_peixe := _carrega_peixe(c) >= int(FF.get("personal", 1))
	var livre: bool = c.inventory.any(func(s): return s == null)
	var onde := "inv"
	var meta := {"kg": P.kg, "value": P.value, "spot": P.spot}
	if tem_peixe or not livre:   # no Barco de Pesca o peixe vai para o porão
		if not _porao_peixe(cx) or c.get("boatFish", []).size() >= int(FF.get("boat", 6)):
			return Recusa.new("Sem espaço para o peixe (1 pacote ou peixe no personagem).")
		if not c.get("boatFish") is Array:
			c.boatFish = []
		c.boatFish.append({"id": fish.itemId, "qty": 1, "meta": meta})
		onde = "porao"
	else:
		var e2 := dar(c, fish.itemId, 1, meta)
		if e2 != "":
			return Recusa.new(e2)
	cx.pesca = null
	return {"item": fish.itemId, "nome": fish.name, "raridade": fish.rarity, "kg": P.kg, "value": P.value, "onde": onde, "prof": xp_prof(c, "pesca", Coleta.xp_pesca(FF, fish.rarity)),
		"evento": {"t": "pescar", "item": fish.itemId, "raridade": fish.rarity, "kg": P.kg}}

func _pesca_perder(_m: Dictionary, _c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	cx.pesca = null
	return {}

# ---------------------------------------------------------------- fazenda: estado no servidor
static func garantir_fazenda(c: Dictionary) -> void:
	if not c.get("fazendaSrv") is Dictionary:
		c.fazendaSrv = {}
	if not c.fazendaSrv.get("plantas") is Dictionary:
		c.fazendaSrv.plantas = {}
	if not c.fazendaSrv.get("animais") is Dictionary:
		c.fazendaSrv.animais = {}

# onde está a planta/o animal: no próprio personagem ou no de quem plantou (fazenda autorizada, plantação pública) e está online
func achar(cx: Dictionary, c: Dictionary, grupo: String, chave: String) -> Dictionary:
	if c.fazendaSrv[grupo].has(chave):
		return {"dono": null, "rec": c.fazendaSrv[grupo][chave]}
	for o in mundo.conexoes.values():
		if o != cx and o.get("ch") is Dictionary and o.ch.get("fazendaSrv", {}).get(grupo, {}).has(chave):
			return {"dono": o, "rec": o.ch.fazendaSrv[grupo][chave]}
	return {}

func fazenda_de(c: Dictionary, fid) -> Variant:
	for h in c.get("homes", []):
		if h is Dictionary and h.get("id") == fid:
			return h
	for o in mundo.conexoes.values():
		if o.get("ch") is Dictionary:
			for h in o.ch.get("homes", []):
				if h is Dictionary and h.get("id") == fid:
					return h
	return null

func lugar_canteiro(c: Dictionary, fid: String, key: String) -> Variant:   # posição (px) do canteiro, ou Recusa
	var p := key.split(",")
	if p.size() != 2 or not p[0].is_valid_int() or not p[1].is_valid_int():
		return Recusa.new("Canteiro inválido.")
	var i := int(p[0])
	var j := int(p[1])
	if fid == "PUBLICO":
		return Vector2((i + .5) * T(), (j + .5) * T())
	var h = fazenda_de(c, fid)
	if h == null:
		return Recusa.new("Fazenda desconhecida.")
	return Vector2((float(h.x) + i + .5) * T(), (float(h.y) + j + .5) * T())

func conferir_perto(cx: Dictionary, pos: Vector2, tipo: String) -> String:
	if not perto(cx, pos.x, pos.y, _f(CF().get("fazenda", {}).get("distanciaMaxPx"), 224)):
		return suspeita(cx, tipo, "longe demais (%s px)" % _dist(cx, pos.x, pos.y))
	return ""

func _folga() -> float:
	return _f(CF().get("fazenda", {}).get("folgaMs"), 3000)

func pronta(rec: Dictionary, cr: Dictionary, ag: int) -> bool:
	if rec.get("readyAt"):
		return true
	var need := 1 if rec.get("colhida") else int(cr.get("water", 1))
	var v := _f(rec.get("vel"), 1) if _f(rec.get("vel"), 1) > 1 else 1.0
	var etapa := Coleta.etapa_ms(cr, Combate._b(rec.get("colhida"))) / v
	if int(rec.get("regas", 0)) >= need and rec.get("ultRega") and ag - int(rec.ultRega) >= etapa - _folga():
		rec.readyAt = int(rec.ultRega) + int(etapa)
		return true
	return false

func raio_fazenda(rec: Dictionary, cr: Dictionary, ag: int) -> bool:
	if not cr.get("arvore") or not R().get("raio", {}).get("item"):
		return false
	if rec.get("raio"):
		return true
	if not pronta(rec, cr, ag):
		return false
	if rec.get("raioCiclo") != rec.readyAt:
		rec.raioCiclo = rec.readyAt
		rec.raio = randf() < _f(R().raio.get("chanceFazenda"), 0.01)
	return Combate._b(rec.raio)

func crescer_animal(rec: Dictionary, ag: int) -> void:   # filhote alimentado cresce (growFarm do jogo)
	var d = AN().get("farm", {}).get(rec.cid)
	if not d is Dictionary or not d.get("growsInto") or not _f(rec.get("food")) > 0:
		return
	if not rec.get("growT"):
		rec.growT = rec.get("t", ag)
	if ag - int(rec.growT) >= _f(d.get("growMinutes"), 20) * 60000 - _folga():
		rec.food = int(rec.food) - 1
		rec.cid = d.growsInto
		rec.t = ag
		rec.growT = null

func vel_missao(c: Dictionary, tipo: String) -> float:   # tutorial: o maior fator das missões aceitas (RegrasMissoes.acelera)
	var v := 1.0
	var aceitas: Dictionary = c.get("missoesSrv", {}).get("aceitas", {}) if c.get("missoesSrv") is Dictionary else {}
	for q in D().get("quests", {}).get("quests", []):
		if aceitas.has(q.get("id")) and q.get("acelera") is Dictionary:
			v = maxf(v, _f(q.acelera.get(tipo), 1))
	return v

func _ritmo(cx: Dictionary) -> String:
	return "" if janela(cx, "fazenda", int(_f(CF().get("fazenda", {}).get("acoesPorMinuto"), 90)), 60000) else suspeita(cx, "fazenda-rapida", "ações de fazenda demais por minuto")

func _planta(cx: Dictionary, c: Dictionary, m: Dictionary) -> Variant:   # { k, a, pos, cr } ou Recusa
	var fid := str(m.get("fazenda", ""))
	var key := str(m.get("key", ""))
	var k := "%s|%s" % [fid, key]
	var a := achar(cx, c, "plantas", k)
	if a.is_empty():
		return Recusa.new("Não há planta aqui.")
	var pos = lugar_canteiro(c, fid, key)
	if pos is Recusa:
		return pos
	var lg := conferir_perto(cx, pos, "fazenda-longe")
	if lg != "":
		return Recusa.new(lg)
	var cr = FA().get("crops", {}).get(a.rec.get("crop"))
	if not cr is Dictionary:
		return Recusa.new("Planta desconhecida.")
	return {"k": k, "a": a, "fid": fid, "cr": cr}

# muda a planta (no próprio personagem já na cópia; na de outro jogador online, depois que deu certo)
func _mudar_planta(a: Dictionary, k: String, c: Dictionary, dp: Array, f: Callable) -> void:
	if a.dono:
		var o: Dictionary = a.dono
		dp.append(func():
			var pl: Dictionary = o.ch.get("fazendaSrv", {}).get("plantas", {})
			f.call(pl)
			o.sujo = true)
	else:
		f.call(c.fazendaSrv.plantas)

func _fazenda_plantar(m: Dictionary, c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	var FF := FA()
	var fid := str(m.get("fazenda", ""))
	var key := str(m.get("key", ""))
	var cr = FF.get("crops", {}).get(m.get("crop"))
	if not cr is Dictionary:
		return Recusa.new("Planta desconhecida.")
	var pos = lugar_canteiro(c, fid, key)
	if pos is Recusa:
		return pos
	var lg := conferir_perto(cx, pos, "fazenda-longe")
	if lg != "":
		return Recusa.new(lg)
	var PR: String = cr.get("prof", "agricultura")
	var lv := int(c.professions.get(PR, {}).get("level", 1))
	if int(cr.get("level", 1)) > lv and not (m.admin and m.get("liberado")):
		return Recusa.new("%s exige %s Nv %d (você: %d)." % [cr.name, PR, int(cr.level), lv])
	var k := "%s|%s" % [fid, key]
	var ag := agora()
	var ja := achar(cx, c, "plantas", k)
	if not ja.is_empty():
		var jc = FF.crops.get(ja.rec.get("crop"), cr)
		var perdida: bool = ja.rec.get("readyAt") and not jc.get("cargas") and ag - int(ja.rec.readyAt) > _f(FF.get("decay", {}).get("lostCycles"), 4) * Coleta.ciclo(jc)
		if not perdida:
			return Recusa.new(suspeita(cx, "fazenda-ocupado", "canteiro %s já plantado" % k))
	var rt := _ritmo(cx)
	if rt != "":
		return Recusa.new(rt)
	if not Regras.tirar(c.inventory, cr.seed, 1):
		return Recusa.new("Você não tem sementes. Compre com o Mestre de Obras na vila.")
	c.fazendaSrv.plantas[k] = {"crop": m.crop, "t0": ag, "regas": 0, "ultRega": 0, "colhida": false, "readyAt": null, "late": false}
	var v := vel_missao(c, "fazenda")
	if v > 1:
		c.fazendaSrv.plantas[k].vel = v
	return {"crop": m.crop, "semente": cr.seed, "evento": {"t": "fazenda", "acao": "plantar", "crop": m.crop, "arvore": Combate._b(cr.get("arvore"))}}

func _fazenda_regar(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var P = _planta(cx, c, m)
	if P is Recusa:
		return P
	var FF := FA()
	var a: Dictionary = P.a
	var cr: Dictionary = P.cr
	var balde = FF.get("agua", {}).get("balde")
	if balde and not Regras.contar(c.inventory, balde):
		return Recusa.new("Você precisa de um Balde de Água para regar (Vendedor da Fazenda ou Mestre de Obras).")
	var ag := agora()
	var vel := _f(a.rec.get("vel"), 1) if _f(a.rec.get("vel"), 1) > 1 else 1.0
	var etapa := Coleta.etapa_ms(cr, Combate._b(a.rec.get("colhida"))) / vel
	if pronta(a.rec, cr, ag):
		return Recusa.new("Está pronta: é só colher.")
	if int(a.rec.get("regas", 0)) > 0 and a.rec.get("ultRega") and ag - int(a.rec.ultRega) < etapa - _folga() and not a.rec.get("colhida"):
		return Recusa.new(suspeita(cx, "fazenda-rapida", "regou de novo antes de secar (%s)" % P.k))
	var rt := _ritmo(cx)
	if rt != "":
		return Recusa.new(rt)
	var atraso := _f(FF.get("atrasoRegaMin"), 5) * 60000
	var late: bool = a.rec.get("ultRega") and ag - (int(a.rec.ultRega) + etapa) > atraso
	var k: String = P.k
	_mudar_planta(a, k, c, dp, func(pl):
		var rec = pl.get(k)
		if rec is Dictionary:
			if late:
				rec.late = true
			rec.regas = int(rec.get("regas", 0)) + 1
			rec.ultRega = ag)
	return {"crop": a.rec.crop, "evento": {"t": "fazenda", "acao": "regar", "crop": a.rec.crop}}

func _fazenda_colher(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var P = _planta(cx, c, m)
	if P is Recusa:
		return P
	var FF := FA()
	var a: Dictionary = P.a
	var cr: Dictionary = P.cr
	var k: String = P.k
	var ag := agora()
	var cyc := Coleta.ciclo(cr)
	var DC: Dictionary = FF.get("decay", {"keepCycles": 2, "lostCycles": 4})
	if cr.get("cargas") and a.rec.get("colhida") and not a.rec.get("readyAt"):
		a.rec.readyAt = a.rec.get("ultRega") if a.rec.get("ultRega") else a.rec.get("t0", ag)
	if not pronta(a.rec, cr, ag):
		return Recusa.new(suspeita(cx, "fazenda-cedo", "colheu %s antes de crescer" % k))
	if not cr.get("cargas") and ag - int(a.rec.readyAt) > _f(DC.get("lostCycles"), 4) * cyc:
		return Recusa.new("%s se perdeu (ficou tempo demais sem colher)." % cr.name)
	var rt := _ritmo(cx)
	if rt != "":
		return Recusa.new(rt)
	if raio_fazenda(a.rec, cr, ag):   # o raio caiu neste ciclo: no lugar do fruto, o tronco energizado
		var rr: Dictionary = a.rec
		_mudar_planta(a, k, c, dp, func(pl):
			if pl.get(k) is Dictionary:
				pl[k].readyAt = rr.readyAt
				pl[k].raioCiclo = rr.get("raioCiclo")
				pl[k].raio = rr.get("raio"))
		return {"raio": true, "crop": a.rec.crop}
	var PR: String = cr.get("prof", "agricultura")
	var lv := int(c.professions.get(PR, {}).get("level", 1))
	if cr.get("cargas") and P.fid == "PUBLICO":
		return Recusa.new("%s plantada fora da fazenda não dá fruto: só dá para cortar a madeira." % cr.name)
	if cr.get("cargas"):   # frutífera madura: frutos pelas cargas
		var cfg := Coleta.cargas_de(R(), cr.get("level", 1))
		var fr := Coleta.cargas_agora(a.rec.frutos.duplicate() if a.rec.get("frutos") is Dictionary else null, cfg, ag)
		if int(fr.n) <= 0:
			return {"erro": "%s está sem frutos — o próximo nasce em %d min." % [cr.name, maxi(1, ceili((float(fr.prox) - ag) / 60000.0))], "ate": fr.prox}
		var q := Coleta.qtd_golpe(Coleta.chance_dobro(R(), I(), lv, null, cr.get("level", 1), Combate.bonus_comida(c.get("buffsServidor"), "coleta", ag)))
		Coleta.gastar_carga(fr, cfg, ag)
		var e := dar(c, cr.harvest, q)
		if e != "":
			return Recusa.new(e)
		var pronto = a.rec.readyAt
		_mudar_planta(a, k, c, dp, func(pl):
			if pl.get(k) is Dictionary:
				pl[k].frutos = {"n": fr.n, "prox": fr.prox}
				if not pl[k].get("readyAt"):
					pl[k].readyAt = pronto
				pl[k].colhida = false)
		return {"crop": a.rec.crop, "item": cr.harvest, "qtd": q, "frutos": true, "restam": fr.n, "max": cfg.max, "prox": fr.prox, "prof": xp_prof(c, PR, _f(cr.get("xpCarga"), 10)),
			"evento": {"t": "fazenda", "acao": "colher", "crop": a.rec.crop, "item": cr.harvest, "qtd": q}}
	var rot: bool = ag - int(a.rec.readyAt) > _f(DC.get("keepCycles"), 2) * cyc
	var q2 := Coleta.qtd_colheita(R(), FF, cr, lv, rot)
	var e2 := dar(c, cr.harvest, q2)
	if e2 != "":
		return Recusa.new(e2)
	var volta := Coleta.semente_volta(FF, cr, Combate._b(a.rec.get("late")))
	if volta:
		if Regras.cabe(D(), c.inventory, cr.seed, 1):
			Regras.por(D(), c.inventory, cr.seed, 1)
		else:
			volta = false
	var rec0: Dictionary = a.rec
	_mudar_planta(a, k, c, dp, func(pl):
		if cr.get("perene"):
			pl[k] = {"crop": rec0.crop, "t0": rec0.get("t0"), "regas": 0, "ultRega": 0, "colhida": true, "readyAt": null, "late": false}
		else:
			pl.erase(k))
	return {"crop": a.rec.crop, "item": cr.harvest, "qtd": q2, "semente": volta, "rot": rot, "prof": xp_prof(c, PR, Coleta.xp_colheita(cr, q2)),
		"evento": {"t": "fazenda", "acao": "cortar" if cr.get("corte") else "colher", "crop": a.rec.crop, "item": cr.harvest, "qtd": q2}}

# cortar a frutífera madura: dá a madeira do nível dela e a árvore some
func _fazenda_cortarFruta(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var P = _planta(cx, c, m)
	if P is Recusa:
		return P
	var a: Dictionary = P.a
	var cr: Dictionary = P.cr
	var k: String = P.k
	if not cr.get("cargas") or not cr.get("madeira") or not I().has(cr.madeira):
		return Recusa.new("Essa planta não dá madeira.")
	if not a.rec.get("colhida") and not a.rec.get("frutos") and not pronta(a.rec, cr, agora()):
		return Recusa.new("%s ainda está crescendo." % cr.name)
	var rt := _ritmo(cx)
	if rt != "":
		return Recusa.new(rt)
	var y: Array = cr.get("madeiraQtd", [2, 4])
	var q := int(y[0]) + randi() % (int(y[1]) - int(y[0]) + 1)
	var e := dar(c, cr.madeira, q)
	if e != "":
		return Recusa.new(e)
	_mudar_planta(a, k, c, dp, func(pl): pl.erase(k))
	return {"crop": a.rec.crop, "item": cr.madeira, "nome": I()[cr.madeira].name, "qtd": q, "prof": xp_prof(c, "lenhador", _f(cr.get("xpCarga"), 10)),
		"evento": {"t": "fazenda", "acao": "cortar", "crop": a.rec.crop, "item": cr.madeira, "qtd": q}}

func _fazenda_arrancar(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var k := "%s|%s" % [str(m.get("fazenda", "")), str(m.get("key", ""))]
	var a := achar(cx, c, "plantas", k)
	if a.is_empty():
		return {"semMudar": true}
	_mudar_planta(a, k, c, dp, func(pl): pl.erase(k))
	return {}

# a árvore ficou pronta (fim do ciclo): o servidor diz se o raio caiu nela (sorteia uma vez por ciclo)
func _fazenda_ciclo(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var k := "%s|%s" % [str(m.get("fazenda", "")), str(m.get("key", ""))]
	var a := achar(cx, c, "plantas", k)
	if a.is_empty():
		return Recusa.new("Não há planta aqui.")
	var cr = FA().get("crops", {}).get(a.rec.get("crop"))
	if not cr is Dictionary or not cr.get("arvore"):
		return {"raio": false}
	var raio := raio_fazenda(a.rec, cr, agora())
	var rr: Dictionary = a.rec
	_mudar_planta(a, k, c, dp, func(pl):
		if pl.get(k) is Dictionary:
			pl[k].readyAt = rr.get("readyAt")
			pl[k].raioCiclo = rr.get("raioCiclo")
			pl[k].raio = rr.get("raio"))
	return {"raio": raio, "crop": a.rec.crop}

func _fazenda_raio(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var RZ = R().get("raio")
	var P = _planta(cx, c, m)
	if P is Recusa:
		return Recusa.new("Não há árvore aqui.") if P.msg == "Não há planta aqui." else P
	var cr: Dictionary = P.cr
	if not cr.get("arvore") or not RZ is Dictionary or not RZ.get("item"):
		return Recusa.new("Isso não é uma árvore.")
	if not raio_fazenda(P.a.rec, cr, agora()):
		return Recusa.new("O raio não caiu nessa árvore.")
	if not janela(cx, "raio", int(_f(CF().get("raioPorHora"), 6)), 3600000):
		return Recusa.new(suspeita(cx, "raio-rapido", "troncos energizados demais por hora"))
	var e := dar(c, RZ.item, int(RZ.get("qtd", 1)))
	if e != "":
		return Recusa.new(e)
	var k: String = P.k
	_mudar_planta(P.a, k, c, dp, func(pl): pl.erase(k))
	return {"item": RZ.item, "nome": I().get(RZ.item, {}).get("name"), "qtd": int(RZ.get("qtd", 1)), "prof": xp_prof(c, "lenhador", _f(RZ.get("xp"), 40))}

# ---------------------------------------------------------------- fazenda: animais
func _perto_casa(cx: Dictionary, h) -> bool:
	if not h is Dictionary:
		return true
	var sz := float(h.get("size", 0))
	return perto(cx, (float(h.x) + sz / 2) * T(), (float(h.y) + sz / 2) * T(), (sz / 2 + 2) * T() * 1.5)

func _mudar_animal(a: Dictionary, id: String, c: Dictionary, dp: Array, f: Callable) -> void:
	if a.dono:
		var o: Dictionary = a.dono
		dp.append(func():
			var r2 = o.ch.get("fazendaSrv", {}).get("animais", {}).get(id)
			if r2 is Dictionary:
				f.call(r2)
			o.sujo = true)
	else:
		f.call(c.fazendaSrv.animais[id])

func _fazenda_soltar(m: Dictionary, c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	var def = I().get(m.get("item"))
	if not def is Dictionary or def.get("use") != "placeAnimal" or not AN().get("farm", {}).has(def.get("animal")):
		return Recusa.new("Isso não é um animal.")
	var id := str(m.get("id", ""))
	if not RegEx.create_from_string("^A[a-z0-9]{1,20}$").search(id) or c.fazendaSrv.animais.has(id):
		return Recusa.new("Animal inválido.")
	var h = fazenda_de(c, m.get("fazenda"))
	if h == null:
		return Recusa.new("Solte o animal dentro de uma fazenda.")
	if not _perto_casa(cx, h):
		return Recusa.new(suspeita(cx, "fazenda-longe", "soltou animal longe da fazenda"))
	var mx := int(_f(FA().get("cercado", {}).get("maxAnimais"), 6))
	if c.fazendaSrv.animais.size() >= mx:
		return Recusa.new("Limite de %d animais por enquanto." % mx)
	var d: Dictionary = AN().farm[def.animal]
	var lv := int(c.professions.get("criacao", {}).get("level", 1))
	if lv < int(d.get("nivel", 1)):
		return Recusa.new("%s pede Criação Nv %d (você tem %d)." % [d.name, int(d.nivel), lv])
	if not Regras.tirar(c.inventory, m.item, 1):
		return Recusa.new("Você não tem esse animal.")
	c.fazendaSrv.animais[id] = {"cid": def.animal, "food": 0, "t": agora(), "growT": null, "home": h.id}
	return {"id": id, "cid": def.animal}

func _fazenda_alimentar(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var id := str(m.get("id", ""))
	var a := achar(cx, c, "animais", id)
	if a.is_empty():
		return Recusa.new("Animal desconhecido.")
	var FD: Dictionary = AN().get("feeding", {"cycles": 3})
	var crops: Array = FA().get("crops", {}).values().map(func(x): return x.get("harvest"))
	if not m.get("item") in FD.get("items", []) and not (FD.get("anyCrop") and m.get("item") in crops):
		return Recusa.new("Isso não serve de alimento.")
	if not _perto_casa(cx, fazenda_de(c, a.rec.get("home")) if a.rec.get("home") else null):
		return Recusa.new(suspeita(cx, "fazenda-longe", "alimentou animal longe da fazenda"))
	var rt := _ritmo(cx)
	if rt != "":
		return Recusa.new(rt)
	if not Regras.tirar(c.inventory, m.item, 1):
		return Recusa.new("Você não tem esse alimento.")
	var fav: bool = AN().get("farm", {}).get(a.rec.cid, {}).get("favorita") == m.item
	var ciclos := int(_f(FD.get("cycles"), 3) * (_f(FD.get("favoritaMult"), 2) if fav else 1.0))
	var ag := agora()
	var food0 := int(_f(a.rec.get("food")))
	_mudar_animal(a, id, c, dp, func(rec):
		crescer_animal(rec, ag)
		rec.food = int(_f(rec.get("food"))) + ciclos
		rec.t = ag
		if AN().get("farm", {}).get(rec.cid, {}).get("growsInto") and not rec.get("growT"):
			rec.growT = ag)
	return {"id": id, "food": food0 + ciclos if a.dono else c.fazendaSrv.animais[id].food, "favorita": fav, "prof": xp_prof(c, "criacao", 3)}

func _fazenda_produto(m: Dictionary, c: Dictionary, cx: Dictionary, dp: Array) -> Variant:
	var id := str(m.get("id", ""))
	var a := achar(cx, c, "animais", id)
	if a.is_empty():
		return Recusa.new("Animal desconhecido.")
	var ag := agora()
	var rec: Dictionary = a.rec.duplicate(true)
	crescer_animal(rec, ag)
	var d = AN().get("farm", {}).get(rec.cid)
	if not d is Dictionary or not d.get("product") or not I().has(d.product):
		return Recusa.new("Esse animal não dá produto.")
	if not _perto_casa(cx, fazenda_de(c, rec.get("home")) if rec.get("home") else null):
		return Recusa.new(suspeita(cx, "fazenda-longe", "pegou produto longe da fazenda"))
	if not _f(rec.get("food")) > 0:
		return Recusa.new(suspeita(cx, "fazenda-cedo", "%s sem alimento" % d.name))
	if ag - int(rec.t) < _f(d.get("minutes")) * 60000 / vel_missao(c, "animal") - _folga():
		return Recusa.new(suspeita(cx, "fazenda-cedo", "%s ainda não produziu" % d.name))
	var rt := _ritmo(cx)
	if rt != "":
		return Recusa.new(rt)
	var q: int = int(d.qtd[0]) + randi() % (int(d.qtd[1]) - int(d.qtd[0]) + 1) if d.get("qtd") is Array else 1
	var e := dar(c, d.product, q)
	if e != "":
		return Recusa.new(e)
	var extras := []
	if d.get("pena") and I().has(d.pena) and randf() < _f(d.get("penaChance")):
		if dar(c, d.pena, 1) == "":
			extras.append({"item": d.pena, "nome": I()[d.pena].name, "qtd": 1})
	var ES = AN().get("farmEsterco")
	if ES is Dictionary and ES.get("item") and I().has(ES.item) and randf() < minf(1, _f(ES.get("chance")) * vel_missao(c, "esterco")):
		if dar(c, ES.item, 1) == "":
			extras.append({"item": ES.item, "nome": I()[ES.item].name, "qtd": 1})
	_mudar_animal(a, id, c, dp, func(r2):
		r2.merge(rec, true)
		r2.food = maxi(0, int(_f(r2.get("food"))) - 1)
		r2.t = ag)
	return {"id": id, "item": d.product, "nome": I()[d.product].name, "qtd": q, "extras": extras, "prof": xp_prof(c, "criacao", 8 + roundi(_f(d.get("nivel"), 1) / 2)),
		"evento": {"t": "animal", "item": d.product}}

# abate do animal ADULTO da fazenda → a carne dele e às vezes esterco; o animal sai da fazenda
func _fazenda_abater(m: Dictionary, c: Dictionary, cx: Dictionary, _dp: Array) -> Variant:
	var id := str(m.get("id", ""))
	var rec = c.fazendaSrv.animais.get(id)
	if not rec is Dictionary:
		return Recusa.new("Só dá para abater um animal seu.")
	var d = AN().get("farm", {}).get(rec.cid)
	if not d is Dictionary:
		return Recusa.new("Animal desconhecido.")
	if d.get("growsInto") and not d.get("carne"):
		return Recusa.new("Filhote não é abatido: espere ele crescer.")
	if not d.get("carne") or not I().has(d.carne):
		return Recusa.new("Esse animal não dá carne.")
	if not _perto_casa(cx, fazenda_de(c, rec.get("home")) if rec.get("home") else null):
		return Recusa.new(suspeita(cx, "fazenda-longe", "abateu animal longe da fazenda"))
	var q: int = int(d.carneQtd[0]) + randi() % (int(d.carneQtd[1]) - int(d.carneQtd[0]) + 1) if d.get("carneQtd") is Array else 1
	var e := dar(c, d.carne, q)
	if e != "":
		return Recusa.new(e)
	var extras := []
	var ES = AN().get("farmEsterco")
	if ES is Dictionary and ES.get("item") and I().has(ES.item) and randf() < _f(ES.get("chance")):
		if dar(c, ES.item, 1) == "":
			extras.append({"item": ES.item, "nome": I()[ES.item].name, "qtd": 1})
	c.fazendaSrv.animais.erase(id)
	return {"id": id, "item": d.carne, "nome": I()[d.carne].name, "qtd": q, "extras": extras, "prof": xp_prof(c, "criacao", 10 + int(_f(d.get("nivel"), 1))),
		"evento": [{"t": "animal", "item": d.carne}, {"t": "abater", "item": d.carne, "alvo": rec.cid}]}

# navegando no próprio barco de pesca (barcos3.tipos[].porao.tipo == "peixe"): o peixe pode ir para o porão
static func _porao_peixe(cx: Dictionary) -> bool:
	if not cx.get("noBarco") or not cx.get("ch") is Dictionary:
		return false
	return Dados.tabelas.get("game", {}).get("barcos3", {}).get("tipos", {}).get(NavalServidor.tipo3(cx.ch), {}).get("porao", {}).get("tipo") == "peixe"
