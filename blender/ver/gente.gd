extends Node3D
# Conferência dos personagens: -- gente saida anim[@tempo] regex [giro]
func _ready():
	var a:=OS.get_cmdline_user_args(); var raiz:=ProjectSettings.globalize_path("res://")+"../../"; var E=load(raiz+"cliente/mundo3d/esqueletos.gd")
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(raiz+"dados/personagens3d.json")); var sh:=ShaderMaterial.new(); var s:=Shader.new(); s.code=FileAccess.get_file_as_string(raiz+"cliente/mundo3d/modelo.gdshader"); sh.shader=s
	var e:=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color("7fae5a"); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color("c8d4f0"); e.environment.ambient_light_energy=.6; add_child(e)
	var sol:=DirectionalLight3D.new(); sol.rotation_degrees=Vector3(-48,38,0); sol.light_color=Color("fff0d8"); sol.light_energy=.95; add_child(sol)
	var cam:=Camera3D.new(); add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.rotation_degrees=Vector3(-22,0,0); cam.far=300; (get_viewport() as Window).size=Vector2i(1800,1200)
	var libs:={}; var re:=RegEx.create_from_string(a[3]); var L:=[]; var mult:=a[2].split(",")
	for k in d.personagens: if d.personagens[k]!=null and re.search(k): for q in mult: L.append([k,q])
	var cols:=10; var ls:=5
	if L.size()<=15: cols=5; ls=3
	elif L.size()<=28: cols=7; ls=4
	var por:=cols*ls; var pag:=0; var giro:=float(a[4]) if a.size()>4 else 25.0
	while pag*por<L.size():
		var no:=Node3D.new(); add_child(no); var tl:=CanvasLayer.new(); no.add_child(tl)
		for k in por:
			if pag*por+k>=L.size(): break
			var id:String=L[pag*por+k][0]; var p:Dictionary=d.personagens[id]; var g:=GLTFDocument.new(); var st:=GLTFState.new(); g.append_from_file(raiz+"assets/modelos/chars/"+id+".glb",st); var c:Node3D=g.generate_scene(st)
			if not libs.has(p.fam): var g2:=GLTFDocument.new(); var s2:=GLTFState.new(); g2.append_from_file(raiz+"assets/modelos/anim/"+p.fam+".glb",s2); libs[p.fam]=E.biblioteca(g2.generate_scene(s2),d.familias[p.fam])
			var cc:Dictionary=E.corpo(c); cc.malha.material_override=sh; var bb:AABB=cc.malha.mesh.get_aabb(); var t:=maxf(maxf(bb.size.x*.95,bb.size.y),bb.size.z*.8); var po:=Node3D.new(); no.add_child(po); po.add_child(c)
			var u:=cam.basis.y; po.position=cam.basis.x*((k%cols-(cols-1)/2.0)*1.5*1.5*ls*1.0/cols*1.0)+u*(((ls-1)/2.0-k/cols)*1.5-.62); po.scale=Vector3.ONE*(1.05/t); po.rotation_degrees.y=giro
			var ap:=AnimationPlayer.new(); cc.esq.get_parent().add_child(ap); ap.root_node=ap.get_path_to(cc.esq.get_parent()); ap.add_animation_library("",libs[p.fam])
			var q:PackedStringArray=String(L[pag*por+k][1]).split("@"); var an:String=p.get("anim",{}).get(q[0],q[0]); if ap.has_animation(an): ap.play(an); ap.seek(ap.get_animation(an).length*(float(q[1]) if q.size()>1 else 0.0),true); ap.pause()
			var lb:=Label.new(); lb.text=id.replace("_v01","").replace("CHR_","")+(" "+q[0] if mult.size()>1 else ""); lb.add_theme_font_size_override("font_size",12); lb.add_theme_color_override("font_color",Color.BLACK); lb.position=Vector2(1800.0/cols*(k%cols)+3,1200.0/ls*(k/cols)+1); tl.add_child(lb)
		cam.size=ls*1.5; cam.position=cam.basis.z*60
		for q in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[1]+"_%d.jpg"%pag,.86); no.queue_free(); pag+=1
	get_tree().quit()
