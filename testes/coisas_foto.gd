extends Node
# FOTOS DE MASMORRAS, BARCOS, FAZENDA, PESCA, MONTARIAS E ITENS EM 3D: LUGARES="masm:lucida;masm:ceu:2;barco:galeao;fazenda;pesca;itens;monta:<sprite>" SAIDA=pasta testes/foto3d.sh coisas_foto
var jogo:Jogo; var S:=""; var n:=0
func espera(q:=24)->void: for i in q: await get_tree().process_frame
func foto()->void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(S+"/v%d.jpg"%n,.88); n+=1
func ir(p:Vector2)->void: jogo.heroi.por_em(p); jogo.mundo.centro=p; jogo.mundo.atualizar(true); Vista.cortar()
func _ready()->void:
	await get_tree().process_frame
	OS.set_environment("ELY_SEM_CARREGANDO","1"); S=OS.get_environment("SAIDA"); jogo=Jogo.new(); add_child(jogo)
	jogo.iniciar({"cid":Boneco.do_heroi("mage"),"x":36480.0,"y":100500.0}); jogo.hud.visible=OS.has_environment("HUD"); jogo._hud.visible=OS.has_environment("HUD"); jogo.clima.hora_fixa=12.0; await espera(4)
	for k in OS.get_environment("LUGARES").split(";"):
		var P:=k.split(":")
		match P[0]:
			"masm":
				var def:Dictionary=MasmorrasCliente.M().masmorras[P[1]]; var C:=float(def.casa); var M=jogo.masm; var sol:Array=def.solid; var onde:=Vector2.ZERO; var qual:=int(P[2]) if P.size()>2 else 0
				M.dentro={"id":P[1],"ox":0.0,"oy":-9000.0,"mapa":"masm:"+P[1]}; M._montar(def,0,-9000); M._abrir_portao(false)
				var esc:=[def.get("entradaPos",null),def.sprites[3 if qual<2 else 7],def.chefePos,def.sprites[-1]]; var q=esc[qual] if esc[qual] else def.sprites[0]; var a:=Vector2i(int(float(q.x)/C),int(float(q.y)/C)); var md:=1e9
				for j in sol.size(): for i in str(sol[j]).length(): if sol[j][i]!="#" and sol[mini(j+1,sol.size()-1)][i]!="#": var dd:=Vector2(i,j).distance_to(Vector2(a)+Vector2(0,1.5)); if dd<md: md=dd; onde=Vector2(i+.5,j+.5)*C
				if P.size()>3: Vista.dist=float(P[3])
				jogo.heroi.por_em(onde+Vector2(0,-9000)); Vista.cortar(); await espera(); await foto(); M.dentro=null; M._desmontar(); Vista.zoom("perto")
			"barco":
				var N=jogo.naval; ir(Vector2(36480,100480)); var mar:=Vector2.ZERO; var p0:Vector2=jogo.heroi.pos()
				for r in range(4,300,3):
					for t in 24:
						var q2:=(p0+Vector2.from_angle(TAU*t/24.0)*r*32).snapped(Vector2(32,32))
						if mar==Vector2.ZERO and N.casco_cabe(q2.x,q2.y,"galeao") and N.casco_cabe(q2.x+200,q2.y,"galeao"): mar=q2
				N.tipo=P[1]; N.barco={"x":mar.x,"y":mar.y,"d":"SE","dentro":true}; N._desenhar(); N._por_dentro(true); jogo.heroi.por_em(mar); jogo.mundo.centro=mar; jogo.mundo.atualizar(true); Vista.cortar(); Vista.dist=17; N.set_process(false); N.set_physics_process(false); N.no.tocar("navegando"); await espera(50); await foto(); N._por_dentro(false); N.barco=null; N._desenhar(); Vista.zoom("perto")
			"fazenda":
				var p:=Vector2(36480,100500); var f:={"id":"t","x":int(p.x/32)-4,"y":int(p.y/32)-4,"size":8 if P.size()<2 or P[1]=="P" else (16 if P[1]=="M" else 24),"kind":P[1] if P.size()>1 else "P","owner":"p1"}; var F=jogo.fazendas; var pl:={}; var cs:Array=FazendasCliente.FA().crops.keys(); var i:=int(P[2]) if P.size()>2 else 0
				for y in int(f.size): for x in int(f.size): if (x+y)%2==0 and FazendasCliente.mascara(f)[y*int(f.size)+x]==0: pl["t|%d,%d"%[x,y]]={"crop":cs[i%cs.size()],"regas":99,"plantada":1,"ultRega":1}; i+=1
				jogo.itens["fazenda"]={"plantas":pl,"plants":pl}; F.set_process(false); var no=F._montar(f); ir(p+Vector2(0,60)); await espera(); await foto(); no.queue_free()
			"itens":
				var its:Array=Dados.tabelas.items.items.keys(); ir(Vector2(36480,100500))
				for i in 8: jogo.chao.por({"id":i+1,"x":36480-120+i*34,"y":100470+(i%3)*30,"slot":{"id":its[i*37],"q":1},"until":9e15})
				await espera(); await foto()
			"pesca":
				var PE=jogo.pesca; var sp:Dictionary=PescaCliente.FI().spots.filter(func(q): return q.id=="SPOT_INICIO_AER")[0]; PE.spots[sp.id]={"x":sp.x,"y":sp.y,"fase":"aberto"}; var c:=Vector2(float(sp.x),float(sp.y))*32; var pe:=c
				for r in range(2,40):
					for t in 24:
						var q2:=c+Vector2.from_angle(TAU*t/24.0)*r*16
						if pe==c and not jogo.mundo.mapa.bloqueado(q2.x,q2.y) and not jogo.mundo.mapa.agua(q2.x,q2.y): pe=q2
				ir(pe); PE._desenhar(true); PE.pescando={"sp":sp,"tx":c.x,"ty":c.y,"t0":Time.get_ticks_msec(),"bite":false,"roll":null,"mordida_t":Time.get_ticks_msec()+900000,"de":jogo.heroi.pos()}; var dd:=c-pe; jogo.heroi.boneco.dir=Boneco.dir_de(dd.x,dd.y); PE._montar_linha({}); await espera(70); await foto(); PE.parar(false)
			"monta":
				ir(Vector2(36480,100500)); var V=jogo.veiculos; var m:=Boneco.new(); m.montar(P[1],1.0,2.0); m.dir="right"; m.tocar("walk"); m.sobe=float(P[2]) if P.size()>2 else 0.0; jogo.heroi.add_child(m); jogo.heroi.boneco.montado=m; jogo.heroi.boneco.posar("montado"); jogo.heroi.boneco.dir="right"; await espera(); await foto(); jogo.heroi.boneco.montado=null; jogo.heroi.boneco.posar(""); m.queue_free()
	get_tree().quit()
