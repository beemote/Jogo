extends RefCounted
class_name Backup
# BACKUP E RESET DOS JOGADORES (como server/src/backup.js do HTML, dono 29/10).
#   • Backup = cópia do banco inteiro (VACUUM INTO: foto consistente, com o jogo rodando) na pasta de backups
#     (dados/servidor.json → backup.pasta; vazio = "backups" ao lado do banco — no Railway fica no mesmo volume do banco).
#   • Automático a cada backup.intervaloMin (o servidor chama fazer("auto") num Timer); guarda os de manterHoras horas + 1 por dia por
#     manterDias dias; os manuais e os "antes-do-reset"/"antes-de-restaurar" ficam até manterManuais (os mais velhos saem primeiro).
#   • Reset dos jogadores: backup antes, tira todo mundo do jogo e apaga SÓ o que é dos jogadores. Fica o jogo, os registros, os reportes
#     e as contas de administrador.
#   • Restaurar os jogadores de um backup: backup antes e troca as tabelas dos jogadores pelas do backup.
#   • Baixar o arquivo do backup: entra com o painel do administrador (Etapa 11) — o arquivo vai em pedaços pela própria conexão.

const TABELAS_JOGADORES := ["personagem_itens", "guilda_contrib", "guilda_bau_log", "guilda_bau", "guilda_membros", "guildas", "bloqueios",
	"amigos_pedidos", "amigos", "leilao_vendas", "leilao_caixa", "leilao", "trocas", "correio", "chao_itens", "fazenda_lances", "fazenda_lotes",
	"fazendas", "juri_fila", "julgamentos", "denuncias", "personagens"]   # filhos antes dos pais; as contas saem por último (só as que não são admin)

var banco: Banco
var ocupado := ""              # "" = livre; senão o que está fazendo (o servidor recusa entrar/criar enquanto isso)
var ultimo = null
var _nome := RegEx.create_from_string("^elyndra-\\d{8}-\\d{6}-[a-z0-9-]{1,30}\\.db$")
var tirar_todos: Callable      # o servidor passa: func(texto) que tira do jogo quem tem personagem e espera eles saírem

func _init(b: Banco) -> void:
	banco = b

func cfg() -> Dictionary:
	var c := {"pasta": "", "intervaloMin": 60, "manterHoras": 48, "manterDias": 30, "manterManuais": 30, "esperaSairMs": 1500}
	c.merge(Dados.obter("servidor").get("backup", {}), true)
	return c

func pasta() -> String:
	var p := str(cfg().pasta)
	return ProjectSettings.globalize_path(p) if p != "" else banco.arquivo.get_base_dir().path_join("backups")

