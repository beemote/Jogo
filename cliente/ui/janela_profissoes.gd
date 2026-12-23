extends Janela
class_name JanelaProfissoes
# PROFISSÕES (P — winProfessions do HTML): o nível e a barra de XP de cada profissão de coleta/produção e de cada ofício (o servidor guarda
# em ch.professions e manda junto dos itens — "pers:itens").

var jogo: Jogo

func _init(j: Jogo) -> void:
	super("Profissões")
	jogo = j

func montar() -> void:
	var G: Dictionary = Dados.obter("game")
	var P: Dictionary = jogo.itens.get("professions", {}) if jogo.itens.get("professions") is Dictionary else {}
	var cap := int(G.get("levelCap", 60))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	for par in [["Coleta e produção", G.get("professions", {}).get("gathering", [])], ["Ofícios", G.get("professions", {}).get("crafting", []).filter(func(x): return not x.get("oculta", false))]]:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(260, 0)
		col.add_child(JanelasSocial._rot(par[0], Tema.OURO))
		for x in par[1]:
			var p: Dictionary = P.get(x.id, {"level": 1, "xp": 0}) if P.get(x.id) is Dictionary else {"level": 1, "xp": 0}
			var lv := int(p.get("level", 1))
			var precisa := maxi(1, Coleta.xp_prof_nivel(G, x.id, lv))
			var linha := VBoxContainer.new()
			linha.name = "prof_" + str(x.id)
			linha.add_child(JanelasSocial._rot("%s   %d/%d" % [x.name, lv, cap]))
			var b := ProgressBar.new()
			b.custom_minimum_size = Vector2(240, 10)
			b.show_percentage = false
			b.max_value = precisa
			b.value = float(p.get("xp", 0)) if lv < cap else precisa
			linha.add_child(b)
			col.add_child(linha)
		h.add_child(col)
	corpo.add_child(h)
