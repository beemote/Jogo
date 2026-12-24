# TODAS AS PEÇAS DO MAPA E DAS SALAS: escolhe a receita de cada id do catálogo (dados/assets_catalog.json) e exporta os pacotes GLB.
#   blender/bl.sh props [filtro]      → assets/modelos/props/<pacote>.glb  +  dados/modelos3d.json (id → pacote, tamanho, altura)
import sys,re,os,json,time
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from predios import *
import cores, salas
RAIZ=os.path.dirname(cores.AQUI)
CAT=json.load(open(RAIZ+'/dados/assets_catalog.json'))['props']
MB='#6b4028'; TER='#9a6c44'
G=lambda p,h,s,v:None
def cor_fruta(p): return None
def num(k):
    n=re.findall(r'_(\d+)',re.sub(r'_v\d+$','',k)); return int(n[-1]) if n else 0
def fol(p): v=p.verde('#4c8c3c'); return v,esc(mix(v,'#d8f070',.28),1.12)
def arv(m,w,h,p,k):   # árvore genérica: escolhe a espécie pelas cores do desenho
    v,c=fol(p); mr=p.marrom(MB); fv=p.frac(VERDE); fr=p.frac(lambda a,s,x:(a<.12 or a>.88) and s>.6 and x>.6); az=p.frac(lambda a,s,x:.48<a<.7 and s>.15 and x>.3)
    if 'DES_' in k and fv>.3: return palmeira(m,w,h,v,c,mr,False,13,True)
    if 'PRA_' in k: return palmeira(m,w,h,v,c,mr,False,11,True)
    if neve_frac(p)>.12 and fv+az>.12: return pinheiro(m,w,h,p.f(lambda a,s,x:.3<a<.6 and s>.2 and x<.7,'#2f6a5a'),'#4f9a84',mr,True)
    if neve_frac(p)>.2: return seca(m,w,h,p.f(lambda a,s,x:x<.6,'#6a5048'),7,.3)
    if fv<.12: return seca(m,w,h,p.geral('#5a4030'),7,.4,.25,.075)
    if 'PAN' in k and h/w>1.25: 
        tronco(m,h*.5,w*.08,mr,.2); [ (lambda q:copa(m,q,w*.2,h*.1,v,c,4))(galho(m,(0,0,h*.4),1.05*i,.9,h*.42,w*.05,mr,0)) for i in range(6)]; return
    redonda(m,w,h,v,c,mr,p.viva() if fr>.012 else None,14)
def rocha(m,w,h,p,k): c=p.geral('#8a8580'); pedra(m,w,h,c,p.clara(),1 if w<1.4 else 3,.42,p.verde() if p.frac(VERDE)>.25 else None)
def ruina(m,w,h,p,k):
    n=num(k); ve=p.frac(VERDE); c=p.f(lambda a,s,x:.35<x and not .17<a<.5,'#9a7a5c',.6); cl=p.f(lambda a,s,x:.5<x and not .17<a<.5,'#c8a884',.25); nv='NEV_' in k or 'SNOW' in k
    f={'OBJ_CAM_RUINA':{1:'torre',3:'muro',5:'muro',7:'pilar',9:'muro'},'OBJ_FLO_RUINA':{1:'muro',2:'muro',3:'idolo',4:'idolo',5:'muro',7:'muro',8:'idolo',10:'muro'},'OBJ_NEV_RUINA':{1:'arco',5:'arco',6:'arco',9:'pilar',13:'arco',15:'torre'},'OBJ_PAN_RUINA':{3:'idolo'},'OBJ_ROC_RUINA':{1:'torre',2:'torre',3:'muro'},'OBJ_DES_RUINA':{1:'arco',2:'muro',4:'muro'},'OBJ_RUI_RUINA_BROWN':{1:'torre',4:'pilar'},'OBJ_RUI_RUINA_SAND':{1:'arco'},'OBJ_RUI_RUINA_SNOW':{2:'torre',5:'pilar'},'OBJ_RUI_RUINA_WHITE':{4:'pilar'},'OBJ_RUI_RUINA_YELLOW':{1:'muro',3:'idolo',5:'muro'},'OBJ_AMA_RUINA':{2:'arco'}}
    b=re.sub(r'(_NEVE)?_\d+(_v\d+)?$','',k); forma=f.get(b,{}).get(n,'muro')
    arvs=p.verde() if ve>.1 and re.search('FLO_|YELLOW|PAN_RUINA_0?[14]',k) else None
    parede_ruina(m,w,h,c,cl,forma,p.verde() if ve>.06 and not arvs else None,nv,arvs)
    if nv: m.neve(.5); [m.bola(R(m,-.4,.4)*w,R(m,-.3,.2)*w,0,R(m,.3,.6),'#f2f8ff',rz=.25,jit=.3) for _ in range(5)]
    if 'AMA' in k: veias(m,w,h*.9,5)
def veias(m,w,h,n=6,cor='#a81e24'):
    for i in range(n): a=6.28*i/n+R(m,-.3,.3); galho(m,(R(m,-.1,.1),0,h*R(m,.4,.8)),a,-.5,w*.55,.09,cor,1,.5)
def cog(m,w,h,p,k):
    n=num(k); t=k
    if 'MARROM' in t: ch,cb,pt='#7a3c28','#e8dcc4',None
    elif 'VERMELHO' in t or 'RUBRO' in t: ch,cb,pt='#c83028','#f0e8d8','#fff4ec'
    elif 'LUNAR' in t: ch,cb,pt=p.viva('#5a8ae0'),'#dfe6f5','#d8f0ff'
    elif 'ETEREO' in t: ch,cb,pt=p.viva('#58d0b0'),'#d0f0e8','#e8fff8'
    elif 'MOR_' in t:
        if n<9: 
            m.tubo([(0,0,0),(.05,0,h*.35),(0,0,h*.62)],[w*.06,w*.04,w*.05],'#6b4630',6); m.bola(0,0,h*.72,w*.2,'#8fb4c8',rz=h*.12,jit=.2,sub=2,corte=-.5); [m.folha((0,0,h*.7),6.28*i/12,w*.5,.12,'#1f3d38',.6,.95,4,.5) for i in range(12)]; return
        m.torno(0,0,0,[(w*.3,0),(w*.24,h*.2)],9,'#c8b8a0'); m.bola(0,0,h*.55,w*.46,'#2f3348',rz=h*.42,jit=.15,sub=2); m.brilho=.9; [m.bola(math.cos(a)*w*.42*math.sqrt(1-z*z),math.sin(a)*w*.42*math.sqrt(1-z*z),h*.55+z*h*.4,w*.075,'#7ef08a',sub=0) for a,z in[(i*2.4,-.5+i*.1) for i in range(15)]]; m.brilho=0; return
    elif 'NEV_' in t:
        if n<4: m.tubo([(0,0,0),(0,0,h*.55)],[w*.14,w*.1],'#c8a060',8); [m.tubo([(math.cos(a)*w*.3,math.sin(a)*w*.3,0),(math.cos(a)*w*.12,math.sin(a)*w*.12,h*.5)],[.05,.04],'#d8b478',4) for a in[.5*i for i in range(13)]]; cogumelo(m,0,0,h*.8,w*.46,'#3f9ac8','#c8a060','#f4faff',None,.7); return m.neve(.35)
        if n in(5,6,8,10):
            for x,hh in(((0,1),) if n==10 else ((0,1),(-.3,.7),(.32,.62))): m.torno(x*w*.6,0,0,[(w*.05,0),(w*.09,hh*h*.5),(w*.18,hh*h*.85)],9,'#a83a30'); m.torno(x*w*.6,0,hh*h*.85,[(w*.2,0),(w*.15,h*.08),(0,h*.13)],9,'#f4faff')
            return
        if n in(4,7,9,11):
            for a,z,r in((0,.95,.2),(2.6,.7,.17),(.6,.62,.16),(3.6,.52,.13)): x=math.cos(a)*w*.28 if z<.9 else 0; m.tubo([(0,0,0),(x*.5,0,h*z*.5),(x,math.sin(a)*w*.1,h*z*.88)],[w*.06,w*.04,w*.03],'#4a3838',6); m.torno(x,math.sin(a)*w*.1,h*z*.86,[(w*r*.4,0,'#c88a5a'),(w*r*1.1,.02,'#c8482e'),(w*r,h*.05,'#f4faff'),(0,h*.1,'#f4faff')],9,'#c8482e')
            return
        for x,hh in((0,1),(-.3,.75),(.32,.7)): m.torno(x*w,0,0,[(w*.12,0),(w*.1,h*.25)],8,'#d8b890'); m.bola(x*w,0,h*.55*hh+h*.1,w*.24*hh,'#2f4a80',rz=h*.36*hh,jit=.2,sub=2); m.entra(x*w,-.1,h*.6*hh); cristal(m,w*.5,h*.4,'#58b8f0','#c8ecff',4,.4,.9); m.sai()
        return
    elif 'PAN_' in t:
        if n in(9,10,11,12): m.tubo([(w*.2,0,0),(w*.1,0,h*.25),(-w*.12,0,h*.5),(-.02,0,h*.8)],[w*.06,w*.045,w*.05,w*.08],'#6a4a9a',7); m.torno(0,0,h*.78,[(w*.1,0),(w*.3,h*.14),(w*.22,h*.2),(0,h*.16)],8,'#8a68c0'); return
        cogumelo(m,0,0,h,w*.44,'#7a6a88' if n<5 else '#b8a884','#a8926c','#b8a890' if n<5 else '#d8c8a0',None,.62); m.vento=.4; [m.tubo([(math.cos(a)*w*.42,math.sin(a)*w*.42,h*.8),(math.cos(a)*w*.43,math.sin(a)*w*.43,h*R(m,.3,.6))],[.03,.02],m.r.choice(['#3a5a24','#c8d050']),4) for a in[.6*i for i in range(10)]]; m.vento=0; return
    elif 'ROC_' in t:
        if n in(1,2,3): 
            for x,y,hh in(((0,0,1),) if n==1 else ((-.1,.1,1),(.26,0,.6),(-.3,-.1,.42))): cogumelo(m,x*w,y*w,h*hh,w*.42*(hh if n>1 else 1),'#2c3452','#d8c888','#58e0e0',None,.4,.05,.12)
            return
        if n in(4,5,6): 
            for x,z in((0,.8),(-.3,.45),(.32,.5)): m.tubo([(0,0,0),(x*w,0,h*z)],.05,'#2f3648',5); m.bola(x*w,0,h*z,w*.12,'#5a78a8',jit=.4); [m.tubo([(x*w+math.cos(b)*w*.2,math.sin(b+c)*w*.2*(c>0),h*z+math.sin(b)*w*.2) for b in[.785*i for i in range(9)]],.012,'#2f3648',3) for c in(0,1.5)]
            return
        if n in(7,9,11,13): 
            for x,z,c in((-.18,.95,'#3f78d8'),(.2,.8,'#3fb890'),(0,.6,'#7a58c0'))[:3 if n<10 else 2]: m.tubo([(x*w*.6,0,0),(x*w,0,h*z*.55)],.025,'#e8f0f8',4); m.bola(x*w,0,h*z*.55,.1,'#6a6a74'); m.torno(x*w,0,h*z*.55,[(.06,0),(w*.17,h*z*.14),(.0,h*z*.45)],7,c)
            return
        if n==14: cogumelo(m,-.2*w,0,h,w*.34,'#c8501e','#f0e4d0','#f0b830',None,.7); cogumelo(m,.25*w,-.1,h*.6,w*.26,'#c8501e','#f0e4d0','#f0b830',None,.7); return
        [m.bola(R(m,-.3,.3)*w,R(m,-.25,.25)*w,h*(.12+.22*i),w*R(m,.18,.3),esc('#c8883c',R(m,.9,1.1)),rz=h*.13,jit=.3) for i in range(4)]; return
    else: ch,cb,pt=p.viva('#a85a3c'),'#e8dcc4',None
    for x,y,hh in((0,.05,1),(.3,-.08,.62),(-.3,-.05,.5))[:3 if w>1.2 else 1]: cogumelo(m,x*w,y*w,h*hh,w*(.36 if w>1.2 else .46)*(.4+.6*hh),ch,cb,None,pt)
    capim(m,w,h*.25,'#4c8c3c','#7ac04a',8)
def ama(m,w,h,p,k):
    n=num(k)
    if 'CASULO' in k: 
        for x,r,z in(((-.22,.27,.0),(.28,.2,.1)) if n==1 else ((0,.42,0),)): m.bola(x*w,0,z*h+r*w,r*w,'#e8a8ac',sub=2,jit=.05); m.bola(x*w,-r*w*.55,z*h+r*w,r*w*.6,('#2f5a6a','#7ac86a','#d8b03c')[n%3],sub=2,ry=r*w*.5); m.tubo([(x*w,0,z*h+r*w*1.9),(x*w*.5+.1*w,.1,h*.95),(.25*w,.2,h*.8)],[.12,.1,.08],'#8a6438',6)
        return
    if 'FLOR_CARNE' in k: [m.placa([(math.cos(a-.35)*w*.1,math.sin(a-.35)*w*.1,0),(math.cos(a+.35)*w*.1,math.sin(a+.35)*w*.1,0),(math.cos(a+.3)*w*.3,math.sin(a+.3)*w*.3,h*.5),(math.cos(a)*w*.46,math.sin(a)*w*.46,h*R(m,.75,1)),(math.cos(a-.3)*w*.3,math.sin(a-.3)*w*.3,h*.5)],'#f09a9c',.05,'#2a1c1e') for a in[.785*i for i in range(8)]]; [galho(m,(0,0,.1),1.2*i,1.2,h*.7,.13,'#b02024',0,.4) for i in range(6)]; return
    if 'PLANTA_BOCA' in k: 
        for i in range({1:6,2:4}.get(n,3)): 
            a=6.28*i/6+.4; t=galho(m,(0,0,0),a,1.1,h*.6,.14,'#8a2438',0,.2); m.entra(t.x,t.y,t.z,rz=math.degrees(a),ry=20); m.placa([(0,0,-.1),(.5*w*.2,.0,h*.12),(0,0,h*.36),(-.5*w*.2,0,h*.12)],'#a83040',.12); m.placa([(0,-.09,0),(.3*w*.2,-.09,h*.12),(0,-.09,h*.3),(-.3*w*.2,-.09,h*.12)],'#2f3f6a',.03); [m.cil(s*w*.075*(1-abs(q-.5)),-.12,h*.05+q*h*.24,.04,.1,'#ffffff',4,r1=0) for s in(-1,1) for q in(.1,.35,.6,.85)]; m.sai()
        return raizes(m,.2,'#8a2438',6,3)
    if 'PLANTA_ESPINHO' in k:
        for i in range(5 if n<4 else 2): a=1.25*i+.3; c,s=math.cos(a),math.sin(a); P=[(0,0,0),(c*w*.15,s*w*.15,h*.4),(c*w*.3,s*w*.3,h*(.75 if i%2 else .55)),(c*w*.48,s*w*.48,h*(1 if i==0 else .4))]; m.tubo(P,[.16,.14,.1,.001],'#1f4450',6); olho(m,c*w*.17,s*w*.17-.05,h*.45,.17,'#1c1208',(c,s-.6,.2),'#f0c040')
        return raizes(m,.2,'#1f4450',6,3)
    if 'PLANTA_OLHOS' in k: m.tubo([(0,0,0),(0,0,h*.5)],[.12,.08],'#8a6438',7); raizes(m,.16,'#8a6438',7,4); m.entra(0,0,h*.72,rx=90); m.cil(0,0,-.12,w*.45,.24,'#d8b03c',14); m.cil(0,0,.12,w*.4,.03,'#3a3a3c',14); m.sai(); [olho(m,math.cos(a)*r*w,-.17,h*.72+math.sin(a)*r*w,.13,'#2a5a2a',(0,-1,0),'#8ae07a') for a,r in((0,0),(.3,.25),(1.5,.25),(2.7,.25),(3.9,.25),(5.1,.25))]; return
    if 'PLANTA_OLHO' in k: raizes(m,.26,'#4a3238',9,4); [galho(m,(0,0,.1),1.1*i,.5,w*.4,.07,'#4a3238',1) for i in range(6)]; m.tubo([(0,0,.1),(0,0,h*.6),(-w*.1,-.1,h*.9),(-w*.25,-.2,h*.88)],[.12,.09,.07,.06],'#4a3238',6); return olho(m,-w*.32,-.3,h*.86,.3)
    if 'TENTACULO' in k: return tentaculos(m,w,h,'#22485a','#7ab884',13,w*.045)
    if 'TUBO' in k: [ (m.tubo([(0,0,0),(x*w*.6,0,h*z*.5),(x*w,0,h*z)],[w*.14,w*.12,w*.17],'#e08a8c',9),m.cil(x*w,0,h*z,w*.12,.02,'#4a2030',9)) for x,z in((-.12,1),(.25,.75),(-.3,.5),(.32,.4))[:4 if n==1 else 3]]; return
    if 'PUSTULAS' in k: [m.bola(math.cos(a)*w*.27*q,math.sin(a)*w*.25*q,h*z,w*r,'#e8d878',cima='#fff4b0') for a,q,z,r in((0,0,.6,.3),(.5,1,.3,.2),(1.6,1,.35,.22),(2.8,1,.3,.2),(4,1,.32,.23),(5.2,1,.28,.22),(1,.6,.7,.16),(3.6,.6,.72,.17))]; return veias(m,w,h*.7,7)
    if 'VEIAS' in k: m.entra(0,h*.15,.05); [galho(m,(0,0,.1),1.05*i,.02,w*.45,.13,'#a81e24',2,.35) for i in range(6)]; return m.sai()
    if 'OSSOS' in k:
        if n in(7,10): [cranio(m,x*w,y*w,z*w,w*r,rz=q) for x,y,z,r,q in(((-.25,0,0,.22,-20),(.25,0,0,.22,20),(0,.05,.35,.24,0)) if n==7 else ((0,0,0,.42,-15),))]
        elif n==8: osso(m,(-.2*w,0,0),(.1*w,0,h),.12)
        else: osso(m,(-.4*w,0,.15),(.1*w,.1,h*.7),.09); osso(m,(.4*w,-.1,.1),(0,.1,h*.8),.08); osso(m,(.1*w,-.2,.1),(.3*w,.2,h),.07)
        return veias(m,w*.8,h*.4,5)
    if 'ROCHA_OLHOS' in k: pedra(m,w,h,'#8a4a48','#a86460',4,.3); veias(m,w,h*.95,6); return [olho(m,math.cos(a)*w*.36,math.sin(a)*w*.34-.08,h*z,.17,'#24202a',(math.cos(a),math.sin(a),.3)) for a,z in((4.2,.5),(5,.7),(5.7,.4),(3.7,.65),(4.7,.3))]
    rocha(m,w,h,p,k); veias(m,w,h*.9,5)
