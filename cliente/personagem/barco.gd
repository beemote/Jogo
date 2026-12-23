extends Node2D
class_name Barco
# O BARCO (como makeBoat3/boatAnim do HTML): tipos e regras em game.json → barcos3. O desenho é o modelo do Blender
# (assets/modelos/chars/CHR_NAVIO_*.glb) balançando na água, com a espuma em "V" atrás e a vela virada para onde ele aponta.
#   • tipo = bote / pesqueiro / exploracao / mercante / galeao (items.json → ships[].tipo3)
#   • estado = parado / navegando / afundando / atirando (0 bombordo, 1 estibordo); dir = N, NE, L, SE, S, SO, O, NO
# O nó fica no MEIO do casco (a posição do barco no servidor). Usado pelo meu barco (cliente/naval_cliente.gd) e pelo dos outros (outros.gd).

const MODELO := {"bote": "CHR_BARCO_01_v01", "pesqueiro": "CHR_NAVIO_PESCA_v01", "exploracao": "CHR_NAVIO_EXPLORACAO_v01", "mercante": "CHR_NAVIO_MERCANTE_v01", "galeao": "CHR_NAVIO_GALEAO_v01"}


var tipo := ""
var E := {}               # a definição do tipo (com a aparência nova por cima)
var dir := "S"
var estado := ""
var lado := 0             # 0 bombordo, 1 estibordo (tiro)
var ator: Ator3D
var corpo: Node3D         # onde o modelo e a espuma ficam (balança)
var _espuma: MeshInstance3D
var _t := randf() * 9.0
var _tempo := 0.0         # quanto falta de uma animação que não repete (afundando, atirando)
var _veloc := 0.0
var acabou := Callable()  # chamado quando ela termina

static func B() -> Dictionary:
	return Dados.obter("game").get("barcos3", {})

# a definição do tipo com a aparência (barco3 do HTML: src/core/DataStore.js)
static func def(t: String) -> Dictionary:
	var e = B().get("tipos", {}).get(t)
	if not e is Dictionary:
		return {}
	var out: Dictionary = e.duplicate(true)
	var V = B().get("visuais", {}).get(str(e.get("visual", ""))) if B().get("visualLigado", true) != false and e.get("visual") else null
	if V is Dictionary:
		for k in V:
			if k != "nome" and k != "pacote":
				out[k] = V[k]
		out.visualNome = V.get("nome")
	return out

static func escala(e: Dictionary) -> float:   # tamanho do desenho na tela (o casco usa só escala)
	return float(e.get("escala", 1)) * float(e.get("pixel", 1))

static func extra(t: String) -> float:   # alcance a mais (px) dos barcos maiores (boatExtra do HTML)
	var c: Array = B().get("tipos", {}).get(t, {}).get("corpo", [40, 30])
	return maxf(float(c[0]), float(c[1])) * float(B().get("tipos", {}).get(t, {}).get("escala", 1))

static func tipo_do_navio(item: String) -> String:   # items.json → ships[item].tipo3
	return str(Dados.obter("items").get("ships", {}).get(item, {}).get("tipo3", ""))

func montar(t: String) -> void:
	tipo = t
	E = def(t)
	estado = ""
	if Vista.pronto() and ator == null:
		corpo = Node3D.new()
		Vista.raiz.add_child(corpo)
		ator = Ator3D.new()
		corpo.add_child(ator)
		_espuma = MeshInstance3D.new()
		_espuma.mesh = Pecas3D.malha("espuma")
		_espuma.material_override = Pecas3D.material()
		_espuma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corpo.add_child(_espuma)
	if ator:
		ator.montar(str(MODELO.get(t, MODELO.bote)))
	tocar("parado", true)

func _exit_tree() -> void:
	if is_queued_for_deletion() and is_instance_valid(corpo):
		corpo.queue_free()

func _notification(o: int) -> void:
	if o == NOTIFICATION_PREDELETE and is_instance_valid(corpo):
		corpo.queue_free()

func tocar(st: String, forcar := false) -> void:
	if st == estado and not forcar:
		return
	estado = st
	_tempo = {"afundando": 2.2, "atirando": 0.6}.get(st, 0.0)
	if st == "atirando" and ator:   # fumaça e clarão no lado do tiro
		var l := Vector2(NavalServidor.DIRV.get(dir, Vector2(0, 1))).normalized().orthogonal() * (-1.0 if lado == 1 else 1.0)
		Efeito3D.tocar({"tipo": "explosao", "cor": "#fff0c0", "cor2": "#ff9a30", "raio": 0.9, "peca": "fumaca"}, global_position + l * 44.0, 1.0, 0.5)

func altura_nome() -> float:   # em metros: o nome fica em cima da vela
	return ator.alt + 0.2 if ator else 2.0

func _process(d: float) -> void:
	_t += d
	if _tempo > 0:
		_tempo -= d
		if _tempo <= 0 and acabou.is_valid():
			var f := acabou
			acabou = Callable()
			f.call()
	if not is_instance_valid(corpo):
		return
	corpo.visible = is_visible_in_tree()
	var v: Vector2 = NavalServidor.DIRV.get(dir, Vector2(0, 1))
	var alvo := atan2(v.x, v.y)
	var antes := corpo.rotation.y
	corpo.rotation.y = lerp_angle(antes, alvo, 1.0 - exp(-d * 5.0))
	var curva := clampf(angle_difference(antes, corpo.rotation.y) / maxf(d, 0.001), -2, 2)
	var nav := estado == "navegando"
	_veloc = move_toward(_veloc, 1.0 if nav else 0.0, d * 2.5)
	var afunda := 0.0 if estado != "afundando" else 1.0 - _tempo / 2.2
	var g := global_position / 32.0
	var pequeno := 1.0 if tipo in ["bote", "pesqueiro"] else 0.55
	corpo.position = Vector3(g.x, float(Terreno3D.cfg("agua").get("nivel", -0.3)) - 0.10 + sin(_t * 1.7) * 0.05 - afunda * 5.0, g.y)
	ator.rotation = Vector3(-0.05 * _veloc + sin(_t * 1.3) * 0.03 * pequeno + afunda * 0.7, 0, sin(_t * 1.05) * 0.05 * pequeno - curva * 0.10 + afunda * 0.4)
	_espuma.visible = _veloc > 0.05 and afunda == 0
	var L: float = {"bote": 3.0, "pesqueiro": 3.3, "exploracao": 6.0}.get(tipo, 7.2)
	_espuma.position = Vector3(0, 0.16, -L * 0.36)
	_espuma.scale = Vector3(L * 0.34, 1.5, (1.0 + 0.1 * sin(_t * 9.0)) * _veloc * L * 0.42)

# a direção (das 8) para onde aponta um vetor (driveBoat do HTML)
static func dir_de(v: Vector2) -> String:
	var dirs: Array = B().get("dirs", ["N", "NE", "L", "SE", "S", "SO", "O", "NO"])
	var k := ((roundi(atan2(v.y, v.x) / (PI / 4)) % 8) + 8) % 8
	return dirs[[2, 3, 4, 5, 6, 7, 0, 1][k]]
