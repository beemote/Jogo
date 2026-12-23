extends Node
class_name Outros
# OUTROS JOGADORES (como src/scenes/Outros.js do HTML): desenha quem o servidor manda, com o mesmo boneco do jogo.
#   "jog+" { id, nome, classe, nivel, skin, faccao, cor } → aparece (o desenho vem do servidor: skin; sem ele, o da classe)
#   "vis"  { j: [[id, x, y, dir, anim, barco], …] }        → posição de quem está perto (posHz vezes por segundo); barco = { t, d, s }
#                                                            (navegando: aparece o barco dele no lugar do boneco — cliente/personagem/barco.gd)
#   "jog-" { id }                                          → saiu da visão
#   "chat" { de, nome, texto }                              → balão em cima de quem falou (chat local)
# Andam suave até a última posição recebida (~100 ms, como o HTML); pulo longe (teleporte) vai direto. Em cima: o símbolo do lado e o
# NOME (azul-claro; do outro lado = vermelho, game.json → faccoes.corInimigo — as facções vivem em guerra). Vida/mana em cima (Etapa 5).

const COR_NOME := Color8(0xbf, 0xe3, 0xff)
const BORDA_NOME := Color8(0x0b, 0x1a, 0x2c)

var lugar: Node2D            # onde ficam (o Y-sort do mundo ou da sala)
var minha_faccao = null
var jogadores := {}          # id → { no, boneco, nome, alvo: Vector2, dir, anim, info, balao }
static var _simbolos := {}

func _ready() -> void:
	Rede.mensagem.connect(_mensagem)

func _mensagem(t: String, d: Dictionary) -> void:
	match t:
		"jog+": entrou(d)
		"jog-": saiu(str(d.get("id", "")))
		"vis":
			for e in d.get("j", []):
				mexeu(str(e[0]), Vector2(float(e[1]), float(e[2])), str(e[3]), str(e[4]), e[5] if e.size() > 5 else null, e[6] if e.size() > 6 else null, e[7] if e.size() > 7 else null, e[8] if e.size() > 8 else null)
		"chat":
			var o = jogadores.get(str(d.get("de", "")))
			if o and str(d.get("canal", "local")) == "local":   # balão só no chat local
				o.balao.falar(str(d.get("texto", "")))

# o outro jogador embaixo de um ponto do mundo (toque/clique): o id ou ""
func no_ponto(w: Vector2) -> String:
	var melhor := ""
	var md := 1e9
	for id in jogadores:
		var o = jogadores[id]
		if not is_instance_valid(o.no) or not o.no.visible:
			continue
		var b: Boneco = o.boneco
		var r := Rect2(o.no.position + Vector2(-16, -b.altura - 4), Vector2(32, b.altura + 8))
		if r.has_point(w) and w.distance_to(o.no.position) < md:
			md = w.distance_to(o.no.position)
			melhor = str(id)
	return melhor

func inimigo(info: Dictionary) -> bool:
	var F: Dictionary = Dados.obter("game").get("faccoes", {})
	return F.get("ativo", false) and F.get("guerra", false) and minha_faccao != null and info.get("faccao") != null and info.faccao != minha_faccao

func _desenho(info: Dictionary) -> String:
	var s := str(info.get("skin", ""))
	return s if Boneco.existe(s) else Boneco.do_heroi(str(info.get("classe", "")))

