extends Node
# TESTE DA ETAPA 5 (sem tela): as regras portadas do HTML (comum/regras/) dão EXATAMENTE os mesmos números que o HTML — XP por nível,
# monstros (vida, ataque, defesa, XP), atributos dos personagens, golpes recebidos, bolsinhas, raridades e o SAQUE da morte (drops),
# com o mesmo sorteio fixo (testes/referencias/regras_html.json, gerado por tools/comparar_regras.mjs a partir do HTML).
# Rodar: testes/rodar.sh etapa5

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(900))

# o mesmo sorteio do tools/comparar_regras.mjs
static func sorteio(semente: int) -> Callable:
	var s := [semente & 0xFFFFFFFF]
	return func() -> float:
		s[0] = (s[0] * 1664525 + 1013904223) & 0xFFFFFFFF
		return s[0] / 4294967296.0

# igual com números int/float misturados (o JSON do HTML não distingue)
static func igual(a, b) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) < 1e-6
	if a is Dictionary and b is Dictionary:
		var ka: Array = a.keys().filter(func(k): return a[k] != null and not str(k).begins_with("_"))
		var kb: Array = b.keys().filter(func(k): return b[k] != null and not str(k).begins_with("_"))
		if ka.size() != kb.size():
			return false
		for k in ka:
			if not b.has(k) or not igual(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not igual(a[i], b[i]):
				return false
		return true
	if a == null or b == null:
		return a == b or (a == false and b == null) or (a == null and b == false)
	return a == b

func _ready() -> void:
	await get_tree().process_frame
	regras()
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)

func regras() -> void:
	var D: Dictionary = Dados.tabelas
	var R = JSON.parse_string(FileAccess.get_file_as_string("res://testes/referencias/regras_html.json"))
	var dif := []
	for lv in range(1, 61):
		if Combate.xp_nivel(D, lv) != int(R.xpNivel[lv - 1]):
			dif.append([lv, Combate.xp_nivel(D, lv), R.xpNivel[lv - 1]])
	conf("XP para cada nível (1–60) igual ao HTML", dif.is_empty(), dif)
	dif = R.deTotal.filter(func(e): return not igual(Combate.de_total(D, e[0]), e[1]))
	conf("XP total → nível e XP iguais", dif.is_empty(), dif)
	dif = []
	for m in R.monstros:
		var tp := Combate.tipo(D, m.desc)
		var t = tp.get("t", {})
		var g := {"hp": t.get("hp"), "atq": t.get("atq"), "def": t.get("def"), "xp": t.get("xp"), "level": t.get("level")}
		if m.t.has("mdef"):
			g.mdef = t.get("mdef")
		if tp.is_empty() or not igual(g, m.t) or tp.elite != m.elite or tp.chave != m.chave:
			dif.append([m.desc, g, m.t])
	conf("os %d monstros (região, elite, fauna) com a mesma vida, ataque, defesa, XP e nível do HTML" % R.monstros.size(), dif.is_empty(), dif.slice(0, 3))
	dif = []
	for e in R.saques:
		var tp := Combate.tipo(D, e.desc)
		var s := Combate.saque(D, {"t": tp.t, "elite": tp.elite, "naval": tp.naval, "rid": tp.rid}, {"rnd": sorteio(int(e.sem))})
		if not igual(s, e.s):
			dif.append([e.desc, s, e.s])
	conf("o SAQUE da morte de %d monstros com o mesmo sorteio: os mesmos itens, quantidades, ouro e XP do HTML" % R.saques.size(), dif.is_empty(), dif.slice(0, 2))
	dif = []
	for e in R.status:
		var st := Combate.status(D, e.ch)
		var g := {"maxHp": st.maxHp, "maxMana": st.maxMana, "atq": st.atq, "mag": st.mag, "def": st.def, "mdef": st.mdef, "power": st.power, "critDmg": st.critDmg}
		if not igual(g, e.st) or Combate.max_golpe(D, e.ch, 10) != int(e.max):
			dif.append([e.ch, g, e.st, Combate.max_golpe(D, e.ch, 10), e.max])
	conf("atributos de %d personagens (classes e níveis) iguais ao HTML" % R.status.size(), dif.is_empty(), dif.slice(0, 2))
	dif = []
	for e in R.danoRecebido:
		var r := Combate.dano_recebido(D, e.ch, float(e.atq), e.o, sorteio(int(e.sem)))
		if not igual(r, e.r):
			dif.append([e.ch, e.atq, e.o, r, e.r])
	conf("golpes recebidos (esquiva, bloqueio, aparar, defesa) iguais ao HTML em %d casos" % R.danoRecebido.size(), dif.is_empty(), dif.slice(0, 2))
	dif = []
	for e in R.bolsas:
		var r := Combate.bolsa(D, e.id, 5, 0.1, sorteio(str(e.id).length() * 31))
		if not igual(r, e.r):
			dif.append([e.id, r, e.r])
	conf("abrir %d bolsinhas: o mesmo conteúdo do HTML" % R.bolsas.size(), dif.is_empty(), dif.slice(0, 2))
	var rnd := sorteio(77)
	var rar := []
	for i in 200:
		rar.append(Regras.roll_raridade(D, "drop", 1 + (i % 3) * 0.5, rnd))
	conf("200 sorteios de raridade iguais ao HTML", igual(rar, R.raridades), [rar.slice(0, 10), R.raridades.slice(0, 10)])
