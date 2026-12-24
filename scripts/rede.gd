extends Node
## Ligação com o mundo compartilhado. Continua viva quando a cena troca de mapa.
signal mudou                 ## grupo, guilda, correio, feira, convite...
signal falou(onde, quem, texto)
signal resposta(m)           ## respostas de entrada na conta e de nome
const EST := 12              ## x, y, z, giro, vida, vida máxima, energia, sinais, ritmo, perigo do lugar, ataque, defesa
var fase := ""               ## "" fora, "ligando", "conta" (escolhendo personagem), "dentro"
var ws: WebSocketPeer
var eu := 0
var mundo_nome := ""
var endereco := ""
var usuario := ""
var _chave := ""
var fichas := {}             ## personagens da conta neste mundo
var adm := false
var servidor: Servidor       ## quando o mundo está aberto neste aparelho
var dedicado := false
var grupo := 0
var membros: Array = []      ## [id, nome, vida, zona, canal]
var guilda := {}
var correio: Array = []
var dominios := {}
var ofertas: Array = []
var quem: Array = []
var rank: Array = []
var convite := {}
var troca := {}
var duelo := 0
var conversa: Array = []     ## [onde, quem, texto]
var mudos := {}
var lat := 0.0
var P                        ## Principal da cena atual
var _ultimo := 0.0
var _ping := 0.0
var _tenta := 0
var _espera := 0.0
var _vaga := -1
var _salvo := 0
var online: bool:            ## a sessão é de um mundo compartilhado (mesmo enquanto a ligação volta)
	get: return _vaga >= 0 or fase == "conta"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; var a := OS.get_cmdline_user_args()
	if not "--servidor" in a: return
	dedicado = true; Engine.max_fps = 40; servidor = Servidor.new(); var p := Servidor.PORTA; if OS.get_environment("PORT").is_valid_int(): p = int(OS.get_environment("PORT"))
	if OS.get_environment("FERROVENTO_DADOS") != "": servidor.pasta = OS.get_environment("FERROVENTO_DADOS")
	for x in a:
		if x.begins_with("--porta="): p = int(x.get_slice("=", 1))
		if x.begins_with("--nome="): servidor.nome_mundo = x.get_slice("=", 1)
		if x.begins_with("--dados="): servidor.pasta = x.get_slice("=", 1)
	if servidor.abrir(p): add_child(servidor); print("Ferrovento: mundo aberto na porta ", p)
	else: printerr("Ferrovento: não consegui abrir a porta ", p); get_tree().quit(1)

func abre_mundo(nome: String) -> bool:   ## este aparelho vira o mundo para os amigos
	if servidor: return true
	var s := Servidor.new(); s.nome_mundo = nome; if not s.abrir(): s.free(); return false
	servidor = s; add_child(s); return true
func fecha_mundo() -> void: if servidor and not dedicado: servidor.fechar("O dono fechou este mundo"); servidor.queue_free(); servidor = null
static func meus_enderecos() -> Array: return Array(IP.get_local_addresses()).filter(func(x): return x.begins_with("192.168.") or x.begins_with("10.") or (x.begins_with("172.") and int(x.get_slice(".", 1)) in range(16, 32)))
static func url(e: String) -> String:
	e = e.strip_edges(); if "://" in e: return e.replace("https://", "wss://").replace("http://", "ws://")
	var h := e.get_slice(":", 0); var local := h.is_valid_ip_address() or h == "localhost" or ":" in e
	return ("ws://" + e + ("" if ":" in e else ":%d" % Servidor.PORTA)) if local else "wss://" + e

# ----------------------------------------------------------------- ligar
func liga(e: String, u: String, senha: String, criar: bool) -> void: endereco = e; usuario = u.strip_edges(); _chave = ("ferrovento|" + usuario.to_lower() + "|" + senha).sha256_text(); _tenta = 0; _vaga = -1; _abre(criar)
var _criar := false
func _abre(criar: bool) -> void:
	_criar = criar; ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1 << 21; ws.outbound_buffer_size = 1 << 20; ws.max_queued_packets = 4096; fase = "ligando"; _espera = 10.0; _ultimo = 0.0; _apresentou = false
	if ws.connect_to_url(url(endereco)) != OK: _caiu("Endereço inválido")
