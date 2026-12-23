# MAPA-MÚNDI PINTADO: blender/mapa_cru.webp (o mundo de verdade, tile a tile) → assets/mapa/mundo.webp, no mesmo lugar e na mesma escala:
# mar com fundo raso perto da costa, praia clara, relevo com luz, bosques, montanhas, dunas e pinheiros desenhados.   python pintar_mapa.py
import os,numpy as np
from PIL import Image,ImageDraw
from pintar_icones import bl
B=os.path.dirname(os.path.abspath(__file__)); im=Image.open(B+'/mapa_cru.webp').convert('RGB'); W,H=im.size; a=np.asarray(im,np.float64)/255
R=np.random.default_rng(11)
def ru(p,o=4):   # nuvens
    t=np.zeros((H,W)); s=0
    for i in range(o):
        q=max(2,p/2**i); g=Image.fromarray(R.random((int(H/q)+3,int(W/q)+3)).astype(np.float32)).resize((W,H),Image.BICUBIC); t+=np.asarray(g)*.55**i; s+=.55**i
    return t/s
g=lambda m,r: bl(m[...,None],r)[...,0]
mar0=np.asarray(Image.fromarray((a*255).astype(np.uint8)).resize((1,1),Image.BOX,(0,0,60,60)),float)[0,0]/255
agua=(np.abs(a-mar0).sum(2)<.13).astype(float); m=g(agua,1.7); mar=np.clip((m-.5)*3+.5,0,1); terra=1-mar
rio=np.clip(agua-mar,0,1)*.0+np.clip(g(agua,.8)*1.2-mar,0,1)
# cor do chão sem os pontinhos: média só da terra firme
def media(r): p=((1-agua)*(terra>.5))[...,None]; return bl(a*p,r)/np.maximum(bl(p,r),1e-3)
c=media(7.); fino=media(1.2); hsv=c.max(2)-c.min(2); lum=(c*[.3,.59,.11]).sum(2)
verde=np.clip((c[...,1]-c[...,0])*9,0,1); neve=np.clip((c[...,2]-c[...,0]+.02)*14,0,1)*(lum>.5); escuro=np.clip((.36-lum)*8,0,1)*(hsv<.16); areia=np.clip((c[...,0]-c[...,2]-.12)*6,0,1)*(1-verde)*(lum>.45)
verde=verde*(1-neve)
def mix(x,cor,k): return x+(np.array(cor)-x)*k[...,None]
t=c.copy(); t=mix(t,[.86,.91,.95],neve*.75); t=mix(t,[.26,.25,.27],escuro*.8); t=t+(t-(t*[.3,.59,.11]).sum(2,keepdims=True))*.10
n1,n2=ru(150),ru(38); t*=(.80+.42*n1)[...,None]; t=mix(t,[.60,.62,.24],verde*np.clip((n2-.52)*4,0,.55)); t=mix(t,[.16,.30,.14],verde*np.clip((.47-n2)*4,0,.5)); t=mix(t,[.70,.80,.90],neve*np.clip((.5-n2)*4,0,.6))
d=(fino*[.3,.59,.11]).sum(2)-lum; t*=(1+np.clip(d*1.5,-.3,.3))[...,None]   # estradas, cidades e rochedos do mapa de verdade
verm=np.clip((fino[...,0]-fino[...,1]-.22)*8,0,1)*np.clip((fino[...,0]-c[...,0])*7,0,1); t=mix(t,[.72,.30,.18],verm)
alt=g(terra,16)*1.5+ru(90,5)*1.5+ru(16,3)*.22; gy,gx=np.gradient(alt); luz=np.clip(-(gx*.8+gy)*11,-.30,.30); t*=(1+luz)[...,None]
t=mix(t,[.20,.43,.52],rio*.85*(1-escuro)); 
borda=g(terra,5); praia=np.clip(1-(borda-.5)*3.4,0,1)*(1-neve*.6)*(1-escuro*.7); t=mix(t,[.90,.80,.56],praia*.72)
# mar
p1,p2,p3=g(terra,9),g(terra,26),g(terra,60); s=np.ones((H,W,3))*[.055,.20,.30]; s=mix(s,[.08,.31,.40],np.clip(p3*2.6,0,1)); s=mix(s,[.13,.45,.50],np.clip(p2*2.4,0,1)); s=mix(s,[.36,.68,.64],np.clip(p1*1.9-.1,0,1)*.8)
o=ru(46,4); s*=(.88+.25*ru(260))[...,None]; s+=(np.exp(-((o-.5)/.006)**2)*.035)[...,None]
f=g(terra,6); on=np.exp(-((f-.17-.05*(o-.5))/.022)**2)*.30+np.exp(-((f-.40)/.05)**2)*.36; s=mix(s,[.86,.95,.92],np.clip(on,0,1))
x=s+(t-s)*terra[...,None]; x=mix(x,[.16,.12,.09],np.exp(-((terra-.5)/.28)**2)*.55)
I=Image.fromarray((np.clip(x,0,1)*255).astype(np.uint8)); K=3; T=Image.new('RGBA',(W*2,H*2)); D=ImageDraw.Draw(T); dentro=g(terra,8)
# desenhos: de cima para baixo, os da frente cobrem os de trás
pts=[]; P=17
for j in range(0,H,P):
    for i in range(0,W,P):
        y,z=int(j+R.random()*P),int(i+R.random()*P)
        if y<H and z<W and dentro[y,z]>.93 and verm[y,z]<.15 and rio[y,z]<.35: pts.append((y,z))
