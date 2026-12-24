extends SceneTree
## Arena no estilo novo. -- mod=<pasta herói/feras> cen=<pasta cenário> saida=<png> cam=jogo|perto|fera t=2.0
var A := {'cam': 'jogo', 't': '1.5', 'luz': 'tarde', 'filme': '0'}
var r: Node3D; var heroi: Node3D; var fera: Node3D; var cam: Camera3D; var luzh: OmniLight3D; var rng := RandomNumberGenerator.new(); var bando: Array[Node3D] = []; var cache := {}; var texc := {}
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split('=', true, 1)
		if p.size() == 2: A[p[0]] = p[1]
	vai.call_deferred()
func imagem(n: String) -> Texture2D:
	if texc.has(n): return texc[n]
	var i := Image.load_from_file(n); if i == null: return null
	i.generate_mipmaps(); texc[n] = ImageTexture.create_from_image(i); return texc[n]
func abre(f: String, pasta: String) -> Node3D:
	if cache.has(f): return cache[f].duplicate()
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(f, s); var n: Node3D = d.generate_scene(s)
	for m: MeshInstance3D in n.find_children('*', 'MeshInstance3D', true, false):
		var k := ShaderMaterial.new(); k.shader = load('res://shaders/escultor.gdshader'); var b := String(m.name); if not FileAccess.file_exists(pasta + '/' + b + '_cor.png'): b = f.get_file().get_basename()
		for q in ['cor', 'rel', 'orm']: k.set_shader_parameter(q, imagem('%s/%s_%s.png' % [pasta, b, q]))
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, k)
	cache[f] = n; return n.duplicate()
func poe(n: String, x: float, z: float, g := 0., e := 1., inc := Vector3.ZERO) -> Node3D:
	var o := abre('%s/c_%s.glb' % [A.cen, n], A.cen); r.add_child(o); o.position = Vector3(x, alt(x, z) - .03, z); o.rotation_degrees = Vector3(inc.x, g, inc.z); o.scale = Vector3.ONE * e; return o
func alt(x: float, z: float) -> float: var d := maxf(0., Vector2(x, z).length() - 7.5); return .10 * sin(x * .9) * cos(z * .7) * minf(1., d * .3) + .012 * d * d * .3
func suave(a: float, b: float, x: float) -> float: var t := clampf((x - a) / (b - a), 0, 1); return t * t * (3. - 2. * t)
func chao() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 120; var L := 48.; var no := FastNoiseLite.new(); no.frequency = .16; no.seed = 5; var n2 := FastNoiseLite.new(); n2.frequency = .35; n2.seed = 9
	for j in n + 1: for i in n + 1:
		var x := (float(i) / n - .5) * L; var z := (float(j) / n - .5) * L; var d := Vector2(x * .8, z).length(); var k := no.get_noise_2d(x, z)
		var sg := 0.; for q: Array in [[.7, 2.6, 1.5], [-3.4, 1.6, 1.3], [3.9, .6, 1.2], [1.2, -2.6, .9]]: sg = maxf(sg, 1. - Vector2(x - q[0], z - q[1]).length() / q[2] + .5 * n2.get_noise_2d(x * 2., z * 2.))
		var mt: bool = A.get('mapa', 'ruina') == 'mata'; var tr := absf(x + z * .35 + 1.6 * k) 
		if mt: st.set_color(Color(clampf(.75 - suave(.6, 3.4, tr) - .5 * suave(-.1, .4, n2.get_noise_2d(x, z)), 0, 1), clampf(suave(1.4, 3.6, tr + 2. * k), 0, 1), clampf(sg, 0, 1)))
		else: st.set_color(Color(clampf(.95 - suave(5.0, 10.5, d + 4.5 * k) * .95 - .35 * suave(.12, .5, n2.get_noise_2d(x, z)), 0, 1), clampf(suave(6., 11., d + 5. * no.get_noise_2d(z + 40, x)) * .85, 0, 1), clampf(sg * 1.25, 0, 1)))
		st.set_uv(Vector2(x, z)); st.add_vertex(Vector3(x, alt(x, z), z))
	for j in n: for i in n: var a := j * (n + 1) + i; for q: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]: st.add_index(q)
	st.generate_normals(); var m := MeshInstance3D.new(); m.mesh = st.commit(); var k := ShaderMaterial.new(); k.shader = load('res://shaders/chao_escultor.gdshader')
	for q in ['cor', 'rel', 'orm']: k.set_shader_parameter('a_' + q, imagem(A.cen + '/ch_lajes_%s.png' % q)); k.set_shader_parameter('b_' + q, imagem(A.cen + '/ch_terra_%s.png' % q)); k.set_shader_parameter('c_' + q, imagem(A.cen + '/ch_grama_%s.png' % q))
	k.set_shader_parameter('geral', Color(.97, .97, .97) if A.get('mapa', '') == 'mata' else Color(.82, .82, .82)); m.material_override = k; r.add_child(m)
