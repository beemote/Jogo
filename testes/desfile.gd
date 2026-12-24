extends SceneTree
## Desfile: um personagem de perto, encadeando movimentos, com o chão correndo na velocidade do passo.
## glb= tex= [espada=] cen=<pasta com ch_lajes_*> seq=parado:2,andar:2.4,golpe1 dist= alvo= az=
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
var pas := {}
func passada(sk: Skeleton3D, ap: AnimationPlayer, n: String) -> float:
	var L := ap.get_animation(n).length; var v: Array[float] = []
	for l: String in ['pe.L', 'pe.R', 'pe_L', 'pe_R']:
		var o := sk.find_bone(l); if o < 0: continue
		var pt: Array = []; ap.play(n); var mn := 9.
		for i in 41: ap.seek(L * i / 40., true); ap.advance(0); pt.append(sk.get_bone_global_pose(o).origin); mn = minf(mn, pt[-1].y)
		for i in 40: if pt[i].y < mn + .035 and pt[i + 1].y < mn + .035: v.append(absf(pt[i + 1].z - pt[i].z) / (L / 40.))
	v.sort(); return v[v.size() / 2] if v.size() else 1.
func vai() -> void:
	var r := Node3D.new(); root.add_child(r); var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; r.add_child(w); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.018, .017, .020); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.5, .53, .62); e.ambient_light_energy = .42; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.fog_enabled = true; e.fog_light_color = Color(.018, .017, .020); e.fog_density = .0; e.glow_enabled = true; e.glow_intensity = .5
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-44, float(A.az) - 55, 0); s.light_color = Color(1., .88, .72); s.light_energy = 2.6; s.shadow_enabled = true; s.directional_shadow_max_distance = 18; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; r.add_child(s)
	var ch := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(24, 24); ch.mesh = pl; var cm := StandardMaterial3D.new(); cm.albedo_texture = imagem(A.cen + '/ch_lajes_cor.png'); cm.normal_enabled = true; cm.normal_texture = imagem(A.cen + '/ch_lajes_rel.png'); cm.albedo_color = Color(.36, .36, .37); cm.uv1_triplanar = false; cm.uv1_scale = Vector3(6, 6, 1); cm.roughness = .85; ch.material_override = cm; r.add_child(ch)
	var h := abre(A.glb); r.add_child(h); var ap: AnimationPlayer = h.find_children('*', 'AnimationPlayer', true, false)[0]; var sk: Skeleton3D = h.find_children('*', 'Skeleton3D', true, false)[0]
	if A.espada != '': var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = 'arma.R' if sk.find_bone('arma.R') >= 0 else 'arma_R'; ba.add_child(abre(A.espada))
	for m: MeshInstance3D in h.find_children('*', 'MeshInstance3D', true, false): for i in m.mesh.get_surface_count(): (m.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter('vulto', .8)
	var cam := Camera3D.new(); r.add_child(cam); cam.fov = 30; cam.current = true; var t := 0.; var anda := 0.; var dt := 1. / 30.; var d := float(A.dist); var el := deg_to_rad(float(A.el))
	for n in ['andar', 'correr']: pas[n] = passada(sk, ap, n)
	ap.playback_process_mode = AnimationPlayer.ANIMATION_PROCESS_MANUAL; ap.stop(); ap.play('parado'); ap.advance(0); var vel := 0.
	for q: String in String(A.seq).split(','):
		var n := q.get_slice(':', 0); var a := ap.get_animation(n); if a == null: print('sem ', n); continue
		var T := float(q.get_slice(':', 1)) if ':' in q else a.length; a.loop_mode = Animation.LOOP_LINEAR if n in ['parado', 'andar', 'correr'] else Animation.LOOP_NONE; ap.play(n, .2)
		for i in int(T * 30): 
			t += dt; vel = lerpf(vel, pas.get(n, 0.), .3); anda += vel * dt; cm.uv1_offset.y = anda * 6. / 24.; ap.advance(dt); var az := deg_to_rad(float(A.az) + 28. * sin(t * .42)); var al := Vector3(0, float(A.alvo), 0); cam.look_at_from_position(al + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * d, al); await process_frame
	quit()
