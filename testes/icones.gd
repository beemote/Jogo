extends SceneTree
## Ícones tirados dos modelos do jogo. -- parte=0/3   (roda em pedaços)
func _init() -> void: vai.call_deferred()
func vai() -> void:
	await process_frame; var Pecas = load("res://scripts/pecas.gd"); var pt := [0, 1]; var so := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("parte="): pt = Array(a.substr(6).split("/")).map(func(x): return int(x))
		if a.begins_with("so="): so = a.substr(3)
	var sv := SubViewport.new(); sv.size = Vector2i(320, 320); sv.own_world_3d = true; sv.transparent_bg = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(sv)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c8c8dc"); e.ambient_light_energy = 0.9; w.environment = e; sv.add_child(w)
	for d in [[-40, 35, "fff0d8", 1.5], [-10, -130, "a8c0ff", 0.8]]: var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(d[0], d[1], 0); l.light_color = Color(d[2]); l.light_energy = d[3]; sv.add_child(l)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; sv.add_child(cam); cam.position = Vector3(0, 0, 8); cam.current = true; var L := []
	for f in DirAccess.get_files_at("res://icones"): if f.ends_with(".png"): var n := f.get_basename(); if n.begins_with("arma_") or n.begins_with("peito_") or n.begins_with("cabeca_") or n.begins_with("pes_"): if so == "" or so in n: L.append(n)
	for i in range(pt[0], L.size(), pt[1]):
		var n: String = L[i]; var g := Node3D.new(); sv.add_child(g); var m := MeshInstance3D.new()
		if n.begins_with("arma_"):
			if not Pecas.tem(n): g.queue_free(); print("sem ", n); continue
			m = Pecas.inst(n, Color("9aa4b0")); g.add_child(m); m.rotation = Vector3(0, 0.45, 0); g.rotation.z = -0.72 if not "escudo" in n else 0.0
		else:
			var q: Array = Pecas.roupa(n); m.mesh = q[0]; g.add_child(m); var s: ShaderMaterial = Pecas.vivo("gente_" + n); s.set_shader_parameter("tinta", Color("b0b8c4")); m.material_override = s; m.rotation.y = 0.45
		await process_frame
		var fc: PackedVector3Array = m.mesh.get_faces(); var bb := AABB(m.global_transform * fc[0], Vector3.ZERO)
		for k in range(0, fc.size(), 2): bb = bb.expand(m.global_transform * fc[k])
		cam.position = bb.get_center() * Vector3(1, 1, 0) + Vector3(0, 0, 8); cam.size = maxf(bb.size.x, bb.size.y) * 1.06
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw; var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(160, 160, Image.INTERPOLATE_LANCZOS); im.save_png("res://icones/%s.png" % n); g.queue_free(); await process_frame
	print("icones feitos ", pt); quit()
