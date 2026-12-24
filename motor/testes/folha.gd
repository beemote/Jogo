extends SceneTree
## Folha de quadros de uma animação: glb= tex= [espada=] saida= anims=correr,golpe1 nq=8 dist= alvo= az= el= cel=300
var A := {'anims': 'parado', 'nq': '8', 'az': '35', 'el': '16', 'dist': '5', 'alvo': '.95', 'espada': '', 'cel': '280', 'fov': '28', 'tex': ''}
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split('=', true, 1)
		if p.size() == 2: A[p[0]] = p[1]
	vai.call_deferred()
func imagem(n: String) -> Texture2D:
	var i := Image.load_from_file(n) if FileAccess.file_exists(n) else null
	if i == null: return null
	i.generate_mipmaps(); return ImageTexture.create_from_image(i)
func abre(f: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(f, s); var n: Node3D = d.generate_scene(s)
	for m: MeshInstance3D in n.find_children('*', 'MeshInstance3D', true, false):
		var b := String(m.name)
		if not FileAccess.file_exists(A.tex + '/' + b + '_cor.png'): b = String(m.mesh.resource_name)
		if FileAccess.file_exists(A.tex + '/' + b + '_cor.png'):
			var k := ShaderMaterial.new(); k.shader = load('res://shaders/escultor.gdshader')
			for q in ['cor', 'rel', 'orm']: k.set_shader_parameter(q, imagem('%s/%s_%s.png' % [A.tex, b, q]))
			for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, k)
		else:
			var k := StandardMaterial3D.new(); k.albedo_color = Color(.55, .5, .46); k.roughness = .7; k.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = k
	return n
func vai() -> void:
	var c := int(A.cel); root.size = Vector2i(c, c); var r := Node3D.new(); root.add_child(r); var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; r.add_child(w); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.10, .10, .12); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .62, .7); e.ambient_light_energy = .55; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, float(A.az) - 58, 0); s.light_color = Color(1., .9, .76); s.light_energy = 2.4; s.shadow_enabled = true; s.directional_shadow_max_distance = 16; r.add_child(s)
	var ch := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(30, 30); ch.mesh = pl; var cm := StandardMaterial3D.new(); cm.albedo_color = Color(.22, .20, .18); ch.material_override = cm; r.add_child(ch)
	var h := abre(A.glb); r.add_child(h); var ap: AnimationPlayer = h.find_children('*', 'AnimationPlayer', true, false)[0]; var sk: Skeleton3D = h.find_children('*', 'Skeleton3D', true, false)[0]
	if A.espada != '': var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = 'arma.R' if sk.find_bone('arma.R') >= 0 else 'arma_R'; ba.add_child(abre(A.espada))
	var cam := Camera3D.new(); var az := deg_to_rad(float(A.az)); var el := deg_to_rad(float(A.el)); var al := Vector3(0, float(A.alvo), 0); r.add_child(cam); cam.fov = float(A.fov); cam.look_at_from_position(al + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * float(A.dist), al); cam.current = true
	var L := String(A.anims).split(','); var nq := int(A.nq); var W := Image.create(c * nq, c * L.size(), false, Image.FORMAT_RGB8)
	for j in L.size():
		if not ap.has_animation(L[j]): print('sem ', L[j], ' ', ap.get_animation_list()); continue
		var T := ap.get_animation(L[j]).length; ap.play(L[j])
		for i in nq:
			ap.seek(T * i / (nq - 1.), true); await process_frame; await process_frame; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			if im.get_width() != c: im.resize(c, c)
			W.blit_rect(im, Rect2i(0, 0, c, c), Vector2i(c * i, c * j))
	W.save_png(A.saida); quit()
