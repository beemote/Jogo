# ESQUELETOS E ANIMAÇÕES. Cada família tem os mesmos ossos; a animação é feita uma vez no Blender e serve para todos da família.
# Todos os ossos apontam para cima e os ângulos são em graus nos eixos do mundo (x = para a frente/trás, y = tombar, z = girar).
import bpy,math
from mathutils import Matrix,Quaternion,Vector
from malha import *
s_=lambda t,f=0: math.sin(2*math.pi*(t+f))
def ossos_humano(p):   # p: ombro (meia largura), braco (comprimento), perna (altura do quadril), pesc (altura do pescoço)
    o,b,q,k,c=p.get('ombro',.25),p.get('braco',.34),p.get('perna',.48),p.get('pesc',.88),p.get('coxa',.1)
    za=k-.08
    return [('raiz',None,(0,0,0)),('quadril','raiz',(0,0,q)),('tronco','quadril',(0,0,q+.03)),('cabeca','tronco',(0,0,k)),('mandibula','cabeca',(0,-.05,k+.12)),
     ('braco_d','tronco',(-o,0,za)),('mao_d','braco_d',(-o-.03,0,za-b*.5)),('arma_d','mao_d',(-o-.04,-.02,za-b)),('braco_e','tronco',(o,0,za)),('mao_e','braco_e',(o+.03,0,za-b*.5)),('arma_e','mao_e',(o+.04,-.02,za-b)),
     ('perna_d','quadril',(-c,0,q)),('pe_d','perna_d',(-c,0,q*.5)),('perna_e','quadril',(c,0,q)),('pe_e','perna_e',(c,0,q*.5)),('capa','tronco',(0,.14,za)),('cauda','quadril',(0,.12,q)),('cauda2','cauda',(0,.4,q-.1)),
     ('asa_d','tronco',(-.1,.13,za-.05)),('asa_e','tronco',(.1,.13,za-.05)),('ponta_d','asa_d',(-.6,.16,za+.1)),('ponta_e','asa_e',(.6,.16,za+.1))]
def ossos_quad(p):   # corpo comprido em Y, cabeça para −Y
    L,a,b=p.get('L',1.0),p.get('a',.55),p.get('b',.15); pc=p.get('pesc',(-.42*L,a+.12)); cb=p.get('cab',(-.6*L,a+.35)); r=p.get('rabo',(.5*L,a+.1))
    l=[('raiz',None,(0,0,0)),('corpo','raiz',(0,0,a)),('pescoco','corpo',(0,*pc)),('cabeca','pescoco',(0,*cb)),('mandibula','cabeca',(0,cb[0]-.05,cb[1]-.05)),('rabo','corpo',(0,*r)),('rabo2','rabo',(0,r[0]+.25*L,r[1]-.1)),
     ('asa_d','corpo',(-b,-.1*L,a+.2)),('asa_e','corpo',(b,-.1*L,a+.2)),('ponta_d','asa_d',(-b-.8*p.get('asa',1),-.1*L,a+.35)),('ponta_e','asa_e',(b+.8*p.get('asa',1),-.1*L,a+.35))]
    for n,sx,y in(('fd',-1,-.33),('fe',1,-.33),('td',-1,.33),('te',1,.33)): l+=[('p_'+n,'corpo',(sx*b,y*L,a)),('c_'+n,'p_'+n,(sx*b,y*L,a*.5))]
    return l
def ossos_ave(p): h=p.get('h',.3); w=p.get('w',.15); return [('raiz',None,(0,0,0)),('corpo','raiz',(0,0,h)),('cabeca','corpo',(0,-w*.8,h+w*.8)),('asa_d','corpo',(-w*.8,-.0,h+w*.4)),('asa_e','corpo',(w*.8,0,h+w*.4)),('perna_d','raiz',(-w*.4,0,h*.8)),('perna_e','raiz',(w*.4,0,h*.8)),('rabo','corpo',(0,w*1.2,h+w*.2))]
def ossos_gosma(p): h=p.get('h',.5); return [('raiz',None,(0,0,0)),('corpo','raiz',(0,0,0)),('olhos','corpo',(0,0,h*.6)),('solto','raiz',(0,0,h*1.2)),('solto2','raiz',(0,0,h*1.4))]
def ossos_voa(p):
    h=p.get('h',1.2); r=p.get('r',.5); n=8; l=[('raiz',None,(0,0,0)),('corpo','raiz',(0,0,h)),('mandibula','corpo',(0,-r*.4,h-r*.2)),('olho','corpo',(0,0,h))]
    for i,(x,y,z) in enumerate(p.get('t',[(math.cos(.785*i)*r,0,h+math.sin(.785*i)*r) for i in range(n)])): l+=[(f't{i}','corpo',(x,y,z)),(f'u{i}',f't{i}',(x*1.6,y*1.6,h+(z-h)*1.6) if not p.get('desce') else (x*1.2,y*1.2,z-.5*r))]
    return l
def ossos_aranha(p):
    h,r=p.get('h',.5),p.get('r',.3); l=[('raiz',None,(0,0,0)),('corpo','raiz',(0,0,h)),('cabeca','corpo',(0,-r,h))]
    for i in range(8): s=-1 if i<4 else 1; y=-.24+.16*(i%4); l+=[(f'p{i}','corpo',(s*r*.6,y,h)),(f'q{i}',f'p{i}',(s*(r+.35),y*2.0,h+.25))]
    return l
def ossos_planta(p): h=p.get('h',1.4); l=[('raiz',None,(0,0,0)),('c1','raiz',(0,0,.05)),('c2','c1',(0,0,h*.35)),('cabeca','c2',(0,0,h*.6)),('mandibula','cabeca',(0,0,h*.62))]; return l+[(f'f{i}','c1',(math.cos(1.57*i+.8)*.12,math.sin(1.57*i+.8)*.12,h*.2)) for i in range(4)]
def ossos_peixe(p): return [('raiz',None,(0,0,0)),('corpo','raiz',(0,0,0)),('rabo','corpo',(0,.18*p.get('L',1),0))]
def ossos_veiculo(p):
    L,a=p.get('L',1.6),p.get('r',.42); y=p.get('ay',-L*.5-.9); l=[('raiz',None,(0,0,0)),('corpo','raiz',(0,0,a)),('cabeca','raiz',(0,y-.55,1.2)),('gira','corpo',(0,0,a))]
    for i,(sx,yy) in enumerate(((-1,-.3),(1,-.3),(-1,.3),(1,.3))): l+=[(f'roda{i}','raiz',(sx*p.get('W',1)*.55,yy*L,a)),(f'pa{i}','raiz',(sx*.15,y+yy*1.1,.62))]
    return l
def ossos_coisa(p): h=p.get('h',1); return [('raiz',None,(0,0,0)),('corpo','raiz',(0,0,0)),('gira','corpo',(0,0,p.get('gz',h*.5))),('a','corpo',p.get('pa',(0,0,h*.5))),('b','corpo',p.get('pb',(0,0,h*.5)))]
OSSOS={'humano':ossos_humano,'quad':ossos_quad,'ave':ossos_ave,'gosma':ossos_gosma,'voa':ossos_voa,'aranha':ossos_aranha,'planta':ossos_planta,'peixe':ossos_peixe,'veiculo':ossos_veiculo,'coisa':ossos_coisa}

