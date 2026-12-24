extends RefCounted
class_name Terreno3D
# O CHÃO EM 3D: transforma um pedaço do mapa (32×32 ladrilhos, comum/mapa.gd) em terreno, água, morros com paredão, escadas, pontes,
# cercas, muros e capim. O mapa é o mesmo do jogo 2D: cada ladrilho no mesmo lugar, 1 ladrilho = 1 metro.
#   alturas: chão 0 · morro (camada R1) 1,9 ou 2,7 m · pico em cima (R2) soma outra vez · água abaixo do chão · ponte 0,07

const CH:=32
static var _pronto:=false
static var _src:=PackedInt32Array()     # gid → conjunto (-1 = nada)
static var _lx:=PackedInt32Array(); static var _ly:=PackedInt32Array()
static var _tipo:=PackedByteArray()     # gid → o que é (abaixo)
static var _imgs:Array=[]; static var _cores:Array=[]   # por conjunto: imagem reduzida / cor da água
static var _nomes:Dictionary={}         # gid → nome (só cercas, muros…)
static var _kit:Dictionary={}           # gid do relevo → [altura do kit, cor do paredão, gid do meio]
static var _est:Dictionary={}
static var _ids:Array=[]; static var _est_id:Dictionary={}   # as mesmas folhas, mas com o número da pintura (assets/pintado/id_*.png)
enum {NADA,AGUA,LAVA,TERRA,GRAMA,ALTO,PAREDE,PE,ESCADA,PONTE,CERCA,MURO}

static func preparar(indice:Dictionary)->void:
	if _pronto: return
	_pronto=true
	var cat:Dictionary=Dados.obter("assets_catalog"); var c3:Dictionary=Dados.obter("chao3d"); var off:Dictionary=indice.get("offsets",{}); var tot:=1
	for p in cat.tilesets: tot=maxi(tot,int(off.get(p,0))+int(cat.tilesets[p].tilecount)+1)
	for a in [_src,_lx,_ly]: a.resize(tot)
	_src.fill(-1); _tipo.resize(tot)
	var R:Dictionary=cfg("relevo"); var kits:Dictionary=cat.tilesets.get("relevo",{}).get("kits",{}); var papel:={}
	for kn in kits:
		var K:Dictionary=kits[kn]; var cor:=Color("8a8078"); var pn=K.parede[0][1][0]; var cc=c3.cor.get("TIL_REL_%s_v01"%pn,c3.cor.get("REL_%s"%pn))
		if cc is Array: cor=Color8(int(cc[0]),int(cc[1]),int(cc[2]))
		var inf:=[float(R.get("alto",2.7)) if K.parede.size()>1 else float(R.get("baixo",1.9)),cor,K.meio[0]]
		for x in _folhas([K.topo,K.lado,K.meio,K.interno,K.beirada]): papel[x]=[ALTO,inf]
		for x in _folhas(K.parede): papel[x]=[PAREDE,inf]
		if K.get("pe"): for x in _folhas(K.pe): papel[x]=[PE,inf]
		for x in _folhas(K.escada): papel[x]=[ESCADA,inf]
	for p in cat.tilesets:
		var ts:Dictionary=cat.tilesets[p]; var i:=_imgs.size(); var o:=int(off.get(p,0)); var agua:=str(p).begins_with("agua_"); var inv:Dictionary={}
		for n in ts.gid: inv[int(ts.gid[n])-1]=str(n)
		var cj:Dictionary=c3.conj.get(p,{}); _cores.append(Color8(int(cj.cor[0]),int(cj.cor[1]),int(cj.cor[2])) if cj.has("cor") else Color.WHITE)
		var im:Image=null
		if not agua and ResourceLoader.exists("res://assets/chao/%s.png"%p): im=(load("res://assets/chao/%s.png"%p) as Texture2D).get_image(); if im.is_compressed(): im.decompress()
		if im: im.convert(Image.FORMAT_RGBA8)
		_imgs.append(im); _ids.append(_id_de(str(p)) if im else null); var cols:=int(ts.columns)
		for t in int(ts.tilecount):
			var g:=o+t; _src[g]=i; _lx[g]=(t%cols)*8; _ly[g]=(t/cols)*8
			var n:String=inv.get(t,""); var tp:=NADA
			if agua: tp=LAVA if "vulcao" in str(p) else AGUA
			elif p=="relevo":
				var q=papel.get(n.trim_prefix("TIL_").trim_prefix("REL_").trim_suffix("_v01")); if q: tp=q[0]; _kit[g]=q[1]
			elif "PONTE" in n: tp=PONTE
			elif "CERCA" in n: tp=CERCA; _nomes[g]=n
			elif "MURO" in n: tp=MURO; _nomes[g]=n
			elif "AGUA_01" in n: tp=LAVA if p=="vulcao" else AGUA
			elif "TERRA_01" in n: tp=TERRA
			elif "GRAMA" in n or "BORDA_TERRA" in n: tp=GRAMA
			_tipo[g]=tp
	for q in _kit: var k=_kit[q]; if k[2] is String: k[2]=o_gid(cat,off,k[2])
	for f in c3.estrada: _est[f]=(load("res://assets/chao/est_%s.png"%f) as Texture2D).get_image(); (_est[f] as Image).convert(Image.FORMAT_RGBA8); _est_id[f]=_id_de("est_"+str(f))

