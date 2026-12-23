extends RefCounted
class_name Banco
# BANCO DE DADOS DO SERVIDOR (SQLite pelo complemento godot-sqlite, só no servidor). Um arquivo só.
# As MESMAS tabelas do banco do HTML (server/src/db.js do repositório beemote/elyndra) — o jogo novo começa do zero (docs/DECISOES.md),
# então as 15 migrações do HTML viraram a versão 1 já com todas as colunas. Migração nova = acrescentar no fim de MIGRACOES (nunca mudar uma antiga).

const MIGRACOES := [
	# 1 — tudo o que o banco do HTML tinha em 29/10/2026
	"""
	CREATE TABLE contas (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  email TEXT UNIQUE COLLATE NOCASE,          -- NULL para convidado
	  senha TEXT,                                -- pbkdf2-sha256$voltas$sal$hash (nunca a senha)
	  convidado INTEGER NOT NULL DEFAULT 0,
	  admin INTEGER NOT NULL DEFAULT 0,
	  bloqueado INTEGER NOT NULL DEFAULT 0,
	  criado INTEGER NOT NULL,
	  ultimoLogin INTEGER,
	  banAte INTEGER, banMotivo TEXT,            -- banimento pelo painel (NULL = para sempre)
	  mudoAte INTEGER, mudoMotivo TEXT,          -- silenciado no chat
	  config TEXT                                -- configurações do jogador (som, tela, zoom...) em JSON
	);
	CREATE TABLE sessoes (
	  tokenHash TEXT PRIMARY KEY,                -- sha256 do token (o token mesmo só o jogador tem)
	  contaId INTEGER NOT NULL REFERENCES contas(id) ON DELETE CASCADE,
	  criado INTEGER NOT NULL, expira INTEGER NOT NULL, ip TEXT
	);
	CREATE TABLE personagens (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  contaId INTEGER NOT NULL REFERENCES contas(id) ON DELETE CASCADE,
	  nome TEXT NOT NULL UNIQUE COLLATE NOCASE,
	  classe TEXT NOT NULL,
	  nivel INTEGER NOT NULL DEFAULT 1,
	  faccao TEXT,                               -- aerith | karun (escolhida antes do personagem; não muda)
	  dados TEXT,                                -- o personagem (JSON: character + position), guardado pelo SERVIDOR
	  criado INTEGER NOT NULL, atualizado INTEGER NOT NULL,
	  apagado INTEGER NOT NULL DEFAULT 0
	);
	CREATE TABLE itens (
	  id TEXT PRIMARY KEY,                       -- ITM_..._v01 (o mesmo ID do jogo)
	  nome TEXT, tipo TEXT, nivel INTEGER, raridade TEXT, preco INTEGER, pilha INTEGER,
	  dados TEXT                                 -- definição completa (JSON) como está em dados/items.json
	);
	CREATE TABLE personagem_itens (
	  personagemId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE,
	  lugar TEXT NOT NULL,                       -- mochila | equipado | banco | bau | carga
	  slot TEXT NOT NULL,
	  itemId TEXT NOT NULL,
	  qtd INTEGER NOT NULL DEFAULT 1,
	  dados TEXT,                                -- atributos próprios do item (raridade sorteada, gemas...)
	  PRIMARY KEY (personagemId, lugar, slot)
	);
	CREATE INDEX personagem_itens_item ON personagem_itens(itemId);
	CREATE TABLE registros (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  quando INTEGER NOT NULL, contaId INTEGER, ip TEXT, tipo TEXT NOT NULL, detalhe TEXT
	);
	CREATE TABLE dados_jogo (
	  arquivo TEXT PRIMARY KEY, conteudo TEXT NOT NULL, hash TEXT NOT NULL, hashSemente TEXT,
	  origem TEXT NOT NULL, atualizado INTEGER NOT NULL, autor TEXT
	);
	CREATE TABLE dados_forcados (id TEXT PRIMARY KEY, quando INTEGER NOT NULL, detalhe TEXT);
	CREATE TABLE mapa_rascunho (id INTEGER PRIMARY KEY CHECK (id = 1), ops TEXT NOT NULL, atualizado INTEGER NOT NULL, autor TEXT);
	CREATE TABLE ajustes_mapa (nome TEXT PRIMARY KEY, quando INTEGER NOT NULL, detalhe TEXT);
	CREATE TABLE leilao (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  persId INTEGER NOT NULL REFERENCES personagens(id), persNome TEXT NOT NULL,
	  itemId TEXT NOT NULL, meta TEXT,
	  qtdInicial INTEGER NOT NULL, qtd INTEGER NOT NULL, precoUnit INTEGER NOT NULL,
	  criado INTEGER NOT NULL, expira INTEGER NOT NULL, fim INTEGER, fimMotivo TEXT
	);
	CREATE INDEX leilao_ativos ON leilao (qtd, expira);
	CREATE INDEX leilao_pers ON leilao (persId);
	CREATE TABLE leilao_caixa (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  persId INTEGER NOT NULL REFERENCES personagens(id),
	  itemId TEXT, meta TEXT, qtd INTEGER NOT NULL DEFAULT 0, bronze INTEGER NOT NULL DEFAULT 0,
	  motivo TEXT, criado INTEGER NOT NULL
	);
	CREATE INDEX leilao_caixa_pers ON leilao_caixa (persId);
	CREATE TABLE leilao_vendas (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, anuncioId INTEGER NOT NULL, vendedorId INTEGER NOT NULL, compradorId INTEGER NOT NULL,
	  itemId TEXT NOT NULL, meta TEXT, qtd INTEGER NOT NULL, precoUnit INTEGER NOT NULL, total INTEGER NOT NULL, recebido INTEGER NOT NULL, quando INTEGER NOT NULL
	);
	CREATE TABLE amigos (
	  persId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE,
	  amigoId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE,
	  desde INTEGER NOT NULL,
	  PRIMARY KEY (persId, amigoId)
	);
	CREATE TABLE amigos_pedidos (
	  deId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE,
	  paraId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE,
	  criado INTEGER NOT NULL,
	  PRIMARY KEY (deId, paraId)
	);
	CREATE TABLE guildas (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  nome TEXT NOT NULL UNIQUE COLLATE NOCASE,
	  tag TEXT NOT NULL UNIQUE COLLATE NOCASE,
	  liderId INTEGER NOT NULL REFERENCES personagens(id),
	  criado INTEGER NOT NULL,
	  custo INTEGER NOT NULL DEFAULT 0,
	  nivel INTEGER NOT NULL DEFAULT 1, xp REAL NOT NULL DEFAULT 0, fundos REAL NOT NULL DEFAULT 0,
	  renome REAL NOT NULL DEFAULT 0, renomeTemp REAL NOT NULL DEFAULT 0, temporada TEXT,
	  talentos TEXT, estandarte TEXT, pedidos TEXT
	);
	CREATE TABLE guilda_membros (
	  persId INTEGER PRIMARY KEY REFERENCES personagens(id) ON DELETE CASCADE,
	  guildaId INTEGER NOT NULL REFERENCES guildas(id) ON DELETE CASCADE,
	  cargo TEXT NOT NULL,                       -- lider | oficial | membro
	  desde INTEGER NOT NULL,
	  bauRetirar INTEGER NOT NULL DEFAULT 0
	);
	CREATE INDEX guilda_membros_g ON guilda_membros (guildaId);
	CREATE TABLE guilda_bau (
	  guildaId INTEGER NOT NULL REFERENCES guildas(id) ON DELETE CASCADE,
	  slot INTEGER NOT NULL, itemId TEXT NOT NULL, qtd INTEGER NOT NULL, meta TEXT,
	  PRIMARY KEY (guildaId, slot)
	);
	CREATE TABLE guilda_bau_log (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, guildaId INTEGER NOT NULL, quando INTEGER NOT NULL,
	  persId INTEGER, persNome TEXT, acao TEXT NOT NULL, itemId TEXT, qtd INTEGER
	);
	CREATE INDEX guilda_bau_log_g ON guilda_bau_log (guildaId, id);
	CREATE TABLE guilda_contrib (
	  persId INTEGER PRIMARY KEY REFERENCES personagens(id) ON DELETE CASCADE,
	  guildaId INTEGER NOT NULL,
	  total REAL NOT NULL DEFAULT 0, semana REAL NOT NULL DEFAULT 0, semanaId INTEGER, hoje REAL NOT NULL DEFAULT 0, dia TEXT,
	  moedas REAL NOT NULL DEFAULT 0
	);
	CREATE INDEX guilda_contrib_g ON guilda_contrib (guildaId);
	CREATE TABLE denuncias (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, quando INTEGER NOT NULL,
	  deId INTEGER, deNome TEXT, deContaId INTEGER,
	  alvoId INTEGER, alvoNome TEXT, alvoContaId INTEGER,
	  motivo TEXT NOT NULL, texto TEXT, provas TEXT,
	  estado TEXT NOT NULL DEFAULT 'aberta', resolvidoPor TEXT, resolvidoEm INTEGER, nota TEXT
	);
	CREATE INDEX denuncias_estado ON denuncias (estado, id);
	CREATE TABLE trocas (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, quando INTEGER NOT NULL,
	  aId INTEGER NOT NULL, bId INTEGER NOT NULL, deA TEXT NOT NULL, deB TEXT NOT NULL
	);
	CREATE TABLE juri_fila (
	  persId INTEGER PRIMARY KEY REFERENCES personagens(id) ON DELETE CASCADE,
	  desde INTEGER NOT NULL
	);
	CREATE TABLE julgamentos (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, quando INTEGER NOT NULL,
	  reuId INTEGER, reuNome TEXT, juizId INTEGER, juizNome TEXT, jurados TEXT,
	  resultado TEXT NOT NULL, penaMin INTEGER NOT NULL DEFAULT 0,
	  subornoBronze INTEGER NOT NULL DEFAULT 0, subornoItens TEXT, subornoAceito INTEGER NOT NULL DEFAULT 0,
	  cidade TEXT
	);
	CREATE INDEX julgamentos_juiz ON julgamentos (juizId);
	CREATE TABLE chao_itens (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  mapa TEXT NOT NULL, x REAL NOT NULL, y REAL NOT NULL,
	  itemId TEXT NOT NULL, qtd INTEGER NOT NULL, meta TEXT,
	  deId INTEGER, deNome TEXT, criado INTEGER NOT NULL, vence INTEGER NOT NULL,
	  agua INTEGER NOT NULL DEFAULT 0
	);
	CREATE INDEX chao_itens_mapa ON chao_itens (mapa);
	CREATE TABLE fazendas (
	  id TEXT PRIMARY KEY,
	  donoId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE, donoNome TEXT NOT NULL,
	  kind TEXT NOT NULL, x INTEGER NOT NULL, y INTEGER NOT NULL, size INTEGER NOT NULL,
	  dados TEXT NOT NULL, criado INTEGER NOT NULL
	);
	CREATE INDEX fazendas_dono ON fazendas (donoId);
	CREATE TABLE fazenda_lotes (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, fazendaId TEXT NOT NULL,
	  vendedorId INTEGER NOT NULL, vendedorNome TEXT NOT NULL,
	  minimo INTEGER NOT NULL, inicio INTEGER NOT NULL, ate INTEGER NOT NULL, estado TEXT NOT NULL
	);
	CREATE TABLE fazenda_lances (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, loteId INTEGER NOT NULL REFERENCES fazenda_lotes(id),
	  compradorId INTEGER NOT NULL, nome TEXT NOT NULL, valor INTEGER NOT NULL, t INTEGER NOT NULL
	);
	CREATE INDEX fazenda_lances_lote ON fazenda_lances (loteId, valor);
	CREATE TABLE correio (
	  id INTEGER PRIMARY KEY AUTOINCREMENT,
	  deId INTEGER NOT NULL, deNome TEXT NOT NULL,
	  paraId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE, paraNome TEXT NOT NULL,
	  assunto TEXT NOT NULL, texto TEXT NOT NULL DEFAULT '', anexos TEXT, ouro INTEGER NOT NULL DEFAULT 0,
	  criado INTEGER NOT NULL, expira INTEGER NOT NULL,
	  lida INTEGER NOT NULL DEFAULT 0, retirada INTEGER NOT NULL DEFAULT 0, apagada INTEGER NOT NULL DEFAULT 0, devolvida INTEGER NOT NULL DEFAULT 0
	);
	CREATE INDEX correio_para ON correio (paraId, apagada);
	CREATE INDEX correio_de ON correio (deId, criado);
	CREATE INDEX correio_expira ON correio (apagada, expira);
	CREATE TABLE bloqueios (
	  persId INTEGER NOT NULL REFERENCES personagens(id) ON DELETE CASCADE,
	  bloqueadoId INTEGER NOT NULL, desde INTEGER NOT NULL,
	  PRIMARY KEY (persId, bloqueadoId)
	);
	CREATE INDEX bloqueios_quem ON bloqueios (bloqueadoId);
	CREATE TABLE reportes (
	  id INTEGER PRIMARY KEY AUTOINCREMENT, quando INTEGER NOT NULL,
	  contaId INTEGER, persId INTEGER, persNome TEXT,
	  tipo TEXT NOT NULL, texto TEXT NOT NULL, onde TEXT,
	  estado TEXT NOT NULL DEFAULT 'aberto', nota TEXT, resolvidoPor TEXT, resolvidoEm INTEGER
	);
	CREATE INDEX reportes_estado ON reportes (estado, id);
	""",
	# 2: resposta do administrador ao jogador que reportou (vai por carta no Correio; aqui fica guardado o que foi dito e quando)
	"""
	ALTER TABLE reportes ADD COLUMN resposta TEXT;
	ALTER TABLE reportes ADD COLUMN respondidoEm INTEGER;
	ALTER TABLE reportes ADD COLUMN respondidoPor TEXT;
	""",
]

