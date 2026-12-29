class_name Servidor extends Node
## O mundo compartilhado. Roda sozinho (--servidor) ou dentro do jogo de quem abriu o mundo.
## Guarda contas, personagens, mercado, correio, guildas, territórios e túmulos; repassa o que acontece em cada mapa.
const PORTA := 7575
const PORTA_AVISO := 7576
const PROTO := 2
const MAX_COOP := 8
const SO_GRANDE := ["entra", "nome", "salva", "apaga", "larga", "joga", "guilda", "feira", "carta", "pega"]   ## não existem no mundo cooperativo
const MAX_GRUPO := 10
const TAXA := 0.04          ## parte da venda que fica com a feira
const CUSTO_GUILDA := 2000
const DUR_TUMULO := 900.0
const T_DOMINIO := 60.0     ## segundos para tomar uma torre
class Pessoa:
	var id := 0
	var ws               ## WebSocketPeer ou Ponte.Fio
	var visto := 0.0
	var conta := ""
	var chave := ""      ## conta:vaga do personagem em jogo
	var nome := ""
	var canal := ""
	var ficha := {}
	var est := PackedFloat32Array()
	var novo := false
	var grupo := 0
	var convite := {}
	var duelo := 0
	var troca := {}
	var falou := 0.0
	var golpe := [0, 0.0] ## quem me acertou por último e quando
	var erros := 0
	var rival := false   ## cooperativo: veio para lutar
	var so := false      ## cooperativo: saiu do grupo por vontade própria
	var porta := Vector2.ZERO   ## onde estava antes de entrar na masmorra
var coop := false           ## mundo de uma pessoa, aberto para amigos com código: sem contas, cada um traz o próprio personagem
var livre := false          ## cooperativo: todo mundo pode ferir todo mundo
var segredo := ""           ## prova que a ligação é de quem abriu o mundo
var ponte: Ponte
var tcp := TCPServer.new()
var udp: PacketPeerUDP
var porta := PORTA
var nome_mundo := "Mundo de Ferrovento"
var pasta := "user://mundo"
var gente := {}             ## id -> Pessoa
var canais := {}            ## nome -> {id, gente, dono, rec, voltas, semente, torre}
var grupos := {}            ## id -> [ids]
var seq := 0
var contas := {}
var M := {"nomes": {}, "ordens": [], "correio": {}, "guildas": {}, "de_guilda": {}, "dominio": {}, "rank": {}, "tumulos": [], "seq": 1, "aluguel": 0.0}
var sujo := false
var _t := 0.0
var _seg := 0.0
var _grava := 0.0
var _anuncia := 0.0

func abrir(p := PORTA) -> bool:
	porta = p; if tcp.listen(porta) != OK: return false
	if coop: pasta = "user://coop"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta + "/p")); contas = _le("contas.json", {}); M = _le("mundo.json", {}).merged(M); M.seq = int(M.seq); Mundo.carrega_continente()
	for o in M.ordens: _inteiros(o.item); o.id = int(o.id); o.n = int(o.n); o.preco = int(o.preco)
	udp = PacketPeerUDP.new(); udp.set_broadcast_enabled(true); udp.set_dest_address("255.255.255.255", PORTA_AVISO)
	if coop: ponte = Ponte.new(); ponte.S = self; add_child(ponte)
	return true
func fechar(aviso := "") -> void:   ## com aviso, quem está dentro volta ao menu; sem aviso, tenta voltar sozinho
	gravar(); tcp.stop()
	if aviso != "":
		for g in gente.values(): if g.ws.get_ready_state() == WebSocketPeer.STATE_OPEN: g.ws.put_packet(var_to_bytes(["nao", aviso]))
		for k in 8: for g in gente.values(): g.ws.poll()
		OS.delay_msec(300)   # dá tempo de o recado chegar antes de a ligação fechar
	for g in gente.values(): g.ws.close(); g.ws.poll()
	gente.clear(); canais.clear(); grupos.clear(); set_process(false); if ponte: ponte.fecha(); ponte = null
func chegou_ligacao(w) -> Pessoa: seq += 1; var g := Pessoa.new(); g.id = seq; g.ws = w; g.visto = agora(); gente[g.id] = g; return g
func _le(a: String, padrao):
	var d := Arquivo.le(pasta + "/" + a); return padrao if d.is_empty() else d
func _escreve(a: String, tx: String) -> void:
	if not Arquivo.grava(pasta + "/" + a, tx): push_error("não consegui gravar " + a)
func gravar() -> void: _escreve("contas.json", JSON.stringify(contas)); _escreve("mundo.json", JSON.stringify(M)); sujo = false
func agora() -> float: return Time.get_unix_time_from_system()
func _inteiros(i: Dictionary) -> void: for k in ["t", "e", "q", "n"]: i[k] = int(i.get(k, 0))

# ----------------------------------------------------------------- rede
func _process(d: float) -> void:
	while tcp.is_connection_available():
		var s := tcp.take_connection(); var w := WebSocketPeer.new(); w.inbound_buffer_size = 1 << 20; w.outbound_buffer_size = 1 << 20; w.max_queued_packets = 4096
		if w.accept_stream(s) != OK or gente.size() >= 200: continue
		s.set_no_delay(true); chegou_ligacao(w)
	for g in gente.values():
		g.ws.poll(); var e: int = g.ws.get_ready_state()
		if e == WebSocketPeer.STATE_CLOSED or agora() - g.visto > (20.0 if g.conta != "" else 8.0): _saiu(g); continue
		while g.ws.get_ready_state() == WebSocketPeer.STATE_OPEN and g.ws.get_available_packet_count() > 0:
			var b: PackedByteArray = g.ws.get_packet(); if b.size() < 4: continue
			var m = bytes_to_var(b); g.visto = agora(); if m is Array and m.size() > 0 and m[0] is String: _chegou(g, m)
	_t += d; _seg += d; _grava += d; _anuncia += d
	if _t >= 0.1: _t = 0.0; _tique()
	if _seg >= 1.0: _seg -= 1.0; _segundo()
	if _grava >= 5.0: _grava = 0.0; if sujo: gravar()
	if _anuncia >= 2.0: _anuncia = 0.0; udp.put_packet(("FERROVENTO|%s|%d|%d|%s" % [nome_mundo.replace("|", ""), porta, gente.size(), "coop" if coop else ""]).to_utf8_buffer())
