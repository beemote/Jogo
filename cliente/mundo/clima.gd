extends Node
class_name Clima
# DIA E NOITE + CLIMA (como src/scenes/Clima.js do HTML; valores em dados/game.json → clima):
#   • hora do jogo = relógio de verdade (igual para todos): 1 dia do jogo = clima.minutosDia minutos; noite das ciclo.noiteInicio às
#     ciclo.noiteFim, com a virada levando ciclo.transicaoH; pôr do sol alaranjado (clima.tarde).
#   • NOITE com o que o Godot tem pronto: CanvasModulate escurece o mundo com a cor da noite (clima.noite) e PointLight2D são as luzes de
#     verdade — o lampião do personagem (clima.luzHeroi: raio, cor, brilho, tremor) e os postes/farol/tochas (catálogo props[id].luz).
#     No HTML isso era uma "película" redesenhada a cada quadro com buracos; aqui a placa de vídeo faz direto (mais leve).
#   • CLIMA do bioma onde o personagem está, nos horários do dados: chuva, neve e tempestade de areia (vento + grãos + véu de poeira),
#     com CPUParticles2D (funciona em celular fraco e na versão web). A chuva escurece um pouco.
#   • Dentro de masmorra: sem noite e sem clima (masmorra = true).
# Teste/administrador: hora_fixa = 0..24 fixa a hora (-1 = relógio).

signal mudou_clima(tipo: String)       # "" | chuva | neve | areia (o som entra na Etapa 10)
signal acendeu(acesa: bool)            # anoiteceu: tochas e postes acendem (som)

var mundo: Mundo
var alvo: Node2D                       # o personagem (o lampião segue ele)
var hora_fixa := -1.0
var masmorra := false
var atual := ""
var escuro := 0.0
var _acesa := false
var _mod: CanvasModulate
var _lampiao: PointLight2D
var _luzes := {}                       # objeto do mapa → PointLight2D
var _tex_luz: Texture2D
var _tela: CanvasLayer
var _tarde: ColorRect
var _haze: ColorRect
var _veus: Array = []
var _chuva: CPUParticles2D
var _neve: CPUParticles2D
var _areia: CPUParticles2D
var _graos: CPUParticles2D
var _t := 0.0

func cfg() -> Dictionary:
	var c := {"ligado": true, "minutosDia": 120, "inicio": 8, "noite": {"cor": "#0b1530", "alpha": 0.62}, "tarde": {"cor": "#ff8a3c", "alpha": 0.18},
		"chuva": {"biomas": ["floresta", "campo"], "horas": [[13, 16], [1, 3]]}, "neve": {"biomas": ["neve"], "horas": [[6, 9], [18, 21]]},
		"areia": {"biomas": ["deserto"], "horas": [[11, 14]]}}
	c.merge(Dados.obter("game").get("clima", {}), true)
	return c

func hora() -> float:
	if hora_fixa >= 0:
		return hora_fixa
	var c := cfg()
	var ms := float(c.minutosDia) * 60000.0
	return fmod(fmod(Time.get_unix_time_from_system() * 1000.0, ms) / ms * 24.0 + float(c.inicio), 24.0)

# escuridão (0..1) e quanto de pôr do sol pela hora — a mesma conta de climaLuz do HTML
func luz(h: float) -> Dictionary:
	var C := {"noiteInicio": 18, "noiteFim": 6, "transicaoH": 1}
	C.merge(cfg().get("ciclo", {}), true)
	var T := maxf(0.01, float(C.transicaoH))
	var dist := func(a: float, b: float) -> float:
		var d := fmod(fmod(a - b, 24.0) + 24.0, 24.0)
		return d - 24.0 if d > 12.0 else d
	var anoitecer: float = dist.call(h, float(C.noiteInicio))
	var amanhecer: float = dist.call(h, float(C.noiteFim))
	var e := 0.0
	if absf(anoitecer) < T / 2.0:
		e = clampf(0.5 + anoitecer / T, 0, 1)
	elif absf(amanhecer) < T / 2.0:
		e = clampf(0.5 - amanhecer / T, 0, 1)
	else:
		var ni := float(C.noiteInicio)
		var nf := float(C.noiteFim)
		e = 1.0 if ((h >= ni or h < nf) if ni > nf else (h >= ni and h < nf)) else 0.0
	var tarde := clampf(1.0 - absf(anoitecer + T * 0.5) / T, 0, 1) + 0.6 * clampf(1.0 - absf(amanhecer - T * 0.25) / T, 0, 1)
	return {"escuro": e, "tarde": minf(1.0, tarde)}

