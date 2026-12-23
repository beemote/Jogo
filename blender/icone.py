# ÍCONE DO APLICATIVO: escudo esmaltado com aro de ouro, espada e cristal (Cycles). Uso: python blender/icone.py <pasta de saída>
import bpy, math, sys, os
from mathutils import Vector
out=sys.argv[-1]; bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def mat(n,cor,metal=0,rug=.4,luz=0,cor2=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; b=next(x for x in N if x.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(*cor,1); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rug
    if luz: b.inputs['Emission Color'].default_value=(*cor,1); b.inputs['Emission Strength'].default_value=luz
    t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=5; t.inputs['Detail'].default_value=6; r=N.new('ShaderNodeValToRGB'); c2=cor2 or tuple(c*.45 for c in cor); r.color_ramp.elements[0].position=.35; r.color_ramp.elements[1].position=.65; r.color_ramp.elements[0].color=(*c2,1); r.color_ramp.elements[1].color=(*cor,1); L.new(t.outputs['Fac'],r.inputs['Fac']); L.new(r.outputs['Color'],b.inputs['Base Color'])
    bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.18; L.new(t.outputs['Fac'],bp.inputs['Height']); L.new(bp.outputs['Normal'],b.inputs['Normal']); return m
OURO=mat('ouro',(1.0,.62,.16),1,.28,0,(.75,.36,.06)); AZUL=mat('azul',(.03,.16,.55),.2,.35,0,(.01,.05,.26)); ACO=mat('aco',(.80,.86,.95),1,.22,0,(.5,.58,.72)); COURO=mat('couro',(.25,.09,.04),0,.6); CRI=mat('cristal',(.10,.85,1.0),0,.08,2.2,(.05,.4,.9))
def malha(n,v,f,m,bev=.03):
    me=bpy.data.meshes.new(n); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o); o.data.materials.append(m); 
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=3
    return o
def placa(n,pts,z0,z1,m,bev=.03):
    k=len(pts); v=[(x,y,z0) for x,y in pts]+[(x,y,z1) for x,y in pts]; f=[tuple(range(k-1,-1,-1)),tuple(range(k,2*k))]+[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)]; return malha(n,v,f,m,bev)
def escudo(e):   # contorno: topo com três pontas, ponta embaixo
    d=[(0,1.12),(.38,.94),(.86,1.05),(.98,.55),(.93,.05),(.72,-.48),(.38,-.90)]; return [(x*e,y*e) for x,y in d]+[(0,-1.22*e)]+[(-x*e,y*e) for x,y in d[:0:-1]]