def mor_planta(m,w,h,p,k):
    n=num(k)
    if n<=16: return [galho(m,(0,0,0),6.28*i/9,R(m,.4,1.2),h*R(m,.7,1),.07,'#b8843c',1 if w>1.5 else 0,.3) for i in range(9)]
    if n<28: 
        [galho(m,(R(m,-.2,.2)*w,0,0),3.14*(i%2)+R(m,-.5,.5),R(m,.5,1.2),max(w*.5,h)*R(m,.7,1),.06,'#3a1818',2 if w>2 else 1,.7) for i in range(4 if w<3 else 6)]; m.brilho=.3; [m.bola(R(m,-.4,.4)*w,R(m,-.1,.1),R(m,.2,.8)*h,.05,'#d83a28',sub=0) for _ in range(8)]; m.brilho=0; return
    m.bola(0,0,h*.4,w*.24,'#16382f',rz=h*.4,jit=.2,sub=2); m.brilho=.8; [m.bola(s*w*.1,-w*.2,h*.5,w*.07,'#8af07a',rz=h*.16) for s in(-1,1)]; m.brilho=0; [m.folha((0,0,h*.2),6.28*i/9,w*.5,.12,'#12302a',.7,.5,3,.3) for i in range(9)]; [osso(m,(math.cos(a)*w*.15,math.sin(a)*w*.15,.08),(math.cos(a)*w*.38,math.sin(a)*w*.38,.04),.04) for a in(3.6,4.4,5.2,5.9)]
def ossos(m,w,h,p,k):
    n=num(k); pre=k[:7]
    if 'DES' in pre:
        if n in(1,): m.entra(0,.1,0,e=(1.3,1,1)); cranio(m,.1*w,0,0,h*.42,rz=60,chifre=.3); m.sai()
        elif n==11: cranio(m,0,0,0,h*.42)
        elif n==13: costelas(m,w,h,4)
        else: m.entra(0,h*.25,0); serpente_ossos(m,w,h,cab=n in(4,8,9)); m.sai()
        return [montinho(m,w*.3,h*.2,'#d8a850',2) if 0 else m.bola(R(m,-.4,.4)*w,R(m,0,.4),0,R(m,.2,.35),'#dcae58',rz=.2,jit=.3) for _ in range(5)]
    if 'MOR' in pre:
        if n==8: return m.tubo([(w*.3,0,0),(w*.35,0,h*.4),(0,0,h*.85),(-w*.4,0,h)],[.17,.12,.08,.001],OSSO,7)
        if n==13: return osso(m,(-w*.4,0,.15),(w*.4,.3,h*.8),.12)
        if n in(27,29,45): s=-1 if n==29 else 1; return [m.tubo([(s*w*.3,0,0),(s*w*.35,0,h*.5),(s*w*.2,0,h*.8)],[.2,.16,.1],OSSO,7)]+[m.tubo([(s*w*.33,0,h*(.4+.13*i)),(0,-.2,h*(.58+.13*i)),(-s*w*.45,-.1,h*(.55+.13*i))],[.07,.05,.001],OSSO,5) for i in range(4)]
        if n==40: return costelas(m,w,h,3)
        if n==60: m.entra(0,h*.2,0); costelas(m,w,h*.8,7); m.sai(); return
        if n==66: m.entra(0,1,0,rz=90); costelas(m,w,h*.35,8); m.sai(); return cranio(m,0,-1.8,0,.8,chifre=.7)
        return [osso(m,(-w*.4,0,.15),(0,.1,h*.8),.16),osso(m,(0,.1,h*.8),(w*.42,-.1,.12),.13)]
    dragao_ossos(m,w,h,n in(2,4,5),n in(1,2,3))
def fera(m,w,h,p,k):   # centopeia de areia
    n=num(k); cs=('#8a2c3c','#a8404a'); P=[]
    for i in range(13): t=i/12; P.append(Vector((-w*.42+w*.84*t,0,h*.92*math.sin(3.1416*min(1,.08+t*.95))+.05)))
    r=min(.55,h*.13)
    for i in range(12): m.tubo([P[i],P[i]*.35+P[i+1]*.65,P[i+1]],[r*1.0*(1-.45*i/12),r*1.12*(1-.45*i/12),r*.8*(1-.45*i/12)],cs[i%2],9); [m.tubo([P[i]+Vector((0,s*r*.8,0)),P[i]+Vector((.05,s*r*1.5,-.1)),P[i]+Vector((.05,s*r*1.7,-r*.9))],[.07,.05,.001],'#c89a4a',4) for s in(-1,1)]
    [m.bola(q.x+R(m,-.4,.4),R(m,-.4,.4),0,R(m,.25,.45),'#dcae58',rz=.25,jit=.3) for q in(P[0],P[0],P[-1],P[-1])]
def gelo(m,w,h,p,k):
    n=num(k); 
    if 'ARVORE_GELO' in k: az=p.frac(lambda a,s,v:s>.4)>.4; return seca(m,w,h,'#4fa0e0' if az else '#dfe8f4',9,.18,.05,.045)
    if 'ESPINHO' in k: m.brilho=.2; [m.tubo([(0,0,0),(math.cos(a)*w*.15,math.sin(a)*w*.1,h*.5),(math.cos(a)*w*.4,math.sin(a)*w*.2,h*.85),(math.cos(a)*w*.45,math.sin(a)*w*.2,h*.62)],[w*.1,w*.08,w*.05,.001],'#58b0ec',7) for a in[(6.28/(6 if n==1 else 2))*i for i in range(6 if n==1 else 2)]]; m.brilho=0; return
    if 'CRISTAL' in k and n in(12,13,14,15): cv=n; return [m.tubo([(R(m,-.15,.15)*w if n!=12 else s*w*.38,R(m,-.2,.2),0),((q*.25 if n!=12 else s*.33)*w,0,h*.5),((q*.5 if n!=12 else s*.03)*w,0,h*R(m,.75,1))],[.22,.17,.001],mix('#4f9a84','#8fdcb8',m.r.random()),6) for q,s in[(-1+.25*i,(-1)**i) for i in range(9)]]
    if n in(8,9,10): m.brilho=.12; blocos(m,w,h,'#4fa4e4','#a8e0ff',4); m.brilho=0; return [m.bola(math.cos(a)*w*.4,math.sin(a)*w*.35,0,w*.14,'#f2f8ff',rz=.2) for a in[.9*i for i in range(7)]]
    cristal(m,w,h,'#4fa4e4','#c8ecff',9 if n==4 else 5,.25,1.0 if n==4 else .6,'#f2f8ff')
def congelado(m,w,h,p,k):
    if 'POLVO' in k: m.brilho=.12; m.bola(0,.4,h*.5,w*.2,'#3f84d0',rz=h*.42,sub=2); [m.tubo([(0,.3,h*.35),(math.cos(a)*w*.3,.3+math.sin(a)*w*.25,h*.5),(math.cos(a)*w*.46,.3+math.sin(a)*w*.35,.1)],[.5,.38,.1],mix('#3f84d0','#8fd0ff',m.r.random()),7) for a in[.785*i for i in range(8)]]; m.brilho=0; return
    m.bola(0,.2,h*.36,w*.3,'#3a68a8',rz=h*.34,sub=2,jit=.2); m.bola(0,-.25,h*.62,w*.18,'#3a68a8',sub=2); [m.tubo([(s*w*.1,-.5,h*.5),(s*w*.24,-.8,h*.36),(s*w*.16,-1.0,h*.5)],[.09,.07,.001],'#e8f4ff',5) for s in(-1,1)]; [m.cil(s*w*.17,y,0,.28,h*.3,'#3a68a8',7) for s in(-1,1) for y in(-.2,.6)]; m.brilho=.12
    [m.placa([(math.cos(a)*w*.46,math.sin(a)*w*.4,0),(math.cos(a+.9)*w*.46,math.sin(a+.9)*w*.4,0),(math.cos(a+.45)*w*.3,math.sin(a+.45)*w*.3,h*R(m,.5,.95))],'#8fd4f4',.04) for a in[.9*i for i in range(7)]]; m.brilho=0
def montanha(m,w,h,p,k): n=1 if h>w else 2; m.cil(0,.3,0,w*.45,h*.62,'#7a4a40',9,r1=w*.2); m.cil(0,.3,h*.62,w*.2,h*.38,'#f4faff',9,r1=.03); [m.cil(math.cos(a)*w*.3,.3+math.sin(a)*w*.25,0,w*.2,h*R(m,.4,.65),esc('#8a5548',R(m,.9,1.1)),7,r1=.05) for a in[1.05*i for i in range(6)]]; [m.bola(math.cos(a)*w*.35*z,.3+math.sin(a)*w*.32*z,h*(.85-.65*z),w*.09,'#f4faff',rz=w*.05) for a,z in[(i*1.7,.3+.06*i) for i in range(10)]]
def caveira_obj(m,w,h,p,k):   # altar, cripta, estátua, objetos do cemitério
    R_='#3a4468'; 
    if 'ALTAR' in k: m.caixa(0,.4,0,w*.8,1.4,h*.22,'#4a5578'); m.caixa(0,.4,h*.22,w*.9,1.5,.18,'#5a688f'); cranio(m,0,.2,h*.26,w*.22,brilho=1,olho='#6af08a'); fogo(m,0,.5,h*.6,w*.16,('#3fd880','#a8ffc0'))
    elif 'CRIPTA' in k or 'ANIMATED_04' in k: m.caixa(0,.8,0,w*.7,1.8,h*.5,R_); m.caixa(0,-.12,0,w*.28,.1,h*.34,'#120f16'); [m.caixa(s*w*.3,-.1,0,w*.13,.5,h*.42,'#5a688f') for s in(-1,1)]; m.telhado(0,.8,h*.5,w*.75,2,h*.16,'#2c3452',.2,'y',R_); cranio(m,0,.1,h*.62,w*.13,brilho=1,olho='#6af08a')
    else: m.caixa(0,.1,0,w*.7,.8,h*.18,'#4a5578'); m.torno(0,.1,h*.18,[(w*.28,0),(w*.2,h*.3),(w*.3,h*.42),(w*.1,h*.5)],8,R_); cranio(m,0,0,h*.66,w*.22,brilho=1,olho='#6af08a')
    [galho(m,(s*w*.35,.2,0),1.57+s*1.2,1.1,h*.5,.05,'#2a1818',1,.6) for s in(-1,1)]
def monstro_arv(m,w,h,p,k): torta(m,w,h,'#2c2624',False); m.brilho=.9; [m.bola(R(m,-.35,.35)*w,R(m,-.2,.2),h*R(m,.35,.8),.06,'#6af08a',rz=.22,sub=0) for _ in range(9)]; m.brilho=0
def pan8(m,w,h,p,k):
    if 'CAVEIRA' in k: torta(m,w,h,'#5a2c20',False); [cranio(m,x*w,-.4,h*z,min(.4,w*.07)) for x,z in((.2,.55),(-.18,.62),(.05,.3))]; m.vento=.4; [m.tubo([(x,0,h*.6),(x+.1,0,h*.35)],.03,'#c8d050',4) for x in(-w*.2,w*.1,w*.28)]; m.vento=0; return
    if 'CURVA' in k: P=[(0,0,0),(w*.18,0,h*.18),(w*.05,0,h*.36),(-w*.12,0,h*.5),(w*.02,0,h*.68)]; m.tubo(P,[w*.12,w*.1,w*.08,w*.06,w*.05],'#6b3f26',8); raizes(m,w*.1,'#6b3f26',7,3); v,c=fol(p); copa(m,(w*.02,0,h*.82),w*.24,h*.16,v,c,6); m.tubo([(w*.1,0,h*.3),(w*.3,.1,h*.5)],[w*.05,w*.03],'#6b3f26',6); copa(m,(w*.32,.1,h*.56),w*.14,h*.1,v,c,5); return
    if 'PREDADORA' in k:
        n=num(k)
        if n==1: return tentaculos(m,w,h,'#2f6a34','#5a9a3c',11,w*.03)
        for i in range(1 if n==2 else 3): a=2.1*i+.6; x,y,z=(0,0,h*.55) if n==2 else (math.cos(a)*w*.28,math.sin(a)*w*.15,h*(.45+.2*i)); m.tubo([(0,0,0),(x*.5,y*.5,z*.6),(x,y,z)],[.09,.07,.06],'#8ab83c',6); r=w*(.26 if n==2 else .17); m.bola(x,y,z+r*.4,r,'#4f9a34',rz=r*.6,sub=2,corte=0); m.bola(x,y-.05,z+r*.05,r*.92,'#c8483c',rz=r*.35,sub=2); [m.cil(x+math.cos(b)*r*.9,y+math.sin(b)*r*.9,z+r*.1,.04,r*.4,'#fff4e0',4,r1=0) for b in[3.3+.4*q for q in range(8)]]
        return [m.folha((0,0,.05),6.28*i/6,w*.35,.25,'#3f8a34',.8,.6,3,.4) for i in range(6)]
    if 'ESTATUA' in k: 
        if num(k)==3: m.caixa(0,.2,0,w*.55,w*.4,h*.32,'#a8a08c'); m.caixa(0,.2,h*.32,w*.42,w*.24,h*.32,'#b8b09c'); [m.tubo([(x*w,.2,h*.6),(x*1.4*w,.2,h*z)],[w*.055,w*.04],'#b8b09c',7) for x,z in((-.16,.88),(-.05,1),(.06,.98),(.16,.88))]; m.tubo([(w*.2,.2,h*.4),(w*.36,.2,h*.62)],[w*.06,w*.04],'#b8b09c',7)
        else: estatua(m,w*.7,h,'#a8a490','dama'); 
        return heras(m,w*.5,h*.6,'#7a9a3c',-.2,14)
    if 'TOTEM' in k: [galho(m,(0,0,0),a,1.1,h*.75,.13,'#5a3424',1,.4) for a in(.4,1.7,2.8,4.4)]; m.tubo([(0,0,0),(0,0,h*.55)],[w*.1,w*.06],'#5a3424',7); cranio(m,0,-.1,h*.45,w*.16,chifre=.8); return raizes(m,w*.09,'#5a3424',6,3)
