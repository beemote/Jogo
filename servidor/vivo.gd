extends RefCounted
class_name Vivo
# O PERSONAGEM VIVE NO SERVIDOR (como server/src/vivo.js do HTML, dono 11/10: "não existe save num MMORPG"). No Godot é ainda mais
# simples: o aparelho NUNCA manda o personagem — ele vive na memória do servidor (cx.ch) desde que entra, cada sistema muda ele aqui
# (combate, itens, missões: Etapas 5–7) e ele vai para o banco (personagens.dados = { character, position }):
#   • ao entrar (personagem novo nasce aqui: nome, classe, nível 1, na vila inicial do lado dele — game.json → faccoes.lista.<f>.nascer);
#   • a cada salvarSegundos enquanto joga (só se mudou) e ao sair/cair.
# A posição salva é a do mundo aberto (dentro de um prédio vale a porta por onde entrou — como o HTML).
# O kit inicial (armas, armadura, ouro: items.json → armasIniciais/equipIniciais/startBronze) entra com o inventário (Etapa 6).

var pers: Personagens
var salvar_s := 30.0

func _init(p: Personagens, cfg: Dictionary) -> void:
	pers = p
	salvar_s = float(cfg.get("salvarSegundos", 30))

# onde nasce um personagem do lado f (a vila inicial do lado; sem lado: world.json → net.start)
static func nascer(faccao) -> Vector2:
	var net: Dictionary = Dados.obter("world").get("net", {})
	var F: Dictionary = Dados.obter("game").get("faccoes", {})
	var t = null
	if F.get("ativo", false) and faccao is String:
		t = net.get("towns", {}).get(str(F.get("lista", {}).get(faccao, {}).get("nascer", "")))
	if t == null:
		t = net.get("start", [0, 0])
	return Vector2(float(t[0]) * 32, float(t[1]) * 32)

# o personagem do banco vai para a memória; devolve o estado que o jogo precisa para começar
func carregar(cx: Dictionary, resumo: Dictionary, dados) -> Dictionary:
	var d: Dictionary = dados if dados is Dictionary else {}
	var ch = d.get("character")
	if not ch is Dictionary:   # personagem novo: nasce no servidor
		ch = {"name": resumo.nome, "classId": resumo.classe, "specId": null, "level": 1, "xp": 0, "faccao": resumo.get("faccao")}
	cx.ch = ch
	CombateServidor.garantir_mochila(ch)   # mochila com os espaços do jogo (game.json → inventory.slots) e o ouro
	ItensServidor.kit_inicial(ch)          # as armas e a armadura da classe e o ouro inicial (uma vez)
	var pos = d.get("position")
	var p := nascer(resumo.get("faccao"))
	if pos is Dictionary and (pos.get("x") is float or pos.get("x") is int) and (pos.get("y") is float or pos.get("y") is int):
		p = Vector2(float(pos.x), float(pos.y))
	cx.posicaoSalva = {"world": true, "x": roundi(p.x), "y": roundi(p.y), "facing": str(pos.get("facing", "down")) if pos is Dictionary else "down"}
	cx.salvoT = Time.get_ticks_msec()
	cx.sujo = not d.has("character")
	return {"x": p.x, "y": p.y, "dir": cx.posicaoSalva.facing, "nivel": int(ch.get("level", 1)), "classe": ch.classId, "spec": ch.get("specId"),
		"xp": int(ch.get("xp", 0)), "xpProx": Combate.xp_nivel(Dados.tabelas, int(ch.get("level", 1))), "bronze": int(ch.currency.get("bronze", 0)),
		"barra": Hab.barra(Dados.tabelas, ch), "barSet": int(ch.get("barSet", 0)), "talents": ch.get("talents", {})}

# a posição que vale para salvar (fora de casa: onde está; dentro: a porta)
func _posicao(cx: Dictionary) -> Dictionary:
	var p = cx.get("pos")
	if p == null:
		return cx.posicaoSalva
	var w: Dictionary = p if p.mapa == "mundo" else cx.get("ultMundo", cx.posicaoSalva)
	return {"world": true, "x": roundi(float(w.x)), "y": roundi(float(w.y)), "facing": str(p.get("dir", "down"))}

func gravar(cx: Dictionary) -> bool:
	if cx.get("ch") == null or cx.get("pers") == null:
		return false
	cx.posicaoSalva = _posicao(cx)
	cx.salvoT = Time.get_ticks_msec()
	cx.sujo = false
	return pers.gravar(int(cx.pers.id), {"character": cx.ch, "position": cx.posicaoSalva}, int(cx.ch.get("level", 1)))

# chamado de tempos em tempos: grava quem mudou (posição andou ou algo do personagem mudou)
func talvez_gravar(cx: Dictionary) -> void:
	if cx.get("ch") == null or Time.get_ticks_msec() - int(cx.get("salvoT", 0)) < salvar_s * 1000:
		return
	var p := _posicao(cx)
	if cx.get("sujo", false) or p.x != cx.posicaoSalva.x or p.y != cx.posicaoSalva.y:
		gravar(cx)