static func _id_de(n:String)->Image:
	var i:=(load("res://assets/pintado/id_%s.png"%n) as Texture2D).get_image(); i.convert(Image.FORMAT_RGBA8); return i
static func o_gid(cat:Dictionary,off:Dictionary,n:String)->int:
	var G:Dictionary=cat.tilesets.relevo.gid; return int(off.relevo)+int(G.get("TIL_REL_%s_v01"%n,G.get("REL_%s"%n,1)))-1
static func _folhas(a)->Array:
	var o:=[]
	for x in a: o.append_array(_folhas(x) if x is Array else [str(x)])
	return o
static func cfg(k:String)->Dictionary: return Dados.obter("mundo3d").get(k,{})

# ---------------------------------------------------------------- alturas
static func _g(mapa:Vizinhos,cam:String,tx:int,ty:int)->int:
	if tx<0 or ty<0: return 0
	var p=mapa.pedaco(tx/CH,ty/CH)
	if p==null or p[cam].is_empty(): return 0
	return p[cam][(ty%CH)*CH+tx%CH]
static func _nivel(mapa:Vizinhos,cam:String,tx:int,ty:int)->Array:   # [altura do lado norte, altura do lado sul] do ladrilho nesta camada
	var g:=_g(mapa,cam,tx,ty)
	if g<=0: return [0.0,0.0]
	var t:=_tipo[g]
	if t==ALTO: var h:float=_kit[g][0]; return [h,h]
	if t!=ESCADA: return [0.0,0.0]
	var a:=0; var b:=0
	while a<8 and _tipo[maxi(0,_g(mapa,cam,tx,ty-a-1))]==ESCADA: a+=1
	while b<8 and _tipo[maxi(0,_g(mapa,cam,tx,ty+b+1))]==ESCADA: b+=1
	var n:=float(a+b+1); var H:float=_kit[g][0]; return [H*(1.0-a/n),H*(1.0-(a+1)/n)]

# 4 cantos (NO, NE, SO, SE) por ladrilho; vazio = pedaço plano
static func alturas(mapa:Vizinhos,d:Dictionary)->PackedFloat32Array:
	var out:=PackedFloat32Array(); var agua:=false; var V:PackedByteArray=d.V
	for v in V: if v==0: agua=true; break
	var rel:bool=not d.R1.is_empty() or (d.BR.size()>0 and _tem_rel(d.BR)) 
	if not agua and not rel: return out
	out.resize(CH*CH*4); var fundo:=float(cfg("agua").get("fundo",-.85))
	for j in CH:
		for i in CH:
			var k:=(j*CH+i)*4; var h:=[0.0,0.0,0.0,0.0]
			if agua: h=[fundo if V[j*33+i]==0 else 0.0,fundo if V[j*33+i+1]==0 else 0.0,fundo if V[(j+1)*33+i]==0 else 0.0,fundo if V[(j+1)*33+i+1]==0 else 0.0]
			if rel:
				for cam in ["R1","R2","BR"]:
					if d[cam].is_empty() or d[cam][j*CH+i]<=0: continue
					var n:=_nivel(mapa,cam,d.x0+i,d.y0+j); h[0]+=n[0]; h[1]+=n[0]; h[2]+=n[1]; h[3]+=n[1]
			for q in 4: out[k+q]=h[q]
	return out
static func _tem_rel(a:PackedInt32Array)->bool:
	for g in a: if g>0 and _kit.has(g): return true
	return false

