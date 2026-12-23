# QUEM VESTE O QUÊ: a receita da armadura de cada herói (peças em armadura.py). Quem não está na lista e luta ganha um conjunto tirado das cores da própria ficha.
import re
A=lambda c:('aco',c)
O_='#d9a441'
CONJ={
 'CHR_HEROI_ESPADACHIM_AZUL_v06':dict(tipo='placa',metal=A('#dfe5f0'),friso=O_,tecido='#2b58b8',emblema='losango',gema='#58c8ff',simbolo='torre',capa='#2b58b8',forro='#16306c',pelo='#f2f0ea',ombro=1.32,crista=True,sobe=.5,penacho='#2f66d0'),
 'CHR_HEROI_ESPADACHIM_VERMELHO_v06':dict(tipo='placa',metal=A('#6a6470'),friso='#d08a34',tecido='#b8261e',emblema='sol',gema='#ff6a28',simbolo='estrela',capa='#a8201c',forro='#4a1010',pelo='#4a342a',ombro=1.36,espinho=3,sobe=.7,rasgo=.10,pontas='w'),
 'CHR_HEROI_ESPADACHIM_v06':dict(tipo='placa',metal=A('#b9c2ce'),friso='#a8804a',tecido='#3f7f58',emblema='losango',simbolo='cruz',ombro=1.08,lames=1,sobe=.1,tab=.38,pontas='reto'),
 'CHR_HEROI_TANK_v06':dict(tipo='placa',metal=A('#a9b8cc'),friso=O_,tecido='#a8281f',emblema='leao',simbolo='cruz',capa='#a8281f',pelo='#8a6a48',ombro=1.45,lames=3,crista=True,sobe=.3),
 'CHR_HEROI_BERSERKER_v06':dict(tipo='couro',metal=A('#7a7078'),couro='#5a3426',friso='#c88a3a',tecido='#8a231c',mombro=A('#8a828a'),ombro=1.3,sobe=.8,espinho=3,lames=2,pelo='#3a2a24',capa='#7a1f1a',rasgo=.14,capa_z=.45,tab=.42,simbolo=None,bolsas=1),
 'CHR_HEROI_ASSASSINO_NV7_v06':dict(tipo='couro',metal=A('#5a5464'),couro='#3a2c34',friso='#b8a0a0',tecido='#a8202a',mombro=A('#5f586c'),ombro=1.08,sobe=.9,espinho=1,lames=3,facas=4,manto='#8f1a24',capa='#8f1a24',forro='#2a0c12',rasgo=.16,capa_z=.30,tab=.46,bolsas=2),
 'CHR_HEROI_ROGUE_v06':dict(tipo='couro',metal=A('#9aa4b4'),couro='#7a4a2a',friso='#d8a848',tecido='#c8702a',ombro=1.0,lames=3,facas=3,bolsas=3,tab=.34,manto='#c8702a',comp=.34),
 'CHR_HEROI_ARQUEIRO_VERMELHO_v06':dict(tipo='couro',metal=A('#4a4450'),couro='#5a2a26',friso='#e0a03c',tecido='#a82c22',mombro=A('#4f4858'),ombro=1.12,sobe=.8,lames=3,gema='#ffb03c',tab=.48,simbolo='gota',bolsas=2,lapela='#a82c22'),
 'CHR_HEROI_ARQUEIRO_VERDE_v06':dict(tipo='couro',metal=A('#a8b0b4'),couro='#6b4a2c',friso='#d8b050',tecido='#2f7a44',ombro=1.05,lames=3,manto='#2f7a44',capa='#2a6a3c',forro='#17351f',capa_z=.28,bolsas=2,tab=.40,simbolo='folha',lapela='#2f7a44'),
 'CHR_HEROI_ARCHER_v06':dict(tipo='couro',metal=A('#9aa0a8'),couro='#6a4228',friso='#c89a4a',tecido='#3d5a9a',ombro=.95,lames=2,ombros='e',bolsas=3,lapela='#3d5a9a',comp=.36),
 'CHR_HEROI_SOBREVIVENTE_v06':dict(tipo='couro',metal=A('#8a8f94'),couro='#5a452f',friso='#b88a4a',tecido='#4a6a4a',ombro=1.0,lames=2,ombros='d',facas=2,frascos=2,bolsas=4,pelo='#6a5440',comp=.46),
 'CHR_HEROI_VIBORA_COBRA_v06':dict(tipo='couro',metal=A('#4a8a5c'),couro='#2f4a3a',friso='#c8d060',tecido='#5a3a8a',mombro=('escama','#4f9a62'),ombro=1.16,sobe=.7,lames=4,espinho=2,frascos=4,capa='#4a2f78',forro='#1f1238',capa_z=.32,rasgo=.10,tab=.44,simbolo='lua',gema='#b8f048',bolsas=2),
 'CHR_HEROI_MAGO_ROXO_v06':dict(tipo='pano',metal=A('#8a7ab0'),friso=O_,tecido='#3f2a7c',tecido2='#5a3aa4',estola='#231648',manto='#3f2a7c',simbolo='estrela',gema='#c070ff',capa='#341f6c',forro='#7a3ac0',ombro=1.0,sobe=1.1,couro='#4a3020'),
 'CHR_HEROI_MAGO_VERMELHO_v06':dict(tipo='pano',metal=A('#b8783a'),friso=O_,tecido='#8a231c',tecido2='#b83a22',estola='#3a1414',manto='#a02c1c',simbolo='gota',gema='#ff7a28',capa='#8a231c',forro='#e07a2a',ombro=1.0,sobe=1.0,couro='#4a2a1a',pontas_m=10),
 'CHR_HEROI_ICE_MAGE_v06':dict(tipo='pano',metal=A('#a8c4e0'),friso='#c8d8ec',tecido='#2b4a94',tecido2='#4a78c4',estola='#e6eef8',manto='#dfeaf6',simbolo='estrela',gema='#7ae0ff',pelo='#f0f4fa',ombro=.92,sobe=1.2,couro='#4a4a68',camadas=1,ficha=dict(cabelo=('longo','#d8602c'))),
 'CHR_HEROI_CURANDEIRO_v06':dict(tipo='pano',metal=A('#e6d8b0'),friso=O_,tecido='#e9e4d8',tecido2='#f4f0e6',estola='#b8302c',manto='#f0ebe0',simbolo='cruz',gema='#ffd860',capa='#b8302c',forro='#5a1616',ombro=.95,sobe=.6,couro='#6a4428'),
 'CHR_HEROI_HEALER_v06':dict(tipo='pano',metal=A('#a8c0a0'),friso='#d0a850',tecido='#24614a',tecido2='#3a8a64',estola='#e6e0c8',manto='#24614a',simbolo='folha',gema='#8af070',camadas=2,couro='#5a4028'),
 'CHR_HEROI_DRUIDA_GALHOS_v06':dict(tipo='pano',metal=('cabo','#7a5634'),friso='#a8763a',tecido='#3c5a2c',tecido2='#5a7a3a',estola='#7a4a2a',manto='#6a4a2c',simbolo='folha',gema='#8af050',pelo='#7a5a3c',ombro=1.0,sobe=1.3,capa='#3a4f28',forro='#1c2814',rasgo=.12,pontas_m=12,couro='#5a3a20'),
 'CHR_HEROI_BRUXO_v06':dict(tipo='pano',metal=A('#5a4a70'),friso='#a8b050',tecido='#3a2450',tecido2='#6a7438',estola='#2a1a38',manto='#4a2c6a',simbolo='lua',gema='#d050f0',capa='#3a2450',forro='#8a3ab0',rasgo=.14,ombro=1.0,sobe=1.4,espinho=2,couro='#3a2a24',pontas_m=12)}