def armar(fam,p):
    ad=bpy.data.armatures.new('R'); ob=bpy.data.objects.new('R',ad); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; bpy.ops.object.mode_set(mode='EDIT'); eb={}
    for n,pai,c in OSSOS[fam](p):
        b=ad.edit_bones.new(n); b.head=c; b.tail=(c[0],c[1],c[2]+.12); b.roll=0
        if pai: b.parent=eb[pai]
        eb[n]=b
    bpy.ops.object.mode_set(mode='OBJECT'); return ob
def vestir(m,ob,nome='M'):   # malha com cada pedaço preso no seu osso
    o=m.objeto(nome); o.parent=ob; g={}
    for i,b in enumerate(m.vg+[None]*(len(o.data.vertices)-len(m.vg))):
        b=b or 'raiz'
        if b not in g: g[b]=o.vertex_groups.new(name=b)
        g[b].add([i],1.0,'REPLACE')
    md=o.modifiers.new('Armature','ARMATURE'); md.object=ob; return o

# ---------- animações: nome → (duração, repete, quadros, função t(0–1) → {osso: (rx,ry,rz)} ; chave '@' = deslocamento da raiz ; 'osso*' = escala)
def ch(t,*k):   # interpolação suave entre (tempo, valor)
    if t<=k[0][0]: return k[0][1]
    for (a,va),(b,vb) in zip(k,k[1:]):
        if t<=b: u=(t-a)/(b-a); u=u*u*(3-2*u); return tuple(x+(y-x)*u for x,y in zip(va,vb)) if isinstance(va,tuple) else va+(vb-va)*u
    return k[-1][1]
def asas(t,f=1,a=22): return {'asa_d':(0,a*s_(t*f),0),'asa_e':(0,-a*s_(t*f),0),'ponta_d':(0,a*s_(t*f,-.18),0),'ponta_e':(0,-a*s_(t*f,-.18),0)}
def h_idle(t): r=s_(t); return {'@':(0,0,-.012+.012*r),'tronco':(1.5*r,0,0),'cabeca':(-1.5*r,0,3*s_(t,.2)),'braco_d':(-10+3*r,-9,0),'mao_d':(-22+2*r,0,0),'braco_e':(-6-3*r,9,0),'mao_e':(-18-2*r,0,0),'capa':(6+3*r,0,0),'cauda':(0,0,12*s_(t)),'cauda2':(0,0,14*s_(t,-.15)),**asas(t,2,9)}
def h_anda(t,k=1,inc=4):
    p=s_(t); q=s_(t,.25); return {'@':(0,0,.03*k*abs(p)-.01),'quadril':(0,0,5*k*p),'tronco':(inc,0,-9*k*p),'cabeca':(-inc*.7,0,5*k*p),'perna_d':(-32*k*p,0,0),'perna_e':(32*k*p,0,0),'pe_d':(max(0,38*k*q)+5,0,0),'pe_e':(max(0,-38*k*q)+5,0,0),
     'braco_d':(26*k*p-8,-8,0),'braco_e':(-26*k*p-6,8,0),'mao_d':(-24-12*k*max(0,-p),0,0),'mao_e':(-20-12*k*max(0,p),0,0),'capa':(16*k+5*q,0,0),'cauda':(-6,0,16*p),'cauda2':(0,0,14*q),**asas(t,1,12)}
def h_corre(t): d=h_anda(t,1.55,13); p=s_(t); d['@']=(0,0,.075*abs(s_(t,.12))); d['mao_d']=(-62,0,0); d['mao_e']=(-62,0,0); d['capa']=(42+8*s_(2*t),0,0); return d
def pose(**k): return k
def h_espada(t):
    return {'tronco':(ch(t,(0,0),(.25,-6),(.5,16),(1,2)),0,ch(t,(0,0),(.25,-28),(.5,34),(.75,22),(1,0))),'quadril':(0,0,ch(t,(0,0),(.25,-8),(.5,10),(1,0))),'braco_d':(ch(t,(0,-10),(.25,-165),(.48,-38),(.7,-20),(1,-10)),ch(t,(0,-9),(.25,-20),(.5,12),(1,-9)),0),'mao_d':(ch(t,(0,-22),(.25,-60),(.48,-6),(1,-22)),0,0),'braco_e':(ch(t,(0,-6),(.25,-40),(.5,28),(1,-6)),14,0),'mao_e':(-35,0,0),
     'perna_d':(ch(t,(0,0),(.25,12),(.5,-30),(1,0)),0,0),'pe_d':(ch(t,(0,0),(.5,18),(1,0)),0,0),'perna_e':(ch(t,(0,0),(.25,-10),(.5,24),(1,0)),0,0),'cabeca':(ch(t,(0,0),(.5,-8),(1,0)),0,0),'capa':(ch(t,(0,6),(.5,40),(1,8)),0,0),'@':(0,ch(t,(0,0),(.5,-.12),(1,0)),ch(t,(0,0),(.5,-.03),(1,0))),**asas(t,1,16)}
def h_soco(t):
    d=h_espada(t); d['braco_d']=(ch(t,(0,-10),(.28,20),(.5,-95),(1,-10)),ch(t,(0,-9),(.28,-26),(.5,6),(1,-9)),0); d['mao_d']=(ch(t,(0,-22),(.28,-95),(.5,-4),(1,-22)),0,0); return d
def h_garras(t):
    d=h_espada(t); d['braco_d']=(ch(t,(0,-10),(.28,-150),(.52,-40),(1,-10)),ch(t,(0,-9),(.28,-42),(.52,16),(1,-9)),0); d['braco_e']=(ch(t,(0,-6),(.34,-150),(.6,-36),(1,-6)),ch(t,(0,9),(.34,42),(.6,-16),(1,9)),0); d['tronco']=(ch(t,(0,0),(.28,-14),(.55,24),(1,0)),0,0); d['mandibula']=(ch(t,(0,0),(.3,28),(.7,20),(1,0)),0,0); return d
def h_lanca(t):
    d=h_espada(t); d['braco_d']=(ch(t,(0,-10),(.3,40),(.52,-72),(1,-10)),-6,0); d['mao_d']=(ch(t,(0,-22),(.3,-100),(.52,-8),(1,-22)),0,0); d['arma_d']=(ch(t,(0,0),(.3,55),(.52,72),(1,0)),0,0); return d
def h_cajado(t):
    k=ch(t,(0,0),(.35,1),(.75,1),(1,0)); return {'tronco':(ch(t,(0,0),(.3,-10),(.5,12),(.75,8),(1,0)),0,-12*k),'braco_d':(-10-95*k,-9,0),'mao_d':(-22+4*k,0,0),'arma_d':(82*k,0,0),'braco_e':(ch(t,(0,-6),(.3,-120),(.5,-80),(.75,-80),(1,-6)),9+18*k,0),'mao_e':(-18,0,0),'cabeca':(-5*k,0,0),'perna_d':(12*k,0,0),'perna_e':(-14*k,0,0),'capa':(6+26*k,0,0),'@':(0,-.03*k,.05*k),**asas(t,2,18)}
