extends SceneTree
## Vitrine: modelo esculpido sob a luz do estilo. -- glb=<arq> tex=<pasta> saida=<png> anim=parado t=.3 az=30 el=14 dist=4.5 alvo=.95 [espada=<glb>]
var A := {'anim': 'parado', 't': '.3', 'az': '30', 'el': '14', 'dist': '4.5', 'alvo': '.95', 'espada': '', 'fov': '26', 'luz': '1'}
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split('=', true, 1)
		if p.size() == 2: A[p[0]] = p[1]
	vai.call_deferred()
func imagem(n: String) -> Texture2D:
	var i := Image.load_from_file(n)
	if i == null: return null
	i.generate_mipmaps(); return ImageTexture.create_from_image(i)
func abre(f: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(f, s); var n: Node3D = d.generate_scene(s)
	for m: MeshInstance3D in n.find_children('*', 'MeshInstance3D', true, false):
		var k := ShaderMaterial.new(); k.shader = load('res://shaders/escultor.gdshader'); var b := String(m.name); if not FileAccess.file_exists(A.tex + '/' + b + '_cor.png'): b = String(m.mesh.resource_name)
		for q in ['cor', 'rel', 'orm']: k.set_shader_parameter(q, imagem('%s/%s_%s.png' % [A.tex, b, q]))
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, k)
	return n
func vai() -> void:
	var r := Node3D.new(); root.add_child(r); var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; r.add_child(w)
	var ceu := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(.16, .18, .22); pm.sky_horizon_color = Color(.95, .84, .70); pm.ground_horizon_color = Color(.30, .22, .15); pm.ground_bottom_color = Color(.05, .04, .03); pm.sun_angle_max = 40.; ceu.sky_material = pm; e.sky = ceu
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(.035, .035, .038); e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = .55; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 5.; e.glow_enabled = true; e.glow_intensity = .5; e.glow_hdr_threshold = 1.2
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, float(A.az) - 58, 0); s.light_color = Color(1., .86, .68); s.light_energy = 2.6 * float(A.luz); s.shadow_enabled = true; s.directional_shadow_max_distance = 14; r.add_child(s)
	var c2 := OmniLight3D.new(); c2.position = Vector3(-2.0, 1.2, -2.2).rotated(Vector3.UP, deg_to_rad(float(A.az))); c2.light_color = Color(1., .62, .36); c2.light_energy = 1.3; c2.omni_range = 7; r.add_child(c2)
	var ch := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(30, 30); ch.mesh = pl; var cm := StandardMaterial3D.new(); cm.albedo_color = Color(.10, .092, .085); cm.roughness = .9; ch.material_override = cm; r.add_child(ch)
	var h := abre(A.glb); r.add_child(h); var ap: AnimationPlayer = h.find_children('*', 'AnimationPlayer', true, false)[0]
	if ap.has_animation(A.anim): ap.play(A.anim); ap.seek(float(A.t), true); ap.pause()
	if A.espada != '':
		var ba := BoneAttachment3D.new(); var sk: Skeleton3D = h.find_children('*', 'Skeleton3D', true, false)[0]; sk.add_child(ba); ba.bone_name = 'arma.R' if sk.find_bone('arma.R') >= 0 else 'arma_R'; var es := abre(A.espada); ba.add_child(es)
	var cam := Camera3D.new(); var az := deg_to_rad(float(A.az)); var el := deg_to_rad(float(A.el)); var al := Vector3(0, float(A.alvo), 0); r.add_child(cam); cam.fov = float(A.fov); cam.look_at_from_position(al + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * float(A.dist), al); cam.current = true
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(A.saida); quit()