func _saiu(g: Pessoa) -> void:
	if not gente.has(g.id): return
	if g.ws.get_ready_state() == WebSocketPeer.STATE_OPEN: g.ws.close()
	_deixa_canal(g); _deixa_grupo(g); _fim_troca(g); _fim_duelo(g, false); gente.erase(g.id); if g.nome != "": _sistema(g.nome + " saiu")
func manda(g, m: Array) -> void: if g and g.ws.get_ready_state() == WebSocketPeer.STATE_OPEN: g.ws.put_packet(var_to_bytes(m))
func diz(g, t: String, ruim := false) -> void: manda(g, ["diz", t, ruim])
func todos(m: Array, menos := 0) -> void: for g in gente.values(): if g.chave != "" and g.id != menos: manda(g, m)
func no_canal(c: String, m: Array, menos := 0) -> void:
	if not canais.has(c): return
	var b := var_to_bytes(m); var longe := []
	for i in canais[c].gente:
		if i == menos or not gente.has(i) or gente[i].ws.get_ready_state() != WebSocketPeer.STATE_OPEN: continue
		if gente[i].ws is Ponte.Fio: longe.append(gente[i].ws.id)
		else: gente[i].ws.put_packet(b)
	if longe.size() > 0: ponte.varios(longe, b)
func _sistema(t: String) -> void: todos(["fala", "mundo", "", t])
const LIVRES := ["entra", "visita", "ping"]
const DE_CONTA := ["nome", "salva", "apaga", "joga"]
func _chegou(g: Pessoa, m: Array) -> void:
	var o: String = m[0]; if g.conta == "" and not o in LIVRES: return
	if g.chave == "" and not o in LIVRES + DE_CONTA: return
	if coop and o in SO_GRANDE:
		if o == "entra": manda(g, ["nao", "Este mundo é cooperativo: entre pelo código"])
		return
	if has_method("op_" + o): call("op_" + o, g, m)
func op_ping(g: Pessoa, m: Array) -> void: manda(g, ["pong", m[1]])

# ----------------------------------------------------------------- cooperativo
func op_visita(g: Pessoa, m: Array) -> void:   # ["visita", segredo do aparelho, nome, papel (0 companheiro, 1 rival), proto, segredo do dono]
	if not coop or g.conta != "": return
	if int(m[4]) != PROTO: manda(g, ["nao", "Quem abriu este mundo usa outra versão do jogo"]); return
	var dono: bool = segredo != "" and String(m[5]) == segredo; var u := String(m[1]).sha256_text().substr(0, 20); var n := limpo(String(m[2]), 16); if n == "": n = "Viajante"
	if contas.get(u, {}).get("banido", false) and not dono: manda(g, ["nao", "Você foi banido deste mundo"]); return
	for x in gente.values(): if x.conta == u and x != g: _saiu(x)   # a mesma pessoa voltando
	if not dono and gente.values().filter(func(x): return x.conta != "").size() >= MAX_COOP: manda(g, ["nao", "Esse mundo está cheio"]); return
	var livre_n := n; var k := 2; while por_nome(livre_n): livre_n = "%s %d" % [n, k]; k += 1
	contas[u] = {"adm": dono, "em": agora()}; g.conta = u; g.chave = u + ":0"; g.nome = livre_n; g.rival = int(m[3]) == 1 and not dono; M.nomes[livre_n.to_lower()] = {"c": g.chave, "n": livre_n}; if not M.rank.has(g.chave): M.rank[g.chave] = {"nome": livre_n, "abates": 0, "mortes": 0}
	var h := anfitriao(); var onde := _porta_de(h) if h and h != g else []
	manda(g, ["dentro", g.id, nome_mundo, {}, dono, {"livre": livre, "onde": onde, "nome": livre_n, "rival": g.rival}]); sujo = true
	_sistema("%s %s" % [g.nome, "abriu o mundo" if dono else ("invadiu o mundo como rival" if g.rival else "chegou como companheiro")]); _junta_coop()
func anfitriao() -> Pessoa:
	for g in gente.values(): if g.conta != "" and contas[g.conta].get("adm", false): return g
	return null
func _porta_de(g: Pessoa) -> Array:   # [mapa, x, z]; dentro de masmorra vale a entrada dela
	if g == null or g.canal == "" or g.est.size() < Rede.EST: return []
	return [zona_de(g.canal), g.porta.x, g.porta.y] if eh_inst(g.canal) else [g.canal, g.est[0], g.est[2]]
func _junta_coop() -> void:   # companheiros e anfitrião são sempre um grupo só
	var h := anfitriao(); var L := gente.values().filter(func(g): return g.chave != "" and not g.rival and not g.so); if h == null or L.size() < 2: return
	if h.grupo == 0 or not grupos.has(h.grupo): seq += 1; h.grupo = seq; grupos[seq] = [h.id]
	for g in L: if g.grupo != h.grupo: _deixa_grupo(g); g.grupo = h.grupo; grupos[h.grupo].append(g.id)
	for i in grupos[h.grupo]: var x: Pessoa = gente[i]; x.ficha["grupo"] = x.grupo; if x.canal != "": no_canal(x.canal, ["ficha", x.id, x.ficha], x.id)
func op_livre(g: Pessoa, m: Array) -> void:
	if not coop or g != anfitriao(): return
	livre = bool(m[1]); todos(["livre", livre]); _sistema("Luta livre ligada: todos podem se ferir" if livre else "Luta livre desligada")
func op_papel(g: Pessoa, m: Array) -> void:   # trocar de lado: 1 rival, 0 companheiro
	if not coop or g == anfitriao() or g.rival == bool(m[1]): return
	g.rival = bool(m[1]); g.so = false
	if g.rival: _deixa_grupo(g)
	else: _junta_coop()
	manda(g, ["papel", g.rival]); _sistema("%s agora é %s" % [g.nome, "rival" if g.rival else "companheiro"])
func op_onde(g: Pessoa, m: Array) -> void:
	if not coop or g.rival: return
	var v: Pessoa = gente.get(int(m[1])) if int(m[1]) else anfitriao(); if v == null or v == g: return
	var o := _porta_de(v); if o.is_empty(): diz(g, v.nome + " está viajando. Tente de novo.", true)
	else: manda(g, ["onde", v.nome, o])

# ----------------------------------------------------------------- contas
func _resumo(s: String, sal: String) -> String:
	var x := (sal + s).sha256_buffer(); for k in 4000: var c := HashingContext.new(); c.start(HashingContext.HASH_SHA256); c.update(x); x = c.finish()
	return x.hex_encode()
