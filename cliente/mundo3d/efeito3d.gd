extends RefCounted
class_name Efeito3D
# PORTA ANTIGA DOS EFEITOS: o id do quadro 2D (classes.json → effectFrames…) escolhe a receita em dados/efeitos3d.json; quem desenha é Fx (dados/vfx.json). Quem decide o golpe é o servidor — aqui é só o desenho.

static var _ach:={}; static var _sh:Shader
static func receita(ids:Array)->Dictionary:
	if ids.is_empty(): return {}
	var k:=str(ids[0])
	if not _ach.has(k):
		var D:Dictionary=Dados.obter("efeitos3d"); _ach[k]=D.get("padrao",{})
		for r in D.get("regras",[]):
			if str(r[0]) in k: _ach[k]=r[1]; break
	return _ach[k]
static func _mat(r:Dictionary,forca:=1.0,beira:=0.0)->ShaderMaterial:
	if _sh==null: _sh=load("res://cliente/mundo3d/efeito.gdshader")
	var m:=ShaderMaterial.new(); m.shader=_sh; m.set_shader_parameter("cor",Color(str(r.get("cor","#ffffff")))); m.set_shader_parameter("cor2",Color(str(r.get("cor2","#ffb040")))); m.set_shader_parameter("forca",forca); m.set_shader_parameter("beira",beira); m.set_shader_parameter("grao",Pecas3D.grao()); m.set_shader_parameter("bruto",{"pedra":1.0,"flecha":.7,"faca":.75,"armadilha":.9,"frasco":.6,"garra":.35}.get(str(r.get("peca","")),0.0)); return m
static func _peca(no:Node3D,nome:String,m:Material,p:=Vector3.ZERO,e:=1.0)->MeshInstance3D:
	var n:=MeshInstance3D.new(); n.mesh=Pecas3D.pacote("fx").get(nome); n.material_override=m; n.position=p; n.scale=Vector3.ONE*e; n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(n); return n
# as receitas antigas (dados/efeitos3d.json: tipo, cor, cor2, raio, peca) viram os efeitos novos de dados/vfx.json, com a cor delas
static func _novo(r:Dictionary)->Array:   # → [efeito, opções]
	var D:=Fx.dados(); var pc:=str(r.get("peca","")); var tipo:=str(r.get("tipo","explosao")); var n:=str(r.get("fx","")); var o:={"pal":r.get("pal",{"cor":r.get("cor","#fff0c0"),"cor2":r.get("cor2","#ffb040")})}
	if n=="": n=str(D.pecas.get(pc,"bola_magica")) if tipo=="projetil" else str(D.tipos.get(tipo,"estouro"))
	if r.has("fx"): pass
	elif tipo=="projetil": if pc in ["faca","frasco","escudo_fx","caveira_fx","flecha"]: o.peca=pc
	elif tipo=="sobe" and pc=="cruz": n="cura"
	elif tipo=="chuva": n={"espada_fx":"chuva_espadas","cristal":"chuva_estrelas","pedra":"chuva_fogo","chama":"chuva_fogo","folha_fx":"folhas"}.get(pc,"chuva_flechas" if pc=="flecha" else "chuva_estrelas")
	elif tipo=="surge": n={"escudo_fx":"escudos","caveira_fx":"maldicao","garra":"maos_sombra","cristal":"estouro_gelo","bolha":"estouro_agua","armadilha":"armadilha"}.get(pc,"espinhos")
	elif tipo=="explosao": n={"pedra":"terra_explode","cristal":"estouro_gelo","bolha":"estouro_agua","chama":"explosao"}.get(pc,"estouro" if Color(str(r.get("cor2","#ffb040"))).h<.16 else "estouro_magico")
	elif tipo=="marca": n={"caveira_fx":"maldicao","alerta":"alerta","portal":"portal"}.get(pc,"mira")
	elif tipo=="bicho": o.bicho=str(r.get("bicho",""))
	if r.has("raio"): o.r=float(r.raio)
	return [n,o]