def h_arco(t):
    k=ch(t,(0,0),(.25,1),(.7,1),(1,0)); pu=ch(t,(0,0),(.22,.1),(.58,1),(.64,0),(1,0)); return {'tronco':(0,0,-52*k),'cabeca':(0,0,50*k),'braco_e':(-6-84*k,9-9*k,52*k),'mao_e':(-18+18*k,0,0),'braco_d':(-10-80*k,-9-20*pu,30*k+(-40)*pu),'mao_d':(-22-8*k-92*pu,0,0),'perna_d':(14*k,0,0),'perna_e':(-14*k,0,0),'capa':(8+6*k,0,0),'@':(0,.04*ch(t,(0,0),(.6,0),(.66,1),(1,0)),0),**asas(t,1,10)}
def h_dor(t): k=ch(t,(0,0),(.25,1),(1,0)); return {'tronco':(-20*k,0,14*k),'cabeca':(-18*k,0,-10*k),'braco_d':(-10-38*k,-9-26*k,0),'braco_e':(-6-38*k,9+26*k,0),'mao_d':(-22-30*k,0,0),'mao_e':(-18-30*k,0,0),'perna_d':(-14*k,0,0),'perna_e':(10*k,0,0),'@':(0,.09*k,0),'capa':(6,0,0)}
def h_morre(t):
    a=ch(t,(0,0),(.2,-14),(.62,-82),(.74,-78),(.85,-86),(1,-86)); k=ch(t,(0,0),(.6,1),(1,1)); return {'raiz':(a,0,0),'tronco':(-6*k,0,8*k),'cabeca':(-10*k,0,22*k),'braco_d':(-30*k,-62*k,0),'braco_e':(-20*k,58*k,0),'mao_d':(-20,0,0),'mao_e':(-20,0,0),'perna_d':(-14*k,-8*k,0),'perna_e':(6*k,10*k,0),'pe_d':(22*k,0,0),'pe_e':(8*k,0,0),'@':(0,0,.16*k+.1*ch(t,(0,0),(.25,1),(.6,0),(1,0)))}
SENTA={'@':(0,.05,-.2),'perna_d':(-82,-7,0),'perna_e':(-82,7,0),'pe_d':(78,0,0),'pe_e':(78,0,0)}
def h_senta(t): d=h_idle(t); d.update(SENTA); d['braco_d']=(-32,-9,0); d['braco_e']=(-32,9,0); d['mao_d']=(-32,0,0); d['mao_e']=(-32,0,0); d['tronco']=(2+1.5*s_(t),0,0); return d
def h_bebe(t): d=h_senta(t); k=ch(t,(0,0),(.3,0),(.42,1),(.62,1),(.75,0),(1,0)); d['braco_d']=(-45-32*k,-9,18*k); d['mao_d']=(-45-72*k,0,0); d['cabeca']=(-16*k,0,0); return d
def h_le(t): d=h_senta(t); d['cabeca']=(20,0,7*s_(t)); d['braco_d']=(-48,-4,24); d['braco_e']=(-48,4,-24); d['mao_d']=(-52,0,0); d['mao_e']=(-52-14*max(0,s_(t,.3)),0,0); return d
def h_dorme(t): r=s_(t); return {'raiz':(-88,0,0),'@':(0,.8,.2+.012*r),'tronco':(2*r,0,0),'cabeca':(4,0,30),'braco_d':(-20,-14,0),'braco_e':(-52,-10,0),'mao_e':(-60,0,0),'mao_d':(-20,0,0),'perna_d':(-24,0,0),'pe_d':(40,0,0),'perna_e':(-8,0,0),'pe_e':(18,0,0)}
def h_reza(t): d=h_idle(t); d.update({'braco_d':(-52,-2,34),'braco_e':(-52,2,-34),'mao_d':(-72,0,0),'mao_e':(-72,0,0),'cabeca':(22+3*s_(t),0,0),'tronco':(8+2*s_(t),0,0)}); return d
def h_martela(t): d=h_idle(t); k=ch(t,(0,0),(.35,1),(.5,-.15),(.6,0),(1,0)); d.update({'braco_d':(-62-85*k,-6,8),'mao_d':(-32-34*k,0,0),'tronco':(14-9*k,0,-8*k),'cabeca':(12,0,0),'braco_e':(-55,4,-12),'mao_e':(-28,0,0)}); return d
def h_toca(t): d=h_idle(t); d.update({'braco_d':(-28,-8,30),'mao_d':(-62+13*s_(4*t),0,0),'braco_e':(-44,16,-14),'mao_e':(-78,0,8*s_(2*t)),'cabeca':(4,8*s_(2*t),0),'tronco':(0,4*s_(2*t),6*s_(t)),'perna_e':(-6*max(0,s_(2*t)),0,0)}); return d
def h_flauta(t): d=h_idle(t); d.update({'braco_d':(-74,-8,46),'mao_d':(-66,0,0),'braco_e':(-70,6,-22),'mao_e':(-60,0,0),'cabeca':(4,5*s_(2*t),14),'tronco':(0,3*s_(2*t),8*s_(t))}); return d
def h_danca(t): p=s_(2*t); return {'@':(0,0,.07*abs(p)),'raiz':(0,0,0),'quadril':(0,7*p,16*s_(t)),'tronco':(0,-9*p,22*s_(t)),'cabeca':(0,8*p,0),'braco_d':(-140-20*p,-26,0),'braco_e':(-140+20*p,26,0),'mao_d':(-30,0,0),'mao_e':(-30,0,0),'perna_d':(-26*max(0,p),-8,0),'perna_e':(-26*max(0,-p),8,0),'pe_d':(32*max(0,p),0,0),'pe_e':(32*max(0,-p),0,0),'cauda':(0,0,24*p)}
def h_acena(t): d=h_idle(t); d.update({'braco_d':(-155,-24,0),'mao_d':(-14,26*s_(3*t),0),'cabeca':(-4,6*s_(t),0)}); return d
def h_fala(t): d=h_idle(t); d.update({'braco_d':(-34-13*s_(t),-12,12),'mao_d':(-62+20*s_(2*t),0,0),'braco_e':(-24+9*s_(t,.4),12,0),'mao_e':(-46+14*s_(2*t,.3),0,0),'cabeca':(3*s_(2*t),0,9*s_(t)),'mandibula':(5+5*s_(4*t),0,0)}); return d
def h_pesca(t): d=h_idle(t); k=max(0,s_(t))**6; d.update({'braco_d':(-52-24*k,-4,22),'mao_d':(-32,0,0),'braco_e':(-56-24*k,4,-28),'mao_e':(-40,0,0),'tronco':(4-9*k,0,0),'arma_d':(20,0,0)}); return d
def h_monta(t): d=h_idle(t); d.update({'perna_d':(-62,-32,0),'perna_e':(-62,32,0),'pe_d':(62,0,0),'pe_e':(62,0,0),'braco_d':(-42,-2,14),'braco_e':(-42,2,-14),'mao_d':(-34,0,0),'mao_e':(-34,0,0),'@':(0,0,0)}); return d
def h_colhe(t): d=h_idle(t); k=s_(2*t); d.update({'@':(0,0,-.17),'perna_d':(-72,0,0),'pe_d':(96,0,0),'perna_e':(-32,0,0),'pe_e':(84,0,0),'tronco':(32+4*k,0,0),'cabeca':(-8,0,0),'braco_d':(-62+14*k,-4,10),'braco_e':(-62-14*k,4,-10),'mao_d':(-20,0,0),'mao_e':(-20,0,0)}); return d
def h_racha(t): d=h_espada(t); k=ch(t,(0,0),(.4,1),(.6,-.1),(1,0)); d.update({'braco_d':(-45-120*k,-2,14),'braco_e':(-45-120*k,2,-22),'mao_d':(-22-20*k,0,0),'mao_e':(-22-20*k,0,0),'tronco':(18-24*k,0,0),'cabeca':(0,0,0)}); return d
def h_rema(t): d=h_senta(t); k=s_(t); d.update({'tronco':(8+15*k,0,0),'braco_d':(-62-20*k,-8,0),'braco_e':(-62-20*k,8,0),'mao_d':(-32+24*k,0,0),'mao_e':(-32+24*k,0,0)}); return d
def h_voa(t): d=h_idle(t); d.update({'@':(0,0,.16+.07*s_(t)),'tronco':(9,0,0),'perna_d':(12+6*s_(t),0,0),'perna_e':(20-6*s_(t),0,0),'pe_d':(26,0,0),'pe_e':(32,0,0),**asas(t,2,34)}); return d
def h_voa_anda(t): d=h_voa(t); d['tronco']=(26,0,0); d['cabeca']=(-20,0,0); d['perna_d']=(36,0,0); d['perna_e']=(44,0,0); d.update(asas(t,2,42)); return d
def h_abraca(t): d=h_anda(t,.75,8); d['braco_d']=(-78+6*s_(t),-5,0); d['braco_e']=(-86-6*s_(t),5,0); d['mao_d']=(-8,0,0); d['mao_e']=(-4,0,0); d['tronco']=(8,7*s_(t),0); return d
def h_preso(t): d=h_idle(t); d.update({'@':(0,0,-.2),'braco_d':(-168,-16,0),'braco_e':(-168,16,0),'mao_d':(-4,0,0),'mao_e':(-4,0,0),'cabeca':(26+4*s_(t),0,0),'perna_d':(-62,0,0),'pe_d':(92,0,0),'perna_e':(-62,0,0),'pe_e':(92,0,0)}); return d
def _pata(u,apoio,ang,dob):   # apoio: o casco fica no chão e o corpo passa por cima; no ar: dobra, avança e estica
    u%=1
    if u<apoio: w=u/apoio; return -ang+2*ang*w,7*math.sin(math.pi*w)
    w=(u-apoio)/(1-apoio); return ang*math.cos(math.pi*w)+4*math.sin(2*math.pi*w),dob*math.sin(math.pi*w**.72)
