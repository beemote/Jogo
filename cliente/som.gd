extends Node
# SONS E MÚSICAS (autoload "Som" — porte de src/core/AudioSystem.js do HTML). O catálogo é dados/audio.json (só som CC0/domínio público:
# assets/audio/CREDITOS.md): qual arquivo, volume, variações, tom, onde toca e qual música em cada lugar — nada fixo aqui.
#   • Som.tocar("attack_melee") / Som.tocar("SFX_MOEDAS"): o nome antigo (atalhos) ou o id do catálogo; a classe/especialização troca o som do
#     golpe (porClasse); várias gravações = variação sorteada (nunca a mesma duas vezes seguidas); o mesmo som não empilha no mesmo instante;
#     as vinhetas (grupo "avisos": nível, missão, conquista) tocam uma depois da outra
#   • Som.evento("q:comprar", {...}): acontecimento do jogo → som (audio.json → eventos, do mais específico para o geral)
#   • Som.lugar({cena, regiao, bioma, cidade, mar, fazenda, escuro, chefe, masmorra}): a música do lugar, com troca suave (musica.troca s),
#     sem ficar trocando na divisa (minTroca) e com pausa entre as repetições
#   • Som.clima("chuva"/"areia"/"") e Som.passo(terreno). Volumes nos barramentos Musica / Efeitos / Ambiente (Configurações).
# No servidor (sem tela) fica desligado.

const BUSES := ["Musica", "Efeitos", "Ambiente"]
var ativo := true
var classe := ""
var spec := ""
var _streams := {}
var _pool: Array = []
var _ultimo := {}
var _ultima_var := {}
var _aviso_livre := 0.0
var _mus: AudioStreamPlayer
var _mus_velha: AudioStreamPlayer
var _mus_id := ""
var _mus_quer := ""
var _ult_troca := 0
var _lugar := {}
var _chefe := false
var _clima: AudioStreamPlayer
var _clima_tipo := ""
var _trovao_t := 0.0
var log: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if "--servidor" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		ativo = false
		return
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		_pool.append(p)
	_mus = AudioStreamPlayer.new()
	_mus.bus = "Musica"
	add_child(_mus)
	_mus_velha = AudioStreamPlayer.new()
	_mus_velha.bus = "Musica"
	add_child(_mus_velha)
	_mus.finished.connect(_mus_acabou)
	_clima = AudioStreamPlayer.new()
	_clima.bus = "Ambiente"
	add_child(_clima)
	aplicar_volumes(JanelaConfig.volumes())

static func cfg() -> Dictionary:
	return Dados.obter("audio")

func aplicar_volumes(v: Dictionary) -> void:   # 0..1 cada (Configurações)
	if not ativo:
		return
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(v.get("master", 0.8)))))
	for par in [["Musica", "music"], ["Efeitos", "sfx"], ["Ambiente", "ambient"]]:
		var i := AudioServer.get_bus_index(par[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(v.get(par[1], 0.7)))))
	if float(v.get("music", 0.7)) <= 0 or float(v.get("master", 0.8)) <= 0:
		_mus.stop()
		_mus_id = ""

func _stream(cam: String) -> AudioStream:
	if not _streams.has(cam):
		_streams[cam] = load("res://" + cam) if cam != "" and ResourceLoader.exists("res://" + cam) else null
	return _streams[cam]

func resolver(id: String) -> String:   # nome usado no código → som do catálogo (a classe pode trocar o som do golpe)
	var C := cfg()
	var pc: Dictionary = C.get("porClasse", {})
	for k in [spec, classe, Classes_base(classe)]:
		if k != "" and pc.get(k, {}).has(id):
			return str(pc[k][id])
	return str(C.get("atalhos", {}).get(id, id))

static func Classes_base(c: String) -> String:
	for cl in Dados.obter("classes").get("classes", []):
		if cl.get("id") == c:
			return str(cl.get("base", c))
	return c