func entrou(info: Dictionary) -> void:
	var id := str(info.get("id", ""))
	var o = jogadores.get(id)
	if o and o.cid != _desenho(info):
		saiu(id)
		o = null
	if o == null:
		var no := Node2D.new()
		no.name = "Jogador_" + id
		no.visible = false   # aparece quando chega a primeira posição
		var b := Boneco.new()
		b.montar(_desenho(info), 1.0, 2.0)
		no.add_child(b)
		var n := Nome.new()
		n.cor_borda = BORDA_NOME
		n.z_index = 10
		n.position = Vector2(0, -(b.altura + Heroi.CAIXA.y / 2 + 12))
		no.add_child(n)
		var bl := Balao.new()
		bl.visible = false
		bl.z_index = 11
		no.add_child(bl)
		var sim := Sprite2D.new()
		sim.z_index = 10
		sim.scale = Vector2(0.4, 0.4)
		sim.centered = false
		no.add_child(sim)
		if lugar:
			lugar.add_child(no)
		var gn := Nome.new()   # o nome da guilda em cima do nome (cor pelo nível da guilda — vem do servidor)
		gn.cor_borda = BORDA_NOME
		gn.z_index = 10
		gn.name = "Guilda"
		no.add_child(gn)
		var tt := Nome.new()   # o título em cima de tudo (dourado — conquista ou marco do bestiário)
		tt.cor_borda = Color("#2a1a05")
		tt.z_index = 10
		tt.name = "Titulo"
		no.add_child(tt)
		o = {"no": no, "boneco": b, "nome": n, "guilda": gn, "titulo": tt, "balao": bl, "simbolo": sim, "cid": b.cid, "alvo": null, "dir": "down", "anim": "idle", "barco": null, "bd": null, "bordo": "", "veic": "", "montaria": null}
		jogadores[id] = o
	o.info = info
	o.nome.texto(str(info.get("nome", "?")), 11, Color.html(str(Dados.obter("game").get("faccoes", {}).get("corInimigo", "#ff3b3b"))) if inimigo(info) or info.get("cor") == "pk" else (Color.html("#ff7ad9") if info.get("cor") == "flag" else COR_NOME), 3.0, false)
	var tex := _simbolo(info.get("faccao"))
	o.simbolo.texture = tex
	if tex:   # o símbolo do lado antes do nome (origem 1, 1 como no HTML)
		o.simbolo.position = o.nome.position + Vector2(-o.nome.tamanho.x / 2 - 1 - tex.get_width() * 0.4, -tex.get_height() * 0.4)
	var gnome := str(info.get("guildaNome", "")) if info.get("guildaNome") else ""
	o.guilda.visible = gnome != ""
	var topo: Vector2 = o.nome.position
	if gnome != "":
		o.guilda.texto("<%s>" % gnome, 9, Color.html(str(info.get("guildaCor", "#b9c2cc"))) if info.get("guildaCor") else Color.html("#b9c2cc"), 3.0, false)
		o.guilda.position = o.nome.position - Vector2(0, o.nome.tamanho.y + 1)
		topo = o.guilda.position
	var tit := str(info.get("titulo", "")) if info.get("titulo") else ""
	o.titulo.visible = tit != ""
	if tit != "":
		o.titulo.texto(tit, 10, Color("#ffd27a"), 3.0, false)
		o.titulo.position = topo - Vector2(0, o.nome.tamanho.y)
		topo = o.titulo.position
	o.balao.position = topo - Vector2(0, o.nome.tamanho.y + 2)

static func _simbolo(f) -> Texture2D:
	var F: Dictionary = Dados.obter("game").get("faccoes", {})
	var d = F.get("lista", {}).get(str(f)) if F.get("ativo", false) and f != null else null
	if d == null or not d.get("simbolo"):
		return null
	var k := str(d.simbolo)
	if not _simbolos.has(k):
		_simbolos[k] = load("res://" + k) if ResourceLoader.exists("res://" + k) else null
	return _simbolos[k]

func saiu(id: String) -> void:
	var o = jogadores.get(id)
	if o:
		o.no.queue_free()
		jogadores.erase(id)

func mexeu(id: String, p: Vector2, dir: String, anim: String, barco = null, bordo = null, veic = null, carona = null) -> void:
	var o = jogadores.get(id)
	if o == null:
		return
	_barco(o, barco if barco is Dictionary else null)
	var pe := p + Vector2(0, Heroi.CAIXA.y / 2)   # o servidor manda o meio da caixinha; o nó fica no pé
	if o.alvo == null or not o.no.visible or o.no.position.distance_to(pe) > 400:
		o.no.position = pe   # primeira posição ou pulo longe (teleporte): sem deslizar
	o.alvo = pe
	o.dir = dir
	o.anim = anim
	o.bordo = str(bordo) if bordo is String else ""
	if carona is String:
		o.bordo = carona   # passageiro: só o veículo de quem dirige aparece
	o.no.visible = o.bordo == ""   # tripulante no navio de outro: só o navio aparece
	_veiculo(o, str(veic) if veic is String else "")