def q_idle(t):   # respira, troca o peso, olha em volta e abana o rabo
    r=s_(2*t); olha=ch(t,(0,0),(.18,0),(.30,22),(.46,20),(.58,-6),(.68,-16),(.82,-14),(1,0)); p=s_(t); return {'@':(.012*p,0,.008*r),'corpo':(.7*r,1.4*p,0),'pescoco':(3*r+2*s_(t,.1),0,olha*.35),'cabeca':(3*s_(2*t,.2)+ch(t,(0,0),(.55,0),(.62,9),(.70,-4),(.8,0),(1,0)),0,olha*.65),'rabo':(4*s_(2*t),0,14*s_(3*t)),'rabo2':(6*s_(2*t,-.15),0,20*s_(3*t,-.16)),'p_fd':(-1.5*p,-1.4*p,0),'p_fe':(1.5*p,-1.4*p,0),'p_td':(0,-1.4*p,0),'p_te':(0,-1.4*p,0),**asas(t,1,7)}
def q_anda(t,k=1):   # passo: um casco por vez (trás, frente do mesmo lado, outro lado), o ombro rola e a cabeça marca o compasso
    d={'@':(.014*k*s_(t,.12),0,.014*k*s_(2*t,.1)),'corpo':(1.6*k*s_(2*t,.05),2.6*k*s_(t,.12),2.2*k*s_(t)),'pescoco':(5*k*s_(2*t,-.08),0,-2.4*k*s_(t)),'cabeca':(-4*k*s_(2*t,-.14),-1.6*k*s_(t,.12),2*s_(t,-.1)),'rabo':(8*k+3*s_(2*t),0,13*s_(t,-.05)),'rabo2':(4*s_(2*t,-.15),0,17*s_(t,-.22)),**asas(t,1,9)}
    for n,f,a,b in(('td',0,25,30),('fd',.25,24,44),('te',.5,25,30),('fe',.75,24,44)): x,y=_pata(t-f,.62,a*k,b*k); d['p_'+n]=(x,0,0); d['c_'+n]=(y,0,0)
    return d
def q_corre(t):   # galope: trás empurra, voa recolhido, frente recebe; a coluna abre e fecha
    d={'@':(0,.05*s_(t,-.1),.045+.075*math.cos(2*math.pi*(t-.93))),'corpo':(9*s_(t,-.35),1.5*s_(t),0),'pescoco':(10-11*s_(t,-.40),0,0),'cabeca':(-4+8*s_(t,-.52),0,1.5*s_(t)),'rabo':(-24+12*s_(t,-.55),0,5*s_(t)),'rabo2':(-6+18*s_(t,-.72),0,8*s_(t,-.2)),**asas(t,1,20)}
    for n,f,a,b in(('te',0,43,62),('td',.11,43,62),('fe',.42,40,82),('fd',.54,42,82)): x,y=_pata(t-f,.30,a,b); d['p_'+n]=(x,0,0); d['c_'+n]=(y,0,0)
    return d
def q_ataca(t): k=ch(t,(0,0),(.3,-.5),(.5,1),(1,0)); return {'@':(0,-.24*k,.05*max(0,k)),'corpo':(-8*k,0,0),'pescoco':(28*k,0,0),'cabeca':(-14*k,0,14*s_(t)),'mandibula':(ch(t,(0,0),(.3,32),(.52,0),(1,0)),0,0),'p_fd':(-30*k,0,0),'p_fe':(-18*k,0,0),'p_td':(18*k,0,0),'p_te':(18*k,0,0),'rabo':(-20*k,0,0),**asas(t,1,30)}
def q_dor(t): k=ch(t,(0,0),(.25,1),(1,0)); return {'@':(0,.1*k,0),'corpo':(-7*k,6*k,0),'pescoco':(-22*k,0,0),'cabeca':(-12*k,0,16*k),'p_fd':(-16*k,0,0),'p_fe':(-16*k,0,0)}
def q_morre(t): k=ch(t,(0,0),(.25,.12),(.7,1),(.8,.94),(1,1)); d={'raiz':(0,88*k,0),'@':(-.12*k,0,.14*k),'pescoco':(12*k,0,0),'cabeca':(10*k,0,0),'rabo':(22*k,0,0)}; d.update({f'p_{n}':(a*k,0,0) for n,a in(('fd',-22),('fe',-8),('td',20),('te',8))}); return d
def q_come(t): d=q_idle(t); d['pescoco']=(62+3*s_(3*t),0,0); d['cabeca']=(8+6*s_(4*t),0,0); d['mandibula']=(8+8*s_(5*t),0,0); return d
def q_deita(t): d=q_idle(t); d['@']=(0,0,-.3); d.update({f'p_{n}':(-78 if n[0]=='f' else 62,0,0) for n in('fd','fe','td','te')}); d.update({f'c_{n}':(150 if n[0]=='f' else -120,0,0) for n in('fd','fe','td','te')}); d['cabeca']=(12,0,0); return d
def q_voa(t):
    d={'@':(0,0,.1*s_(t)),'corpo':(-4+3*s_(t),0,0),'pescoco':(6*s_(t,.2),0,0),'cabeca':(4*s_(t,.4),0,0),'rabo':(-10,0,9*s_(t)),'rabo2':(-8,0,12*s_(t,-.2)),'asa_d':(0,-16+42*s_(t),0),'asa_e':(0,16-42*s_(t),0),'ponta_d':(0,30*s_(t,-.2),0),'ponta_e':(0,-30*s_(t,-.2),0)}
    d.update({'p_fd':(-32,0,0),'p_fe':(-24,0,0),'c_fd':(72,0,0),'c_fe':(62,0,0),'p_td':(32,0,0),'p_te':(38,0,0),'c_td':(24,0,0),'c_te':(20,0,0)}); return d
