extends RefCounted
class_name Masmorra3D
# A MASMORRA EM 3D: o piso tem as cores do mapa original (assets/chao/masm/<id>.png, 8 pontos por casa) e, em volta de onde se anda, sobe a
# rocha (gruta, lava, mar), o muro do castelo ou desce o penhasco (ilhas no céu). O que é cada casa: dados/chao3d.json → masm
# ('.' piso, 'b' ponte, '#' rocha, 'a' água/lava, 'v' vazio). Cores, luz, altura e enfeites: dados/mundo3d.json → masm.
# Colisão, portão, chefe e regras continuam em cliente/masmorras_cliente.gd e no servidor.

static func cfg(id:String)->Dictionary: return Dados.obter("mundo3d").get("masm",{}).get(id,{})

static func fazer(id:String,def:Dictionary,ox:float,oy:float)->Node3D:
	if not Vista.pronto(): return null
	var C:=cfg(id); var no:=Node3D.new(); no.name="Masmorra3D"; no.position=Vector3(ox/32,0,oy/32); Vista.raiz.add_child(no); Vista.clima_local=C; Vista.cortar()
	var g:Array=Dados.obter("chao3d").get("masm",{}).get(id,[]); var w:=int(def.w); var h:=int(def.h); var e:=float(def.get("casa",32))/32
	if g.is_empty(): return no
	var ceu:bool=C.get("tipo")=="ilha"; var muro:bool=C.get("tipo")=="muro"; var H:=float(C.get("altura",2.4))
	var em:=func(i:int,j:int)->String: return "#" if i<0 or j<0 or i>=w or j>=h else str(g[j])[i]
	var piso:=func(i:int,j:int)->bool: return em.call(i,j) in [".","b"]
	var gr:=FastNoiseLite.new(); gr.seed=id.hash(); gr.frequency=.16
	# altura de cada ponto (2 por casa): 0 onde se pisa, sobe (ou desce) em volta
	var W:=w*2+1; var A:=PackedFloat32Array(); A.resize(W*(h*2+1))
	for y in h*2+1:
		for x in W:
			var xs:=[x>>1] if x&1 else [(x>>1)-1,x>>1]; var ys:=[y>>1] if y&1 else [(y>>1)-1,y>>1]; var chao:=false; var liq:=false
			for i in xs: for j in ys:
				if piso.call(i,j): chao=true
				elif em.call(i,j)=="a": liq=true
			if chao: continue
			var i0:=x>>1; var j0:=y>>1; var n:=gr.get_noise_2d(x*3.1,y*3.1)
			if ceu: A[y*W+x]=-H*(1.0+.35*n); continue
			if liq: A[y*W+x]=-.9; continue
			var sul:bool=piso.call(i0,j0-1) or piso.call(i0,j0-2) or piso.call(i0-1,j0-1); A[y*W+x]=0.0 if muro else H*(.40 if sul else 1.0)*(1.0+.55*n)
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r1:=Color(str(C.get("rocha","#5a5266"))); var r2:=Color(str(C.get("topo","#7a7088"))); var agua:=SurfaceTool.new(); agua.begin(Mesh.PRIMITIVE_TRIANGLES); var tem_agua:=false; var inst:={}
	for j in h:
		for i in w:
			var t:String=em.call(i,j); var d:=99
			for b in range(-5,6): for a in range(-5,6): if maxi(absi(a),absi(b))<d and piso.call(i+a,j+b): d=maxi(absi(a),absi(b))
			if d>(1 if ceu or muro else 5): continue
			if t=="v":   # em volta da ponte não tem penhasco
				var terra:=false
				for b in [-1,0,1]: for a in [-1,0,1]: if em.call(i+a,j+b)==".": terra=true
				if not terra: continue
			if t=="a":
				tem_agua=true; var P:=[Vector3(i,0,j),Vector3(i+1,0,j),Vector3(i,0,j+1),Vector3(i+1,0,j+1)]; var lc:=Color(str(C.get("liquido","#3a86c8"))); lc.a=float(C.get("lava",0))
				for q in [0,1,2,1,3,2]: agua.set_normal(Vector3.UP); agua.set_color(lc); var v:Vector3=P[q]; agua.set_uv2(Vector2(.45 if piso.call(int(v.x),int(v.z)) or piso.call(int(v.x)-1,int(v.z)-1) or piso.call(int(v.x),int(v.z)-1) or piso.call(int(v.x)-1,int(v.z)) else 0.0,0)); agua.add_vertex(v*e)
			for sy in 2:
				for sx in 2:
					var x:=i*2+sx; var y:=j*2+sy; var q:=[Vector2i(x,y),Vector2i(x+1,y),Vector2i(x,y+1),Vector2i(x+1,y+1)]; var p:=[]
					for k in q: p.append(Vector3(k.x*.5*e,A[k.y*W+k.x],k.y*.5*e))
					for tri in [[0,1,2],[1,3,2]]:
						var nn:Vector3=(p[tri[2]]-p[tri[0]]).cross(p[tri[1]]-p[tri[0]]).normalized(); var plano:bool=t in [".","b"] and absf(p[tri[0]].y)+absf(p[tri[1]].y)+absf(p[tri[2]].y)<.01
						for k in tri:
							var c:=r1.lerp(r2,clampf(nn.y*1.3-.25,0,1)); if ceu and p[k].y<-.1: c=r1.lerp(Color(str(C.get("fundo"))),.55)
							c.a=0.0 if plano or muro else 1.0; st.set_normal(nn); st.set_color(c); st.set_uv(Vector2(float(q[k].x)/(w*2),float(q[k].y)/(h*2))); st.add_vertex(p[k])
			if muro and not t in [".","b"]: _muro(inst,C,piso,i,j,e)
			elif t=="b": _ponte(inst,em,i,j,e)
	var mi:=MeshInstance3D.new(); mi.name="Chao"; mi.mesh=st.commit(); var mt:=ShaderMaterial.new(); mt.shader=load("res://cliente/mundo3d/piso.gdshader"); mt.set_shader_parameter("tex",load("res://assets/chao/masm/%s.png"%id)); mt.set_shader_parameter("grao",Pecas3D.grao()); mt.set_shader_parameter("riscos",Vista.riscos.get_texture()); mt.set_shader_parameter("rocha",1.0); mt.set_shader_parameter("laje",float(C.get("laje",0))); mt.set_shader_parameter("tom",Color(str(C.get("tom","#ffffff")))); mi.material_override=mt; no.add_child(mi)
	if tem_agua: var a:=MeshInstance3D.new(); a.mesh=agua.commit(); a.position.y=-.25; a.material_override=Terreno3D.mat_agua(); a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(a)
	_enfeites(inst,C,def,piso,em,w,h,e,A,W)
	for n in inst: var m:=Terreno3D._multi(n,inst[n],false); no.add_child(m)
	for s in def.get("sprites",[]): objeto(no,str(s.image),Vector2(float(s.x),float(s.y)))
	for l in C.get("luzes",[]):   # brilhos fixos: [casa x, casa y, cor, alcance, força]
		var o:=OmniLight3D.new(); o.position=Vector3(float(l[0])*e,2.2,float(l[1])*e); o.light_color=Color(str(l[2])); o.omni_range=float(l[3]); o.light_energy=float(l[4]); no.add_child(o)
	return no

