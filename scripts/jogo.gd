extends Node
## Estado do jogador: mochila, equipamento, talentos, banco, mercado, missões e salvamento.

signal mudou            ## qualquer coisa da mochila/equipamento
signal aviso(texto, cor)
signal ganhou(item, n)
signal talento_subiu(nome, nivel)
signal missao_mudou

const ARQ := "user://ferrovento_%d.json"
var vaga := 0
var nome := "Viajante"
var visual := {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": false, "pele": 1}
var reis := 80.0
var mochila: Array = []
var bancos := {}           ## um cofre por cidade
var banco: Array:
	get:
		if not bancos.has(cidade_aqui()): bancos[cidade_aqui()] = []
		return bancos[cidade_aqui()]
	set(v): bancos[cidade_aqui()] = v
var zona := "porto_ipe"    ## mapa onde o personagem está
var cidade := "porto_ipe"  ## última cidade: é para lá que se volta
var visitadas: Array = ["porto_ipe"]
var vistas := {"porto_ipe": 1}   ## mapas já pisados
var chega := ""            ## lado por onde se entra no mapa (C = praça)
var rumo := ""             ## destino marcado no mapa do continente
var renome := {}
var avisou_mortal := false
var viajando := false      ## a cena recarregou por causa de uma viagem
var leva := {}             ## o que atravessa a viagem: energia, estados, montado
func cidade_aqui() -> String: return Mundo.zona.id if Mundo.eh_cidade() else cidade
func tumulo_aqui() -> bool: return not tumulo.is_empty() and tumulo.get("zona", "porto_ipe") == Mundo.zona.get("id", "porto_ipe")
var equip := {}
var talentos := {}
var escolha := {}          ## linha de arma -> [q, w]
var missao := 0
var missao_n := 0
var contratos: Array = []
var mercado := {}          ## chave -> fator de preço (1 = normal)
var primeira := "espada"
var no_pouso := false
var tempo := 0.32          ## hora do dia 0..1
var dia := 1
var lugar := [0.0, 9.0]
var vida_salva := -1.0
var tumulo := {}
var opcoes := {"musica": 0.6, "sons": 0.8, "sombras": true, "grama": true, "escala": 1.0, "fps": 60, "nomes": true, "efeitos": 1.0, "auto": true, "ajuste": 0}
var contagem := {"mortes": 0, "abates": 0, "coletas": 0, "chefes": 0, "segundos": 0.0}
var montado := false
var sitio := {"nv": 0, "lotes": [], "currais": [], "ajuda": []}
var arena := 0             ## rivais vencidos em ordem
var feitos: Array = []
var chefes := {}
var foco := [1000.0, 0.0]  ## [quanto há, quando foi medido]: enche 1000 por dia, gasta no refino e na criação para sobrar mais material
var usa_foco := false
var temporada := {"id": "", "p": 0, "pegou": []}   ## desafio do mês
var visto_fim := false
signal sitio_mudou
var jogando := false

func _ready() -> void:
	ler_opcoes(); for x in [mudou, missao_mudou, sitio_mudou]: x.connect(func(): sujo = true)
	talento_subiu.connect(func(_a, _b): sujo = true); ganhou.connect(func(_a, _b): sujo = true)

func novo(n: String, v: Dictionary) -> void:
	nome = n; visual = v; reis = 80.0; mochila = []; bancos = {}; zona = "porto_ipe"; cidade = "porto_ipe"; visitadas = ["porto_ipe"]; vistas = {"porto_ipe": 1}; chega = ""; rumo = ""; renome = {}; avisou_mortal = false; leva = {}; talentos = {}; escolha = {}; missao = 0; missao_n = 0; mercado = {}; tempo = 0.32; dia = 1; lugar = [0.0, 9.0]; vida_salva = -1.0; tumulo = {}
	contagem = {"mortes": 0, "abates": 0, "coletas": 0, "chefes": 0, "segundos": 0.0}; foco = [FOCO_MAX, 0.0]; usa_foco = false; temporada = {"id": mes(), "p": 0, "pegou": []}; arena = 0; feitos = []; chefes = {}; visto_fim = false; sitio = {"nv": 0, "lotes": [], "currais": [], "ajuda": []}
	equip = {"arma": it("espada_a", 1), "peito": it("peito_couro", 1), "pes": it("pes_couro", 1)}
	por("comida", 1, 3); por("pocao_vida", 1, 3); novos_contratos()

func it(id: String, t: int, e := 0, q := 0) -> Dictionary: return {"id": id, "t": t, "e": e, "q": q, "n": 1}

const FOCO_MAX := 1000.0
func foco_agora() -> float: return clampf(float(foco[0]) + maxf(0.0, agora() - float(foco[1])) / 86.4, 0.0, FOCO_MAX) if float(foco[1]) > 0 else FOCO_MAX
func custo_foco(t: int, ofi: String, criar_ := false) -> float: return (12.0 if criar_ else 2.0) * pow(1.28, t - 1) / (1.0 + 0.03 * niv(ofi))
func gasta_foco(c: float) -> bool:   ## devolve se havia foco para este trabalho
	if not usa_foco or foco_agora() < c: return false
	foco = [foco_agora() - c, agora()]; return true
const PASSOS := [100, 250, 500, 900, 1400, 2000, 2800, 3800, 5000, 6500, 8200, 10000]
const VALE := {"matar": 1, "coletar": 1, "refinar": 1, "criar": 6, "masmorra": 40, "fenda": 30, "arena": 25, "chefe": 80, "contrato": 40, "lavoura": 8, "bau": 6, "frete": 5, "encantar": 10}
func mes() -> String: var d := Time.get_date_dict_from_system(); return "%04d-%02d" % [d.year, d.month]
func confere_mes() -> void: if temporada.get("id", "") != mes(): temporada = {"id": mes(), "p": 0, "pegou": []}
func nivel_premio() -> int: return clampi(int(equip.arma.t) if equip.has("arma") else 1, 2, 8)
func premio(k: int) -> Array:   ## [réis, [material, quantos], ...] do passo k
	var t := nivel_premio(); return [int((60 + 45 * k) * pow(1.75, t - 1)), ["essencia", 2 + k], ["reliquia", 1 + k / 4] if k % 3 == 2 else ["barra", 4 + 2 * k]]
func pega_premio(k: int) -> bool:
	confere_mes(); if temporada.p < PASSOS[k] or temporada.pegou.has(k): return false
	var p := premio(k); if mochila.size() + p.size() - 1 > vagas(): aviso.emit("Mochila cheia", Color("ff8a6a")); Som.toca("erro"); return false
	temporada.pegou.append(k); reis += p[0]; for q in p.slice(1): var n := por(q[0], nivel_premio(), q[1]); ganhou.emit({"id": q[0], "t": nivel_premio()}, n)
	Som.toca("missao"); aviso.emit("Prêmio da temporada: +%s réis" % Dados.dinheiro(p[0]), Color("ffd76a")); mudou.emit(); return true
func pontua(t: String, n: int) -> void:
	if not VALE.has(t) or n <= 0: return
	confere_mes(); var a: int = temporada.p; temporada.p = a + VALE[t] * n
	for k in PASSOS.size(): if a < PASSOS[k] and temporada.p >= PASSOS[k]: aviso.emit("Temporada: prêmio %d liberado em Missões" % (k + 1), Color("ffd76a")); Som.toca("nivel")
func leva_carga() -> bool: return mochila.any(func(i): return i.id == "carga")
func vagas() -> int:
	var v := 32
	if equip.has("bolsa"): v += 4 * int(equip.bolsa.t)
	if equip.has("montaria"): v += int(Dados.MONTARIAS[equip.montaria.id][3])
	return v

## põe na mochila; devolve quanto coube
func por(id: String, t: int, n := 1, e := 0, q := 0, onde = null) -> int:
	var l: Array = mochila if onde == null else onde
	var lim := vagas() if onde == null else 96
	var falta := n
	if Dados.empilha(id):
		for i in l:
			if i.id == id and int(i.t) == t and int(i.n) < 999:
				var k: int = mini(falta, 999 - int(i.n)); i.n = int(i.n) + k; falta -= k
				if falta <= 0: break
		while falta > 0 and l.size() < lim: l.append({"id": id, "t": t, "e": 0, "q": 0, "n": mini(falta, 999)}); falta -= mini(falta, 999)
	else:
		while falta > 0 and l.size() < lim: l.append({"id": id, "t": t, "e": e, "q": q, "n": 1}); falta -= 1
	if n > falta: mudou.emit()
	return n - falta

func tem(id: String, t: int) -> int:
	var s := 0
	for i in mochila: if i.id == id and int(i.t) == t: s += int(i.n)
	return s

func tira(id: String, t: int, n: int) -> void:
	for k in range(mochila.size() - 1, -1, -1):
		var i: Dictionary = mochila[k]
		if i.id == id and int(i.t) == t and n > 0:
			var q: int = mini(n, int(i.n)); i.n = int(i.n) - q; n -= q
			if int(i.n) <= 0: mochila.remove_at(k)
	mudou.emit()

func pode(rec: Dictionary, t: int, vezes := 1) -> bool:
	for k in rec: if tem(k, t) < rec[k] * vezes: return false
	return true

# ---------------------------------------------------------------- talentos
func niv(k: String) -> int: return int(talentos.get(k, [0, 0])[0])
func xp(k: String, v: float) -> void:
	if k == "": return
	var a: Array = talentos.get(k, [0, 0.0])
	a[1] += v
	while a[0] < 50 and a[1] >= Dados.xp_para(a[0]): a[1] -= Dados.xp_para(a[0]); a[0] = int(a[0]) + 1; talentos[k] = a; talento_subiu.emit(k, a[0])
	talentos[k] = a

func pode_usar(i: Dictionary) -> bool:
	var k := Dados.talento_de(i.id)
	return k == "" or niv(k) >= Dados.PEDE[int(i.t)]

# ---------------------------------------------------------------- equipamento
func vaga_de(id: String) -> String:
	var t := Dados.tipo(id)
	return {"consumo": "comida" if id == "comida" or Itens.COMIDAS.has(id) else "pocao"}.get(t, t)

func equipar(k: int) -> bool:
	if k < 0 or k >= mochila.size(): return false
	var i: Dictionary = mochila[k]
	var s := vaga_de(i.id)
	if s == "material": return false
	if not pode_usar(i): aviso.emit("Precisa de talento %d para usar" % Dados.PEDE[int(i.t)], Color("ff8a6a")); Som.toca("erro"); return false
	if s == "mao2" and equip.has("arma") and duas_maos(equip.arma): aviso.emit("Sua arma ocupa as duas mãos", Color("ff8a6a")); Som.toca("erro"); return false
	mochila.remove_at(k)
	if equip.has(s):
		if Dados.empilha(i.id) and equip[s].id == i.id and int(equip[s].t) == int(i.t): i.n = int(i.n) + int(equip[s].n)
		else: mochila.insert(k, equip[s])
	equip[s] = i
	if s == "arma" and duas_maos(i) and equip.has("mao2"): mochila.append(equip.mao2); equip.erase("mao2")
	Som.toca("equipar"); mudou.emit(); confere_missao(); return true

func desequipar(s: String) -> void:
	if not equip.has(s): return
	var i: Dictionary = equip[s]
	equip.erase(s)
	if mochila.size() >= vagas(): equip[s] = i; aviso.emit("Mochila cheia", Color("ff8a6a")); return
	mochila.append(i); Som.toca("equipar"); mudou.emit()

func duas_maos(i: Dictionary) -> bool: return Dados.ARMAS[Dados.linha(i.id)].maos[Dados.var_de(i.id)] == 2

func habilidades() -> Dictionary:
	var h := {}
	if equip.has("arma"):
		var l := Dados.linha(equip.arma.id)
		var e: Array = escolha.get(l, [0, 0])
		h["Q"] = Dados.ARMAS[l].q[int(e[0])]; h["W"] = Dados.ARMAS[l].w[int(e[1])]; h["E"] = Dados.ARMAS[l].e[Dados.var_de(equip.arma.id)]; h["X"] = Dados.SUPREMAS[clampi(int(escolha.get("suprema", 0)), 0, Dados.SUPREMAS.size() - 1)]
	for s in [["cabeca", "D"], ["peito", "R"], ["pes", "F"]]: if equip.has(s[0]): h[s[1]] = Dados.HAB_ARM[equip[s[0]].id]
	return h

func forca_de(i: Dictionary) -> float: return Dados.forca(i) + 1.6 * niv(Dados.talento_de(i.id))

func numeros() -> Dictionary:
	var fa := 60.0
	var vida := 260.0
	var defesa := 0.0
	var dano := 0.0
	var en := 100.0
	var vel := 0.0
	if equip.has("arma"): fa = forca_de(equip.arma)
	for s in ["cabeca", "peito", "pes"]:
		if not equip.has(s): continue
		var f := forca_de(equip[s])
		var tp: String = equip[s].id.get_slice("_", 1)
		var p := 2.0 if s == "peito" else 1.0
		vida += Dados.corpo(f) * p * Dados.TIPOS_ARM[tp][4]; defesa += Dados.TIPOS_ARM[tp][3] * p * (0.75 + f / 1600.0)
		if tp == "pano": en += 14 * p; dano += 0.035 * p
		if tp == "couro": vel += 0.012 * p; dano += 0.02 * p
	var rec := 0.0; var cura := 0.0
	for s in ["mao2", "capa"]:
		if equip.has(s): var b := Dados.bonus(equip[s].id, int(equip[s].t)); vida += Dados.corpo(forca_de(equip[s])) * b[0]; defesa += b[1]; dano += b[2]; en += b[3]; vel += b[4]; rec += b[5]; cura += b[6]
	if equip.has("arma") and duas_maos(equip.arma): dano += 0.08
	var fm := fa
	var n := 1
	for s in ["cabeca", "peito", "pes"]: if equip.has(s): fm += forca_de(equip[s]); n += 1
	return {"vida": vida, "ataque": Dados.ataque(fa) * (1.0 + dano), "defesa": minf(defesa, 0.62), "energia": en, "vel": vel, "recarga": rec, "cura": cura, "forca": fm / n if n > 0 else 0.0}

# ---------------------------------------------------------------- mercado, oficina
func chave(i: Dictionary) -> String: return "%s|%s|%d|%d|%d" % [cidade_aqui(), i.id, i.t, i.get("e", 0), i.get("q", 0)]
## cada cidade tem o seu preço: o que ela produz sai barato, o resto varia um pouco
func fator_cidade(i: Dictionary, cid := "") -> float:
	if cid == "": cid = cidade_aqui()
	if i.id == "carga":
		var de: String = Dados.CIDADES.keys()[int(i.t) - 1]
		return 0.8 if de == cid else (1.0 + 0.13 * (Mundo.caminho_zonas(de, cid).size() - 1)) * (1.0 + 0.02 * nivel_renome(cid)) / 0.72
	var esp: String = Dados.CIDADES[cid].esp
	return (0.8 if i.id == esp else (0.86 if i.id == Dados.REFINO[esp] else 1.0)) * (0.92 + 0.16 * float(absi(hash(cid + i.id)) % 100) / 100.0)
func preco(i: Dictionary, compra: bool) -> int:
	var f: float = mercado.get(chave(i), 1.0) * fator_cidade(i)
	return maxi(1, int(round(Dados.valor(i) * f * (1.22 if compra else 0.72))))
func mexe_preco(i: Dictionary, n: int, compra: bool) -> void:
	var k := chave(i)
	var passo := 0.004 if Dados.empilha(i.id) else (0.012 if i.id == "carga" else 0.05)
	mercado[k] = clampf(float(mercado.get(k, 1.0)) * pow(1.0 + passo, n if compra else -n), 0.45, 2.4)
func vender(k: int, n: int) -> void:
	var i: Dictionary = mochila[k]
	n = mini(n, int(i.n))
	var s := 0.0
	var resto := n
	while resto > 0: var b: int = mini(resto, 20); s += preco(i, false) * b; mexe_preco(i, b, false); resto -= b
	reis += s; i.n = int(i.n) - n
	if int(i.n) <= 0: mochila.remove_at(k)
	Som.toca("moeda"); aviso.emit("+%s réis" % Dados.dinheiro(s), Color("ffd76a")); mudou.emit(); conta("vender", "", n)
	if i.id == "carga" and Dados.CIDADES.keys()[int(i.t) - 1] != cidade_aqui(): conta("frete", "", n); fama(n)
func comprar(i: Dictionary, n: int) -> bool:
	var p := preco(i, true) * n
	if reis < p: aviso.emit("Réis insuficientes", Color("ff8a6a")); Som.toca("erro"); return false
	var k := por(i.id, i.t, n, i.get("e", 0), i.get("q", 0))
	if k == 0: aviso.emit("Mochila cheia", Color("ff8a6a")); Som.toca("erro"); return false
	reis -= preco(i, true) * k; mexe_preco(i, k, true); Som.toca("moeda"); mudou.emit(); return true

## chance de não gastar material: talento, especialidade da cidade e renome
func devolve(mat := "") -> float: return 0.12 + 0.004 * niv("o_refino") + (0.15 if mat != "" and Dados.CIDADES[cidade_aqui()].esp == mat else 0.0) + 0.01 * nivel_renome()
func nivel_renome(c := "") -> int: return mini(10, int(sqrt(float(renome.get(c if c != "" else cidade_aqui(), 0)) / 10.0)))
func refinar(mat: String, t: int, vezes: int) -> int:
	var f := 0
	var out: String = Dados.REFINO[mat]
	for k in vezes:
		if tem(mat, t) < 2 or (t > 2 and tem(out, t - 1) < 1) or reis < t: break
		if por(out, t, 1) == 0: aviso.emit("Mochila cheia", Color("ff8a6a")); break
		var volta := randf() < devolve(mat) + (0.40 if gasta_foco(custo_foco(t, "o_refino")) else 0.0)
		tira(mat, t, 1 if volta else 2)
		if t > 2: tira(out, t - 1, 1)
		reis -= t; f += 1; xp("o_refino", 3.0 * pow(1.75, t - 1)); conta("refinar", out, 1, t)
	if f > 0: Som.toca("forjar"); mudou.emit(); aviso.emit("+%d %s" % [f, Dados.MAT[out][1][t]], Color("c8f0a0"))
	return f

func pede_oficio(id: String) -> String:
	var o := Dados.oficina_de(id)
	return "" if o == "estabulo" else "o_" + o
func pode_criar(id: String, t: int) -> String:
	if t < Dados.nivel_min(id): return "Só do nível %s em diante" % Dados.NIVEIS[Dados.nivel_min(id)]
	var o := pede_oficio(id)
	if o != "" and niv(o) < int(Dados.PEDE[t] * 0.8): return "Pede %s nível %d" % [Dados.TALENTOS["Ofício"].get(o, o), int(Dados.PEDE[t] * 0.8)]
	if reis < Dados.taxa(t): return "Taxa: %d réis" % Dados.taxa(t)
	if not pode(Dados.receita(id, t), t): return "Faltam materiais"
	return ""
func criar(id: String, t: int) -> Dictionary:
	var m := pode_criar(id, t)
	if m != "": aviso.emit(m, Color("ff8a6a")); Som.toca("erro"); return {}
	if mochila.size() >= vagas(): aviso.emit("Mochila cheia", Color("ff8a6a")); return {}
	var r := Dados.receita(id, t); var fo := 0.40 if pede_oficio(id) != "" and gasta_foco(custo_foco(t, pede_oficio(id), true)) else 0.0
	for k in r:
		var q: int = r[k]
		if not k in ["essencia", "reliquia"] and randf() < devolve() + fo: q = int(q * 0.7)
		tira(k, t, q)
	reis -= Dados.taxa(t)
	var o := pede_oficio(id)
	var q := 0
	if not Dados.empilha(id) and Dados.tipo(id) != "montaria":
		var s := randf() * (1.0 + 0.022 * niv(o))
		q = 4 if s > 1.25 else (3 if s > 1.02 else (2 if s > 0.86 else (1 if s > 0.55 else 0)))
	var n := 3 if Dados.empilha(id) else 1
	por(id, t, n, 0, q); xp(o, 14.0 * pow(1.8, t - 1)); Som.toca("forjar"); conta("criar", id, 1, t)
	if Dados.tipo(id) == "arma" and r.has("reliquia"): conta("reliquia", id, 1, t)
	if Dados.tipo(id) == "montaria": confere_missao()
	return {"id": id, "t": t, "e": 0, "q": q, "n": n}
const ENC := [6, 14, 30, 60, 0]   ## essências por encanto
func encantar(i: Dictionary) -> bool:
	var e := int(i.get("e", 0))
	var c: int = ENC[mini(e, 4)]
	if e >= 4 or tem("essencia", int(i.t)) < c: aviso.emit("Precisa de %d %s" % [c, Dados.MAT.essencia[1][int(i.t)]] if e < 4 else "Já está no máximo", Color("ff8a6a")); Som.toca("erro"); return false
	tira("essencia", int(i.t), c); i.e = e + 1; Som.toca("nivel"); conta("encantar", i.id, 1, int(i.t)); mudou.emit(); return true

# ---------------------------------------------------------------- missões
const NOS := ["g_touro", "g_ente", "g_golem", "g_sucuri", "g_boitata", "g_onca", "g_rei_ferro", "g_urso_neve"]
func fama(n: int) -> void:   ## renome na última cidade visitada
	var c := cidade; var a := nivel_renome(c); renome[c] = int(renome.get(c, 0)) + n; if nivel_renome(c) > a: aviso.emit("Renome %d em %s" % [nivel_renome(c), Mundo.zonas[c].nome], Color("b8e8ff")); Som.toca("nivel")
	contagem["renome"] = maxi(int(contagem.get("renome", 0)), nivel_renome(c)); confere_feitos(); confere_missao()
func conta(t: String, a: String, n: int, nivel := 1) -> void:
	pontua(t, n); if t == "matar": contagem.abates += 1
	if t == "coletar": contagem.coletas += n
	if t == "chefe": contagem.chefes += 1; chefes[a] = 1
	var q: String = {"criar": "criados", "encantar": "encantos", "masmorra": "masmorras", "arena": "duelos", "lavoura": "lavouras", "bau": "baus", "fenda": "fendas", "frete": "fretes"}.get(t, "")
	if t == "coletar" and a == "peixe": q = "peixes"
	if q != "": contagem[q] = contagem.get(q, 0) + n
	if a == "rei_ferro": contagem["rei"] = 1
	if a == "g_ventania": contagem["ventania"] = 1
	contagem["nos"] = NOS.filter(func(x): return chefes.has(x)).size(); contagem["cidades"] = visitadas.size(); contagem["mapas"] = vistas.size()
	contagem["liga"] = arena; confere_feitos()
	for c in contratos:
		if c.feito < c.q and c.t == t and (c.a == a or c.a == "") and nivel >= c.niv: c.feito = mini(c.q, c.feito + n); missao_mudou.emit()
	if missao >= Dados.MISSOES.size(): return
	var m: Dictionary = Dados.MISSOES[missao]
	var tt: String = m.t
	if tt.begins_with("ter"): confere_missao(); return
	var pede := 1
	if tt.right(1).is_valid_int(): pede = int(tt.right(1)); tt = tt.left(-1)
	if tt != t or nivel < pede or (m.a != "" and not a.begins_with(m.a)): return
	missao_n += n; confere_missao()
func confere_feitos() -> void:
	for f in Dados.FEITOS:
		if not feitos.has(f[0]) and contagem.get(f[2], 0) >= f[3]: feitos.append(f[0]); reis += f[4]; Som.toca("missao"); aviso.emit("Feito: %s  +%s réis" % [f[0], Dados.dinheiro(f[4])], Color("b8e8ff"))
func confere_missao() -> void:
	if missao >= Dados.MISSOES.size() or not jogando: return
	var m: Dictionary = Dados.MISSOES[missao]
	if m.t.begins_with("ter"): missao_n = tem(m.a, int(m.t.right(1)))
	if m.t == "equipar": missao_n = 1 if equip.has(m.a) else 0
	if m.t == "arma": missao_n = int(equip.arma.t) if equip.has("arma") else 0
	if m.t == "montaria": missao_n = 1 if equip.has("montaria") or mochila.any(func(i): return Dados.tipo(i.id) == "montaria") else 0
	if m.t == "sitio": missao_n = 1 if sitio.nv > 0 else 0
	if m.t == "arena" and arena > 0: missao_n = 1
	if m.t == "renome": missao_n = int(contagem.get("renome", 0))
	if m.t == "capa": missao_n = 1 if equip.has("capa") and equip.capa.id != "capa" else 0
	if m.t == "chefe" and chefes.has(m.a) and m.a != "rei_ferro": missao_n = 1
	if missao_n >= int(m.q):
		if m.has("pocoes"):
			if equip.has("pocao"): por("pocao_vida", 1, m.pocoes)
			else: equip["pocao"] = {"id": "pocao_vida", "t": 1, "e": 0, "q": 0, "n": m.pocoes}
			mudou.emit()
		reis += m.r; missao += 1; missao_n = 0; if missao >= Dados.M_CIDADE: no_pouso = false
		if equip.has("arma") and m.xp > 0: xp(Dados.linha(equip.arma.id), m.xp)
		Som.toca("missao"); aviso.emit(("Missão cumprida: %s  +%s réis" % [m.n, Dados.dinheiro(m.r)] if m.r > 0 else "Missão cumprida: " + m.n), Color("ffd76a")); call_deferred("confere_missao")
	missao_mudou.emit()
func novos_contratos() -> void:
	contratos = []
	var alto := 1
	if equip.has("arma"): alto = int(equip.arma.t)
	for k in 3:
		var t := clampi(alto + randi_range(-1, 1), 1, 8)
		if k == 0: contratos.append({"n": "Limpar as estradas", "t": "matar", "a": "", "niv": t, "q": 12, "feito": 0, "r": int(150 * pow(1.9, t - 1)), "pago": false})
		else:
			var a: String = ["madeira", "pedra", "minerio", "fibra", "couro"].pick_random()
			if a == "minerio": t = maxi(t, 2)
			contratos.append({"n": "Encomenda: " + Dados.MAT[a][0], "t": "coletar", "a": a, "niv": t, "q": 30, "feito": 0, "r": int(130 * pow(1.9, t - 1)), "pago": false})
func receber(k: int) -> void:
	var c: Dictionary = contratos[k]
	if c.pago or c.feito < c.q: return
	c.pago = true; reis += c.r; Som.toca("moeda"); aviso.emit("+%s réis" % Dados.dinheiro(c.r), Color("ffd76a")); mudou.emit(); missao_mudou.emit(); fama(8 + 3 * int(c.niv)); conta("contrato", "", 1)
	if contratos.all(func(x): return x.pago): novos_contratos()

# ---------------------------------------------------------------- sítio
func agora() -> float: return Time.get_unix_time_from_system()
func falta(c: Dictionary, dur: float) -> float: return maxf(0.0, dur - (agora() - float(c.em)))   ## segundos até ficar pronto
func dur_curral(c: Dictionary) -> float: return Dados.T_POTRO if c.a == "potro" else float(Dados.T_CRIAR[int(c.t)])
func _paga(p: float) -> bool:
	if reis < p: aviso.emit("Réis insuficientes", Color("ff8a6a")); Som.toca("erro"); return false
	reis -= p; Som.toca("moeda"); return true
func sitio_sobe() -> bool:
	var nv: int = sitio.nv + 1
	if nv >= Dados.SITIO.size() or not _paga(Dados.SITIO[nv][0]): return false
	sitio.nv = nv
	while sitio.lotes.size() < Dados.SITIO[nv][1]: sitio.lotes.append({"t": 0, "em": 0.0})
	while sitio.currais.size() < Dados.SITIO[nv][2]: sitio.currais.append({"a": "", "t": 0, "em": 0.0, "come": false})
	while sitio.ajuda.size() < Dados.SITIO[nv][3]: sitio.ajuda.append({"m": "", "em": 0.0})
	Som.toca("missao"); sitio_mudou.emit(); mudou.emit(); confere_missao(); return true
func semente(t: int) -> int: return int(9.0 * pow(2.1, t - 2))
func pede_lavra(t: int) -> int: return maxi(0, Dados.PEDE[t] - 2) if t > 2 else 0
func plantar(k: int, t: int) -> bool:
	if sitio.lotes[k].t > 0: return false
	if niv("c_sitio") < pede_lavra(t): aviso.emit("Pede Lavrador nível %d" % pede_lavra(t), Color("ff8a6a")); Som.toca("erro"); return false
	if not _paga(semente(t)): return false
	sitio.lotes[k] = {"t": t, "em": agora()}; Som.toca("fibra_0"); sitio_mudou.emit(); mudou.emit(); conta("plantar", "", 1, t); return true
func colher(k: int) -> int:
	var l: Dictionary = sitio.lotes[k]; var t := int(l.t)
	if t == 0 or falta(l, Dados.T_PLANTA[t]) > 0: return 0
	var n := por("colheita", t, 5 + randi_range(0, 2) + niv("c_sitio") / 8)
	if n == 0: aviso.emit("Mochila cheia", Color("ff8a6a")); return 0
	sitio.lotes[k] = {"t": 0, "em": 0.0}; ganhou.emit({"id": "colheita", "t": t}, n); xp("c_sitio", 26.0 * pow(1.7, t - 1)); Som.toca("fibra_1"); sitio_mudou.emit(); conta("lavoura", "", 1, t); return n
func preco_cria(a: String, t: int) -> int: return 500 if a == "potro" else int(90.0 * pow(2.2, t - 2))
func comprar_cria(k: int, a: String, t: int) -> bool:
	if niv("c_sitio") < pede_lavra(t): aviso.emit("Pede Lavrador nível %d" % pede_lavra(t), Color("ff8a6a")); Som.toca("erro"); return false
	if sitio.currais[k].a != "" or not _paga(preco_cria(a, t)): return false
	sitio.currais[k] = {"a": a, "t": t, "em": 0.0, "come": false}; sitio_mudou.emit(); mudou.emit(); return true
func alimentar(k: int) -> bool:
	var c: Dictionary = sitio.currais[k]; var q := 6 if c.a == "potro" else 2
	if c.a == "" or c.come: return false
	if tem("colheita", int(c.t)) < q: aviso.emit("Precisa de %d %s" % [q, Dados.MAT.colheita[1][int(c.t)]], Color("ff8a6a")); Som.toca("erro"); return false
	tira("colheita", int(c.t), q); c.come = true; c.em = agora(); Som.toca("fibra_2"); sitio_mudou.emit(); return true
func recolher(k: int) -> bool:
	var c: Dictionary = sitio.currais[k]; var t := int(c.t)
	if c.a == "" or not c.come or falta(c, dur_curral(c)) > 0: return false
	var n := por("cavalo", 3) if c.a == "potro" else por("criacao", t, randi_range(3, 5))
	if n == 0: aviso.emit("Mochila cheia", Color("ff8a6a")); return false
	ganhou.emit({"id": "cavalo" if c.a == "potro" else "criacao", "t": 3 if c.a == "potro" else t}, n); xp("c_sitio", 34.0 * pow(1.7, t - 1))
	if c.a == "potro": sitio.currais[k] = {"a": "", "t": 0, "em": 0.0, "come": false}; confere_missao()
	else: c.come = false
	sitio_mudou.emit(); return true
func soltar_cria(k: int) -> void: sitio.currais[k] = {"a": "", "t": 0, "em": 0.0, "come": false}; sitio_mudou.emit(); mudou.emit()
func ajuda_n(k: int) -> int: var a: Dictionary = sitio.ajuda[k]; return 0 if a.m == "" else mini(48, int((agora() - float(a.em)) / Dados.T_AJUDA)) * 5
func ajuda_manda(k: int, m: String) -> void: ajuda_pega(k); sitio.ajuda[k] = {"m": m, "em": agora()}; Som.toca("clique"); sitio_mudou.emit(); mudou.emit()
func ajuda_pega(k: int) -> void:
	var n := ajuda_n(k)
	if n == 0: return
	var a: Dictionary = sitio.ajuda[k]; var t := int(sitio.nv) + 1; var c := por(a.m, t, n)
	if c == 0: aviso.emit("Mochila cheia", Color("ff8a6a")); return
	a.em = agora(); ganhou.emit({"id": a.m, "t": t}, c); Som.toca("item"); mudou.emit()

# ---------------------------------------------------------------- salvar
const CAMPOS := ["nome", "visual", "reis", "mochila", "bancos", "equip", "talentos", "escolha", "missao", "missao_n", "contratos", "mercado", "tempo", "dia", "lugar", "vida_salva", "tumulo", "contagem", "primeira", "no_pouso", "sitio", "arena", "feitos", "chefes", "visto_fim", "zona", "cidade", "visitadas", "vistas", "chega", "rumo", "renome", "avisou_mortal", "foco", "usa_foco", "temporada"]
func salvar() -> void:
	if not jogando: return
	var t0 := Time.get_ticks_usec(); var d := {"versao": 4}
	for c in CAMPOS: d[c] = get(c)
	if Rede.grande: Rede.salva(vaga, d.duplicate(true)); return
	if Rede.coop and not Rede.casa.is_empty(): d.merge(Rede.casa, true)   # visitando: o que ganhei fica, o lugar é o do meu mundo
	sujo = false
	if Arquivo.grava(ARQ % vaga, JSON.stringify(Arquivo.limpo(d))): salvo_em = Time.get_ticks_msec(); custo = (Time.get_ticks_usec() - t0) / 1000.0; _avisou = false
	elif not _avisou: _avisou = true; aviso.emit("O aparelho não deixou salvar. Veja se há espaço livre.", Color("ff8a6a"))
var sujo := false          ## mudou algo desde o último salvamento
var salvo_em := -1         ## quando salvou pela última vez, em milissegundos de jogo aberto
var custo := 0.0           ## quanto o último salvamento demorou (ms): personagem pesado salva mais espaçado
var _avisou := false
func salvou() -> bool: return Rede.grande or salvo_em >= 0 and not _avisou
func ver(v: int) -> Dictionary:
	if Rede.grande: return (Rede.fichas.get(v, {}) as Dictionary).duplicate(true)
	var d := Arquivo.le(ARQ % v); return d if d.has("nome") else {}
func carregar(v: int) -> bool:
	var d := ver(v)
	if d.is_empty(): return false
	vaga = v
	var zero := {"mortes": 0, "abates": 0, "coletas": 0, "chefes": 0, "segundos": 0.0}
	arena = 0; feitos = []; chefes = {}; visto_fim = false; foco = [FOCO_MAX, 0.0]; usa_foco = false; temporada = {"id": "", "p": 0, "pegou": []}; sitio = {"nv": 0, "lotes": [], "currais": [], "ajuda": []}
	bancos = {}; zona = "porto_ipe"; cidade = "porto_ipe"; visitadas = ["porto_ipe"]; vistas = {"porto_ipe": 1}; chega = ""; rumo = ""; renome = {}; avisou_mortal = false; leva = {}
	for c in CAMPOS: if d.has(c): set(c, d[c])
	if int(d.get("versao", 1)) < 4: var m := {}; for k in mercado: m["porto_ipe|" + k] = mercado[k]; mercado = m; missao_n = 0
	if d.has("banco"): bancos["porto_ipe"] = d.banco   # até a 1.0 havia um cofre só
	contagem = zero.merged(contagem, true); arena = int(arena); sitio.nv = int(sitio.nv)
	if int(d.get("versao", 1)) < 2: missao = Dados.M_ANTIGA[clampi(int(missao), 0, 17)]; missao_n = 0; no_pouso = false
	if int(d.get("versao", 1)) < 3:
		missao = Dados.M_V2[clampi(int(missao), 0, Dados.M_V2.size() - 1)]
		for k in Dados.MISSOES.size(): if k < missao and Dados.MISSOES[k].t == "chefe": chefes[Dados.MISSOES[k].a] = 1
	temporada.p = int(temporada.get("p", 0)); temporada.pegou = temporada.get("pegou", []).map(func(x): return int(x)); confere_mes()
	missao = int(missao); missao_n = int(missao_n); dia = int(dia)
	for l in [mochila, equip.values()] + bancos.values(): for i in l: for k in ["t", "e", "q", "n"]: i[k] = int(i.get(k, 0))
	for k in talentos: talentos[k][0] = int(talentos[k][0])
	return true
func apagar(v: int) -> void:
	if Rede.grande: Rede.fichas.erase(v); Rede.manda(["apaga", v]); return
	Arquivo.apaga(ARQ % v)
func ler_opcoes() -> void:
	var c := ConfigFile.new()
	if c.load("user://opcoes.cfg") == OK:
		for k in opcoes: opcoes[k] = c.get_value("o", k, opcoes[k])
	elif OS.has_feature("mobile"): opcoes.sombras = true; opcoes.escala = 0.8; opcoes.efeitos = 0.5
	aplica_opcoes()
func guarda_opcoes() -> void:
	var c := ConfigFile.new()
	for k in opcoes: c.set_value("o", k, opcoes[k])
	c.save("user://opcoes.cfg"); aplica_opcoes()
func aplica_opcoes() -> void:
	Engine.max_fps = mini(30, int(opcoes.fps)) if alivio() == 4 else int(opcoes.fps)
	if is_inside_tree(): get_viewport().scaling_3d_scale = maxf(0.5, opcoes.escala * [1.0, 0.86, 0.74, 0.74, 0.66][alivio()])
func alivio() -> int: return clampi(int(opcoes.ajuste), 0, 4) if opcoes.auto else 0   ## 1 e 2 baixam a resolução; 2 rareia o capim; 3 tira as sombras; 4 trava em 30 quadros
