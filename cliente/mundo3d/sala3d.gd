extends RefCounted
class_name Sala3D
# UM PRÉDIO POR DENTRO EM 3D: piso com as cores do mapa original (assets/chao/salas/<sala>.png), paredes modeladas no Blender em volta de
# onde se anda (a grade "solid": '#' = parede) e os móveis no lugar. As paredes do sul são baixas para a câmera ver dentro.
# Estilo e cores: dados/mundo3d.json → salas. As regras da sala (colisão, saída, escada, NPC) continuam em cliente/mundo/sala.gd.

static func fazer(s:Sala)->Node3D:
	if not Vista.pronto(): return null
	var no:=Node3D.new(); no.name="Sala3D"; no.position=Vector3(s.global_position.x/32,0,s.global_position.y/32); Vista.raiz.add_child(no)
	var C:=Terreno3D.cfg("salas"); var r:=s.sala; var w:=int(r.get("w",10)); var h:=int(r.get("h",10)); var base:=s.chave.trim_suffix("_v1").trim_suffix("_v2").trim_suffix("_2").trim_suffix("_3").trim_suffix("_4").trim_suffix("_oval"); var fora:bool=base in C.get("fora",[])
	var cores:Dictionary=Dados.obter("chao3d").get("sala",{}); var est:=str(C.estilo.get(base,"pedra")); var g:=[]   # grade: true = parede
	for j in h:
		var l:=[]
		for i in w: l.append(_solido(s,i,j,w,h))
		g.append(l)
	no.set_meta("grade",g)
	var P:=func(i:int,j:int)->bool: return i<0 or j<0 or i>=w or j>=h or g[j][i]
	var cp=cores.get(s.chave,cores.get(s.chave+"_wall",[170,160,150])); var cor:=Color8(int(cp[0]),int(cp[1]),int(cp[2])); cor=Color.from_hsv(cor.h,cor.s,clampf(cor.v*1.12,.5,.92)); if est=="magica": cor=Color("6a86c8")
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)   # piso
	for j in h:
		for i in w:
			if g[j][i] and not fora and not (not P.call(i-1,j) or not P.call(i+1,j) or not P.call(i,j-1) or not P.call(i,j+1)): continue
			Terreno3D._quad(st,Vector3(i,0,j),Vector3(i+1,0,j),Vector3(i,0,j+1),Vector3(i+1,0,j+1),Vector2(float(i)/w,float(j)/h),Vector2(float(i+1)/w,float(j)/h),Vector2(float(i)/w,float(j+1)/h),Vector2(float(i+1)/w,float(j+1)/h))
	var mi:=MeshInstance3D.new(); mi.mesh=st.commit(); var mt:=ShaderMaterial.new(); mt.shader=load("res://cliente/mundo3d/piso.gdshader"); var cam:="res://assets/chao/salas/%s.png"%s.chave
	if ResourceLoader.exists(cam): mt.set_shader_parameter("tex",load(cam))
	else:
		var cf=cores.get(s.chave+"_floor",[150,130,110]); var im:=Image.create(w*4,h*4,false,Image.FORMAT_RGB8)
		for y in h*4: for x in w*4: im.set_pixel(x,y,Color8(int(cf[0]),int(cf[1]),int(cf[2])).darkened(.10 if (x%4==0 or y%4==0) else 0.0))
		mt.set_shader_parameter("tex",ImageTexture.create_from_image(im))
	mt.set_shader_parameter("grao",Pecas3D.grao()); mt.set_shader_parameter("riscos",Vista.riscos.get_texture()); mi.material_override=mt; no.add_child(mi)
	var inst:={}; var vit:bool=base in C.get("vitral",[]); var portas:=[]
	for l in r.get("links",[]): portas.append(Vector2(float(l.x),float(l.y))/32)
	for j in h:
		for i in w:
			if not g[j][i]: continue
			var c:=Vector3(i+.5,0,j+.5); var sul:bool=not P.call(i,j+1); var norte:bool=not P.call(i,j-1); var les:bool=not P.call(i+1,j); var oes:bool=not P.call(i-1,j); var diag:bool=not P.call(i+1,j+1) or not P.call(i-1,j+1)
			if fora:
				if sul or norte or les or oes or diag or ((i+j)%2==0): Terreno3D._por(inst,"moita_sala" if base=="acampamento" else "parede_baixa",Transform3D(Basis(Vector3.UP,float((i*7+j*3)%6)) if base=="acampamento" else Basis(),c),Color.WHITE if base=="acampamento" else cor)
				continue
			if not (sul or norte or les or oes or diag or not P.call(i+1,j-1) or not P.call(i-1,j-1)): continue
			var nome:="parede_%s_%d"%[est,(i*5+j*3)%2]
			if sul:
				Terreno3D._por(inst,nome,Transform3D(Basis(),c),cor); var perto:=false
				for p in portas: if absf(p.x-c.x)<1.3 and absf(p.y-c.z)<2.6: perto=true
				if not perto and (i%4==1) and not P.call(i,j+2): Terreno3D._por(inst,"vitral_sala" if vit else "janela_sala",Transform3D(Basis(),c+Vector3(0,.12,0)))
			elif les and not norte: Terreno3D._por(inst,nome,Transform3D(Basis(Vector3.UP,PI/2),c),cor.darkened(.05))
			elif oes and not norte: Terreno3D._por(inst,nome,Transform3D(Basis(Vector3.UP,-PI/2),c),cor.darkened(.05))
			elif norte: Terreno3D._por(inst,"parede_baixa",Transform3D(Basis(),c),cor)
			elif diag: Terreno3D._por(inst,nome,Transform3D(Basis(),c),cor)
			else: Terreno3D._por(inst,"parede_baixa",Transform3D(Basis(),c),cor)
	for l in r.get("links",[]):   # escadas e portas entre cômodos
		var p:=Vector3(float(l.x)/32,0,float(l.y)/32); var tx:=str(l.get("label","")).to_lower(); Terreno3D._por(inst,"porta_aberta" if l.get("at") else ("escada_sala" if "subir" in tx or "cima" in tx else "escada_desce"),Transform3D(Basis(),p+Vector3(0,0,-.35 if not l.get("at") else -.1)))
	if s.saida: Terreno3D._por(inst,"tapete_saida",Transform3D(Basis(),Vector3((float(s.saida.x0)+float(s.saida.x1))/64,.01,float(s.saida.y)/32-.1)))
	elif r.get("type")!="mapa": Terreno3D._por(inst,"tapete_saida",Transform3D(Basis(),Vector3(w/2.0,.01,h-.6)))
	for n in inst: no.add_child(Terreno3D._multi(n,inst[n],false))
	for q in [Vector3(w*.28,2.3,h*.45),Vector3(w*.72,2.3,h*.45),Vector3(w*.5,2.3,h*.75)]:   # lampiões da sala
		var o:=OmniLight3D.new(); o.position=q; o.omni_range=maxf(w,h)*.62; o.light_color=Color("ffd9a0"); o.light_energy=.32; o.omni_attenuation=1.1; no.add_child(o)
	return no