BRUTO=re.compile(r'^CHR_|GUARD|FIGHTER|KNIGHT|BANDIDO|CARCEREIRO|MALGRATH')
def de(i,p):
    if i in CONJ: return CONJ[i]
    if p.get('nu') or p.get('ossos_') or p.get('cab') in('zumbi','kobold','lagarto','demonio') or re.search(r'ALIEN|ASTRONAUT|BUSINESS',i): return None
    if not BRUTO.search(i) or re.search(r'FARMER|FISHER|LUMBER|MESTRE|DESARMADO',i): return povo(i,p)
    if 'SAMURAI' in i: p={**p,'peito':p.get('peito') or '#8a2c24','ombreira':p.get('ombreira') or '#8a2c24'}
    from real import C,mix
    c=p.get('capa') or p.get('cachecol') or p.get('frente') or p.get('roupa') or '#7a3a2c'; e=1.0+.03*(sum(map(ord,i))%6)
    if p.get('saia'): return dict(tipo='pano',metal=A(mix(p['saia'],'#b0b0b8',.6)),friso=O_,tecido=p['saia'],tecido2=mix(p['saia'],'#ffffff',.18),estola=p.get('frente') or '#e4d8bc',manto=p.get('roupa') or p['saia'],camadas=1,capa=p.get('capa'),forro=mix(p.get('capa') or '#333333','#101018',.5),simbolo=['estrela','lua','cruz','gota','folha'][sum(map(ord,i))%5])
    if p.get('ombreira') and p.get('peito'): return dict(tipo='placa',metal=A(mix(p['peito'],'#b8bec8',.45)),friso=O_ if len(i)%3 else '#a07848',tecido=c,capa=p.get('capa'),forro=mix(c,'#101018',.6),ombro=e,crista=len(i)%2==0,sobe=.3,emblema=['losango','sol','leao'][sum(map(ord,i))%3],simbolo=['torre','cruz','estrela'][len(i)%3],lames=2)
    b=p.get('colete') or p.get('peito') or '#6a4630'; return dict(tipo='couro',metal=A('#9098a4'),couro=mix(b,'#5a3a24',.6),friso='#c89a4a',tecido=c,ombro=.95+.02*(len(i)%5),lames=3,capa=p.get('capa'),forro=mix(c,'#101018',.6),capa_z=.32,bolsas=2+len(i)%2,lapela=c if len(i)%2 else None,facas=3 if 'ROGUE' in i or 'ASSAS' in i else 0,tab=.36 if len(i)%3==0 else None,comp=.36)