func _process(d: float) -> void:
	var k := minf(1.0, d / 0.1)
	for o in jogadores.values():
		if o.alvo == null:
			continue
		o.no.position += (o.alvo - o.no.position) * k
		o.boneco.dir = o.dir
		o.boneco.tocar(o.anim)
		if o.montaria:
			if o.montaria.c.has("dirs") and o.alvo != null and (o.alvo - o.no.position).length() > 1:
				o.montaria.dir = Barco.dir_de(o.alvo - o.no.position)
			elif not o.montaria.c.has("dirs"):
				o.montaria.dir = o.dir
			o.montaria.tocar("walk" if o.anim == "walk" or o.anim == "run" or (o.alvo != null and (o.alvo - o.no.position).length() > 1) else "idle")
			o.boneco.tocar("idle")
			VeiculosCliente.sentar(o.boneco, o.montaria, o.dir)
		if o.barco and o.bd is Dictionary:
			o.barco.dir = str(o.bd.get("d", "S"))
			o.barco.tocar("navegando" if o.bd.get("s") == "n" else "parado")

# dirigindo um veículo de terra: o veículo debaixo dele e ele sentado em cima
func _veiculo(o: Dictionary, vid: String) -> void:
	if vid == o.veic:
		return
	o.veic = vid
	if o.montaria:
		o.no.remove_child(o.montaria)
		o.montaria.queue_free()
		o.montaria = null
		VeiculosCliente.desmontar(o.boneco)
	var v := VeiculosCliente.def(vid)
	if v.size() and Boneco.existe(str(v.get("sprite", ""))):
		o.montaria = Boneco.new()
		o.montaria.name = "Montaria"
		o.montaria.montar(str(v.sprite), 1.0, 2.0)
		o.no.add_child(o.montaria)
		o.no.move_child(o.montaria, 0)

# navegando: o barco dele no lugar do boneco (o personagem não aparece em nenhum barco); o nome sobe para cima do casco
func _barco(o: Dictionary, b) -> void:
	o.bd = b
	var t := str(b.get("t", "")) if b else ""
	if t == "" and o.barco:
		o.no.remove_child(o.barco)
		o.barco.queue_free()
		o.barco = null
	elif t != "" and (o.barco == null or o.barco.tipo != t):
		if o.barco:
			o.no.remove_child(o.barco)
			o.barco.queue_free()
		o.barco = Barco.new()
		o.barco.name = "Barco"
		o.barco.montar(t)
		o.barco.position = Vector2(0, -Heroi.CAIXA.y / 2)
		o.no.add_child(o.barco)
		o.no.move_child(o.barco, 0)
	o.boneco.visible = o.barco == null
	var sobe := 0.0
	if o.barco:
		var E: Dictionary = o.barco.E
		sobe = maxf(0.0, float(E.get("fh", E.get("quadro", 96))) * float(E.get("origem", [0.5, 0.5])[1]) * Barco.escala(E) * 0.55 - o.boneco.altura)
	for k in ["nome", "guilda", "titulo", "balao", "simbolo"]:
		var nd: Node2D = o[k]
		if not nd.has_meta("y0"):
			nd.set_meta("y0", nd.position.y)
		nd.position.y = float(nd.get_meta("y0")) - sobe

# troca o lugar (entrou/saiu de um prédio): quem estava some — o servidor manda de novo quem está no mesmo mapa
func trocar_lugar(novo: Node2D) -> void:
	for id in jogadores.keys():
		saiu(id)
	lugar = novo

func limpar() -> void:
	for id in jogadores.keys():
		saiu(id)

# círculos para a colisão macia: [posição (meio da caixinha), raio]
func circulos() -> Array:
	var r := float(Dados.obter("game").get("colisao", {}).get("raioPersonagem", 10))
	var out := []
	for id in jogadores:
		var o = jogadores[id]
		if o.no.visible:
			out.append([o.no.position - Vector2(0, Heroi.CAIXA.y / 2), r, id])
	return out