static func _solido(s:Sala,i:int,j:int,w:int,h:int)->bool:
	var sol:Array=s.sala.get("solid",[])
	if sol.size(): return j>=sol.size() or i>=str(sol[j]).length() or str(sol[j])[i]=="#"
	var linhas:=1 if s.sala.get("outdoor") else int(s.sala.get("wallRows",2)); return i==0 or i==w-1 or j<linhas or (j==h-1 and absf(i+.5-w/2.0)>1.0)

# um móvel (id do catálogo ou desenho do pacote): fica no chão, ou em cima da mesa que estiver embaixo dele
static func movel(no3:Node3D,id:String,x:float,y:float,esc:=1.0)->MeshInstance3D:
	if no3==null: return null
	var n:=Pecas3D.criar(id)
	if n==null: return null
	n.position=Vector3(x/32,0,y/32); n.set_meta("movel",id)
	if id in Dados.obter("salas3d").get("parede",[]) and no3.has_meta("grade"):   # pendurado: vai para a parede que está atrás dele
		var g:Array=no3.get_meta("grade"); var i:=clampi(int(x/32),0,g[0].size()-1); var j:=clampi(int(y/32)-1,0,g.size()-1)
		for q in range(j,mini(j+5,g.size()-1)):
			if g[q][i] and not g[q+1][i]: n.position.z=q+1+.02; n.remove_meta("movel"); break
	n.scale=Vector3.ONE*esc; no3.add_child(n); return n
static func arrumar(no3:Node3D)->void:   # coisas pequenas que caíram em cima de mesa/balcão sobem para o tampo
	if no3==null: return
	var M:=[]
	for n in no3.get_children(): if n.has_meta("movel"): M.append([n,n.transform*n.get_aabb()])
	for a in M:
		var ba:AABB=a[1]
		if ba.size.y>.95 or ba.size.x>1.5 or ba.size.y<.05: continue
		var c:=ba.get_center()
		for b in M:
			if a==b: continue
			var bb:AABB=b[1]; var top:=bb.end.y
			if top<.4 or top>1.35 or bb.size.x<ba.size.x*1.25 or bb.size.x<.8: continue
			if c.x>bb.position.x and c.x<bb.end.x and a[0].position.z>bb.position.z-.25 and a[0].position.z<bb.end.z+.55:
				a[0].position.y=top; a[0].position.z=clampf(a[0].position.z,bb.position.z+.25,bb.end.z-.2); break
