extends Node3D
# FOTOS DOS MOVIMENTOS (estúdio): QUEM="id,id" · MOVE="anda:4.4,golpe:attack:0,curva:7,pose:falando" · QUADROS=8 · PASSO=.08 · GIRO=70 · SAIDA=arquivo.jpg
func _ready()->void:
	get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED; await get_tree().process_frame
	var Q:=OS.get_environment("QUEM").split(","); var M:=OS.get_environment("MOVE").split(","); var n:=int(OS.get_environment("QUADROS")) if OS.has_environment("QUADROS") else 8; var ps:=float(OS.get_environment("PASSO")) if OS.has_environment("PASSO") else .08; var gi:=float(OS.get_environment("GIRO")) if OS.has_environment("GIRO") else 70.0
	var e:=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color("7d8a78"); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color("c8d4f0"); e.environment.ambient_light_energy=.42; e.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC; add_child(e)
	var s:=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-46,-40,0); s.light_color=Color("fff0d8"); s.light_energy=1.0; s.shadow_enabled=true; s.directional_shadow_max_distance=30; add_child(s)
	var ch:=MeshInstance3D.new(); var pm:=PlaneMesh.new(); pm.size=Vector2(400,400); ch.mesh=pm; var m:=ShaderMaterial.new(); m.shader=Shader.new(); m.shader.code="shader_type spatial; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; } void fragment(){ vec2 g=step(.5,fract(w.xz*.5)); ALBEDO=mix(vec3(.10,.13,.07),vec3(.13,.16,.09),abs(g.x-g.y)); ROUGHNESS=1.; }"; ch.material_override=m; add_child(ch)
	var c:=Camera3D.new(); add_child(c); c.fov=26; var alto:=float(OS.get_environment("ALTO")) if OS.has_environment("ALTO") else 12.0; var dist:=float(OS.get_environment("DIST")) if OS.has_environment("DIST") else 6.4; var alvo:=float(OS.get_environment("ALVO")) if OS.has_environment("ALVO") else 1.0; c.make_current()
	var tam:=Vector2(get_viewport().get_texture().get_size()); var F:=Image.create(int(tam.x)*n,int(tam.y)*M.size()*Q.size(),false,Image.FORMAT_RGB8); var lin:=0
	for q in Q:
		for mv in M:
			var p:=mv.split(":"); var a:=Ator3D.new(); a.guiado=true; add_child(a); a.montar(q); var v:=float(p[1]) if p[0] in ["anda","curva"] else float(p[2]) if p.size()>2 else 0.0; var g:=deg_to_rad(0); a.virar(g,0,true); var d:=1.0/60.0; var pos:=Vector3.ZERO
			a.tocar(("run" if v>4.6 else "walk") if v>0 else "idle")
			var passos:=int(ps/d); var col:=0
			for i in 100+passos*n:
				if p[0]=="curva" and i>=100: g+=d*2.6
				if i==100: if p[0]=="golpe": a.tocar(p[1],.5,true)
				if i==20: if p[0]=="pose": a.tocar(p[1],1,true)
				if p[0]=="para" and i==102: v=0
				pos+=Vector3(sin(g),0,cos(g))*v*d; a.position=pos; a.virar(g,d); a.mexer(d)
				if a.cv==null and a.ap: a.ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; a.ap.advance(d)
				if i>=100 and (i-100)%passos==0:
					var y:=deg_to_rad(gi)+(0.0 if p[0]!="curva" else 0.0); var b:=Basis(Vector3.UP,y)*Basis(Vector3.RIGHT,-deg_to_rad(alto)); c.global_transform=Transform3D(b,pos+Vector3(0,alvo,0)+b*Vector3(0,0,dist)); 
					await get_tree().process_frame; await RenderingServer.frame_post_draw
					var im:=get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); F.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(col*int(tam.x),lin*int(tam.y))); col+=1
			a.queue_free(); lin+=1
	F.save_jpg(OS.get_environment("SAIDA"),.9); print("pronto"); get_tree().quit()
