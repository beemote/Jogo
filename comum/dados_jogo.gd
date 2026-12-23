extends RefCounted
class_name DadosJogo
# REGRAS DO JOGO EDITÁVEIS PELO ADMINISTRADOR (server/src/dados.js do HTML): a versão editada de um arquivo de dados/ fica na tabela dados_jogo
# do banco e vale por cima do arquivo do jogo — no servidor na hora; nos aparelhos ao entrar (o servidor manda os hashes, o aparelho pede o
# que estiver diferente e troca em Dados.tabelas). Sem edição, vale o arquivo que veio com o jogo.

const PARTE := 200000   # letras por parte do servidor para o aparelho (os arquivos grandes de regras vão em partes)
const PARTE_ENVIO := 9000   # do aparelho para o servidor: cabe no limite de mensagem do servidor (servidor.json → rede.mensagemMaxBytes)

static func parte(texto: String, i: int) -> Dictionary:   # { conteudo: a parte i, partes: quantas }
	var n := maxi(1, ceili(texto.length() / float(PARTE)))
	return {"conteudo": texto.substr(i * PARTE, PARTE), "parte": i, "partes": n}

# junta as partes pedindo uma por uma: pedir(i) → { conteudo, partes } (ou erro)
static func juntar(pedir: Callable) -> Variant:
	var txt := ""
	var i := 0
	var n := 1
	while i < n:
		var x: Dictionary = await pedir.call(i)
		if x.has("erro"):
			return x
		txt += str(x.get("conteudo", ""))
		n = int(x.get("partes", 1))
		i += 1
	return txt

static func arquivos() -> Array:   # os arquivos de regras (os .json de dados/, menos os antigos com "_")
	var out := []
	for f in DirAccess.get_files_at("res://dados"):
		if f.ends_with(".json") and not f.begins_with("_"):
			out.append(f.get_basename())
	out.sort()
	return out

static func hash_de(v) -> String:
	return JSON.stringify(v).sha256_text().left(16)

static func carregar(banco) -> void:   # servidor ao subir: as edições do banco por cima dos arquivos
	for l in banco.linhas("SELECT arquivo, conteudo FROM dados_jogo"):
		var j = JSON.parse_string(str(l.conteudo))
		if j is Dictionary and l.arquivo in arquivos():
			Dados.tabelas[l.arquivo] = j

static func publicar(banco, arquivo: String, conteudo: Dictionary, autor: String) -> String:
	var tx := JSON.stringify(conteudo)
	if not banco.executar("INSERT INTO dados_jogo (arquivo, conteudo, hash, hashSemente, origem, atualizado, autor) VALUES (?, ?, ?, ?, 'admin', ?, ?) ON CONFLICT(arquivo) DO UPDATE SET conteudo = excluded.conteudo, hash = excluded.hash, atualizado = excluded.atualizado, autor = excluded.autor",
			[arquivo, tx, hash_de(conteudo), "", int(Time.get_unix_time_from_system() * 1000), autor]):
		return "Erro no banco."
	Dados.tabelas[arquivo] = conteudo
	return ""

static func voltar(banco, arquivo: String) -> void:
	banco.executar("DELETE FROM dados_jogo WHERE arquivo = ?", [arquivo])
	var t := FileAccess.get_file_as_string("res://dados/%s.json" % arquivo)
	var j = JSON.parse_string(t)
	if j is Dictionary:
		Dados.tabelas[arquivo] = j

static func hashes(banco) -> Dictionary:   # só os editados (os outros são iguais aos do aparelho)
	var out := {}
	for l in banco.linhas("SELECT arquivo, hash FROM dados_jogo"):
		out[l.arquivo] = l.hash
	return out
