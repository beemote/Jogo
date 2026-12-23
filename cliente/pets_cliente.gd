extends Node
class_name PetsCliente
# O PET DA GUILDA NO APARELHO (src/scenes/PetGuilda.js do HTML): "Invocar" na mochila pede ao servidor (servidor/pets_servidor.gd); o pet segue
# você com folga, vai até o monstro quando o servidor diz que ele atacou ("pet:ataque"), mostra a vida (barrinha) e some quando morre ou acaba o
# tempo. Quem decide a vida, o dano e a duração é o servidor.

const T := 32
var jogo: Jogo
var pet = null            # ch.petGuilda { id, ate, hp, max, def }
var no: Node2D
var boneco: Boneco
var _barra: Node2D
var _alvo := Vector2.ZERO
var _ataque_ate := 0

func _init(j: Jogo) -> void:
	jogo = j

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

func carregar(p) -> void:
	pet = p if p is Dictionary else null
	_montar()

func _def() -> Dictionary:
	return PetsServidor.def_de(pet.id) if pet is Dictionary else {}

func invocar(item: String) -> void:
	var x := await Rede.pedir("pet:invocar", {"item": item})
	if x.has("erro"):
		jogo.avisar("Pet: " + str(x.erro))
		return
	pet = x.pet
	_montar()
	if is_instance_valid(jogo.janela):
		jogo.janela.fechar()
	jogo.avisar("%s está com você por %d min: %s." % [_def().get("nome", "Pet"), int(PetsServidor.P().get("duracaoMin", 30)), _def().get("desc", "")])

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"pet:vida":
			if pet is Dictionary:
				pet.hp = int(d.hp)
				if no:
					TextoFlutuante.mostrar(jogo.mundo.objetos, no.position - Vector2(0, 30), "-%d" % int(d.get("dano", 0)), Color("#ff9d8a"))
					_barra.queue_redraw()
		"pet:morreu":
			jogo.avisar("%s morreu." % _def().get("nome", "O pet"))
			pet = null
			_sumir()
		"pet:foi":
			jogo.avisar("%s foi embora (acabaram os %d min). Para ter de novo, compre na Loja da Guilda." % [_def().get("nome", "O pet"), int(PetsServidor.P().get("duracaoMin", 30))])
			pet = null
			_sumir()
		"pet:ataque":
			if no:
				_alvo = Vector2(float(d.x), float(d.y))
				_ataque_ate = Time.get_ticks_msec() + 700
				boneco.tocar("attack", true)
				TextoFlutuante.mostrar(jogo.mundo.objetos, _alvo - Vector2(0, 36), str(int(d.dano)), Color("#b8ffcf"))
		"pet:provocou":
			if no:
				TextoFlutuante.mostrar(jogo.mundo.objetos, no.position - Vector2(0, 30), "Provocar!", Color("#ff8a5c"))
				boneco.tocar("attack", true)

func _montar() -> void:
	if pet == null or not Boneco.existe(str(_def().get("char", ""))):
		_sumir()
		return
	if no:
		return
	no = Node2D.new()
	no.name = "PetGuilda"
	boneco = Boneco.new()
	boneco.montar(str(_def().char), 1.0, 2.0)
	no.add_child(boneco)
	_barra = Node2D.new()
	_barra.z_index = 10
	_barra.position = Vector2(0, -boneco.altura - 6)
	_barra.draw.connect(func():
		if pet is Dictionary:
			draw_barra())
	no.add_child(_barra)
	no.position = jogo.heroi.position + Vector2(-T, 0)
	no.modulate.a = 0
	jogo.mundo.objetos.add_child(no)
	no.create_tween().tween_property(no, "modulate:a", 1.0, 0.4)

func draw_barra() -> void:
	var w := 26.0
	_barra.draw_rect(Rect2(-w / 2 - 1, -1, w + 2, 5), Color8(0x2a, 0x16, 0x0b))
	_barra.draw_rect(Rect2(-w / 2, 0, maxf(0, w * float(pet.hp) / maxf(1, float(pet.max))), 3), Color8(0x6f, 0xd3, 0x6a))

func _sumir() -> void:
	if no:
		var v := no
		no = null
		v.create_tween().tween_property(v, "modulate:a", 0.0, 0.5).finished.connect(v.queue_free)

func _process(d: float) -> void:
	if no == null:
		return
	var h := jogo.heroi
	if not h.visible:   # dentro de barco/veículo de outro: o pet espera escondido
		no.visible = false
		return
	no.visible = true
	var alvo: Vector2
	if Time.get_ticks_msec() < _ataque_ate:
		alvo = _alvo + Vector2(-20 if _alvo.x > no.position.x else 20, 4)
	else:
		alvo = h.position + Vector2(-1.6 * T if h.boneco.dir != "left" else 1.6 * T, 6)
	if no.position.distance_to(h.position) > 18 * T:   # teleporte, porta, muito longe: aparece do seu lado
		no.position = h.position + Vector2(-T, 0)
	var v := alvo - no.position
	var anda := v.length() > 6
	if anda:
		no.position += v.normalized() * minf(v.length(), maxf(float(PetsServidor.P().get("velM", 4.4)) * T, h.velocity.length() * 1.05) * d)
		boneco.virar(v.x, v.y)
	if not boneco.ocupado():
		boneco.tocar("walk" if anda else "idle")
