class_name Terreno
extends RefCounted
## Terreno destrutível pixel a pixel. Cada pixel arrancado pode virar um
## detrito que voa, é sugado por buracos negros e se reassenta onde cair.

const L := 800          # largura do mundo em pixels de terreno
const A := 450          # altura do mundo
const MAX_DETRITOS := 6000
const VAZIO := Color(0, 0, 0, 0)

var img: Image
var tex: ImageTexture
var solido := PackedByteArray()
var sujo := false
var bloqueio: Callable   # (x, y) -> bool: impede detrito de enterrar um mago

var dp := PackedVector2Array()   # posição dos detritos
var dv := PackedVector2Array()   # velocidade
var dc := PackedColorArray()     # cor


func gerar(semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	solido.resize(L * A)
	solido.fill(0)
	dp.clear()
	dv.clear()
	dc.clear()
	var relevo := FastNoiseLite.new()
	relevo.seed = semente
	relevo.frequency = 0.005
	relevo.fractal_octaves = 4
	var cav := FastNoiseLite.new()
	cav.seed = semente + 3
	cav.frequency = 0.012
	var ilha := FastNoiseLite.new()
	ilha.seed = semente + 7
	ilha.frequency = 0.03
	var fase := rng.randf() * TAU
	for x in L:
		var t := float(x) / (L - 1)
		var h := 292.0 + relevo.get_noise_1d(x) * 70.0 + sin(t * TAU * 1.5 + fase) * 22.0
		var hi := int(h)
		for y in range(maxi(hi, 0), A):
			if y > hi + 30 and cav.get_noise_2d(x, y) > 0.45:
				continue
			solido[y * L + x] = 1
	# ilhas flutuantes
	var n_ilhas := rng.randi_range(2, 4)
	for k in n_ilhas:
		var cx := L * (k + 0.5) / n_ilhas + rng.randf_range(-40, 40)
		var cy := rng.randf_range(115, 185)
		var rw := rng.randf_range(42, 75)
		var rh := rng.randf_range(22, 40)
		for x in range(int(cx - rw), int(cx + rw) + 1):
			if x < 0 or x >= L:
				continue
			var u := (x - cx) / rw
			var topo := cy - 3.0 + ilha.get_noise_1d(x) * 4.0
			var fundo := cy + rh * (1.0 - u * u) * (0.75 + 0.25 * ilha.get_noise_1d(x + 500))
			for y in range(int(topo), int(fundo) + 1):
				if y >= 0 and y < A:
					solido[y * L + x] = 1
	_pintar(semente)
	tex = ImageTexture.create_from_image(img)
	sujo = false


func _pintar(semente: int) -> void:
	var veio := FastNoiseLite.new()
	veio.seed = semente + 13
	veio.frequency = 0.02
	var mv := veio.get_image(L, A).get_data()   # L8: 1 byte por pixel, rápido de ler
	var cam := FastNoiseLite.new()
	cam.seed = semente + 21
	cam.frequency = 0.01
	var dados := PackedByteArray()
	dados.resize(L * A * 4)
	dados.fill(0)
	for x in L:
		var prof := 0
		var ar := 99          # pixels vazios logo acima (céu aberto = grama)
		var gramado := false
		var limite := 18 + int(cam.get_noise_1d(x) * 8.0)
		for y in A:
			var i := y * L + x
			if solido[i] == 0:
				if prof > 0:
					ar = 0
				prof = 0
				ar += 1
				continue
			if prof == 0:
				gramado = ar >= 14
			prof += 1
			var r := _ruido(x, y)
			var c: Color
			if not gramado:
				prof = maxi(prof, limite + 1)
			if prof <= 1:
				c = Color(1.0, 0.6, 0.9) if r > 0.92 else Color(0.55, 1.0, 0.78)
			elif prof <= 4:
				c = Color(0.18, 0.78 - r * 0.12, 0.58)
			elif prof <= limite:
				c = Color(0.42 + r * 0.06, 0.26 + r * 0.04, 0.32)
			elif mv[i] > 205:
				c = Color(0.78, 0.42 + r * 0.25, 1.0)
			else:
				var f := 0.025 * sin(y * 0.16 + x * 0.02)
				c = Color(0.27 + f + r * 0.05, 0.25 + f + r * 0.04, 0.36 + f + r * 0.05)
			var j := i * 4
			dados[j] = int(c.r * 255.0)
			dados[j + 1] = int(c.g * 255.0)
			dados[j + 2] = int(c.b * 255.0)
			dados[j + 3] = 255
	img = Image.create_from_data(L, A, false, Image.FORMAT_RGBA8, dados)


static func _ruido(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)


## true se há terreno; fora do mundo é vazio (projéteis, meteoros).
func tem(x: int, y: int) -> bool:
	if x < 0 or x >= L or y < 0 or y >= A:
		return false
	return solido[y * L + x] != 0


## Para os magos: as laterais do mundo são paredes invisíveis.
func parede(x: int, y: int) -> bool:
	if x < 0 or x >= L:
		return true
	if y < 0 or y >= A:
		return false
	return solido[y * L + x] != 0


func superficie(x: int) -> int:
	x = clampi(x, 0, L - 1)
	for y in A:
		if solido[y * L + x] != 0:
			return y
	return A + 50


func chao_abaixo(x: int, y0: int) -> int:
	x = clampi(x, 0, L - 1)
	for y in range(maxi(y0, 0), A):
		if solido[y * L + x] != 0:
			return y
	return A + 50


## Abre uma cratera. Pixels arrancados viram detritos lançados para fora.
func cavar(c: Vector2, r: float, detritos := true, forca := 150.0, chance_max := 0.35, queimar := true) -> void:
	var borda := 3.0 if queimar else 0.0
	var x0 := maxi(0, int(c.x - r - borda))
	var x1 := mini(L - 1, int(c.x + r + borda))
	var y0 := maxi(0, int(c.y - r - borda))
	var y1 := mini(A - 1, int(c.y + r + borda))
	var r2 := r * r
	var rq2 := (r + borda) * (r + borda)
	var chance := minf(chance_max, 2200.0 / (PI * r2 + 1.0))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var i := y * L + x
			if solido[i] == 0:
				continue
			var d2 := (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y)
			if d2 <= r2:
				solido[i] = 0
				if detritos and randf() < chance and dp.size() < MAX_DETRITOS:
					var dir := (Vector2(x, y) - c).normalized()
					dp.append(Vector2(x, y))
					dv.append(dir * forca * randf_range(0.4, 1.3) + Vector2(randf_range(-20, 20), -forca * 0.5))
					dc.append(img.get_pixel(x, y))
				img.set_pixel(x, y, VAZIO)
			elif d2 <= rq2:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.35))
	sujo = true


