extends Node
# FOTO DA ETAPA 5 (precisa de tela; na nuvem: xvfb): monstros no campo ao lado da vila inicial — comum (nome vermelho), elite (dourado,
# o dobro do tamanho, ♛) e animal selvagem (nome e vida amarelos) — com a barra de vida embaixo do nome, como no HTML.
# Rodar: testes/rodar.sh etapa5_foto

var ok := 0
var falhas := 0

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(600))

func _ready() -> void:
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await get_tree().process_frame
	var jogo := Jogo.new()
	add_child(jogo)
	var c := Vector2(34330, 100870)
	jogo.iniciar({"cid": Boneco.do_heroi("ini_guerreiro"), "x": c.x, "y": c.y, "nome": "Teste", "nivel": 7, "hp": 260, "max": 410, "mana": 90, "maxM": 120, "xp": 300, "xpProx": 900, "bronze": 57, "classe": "ini_guerreiro", "barra": Hab.barra(Dados.tabelas, {"classId": "ini_guerreiro"})})
	jogo.clima.hora_fixa = 12.0
	jogo.camera.zoom = Vector2(2, 2)
	var reg := Combate.reg(Dados.tabelas, "REG_AER_01")
	var comum = reg.monsters.filter(func(m): return m.category != "elite")[0]
	var reg_el := {}
	var elite = null
	for r in Dados.obter("regions").regions:
		for m in r.get("monsters", []):
			if m.get("category") == "elite" and elite == null:
				elite = m
				reg_el = r
	var bicho = Combate.fauna_da_regiao(Dados.tabelas, reg, "campo")[0][0]
	jogo.monstros.ver({"mapa": "mundo", "n": [
		{"id": "a", "d": {"r": "REG_AER_01", "n": comum.name}, "x": c.x - 160, "y": c.y - 40, "hp": 600, "max": 967, "st": "i", "dir": "right"},
		{"id": "b", "d": {"r": reg_el.id, "n": elite.name, "el": 1}, "x": c.x + 170, "y": c.y - 30, "hp": 5000, "max": 5000, "st": "i", "dir": "left"},
		{"id": "c", "d": {"f": bicho, "r": "REG_AER_01"}, "x": c.x + 20, "y": c.y + 130, "hp": 80, "max": 100, "st": "i", "dir": "down"}], "l": [], "s": []})
	jogo.combate.selecionar(jogo.monstros.mobs.a)
	for i in 10:
		await get_tree().process_frame
	jogo.combate._mostrar_golpe(jogo.monstros.mobs.a, {"errou": false, "dano": 128, "crit": true})
	jogo.combate.barra.recarga("SKL_TANK_02", 9000)
	var sk := Hab.skill(Dados.tabelas, {"classId": "ini_guerreiro"}, "SKL_TANK_01")
	EfeitoFx.habilidade(jogo.monstros.lugar, sk, jogo.heroi, jogo.monstros.mobs.a.no, jogo.monstros.mobs.a.no.position)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var foto := get_viewport().get_texture().get_image()
	var pasta := OS.get_user_data_dir().path_join("fotos")
	DirAccess.make_dir_recursive_absolute(pasta)
	foto.save_png(pasta.path_join("monstros.png"))
	var mb: Dictionary = jogo.monstros.mobs.b
	var ma: Dictionary = jogo.monstros.mobs.a
	conf("3 monstros desenhados: comum, elite e animal", jogo.monstros.mobs.size() == 3)
	conf("barra com as 5 primeiras habilidades do Guerreiro (a 1ª liberada no nível 7, Baluarte presa no 7)", jogo.combate.barra.skill_em(0).get("id") == "SKL_TANK_01" and jogo.combate.barra.skill_em(4).get("id") == "SKL_TANK_03")
	conf("HUD: nível 7, vida 260/410", jogo.hud.nivel == 7 and jogo.hud.hp == 260 and jogo.hud.hp_max == 410)
	conf("anel vermelho no chão embaixo do monstro selecionado", jogo.combate._anel.get_parent() == ma.no and jogo.combate._anel.visible)
	conf("elite com o dobro do tamanho e nome dourado com ♛ (%s)" % mb.nome.txt, mb.boneco.sprite.scale.x >= ma.boneco.sprite.scale.x * 1.9 and "♛" in mb.nome.txt)
	conf("o símbolo ♛ tem desenho (fonte do jogo ou a reserva do sistema)", Nome.fonte(false).has_char("♛".unicode_at(0)) or Nome.fonte(false).fallbacks.size() > 0)
	print("      foto em ", pasta.path_join("monstros.png"))
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
