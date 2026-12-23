extends Janela
class_name JanelaNotas
# NOTAS DE ATUALIZAÇÃO (winNotas do HTML — dados/notas.json, a mais nova primeiro; o botão de notas do painel da região). Ao entrar, abre sozinha
# uma vez por nota nova (notas.mostrarAoEntrar), lembrando no aparelho a última vista.

var jogo: Jogo

func _init(j: Jogo) -> void:
	super("Notas de atualização")
	jogo = j

static func nova() -> bool:   # há nota que este aparelho ainda não viu?
	var N: Dictionary = Dados.obter("notas")
	var L: Array = N.get("notas", [])
	if L.is_empty() or N.get("mostrarAoEntrar") == false:
		return false
	var c := ConfigFile.new()
	c.load(JanelaConfig.ARQ)
	return str(c.get_value("notas", "vista", "")) != str(L[0].get("titulo", "")) + str(L[0].get("data", ""))

static func marcar_vista() -> void:
	var L: Array = Dados.obter("notas").get("notas", [])
	if L.is_empty():
		return
	var c := ConfigFile.new()
	c.load(JanelaConfig.ARQ)
	c.set_value("notas", "vista", str(L[0].get("titulo", "")) + str(L[0].get("data", "")))
	c.save(JanelaConfig.ARQ)

func montar() -> void:
	marcar_vista()
	var L: Array = Dados.obter("notas").get("notas", [])
	if L.is_empty():
		corpo.add_child(JanelasSocial._rot("Sem notas por enquanto.", Tema.APAGADO))
		return
	for k in L.size():
		var n: Dictionary = L[k]
		corpo.add_child(JanelasSocial._rot("%s  ·  %s%s" % [n.get("titulo", "Atualização"), n.get("data", ""), "   NOVO" if k == 0 else ""], Tema.OURO))
		for t in n.get("itens", []):
			corpo.add_child(JanelasSocial._rot("• " + str(t), null, true))