var db = null          # o objeto SQLite do complemento
var arquivo := ""      # caminho real do arquivo no disco
var erro := ""

static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)

# abre (cria a pasta e o arquivo se não existirem) e roda as migrações que faltam. Devolve "" ou o texto do erro.
func abrir(caminho: String) -> String:
	if not ClassDB.class_exists("SQLite"):
		return "Complemento godot-sqlite não carregou (rode o Godot com --import uma vez; ver docs/COMO_TRABALHAR.md)."
	arquivo = ProjectSettings.globalize_path(caminho)
	DirAccess.make_dir_recursive_absolute(arquivo.get_base_dir())
	db = ClassDB.instantiate("SQLite")
	db.path = arquivo
	db.verbosity_level = 0
	if not db.open_db():
		return "Não abriu o banco %s: %s" % [arquivo, db.error_message]
	executar("PRAGMA journal_mode = WAL; PRAGMA synchronous = NORMAL; PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 3000;")
	executar("CREATE TABLE IF NOT EXISTS migracoes (versao INTEGER PRIMARY KEY, quando INTEGER NOT NULL)")
	var feitas := {}
	for r in linhas("SELECT versao FROM migracoes"):
		feitas[int(r.versao)] = true
	for i in MIGRACOES.size():
		if feitas.has(i + 1):
			continue
		executar("BEGIN")
		if not executar(MIGRACOES[i]) or not executar("INSERT INTO migracoes VALUES (?, ?)", [i + 1, agora()]):
			var e: String = erro
			executar("ROLLBACK")
			return "Migração %d falhou: %s" % [i + 1, e]
		executar("COMMIT")
	return ""

