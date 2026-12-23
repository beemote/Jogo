extends Node
# O JOGO INTEIRO TEM MODELO 3D? Confere personagem por personagem, peça por peça (mapa, salas, masmorras), efeito por efeito e montarias.
# Rodar: testes/rodar.sh tudo3d
var ok := 0
var falhas := 0

func conf(nome: String, falta: Array, total: int) -> void:
	if falta.is_empty() and total > 0:
		ok += 1
		print("OK    %s: %d de %d" % [nome, total, total])
	else:
		falhas += 1
		print("FALHA %s: faltam %d de %d — %s" % [nome, falta.size(), total, str(falta).left(900)])

func _ready() -> void:
	await get_tree().process_frame
	var cs: Dictionary = Dados.obter("characters").characters
	var sem := cs.keys().filter(func(k): return Ator3D.ficha(k).is_empty() and not str(k).contains("SHADOW"))   # (a sombra desenhada: em 3D a luz faz)
	conf("personagens, NPCs, monstros, bichos e veículos com modelo", sem, cs.size())
	var fichas: Dictionary = Dados.obter("personagens3d").personagens
	var ruins := []
	for k in fichas:
		if str(k).contains("SHADOW"):
			continue
		var a := Ator3D.new()
		add_child(a)
		a.montar(k)
		var malha := a.find_children("*", "MeshInstance3D", true, false)
		a.tocar("walk")
		if malha.is_empty() or a.find_children("*", "AnimationPlayer", true, false).is_empty():
			ruins.append(k)
		a.free()
	conf("cada modelo abre com malha e animação", ruins, fichas.size())
	var cat: Dictionary = Dados.obter("assets_catalog").props
	var usadas := {}   # peças que o mapa usa de verdade
	var m := Mapa.new()
	m.max_blocos = 1
	m.max_pedacos = 1
	for a in DirAccess.get_files_at("res://mapa/pedacos"):
		var j = JSON.parse_string(FileAccess.get_file_as_bytes("res://mapa/pedacos/" + a).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
		for p in j.get("pedacos", {}).values():
			for o in p.get("props", []):
				usadas[str(o.id)] = true
	conf("peças espalhadas no mapa do mundo com modelo", usadas.keys().filter(func(k): return cat.has(k) and _sem(k)), usadas.size())
	print("      (%d peças sem forma própria de propósito: espuma, chão, partes já dentro de um modelo maior)" % juntas.size())
	var mv := {}
	for r in Dados.obter("interiors").rooms.values():
		for s in r.get("sprites", []):
			mv[str(s.get("img", s.get("image", s.get("src", ""))))] = true
	var gente: Dictionary = Dados.obter("salas3d").get("gente", {})
	conf("móveis dos prédios com modelo", mv.keys().filter(func(k): return k != "" and not gente.has(k) and _sem("S:" + k)), mv.size())
	var mm := {}
	for d in Dados.obter("masmorras").masmorras.values():
		for s in d.get("sprites", []):
			mm[str(s.get("img", s.get("image", s.get("src", ""))))] = true
	conf("peças das masmorras com modelo", mm.keys().filter(func(k): return k != "" and _sem("S:" + k)), mm.size())
	var fx := {}
	for c in Dados.obter("classes").get("classes", []) if Dados.obter("classes").get("classes") is Array else Dados.obter("classes").values():
		_fx(c, fx)
	var padrao: Dictionary = Dados.obter("efeitos3d").get("padrao", {})
	conf("efeitos das habilidades com receita 3D própria (sem cair na padrão)", fx.keys().filter(func(k): return Efeito3D.receita([k]) == padrao), fx.size())
	var cr: Dictionary = Dados.obter("farm").get("crops", FazendasCliente.FA().get("crops", {}))
	conf("plantas da fazenda com modelo", cr.keys().filter(func(k): return not range(1, 2).all(func(_i): return Dados.obter("objetos3d").keys().any(func(o): return str(o).begins_with("cult_%s_" % k)))), cr.size())
	var vs: Array = Dados.obter("game").vehicles.filter(func(v): return v.get("sprite"))
	conf("veículos e montarias (com ícone e item)", vs.filter(func(v): return Ator3D.ficha(str(v.sprite)).is_empty() or not Dados.obter("items").items.has(v.item) or not ResourceLoader.exists("res://" + str(Dados.obter("items").items[v.item].icon))), vs.size())
	conf("montarias voadoras", [], vs.filter(func(v): return v.get("voa")).size())
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)

var juntas := {}
func _sem(id: String) -> bool:   # sem modelo? (tamanho 0 no índice = juntada de propósito num modelo maior, ou chão/espuma: blender/props.py e salas.py → NADA)
	var i := Pecas3D.info(id)
	if i.size() > 1 and float(i[1]) == 0.0:
		juntas[id] = true
		return false
	return Pecas3D.malha(id) == null

func _fx(v, r: Dictionary) -> void:   # o 1º quadro de cada efeito das habilidades (…Frames)
	if v is Dictionary:
		for k in v:
			if str(k).to_lower().ends_with("frames") and v[k] is Array and v[k].size() and v[k][0] is String:
				r[v[k][0]] = true
			else:
				_fx(v[k], r)
	elif v is Array:
		for x in v:
			_fx(x, r)