static func limpo(t: String, n: int) -> String:
	var r := ""; for c in t.strip_edges(): if c.unicode_at(0) >= 32 and c != "[" and c != "]": r += c
	return r.substr(0, n)
func op_entra(g: Pessoa, m: Array) -> void:   # ["entra", usuario, chave, criar, proto]
	if g.conta != "": return
	if int(m[4]) != PROTO: manda(g, ["nao", "Este mundo usa outra versão do jogo"]); return
	var u := limpo(String(m[1]), 20).to_lower(); var s := String(m[2])
	if u.length() < 3 or not u.is_valid_filename() or ":" in u or "." in u or "/" in u: manda(g, ["nao", "Usuário precisa de 3 letras ou mais, só letras e números"]); return
	if m[3]:
		if contas.has(u): manda(g, ["nao", "Este usuário já existe"]); return
		var sal := Crypto.new().generate_random_bytes(12).hex_encode(); contas[u] = {"sal": sal, "h": _resumo(s, sal), "em": agora(), "adm": contas.is_empty()}; sujo = true
	else:
		var c: Dictionary = contas.get(u, {}); if c.is_empty() or c.h != _resumo(s, c.sal):
			g.erros += 1; manda(g, ["nao", "Usuário ou senha errados"]); if g.erros > 5: g.ws.close()
			return
		if c.get("banido", false): manda(g, ["nao", "Esta conta foi banida deste mundo"]); return
	for x in gente.values(): if x.conta == u and x != g: manda(x, ["nao", "Sua conta entrou em outro aparelho"]); _saiu(x)
	g.conta = u; var F := {}; for k in 3: F[k] = _pers(u, k)
	manda(g, ["dentro", g.id, nome_mundo, F, contas[u].get("adm", false)])
func _arq(u: String, k: int) -> String: return "p/%s_%d.json" % [u, k]
func _pers(u: String, k: int) -> Dictionary: return _le(_arq(u, k), {})
func op_nome(g: Pessoa, m: Array) -> void:   # reserva o nome do personagem novo
	var k := clampi(int(m[1]), 0, 2); var n := limpo(String(m[2]), 16); var c := "%s:%d" % [g.conta, k]; var l := n.to_lower()
	if n.length() < 3: manda(g, ["nome", false, "O nome precisa de 3 letras ou mais"]); return
	if M.nomes.has(l) and M.nomes[l].c != c: manda(g, ["nome", false, "Já existe alguém com esse nome"]); return
	_solta_nome(c); M.nomes[l] = {"c": c, "n": n}; sujo = true; manda(g, ["nome", true, n])
func _solta_nome(c: String) -> void: for l in M.nomes.keys(): if M.nomes[l].c == c: M.nomes.erase(l)
func op_salva(g: Pessoa, m: Array) -> void:
	var k := clampi(int(m[1]), 0, 2); var tx := String(m[2]); if tx.length() > 600000: return
	var d = JSON.parse_string(tx); if not d is Dictionary or not d.has("nome"): return
	var c := "%s:%d" % [g.conta, k]; var l := String(d.nome).to_lower(); if not M.nomes.has(l) or M.nomes[l].c != c: return
	_escreve(_arq(g.conta, k), tx); var x := 0; for t in d.get("talentos", {}).values(): x += int(t[0])
	var r: Dictionary = M.rank.get(c, {"abates": 0, "mortes": 0}); r.nome = String(d.nome); r.talento = x; r.reis = int(d.get("reis", 0)); M.rank[c] = r; sujo = true
func op_apaga(g: Pessoa, m: Array) -> void:
	var k := clampi(int(m[1]), 0, 2); var c := "%s:%d" % [g.conta, k]; if g.chave == c: return
	Arquivo.apaga(pasta + "/" + _arq(g.conta, k)); _solta_nome(c); _tira_membro(c); M.rank.erase(c); M.correio.erase(c); M.ordens = M.ordens.filter(func(o): return o.dono != c); sujo = true
func op_joga(g: Pessoa, m: Array) -> void:   # escolheu o personagem
	var c := "%s:%d" % [g.conta, clampi(int(m[1]), 0, 2)]; var l := String(m[2]).to_lower(); if not M.nomes.has(l) or M.nomes[l].c != c: diz(g, "Personagem não reconhecido", true); return
	var novo: bool = g.chave != c; g.chave = c; g.nome = M.nomes[l].n; manda(g, ["jogando"]); _manda_guilda(c); _manda_correio(g); manda(g, ["dominios", _dominios()])
	if novo: _sistema(g.nome + " entrou no mundo")

# ----------------------------------------------------------------- mapas
func _canal(n: String) -> Dictionary:
	if not canais.has(n): canais[n] = {"id": n, "gente": [], "dono": 0, "rec": {}, "voltas": {}, "semente": randi(), "torre": {}, "vazio": 0.0}
	return canais[n]
static func zona_de(c: String) -> String: return c.get_slice("/", 0)
static func eh_inst(c: String) -> bool: return "/" in c
func op_ficha(g: Pessoa, m: Array) -> void: g.ficha = _ficha(g, m[1]); no_canal(g.canal, ["ficha", g.id, g.ficha], g.id)
func _ficha(g: Pessoa, f: Dictionary) -> Dictionary:
	f["nome"] = g.nome; var u: Dictionary = guilda_de(g.chave); f["guilda"] = u.get("nome", ""); f["tag"] = u.get("tag", ""); f["grupo"] = g.grupo; return f
func op_canal(g: Pessoa, m: Array) -> void:   # ["canal", zona, ficha, estado, [torre x, z]]
	if Mundo.zonas.has(m[1]): _entra(g, m[1], m[2], m[3], [] if coop else m[4])
func op_inst(g: Pessoa, m: Array) -> void:   # ["inst", índice da entrada, sozinho, ficha, estado]
	var z := zona_de(g.canal); if z == "": return
	if not eh_inst(g.canal) and g.est.size() >= Rede.EST: g.porta = Vector2(g.est[0], g.est[2])
	var b := "%s/%d/" % [z, int(m[1])]; var n := ""
	var junto: bool = not m[2] and g.grupo > 0; b += ("g%d" % g.grupo) if junto else ("p%d" % g.id)
	for c in canais: if junto and c.begins_with(b + ".") and canais[c].gente.size() > 0 and not canais[c].get("fim", false): n = c
	if n == "": seq += 1; n = "%s.%d" % [b, seq]
	_entra(g, n, m[3], m[4], [])