# ---------------------------------------------------------------- textura do chão (8 pontos por ladrilho)
static func pintura(d:Dictionary,num:=false)->Image:   # num = em vez da cor, o número da pintura
	var fo:=_ids if num else _imgs; var fe:=_est_id if num else _est
	var im:=Image.create(CH*8,CH*8,false,Image.FORMAT_RGBA8); var q8:=Vector2i(8,8)
	var areia:=Color("b9a06c")
	for cam in ["G","G2","D","BR"]:
		var A:PackedInt32Array=d.BRV if cam=="BR" and d.BRV.size() else d[cam]
		if A.is_empty(): continue
		for i in A.size():
			var g:=A[i]
			if g<=0 or g>=_src.size() or _src[g]<0: continue
			var t:=_tipo[g]; var pos:=Vector2i((i%CH)*8,(i/CH)*8); var at:Image=fo[_src[g]]
			if at==null: im.fill_rect(Rect2i(pos,q8),Color8(3*16+8,0,0) if num else (_cores[_src[g]] as Color).lerp(areia,.45).darkened(.12)); continue
			if t>=PONTE or (cam=="BR" and _kit.has(g) and t!=ALTO): continue
			if t==ALTO: g=_kit[g][2]
			if cam=="G": im.blit_rect(at,Rect2i(_lx[g],_ly[g],8,8),pos)
			else: im.blend_rect(at,Rect2i(_lx[g],_ly[g],8,8),pos)
	for cam in ["R1","R2"]:
		var A:PackedInt32Array=d[cam]
		for i in A.size():
			var g:=A[i]
			if g<=0 or not _kit.has(g): continue
			var t:=_tipo[g]
			if t==ALTO: g=_kit[g][2]; im.blend_rect(fo[_src[g]],Rect2i(_lx[g],_ly[g],8,8),Vector2i((i%CH)*8,(i/CH)*8))
			elif t==ESCADA: im.fill_rect(Rect2i((i%CH)*8,(i/CH)*8,8,8),Color8(12*16+8,0,0) if num else (_kit[g][1] as Color).lightened(.12))
	var M:={"":[0,0,8,8],"N":[0,4,8,4],"S":[0,0,8,4],"O":[4,0,4,8],"L":[0,0,4,8]}
	for e in d.est.get("estrada",[]):
		var f=fe.get(e[0]); if f==null: continue
		var m:Array=M.get(str(e[5]),M[""]); im.blend_rect(f,Rect2i(int(e[1])*8+m[0],int(e[2])*8+m[1],m[2],m[3]),Vector2i(int(e[3])*8+m[0],int(e[4])*8+m[1]))
	return im

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,e:Vector3,ua:Vector2,ub:Vector2,uc:Vector2,ue:Vector2)->void:   # a=NO b=NE c=SO e=SE
	for t in [[a,ua,b,ub,c,uc],[b,ub,e,ue,c,uc]]:
		var n:=(t[4]-t[0] as Vector3).cross(t[2]-t[0]).normalized()
		for k in 3: st.set_normal(n); st.set_uv(t[k*2+1]); st.add_vertex(t[k*2])

# ---------------------------------------------------------------- monta tudo do pedaço, em 2 passos: as contas (podem rodar fora do fio principal,
# sem mexer em nós nem na placa de vídeo) e a montagem dos nós (rápida, no fio principal)
class Vizinhos:   # só leitura: o pedaço e os 8 em volta, já lidos
	var P:={}
	func pedaco(cx:int,cy:int)->Variant: return P.get(Vector2i(cx,cy))
static func vizinhos(mapa:Mapa,d:Dictionary)->Vizinhos:
	var v:=Vizinhos.new(); v.P[Vector2i(d.cx,d.cy)]=d
	if d.R1.size() or d.R2.size() or d.BR.size(): for y in [-1,0,1]: for x in [-1,0,1]: if x!=0 or y!=0: v.P[Vector2i(d.cx+x,d.cy+y)]=mapa.pedaco(d.cx+x,d.cy+y)
	return v
static func fazer(mapa:Mapa,d:Dictionary)->Dictionary: preparar(mapa.indice); return armar(d,contas(vizinhos(mapa,d),d))

