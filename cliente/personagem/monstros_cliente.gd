extends Node
class_name MonstrosCliente
# OS MONSTROS NA TELA (como src/scenes/MonstrosServidor.js + MonsterSystem.spawn/drawBar do HTML). Quem faz nascer, anda, ataca e guarda a
# vida é o SERVIDOR (servidor/monstros.gd); aqui o jogo só desenha o que ele manda em "mobs:v" (novos, posição/vida/estado, os que
# saíram), deslizando até a posição dele, com o nome (monstro em vermelho, animal selvagem em amarelo, elite dourado com ♛) e a barra de
# vida embaixo do nome (game.json → selecao). O desenho vem do bestiário (mobSprite do HTML: família da região, variante pelo nível).

const T := 32
signal tocou(mob: Dictionary)        # tocou/clicou num monstro (o jogo seleciona e liga o auto-ataque — Etapa 5 parte 2)

var lugar: Node2D                    # o Y-sort do mundo
var mapa_atual := "mundo"
var mobs := {}                       # id do servidor → { no, boneco, nome, barra, t, elite, rid, hp, max, alvo, st, dir, dead, zh }
var mapa_regiao: Mapa                # para o bioma do lugar (desenho do animal selvagem)

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"mobs:v": ver(d)
		"mob:ataque":
			var m = mobs.get(str(d.get("id", "")))
			if m and not m.dead:
				m.boneco.tocar("attack", true)

# ---------------------------------------------------------------- o desenho do bestiário (mobSprite do HTML)
static func desenho(nome: String, nivel: int, rid) -> Dictionary:
	var G: Dictionary = Dados.obter("game")
	var MS: Dictionary = G.get("mobSystem", {})
	var lower := nome.to_lower()
	var A: Dictionary = Dados.obter("animals")
	for pool in [A.get("wild", {}), A.get("farm", {})]:   # animal de caça/criação tem arte própria
		for cid in pool:
			var w: Dictionary = pool[cid]
			var sp: String = str(w.get("sprite", cid))
			if str(w.get("name", "")).to_lower() == lower and Boneco.existe(sp):
				return {"id": sp, "scale": float(w.get("scale", 1))}
	var sea = MS.get("seaAliases", {}).get(nome)
	if sea is Array:
		return {"id": "MOB_%s_0%d_v01" % [sea[0], int(sea[1])], "scale": 1.0}
	var fam_nome = null
	for f in MS.get("families", {}):
		var fd: Dictionary = MS.families[f]
		if fd.get("variants", []).any(func(x): return str(x).to_lower() == lower) or str(fd.get("elite", "")).to_lower() == lower:
			fam_nome = f
			break
	if fam_nome == null:
		fam_nome = MS.get("regionFamily", {}).get(rid, MS.get("default", "RATO")) if rid else MS.get("default", "RATO")
	var fdef: Dictionary = MS.get("families", {}).get(fam_nome, {})
	var art: String = str(fdef.get("art", fam_nome))
	var reg := Combate.reg(Dados.tabelas, rid) if rid else {}
	var v := 0
	if lower == str(fdef.get("elite", "")).to_lower():
		v = int(fdef.get("eliteVariant", 3))
	elif fdef.has("variants"):
		var i: int = fdef.variants.map(func(x): return str(x).to_lower()).find(lower)
		v = i + 1 if i >= 0 else 0
	if v == 0:
		if not reg.is_empty():
			var span := maxf(1, float(reg.levelMax) - float(reg.levelMin))
			v = 3 if nivel >= float(reg.levelMin) + span * 2 / 3 else (2 if nivel >= float(reg.levelMin) + span / 3 else 1)
		else:
			v = 3 if nivel > 40 else (2 if nivel > 20 else 1)
	var id := "MOB_%s_0%d_v01" % [art, v]
	if not Boneco.existe(id):
		id = "MOB_%s_01_v01" % art
	if not Boneco.existe(id):
		id = "MOB_RATO_01_v01"
	return {"id": id, "scale": 1.0}

# o tipo que o servidor mandou → o modelo do monstro (o mesmo do bestiário)
func tipo(d: Dictionary, x: float, y: float) -> Dictionary:
	var D: Dictionary = Dados.tabelas
	if d.get("ch"):   # o chefe da masmorra (bosses.json)
		var tc := Combate.tipo(D, d)
		return {} if tc.is_empty() else {"t": tc.t, "elite": true, "cid": tc.t.get("sprite") if Boneco.existe(str(tc.t.get("sprite", ""))) else null, "rid": null, "chefe": true}
	if d.get("f"):
		var w = D.get("animals", {}).get("wild", {}).get(d.f)
		var reg := Combate.reg(D, d.get("r"))
		if not w is Dictionary or reg.is_empty():
			return {}
		var t := Combate.fauna(D, w, reg.levelMin)
		var pack = null
		if mapa_regiao:
			var p = mapa_regiao.pedaco(floori(x / T / mapa_regiao.CH), floori(y / T / mapa_regiao.CH))
			if p != null:
				var tx := clampi(floori(x / T) - int(p.x0), 0, mapa_regiao.CH - 1)
				var ty := clampi(floori(y / T) - int(p.y0), 0, mapa_regiao.CH - 1)
				pack = p.packs[ty * mapa_regiao.CH + tx]
		var vis := Combate.fauna_visual(w, reg.id, pack)
		if vis.nome:
			t.name = vis.nome
		return {"t": t, "elite": false, "cid": vis.sprite if vis.sprite else d.f, "rid": reg.id}
	var reg := Combate.reg(D, d.get("r"))
	for m in reg.get("monsters", []):
		if m.name == d.get("n"):
			return {"t": m, "elite": Combate._b(d.get("el")), "cid": null, "rid": reg.id}
	return {}

