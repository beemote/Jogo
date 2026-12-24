extends Node
# TESTE DA ETAPA 1: o projeto abre, os dados copiados do HTML carregam com as MESMAS quantidades (dados/_origem.json),
# e o servidor sobe (outro processo, sem tela) e aceita uma conexão WebSocket do jogo.
# Rodar: testes/rodar.sh etapa1   (ou: godot --headless --path . res://testes/etapa1.tscn)

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe))

func _ready() -> void:
	# 1) dados
	var origem = JSON.parse_string(FileAccess.get_file_as_string("res://dados/_origem.json"))
	conf("dados/_origem.json existe (cópia feita por tools/copiar_do_html.py)", origem is Dictionary, origem)
	conf("todos os JSON leram sem erro", Dados.erros.is_empty(), Dados.erros)
	var so3d := Dados.tabelas.keys().filter(func(k): return str(k).ends_with("3d") or k in ["vfx", "pegadas"])   # os arquivos do Elyndra 3D (modelos, chão, efeitos…)
	conf("mesma quantidade de arquivos de dados do HTML (%d) + %d do 3D" % [origem.arquivos, so3d.size()], Dados.tabelas.size() - so3d.size() == int(origem.arquivos), Dados.tabelas.size())
	var novas: int = Dados.obter("game").vehicles.filter(func(v): return v.get("obter") == "loja").size()   # as montarias novas do 3D (um veículo e um item cada)
	var a_mais := {"game.vehicles": novas, "items.items": novas}
	var diferentes := []
	for arq in origem.contagem:
		var t = Dados.obter(arq)
		for chave in origem.contagem[arq]:
			var esperado = origem.contagem[arq][chave]
			if esperado == null:
				continue
			var v = t.get(chave) if t is Dictionary else t
			if not (v is Dictionary or v is Array) or v.size() - int(a_mais.get("%s.%s" % [arq, chave], 0)) != int(esperado):
				diferentes.append("%s.%s" % [arq, chave])
	conf("cada arquivo tem as mesmas quantidades de entradas do HTML", diferentes.is_empty(), diferentes)
	conf("itens: os do HTML + %d montarias novas" % novas, novas == 10 and Dados.obter("items").get("items", {}).size() == int(origem.contagem.items.items) + novas, Dados.obter("items").get("items", {}).size())
	conf("a poção de vida média (ITM_POCAO_VIDA_M_v01) existe", Dados.obter("items").items.has("ITM_POCAO_VIDA_M_v01"))
	conf("desenhos e sons copiados", DirAccess.dir_exists_absolute("res://assets/audio") and DirAccess.dir_exists_absolute("res://assets/modelos"))
	# 2) servidor em outro processo + o jogo conectando
	var porta := 18000 + randi() % 1000
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta])
	conf("servidor iniciou (processo %d)" % pid, pid > 0)
	var conectou := false
	for tentativa in 40:
		await get_tree().create_timer(0.5).timeout
		var peer := WebSocketMultiplayerPeer.new()
		if peer.create_client("ws://127.0.0.1:%d" % porta) != OK:
			continue
		multiplayer.multiplayer_peer = peer
		for i in 20:
			await get_tree().create_timer(0.1).timeout
			if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				conectou = true
				break
		if conectou:
			break
		multiplayer.multiplayer_peer = null
	conf("o jogo conecta no servidor pelo WebSocket", conectou)
	if pid > 0:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
