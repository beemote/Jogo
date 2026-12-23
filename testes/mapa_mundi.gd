extends Node
# O MAPA DO MUNDO (janela M e fundo do minimapa) pintado a partir do chão 3D: 1 ponto = 2 ladrilhos.
#   FAIXA="0/3" SAIDA=pasta godot --headless --path . res://testes/mapa_mundi.tscn   → SAIDA/mapa_0.png (depois blender/mapa_mundi.py junta)
const N:=16
func _ready()->void:
	var F:=OS.get_environment("FAIXA").split("/"); var parte:=int(F[0]); var de:=int(F[1]); var m:=Mapa.new(); m.max_pedacos=4; m.max_blocos=2
	Terreno3D.preparar(m.indice); var cat:Dictionary=Dados.obter("assets_catalog").props; var X:=int(m.indice.pedacosX); var Y:=int(m.indice.pedacosY); var by:=ceili(Y/8.0); var b0:=by*parte/de; var b1:=by*(parte+1)/de
	var cy0:=b0*8; var cy1:=mini(Y,b1*8); var tudo:=Image.create(X*N,(cy1-cy0)*N,false,Image.FORMAT_RGBA8); tudo.fill(Color("2f6fb8"))
	for bj in range(b0,b1):
		for bi in ceili(X/8.0):
			for cy in range(bj*8,mini(Y,bj*8+8)):
				for cx in range(bi*8,mini(X,bi*8+8)):
					var d=m.pedaco(cx,cy)
					if d==null: continue
					var im:Image=Terreno3D.pintura(d); im.resize(64,64,Image.INTERPOLATE_TRILINEAR if false else Image.INTERPOLATE_BILINEAR); var V:PackedByteArray=d.V
					for j in 32: for i in 32:
						if V[j*33+i]==0 and V[(j+1)*33+i+1]==0:
							var g:int=d.G[j*32+i] if d.G.size() else 0; var c:Color=Terreno3D._cores[Terreno3D._src[g]] if g>0 and g<Terreno3D._src.size() and Terreno3D._src[g]>=0 and Terreno3D._imgs[Terreno3D._src[g]]==null else Color("3a78c8"); im.fill_rect(Rect2i(i*2,j*2,2,2),c.lightened(.12))
					for cam in ["R1","R2","BR"]:
						var A:PackedInt32Array=d[cam]
						for i in A.size(): if A[i]>0 and Terreno3D._kit.has(A[i]): var p:=Vector2i((i%32)*2,(i/32)*2); im.fill_rect(Rect2i(p,Vector2i(2,2)),im.get_pixelv(p).lerp(Terreno3D._kit[A[i]][1],.55))
					for p in d.props:
						var c=cat.get(p.id)
						if c==null: continue
						var w:=float(c.width)*float(p.get("s",c.get("scale",1.0)) if p.get("s",c.get("scale"))!=null else 1.0)/32.0; var q:=Vector2((float(p.x)/32.0-d.x0)*2,(float(p.y)/32.0-d.y0)*2); var id:=str(p.id)
						if w<1.4: continue
						if id.contains("ARV") or id.contains("PINH") or id.contains("PALM") or id.contains("TREE"):
							var r:=int(clampf(w*.7,1,4)); im.fill_rect(Rect2i(Vector2i(q)-Vector2i(r,r*2),Vector2i(r*2,r*2)),im.get_pixelv(Vector2i(q).clamp(Vector2i.ZERO,Vector2i(63,63))).lerp(Color("2c6a34"),.6))
						elif w>=3.2: im.fill_rect(Rect2i(Vector2i(q)-Vector2i(int(w),int(w*1.3)),Vector2i(int(w*2),int(w*1.3))),Color("a8503c"))
					im.resize(N,N,Image.INTERPOLATE_BILINEAR); tudo.blit_rect(im,Rect2i(0,0,N,N),Vector2i(cx*N,(cy-cy0)*N))
	tudo.save_png(OS.get_environment("SAIDA")+"/mapa_%d.png"%parte); get_tree().quit()