func op_inst_fim(g: Pessoa, _m: Array) -> void: if canais.has(g.canal): canais[g.canal]["fim"] = true
func op_fora(g: Pessoa, _m: Array) -> void: _deixa_canal(g)
func _entra(g: Pessoa, n: String, f: Dictionary, e: PackedFloat32Array, torre: Array) -> void:
	_deixa_canal(g); var c := _canal(n); g.canal = n; g.ficha = _ficha(g, f); g.est = e; g.novo = true; var L := []
	for i in c.gente: L.append([i, gente[i].ficha, gente[i].est])
	c.gente.append(g.id); if c.dono == 0: c.dono = g.id
	var a := agora(); for k in c.rec.keys(): if c.rec[k][1] < a: c.rec.erase(k)
	for k in c.voltas.keys(): if c.voltas[k] < a: c.voltas.erase(k)
	var V := {}; for k in c.voltas: V[k] = c.voltas[k] - a
	var R := {}; for k in c.rec: R[k] = [c.rec[k][0], c.rec[k][1] - a]
	if torre.size() == 2 and c.torre.is_empty() and Mundo.zonas[zona_de(n)].tipo != "cidade" and Mundo.zonas[zona_de(n)].t >= 5: c.torre = {"p": Vector2(torre[0], torre[1]), "f": 0.0, "g": ""}
	manda(g, ["canal", n, c.dono, L, c.semente, R, V, _tumulos(n), fmod(a / 960.0, 1.0), _torre(c)]); no_canal(n, ["chegou", g.id, g.ficha, g.est], g.id)
func _deixa_canal(g: Pessoa) -> void:
	if g.canal == "" or not canais.has(g.canal): g.canal = ""; return
	var c: Dictionary = canais[g.canal]; c.gente.erase(g.id); no_canal(g.canal, ["foi", g.id])
	if c.dono == g.id: _novo_dono(c)
	if c.gente.is_empty(): c.vazio = agora(); if eh_inst(c.id): canais.erase(c.id)
	g.canal = ""
func _novo_dono(c: Dictionary) -> void:   # quem cuida das criaturas do mapa
	var ant: int = c.dono; c.dono = 0
	for i in c.gente: if i != ant and agora() - gente[i].visto < 1.0: c.dono = i; break
	if c.dono == 0 and c.gente.size() > 0: c.dono = c.gente[0]
	if c.dono != ant: no_canal(c.id, ["dono", c.dono])
func op_e(g: Pessoa, m: Array) -> void: if m[1] is PackedFloat32Array and m[1].size() == Rede.EST: g.est = m[1]; g.novo = true
func op_r(g: Pessoa, m: Array) -> void: no_canal(g.canal, ["r", g.id, m[1]], g.id)   # magia, golpe, gesto: cada um repete na sua tela
func _dono(g: Pessoa) -> bool: return canais.has(g.canal) and canais[g.canal].dono == g.id
func op_c(g: Pessoa, m: Array) -> void: if _dono(g): no_canal(g.canal, ["c", m[1]], g.id)
func op_cl(g: Pessoa, m: Array) -> void: if _dono(g): no_canal(g.canal, ["cl", m[1]], g.id)
func op_ch(g: Pessoa, m: Array) -> void: if _dono(g): no_canal(g.canal, m, g.id)
func op_cb(g: Pessoa, m: Array) -> void: if _dono(g): no_canal(g.canal, m, g.id)
func op_cm(g: Pessoa, m: Array) -> void: if _dono(g): no_canal(g.canal, m, g.id)
func op_gv(g: Pessoa, m: Array) -> void: if _dono(g): canais[g.canal].voltas[int(m[1])] = agora() + clampf(m[2], 0, 900); no_canal(g.canal, m, g.id)
func op_dc(g: Pessoa, m: Array) -> void: if canais.has(g.canal): manda(gente.get(canais[g.canal].dono), ["dc", g.id, m[1]])
func op_rec(g: Pessoa, m: Array) -> void: if canais.has(g.canal): canais[g.canal].rec[int(m[1])] = [int(m[2]), agora() + clampf(m[3], 0, 400)]; no_canal(g.canal, m, g.id)
func _tique() -> void:
	for c in canais.values():
		if c.gente.size() < 2: continue
		var L := []; for i in c.gente: if gente[i].novo: L.append([i, gente[i].est]); gente[i].novo = false
		if L.size() > 0: no_canal(c.id, ["e", L])
func _segundo() -> void:
	var a := agora()
	for n in canais.keys():
		var c: Dictionary = canais[n]
		if c.gente.is_empty(): if a - c.vazio > 420: canais.erase(n); continue
		if c.gente.size() > 1 and gente.has(c.dono) and a - gente[c.dono].visto > 2.0: _novo_dono(c)
		if not c.torre.is_empty(): _disputa(c)
	for k in grupos:
		var L := []
		for i in grupos[k]: var g: Pessoa = gente[i]; L.append([i, g.nome, (g.est[4] / maxf(g.est[5], 1)) if g.est.size() > 5 else 1.0, zona_de(g.canal), g.canal])
		for i in grupos[k]: manda(gente[i], ["grupo", k, L])
	var antes: int = M.tumulos.size(); M.tumulos = M.tumulos.filter(func(t): return t.ate > a); if M.tumulos.size() != antes: sujo = true
	if a - M.aluguel > 600.0:
		var paga: bool = M.aluguel > 0; M.aluguel = a; sujo = true
		if paga: for z in M.dominio: if M.guildas.has(M.dominio[z]): M.guildas[M.dominio[z]].cofre += 40 * int(pow(1.8, Mundo.zonas[z].t - 3)); _manda_a_guilda(M.dominio[z])

# ----------------------------------------------------------------- jogador contra jogador
func perigo(g: Pessoa) -> int:   # 0 cidade, 1-8 nível do lugar
	if g.canal == "" or g.est.size() < Rede.EST: return 0
	var z: Dictionary = Mundo.zonas[zona_de(g.canal)]; return int(g.est[9]) if z.tipo == "cidade" else int(z.t)
func podem(a: Pessoa, b: Pessoa) -> bool:
	if a.canal != b.canal or a == b: return false
	if a.duelo == b.id and b.duelo == a.id: return true
	if coop: return perigo(a) > 0 and perigo(b) > 0 and (livre or not eh_inst(a.canal) and (a.rival or b.rival))
	if a.grupo and a.grupo == b.grupo or eh_inst(a.canal): return false
	var u: String = M.de_guilda.get(a.chave, ""); if u != "" and u == M.de_guilda.get(b.chave, ""): return false
	var f := mini(perigo(a), perigo(b)); if f >= 5: return true
	return f >= 3 and (int(a.est[7]) & 8 != 0 or int(b.est[7]) & 8 != 0)
