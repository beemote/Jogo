extends Node
# REDE (autoload "Rede", o mesmo no jogo e no servidor): o jogo PEDE, o servidor DECIDE e responde — como o protocolo { t, r, ... }
# do HTML (server/src/index.js + src/core/Net.js), só que por cima do multiplayer nativo do Godot (RPC sobre WebSocket).
#
#   jogo:      var x = await Rede.pedir("conta:entrar", {"email": ..., "senha": ...})   → Dictionary (tem "erro" quando recusado)
#              Rede.mensagem.connect(func(t, dados): ...)                           → avisos que o servidor manda sozinho
#   servidor:  Rede.tratadores["conta:entrar"] = func(cx, m): return {...}         → cx = a conexão (Dictionary), m = o pedido
#              Rede.avisar(cx.id, "aviso", {"texto": ...})
#   RÁPIDO (posição, Etapa 4): Rede.mandar_rapido("pos", {...}) no jogo e Rede.avisar_rapido(id, "vis", {...}) no servidor vão sem
#              garantia de entrega e sem fila (unreliable_ordered): chega a mais nova; uma perdida não atrasa as outras.
#              No servidor: Rede.rapidos["pos"] = func(cx, m) (sem resposta).
#
# O nó tem o mesmo caminho (/root/Rede) dos dois lados — é o que o RPC do Godot precisa.

signal mensagem(t: String, dados: Dictionary)        # jogo: aviso do servidor
signal conexao_mudou(conectado: bool)                # jogo
signal entrou(cx: Dictionary)                        # servidor: conexão nova
signal saiu(cx: Dictionary)                          # servidor: conexão fechou

# ---- jogo
var _n := 0
var _respostas := {}          # r → resposta recebida
var timeout_s := 15.0

# ---- servidor
var tratadores := {}          # t → Callable(cx, m) -> Dictionary (pode ser corrotina com await)
var rapidos := {}             # t → Callable(cx, m) (mensagens rápidas, sem resposta)
var conexoes := {}            # id da conexão → cx { id, ip, conta, token, pers, balde, baldeT }
var limites := {"mensagemMaxBytes": 32768, "mensagensPorSegundo": 40, "rajada": 80}

# ---- JOGAR SOZINHO: o MESMO servidor (servidor/servidor.tscn) roda dentro do jogo, sem internet. Só o transporte muda: as mensagens vão
# por aqui, copiadas (como se tivessem passado pela rede), e continuam obedecendo às mesmas regras. O banco fica no aparelho.
const LOCAL := 1
var banco_local := "user://sozinho/elyndra.db"
var local := false
var srv_local: Node = null
var falha_local := ""

func pode_sozinho() -> bool:
	return ClassDB.class_exists("SQLite")

func conectar_local() -> bool:
	if conectado():
		desconectar()
	if not pode_sozinho():
		return false
	if srv_local == null:
		falha_local = ""
		local = true
		srv_local = load("res://servidor/servidor.tscn").instantiate()
		srv_local.name = "ServidorLocal"
		add_child(srv_local)
		if falha_local != "":
			srv_local.queue_free()
			srv_local = null
			local = false
			return false
	local = true
	srv_local.process_mode = Node.PROCESS_MODE_INHERIT
	await get_tree().process_frame
	_conectou(LOCAL)
	conexao_mudou.emit(true)
	return true

static func _copia(d: Dictionary) -> Dictionary:
	return bytes_to_var(var_to_bytes(d))

func _notification(q: int) -> void:   # fechou o jogo ou o celular foi para outro aplicativo: grava na hora
	if q in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST] and local and srv_local:
		srv_local.gravar_todos()

func eh_servidor() -> bool:
	if local:
		return true
	return multiplayer.multiplayer_peer != null and multiplayer.is_server() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)

# ============================================================== SERVIDOR
const BUFFER := 1 << 20   # 1 MB por conexão (o padrão era 64 KB); arquivos grandes vão em partes (DadosJogo.PARTE)

func escutar(porta: int) -> int:
	var peer := WebSocketMultiplayerPeer.new()
	peer.inbound_buffer_size = BUFFER
	peer.outbound_buffer_size = BUFFER
	var e := peer.create_server(porta)
	if e != OK:
		return e
	multiplayer.multiplayer_peer = peer
	if not multiplayer.peer_connected.is_connected(_conectou):
		multiplayer.peer_connected.connect(_conectou)
		multiplayer.peer_disconnected.connect(_desconectou)
	return OK

func _conectou(id: int) -> void:
	if not eh_servidor():
		return
	var ip := ""
	var p = multiplayer.multiplayer_peer
	if local:
		ip = "aparelho"
	elif p is WebSocketMultiplayerPeer:
		ip = p.get_peer_address(id)
	var cx := {"id": id, "ip": ip, "conta": null, "token": "", "pers": null, "balde": float(limites.rajada), "baldeT": Time.get_ticks_msec()}
	conexoes[id] = cx
	entrou.emit(cx)

func _desconectou(id: int) -> void:
	if conexoes.has(id):
		var cx: Dictionary = conexoes[id]
		conexoes.erase(id)
		saiu.emit(cx)

# o servidor manda sozinho (sem pedido)
func avisar(id: int, t: String, dados: Dictionary = {}) -> void:
	if conexoes.has(id):
		if local:
			_aviso.call_deferred(t, _copia(dados))
		else:
			_aviso.rpc_id(id, t, dados)

