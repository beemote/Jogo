extends Node
# DADOS DO JOGO (autoload "Dados"): lê todos os res://dados/*.json uma vez e guarda por nome (como o src/core/DataStore.js do HTML).
# Regra do dono: nada de número fixo no código — tudo vem daqui. Ex.: Dados.obter("items").items["ITM_POCAO_VIDA_M_v01"]
# Os arquivos que começam com "_" (dados/_origem.json, dados/_antigos/) não são dados do jogo.

var tabelas: Dictionary = {}
var erros: PackedStringArray = []
var godot: Dictionary = {}     # config/godot.json — configurações só do Godot (dados/ é cópia do HTML e é refeita pela cópia)

func _init() -> void:
	carregar()

func carregar() -> void:
	tabelas.clear()
	erros.clear()
	var g = JSON.parse_string(FileAccess.get_file_as_string("res://config/godot.json"))
	godot = g if g is Dictionary else {}
	for nome in DirAccess.get_files_at("res://dados"):
		if not nome.ends_with(".json") or nome.begins_with("_"):
			continue
		var texto := FileAccess.get_file_as_string("res://dados/" + nome)
		var json := JSON.new()
		if json.parse(texto) != OK:
			erros.append("%s: linha %d — %s" % [nome, json.get_error_line(), json.get_error_message()])
			continue
		tabelas[nome.get_basename()] = json.data

func obter(nome: String) -> Variant:
	return tabelas.get(nome, {})

func tem(nome: String) -> bool:
	return tabelas.has(nome)
