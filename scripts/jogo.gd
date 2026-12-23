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
var banco: Array = []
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
var opcoes := {"musica": 0.6, "sons": 0.8, "sombras": true, "grama": true, "escala": 1.0, "fps": 60, "nomes": true}
var contagem := {"mortes": 0, "abates": 0, "coletas": 0, "chefes": 0, "segundos": 0.0}
var montado := false
var jogando := false

func _ready() -> void: ler_opcoes()

func novo(n: String, v: Dictionary) -> void:
	nome = n; visual = v; reis = 80.0; mochila = []; banco = []; talentos = {}; escolha = {}; missao = 0; missao_n = 0; mercado = {}; tempo = 0.32; dia = 1; lugar = [0.0, 9.0]; vida_salva = -1.0; tumulo = {}
	contagem = {"mortes": 0, "abates": 0, "coletas": 0, "chefes": 0, "segundos": 0.0}
	equip = {"arma": it("espada_a", 1), "peito": it("peito_couro", 1), "pes": it("pes_couro", 1)}
	por("comida", 1, 3); por("pocao_vida", 1, 3); novos_contratos()

func it(id: String, t: int, e := 0, q := 0) -> Dictionary: return {"id": id, "t": t, "e": e, "q": q, "n": 1}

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
	return {"consumo": "comida" if id == "comida" else "pocao"}.get(t, t)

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

func duas_maos(i: Dictionary) -> bool: return Dados.ARMAS[Dados.linha(i.id)].maos[0 if i.id.ends_with("a") else 1] == 2

func habilidades() -> Dictionary:
	var h := {}
	if equip.has("arma"):
		var l := Dados.linha(equip.arma.id)
		var e: Array = escolha.get(l, [0, 0])
		h["Q"] = Dados.ARMAS[l].q[int(e[0])]; h["W"] = Dados.ARMAS[l].w[int(e[1])]; h["E"] = Dados.ARMAS[l].e[0 if equip.arma.id.ends_with("a") else 1]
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
	if equip.has("mao2"): defesa += 0.05; vida += Dados.corpo(forca_de(equip.mao2)) * 0.9; dano += 0.05 if equip.mao2.id == "escudo_b" else 0.0
	if equip.has("arma") and duas_maos(equip.arma): dano += 0.08
	if equip.has("capa"): vida += Dados.corpo(forca_de(equip.capa)) * 0.6; en += 6 * int(equip.capa.t)
	var fm := fa
	var n := 1
	for s in ["cabeca", "peito", "pes"]: if equip.has(s): fm += forca_de(equip[s]); n += 1
	return {"vida": vida, "ataque": Dados.ataque(fa) * (1.0 + dano), "defesa": minf(defesa, 0.62), "energia": en, "vel": vel, "forca": fm / n if n > 0 else 0.0}

# ---------------------------------------------------------------- mercado, oficina
func chave(i: Dictionary) -> String: return "%s|%d|%d|%d" % [i.id, i.t, i.get("e", 0), i.get("q", 0)]
func preco(i: Dictionary, compra: bool) -> int:
	var f: float = mercado.get(chave(i), 1.0)
	return maxi(1, int(round(Dados.valor(i) * f * (1.22 if compra else 0.72))))
func mexe_preco(i: Dictionary, n: int, compra: bool) -> void:
	var k := chave(i)
	var passo := 0.004 if Dados.empilha(i.id) else 0.05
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
func comprar(i: Dictionary, n: int) -> bool:
	var p := preco(i, true) * n
	if reis < p: aviso.emit("Réis insuficientes", Color("ff8a6a")); Som.toca("erro"); return false
	var k := por(i.id, i.t, n, i.get("e", 0), i.get("q", 0))
	if k == 0: aviso.emit("Mochila cheia", Color("ff8a6a")); Som.toca("erro"); return false
	reis -= preco(i, true) * k; mexe_preco(i, k, true); Som.toca("moeda"); mudou.emit(); return true

func devolve() -> float: return 0.15 + 0.004 * niv("o_refino")  ## chance de não gastar material (bônus da cidade)
func refinar(mat: String, t: int, vezes: int) -> int:
	var f := 0
	var out: String = Dados.REFINO[mat]
	for k in vezes:
		if tem(mat, t) < 2 or (t > 2 and tem(out, t - 1) < 1) or reis < t: break
		if por(out, t, 1) == 0: aviso.emit("Mochila cheia", Color("ff8a6a")); break
		var volta := randf() < devolve()
		tira(mat, t, 1 if volta else 2)
		if t > 2: tira(out, t - 1, 1)
		reis -= t; f += 1; xp("o_refino", 3.0 * pow(1.75, t - 1)); conta("refinar", out, 1, t)
	if f > 0: Som.toca("forjar"); mudou.emit(); aviso.emit("+%d %s" % [f, Dados.MAT[out][1][t]], Color("c8f0a0"))
	return f

func pede_oficio(id: String) -> String:
	var o := Dados.oficina_de(id)
	return "" if o == "estabulo" else "o_" + o
func pode_criar(id: String, t: int) -> String:
	var o := pede_oficio(id)
	if o != "" and niv(o) < int(Dados.PEDE[t] * 0.8): return "Pede %s nível %d" % [Dados.TALENTOS["Ofício"].get(o, o), int(Dados.PEDE[t] * 0.8)]
	if reis < Dados.taxa(t): return "Taxa: %d réis" % Dados.taxa(t)
	if not pode(Dados.receita(id, t), t): return "Faltam materiais"
	return ""