func tufo(tipo: String) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tipo == 'capim':
		for i in 46:
			var a := rng.randf() * TAU; var l := rng.randf_range(.16, .46); var ab := rng.randf_range(.15, .75); var b := Vector3(cos(a), 0, sin(a)) * rng.randf() * .10; var d := Vector3(cos(a) * ab, 1., sin(a) * ab).normalized(); var s := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(.004, .009); var c := Color(.36, .31, .17).lerp(Color(.20, .22, .10), rng.randf()) * rng.randf_range(.6, 1.2); var ant := b
			for q in 3: var t := (q + 1) / 3.; var p := b + d * l * t + Vector3(cos(a), -.5, sin(a)) * l * t * t * .35 * ab; var w0 := 1. - q / 3.; var w1 := 1. - t; faixa(st, ant - s * w0, ant + s * w0, p - s * w1, p + s * w1, c, q / 3., t); ant = p
	else:   # arbusto baixo ou samambaia: hastes com folhinhas
		var sam := tipo == 'samambaia'
		for i in (11 if sam else 30):
			var a := rng.randf() * TAU; var l := rng.randf_range(.55, .95) if sam else rng.randf_range(.16, .40); var ab := rng.randf_range(.5, 1.1); var h := Vector3(cos(a), 0, sin(a)); var c := (Color(.115, .15, .045) if sam else Color(.19, .185, .115)).lerp(Color(.30, .24, .10), rng.randf() * .5) * rng.randf_range(.7, 1.25); var ant := Vector3.ZERO; var np := 13 if sam else 6
			for q in np:
				var t := (q + 1.) / np; var p := h * l * ab * t * .8 + Vector3.UP * l * (t * .95 - t * t * (.75 if sam else .25)); var dr := (p - ant).normalized(); var s := dr.cross(Vector3.UP).normalized(); var tf := (.20 * sin(minf(1., t * 1.15) * PI) + .02 if sam else .055) * l * 1.6
				faixa(st, ant - s * .004, ant + s * .004, p - s * .003, p + s * .003, c * .6, (q / float(np)) * .8, t * .8)
				for sx: float in [-1., 1.]: var e := p + (s * sx + dr * .45).normalized() * tf + Vector3.DOWN * tf * .18; var g := dr * tf * (.20 if sam else .32); faixa(st, p - g * .5, p + g * .5, e - g * .12, e + g * .12, c * rng.randf_range(.8, 1.2), t * .8, t)
				ant = p
	st.generate_normals(); return st.commit()
func faixa(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color, h0: float, h1: float) -> void:
	for q: Array in [[a, h0], [c, h1], [b, h0], [b, h0], [c, h1], [d, h1]]: st.set_color(Color(cor.r, cor.g, cor.b, q[1])); st.add_vertex(q[0])