func tocar(id: String) -> void:
	if not ativo or id == "":
		return
	var sid := resolver(id)
	var s = cfg().get("sons", {}).get(sid)
	if not s is Dictionary:
		_anota(id, sid, "sem som")
		return
	var agora := Time.get_ticks_msec() / 1000.0
	if s.get("grupo") == "avisos":   # vinhetas: uma depois da outra
		var falta := _aviso_livre - agora
		if falta > 0.03:
			if falta < 4:
				get_tree().create_timer(falta + 0.02).timeout.connect(func(): tocar(id))
			_anota(id, sid, "na fila")
			return
	if agora - float(_ultimo.get(sid, -1.0)) < 0.04:
		return   # o mesmo som não empilha no mesmo instante
	_ultimo[sid] = agora
	var arqs: Array = s.get("arquivos", [])
	if arqs.is_empty():
		_anota(id, sid, "sem arquivo")
		return
	var i := randi() % arqs.size()
	if arqs.size() > 1 and i == int(_ultima_var.get(sid, -1)):
		i = (i + 1) % arqs.size()   # não repete a mesma variação duas vezes seguidas
	_ultima_var[sid] = i
	var st := _stream(str(arqs[i]))
	if st == null:
		_anota(id, sid, "falhou")
		return
	var p: AudioStreamPlayer = null
	for q in _pool:
		if not q.playing:
			p = q
			break
	if p == null:
		p = _pool[0]
	p.stream = st
	p.volume_db = linear_to_db(maxf(0.0001, float(s.get("volume", 1))))
	var tom := float(s.get("tom", 0))
	p.pitch_scale = 1.0 + (randf() * 2 - 1) * tom if tom else 1.0
	p.play()
	if s.get("grupo") == "avisos":
		_aviso_livre = agora + st.get_length() + 0.06
	_anota(id, sid, "arquivo")

func _anota(id: String, sid: String, como: String) -> void:
	log.append({"id": id, "som": sid, "como": como})
	if log.size() > 300:
		log.pop_front()

func evento(t: String, d := {}) -> void:   # acontecimento do jogo → som (audio.json → eventos): "q:<t>:<acao/tipo/loja/alvo>" antes de "q:<t>"
	var E: Dictionary = cfg().get("eventos", {})
	for x in [d.get("acao"), d.get("tipo"), d.get("loja"), d.get("alvo")]:
		if x != null and E.has("%s:%s" % [t, x]):
			tocar(str(E["%s:%s" % [t, x]]))
			return
	if E.has(t):
		tocar(str(E[t]))

func voz(familia, morte := false) -> void:   # a voz do monstro pela família (sons feitos por programa)
	var id := "SFX_VOZ_%s%s" % [str(familia).to_upper(), "_MORTE" if morte else ""]
	if cfg().get("sons", {}).has(id):
		tocar(id)

func passo(terreno: String) -> void:
	var P: Dictionary = cfg().get("passos", {})
	var t := str(P.get(terreno, P.get("padrao", "grama")))
	var id := "SFX_PASSO_" + t.to_upper()
	tocar(id if cfg().get("sons", {}).has(id) else "footstep")

# ---------------------------------------------------------------- música por lugar
func musica_do_lugar(i: Dictionary) -> String:
	var L: Dictionary = cfg().get("lugares", {})
	var M: Dictionary = cfg().get("musica", {})
	if i.get("chefe"):
		return str(L.get("chefe", ""))
	match str(i.get("cena", "mundo")):
		"titulo": return str(L.get("titulo", ""))
		"interior": return str(L.get("interior", ""))
		"masmorra": return str(L.get("masmorras", {}).get(i.get("masmorra"), L.get("masmorra", L.get("interior", ""))))
	if i.get("cidade"):
		return str(L.get("cidades", {}).get(i.cidade, L.get("vila", "")))
	if i.get("fazenda"):
		return str(L.get("fazenda", ""))
	if i.get("mar"):
		return str(L.get("mar", ""))
	if float(i.get("escuro", 0)) >= float(M.get("noiteEscuro", 0.55)):
		return str(L.get("noite", ""))
	return str(L.get("regioes", {}).get(i.get("regiao"), L.get("biomas", {}).get(i.get("bioma"), L.get("padrao", ""))))

