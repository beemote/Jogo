class_name Outro extends Ator
## Outra pessoa no mesmo mapa. Só repete na tela o que ela faz no aparelho dela.
var pid = 0
var ficha = {}
var t = 1
var alvo_p = Vector3.ZERO
var alvo_g = 0.0
var sinais = 0
var ritmo = 0.0
var perigo = 0
var esq: Skeleton3D
var mao = {}
var montaria: Node3D
var gesto = ""
var alvo = null
var passo_t = 0.0
var morreu_t = 0.0

func montar(id: int, f: Dictionary, e: PackedFloat32Array) -> void:
	pid = id; lado = 0; corpo = Pecas.cena("gente").instantiate(); add_child(corpo); esq = corpo.find_children("*", "Skeleton3D", true, false)[0]; anim = Pecas.anima(corpo); energia = 1e9; veste(f); estado_novo(e); position = alvo_p; rotation.y = alvo_g; anim.play(gesto_de("parado")); anim.seek(randf() * 2, true)
func veste(f: Dictionary) -> void:
	var trocou = f.get("equip", {}) != ficha.get("equip", {}) or f.get("visual", {}) != ficha.get("visual", {}); ficha = f; nome = f.nome; if not trocou: return
	var eq: Dictionary = f.equip; mats = Jogador.pinta(corpo, f.visual, eq); _est_cor = Color(0, 0, 0, 0); t = int(eq.arma.t) if eq.has("arma") else 1; segura(gesto_tool)
var gesto_tool = ""
func segura(ferramenta: String) -> void:
	for k in mao: mao[k].queue_free()
	mao = {}; gesto_tool = ferramenta; pega = "" if ferramenta != "" else Jogador.pegada(ficha.get("equip", {}))
	if ferramenta != "": mao["R"] = Jogador.anexa(esq, "arma.R"); mao.R.add_child(Pecas.inst("arma_" + ferramenta, Dados.TINTA[t])); return
	Jogador.arma(esq, ficha.equip, mao); if is_instance_valid(montaria): for k in mao: mao[k].visible = false
func estado_novo(e: PackedFloat32Array) -> void:
	if e.size() < Rede.EST: return
	alvo_p = Vector3(e[0], e[1], e[2]); alvo_g = e[3]; vida = e[4]; vida_max = maxf(e[5], 1); sinais = int(e[7]); ritmo = e[8]; perigo = int(e[9]); atk = e[10]; defesa = e[11]
	if (sinais & 1 != 0) != morto:
		if morto: morto = false; tr_anim = 0; anim.play(gesto_de("parado")); position = alvo_p
		else: super.morrer(null); Som.toca("morte", 0.7, position)
	if (sinais & 2 != 0) != is_instance_valid(montaria): _monta(sinais & 2 != 0)
	for q in [[32, "preso"], [64, "queima"], [128, "veneno"], [256, "lento"], [512, "atordoado"], [4, "oculto"]]: if sinais & q[0]: estados[q[1]] = [0.5, 0.0, null]
	visible = not (sinais & 4 and P.on and P.on.hostil(self))
	if Vector2(alvo_p.x - position.x, alvo_p.z - position.z).length() > 14: position = alvo_p; if P.efe and is_inside_tree(): P.efe.chegada(position, "luz")
func _monta(sim: bool) -> void:
	if is_instance_valid(montaria): montaria.queue_free()
	montaria = null; corpo.position = Vector3.ZERO; var id: String = ficha.equip.montaria.id if ficha.equip.has("montaria") else ""
	if sim and id != "":
		var M: Array = Dados.MONTARIAS[id]; montaria = Pecas.cena(M[5]).instantiate(); add_child(montaria); var ms: Array = Pecas.veste(montaria); if M[6] != null: for x in ms: x.set_shader_parameter("pele", Vector3(M[6].r, M[6].g, M[6].b))
		montaria.set_meta("anim", Pecas.anima(montaria)); corpo.position = Vector3(0, Itens.ASSENTO.get(M[5], [0.36, -0.02])[0], Itens.ASSENTO.get(M[5], [0.36, -0.02])[1])
	for k in mao: mao[k].visible = montaria == null