func mato(tipo: String, n: int, r0: float, r1: float, e0: float, e1: float) -> void:
	for v in 3:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = tufo(tipo); mm.instance_count = n / 3; var no := FastNoiseLite.new(); no.frequency = .22; no.seed = tipo.length()
		for i in n / 3:
			var p := Vector2.ZERO
			for tent in 14:
				var a := rng.randf() * TAU; p = Vector2(cos(a), sin(a)) * lerpf(r0, r1, sqrt(rng.randf())); if no.get_noise_2d(p.x, p.y) > .02: break
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(e0, e1)), Vector3(p.x, alt(p.x, p.y) - .02, p.y)))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; var k := ShaderMaterial.new(); k.shader = load('res://shaders/mato.gdshader'); o.material_override = k; r.add_child(o)
func espalha(n: String, qtd: int, r0: float, r1: float, e0: float, e1: float) -> void:
	var o := abre('%s/c_%s.glb' % [A.cen, n], A.cen); var m: MeshInstance3D = o.find_children('*', 'MeshInstance3D', true, false)[0]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m.mesh; mm.instance_count = qtd; var no := FastNoiseLite.new(); no.frequency = .3; no.seed = 31
	for i in qtd:
		var p := Vector2.ZERO
		for tent in 20:
			var a := rng.randf() * TAU; p = Vector2(cos(a), sin(a)) * lerpf(r0, r1, sqrt(rng.randf())); if no.get_noise_2d(p.x, p.y) > .12: break
		var e := lerpf(e0, e1, pow(rng.randf(), 2.5)); mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.35, .35), rng.randf() * TAU, rng.randf_range(-.35, .35))).scaled(Vector3(e, e * rng.randf_range(.6, 1.2), e)), Vector3(p.x, alt(p.x, p.y) - .01, p.y)))
	var k := MultiMeshInstance3D.new(); k.multimesh = mm; k.material_override = m.get_surface_override_material(0); r.add_child(k)
func fogo(p: Vector3, e := 1., sombra := false) -> void:
	for i in 4:
		var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(.62, 1.05); m.center_offset = Vector3(0, .5, 0); q.mesh = m; var k := ShaderMaterial.new(); k.shader = load('res://shaders/fogueira.gdshader'); k.set_shader_parameter('fase', i * 3.7); q.material_override = k; q.position = p + Vector3(rng.randf_range(-.13, .13), 0, rng.randf_range(-.13, .13)) * e; q.scale = Vector3.ONE * e * (1. - .16 * i); r.add_child(q)
	var l := OmniLight3D.new(); l.position = p + Vector3(0, .75, 0) * e; l.light_color = Color(1., .56, .26); l.light_energy = 1.9 * e; l.omni_range = 5.2 * e; l.omni_attenuation = 1.4; l.shadow_enabled = sombra; l.set_meta('fogo', l.light_energy); r.add_child(l)
	var b := CPUParticles3D.new(); b.amount = 26; b.lifetime = 2.2; b.preprocess = 2.; b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; b.emission_sphere_radius = .22 * e; b.direction = Vector3(.25, 1, 0); b.spread = 22; b.gravity = Vector3(.5, .5, .1); b.initial_velocity_min = .5; b.initial_velocity_max = 1.5; b.scale_amount_min = .5; b.scale_amount_max = 1.2; var sm := SphereMesh.new(); sm.radius = .011; sm.height = .022; sm.radial_segments = 4; sm.rings = 2; var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(3., 1.0, .25); sm.material = bm; b.mesh = sm; b.position = p; r.add_child(b)
func ambiente() -> void:
	var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; r.add_child(w); var ceu := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(.17, .18, .21); pm.sky_horizon_color = Color(.85, .70, .54); pm.ground_horizon_color = Color(.30, .23, .17); pm.ground_bottom_color = Color(.05, .04, .035); ceu.sky_material = pm; e.sky = ceu
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(.008, .007, .008); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.50, .50, .56); e.ambient_light_energy = float(A.get('amb', '1.9' if A.get('mapa', '') == 'mata' else '.30')); e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 3.2; e.glow_enabled = true; e.glow_intensity = .7; e.glow_hdr_threshold = 1.05; e.glow_bloom = .02; e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = .80
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-37, -78, 0); s.light_color = Color(1., .87, .72); s.light_energy = 2.15; s.shadow_enabled = true; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = 34; s.shadow_bias = .04; s.shadow_normal_bias = 1.2; s.shadow_blur = .8; r.add_child(s)
	var c := CanvasLayer.new(); root.add_child(c); var q := ColorRect.new(); q.set_anchors_preset(Control.PRESET_FULL_RECT); var k := ShaderMaterial.new(); k.shader = load('res://shaders/lente.gdshader'); q.material = k; c.add_child(q)
	var po := CPUParticles3D.new(); po.amount = 90; po.lifetime = 7; po.preprocess = 7; po.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; po.emission_box_extents = Vector3(8, 1.6, 8); po.position.y = 1.6; po.gravity = Vector3(.05, .0, .02); po.initial_velocity_min = .1; po.initial_velocity_max = .35; po.direction = Vector3(1, .1, .3); var sm := SphereMesh.new(); sm.radius = .008; sm.height = .016; sm.radial_segments = 4; sm.rings = 2; var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(.55, .42, .27); sm.material = bm; po.mesh = sm; r.add_child(po)
