extends RefCounted
class_name Personagens
# PERSONAGENS DA CONTA (como server/src/personagens.js do HTML): listar, criar (nome único, classe do jogo, facção), abrir, apagar.
# No Godot o SERVIDOR é o dono do personagem desde o começo: o jogo nunca manda "o save inteiro" — cada mudança é um pedido que o
# servidor confere (isso entra nas etapas 4–6). Aqui o personagem nasce no banco; o estado inicial dele entra na Etapa 4.

var banco: Banco
var P: Dictionary              # dados/servidor.json → personagem
var jogo: Dictionary           # classes, iniciais, soIniciais, faccoes, nascer (montado de dados/ — como dadosDoJogo() do HTML)
var _nome: RegEx

func _init(b: Banco, pers_cfg: Dictionary) -> void:
	banco = b
	P = pers_cfg
	_nome = RegEx.create_from_string(str(P.nomeRegex))
	jogo = Personagens.dados_do_jogo()

# o mesmo que server/src/config.js → dadosDoJogo() do HTML (só o que os personagens usam)
static func dados_do_jogo() -> Dictionary:
	var cl: Array = Dados.obter("classes").get("classes", [])
	var ini: Dictionary = Dados.obter("classes").get("iniciante", {})
	var classes := []
	var iniciais := []
	for c in cl:
		if c.get("habilitada", true) != false:
			classes.append(c.id)
		if c.get("inicial", false):
			iniciais.append(c.id)
	return {
		"classes": classes, "iniciais": iniciais,
		"soIniciais": ini.get("ligado", true) != false and Combate._b(ini.get("criarSoIniciais")),
		"faccoes": Dados.obter("game").get("faccoes", null),
		"nascer": Dados.obter("world").get("net", {}).get("start", [0, 0]),
	}

func _resumo(p: Dictionary) -> Dictionary:
	return {"id": int(p.id), "nome": p.nome, "classe": p.classe, "nivel": int(p.nivel), "faccao": p.faccao, "atualizado": int(p.atualizado)}

func _meu(conta_id: int, id) -> Variant:
	return banco.linha("SELECT * FROM personagens WHERE id = ? AND contaId = ? AND apagado = 0", [int(id) if (id is int or id is float or (id is String and id.is_valid_int())) else 0, conta_id])

func listar(conta_id: int) -> Array:
	return banco.linhas("SELECT * FROM personagens WHERE contaId = ? AND apagado = 0 ORDER BY id", [conta_id]).map(_resumo)

# FACÇÕES (dono 15/10): com game.json → faccoes.ativo, todo personagem é de um lado (Aerith azul / Karun vermelho), escolhido antes.
func faccao_valida(f) -> bool:
	var F = jogo.faccoes
	if F == null or not F.get("ativo", false):
		return true
	# lado "fechado" (dono 17/10, para testes) não cria; os testes automáticos liberam com ELY_LADOS_TESTE=1 (como o HTML)
	return f is String and F.get("lista", {}).has(f) and (not F.lista[f].get("fechada", false) or OS.get_environment("ELY_LADOS_TESTE") == "1")

func criar(conta_id: int, nome, classe, ip: String, faccao = null, admin := false) -> Dictionary:
	nome = " ".join(str(nome).strip_edges().split(" ", false))
	if nome.length() < int(P.nomeMin) or nome.length() > int(P.nomeMax) or _nome.search(nome) == null:
		return {"erro": "Nome de %d a %d letras ou números (pode ter um espaço)." % [int(P.nomeMin), int(P.nomeMax)]}
	if not classe in jogo.classes:
		return {"erro": "Classe inválida."}
	if jogo.soIniciais and jogo.iniciais.size() and not classe in jogo.iniciais and not admin:
		return {"erro": "Escolha uma classe inicial (a subclasse vem no nível 10)."}
	if not faccao_valida(faccao):
		return {"erro": "Escolha um lado: Aerith ou Karun."}
	if listar(conta_id).size() >= int(P.porConta):
		return {"erro": "Cada conta pode ter até %d personagens." % int(P.porConta)}
	if banco.linha("SELECT 1 FROM personagens WHERE nome = ?", [nome]) != null:
		return {"erro": "Esse nome já está em uso."}
	var agora := Banco.agora()
	var fc = faccao if (jogo.faccoes != null and jogo.faccoes.get("ativo", false)) else null
	var id := banco.inserir("INSERT INTO personagens (contaId, nome, classe, nivel, faccao, criado, atualizado) VALUES (?, ?, ?, 1, ?, ?, ?)", [conta_id, nome, classe, fc, agora, agora])
	if id == 0:
		return {"erro": "Esse nome já está em uso."}   # dois criando o mesmo nome ao mesmo tempo
	banco.registrar("pers:criar", conta_id, ip, ("%s (%s)" % [nome, fc]) if fc != null else nome)
	return {"personagem": _resumo(banco.linha("SELECT * FROM personagens WHERE id = ?", [id]))}

func abrir(conta_id: int, id) -> Dictionary:
	var p = _meu(conta_id, id)
	if p == null:
		return {"erro": "Personagem não encontrado."}
	var dados = JSON.parse_string(p.dados) if p.dados is String else null
	return {"personagem": _resumo(p), "dados": dados}

func apagar(conta_id: int, id, ip: String) -> Dictionary:   # apagar = marcar (fica no banco); o nome continua reservado
	var p = _meu(conta_id, id)
	if p == null:
		return {"erro": "Personagem não encontrado."}
	banco.executar("UPDATE personagens SET apagado = 1 WHERE id = ?", [p.id])
	banco.registrar("pers:apagar", conta_id, ip, p.nome)
	return {"ok": true}

# o servidor grava o personagem (chamado pelo próprio servidor, nunca direto pelo jogo)
func gravar(id: int, dados: Dictionary, nivel: int) -> bool:
	return banco.executar("UPDATE personagens SET dados = ?, nivel = ?, atualizado = ? WHERE id = ?", [JSON.stringify(dados), clampi(nivel, 1, 999), Banco.agora(), id])

# subclasse escolhida no nível 10: a classe do personagem muda no banco (a lista mostra a nova)
func trocar_classe(id: int, classe: String) -> bool:
	return banco.executar("UPDATE personagens SET classe = ?, atualizado = ? WHERE id = ?", [classe, Banco.agora(), id])
