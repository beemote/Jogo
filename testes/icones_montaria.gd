extends Node
# ÍCONES DAS MONTARIAS (o modelo 3D fotografado) → assets/items/montarias/*.png:  testes/foto3d.sh icones_montaria
func _ready()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/items/montarias")); await get_tree().process_frame
	for v in Dados.obter("game").vehicles:
		if v.get("obter")!="loja": continue
		var p:=Retrato3D.visor(Vector2i(96,96)); p.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(p); var a:=Ator3D.new(); p.add_child(a); a.montar(str(v.sprite)); a.tocar("parado"); a.rotation.y=.75; Retrato3D.enquadrar(p,a); var c:Camera3D=p.get_node("Cam"); c.size=2.5 if a.fam=="coisa" else maxf(a.alt*1.15,minf(a.raio*2.2,a.alt*1.5))
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		p.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://assets/items/montarias/%s.png"%v.item)); p.queue_free()
	get_tree().quit()