func boneco(g: String, arma: String, p: Vector3, giro: float, an: String, t: float) -> Node3D:
	var h := abre(A.mod + '/' + g, A.mod); r.add_child(h); h.position = p; h.rotation_degrees.y = giro; var ap: AnimationPlayer = h.find_children('*', 'AnimationPlayer', true, false)[0]; if not ap.has_animation(an): an = ap.get_animation_list()[0]
	for m: MeshInstance3D in h.find_children('*', 'MeshInstance3D', true, false): for i in m.mesh.get_surface_count(): m.get_surface_override_material(i).set_shader_parameter('vulto', float(A.get('vulto', '1')))
	ap.play(an); ap.seek(t, true); ap.speed_scale = 0. if A.filme == '0' else 1.
	if arma == '': return h
	var sk: Skeleton3D = h.find_children('*', 'Skeleton3D', true, false)[0]; var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = 'arma.R' if sk.find_bone('arma.R') >= 0 else 'arma_R'; ba.add_child(abre(A.mod + '/' + arma, A.mod)); return h
func copa(x: float, z: float, e: float, g: float, mesh: ArrayMesh, k: Material) -> void:   # árvore viva: tronco esculpido + tufos de folha nos galhos
	var a := poe('arvore', x, z, g, e); var m: MeshInstance3D = a.find_children('*', 'MeshInstance3D', true, false)[0]; var v: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var P: Array[Vector3] = []
	for i in 6000:
		var p := v[rng.randi() % v.size()]
		if p.y < 2.0 or Vector2(p.x, p.z).length() < .5: continue
		var perto := false
		for q in P: if q.distance_to(p) < .42: perto = true; break
		if not perto: P.append(p)
		if P.size() >= 60: break
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = P.size()
	for i in P.size(): mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.5, .5), rng.randf() * TAU, rng.randf_range(-.5, .5))).scaled(Vector3.ONE * rng.randf_range(.8, 1.35)), P[i]))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = k; a.add_child(o)
func folhas() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 130:
		var d := Vector3(rng.randfn(), rng.randfn() * .6, rng.randfn()).normalized(); var p := d * pow(rng.randf(), .45) * .50; var dr := (d + Vector3(rng.randf_range(-.7, .7), rng.randf_range(-.9, .1), rng.randf_range(-.7, .7))).normalized(); var s := dr.cross(Vector3.UP).normalized() * rng.randf_range(.022, .036); var l := rng.randf_range(.10, .17); var c := Color(.13, .165, .045).lerp(Color(.30, .27, .08), pow(rng.randf(), 2.)) * rng.randf_range(.65, 1.25); var b := clampf(p.length() * 1.6 + d.y * .25, .25, 1.)
		var m := p + dr * l * .5 + Vector3.UP * .012; faixa(st, p, p, m - s, m + s, c, b * .85, b); faixa(st, m - s, m + s, p + dr * l, p + dr * l, c, b, b)
	st.generate_normals(); return st.commit()
