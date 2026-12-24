extends Node
## Estúdio de treino: refaz a cena de cada vídeo de referência e grava os mesmos quadros, para pôr lado a lado.
## -- --n=1 --q=541,556 --out=pasta [--passo=2 --de= --ate=] [--w=576]
var A := {}
func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void: call_deferred("_vai")
func _vai() -> void:
	var out := arg("out"); DirAccess.make_dir_recursive_absolute(out)
	for n in arg("n", "1").split(","):
		var E: Dictionary = Supremas.CENA[int(n)]; var W := int(arg("w", "576")); var H := int(W * (E.y1 - E.y0) / 576.0)
		var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var R := Node3D.new(); vp.add_child(R)
		var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(E.fundo); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(E.amb); e.ambient_light_energy = E.ambe
		e.glow_enabled = true; e.glow_intensity = E.get("glow", 0.9); e.glow_bloom = 0.04; e.glow_hdr_threshold = 0.85; e.glow_hdr_scale = 1.4; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; for k in 7: e.set_glow_level(k, 1.0 if k in [1, 2, 3, 4] else 0.0)
		we.environment = e; R.add_child(we)
		var ca := Camera3D.new(); R.add_child(ca); ca.position = Vector3(0, E.alt, 0); ca.rotation_degrees = Vector3(-E.pitch, 0, 0); ca.fov = E.fov; ca.far = 300; ca.current = true
		var ch := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); ch.mesh = pm; var cm := ShaderMaterial.new(); cm.shader = load("res://testes/piso.gdshader"); cm.set_shader_parameter("ruido", Supremo.RU); for k in E.piso: cm.set_shader_parameter(k, Color(E.piso[k]) if E.piso[k] is String else E.piso[k])
		ch.material_override = cm; R.add_child(ch)
		for l in E.luzes: var o := OmniLight3D.new(); o.position = l[0]; o.light_color = Color(l[1]); o.light_energy = l[2]; o.omni_range = l[3]; o.light_specular = l[4]; o.shadow_enabled = false; R.add_child(o)
		var S := Supremo.new(); R.add_child(S); S.position = E.org; S.rotation.y = E.giro; S.scale = Vector3.ONE * E.get("es", 1.0); S.perto = Vector3(0, 0, 1).rotated(Vector3.UP, -E.giro); Supremas.monta(S, int(n))
		var gente = Pecas.cena("gente").instantiate(); R.add_child(gente); gente.position = E.org; gente.rotation.y = E.giro; gente.scale = Vector3.ONE * E.get("eh", 1.0); var eq = {"arma": {"id": E.arma, "t": 5}, "capa": {"id": "capa", "t": 5}}
		for q in ["cabeca", "peito", "pes"]: eq[q] = {"id": q + "_" + E.roupa, "t": 5}
		Jogador.pinta(gente, {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": false, "pele": 1}, eq); Jogador.arma(gente.find_children("*", "Skeleton3D", true, false)[0], eq, {}); var an := Pecas.anima(gente); an.play("parado")
		var bs := []
		for a in E.alvos: var b = Pecas.cena("gente" if a[0] == "bandido" else a[0]).instantiate(); R.add_child(b); b.position = a[1]; b.scale = Vector3.ONE * a[2]; b.look_at_from_position(a[1], E.org, Vector3.UP, true); b.scale = Vector3.ONE * a[2]; _veste(b, a[0]); Pecas.anima(b).play("parado"); bs.append(b)
		var qs := []; if arg("q") != "": for x in arg("q").split(","): qs.append(int(x))
		else: qs = range(int(arg("de", str(int(S.F0)))), int(arg("ate", str(int(S.F1)))), int(arg("passo", "1")))
		var foco: Vector3 = E.org + Vector3(0, 0, E.get("foco", 0.0)).rotated(Vector3.UP, E.giro)
		for q in qs:
			S.vai(q); _pose(an, E, q)
			if E.has("cam"):   # quadro, distância, inclinação, altura e lado para onde olha
				var k := []; for j in range(1, 5): k.append(Supremo.val(E.cam.map(func(x): return [x[0], x[j]]), q))
				ca.rotation_degrees = Vector3(-k[1], 0, 0); ca.position = foco + Vector3(k[3], k[2], 0) + ca.basis.z * k[0]
			if E.has("voa"): gente.position = E.org + Vector3(0, Supremo.val(E.voa, q), 0) if q < 816 else E.org + E.get("cai", Vector3(0, 0, 4.6))
			if E.has("sobe"):
				for j in bs.size(): bs[j].position.y = float(Supremo.val(E.sobe, q)) * (0.7 + 0.3 * (j % 3)); bs[j].rotation.x = -1.2 * minf(bs[j].position.y, 1.0)
			for h in E.get("some", []): if q >= h[0]: for b in bs: b.visible = h[1]
			for j in bs.size(): if E.alvos[j].size() > 3: bs[j].visible = q >= E.alvos[j][3] and q < E.alvos[j][4]
			await get_tree().process_frame; await get_tree().process_frame; RenderingServer.force_draw(); var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("%s/%04d.png" % [out, q])
		vp.queue_free()
	get_tree().quit()
func _pose(an: AnimationPlayer, E: Dictionary, q: int) -> void:
	var x = null; for p in E.poses: if q >= p[0]: x = p
	if x == null: return
	if an.current_animation != x[1]: an.play(x[1])
	an.seek(clampf((q - x[0]) / 30.0 * x[2], 0, an.current_animation_length - 0.01), true); an.speed_scale = 0

func _veste(b: Node, n: String) -> void:
	if n != "bandido": Pecas.veste(b, Color(0.8, 0.8, 0.85)); return
	Jogador.pinta(b, {"cabelo": "cabelo_curto", "cor_cabelo": 0, "barba": false, "pele": 2}, {"peito": {"id": "peito_couro", "t": 3}, "pes": {"id": "pes_couro", "t": 3}, "cabeca": {"id": "cabeca_couro", "t": 3}})
