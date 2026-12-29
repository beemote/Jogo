class_name Ponte extends Node
## Leva o mundo aberto neste aparelho até quem está em outra rede.
## 1) pela ponte da internet (servidor/ponte); 2) sem ponte, tenta abrir a porta do roteador e o código vira o próprio endereço.
const ONDE := "https://raw.githubusercontent.com/beemote/Jogo/ferrovento/servidor/ponte/endereco.txt"   ## endereço da ponte: dá para trocar sem lançar outra versão do jogo
const LETRAS := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
signal mudou
static var endereco := ""      ## wss://...
var S: Servidor
var estado := "abrindo"        ## "abrindo", "ponte", "direto", "perto" (só na mesma rede)
var codigo := ""
var _chave := ""
var _ws: WebSocketPeer
var _t := 0.0
var _falhas := 0
var _fios := {}                ## id na ponte -> Fio
var _linha: Thread
var _upnp: UPNP

## Uma visita que chegou pela ponte. Para o servidor é igual a uma ligação comum.
class Fio extends RefCounted:
	var id := 0
	var p: Ponte
	var fila: Array = []
	var aberto := true
	func poll() -> void: pass
	func get_ready_state() -> int: return WebSocketPeer.STATE_OPEN if aberto else WebSocketPeer.STATE_CLOSED
	func get_available_packet_count() -> int: return fila.size()
	func get_packet() -> PackedByteArray: return fila.pop_front()
	func put_packet(b: PackedByteArray) -> int: return p.envia(id, b) if aberto else ERR_UNAVAILABLE
	func close(_c := 1000, _r := "") -> void:
		if aberto: aberto = false; p.tira(id)