## Cava um traço (raios, rachaduras).
func cavar_linha(a: Vector2, b: Vector2, r: float, chance := 0.25) -> void:
	var n := maxi(1, int(a.distance_to(b) / maxf(r * 0.8, 1.0)))
	for k in n + 1:
		cavar(a.lerp(b, float(k) / n), r, true, 90.0, chance, true)


func atualizar_detritos(dt: float, gs: float, atratores: Array) -> void:
	var g := 420.0 * gs * dt
	var k := 0
	while k < dp.size():
		var p := dp[k]
		var v := dv[k]
		v.y += g
		var engolido := false
		for a in atratores:
			var d: Vector2 = a[0] - p
			var dist := d.length()
			if dist < 6.0:
				engolido = true
				break
			v += d / dist * (float(a[1]) / maxf(dist, 20.0) * 30.0) * dt
			v = v.rotated(0.9 * dt * 60.0 / maxf(dist, 30.0))   # gira em espiral
		if engolido:
			_remover(k)
			continue
		var np := p + v * dt
		var ix := int(floor(np.x))
		var iy := int(floor(np.y))
		if ix < 0 or ix >= L or iy < -80 or iy >= A + 4:
			_remover(k)
			continue
		if iy >= 0 and iy < A and solido[iy * L + ix] != 0:
			var px := int(floor(p.x))
			var py := int(floor(p.y))
			if px >= 0 and px < L and py >= 0 and py < A and solido[py * L + px] == 0 \
					and not (bloqueio.is_valid() and bloqueio.call(px, py)):
				solido[py * L + px] = 1
				img.set_pixel(px, py, dc[k])
				sujo = true
			_remover(k)
			continue
		dp[k] = np
		dv[k] = v
		k += 1
	if sujo:
		tex.update(img)
		sujo = false


func _remover(k: int) -> void:
	var u := dp.size() - 1
	dp[k] = dp[u]
	dv[k] = dv[u]
	dc[k] = dc[u]
	dp.resize(u)
	dv.resize(u)
	dc.resize(u)