def _bica(t,*q): return sum(max(0,1-abs((t-c)/l))**2*(3-2*max(0,1-abs((t-c)/l)))*h for c,l,h in q)   # pequenos trancos: (instante, largura, força)
def a_idle(t):   # ave: respira, vira a cabeça de repente (e segura), arruma as asas
    vira=ch(t,(0,0),(.10,0),(.13,30),(.30,28),(.33,-24),(.52,-26),(.55,8),(.74,6),(.77,0),(1,0)); a=_bica(t,(.86,.05,9),(.91,.05,7)); r=s_(3*t)
    return {'corpo':(1.6*r,1.5*s_(t),0),'cabeca':(3*r+_bica(t,(.42,.05,14)),vira*.25,vira),'asa_d':(0,1.5*r+a*2,0),'asa_e':(0,-1.5*r-a*2,0),'rabo':(3*r+a,0,5*s_(t)),'perna_d':(0,0,0),'perna_e':(0,0,0)}
def a_come(t):   # cisca: abaixa, três bicadas, levanta e olha
    k=ch(t,(0,0),(.12,1),(.62,1),(.74,0),(1,0)); b=_bica(t,(.2,.045,1),(.33,.045,1),(.46,.045,1)); return {'corpo':(26*k+7*b,0,0),'cabeca':(30*k+26*b-6*(1-k)*s_(2*t),0,20*ch(t,(0,0),(.78,0),(.82,1),(.94,1),(1,0))),'rabo':(-14*k,0,0),'asa_d':(0,3*b,0),'asa_e':(0,-3*b,0)}
def _pe_ave(u,ang): u%=1; return (-ang+2*ang*u/.6,0) if u<.6 else (ang*math.cos(math.pi*(u-.6)/.4),math.sin(math.pi*(u-.6)/.4))
def a_anda(t,k=1):   # a cabeça fica parada no ar e o corpo alcança (duas vezes por ciclo), bamboleio de um pé para o outro
    d={'@':(.012*k*s_(t),0,.012*k*(1+math.cos(4*math.pi*(t-.05)))),'corpo':(3+2*s_(2*t),7*k*s_(t),4*s_(t,.25)),'rabo':(4*s_(2*t,-.1),0,11*k*s_(t,-.1)),'asa_d':(0,3+2*s_(2*t),0),'asa_e':(0,-3-2*s_(2*t),0)}
    u=(2*t)%1; j=(u/.7*2-1) if u<.7 else 1-2*ch((u-.7)/.3,(0,0),(1,1)); d['cabeca']=(-3+11*k*j,-6*k*s_(t),-4*s_(t,.25))
    for n,f in(('d',0),('e',.5)): a,l=_pe_ave(t+f,34*k); d['perna_'+n]=(a+12*l,0,0)
    return d
def a_corre(t): d=a_anda(t,1.2); q=s_(2*t); d['asa_d']=(0,34+26*q,-8*q); d['asa_e']=(0,-34-26*q,8*q); d['corpo']=(13+3*q,6*s_(t),4*s_(t,.25)); d['cabeca']=(-9+4*q,0,0); d['@']=(0,0,.05*abs(s_(t))); return d
def a_voa(t):   # batida: desce forte e aberta, sobe mais rápido e recolhida; o corpo sobe com a batida
    b=_curva(t,(0,1),(.30,0),(.58,-1),(.80,.1)); sobe=max(0,math.sin(2*math.pi*(t-.58))); return {'@':(0,0,.055*s_(t,-.08)),'corpo':(-12+4*s_(t,.1),0,0),'cabeca':(11-4*s_(t,.1),0,0),'asa_d':(-10*b,34+62*b,-16*sobe),'asa_e':(-10*b,-34-62*b,16*sobe),'perna_d':(62+5*s_(t),0,0),'perna_e':(66+5*s_(t,.1),0,0),'rabo':(-10+9*s_(t,-.15),0,0)}
def a_ataca(t): k=ch(t,(0,0),(.4,1),(1,0)); return {'@':(0,-.12*k,.06*k),'corpo':(30*k,0,0),'cabeca':(20*k,0,0),'asa_d':(0,72*k,0),'asa_e':(0,-72*k,0)}
def a_morre(t): k=ch(t,(0,0),(.7,1),(1,1)); return {'raiz':(0,92*k,0),'@':(0,0,.08*k),'asa_d':(0,40*k,0),'cabeca':(20*k,0,0)}
def g_idle(t): r=s_(t); b=.022*s_(3*t); return {'corpo*':(1+.05*r+b,1+.05*r-b,1-.07*r),'corpo':(2*s_(t,.2),3*s_(t),0),'olhos':(3*s_(2*t),0,ch(t,(0,0),(.2,0),(.28,12),(.5,11),(.58,-10),(.8,-9),(.9,0),(1,0))),'solto':(6*s_(2*t),0,28*s_(t)),'solto2':(0,14*s_(t,.4),0)}
def g_anda(t):   # pula: agacha, estica e voa, cai esparramando e treme até parar
    z=ch(t,(0,-.8),(.10,-1),(.24,1),(.42,.35),(.60,.55),(.70,-1.25),(.80,.35),(.89,-.55),(1,-.8)); u=min(1,max(0,(t-.18)/.48)); al=4*u*(1-u); e=1+.20*z; w=1/math.sqrt(max(.4,e))
    return {'@':(0,0,.26*al),'corpo*':(w,w,e),'corpo':(ch(t,(0,4),(.12,8),(.3,-10),(.62,9),(.8,-3),(1,4)),0,0),'olhos':(-6*z,0,0),'solto':(18*z,0,14*s_(t)),'solto2':(0,10*z,0)}
