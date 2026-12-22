class_name Terreno
extends StaticBody3D
## Chão destrutível: uma grade de alturas que as magias cavam, levantam, queimam e congelam.
## A malha e a grama leem as mesmas texturas (altura + estado), então tudo muda junto.

const N := 241
const MEIO := 120.0
const FUNDO := 9.0          # quanto dá para cavar abaixo do original

var alturas := PackedFloat32Array()
var original := PackedFloat32Array()
var img_alt: Image
var img_est: Image          # r = terra à mostra, g = queimado, b = congelado, a = livre
var tex_alt: ImageTexture
var tex_est: ImageTexture
var forma := HeightMapShape3D.new()
var degelo: Array = []      # [centro, raio, segundos]
var _sujo_alt := false
var _sujo_est := false


## Camada 1 = tudo que colide; camada 2 = o que a câmera não pode atravessar (chão e prédios de pé).
func _init() -> void:
	collision_layer = 3


func montar(cons) -> void:
	alturas.resize(N * N)
	img_est = Image.create(N, N, false, Image.FORMAT_RGBA8)
	for iz in N:
		for ix in N:
			var x := ix - MEIO
			var z := iz - MEIO
			alturas[iz * N + ix] = cons.altura_natural(x, z)
			img_est.set_pixel(ix, iz, Color(smoothstep(3.4, 0.6, cons.dist_trilha(Vector2(x, z))) if absf(x) < 80.0 and absf(z) < 80.0 else 0.0, 0, 0, 1))
	original = alturas.duplicate()
	img_alt = Image.create_from_data(N, N, false, Image.FORMAT_RF, alturas.to_byte_array())
	tex_alt = ImageTexture.create_from_image(img_alt)
	tex_est = ImageTexture.create_from_image(img_est)
	var pm := PlaneMesh.new()
	pm.size = Vector2(MEIO * 2, MEIO * 2)
	var lados := (N - 1) / 2 if Arte.leve else N - 1   # no celular, um vértice a cada 2 m
	pm.subdivide_width = lados - 1
	pm.subdivide_depth = lados - 1
	var m := Arte.com_ruido("terreno")
	ligar(m)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-MEIO, -40, -MEIO), Vector3(MEIO * 2, 100, MEIO * 2))
	add_child(mi)
	forma.map_width = N
	forma.map_depth = N
	forma.map_data = alturas
	var cs := CollisionShape3D.new()
	cs.shape = forma
	add_child(cs)
	set_meta("chao", true)


func ligar(m: ShaderMaterial) -> void:
	m.set_shader_parameter("altura", tex_alt)
	m.set_shader_parameter("estado", tex_est)


func altura(x: float, z: float) -> float:
	var fx := clampf(x + MEIO, 0.0, N - 1.001)
	var fz := clampf(z + MEIO, 0.0, N - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix
	fz -= iz
	var i := iz * N + ix
	return lerpf(lerpf(alturas[i], alturas[i + 1], fx), lerpf(alturas[i + N], alturas[i + N + 1], fx), fz)


## Abre uma cratera com borda levantada (prof negativa ergue um morro).
func cavar(c: Vector3, raio: float, prof: float) -> void:
	var r2 := raio * 1.4
	for iz in range(maxi(0, int(c.z - r2 + MEIO)), mini(N, int(c.z + r2 + MEIO) + 2)):
		for ix in range(maxi(0, int(c.x - r2 + MEIO)), mini(N, int(c.x + r2 + MEIO) + 2)):
			var d := Vector2(ix - MEIO - c.x, iz - MEIO - c.z).length() / raio
			if d > 1.4:
				continue
			var i := iz * N + ix
			var irr := 0.8 + 0.4 * absf(sin(ix * 12.7 + iz * 7.3))
			var dh := 0.0
			if d < 1.0:
				dh = -prof * (1.0 - d * d) * irr
			else:
				dh = absf(prof) * 0.22 * sin((d - 1.0) / 0.4 * PI) * irr
			alturas[i] = clampf(alturas[i] + dh, original[i] - FUNDO, original[i] + 5.0)
			img_alt.set_pixel(ix, iz, Color(alturas[i], 0, 0))
			var e := img_est.get_pixel(ix, iz)
			e.r = maxf(e.r, smoothstep(1.3, 0.95, d))
			img_est.set_pixel(ix, iz, e)
	_sujo_alt = true
	_sujo_est = true


## canal: 0 = terra, 1 = queimado, 2 = gelo
func pintar(c: Vector3, raio: float, canal: int, v := 1.0) -> void:
	for iz in range(maxi(0, int(c.z - raio + MEIO)), mini(N, int(c.z + raio + MEIO) + 2)):
		for ix in range(maxi(0, int(c.x - raio + MEIO)), mini(N, int(c.x + raio + MEIO) + 2)):
			var d := Vector2(ix - MEIO - c.x, iz - MEIO - c.z).length() + sin(ix * 1.7) * cos(iz * 1.3) * 0.9
			if d < raio:
				var e := img_est.get_pixel(ix, iz)
				e[canal] = maxf(e[canal], v * smoothstep(raio, raio - 2.0, d)) if v > 0.0 else 0.0
				img_est.set_pixel(ix, iz, e)
	_sujo_est = true


func congelar(c: Vector3, raio: float, dur: float) -> void:
	pintar(c, raio, 2)
	degelo.append([c, raio + 2.0, dur])


func _physics_process(dt: float) -> void:
	for d in degelo.duplicate():
		d[2] -= dt
		if d[2] <= 0.0:
			degelo.erase(d)
			pintar(d[0], d[1], 2, 0.0)
	if _sujo_alt:
		_sujo_alt = false
		tex_alt.update(img_alt)
		forma.map_data = alturas
	if _sujo_est:
		_sujo_est = false
		tex_est.update(img_est)