static func objeto(no:Node3D,img:String,px:Vector2,esc:=1.0)->MeshInstance3D:   # objeto do pacote no lugar dele (px = pé do desenho)
	var n:=Pecas3D.criar("S:"+img)
	if n==null: return null
	n.position=Vector3(px.x/32,0,px.y/32); n.scale=Vector3.ONE*esc; n.visibility_range_end=70; no.add_child(n); return n

static func _muro(inst:Dictionary,C:Dictionary,piso:Callable,i:int,j:int,e:float)->void:   # castelo: parede inteira atrás e dos lados, mureta na frente
	var c:=Vector3((i+.5)*e,0,(j+.5)*e); var cor:=Color(str(C.get("rocha"))); var S:bool=piso.call(i,j+1); var N:bool=piso.call(i,j-1); var L:bool=piso.call(i+1,j); var O:bool=piso.call(i-1,j); var B:=Basis.from_scale(Vector3(e,1.0,e)); var n:="parede_pedra_%d"%((i*5+j*3)%2)
	if S:
		Terreno3D._por(inst,n,Transform3D(B,c),cor)
		if i%7==3: Terreno3D._por(inst,"S:assets/masmorras/pedra/bib/ANI_18.png",Transform3D(Basis(),c+Vector3(0,0,e*.55)))
	elif N: Terreno3D._por(inst,"parede_baixa",Transform3D(B,c),cor)
	elif L: Terreno3D._por(inst,n,Transform3D(Basis(Vector3.UP,PI/2)*B,c),cor.darkened(.05))
	elif O: Terreno3D._por(inst,n,Transform3D(Basis(Vector3.UP,-PI/2)*B,c),cor.darkened(.05))
	else: Terreno3D._por(inst,n if piso.call(i+1,j+1) or piso.call(i-1,j+1) else "parede_baixa",Transform3D(B,c),cor)