for y,z in sorted(pts):
    q=R.random(); s=.8+R.random()*.7; X,Y=z*2,y*2; mata=ru0=n2[y,z]
    b=t[y,z]; esc=lambda k: tuple(int(v) for v in np.clip(b*k*255,0,255))+(255,)
    if neve[y,z]>.5:
        if n1[y,z]>.545 and q<.75:
            h=26*s; D.polygon([(X-h*.8,Y),(X-h*.1,Y-h),(X+h*.8,Y)],(118,136,162,255)); D.polygon([(X-h*.8,Y),(X-h*.1,Y-h),(X+h*.12,Y-h*.35),(X-h*.1,Y)],(226,236,246,255)); D.polygon([(X-h*.1,Y-h),(X+h*.12,Y-h*.35),(X+h*.32,Y-h*.6)],(196,210,228,255))
        elif mata>.5 and q<.8:
            for k in range(3): h=8*s*(1-k*.22); v=Y-k*5*s; D.polygon([(X-h*.62,v),(X,v-h*1.2),(X+h*.62,v)],(58+k*22,92+k*24,98+k*26,255))
    elif verde[y,z]>.45:
        if n1[y,z]>.60 and q<.45:
            h=21*s; D.polygon([(X-h*.9,Y),(X-h*.1,Y-h),(X+h*.9,Y)],(84,76,66,255)); D.polygon([(X-h*.9,Y),(X-h*.1,Y-h),(X+h*.1,Y-h*.4),(X-h*.05,Y)],(152,138,112,255))
        elif mata<.545:
            for k in range(3):
                e=(R.random()-.5)*13; f=(R.random()-.5)*7; r=(5+R.random()*2.6)*s; D.ellipse([X+e-r,Y+f-r*1.5,X+e+r,Y+f+r*.4],esc(.52)); D.ellipse([X+e-r*.9,Y+f-r*1.5,X+e+r*.55,Y+f-r*.15],esc(.86)); D.ellipse([X+e-r*.7,Y+f-r*1.45,X+e+r*.1,Y+f-r*.7],esc(1.25))
    elif escuro[y,z]>.4:
        if q<.5: h=15*s; D.polygon([(X-h*.45,Y),(X-h*.1,Y-h*1.2),(X+h*.45,Y)],(34,32,38,255)); D.polygon([(X-h*.45,Y),(X-h*.1,Y-h*1.2),(X,Y)],(92,86,98,255))
    elif areia[y,z]>.3:
        if n1[y,z]>.57 and q<.5:
            h=17*s; D.polygon([(X-h*1.1,Y),(X-h*.5,Y-h*.8),(X+h*.4,Y-h*.8),(X+h,Y)],(146,92,56,255)); D.polygon([(X-h*1.1,Y),(X-h*.5,Y-h*.8),(X-h*.05,Y-h*.8),(X-h*.2,Y)],(222,168,108,255))
        elif q<.4: h=17*s; D.arc([X-h,Y-h*.5,X+h,Y+h*.5],195,335,esc(.72),2); D.arc([X-h,Y-h*.5+3,X+h,Y+h*.5+3],200,330,esc(1.18),2)
T=T.resize((W,H),Image.LANCZOS); al=np.asarray(T)[...,3].astype(float)/255; so=np.clip(np.roll(g(al,2),(3,3),(0,1))-al,0,1)*.45
x=np.asarray(I,float)/255*(1-so[...,None]); I=Image.fromarray((x*255).astype(np.uint8)).convert('RGBA'); I.alpha_composite(T); I=I.convert('RGB'); I.save(B+'/../assets/mapa/mundo.webp',quality=90); print(I.size)