def pescador(m,w,h,p,k):
    n=num(k); M_='#a4623c'
    if n==6: d=4.2; paredes(m,w*.98,d,0,2.5,M_,None,0,VIGA,.4); m.telhado(0,.4+d/2,2.5,w*.98,d,1.9,'#c8a058',.4,'x',M_); porta(m,-w*.1,.36,1.0,1.7,'#7a4a28',VIGA); [janela(m,x*w,.36,1.1,.6,.7,VIGA,'#8fb4ea') for x in(-.36,.22)]; m.entra(0,.3,2.75); peixe3(m,1.3,'#3fa89a'); m.sai(); return
    if n in(1,2,3,4,5,10,12,13,14,19,26,30,32,33,34): return
    if n==7: [barril(m,x,0,0,.38,.8) for x in(-w*.42,-w*.3)]; [peixe_monte(m,x,0,.8,.3) for x in(-w*.42,-w*.3)]; caixote(m,w*.3,0,0,.7,.6,.6); saco(m,w*.42,0,0,.3); return
    if n==8: bancoc(m,3.4,.5); caixote(m,w*.36,0,0,.8,.7,.6); return
    if n==9: [m.cil(x,0,0,.07,1.9,ESC,6) for x in(-w*.48,w*.05)]; m.tubo([(-w*.48,0,1.8),(w*.05,0,1.8)],.04,ESC,5); [ (m.entra(-w*.4+i*.62,0,1.25,ry=90),peixe3(m,.7,c),m.sai()) for i,c in enumerate(('#c8b84a','#4f84c8','#5ab8a8','#4f84c8','#8a9ac8'))]; return
    if n==11: [m.caixa(s*w*.46,0,0,.16,.16,2.6,ESC) for s in(-1,1)]; m.caixa(0,0,2.4,w,.18,.2,ESC); m.vento=.2; [m.tubo([(-w*.4+w*.8*i/9,0,2.4),(-w*.4+w*.8*i/9,.02,R(m,.7,1.5))],.02,'#5a5470',4) for i in range(10)]; [m.tubo([(-w*.4,0,z),(w*.4,0,z)],.015,'#5a5470',3) for z in(1.5,1.9,2.2)]; m.vento=0; return
    if n==18: m.bola(0,0,.55,w*.36,'#5a78a8',ry=.6,rz=.55,sub=2,cima='#6f8fc0'); m.placa([(w*.3,0,.6),(w*.5,0,1.2),(w*.44,0,.6),(w*.5,0,.1)],'#5a78a8',.1); m.placa([(-.2,0,1.0),(.2,0,1.6),(.4,0,1.0)],'#5a78a8',.1); [m.bola(-w*.3,s*.35,.65,.07,'#14141c') for s in(-1,1)]; [m.torno(x,0,.55,[(.62,-.03),(.62,.03)],10,'#c8482e') if 0 else m.tubo([(x,-.62,.55),(x,0,1.14),(x,.62,.55)],.05,'#c87a3c',4) for x in(-.4,.7)]; return
    if n in(15,24): return peixe_monte(m,0,0,0,w*.3)
    if n in(16,36): caixote(m,w*.15,0,0,.8,.7,.8); saco(m,-w*.2,0,0,.36); return
    if n==17: caixote(m,w*.2,0,0,.8,.7,.6); peixe_monte(m,w*.2,0,.6,.35); return m.bola(-w*.25,0,.4,.4,'#4f9a4a',jit=.2)
    if n==21: return saco(m,0,0,0,.36)
    if n==23: [saco(m,x*w,y,0,.34,boca=('#5a8ac8' if i%2 else None)) for i,(x,y) in enumerate(((-.35,0),(-.1,.3),(.1,-.1),(.35,.05),(.2,.5)))]; return
    if n in(25,35): barril(m,-w*.22,.1,0,.42,1.0); return caixote(m,w*.22,0,0,.75,.7,.75)
    if n==27: barril(m,-.25,.1,0,.42,1.05); saco(m,.4,-.1,0,.32,boca='#5a8ac8'); return
    if n in(28,29): caixote(m,0,0,0,w*.95,.9,.45); [ (m.entra(R(m,-.4,.4)*w,R(m,-.3,.3),.5+.05*i,rz=R(m,0,360)),peixe3(m,.55,m.r.choice(['#4f84c8','#c8b84a','#5ab870'])),m.sai()) for i in range(9)]; return
    if n==31: barril(m,-w*.3,0,0,.4,.95); peixe_monte(m,-w*.3,0,.95,.3); saco(m,0,.25,0,.36); return caixote(m,w*.3,-.05,0,.75,.7,.85)
    if n>=39: m.cil(0,0,-1,.15,1.9,'#8a5a48',7,topo='#a87a64'); return
def peixe3(m,l,cor): m.bola(0,0,0,l*.36,cor,ry=l*.1,rz=l*.17,sub=1,cima=esc(cor,.85)); m.placa([(l*.28,0,0),(l*.5,0,l*.16),(l*.44,0,0),(l*.5,0,-l*.16)],cor,.03); m.bola(-l*.24,-l*.08,l*.04,l*.035,'#101018',sub=0)
def peixe_monte(m,x,y,z,r):
    for i in range(9): m.entra(x+R(m,-.6,.6)*r,y+R(m,-.6,.6)*r,z+.06+.05*(i%4),rz=R(m,0,360),ry=R(m,-50,20)); peixe3(m,r*1.5,m.r.choice(['#4f84c8','#5a98d8','#3f6cae'])); m.sai()
def patio(m,w,h,chao_,k,extra):
    m.placa([(-w/2,0,.012),(w/2,0,.012),(w/2,h,.012),(-w/2,h,.012)],chao_) ; extra()