# ---------------------------------------------------------------- mensagens do servidor
func ver(m: Dictionary) -> void:
	if str(m.get("mapa", "mundo")) != mapa_atual:
		return   # chegou atrasado de outro mapa
	for n in m.get("n", []):
		if mobs.has(n.id):
			continue
		var tp := tipo(n.d, float(n.x), float(n.y))
		if tp.is_empty():
			continue
		criar(str(n.id), tp, Vector2(float(n.x), float(n.y)), float(n.hp), float(n.max), str(n.st), str(n.get("dir", "down")))
	for e in m.get("l", []):
		var mob = mobs.get(str(e[0]))
		if mob == null:
			continue
		mob.alvo = Vector2(float(e[1]), float(e[2]))
		mob.hp = float(e[3])
		mob.st = str(e[4])
		mob.dir = str(e[5])
		if mob.st == "x":
			morrer(mob)
		elif mob.dead:
			reviver(mob)
		if e[6] and not mob.boneco.anim.begins_with("attack:"):
			mob.boneco.tocar("attack", true)
		_barra(mob)
	for id in m.get("s", []):
		var mob = mobs.get(str(id))
		if mob:
			remover(mob, 1.2 if mob.dead else 0.0)

func criar(id: String, tp: Dictionary, p: Vector2, hp: float, mx: float, st: String, dir: String) -> Dictionary:
	var t: Dictionary = Combate.efetivo(Dados.tabelas, tp.t)
	var look := {}
	if tp.get("cid"):
		look = {"id": tp.cid, "scale": float(t.get("scale", 1))}
	elif t.get("sprite") and Boneco.existe(str(t.sprite)):
		look = {"id": t.sprite, "scale": float(t.get("scale", 1))}
	else:
		look = desenho(str(t.name), int(t.get("level", 1)), tp.rid)
	var ET := float(Dados.obter("game").get("elite", {}).get("tamanho", 2)) if tp.elite else 1.0
	var no := Node2D.new()
	no.name = "Mob_" + id
	var b := Boneco.new()
	b.dir = dir
	b.montar(str(look.id), ET * float(look.scale), 2.0)
	if tp.elite:
		b.sprite.modulate = Color8(0xff, 0xd2, 0x7a)
	no.add_child(b)
	var zh := roundf(10 * sqrt(ET))   # altura da caixinha do pé (o meio dela é a posição do servidor)
	var S: Dictionary = Dados.obter("game").get("selecao", {})
	var cor := Color8(0xff, 0xd2, 0x4a) if tp.elite else Color.html(str(S.get("corNomeFauna", "#f2d230") if t.get("fauna") else S.get("corNomeMonstro", "#fff4c9")))
	var nome := Nome.criar(("♛ %s ♛\nLv%d" % [t.name, int(t.level)]) if tp.elite else ("%s Lv%d" % [t.name, int(t.level)]), 15 if tp.elite else 11, cor, 4.0 if tp.elite else 3.0)
	nome.z_index = 10
	no.add_child(nome)
	var barra := Node2D.new()
	barra.z_index = 10
	no.add_child(barra)
	var mob := {"id": id, "no": no, "boneco": b, "nome": nome, "barra": barra, "t": t, "elite": tp.elite, "rid": tp.rid, "hp": hp, "max": maxf(1, mx),
		"alvo": p, "st": st, "dir": dir, "dead": false, "zh": zh, "fauna": Combate._b(t.get("fauna"))}
	barra.draw.connect(func(): _desenhar_barra(mob))
	no.position = p + Vector2(0, zh / 2)
	if lugar:
		lugar.add_child(no)
	mobs[id] = mob
	_barra(mob)
	if st == "x":
		morrer(mob)
	return mob

func _barra(mob: Dictionary) -> void:
	var S: Dictionary = Dados.obter("game").get("selecao", {})
	var mostra: bool = not mob.dead and (S.get("vidaSempre", true) != false or mob.hp < mob.max or mob.st != "i" or mob.elite)
	var embaixo: bool = S.get("vidaEmbaixoDoNome", true) != false
	var topo: float = -(mob.zh / 2) - mob.boneco.altura   # a.y − a.height do HTML, contado a partir do pé
	mob.nome.position = Vector2(0, topo - (14 if embaixo and mostra else 8))
	mob.nome.visible = not mob.dead
	mob.barra.visible = mostra
	mob.barra.position = Vector2(0, topo - 10 if embaixo else topo - (44 if mob.elite else 24))
	mob.barra.queue_redraw()

