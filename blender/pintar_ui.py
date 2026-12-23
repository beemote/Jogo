# MOLDURAS DO PAINEL (desenho próprio): couro escuro, bronze batido e pergaminho → assets/ui/v4/*.png
# painel, casa, botao(+_sobre,_aperta,_apagado), principal(+…), aro, aro_ouro, placa, losango, barra, campo
import os,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from pintar_chao import ruido
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','ui','v4'); os.makedirs(O,exist_ok=True)
def cor(h): return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
def bl(m,r): return np.asarray(Image.fromarray((np.clip(m,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)))/255.
K=4   # desenha 4× maior e reduz
def forma(w,h,d,canto):   # retângulo de canto cortado (chanfro) ou redondo
    im=Image.new('L',(w*K,h*K),0); g=ImageDraw.Draw(im); a,b,c,e=d*K,d*K,(w-d)*K-1,(h-d)*K-1; q=max(0,canto-d*.45)*K
    g.polygon([(a+q,b),(c-q,b),(c,b+q),(c,e-q),(c-q,e),(a+q,e),(a,e-q),(a,b+q)],fill=255); return np.asarray(im)/255.
def disco(n,r): y,x=np.mgrid[0:n*K,0:n*K]; return np.clip((r*K-np.hypot(x-n*K/2+.5,y-n*K/2+.5))+.5,0,1)
def losa(n,r): y,x=np.mgrid[0:n*K,0:n*K]; return np.clip((r*K-(np.abs(x-n*K/2+.5)+np.abs(y-n*K/2+.5)))*.7+.5,0,1)
def tela(w,h): return np.zeros((h*K,w*K,4))
def poe(T,m,c,a=1.):   # tinta por cima
    A=np.clip(m*a,0,1)[...,None]; c=np.broadcast_to(np.asarray(c,float),T.shape[:2]+(3,)); f=T[...,3:]; na=A+f*(1-A); T[...,:3]=np.where(na>0,(c*A+T[...,:3]*f*(1-A))/np.maximum(na,1e-6),0); T[...,3:]=na
def met(m,c1,c2,c3,seed=1,rel=1.):   # metal batido: relevo pela beirada + marteladas
    s=bl(m,1.3*K); gy,gx=np.gradient(s); L=np.clip((gx*.5+gy)*K*2.2*rel,-1,1); n=max(m.shape); r=np.random.default_rng(seed); g=ruido(n if n%64==0 else (n//64+1)*64,18,r,3)[:m.shape[0],:m.shape[1]]
    t=np.clip(.42+L*.55+(g-.5)*.42,0,1)[...,None]; return np.where(t<.5,cor(c1)*(1-2*t)+cor(c2)*2*t,cor(c2)*(2-2*t)+cor(c3)*(2*t-1))
def couro(w,h,a,b,seed=3,f=9): r=np.random.default_rng(seed); n=(max(w,h)*K//64+1)*64; g=ruido(n,f,r,5)[:h*K,:w*K,None]; v=np.linspace(1.10,.86,h*K)[:,None,None]; return (cor(a)*(1-g)+cor(b)*g)*v
def salva(T,nome,w,h): 
    p=T.copy(); p[...,:3]*=p[...,3:]; I=[np.asarray(Image.fromarray(p[...,k].astype(np.float32)).resize((w,h),Image.BOX)) for k in range(4)]; I=np.dstack(I); I[...,:3]/=np.maximum(I[...,3:],1e-4); Image.fromarray((np.clip(I,0,1)*255+.5).astype(np.uint8),'RGBA').save(f'{O}/{nome}.png',optimize=True)
BR=('#2a180d','#8a6234','#f0cf8c'); OU=('#5a3208','#d09a3a','#fff0b4'); FE=('#1c1a1c','#6a6468','#d8d2cc')
def moldura(w,h,canto,esp,fundo,M=BR,sombra=0,luz=.0,cravo=False,seed=1):
    T=tela(w,h); d=sombra
    if sombra: poe(T,bl(np.roll(forma(w,h,sombra,canto),K*2,0),sombra*K*.45),(0,0,0),.75)
    f0,f1,f2=forma(w,h,d,canto),forma(w,h,d+1.2,canto),forma(w,h,d+1.2+esp,canto)
    poe(T,f0,cor('#0e0805')); poe(T,f1,met(f1-f2,*M,seed)); poe(T,f2,cor('#0e0805')); f3=forma(w,h,d+2.4+esp,canto); c=fundo.copy()
    s=bl(f3,5*K); c=c*(.62+.38*s)[...,None]; gy=np.gradient(bl(f3,K))[0]; c=c*(1-np.clip(gy*K*2,0,.5))[...,None]+luz*np.clip(-gy*K*2,0,1)[...,None]; poe(T,f3,c)
    if cravo:
        for x in(d+canto*.72+esp,w-d-canto*.72-esp):
            for y in(d+canto*.72+esp,h-d-canto*.72-esp):
                Y,X=np.mgrid[0:h*K,0:w*K]; q=np.hypot(X-x*K,Y-y*K)/K; m=np.clip((4.2-q)*K*.5,0,1); l=np.clip(.5-((X-x*K)*.5+(Y-y*K))/K/7,0,1)[...,None]; poe(T,np.clip((5.4-q)*K*.5,0,1),(0,0,0),.7); poe(T,m,cor(M[0])*(1-l)+cor(M[2])*l)
    return T
def faz():
    salva(moldura(96,96,13,4.5,couro(96,96,'#2b1d14','#3b291c'),BR,6,.05,True),'painel',96,96)
    salva(moldura(48,48,7,2,couro(48,48,'#17100b','#241910',4),('#1a100a','#5d4329','#a9824e'),0),'casa',48,48)
    salva(moldura(48,48,7,1.6,couro(48,48,'#120c08','#1c130c',5),('#1a100a','#5d4329','#a9824e'),0),'campo',48,48)
    for n,a,b,M in(('botao','#46311f','#5b412a',BR),('botao_sobre','#5f4429','#7a5834',OU),('botao_aperta','#2a1c11','#3a281a',OU),('botao_apagado','#2c241e','#352c25',('#1c1612','#4a4038','#7a6c5c')),
                  ('principal','#a8621c','#d08a30',OU),('principal_sobre','#c47a26','#e8a844',OU),('principal_aperta','#7a430f','#9a5e1c',OU),('principal_apagado','#5a4632','#6a543c',BR)): salva(moldura(56,48,8,2.2,couro(56,48,a,b,6),M,0,.22),n,56,48)
    for n,M in(('aro',BR),('aro_ouro',OU),('aro_ferro',FE)):   # botão redondo: aro de metal, miolo de vidro escuro
        T=tela(128,128); poe(T,bl(np.roll(disco(128,58),4*K,0),3*K),(0,0,0),.6); poe(T,disco(128,60),cor('#0c0705')); a,b=disco(128,58),disco(128,47); poe(T,a,met(a-b,*M,8,1.2)); poe(T,disco(128,48.5),cor('#0c0705')); m=disco(128,46.5); y,x=np.mgrid[0:128*K,0:128*K]/(128.*K); g=np.clip(1.15-np.hypot(x-.42,y-.30)*1.9,0,1)[...,None]; poe(T,m,cor('#17110d')*(1-g)+cor('#5a4632')*g); l=disco(128,44)*(1-bl(np.roll(disco(128,46),7*K,0),2*K)); poe(T,l,(1,.93,.8),.28); salva(T,n,128,128)
    T=tela(192,48); pl=forma(192,48,3,16); poe(T,bl(np.roll(pl,2*K,0),2*K),(0,0,0),.6); poe(T,pl,cor('#0e0805')); p1=forma(192,48,4,16); p2=forma(192,48,7,15); poe(T,p1,met(p1-p2,*BR,9)); poe(T,p2,couro(192,48,'#d9bd8c','#efd9ac',7)*(.70+.30*bl(p2,5*K))[...,None]); salva(T,'placa',192,48)   # plaquinha de pergaminho
    n=256; T=tela(n,n); poe(T,bl(np.roll(losa(n,124),3*K,0),3*K)*(1-losa(n,111)),(0,0,0),.6); a,b=losa(n,125),losa(n,110); an=np.clip(a-b,0,1); poe(T,an,cor('#0e0805')); a2,b2=losa(n,123),losa(n,112.5); poe(T,np.clip(a2-b2,0,1),met(np.clip(a2-b2,0,1),*BR,10,1.1))   # moldura do minimapa (vazada)
    for (x,y) in((128,9),(128,247),(9,128),(247,128)):
        Y,X=np.mgrid[0:n*K,0:n*K]; q=(np.abs(X-x*K)+np.abs(Y-y*K))/K; m=np.clip((8.5-q)*K*.5,0,1); poe(T,m,cor('#0e0805')); m=np.clip((7-q)*K*.5,0,1); poe(T,m,met(m,*OU,11,1.3))
    salva(T,'losango',n,n)
    T=moldura(64,20,5,1.4,couro(64,20,'#0d0806','#150e0a',5),('#1a100a','#6a4c2c','#c09858')); salva(T,'barra',64,20)
def glifos():   # ícones do menu gravados em bronze claro
    N=512; S_={}
    def G(n,f): im=Image.new('L',(N,N),0); f(ImageDraw.Draw(im)); S_[n]=np.asarray(im)/255.
    F=255
    def pers(d): d.ellipse((186,70,326,226),fill=F); d.pieslice((96,250,416,610),180,360,fill=F); d.polygon([(256,270),(216,250),(296,250)],fill=0)
    def bolsa(d): d.rounded_rectangle((96,190,416,430),50,fill=F); d.arc((176,80,336,280),180,360,fill=F,width=30); d.rectangle((96,268,416,288),fill=0); d.rounded_rectangle((226,250,286,330),10,fill=0); d.rounded_rectangle((238,262,274,318),8,fill=F)
    def raio(d): d.polygon([(296,50),(130,290),(240,290),(200,462),(386,206),(270,206)],fill=F)
    def martelo(d): d.polygon([(120,150),(300,80),(350,190),(170,262)],fill=F); d.line([(250,190),(390,440)],fill=F,width=44); d.polygon([(300,80),(400,110),(350,190)],fill=F)
    def perg(d): d.rounded_rectangle((136,90,376,420),20,fill=F); d.ellipse((96,70,176,150),fill=F); d.ellipse((336,360,416,440),fill=F); [d.rectangle((180,y,332,y+18),fill=0) for y in(170,220,270,320)]
    def cranio(d): d.ellipse((116,70,396,330),fill=F); d.rounded_rectangle((176,280,336,430),24,fill=F); d.ellipse((160,180,236,266),fill=0); d.ellipse((276,180,352,266),fill=0); d.polygon([(256,262),(236,306),(276,306)],fill=0); [d.rectangle((x,350,x+12,430),fill=0) for x in(210,250,290)]
    def mapa(d): d.polygon([(80,130),(190,90),(322,130),(432,90),(432,382),(322,422),(190,382),(80,422)],fill=F); d.rectangle((184,92,196,384),fill=0); d.rectangle((316,130,328,420),fill=0); d.line([(120,330),(160,270),(230,300),(290,210),(380,190)],fill=0,width=16)
    def pares(d): d.ellipse((130,110,240,226),fill=F); d.pieslice((70,240,300,520),180,360,fill=F); d.ellipse((290,130,390,236),fill=F); d.pieslice((250,250,440,510),180,360,fill=F); d.line([(300,250),(300,380)],fill=0,width=14)
    def roda(d):
        d.ellipse((76,76,436,436),fill=F); d.ellipse((122,122,390,390),fill=0)
        for k in range(4): a=k*np.pi/4; d.line([(256-160*np.cos(a),256-160*np.sin(a)),(256+160*np.cos(a),256+160*np.sin(a))],fill=F,width=26)
        d.ellipse((206,206,306,306),fill=F); d.ellipse((238,238,274,274),fill=0)
    def eng(d):
        for k in range(8): a=k*np.pi/4; c,s=np.cos(a),np.sin(a); d.polygon([(256+c*x-s*y,256+s*x+c*y) for x,y in((120,-44),(196,-30),(196,30),(120,44))],fill=F)
        d.ellipse((116,116,396,396),fill=F); d.ellipse((190,190,322,322),fill=0)
    def sino(d): d.pieslice((126,70,386,470),180,360,fill=F); d.rectangle((126,268,386,340),fill=F); d.rounded_rectangle((90,330,422,376),20,fill=F); d.ellipse((216,384,296,452),fill=F); d.ellipse((232,46,280,94),fill=F)
    def balao(d): d.rounded_rectangle((80,96,432,340),60,fill=F); d.polygon([(150,320),(140,440),(260,330)],fill=F); d.rounded_rectangle((240,140,272,240),14,fill=0); d.ellipse((238,262,274,298),fill=0)
    for n,f in dict(personagem=pers,mochila=bolsa,habilidades=raio,profissoes=martelo,missoes=perg,bestiario=cranio,mapa=mapa,social=pares,veiculos=roda,config=eng,notas=sino,reporte=balao).items(): G(n,f)
    from PIL import Image as I_
    for n,m in S_.items():
        m=bl(m,2.4); s=bl(m,7); gy,gx=np.gradient(s); L=np.clip((gx*.5+gy)*16,-1,1); t=np.clip(.62+L*.55,0,1)[...,None]; c=np.where(t<.5,cor('#8a6234')*(1-2*t)+cor('#d9b06a')*2*t,cor('#d9b06a')*(2-2*t)+cor('#fff3cf')*(2*t-1)); so=np.roll(bl(m,8),10,0); A=np.clip(m+so*.8*(1-m),0,1); c=c*(m/np.maximum(A,1e-4))[...,None]
        I_.fromarray((np.dstack([np.clip(c,0,1),A])*255).astype(np.uint8),'RGBA').resize((96,96),I_.LANCZOS).save(f'{O}/ic_{n}.png',optimize=True)
faz(); glifos(); print('ok')
