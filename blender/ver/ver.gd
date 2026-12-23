extends Node3D
# Folha de conferência dos modelos: godot --path blender/ver -- arquivo.glb saida.png [colunas] [filtro]
func _ready():
	var a:=OS.get_cmdline_user_args(); var sh:=ShaderMaterial.new(); var s:=Shader.new(); s.code=FileAccess.get_file_as_string("res://../../cliente/mundo3d/modelo.gdshader" if false else ProjectSettings.globalize_path("res://")+"../../cliente/mundo3d/modelo.gdshader"); sh.shader=s
	var e:=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color("7fae5a"); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color("c8d4f0"); e.environment.ambient_light_energy=.6; add_child(e)
	var sol:=DirectionalLight3D.new(); sol.rotation_degrees=Vector3(-48,38,0); sol.light_color=Color("fff0d8"); sol.light_energy=.95; add_child(sol)
	var cam:=Camera3D.new(); add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.rotation_degrees=Vector3(-28,0,0); cam.far=300
	var vp:=get_viewport(); (vp as Window).size=Vector2i(1800,1200); 
	var i:=0
	while i+1<a.size():
		var ps:=a[i].split("#"); var g:=GLTFDocument.new(); var st:=GLTFState.new(); g.append_from_file(ps[0],st); var r:=g.generate_scene(st); var L:=[]
		for n in r.find_children("*","MeshInstance3D",true,false): if ps.size()<2 or RegEx.create_from_string(ps[1]).search(n.name): L.append(n)
		var pag:=0; var por:=54; var cols:=9; var ls:=6
		if L.size()<=12: por=12; cols=4; ls=3
		elif L.size()<=24: por=24; cols=6; ls=4
		while pag*por<L.size():
			var no:=Node3D.new(); add_child(no); var tl:=CanvasLayer.new(); no.add_child(tl)
			for k in range(por):
				if pag*por+k>=L.size(): break
				var m:MeshInstance3D=(L[pag*por+k] as MeshInstance3D).duplicate(); m.material_override=sh; var bb:=m.mesh.get_aabb(); var t:=maxf(maxf(bb.size.x,bb.size.y*.95+bb.size.z*.5),.05)
				var p:=Node3D.new(); no.add_child(p); var c:=k%cols; var l:=k/cols; var W:=1.5; var H:=1.0
				var u:=cam.basis.y; var x:=cam.basis.x; p.position=x*((c-(cols-1)/2.0)*W)+u*(((ls-1)/2.0-l)*H*1.5); p.scale=Vector3.ONE*(1.3/t); m.position=-bb.get_center(); p.add_child(m)
				var lb:=Label.new(); lb.text=String(m.name).replace("OBJ_","").replace("_v01","")+" %.1f"%bb.size.y; lb.add_theme_font_size_override("font_size",13); lb.add_theme_color_override("font_color",Color.BLACK); lb.position=Vector2(1800.0/cols*c+4,1200.0/ls*l+1); tl.add_child(lb)
			cam.size=ls*1.5; cam.position=cam.basis.z*60
			for q in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg(a[i+1]+("_%d.jpg"%pag),.86); no.queue_free(); pag+=1
		r.queue_free(); i+=2
	get_tree().quit()