func _ready() -> void:
	if not cfg().ligado:
		set_process(false)
		return
	_tex_luz = _textura_luz()
	_mod = CanvasModulate.new()
	_mod.color = Color.WHITE
	mundo.add_child(_mod)
	var LH: Dictionary = cfg().get("luzHeroi", {})
	_lampiao = PointLight2D.new()
	_lampiao.texture = _tex_luz
	_lampiao.color = Color.html(str(LH.get("cor", "#ffc46b")))
	_lampiao.enabled = false
	mundo.add_child(_lampiao)
	# o que fica preso na tela (pôr do sol, partículas, véu) — abaixo do filtro Cores vivas (camada 50)
	_tela = CanvasLayer.new()
	_tela.layer = 10
	add_child(_tela)
	_tarde = _retangulo(Color.html(str(cfg().tarde.cor)))
	_haze = _retangulo(Color(0.81, 0.6, 0.32, 0))
	for k in 2:
		var v := TextureRect.new()
		v.texture = _textura_veu()
		v.stretch_mode = TextureRect.STRETCH_TILE
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.modulate.a = 0
		v.scale = Vector2(2 + k, 1.4 + k * 0.6)
		_tela.add_child(v)
		_veus.append(v)
	_chuva = _particulas(_img_cor(2, 14, Color(0.66, 0.78, 1, 0.8)), 260, 0.7, Vector2(-0.12, 1), 700, 900, Vector2(1, 1))
	_neve = _particulas(_floco(), 110, 6.0, Vector2(0, 1), 40, 90, Vector2(1, 2.2))
	_neve.spread = 30
	_areia = _particulas(_risco(), 110, 0.9, Vector2(1, 0), 1300, 1900, Vector2(1, 2.6))
	_graos = _particulas(_img_cor(3, 2, Color(0.89, 0.71, 0.42, 0.85)), 190, 1.1, Vector2(1, 0.03), 900, 1400, Vector2(0.8, 1.6))