func op_dj(g: Pessoa, m: Array) -> void:   # ["dj", vítima, [dano, crítico, elemento, estado, puxa, ponto]]
	var v: Pessoa = gente.get(int(m[1])); if v == null or not podem(g, v) or g.est.size() < Rede.EST or v.est.size() < Rede.EST: return
	if Vector2(g.est[0] - v.est[0], g.est[2] - v.est[2]).length() > 34.0: return
	var d: Array = m[2]; d[0] = clampf(float(d[0]), 0, g.est[10] * 14.0); v.golpe = [g.id, agora()]; manda(v, ["dj", g.id, d])
func op_morri(g: Pessoa, m: Array) -> void:   # ["morri", réis perdidos, itens, zona, x, z]
	var q: Pessoa = gente.get(g.golpe[0]) if agora() - g.golpe[1] < 12.0 else null; var itens := []; for i in (m[2] as Array).slice(0, 80): if i is Dictionary: var x := _item(i, true); if not x.is_empty(): itens.append(x)
	if itens.size() > 0 and Mundo.zonas.has(m[3]):
		M.seq += 1; var t := {"id": M.seq, "zona": m[3], "x": float(m[4]), "z": float(m[5]), "itens": itens, "nome": g.nome, "ate": agora() + DUR_TUMULO}; M.tumulos.append(t); no_canal(t.zona, ["tumulo", [t.id, t.x, t.z, t.nome]])
	if M.rank.has(g.chave): M.rank[g.chave].mortes = int(M.rank[g.chave].mortes) + 1
	if q and q != g:
		if M.rank.has(q.chave): M.rank[q.chave].abates = int(M.rank[q.chave].abates) + 1
		var r := clampi(int(m[1]), 0, 10000000); manda(q, ["venceu", g.nome, r]); _sistema("%s derrotou %s em %s" % [q.nome, g.nome, Mundo.zonas[zona_de(g.canal)].nome if g.canal != "" else "terras distantes"])
	g.golpe = [0, 0.0]; sujo = true
func _tumulos(z: String) -> Array: return M.tumulos.filter(func(t): return t.zona == z).map(func(t): return [int(t.id), t.x, t.z, t.nome])
func op_pega(g: Pessoa, m: Array) -> void:   # ["pega", túmulo, espaços livres]
	for t in M.tumulos:
		if int(t.id) != int(m[1]) or t.zona != g.canal: continue
		if Vector2(g.est[0] - t.x, g.est[2] - t.z).length() > 6.0: return
		var n := clampi(int(m[2]), 0, 99); var L: Array = t.itens.slice(0, n); t.itens = t.itens.slice(n); manda(g, ["recebe", L, 0, "Você pegou o espólio de " + t.nome]); sujo = true
		if t.itens.is_empty(): M.tumulos.erase(t); no_canal(g.canal, ["tumulo_foi", int(t.id)])
		else: diz(g, "Mochila cheia: %d itens ficaram" % t.itens.size(), true)
		return
func op_duelo(g: Pessoa, m: Array) -> void:
	var v: Pessoa = gente.get(int(m[1])); if v == null or v.canal != g.canal or v.duelo or g.duelo: diz(g, "Não dá para duelar agora", true); return
	_convida(g, v, "duelo", "%s chama você para um duelo" % g.nome)
func op_larga(g: Pessoa, _m: Array) -> void: _deixa_canal(g); _deixa_grupo(g); _fim_troca(g); _fim_duelo(g, false); g.chave = ""; g.nome = ""   # voltou para a escolha de personagem
func op_perdi(g: Pessoa, _m: Array) -> void: _fim_duelo(g, true)
func _fim_duelo(g: Pessoa, perdeu: bool) -> void:
	if g.duelo == 0: return
	var v: Pessoa = gente.get(g.duelo); g.duelo = 0; manda(g, ["duelo", 0])
	if v: v.duelo = 0; manda(v, ["duelo", 0]); no_canal(g.canal, ["fala", "mapa", "", "%s venceu o duelo contra %s" % [v.nome, g.nome]]) if perdeu else null

# ----------------------------------------------------------------- convites, grupo, conversa
func _convida(g: Pessoa, v: Pessoa, tp: String, tx: String) -> void: v.convite = {"tipo": tp, "de": g.id, "ate": agora() + 30}; manda(v, ["convite", tp, tx]); diz(g, "Convite enviado para " + v.nome)
func op_responde(g: Pessoa, m: Array) -> void:
	var c := g.convite; g.convite = {}; if c.is_empty() or c.ate < agora(): return
	var a: Pessoa = gente.get(c.de); if a == null: return
	if not m[1]: diz(a, g.nome + " recusou", true); return
	match c.tipo:
		"grupo":
			_deixa_grupo(g); if a.grupo == 0 or not grupos.has(a.grupo): seq += 1; a.grupo = seq; grupos[seq] = [a.id]
			if grupos[a.grupo].size() >= MAX_GRUPO: diz(g, "O grupo está cheio", true); return
			grupos[a.grupo].append(g.id); g.grupo = a.grupo; g.so = false; for i in grupos[a.grupo]: diz(gente[i], g.nome + " entrou no grupo")
			for x in [a, g]: x.ficha["grupo"] = x.grupo; no_canal(x.canal, ["ficha", x.id, x.ficha], x.id)
		"guilda":
			var u: String = M.de_guilda.get(a.chave, ""); if u == "" or M.de_guilda.has(g.chave): diz(a, g.nome + " já tem guilda", true); return
			M.guildas[u].membros[g.chave] = {"nome": g.nome, "cargo": 0}; M.de_guilda[g.chave] = u; sujo = true; _manda_a_guilda(u); _refaz_ficha(g); _para_guilda(u, ["fala", "guilda", "", g.nome + " entrou na guilda"])
		"duelo":
			if a.duelo or g.duelo or a.canal != g.canal: return
			a.duelo = g.id; g.duelo = a.id; manda(a, ["duelo", g.id]); manda(g, ["duelo", a.id])
		"troca":
			if a.canal != g.canal or not a.troca.is_empty() or not g.troca.is_empty(): return
			a.troca = {"com": g.id, "itens": [], "reis": 0, "ok": false}; g.troca = {"com": a.id, "itens": [], "reis": 0, "ok": false}; _mostra_troca(a); _mostra_troca(g)