func lugar(i: Dictionary) -> void:
	if not ativo:
		return
	_lugar = i
	var j := i.duplicate()
	j.chefe = i.get("chefe", false) or _chefe
	var id := musica_do_lugar(j)
	if id == _mus_quer:
		return
	_mus_quer = id
	var espera: float = maxf(0.0, float(cfg().get("musica", {}).get("minTroca", 4)) - (Time.get_ticks_msec() - _ult_troca) / 1000.0) if _mus.playing else 0.0
	get_tree().create_timer(espera).timeout.connect(func(): if _mus_quer == id: _tocar_musica(id))

func chefe(ligado: bool) -> void:   # luta de chefe: a música do chefe passa na frente
	_chefe = ligado
	_mus_quer = ""
	lugar(_lugar)

func _tocar_musica(id: String) -> void:
	if id == _mus_id and _mus.playing:
		return
	var m = cfg().get("musicas", {}).get(id)
	var troca := float(cfg().get("musica", {}).get("troca", 2))
	if not m is Dictionary:
		_fade(_mus, -80, troca)
		_mus_id = ""
		return
	var st := _stream(str(m.arquivo))
	if st == null:
		return
	if st is AudioStreamMP3:
		st.loop = false
	var velha := _mus
	_mus = _mus_velha
	_mus_velha = velha
	if _mus.finished.is_connected(_mus_acabou) == false:
		_mus.finished.connect(_mus_acabou)
	_fade(_mus_velha, -80, troca)
	_mus.stream = st
	_mus.volume_db = -60
	_mus.play()
	_fade(_mus, linear_to_db(float(m.get("volume", 0.8))), troca)
	_mus_id = id
	_ult_troca = Time.get_ticks_msec()

func _fade(p: AudioStreamPlayer, db: float, s: float) -> void:
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, maxf(0.05, s))
	if db <= -60:
		tw.tween_callback(p.stop)

func _mus_acabou() -> void:   # pausa entre uma repetição e outra
	var id := _mus_id
	_mus_id = ""
	get_tree().create_timer(float(cfg().get("musica", {}).get("pausa", 6))).timeout.connect(func(): if _mus_quer == id: _tocar_musica(id))

func parar_musica() -> void:
	_mus_quer = ""
	_mus_id = ""
	if ativo:
		_fade(_mus, -80, 1.0)

# ---------------------------------------------------------------- clima (laço contínuo de chuva/vento + trovão de vez em quando)
func clima(tipo: String) -> void:
	if not ativo or tipo == _clima_tipo:
		return
	_clima_tipo = tipo
	var C: Dictionary = cfg().get("climaSom", {})
	var L = C.get("laco", {}).get(tipo)
	if not L is Dictionary:
		_fade(_clima, -80, 1.5)
		return
	var st := _stream(str(L.arquivo))
	if st == null:
		return
	if st is AudioStreamMP3:
		st.loop = true
	_clima.stream = st
	_clima.volume_db = -60
	_clima.play()
	_fade(_clima, linear_to_db(float(L.get("volume", 0.5))), 2.0)

func _process(d: float) -> void:
	if not ativo or _clima_tipo != "chuva":
		return
	_trovao_t += d
	var C: Dictionary = cfg().get("climaSom", {})
	if _trovao_t >= float(C.get("cadaMs", 2300)) / 1000.0:
		_trovao_t = 0.0
		if C.get("trovao") and randf() < float(C.get("chanceTrovao", 0.08)):
			tocar(str(C.trovao))
