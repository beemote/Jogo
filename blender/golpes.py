# LISTA DOS MOVIMENTOS DE GENTE feitos com movimento gravado (movimento.py): nome no jogo → trecho, encaixe da arma e tempo.
import numpy as np,math
from movimento import passar,fk,arco,eixo,passada,fonte,cadeia
def suave(k,*P):   # interpolação suave entre (tempo,valor)
    if k<=P[0][0]: return np.asarray(P[0][1],float)
    for (a,x),(b,y) in zip(P,P[1:]):
        if k<=b: u=(k-a)/(b-a); u=u*u*(3-2*u); return np.asarray(x,float)*(1-u)+np.asarray(y,float)*u
    return np.asarray(P[-1][1],float)
def mistura(A,C,k):   # meio do caminho entre dois giros
    D=A.T@C; c=max(-1,min(1,(np.trace(D)-1)/2)); g=math.degrees(math.acos(c)); v=np.array([D[2,1]-D[1,2],D[0,2]-D[2,0],D[1,0]-D[0,1]]); return C if g<.01 or np.linalg.norm(v)<1e-9 else A@eixo(v,g*k)
def lista(ossos):
    pai,J=cadeia(ossos); fim={'braco_d':'mao_d','mao_d':'punho_d','braco_e':'mao_e','mao_e':'punho_e'}
    def aponta(G,o,d,k=1.): G[o]=mistura(G[o],arco(J[fim[o]]-J[o],np.asarray(d,float)),k)
    def filhos(G,l): G['punho_'+l]=G['mao_'+l]; G['arma_'+l]=G['punho_'+l]
    X=lambda g: eixo((1,0,0),g)
    def haste(inc,calma=.0,braco=None):   # lança/cajado: a haste fica firme (inc = inclinada para a frente), o braço balança pouco
        def f(k,G,pai,o):
            if braco: aponta(G,'braco_d',braco[0],calma); aponta(G,'mao_d',braco[1],calma)
            G['punho_d']=G['mao_d']; G['arma_d']=eixo((0,1,0),-6)@X(inc)
        return f
    def espada(calma,inc):   # correndo: a lâmina fica baixa e para trás, sem chicotear
        def f(k,G,pai,o): aponta(G,'braco_d',(-.42,.42,-.9),calma); aponta(G,'mao_d',(-.22,.12,-1),calma); G['punho_d']=G['mao_d']; G['arma_d']=mistura(G['punho_d'],eixo((0,0,1),14)@X(inc),calma)
        return f
    def golpe_haste(ini,alvo,volta,t):   # a haste vai de ini a alvo (graus para a frente) no instante t
        def f(k,G,pai,o): G['arma_d']=X(float(suave(k,(0,ini),(t*.55,ini-22),(t,alvo),(min(.95,t+.28),alvo-4),(1,volta))))
        return f
    def arco_(k,G,pai,o):   # atirar com o arco: vira de lado, puxa até o rosto, solta e a mão voa para trás
        e=suave(k,(0,0),(.13,1),(.74,1),(1,0)); pu=suave(k,(0,0),(.10,.25),(.34,1),(.40,1),(.44,1.35),(.70,1.2),(1,0)); b=float(e)
        for o_,g in(('quadril',-14),('tronco',-34),('peito',-56)): G[o_]=mistura(G[o_],eixo((0,0,1),g)@eixo((0,1,0),2),b)
        G['pescoco']=mistura(G['pescoco'],eixo((0,0,1),-16),b); G['cabeca']=mistura(G['cabeca'],eixo((0,1,0),-5)@eixo((0,0,1),-3),b); G['ombro_e']=mistura(G['ombro_e'],G['peito']@eixo((0,1,0),-6),b); G['ombro_d']=mistura(G['ombro_d'],G['peito']@eixo((0,0,1),10*float(pu)),b)
        rec=float(suave(k,(.40,0),(.45,1),(.7,0))); aponta(G,'braco_e',(.10,-1,.06+.10*rec),b); aponta(G,'mao_e',(.03,-1,.05+.16*rec),b); filhos(G,'e'); p=float(min(pu,1.4))
        aponta(G,'braco_d',np.array([.30,-.85,-.10])*(1-min(p,1))+np.array([-.62,.62,.10])*min(p,1)+np.array([-.2,.5,-.1])*max(0,p-1),b); aponta(G,'mao_d',np.array([.35,-1,.18])*(1-min(p,1))+np.array([.50,-.95,.14])*min(p,1)+np.array([-.3,.9,.9])*max(0,p-1),b); filhos(G,'d')
    def fincar(k,G,pai,o):   # estocada: a ponta sempre para a frente
        e=float(suave(k,(0,0),(.12,1),(.75,1),(1,0))); G['arma_d']=mistura(G['punho_d'],X(88),e)
    M=lambda clip,t0=0.,t1=None,rep=0,extra=None,vel=1.,fase=0.,chao=True: (((lambda D:(min(t1 or D,D)-t0)/vel))(fonte(clip).dur(clip)),rep,0,lambda: passar(ossos,clip,t0,t1,30,bool(rep),fase,((min(t1 or 99,fonte(clip).dur(clip))-t0)/vel),chao,extra)[1])
    fj,fs=passada('Jog_Fwd_Loop')[1],passada('Sprint_Loop')[1]; L={}
    hc=((-.35,-.25,-1),(-.12,-1,.05))   # braço que carrega a haste correndo
    L['idle']=M('Idle_Loop',rep=1); L['idle_e']=M('Sword_Idle',rep=1,vel=.8); L['idle_h']=M('Idle_Loop',rep=1,extra=haste(4,.75,((-.62,-.25,-1),(-.25,-.72,-.35)))); L['idle_escudo']=M('Idle_Shield_Loop',rep=1); L['espera']=M('Idle_FoldArms_Loop',rep=1); L['espera2']=M('Idle_No_Loop',rep=1)
    for suf,ex in(('',(None,None,None)),('_e',(None,espada(.45,76),espada(.62,80))),('_h',(haste(8,.7,((-.5,-.1,-1),(-.2,-.8,-.4))),haste(38,.72,hc),haste(52,.8,hc)))):
        L['walk'+suf]=M('Walk_Loop',rep=1,extra=ex[0]); L['trote'+suf]=M('Jog_Fwd_Loop',rep=1,extra=ex[1],fase=fj); L['run'+suf]=M('Sprint_Loop',rep=1,extra=ex[2],fase=fs)
    L['attack']=M('Sword_Attack',.20,1.12); L['attack_2']=M('Sword_Regular_A',.05,.43); L['attack_3']=M('Sword_Regular_B',.08,.53)
    L['golpe_giro']=M('Sword_Regular_C',.12,1.5); L['golpe_pesado']=M('Sword_Heavy_Combo',2.05,3.9); L['golpe_corte']=M('Sword_Heavy_Combo',1.05,2.05); L['golpe_investida']=M('Sword_Dash',.06,1.3); L['bloqueio']=M('Sword_Block'); L['escudada']=M('Shield_OneShot'); L['investida_escudo']=M('Shield_Dash')
    L['attack_soco']=M('Punch_Cross',.13,.85); L['attack_soco_2']=M('Punch_Jab',.1,.7); L['attack_soco_3']=M('Melee_Hook',.1,.47); L['attack_garras']=M('Zombie_Scratch',.36,1.3)
    L['attack_lanca']=M('Punch_Cross',.10,.9,extra=fincar); L['attack_lanca_2']=M('Sword_Attack',.22,1.1,extra=golpe_haste(-20,96,8,.26))
    L['attack_cajado']=M('OverhandThrow',.14,1.05,extra=golpe_haste(-8,64,6,.30)); L['attack_cajado_2']=M('Spell_Simple_Shoot',0,.5,extra=haste(4)); L['attack_cajado_3']=M('Sword_Regular_A',.05,.43,extra=golpe_haste(10,40,-10,.5)); L['conjurar']=M('Spell_Simple_Idle_Loop',rep=1,extra=haste(4))
    L['attack_arco']=M('Punch_Jab',0,.87,extra=arco_)
    L['hurt']=M('Hit_Chest'); L['hurt_2']=M('Hit_Head'); L['death']=M('Death01',.12,1.75,vel=1.5); L['rolar']=M('Roll'); L['salto']=M('NinjaJump_Start')
    L['falando']=M('Idle_Talking_Loop',rep=1); L['dancando']=M('Dance_Loop',rep=1); L['rachando']=M('TreeChopping_Loop',rep=1); L['colhendo']=M('Farm_Harvest',rep=1); L['zumbi']=M('Zombie_Walk_Fwd_Loop',rep=1); L['regando']=M('Farm_Watering',rep=1); L['plantando']=M('Farm_PlantSeed',rep=1)
    return L