func op_grupo(g: Pessoa, m: Array) -> void:
	match m[1]:
		"chama":
			var v: Pessoa = gente.get(int(m[2])); if v == null or v == g: return
			if v.grupo: diz(g, v.nome + " já está em um grupo", true); return
			if g.grupo and grupos[g.grupo][0] != g.id: diz(g, "Só o líder convida", true); return
			_convida(g, v, "grupo", "%s chama você para o grupo" % g.nome)
		"sai": g.so = true; _deixa_grupo(g)
		"tira": var v: Pessoa = gente.get(int(m[2])); if v and g.grupo and v.grupo == g.grupo and grupos[g.grupo][0] == g.id: _deixa_grupo(v); diz(v, "Você saiu do grupo", true)
func _deixa_grupo(g: Pessoa) -> void:
	if g.grupo == 0: return
	var k := g.grupo; g.grupo = 0; g.ficha["grupo"] = 0; manda(g, ["grupo", 0, []]); no_canal(g.canal, ["ficha", g.id, g.ficha], g.id); if not grupos.has(k): return
	grupos[k].erase(g.id); if grupos[k].size() < 2: for i in grupos[k]: gente[i].grupo = 0; gente[i].ficha["grupo"] = 0; manda(gente[i], ["grupo", 0, []]); no_canal(gente[i].canal, ["ficha", i, gente[i].ficha], i)
	if grupos[k].size() < 2: grupos.erase(k)
func op_fala(g: Pessoa, m: Array) -> void:   # ["fala", onde, texto, nome]
	var a := agora(); if a - g.falou < 0.6: return
	g.falou = a; var t := limpo(String(m[2]), 160); if t == "": return
	if t.begins_with("/") and _comando(g, t): return
	var s := ["fala", m[1], g.nome, t]
	match m[1]:
		"mapa": no_canal(g.canal, s)
		"mundo": todos(s)
		"grupo": if g.grupo: for i in grupos[g.grupo]: manda(gente[i], s)
		"guilda": _para_guilda(M.de_guilda.get(g.chave, ""), s)
		"sussurro":
			var v := por_nome(String(m[3])); if v == null: diz(g, "%s não está no mundo" % m[3], true); return
			manda(v, s); manda(g, ["fala", "sussurro", "para " + v.nome, t])
func por_nome(n: String) -> Pessoa:
	for g in gente.values(): if g.chave != "" and g.nome.to_lower() == n.strip_edges().to_lower(): return g
	return null
func _comando(g: Pessoa, t: String) -> bool:   # só quem abriu o mundo (primeira conta)
	if not contas[g.conta].get("adm", false): return false
	var c := t.get_slice(" ", 0); var n := t.substr(c.length()).strip_edges(); var v := por_nome(n)
	match c:
		"/expulsar": if v: manda(v, ["nao", "Você foi expulso deste mundo"]); _saiu(v)
		"/banir": if v and v != g: contas[v.conta]["banido"] = true; sujo = true; manda(v, ["nao", "Você foi banido deste mundo"]); _saiu(v)
		"/perdoar": var l := n.to_lower(); if M.nomes.has(l): contas[String(M.nomes[l].c).get_slice(":", 0)].erase("banido"); sujo = true
		"/aviso": _sistema(n)
		_: return false
	diz(g, "Feito"); return true
func op_quem(g: Pessoa, _m: Array) -> void:
	var L := []; for x in gente.values(): if x.chave != "": L.append([x.id, x.nome, _tag(x.chave), zona_de(x.canal), x.canal == g.canal, x.rival, coop and contas[x.conta].get("adm", false)])
	manda(g, ["quem", L])
func op_rank(g: Pessoa, _m: Array) -> void:
	var L := []; for c in M.rank: var r: Dictionary = M.rank[c]; L.append([r.nome, _tag(c), int(r.get("talento", 0)), int(r.abates), int(r.reis)])
	var U := []; for u in M.guildas: U.append([u, M.guildas[u].tag, M.guildas[u].membros.size(), M.dominio.values().count(u)])
	var S := {}; for k in [2, 3, 4]: L.sort_custom(func(a, b): return a[k] > b[k]); S[k] = L.slice(0, 20)
	U.sort_custom(func(a, b): return a[3] * 1000 + a[2] > b[3] * 1000 + b[2]); manda(g, ["rank", S, U.slice(0, 20)])

# ----------------------------------------------------------------- troca direta
func op_troca(g: Pessoa, m: Array) -> void:
	match m[1]:
		"chama": var v: Pessoa = gente.get(int(m[2])); if v and v != g and v.canal == g.canal and v.troca.is_empty() and g.troca.is_empty(): _convida(g, v, "troca", "%s quer trocar com você" % g.nome)
		"sai": _fim_troca(g)
		"poe":
			if g.troca.is_empty(): return
			var L := []; for i in (m[2] as Array).slice(0, 12): var x := _item(i, true); if not x.is_empty(): L.append(x)
			g.troca.itens = L; g.troca.reis = clampi(int(m[3]), 0, 1000000000); g.troca.ok = false; var v: Pessoa = gente.get(g.troca.com); if v: v.troca.ok = false; _mostra_troca(v)
			_mostra_troca(g)
		"ok":
			if g.troca.is_empty(): return
			var v: Pessoa = gente.get(g.troca.com); if v == null: return
			g.troca.ok = true
			if v.troca.ok:
				var a: Dictionary = g.troca; var b: Dictionary = v.troca; g.troca = {}; v.troca = {}; manda(g, ["troca_feita", a.itens, a.reis, b.itens, b.reis]); manda(v, ["troca_feita", b.itens, b.reis, a.itens, a.reis])
			else: _mostra_troca(g); _mostra_troca(v)
func _mostra_troca(g: Pessoa) -> void: var v: Pessoa = gente.get(g.troca.com); if v: manda(g, ["troca", v.nome, g.troca.itens, g.troca.reis, g.troca.ok, v.troca.itens, v.troca.reis, v.troca.ok])
func _fim_troca(g: Pessoa) -> void:
	if g.troca.is_empty(): return
	var v: Pessoa = gente.get(g.troca.com); g.troca = {}; manda(g, ["troca", ""]); if v: v.troca = {}; manda(v, ["troca", ""]); diz(v, "A troca foi cancelada", true)

# ----------------------------------------------------------------- feira entre jogadores e correio
func _item(i: Dictionary, carga := false) -> Dictionary:
	var d := {"id": String(i.get("id", "")), "t": clampi(int(i.get("t", 1)), 1, 8), "e": clampi(int(i.get("e", 0)), 0, 4), "q": clampi(int(i.get("q", 0)), 0, 2), "n": clampi(int(i.get("n", 1)), 1, 999)}
	return {} if d.id == "" or d.id.length() > 30 or d.id == "carga" and not carga else d