func criar(id: String, t: int) -> Dictionary:
	var m := pode_criar(id, t)
	if m != "": aviso.emit(m, Color("ff8a6a")); Som.toca("erro"); return {}
	if mochila.size() >= vagas(): aviso.emit("Mochila cheia", Color("ff8a6a")); return {}
	var r := Dados.receita(id, t)
	for k in r:
		var q: int = r[k]
		if k != "essencia" and randf() < devolve(): q = int(q * 0.7)
		tira(k, t, q)
	reis -= Dados.taxa(t)
	var o := pede_oficio(id)
	var q := 0
	if not Dados.empilha(id) and Dados.tipo(id) != "montaria":
		var s := randf() * (1.0 + 0.022 * niv(o))
		q = 4 if s > 1.25 else (3 if s > 1.02 else (2 if s > 0.86 else (1 if s > 0.55 else 0)))
	var n := 3 if Dados.empilha(id) else 1
	por(id, t, n, 0, q); xp(o, 14.0 * pow(1.8, t - 1)); Som.toca("forjar"); conta("criar", id, 1, t)
	if Dados.tipo(id) == "montaria": confere_missao()
	return {"id": id, "t": t, "e": 0, "q": q, "n": n}
func encantar(i: Dictionary) -> bool:
	var e := int(i.get("e", 0))
	var c: int = [6, 14, 30, 0][mini(e, 3)]
	if e >= 3 or tem("essencia", int(i.t)) < c: aviso.emit("Precisa de %d %s" % [c, Dados.MAT.essencia[1][int(i.t)]] if e < 3 else "Já está no máximo", Color("ff8a6a")); Som.toca("erro"); return false
	tira("essencia", int(i.t), c); i.e = e + 1; Som.toca("nivel"); conta("encantar", i.id, 1, int(i.t)); mudou.emit(); return true

# ---------------------------------------------------------------- missões
func conta(t: String, a: String, n: int, nivel := 1) -> void:
	if t == "matar": contagem.abates += 1
	if t == "coletar": contagem.coletas += n
	if t == "chefe": contagem.chefes += 1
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
func confere_missao() -> void:
	if missao >= Dados.MISSOES.size() or not jogando: return
	var m: Dictionary = Dados.MISSOES[missao]
	if m.t.begins_with("ter"): missao_n = tem(m.a, int(m.t.right(1)))
	if m.t == "equipar": missao_n = 1 if equip.has(m.a) else 0
	if m.t == "arma": missao_n = int(equip.arma.t) if equip.has("arma") else 0
	if m.t == "montaria": missao_n = 1 if equip.has("montaria") or mochila.any(func(i): return Dados.tipo(i.id) == "montaria") else 0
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
		var t := clampi(alto + randi_range(-1, 1), 1, 6)
		if k == 0: contratos.append({"n": "Limpar as estradas", "t": "matar", "a": "", "niv": t, "q": 12, "feito": 0, "r": int(150 * pow(1.9, t - 1)), "pago": false})
		else:
			var a: String = ["madeira", "pedra", "minerio", "fibra", "couro"].pick_random()
			if a == "minerio": t = maxi(t, 2)
			contratos.append({"n": "Encomenda: " + Dados.MAT[a][0], "t": "coletar", "a": a, "niv": t, "q": 30, "feito": 0, "r": int(130 * pow(1.9, t - 1)), "pago": false})
func receber(k: int) -> void:
	var c: Dictionary = contratos[k]
	if c.pago or c.feito < c.q: return
	c.pago = true; reis += c.r; Som.toca("moeda"); aviso.emit("+%s réis" % Dados.dinheiro(c.r), Color("ffd76a")); mudou.emit(); missao_mudou.emit(); conta("contrato", "", 1)
	if contratos.all(func(x): return x.pago): novos_contratos()

# ---------------------------------------------------------------- salvar
const CAMPOS := ["nome", "visual", "reis", "mochila", "banco", "equip", "talentos", "escolha", "missao", "missao_n", "contratos", "mercado", "tempo", "dia", "lugar", "vida_salva", "tumulo", "contagem", "primeira", "no_pouso"]
func salvar() -> void:
	if not jogando: return
	var d := {"versao": 2}
	for c in CAMPOS: d[c] = get(c)
	var tmp := ARQ % vaga + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d)); f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(ARQ % vaga))
func ver(v: int) -> Dictionary:
	if not FileAccess.file_exists(ARQ % v): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ % v))
	return d if d is Dictionary and d.has("nome") else {}
func carregar(v: int) -> bool:
	var d := ver(v)
	if d.is_empty(): return false
	vaga = v
	for c in CAMPOS: if d.has(c): set(c, d[c])
	if int(d.get("versao", 1)) < 2: missao = Dados.M_ANTIGA[clampi(int(missao), 0, 17)]; missao_n = 0; no_pouso = false
	missao = int(missao); missao_n = int(missao_n); dia = int(dia)
	for l in [mochila, banco, equip.values()]: for i in l: for k in ["t", "e", "q", "n"]: i[k] = int(i.get(k, 0))
	for k in talentos: talentos[k][0] = int(talentos[k][0])
	return true
func apagar(v: int) -> void: DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ % v))
func ler_opcoes() -> void:
	var c := ConfigFile.new()
	if c.load("user://opcoes.cfg") == OK: for k in opcoes: opcoes[k] = c.get_value("o", k, opcoes[k])
	elif OS.has_feature("mobile"): opcoes.sombras = true; opcoes.escala = 0.8
	aplica_opcoes()
func guarda_opcoes() -> void:
	var c := ConfigFile.new()
	for k in opcoes: c.set_value("o", k, opcoes[k])
	c.save("user://opcoes.cfg"); aplica_opcoes()
func aplica_opcoes() -> void:
	Engine.max_fps = int(opcoes.fps)
	if is_inside_tree(): get_viewport().scaling_3d_scale = opcoes.escala
