extends Node
## Sons curtos, músicas com troca suave e ambiente por região.
var sons := {}
var canais: Array[AudioStreamPlayer] = []
var v := 0
var mus: Array[AudioStreamPlayer] = []
var qual := 0
var atual := ""
var amb: AudioStreamPlayer
var amb_atual := ""
var ultimo := {}
var variam := {}   ## nome -> gravações diferentes do mesmo som
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for k in 18: var p := AudioStreamPlayer.new(); add_child(p); canais.append(p)
	for k in 2: var p := AudioStreamPlayer.new(); p.volume_db = -60; add_child(p); mus.append(p)
	amb = AudioStreamPlayer.new(); amb.volume_db = -60; add_child(amb)
func pega(n: String) -> AudioStream:
	if not sons.has(n): sons[n] = load("res://sons/%s.ogg" % n) if ResourceLoader.exists("res://sons/%s.ogg" % n) else null
	return sons[n]
func toca(n: String, vol := 1.0, onde = null, tom := 0.07) -> void:
	if n == "": return
	if not variam.has(n): variam[n] = [n] + ["_b", "_c"].map(func(x): return n + x).filter(func(x): return ResourceLoader.exists("res://sons/%s.ogg" % x))
	var s := pega(variam[n][randi() % variam[n].size()])
	if s == null: return
	if onde != null: vol *= clampf(1.25 - Vector2(onde.x, onde.z).distance_to(Vector2(ouvido.x, ouvido.z)) / 24.0, 0, 1)
	vol *= Jogo.opcoes.sons
	if vol < 0.02: return
	var t := Time.get_ticks_msec()
	if t - ultimo.get(n, -999) < 45: return
	ultimo[n] = t
	var p := canais[v]; v = (v + 1) % canais.size()
	p.stream = s; p.volume_db = linear_to_db(vol); p.pitch_scale = randf_range(1 - tom, 1 + tom); p.play()
var ouvido := Vector3.ZERO
func musica(n: String) -> void:
	if n == atual: return
	atual = n; qual = 1 - qual
	var s = pega(n)
	if s is AudioStreamOggVorbis: s.loop = true
	mus[qual].stream = s; mus[qual].play()
func ambiente(n: String) -> void:
	if n == amb_atual: return
	amb_atual = n
	var s = pega(n)
	if s is AudioStreamOggVorbis: s.loop = true
	amb.stream = s; amb.volume_db = -50; amb.play()
func _process(d: float) -> void:
	var alvo := linear_to_db(maxf(Jogo.opcoes.musica * 0.75, 0.0005))
	mus[qual].volume_db = move_toward(mus[qual].volume_db, alvo, d * 28); mus[1 - qual].volume_db = move_toward(mus[1 - qual].volume_db, -60, d * 24)
	if mus[1 - qual].volume_db <= -59 and mus[1 - qual].playing: mus[1 - qual].stop()
	amb.volume_db = move_toward(amb.volume_db, linear_to_db(maxf(Jogo.opcoes.sons * 0.5, 0.0005)), d * 25)
