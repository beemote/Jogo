extends SceneTree
# O PÉ DE CADA PEÇA: corta o modelo 3D entre a canela e o peito e guarda a forma do que barra o caminho → dados/pegadas.json
# id → {"c":[[x,z,raio]…]} (tronco, poste, pedra redonda) ou {"r":[[x0,z0,x1,z1]…]} (casa, muro, cerca), em metros, no tamanho 1 do modelo.
# Rodar depois de mexer nos modelos: godot --headless --path . -s res://testes/pegadas.gd
const G:=.125; const BAIXO:=.30; const ALTO:=1.45; var topo:=ALTO
const NUNCA:=["grama","flor","efeito","terra","estrada","ponte","junco","icone","chao","piso","interior_piso","interior","icone_monstro","icone_material","planta","pesca","barco","pacote","animado"]
func _init()->void:
	var M:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://dados/modelos3d.json")); var C:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://dados/assets_catalog.json")).props; var pac:={}; var saida:={}; var n:=0
	for id in M:
		var i:Array=M[id]; var c:Dictionary=C.get(id,{}); var cat:=str(c.get("category","")); var bate:bool=c.get("collide",false)
		if i.size()<2 or float(i[1])<.42 or (cat in NUNCA and not bate and not (cat in ["flor","grama"] and float(i[1])>=1.9)): continue
		if id.begins_with("OBJ_COL_ERV") : continue   # erva de colher: passa por cima
		if cat in ["arbusto","cogumelo","ossos"] and not bate and float(i[1])<1.15: continue
		if not pac.has(i[0]):
			var p:=load("res://assets/modelos/props/%s.glb"%i[0]) as PackedScene; pac[i[0]]={}
			if p:
				var no:=p.instantiate()
				for m in no.find_children("*","MeshInstance3D",true,false): pac[i[0]][String(m.name)]=m.mesh
				no.free()
		var malha:Mesh=pac[i[0]].get(str(i[6]) if i.size()>6 else id)
		if malha==null: continue
		var f:=forma(malha,"arvore" if id.begins_with("OBJ_FAZ_CERCA") else cat)
		if id.begins_with("OBJ_FAZ_CERCA") and f.has("c"): f.c[0][2]=minf(f.c[0][2],.7)   # cerca viva: só o miolo
		if f.is_empty(): continue
		saida[id]=f; n+=1
	var l:=[]; for k in saida: l.append("%s:%s"%[JSON.stringify(k),JSON.stringify(saida[k])])
	var a:=FileAccess.open("res://dados/pegadas.json",FileAccess.WRITE); a.store_string("{\n"+",\n".join(l)+"\n}\n"); a.close(); print("peças que barram: ",n," de ",M.size()); quit()