def povo(i,p):   # roupa de quem trabalha, reza, dança ou manda: túnica, colete, avental, botas; nobre e mago com barra dourada
    import random; from real import mix
    b=re.sub(r'_(IDLE|WALK|PRAY|SPEECH|INSIDE|OUTSIDE|TAKING|LEAVING|KNIFE|TANS|FEATHER|SPINS|FORJA|ORDENS|NO_SADOW|ARREMESSA|OLHANDO|ACENANDO|ESPANTADO)(?=_)','',i); r=random.Random(b); R=p.get('roupa') or r.choice(['#8a5a34','#5a6a7a','#6a7040','#8a4030','#7a6a50'])
    rico=re.search(r'NOB|ARISTOC|GUEST|LIDER|MASTER|MAGO|MAGIC|PRIEST|HOST|MORPHEIA',i); monge=re.search(r'CAP_MON|PUPIL',i)
    if p.get('saia') or monge or (rico and re.search(r'LIDER|MASTER|MAGO|MAGIC|PRIEST|MORPHEIA',i)):
        t=p.get('saia') or R; return dict(tipo='pano',metal=A('#b8b0a0'),friso=O_ if rico or not monge else '#a88a5a',tecido=t,tecido2=mix(t,'#ffffff',.14),estola=p.get('frente') or r.choice(['#e4d8bc','#8a3026','#2f4a62','#c79a3e']),manto=R,camadas=1,manto_c=.13,pontas_m=0 if monge else 7,capa=p.get('capa'),forro=mix(p.get('capa') or '#333333','#101018',.5),gola=.06,abre=.13 if monge else .16,manga=.06,simbolo=r.choice(['estrela','lua','cruz','gota','folha']) if rico or monge else None,pontas='reto' if monge else 'v',bolsas=1,joia=bool(rico),bordado=bool(rico))
    from gente_real import cor; R=cor(R,.80,.98)
    v=p.get('colete') or p.get('peito') or r.choice(['#6a4228','#4f4438','#7a5230','#3f4a3a','#7a3a2a'])
    return dict(tipo='povo',metal=A('#9098a4'),friso='#c89a4a' if rico else '#a8844a',tecido=R,couro=v,camisa=p.get('manga') or r.choice(['#e2d6ba','#d2c3a0','#cfc6b8','#dccfb0']),avental=p.get('avental') or (None if r.random()<.6 else r.choice(['#d8cba8','#b8a07a','#8a5a3a'])),lenco=p.get('cachecol') or p.get('faixa') or p.get('gola') or (r.choice(['#a83e2a','#c08a34','#3f6078','#6f7c3c']) if r.random()<.45 else None),capa=p.get('capa'),forro=mix(R,'#101018',.6),bolsas=r.choice([1,2,3]),longa=None,barra=p.get('barra') or r.choice(['#d8b56a','#e6dcc0','#b5532e','#3f6078','#7c8a46']),baixo=p.get('manga') or r.choice(['#e2d6ba','#d2c3a0','#cfc6b8']))