func mata() -> void:
	var fm := folhas(); var k := ShaderMaterial.new(); k.shader = load('res://shaders/mato.gdshader'); k.set_shader_parameter('vento', 1.3); k.set_shader_parameter('claro', 1.7)
	for q: Array in [[-6.2, -5.2, 1.35, 20], [-9.6, -1.4, 1.5, 140], [-2.4, -9.2, 1.5, 250], [3.6, -7.6, 1.3, 80], [8.6, -4.4, 1.4, 190], [-8.8, 4.6, 1.3, 300], [8.8, 5.4, 1.35, 45], [-13., -6., 1.6, 10], [-7.5, -11., 1.6, 200], [1.5, -13., 1.6, 100]]: copa(q[0], q[1], q[2], q[3], fm, k)
	poe('caida', -4.4, -3.2, 60); poe('toco', 4.9, -4.2, 60); poe('estatua', -3.2, -6.4, 40, .85); poe('muro', 6.4, 1.2, 100, .9); poe('ossada', -4.2, 2.9, 60); poe('entulho', 6.6, -2.4, 140, .8); poe('entulho', -6.6, .8, 20, .7); poe('braseiro', 3.6, -3.6, 70); fogo(Vector3(3.6, 1.18, -3.6), 1.)
	mato('capim', 4200, 2.8, 16., .7, 1.6); mato('arbusto', 1500, 4.0, 16., .9, 1.9); mato('samambaia', 1000, 4.6, 16., .7, 1.5); espalha('pedra', 260, 1.5, 13., .18, 1.6); espalha('lasca', 160, 1.5, 9., .18, 1.2)
	for i in 5:   # fachos de sol entre as copas
		var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(rng.randf_range(.7, 1.6), 11); q.mesh = m; var f := ShaderMaterial.new(); f.shader = load('res://shaders/facho.gdshader'); q.material_override = f; q.position = Vector3(-4.5 + i * 2.1, 3., -2.6 + 1.4 * sin(i * 2.)); q.rotation_degrees = Vector3(-20, 45, -38); r.add_child(q)
func vai() -> void:
	r = Node3D.new(); root.add_child(r); rng.seed = 7; ambiente(); chao()
	if A.get('mapa', 'ruina') == 'mata': mata()
	else: ruina()
	luzh = OmniLight3D.new(); luzh.light_color = Color(1., .95, .88); luzh.light_energy = 1.5; luzh.omni_range = 6.; luzh.omni_attenuation = 1.1; luzh.position = Vector3(-.6, 2.7, 1.9); r.add_child(luzh)   # clarão que acompanha o herói
	gente()
func ruina() -> void:
	poe('arco', -5.6, -3.6, 45); poe('muro', -8.5, -.7, 45); poe('muro', -2.6, -6.6, 45, 1.08); poe('muro', .3, -9.5, 45); poe('muro', -12.4, 1.2, 45, 1.15)
	poe('coluna', .9, -7.4, 10); poe('toco', 4.6, -6.2, 60); poe('coluna', 7.6, 4.2, 30, 1.05); poe('toco', -7.4, 3.6, 200); poe('caida', 5.8, -2.6, 24); poe('entulho', -3.6, -5.4, 30, .9); poe('entulho', 7.4, -4.6, 140); poe('entulho', -8.6, 1.4, 220, .8); poe('entulho', 2.2, 8.2, 80)
	poe('estatua', -.2, -6.4, 40, .9); poe('braseiro', -5.7, -.9, 15); poe('braseiro', 3.4, -5.4, 70); poe('jaula', 5.4, 1.4, 20, 1., Vector3(0, 0, 0)); poe('ossada', -4.2, 2.9, 60); poe('ossada', 2.7, -2.9, 200, .9); poe('arvore', 9.4, -3.2, 120, 1.3); poe('arvore', -9.8, 7.4, 10, 1.4); poe('estandarte', -6.9, -1.6, 45); poe('estandarte', -3.6, -4.9, 45); poe('muro', 6.6, 8.6, 45, 1.2); poe('muro', -7.5, 9.2, 100, 1.1)
	fogo(Vector3(-5.7, alt(-5.7, -.9) + 1.18, -.9), 1.); fogo(Vector3(3.4, 1.18, -5.4), 1.)
	mato('capim', 3300, 6.2, 17., .8, 1.7); mato('arbusto', 1200, 6.4, 17., 1., 2.1); mato('samambaia', 420, 7.4, 17., .8, 1.6); mato('capim', 60, 2.5, 6.5, .35, .8)
	espalha('pedra', 420, 1.5, 13., .18, 1.3); espalha('lasca', 300, 1.5, 13., .18, 1.2)