static func _ponte(inst:Dictionary,em:Callable,i:int,j:int,e:float)->void:   # corrimão da ponte nas beiras que dão para o vazio
	var c:=Vector3((i+.5)*e,0,(j+.5)*e)
	for q in [[0,-1,0.0],[0,1,0.0],[-1,0,PI/2],[1,0,PI/2]]:
		if em.call(i+q[0],j+q[1])=="v": Terreno3D._por(inst,"corrimao",Transform3D(Basis(Vector3.UP,q[2])*Basis.from_scale(Vector3(e,1,1)),c+Vector3(q[0],0,q[1])*e*.48))

static func _enfeites(inst:Dictionary,C:Dictionary,_def:Dictionary,piso:Callable,em:Callable,w:int,h:int,e:float,A:PackedFloat32Array,W:int)->void:   # plantas, cristais e nuvens encostados na parede
	var L:Array=C.get("enfeites",[]); var R:=RandomNumberGenerator.new(); R.seed=11; var dens:=float(C.get("densidade",.3))
	var F:Array=C.get("noChao",[]); var df:=float(C.get("noChaoDensidade",.06))
	if F.size():   # coisinhas espalhadas no piso (sem colisão)
		for j in h:
			for i in w:
				if em.call(i,j)!="." or R.randf()>df: continue
				var q:Array=F[R.randi()%F.size()]; Terreno3D._por(inst,str(q[0]),Transform3D(Basis(Vector3.UP,R.randf()*TAU).scaled(Vector3.ONE*float(q[1])*R.randf_range(.7,1.2)),Vector3((i+R.randf())*e,0,(j+R.randf())*e)),Color(str(q[2])) if q.size()>2 else Color.WHITE)
	if L.is_empty(): return
	for j in h:
		for i in w:
			var t:String=em.call(i,j); if t in [".","b","a"]: continue
			var perto:bool=piso.call(i+1,j) or piso.call(i-1,j) or piso.call(i,j+1) or piso.call(i,j-1)
			if t=="v":   # nuvens embaixo das ilhas
				if R.randf()<.035: Terreno3D._por(inst,str(C.nuvem[R.randi()%C.nuvem.size()]),Transform3D(Basis.from_scale(Vector3.ONE*R.randf_range(1.6,3.4)),Vector3(i*e,-R.randf_range(4,8),j*e)))
				continue
			if not perto or R.randf()>dens: continue
			var q:Array=L[R.randi()%L.size()]; var y:=A[(j*2+1)*W+i*2+1]*.85
			Terreno3D._por(inst,str(q[0]),Transform3D(Basis(Vector3.UP,R.randf()*TAU).scaled(Vector3.ONE*float(q[1])*R.randf_range(.7,1.25)),Vector3((i+.5)*e,y,(j+.5)*e)))