static func tocar(r:Dictionary,px:Vector2,esc:=1.0,dur:=.7,seguir=null)->void:   # px = lugar no mapa
	if r.is_empty() or not Vista.pronto(): return
	var q:=_novo(r); if q[1].has("r"): q[1].r*=clampf(esc,.6,2.4)
	if dur>1.0: q[1].dur=clampf(dur,1.0,3.0)
	if seguir is Node2D: q[1].seguir=seguir
	Fx.tocar(q[0],Vista.p3(px),q[1])
static func voar(r:Dictionary,de:Vector2,para,_esc:float,dur:float,fim:Callable)->void: var q:=_novo(r); q[1].erase("r"); Fx.voar(q[0],de,para,dur,q[1],fim)

# fogo aceso para sempre (tocha, braseiro): o filme da labareda em ciclo e um halo; longe da câmera nem é desenhado
static func chama(e:=1.0,c:=Color("#ffa040"))->Node3D:
	if not Vista.pronto(): return null
	var no:=Node3D.new(); var pal:=Fx.paleta("fogo" if absf(c.h-.09)<.06 else {"cor":c.lightened(.5).to_html(false),"cor2":c.to_html(false)})
	for q in [["fogo",.52,.30,24.0,2.4,[0,31]],["grao",.85,.05,0.0,.8,[3,3]]]:
		var m:=Fx.material(q[0],pal,{"vira":2 if q[0]=="fogo" else 1,"ciclo":q[3],"brilho":q[4],"tampa":.1 if q[0]=="fogo" else 0.0,"q":q[5],"macio":0}); m.set_shader_parameter("q",randf()); var n:=Fx._nm(no,Fx.quad(),m); n.position.y=float(q[2])*e; n.scale=Vector3.ONE*float(q[1])*e; n.visibility_range_end=34
	return no
# portal parado (saída da masmorra): gira e brilha até ser tirado
static func portal(c:Color)->Node3D:
	if not Vista.pronto(): return null
	var no:=Node3D.new(); var cc:={"cor":c.lightened(.5).to_html(false),"cor2":c.to_html(false)}; var pal:=Fx.paleta(cc); var g:=_peca(no,"portal",_mat(cc),Vector3.ZERO,1.5); Vista.girar(g)
	for q in [["energia",1.5,18.0,[5,18],.7,2.6],["energia",1.05,-14.0,[4,16],.7,2.6],["coluna",.8,20.0,[0,31],1.0,1.4]]: var m:=Fx.material(q[0],pal,{"vira":1,"ciclo":q[2],"q":q[3],"brilho":q[5],"tampa":.25}); var n:=Fx._nm(no,Fx.quad(),m); n.scale=Vector3(q[1]*q[4],q[1],1)
	_luz_fixa(no,c); return no
static func _luz_fixa(no:Node3D,c:Color,e:=1.4)->void: var l:=OmniLight3D.new(); l.light_color=c; l.omni_range=6; l.light_energy=e; no.add_child(l)
# bola de energia presa a um nó que anda no mapa (tiro do chefe)
static func bola(n2:Node2D,c:Color,raio:float)->void:
	if not Vista.pronto(): return
	var no:=Node3D.new(); var pal:=Fx.paleta({"cor":c.lightened(.45).to_html(false),"cor2":c.to_html(false)}); var e:=clampf(raio,.18,.8)
	for q in [["grao",3.0,0.0,[3,3],2.0],["energia",2.6,22.0,[3,16],2.8],["energia",1.7,-17.0,[2,12],2.8]]: var m:=Fx.material(q[0],pal,{"vira":1,"ciclo":q[2],"q":q[3],"brilho":q[4],"tampa":.05}); var n:=Fx._nm(no,Fx.quad(),m); n.scale=Vector3.ONE*float(q[1])*e
	var C:={"r":1.0,"pal":pal,"T":600.0,"dir":Vector3(0,0,1),"para":null,"peca":"","bicho":""}; Fx._part(no,{"g":"fumo","n":12,"forma":"rastro","y":0,"vida":.4,"e":e*.9,"v":[.1,.4],"brilho":2.2,"tampa":.3},C,0,600); Fx._part(no,{"g":"brasa","n":14,"forma":"rastro","y":0,"vida":.6,"e":.07,"v":[.3,1.2],"brilho":3},C,0,600); _luz_fixa(no,c,1.0); Vista.seguir(n2,no,.8)