func gente() -> void:
	heroi = boneco('guerreiro.glb', 'guerreiro_arma.glb', Vector3(-.9, .0, 1.1), float(A.get('gh', '125')), A.get('ah', 'golpe1' if A.cam != 'perto' else 'parado'), float(A.get('th', '.40'))); fera = boneco('carrasco.glb', 'carrasco_arma.glb', Vector3(1.9, .0, -.7), -62, A.get('af', 'golpe1'), float(A.get('tf', '.60')))
	for q: Array in [['ossudo.glb', 'ossudo_arma.glb', 3.4, 2.4, -118., 'golpe1', .5], ['ossudo.glb', 'ossudo_arma.glb', 1.6, 3.9, -150., 'andar', .3], ['carniceiro.glb', '', -3.6, -.6, 120., 'golpe1', .42], ['vidente.glb', 'vidente_arma.glb', -2.9, 3.4, 118., 'conjurar', .6]]:
		if A.get('grupo', '1') == '1': var b := boneco(q[0], q[1], Vector3(q[2], alt(q[2], q[3]), q[3]), q[4], q[5], q[6]); b.set_meta('nome', q[0]); bando.append(b)
	cam = Camera3D.new(); r.add_child(cam); cam.fov = 34; mira(); cam.current = true
	if A.filme != '0': await filma(); quit(); return
	for i in 8: await process_frame
	root.get_texture().get_image().save_png(A.saida); quit()
func mira() -> void:
	var al := Vector3(.3, .9, .0); var d := 15.; var el := 48.; var az := 45.
	if A.cam == 'perto': al = heroi.position + Vector3(0, 1.05, 0); d = 5.; el = 14.; az = 100.
	if A.cam == 'fera': al = fera.position + Vector3(0, 1.45, 0); d = 7.5; el = 14.; az = -20.
	if A.cam == 'medio': d = 9.; el = 40.
	if A.cam == 'heroi': al = heroi.position + Vector3(0, 1., 0); d = 4.2; el = 30.; az = float(A.get('az', '45'))
	if A.has('dist'): d = float(A.dist)
	if A.has('el'): el = float(A.el)
	if A.has('az'): az = float(A.az)
	if A.has('alvo'): al.y = float(A.alvo)
	az = deg_to_rad(az); el = deg_to_rad(el); cam.look_at_from_position(al + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * d, al)

func ap_de(b: Node3D) -> AnimationPlayer: return b.find_children('*', 'AnimationPlayer', true, false)[0]
func toca(b: Node3D, n: String, v := 1., recomeca := false) -> void:
	var ap := ap_de(b)
	if not ap.has_animation(n): return
	if recomeca and ap.current_animation == n: ap.stop(true)
	if recomeca or ap.current_animation != n: ap.play(n, .16)
	ap.speed_scale = v
func passada(b: Node3D, n: String) -> float:   # m/s que o pé de apoio anda para trás: casando com isso, o pé não patina
	var ap := ap_de(b); var sk: Skeleton3D = b.find_children('*', 'Skeleton3D', true, false)[0]; if not ap.has_animation(n): return 1.
	var L := ap.get_animation(n).length; var pt: Array = []; var v: Array[float] = []
	for l: String in ['pe.L', 'pe.R', 'pe_L', 'pe_R']:
		var o := sk.find_bone(l); if o < 0: continue
		pt = []; ap.play(n)
		for i in 41: ap.seek(L * i / 40., true); ap.advance(0); pt.append(sk.get_bone_global_pose(o).origin)
		var mn := 9.; for p: Vector3 in pt: mn = minf(mn, p.y)
		for i in 40: if pt[i].y < mn + .035 and pt[i + 1].y < mn + .035: v.append(absf(pt[i + 1].z - pt[i].z) / (L / 40.))
	v.sort(); return maxf(.3, v[v.size() / 2]) * b.scale.x if v.size() else 1.