static func arg(n: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return ""
static func acha(de: Node) -> void:   ## descobre o endereço da ponte
	var fixo := arg("ponte"); if fixo != "": endereco = "" if fixo == "nao" else fixo; return
	if endereco != "": return
	var h := HTTPRequest.new(); h.timeout = 5.0; de.add_child(h); var tx := ""
	if h.request(ONDE + "?t=%d" % int(Time.get_unix_time_from_system() / 300)) == OK:
		var r: Array = await h.request_completed; if r[1] == 200: tx = (r[3] as PackedByteArray).get_string_from_utf8().strip_edges()
	h.queue_free(); var cf := ConfigFile.new(); cf.load("user://mundos.cfg")
	if tx.begins_with("wss://"): endereco = tx; cf.set_value("m", "ponte", tx); cf.save("user://mundos.cfg")
	else: endereco = cf.get_value("m", "ponte", "")

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; await acha(self); if not is_inside_tree(): return
	if endereco == "": _direto()
	else: _liga()
func _liga() -> void:
	_ws = WebSocketPeer.new(); _ws.inbound_buffer_size = 1 << 21; _ws.outbound_buffer_size = 1 << 22; _ws.max_queued_packets = 8192; _t = 8.0
	if _ws.connect_to_url(endereco + "/abre" + ("?codigo=%s&chave=%s" % [codigo, _chave] if _chave != "" else "")) != OK: _ws = null; _t = 2.0
func _process(d: float) -> void:
	if estado in ["direto", "perto"]: return
	if _ws == null: if endereco != "": _t -= d; if _t <= 0: _liga()
	if _ws == null: return
	_ws.poll(); var e := _ws.get_ready_state()
	if e == WebSocketPeer.STATE_OPEN:
		while _ws.get_available_packet_count() > 0:
			var b := _ws.get_packet()
			if _ws.was_string_packet():
				var j = JSON.parse_string(b.get_string_from_utf8()); if j is Dictionary: codigo = j.codigo; _chave = j.chave; estado = "ponte"; _falhas = 0; mudou.emit()
			elif b.size() >= 3: _quadro(b)
	elif e == WebSocketPeer.STATE_CLOSED: _caiu()
	elif e == WebSocketPeer.STATE_CONNECTING: _t -= d; if _t <= 0: _caiu()
func _caiu() -> void:
	_ws = null; _t = 2.0; _falhas += 1; for f in _fios.values(): f.aberto = false
	_fios.clear(); if _chave == "" and _falhas >= 2: _direto()   # nunca conseguiu: segue sem a ponte. Se já tinha código, insiste até voltar com o mesmo.
func _quadro(b: PackedByteArray) -> void:
	var id := b.decode_u16(1)
	match b[0]:
		1: if _fios.has(id): _fios[id].fila.append(b.slice(3))
		2: if _fios.has(id): _fios[id].aberto = false; _fios.erase(id)
		3: var f := Fio.new(); f.id = id; f.p = self; _fios[id] = f; S.chegou_ligacao(f)
func envia(id: int, d: PackedByteArray) -> int:
	if _ws == null: return ERR_UNAVAILABLE
	var b := PackedByteArray([1, id & 255, id >> 8]); b.append_array(d); return _ws.put_packet(b)
func varios(L: Array, d: PackedByteArray) -> void:   ## o mesmo recado para muita gente sobe uma vez só
	if _ws == null: return
	var b := PackedByteArray([4, L.size()]); for i in L: b.append(i & 255); b.append(i >> 8)
	b.append_array(d); _ws.put_packet(b)
func tira(id: int) -> void: _fios.erase(id); if _ws: _ws.put_packet(PackedByteArray([2, id & 255, id >> 8]))
func fecha() -> void:
	if _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text("fim"); _ws.poll(); _ws.close(); for k in 6: _ws.poll(); OS.delay_msec(15)
	_ws = null; if _linha: _linha.wait_to_finish(); _linha = null
	if _upnp and estado == "direto": _upnp.delete_port_mapping(Servidor.PORTA, "TCP")
	queue_free()

# ----------------------------------------------------------------- sem ponte: porta do roteador
func _direto() -> void:
	if _linha or estado in ["direto", "perto"]: return
	if arg("ponte") == "nao": estado = "perto"; mudou.emit(); return
	_linha = Thread.new(); _linha.start(_abre_porta.bind(S.porta))
func _abre_porta(porta: int) -> void:
	var u := UPNP.new(); var fora := ""
	if u.discover(2500) == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		fora = u.query_external_address(); if not publico(fora) or u.add_port_mapping(Servidor.PORTA, porta, "Ferrovento", "TCP", 86400) != UPNP.UPNP_RESULT_SUCCESS: fora = ""
	_pronto.call_deferred(u, fora)
func _pronto(u: UPNP, fora: String) -> void:
	if _linha: _linha.wait_to_finish(); _linha = null
	_upnp = u; estado = "perto" if fora == "" else "direto"; codigo = "" if fora == "" else cifra(fora); mudou.emit()
static func publico(e: String) -> bool:
	var p := e.split("."); if p.size() != 4 or not e.is_valid_ip_address(): return false
	var a := int(p[0]); var b := int(p[1]); return not (a in [0, 10, 127] or a >= 224 or a == 192 and b == 168 or a == 172 and b in range(16, 32) or a == 169 and b == 254 or a == 100 and b in range(64, 128))
static func cifra(e: String) -> String:   ## endereço vira um código de 7 letras (3 bits conferem se foi digitado certo)
	var n := 0; for x in e.split("."): n = n << 8 | int(x)
	n = n << 3 | _confere(n); var r := ""; for k in 7: r = LETRAS[n & 31] + r; n >>= 5
	return r
static func decifra(c: String) -> String:
	var n := 0; for x in c: n = n << 5 | LETRAS.find(x)
	var v := n >> 3; if n & 7 != _confere(v): return ""
	return "%d.%d.%d.%d" % [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255]
static func _confere(v: int) -> int: return ((v * 2654435761) & 0xffffffff) >> 29
static func limpa(t: String) -> String:   ## aceita minúscula, espaço e traço
	var r := ""; for x in t.to_upper(): if x in LETRAS: r += x
	return r
static func bonito(c: String) -> String: return c if c.length() < 6 else c.substr(0, 3) + "-" + c.substr(3)