func _desenhar_barra(mob: Dictionary) -> void:
	var w := 34.0
	var x := -w / 2
	var f: bool = mob.fauna
	mob.barra.draw_rect(Rect2(x - 1, -1, w + 2, 6), Color8(0x2a, 0x16, 0x0b))
	mob.barra.draw_rect(Rect2(x, 0, w, 4), Color8(0x5e, 0x4a, 0x0c) if f else Color8(0x6b, 0x1d, 0x12))
	mob.barra.draw_rect(Rect2(x, 0, maxf(0, w * mob.hp / mob.max), 4), Color8(0xf2, 0xd2, 0x30) if f else (Color8(0xff, 0xb4, 0x2a) if mob.elite else Color8(0xd7, 0x44, 0x27)))

func morrer(mob: Dictionary) -> void:
	if mob.dead:
		return
	mob.dead = true
	mob.hp = 0
	mob.boneco.tocar("death", true)
	_barra(mob)

func reviver(mob: Dictionary) -> void:
	mob.dead = false
	mob.boneco.tocar("idle", true)
	_barra(mob)

func remover(mob: Dictionary, s := 0.0) -> void:
	mobs.erase(mob.id)
	if s > 0:
		get_tree().create_timer(s).timeout.connect(func(): if is_instance_valid(mob.no): mob.no.queue_free())
	else:
		mob.no.queue_free()

func limpar() -> void:
	for mob in mobs.values().duplicate():
		remover(mob)

# troca de mapa (prédio/masmorra): some tudo; o servidor manda o do mapa novo
func trocar_mapa(novo: String, novo_lugar: Node2D) -> void:
	limpar()
	mapa_atual = novo
	lugar = novo_lugar
	Rede.mandar_rapido("mob:eu", {"reset": 1})

func _process(d: float) -> void:
	var k := 1.0 - exp(-d * 1000.0 / 110.0)
	for mob in mobs.values():
		if mob.dead:
			continue
		var pe: Vector2 = mob.alvo + Vector2(0, mob.zh / 2)
		var dv: Vector2 = pe - mob.no.position
		var dist := dv.length()
		if dist > 6 * T:
			mob.no.position = pe
		elif dist > 0.5:
			mob.no.position += dv * k
		var vel := dist * k / maxf(0.001, d)
		var b: Boneco = mob.boneco
		if vel > 8:
			b.virar(dv.x, dv.y)
			if not b.ocupado():
				b.tocar("run" if vel > 70 else "walk")
		elif not b.ocupado():
			b.dir = mob.dir
			b.tocar("idle")

# COUREIRO (msCorpoPerto do HTML): com a faca de esfolar equipada, o animal selvagem morto mais perto (até coureiro.alcanceTiles) que ainda
# tem couro. Só animal selvagem: corpo de monstro não pega o toque nem a dica (dono 30/10, 8.423).
func corpo_perto(p: Vector2, faca) -> Variant:
	if not faca:
		return null
	var bd := float(Dados.obter("game").get("coureiro", {}).get("alcanceTiles", 2.5)) * T
	var melhor = null
	for mob in mobs.values():
		if not mob.dead or not mob.fauna or mob.get("esfolado"):
			continue
		var d: float = mob.no.position.distance_to(p)
		if d <= bd:
			bd = d
			melhor = mob
	return melhor

func esfolar(mob: Dictionary) -> String:   # o servidor confere e dá o couro; "" ou a mensagem
	if mob.get("_esfolando"):
		return ""
	mob._esfolando = true
	var x := await Rede.pedir("coureiro:esfolar", {"id": mob.id})
	mob._esfolando = false
	if x.has("erro"):
		if "já foi esfolado" in str(x.erro):
			mob.esfolado = true
		return str(x.erro)
	mob.esfolado = true
	mob.boneco.modulate = Color8(0x8a, 0x6a, 0x5a)
	var t := "+%d %s" % [int(x.qtd), x.nome]
	if x.get("esterco") is Dictionary:
		t += " · +%d %s" % [int(x.esterco.qtd), x.esterco.nome]
	return t

# o monstro vivo embaixo de um ponto do mundo (toque/clique)
func no_ponto(w: Vector2) -> Variant:
	var melhor = null
	var md := 1e9
	for mob in mobs.values():
		if mob.dead:
			continue
		var b: Boneco = mob.boneco
		var larg := maxf(28.0, b.altura * 0.8)
		var r := Rect2(mob.no.position + Vector2(-larg / 2, -b.altura - 4), Vector2(larg, b.altura + 8))
		if r.has_point(w):
			var dd: float = w.distance_to(mob.no.position)
			if dd < md:
				md = dd
				melhor = mob
	return melhor
