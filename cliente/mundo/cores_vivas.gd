extends RefCounted
class_name CoresVivas
# FILTRO "CORES VIVAS" (como src/scenes/ColorFX.js do HTML): troca de cor por cima da tela inteira — verdes mais vivos e fundos, sombras
# das copas mais escuras, água azul, terra mais quente. Não mexe em nenhuma imagem. Valores em dados/game.json → colorFilter
# (default = tom, intensity = força, presets = cada tom). A troca vira uma tabela 32×32×32 (imagem 1024×32) calculada uma vez;
# o shader (cores_vivas.gdshader) só consulta a tabela. A conta é a MESMA do HTML (colorRule), linha por linha.

const N := 32

static func _sm(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func _band(h: float, a: float, b: float, f := 12.0) -> float:
	return _sm(a - f, a + f, h) * (1.0 - _sm(b - f, b + f, h))

static func _rgb2hsl(r: float, g: float, b: float) -> Array:
	var mx := maxf(r, maxf(g, b))
	var mn := minf(r, minf(g, b))
	var l := (mx + mn) / 2.0
	var h := 0.0
	var s := 0.0
	if mx != mn:
		var d := mx - mn
		s = d / (2.0 - mx - mn) if l > 0.5 else d / (mx + mn)
		if mx == r:
			h = (g - b) / d + (6.0 if g < b else 0.0)
		elif mx == g:
			h = (b - r) / d + 2.0
		else:
			h = (r - g) / d + 4.0
		h *= 60.0
	return [h, s, l]

static func _hsl2rgb(h: float, s: float, l: float) -> Array:
	h = fmod(fmod(h, 360.0) + 360.0, 360.0) / 360.0
	if s == 0.0:
		return [l, l, l]
	var q := l * (1.0 + s) if l < 0.5 else l + s - l * s
	var p := 2.0 * l - q
	var f := func(t: float) -> float:
		t = fmod(t + 1.0, 1.0)
		if t < 1.0 / 6.0:
			return p + (q - p) * 6.0 * t
		if t < 0.5:
			return q
		if t < 2.0 / 3.0:
			return p + (q - p) * (2.0 / 3.0 - t) * 6.0
		return p
	return [f.call(h + 1.0 / 3.0), f.call(h), f.call(h - 1.0 / 3.0)]

# r, g, b de 0 a 1 → nova cor de 0 a 1 (colorRule do HTML)
static func regra(P: Dictionary, r: float, g: float, b: float) -> Array:
	var hsl := _rgb2hsl(r, g, b)
	var H: float = hsl[0]
	var S: float = hsl[1]
	var L: float = hsl[2]
	var wg := _band(H, 58, 175)
	var we := _band(H, 12, 58)
	var ww := _band(H, 178, 262)
	var wo := maxf(0.0, 1.0 - wg - we - ww)
	var sand := _sm(0.5, 0.62, L)
	var Lg := maxf(0.04, float(P.fundo) + (L - 0.51) * (float(P.luz) if L >= 0.51 else float(P.contraste) * 0.55))
	var Hg := H + (108.0 - H) * 0.3 + (0.45 - L) * 2.0 * float(P.tom)
	var Sg := S * float(P.verde)
	var He := H + (1.0 - sand) * (26.0 - H) * 0.4 + sand * (44.0 - H) * 0.4
	var Se := S * (sand * 1.15 + (1.0 - sand) * float(P.terra))
	var Le := 0.5 + (L - 0.5) * 1.12 - (1.0 - sand) * 0.06
	var Hw := H + (206.0 - H) * 0.7
	var Sw := S * float(P.agua)
	var Lw := 0.44 + (L - 0.5) * 1.1
	var Lo := 0.5 + (L - 0.5) * 1.1
	var So := S * 1.1
	return _hsl2rgb(wg * Hg + we * He + ww * Hw + wo * H, minf(0.9, wg * Sg + we * Se + ww * Sw + wo * So), clampf(wg * Lg + we * Le + ww * Lw + wo * Lo, 0.0, 1.0))

static func presets() -> Dictionary:
	var p := {
		"suave": {"verde": 1.5, "fundo": 0.40, "contraste": 1.1, "luz": 1.1, "terra": 1.2, "agua": 1.25, "tom": 6},
		"viva": {"verde": 2.0, "fundo": 0.31, "contraste": 1.2, "luz": 1.35, "terra": 1.4, "agua": 1.45, "tom": 10},
		"forte": {"verde": 2.5, "fundo": 0.26, "contraste": 1.35, "luz": 1.5, "terra": 1.7, "agua": 1.75, "tom": 14},
	}
	p.merge(Dados.obter("game").get("colorFilter", {}).get("presets", {}), true)
	return p

# a tabela 1024×32: fatia b; dentro dela x = vermelho, y = verde (a mesma arrumação do HTML)
static func tabela(P: Dictionary) -> Image:
	var img := Image.create(N * N, N, false, Image.FORMAT_RGB8)
	for b in N:
		for g in N:
			for r in N:
				var c := regra(P, r / float(N - 1), g / float(N - 1), b / float(N - 1))
				img.set_pixel(b * N + r, g, Color8(roundi(c[0] * 255), roundi(c[1] * 255), roundi(c[2] * 255)))
	return img

# põe o filtro por cima de tudo que está embaixo de "no" (uma camada com um retângulo do tamanho da tela). intensidade 0 = desligado.
static func aplicar(no: Node, tom := "", intensidade := -1.0) -> CanvasLayer:
	var CF: Dictionary = Dados.obter("game").get("colorFilter", {})
	var amt := float(CF.get("intensity", 1)) if intensidade < 0 else intensidade
	if amt <= 0:
		return null
	var todos := presets()
	var P: Dictionary = todos.get(tom, todos.get(str(CF.get("default", "viva")), todos.viva))
	var camada := CanvasLayer.new()
	camada.name = "CoresVivas"
	camada.layer = 50
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://cliente/mundo/cores_vivas.gdshader")
	mat.set_shader_parameter("lut", ImageTexture.create_from_image(tabela(P)))
	mat.set_shader_parameter("amt", minf(1.0, amt))
	r.material = mat
	camada.add_child(r)
	no.add_child(camada)
	return camada