# derruba a conexão (com um aviso antes). Códigos como no HTML: 4009 duplicado, 4011 segurança, 4012 manutenção.
func derrubar(id: int, texto := "", codigo := 4000) -> void:
	if not conexoes.has(id):
		return
	if texto != "":
		avisar(id, "aviso", {"texto": texto, "codigo": codigo})
	await get_tree().create_timer(0.05).timeout
	if local:
		if conexoes.has(id):
			_desconectou(id)
			local = false
			_caiu()
		return
	var p = multiplayer.multiplayer_peer
	if p is WebSocketMultiplayerPeer and conexoes.has(id):
		p.disconnect_peer(id)

# o servidor manda sozinho, rápido e sem garantia (a posição dos outros jogadores)
func avisar_rapido(id: int, t: String, dados: Dictionary = {}) -> void:
	if conexoes.has(id):
		if local:
			_aviso_rapido.call_deferred(t, _copia(dados))
		else:
			_aviso_rapido.rpc_id(id, t, dados)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _rapido(t: String, m: Dictionary) -> void:
	if not eh_servidor():
		return
	var cx = conexoes.get(LOCAL if local else multiplayer.get_remote_sender_id())
	if cx == null or not _balde_ok(cx) or var_to_bytes(m).size() > 2048:
		return
	var f = rapidos.get(t)
	if f != null:
		f.call(cx, m)

func _balde_ok(cx: Dictionary) -> bool:   # limite de mensagens por conexão (balde de fichas, como o HTML)
	var t := Time.get_ticks_msec()
	cx.balde = minf(float(limites.rajada), cx.balde + (t - cx.baldeT) / 1000.0 * float(limites.mensagensPorSegundo))
	cx.baldeT = t
	if cx.balde < 1.0:
		return false
	cx.balde -= 1.0
	return true

@rpc("any_peer", "call_remote", "reliable")
func _pedido(r: int, t: String, m: Dictionary) -> void:
	if not eh_servidor():
		return
	var id := LOCAL if local else multiplayer.get_remote_sender_id()
	var cx = conexoes.get(id)
	if cx == null:
		return
	if not _balde_ok(cx):
		_responder(id, r, {"erro": "Muitas mensagens: devagar."})
		return
	if var_to_bytes(m).size() > int(limites.mensagemMaxBytes):
		_responder(id, r, {"erro": "Mensagem grande demais."})
		return
	var f = tratadores.get(t)
	if f == null:
		_responder(id, r, {"erro": "Pedido desconhecido: " + t.left(40)})
		return
	var x = await f.call(cx, m)
	if x is Dictionary:
		_responder(id, r, x)
	else:   # o tratador quebrou (erro de código ou pedido com tipo errado): o aparelho não fica esperando
		_responder(id, r, {"erro": "Erro no servidor."})

func _responder(id: int, r: int, x: Dictionary) -> void:
	if r > 0 and conexoes.has(id):
		if local:
			_resposta.call_deferred(r, _copia(x))
		else:
			_resposta.rpc_id(id, r, x)

# ============================================================== JOGO
func conectar(url: String, espera_s := 10.0) -> bool:
	if local:
		desconectar()
	var peer := WebSocketMultiplayerPeer.new()
	peer.inbound_buffer_size = BUFFER
	peer.outbound_buffer_size = BUFFER
	if peer.create_client(url) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	var fim := Time.get_ticks_msec() + int(espera_s * 1000)
	while Time.get_ticks_msec() < fim:
		await get_tree().process_frame
		var s := peer.get_connection_status()
		if s == MultiplayerPeer.CONNECTION_CONNECTED:
			if not multiplayer.server_disconnected.is_connected(_caiu):
				multiplayer.server_disconnected.connect(_caiu)
			conexao_mudou.emit(true)
			return true
		if s == MultiplayerPeer.CONNECTION_DISCONNECTED:
			break
	multiplayer.multiplayer_peer = null
	return false

func conectado() -> bool:
	if local:
		return conexoes.has(LOCAL)
	var p = multiplayer.multiplayer_peer
	return p != null and not (p is OfflineMultiplayerPeer) and p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not multiplayer.is_server()

func desconectar() -> void:
	if local:   # o mundo do aparelho grava e para (não gasta bateria à toa)
		_desconectou(LOCAL)
		local = false
		if srv_local:
			srv_local.process_mode = Node.PROCESS_MODE_DISABLED
		return
	multiplayer.multiplayer_peer = null

func _caiu() -> void:
	for r in _respostas.keys():
		if _respostas[r] == null:
			_respostas[r] = {"erro": "Conexão perdida."}
	conexao_mudou.emit(false)

# pede e espera a resposta (ou o tempo acabar)
func pedir(t: String, dados: Dictionary = {}) -> Dictionary:
	if not conectado():
		return {"erro": "Sem conexão com o servidor."}
	_n += 1
	var r := _n
	_respostas[r] = null
	if local:
		_pedido.call_deferred(r, t, _copia(dados))
	else:
		_pedido.rpc_id(1, r, t, dados)
	var fim := Time.get_ticks_msec() + int(timeout_s * 1000)
	while _respostas[r] == null and Time.get_ticks_msec() < fim:
		await get_tree().process_frame
	var x = _respostas[r]
	_respostas.erase(r)
	return x if x is Dictionary else {"erro": "O servidor não respondeu."}

# manda sem esperar resposta (rápido: posição)
func mandar_rapido(t: String, dados: Dictionary = {}) -> void:
	if conectado():
		if local:
			_rapido.call_deferred(t, _copia(dados))
		else:
			_rapido.rpc_id(1, t, dados)

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _aviso_rapido(t: String, dados: Dictionary) -> void:
	mensagem.emit(t, dados)

@rpc("authority", "call_remote", "reliable")
func _resposta(r: int, x: Dictionary) -> void:
	if _respostas.has(r):
		_respostas[r] = x

@rpc("authority", "call_remote", "reliable")
func _aviso(t: String, dados: Dictionary) -> void:
	mensagem.emit(t, dados)
