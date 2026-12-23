extends Node3D
# ESTÚDIO: fotografa modelos com luz de estúdio. ARQ="a.glb;b.glb" SAIDA=pasta [ANG=graus] [ALVO=altura] [DIST=m] [ANIM=nome,t]
func _ready()->void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH); RenderingServer.directional_shadow_atlas_set_size(4096,true)
	var env:=Environment.new(); env.background_mode=Environment.BG_COLOR; env.background_color=Color("#3a3f47"); var sky:=Sky.new(); var pm:=ProceduralSkyMaterial.new(); pm.sky_top_color=Color("#8fa6c4"); pm.sky_horizon_color=Color("#d8d4cc"); pm.ground_bottom_color=Color("#4a433c"); pm.ground_horizon_color=Color("#a59c90"); sky.sky_material=pm; env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy=.7; env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode=Environment.TONE_MAPPER_FILMIC; env.tonemap_white=4; env.ssao_enabled=true; env.ssao_radius=.35; env.ssao_intensity=2.2; env.glow_enabled=true; env.glow_intensity=.4
	var we:=WorldEnvironment.new(); we.environment=env; add_child(we)
	for q in[[Vector3(-38,-38,0),"#fff0dc",1.7,true],[Vector3(-20,130,0),"#a8c4ff",.8,false]]: var l:=DirectionalLight3D.new(); l.rotation_degrees=q[0]; l.light_color=Color(q[1]); l.light_energy=q[2]; l.shadow_enabled=q[3]; l.directional_shadow_max_distance=12; l.light_angular_distance=.4; l.shadow_normal_bias=2.5; l.shadow_bias=.04; add_child(l)
	var ch:=MeshInstance3D.new(); var pl:=PlaneMesh.new(); pl.size=Vector2(90,90); ch.mesh=pl; var cm:=StandardMaterial3D.new(); cm.albedo_color=Color("#4a4d52"); cm.roughness=.9; ch.material_override=cm; add_child(ch)
	var A:=OS.get_environment("ARQ").split(";"); var esp:=float(OS.get_environment("ESP")) if OS.get_environment("ESP") else 1.05; var ang:=float(OS.get_environment("ANG")); var k:=0
	for a in A:
		var d:=GLTFDocument.new(); var st:=GLTFState.new(); if d.append_from_file(a,st)!=OK: print("não abriu ",a); continue
		var n:=d.generate_scene(st); add_child(n); n.position.x=(k-(A.size()-1)*.5)*esp; n.rotation_degrees.y=ang; k+=1
		for m in n.find_children("*","MeshInstance3D",true,false):
			var q0=m.mesh.surface_get_material(0); if q0 and q0.resource_name.begins_with("elyndra"): m.material_override=Pecas3D.material()
			else: Real3D.vestir(m)
		var an:=OS.get_environment("ANIM")
		if an!="":
			var q:=an.split(","); var g=load("res://cliente/mundo3d/esqueletos.gd"); var d2:=GLTFDocument.new(); var s2:=GLTFState.new(); d2.append_from_file(OS.get_environment("LIB"),s2); var c2:=d2.generate_scene(s2); var lib=g.biblioteca(c2,{}); var esq:Skeleton3D=g.corpo(n).esq; var ap:=AnimationPlayer.new(); esq.get_parent().add_child(ap); ap.root_node=ap.get_path_to(esq.get_parent()); ap.add_animation_library("",lib)
			var nm:=q[(k-1)%(q.size()-1)] if q.size()>2 else q[0]; if ap.has_animation(nm): ap.play(nm); ap.seek(float(q[-1])*ap.current_animation_length,true); ap.pause()
	var cam:=Camera3D.new(); var al:=float(OS.get_environment("ALVO")) if OS.get_environment("ALVO") else .92; var di:=float(OS.get_environment("DIST")) if OS.get_environment("DIST") else 3.6; var al2:=float(OS.get_environment("CIMA")) if OS.get_environment("CIMA") else .25; cam.fov=32; add_child(cam); cam.look_at_from_position(Vector3(0,al+al2*di*.5,di),Vector3(0,al,0)); get_viewport().msaa_3d=Viewport.MSAA_4X
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SAIDA"),.93); get_tree().quit()