var _apresentou := false
func desliga() -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN: ws.close()
	for k in 3: if ws: ws.poll()
	ws = null; fase = ""; _vaga = -1; grupo = 0; membros = []; guilda = {}; correio = []; convite = {}; troca = {}; duelo = 0; conversa = []; fichas = {}; dominios = {}
func manda(m: Array) -> void: if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN: ws.put_packet(var_to_bytes(m))
func _caiu(t: String) -> void:
	var antes := fase; ws = null
	if antes == "dentro" and _vaga >= 0 and Jogo.jogando and _tenta < 6: _tenta += 1; fase = "volta"; _espera = 1.5 * _tenta; _solta_mapa()
	elif antes == "ligando" and _vaga >= 0 and _tenta < 6: _tenta += 1; fase = "volta"; _espera = 1.5 * _tenta
	else:
		var jogava := _vaga >= 0; fase = ""; _vaga = -1; resposta.emit(["nao", t]); if jogava: motivo = t; P.sai_do_mundo()
var motivo := ""
func _solta_mapa() -> void: Jogo.aviso.emit("A ligação caiu. Tentando voltar...", Color("ff8a6a")); if P and P.on: P.on.solta()
func _process(d: float) -> void:
	if fase == "volta": _espera -= d; if _espera <= 0: _abre(false)
	if ws == null: return
	ws.poll(); var e := ws.get_ready_state(); _ultimo += d
	if e == WebSocketPeer.STATE_OPEN:
		if not _apresentou: _apresentou = true; _ultimo = 0.0; manda(["entra", usuario, _chave, _criar, Servidor.PROTO])
		while ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0: _ultimo = 0.0; var m = bytes_to_var(ws.get_packet()); if m is Array and m.size() > 0: _chegou(m)
		_ping -= d; if _ping <= 0: _ping = 2.0; manda(["ping", Time.get_ticks_msec()])
		if ws and _ultimo > 12.0: ws.close(); _caiu("O mundo parou de responder")
	elif e == WebSocketPeer.STATE_CLOSED: _caiu("Não consegui chegar nesse mundo" if fase == "ligando" else "A ligação com o mundo caiu")
	elif fase == "ligando": _espera -= d; if _espera <= 0: _caiu("Esse mundo não respondeu")
func _chegou(m: Array) -> void:
	match m[0]:
		"pong": lat = lerpf(lat, Time.get_ticks_msec() - m[1], 0.4)
		"nao": var t: String = m[1]; ws.close(); ws = null; _tenta = 99; var j := _vaga >= 0; fase = ""; _vaga = -1; resposta.emit(m); if j: motivo = t; P.sai_do_mundo()
		"dentro":
			eu = m[1]; mundo_nome = m[2]; adm = m[4]
			if _vaga < 0: fichas = m[3]; fase = "conta"; resposta.emit(m)
			else: fase = "dentro"; _tenta = 0; manda(["joga", _vaga, Jogo.nome]); Jogo.salvar(); Jogo.aviso.emit("De volta ao mundo", Color("a8f08a")); if P and P.on: P.on.entra_base()
		"nome": resposta.emit(m)
		"jogando": pass
		"diz": Jogo.aviso.emit(m[1], Color("ff8a6a") if m[2] else Color("c8e8ff"))
		"fala":
			if mudos.has(m[2]): return
			conversa.append([m[1], m[2], m[3]]); if conversa.size() > 120: conversa.pop_front()
			falou.emit(m[1], m[2], m[3])
		"grupo": grupo = m[1]; membros = m[2]; mudou.emit()
		"guilda": guilda = m[1]; mudou.emit()
		"correio":
			if m[1].size() > correio.size() and Jogo.jogando: Jogo.aviso.emit("Você recebeu uma carta", Color("ffe6ae")); Som.toca("missao", 0.6)
			correio = m[1]; mudou.emit()
		"dominios": dominios = m[1]; mudou.emit()
		"feira": ofertas = m[1]; mudou.emit()
		"quem": quem = m[1]; mudou.emit()
		"rank": rank = [m[1], m[2]]; mudou.emit()
		"convite": convite = {"tipo": m[1], "tx": m[2], "t": 28.0}; Som.toca("missao", 0.7); mudou.emit()
		"recebe": _recebe(m[1], m[2], m[3])
		"venceu":
			if m[2] > 0: Jogo.reis += m[2]
			Jogo.contagem["duelos"] = int(Jogo.contagem.get("duelos", 0)) + 1; Jogo.aviso.emit("Você derrotou %s%s" % [m[1], "  +%s réis" % Dados.dinheiro(m[2]) if m[2] > 0 else ""], Color("ffd76a")); Som.toca("missao"); Jogo.mudou.emit(); Jogo.salvar()
		"troca":
			if m[1] == "": troca = {}
			else: troca = {"nome": m[1], "meus": m[2], "meu_reis": m[3], "meu_ok": m[4], "seus": m[5], "seu_reis": m[6], "seu_ok": m[7]}
			mudou.emit(); var aberta: bool = P != null and P.hud.jan_nome == "troca"
			if aberta and troca.is_empty(): P.hud.fechar()
			elif P and P.jogador and not aberta and not troca.is_empty(): P.hud.janela("troca")
		"troca_feita": _trocou(m[1], m[2], m[3], m[4])
		"duelo": duelo = m[1]; Jogo.aviso.emit("O duelo começou!" if duelo else "O duelo acabou", Color("ffd76a")); Som.toca("voz_chefe" if duelo else "missao", 0.8); mudou.emit()
		_: if P and P.on: P.on.chegou(m)