static func carimbo(t_ms: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(t_ms / 1000)
	return "%04d%02d%02d-%02d%02d%02d" % [d.year, d.month, d.day, d.hour, d.minute, d.second]

func listar() -> Array:
	var l := []
	if not DirAccess.dir_exists_absolute(pasta()):
		return l
	for f in DirAccess.get_files_at(pasta()):
		if _nome.search(f) == null:
			continue
		var c := pasta().path_join(f)
		var tipo := f.substr(23).trim_suffix(".db")   # "elyndra-YYYYMMDD-HHMMSS-" tem 23 letras
		l.append({"arquivo": f, "bytes": FileAccess.open(c, FileAccess.READ).get_length(), "quando": FileAccess.get_modified_time(c) * 1000, "tipo": tipo})
	l.sort_custom(func(a, b): return a.quando > b.quando or (a.quando == b.quando and a.arquivo > b.arquivo))
	return l

func fazer(tipo := "manual", conta_id = null) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(pasta())
	var t := Banco.agora()
	var limpo := RegEx.create_from_string("[^a-z0-9-]").sub(str(tipo), "", true).left(30)
	var arquivo := "elyndra-%s-%s.db" % [carimbo(t), limpo if limpo != "" else "manual"]
	var caminho := pasta().path_join(arquivo)
	if FileAccess.file_exists(caminho):
		return {"ok": true, "arquivo": arquivo, "bytes": FileAccess.open(caminho, FileAccess.READ).get_length(), "repetido": true}
	if not banco.executar("VACUUM INTO '%s'" % caminho.replace("'", "''")):
		return {"erro": "O backup falhou: " + banco.erro}
	var bytes := FileAccess.open(caminho, FileAccess.READ).get_length()
	ultimo = {"arquivo": arquivo, "quando": t, "bytes": bytes, "tipo": limpo}
	banco.registrar("admin:backup", conta_id, null, "%s (%d KB)" % [arquivo, bytes / 1024])
	podar()
	return {"ok": true, "arquivo": arquivo, "bytes": bytes}

func podar() -> void:   # automáticos: os de manterHoras horas + o 1º de cada dia por manterDias dias; outros: os manterManuais mais novos
	var P := cfg()
	var agora := Banco.agora()
	var l := listar()
	var fica := {}
	var dias := {}
	for b in l:
		if b.tipo != "auto":
			continue
		if agora - b.quando <= float(P.manterHoras) * 3600000.0:
			fica[b.arquivo] = true
			continue
		var dia: String = b.arquivo.substr(8, 8)
		if agora - b.quando <= float(P.manterDias) * 86400000.0 and not dias.has(dia):
			dias[dia] = true
			fica[b.arquivo] = true
	var outros := l.filter(func(b): return b.tipo != "auto")
	for i in mini(outros.size(), int(P.manterManuais)):
		fica[outros[i].arquivo] = true
	for b in l:
		if not fica.has(b.arquivo):
			DirAccess.remove_absolute(pasta().path_join(b.arquivo))

func contar() -> Dictionary:
	var T := banco.tabelas()
	var n := func(t): return int(banco.valor("SELECT COUNT(*) FROM " + t)) if T.has(t) else 0
	return {"contas": int(banco.valor("SELECT COUNT(*) FROM contas WHERE admin = 0")), "contasAdmin": int(banco.valor("SELECT COUNT(*) FROM contas WHERE admin = 1")),
		"personagens": n.call("personagens"), "itens": n.call("personagem_itens"), "guildas": n.call("guildas"), "fazendas": n.call("fazendas"),
		"leilao": n.call("leilao"), "correio": n.call("correio")}

func estado() -> Dictionary:
	var P := cfg()
	var l := listar()
	return {"pasta": pasta(), "intervaloMin": P.intervaloMin, "manterHoras": P.manterHoras, "manterDias": P.manterDias, "manterManuais": P.manterManuais,
		"ultimo": ultimo if ultimo != null else (l[0] if l.size() else null), "backups": l, "jogadores": contar(), "ocupado": ocupado}

func _apagar_jogadores() -> bool:
	var T := banco.tabelas()
	for t in TABELAS_JOGADORES:
		if T.has(t) and not banco.executar("DELETE FROM main." + t):
			return false
	return banco.executar("DELETE FROM main.sessoes WHERE contaId IN (SELECT id FROM main.contas WHERE admin = 0)") and banco.executar("DELETE FROM main.contas WHERE admin = 0")

func resetar(conta_id) -> Dictionary:
	if ocupado != "":
		return {"erro": "Já está %s." % ocupado}
	ocupado = "resetando os jogadores"
	var antes := contar()
	var bk := fazer("antes-do-reset", conta_id)
	if tirar_todos.is_valid():
		await tirar_todos.call("O servidor está sendo reiniciado pelo administrador. Entre de novo daqui a pouco.")
	banco.executar("PRAGMA foreign_keys = OFF")
	var ok := banco.transacao(_apagar_jogadores)
	banco.executar("PRAGMA foreign_keys = ON")
	ocupado = ""
	if not ok:
		return {"erro": "O reset falhou (nada foi apagado): " + banco.erro}
	banco.registrar("admin:reset-jogadores", conta_id, null, "apagado: %s · backup antes: %s" % [JSON.stringify(antes), bk.get("arquivo", "—")])
	return {"ok": true, "apagado": antes, "backup": bk.get("arquivo", null)}

func restaurar(arquivo, conta_id) -> Dictionary:
	if ocupado != "":
		return {"erro": "Já está %s." % ocupado}
	if not arquivo is String or _nome.search(arquivo) == null or not FileAccess.file_exists(pasta().path_join(arquivo)):
		return {"erro": "Backup não encontrado."}
	ocupado = "restaurando os jogadores"
	var bk := fazer("antes-de-restaurar", conta_id)
	if tirar_todos.is_valid():
		await tirar_todos.call("O administrador está restaurando os jogadores de um backup. Entre de novo daqui a pouco.")
	var ok := banco.executar("ATTACH DATABASE '%s' AS bk" % pasta().path_join(arquivo).replace("'", "''"))
	if ok:
		var Tm := banco.tabelas()
		var Tb := {}
		for r in banco.linhas("SELECT name FROM bk.sqlite_master WHERE type = 'table'"):
			Tb[r.name] = true
		var cols := func(esq: String, t: String) -> Array: return banco.linhas("PRAGMA %s.table_info(%s)" % [esq, t]).map(func(c): return c.name)
		var copiar := func(t: String, ou: String) -> bool:   # as colunas que os dois têm (backup de uma versão antiga do banco)
			if not Tm.has(t) or not Tb.has(t):
				return true
			var cb: Array = cols.call("bk", t)
			var c := ", ".join((cols.call("main", t) as Array).filter(func(x): return x in cb).map(func(x): return "\"%s\"" % x))
			return banco.executar("INSERT %s INTO main.%s (%s) SELECT %s FROM bk.%s" % [ou, t, c, c, t])
		banco.executar("PRAGMA foreign_keys = OFF")
		ok = banco.transacao(func():
			if not _apagar_jogadores() or not copiar.call("contas", "OR IGNORE"):   # os administradores de agora ficam
				return false
			var inv := TABELAS_JOGADORES.duplicate()
			inv.reverse()
			for t in inv:   # pais antes dos filhos
				if not copiar.call(t, ""):
					return false
			return true)
		banco.executar("PRAGMA foreign_keys = ON")
		banco.executar("DETACH DATABASE bk")
	ocupado = ""
	if not ok:
		return {"erro": "A restauração falhou (nada mudou): " + banco.erro}
	var agora := contar()
	banco.registrar("admin:restaurar-jogadores", conta_id, null, "de %s: %s · backup antes: %s" % [arquivo, JSON.stringify(agora), bk.get("arquivo", "—")])
	return {"ok": true, "restaurado": agora, "backup": bk.get("arquivo", null)}