def g_ataca(t): k=ch(t,(0,0),(.3,-.7),(.52,1),(1,0)); return {'@':(0,-.32*max(0,k),.18*max(0,k)),'corpo*':(1-.14*k,1+.16*k,1+.12*k),'corpo':(16*k,0,0)}
def g_dor(t): k=ch(t,(0,0),(.25,1),(1,0)); return {'corpo*':(1+.24*k,1+.24*k,1-.32*k),'@':(0,.08*k,0)}
def g_morre(t): k=ch(t,(0,0),(.2,-.2),(.8,1),(1,1)); return {'corpo*':(1+.5*k,1+.5*k,max(.08,1-.92*k)),'solto*':(1-.95*max(0,k),)*3,'solto2*':(1-.95*max(0,k),)*3}
def v_idle(t): d={'@':(0,0,.08*s_(t)),'corpo':(3*s_(t,.3),3*s_(t),0),'mandibula':(4+4*s_(2*t),0,0),'olho':(5*s_(t),0,11*s_(t,.2))}; d.update({f't{i}':(9*s_(t,i*.13),9*s_(t,i*.17+.2),0) for i in range(8)}); d.update({f'u{i}':(15*s_(t,i*.13-.2),15*s_(t,i*.17),0) for i in range(8)}); return d
def v_anda(t): d=v_idle(t); d['@']=(.05*s_(t,.25),0,.06*s_(2*t)); d['corpo']=(15+4*s_(2*t,.1),6*s_(t),4*s_(t,.25)); d.update({f't{i}':(24+9*s_(t,i*.13),8*s_(t,i*.17+.2),0) for i in range(8)}); return d
def v_ataca(t): k=ch(t,(0,0),(.35,-.6),(.52,1),(1,0)); d=v_idle(t); d.update({'@':(0,-.36*k,.1*k),'corpo':(18*k,0,0),'mandibula':(ch(t,(0,4),(.35,42),(.55,0),(1,4)),0,0)}); return d
def v_dor(t): k=ch(t,(0,0),(.25,1),(1,0)); d=v_idle(t); d.update({'@':(0,.2*k,0),'corpo':(-22*k,10*k,0)}); return d
def v_morre(t): k=ch(t,(0,0),(.7,1),(1,1)); d={'@':(0,0,0),'corpo':(26*k,64*k,0),'corpo*':(1-.25*k,)*3,'mandibula':(26*k,0,0),'raiz':(0,0,0)}; d['cai']=k; d.update({f't{i}':(30*k,0,0) for i in range(8)}); return d
def r_idle(t):   # aranha: respira, uma perna de cada vez tateia o chão
    d={'@':(0,0,.012*s_(2*t)),'corpo':(1.5*s_(2*t,.1),1.2*s_(t),0),'cabeca':(3*s_(3*t),0,9*s_(t,.3))}
    for i in range(8): k=_bica(t,(.1+.1*i,.06,1)); s=1 if i<4 else -1; d[f'p{i}']=(0,s*(16*k+1.2*s_(2*t,i*.1)),s*7*k); d[f'q{i}']=(0,-s*13*k,0)
    return d
def r_anda(t):   # quatro pernas no chão, quatro no ar, em onda de trás para a frente
    d={'@':(.006*s_(t),0,.014*s_(2*t)),'corpo':(1.5*s_(2*t),2*s_(t),2.4*s_(t,.2)),'cabeca':(2*s_(2*t),0,-2.4*s_(t,.2))}
    for i in range(8):
        s=1 if i<4 else -1; j=i%4; u=(t+.5*((j+(i>=4))%2)+.07*j)%1
        if u<.58: w=u/.58; x,z=1-2*w,0
        else: w=(u-.58)/.42; x,z=-math.cos(math.pi*w),math.sin(math.pi*w)
        d[f'p{i}']=(0,s*19*z,-s*17*x); d[f'q{i}']=(0,-s*(15*z-5*(1-abs(x))),0)
    return d
def r_ataca(t): k=ch(t,(0,0),(.3,-.6),(.5,1),(1,0)); return {'@':(0,-.3*k,.08*k),'corpo':(-18*k,0,0),'p0':(-52*max(0,k),0,0),'p4':(-52*max(0,k),0,0)}
def r_morre(t): k=ch(t,(0,0),(.7,1),(1,1)); d={'@':(0,0,-.2*k)}; d.update({f'p{i}':(0,(-52 if i<4 else 52)*k,0) for i in range(8)}); return d
def p_idle(t): d={'c1':(3*s_(t),4*s_(t,.2),0),'c2':(4*s_(t,-.1),6*s_(t,.1),0),'cabeca':(6*s_(t,-.2),7*s_(t),0),'mandibula':(7+7*s_(t),0,0)}; d.update({f'f{i}':(5*s_(t,i*.25),5*s_(t,i*.25+.2),0) for i in range(4)}); return d
def p_ataca(t): k=ch(t,(0,0),(.32,-.7),(.5,1),(1,0)); d=p_idle(t); d.update({'c1':(18*k,0,0),'c2':(26*k,0,0),'cabeca':(26*k,0,0),'mandibula':(ch(t,(0,7),(.32,55),(.54,0),(1,7)),0,0)}); return d
def p_dor(t): k=ch(t,(0,0),(.25,1),(1,0)); return {'c1':(-12*k,0,0),'c2':(-16*k,8*k,0),'cabeca':(-14*k,0,0)}
def p_morre(t): k=ch(t,(0,0),(.7,1),(1,1)); d={'c1':(22*k,20*k,0),'c2':(44*k,26*k,0),'cabeca':(46*k,0,0),'mandibula':(24*k,0,0)}; d.update({f'f{i}':(26*k,0,0) for i in range(4)}); return d
def x_nada(t): return {'@':(0,0,.02*s_(t)),'corpo':(0,0,9*s_(t)),'rabo':(0,0,32*s_(t,-.2))}
def w_anda(t,k=1):
    d={'corpo':(1.2*k*s_(2*t),1.6*k*s_(t),0),'@':(0,0,.012*k*abs(s_(2*t))),'cabeca':(5*k*s_(2*t),0,0)}; d.update({f'roda{i}':(360*t*k if k else 0,0,0) for i in range(4)}); d.update({f'pa{i}':(-30*k*s_(t,(0,.5,.5,0)[i]),0,0) for i in range(4)}); return d