func _retangulo(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(c.r, c.g, c.b, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(r)
	return r

func _particulas(tex: Texture2D, quantidade: int, vida: float, direcao: Vector2, vmin: float, vmax: float, escala: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = tex
	p.amount = quantidade
	p.lifetime = vida
	p.emitting = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = direcao
	p.spread = 4
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.scale_amount_min = escala.x
	p.scale_amount_max = escala.y
	p.preprocess = vida
	p.local_coords = true   # a partícula escala junto com o emissor (tamanho da tela, _cobrir_tela)
	_tela.add_child(p)
	return p

# ---- texturas feitas por programa (como as do HTML)
func _img_cor(w: int, h: int, c: Color) -> Texture2D:
	var i := Image.create(w, h, false, Image.FORMAT_RGBA8)
	i.fill(c)
	return ImageTexture.create_from_image(i)

func _floco() -> Texture2D:
	var i := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	i.fill_rect(Rect2i(1, 0, 4, 6), Color(0.5, 0.58, 0.72, 0.9))
	i.fill_rect(Rect2i(0, 1, 6, 4), Color(0.5, 0.58, 0.72, 0.9))
	i.fill_rect(Rect2i(2, 1, 2, 4), Color.WHITE)
	i.fill_rect(Rect2i(1, 2, 4, 2), Color.WHITE)
	return ImageTexture.create_from_image(i)

func _risco() -> Texture2D:   # risco de vento (some nas pontas)
	var i := Image.create(120, 3, false, Image.FORMAT_RGBA8)
	for k in 40:
		i.fill_rect(Rect2i(k * 3, 0, 3, 2), Color(0.94, 0.81, 0.58, 0.05 + 0.4 * sin(PI * k / 40.0)))
	return ImageTexture.create_from_image(i)

func _textura_luz() -> Texture2D:   # círculo suave
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.5, Color(1, 1, 1, 0.6))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1, 0.5)
	t.width = 128
	t.height = 128
	return t

func _textura_veu() -> Texture2D:   # véu de poeira: manchas alongadas no sentido do vento
	var s := 128
	var i := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for k in 70:
		var cx := (k * 97) % s
		var cy := (k * 53) % s
		var rw := 25 + (k * 31) % 45
		var rh := 4 + (k * 17) % 11
		for y in range(-rh, rh + 1):
			for x in range(-rw, rw + 1):
				var d := sqrt(pow(float(x) / rw, 2) + pow(float(y) / rh, 2))
				if d < 1.0:
					var px := posmod(cx + x, s)
					var py := posmod(cy + y, s)
					var a := i.get_pixel(px, py).a + 0.2 * (1.0 - d)
					i.set_pixel(px, py, Color(0.84, 0.65, 0.38, minf(0.5, a)))
	return ImageTexture.create_from_image(i)

# ---------------------------------------------------------------- a cada quadro
func _process(d: float) -> void:
	_t += d
	var c := cfg()
	var L := {"escuro": 0.0, "tarde": 0.0} if masmorra else luz(hora())
	escuro = float(L.escuro)
	var N: Dictionary = c.noite
	var a := float(N.alpha) * escuro
	var cor := Color.html(str(N.cor))
	if atual == "chuva" and a < 0.15:   # chuva escurece um pouco
		cor = Color8(0x20, 0x30, 0x48)
		a = 0.15
	_mod.color = Color.WHITE.lerp(cor, a)   # a película do HTML (cor por cima com alpha) vira multiplicação pela mesma mistura
	_tarde.color.a = float(c.tarde.alpha) * float(L.tarde)
	var acesa := escuro > 0.35
	if acesa != _acesa:
		_acesa = acesa
		acendeu.emit(acesa)
	# lampião do personagem (tremendo como chama)
	var LH: Dictionary = c.get("luzHeroi", {})
	_lampiao.enabled = escuro > 0.02 and is_instance_valid(alvo)
	if _lampiao.enabled:
		var trem := 1.0 + float(LH.get("tremor", 0.05)) * (sin(_t * 1000 / 90.0) * 0.6 + sin(_t * 1000 / 37.0) * 0.4)
		_lampiao.global_position = alvo.global_position + Vector2(0, -20)
		_lampiao.texture_scale = float(LH.get("raio", 150)) * 2.0 / 128.0 * trem
		# HTML: a escuridão ganha um "buraco" (clareia) e por cima um brilho fraco da cor (brilho). Aqui: a luz devolve só o que a noite tirou
		# (1 - claridade da noite), com um pouco da cor do lampião — no centro fica a cor normal do mapa, sem estourar.
		var falta := 1.0 - _mod.color.get_luminance()
		_lampiao.color = Color.WHITE.lerp(Color.html(str(LH.get("cor", "#ffc46b"))), clampf(float(LH.get("brilho", 0.3)) * 2.5, 0, 1))
		_lampiao.energy = float(LH.get("clareia", 0.95)) * falta
	# postes, farol, tochas do mapa
	for o in mundo.luzes:
		var l: PointLight2D = _luzes.get(o)
		if l == null:
			if escuro <= 0.02:
				continue
			l = PointLight2D.new()
			l.texture = _tex_luz
			l.color = Color.WHITE.lerp(Color8(0xff, 0xb3, 0x47), 0.6)
			var lz: Dictionary = o.get_meta("luz")
			l.position = Vector2(0, float(o.get_meta("pe")) + float(lz.get("dy", 0)))
			o.add_child(l)
			_luzes[o] = l
			o.tree_exiting.connect(func(): _luzes.erase(o))
		l.enabled = escuro > 0.02
		if l.enabled:
			var raio := float(o.get_meta("luz").get("raio", 100)) * (0.94 + 0.06 * sin(_t * 1000 / 180.0 + o.position.x))
			l.texture_scale = raio * 2.0 / 128.0
			l.energy = 0.9 * (1.0 - _mod.color.get_luminance()) * 1.3   # como o HTML: buraco de 0,9 na escuridão + brilho quente
	# clima do bioma onde o personagem está
	var tipo := ""
	if not masmorra and is_instance_valid(alvo):
		var pack := _bioma(alvo.global_position)
		var h := hora()
		for k in ["chuva", "neve", "areia"]:
			var K: Dictionary = c.get(k, {})
			if pack in K.get("biomas", []) and K.get("horas", []).any(func(x): return (h >= float(x[0]) and h < float(x[1])) if float(x[0]) <= float(x[1]) else (h >= float(x[0]) or h < float(x[1]))):
				tipo = k
				break
	if tipo != atual:
		atual = tipo
		_chuva.emitting = tipo == "chuva"
		_neve.emitting = tipo == "neve"
		_areia.emitting = tipo == "areia"
		_graos.emitting = tipo == "areia"
		mudou_clima.emit(tipo)
	_cobrir_tela()
	var raj := 0.75 + 0.25 * sin(_t * 1000 / 1300.0) if tipo == "areia" else 0.0
	_haze.color.a = 0.2 * raj
	for k in _veus.size():
		var v: TextureRect = _veus[k]
		v.modulate.a = raj * (0.55 if k else 0.8)
		if raj > 0:
			v.position.x = fmod(v.position.x - (26 if k else 16) * d * 12, 128.0 * v.scale.x)
			v.position.y = sin(_t + k) * 6

# as partículas nascem na tela inteira (vale também depois de girar o celular). No HTML elas são desenhadas na tela do jogo (~540 de altura
# num celular deitado) e ampliadas até a tela de verdade: aqui o emissor é ampliado pela mesma conta (k), com gotas, flocos e grãos do mesmo tamanho.
func _cobrir_tela() -> void:
	var s := get_viewport().get_visible_rect().size
	var k := maxf(1.0, s.y / 540.0)
	var t := s / k
	for p in [_chuva, _neve, _areia, _graos]:
		p.scale = Vector2(k, k)
	_chuva.position = Vector2(t.x / 2 + 60, t.y * 0.35) * k
	_chuva.emission_rect_extents = Vector2(t.x / 2 + 100, t.y * 0.65)
	_neve.position = s / 2
	_neve.emission_rect_extents = t / 2 + Vector2(40, 10)
	for p in [_areia, _graos]:
		p.position = Vector2(-140, t.y / 2) * k
		p.emission_rect_extents = Vector2(4, t.y / 2)

func _bioma(pos: Vector2) -> String:
	var tx := floori(pos.x / 32)
	var ty := floori(pos.y / 32)
	var p = mundo.mapa.pedaco(floori(tx / 32.0), floori(ty / 32.0))
	return "" if p == null else str(p.packs[(ty - p.y0) * 32 + (tx - p.x0)])