func fechar() -> void:
	if db:
		db.close_db()
		db = null

# roda um comando (com ou sem valores "?"). false = deu erro (o texto fica em .erro e vai para o console do servidor).
func executar(sql: String, valores: Array = []) -> bool:
	var ok: bool = db.query_with_bindings(sql, valores) if valores.size() else db.query(sql)
	erro = "" if ok else str(db.error_message)
	if not ok:
		printerr("[banco] ", erro, " — ", sql.strip_edges().left(160))
	return ok

func linhas(sql: String, valores: Array = []) -> Array:
	return db.query_result.duplicate(true) if executar(sql, valores) else []

func linha(sql: String, valores: Array = []) -> Variant:
	var l := linhas(sql, valores)
	return l[0] if l.size() else null

func valor(sql: String, valores: Array = []) -> Variant:
	var l = linha(sql, valores)
	return l.values()[0] if l != null and l.size() else null

# INSERT e devolve o id novo (0 = falhou)
func inserir(sql: String, valores: Array = []) -> int:
	return int(db.last_insert_rowid) if executar(sql, valores) else 0

# roda f() dentro de uma transação: se f devolver false ou der erro no banco, desfaz tudo
func transacao(f: Callable) -> bool:
	executar("BEGIN")
	var ok = f.call()
	if ok == false:
		executar("ROLLBACK")
		return false
	return executar("COMMIT")