def w_idle(t): return {'cabeca':(4*s_(t),0,5*s_(t,.3)),'corpo':(0,0,0)}
def c_idle(t): return {'gira':(0,0,360*t),'a':(6*s_(t),0,0),'b':(-6*s_(t),0,0)}
def a_plana(t): r=s_(t); return {'@':(0,0,.05*s_(t,-.25)),'asa_d':(0,30*r,0),'asa_e':(0,-30*r,0),'corpo':(4*s_(t,.2),0,0),'cabeca':(-3*r,0,0),'perna_d':(35,0,0),'perna_e':(35,0,0),'rabo':(8*r,0,0)}
ANIM={
 'humano':{'idle':(2.4,1,9,h_idle),'walk':(.72,1,9,h_anda),'run':(.52,1,9,h_corre),'attack':(.5,0,11,h_espada),'attack_soco':(.46,0,10,h_soco),'attack_garras':(.55,0,11,h_garras),'attack_lanca':(.5,0,10,h_lanca),'attack_cajado':(.6,0,10,h_cajado),'attack_arco':(.6,0,13,h_arco),'hurt':(.34,0,6,h_dor),'death':(.95,0,12,h_morre),
   'sentado':(2.8,1,9,h_senta),'bebendo':(3.6,1,15,h_bebe),'lendo':(4,1,11,h_le),'dormindo':(3.2,1,9,h_dorme),'rezando':(3,1,9,h_reza),'martelando':(.9,1,11,h_martela),'tocando':(1.6,1,17,h_toca),'flauta':(2,1,11,h_flauta),'dancando':(1.2,1,17,h_danca),'acenando':(1.5,1,17,h_acena),'falando':(2.4,1,17,h_fala),'pescando':(3.2,1,17,h_pesca),'montado':(2.4,1,9,h_monta),'colhendo':(1,1,11,h_colhe),'rachando':(.8,1,11,h_racha),'remando':(1.4,1,9,h_rema),'voando':(1.1,1,13,h_voa),'voando_anda':(.8,1,13,h_voa_anda),'zumbi':(1.1,1,9,h_abraca),'preso':(3,1,9,h_preso)},
 'quad':{'idle':(5.2,1,41,q_idle),'walk':(.9,1,25,q_anda),'run':(.56,1,25,q_corre),'attack':(.5,0,10,q_ataca),'hurt':(.34,0,6,q_dor),'death':(.85,0,10,q_morre),'comendo':(5.2,1,41,q_come),'deitado':(5.2,1,41,q_deita),'voando':(1.0,1,13,q_voa)},
 'ave':{'idle':(4.6,1,61,a_idle),'comendo':(3.2,1,61,a_come),'walk':(.56,1,21,a_anda),'run':(.36,1,15,a_corre),'voando':(.46,1,17,a_voa),'planando':(1.1,1,13,a_plana),'attack':(.45,0,14,a_ataca),'hurt':(.3,0,6,a_ataca),'death':(.7,0,16,a_morre)},
 'gosma':{'idle':(3.0,1,37,g_idle),'walk':(.72,1,25,g_anda),'run':(.52,1,21,g_anda),'attack':(.5,0,16,g_ataca),'hurt':(.32,0,6,g_dor),'death':(.7,0,14,g_morre)},
 'voa':{'idle':(2.8,1,29,v_idle),'walk':(1.6,1,25,v_anda),'run':(1.1,1,25,v_anda),'attack':(.55,0,16,v_ataca),'hurt':(.34,0,6,v_dor),'death':(.9,0,18,v_morre)},
 'aranha':{'idle':(3.6,1,49,r_idle),'walk':(.62,1,21,r_anda),'run':(.36,1,17,r_anda),'attack':(.45,0,14,r_ataca),'hurt':(.3,0,6,r_ataca),'death':(.7,0,8,r_morre)},
 'planta':{'idle':(3.0,1,29,p_idle),'walk':(1,1,9,p_idle),'attack':(.55,0,17,p_ataca),'hurt':(.34,0,6,p_dor),'death':(.9,0,18,p_morre)},
 'peixe':{'idle':(.9,1,15,x_nada),'walk':(.6,1,13,x_nada),'run':(.35,1,9,x_nada)},
 'veiculo':{'idle':(2.6,1,9,w_idle),'walk':(.9,1,13,w_anda),'run':(.55,1,13,w_anda)},
 'coisa':{'idle':(4,1,9,c_idle)},
}
def gravado(ob,nome,dur,quadros,B,fps):   # animação que já vem pronta, quadro a quadro (movimento.py)
    ac=bpy.data.actions.new(nome); ob.animation_data.action=ac; pb=ob.pose.bones; n=len(quadros)
    for i,d in enumerate(quadros):
        fr=1+i/(n-1)*dur*fps
        for p in pb:
            p.rotation_mode='QUATERNION'; q=(B@Matrix(d[p.name].tolist())@B.transposed()).to_quaternion() if p.name in d else Quaternion()
            if i and p.rotation_quaternion.dot(q)<0: q=-q
            p.rotation_quaternion=q; p.keyframe_insert('rotation_quaternion',frame=fr)
        pb['raiz'].location=B@Vector(d['@'].tolist()); pb['raiz'].keyframe_insert('location',frame=fr)
    for p in pb: p.location=(0,0,0); p.rotation_quaternion=(1,0,0,0)
    return ac
def animar(ob,fam):   # grava todas as animações da família no esqueleto (30 qps)
    fps=30; sc=bpy.context.scene; sc.render.fps=fps; pb=ob.pose.bones; ob.animation_data_create(); nomes={b.name for b in ob.data.bones}
    B=Matrix(((1,0,0),(0,0,1),(0,-1,0))); acs=[]     # mundo → osso (x igual; y do osso = z; z do osso = −y)
    for nome,(dur,rep,n,f) in ANIM[fam].items():
        if n==0: acs.append(gravado(ob,nome,dur,f(),B,fps)); continue
        ac=bpy.data.actions.new(nome); ob.animation_data.action=ac; acs.append(ac)
        usados=set()
        for i in range(n):
            for k in f(i/(n-1)): usados.add(k)
        for i in range(n):
            t=i/(n-1); fr=1+t*dur*fps; d=f(t)
            for b in nomes:
                p=pb[b]; p.rotation_mode='QUATERNION'
                g=d.get(b,(0,0,0)); R=Matrix.Rotation(math.radians(g[2]),3,'Z')@Matrix.Rotation(math.radians(g[1]),3,'Y')@Matrix.Rotation(math.radians(g[0]),3,'X')
                q=(B@R@B.transposed()).to_quaternion()
                if i and p.rotation_quaternion.dot(q)<0: q=-q
                p.rotation_quaternion=q
                p.keyframe_insert('rotation_quaternion',frame=fr)
                if b+'*' in usados: e=d.get(b+'*',(1,1,1)); p.scale=(e[0],e[2],e[1]); p.keyframe_insert('scale',frame=fr)
            v=d.get('@',(0,0,0)); pb['raiz'].location=B@Vector(v); pb['raiz'].keyframe_insert('location',frame=fr)
        for p in pb: p.scale=(1,1,1); p.location=(0,0,0); p.rotation_quaternion=(1,0,0,0)
    ob.animation_data.action=None
    return {n:[a[0],a[1]] for n,a in ANIM[fam].items()}

# ---------- GENTE (corpo real, ~1,8 m): aproveita os gestos da família "humano" e acrescenta peito, pescoço, tornozelo, passo de verdade e pé no chão
def ossos_gente(p):   # medidas de um herói já estilizado (real.py: ESTILO)
    l=[('raiz',None,(0,0,0)),('quadril','raiz',(0,0,1.099)),('tronco','quadril',(0,.029,1.203)),('peito','tronco',(0,.026,1.357)),('pescoco','peito',(0,-.022,1.763)),('cabeca','pescoco',(0,-.064,1.835)),('mandibula','cabeca',(0,-.091,1.838)),('capa','peito',(0,.174,1.585)),('capa2','capa',(0,.23,1.2)),('capa3','capa2',(0,.27,.82)),('aba_f','quadril',(0,-.13,1.12)),('aba_t','quadril',(0,.14,1.12)),('cauda','quadril',(0,.111,1.119)),('cauda2','cauda',(0,.531,.919))]
    for k,s in(('d',-1),('e',1)): l+=[('ombro_'+k,'peito',(s*.03,-.02,1.60)),('braco_'+k,'ombro_'+k,(s*.276,-.031,1.639)),('mao_'+k,'braco_'+k,(s*.337,-.023,1.324)),('punho_'+k,'mao_'+k,(s*.371,-.079,1.026)),('arma_'+k,'punho_'+k,(s*.342,-.103,.87)),('perna_'+k,'quadril',(s*.131,.003,1.099)),('pe_'+k,'perna_'+k,(s*.146,-.036,.603)),('tornozelo_'+k,'pe_'+k,(s*.174,-.001,.107)),('dedos_'+k,'tornozelo_'+k,(s*.19,-.17,.03)),('asa_'+k,'peito',(s*.087,.186,1.524)),('ponta_'+k,'asa_'+k,(s*.817,.276,1.774))]
    return l