static func contas(mapa:Vizinhos,d:Dictionary)->Dictionary:
	var alt:=alturas(mapa,d); var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var img:=pintura(d)
	if alt.is_empty(): _quad(st,Vector3.ZERO,Vector3(CH,0,0),Vector3(0,0,CH),Vector3(CH,0,CH),Vector2.ZERO,Vector2(1,0),Vector2(0,1),Vector2.ONE)
	else:
		for j in CH:   # junta os ladrilhos planos seguidos da linha num só retângulo
			var i:=0
			while i<CH:
				var k:=(j*CH+i)*4; var h0:=alt[k]; var pl:=alt[k+1]==h0 and alt[k+2]==h0 and alt[k+3]==h0; var f:=i+1
				if pl: while f<CH and alt[(j*CH+f)*4]==h0 and alt[(j*CH+f)*4+1]==h0 and alt[(j*CH+f)*4+2]==h0 and alt[(j*CH+f)*4+3]==h0: f+=1
				var k2:=(j*CH+f-1)*4
				_quad(st,Vector3(i,h0,j),Vector3(f,alt[k2+1],j),Vector3(i,alt[k+2],j+1),Vector3(f,alt[k2+3],j+1),Vector2(i,j)/CH,Vector2(f,j)/CH,Vector2(i,j+1)/CH,Vector2(f,j+1)/CH); i=f
	var idm:=pintura(d,true); _praca(d,idm); var inst:={}   # nome da peça → [[Transform3D, cor], …]
	if not alt.is_empty() and (d.R1.size() or d.BR.size()): _morros(mapa,d,alt,inst)
	_margem(d,inst); _construidos(d,inst); _capim(d,alt,img,inst,idm); idm.convert(Image.FORMAT_R8); var lotes:={}
	for nome in inst: lotes[nome]=_lote(inst[nome])
	return {"alt":alt,"img":img,"idm":idm,"chao":st.commit_to_arrays(),"agua":_agua(d),"lotes":lotes}

static func armar(d:Dictionary,K:Dictionary)->Dictionary:   # devolve o nó 3D e as alturas
	var no:=Node3D.new(); no.name="T_%d_%d"%[d.cx,d.cy]; no.position=Vector3(d.x0,0,d.y0)
	var mi:=MeshInstance3D.new(); mi.mesh=_malha_de(K.chao); mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var mt:=ShaderMaterial.new(); mt.shader=load("res://cliente/mundo3d/chao.gdshader")
	mt.set_shader_parameter("tex",ImageTexture.create_from_image(K.img)); mt.set_shader_parameter("ids",ImageTexture.create_from_image(K.idm)); mt.set_shader_parameter("tinta",load("res://assets/pintado/chao_c.jpg")); mt.set_shader_parameter("grao",Pecas3D.grao()); if is_instance_valid(Vista.riscos): mt.set_shader_parameter("riscos",Vista.riscos.get_texture())
	mt.set_shader_parameter("vivo",float(Dados.obter("mundo3d").get("corVida",1.1))); mi.material_override=mt; no.add_child(mi)
	if K.agua.size():
		var a:=MeshInstance3D.new(); a.name="Agua"; a.mesh=_malha_de(K.agua); a.position.y=float(cfg("agua").get("nivel",-.3)); a.material_override=mat_agua(); a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(a)
	for nome in K.lotes: no.add_child(_multi(nome,K.lotes[nome],nome.begins_with("capim") or nome.begins_with("flor") or nome.begins_with("pedrinha")))
	return {"no":no,"alt":K.alt,"img":K.img}
static func _malha_de(a:Array)->ArrayMesh: var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); return m
static func _lote(L:Array)->PackedFloat32Array:   # as cópias de uma peça no formato do MultiMesh
	var b:=PackedFloat32Array(); b.resize(L.size()*16); var i:=0
	for q in L:
		var t:Transform3D=q[0]; var c:Color=q[1]; var x:=t.basis.x; var y:=t.basis.y; var z:=t.basis.z; var o:=t.origin
		b[i]=x.x; b[i+1]=y.x; b[i+2]=z.x; b[i+3]=o.x; b[i+4]=x.y; b[i+5]=y.y; b[i+6]=z.y; b[i+7]=o.y; b[i+8]=x.z; b[i+9]=y.z; b[i+10]=z.z; b[i+11]=o.z; b[i+12]=c.r; b[i+13]=c.g; b[i+14]=c.b; b[i+15]=c.a; i+=16
	return b