func tabelas() -> Dictionary:
	var t := {}
	for r in linhas("SELECT name FROM sqlite_master WHERE type = 'table'"):
		t[r.name] = true
	return t

# o registro de tudo (segurança, admin, logins) — o painel do administrador mostra
func registrar(tipo: String, conta_id = null, ip = null, detalhe = null) -> void:
	executar("INSERT INTO registros (quando, contaId, ip, tipo, detalhe) VALUES (?, ?, ?, ?, ?)",
		[agora(), conta_id, ip, tipo, null if detalhe == null else str(detalhe).left(500)])

# todos os itens do jogo no banco (atualiza a cada início: item novo entra, item mudado é atualizado; nada é apagado)
func cadastrar_itens(itens: Dictionary) -> int:
	executar("BEGIN")
	for id in itens:
		var it: Dictionary = itens[id]
		var tipo = it.get("slot", it.get("use", it.get("grupo", it.get("tipo", "arma" if it.has("class") else "material"))))
		executar("""INSERT INTO itens (id, nome, tipo, nivel, raridade, preco, pilha, dados) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
			ON CONFLICT(id) DO UPDATE SET nome=excluded.nome, tipo=excluded.tipo, nivel=excluded.nivel, raridade=excluded.raridade,
			preco=excluded.preco, pilha=excluded.pilha, dados=excluded.dados""",
			[id, str(it.get("name", id)), str(tipo), int(it.get("level", it.get("nivelMin", 0))), it.get("raridade", it.get("rarity", null)),
			int(it.get("price", 0)), int(it.get("stack", 1)), JSON.stringify(it)])
	executar("COMMIT")
	return itens.size()