def passos(ossos):   # m/s de cada passo, no tamanho do nosso corpo
    _,J=cadeia(ossos); F=fonte('Walk_Loop'); e=(J['quadril'][2]-J['tornozelo_e'][2])/(F.P0['pelvis'][2]-F.P0['foot_l'][2]); return {n:round(float(abs(passada(c)[0])*e),2) for n,c in(('walk','Walk_Loop'),('trote','Jog_Fwd_Loop'),('run','Sprint_Loop'))}
# ---------- MONSTROS DE DUAS PERNAS (família "humano", corpo atarracado e poucos ossos): os mesmos movimentos gravados, juntando peito, pescoço, ombro e punho
DE={'quadril':'quadril','tronco':'peito','cabeca':'cabeca','braco_d':'braco_d','braco_e':'braco_e','mao_d':'mao_d','mao_e':'mao_e','arma_d':'arma_d','arma_e':'arma_e','perna_d':'perna_d','perna_e':'perna_e','pe_d':'pe_d','pe_e':'pe_e'}
n_golpe=lambda n: n.startswith(('attack','golpe'))
def monstros(gente,ossos,velhas,L):   # velhas = animações antigas da família: de lá vêm capa, cauda, asas e boca
    pg,Jg=cadeia(gente); og=[o[0] for o in gente]; pm,Jm=cadeia(ossos); om=[o[0] for o in ossos]; hg,hm=Jg['quadril'][2],Jm['quadril'][2]
    def rot(v): return eixo((0,0,1),v[2])@eixo((0,1,0),v[1])@eixo((1,0,0),v[0])
    def chao(P,G): return min((P['pe_'+l]+G['pe_'+l]@np.array([0,y,-Jm['pe_e'][2]]))[2] for l in 'de' for y in(.05,-.13))
    def passa(nome,base,larga=0.,curva=0.,cai=False):
        dur,rep,_,q=L[nome]
        def f():
            R=[]; Q=q(); N=len(Q)-1
            for i,d in enumerate(Q):
                G={'raiz':np.eye(3)}
                for o in og[1:]: G[o]=G[pg[o]]@d[o]
                Pg=fk(G,pg,Jg,og,np.asarray(d['@'],float)); voo=max(0,min(min((Pg['tornozelo_'+l]+G['tornozelo_'+l]@np.array([0,.05,-Jg['tornozelo_e'][2]]))[2],(Pg['dedos_'+l]+G['dedos_'+l]@np.array([0,-.075,-Jg['dedos_e'][2]]))[2]) for l in 'de'))
                H={'raiz':np.eye(3)}; ex=velhas[base][3](i/N) if base else {}
                for o in om[1:]:
                    if o in DE: H[o]=G[DE[o]].copy()
                    else: H[o]=H[pm[o]]@rot(ex.get(o,(0,0,0)))
                if cai is False and n_golpe(nome): a_=mistura(H['quadril'],H['tronco'],.58); H['cabeca']=mistura(H['cabeca'],a_,.25); H['tronco']=a_
                if curva:   # corcunda e braços pendurados: jeito de bicho
                    H['tronco']=eixo((1,0,0),curva)@H['tronco']; H['cabeca']=eixo((1,0,0),curva*.25)@H['cabeca']
                    for o in('asa_d','asa_e','ponta_d','ponta_e'):
                        if o in H: H[o]=H['tronco']@rot(ex.get(o,(0,0,0)))
                if not cai and base: v=ex.get('capa',(6,0,0)); H['capa']=mistura(np.eye(3),H['tronco'],.3)@rot((v[0]*.55+4*math.sin(12.566*i/N),v[1],v[2]+3*math.sin(6.283*i/N)))   # a capa cai pelo peso, não acompanha o corpo dobrado
                H['mandibula']=H['cabeca']@rot(ex.get('mandibula',(3+3*math.sin(6.283*i/N),0,0)))
                if larga:
                    for l,s in(('d',1),('e',-1)):
                        for o in('braco_','mao_','arma_'): H[o+l]=eixo((0,1,0),s*larga)@H[o+l]
                P=fk(H,pm,Jm,om); a=np.asarray(d['@'],float)*hm/hg; k=i/N
                a[2]=voo*hm/hg-chao(P,H) if not cai else max(-hm+.17,min(voo*hm/hg-chao(P,H),a[2]) if k<.25 else a[2])
                r={'@':a}
                for o in om[1:]: r[o]=H[pm[o]].T@H[o]
                R.append(r)
            return R
        return (dur,rep,0,f)
    B={}
    for n,b in(('idle','idle'),('idle_e','idle'),('walk','walk'),('trote','run'),('run','run')): B[n]=passa(n,b,9,{'trote':4,'run':3}.get(n,7))
    for n in('attack','attack_2','attack_3','attack_soco','attack_soco_2','attack_soco_3','attack_garras','attack_lanca','attack_lanca_2','attack_cajado','attack_cajado_2','attack_cajado_3','golpe_giro','golpe_pesado','hurt','hurt_2'): B[n]=passa(n,'idle',5,4)
    B['attack_garras_2']=B['attack_soco_3']; B['death']=passa('death',None,cai=True); B['zumbi']=passa('zumbi','walk',3)
    return B