def patio_capela(m,w,h,p,k):
    g='#e8c878' if 'AREIA' in k else ('#eef4fc' if 'NEVE' in k else '#7ac04a'); y0=-h*.16
    m.entra(0,y0,0); m.caixa(0,h*.45,-.05,w*.78,h*.7,.07,'#b89a78'); m.caixa(0,1.0,-.05,w*.45,2.2,.07,'#b89a78'); [m.caixa(R(m,-.36,.36)*w,h*R(m,.15,.75),.015,.7,.4,.015,'#a4866a') for _ in range(40)]
    for i,(x,y) in enumerate([(s*(.33-.07*(j%2)),.3+.17*(j//2)) for s in(-1,1) for j in range(6)]): m.entra(x*w,y*h,0); lapide(m,1.0,1.4,'#6a7490' if i%2 else '#55607c',i); m.sai()
    [ (m.entra(x*w,h*.86,0),lapide(m,1.0,1.3,'#7a849c',i),m.sai()) for i,x in enumerate((-.2,-.12,.12,.2))]
    [ (m.entra(s*w*.33,.6,0),grade(m,w*.24,1.3),m.sai()) for s in(-1,1)]; m.sai()
def arena_treino(m,w,h,p,k):
    m.placa([(-w/2,0,.012),(w/2,0,.012),(w/2,h,.012),(-w/2,h,.012)],'#d8b478'); m.placa([(w*.12,h*.12,.02),(w*.46,h*.12,.02),(w*.46,h*.52,.02),(w*.12,h*.52,.02)],'#c09a64')
    [ (m.entra(x*w,y*h,0,rz=rz),grade_mad(m,l),m.sai()) for x,y,l,rz in((0,.985,w,0),(-.5,.5,h,90),(.5,.5,h,90),(-.32,0,w*.36,0),(.32,0,w*.36,0))]
    [ (m.entra(-w*.42,h*y,0),suporte(m,2.6,2.0,it),m.sai()) for y,it in((.3,['espada','machado','espada']),(.5,['escudo','redondo','escudo']),(.68,['lanca','machado','lanca']),(.86,['redondo','escudo','redondo']))]
    m.entra(w*.29,h*.72,0); [m.cil(x,y,0,.06,2.4,ESC,6) for x in(-2.4,2.4) for y in(-.6,.9)]; toldo(m,5.2,1.8,2.7,'#5a6070','#e8e8ea',8,.4,.15); tapete(m,4.6,1.4,'#3f70b0'); [ (m.entra(x,.5,0),poltrona(m,1.0,1.3,c),m.sai()) for x,c in((-1.5,'#6b3f28'),(0,'#a8302c'),(1.5,'#6b3f28'))]; m.sai()
    [ (m.entra(x,h*.08,0),bancoc(m,2.2,.5),m.sai()) for x in(w*.2,w*.38)]
def grade_mad(m,l): n=max(1,int(l/1.6)); [m.cil(-l/2+l*i/n,0,0,.1,1.1,MAD,6) for i in range(n+1)]; [m.caixa(0,0,z,l,.08,.12,'#a87444') for z in(.4,.8)]
def jardim(m,w,h,p,k):
    m.caixa(0,h/2,-.05,w,h,.06,'#b89a78'); [m.caixa(s*w*.3,h*.4,-.04,w*.36,h*.72,.07,'#6fb846') for s in(-1,1)]; [capim(m,w*.0+.5,.3,'#5aa03c','#8ad05a',4) for _ in(0,)]; m.entra(0,h*.1,0); [grade(m,.01,.01) for _ in()]; m.sai()
def dragoes_jardim(m,w,h,p,k):
    s=1 if num(k)==18 else -1; m.entra(s*w*.32,.3,0,rz=-25*s); m.caixa(0,0,0,1.8,1.8,.4,'#c2cede'); dragao(m,3.8,2.8,'#aebdd4','#cbd8ea',.4); m.sai()
    for i,(x,y,e) in enumerate(((-.3,2.5,1),(-.1,4.5,1.2),(-.38,5.5,.9),(.05,1.5,.6),(.2,6,.7))): m.entra(s*x*w,y,0); (redonda if i<3 else lambda a,b,c,v,l,t,f=None:arbusto(a,b*.5,c*.4,v,l))(m,3.0*e,3.9*e,'#3f8f3a','#74c24a','#6b3f26','#f0c040' if i==0 else None); m.sai()
def mercado(m,w,h,p,k):
    n=num(k)
    if n==1: tenda(m,w*.85,h*.9,'#3f74c0','#f1ece4','quad'); [ (m.entra(x,-.6,0),suporte(m,2.2,1.8,it),m.sai()) for x,it in((-1.6,['espada','redondo','machado']),(1.4,['escudo','espada','lanca']))]; m.entra(-w*.42,-.4,0); bandeira(m,1.6,3.2,'#c83a2c'); m.sai(); bigorna_ =m.entra(w*.4,-.6,0); manequim(m,0,0); m.sai(); return
    if n==2: caixote(m,-.5,.1,0,1.2,.9,1.3); caixote(m,.9,0,0,1.3,.9,.95); saco(m,-1.5,-.1,0,.38); saco(m,.6,-.6,0,.32); return
    if n==16: caixote(m,-.4,.1,0,1.2,.9,1.3); caixote(m,.9,0,0,1.2,.9,.9); saco(m,-1.6,0,0,.36); return bigorna(m)
    if n in(19,27): m.caixa(0,0,0,w*.86,.8,.6,ESC); caixas_frutas(m,w*.86,['#c0392b','#6ab03c','#d8c050','#e0803c'] if n==19 else ['#4a3424'],.8,.6 if n==19 else .3); [m.cil(s*w*.45,.3,0,.08,h*.95,ESC,5) for s in(-1,1)]; [m.cil(s*w*.4,.4,0,.06,h*.8,ESC,5) for s in(-1,1)]; barril(m,w*.25,.1,.95,.3,.5); garrafa(m,-w*.3,.1,.95,.16,.5,'#e8dcc4'); return
    if n==21: [caixote(m,-w*.4+i*w*.2,(.4 if i in(0,4) else 0),0,1.1,.7,.55 if i not in(0,4) else 1.0) for i in range(5)]; return garrafa(m,w*.38,.4,1.0,.16,.5,'#e8dcc4')
    if n==26: return barraca(m,w*.9,h*.85,'#c83a2c','#f4ece0','comida')
    if n in(33,52,53,56):
        if n==52: tapete(m,4.2,3.2,'#8a2838'); caixote(m,0,1.6,0,1.6,.9,1.6); barril(m,1.6,.9,0,.45,1.1); bau_(m,-1.5,1.0)
        mesa(m,w*.7,.7,.75,MAD); caixote(m,-w*.36,-.5,0,.9,.6,.55,aberto='#c87a3c' if n!=33 else '#4a3424'); m.entra(w*.36,-.5,0); bau(m,1.0,.8,'#5a4030','#4a5a90',n!=33); m.sai()
        if n!=33: cranio(m,-w*.2,0,.76,.26); [m.bola(x,0,.85,.1,c) for x,c in((0,'#5ab84a'),(.35,'#d83a3a'),(.7,'#e0a83a'),(.95,'#e0803c'))]
        return
    if n in(58,59): return carroca_loja(m,w,h,None if n==59 else p.f(lambda a,s,v:.08<a<.3 and v>.3,'#8a8a4a') if 'NEVE' not in k else '#dfe8ee')
    barraca(m,w,h,'#3f74c0','#f1ece4')
def bau_(m,x,y): m.entra(x,y,0); bau(m,1.1,.9); m.sai()
def colher(m,w,h,p,k):
    if 'MIN_' in k:
        ore={'ADAMANTITA':'#58c890','CARVAO':'#22242e','COBALTO':'#3f6ce0','COBRE':'#d8783c','DIAMANTE':'#c8f4ff','FERRO':'#c8a890','JADE':'#4fc078','OURO':'#f0c03c','PEDRA':'#b8b4ac','RUBI':'#e83a50'}[k.split('_')[3]]
        pedra(m,w,h,'#77726e','#9a958e',3,.4); m.brilho=.25 if ore not in('#22242e','#b8b4ac','#c8a890') else 0
        for a,z,r in((4.1,.45,.12),(4.9,.65,.14),(5.6,.4,.12),(3.5,.5,.1),(1.5,.6,.12),(4.6,.22,.1),(.2,.55,.11)): m.entra(math.cos(a)*w*.36,math.sin(a)*w*.32,h*z,rx=60*math.sin(-a) if 0 else 0); m.torno(0,0,-r,[(r*.7,0),(r,r),(0,r*2.4)],5,ore,rot=a); m.sai()
        m.brilho=0; return
    t=k.split('ERV_')[1]
    if 'COGUMELO' in t: return cog(m,w,h,p,k)
    if 'ALGODAO' in t: flor(m,w,h,'#ffffff','#f4f4ff','#6a9a4a',4,6); return [m.bola(math.cos(a)*w*.28,math.sin(a)*w*.2,h*.9,w*.13,'#fbfdff',jit=.2) for a in(.5,2.1,3.6,5.2)]
    if 'DOURADA' in t: return trigo(m,w,h,'#f0c03c','#c8a03c')
    if 'GINSENG' in t: [m.folha((0,0,h*.15),1.05*i,w*.5,.2,'#4f9a3c',1.2,.7,3) for i in range(6)]; m.brilho=.1; [m.bola(math.cos(a)*.08,math.sin(a)*.08,h*.75,.07,'#e0342c') for a in(0,1.5,3,4.5)]; m.brilho=0; return m.torno(0,0,0,[(.1,0),(.16,.1),(.05,.22)],7,'#e0c890')
    if 'RAIZ' in t: [galho(m,(0,0,.05),1.05*i,.4,w*.6,.06,'#4a2c5a',1,.6) for i in range(6)]; m.brilho=.6; m.bola(0,0,h*.4,w*.14,'#9a58e0',jit=.3); m.brilho=0; return
    c,ce={'FLOR_ARCANA':('#a858f0','#f8e8ff'),'LIRIO':('#a8e4ff','#ffffff'),'MIOSOTIS':('#4f84f0','#ffe05a')}.get('LIRIO' if 'LIRIO' in t else 'MIOSOTIS' if 'MIOS' in t else 'FLOR_ARCANA'); flor(m,w,h,c,ce,'#4c8c4c',5 if 'MIO' in t else 3,5 if 'MIO' in t else 6,w*.2 if 'MIO' in t else w*.28,.35 if 'MIO' not in t else 0)
def trigo(m,w,h,esp='#e8b83c',cab='#b8963c',n=7):
    m.vento=.8
    for i in range(n): a=6.28*i/n; x,y=math.cos(a)*w*.28,math.sin(a)*w*.2; hh=h*R(m,.75,1); m.tubo([(x*.3,y*.3,0),(x,y,hh*.7)],.02,cab,4); m.torno(x*1.05,y*1.05,hh*.66,[(.02,0),(.07,.08),(.05,.22),(0,.34)],5,esp)
    m.vento=0
def horta(m,w,h,p,k):
    n=num(k); v='#4c9a3c'
    if n in(1,2,59): arbusto(m,w,h,'#5a9a34','#9acc4a','#3a2a6a' if n==2 else None); return
    if n==4: m.tubo([(0,0,0),(0,0,h*.95)],.03,'#6b8a3c',5); [m.folha((0,0,h*z),i*2.4,.35,.18,v,.3,.6,2) for i,z in enumerate((.2,.35,.5,.65,.8,.9))]; return [m.bola(math.cos(a)*.2,math.sin(a)*.16,h*z,.11,'#d8302a') for a,z in((3.8,.3),(5,.45),(4.4,.65),(5.8,.75),(2,.5),(.6,.35))]
    if n==5: return [m.folha((0,0,h*(.1+.1*i)),i*2.3,h*.6,.16,v,.9,.6,4) for i in range(8)]
    if n==16: arbusto(m,w,h*.6,'#4c8c34','#7ab84a'); return m.bola(0,-.12,.24,.3,'#3f8a34',rz=.24,sub=2)
    if n==18: arbusto(m,w,h,'#4c8c34','#7ab84a',None,4); return [m.bola(x,-.2,.2,.12,'#5a2a7a',rz=.2) for x in(-.2,.18)]
    if n==19: return [m.folha((0,0,h*(.2+.15*i)),i*2.4,.32,.16,v,.7,.5,2) for i in range(5)]
    if n==20: [m.bola(math.cos(a)*.15,math.sin(a)*.15,.24,.2,'#e07a24',rz=.24) for a in[.9*i for i in range(7)]]; m.tubo([(0,0,.42),(.05,0,.56)],.035,'#5a7a2c',5); return arbusto(m,w,h*.35,'#4c8c34','#7ab84a',None,3)
    redonda(m,w,h,'#3f8a34','#6cc04a',MB,'#f09a2c',14)
def gente_(m,w,h,p,k): pass
def recx(m,w,h,p,k): recorte(m,w,h,CAT[k]['image'],BB[k])
BB={}
S=lambda f,*a,**q:(lambda m,w,h,p,k:f(m,w,h,*a,**q)); X=lambda f:(lambda m,w,h,p,k:f(m,w,h,p,k))
def L(txt): return set(txt.split())
NADA=lambda *a:None
# móveis: "receita": números por pacote
MOV={
 'ACA':{100:lambda m,w,h,p,k:bau(m,w*.6,h*.45,'#6b3f28','#4f6494'),102:X(lambda m,w,h,p,k:pocoes(m)),170:X(lambda m,w,h,p,k:pocoes(m)),184:X(lambda m,w,h,p,k:pocoes(m)),105:lambda m,w,h,p,k:livro(m,0,0,0,'#5a2c6a',20,True,1.4),216:lambda m,w,h,p,k:livro(m,0,0,0,'#5a2c6a',20,True,1.4),106:NADA,124:NADA,134:NADA,
  112:lambda m,w,h,p,k:almofadas(m,('#2f5fa8','#a89a84')),175:lambda m,w,h,p,k:almofadas(m,('#2f5fa8','#a89a84')),114:lambda m,w,h,p,k:tapete(m,w,h,'#1f7a4a',True),116:lambda m,w,h,p,k:(almofadas(m,('#8a3a9a',)),garrafa(m,.35,-.15,0,.12,.5,'#a9d4ea'),garrafa(m,.5,.1,0,.14,.55,'#3c7a4c')),121:lambda m,w,h,p,k:manequim(m,0,0),210:lambda m,w,h,p,k:manequim(m,0,0),
  122:lambda m,w,h,p,k:(cranio(m,-.15,-.1,0,.3,chifre=.6),bandeja(m,.25,.15)),126:lambda m,w,h,p,k:tenda(m,w,h*.8,'#6a2a7a','#8a3a9a'),127:lambda m,w,h,p,k:(tenda(m,w*.9,h*.75,'#d8d4d8','#6a2a7a'),manequim(m,-w*.42,.2),bau_(m,w*.1,-.6),cranio(m,w*.4,-.4,0,.35,chifre=.6)),129:lambda m,w,h,p,k:(cranio(m,0,0,.5,w*.3,chifre=.9),osso(m,(0,.1,0),(0,.1,.5),.06)),133:lambda m,w,h,p,k:elmo(m,w),139:lambda m,w,h,p,k:elmo(m,w),
  136:lambda m,w,h,p,k:tenda(m,w,h*.8,'#a82c44','#8a2438','quad'),135:lambda m,w,h,p,k:(tenda(m,w,h*.85,'#a82c44','#8a2438','quad'),m.entra(0,.4,0),pele(m,2.6,2.2,'#4a3a34'),m.sai()),137:lambda m,w,h,p,k:(arma(m,.3,0,.1,h*.8,'machado'),saco(m,-.1,-.1,0,.3,'#a8442c')),138:lambda m,w,h,p,k:pele(m,w,h*.9,'#4a3c38'),143:lambda m,w,h,p,k:saco(m,0,0,0,w*.4),
  145:lambda m,w,h,p,k:(tenda(m,w*.85,h*.8,'#7a8a34','#2a3f7a'),caixote(m,-w*.4,-.2,0,.8,.7,.6,aberto='#3f7ae0'),saco(m,w*.4,.2,0,.4),saco(m,.2,-.6,0,.32,boca=OURO)),146:lambda m,w,h,p,k:tenda(m,w*.9,h*.85,'#7a8a34','#2a3f7a'),149:lambda m,w,h,p,k:(saco(m,.2,.1,0,.36),saco(m,-.25,-.1,0,.26,boca='#7a3a9a')),150:lambda m,w,h,p,k:(caixote(m,0,0,0,w*.85,w*.6,h*.4),m.entra(0,0,h*.35),cristal(m,w,h*.6,'#2f7ae0','#8fd0ff',6,.4),m.sai()),
  153:lambda m,w,h,p,k:(saco(m,0,0,0,w*.42,boca='#6a2a8a'),m.entra(0,0,h*.5),cristal(m,w*.7,h*.45,'#6a2a8a','#a85ad0',4,.3),m.sai()),191:lambda m,w,h,p,k:(saco(m,0,0,0,w*.42,boca='#6a2a8a'),m.entra(0,0,h*.5),cristal(m,w*.7,h*.45,'#6a2a8a','#a85ad0',4,.3),m.sai()),157:lambda m,w,h,p,k:(caixote(m,0,0,0,w*.85,w*.7,h*.5),[m.bola(R(m,-.3,.3),R(m,-.2,.2),h*.55,.16,'#2a7a4a',jit=.3) for _ in range(6)]),
  148:lambda m,w,h,p,k:saco(m,0,0,0,w*.4,boca=OURO),221:lambda m,w,h,p,k:saco(m,0,0,0,w*.4,boca=OURO),154:lambda m,w,h,p,k:m.cil(0,0,0,.13,h*.9,'#6b3a28',7,topo='#d8a05c'),166:lambda m,w,h,p,k:deitar(m,h,90),160:lambda m,w,h,p,k:deitar(m,w),162:lambda m,w,h,p,k:deitar(m,w),164:lambda m,w,h,p,k:deitar(m,w),208:lambda m,w,h,p,k:(m.caixa(0,.4,0,w*.9,.9,.08,'#5a4a3c'),m.caixa(w*.3,.4,.08,w*.28,.8,.1,'#d8a884')),
  258:X(rocha),259:X(rocha),267:X(rocha),113:lambda m,w,h,p,k:(garrafa(m,-.15,0,0,.13,.8,'#5a1c1c'),deitar(m,.4)),125:lambda m,w,h,p,k:arma(m,0,0,0,h,'escudo')},
 'ARE':{1:lambda m,w,h,p,k:bandeira(m,1.8,h*.9,'#c03434','#8a2424'),2:lambda m,w,h,p,k:(toldo(m,w,1.8,h*.85,'#5a6070','#e8e8ea',9,.4,.2),[m.cil(s*w*.47,y,0,.06,h*.8,ESC,6) for s in(-1,1) for y in(-.5,.9)],tapete(m,w*.9,1.4,'#3f70b0'),[ (m.entra(x,.5,0),poltrona(m,1.1,1.4,c),m.sai()) for x,c in((-1.6,'#6b3f28'),(0,'#a8302c'),(1.6,'#6b3f28'))]),3:lambda m,w,h,p,k:(toldo(m,w,1.8,h*.85,'#5a6070','#e8e8ea',9,.4,.2),[m.cil(s*w*.47,y,0,.06,h*.8,ESC,6) for s in(-1,1) for y in(-.5,.9)]),
  5:lambda m,w,h,p,k:poltrona(m,w,h,'#7a4a34'),20:lambda m,w,h,p,k:poltrona(m,w,h,'#7a4a34'),9:lambda m,w,h,p,k:alvo(m,h,True),13:lambda m,w,h,p,k:tapete(m,w,h,'#3f74b8'),14:lambda m,w,h,p,k:[caixote(m,x,y,0,1.0,.8,.6,aberto='#7f98d2') for x,y in((-.6,1.2),(.4,.8),(0,-.1))],15:lambda m,w,h,p,k:[caixote(m,x,y,0,1.0,.8,.6,aberto='#3a2420') for x,y in((-.6,1.2),(.4,.8),(0,-.1))],17:lambda m,w,h,p,k:(caixote(m,-.3,.4,0,1.1,.9,1.0),caixote(m,-.3,.4,1.0,.8,.7,.6),caixote(m,.8,.3,0,1,.9,1.3),saco(m,-1.4,.1,0,.4),saco(m,1.6,-.1,0,.35)),
  18:lambda m,w,h,p,k:bandeira(m,1.2,h,'#c03a24'),19:lambda m,w,h,p,k:bandeira(m,1.2,h,'#c03a24'),23:lambda m,w,h,p,k:(m.cil(0,0,0,.09,h*.55,MAD,6),arma(m,.2,-.1,.4,2,'espada'),arma(m,-.2,-.1,1.4,2,'machado')),24:lambda m,w,h,p,k:suporte(m,w,h,['machado','espada','machado']),25:lambda m,w,h,p,k:suporte(m,w,h,['espada','lanca','espada']),28:lambda m,w,h,p,k:manequim(m,0,0),33:lambda m,w,h,p,k:manequim(m,0,0),35:lambda m,w,h,p,k:manequim(m,0,0),36:lambda m,w,h,p,k:manequim(m,0,0),29:lambda m,w,h,p,k:deitar(m,h*.9,90),30:lambda m,w,h,p,k:suporte(m,w,h,['escudo','redondo','redondo']),31:lambda m,w,h,p,k:suporte(m,w,h,['redondo','escudo','escudo']),39:NADA,43:lambda m,w,h,p,k:bancoc(m,w,h),44:lambda m,w,h,p,k:caixote(m,0,0,0,w*.9,.9,.6,aberto='#3a2420'),45:lambda m,w,h,p,k:caixote(m,0,0,0,w*.9,.9,.6,aberto='#3a2420'),47:lambda m,w,h,p,k:arma(m,0,0,0,h,'lanca'),52:lambda m,w,h,p,k:arma(m,0,0,0,h,'foice'),56:lambda m,w,h,p,k:saco(m,0,0,0,w*.4)},
 'BIB':{1:S(relogio),7:S(relogio),24:lambda m,w,h,p,k:estante(m,w,h*.85),25:lambda m,w,h,p,k:estante(m,w,h*.85),57:lambda m,w,h,p,k:estante(m,w,h*.8,'#6e3f26'),66:lambda m,w,h,p,k:estante(m,w,h*.7),67:lambda m,w,h,p,k:estante(m,w,h*.7,cheia=''),68:lambda m,w,h,p,k:estante(m,w,h*.7),47:lambda m,w,h,p,k:mesalivros(m,w),61:lambda m,w,h,p,k:mesalivros(m,w),77:lambda m,w,h,p,k:mesalivros(m,w),96:lambda m,w,h,p,k:mesalivros(m,w,False),59:lambda m,w,h,p,k:tapete(m,w,h,'#a83a4c'),65:lambda m,w,h,p,k:escadinha(m,w,h),83:lambda m,w,h,p,k:cadeira(m,0,0,0,'#6e3f26','#b08040',.7),94:lambda m,w,h,p,k:cadeira(m,0,0,180,'#6e3f26','#b08040',.7),97:lambda m,w,h,p,k:vasoflor(m,w,h,'#c8c0b8','#d85a5a'),99:lambda m,w,h,p,k:vasoflor(m,w,h,'#c8c0b8','#d85a5a'),102:lambda m,w,h,p,k:escada(m,w,h,lado=True),173:0,174:0,179:0,233:0,234:0,235:0,201:0,206:lambda m,w,h,p,k:livro(m,0,0,0,'#2f7a4a')},
 'CAC':{**{i:lambda m,w,h,p,k:velas(m,3) for i in range(1,8)},102:lambda m,w,h,p,k:pele(m,w,h,'#8a4428'),107:lambda m,w,h,p,k:banco(m,0,0,w*.85,.45),112:lambda m,w,h,p,k:saco(m,0,0,0,w*.4),117:lambda m,w,h,p,k:cama(m,w*.6,h,'#4a4a54',pele=True),118:lambda m,w,h,p,k:cama(m,w*.6,h,'#4a4a54',pele=True),120:lambda m,w,h,p,k:(m.vento.__class__,m.perfil([(-w*.45,1.0+h*.7),(w*.45,1.0+h*.7),(w*.3,1.5),(0,1.0),(-w*.3,1.5)],0,.08,'#b8a27c')),122:lambda m,w,h,p,k:suporte(m,w,h,['foice','espada']),126:lambda m,w,h,p,k:m.torno(0,0,1.2,[(.05,0),(.2,.25),(.16,.6),(.03,1.0)],8,'#a8402c'),129:lambda m,w,h,p,k:vaso(m,0,0,0,w*.38,h*.85,'#5a4a40',True),135:lambda m,w,h,p,k:trofeu(m,w,h),136:lambda m,w,h,p,k:(saco(m,.3,.1,0,.5),saco(m,-.45,-.1,0,.36)),139:lambda m,w,h,p,k:bau(m,w*.95,h*.8,'#a87444')},
 'CAP':{5:lambda m,w,h,p,k:velas(m,2),11:lambda m,w,h,p,k:(estatua(m,w*.8,h*.95,'#a8c4ec'),m.entra(0,-.7,0),velas(m,3),m.sai()),46:lambda m,w,h,p,k:estatua(m,w,h*.95,'#a8c4ec'),13:lambda m,w,h,p,k:(estatua(m,w,h*.95,'#a8c4ec','dragao'),m.entra(0,-.9,0),velas(m,3),m.sai()),47:lambda m,w,h,p,k:estatua(m,w,h*.95,'#a8c4ec','dragao'),48:lambda m,w,h,p,k:bancoc(m,w,1.0,'#a04a48',True),50:lambda m,w,h,p,k:bancoc(m,w,1.0,'#a04a48',True),58:lambda m,w,h,p,k:vasoflor(m,w,h,'#4a5478','#8fb0ff'),60:lambda m,w,h,p,k:vasoflor(m,w,h,'#4a5478','#8fb0ff'),61:lambda m,w,h,p,k:vasoflor(m,w,h,'#4a5478','#8fb0ff'),63:0,67:lambda m,w,h,p,k:(altarm(m,w),m.entra(0,0,.95),livro(m,0,0,0,'#2f4f9a',0,True,1.5),m.sai()),73:lambda m,w,h,p,k:altarm(m,w),69:lambda m,w,h,p,k:vitral(m,w,h,'#4f8ad8','#c89a5c'),71:lambda m,w,h,p,k:vitral(m,w,h,'#4f8ad8','#a8643c')},
 'GLD':{33:lambda m,w,h,p,k:cranio(m,0,0,1.0,w*.34,chifre=.8),46:lambda m,w,h,p,k:cranio(m,0,0,1.0,w*.36,chifre=.3),48:lambda m,w,h,p,k:cranio(m,0,0,1.0,w*.42),41:lambda m,w,h,p,k:circulo(m,w,h,'#2a2438'),42:lambda m,w,h,p,k:tinteiro(m),44:0,45:lambda m,w,h,p,k:escada(m,w,h,lado=True),52:lambda m,w,h,p,k:escada(m,w,h,lado=True),51:lambda m,w,h,p,k:cadeira(m,0,0,180,'#6e3f26','#b08040',.7),53:lambda m,w,h,p,k:(estante(m,w*.9,h*.6),cranio(m,.5,.2,h*.63,.24,chifre=.4),m.entra(-.6,.2,h*.62),vasoflor(m,.8,1.0,'#2a2438','#8fb0ff'),m.sai()),56:lambda m,w,h,p,k:estante(m,w*.9,h*.8,'#6e3f36'),61:lambda m,w,h,p,k:mural(m,w,h,p),62:lambda m,w,h,p,k:mural(m,w,h,p),63:lambda m,w,h,p,k:(estante(m,w*.85,h*.8,'#5a3530','armas'),arma(m,w*.4,-.15,0,1.2,'redondo')),68:lambda m,w,h,p,k:escrivaninha(m,w),69:lambda m,w,h,p,k:escrivaninha(m,w),70:lambda m,w,h,p,k:tapete(m,w,h,'#b89a58'),77:lambda m,w,h,p,k:arma(m,0,0,0,h,'foice'),81:lambda m,w,h,p,k:suporte(m,w,h,['foice','espada','machado','foice']),82:lambda m,w,h,p,k:(m.entra(0,.1,.9),bandeira(m,w,h,'#4a4a9a',OURO,True),m.sai()),85:lambda m,w,h,p,k:sofa_l(m,w,h,'#4a4a8a'),86:lambda m,w,h,p,k:vasoflor(m,w,h,'#2a2438','#8fb0ff'),87:lambda m,w,h,p,k:cadeira(m,0,0,0,'#a87444',None,.65,1.2),96:lambda m,w,h,p,k:cadeira(m,0,0,180,'#a87444',None,.65,1.2),99:lambda m,w,h,p,k:bau(m,w*.95,h*.85,'#6b3f36',OURO),104:lambda m,w,h,p,k:elmo(m,w,False),105:lambda m,w,h,p,k:arma(m,0,0,0,1,'redondo')},
 'MAG':{**{i:lambda m,w,h,p,k:estante(m,w*.9,h*.85,'#a4683c') for i in(97,98,99,100,102)},103:lambda m,w,h,p,k:banco(m,0,0,w*.85,.45,'#a87450'),**{i:lambda m,w,h,p,k:mesabancos(m,w,4 if num(k)!=105 else 4,num(k)!=105) for i in(104,105,108,109)},**{i:lambda m,w,h,p,k:circulo(m,w,h,'#8a2a8a',num(k)==116,num(k) in(115,117)) for i in(113,114,115,116,117)},118:lambda m,w,h,p,k:fileira(m,-w*.45,w*.45,0,0,.42),122:lambda m,w,h,p,k:fileira(m,-w*.45,w*.45,0,0,.42),123:lambda m,w,h,p,k:fileira(m,-w*.45,w*.45,0,0,.42),125:lambda m,w,h,p,k:fileira(m,-w*.45,w*.45,0,0,.42),121:lambda m,w,h,p,k:cranio(m,0,0,0,w*.4,brilho=.8,olho='#a85af0',chifre=.4),127:lambda m,w,h,p,k:pedestal(m,'ampulheta'),129:lambda m,w,h,p,k:pedestal(m,'gema'),130:lambda m,w,h,p,k:pedestal(m,'caveira'),131:lambda m,w,h,p,k:pedestal(m,'livro'),128:lambda m,w,h,p,k:orbe(m,w,h),133:0,134:lambda m,w,h,p,k:livro(m,0,0,0,'#a8302c',0,False,1.5),135:lambda m,w,h,p,k:livro(m,0,0,0,'#1f7a5a',0,False,1.3),137:lambda m,w,h,p,k:elmo(m,w*.6,False),139:lambda m,w,h,p,k:ampulheta(m,h),140:lambda m,w,h,p,k:cranio(m,0,0,0,w*.42,brilho=.8,olho='#6af04a',chifre=.4),141:lambda m,w,h,p,k:gema(m,w),142:lambda m,w,h,p,k:tapete(m,w,h,'#b05a3c'),**{i:NADA for i in(183,189,194,200,205,243)}},
 'NOB':{1:X(lambda m,w,h,p,k:mansao(m,w,h)),21:S(vasofloreira),30:0,85:lambda m,w,h,p,k:trono(m,w,h,-90),91:lambda m,w,h,p,k:trono(m,w,h,0),88:lambda m,w,h,p,k:estante(m,w*.95,h*.85,'#5a3a2c',''),104:lambda m,w,h,p,k:estante(m,w*.95,h*.85,'#5a3a2c',''),89:lambda m,w,h,p,k:estante(m,w*.95,h*.85,'#5a3a2c'),106:lambda m,w,h,p,k:cama(m,w*.95,h,'#b8343a','#5a3424',True),111:lambda m,w,h,p,k:tapete(m,w,h,'#5a5f90'),113:lambda m,w,h,p,k:escrivaninha(m,w,'#5a3a2c'),119:lambda m,w,h,p,k:escrivaninha(m,w,'#5a3a2c',False),120:lambda m,w,h,p,k:fileira(m,-w*.45,w*.45,0,0,.42),126:lambda m,w,h,p,k:vasoflor(m,w,h,'#4a5a8a','#9ab4ff'),127:lambda m,w,h,p,k:vasoflor(m,w,h,'#4a5a8a','#9ab4ff'),**{i:lambda m,w,h,p,k:quadro(m,w,h,p) for i in range(130,136)},147:lambda m,w,h,p,k:banquete(m,w),151:lambda m,w,h,p,k:caixote(m,0,0,0,w*.9,.8,.9),158:lambda m,w,h,p,k:(m.entra(0,.1,1.6,rx=90),m.cil(0,0,0,w*.48,.06,OURO,14),m.cil(0,0,.06,w*.38,.02,'#dff0ff',14),m.placa([(0,-.4,.1),(.1,0,.1),(0,.4,.1),(-.1,0,.1)],'#2f6cd0',.03),m.placa([(-.4,0,.1),(0,-.1,.1),(.4,0,.1),(0,.1,.1)],'#2f6cd0',.03),m.sai()),160:lambda m,w,h,p,k:poltrona(m,w*.95,h,'#a83240'),164:lambda m,w,h,p,k:livro(m,0,0,0,'#a8302c',0,False,1.5),165:0,166:lambda m,w,h,p,k:tinteiro(m),187:lambda m,w,h,p,k:prato(m,w,'#b0602c'),189:lambda m,w,h,p,k:prato(m,w,'#d8803c'),244:S(bica),251:S(fonte),**{i:S(bancomarmore) for i in(40,55,56)},33:S(bancomarmore,True)},
 'PRI':{10:lambda m,w,h,p,k:[ (m.entra(0,0,z),m.caixa(0,.9,0,w*.45,1.9,.1,MAD),m.caixa(0,.9,.1,w*.42,1.8,.14,'#b08878'),m.bola(0,1.6,.3,.3,'#f0e0d0',rz=.1),m.sai()) for z in(.3,1.1,1.9)]+[m.caixa(x*w*.23,y,0,.1,.1,2.6,MAD) for x in(-1,1) for y in(0,1.8)],11:lambda m,w,h,p,k:tapete(m,w,h,'#a83434'),12:lambda m,w,h,p,k:estante(m,w,h*.85),16:lambda m,w,h,p,k:escrivaninha(m,w),20:lambda m,w,h,p,k:m.torno(0,0,0,[(.26,0),(.32,.45),(.3,.46)],10,'#4a3c44'),21:lambda m,w,h,p,k:mesa(m,w,.9,.8),22:lambda m,w,h,p,k:mesa(m,w,1.0,.85),31:lambda m,w,h,p,k:mesabancos(m,w,1,False),36:lambda m,w,h,p,k:tapete(m,w,h,'#c0a070'),41:S(prisao),42:S(prisao)},
 'TAV':{**{i:lambda m,w,h,p,k:mesabancos(m,w,6,False) for i in(62,63)},131:lambda m,w,h,p,k:mesabancos(m,w,3,False),2:X(lambda m,w,h,p,k:taverna(m,w,h,mesas=False)),64:lambda m,w,h,p,k:estante(m,w,h*.85,'#a4683c','garrafas',2),65:lambda m,w,h,p,k:estante(m,w,h*.85,'#a4683c','',3),66:lambda m,w,h,p,k:escada(m,w*.8,h*.6),71:lambda m,w,h,p,k:banco(m,0,0,w*.85,.45),82:lambda m,w,h,p,k:banco(m,0,0,w*.85,.5),**{i:lambda m,w,h,p,k:barrildeitado(m,w,h) for i in(72,75,105)},73:lambda m,w,h,p,k:mesa(m,w,w,.75,MAD,True,'#efe4c4'),78:lambda m,w,h,p,k:mesa(m,w,w,.75,MAD,True),74:lambda m,w,h,p,k:arma(m,0,0,0,h,'foice'),76:lambda m,w,h,p,k:sofa_l(m,w,h,'#a8483c'),77:lambda m,w,h,p,k:sofa_l(m,w,h,'#a8483c'),88:lambda m,w,h,p,k:mesa(m,w,.9,.75,'#6b4030'),97:lambda m,w,h,p,k:saco(m,0,0,0,w*.4),127:lambda m,w,h,p,k:saco(m,0,0,0,w*.4),100:lambda m,w,h,p,k:tapete(m,w,h,'#565a94'),102:lambda m,w,h,p,k:vasoflor(m,w,h,'#c8b8a8','#fff',True),141:lambda m,w,h,p,k:vasoflor(m,w,h,'#c8b8a8','#fff',True),113:0,117:0,167:0,121:lambda m,w,h,p,k:(vaso(m,.15,0,0,.26,.8,'#5a4a40',True),garrafa(m,-.3,0,0,.12,.6,'#3c8a4c')),123:lambda m,w,h,p,k:arma(m,0,0,0,h,'machado'),135:lambda m,w,h,p,k:cama(m,w*.95,h,'#c0583c',casal=True),137:lambda m,w,h,p,k:cama(m,w*.95,h,'#c0583c'),140:lambda m,w,h,p,k:arma(m,0,0,0,h,'cajado'),145:lambda m,w,h,p,k:(garrafa(m,0,.2,0,.24,.8,'#2f7ae0'),m.entra(0,-.2,0),cristal(m,w,.6,'#4a90a8','#e0a070',5,.2),m.sai()),147:lambda m,w,h,p,k:(arma(m,-.3,0,0,h*.8,'espada'),arma(m,.35,-.1,0,h*.6,'espada')),148:lambda m,w,h,p,k:[ (m.entra(x,0,0),bau(m,1.05,.9,'#a87444'),m.sai()) for x in(-.6,.6)],151:lambda m,w,h,p,k:bau(m,w,h*.85,'#a87444'),154:lambda m,w,h,p,k:(m.caixa(0,.25,0,w*.9,.5,h*.75,'#a4683c'),[m.caixa(0,-.02,.1+i*.28,w*.75,.04,.22,'#8a5230') for i in range(2)]),156:lambda m,w,h,p,k:saco(m,0,0,0,w*.4,boca=OURO),157:lambda m,w,h,p,k:[m.tubo([(-w*.4,-.3+.2*i,.04),(w*.4,-.3+.2*i,.04)],.03,'#8fa9d6',5) for i in range(4)],158:lambda m,w,h,p,k:(m.bola(.05,0,.3,w*.4,'#4a8a44',rz=.3,sub=2),m.bola(-.4,-.05,.2,.16,'#8a5030')),160:lambda m,w,h,p,k:livro(m,0,0,0,'#2f5fc0'),164:lambda m,w,h,p,k:m.torno(0,0,0,[(.14,0),(.05,.06),(.04,.25),(.15,.4),(.16,.65)],10,OURO),
    **{}},
 'VID':{17:X(lambda m,w,h,p,k:vidraria(m,w,h)),40:lambda m,w,h,p,k:estante(m,w*.9,h*.8,'#a4683c','vidros'),41:lambda m,w,h,p,k:estante(m,w*.9,h*.8,'#a4683c','vidros'),45:lambda m,w,h,p,k:estante(m,w*.9,h*.8,'#a4683c','vidros',2),53:lambda m,w,h,p,k:(vitral(m,1.4,2.0,'#e07a2c','#f0d060',-1.0),vitral(m,1.9,2.6,'#7ab03c','#d83a3c',.6)),54:lambda m,w,h,p,k:vitral(m,w*.8,h*.8,'#7ab03c','#d83a3c'),55:lambda m,w,h,p,k:caixavidros(m,w),59:lambda m,w,h,p,k:(caixavidros(m,w*.6),caixote(m,-w*.38,0,0,.7,.6,.8),caixote(m,w*.38,0,0,.6,.6,.7)),56:lambda m,w,h,p,k:vitral(m,w,h*.8,'#3f74e0','#4a2a90'),61:lambda m,w,h,p,k:vitral(m,w,h,'#e06a2c','#f0d060'),62:lambda m,w,h,p,k:tapete(m,w,h,'#4a4688'),64:lambda m,w,h,p,k:carrinho(m,w,h),65:lambda m,w,h,p,k:(caixote(m,0,0,0,w*.95,.9,.7),m.bola(0,0,.75,w*.4,'#2a2c3c',ry=.4,rz=.35,jit=.7,sub=2)),**{i:lambda m,w,h,p,k:caixote(m,0,0,0,w*.9,.8,.9) for i in(66,67,68,69)},72:lambda m,w,h,p,k:escada(m,w,h*.6,n=4),74:lambda m,w,h,p,k:(mesa(m,w,1.0,.7),[vaso(m,x,y,.7,.22,.55,c) for x,y,c in((-.35,.1,'#7f98b8'),(.2,.25,'#b8862c'),(.35,-.2,'#3f7a3c'))]),78:lambda m,w,h,p,k:(m.entra(-.9,0,0),mesa(m,1.2,.9,.7),[vaso(m,x,0,.7,.18,.45,c) for x,c in((-.3,'#7f98b8'),(.05,'#b8862c'),(.35,'#3f7a3c'))],m.sai(),m.entra(.7,0,0),mesa(m,1.7,.9,.8,'#6b4030',False,'#7fa4c0'),m.sai()),87:lambda m,w,h,p,k:vaso(m,0,0,0,w*.36,h*.95,'#4a5474',True),89:lambda m,w,h,p,k:vaso(m,0,0,0,w*.36,h*.95,'#c8902c',True),93:lambda m,w,h,p,k:vaso(m,0,0,0,w*.42,h*.95,'#4a5474'),95:lambda m,w,h,p,k:vaso(m,0,0,0,w*.42,h*.95,'#3f7a3c'),97:lambda m,w,h,p,k:vaso(m,0,0,0,w*.4,h*.95,'#7fa4c0',boca=.8),100:lambda m,w,h,p,k:vaso(m,0,0,0,w*.36,h*.95,'#3f7a3c',True),101:lambda m,w,h,p,k:vaso(m,0,0,0,w*.36,h*.95,'#7f98c0',True),104:lambda m,w,h,p,k:vaso(m,0,0,0,w*.4,h*.95,'#a8702c',boca=.8),105:lambda m,w,h,p,k:vaso(m,0,0,0,w*.4,h*.95,'#3f7a3c'),107:lambda m,w,h,p,k:vaso(m,0,0,0,w*.4,h*.95,'#6a88a8')},
 'SMT':{1:lambda m,w,h,p,k:bigorna(m) if 'ANVIL' in k else curtume(m,w,h),2:lambda m,w,h,p,k:caixotes3(m),15:lambda m,w,h,p,k:caixotes3(m),3:lambda m,w,h,p,k:caixote(m,0,0,0,w*.9,.8,.6,aberto='#3a2420'),4:lambda m,w,h,p,k:suporte(m,w,h,['espada','espada','machado']),6:lambda m,w,h,p,k:(caixote(m,0,0,0,w*.9,.8,.6),[m.bola(R(m,-.3,.3),R(m,-.2,.2),.7,.18,'#7a86a0',jit=.2) for _ in range(6)]),7:lambda m,w,h,p,k:(tina(m,w),arma(m,-.15,0,.2,.9,'espada'),arma(m,.2,.1,.2,.8,'espada')),37:lambda m,w,h,p,k:tina(m,w),8:lambda m,w,h,p,k:lareira(m,w,h),12:lambda m,w,h,p,k:suporte(m,w,h*1.2,['espada','lanca']),13:lambda m,w,h,p,k:(m.caixa(0,0,0,.5,.5,.3,'#5a6278'),m.cil(0,0,.3,.17,h*.75,MAD,8)),21:lambda m,w,h,p,k:bigorna(m),25:lambda m,w,h,p,k:(m.bola(0,0,.7,w*.35,'#5a3428',ry=.35,rz=.3,sub=2),[m.caixa(x,0,0,.1,.1,h*.8,ESC) for x in(-.3,.35)]),41:lambda m,w,h,p,k:(m.caixa(0,.1,0,w*.8,.12,h*.95,MAD),[m.tubo([(-w*.4,-.02,.4+i*.35),(w*.4,-.02,.4+i*.35)],.03,'#8fa9d6',5) for i in range(3)]),45:lambda m,w,h,p,k:chao(m,w,h,'#8a7a50'),47:lambda m,w,h,p,k:(bancoc(m,w,h*.8,'#6b4030'),m.caixa(-w*.1,0,.45,.5,.4,.12,'#c0803c')),50:lambda m,w,h,p,k:carvao(m,w)},
 'FERRARIA':{1:lambda m,w,h,p,k:curtume(m,w,h),4:lambda m,w,h,p,k:suporte(m,w,h,['espada','espada','machado']),16:lambda m,w,h,p,k:caixote(m,0,0,0,w*.9,.8,.9),33:lambda m,w,h,p,k:caixote(m,0,0,0,w*.9,.8,.9),18:lambda m,w,h,p,k:suporte(m,w,h,[]),50:lambda m,w,h,p,k:carvao(m,w),54:lambda m,w,h,p,k:[m.torno(R(m,-.42,.42)*w,R(m,-.3,.3),0,[(.14,0),(.12,R(m,.4,.9)),(0,1.1)],4,esc('#a4603c',R(m,.85,1.1))) for _ in range(16)]},
 'BARN':{1:lambda m,w,h,p,k:estante(m,w,h*.8,'#4a3428','comida',2),2:lambda m,w,h,p,k:estante(m,w,h*.8,'#4a3428','comida',2),31:lambda m,w,h,p,k:estante(m,w,h*.8,'#4a3428','',2),3:lambda m,w,h,p,k:frut(m,5),10:lambda m,w,h,p,k:frut(m,5),4:lambda m,w,h,p,k:cx1(m,w,'#e0702c'),5:lambda m,w,h,p,k:cx1(m,w,'#d8302a'),6:lambda m,w,h,p,k:cx1(m,w,'#e07a24'),8:lambda m,w,h,p,k:cx1(m,w,'#e0d48a'),9:lambda m,w,h,p,k:cx1(m,w,'#5a2a7a'),26:lambda m,w,h,p,k:cx1(m,w,None),17:lambda m,w,h,p,k:(mesa(m,w,.6,.5),m.bola(-.2,0,.6,.14,'#6ab03c'),livro(m,.25,0,.5,'#2f4f9a')),22:lambda m,w,h,p,k:saco(m,0,0,0,w*.45),24:lambda m,w,h,p,k:saco(m,0,0,0,w*.45)},
 'HOME':{1:lambda m,w,h,p,k:cama(m,w,h*1.4,'#4a4a9a'),6:lambda m,w,h,p,k:escada(m,w*.85,h*.8),12:lambda m,w,h,p,k:estante(m,w,h*.85,n=2),13:lambda m,w,h,p,k:estante(m,w,h*.85,cheia='comida',n=2),14:lambda m,w,h,p,k:estante(m,w,h*.85,cheia='',n=2),17:lambda m,w,h,p,k:(mesa(m,w,w,.7,MAD,True),[m.bola(math.cos(a)*.3,math.sin(a)*.3,.76,.1,c) for a,c in((0,'#f0e4d0'),(2,'#2a2438'),(4,'#5a8ac8'))],cadeira(m,0,.75,0),cadeira(m,0,-.75,180)),21:lambda m,w,h,p,k:mesa(m,w,w*.8,.7,MAD,True),23:lambda m,w,h,p,k:[m.folha((0,0,.1),i,.35,.12,'#b8c84a',.6,.8,3) for i in range(6)],36:lambda m,w,h,p,k:tapete(m,w,h,'#4a4678',True)},
}
def almofadas(m,cs): [ (m.entra(-.2+.4*i,.1-.3*i,.02,rz=30*i+15),m.bola(0,0,.12,.36,c,rz=.13,sub=2),[m.bola(sx*.32,sy*.32,.12,.05,esc(c,.7)) for sx in(-1,1) for sy in(-1,1)],m.sai()) for i,c in enumerate(cs)]
def bandeja(m,x,y): m.entra(x,y,.45,rx=80); m.cil(0,0,0,.36,.08,ESC,10); m.cil(0,0,.08,.26,.03,'#5a7a98',10); m.sai()
def elmo(m,w,chifre=True): r=w*.34; m.bola(0,0,r*.9,r,'#6f8fd0',sub=2,corte=-.7,cima='#9db8ec'); m.caixa(0,-r*.95,r*.3,r*.2,r*.15,r*1.2,'#8fa9d6'); [m.tubo([(s*r*.8,0,r),(s*r*1.35,0,r*1.2),(s*r*1.3,0,r*2.1)],[r*.24,r*.2,.001],'#d8ccb0',6) for s in(-1,1)] if chifre else None
def deitar(m,l,rz=0): m.entra(0,l/2 if rz else 0,.16,rz=rz); m.entra(0,0,0,ry=90); m.cil(0,0,-l/2,.15,l,'#6b3a28',7,topo='#d8a05c'); m.sai(); m.sai()
def mesalivros(m,w,cad=True): mesa(m,w*.95,1.1,.75,'#7a4a30'); livro(m,-w*.22,-.1,.76,'#2f5fa8',0,True); livro(m,w*.2,.05,.76,'#ece2c4',20,True); livro(m,0,.15,.76,'#2f7a4a'); [cadeira(m,x*w,y,180 if y<0 else 0,'#6e3f26','#b08040') for x in(-.22,.22) for y in(-.85,.85)] if cad else None
def trofeu(m,w,h): m.entra(0,.1,1.3); m.caixa(0,0,0,.7,.12,.9,'#7a4a30',tx=.8); m.bola(0,-.25,.5,.22,'#8a7a64',ry=.3,rz=.28,sub=2); m.bola(0,-.5,.35,.13,'#6a5c4c',sub=1); [galho(m,(s*.1,-.15,.72),0 if s>0 else 3.14,.5,w*.45,.045,'#c8a878',1,.4) for s in(-1,1)]; [m.bola(s*.13,-.46,.52,.035,'#101010',sub=0) for s in(-1,1)]; m.sai()
def altarm(m,w): m.caixa(0,0,0,w*.85,.8,.75,'#a04a48'); [m.cil(s*w*.4,-.35,0,.1,.75,'#c06a64',8) for s in(-1,1)]; m.caixa(0,0,.75,w,.95,.12,'#cfe0ff'); m.caixa(0,-.48,.45,w*.98,.03,.35,'#b8d0fa')
def vitral(m,w,h,a,b,x=0):
    m.caixa(x,.1,.0,w,.12,h,'#4a4458'); m.brilho=.35; n=5
    for i in range(n):
        for j in range(n): m.caixa(x-w*.44+w*.88*(i+.5)/n,.03,h*.05+h*.9*j/n,w*.88/n*.92,.04,h*.9/n*.92,mix(a if abs(i-2)+abs(j-2)>2 else b,'#ffffff',R(m,0,.25)))
    m.brilho=0
def tinteiro(m): m.torno(0,0,0,[(.18,0),(.2,.12),(.08,.24),(.1,.3)],8,'#2a2438'); m.tubo([(0,0,.25),(.12,0,.5),(.25,0,.75)],[.02,.05,.01],'#8a5030',4)
def mural(m,w,h,p): [m.caixa(s*w*.46,0,0,.1,.1,h*.95,ESC) for s in(-1,1)]; m.caixa(0,.02,h*.25,w*.92,.08,h*.65,'#6b4034'); [m.caixa(R(m,-.36,.36)*w,-.04-.01*i,h*R(m,.32,.75),.4,.02,.34,m.r.choice(['#efe6cc','#e4d8b8','#f4ecd8'])) for i in range(9)]; [m.bola(x*w,-.12,h*z,.13,c,ry=.02) for x,z,c in((-.2,.7,'#4f9a4a'),(.15,.72,'#3f64b0'),(0,.45,'#b83a34'))]
def escrivaninha(m,w,c=MAD,cheia=True):
    m.caixa(0,0,.7,w*.98,1.0,.1,esc(c,1.1)); [m.caixa(s*w*.32,0,0,w*.3,.9,.7,c) for s in(-1,1)]; [m.caixa(s*w*.32,-.47,.1+.3*i,w*.24,.04,.22,esc(c,1.2)) for s in(-1,1) for i in(0,1)]
    if cheia: livro(m,0,-.1,.8,'#4a4a9a',0,True); m.entra(w*.32,.1,.8); tinteiro(m); m.sai(); livro(m,-w*.3,.1,.8,'#a8302c')
def sofa_l(m,w,h,c): m.caixa(0,-.0,.1,w*.95,.8,.35,c); m.caixa(0,.35,.1,w*.95,.25,.85,esc(c,1.1)); m.caixa(w*.38,.9,.1,.8,1.2,.35,c); m.caixa(w*.5,.8,.1,.22,1.6,.85,esc(c,1.1))
def mesabancos(m,w,n,liv): mesa(m,w*.92,.95,.72,'#8a5034'); k=(n+1)//2 if n>3 else n; [banco(m,-w*.36+w*.72*(i+.5)/k,-.8,.42,.42,'#a87450') for i in range(k)]; [banco(m,-w*.36+w*.72*(i+.5)/k,.8,.42,.42,'#a87450') for i in range(k)] if n>3 else None; livro(m,w*.2,0,.72,'#2f4f9a',0,True) if liv else None
def pedestal(m,q): m.torno(0,0,0,[(.5,0),(.5,.12),(.32,.2),(.3,.7),(.5,.8),(.5,.9)],8,'#a8c4e0',rot=.39); m.caixa(0,0,.9,.95,.75,.04,'#dff0ff'); m.entra(0,0,.94); {'ampulheta':lambda:ampulheta(m,.9),'gema':lambda:gema(m,.8),'caveira':lambda:cranio(m,0,0,0,.36,brilho=.8,olho='#6af04a',chifre=.4),'livro':lambda:livro(m,0,0,0,'#a8302c',0,False,1.6)}[q](); m.sai()
def ampulheta(m,h): m.torno(0,0,0,[(.26,0),(.26,.07)],10,OURO); m.torno(0,0,.07,[(.2,0),(.18,h*.25),(.04,h*.42),(.18,h*.6),(.2,h*.82)],10,'#e8c88a'); m.torno(0,0,h*.88,[(.26,0),(.26,.07)],10,OURO)
def gema(m,w): [m.tubo([(0,0,.2),(math.cos(a)*w*.35,math.sin(a)*w*.35,0)],[.04,.03],'#d8ccb0',5) for a in(.5,2.6,4.7)]; m.brilho=.5; m.torno(0,0,.15,[(.01,0),(w*.38,w*.4),(w*.26,w*.55)],8,'#3f8af0'); m.brilho=0
def orbe(m,w,h): [m.tubo([(0,0,.05),(math.cos(a)*w*.35,math.sin(a)*w*.35,.15),(math.cos(a)*w*.44,math.sin(a)*w*.44,h*.45)],[.1,.09,.01],'#d8c8b0',6) for a in[1.05*i for i in range(6)]]; m.brilho=.25; m.bola(0,0,h*.55,w*.38,'#1f3f7a',sub=2,cima='#4f84c8'); m.brilho=0
def trono(m,w,h,rz): m.entra(0,0,0,rz=rz); cadeira(m,0,0,0,OURO,'#b8302c',w*.7,h); [m.caixa(s*w*.36,0,h*.42,.08,w*.65,.25,OURO) for s in(-1,1)]; m.sai()
def prato(m,w,c): m.torno(0,0,0,[(w*.3,0),(w*.45,.06)],12,'#dff0ff'); m.bola(0,0,.16,w*.28,c,ry=w*.2,rz=w*.16,jit=.2,sub=2); [m.bola(math.cos(a)*w*.32,math.sin(a)*w*.26,.12,w*.07,OURO) for a in[.9*i for i in range(7)]]
def banquete(m,w): [ (m.entra(x*w,y,0),prato(m,r,c),m.sai()) for x,y,r,c in((-.35,0,1.3,'#b0602c'),(-.1,.3,.6,'#d8803c'),(.05,-.2,.9,'#c8402c'),(.25,.2,.7,'#d8803c'),(.42,-.1,.6,'#6ab03c'))]
def barrildeitado(m,w,h): m.entra(0,.1,w*.42,rx=90); barril(m,0,0,-.7,w*.44,1.3,'#a87444'); m.sai(); [m.caixa(s*w*.3,.1,0,.16,1.0,w*.14,'#4f6494') for s in(-1,1)]; m.cil(0,-.62,w*.2,.05,.12,OURO,6)
def caixavidros(m,w): caixote(m,0,0,0,w*.8,.7,.6); m.brilho=.2; [m.placa([(x,0,.5),(x+dx*.7,.05*i,1.5),(x+dx,.05*i,2.0),(x+dx*.5+.15,.05*i,1.4),(x+.2,0,.5)],c,.03) for i,(x,dx,c) in enumerate(((-.4,-.5,'#7fa4c0'),(-.2,-.2,'#c8502c'),(0,.05,'#3f8a4a'),(.1,.3,'#e0a03c'),(.2,.6,'#8fb4d8')))]; m.brilho=0
def caixotes3(m): caixote(m,-.25,.0,0,.55,.5,.5); caixote(m,.28,.1,0,.6,.5,.5); caixote(m,.2,.1,.5,.5,.45,.45)
def tina(m,w): m.torno(0,0,0,[(w*.38,0),(w*.46,.35),(w*.4,.35),(w*.38,.25)],14,'#3a4468'); m.cil(0,0,.22,w*.39,.05,'#2f5fa8',14)
def curtume(m,w,h): [m.tubo([(s*w*.42,0,0),(s*w*.38,.2,h*.8)],.06,ESC,5) for s in(-1,1)]; [m.tubo([(-w*.42,.05+.15*z,h*.8*z+.1),(w*.42,.05+.15*z,h*.8*z+.1)],.05,ESC,5) for z in(.08,.92)]; m.placa([(-w*.22,.08,.35),(-w*.05,.1,.3),(w*.22,.08,.4),(w*.18,.14,h*.5),(w*.24,.18,h*.68),(0,.18,h*.62),(-w*.24,.18,h*.7),(-w*.17,.14,h*.5)],'#b8743c',.04)
def carvao(m,w): [m.bola(R(m,-.38,.38)*w,R(m,-.25,.25)*w,R(m,0,.35),R(m,.14,.24),esc('#2a2d3c',R(m,.8,1.3)),jit=.5,sub=0) for _ in range(30)]
def cx1(m,w,c): caixote(m,0,0,0,w*.95,w*.75,.42,aberto='#3a2420'); [m.bola(R(m,-.3,.3)*w,R(m,-.2,.2)*w,.46,w*.15,esc(c,R(m,.9,1.1))) for _ in range(8)] if c else None
def frut(m,n): [ (m.entra(x,y,0),cx1(m,.75,c),m.sai()) for x,y,c in((0,.9,'#e07a24'),(-.45,.3,'#d8302a'),(.45,.35,'#5a2a7a'),(-.2,-.4,'#6ab03c'),(.5,-.5,'#d8b03c'))[:n]]
def movel(m,w,h,p,k):
    pre=k.split('_')[1]; 
    if pre=='CID': pre='FERRARIA'
    if pre=='FRM2': pre='BARN'
    f=MOV.get(pre,{}).get(num(k))
    if f==0:
        if pre=='NOB': return arv(m,w,h,p,k)
        return livro(m,0,0,0,p.viva('#2f4f9a'),0,True,w*1.35)
    if f is None:
        if pre=='NOB' and p.frac(VERDE)>.3: return arv(m,w,h,p,k)
        return recx(m,w,h,p,k)
    return f(m,w,h,p,k)
def dec_nob(m,w,h,p,k):
    n=num(k)
    if n in(1,42): return grade(m,w,1.3)
    if n in(4,): return arbusto(m,w,h,*fol(p))
    if n==15: return redonda(m,w,h,'#3f8f3a','#74c24a',MB,'#f0c060',12)
    if n in(18,19): return dragoes_jardim(m,w,h,p,k)
    if n in(24,26,28,33,34,35,36): return vasofloreira(m,w,h)
    if n==25: m.entra(-w*.44,0,0); vasofloreira(m,1.1,1.5); m.sai(); return bancomarmore(m,3.7,2.4,False,.6)
    if n==27: return bancomarmore(m,w,h)
    if n==38: m.entra(0,1.2,0,e=.72); fonte(m,w,h); m.sai(); return   # menor e recuada: sobra passagem dos dois lados até o portão
    if n in(40,41): return bancomarmore(m,w,h,True)
    m.cil(0,0,0,.05,1.2,'#3a4468',6); m.cil(0,0,1.2,.09,.18,'#5a78b0',5,r1=0); m.torno(0,0,.75,[(.09,0),(.09,.06)],6,'#5a78b0')
def dec_cac(m,w,h,p,k):
    n=num(k)
    if n==1: [m.cil(s*w*.47,0,0,.08,h*.8,ESC,6) for s in(-1,1)]; [m.tubo([(-w*.47,0,z),(w*.47,0,z)],.02,'#4a4a68',4) for z in(.4,h*.7)]; return [ (m.tubo([(-w*.45+i*.5,0,.4),(min(w*.45,-w*.45+i*.5+1.6),0,h*.7)],.012,'#4a4a68',3),m.tubo([(-w*.45+i*.5,0,h*.7),(min(w*.45,-w*.45+i*.5+1.6),0,.4)],.012,'#4a4a68',3)) for i in range(int(w/.5))]
    if n==2: caixote(m,.2,.6,0,.9,.8,.9); saco(m,.2,.6,.9,.35); cx1(m,.8,'#e0702c'); return [m.cil(-.3+.15*i,-.7,0,.08,.7,'#c79a63',6) for i in range(5)]
    if n==3: caixote(m,-w*.3,.4,0,1.0,.9,1.0); m.entra(w*.15,0,0); curtume(m,w*.55,h*.7); return m.sai()
    if n==4: caixote(m,.2,.2,0,1.1,.9,.9); m.torno(.2,.2,.9,[(.3,0),(.36,.08),(.3,.16)],10,'#b89a78'); return saco(m,-.6,-.1,0,.42)
    toco(m,w*.6,.8,'#6b3f24','#c79a63'); m.entra(-.1,0,.55,ry=35); m.cil(0,0,0,.035,1.0,MAD,5); m.caixa(.05,0,.0,.3,.05,.2,'#8fa9d6'); m.sai(); [ (m.entra(w*.3,-.4+.35*i,.08,rz=30*i),m.entra(0,0,0,ry=90),m.cil(0,0,-.35,.09,.7,'#c79a63',6),m.sai(),m.sai()) for i in range(4)]
def des_anim(m,w,h,p,k):
    n=num(k)
    if n==1: return salgueiro(m,w,h,'#5a9a34','#9acc4a','#7a4630')
    if n in(7,8): return
    m.torno(0,0,0,[(w*.46,0),(w*.42,h*.2),(w*.48,h*.3),(w*.4,h*.5),(w*.47,h*.6),(w*.44,h*.72)],9,'#8a5430'); m.cil(0,0,h*.72,w*.44,.12,'#e0b868',9,r1=w*.38)
def pan_anim(m,w,h,p,k): m.vento=.3; [m.tubo([(x*w,0,h*.6),(x*w,.05,h*R(m,.1,.35))],[.07,.03],'#5a3a24',5) for x in(-.35,-.1,.2,.4)]; m.vento=0; arbusto(m,w,max(.5,h*.4),'#4a7a2c','#8ab03c',None,5)
def cachoeira(m,w,h,p,k):
    for s in(-1,1): [m.bola(s*w*.4+R(m,-.1,.1),R(m,0,.5),h*z,w*.2,'#b8a888',rz=h*.16,jit=.4,cima='#d8c8a4') for z in(.08,.3,.52,.74,.92)]
    m.caixa(0,.6,0,w*.6,.3,h*.95,'#8a7a64'); m.brilho=.2; m.vento=.02; m.caixa(0,.2,0,w*.55,.25,h*.96,'#3f9ac8',topo='#8fe0f4'); [m.caixa(R(m,-.22,.22)*w,.05,R(m,0,.5)*h,.08,.04,h*R(m,.2,.45),'#b8f0ff') for _ in range(9)]; m.brilho=.3; [m.bola(R(m,-.28,.28)*w,-.1,.05,R(m,.12,.25),'#e8fbff',rz=.12) for _ in range(9)]; m.brilho=m.vento=0
def rec(m,w,h,p,k): 
    if p.frac(VERDE)>.25: return arv(m,w,h,p,k)
    toco(m,w,h,p.marrom(MB),'#cda070',h>1.6)
def lianas(m,w,h,p,k):
    if 'BRIDGES' in k: 
        n=6; m.vento=.2; [m.tubo([(-w*.48,.1*i,h*(.7+.05*i)),(0,.1*i,h*(.25+.06*i)),(w*.48,.1*i,h*(.55+.05*i))],.05,'#6a4a44',5) for i in range(n)]; m.vento=0; return heras(m,w*.8,h*.5,'#2f6a5a',.2,16)
    m.vento=.3; [m.tubo([(R(m,-.1,.1),0,h),(R(m,-.3,.3)*w,0,h*.55),(R(m,-.3,.3)*w,0,.05)],[.06,.05,.02],'#6a4a44',5) for _ in range(3)]; m.vento=0; heras(m,w*.6,h,'#2f6a5a',-.05,8)
def concha(m,w,h,p,k):
    n=num(k)
    if 'PEARL' in k: m.bola(0,.0,.2,w*.42,'#c86a6a',rz=.22,sub=2,corte=-.8); [m.placa([(0,.35,.25),(math.cos(a)*w*.46,.35+math.sin(a)*.12,.3+math.sin(a)*h*.65),(math.cos(a+.35)*w*.46,.35+math.sin(a+.35)*.12,.3+math.sin(a+.35)*h*.65)],'#e0b878' if i%2 else '#c89a5c',.08) for i,a in enumerate([.0+.35*j for j in range(9)])]; m.brilho=.3; m.bola(0,-.05,.5,w*.13,'#eef6ff',sub=2); m.brilho=0; return
    if 'DEC' in k and n in(6,): return [m.placa([(0,0,.05),(math.cos(a)*w*.46,.1,.05+math.sin(a)*h*.9),(math.cos(a+.3)*w*.46,.1,.05+math.sin(a+.3)*h*.9)],'#8a2c38' if i%2 else '#d8883c',.1) for i,a in enumerate([.1+.3*j for j in range(10)])]
    if n in(4,7,9) and 'DEC' in k: return m.bola(0,0,h*.35,w*.45,p.geral('#a89a5c'),ry=w*.28,rz=h*.42,sub=2,jit=.1,cima=p.clara())
    m.entra(0,0,h*.4,ry=90,rz=20); q=[(w*.36*(1-t)*(1.08 if i%2 else .95),-w*.45+w*.95*t,('#f0e0d0' if i%2 else '#c8583c')) for i,t in enumerate([j/10 for j in range(11)])]; m.torno(0,0,0,q,10,'#c8583c'); m.sai(); m.bola(-w*.42,-.05,h*.4,w*.2,'#3a2024',ry=w*.24,rz=w*.24)
# id → receita (a primeira que combinar vale)
T_=[
 (r'AGUA_ESPUMA',NADA),
 (r'AGUA_LILIA',lambda m,w,h,p,k:(m.vento.__class__,m.cil(0,0,.0,.3,.025,'#4f9a4a',9,topo='#6cc05a'),(flor(m,.35,.2,'#f4a8c8','#ffe06a','#4c8c3c',1,6,.14) if num(k)%3==0 else None))),
 (r'COL_ARV_(CARVALHO|BORDO)_(?!SECA)',lambda m,w,h,p,k:redonda(m,w*1.05,h,*( ('#4f8f34','#86c44c') if 'CARV' in k else ('#c8542a','#f09a3c')),'#6b4028',None,0,8)),
 (r'COL_ARV_CEREJEIRA_NEVE',lambda m,w,h,p,k:redonda(m,w*1.05,h,'#e49ab8','#fdeef6','#5a3a34',None,0,8)),
 (r'COL_ARV_CEREJEIRA_(?!SECA)',lambda m,w,h,p,k:redonda(m,w*1.05,h,'#e884ac','#ffc4dc','#5a3a34',None,0,8)),
 (r'COL_ARV_COQUEIRO',lambda m,w,h,p,k:palmeira(m,w*1.1,h,'#4f9a34','#a0cc4a','#a07850')),
 (r'COL_ARV_MUSGOSA',lambda m,w,h,p,k:salgueiro(m,w*1.05,h,'#4f7a34','#92ac44','#5a4430')),
 (r'COL_ARV_SALGUEIRO_NEVE',lambda m,w,h,p,k:(salgueiro(m,w*1.05,h,'#7ab0b8','#dff0f4','#5a4a48'),m.neve(.5))),
 (r'COL_ARV_PINHEIRO_(?!SECA)',lambda m,w,h,p,k:pinheiro(m,w*1.0,h,'#2f6a4c','#4f9a64','#6b4028','NEV' in k or neve_frac(p)>.1)),
 (r'COL_ARV_.*SECA',lambda m,w,h,p,k:seca(m,w,h,p.geral('#7a5a40'),7,.35,.22,.06)),
 (r'COL_',colher),(r'REC_ARVORE',rec),
 (r'CRIA_TRIGO',lambda m,w,h,p,k:trigo(m,w,h) if num(k)!=2 else capim(m,w,h*.7,'#8a9a3c','#c8b84a',9)),(r'CRIA_FAROL',S(farol)),(r'CRIA_POSTE',lambda m,w,h,p,k:poste(m,h)),
 (r'FRM2_FISH',lambda m,w,h,p,k:(m.entra(0,0,-.15),peixe3(m,.55,'#4f84c8'),m.sai())),(r'FRM2_PLANTS',horta),
 (r'FAZ_CERCA|_ARVORE_\d|PRA_PALMEIRA',arv),(r'MO_PEDRA',lambda m,w,h,p,k:(m.torno(0,0,0,[(w*.42,0),(w*.42,.35)],14,'#8a94b0'),m.torno(0,0,.35,[(w*.3,0),(w*.3,.5)],14,'#b0bcd4'),m.cil(0,0,.85,.08,.9,MAD,6),m.tubo([(-w*.2,0,1.6),(w*.2,0,1.6)],.06,MAD,5),[saco(m,s*w*.42,-.3,0,.28) for s in(-1,1)])),
 (r'FAZ_CONSTRUCAO_01',S(moinho)),(r'FAZ_CONSTRUCAO_02',lambda m,w,h,p,k:casa(m,w,h,4.4,'#e8d4ac','#4a5c8c','#8d9ac0',VIGA,True,False,hera='#5a9a34')),(r'FAZ_CONSTRUCAO_04',S(celeiro)),(r'FAZ_CONSTRUCAO_05',S(galinheiro)),(r'FAZ_CONSTRUCAO_08',S(telheiro)),
 (r'OASIS',lambda m,w,h,p,k:(salgueiro(m,w,h,'#5a9a2c','#a0cc3c','#7a4630'),m.brilho.__class__)),(r'ARVORE_TORTA|MOR_TRONCO_11',lambda m,w,h,p,k:torta(m,w,h,p.geral('#6b4a34'),num(k) in(4,11,12,13,14,15,16))),
 (r'ARVORE_MONSTRO|ANIMATED2|ANIMATED3|MOR_ANIM_OBJECTS_ANIMATED_03',monstro_arv),(r'MOR_ANIM_',caveira_obj),(r'DES_ANIM',des_anim),(r'PAN_ANIM',pan_anim),
 (r'ARVORE_GELO|NEV_CRISTAL|ESPINHO_GELO',gelo),(r'MOR_CRISTAL',lambda m,w,h,p,k:cristal(m,w,h,'#5ab884','#a8f0b8',7 if w>2 else 4,.5,1.0)),(r'CONGELADO|GIGANTE|POLVO',congelado),(r'NEV_MONTANHA',montanha),(r'PALACIO',S(palacio)),(r'NEV_IURTA',S(igl)),(r'ROC_IURTA',lambda m,w,h,p,k:tipi(m,w,h,'#6a5a68','#c8a04a')),(r'NEV_IDOLO',lambda m,w,h,p,k:([m.torno(0,0,h*.24*i,[(w*.2,0),(w*.26,h*.1),(w*.18,h*.23)],8,esc('#8a4a2c',.9+.1*(i%2))) for i in range(4)],[m.bola(s*.18,-w*.24,h*.6,.09,'#58d0e0') for s in(-1,1)],[m.tubo([(s*.2,0,h*.8),(s*w*.45,0,h*.95)],[.1,.001],'#c8743c',5) for s in(-1,1)],m.neve(.5))),(r'ROCHA_ELMO',lambda m,w,h,p,k:(pedra(m,w*.85,h*.75,'#5a5454','#7a7270',2,.3),[m.tubo([(s*w*.3,0,h*.5),(s*w*.46,0,h*.7),(s*w*.44,0,h)],[.3,.22,.001],'#6a6462',6) for s in(-1,1)],m.neve(.6))),
 (r'BONECO_NEVE',lambda m,w,h,p,k:bonecao(m,w,h,k)),(r'FLOR_GELO',lambda m,w,h,p,k:(flor(m,w,h,'#a0f0e0','#e8fffb','#2f64c0',{1:3,2:2}.get(num(k),1),5,None,.4),[m.folha((0,0,0),1.05*i,w*.5,.12,'#2f64c0',1.1,.3,3) for i in range(5)],[m.bola(math.cos(a)*w*.18,math.sin(a)*w*.15,0,w*.12,'#f2f8ff',rz=.1) for a in(0,1.5,3,4.6)])),
 (r'COGUMELO',cog),(r'^DEC_AMA|AMA_ROCHA_OLHOS',ama),(r'AMA_ROCHA',lambda m,w,h,p,k:(rocha(m,w,h,p,k),veias(m,w,h*.9,5))),(r'RUINA',ruina),
 (r'CRANIO_',lambda m,w,h,p,k:[cranio(m,x*w,y,z*h,w*.24) for x,y,z in((-.25,0,0),(.25,0,0),(0,.1,.45))] if 'DES' in k else ([m.tubo([(0,0,0),(0,0,h*.8)],.06,'#4a2c1c',5)]+[cranio(m,0,-.05,h*z,min(.26,w*.3)) for z in((.8,.5,.2) if h>2 else (.7,))])),
 (r'OSSOS',ossos),(r'ESQUELETO_FERA|SCOLOPENDRA',fera),(r'ARTROPODE',lambda m,w,h,p,k:(m.bola(0,.2,.7,.9,'#5a4a30',ry=1.1,rz=.55,sub=2,cima='#8a7444'),m.bola(0,-.9,.6,.5,'#3a3430',sub=2),[m.tubo([(s*.6,.2*j,.7),(s*w*.35,.45*j,1.6),(s*w*.48,.6*j,.0)],[.13,.1,.001],'#24262c',6) for s in(-1,1) for j in(-2,-.7,.7,2)])),
 (r'DES_RAIZES',lambda m,w,h,p,k:(m.entra(0,h*.3,.05),[galho(m,(0,0,.12),1.3*i+R(m,0,1),.05,w*.5,.13,p.geral('#5a4028'),1,.35) for i in range(5)],m.sai())),(r'DES_PLANTA',lambda m,w,h,p,k:([m.folha((0,0,0),6.28*i/12,w*.55,.3,'#8ab03c',1.0,.4,4,.2) for i in range(12)],[m.tubo([(0,0,.2),(math.cos(a)*.3,math.sin(a)*.3,h*R(m,.75,1))],[.09,.06],'#c8483c',5) for a in[1.05*i for i in range(6 if num(k)==1 else 4)]])),
 (r'CACTO',lambda m,w,h,p,k:cacto(m,w,h,p.verde('#5a8a2c'),'#a0c04a','#e87a84' if num(k)>6 else None,num(k)<4)),
 (r'EXCAVATED',lambda m,w,h,p,k:lapide(m,w,h,p.geral('#7a8a9a'),num(k),True)),(r'GRAVE_66',rocha),(r'GRAVE',lambda m,w,h,p,k:lapide(m,w,h,p.geral('#4a5068'),num(k))),(r'COFFIN',lambda m,w,h,p,k:caixao(m,w,h,'#5a4030' if 'OBJ' in k else '#2a2a30','DEC' in k)),(r'DEAD_ARM',lambda m,w,h,p,k:(m.tubo([(0,0,0),(-.1,0,h*.5),(.15,0,h*.7)],[.3,.2,.16],OSSO,7),[m.tubo([(.15,0,h*.7),(.3+.15*i,.1*i-.2,h*.95),(.5+.15*i,.1*i-.3,h*.85)],[.09,.06,.001],'#c8d4e4',5) for i in range(5)],[galho(m,(0,0,0),i*2,.9,h*.6,.04,'#3a1818',1,.6) for i in range(4)])),
 (r'MOR_LICH',lambda m,w,h,p,k:(cranio(m,0,.5,0,1.1,brilho=.8,olho='#6af08a'),m.torno(0,.7,2.0,[(.9,0),(1.0,.35)],8,OURO),[m.cil(math.cos(a)*.95,.7+math.sin(a)*.95,2.3,.16,.5,OURO,4,r1=0) for a in[.785*i for i in range(8)]],[ (osso(m,(s*1.3,.4,.2),(s*3.2,.0,1.3),.16),osso(m,(s*3.2,0,1.3),(s*3.6,-1.4,.2),.14),[osso(m,(s*3.6,-1.4,.2),(s*(3.2+.25*i),-2.1,.1),.07) for i in range(4)]) for s in(-1,1)])),
 (r'THORN|DEC_MOR_PLANTA',mor_planta),(r'TRONCO',lambda m,w,h,p,k:tora(m,w,h,p.marrom(MB),'#cda070',w>4) if w/h>1.5 and w>2 else (toco(m,w,h,p.marrom(MB),'#cda070',h/w>.95))),
 (r'DES_CASA_TOCO',S(casa_toco)),(r'TRILOBITA',S(casa_trilobita)),(r'DES_ESTATUA',lambda m,w,h,p,k:(m.torno(0,0,0,[(w*.4,0),(w*.36,h*.1)],8,'#c8b898'),[m.torno(0,0,h*.1+i*h*.09,[(w*.34-.05*i,0),(w*.36-.05*i,h*.05),(w*.32-.05*i,h*.09)],10,'#ddd0b0') for i in range(3)],m.tubo([(w*.1,0,h*.35),(-w*.1,0,h*.5),(0,-.1,h*.72)],[.32,.26,.24],'#ddd0b0',9),m.bola(0,-.15,h*.8,.5,'#ddd0b0',ry=.25,rz=.55,sub=2),m.torno(0,-.1,h*.88,[(.25,0),(.32,h*.1)],8,'#e8dcc0'))),(r'DES_PIRAMIDE',S(piramide)),(r'ROC_PIRAMIDE',lambda m,w,h,p,k:[m.torno(0,0,h*.3*i,[(w*(.46-.13*i),0),(w*(.42-.13*i),h*.3)],9,mix('#6a7c94','#b8d0e4',.3*i)) for i in range(3)]),(r'DES_PORTAO',lambda m,w,h,p,k:(m.perfil([(-w*.42,0),(w*.42,0),(w*.4,h*.8),(0,h),(-w*.4,h*.8)],.0,.3,'#8a4a2c'),m.perfil([(-w*.32,0),(w*.32,0),(w*.3,h*.75),(0,h*.9),(-w*.3,h*.75)],-.05,.02,'#140c0a'))),
 (r'PAN_CABANA',S(cabana_bruxa)),(r'PAN_CASA_ARVORE',S(casa_arvore)),(r'PAN_CASA_COG',S(casa_cogumelo)),(r'PAN_CASA_OCA',S(casa_oca)),(r'PAN_TOCHA',lambda m,w,h,p,k:(m.cil(0,0,0,.07,h*.62,'#5a2c1c',6),fogo(m,0,0,h*.6,.22,('#2fc8a8','#a8fff0')))),(r'CAVEIRA|CURVA|PREDADORA|PAN_ESTATUA|TOTEM',pan8),
 (r'SAMAMBAIA',lambda m,w,h,p,k:[m.folha((0,0,0),6.28*i/13+R(m,-.2,.2),w*.52*R(m,.8,1.1),w*.17,mix(*fol(p),m.r.random()),.9,.75,5,.6) for i in range(13)]),(r'PAN_GALHOS',lambda m,w,h,p,k:(m.tubo([(0,0,0),(.05,0,h*.95)],[.09,.06],'#5a2c1c',5),m.tubo([(.12,0,0),(.15,0,h*.7)],[.07,.04],'#6a341f',5))),
 (r'ARBUSTO',lambda m,w,h,p,k:arbusto(m,w,h,*(fol(p) if p.frac(VERDE)>.15 else (p.geral(),p.clara())),p.viva() if p.frac(lambda a,s,v:(a<.12 or a>.8) and s>.5 and v>.6)>.03 else None)),
 (r'DEC_CAM_FLOR|DEC_DES_FLOR|DEC_PAN_FLOR|SAMAMBAIA_FLOR',lambda m,w,h,p,k:flor(m,max(w,.5),max(h,.5),p.f(lambda a,s,v:not .17<a<.5 and s>.25 and v>.45,'#f0e0f0',.4),'#ffe06a',p.verde('#4c8c3c'),max(1,min(6,int(w/.25))),5,.13)),
 (r'GRAMA',lambda m,w,h,p,k:capim(m,w,max(.35,h),*( fol(p) if p.frac(VERDE)>.15 else (p.geral(),p.clara())),max(6,int(w*10)))),(r'TERRA|DES_AREIA',lambda m,w,h,p,k:montinho(m,w,h,p.geral('#9a6c44'),3)),
 (r'ROC_LIANA|DEC_ROC_LIANAS',lianas),(r'CAURY',concha),(r'WATERFALL',cachoeira),(r'ROC_BOAT',lambda m,w,h,p,k:(m.entra(0,0,.1,rz=25,ry=-12),bote(m,w,1.5,'#7a4630',True),m.sai())),(r'CAVE_ENT',S(caverna)),(r'ROC_DRAGON',lambda m,w,h,p,k:dragao(m,w,h*.9,'#4a4438','#7ab03c')),(r'NESSY',lambda m,w,h,p,k:m.tubo([(-w*.45,0,-.1),(-w*.3,0,h*.45),(0,0,h*.85),(w*.3,0,h*.9),(w*.45,0,h*.65)],[.08,.22,.38,.5,.001],'#7a90b0',8)),(r'ROC_SAIL',lambda m,w,h,p,k:(m.entra(0,0,0,ry=15),m.cil(0,0,0,.1,h*.95,ESC,6),m.tubo([(-w*.45,0,h*.5),(w*.45,0,h*.85)],.07,ESC,5),m.placa([(-w*.42,-.05,h*.5),(w*.42,-.05,h*.82),(w*.1,-.05,h*.35),(-w*.15,-.05,h*.12)],'#d8ecf8',.03),m.sai())),
 (r'ROCHA_CLARA',lambda m,w,h,p,k:blocos(m,w,h,'#a8988c','#e8dcc8',4)),(r'PEDRA|ROCHA',rocha),
 (r'CID_FERRARIA',S(ferraria)),(r'CID_MERCADO',mercado),(r'CID_BAU_09',lambda m,w,h,p,k:bau(m,w,h*.85,'#6b4028',OURO)),(r'CID_BAU',lambda m,w,h,p,k:bau(m,w,h*.8,'#8a3a28',OURO,True)),(r'ARMARIA',lambda m,w,h,p,k:[ (m.entra(0,y,0),mesa(m,w*.9,.8,.7),elmo(m,.8) if 0 else None,[m.bola(-.8+.5*i,0,.88,.2,c,sub=2) for i,c in enumerate(('#6f8fd0','#8fa9d6','#e0803c','#b89a78'))],m.sai()) for y in(0,1.6)]),
 (r'BIB_PREDIO',S(biblioteca)),(r'CAC_0?16',S(cabana)),(r'COZ_CASA',S(cozinheiro)),(r'CAP_DRAGAO',S(capela)),(r'CAP_PATIO',patio_capela),(r'GLD_HALL',S(guilda)),(r'HOME_CASA',lambda m,w,h,p,k:casa(m,w,h,4.8,CREME,'#9a2c34','#7f8aa4')),(r'MAG_TORRE',S(torre_magos)),(r'TAV_PREDIO',lambda m,w,h,p,k:taverna(m,11,9.6)),(r'PRI_PREDIO',lambda m,w,h,p,k:prisao(m,w,h,True)),(r'PRI_CERCA',lambda m,w,h,p,k:grade(m,w*.95,2.4,'#3a4468','#8a90b8',.4)),(r'PRI_PATIO',lambda m,w,h,p,k:(m.caixa(0,h*.55,-.05,w*.6,h*.8,.065,'#c8a87c'),[m.caixa(R(m,-.28,.28)*w,h*R(m,.2,.9),.016,.8,.4,.012,'#b8966c') for _ in range(20)])),
 (r'ARE_ARENA',arena_treino),(r'ARE_ANIM_0?[123]($|_)',lambda m,w,h,p,k:alvo(m,1.6,num(k)==2)),(r'ARE_ANIM_0?4($|_)',lambda m,w,h,p,k:([m.cil(s*w*.47,0,0,.06,1.0,ESC,6) for s in(-1,1)],m.tubo([(-w*.47,0,.9),(w*.47,0,.9)],.025,'#c89a6c',5),[ (m.cil(x*w,0,0,.03,1.1,'#3a4468',5),m.cil(x*w,0,1.1,.06,.2,'#8fa9d6',4,r1=0)) for x in(-.35,0,.33)])),(r'ARE_ANIM_(15|16|17|18|20)($|_)',lambda m,w,h,p,k:manequim(m,(.35 if num(k)!=20 else -.45),-.1)),(r'ARE_ANIM',NADA),
 (r'DEC_NOB_CHAO',jardim),(r'DEC_NOB',dec_nob),(r'DEC_CAC',dec_cac),(r'DEC_VID_01',lambda m,w,h,p,k:(barril(m,-.9,.9,0,.45,1.1),caixote(m,.1,.7,0,1.2,.9,1.1),caixote(m,.2,-.2,0,1.3,.8,.8),barril(m,1.0,-.3,0,.42,1.0),arma(m,.2,-.75,0,1.4,'escudo'))),(r'DEC_VID',lambda m,w,h,p,k:([m.caixa(x,y,0,.12,.12,h*.6,ESC) for x in(0,w*.45) for y in(-.3,1.6)],m.placa([(-.2,-.6,h*.55),(w*.48,-.6,h*.55),(w*.48,1.8,h*.75),(-.2,1.8,h*.75)],'#cfc4b0',.05),caixote(m,w*.25,.8,0,1.0,.8,.8,aberto='#2a2c3c'),m.entra(-w*.3,-.5,0),carrinho(m,2.0,1.4),m.sai())),
 (r'PES_CAIS',lambda m,w,h,p,k:pier(m,w,h,'ESQ' in k)),(r'PES_ESTRUTURA',pescador),
 (r'^OBJ_(ACA|ARE|BIB|CAC|CAP|GLD|MAG|NOB|PRI|TAV|VID|SMT|CID|FRM2|HOME)|INTERIOR',movel),
 (r'^TIL_',NADA),
]
T_=[(re.compile(a),b) for a,b in T_]
GRANDE=re.compile('PREDIO|TORRE_DRAGAO|CAP_DRAGAO|GLD_HALL|HOME_CASA|COZ_CASA|CID_FERRARIA|CONSTRUCAO|FAROL|CASA_|CABANA|IURTA|NOB_001|VID_017|TAV_002|CAC_016|PRI_04[12]|PIRAMIDE|PALACIO|CAVE_ENT|ROC_DRAGON')
def pacote(k):
    if k.startswith('S:'): return 'sala_'+k.split('/')[-2]
    a=k.split('_'); 
    if GRANDE.search(k): return 'predios'
    if a[1]=='COL': return 'coleta'
    return (a[0]+'_'+a[1]).lower()
def bbox(k,c):
    from PIL import Image
    try: im=Image.open(os.path.join(cores.ORIG,c['image'])).convert('RGBA')
    except Exception: return (0,0,c['width'],c['height'])
    return im.split()[3].point(lambda a:255 if a>90 else 0).getbbox() or (0,0,im.width,im.height)
def fazer(k):
    c=CAT[k]; s=c.get('scale',1) or 1; bb=BBC.get(k) or bbox(k,c); BBC[k]=bb; BB[k]=bb; W,H=c['width'],c['height']; w,h=(bb[2]-bb[0])*s/32,(bb[3]-bb[1])*s/32
    base=re.sub(r'_(NEVE|AREIA|NEVECHAO|AREIACHAO|AREIAPATIO|NEVEPATIO)(?=_v)','',k); nevado='_NEVE' in k and 'BONECO' not in k and 'NEVE_v' in k or 'SECA_NEVE' in k
    m=Malha(base); f=next((f for r,f in T_ if r.search(base)),None); p=Paleta(CAT.get(base,c)['image']); 
    canto='PES_CAIS' in k
    if not canto: m.entra((( bb[0]+bb[2])/2-c.get('anchorX',.5)*W)*s/32,-(bb[3]-c.get('anchorY',1)*H)*s/32 if c.get('anchorY',1)>.2 else -(bb[3]*s/32),0)
    if f is None: recx(m,w,h,p,k); USOU['recorte'].append(k)
    else: f(m,w,h,p,base if 'MERCADO_58' not in k and 'PATIO' not in k else k)
    if not canto: m.sai()
    if not m.v and f is not None and f is not NADA: USOU['vazio'].append(k)
    if nevado: m.neve(.45)
    m.ao(.6 if h>1.5 else .3); return m
USOU={'recorte':[],'vazio':[]}; ABB=cores.AQUI+'/caixas.json'; BBC=json.load(open(ABB)) if os.path.exists(ABB) else {}
def usados():
    U=json.load(open(cores.AQUI+'/usados.json')); return U
if __name__=='__main__':
    t0=time.time(); filtro=re.compile(sys.argv[1]) if len(sys.argv)>1 else None; ids=[k for k in usados()['props'] if k in CAT]
    grupos={}
    for k in ids: grupos.setdefault(pacote(k),[]).append(k)
    for s in usados()['salas']: grupos.setdefault('sala_'+s[0].split('/')[-2],[]).append(s)
    for s in salas.masm_usados(): grupos.setdefault('masm_'+s[1].split('/')[2],[]).append(s)
    os.makedirs(RAIZ+'/assets/modelos/props',exist_ok=True); IND={}
    for g,l in sorted(grupos.items()):
        if filtro and not filtro.fullmatch(g): continue
        limpar(); n=tt=0
        for k in l:
            if isinstance(k,list):
                nome,img,fw,fh=k   # peça própria de uma sala: receita em salas.py
                try: m,q=salas.fazer(img,fw,fh)
                except Exception as e: print('ERRO',img,repr(e)[:150]); import traceback; traceback.print_exc(limit=-2); continue
                if q=='FALTA': print('SEM RECEITA',img)
            else:
                nome=k
                try: m=fazer(k)
                except Exception as e: print('ERRO',k,repr(e)[:150]); import traceback; traceback.print_exc(limit=-2); continue
            if nome.startswith('OBJ_FAZ_CONSTRUCAO_01'): # pás do moinho separadas, para girar
                e=Malha('pa'); helices(e,7.2,9); e.objeto(nome+'__gira')
            if not m.v: IND[nome]=[g,0,0,0]; continue
            on=nome.replace('/','-').replace(':','_').replace('.png',''); m.objeto(on); n+=1; tt+=m.tris(); zs=[v[2] for v in m.v]; ys=[v[1] for v in m.v]; xs=[v[0] for v in m.v]
            IND[nome]=[g,round(max(zs),2),*[round(q,2) for q in(min(xs),max(xs),-max(ys),-min(ys))]]
            if on!=nome: IND[nome].append(on)
        if n: exportar(RAIZ+f'/assets/modelos/props/{g}.glb')
        print(f'{g}: {n} modelos, {tt} triângulos',flush=True)
    pi=cores.AQUI+'/indice_partes'; os.makedirs(pi,exist_ok=True); json.dump(IND,open(pi+f'/{os.getpid()}.json','w')); json.dump(cores._c,open(pi+f'/cores_{os.getpid()}.json','w')); json.dump(BBC,open(pi+f'/caixas_{os.getpid()}.json','w'))
    print('recorte:',len(USOU['recorte']),USOU['recorte'][:40]); print('vazio:',USOU['vazio']); print('%.0fs'%(time.time()-t0))