func ferir(_v: float, _de: Ator, _o := {}) -> float: return 0.0     ## quem sabe da vida é o aparelho dela
func curar(v: float, mostra := true) -> void: if mostra and v >= 1 and not morto: P.hud.numero(position + Vector3(0, alt_corpo, 0), "+%d" % v, Color("7dff7a"), 0.8)
func faz(m: Array) -> void:   ## gesto que chegou pela rede
	match m[0]:
		"h": recarga.clear(); prep = {}; estados.erase("silencio"); estados.erase("atordoado"); pulo = {}; gesto = ""; energia = 1e9; if Dados.HAB.has(m[1]): lancar(m[1], m[2])
		"b": _golpe(m[1], P.on.acha(m[2]))
		"g": gesto = m[1]; if gesto_tool != m[2]: segura(m[2])
		"p": P.efe.cura(position) if m[1] == "vida" else P.efe.aura(self, m[1])
func _golpe(an: String, a) -> void:
	var l: Dictionary = Dados.ARMAS[Dados.linha(ficha.equip.arma.id)] if ficha.equip.has("arma") else {"alc": 1.6, "anim": ["golpe1"], "vel": 0.9}
	if a: olha(a.position); alvo_g = rotation.y
	toca(an, 1.0 if l.vel > 0.9 else 1.35, 0.5, 0.05); await get_tree().create_timer(0.2 if not l.has("tiro") else 0.3).timeout
	if morto: return
	if l.has("tiro"): var h = {"n": "", "el": "vento" if l.tiro == "flecha" else l.tiro, "t": "tiro", "dano": 1.0, "alc": 13, "vel": 24, "fx": "flecha" if l.tiro == "flecha" else ""}; h.merge({"guia": true, "alvo": a} if a and is_instance_valid(a) else {}); P.atira(self, rotation.y, h); Som.toca("flecha" if l.tiro == "flecha" else "golpe_2", 0.55, position)
	else: Som.toca("golpe_%d" % (randi() % 3), 0.55, position); Desenho.basico(P, position, rotation.y, l.alc, 1.0 if an == "golpe1" else -1.0)
func _process(d: float) -> void:
	if P == null or P.on == null: return
	base(d); if morto: return
	if pulo.is_empty():
		var v = Vector3(alvo_p.x - position.x, 0, alvo_p.z - position.z); var k = 1.0 - exp(-11.0 * d); position.x += v.x * k; position.z += v.z * k; position.y = lerpf(position.y, P.mundo.chao(position.x, position.z), 1.0 - exp(-18 * d)); if prep.is_empty() and tr_anim <= 0: rotation.y = lerp_angle(rotation.y, alvo_g, 1.0 - exp(-14 * d))
	if not tufao.is_empty() or not prep.is_empty() or not pulo.is_empty(): return
	var andou: bool = sinais & 16 != 0
	if is_instance_valid(montaria):
		toca("montado"); var a: AnimationPlayer = montaria.get_meta("anim"); var n = "correr" if andou else "parado"
		if a.current_animation != n: a.play(n, 0.2)
		a.speed_scale = ritmo / 8.0 if andou else 1.0; return
	if andou and gesto != "": gesto = ""
	if gesto != "": toca(gesto, 0.9); return
	var vr := Vector2(alvo_p.x - position.x, alvo_p.z - position.z).length() * 11.0; vel_v = vel_v.lerp(Vector3(sin(rotation.y), 0, cos(rotation.y)) * minf(vr, ritmo), 1.0 - exp(-8.0 * d)); toca("correr" if andou else "parado", clampf(ritmo / Jogador.PASSADA, 0.75, 1.9) if andou else 1.0, 0.0, 0.16)
	if andou: passo_t -= d * ritmo / 5.0; if passo_t <= 0: passo_t = 0.31; Som.toca("passo_%d" % (randi() % 3), 0.3, position)
