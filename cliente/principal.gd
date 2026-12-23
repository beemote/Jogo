extends Node
# O JOGO (cliente): a tela de entrada (cliente/telas/entrada.gd: conta, lado, personagem) e depois o mundo (cliente/jogo.gd).
# O jogo é 100% online: se a conexão cai, volta para a tela de entrada (que tenta conectar de novo).

var entrada: Entrada
var jogo: Jogo
var lado = null   # o lado escolhido na entrada (voltar do jogo vai direto para a lista daquele lado)

func _ready() -> void:
	Rede.conexao_mudou.connect(func(on):
		if not on:
			voltar_entrada("A conexão com o servidor caiu."))
	Rede.mensagem.connect(func(t, d):
		if t == "aviso" and int(d.get("codigo", 0)) in [4009, 4011, 4012] and entrada == null:
			voltar_entrada(str(d.get("texto", ""))))
	abrir_entrada()

func abrir_entrada() -> void:
	entrada = Entrada.new()
	entrada.name = "Entrada"
	entrada.entrou.connect(_entrou)
	add_child(entrada)

func _entrou(estado: Dictionary, _pers: Dictionary) -> void:
	lado = entrada.lado
	entrada.queue_free()
	entrada = null
	jogo = Jogo.new()
	jogo.name = "Jogo"
	add_child(jogo)
	jogo.iniciar(estado)
	jogo.sair_do_jogo.connect(func():
		await Rede.pedir("pers:sair")
		voltar_entrada(""))

func voltar_entrada(motivo: String) -> void:
	if jogo:
		jogo.queue_free()
		jogo = null
	if entrada:
		entrada.queue_free()
	Controles.joy = Vector2.ZERO
	Controles.travado = false
	entrada = Entrada.new()
	entrada.name = "Entrada"
	entrada.aviso = motivo
	entrada.lado = lado
	entrada.entrou.connect(_entrou)
	add_child(entrada)