OSSOS['gente']=ossos_gente
def _chao(d):   # quanto o quadril sobe ou desce para o pé de apoio ficar no chão
    m=9; r=math.radians
    for k in 'de':
        a1=d.get('quadril',(0,))[0]+d.get('perna_'+k,(0,))[0]; a2=a1+d.get('pe_'+k,(0,))[0]; a3=a2+d.get('tornozelo_'+k,(0,))[0]; z=-.496*math.cos(r(a1))-.496*math.cos(r(a2))
        for y,h in((.06,-.107),(-.22,-.107)): m=min(m,z+y*math.sin(r(a3))+h*math.cos(r(a3)))
    return -1.099-m
def _gente(f,solta=False,arma=True):
    def g(t):
        d=dict(f(t)); o={}
        for k,v in d.items():
            if k=='tronco': o['tronco']=tuple(x*.45 for x in v); o['peito']=tuple(x*.55 for x in v)
            elif k=='cabeca': o['pescoco']=tuple(x*.4 for x in v); o['cabeca']=tuple(x*.6 for x in v)
            elif k=='braco_d': o[k]=(v[0]+4,v[1]+9,v[2])
            elif k=='braco_e': o[k]=(v[0]+2,v[1]-9,v[2])
            elif k=='@': o[k]=(v[0],v[1]*1.3,v[2]*.9) if 'raiz' in d and solta else tuple(x*1.9 for x in v)
            elif k=='capa': o['capa']=tuple(x*.55 for x in v); o['capa2']=tuple(x*.45 for x in v)
            else: o[k]=v
        if not solta:
            for k in 'de':
                if 'tornozelo_'+k not in o: o['tornozelo_'+k]=(max(-28,min(40,-(o.get('perna_'+k,(0,))[0]+o.get('pe_'+k,(0,))[0]+o.get('quadril',(0,))[0]))),0,0)
            a=o.get('@',(0,0,0)); o['@']=(a[0],a[1],_chao(o)+o.pop('pula',0))
        return o
    return g
def _curva(t,*k):   # curva suave e circular que passa pelos pontos
    t%=1; n=len(k)
    for i in range(n):
        a=k[i]; b=k[i+1] if i+1<n else (k[0][0]+1,k[0][1])
        if a[0]<=t<=b[0]:
            p=k[i-1] if i else (k[-1][0]-1,k[-1][1]); q=k[(i+2)%n]; q=(q[0]+(1 if i+2>=n else 0),q[1]); u=(t-a[0])/(b[0]-a[0]); w=b[0]-a[0]; ma=(b[1]-p[1])/(b[0]-p[0])*w; mb=(q[1]-a[1])/(q[0]-a[0])*w
            return (2*u**3-3*u*u+1)*a[1]+(u**3-2*u*u+u)*ma+(-2*u**3+3*u*u)*b[1]+(u**3-u*u)*mb
    return k[0][1]
def _perna(t,corre):
    if corre: q=_curva(t,(0,34),(.14,20),(.34,-16),(.45,-6),(.62,36),(.78,54),(.9,46)); j=_curva(t,(0,14),(.13,40),(.32,14),(.48,72),(.62,104),(.78,68),(.92,20)); p=_curva(t,(0,-6),(.1,0),(.24,4),(.35,48),(.5,86),(.66,58),(.86,2))
    else: q=_curva(t,(0,28),(.12,24),(.3,7),(.5,-13),(.6,-4),(.74,23),(.87,32)); j=_curva(t,(0,4),(.12,17),(.3,7),(.42,5),(.52,16),(.62,42),(.73,60),(.86,26),(.95,4)); p=_curva(t,(0,-18),(.09,0),(.36,0),(.5,22),(.61,56),(.72,48),(.86,0),(.95,-16))
    return -q,j,max(-26,min(44,p+q-j))
def g_passo(t,corre=False):
    o={}; k=1.6 if corre else 1
    for l,f in(('d',.5),('e',0)): a,j,p=_perna(t+f,corre); o['perna_'+l]=(a,0,0); o['pe_'+l]=(j,0,0); o['tornozelo_'+l]=(p,0,0)
    c=math.cos(2*math.pi*t); s=s_(t); o['quadril']=(3 if not corre else 8,3*k*s_(t,-.05),-5*k*c); o['tronco']=(2 if not corre else 5,-2*k*s,4*k*c); o['peito']=(2 if not corre else 6,-1*k*s,7*k*c); o['pescoco']=(-2*k,0,-3*k*c); o['cabeca']=(-2*k,0,-3*k*c)
    A=22 if not corre else 42; e=(-14,-10) if not corre else (-84,-22)   # braço contrário à perna
    o['braco_d']=(-A*c+(0 if not corre else 14),4,0); o['braco_e']=(A*c+(0 if not corre else 14),-4,0); o['mao_d']=(e[0]+e[1]*c,0,0); o['mao_e']=(e[0]-e[1]*c,0,0); o['arma_d']=(0,0,0)
    o['capa']=((9 if not corre else 26)+3*s_(2*t),0,2*c); o['capa2']=((7 if not corre else 18)+6*s_(2*t,-.2),0,3*s); o['cauda']=(-6,0,14*s); o['cauda2']=(0,0,14*s_(t,-.2)); o.update(asas(t,1,10))
    o['@']=(.018*s_(t,.25) if not corre else 0,0,_chao(o)+(.055*max(0,-math.cos(4*math.pi*(t-.02))) if corre else 0)); return o
def g_parado(t):   # respira, passa o peso de uma perna para a outra, olha em volta
    r=s_(2*t); s=s_(t); o={'quadril':(0,1.6*s,2),'tronco':(1.0*r,-1.5*s,-1),'peito':(-1.6*r,-.6*s,-2),'pescoco':(1,0,3*s_(t,.2)),'cabeca':(.8*r,1.2*s,6*s_(t,.2)),'braco_d':(3+1.2*r,2,0),'braco_e':(2+1.2*r,-2,0),'mao_d':(-13-1.5*r,0,0),'mao_e':(-11-1.5*r,0,0),'perna_d':(-3,-1.6*s,6),'pe_d':(4,0,0),'perna_e':(1,-1.6*s,-8),'pe_e':(3,0,0),'capa':(2+1.5*s,0,0),'capa2':(2*s_(t,-.2),0,1.5*s),'cauda':(0,0,12*s),'cauda2':(0,0,14*s_(t,-.15)),**asas(t,2,7)}
    for k in 'de': o['tornozelo_'+k]=(-(o['perna_'+k][0]+o['pe_'+k][0]),0,0)
    o['@']=(.012*s,0,_chao(o)); return o
_SOLTA={'sentado','dormindo','rezando','montado','remando','voando','voando_anda','death','pescando','preso','lendo','bebendo','colhendo'}
ANIM['gente']={n:(a[0],a[1],max(a[2],13),_gente(a[3],n in _SOLTA)) for n,a in ANIM['humano'].items()}
ANIM['gente'].update(idle=(5.2,1,27,g_parado),walk=(.95,1,25,g_passo),run=(.62,1,25,lambda t:g_passo(t,True)))
import golpes; ANIM['gente'].update(golpes.lista(ossos_gente({})))   # andar, correr, golpes e gestos com movimento gravado
_G=ossos_gente({}); ANIM['humano'].update(golpes.monstros(_G,ossos_humano({}),dict(ANIM['humano']),golpes.lista(_G)))   # monstros de duas pernas