func estouro(p: Vector3, tipo: String) -> void:
	var c := CPUParticles3D.new(); c.one_shot = true; c.explosiveness = 1.; c.position = p; var q := QuadMesh.new(); var m := StandardMaterial3D.new(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(.5, 0); var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0)); g.gradient = gr; m.albedo_texture = g; q.material = m; c.mesh = q; var cr := Gradient.new(); c.color_ramp = cr
	if tipo == 'faisca': c.amount = 46; c.lifetime = .45; q.size = Vector2(.05, .05); c.spread = 70; c.direction = Vector3(.2, .8, .4); c.initial_velocity_min = 2.; c.initial_velocity_max = 6.5; c.gravity = Vector3(0, -11, 0); m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; cr.set_color(0, Color(1., .85, .5)); cr.set_color(1, Color(1., .3, .05, 0))
	else: c.amount = 34; c.lifetime = 1.3; q.size = Vector2(.9, .9); c.spread = 90; c.direction = Vector3(0, .4, 0); c.flatness = .7; c.initial_velocity_min = .8; c.initial_velocity_max = 3.4; c.damping_min = 2.; c.damping_max = 4.; c.gravity = Vector3(0, .3, 0); c.scale_amount_min = .5; c.scale_amount_max = 1.5; cr.set_color(0, Color(.42, .34, .26, .42)); cr.set_color(1, Color(.4, .33, .26, 0))
	r.add_child(c); c.emitting = true
	if tipo == 'faisca': var l := OmniLight3D.new(); l.position = p; l.light_color = Color(1., .7, .4); l.light_energy = 2.4; l.omni_range = 3.2; r.add_child(l); l.set_meta('morre', .14); l.add_to_group('clarao')
## roteiro: ator -> [segundo, movimento, x, z, quem encara]; entre duas linhas ele anda; a velocidade do passo sai da distância
var ROT := {
	'her': [[0., 'correr', -5.0, 6.2, 'os1'], [1.45, 'golpe1', -.35, 1.75, 'os1'], [2.35, 'golpe2', -.3, 1.7, 'os1'], [3.25, 'parado', -.3, 1.7, 'car'], [3.6, 'girar', -.3, 1.7, 'car'], [4.72, 'golpe3', .1, 1.35, 'car'], [5.82, 'parado', .1, 1.35, 'car'], [6.93, 'dano', .1, 1.35, 'car'], [7.42, 'parado', -.35, 1.75, 'fer'], [8.0, 'golpe2', -.35, 1.75, 'fer'], [8.9, 'golpe3', -.35, 1.75, 'fer'], [10., 'parado', -.35, 1.75, 'car']],
	'car': [[0., 'andar', 5.6, -3.4, 'her'], [3.15, 'golpe1', 2.1, -.55, 'her'], [4.06, 'dano', 2.1, -.55, 'her'], [4.66, 'parado', 2.25, -.7, 'her'], [5.22, 'dano', 2.25, -.7, 'her'], [5.9, 'golpe2', 2.25, -.7, 'her'], [7.65, 'parado', 2.25, -.7, 'her'], [8.7, 'golpe1', 2.25, -.7, 'her'], [10.3, 'parado', 2.25, -.7, 'her']],
	'os1': [[0., 'andar', 2.5, 3.5, 'her'], [1.5, 'parado', 1.0, 2.1, 'her'], [1.8, 'dano', 1.0, 2.1, 'her'], [2.34, 'parado', 1.1, 2.15, 'her'], [2.66, 'morrer', 1.1, 2.15, 'her']],
	'os2': [[0., 'andar', 4.9, 4.7, 'her'], [5.2, 'parado', 3.2, 2.5, 'her'], [6.2, 'golpe2', 3.2, 2.5, 'her'], [7.5, 'parado', 3.2, 2.5, 'her']],
	'fer': [[0., 'parado', -5.2, .6, 'her'], [2.6, 'invocar', -5.2, .6, 'her'], [4.55, 'parado', -5.2, .6, 'her'], [6.7, 'correr', -5.2, .6, 'her'], [7.6, 'golpe2', -2.6, 1.1, 'her'], [8.33, 'dano', -2.0, 1.4, 'her'], [8.88, 'parado', -2.2, 1.35, 'her'], [9.38, 'morrer', -2.2, 1.35, 'her']],
	'vid': [[0., 'parado', -2.3, -1.9, 'her'], [.7, 'conjurar', -2.3, -1.9, 'her'], [2.1, 'parado', -2.3, -1.9, 'her'], [3.5, 'golpe2', -2.3, -1.9, 'her'], [4.7, 'parado', -2.3, -1.9, 'her'], [5.9, 'conjurar', -2.3, -1.9, 'her'], [7.3, 'parado', -2.3, -1.9, 'her'], [8.6, 'invocar', -2.3, -1.9, 'her']]}