static func _multi(nome:String,L,mato:bool)->MultiMeshInstance3D:
	var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true; mm.mesh=Pecas3D.do_mundo(nome); if mm.mesh==null: mm.mesh=Pecas3D.malha(nome)
	if L is Array: L=_lote(L)
	mm.instance_count=L.size()/16; mm.buffer=L
	var n:=MultiMeshInstance3D.new(); n.name=nome; n.multimesh=mm; n.material_override=Pecas3D.material()
	if mato: n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end=float(cfg("capim").get("distancia",34))+16.0
	return n
static func _por(inst:Dictionary,nome:String,t:Transform3D,c:=Color.WHITE)->void:
	if not inst.has(nome): inst[nome]=[]
	inst[nome].append([t,c])

static func _agua(d:Dictionary)->Array:   # superfície da água (vazio = não tem)
	var V:PackedByteArray=d.V; var tem:=false
	for v in V: if v==0: tem=true; break
	if not tem: return []
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ult:=Color("4d63a9"); var lava:=0.0; var G:PackedInt32Array=d.G
	for j in CH:
		for i in CH:
			var v:=[V[j*33+i],V[j*33+i+1],V[(j+1)*33+i],V[(j+1)*33+i+1]]
			if v[0] and v[1] and v[2] and v[3]: continue
			var g:=G[j*CH+i] if G.size() else 0
			if g>0 and _imgs[_src[g]]==null: ult=_cores[_src[g]]; lava=1.0 if _tipo[g]==LAVA else 0.0
			var P:=[Vector3(i,0,j),Vector3(i+1,0,j),Vector3(i,0,j+1),Vector3(i+1,0,j+1)]
			for q in [0,1,2,1,3,2]: st.set_normal(Vector3.UP); st.set_color(Color(ult.r,ult.g,ult.b,lava)); st.set_uv2(Vector2(1.0 if v[q] else 0.0,0)); st.add_vertex(P[q])
	st.index(); return st.commit_to_arrays()
static var _ma:ShaderMaterial
static func mat_agua()->ShaderMaterial:
	if _ma==null: _ma=ShaderMaterial.new(); _ma.shader=load("res://cliente/mundo3d/agua3d.gdshader"); _ma.set_shader_parameter("grao",Pecas3D.grao())
	return _ma