func _igual(a: Dictionary, b: Dictionary) -> bool: return a.id == b.id and a.t == b.t and a.e == b.e and a.q == b.q
func carta(c: String, tx: String, reis: int, itens := []) -> void:
	if not M.correio.has(c): M.correio[c] = []
	M.seq += 1; M.correio[c].append({"id": M.seq, "tx": tx, "reis": reis, "itens": itens}); if M.correio[c].size() > 60: _junta(M.correio[c])
	sujo = true; for g in gente.values(): if g.chave == c: _manda_correio(g)
func _junta(L: Array) -> void:   # caixa cheia: as cartas só de dinheiro viram uma
	var s := 0; for k in range(L.size() - 1, -1, -1): if L[k].itens.is_empty(): s += int(L[k].reis); L.remove_at(k)
	M.seq += 1; L.append({"id": M.seq, "tx": "Vendas somadas", "reis": s, "itens": []})
func _manda_correio(g: Pessoa) -> void: manda(g, ["correio", M.correio.get(g.chave, [])])
func op_carta(g: Pessoa, m: Array) -> void:   # abre uma carta: ["carta", id, espaços]
	for c in M.correio.get(g.chave, []):
		if int(c.id) != int(m[1]): continue
		if c.itens.size() > int(m[2]): diz(g, "Libere espaço na mochila", true); return
		M.correio[g.chave].erase(c); sujo = true; manda(g, ["recebe", c.itens, int(c.reis), ""]); _manda_correio(g); return
func op_feira(g: Pessoa, m: Array) -> void:   # ["feira", "ver"|"vende"|"pede"|"compra"|"entrega"|"tira", ...]
	var z := zona_de(g.canal); if z == "" or Mundo.zonas[z].tipo != "cidade": return
	match m[1]:
		"vende", "pede":   # item (com n), preço de cada
			var i := _item(m[2]); var p := clampi(int(m[3]), 1, 100000000); var v: bool = m[1] == "vende"; var minhas: int = M.ordens.filter(func(o): return o.dono == g.chave).size()
			if i.is_empty() or minhas >= 30: manda(g, ["recebe", [m[2]] if v else [], 0 if v else int(m[3]) * int(m[2].get("n", 1)), "Você já tem 30 ofertas abertas"]); return
			var falta: int = i.n; var L: Array = M.ordens.filter(func(o): return o.cidade == z and o.v != v and o.dono != g.chave and _igual(o.item, i) and (o.preco >= p if v else o.preco <= p)); L.sort_custom(func(a, b): return a.preco > b.preco if v else a.preco < b.preco)
			for o in L:
				if falta <= 0: break
				var k := mini(falta, o.n); falta -= k; _fecha(o, k, g); if not v and o.preco < p: carta(g.chave, "Troco da compra", (p - o.preco) * k)
			if falta > 0: i.erase("n"); i["n"] = falta; M.seq += 1; M.ordens.append({"id": M.seq, "v": v, "cidade": z, "item": i, "n": falta, "preco": p, "dono": g.chave, "nome": g.nome, "em": agora()})
			sujo = true; diz(g, "Oferta colocada na feira" if falta > 0 else "Negócio fechado na hora: veja o correio")
		"compra", "entrega":   # oferta, quantidade: o jogo já tirou o dinheiro ou o item de quem pediu
			var v: bool = m[1] == "compra"; var n := clampi(int(m[3]), 1, 999)
			for o in M.ordens:
				if o.id != int(m[2]) or o.v != v or o.cidade != z or o.dono == g.chave: continue
				var k := mini(n, o.n); var falta := n - k; if falta > 0: var i: Dictionary = o.item.duplicate(); i.n = falta; carta(g.chave, "Devolução da feira", o.preco * falta if v else 0, [] if v else [i])
				_fecha(o, k, g); sujo = true; diz(g, "Negócio fechado: veja o correio"); op_feira(g, ["feira", "ver"]); return
			if v: manda(g, ["recebe", [], int(m[4]) * n, "Essa oferta acabou"])
			else: var i := _item(m[4]); i.n = n; manda(g, ["recebe", [i], 0, "Essa oferta acabou"])
		"tira":
			for o in M.ordens:
				if o.id != int(m[2]) or o.dono != g.chave: continue
				M.ordens.erase(o); var i: Dictionary = o.item.duplicate(); i.n = o.n; carta(g.chave, "Oferta retirada", 0 if o.v else o.preco * o.n, [i] if o.v else []); sujo = true; break
	manda(g, ["feira", M.ordens.filter(func(o): return o.cidade == z).slice(-400).map(func(o): return {"id": o.id, "v": o.v, "item": o.item, "n": o.n, "preco": o.preco, "nome": o.nome, "minha": o.dono == g.chave})])
func _fecha(o: Dictionary, k: int, g: Pessoa) -> void:   # fecha k unidades da oferta com g
	var i: Dictionary = o.item.duplicate(); i.n = k; var vend: String = o.dono if o.v else g.chave; var comp: String = g.chave if o.v else o.dono; var tot: int = o.preco * k
	carta(vend, "Vendido: %d × %s" % [k, Dados.nome(i)], tot - int(tot * TAXA)); var L := []
	if Dados.empilha(i.id): L.append(i)
	else:
		for x in k: var y := i.duplicate(); y.n = 1; L.append(y)
	while L.size() > 0: carta(comp, "Comprado: %d × %s" % [k, Dados.nome(i)], 0, L.slice(0, 8)); L = L.slice(8)
	o.n -= k; if o.n <= 0: M.ordens.erase(o)

# ----------------------------------------------------------------- guildas e territórios
func guilda_de(c: String) -> Dictionary: return M.guildas.get(M.de_guilda.get(c, ""), {})
func _tag(c: String) -> String: return guilda_de(c).get("tag", "")
func _para_guilda(u: String, m: Array) -> void: if M.guildas.has(u): for g in gente.values(): if M.de_guilda.get(g.chave, "") == u: manda(g, m)
func _manda_guilda(c: String) -> void:
	var u: String = M.de_guilda.get(c, ""); for g in gente.values(): if g.chave == c: manda(g, ["guilda", _ver_guilda(u, c)])