var BATE := [[1.81, 'faisca', 'os1', 1.2], [2.67, 'faisca', 'os1', 1.2], [4.04, 'faisca', 'car', 1.5], [5.2, 'faisca', 'car', 1.4], [6.92, 'poeira', 'her', .1], [8.32, 'faisca', 'fer', 1.], [9.38, 'faisca', 'fer', .9], [9.56, 'poeira', 'her', .1], [9.95, 'poeira', 'fer', .1]]
func filma() -> void:
	var t0 := float(A.filme) - .001; var t := -1. / 30.; var fim := t0 + float(A.get('dura', '4')); var at := {'her': heroi, 'car': fera, 'os1': bando[0], 'os2': bando[1], 'fer': bando[2], 'vid': bando[3]}; var ind := {}; var pas := {}; var dt := 1. / 30.; var treme := 0.
	for n: String in at:
		ind[n] = -1; var ap := ap_de(at[n]); ap.playback_process_mode = AnimationPlayer.ANIMATION_PROCESS_MANUAL
		for q in ['andar', 'correr']: pas[n + q] = passada(at[n], q)
		for q in ['parado', 'correr', 'andar']: if ap.has_animation(q): ap.get_animation(q).loop_mode = Animation.LOOP_LINEAR
		ap.play('parado')
	if t0 < .1: print('passadas ', pas)
	while t < fim:
		t += dt
		for n: String in at:
			var b: Node3D = at[n]; var R: Array = ROT[n]; var i: int = ind[n]; var novo := false
			while i + 1 < R.size() and R[i + 1][0] <= t + .0001: i += 1; novo = true
			ind[n] = i; var q: Array = R[i]; var pr: Array = R[mini(i + 1, R.size() - 1)]; var p0 := Vector2(q[2], q[3]); var p1 := Vector2(pr[2], pr[3]); var D: float = maxf(.01, pr[0] - q[0]); var u := clampf((t - q[0]) / D, 0, 1); var anda: bool = q[1] in ['andar', 'correr']
			var p := p0.lerp(p1, u if anda else suave(0., 1., u)); b.position = Vector3(p.x, alt(p.x, p.y), p.y); var v := 1.
			if anda: v = p0.distance_to(p1) / D / pas[n + q[1]]
			if novo: toca(b, q[1], v, true)
			var alvo: Vector3 = at[q[4]].position; var df := Vector2(p1.x - p0.x, p1.y - p0.y) if anda and u < .85 else Vector2(alvo.x - p.x, alvo.z - p.y)
			if q[1] != 'morrer': b.rotation.y = lerp_angle(b.rotation.y, atan2(df.x, df.y), 1. if t < .02 else .24)
			ap_de(b).advance(dt)
		for e: Array in BATE:
			if absf(e[0] - t) < dt * .51 and t >= t0 - .6: var a: Node3D = at[e[2]]; var c: Vector3 = a.position if e[2] != 'her' else heroi.position.lerp(fera.position, .35); estouro(c + Vector3(0, e[3], 0), e[1]); treme = .11 if e[1] == 'poeira' else .045
		for l in get_nodes_in_group('clarao'): l.set_meta('morre', l.get_meta('morre') - dt); if l.get_meta('morre') <= 0: l.queue_free()
		var al := heroi.position.lerp(Vector3(.3, 0, .6), .6) + Vector3(0, .95, 0); var d := lerpf(12.5, float(A.get('dist', '8.8')), suave(.6, 3.2, t)); var el := deg_to_rad(lerpf(44., 38., suave(1., 4., t))); var az := deg_to_rad(45. - 5. * sin(t * .35)); treme *= .86; al += Vector3(sin(t * 71.), cos(t * 83.), sin(t * 59.)) * treme
		cam.look_at_from_position(al + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * d, al); luzh.position = heroi.position + Vector3(.3, 2.7, .8)
		if t >= t0: await process_frame