# paredão em volta de tudo que é alto, e a lateral das escadas
static func _morros(mapa:Vizinhos,d:Dictionary,alt:PackedFloat32Array,inst:Dictionary)->void:
	var viz:={}   # alturas dos ladrilhos de fora do pedaço
	var alt_de:=func(i:int,j:int)->Array:
		if i>=0 and j>=0 and i<CH and j<CH: var k:=(j*CH+i)*4; return [alt[k],alt[k+1],alt[k+2],alt[k+3]]
		var key:=Vector2i(i,j)
		if not viz.has(key):
			var h:=[0.0,0.0,0.0,0.0]
			for cam in ["R1","R2","BR"]: var n:=_nivel(mapa,cam,d.x0+i,d.y0+j); h[0]+=n[0]; h[1]+=n[0]; h[2]+=n[1]; h[3]+=n[1]
			viz[key]=h
		return viz[key]
	for j in CH:
		for i in CH:
			var a:Array=alt_de.call(i,j)
			if maxf(a[0],a[2])<=0.01: continue
			var g:=0; var esc:=false
			for cam in ["BR","R1","R2"]:
				var A:PackedInt32Array=d[cam]
				if A.size() and A[j*CH+i]>0 and _kit.has(A[j*CH+i]): g=A[j*CH+i]; esc=_tipo[g]==ESCADA
			if g==0: continue
			var cor:Color=(_kit[g][1] as Color).lightened(.16); cor=cor.lerp(Color("a89a88"),.42)   # rocha menos vermelha, casa com o resto
			for L in [[0,1,2,3,0,1, PI*0,0],[0,-1,1,0,3,2, PI,0],[1,0,3,1,2,0, PI/2,0],[-1,0,0,2,1,3,-PI/2,0]]:   # [dx, dz, meus 2 cantos, os 2 dele, giro]
				var b:Array=alt_de.call(i+L[0],j+L[1]); var ma:float=(a[L[2]]+a[L[3]])/2.0
				var mb:float=(b[L[4]]+b[L[5]])/2.0 if L[0]==0 else (b[{0:1,1:0,2:3,3:2}[L[2]]]+b[{0:1,1:0,2:3,3:2}[L[3]]])/2.0
				var dh:=ma-mb
				if dh<.12: continue
				var c:=Vector3(i+.5+L[0]*.5,mb,j+.5+L[1]*.5)
				if esc:
					_por(inst,"degrau_lado",Transform3D(Basis(Vector3.UP,L[6]+PI/2)*Basis(Vector3(1,0,0),0),Vector3(c.x,ma-.45,c.z)),cor); 
				var n:=maxi(1,roundi(dh)); var s:=dh/n
				if not esc:   # pedras caídas no pé e mato pendurado na beirada
					var sd:=absi(hash(Vector3i(d.x0+i,d.y0+j,L[0]*2+L[1]))); var lado:=Vector3(L[1],0,L[0])*((sd%100)/100.0-.5)*.8; var fora:=Vector3(L[0],0,L[1])
					if sd%5<2: _por(inst,"rochinha_%d"%(sd%4),Transform3D(Basis(Vector3.UP,float(sd%7)),c+fora*(.42+.2*float(sd%3))+lado),cor.lightened(.25))
					if d.packs[j*CH+i] in ["campo","floresta","pantano"]: _por(inst,"capimalto_%d"%(sd%3) if sd%3 else "capimlarga_%d"%(sd%2),Transform3D(Basis(Vector3.UP,float(sd%6)),c+Vector3(0,dh,0)-fora*.10+lado))
				for q in n:
					var gi:float=L[6]; var nome:=("penhasco_topo_%d" if q==n-1 and not esc else "penhasco_%d")%((i*7+j*13+q*5)%3)
					_por(inst,nome,Transform3D(Basis(Vector3.UP,gi).scaled(Vector3(1,s,1)),c+Vector3(0,q*s,0)-Vector3(L[0],0,L[1])*.04),cor.darkened(.10*(n-1-q)))
			if not esc:   # quinas para fora: pilar de rocha
				for Q in [[-1,-1,0],[1,-1,1],[-1,1,2],[1,1,3]]:
					var h0:float=a[Q[2]]; var bx:Array=alt_de.call(i+Q[0],j); var bz:Array=alt_de.call(i,j+Q[1]); var vx:float=bx[Q[2]^1]; var vz:float=bz[Q[2]^2]; var mb:=maxf(vx,vz)
					if h0-mb<.12: continue
					var n:=maxi(1,roundi(h0-mb)); var s:=(h0-mb)/n
					for q in n: _por(inst,"penhasco_quina_topo" if q==n-1 else "penhasco_quina",Transform3D(Basis(Vector3.UP,float((i*5+j*3+q)%6)).scaled(Vector3(1,s,1)),Vector3(i+.5+Q[0]*.44,mb+q*s,j+.5+Q[1]*.44)),cor.darkened(.10*(n-1-q)))
			if esc:   # degraus deitados na rampa
				var inc:=atan2(a[0]-a[2],1.0); _por(inst,"degrau",Transform3D(Basis(Vector3.RIGHT,inc),Vector3(i+.5,(a[0]+a[2])/2+.02,j+.5)),cor.lightened(.2))

static func _margem(d:Dictionary,inst:Dictionary)->void:   # beira da água: pedras e junco quebram a linha reta da margem
	var V:PackedByteArray=d.V
	for j in CH:
		for i in CH:
			var t:=Vector2.ZERO; var a:=Vector2.ZERO; var nt:=0
			for q in 4:
				var k:=Vector2(q&1,q>>1)
				if V[(j+(q>>1))*33+i+(q&1)]==0: a+=k
				else: t+=k; nt+=1
			if nt==0 or nt==4: continue
			t/=nt; a/=4-nt; var sd:=absi(hash(Vector2i(d.x0+i,d.y0+j))); var bioma:=str(d.packs[j*CH+i]); var ao:=(a-t).normalized(); var la:=Vector2(-ao.y,ao.x)
			var verde:=bioma in ["campo","floresta","pantano"]; var corp:=Color("8f86a0") if bioma in ["mortos","amaldicoada","vulcao"] else (Color("e8d4ac") if bioma in ["deserto","praia"] else (Color("eef2fa") if bioma=="neve" else Color("d8d4cc")))
			for n in 2:
				var s2:=(sd>>(n*9))%512; if s2%10>=7: continue
				var p:=Vector2(i,j)+t.lerp(a,.42+.03*float(s2%5))+la*((s2%64)/64.0-.5)*.9; var e:=.55+.09*float(s2%9)
				if verde and s2%10<3: _por(inst,"capimalto_%d"%(s2%3),Transform3D(Basis(Vector3.UP,float(s2%7)).scaled(Vector3(.8,1.15,.8)*e*1.2),Vector3(p.x,-.10,p.y)),Color(.86,1,.82))
				else: _por(inst,"rochinha_%d"%(s2%4),Transform3D(Basis(Vector3.UP,float(s2%7)).scaled(Vector3(e,e*.8,e)),Vector3(p.x,-.16,p.y)),corp)

