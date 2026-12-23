extends RefCounted
class_name Contas
# CONTAS E SESSÕES (como server/src/contas.js do HTML): cadastro, login, "lembrar de mim" (token), convidado, sair, banimento.
# Senha: PBKDF2-HMAC-SHA256 com sal próprio por conta (o HTML usa scrypt, que o Godot não tem pronto — docs/DECISOES.md), calculada
# FORA da linha principal (WorkerThreadPool) para o servidor não travar para os outros; comparação em tempo constante.
# Token do login: 32 bytes aleatórios; no banco fica só o sha256 dele.

var banco: Banco
var P: Dictionary              # dados/servidor.json → conta
var voltas := 120000           # config/godot.json → senha.iteracoes
var admins := {}               # e-mails de administrador (ELY_ADMINS + dados/servidor.json → admins)
var _hash_falso := ""          # para não revelar pelo tempo de resposta se o e-mail existe
var _email := RegEx.create_from_string("^[^\\s@]{1,64}@[^\\s@]{1,63}\\.[^\\s@]{2,24}$")

func _init(b: Banco, conta_cfg: Dictionary, iteracoes: int, lista_admins: Array) -> void:
	banco = b
	P = conta_cfg
	voltas = maxi(1000, iteracoes)
	for e in lista_admins:
		if str(e).strip_edges() != "":
			admins[str(e).strip_edges().to_lower()] = true

# ------------------------------------------------------------ senha
static func pbkdf2(senha: PackedByteArray, sal: PackedByteArray, n: int) -> PackedByteArray:
	# PBKDF2-HMAC-SHA256 com 1 bloco (32 bytes). O XOR vai em 4 números de 64 bits (rápido em GDScript).
	var c := Crypto.new()
	var bloco := sal.duplicate()
	bloco.append_array(PackedByteArray([0, 0, 0, 1]))
	var u := c.hmac_digest(HashingContext.HASH_SHA256, senha, bloco)
	var t := [u.decode_s64(0), u.decode_s64(8), u.decode_s64(16), u.decode_s64(24)]
	for i in n - 1:
		u = c.hmac_digest(HashingContext.HASH_SHA256, senha, u)
		t[0] ^= u.decode_s64(0)
		t[1] ^= u.decode_s64(8)
		t[2] ^= u.decode_s64(16)
		t[3] ^= u.decode_s64(24)
	var r := PackedByteArray()
	r.resize(32)
	for k in 4:
		r.encode_s64(k * 8, t[k])
	return r

static func _iguais(a: PackedByteArray, b: PackedByteArray) -> bool:   # tempo constante
	if a.size() != b.size():
		return false
	var d := 0
	for i in a.size():
		d |= a[i] ^ b[i]
	return d == 0

# roda f() numa linha separada e espera sem travar o servidor
static func em_paralelo(f: Callable) -> Variant:
	var res := []
	var tarefa := WorkerThreadPool.add_task(func(): res.append(f.call()))
	var arvore := Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(tarefa):
		await arvore.process_frame
	WorkerThreadPool.wait_for_task_completion(tarefa)
	return res[0]

func hash_senha(senha: String) -> String:
	var sal := Crypto.new().generate_random_bytes(16)
	var n := voltas
	var h: PackedByteArray = await em_paralelo(func(): return Contas.pbkdf2(senha.to_utf8_buffer(), sal, n))
	return "pbkdf2-sha256$%d$%s$%s" % [n, Marshalls.raw_to_base64(sal), Marshalls.raw_to_base64(h)]

func conferir_senha(senha: String, guardada: String) -> bool:
	var p := guardada.split("$")
	if p.size() != 4 or p[0] != "pbkdf2-sha256":
		return false
	var n := int(p[1])
	var sal := Marshalls.base64_to_raw(p[2])
	var esperado := Marshalls.base64_to_raw(p[3])
	var calc: PackedByteArray = await em_paralelo(func(): return Contas.pbkdf2(senha.to_utf8_buffer(), sal, n))
	return _iguais(calc, esperado)

# ------------------------------------------------------------ apoio
func _publica(c: Dictionary) -> Dictionary:
	return {"id": int(c.id), "email": c.email, "convidado": bool(c.convidado), "admin": bool(c.admin)}

func _nova_sessao(conta_id: int, ip: String) -> String:
	var token := Marshalls.raw_to_base64(Crypto.new().generate_random_bytes(32)).replace("+", "-").replace("/", "_").replace("=", "")
	var agora := Banco.agora()
	banco.executar("INSERT INTO sessoes VALUES (?, ?, ?, ?, ?)", [token.sha256_text(), conta_id, agora, agora + int(P.sessaoDias) * 86400000, ip])
	banco.executar("UPDATE contas SET ultimoLogin = ? WHERE id = ?", [agora, conta_id])
	return token

func _validar_email(email: String) -> String:
	if email.length() > int(P.emailMax) or _email.search(email) == null:
		return "E-mail inválido."
	return ""

func _validar_senha(senha) -> String:
	if not senha is String or senha.length() < int(P.senhaMin) or senha.length() > int(P.senhaMax):
		return "A senha precisa ter de %d a %d caracteres." % [int(P.senhaMin), int(P.senhaMax)]
	return ""