func _ver_guilda(u: String, c: String) -> Dictionary:
	if not M.guildas.has(u): return {}
	var G: Dictionary = M.guildas[u]; var on := {}; for g in gente.values(): on[g.chave] = zona_de(g.canal)
	var L := []; for k in G.membros: L.append([G.membros[k].nome, int(G.membros[k].cargo), on.has(k), on.get(k, "")])
	L.sort_custom(func(a, b): return a[1] * 2 + int(a[2]) > b[1] * 2 + int(b[2])); return {"nome": u, "tag": G.tag, "cofre": int(G.cofre), "lema": G.get("lema", ""), "cargo": int(G.membros[c].cargo), "membros": L, "terras": M.dominio.keys().filter(func(z): return M.dominio[z] == u)}
func _manda_a_guilda(u: String) -> void: if M.guildas.has(u): for c in M.guildas[u].membros: _manda_guilda(c)
func _refaz_ficha(g: Pessoa) -> void: g.ficha = _ficha(g, g.ficha); no_canal(g.canal, ["ficha", g.id, g.ficha], g.id)
func op_guilda(g: Pessoa, m: Array) -> void:   # cargos: 0 membro, 1 oficial, 2 mestre
	var u: String = M.de_guilda.get(g.chave, ""); var G: Dictionary = M.guildas.get(u, {}); var cargo := int(G.membros[g.chave].cargo) if not G.is_empty() else -1
	match m[1]:
		"cria":   # nome, sigla: os réis já saíram da bolsa
			var n := limpo(String(m[2]), 22); var s := limpo(String(m[3]), 4).to_upper(); var erro := ""
			if u != "": erro = "Você já tem guilda"
			elif n.length() < 3 or s.length() < 2: erro = "Nome com 3 letras ou mais e sigla de 2 a 4"
			for x in M.guildas: if erro == "" and x.to_lower() == n.to_lower() or M.guildas[x].tag == s: erro = "Já existe uma guilda com esse nome ou sigla"
			if erro != "": manda(g, ["recebe", [], CUSTO_GUILDA, erro]); return
			M.guildas[n] = {"tag": s, "cofre": 0, "lema": "", "membros": {g.chave: {"nome": g.nome, "cargo": 2}}}; M.de_guilda[g.chave] = n; _refaz_ficha(g); _sistema("A guilda %s [%s] foi fundada por %s" % [n, s, g.nome]); u = n
		"chama":
			var v: Pessoa = gente.get(int(m[2])); if v == null or cargo < 1: diz(g, "Só mestre e oficiais convidam", true); return
			if M.de_guilda.has(v.chave): diz(g, v.nome + " já tem guilda", true); return
			_convida(g, v, "guilda", "%s chama você para a guilda %s" % [g.nome, u]); return
		"sai": if u != "": _tira_membro(g.chave); _refaz_ficha(g); manda(g, ["guilda", {}])
		"tira", "cargo":
			for c in (G.membros.keys() if cargo >= 1 else []):
				if G.membros[c].nome != m[2] or c == g.chave or int(G.membros[c].cargo) >= cargo: continue
				if m[1] == "tira":
					_tira_membro(c)
					for x in gente.values(): if x.chave == c: _refaz_ficha(x); manda(x, ["guilda", {}]); diz(x, "Você saiu da guilda", true)
				elif cargo == 2: G.membros[c].cargo = clampi(int(m[3]), 0, 2); if int(m[3]) == 2: G.membros[g.chave].cargo = 1
		"poe": if u != "": var v := clampi(int(m[2]), 0, 1000000000); G.cofre = int(G.cofre) + v; _para_guilda(u, ["fala", "guilda", "", "%s guardou %s réis no cofre" % [g.nome, Dados.dinheiro(v)]])
		"pega": if cargo >= 1: var v := clampi(int(m[2]), 0, int(G.cofre)); G.cofre = int(G.cofre) - v; manda(g, ["recebe", [], v, ""]); _para_guilda(u, ["fala", "guilda", "", "%s tirou %s réis do cofre" % [g.nome, Dados.dinheiro(v)]])
		"lema": if cargo >= 1: G["lema"] = limpo(String(m[2]), 120)
	sujo = true; _manda_a_guilda(u)
func _tira_membro(c: String) -> void:
	var u: String = M.de_guilda.get(c, ""); if u == "": return
	var G: Dictionary = M.guildas[u]; var era := int(G.membros[c].cargo); G.membros.erase(c); M.de_guilda.erase(c); sujo = true
	if G.membros.is_empty():
		M.guildas.erase(u)
		for z in M.dominio.keys(): if M.dominio[z] == u: M.dominio.erase(z)
	elif era == 2: var L: Array = G.membros.keys(); L.sort_custom(func(a, b): return G.membros[a].cargo > G.membros[b].cargo); G.membros[L[0]].cargo = 2
	_manda_a_guilda(u)
func _dominios() -> Dictionary:
	var D := {}
	for z in M.dominio: if M.guildas.has(M.dominio[z]): D[z] = [M.dominio[z], M.guildas[M.dominio[z]].tag]
	return D
func _torre(c: Dictionary) -> Array: return [] if c.torre.is_empty() else [c.torre.p, M.dominio.get(c.id, ""), c.torre.g, c.torre.f]
func _disputa(c: Dictionary) -> void:   # a torre muda de dono quando só uma guilda fica ao pé dela por um minuto
	var T: Dictionary = c.torre; var dono: String = M.dominio.get(c.id, ""); var Q := {}
	for i in c.gente: var g: Pessoa = gente[i]; if g.est.size() >= Rede.EST and int(g.est[7]) & 1 == 0 and Vector2(g.est[0], g.est[2]).distance_to(T.p) < 9.0 and M.de_guilda.has(g.chave): Q[M.de_guilda[g.chave]] = 1
	var antes: Array = [T.f, T.g]
	if Q.has(dono) or Q.size() == 0: T.f = maxf(0, T.f - 2.0 / T_DOMINIO)
	elif Q.size() == 1:
		var u: String = Q.keys()[0]; if T.g != u: T.g = u; T.f = 0.0
		T.f += 1.0 / T_DOMINIO
		if T.f >= 1.0: T.f = 0.0; T.g = ""; M.dominio[c.id] = u; sujo = true; _sistema("A guilda %s tomou %s" % [u, Mundo.zonas[c.id].nome]); todos(["dominios", _dominios()]); _manda_a_guilda(u); if dono != "": _manda_a_guilda(dono)
	if T.f <= 0: T.g = ""
	if antes != [T.f, T.g]: no_canal(c.id, ["torre", _torre(c)])