static func _int(i: Dictionary) -> Dictionary:
	var d := i.duplicate()
	for k in ["t", "e", "q", "n"]: d[k] = int(d.get(k, 0))
	d.n = maxi(1, d.n); return d
func _recebe(L: Array, reis: int, t: String) -> void:
	Jogo.reis += reis
	for x in L: var i := _int(x); _guarda(i); Jogo.ganhou.emit(i, i.n)
	if t != "": Jogo.aviso.emit(t, Color("c8f0a0"))
	Som.toca("moeda" if reis > 0 else "item"); Jogo.mudou.emit(); Jogo.salvar()
func _guarda(i: Dictionary) -> void:
	if Dados.empilha(i.id):
		var k := Jogo.por(i.id, i.t, i.n); if k < i.n: i = i.duplicate(); i.n -= k; Jogo.mochila.append(i)
	else: Jogo.mochila.append(i)
func _trocou(foi: Array, foi_r: int, veio: Array, veio_r: int) -> void:
	for i in foi: tira_item(i)
	Jogo.reis += veio_r - foi_r
	for x in veio: var i := _int(x); _guarda(i); Jogo.ganhou.emit(i, i.n)
	troca = {}; if P.hud.jan_nome == "troca": P.hud.fechar()
	Jogo.aviso.emit("Troca feita", Color("a8f08a")); Som.toca("moeda"); Jogo.mudou.emit(); Jogo.salvar(); mudou.emit()
static func tem_item(i: Dictionary) -> bool: return i.n <= conta_item(i)
static func conta_item(i: Dictionary) -> int:
	var s := 0
	for x in Jogo.mochila: if x.id == i.id and x.t == i.t and x.get("e", 0) == i.e and x.get("q", 0) == i.q: s += int(x.n)
	return s
static func tira_item(i: Dictionary) -> void:
	var n: int = i.n
	for k in range(Jogo.mochila.size() - 1, -1, -1):
		var x: Dictionary = Jogo.mochila[k]; if n <= 0 or x.id != i.id or x.t != i.t or x.get("e", 0) != i.e or x.get("q", 0) != i.q: continue
		var q := mini(n, int(x.n)); x.n = int(x.n) - q; n -= q; if x.n <= 0: Jogo.mochila.remove_at(k)
	Jogo.mudou.emit()

# ----------------------------------------------------------------- personagem guardado no mundo
func salva(k: int, d: Dictionary) -> void:
	fichas[k] = d; var tx := JSON.stringify(d); var h := hash(tx); if h == _salvo: return
	_salvo = h; manda(["salva", k, tx])
func joga(k: int) -> void: _vaga = k; fase = "dentro"; manda(["joga", k, Jogo.nome])
func dentro_do_mapa() -> bool: return fase == "dentro" and P != null and P.on != null and P.on.canal != ""
func fala(onde: String, t: String, para := "") -> void: manda(["fala", onde, t, para])
func responde(sim: bool) -> void: convite = {}; manda(["responde", sim]); mudou.emit()