p=escudo(1.0)[::-1]; placa('aro',p,-.12,.10,OURO,.06)
q=escudo(.84)[::-1]; placa('campo',q,.0,.15,AZUL,.05)
for a in (-1,1): placa('faixa',[(a*.10,.80),(a*.10,-.86),(a*.17,-.80),(a*.17,.80)][::a],.12,.19,OURO,.012)
for x,y in escudo(.92): bpy.ops.mesh.primitive_uv_sphere_add(radius=.052,location=(x,y,.12)); bpy.context.object.data.materials.append(OURO); bpy.ops.object.shade_smooth()
# espada na frente, ponta para baixo
w=.135; v=[(-w,.45,.34),(0,.45,.44),(w,.45,.34),(0,.45,.28),(-w,-1.05,.34),(0,-1.05,.42),(w,-1.05,.34),(0,-1.05,.28),(0,-1.50,.34)]
malha('lamina',v,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,8),(5,6,8),(6,7,8),(7,4,8),(3,2,1,0)],ACO,0)
placa('guarda',[(-.60,.62),(-.66,.48),(-.30,.42),(.30,.42),(.66,.48),(.60,.62),(.2,.56),(-.2,.56)][::-1][::-1],.24,.50,OURO,.03)
bpy.ops.mesh.primitive_cylinder_add(radius=.085,depth=.52,location=(0,.86,.36),rotation=(math.pi/2,0,0)); bpy.context.object.data.materials.append(COURO)
for y in(.70,.86,1.02): bpy.ops.mesh.primitive_torus_add(major_radius=.088,minor_radius=.02,location=(0,y,.36),rotation=(math.pi/2,0,0)); bpy.context.object.data.materials.append(OURO)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.15,location=(0,1.22,.36)); bpy.context.object.data.materials.append(OURO); bpy.ops.object.shade_smooth()
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.21,location=(0,.51,.50)); o=bpy.context.object; o.scale=(.9,1.15,.7); o.data.materials.append(CRI)
def luz(p,e,c,t): l=bpy.data.lights.new('l','AREA'); l.energy=e; l.color=c; l.size=t; o=bpy.data.objects.new('l',l); o.location=p; o.rotation_euler=(Vector((0,0,0))-Vector(p)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
luz((-3,3.5,4),420,(1,.88,.68),2.5); luz((3.5,-1,3),170,(.45,.6,1),2.5); luz((0,-4,2.5),90,(1,.45,.2),2); luz((0,2,-3),200,(.6,.4,1),3)
wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; wd.node_tree.nodes['Background'].inputs[0].default_value=(.35,.40,.60,1); wd.node_tree.nodes['Background'].inputs[1].default_value=.45
c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=3.55; co=bpy.data.objects.new('c',c); co.location=(.5,-1.0,7); co.rotation_euler=(Vector((0,-.10,0))-co.location).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(co); sc.camera=co
sc.render.engine='CYCLES'; sc.cycles.samples=72; sc.cycles.use_denoising=False; sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=640; sc.view_settings.view_transform='Standard'; sc.render.filepath=os.path.join(out,'emblema.png'); bpy.ops.render.render(write_still=True)
from PIL import Image,ImageFilter,ImageChops
import numpy as np
E=Image.open(sc.render.filepath).convert('RGBA').resize((432,432),Image.LANCZOS)
raiz=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); N=432; y,x=np.mgrid[0:N,0:N]/N-.5; r=np.hypot(x,y); a=np.arctan2(y,x)
raios=np.clip(np.sin(a*9)*.5+.5,0,1)**2*np.exp(-r*3.2); k=np.exp(-(r/.34)**2); f=np.stack([ .13+.95*k+.35*raios, .05+.42*k+.22*raios, .20+.20*k+.10*raios],-1)*(1-.55*np.clip(r-.25,0,1)*2)[...,None]
fundo=Image.fromarray((np.clip(f,0,1)*255).astype('uint8')).convert('RGBA')
an=Image.open(raiz+'/assets/vfx/circulo.png').convert('RGBA'); an=an.crop((0,0,an.width//2,an.height//2)).resize((N-30,N-30),Image.LANCZOS); m=an.split()[0].point(lambda v:int(v*.55)); of=Image.new('RGBA',an.size,(255,214,120,0)); of.putalpha(m); fundo.alpha_composite(of,(15,15))
def som(e): s=Image.new('RGBA',e.size,(10,4,26,0)); s.putalpha(e.split()[3].filter(ImageFilter.GaussianBlur(9)).point(lambda v:int(v*.75))); return s
fre=Image.new('RGBA',(N,N)); q=E.resize((300,300),Image.LANCZOS); fre.alpha_composite(som(q),(66,74)); fre.alpha_composite(q,(66,66)); fundo.save(out+'/fundo_432.png'); fre.save(out+'/frente_432.png')
t=fundo.copy(); e2=E.resize((410,410),Image.LANCZOS); t.alpha_composite(som(e2),(11,20)); t.alpha_composite(e2,(11,11)); from PIL import ImageDraw
ms=Image.new('L',(N*2,N*2)); ImageDraw.Draw(ms).rounded_rectangle((0,0,N*2-1,N*2-1),150,fill=255); t.putalpha(ms.resize((N,N),Image.LANCZOS)); t.resize((256,256),Image.LANCZOS).save(out+'/icone.png'); t.resize((192,192),Image.LANCZOS).save(out+'/icone_192.png'); t.resize((256,256),Image.LANCZOS).save(out+'/icone.ico',sizes=[(16,16),(32,32),(48,48),(64,64),(128,128),(256,256)]); os.remove(sc.render.filepath)