static func _construidos(d:Dictionary,inst:Dictionary)->void:   # cercas, muros da prisão e pontes
	var A:PackedInt32Array=d.BRV if d.BRV.size() else d.BR
	for i in A.size():
		var g:=A[i]
		if g<=0 or not _nomes.has(g): continue
		var n:String=str(_nomes[g]).to_lower(); var t:=Transform3D(Basis(),Vector3(i%CH+.5,0,i/CH+.5)); var pc:=""
		if "cerca" in n: pc="cerca_%s_%s"%["verde" if "verde" in n else ("avermelhada" if "avermelhada" in n else "marrom"),"v" if "_v" in n.trim_suffix("_v01") and "_v" in n.trim_suffix("_v01").right(2) else "h"]
		elif "_tras" in n: pc="muro_tras"
		elif "_lajeb" in n: pc="muro_laje"
		elif "_laje" in n: pc="muro_laje"
		elif "face1" in n: pc="muro_frente"+("_a" if (i%CH)%8==3 else ("_n" if (i%CH)%8==7 else ""))
		elif "_ve_" in n: pc="muro_ve"
		elif "_vd_" in n: pc="muro_vd"
		if pc!="": _por(inst,pc,t)
	var EST:={"VERTICAL":"madeira","PEDRA_PLANA":"pedra","ARCO":"pedra","ARCO_DUPLO":"pedra","TELHADO":"madeira","BALAUSTRE":"marmore","BALAUSTRE_DUPLO":"marmore","ARDOSIA":"ardosia","MADEIRA_GELO":"madeira"}
	for e in d.est.get("ponte",[]):
		var hz:=bool(e[5]); var pt:String={"L":"l","T":"r","R":"r","B":"l"}.get(str(e[1]),"m"); var lar:=float(e[4]); var i:=float(e[2]); var j:=float(e[3])
		var o:=Vector3(i+.5,.03,j+lar/2) if hz else Vector3(i+lar/2,.03,j+.5)
		_por(inst,"ponte_%s_%s"%[EST.get(str(e[0]),"pedra"),pt],Transform3D(Basis() if hz else Basis(Vector3.UP,PI/2),o))

# praça das vilas: perto do centro, a terra batida vira laje de pedra, com a beirada quebrada
static func _praca(d:Dictionary,idm:Image)->void:
	var V:Dictionary=Dados.obter("world").get("net",{}).get("towns",{}); var raio:=float(cfg("praca").get("raio",46)); var perto:=[]
	for k in V: var c:=Vector2(V[k][0],V[k][1])-Vector2(d.x0,d.y0); if Rect2(Vector2.ZERO,Vector2(CH,CH)).grow(raio).has_point(c): perto.append(c)
	if perto.is_empty(): return
	var ru:=FastNoiseLite.new(); ru.seed=7; ru.frequency=.075
	for j in CH*2: for i in CH*2:
		var p:=Vector2(i+.5,j+.5)/2.0; var ok:=false
		for c in perto: if c.distance_to(p)<raio*(.72+.5*ru.get_noise_2d(p.x+d.x0,p.y+d.y0)): ok=true
		if not ok: continue
		if ru.get_noise_2d((p.x+d.x0)*2.1+90,(p.y+d.y0)*2.1)>.30: continue   # remendos de terra
		for y in 4: for x in 4: if idm.get_pixel(i*4+x,j*4+y).r8>>4==2: idm.set_pixel(i*4+x,j*4+y,Color8(12*16+8,0,0))

