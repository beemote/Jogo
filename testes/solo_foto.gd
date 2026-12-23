extends Node
# FOTOS DE QUEM JOGA SOZINHO, do zero: tela inicial → lado → personagem → mundo → luta com um monstro usando as habilidades de verdade.
var p: Node; var S := OS.get_environment("SAIDA"); var k := 0
func esperar(f: Callable, s := 40.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call(): return true
		await get_tree().process_frame
	return false
func foto(n: String, esp := 6) -> void:
	for i in esp: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(S + "/v%02d_%s.jpg" % [k, n], .92); k += 1
func acha(n: String) -> Button: return p.entrada.find_child(n, true, false) if p.entrada else null
func _ready() -> void:
	await get_tree().process_frame
	Rede.banco_local = "user://sozinho_teste/foto.db"; for f in ["foto.db", "foto.db-wal", "foto.db-shm"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sozinho_teste/" + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Entrada.SESSAO_LOCAL))
	p = load("res://cliente/principal.tscn").instantiate(); add_child(p); await foto("inicio"); acha("sozinho").pressed.emit()
	print("lado ", await esperar(func(): return acha("lado_aerith") != null)); await foto("lado"); acha("lado_aerith").pressed.emit()
	print("criar ", await esperar(func(): return acha("comecar") != null)); var c := acha("classe_" + (OS.get_environment("CLASSE") if OS.get_environment("CLASSE") else "mage")); if c: c.pressed.emit()
	for e in p.entrada.find_children("*", "LineEdit", true, false): e.text = "Solo%d" % (randi() % 9999)
	await foto("criar"); acha("comecar").pressed.emit()
	print("mundo ", await esperar(func(): return p.jogo != null, 90.0)); await foto("mundo", 25)
	print("local ", Rede.local, " online ", p.jogo.online); Rede.desconectar(); get_tree().quit()