func _banida(c: Dictionary) -> String:   # o prazo vencido libera sozinho
	if not int(c.bloqueado):
		return ""
	if c.banAte != null and int(c.banAte) < Banco.agora():
		banco.executar("UPDATE contas SET bloqueado = 0 WHERE id = ?", [c.id])
		return ""
	var ate := "" if c.banAte == null else " até " + Time.get_datetime_string_from_unix_time(int(c.banAte) / 1000, true)
	return "Conta banida%s%s" % [ate, (": " + str(c.banMotivo)) if c.banMotivo != null else "."]

func _conta(id: int) -> Variant:
	return banco.linha("SELECT * FROM contas WHERE id = ?", [id])

# ------------------------------------------------------------ pedidos
func criar(email, senha, ip: String) -> Dictionary:
	email = str(email).strip_edges().to_lower()
	var e := _validar_email(email)
	if e == "":
		e = _validar_senha(senha)
	if e != "":
		return {"erro": e}
	if banco.linha("SELECT 1 FROM contas WHERE email = ?", [email]) != null:
		return {"erro": "Já existe uma conta com esse e-mail."}
	var hs: String = await hash_senha(senha)
	if banco.linha("SELECT 1 FROM contas WHERE email = ?", [email]) != null:   # outro criou enquanto calculava
		return {"erro": "Já existe uma conta com esse e-mail."}
	var id := banco.inserir("INSERT INTO contas (email, senha, convidado, admin, criado) VALUES (?, ?, 0, ?, ?)", [email, hs, 1 if admins.has(email) else 0, Banco.agora()])
	if id == 0:
		return {"erro": "Erro no servidor."}
	banco.registrar("conta:criar", id, ip)
	return {"conta": _publica(_conta(id)), "token": _nova_sessao(id, ip)}

func entrar(email, senha, ip: String) -> Dictionary:
	email = str(email).strip_edges().to_lower()
	if _hash_falso == "":
		_hash_falso = await hash_senha("senha-que-nao-existe")
	var c = banco.linha("SELECT * FROM contas WHERE email = ? AND convidado = 0", [email])
	var s: String = senha.left(int(P.senhaMax)) if senha is String else ""
	var ok: bool = await conferir_senha(s, str(c.senha) if c != null else _hash_falso)
	if not ok or c == null:
		banco.registrar("login:falhou", c.id if c != null else null, ip, email)
		return {"erro": "E-mail ou senha errados."}
	var ban := _banida(c)
	if ban != "":
		banco.registrar("login:bloqueado", c.id, ip)
		return {"erro": ban}
	if admins.has(email) and not int(c.admin):
		banco.executar("UPDATE contas SET admin = 1 WHERE id = ?", [c.id])
		c.admin = 1
	banco.registrar("login", c.id, ip)
	return {"conta": _publica(c), "token": _nova_sessao(int(c.id), ip)}

func convidado(ip: String) -> Dictionary:
	var id := banco.inserir("INSERT INTO contas (email, senha, convidado, admin, criado) VALUES (NULL, NULL, 1, 0, ?)", [Banco.agora()])
	banco.registrar("conta:convidado", id, ip)
	return {"conta": _publica(_conta(id)), "token": _nova_sessao(id, ip)}

func converter(conta_id: int, email, senha, ip: String) -> Dictionary:   # convidado vira conta (e-mail + senha) sem perder os personagens
	var c = _conta(conta_id)
	if c == null or not int(c.convidado):
		return {"erro": "Esta conta já tem e-mail."}
	email = str(email).strip_edges().to_lower()
	var e := _validar_email(email)
	if e == "":
		e = _validar_senha(senha)
	if e != "":
		return {"erro": e}
	if banco.linha("SELECT 1 FROM contas WHERE email = ?", [email]) != null:
		return {"erro": "Já existe uma conta com esse e-mail."}
	var hs: String = await hash_senha(senha)
	banco.executar("UPDATE contas SET email = ?, senha = ?, convidado = 0, admin = ? WHERE id = ?", [email, hs, 1 if admins.has(email) else 0, conta_id])
	banco.registrar("conta:converter", conta_id, ip)
	return {"conta": _publica(_conta(conta_id))}

func retomar(token, ip: String) -> Dictionary:   # "lembrar de mim": o token da última vez
	if not token is String or token.length() > 100:
		return {"erro": "Sessão inválida."}
	var s = banco.linha("SELECT * FROM sessoes WHERE tokenHash = ?", [token.sha256_text()])
	if s == null or int(s.expira) < Banco.agora():
		return {"erro": "Sessão expirada: entre de novo."}
	var c = _conta(int(s.contaId))
	if c == null:
		return {"erro": "Conta indisponível."}
	var ban := _banida(c)
	if ban != "":
		return {"erro": ban}
	banco.executar("UPDATE contas SET ultimoLogin = ? WHERE id = ?", [Banco.agora(), c.id])
	return {"conta": _publica(c), "token": token}

func sair(token) -> void:
	if token is String and token != "":
		banco.executar("DELETE FROM sessoes WHERE tokenHash = ?", [token.sha256_text()])

func limpar() -> void:   # sessões vencidas e convidados abandonados
	var agora := Banco.agora()
	banco.executar("DELETE FROM sessoes WHERE expira < ?", [agora])
	banco.executar("DELETE FROM contas WHERE convidado = 1 AND COALESCE(ultimoLogin, criado) < ?", [agora - int(P.convidadoDias) * 86400000])