static func _capim(d:Dictionary,alt:PackedFloat32Array,img:Image,inst:Dictionary,idm:Image)->void:
	var C:=cfg("capim"); var tot:=int(C.get("porPedaco",600)); if OS.has_feature("mobile") or OS.has_feature("web"): tot=int(tot*float(C.get("leve",.5)))   # celular e navegador: metade do mato
	var B:Dictionary=C.get("biomas",{}); var pfl:=float(C.get("flores",.05))
	if tot<=0: return
	var rua:={}; var r:=RandomNumberGenerator.new(); r.seed=hash(Vector2i(d.cx,d.cy)); var G2:PackedInt32Array=d.G2; var BR:PackedInt32Array=d.BR; var fl:=["branca","amarela","rosa","azul","vermelha"]; var tom:=r.randi()%5
	for e in d.est.get("estrada",[]): rua[int(e[4])*CH+int(e[3])]=1
	for n in tot:
		var x:=r.randf()*CH; var z:=r.randf()*CH; var q:=r.randf(); var i:=int(z)*CH+int(x)
		if d.V[roundi(z)*33+roundi(x)]!=2 or rua.has(i) or (G2.size() and G2[i]<=0) or q>float(B.get(d.packs[i],0)): continue
		if BR.size() and BR[i]>0: continue
		if d.V[int(z)*33+int(x)]==0 or d.V[int(z)*33+int(x)+1]==0 or d.V[int(z)*33+33+int(x)]==0 or d.V[int(z)*33+34+int(x)]==0: continue
		var y:=0.0
		if alt.size():
			if alt[i*4]!=alt[i*4+3]: continue
			y=alt[i*4]
			if d.R1.size() and d.R1[i]>0 and _tipo[d.R1[i]]==PAREDE: continue
		var mt:=idm.get_pixel(int(x*8),int(z*8)).r8>>4; var beira:=false
		for v in [Vector2i(5,0),Vector2i(-5,0),Vector2i(0,5),Vector2i(0,-5)]: if idm.get_pixel(clampi(int(x*8)+v.x,0,CH*8-1),clampi(int(z*8)+v.y,0,CH*8-1)).r8>>4!=mt: beira=true
		var verde:=mt==0 or mt==1 or mt==8
		if beira or (verde and r.randf()<float(C.get("cheio",.10))):   # a beirada do caminho é onde mora o detalhe
			var e:=r.randf(); var g:=r.randf_range(.75,1.25); var TT:=Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(g,g,g)),Vector3(x,y,z)); var tj:=Color(1,1,1).lerp(Color(.80,.95,.80),1.0 if mt==1 else r.randf()*.4)
			if not verde: if e<.16: _por(inst,"rochinha_%d"%[1,3][n%2],TT); continue
			if e<.50: _por(inst,"capimalto_%d"%(n%3),TT,tj)
			elif e<.64: _por(inst,"florbuque_"+fl[(tom+int(e*100)%2)%5],TT)
			elif e<.76: _por(inst,"capimlarga_%d"%(n%2),TT,tj)
			elif e<.86: _por(inst,"rochinha_%d"%(n%4),TT)
			elif e<.93: _por(inst,"capimoita_%d"%(n%2),TT,tj)
			continue
		if not verde and r.randf()<.85: continue
		if verde and r.randf()<float(C.get("relva",.7)): var cr:=img.get_pixel(int(x*8),int(z*8)); cr.s=minf(.60,cr.s); cr.v=maxf(cr.v,.46); var er:=r.randf_range(.85,1.3); _por(inst,"capimrelva_%d"%(n%3),Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(er,er*r.randf_range(.8,1.25),er)),Vector3(x,y,z)),cr.lerp(Color("93a544"),.55).lerp(Color("c9c060"),r.randf()*.25)); continue
		var s:=r.randf_range(.5,.95); var T:=Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(s,s*r.randf_range(.8,1.2),s)),Vector3(x,y,z)); var f:=r.randf()
		if f<pfl: _por(inst,"florzinha_"+fl[(tom+r.randi()%2)%5],T)
		elif f<pfl+.025: _por(inst,"pedrinha_%d"%(n%2),T,Color(.72,.72,.7))
		else: var c:=img.get_pixel(int(x*8),int(z*8)); c.s=minf(.62,c.s); c.v=maxf(c.v,.5); _por(inst,"capim_%d"%(n%3),T,c.lerp(Color("a9b45a"),.55).lightened(.06))   # puxa para a cor da pintura do chão

# altura do chão num ponto (metros, dentro do pedaço)
static func altura_em(alt:PackedFloat32Array,x:float,z:float)->float:
	if alt.is_empty(): return 0.0
	var i:=clampi(int(x),0,CH-1); var j:=clampi(int(z),0,CH-1); var k:=(j*CH+i)*4; var u:=clampf(x-i,0,1); var v:=clampf(z-j,0,1)
	return lerpf(lerpf(alt[k],alt[k+1],u),lerpf(alt[k+2],alt[k+3],u),v)
