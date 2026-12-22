class_name Agua
extends MeshInstance3D
## Enchente de verdade: água em células que escorre para os lugares baixos, enche crateras,
## arrasta destroços, apaga fogo e vai secando devagar.

const G := 76               # células por lado
const CEL := 2.0
const MEIO := 76.0
static var PASSO := 0.2 if Arte.leve else 0.1

var j
var prof := PackedFloat32Array()
var piso := PackedFloat32Array()
var gelo := PackedFloat32Array()   # segundos congelada
var ativa := false
var _t := 0.0
var _ant := PackedFloat32Array()
var _tex: ImageTexture
var _mat: ShaderMaterial
var _semi := false


func montar(jogo) -> void:
	j = jogo
	prof.resize(G * G)
	piso.resize(G * G)
	gelo.resize(G * G)
	_ant.resize(G * G * 2)
	_tex = ImageTexture.create_from_image(Image.create(G, G, false, Image.FORMAT_RGBAF))
	var pm := PlaneMesh.new()
	pm.size = Vector2(MEIO * 2 - CEL, MEIO * 2 - CEL)
	pm.subdivide_width = G - 2 if Arte.leve else G * 2 - 3
	pm.subdivide_depth = pm.subdivide_width
	mesh = pm
	_mat = Arte.com_ruido("agua", {"dados": _tex})
	material_override = _mat
	custom_aabb = AABB(Vector3(-MEIO, -40, -MEIO), Vector3(MEIO * 2, 90, MEIO * 2))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _i(x: float, z: float) -> int:
	var ix := int((x + MEIO) / CEL)
	var iz := int((z + MEIO) / CEL)
	if ix < 1 or iz < 1 or ix >= G - 1 or iz >= G - 1:
		return -1
	return iz * G + ix


func fundura(x: float, z: float) -> float:
	if not ativa:
		return 0.0
	var i := _i(x, z)
	return prof[i] if i >= 0 else 0.0


func superficie(x: float, z: float) -> float:
	var i := _i(x, z)
	return piso[i] + prof[i] if i >= 0 else -999.0


func despejar(c: Vector3, raio: float, quanto: float) -> void:
	if not ativa:
		ativa = true
		visible = true
		ler_piso()
	for iz in range(int((c.z - raio + MEIO) / CEL), int((c.z + raio + MEIO) / CEL) + 1):
		for ix in range(int((c.x - raio + MEIO) / CEL), int((c.x + raio + MEIO) / CEL) + 1):
			if ix < 1 or iz < 1 or ix >= G - 1 or iz >= G - 1:
				continue
			var d := Vector2((ix + 0.5) * CEL - MEIO - c.x, (iz + 0.5) * CEL - MEIO - c.z).length() / raio
			if d < 1.0:
				prof[iz * G + ix] = minf(8.0, prof[iz * G + ix] + quanto * (1.0 - d * d))


func congelar(c: Vector3, raio: float, dur: float) -> void:
	if not ativa:
		return
	for iz in range(1, G - 1):
		for ix in range(1, G - 1):
			if Vector2((ix + 0.5) * CEL - MEIO - c.x, (iz + 0.5) * CEL - MEIO - c.z).length() < raio:
				gelo[iz * G + ix] = dur


func ler_piso() -> void:
	for iz in G:
		for ix in G:
			piso[iz * G + ix] = j.terreno.altura((ix + 0.5) * CEL - MEIO, (iz + 0.5) * CEL - MEIO)


func _physics_process(dt: float) -> void:
	if not ativa:
		return
	_t += dt
	if _t >= PASSO:
		_t -= PASSO
		_simular()
	_mat.set_shader_parameter("mistura", _t / PASSO)
	_semi = not _semi
	if _semi:
		_boiar(dt * 2.0)


func _simular() -> void:
	var dados := PackedFloat32Array()
	dados.resize(G * G * 4)
	var novo := prof.duplicate()
	var total := 0.0
	for i in range(G + 1, G * G - G - 1):
		var d := prof[i]
		if d <= 0.004 or gelo[i] > 0.0:
			continue
		var s := piso[i] + d
		var pode := d * 0.24
		for v in [i - 1, i + 1, i - G, i + G]:
			var dif := s - piso[v] - prof[v]
			if dif > 0.0:
				var f := minf(pode, dif * 0.22)
				novo[i] -= f
				novo[v] += f
	for iz in G:
		for ix in G:
			var i := iz * G + ix
			var d := novo[i]
			if ix == 0 or iz == 0 or ix == G - 1 or iz == G - 1:
				d = 0.0
			elif d > 0.0:
				if gelo[i] > 0.0:
					gelo[i] -= PASSO
				else:
					d = maxf(0.0, d - 0.045 * PASSO)
			novo[i] = d
			total += d
			var k := i * 4
			var s := piso[i] + d if d > 0.03 else piso[i] - 0.25
			dados[k] = _ant[i * 2]
			dados[k + 1] = _ant[i * 2 + 1]
			dados[k + 2] = s
			var marca := -d if gelo[i] > 0.0 and d > 0.03 else d   # profundidade negativa = gelo
			dados[k + 3] = marca
			_ant[i * 2] = s
			_ant[i * 2 + 1] = marca
	prof = novo
	_tex.update(Image.create_from_data(G, G, false, Image.FORMAT_RGBAF, dados.to_byte_array()))
	if total < 1.0:
		ativa = false
		visible = false
		prof.fill(0.0)


## Empuxo e correnteza nos destroços soltos; blocos de pé também cedem com água funda.
func _boiar(dt: float) -> void:
	for b in j.soltos:
		if not is_instance_valid(b) or b.freeze:
			continue
		var p: Vector3 = b.global_position
		var i := _i(p.x, p.z)
		if i < 0 or prof[i] < 0.2:
			continue
		var sub := piso[i] + prof[i] - p.y + 0.4
		if sub <= 0.0:
			continue
		var corr := Vector3(piso[i - 1] + prof[i - 1] - piso[i + 1] - prof[i + 1], 0, piso[i - G] + prof[i - G] - piso[i + G] - prof[i + G]) * 4.0
		b.sleeping = false
		b.linear_velocity += (Vector3(0, 21.0 * minf(1.0, sub), 0) + corr.limit_length(12.0)) * dt
		b.linear_velocity *= 1.0 - 1.6 * dt
