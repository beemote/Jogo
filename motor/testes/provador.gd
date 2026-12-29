extends SceneTree
## Provador: gente vestida lado a lado, na luz do jogo. -- saida=x.png L="tipo:conjunto:arma:anim:t:az;..." passo=1.6 dist=6 alvo=.95 el=16
## tipo = placa|couro|pano|nu ou o nome de uma criatura; conjunto = a..f
var A := {"L": "placa:a::parado:0:0", "passo": "1.5", "dist": "6", "alvo": ".95", "el": "14", "fov": "26", "saida": "", "alt": "900", "col": "6", "capa": "1", "nivel": "3"}
func _init() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.split("=", true, 1); if p.size() == 2: A[p[0]] = p[1]
	vai.call_deferred()
func vai() -> void:
	await process_frame; var Pecas = load("res://scripts/pecas.gd"); var Jogador = load("res://scripts/jogador.gd")
	var L: PackedStringArray = A.L.split(";"); var col := mini(int(A.col), L.size()); var alt := int(A.alt); var larg := int(alt * float(A.passo) / (2.0 * tan(deg_to_rad(float(A.fov) * 0.5)) * float(A.dist))); var lin := ceili(L.size() / float(col)); var F := Image.create(larg * col, alt * lin, false, Image.FORMAT_RGB8)
	var sv := SubViewport.new(); sv.size = Vector2i(larg, alt); sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(sv)
	var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; sv.add_child(w); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.20, 0.20, 0.19); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(.38, .46, .58); pm.sky_horizon_color = Color(.80, .76, .68); pm.ground_horizon_color = Color(.34, .30, .24); pm.ground_bottom_color = Color(.14, .12, .10); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.55; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 1.6
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, -40, 0); s.light_color = Color(1, .90, .76); s.light_energy = 1.25; s.shadow_enabled = true; s.directional_shadow_max_distance = 20; sv.add_child(s); var ch := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(40, 40); ch.mesh = pl; var cm := StandardMaterial3D.new(); cm.albedo_color = Color(.24, .22, .18); cm.roughness = 1; ch.material_override = cm; sv.add_child(ch)
	if A.has("ceu"):   # céu azul e piso de lajota, para comparar com a referência
		e.background_mode = Environment.BG_SKY; pm.sky_top_color = Color(.12, .42, .78); pm.sky_horizon_color = Color(.55, .82, .92); pm.sky_curve = 0.25; pm.ground_horizon_color = Color(.20, .25, .36); pm.ground_bottom_color = Color(.14, .17, .26); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.72, .72, .80); e.ambient_light_energy = 0.56; s.light_color = Color(1, .94, .86); s.light_energy = 0.70; s.rotation_degrees = Vector3(-52, 38, 0)
		var sh := Shader.new(); sh.code = "shader_type spatial; varying vec3 p; void vertex(){p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;} void fragment(){vec2 q = p.xz * 0.9; vec2 c = floor(q); vec2 f = fract(q * 4.0); float g = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)); ALBEDO = mix(vec3(.150, .175, .235), vec3(.180, .208, .270), mod(c.x + c.y, 2.0)) * mix(1.18, 1.0, smoothstep(.0, .05, g)); ROUGHNESS = .95; SPECULAR = .2;}"; var sm := ShaderMaterial.new(); sm.shader = sh; ch.material_override = sm; pl.size = Vector2(200, 200)
	var cam := Camera3D.new(); sv.add_child(cam); cam.fov = float(A.fov); var el := deg_to_rad(float(A.el)); var al := Vector3(0, float(A.alvo), 0); cam.look_at_from_position(al + Vector3(0, sin(el), cos(el)) * float(A.dist), al); cam.current = true
	for i in L.size():
		var q: PackedStringArray = L[i].split(":"); while q.size() < 6: q.append("")
		var n := Node3D.new(); sv.add_child(n); n.rotation.y = deg_to_rad(float(q[5])); var c: Node3D
		if q[0] in ["placa", "couro", "pano", "nu"]:
			c = Pecas.cena("gente").instantiate(); n.add_child(c); var eq := {}; var suf := "" if q[1] in ["a", ""] else "_" + q[1]; var t := int(A.nivel)
			if q[0] != "nu": for k in ["cabeca", "peito", "pes"]: if not (q[1] + "!" in A.L and k == "cabeca"): eq[k] = {"id": k + "_" + q[0] + suf, "t": t}
			if A.capa == "1" and q[0] != "nu": eq["capa"] = {"id": "capa", "t": t}
			if q[2] != "": eq["arma"] = {"id": q[2], "t": t}
			if A.has("sem"): for k in A.sem.split(","): eq.erase(k)
			Jogador.pinta(c, {"cabelo": ["cabelo_curto", "cabelo_longo", "cabelo_coque"][i % 3], "cor_cabelo": i % 8, "barba": i % 3 == 0, "pele": [1, 2, 1, 3, 0, 4][i % 6]}, eq); Jogador.arma(c.find_children("*", "Skeleton3D", true, false)[0], eq, {})
		elif q[0].begins_with("x."): c = Pecas.inst(q[0].substr(2)); n.add_child(c); RenderingServer.global_shader_parameter_set("tom", Vector3.ONE); RenderingServer.global_shader_parameter_set("jogador_pos", Vector3(0, 0, 200)); for k in 4: await process_frame
		else: c = Pecas.cena(q[0]).instantiate(); n.add_child(c); Pecas.veste(c, Color.WHITE)
		if q.size() > 6 and q[6] != "":   # montado: tipo:conj:arma:montado:t:az:montaria
			var mt: Node3D = Pecas.cena(q[6]).instantiate(); n.add_child(mt); Pecas.veste(mt, Color.WHITE); Pecas.anima(mt).play("parado"); var As: Array = load("res://scripts/itens.gd").ASSENTO.get(q[6], [0.36, -0.02]); c.position = Vector3(0, As[0], As[1])
		var a: AnimationPlayer = null if q[0].begins_with("x.") else Pecas.anima(c); if a and q[3] != "" and a.has_animation(q[3]): a.play(q[3]); a.seek(float(q[4]), true); a.pause()
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); F.blit_rect(im, Rect2i(0, 0, larg, alt), Vector2i(larg * (i % col), alt * (i / col))); n.queue_free(); await process_frame
	F.save_png(A.saida); quit()