func forma(m:Mesh,cat:String)->Dictionary:
	topo=.85 if cat=="arvore" else ALTO   # árvore: só o tronco
	var bx:=m.get_aabb(); var x0:=floorf(bx.position.x/G)-1; var z0:=floorf(bx.position.z/G)-1; var w:=int(ceilf(bx.size.x/G))+4; var h:=int(ceilf(bx.size.z/G))+4
	if w*h>400000: return {}
	var g:=PackedByteArray(); g.resize(w*h); var F:=m.get_faces()
	for t in range(0,F.size(),3):
		var P:=corta([F[t],F[t+1],F[t+2]])
		if P.size()<2: continue
		var mi:=Vector2(1e9,1e9); var ma:=-mi; var Q:=PackedVector2Array()
		for p in P: var q:=Vector2(p.x/G-x0,p.z/G-z0); Q.append(q); mi=mi.min(q); ma=ma.max(q)
		for y in range(int(mi.y),int(ma.y)+1):
			for x in range(int(mi.x),int(ma.x)+1):
				if g[y*w+x]==0 and pega(Q,Vector2(x,y)): g[y*w+x]=1
	# o que fica cercado por parede também é cheio
	var fora:=PackedByteArray(); fora.resize(w*h); var pilha:=[0]; fora[0]=1
	while pilha.size():
		var k:int=pilha.pop_back(); var x:=k%w; var y:=k/w
		for d in [[1,0],[-1,0],[0,1],[0,-1]]:
			var a:int=x+d[0]; var b:int=y+d[1]
			if a>=0 and b>=0 and a<w and b<h and fora[b*w+a]==0 and g[b*w+a]==0: fora[b*w+a]=1; pilha.append(b*w+a)
	var area:=0
	for k in w*h: g[k]=1-fora[k]; area+=g[k]
	if area*G*G<.05: return {}
	# pedaços separados: cada um vira um círculo (se for redondo) ou retângulos
	var c:=[]; var r:=[]; var visto:=PackedByteArray(); visto.resize(w*h)
	for s in w*h:
		if g[s]==0 or visto[s]: continue
		var L:=[s]; visto[s]=1; var j:=0; var sx:=0.0; var sy:=0.0; var lo:=Vector2(1e9,1e9); var hi:=-lo
		while j<L.size():
			var k:int=L[j]; j+=1; var x:=k%w; var y:=k/w; sx+=x+.5; sy+=y+.5; lo=lo.min(Vector2(x,y)); hi=hi.max(Vector2(x+1,y+1))
			for d in [[1,0],[-1,0],[0,1],[0,-1]]:
				var a:int=x+d[0]; var b:int=y+d[1]
				if a>=0 and b>=0 and a<w and b<h and g[b*w+a] and visto[b*w+a]==0: visto[b*w+a]=1; L.append(b*w+a)
		var ar:=L.size()*G*G
		if ar<.045: continue
		var tam:=(hi-lo)*G; var raio:=sqrt(ar/PI); var ce:=Vector2((sx/L.size()+x0)*G,(sy/L.size()+z0)*G)
		if maxf(tam.x,tam.y)<11.0 and minf(tam.x,tam.y)>.72*maxf(tam.x,tam.y) and ar>.70*PI*.25*tam.x*tam.y and maxf(tam.x,tam.y)<2.0*raio*1.45: c.append([snappedf(ce.x,.01),snappedf(ce.y,.01),snappedf(clampf(raio*(.72 if cat=="arbusto" else .98),.12,5.5),.01)]); continue
		var meu:={}; for k in L: meu[k]=1
		r.append_array(retangulos(meu,w,x0,z0))
	if cat=="arvore" and c.size()+r.size()>0:   # um círculo no tronco; copa baixa não segura ninguém
		var ax:=0.0; var az:=0.0; var ar2:=0.0
		for k in w*h:
			if g[k]: ax+=k%w+.5; az+=k/w+.5; ar2+=1
		if ar2==0: return {}
		return {"c":[[snappedf((ax/ar2+x0)*G,.01),snappedf((az/ar2+z0)*G,.01),snappedf(clampf(sqrt(ar2*G*G/PI)*.8,.22,clampf(m.get_aabb().size.y*.11,.35,1.1)),.01)]]}
	var o:={}
	if c.size(): o.c=c.slice(0,14)
	if r.size(): o.r=r
	return o
func retangulos(g:Dictionary,w:int,x0:float,z0:float)->Array:   # junta as casinhas em poucos retângulos, do maior para o menor
	var S:=2 if g.size()<1500 else 4; var q:={}   # quadradinhos de 25 cm (casa grande: 50 cm)
	for k in g: var a:=Vector2i((k%w)/S,(k/w)/S); q[a]=int(q.get(a,0))+1
	for a in q.keys():
		if q[a]<S*S*.35: q.erase(a)
	var out:=[]
	while q.size() and out.size()<18:
		var melhor:=Rect2i(); var ma:=0
		for a in q:
			if q.has(a-Vector2i(1,0)) and q.has(a-Vector2i(0,1)): continue   # só cantos
			var lim:=999; var y:=0
			while q.has(a+Vector2i(0,y)) and lim>0:
				var x:=0
				while x<lim and q.has(a+Vector2i(x,y)): x+=1
				lim=x; y+=1
				if lim*y>ma: ma=lim*y; melhor=Rect2i(a,Vector2i(lim,y))
		if ma==0: melhor=Rect2i(q.keys()[0],Vector2i.ONE); ma=1
		for y in melhor.size.y:
			for x in melhor.size.x: q.erase(melhor.position+Vector2i(x,y))
		if ma*S*S*G*G<.06: continue
		var U:=S*G; out.append([snappedf(x0*G+melhor.position.x*U,.01),snappedf(z0*G+melhor.position.y*U,.01),snappedf(x0*G+melhor.end.x*U,.01),snappedf(z0*G+melhor.end.y*U,.01)])
	return out
func corta(P:Array)->Array:
	for lado in [[BAIXO,1.0],[topo,-1.0]]:
		var o:=[]
		for i in P.size():
			var a:Vector3=P[i]; var b:Vector3=P[(i+1)%P.size()]; var da:float=(a.y-lado[0])*lado[1]; var db:float=(b.y-lado[0])*lado[1]
			if da>=0: o.append(a)
			if (da>=0)!=(db>=0): o.append(a.lerp(b,da/(da-db)))
		P=o; if P.is_empty(): return P
	return P
func pega(Q:PackedVector2Array,c:Vector2)->bool:   # o polígono toca a casinha [c, c+1]?
	var m:=c+Vector2(.5,.5)
	if Q.size()>=3 and Geometry2D.is_point_in_polygon(m,Q): return true
	for i in Q.size():
		var p:=Geometry2D.get_closest_point_to_segment(m,Q[i],Q[(i+1)%Q.size()])
		if absf(p.x-m.x)<=.5 and absf(p.y-m.y)<=.5: return true
	return false
