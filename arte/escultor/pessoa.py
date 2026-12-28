"""Gente do Ferrovento: um corpo com anatomia real e, por cima, peças de vestir que se combinam (3 linhas x 6 conjuntos x cabeça, peito e pés),
cabelos, barba, capa, avental. Todas dividem o mesmo esqueleto; cada peça sai num arquivo leve próprio.
uso: pessoa.py <raiz do jogo> <peça,peça|todos|esqueleto> [textura]   ->  modelos/gente/<peça>.glb + texturas/c/gente_<peça>_*.webp"""
import os; os.environ.setdefault('LIMPO', '1')   # pintura de herói (0 = mundo sujo da 4.0)
from monstros import *
import heroi, time, subprocess; from motor import _uniao; from corpo import _base
PELE = 1.   # marca da pele na cor do vértice (alfa 1); parte que muda com o nível usa 0..0.45
F_ = 'abcdef'
# ---------------------------------------------------------------- paletas: metal, metal 2, filete, pano, pano de destaque, couro, brilho
def _t(m, m2, o, p, p2, c, l=None): return dict(m=m, m2=m2, o=o, p=p, p2=p2, c=c, l=l)
TEMA = dict(
    placa=dict(a=_t('#8f9db0', '#6d7b90', '#d6a44a', '#2b3550', '#b32a2e', '#6b3f24'), b=_t('#a08a5c', '#6e6a4a', '#d9ab45', '#2f4a2c', '#476a38', '#6e4526'), c=_t('#7a6a5c', '#5a4a40', '#d8c49a', '#4a3020', '#a8562a', '#5e3820'),
               d=_t('#4a4350', '#332d3a', '#c4622a', '#2a1c26', '#7c2616', '#3a2420', '#ff7a2c'), e=_t('#a9bdd8', '#6f8fc0', '#e6d9a0', '#22386e', '#284c84', '#33406a', '#8fd8ff'), f=_t('#e3d6b0', '#d9a63a', '#f0c050', '#5a1428', '#701828', '#6b3520', '#ff5a6a')),
    couro=dict(a=_t('#8f9db0', '#6d7b90', '#d6a44a', '#6a5a44', '#8a5a34', '#7a4a28'), b=_t('#a9b4c0', '#7f8c9c', '#d9ab45', '#4a5136', '#3a5a3a', '#6a4128'), c=_t('#7a6a5c', '#5a4a40', '#d8c49a', '#5a3a26', '#a8562a', '#8a5a34'),
               d=_t('#4a4350', '#332d3a', '#c4622a', '#2a2030', '#742818', '#4a2a2a', '#ff7a2c'), e=_t('#a9bdd8', '#6f8fc0', '#d8dcec', '#28407a', '#284c84', '#33508a', '#8fd8ff'), f=_t('#e3d6b0', '#d9a63a', '#f0c050', '#3a1c22', '#701828', '#8a2c2c', '#ff5a6a')),
    pano=dict(a=_t('#b08a4a', '#8a6a3a', '#d6a44a', '#6e6248', '#8a683c', '#6b3f24'), b=_t('#8fa0a8', '#6a7a82', '#d9ab45', '#24505a', '#2b7a76', '#6b4426'), c=_t('#7a6a5c', '#5a4a40', '#d8c49a', '#4a6a30', '#66782e', '#74481f'),
              d=_t('#4a4350', '#332d3a', '#d8782c', '#7a1f1a', '#883016', '#3a2420', '#ff8a30'), e=_t('#8f86c0', '#5a5090', '#d9ccf0', '#3a2a78', '#48327e', '#2f2850', '#c0a0ff'), f=_t('#e3d6b0', '#d9a63a', '#f0c050', '#cfc4a8', '#8a1c30', '#8a5424', '#ffdc80')))
def um(d): return lambda P: {k: np.full(len(P), v) for k, v in d.items()}
def M3(s): return np.array((s, 1., 1.))
class Pessoa(Molde):
    GRADE = .006
    CORPO = dict(alvos={MC_ + 'caucasian-male-young': 1, MC_ + 'universal-male-young-maxmuscle-averageweight': .55, MC_ + 'universal-male-young-averagemuscle-averageweight': .45, 'torso/torso-vshape-incr': .45, 'torso/torso-muscle-dorsi-incr': .3, 'eyes/l-eye-scale-incr': .8, 'eyes/r-eye-scale-incr': .8, 'eyes/l-eye-height2-incr': .35, 'eyes/r-eye-height2-incr': .35, 'chin/chin-width-incr': .35, 'chin/chin-prominent-incr': .35, 'chin/chin-bones-incr': .4, 'neck/neck-scale-horiz-incr': .5, 'eyebrows/eyebrows-angle-down': .5, 'nose/nose-scale-horiz-decr': .3}, pose={'spine02': [(2, X_)]}, escala={'head': (1.05, 1.05), 'clavicle.L': (1.05, 1.07), 'shoulder01.L': (1.08, 1.06), 'wrist.L': (1.08, 1.06), 'upperarm01.L': (1.05, 1.), 'upperarm02.L': (1.05, 1.), 'lowerarm01.L': (1.07, 1.), 'lowerarm02.L': (1.07, 1.)}, alt=1.86, nitido=.4, punho={'.L': 58, '.R': 74})
    @classmethod
    def panos(K, c, O):
        z = c.J['upperleg01.L'][0][2] + .07; y = c.J['root'][0][1] - .02; K.zq, K.yq = z, y; a, t = fios('saia', 'quadril', aneis(0, y, z, .14, .185, .155, 8, 3, 1.55)); p = np.array(c.J['spine01'][1]); K.cp = p
        b, u = fios('capa', 'peito', [[(x * (1 + .22 * k), p[1] + .150 + .045 * k, p[2] - .02 - .31 * k) for k in range(5)] for x in (-.14, 0, .14)]); return a | b, [t, u]
class Kit:
    """Atalhos do corpo para quem costura."""
    def __init__(k):
        k.V, k.c, k.O = Pessoa.veste(); V = k.V; V.chapa = lambda g, fora, rec, bb=None, osso=None, **a: casca(g, (lambda P: V.f(P) - (fora(P) if callable(fora) else fora)), rec, bb or V.bb, osso=osso or V.W, cheia=True, **a); k.J = V.J; k.zq, k.yq, k.cp = Pessoa.zq, Pessoa.yq, Pessoa.cp; pick = lambda n: {b: o for b, o in k.O.items() if b.startswith(n)}
        k.WS = comperna(peso_fios(pick('saia'), 'quadril', k.zq, .06), k.zq, k.yq, .35); k.WC = peso_fios(pick('capa'), 'peito', k.cp[2] - .02, .06); k.H = V.cc; k.nk = V.J['neck01'][0]; k.b0 = V.J['spine04'][0][2] + .02; k.ch = V.J['spine02'][1]; k.ey = V.J['eye.L'][0]
        k.sb = V.parte('braco', 'antebraco', 'mao', corte=.4, e=-.10); k.sbc = V.parte('braco', 'antebraco', 'mao', 'coxa', corte=.4, e=-.10)
    # ------------------------------------------------ camadas de baixo
    def camisa(k, cor, folga=.007, alto=.005, gola=.110, ate=None, partes=('coluna', 'peito', 'clavicula', 'antebraco', 'braco', 'quadril'), tr=1500, **a):
        g = G('pano', cor, k=0, res=.0085, dir=(.2, .1, 1), sujo=.7, **a); g.alvo = tr; V = k.V; pa = V.parte(*partes, corte=.45, e=.12); V.chapa(g, lambda P: folga + alto * fluxo(P, (.1, 0, 1), .030, .25, 4), lambda P: np.maximum.reduce([pa(P), k.zq - .10 - P[:, 2], gola - np.linalg.norm((P - k.nk - (0, -.03, .05)) * (1, 1, .62), axis=1)]), None, t=.005, borda=0); return g
    def malha(k, cor='#777572', ate=.96, saia=True, tr=1300):
        V = k.V; g = G('malha', cor, k=0, res=.0076, sujo=.8); g.alvo = tr; yq, zq = k.yq, k.zq
        for l in ('.L', '.R'): a, q = V.osso('braco' + l); V.chapa(g, .013, V.trecho(a, q, -.35, ate, .12)[0], (np.minimum(a, q) - .16, np.maximum(a, q) + .16), t=.0045, borda=0)
        if saia:
            def d(P): th = np.arctan2(P[:, 0], -(P[:, 1] - yq)); h = np.clip((zq + .02 - P[:, 2]) / .30, 0, 1.2); R = 1 + .20 * h + .04 * h * np.sin(th * 12 + 1); return (np.hypot(P[:, 0] / (.178 * R), (P[:, 1] - yq) / (.148 * R)) - 1) * .14
            casca(g, d, lambda P: np.maximum(P[:, 2] - zq - .03, zq - .25 + .03 * np.sin(np.arctan2(P[:, 0], P[:, 1] - yq) * 9) - P[:, 2]), ((-.29, yq - .26, zq - .32), (.29, yq + .26, zq + .05)), t=.0050, borda=0, osso=k.WS)
        return g
    def maos(k, cor=None, fora=.0045, tr=700, mat='couro'):
        g = G(mat if cor else 'pele', cor or '#a87a5e', k=0, res=.0052, gasto=.8, sujo=.5); g.alvo = tr; V = k.V
        if not cor: g.tinge = PELE
        for l in ('.L', '.R'): V.chapa(g, fora if cor else -.003, V.parte('mao' + l, corte=.4, e=.08), (V.osso('mao' + l)[0] - .22, V.osso('mao' + l)[0] + .22), t=.0032, borda=0)
        return g
    def sino(k, g, z0, z1, a0, a1, amp, n, sem, cor=None, solta=.05, abre=None, t=.0052, osso=None):
        """Saia inteira em sino; abre = meio ângulo aberto na frente."""
        yq = k.yq; solta *= .15
        def d(P): th = np.arctan2(P[:, 0], -(P[:, 1] - yq)); q = np.clip((z0 - P[:, 2]) / (z0 - z1), 0, 1.1); R = a0 + (a1 - a0) * q ** 1.15 + amp * (.25 + .75 * q) * (np.sin(th * n + sem + 1.2 * np.sin(q * 2 + sem)) + .4 * np.sin(th * n * 2 + sem * 2)); return (np.hypot(P[:, 0], (P[:, 1] - yq) * 1.12) - R) * .86
        def rc(P):
            th = np.arctan2(P[:, 0], P[:, 1] - yq); r = np.maximum(P[:, 2] - z0, z1 + solta * (ruido(np.column_stack((th * 4, 0 * th, 0 * th + sem)), 5) + np.abs(ruido(np.column_stack((th * 17, 0 * th, P[:, 2] * 3)), 6))) - P[:, 2])
            if abre: t2 = np.abs(np.arctan2(P[:, 0], -(P[:, 1] - yq))); q = np.clip((z0 - P[:, 2]) / (z0 - z1), 0, 1); r = np.maximum(r, (abre * (.35 + q) - t2) * .2)
            return r
        m = a1 + amp * 1.6 + .02; return casca(g, d, rc, ((-m, yq - m, z1 - .08), (m, yq + m, z0 + .01)), t=t, borda=0, osso=osso or k.WS, cor=cor)
    # ------------------------------------------------ metal
    def couraca(k, T, f, tr=1500):
        V, yq, b0, ch, nk = k.V, k.yq, k.b0, k.ch, k.nk; p = G('aco', T['m'], k=0, res=.0056, gasto=.9, folheado=np.array(hexa(T['o']))); p.alvo = tr; q_ = dict(a=.012, b=.008, c=.006, d=.020, e=.014, f=.010)[f]; fi = f in 'aef'
        V.chapa(p, lambda P: .024 + q_ * np.exp(-(P[:, 0] / .024) ** 2) * (P[:, 1] < yq) * sst(b0, b0 + .1, P[:, 2]), lambda P: np.maximum.reduce([k.sb(P), b0 - .05 * np.exp(-(P[:, 0] / .06) ** 2) * (P[:, 1] < yq) - P[:, 2], .110 - np.linalg.norm((P - nk - (0, -.03, .05)) * (1, 1, .62), axis=1), P[:, 2] - nk[2] - .005]), None, t=.0048, borda=.0075, alto=.0042,
            deco=(lambda P: filigrana('centro' if f != 'e' else 'trama', .0036 if f != 'e' else .0028, False)(P[:, 0] / .125, (P[:, 2] - ch[2] - .005) / .115, .125, .115) * (P[:, 1] < yq - .04) * sst(.128, .118, np.abs(P[:, 0])) * sst(.118, .108, np.abs(P[:, 2] - ch[2] - .005))) if fi else None)
        return p
    def barriga(k, g, T, n=3, tipo='ret'):
        for i in range(n): k.V.chapa(g, .026 - .002 * i, lambda P, z=k.b0 - .012 - .036 * i: np.maximum(np.abs(P[:, 2] - z + .022 * np.exp(-(P[:, 0] / .06) ** 2) * (P[:, 1] < k.yq)) - .026, k.sbc(P)), None, t=.0040, borda=.0048, alto=.003, cor=T['m'] if i % 2 else None)
    def escarcelas(k, g, T, n=4, tipo='gota', dc=True, larg=1., frente=True):
        for s_ in (1, -1):
            for (x, y), nn, lg in (((.205, 0), (1, -.1), .085), ((.118, -.150), (.45, -1), .058))[:2 if frente else 1]:
                for j in range(n): q = 1 + .045 * j; placa(g, (s_ * x * q, k.yq + y * q, k.zq - .020 - .058 * j), (s_ * nn[0], nn[1], .20), (lg - .003 * j) * larg, .040 if j < n - 1 else .062, curva=(.115, .3), quina=.10, tipo='ret' if j < n - 1 else tipo, osso=k.WS, cor=T['m'] if j % 2 else None, deco=filigrana('trama', .0020) if dc else None, borda=.005, alto=.003)
    def ombro_eixo(k, l):
        s_ = 1 if l == '.L' else -1; a, q = k.V.osso('braco' + l); ax = (q - a) / np.linalg.norm(q - a); up = np.array((.55 * s_, 0, .85)); up -= ax * (up @ ax); up /= np.linalg.norm(up); return s_, a, q, ax, up
    def ombreira(k, g, T, l, G_=1., n=4, tipo='ret', dc=True, quina=.06, folga=0., c2=None):
        s_, a, q, ax, up = k.ombro_eixo(l)
        for i in range(n):
            t = -.16 + .185 * i; nn = up * (1 - .05 * i) + ax * (-.45 + .16 * i); nn /= np.linalg.norm(nn); X, N = k.V.cola(a + (q - a) * t + nn * .1, .030 * G_ + folga + .006 * (n - 1 - i)); w = {'clavicula' + l: max(0, .7 - .25 * i), 'braco' + l: min(1, .3 + .25 * i)}
            placa(g, X[0], nn, (.122 - .006 * i) * G_, .052 * G_, curva=(.116 * G_, .14), quina=quina, cima=-ax, tipo=tipo if i in (0, n - 1) else 'ret', osso=um(w), borda=.0065, alto=.0042, t=.0046, cor=(c2 or T['m']) if i % 2 == 0 else None, deco=filigrana('trama', .0025) if dc else None)
        return s_, a, q, ax, up
    def bracal(k, g, T, l, dc=True, cot=True, fora=.012, mao=True, dedos=True):
        V, J = k.V, k.J; s_ = 1 if l == '.L' else -1; a, q = V.osso('antebraco' + l); rc, bb = V.trecho(a, q, .16, .96, .11); L_ = np.linalg.norm(q - a); d = (q - a) / L_
        V.chapa(g, lambda P: fora + .012 * sst(.35, .15, ((P - a) @ d) / L_) + .008 * sst(.85, .97, ((P - a) @ d) / L_), rc, bb, 'antebraco' + l, t=.0044, borda=.0060, alto=.0038, deco=(lambda P: filigrana('faixa', .0022, False)((P[:, 0] - a[0] - .55 * (q - a)[0]) / .035, (((P - a) @ d) / L_ - .55) * L_ / .06, .035, .06) * (np.abs(((P - a) @ d) / L_ - .55) * L_ < .059) * (np.abs(P[:, 0] - a[0] - .55 * (q - a)[0]) < .034)) if dc else None)
        if cot: X, N = V.cola(a + (s_ * .03, .12, .0), .030); placa(g, X[0], N[0], .048, .054, curva=(.052, .060), quina=.12, tipo='oval', osso='antebraco' + l, cor=T['m'], borda=.005, alto=.003); n = N[0] + (s_ * 1.2, 0, 0); n /= np.linalg.norm(n); X, N = V.cola(a + (s_ * .1, .02, 0), .034); placa(g, X[0], n, .044, .036, curva=(.08, .1), tipo='leque', osso='antebraco' + l, borda=.005, alto=.003)
        if mao:
            h1, h2 = J['wrist' + l][0], J['finger3-1' + l][0]; dh = J['finger2-1' + l][0] - J['finger5-1' + l][0]; nm = np.cross(h2 - h1, dh) * -s_; nm /= np.linalg.norm(nm); X, N = V.cola(.45 * h1 + .55 * h2 + nm * .05, .010); placa(g, X[0], N[0], .040, .038, curva=(.055, .1), tipo='leque', cima=tuple(h1 - h2), osso='mao' + l, borda=.004, alto=.0025)
            if dedos:
                for i in range(2, 6): a1, b1 = J[f'finger{i}-1{l}']; X, N = V.cola(.5 * (a1 + b1) + nm * .03, .004); placa(g, X[0], N[0], .0098, .5 * np.linalg.norm(b1 - a1) + .003, curva=(.012, .05), cima=tuple(a1 - b1), osso='mao' + l, borda=0, t=.0030)
    # ------------------------------------------------ couro, cintos, miudezas
    def cinto(k, g, T, dz=.04, al=.022, fo=.026, inc=0, cor=None): k.V.chapa(g, fo, lambda P: np.maximum(np.abs(P[:, 2] - k.zq - dz - P[:, 0] * math.tan(math.radians(inc))) - al, k.sb(P)), None, 'quadril', t=.0045, borda=.0034, alto=.002, cor=cor)
    def fivela(k, v, dz=.04, x=0., fo=.036, t=1.25, inc=0): X, N = k.V.cola((x, k.yq - .3, k.zq + dz), fo); heroi.fivela(v, X[0], rot(0, inc, 0), t=t)
    def bolsas(k, g, n=3, cor=None):
        yq, zq = k.yq, k.zq; g.caixa((-.205, yq - .055, zq - .055), (.032, .024, .042), .012, R=rot(0, 6, 55), osso=k.WS)
        if n > 1: g.caixa((.150, yq + .125, zq - .045), (.042, .024, .038), .012, R=rot(0, 0, 30), osso=k.WS)
        if n > 2: g.cap((-.140, yq + .125, zq - .01), (-.150, yq + .140, zq - .10), .021, .019, osso=k.WS, cor=cor)
    def bandoleira(k, g, lado=-1, larg=.021, fo=.038, cor=None):
        J = k.J; r = '.R' if lado < 0 else '.L'; o = '.L' if lado < 0 else '.R'; s = -lado; sh = J['shoulder01' + r][0]; hp = J['upperleg01' + o][0]; k.V.tira(g, [sh + (.01 * s, .12, .03), sh + (.045 * s, .0, .055), sh + (.075 * s, -.12, 0), J['spine02'][0] + (0, -.22, .0), hp + (.06 * s, -.10, .13), hp + (.09 * s, .06, .13)], larg, fo, t=.0042, borda=.0032, alto=.0018, cor=cor)
    def cachecol(k, g, cor, n=3, r=.112, e=.025, sobe=.024):
        for i in range(n): g.toro((0, k.nk[1] + .012 + .006 * i, k.nk[2] - .012 + sobe * (n - 1 - i)), r + .020 * i, e - .002 * i, R=rot(-14 + 5 * i, 4 * (-1) ** i, 0), osso='peito', achata=(1.12, .95), cor=H(cor, 1 + .15 * (i % 2)))
    def murca(k, g, cor=None, rx=.235, fo=.022):   # pelerine curta
        nk = k.nk; k.V.chapa(g, lambda P: fo + .008 * fluxo(P, (1, .2, .2), .03, .2, 5), lambda P: np.maximum(np.linalg.norm((P - nk - (0, .02, -.05)) / (rx, .20, .17), axis=1) * .15 - .15 + .012 * ruido(P * 22, 3), .078 - np.linalg.norm(P - nk - (0, -.03, .06), axis=1)), (nk - .36, nk + .30), t=.0052, borda=0, cor=cor)
    def peles(k, cor='#4a3a2a', comp=.05, rx=.26, rz=.15, lado=None, tr=1200):
        g = G('cabelo', cor, k=.0, res=.0100, dir=(0, .35, -1), sujo=.5); g.alvo = tr; nk = k.nk; V = k.V
        pelo(g, V, lambda P: np.maximum.reduce([np.linalg.norm((P - nk - (0 if lado is None else .15 * lado, .02, -.05)) / (rx, .22, rz), axis=1) * .2 - .2 + .03 * ruido(P * 9, 8), .095 - np.linalg.norm(P - nk - (0, -.035, .05), axis=1)]), (nk - (rx + .12, .34, .36), nk + (rx + .12, .34, .20)), comp); return g
    def gema(k, lz, g, p, n, r=.018, osso='peito', T=None):
        p = np.array(p, float); n = np.array(n, float); n /= np.linalg.norm(n); placa(g, p, n, r * 1.5, r * 1.8, curva=(.09, .12), tipo='oval', osso=osso, borda=.005, alto=.005, t=.0040, cor=T['o'] if T else None); lz.elip(tuple(p + n * .006), (r, r * .55, r * 1.25), osso=osso)
    def penas(k, g, p, d, n, comp, cores, osso, abre=30, eixo=(1, 0, 0), larg=.016):
        """Leque de penas a partir de p, apontando para d."""
        d = np.array(d, float); d /= np.linalg.norm(d); e = np.array(eixo, float); e /= np.linalg.norm(e); pn = np.cross(d, e)
        for i in range(n):
            a = math.radians((i / max(n - 1, 1) - .5) * 2 * abre); v = rotv(math.degrees(a), pn / np.linalg.norm(pn)) @ d; L_ = comp * (1 - .30 * abs(i / max(n - 1, 1) - .5) * 2); placa(g, np.array(p) + v * L_ * .5, pn + .001, larg, L_ * .52, curva=(larg * 1.6, .22), quina=.25, tipo='gota', cima=tuple(-v), osso=osso, cor=cores[i % len(cores)], borda=0, t=.0030)
    def chifre(k, g, pts, r0, r1, osso, cor=None):
        n = len(pts) - 1
        for i in range(n): g.cap(tuple(pts[i]), tuple(pts[i + 1]), r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n, osso=osso, cor=cor)
    def tabarda(k, t, larg=.080, comp=.58, cor=None, rasgo=.26, tras=True, sem=2, furos=.05, z=.01): pano(t, (0, k.yq - .185, k.zq + z), (0, -1, .06), larg, comp, dobras=.016, nd=4, abre=1.3, raio=.17, osso=k.WS, rasgo=rasgo, sem=sem, furos=furos, cor=cor); tras and pano(t, (0, k.yq + .172, k.zq + z), (0, 1, .06), larg * 1.25, comp * 1.03, dobras=.020, nd=5, abre=1.3, raio=.20, osso=k.WS, rasgo=rasgo + .02, sem=sem + 3, furos=furos, cor=H(cor or t.cor, .8))
def gp(mat, cor, tr, res=.0062, **a): g = G(mat, cor, k=a.pop('k', 0), res=res, **a); g.alvo = int(tr * 1.7); g.res = res * .86; return g
def metal(T, tr, c='m2', **a): return gp('aco', T[c], tr, gasto=1., folheado=np.array(hexa(T['o'])), **a)
def filete(T, tr): return gp('ouro', T['o'], tr, .0046, k=.002, gasto=1., sujo=.9)
def tinge(g, q=.32): g.tinge = q if q >= .3 else 0; return g   # só o pano de destaque muda de cor com o nível
def coroa_(k, v, lz, r=.108, z=.075, n=8, h=.075, lum=False, rx=1., ry=1.18):   # aro com pontas em volta da cabeça
    H_ = k.H; an = lambda P: (np.hypot((P[:, 0]) / rx, (P[:, 1] - H_[1] - .008) / ry) - r); casca(v, an, lambda P: np.abs(P[:, 2] - H_[2] - z) - .013, (H_ + (-.16, -.18, z - .04), H_ + (.16, .18, z + .04)), t=.0040, borda=.004, alto=.003, osso='cabeca')
    for i in range(n): a = i * T2 / n; L_ = h * (1 if i % 2 == 0 else .6); p = H_ + np.array((S(a) * r * rx, .008 - C(a) * r * ry, z + .008)); v.cap(tuple(p), tuple(p + np.array((S(a) * .16, -C(a) * .16, 1)) * L_), .0085, .0016, osso='cabeca'); (lz is not None and i % 2 == 0) and lz.elip(tuple(p + np.array((S(a), -C(a), -.7)) * .009), (.007, .007, .009), osso='cabeca')
# ================================================================ PEITOS
def peito_placa(k, f):
    T = TEMA['placa'][f]; V = k.V; v = filete(T, 260); c = gp('couro', T['c'], 900, gasto=1.); R = [k.camisa(T['p'], tr=900), k.malha(tr=1100, cor='#777572' if f != 'd' else '#4a4644'), k.couraca(T, f, 1300), k.maos(T['c'], tr=520)]
    e = metal(T, 2300); w = metal(T, 1300); t = tinge(gp('pano', T['p2'], 700, .0068, dir=(0, 0, 1), sujo=.8, lama=.45)); lz = gp('luz', T['l'], 160, .0046) if T['l'] else None; ex = []
    k.barriga(e, T, 3); k.escarcelas(e, T, {'a': 3, 'b': 2, 'c': 3, 'd': 4, 'e': 4, 'f': 4}[f], tipo='gota' if f != 'f' else 'leque', dc=f in 'ef', frente=f != 'b')
    [k.bracal(w, T, l, dc=f in 'ef', cot=True) for l in ('.L', '.R')]; k.cinto(c, T); k.cinto(c, T, -.005, .015, .036, 9, H(T['c'], 1.5)); k.fivela(v); nk = k.nk
    if f == 'a': k.ombreira(e, T, '.L', 1., 4, dc=False); k.ombreira(e, T, '.R', .84, 4, dc=False); k.bandoleira(c, cor=H(T['c'], 1.4)); k.tabarda(t, .080, .52); k.bolsas(c); k.cachecol(t, T['p2'], 2, .108, .022)
    if f == 'b':
        k.ombreira(e, T, '.L', 1.06, 4, 'leque', False); k.ombreira(e, T, '.R', .74, 3, dc=False); k.bandoleira(c, cor=H(T['c'], 1.4)); k.tabarda(t, .070, .44, sem=6); k.bolsas(c); k.cachecol(t, T['p2'], 3); s_, a, q, ax, up = k.ombro_eixo('.L'); pn = gp('osso', '#c9bda0', 420, .0048, sujo=.4); k.penas(pn, a + up * .11 - ax * .02, up * .6 - ax * .8 + (0, .5, 0), 5, .20, ['#8a3020', '#c9bda0', '#40562a'], um({'clavicula.L': .5, 'braco.L': .5}), 42, (0, 1, 0), .017); R.append(pn)
    if f == 'c':
        k.ombreira(e, T, '.L', .98, 4, 'ponta', False); k.ombreira(e, T, '.R', .90, 4, 'ponta', False); R.append(k.peles('#4b3929', .052, .25, .15)); o = gp('osso', '#b5a582', 520, .0062, dir=(1, .2, .2), sujo=.8)
        for l in ('.L', '.R'):
            s_, a, q, ax, up = k.ombro_eixo(l)
            for i, (t0, L_) in enumerate(((.02, .13), (.22, .10), (.42, .075))): X, N = V.cola(a + (q - a) * t0 + up * .1, .045); n_ = up + (s_ * .2, 0, .1); p = X[0]; k.chifre(o, [p, p + n_ * L_ * .6, p + n_ * L_ + np.array((-s_ * .25, 0, .45)) * L_], .019, .003, 'braco' + l)
        for i in range(7): x = (i - 3) * .026; X, N = V.cola((x, k.yq - .3, k.ch[2] + .055 - .022 * (1 - abs(i - 3) / 3) * 1.4), .040); o.cap(tuple(X[0]), tuple(X[0] + (x * .1, -.006, -.040 - .016 * (i % 2))), .0085, .0018, osso='peito')
        R.append(o); k.bandoleira(c); t.cor = np.array(hexa(T['p2'])); k.tabarda(t, .10, .42, rasgo=.45, furos=.10); k.bolsas(c, 2)
    if f == 'd':
        k.ombreira(e, T, '.L', 1.08, 4, 'ponta', False, .16); k.ombreira(e, T, '.R', 1.0, 4, 'ponta', False, .16); y0 = k.ch
        def ra(P): x, _, _ = celulas(P + .02 * np.stack([ruido(P * 14, 6 + j) for j in range(3)], 1), .085, 7); d = np.linalg.norm((P - (0, k.yq - .15, y0[2] - .01)) / (.16, .20, .19), axis=1); return (x - .15 * np.clip(1.0 - d, 0, 1)) * .05
        V.chapa(lz, .0275, lambda P: np.maximum(ra(P), P[:, 1] - k.yq + .03), t=.0030, borda=0)
        for l in ('.L', '.R'):
            s_, a, q, ax, up = k.ombro_eixo(l)
            for i in range(3): X, N = V.cola(a + (q - a) * (-.02 + .20 * i) + up * .1, .045); e.cap(tuple(X[0]), tuple(X[0] + (up + np.array((s_ * .25, 0, .35))) * (.16 - .035 * i)), .020, .0022, osso='braco' + l, cor=T['m'])
        k.tabarda(t, .090, .62, rasgo=.45, furos=.12); V.corrente(v, [k.J['shoulder01.R'][0] + (.01, .12, .03), k.J['shoulder01.R'][0] + (.06, -.10, .02), k.J['spine02'][0] + (0, -.22, 0), k.J['upperleg01.L'][0] + (.06, -.10, .13)], .017, .0046, .040); v.alvo = 700; k.cachecol(t, '#2a1c1a', 2, .108, .022)
    if f == 'e':
        k.ombreira(e, T, '.L', 1.10, 4, 'leque', True, .02); k.ombreira(e, T, '.R', 1.02, 4, 'leque', True, .02); X, N = V.cola((0, k.yq - .3, k.ch[2] + .045), .040); k.gema(lz, v, X[0], (0, -1, .1), .020, T=T)
        for l in ('.L', '.R'): s_, a, q, ax, up = k.ombro_eixo(l); X, N = V.cola(a + (q - a) * .05 + up * .1, .062); k.gema(lz, v, X[0], up + (0, -.5, 0), .015, 'braco' + l, T)
        for s_ in (1, -1): placa(e, tuple(nk + (s_ * .110, -.0, .050)), (s_ * .85, -.05, .50), .092, .050, curva=(.13, .16), tipo='leque', cima=(-.3 * s_, 0, 1), osso='clavicula' + ('.L' if s_ > 0 else '.R'), cor=T['m'], deco=filigrana('trama', .0022), borda=.006, alto=.004)
        k.tabarda(t, .092, .74, rasgo=.05, furos=0); X, N = V.cola((0, k.yq - .3, k.zq + .04), .046); k.gema(lz, v, X[0], (0, -1, .1), .014, 'quadril', T); k.cachecol(t, T['p'], 2, .104, .020)
    if f == 'f':
        k.ombreira(e, T, '.L', 1.18, 5, 'leque', True, .03, c2=T['m']); k.ombreira(e, T, '.R', 1.10, 5, 'leque', True, .03); X, N = V.cola((0, k.yq - .3, k.ch[2] + .05), .038); k.gema(lz, v, X[0], (0, -1, .1), .021, T=T)
        for l in ('.L', '.R'):
            s_, a, q, ax, up = k.ombro_eixo(l); X, N = V.cola(a + (q - a) * .02 + up * .1, .074); k.gema(lz, v, X[0], up + (0, -.5, 0), .017, 'braco' + l, T)
            for i in range(5): u = (i - 2) * .5; X, N = V.cola(a + (q - a) * -.06 + up * .1 + np.array((0, u * .10, 0)), .060); v.cap(tuple(X[0]), tuple(X[0] + (up * .8 - ax * .6 + (0, u * .5, .2)) * .055), .010, .002, osso='braco' + l)
        for s_ in (1, -1): placa(e, tuple(nk + (s_ * .114, .0, .056)), (s_ * .85, -.05, .50), .096, .056, curva=(.13, .16), tipo='leque', cima=(-.3 * s_, 0, 1), osso='clavicula' + ('.L' if s_ > 0 else '.R'), cor=T['m'], deco=filigrana('trama', .0022), borda=.007, alto=.005)
        V.corrente(v, [k.J['shoulder01.R'][0] + (.03, -.10, .03), k.J['spine02'][1] + (-.06, -.2, .02), k.J['spine02'][1] + (0, -.2, -.01), k.J['spine02'][1] + (.06, -.2, .02), k.J['shoulder01.L'][0] + (-.03, -.10, .03)], .016, .0050, .042); v.alvo = 1000; k.tabarda(t, .11, .80, rasgo=.03, furos=0); k.cachecol(t, T['p2'], 2, .106, .021)
    return R + [e, w, c, v, t] + ([lz] if lz else []) + ex
def peito_couro(k, f):
    T = TEMA['couro'][f]; V, J, yq, zq, nk = k.V, k.J, k.yq, k.zq, k.nk; v = filete(T, 300); lz = gp('luz', T['l'], 140, .0046) if T['l'] else None
    c = tinge(gp('couro', T['c'], 2600, .0064, gasto=1., lama=.35, orn=(.045, .0009) if f in 'ef' else None), .20); c2 = gp('couro', H(T['c'], .62), 1500, .0062, gasto=1.); t = tinge(gp('pano', T['p2'], 900, .0068, dir=(1, .1, .2), sujo=.8)); R = [k.camisa(T['p'], .007, .006, tr=1300), k.maos(T['c'] if f != 'c' else None, tr=520)]
    # casaco: couro colado no tronco, fecho na frente, abas soltas
    V.chapa(c, lambda P: .015 + .004 * fluxo(P, (.1, 0, 1), .05, .3, 4), lambda P: np.maximum.reduce([k.sb(P), P[:, 2] - nk[2] - .05, zq - .02 - P[:, 2], .112 - np.linalg.norm((P - nk - (0, -.05, .04)) * (1, 1, .55), axis=1), .010 + .05 * np.clip((P[:, 2] - k.ch[2] + .08) * 2, 0, 1) - np.abs(P[:, 0]) + 9 * (P[:, 1] > yq)]), None, t=.0052, borda=.0052, alto=.0026)
    cumpr = dict(a=.40, b=.30, c=.26, d=.62, e=.56, f=.66)[f]; k.sino(c, zq + .02, zq - cumpr, .172, .172 + cumpr * .24, .010, 8, 2, None, .03 if f not in 'cd' else .12, .42, .0055)
    if f in 'aef': V.chapa(c, lambda P: .018 + .004 * fluxo(P, (.1, 0, 1), .05, .3, 4), lambda P: np.maximum(V.parte('braco', corte=.45, e=.12)(P), J['lowerarm01.L'][0][2] + .02 - P[:, 2]), None, t=.0048, borda=.0045, alto=.0022)
    for l in ('.L', '.R'):   # braçal amarrado
        a, q = V.osso('antebraco' + l); V.chapa(c2, .010, *V.trecho(a, q, .22, .94, .11), 'antebraco' + l, t=.0045, borda=.0045, alto=.0024); [V.chapa(c2, .0165, *V.trecho(a, q, .30 + .16 * i, .345 + .16 * i, .11), 'antebraco' + l, t=.0032, borda=0, cor=H(T['c'], 1.5)) for i in range(4)]
    k.cinto(c2, T); k.cinto(c2, T, -.006, .015, .036, 9, H(T['c'], 1.6)); k.fivela(v); k.fivela(v, .0, .045, .044, .9, -9); k.bolsas(c2, 3, H(T['c'], 1.3)); k.bandoleira(c2, fo=.032)
    if f not in 'a': k.bandoleira(c2, 1, .016, .028, H(T['c'], 1.4))
    e = metal(T, 700)
    if f == 'a': k.cachecol(t, T['p2'], 3); k.ombreira(c2, dict(T, m=T['c']), '.L', .92, 3, dc=False, quina=.02); R += [c, c2, t, v]
    if f == 'b':
        k.murca(t, None, .25); k.cachecol(t, T['p2'], 2, .108, .022); k.ombreira(c2, dict(T, m=T['c']), '.L', .92, 3, dc=False); pn = gp('osso', '#c9bda0', 380, .0046, sujo=.4); s_, a, q, ax, up = k.ombro_eixo('.L'); k.penas(pn, a + up * .09, ax * .9 + up * .25 + (0, .1, 0), 5, .17, ['#40562a', '#c9bda0', '#8a3020'], 'braco.L', 46, (0, 1, 0), .016); R += [c, c2, t, v, pn]
    if f == 'c':
        R.append(k.peles('#5a4430', .058, .27, .17)); o = gp('osso', '#b5a582', 420, .0056, sujo=.7)
        for i in range(9): x = (i - 4) * .024; X, N = V.cola((x, yq - .3, k.ch[2] + .070 - .030 * (1 - (i - 4) ** 2 / 16) * 1.5), .034); o.cap(tuple(X[0]), tuple(X[0] + (x * .1, -.006, -.034 - .014 * (i % 2))), .0078, .0016, osso='peito')
        s_, a, q, ax, up = k.ombro_eixo('.L'); X, N = V.cola(a + up * .1, .05); [k.chifre(o, [X[0] + ax * .05 * j, X[0] + ax * .05 * j + up * .06, X[0] + ax * .05 * j + up * .10 + (-.03, 0, .04)], .016, .003, 'braco.L') for j in range(3)]; R += [c, c2, v, o]
    if f == 'd':
        k.cachecol(t, '#2a1c1a', 3); [k.ombreira(e, T, l, .86, 3, 'ponta', False, .14) for l in ('.L', '.R')]
        for s_ in (1, -1):
            for i in range(4): X, N = V.cola((s_ * (.045 + .012 * i), yq - .3, k.ch[2] + .05 - .045 * i), .030); lz.elip(tuple(X[0]), (.012, .004, .005), rot(0, 30 * s_, 0), osso='peito' if i < 3 else 'coluna')
        R += [c, c2, t, v, e, lz]
    if f == 'e':
        k.murca(t, T['p2'], .245); k.cachecol(t, T['p'], 2, .106, .021); [k.ombreira(e, T, l, .88, 3, 'leque', True, .02) for l in ('.L', '.R')]; X, N = V.cola((0, yq - .3, k.ch[2] + .03), .034); k.gema(lz, v, X[0], (0, -1, .1), .017, T=T); R += [c, c2, t, v, e, lz]
    if f == 'f':
        k.cachecol(t, T['p2'], 3); [k.ombreira(e, T, l, .98, 4, 'leque', True, .03) for l in ('.L', '.R')]; X, N = V.cola((0, yq - .3, k.ch[2] + .03), .034); k.gema(lz, v, X[0], (0, -1, .1), .017, T=T)
        for s_ in (1, -1): [v.elip(tuple(V.cola((s_ * .055, yq - .3, k.ch[2] - .02 - .045 * i), .026)[0][0]), (.009, .006, .009), osso='peito' if i < 2 else 'coluna') for i in range(5)]
        k.tabarda(t, .075, .62, rasgo=.05, furos=0, tras=False); v.alvo = 560; R += [c, c2, t, v, e, lz]
    return R
def peito_pano(k, f):
    T = TEMA['pano'][f]; V, J, yq, zq, nk = k.V, k.J, k.yq, k.zq, k.nk; ESC = H(T['p'], .62); v = filete(T, 520); lz = gp('luz', T['l'], 160, .0046) if T['l'] else None; o = gp('ouro', T['m'], 900, .0052, gasto=1., sujo=1.1, folheado=np.array(hexa(T['o'])))
    b = k.camisa(T['p'], .010, .005, gola=.105, tr=1100); t = gp('pano', T['p'], 2600, .0076, dir=(0, 0, 1), sujo=.55, lama=.30); a_ = tinge(gp('pano', T['p2'], 1500, .0070, dir=(0, 0, 1), sujo=.5, lama=.2), .36); R = [b, k.maos(None, tr=520)]
    lg = dict(a=.10, b=.10, c=.22, d=.12, e=.07, f=.06)[f]; k.sino(t, zq + .02, lg, .168, .315, .015, 11, 1, ESC if f != 'f' else None, .04 if f in 'ef' else .10); k.sino(t if f in 'ac' else a_, zq + .03, zq - (.42 if f != 'c' else .30), .176, .275, .013, 9, 4, None if f != 'f' else T['p2'], .06 if f in 'ef' else .22, None if f in 'acd' else .5)
    for l, s_ in (('.L', 1), ('.R', -1)):   # manga em sino
        a, q = V.osso('antebraco' + l); d = q - a; L_ = np.linalg.norm(d); d /= L_; bo = 1. if f != 'c' else .55
        def fm(P, a=a, d=d, L_=L_): u = P - a; Q = (u @ d) / L_; x = u - np.outer(u @ d, d); th = np.arctan2(x[:, 0], x[:, 2]); R_ = .050 + .060 * bo * sst(.15, 1.05, Q) + .010 * np.sin(th * 6 + 2 * Q) * Q; return (np.sqrt(x[:, 0] ** 2 + x[:, 1] ** 2 + np.where(x[:, 2] < 0, x[:, 2] / (1 + 1.5 * bo * sst(.3, 1., Q)), x[:, 2]) ** 2) - R_) * .7
        bb = (np.minimum(a, q) - (.16, .16, .30), np.maximum(a, q) + .16); casca(t, fm, lambda P, a=a, d=d, L_=L_: np.maximum(.02 - ((P - a) @ d) / L_, ((P - a) @ d) / L_ - 1.0 - .06 * ruido(P * 14, 5)) * L_, bb, t=.0050, borda=0, osso='antebraco' + l); casca(a_, lambda P, fm=fm: fm(P) - .004, lambda P, a=a, d=d, L_=L_: np.abs(((P - a) @ d) / L_ - .95) * L_ - .015, bb, t=.0050, borda=0, osso='antebraco' + l)
    k.murca(a_, None, .24 if f != 'f' else .27); k.cachecol(a_, H(T['p2'], .85), 2, .102, .020)
    tz = J['spine04'][0][2]; V.chapa(o, .024, lambda P: np.maximum(np.abs(P[:, 2] - tz - .020 + .05 * np.exp(-(P[:, 0] / .07) ** 2) * (P[:, 1] < yq)) - .024, k.sbc(P)), None, 'coluna', t=.0040, borda=.0045, alto=.003, deco=lambda P: filigrana('faixa', .0018, False)(P[:, 0] / .13, (P[:, 2] - tz - .02) / .022, .13, .022) * (np.abs(P[:, 2] - tz - .02) < .021) * (P[:, 1] < yq) * (np.abs(P[:, 0]) < .129))
    c = gp('couro', T['c'], 420, .0060, gasto=1.); V.chapa(c, .018, lambda P: np.maximum(np.abs(P[:, 2] - tz - .012) - .050, k.sbc(P)), None, 'coluna', t=.0042, borda=.003, alto=.0018); c.caixa((.165, yq - .02, zq - .06), (.022, .034, .040), .012, osso=k.WS)
    larg = dict(a=.060, b=.070, c=.060, d=.075, e=.080, f=.095)[f]; pano(a_, (0, yq - .186, zq + .03), (0, -1, .10), larg, .80 if f != 'c' else .55, dobras=.010, nd=3, abre=1.25, raio=.2, osso=k.WS, rasgo=.05 if f in 'ef' else .18, sem=6, cor=H(T['p2'], 1.15) if f != 'f' else T['p2'])
    if f == 'b': pn = gp('osso', '#c9bda0', 360, .0048, sujo=.3); [k.penas(pn, V.cola(nk + (s_ * .16, 0, .0), .035)[0][0], (s_ * .9, .2, -.35), 4, .15, ['#2f7480', '#c9bda0'], 'clavicula' + ('.L' if s_ > 0 else '.R'), 40, (0, 1, 0), .016) for s_ in (1, -1)]; R.append(pn)
    if f == 'c':
        q = gp('osso', '#b5a582', 420, .0052, sujo=.7); [q.elip(tuple(V.cola((S(u) * .11, yq - .2 - .1 * C(u), k.ch[2] + .085 - .055 * C(u)), .034)[0][0]), (.012, .010, .013), osso='peito') for u in np.linspace(-1.25, 1.25, 9)]; R.append(q); R.append(k.peles('#4c3b28', .045, .25, .12, tr=900))
    if f in 'def':
        for l in ('.L', '.R'): k.ombreira(o, T, l, .84 if f != 'f' else .95, 3, 'leque' if f != 'd' else 'ponta', f != 'd', .03 if f != 'd' else .14)
        o.alvo = 1700; X, N = V.cola((0, yq - .3, k.ch[2] + .02), .036); k.gema(lz, v, X[0], (0, -1, .1), .019, T=T)
    if f == 'e': [lz.elip(tuple(V.cola((S(u) * .12, yq - .2, k.ch[2] + .06 - .05 * C(u)), .030)[0][0]), (.0055, .004, .0055), osso='peito') for u in np.linspace(-1.2, 1.2, 6)]
    if f == 'f':   # estola dourada
        for s_ in (1, -1): V.tira(a_, [nk + (s_ * .09, .02, .02), nk + (s_ * .085, -.12, -.03), J['spine02'][0] + (s_ * .07, -.2, 0), J['spine04'][0] + (s_ * .07, -.2, .02)], .030, .032, t=.0045, borda=.004, alto=.002, cor=T['p2']); [v.elip(tuple(V.cola((s_ * .075, yq - .3, k.ch[2] + .06 - .055 * i), .040)[0][0]), (.012, .005, .012), osso='peito' if i < 3 else 'coluna') for i in range(5)]
        v.alvo = 760
    return R + [t, a_, o, c, v] + ([lz] if lz else [])
def peito_nu(k, f=None):   # camisa simples de quem está começando
    V, yq, zq = k.V, k.yq, k.zq; b = tinge(k.camisa('#8a7d66', .009, .008, tr=1900, partes=('coluna', 'peito', 'clavicula', 'braco', 'quadril')), .22); k.sino(b, zq + .04, zq - .20, .166, .205, .010, 9, 2, None, .03); g = gp('pele', '#a87a5e', 700, .0068, sujo=.4); g.tinge = PELE; V.chapa(g, -.002, V.parte('antebraco', corte=.35, e=.12), None, t=.004, borda=0)
    c = gp('couro', '#4a321f', 800, gasto=1.); k.cinto(c, None, .02, .020, .022); k.bandoleira(c, fo=.022); k.bolsas(c, 1); [V.chapa(c, .006 + .003 * (i % 2), *V.trecho(*V.osso('antebraco' + l), .62 + .08 * i, .72 + .08 * i, .09), 'antebraco' + l, t=.0035, borda=0, cor='#5a4a38') for l in ('.L', '.R') for i in range(4)]; v = filete(TEMA['couro']['a'], 120); k.fivela(v, .02, 0, .032, 1.1); return [b, g, k.maos(None, tr=520), c, v]
# ================================================================ PÉS
def calca(k, cor, fo=.008, tr=1000, ate=.0, lama=.35, dobra=.005):
    g = gp('pano', cor, tr, .0082, dir=(0, .2, 1), lama=lama, sujo=.7); V = k.V; k.V.chapa(g, lambda P: fo + dobra * fluxo(P, (0, .1, 1), .030, .22, 4), lambda P: np.maximum.reduce([V.parte('coxa', 'canela', 'quadril', corte=.45, e=.12)(P), P[:, 2] - k.zq - .05, ate - P[:, 2]]), None, t=.005, borda=0); return g
def bota(k, cor, alto, tr=900, fo=.0085, sola='#1a120c', lama=.16):
    g = gp('couro', cor, tr, .0066, gasto=.9, lama=lama); V, J = k.V, k.J
    for l, s_ in (('.L', 1), ('.R', -1)): ft = J['foot' + l][0]; V.chapa(g, lambda P: fo + .003 * fluxo(P, (0, 0, 1), .05, .16, 3), lambda P, l=l: np.maximum(V.parte('pe' + l, 'ponta' + l, 'canela' + l, corte=.5, e=.1)(P), P[:, 2] - alto + .02 * (P[:, 1] > ft[1])), (np.array(ft) - (.13, .30, .12), np.array(ft) + (.13, .18, alto + .05)), t=.005, borda=.005, alto=.0025); tp = .5 * (J['toe2-1' + l][0] + J['toe3-1' + l][0]); dv = (tp - ft) * (1, 1, 0); dv /= np.linalg.norm(dv); wp = um({'pe' + l: .6, 'ponta' + l: .4}); g.cap((ft[0], ft[1] + .035, .052), tuple(np.array((ft[0], ft[1], .048)) + dv * .10), .050, .050, osso='pe' + l); g.cap(tuple(np.array((ft[0], ft[1], .048)) + dv * .08), tuple(np.array((ft[0], ft[1], .036)) + dv * .185), .051, .040, osso=wp); g.caixa((ft[0] + s_ * .018, ft[1] - .070, .008), (.047, .137, .009), .008, R=rot(0, 0, 8 * s_), osso=um({'pe' + l: .75, 'ponta' + l: .25}), cor=sola)
    return g
def greva(k, g, T, l, f, dc):
    V, J = k.V, k.J; s_ = 1 if l == '.L' else -1; a, q = V.osso('coxa' + l)
    if f != 'b': rc, bb = V.trecho(a, q, .34, .88, .14, 96, (s_ * .3, -1, 0)); V.chapa(g, .020, rc, bb, 'coxa' + l, t=.0046, borda=.006, alto=.0038, deco=(lambda P: filigrana('faixa', .0026, False)((P[:, 0] - a[0] - .5 * (q - a)[0]) / .05, (P[:, 2] - .42 * a[2] - .58 * q[2]) / .075, .05, .075) * (P[:, 1] < a[1] - .02) * (np.abs(P[:, 2] - .42 * a[2] - .58 * q[2]) < .074) * (np.abs(P[:, 0] - a[0] - .5 * (q - a)[0]) < .049)) if dc else None)
    a, q = V.osso('canela' + l); rc, bb = V.trecho(a, q, .12, .92, .11, 118); V.chapa(g, lambda P: .016 + .010 * np.exp(-((P[:, 0] - a[0] - s_ * .01) / .010) ** 2) * (P[:, 1] < a[1]), rc, bb, 'canela' + l, t=.0046, borda=.0062, alto=.0040, cor=T['m']); X, N = V.cola(a + (0, -.12, .015), .032); placa(g, X[0], N[0], .054, .060, curva=(.056, .070), quina=.16, tipo='oval' if f not in 'df' else 'gota', osso='canela' + l, cor=T['m'], borda=.006, alto=.0038); X2, N2 = V.cola(a + (s_ * .1, -.01, .01), .034); placa(g, X2[0], N2[0], .044, .046, curva=(.12, .12), tipo='leque', cima=(0, .3, 1), osso='canela' + l, borda=.005, alto=.003, deco=filigrana('centro', .0014) if dc else None)
    for dz, o_ in ((.072, 'coxa' + l), (-.066, 'canela' + l)): X, N = V.cola(a + (0, -.12, .015 + dz), .024); placa(g, X[0], N[0], .056, .024, curva=(.066, .2), quina=.1, osso=o_, borda=.004, alto=.0025)
    if f == 'c': X, N = V.cola(a + (0, -.12, .02), .045); g.cap(tuple(X[0]), tuple(X[0] + (0, -.06, .05)), .016, .002, osso='canela' + l, cor='#b5a582')
    ft, tp = J['foot' + l][0], .5 * (J['toe2-1' + l][0] + J['toe3-1' + l][0]); dv = (tp - ft) * (1, 1, 0); dv /= np.linalg.norm(dv); pp = V.parte('pe' + l, 'ponta' + l, corte=.5, e=.1)
    for i in range(5): t0 = -.02 + .046 * i; V.chapa(g, .0135 + .0016 * (4 - i), lambda P, t0=t0: np.maximum.reduce([pp(P), np.abs((P - ft) @ dv - t0) - (.029 if i < 4 else .050), .022 - P[:, 2]]), (np.minimum(ft, tp) - (.09, .16, .1), np.maximum(ft, tp) + (.09, .10, .06)), lambda P: {'pe' + l: 1 - sst(.10, .16, -(P[:, 1] - ft[1])), 'ponta' + l: sst(.10, .16, -(P[:, 1] - ft[1]))}, t=.0036, borda=.0035, alto=.0022, cor=T['m'] if i % 2 else None)
def pes_placa(k, f):
    T = TEMA['placa'][f]; w = metal(T, 2300, lama=.25); [greva(k, w, T, l, f, f in 'ef') for l in ('.L', '.R')]; R = [calca(k, T['p'], tr=700), bota(k, T['c'], .22, 520), w]
    if f == 'd': lz = gp('luz', T['l'], 90, .0046); [lz.elip(tuple(k.V.cola(k.V.osso('canela' + l)[0] + (0, -.12, .015), .052)[0][0]), (.010, .006, .022), osso='canela' + l) for l in ('.L', '.R')]; R.append(lz)
    if f == 'c': R.append(_pelebota(k, '#4b3929'))
    if f in 'ef': lz = gp('luz', T['l'], 90, .0046); v = filete(T, 160); [k.gema(lz, v, k.V.cola(k.V.osso('canela' + l)[0] + (0, -.12, .015), .050)[0][0], (0, -1, .2), .012, 'canela' + l, T) for l in ('.L', '.R')]; R += [lz, v]
    return R
def _pelebota(k, cor):
    g = gp('cabelo', cor, 420, .0092, dir=(0, .2, -1), sujo=.6)
    for l in ('.L', '.R'): a, q = k.V.osso('canela' + l); rc, bb = k.V.trecho(a, q, .30, .50, .16); pelo(g, k.V, rc, bb, .034, 'canela' + l)
    return g
def pes_couro(k, f):
    T = TEMA['couro'][f]; V = k.V; c = tinge(bota(k, T['c'], .44 if f != 'c' else .36, 1100, .010), .20); c2 = gp('couro', H(T['c'], 1.5), 700, .0060, gasto=1.); v = filete(T, 200); R = [calca(k, T['p'], tr=800, dobra=.007), c, c2, v]
    for l, s_ in (('.L', 1), ('.R', -1)):
        a, q = V.osso('canela' + l); [V.chapa(c2, .0175, *V.trecho(a, q, .28 + .20 * i, .325 + .20 * i, .12), 'canela' + l, t=.0034, borda=0) for i in range(4)]; [v.elip(tuple(V.cola(a + (q - a) * (.30 + .20 * i) + (s_ * .1, -.03, 0), .022)[0][0]), (.008, .010, .012), osso='canela' + l) for i in range(4)]
        a, q = V.osso('coxa' + l); V.chapa(c2, .016, *V.trecho(a, q, .46, .52, .14), 'coxa' + l, t=.0040, borda=.003, alto=.002, cor=T['c']); X, N = V.cola(k.V.osso('canela' + l)[0] + (0, -.12, .015), .020); placa(c2, X[0], N[0], .050, .062, curva=(.058, .075), quina=.08, tipo='oval', osso='canela' + l, borda=.005, alto=.003, cor=T['c'])
    X, N = V.cola(V.osso('coxa.R')[0] * .55 + V.osso('coxa.R')[1] * .45 + (-.1, 0, 0), .026); c2.caixa(tuple(X[0]), (.018, .030, .042), .010, osso='coxa.R', cor=H(T['c'], .8))
    if f == 'c': R.append(_pelebota(k, '#5a4430'))
    if f in 'def': e = metal(T, 560); [placa(e, V.cola(V.osso('canela' + l)[0] + (V.osso('canela' + l)[1] - V.osso('canela' + l)[0]) * .42 + (0, -.1, 0), .022)[0][0], (0, -1, .05), .046, .110, curva=(.056, .5), quina=.12, tipo='gota', osso='canela' + l, borda=.005, alto=.003, deco=filigrana('faixa', .0018) if f != 'd' else None) for l in ('.L', '.R')]; R.append(e)
    return R
def pes_pano(k, f):
    T = TEMA['pano'][f]; V = k.V; c = tinge(bota(k, T['p2'] if f in 'bdef' else T['c'], .17, 800, .009), .3); w = gp('pano', '#6a5c46' if f != 'd' else '#3a2c28', 700, .0070, dir=(1, .1, .1), sujo=.9, lama=.3)
    for l in ('.L', '.R'): a, q = V.osso('canela' + l); [V.chapa(w, .012 + .004 * (i % 2), *V.trecho(a + (0, .01 * (-1) ** i, 0), q, .30 + .085 * i, .40 + .085 * i, .11), 'canela' + l, t=.0036, borda=0) for i in range(7)]
    v = filete(T, 160)
    for l, s_ in (('.L', 1), ('.R', -1)): ft = k.J['foot' + l][0]; X, N = V.cola(ft + (0, -.09, .06), .014); v.elip(tuple(X[0]), (.012, .012, .008), osso='pe' + l)
    return [calca(k, H(T['p'], .8), .012, 1000, dobra=.009), c, w, v]
def pes_nu(k, f=None): c = bota(k, '#4a321f', .15, 700); return [calca(k, '#51483a', .010, 1200, dobra=.009), c]
# ================================================================ CABEÇAS
def cabeca_placa(k, f):
    T = TEMA['placa'][f]; H_ = k.H; Z = H_[2]; p = metal(T, 1700, 'm', ) ; p.res = .0046; e = gp('couro', '#0c0a08', 260, .0080, sujo=0); m = gp('malha', '#6b6966' if f != 'd' else '#454140', 420, .0076); lz = gp('luz', T['l'], 120, .0040) if T['l'] else None; Y = H_[1] - .010
    cx = lambda P: np.column_stack((np.abs(P[:, 0]), P[:, 1] - Y, P[:, 2]))
    def cab(P, q=0.): Q = cx(P); return _uniao(.014, d_elip(Q, (0, .010, Z + .010), (.086, .106, .114)), d_cap(Q, (0, -.022, Z - .020), (0, -.034, Z - .098), .075, .049), d_elip(Q, (0, -.060, Z - .02), (.055, .055, .083))) - q - .014 * np.exp(-(P[:, 0] / .012) ** 2) * sst(-.01, -.05, P[:, 1] - Y)
    def olhos(P):
        x = np.abs(P[:, 0]); z = P[:, 2] - Z; o = np.maximum(np.abs(z - .012 - (.20 if f != 'c' else -.05) * (x - .035)) - .0125 * sst(.078, .03, x) - .002, np.maximum(.011 - x, x - .072)); n = np.maximum(x - .0065 - .05 * np.clip(-z - .03, 0, 1), np.abs(z + .075) - .046)
        if f == 'b': return np.maximum(np.maximum(np.abs(x) - .062 + .25 * np.clip(-z - .02, 0, 1), np.abs(z + .055) - .075), P[:, 1] - Y + .02)   # elmo aberto: rosto à mostra
        if f == 'd': n = np.min([np.maximum(np.abs(x - j) - .004, np.abs(z + .078) - (.036 - .5 * j)) for j in (0., .018, .036)], 0)
        return np.maximum(np.minimum(o, n), P[:, 1] - Y + .02)
    casca(p, lambda P: cab(P, .012), lambda P: np.maximum.reduce([-olhos(P), (Z - .128 + .030 * sst(-.03, .06, P[:, 1] - Y)) - P[:, 2]]), ((-.13, Y - .18, Z - .17), (.13, Y + .16, Z + .16)), t=.0040, borda=.0050, alto=.0032, osso='cabeca', deco=(lambda P: np.maximum(filigrana('trama', .0019, False)((P[:, 1] - Y - .035) / .075, (P[:, 2] - Z - .028) / .062, .075, .062) * (np.abs(P[:, 0]) > .03) * (np.abs(P[:, 1] - Y - .035) < .074), 0)) if f in 'ef' else None)
    casca(p, lambda P: cab(P, .022), lambda P: np.maximum(np.abs(P[:, 2] - Z - .046 - .30 * np.clip(np.abs(P[:, 0]) - .02, 0, 1) + .020 * np.exp(-(P[:, 0] / .012) ** 2)) - .0135, P[:, 1] - Y - .055), ((-.14, Y - .19, Z), (.14, Y + .09, Z + .13)), t=.0030, borda=.0035, alto=.0022, osso='cabeca', cor=T['o'] if f in 'bf' else T['m2'])
    p._add(lambda P: np.maximum(np.maximum(np.abs(P[:, 0]) - .0052 + .02 * np.clip(cab(P, .014), 0, 1), cab(P, .014) - (.030 if f != 'd' else .045) * sst(-.10, .02, P[:, 1] - Y) * sst(.16, .06, P[:, 1] - Y)), np.maximum(-(P[:, 2] - Z - .05), -cab(P, .004))), ((-.02, Y - .16, Z + .02), (.02, Y + .18, Z + .19)), np.array(hexa(T['m2'])), 'cabeca', False)
    for i in range(3): casca(p, lambda P, i=i: cab(P, .016 + .010 * i), lambda P, i=i: np.maximum(np.abs(P[:, 2] - Z + .105 + .030 * i) - .021, .0 - (P[:, 1] - Y)), ((-.17, Y - .03, Z - .22), (.17, Y + .20, Z - .05)), t=.0036, borda=.0036, alto=.0024, osso=um({'cabeca': .7, 'pescoco': .3}), cor=T['m2'] if i % 2 else None)
    e._add(lambda P: cab(P, -.002), ((-.10, Y - .14, Z - .16), (.10, Y + .13, Z + .14)), None, 'cabeca', False) if f != 'b' else None; m.cap((0, Y + .004, Z - .06), (0, k.nk[1], k.nk[2] + .01), .080, .096, osso=um({'pescoco': .6, 'cabeca': .4})); R = [p, m] + ([e] if f != 'b' else [])
    if f == 'b': pn = gp('osso', '#8a3020', 620, .0046, sujo=.3); [k.penas(pn, H_ + (0, -.03 + .026 * i, .118 - .008 * i), (0, .55 + .1 * i, 1), 1, .17 - .008 * i, [['#8a3020', '#b04a2a'][i % 2]], 'cabeca', 0, (0, 1, 0) if 0 else (1, 0, 0), .020) for i in range(6)]; [k.penas(pn, H_ + (s_ * .105, .03, .05), (s_ * .15, .55, .9), 2, .13, ['#c9bda0', '#40562a'], 'cabeca', 14, (0, 1, 0), .014) for s_ in (1, -1)]; R.append(pn)
    if f == 'c':
        o = gp('osso', '#a8987a', 620, .0060, dir=(1, .2, .2), sujo=.8)
        for s_ in (1, -1): q = lambda *v: H_ + np.array(v) * (s_, 1, 1); k.chifre(o, [q(.085, .0, .055), q(.150, .012, .070), q(.195, .0, .115), q(.205, -.030, .175), q(.185, -.055, .225)], .026, .004, 'cabeca'); [o.toro(tuple(q(.102 + .02 * j, .002, .060 + .004 * j)), .025 - .002 * j, .0045, R=rot(0, 80 * s_, 0), osso='cabeca', cor='#6a5a44') for j in range(3)]
        R.append(o)
    if f == 'd':
        for s_ in (1, -1): lz.elip(tuple(H_ + (s_ * .034, -.088, .012)), (.018, .010, .007), osso='cabeca'); [p.cap(tuple(H_ + (s_ * (.070 + .010 * j), -.01 + .045 * j, .085 - .012 * j)), tuple(H_ + (s_ * (.110 + .022 * j), .03 + .06 * j, .185 - .03 * j)), .013, .0018, osso='cabeca', cor=T['m2']) for j in range(3)]
        R.append(lz)
    if f == 'e':
        for i, (dz, L_, inc) in enumerate(((.050, .135, 36), (.022, .112, 22), (-.004, .088, 8))): placa(p, tuple(H_ + (.108 + .004 * i, .040 + L_ * .30, dz + .018 + .5 * L_ * S(math.radians(inc)))), (1, -.18, .06), .0145 - .001 * i, L_ * .62, curva=(.05, .22), quina=.22, tipo='gota', cima=(0, -C(math.radians(inc)), -S(math.radians(inc))), osso='cabeca', espelho=True, cor=T['m2'] if i % 2 else T['o'], borda=.0030, alto=.0018, t=.0030)
        v = filete(T, 160); k.gema(lz, v, H_ + (0, -.128, .060), (0, -1, .25), .013, 'cabeca', T); R += [v, lz]
    if f == 'f': v = filete(T, 700); coroa_(k, v, lz, .112, .070, 8, .085); R += [v, lz]
    return R
def capuz(k, g, cor=None, fundo=1., boca=.112, ponta=0., alto=.0045):
    H_ = k.H; cz = lambda P: _uniao(.03, d_elip(P - H_, (0, .012, .022), (.122, .150, .150)), d_cap(P - H_, (0, .04, -.02), (0, .035, -.17), .108, .125), *([d_cap(P - H_, (0, .06, .11), (0, .19, .10), .07, .012)] if ponta else [])) - .007 * fluxo(P, (0, 1, .5), .03, .3, 6)
    ab = lambda P: np.sqrt(((P - H_ - (0, -.150 * fundo, -.030)) ** 2 * (1.55, .55, .72)).sum(1)); casca(g, cz, lambda P: np.maximum.reduce([boca - ab(P), H_[2] - .19 - P[:, 2]]), (H_ - .26, H_ + (.24, .30, .24)), t=.0054, borda=.006, alto=alto, osso=lambda P: {'cabeca': sst(-.20, -.10, P[:, 2] - H_[2]), 'peito': 1 - sst(-.20, -.10, P[:, 2] - H_[2])}, cor=cor); return cz, ab
def cabeca_couro(k, f):
    T = TEMA['couro'][f]; V, H_ = k.V, k.H; h = tinge(gp('couro' if f in 'ad' else 'pano', T['c'] if f in 'ad' else H(T['p2'], .8), 1500, .0062, dir=(.1, .5, 1), sujo=.6), .22); cz, ab = capuz(k, h, ponta=f in 'be'); t = gp('pano', H(T['p2'], .75) if f in 'ad' else T['p'], 600, .0060, dir=(1, .1, .1), sujo=.7); v = filete(T, 320); lz = gp('luz', T['l'], 120, .0040) if T['l'] else None; ey = k.ey
    if f not in 'cf': V.chapa(t, lambda P: .0065 + .004 * fluxo(P, (1, 0, .2), .016, .12, 4), lambda P: np.maximum.reduce([P[:, 2] - ey[2] + .030 + .10 * np.abs(P[:, 0]), H_[2] - .17 - P[:, 2]]), (H_ - .20, H_ + .16), um({'cabeca': .8, 'pescoco': .2}), t=.0045, borda=.004, alto=.002)
    casca(h, lambda P: cz(P) - .006, lambda P: np.maximum(np.abs(ab(P) - .120) - .007, H_[2] - .12 - P[:, 2]), (H_ - .26, H_ + .24), t=.004, borda=0, osso='cabeca', cor=H(T['c'], 1.5)); R = [h, t] if f not in 'cf' else [h]
    if f == 'a': X = H_ + (.0, -.085, .125); v.elip(tuple(X), (.012, .006, .012), osso='cabeca'); v.alvo = 60; R.append(v)
    if f == 'b': pn = gp('osso', '#c9bda0', 340, .0046, sujo=.3); [k.penas(pn, H_ + (.112, .02 + .03 * i, .085), (.25, .75, .75), 1, .20 - .03 * i, [['#8a3020', '#c9bda0', '#40562a'][i]], 'cabeca', 0, (0, 1, 0), .018) for i in range(3)]; v.elip(tuple(H_ + (.118, .01, .08)), (.008, .014, .014), osso='cabeca'); v.alvo = 80; R += [pn, v]
    if f == 'c':   # pele de lobo com galhada
        g = gp('cabelo', '#54422f', 1300, .0084, dir=(0, .6, -1), sujo=.5); cq = lambda P: np.maximum((cz(P) - .034 * (.62 + .22 * ruido(P * 8, 3) + .6 * fluxo(P, (0, .6, -1), .035, .15, 4))) * .75, np.maximum(.128 - ab(P), H_[2] - .16 - P[:, 2])); g._add(cq, (H_ - (.24, .24, .20), H_ + (.24, .26, .24)), None, lambda P: {'cabeca': sst(-.20, -.10, P[:, 2] - H_[2]), 'peito': 1 - sst(-.20, -.10, P[:, 2] - H_[2])}, False)
        for s_ in (1, -1): g.cap(tuple(H_ + (s_ * .085, -.01, .155)), tuple(H_ + (s_ * .115, .0, .225)), .030, .008, osso='cabeca')
        o = gp('osso', '#a8987a', 620, .0056, sujo=.8)
        for s_ in (1, -1): q = lambda *u: H_ + np.array(u) * (s_, 1, 1); k.chifre(o, [q(.05, .02, .165), q(.11, .05, .235), q(.155, .07, .300), q(.150, .05, .375)], .017, .004, 'cabeca'); k.chifre(o, [q(.11, .05, .235), q(.165, .0, .265), q(.190, -.02, .310)], .011, .003, 'cabeca'); k.chifre(o, [q(.155, .07, .300), q(.205, .08, .345)], .009, .003, 'cabeca')
        R += [g, o]
    if f == 'd':
        e = metal(T, 520); jb = k.J['jaw'][1]; V.chapa(e, .0125, lambda P: np.maximum.reduce([-(np.hypot((np.abs(P[:, 0]) - abs(ey[0])) / 1.9, P[:, 2] - ey[2] - .10 * (np.abs(P[:, 0]) - abs(ey[0]))) - .0075), P[:, 1] - H_[1] + .028, np.linalg.norm((P - H_ - (0, -.05, .022)) * (1.32, .3, 1), axis=1) - .088]), (H_ - .16, H_ + .16), 'cabeca', t=.0036, borda=.0046, alto=.003); [lz.elip((s_ * abs(ey[0]), k.J['eye.L'][1][1] - .003, ey[2]), (.0145, .007, .0070), osso='cabeca') for s_ in (1, -1)]; R += [e, lz]
    if f == 'e':
        for i in range(12): a = math.radians(200 + 140 * i / 11 + 0); pass
        A = [math.radians(205 + 310 * i / 14) for i in range(15)]; C0 = H_ + (0, -.112, .165); [v.cap(tuple(C0 + (C(a) * .060, 0, S(a) * .060)), tuple(C0 + (C(b) * .060, 0, S(b) * .060)), .0035 + .0095 * S(math.pi * j / 14), .0035 + .0095 * S(math.pi * (j + 1) / 14), osso='cabeca') for j, (a, b) in enumerate(zip(A, A[1:]))]; lz.elip(tuple(C0 + (0, -.002, -.004)), (.014, .009, .018), osso='cabeca'); R += [v, lz]
    if f == 'f': coroa_(k, v, lz, .128, .072, 8, .060); v.alvo = 620; R += [v, lz]
    return R
def cabeca_pano(k, f):
    T = TEMA['pano'][f]; V, H_ = k.V, k.H; h = tinge(gp('pano', T['p'], 1500, .0066, dir=(.1, .2, 1), sujo=.6), .20); v = filete(T, 420); lz = gp('luz', T['l'], 140, .0040) if T['l'] else None; Z = H_[2] + .062
    def chapeu(aba, alt, torto, cor, rb=.110, cai=.03):
        def cone(P): q = np.clip((P[:, 2] - Z) / alt, 0, 1.05); cx = torto * q ** 2; r = rb * (1 - q) ** .85 * (1 + .03 * np.sin(q * 26)) + .004; return (np.hypot(P[:, 0] - cx * .4, (P[:, 1] - H_[1] - .008 - cx) / 1.14) - r) * .8
        casca(h, cone, lambda P: np.maximum(Z - .01 - P[:, 2], P[:, 2] - Z - alt), (H_ + (-.16, -.18, 0), H_ + (.20, .36, .08 + alt)), t=.0055, borda=0, osso='cabeca', cor=cor)
        def ab(P): r = np.hypot(P[:, 0], (P[:, 1] - H_[1] - .008) / 1.10); th = np.arctan2(P[:, 0], P[:, 1] - H_[1]); return (P[:, 2] - Z + cai * ((r - rb) / (aba - rb)) ** 2 - .018 * np.sin(th * 2 + .7) * np.clip((r - rb) / (aba - rb), 0, 1)) * .85
        casca(h, ab, lambda P: np.abs(np.hypot(P[:, 0], (P[:, 1] - H_[1] - .008) / 1.10) - (aba + rb - .02) / 2) - (aba - rb + .02) / 2 - .012 * ruido(P * 16, 4), (H_ + (-aba - .05, -aba * 1.1 - .06, -.02), H_ + (aba + .05, aba * 1.1 + .06, .14)), t=.0055, borda=.006, alto=.003, osso='cabeca', cor=cor)
        casca(v, lambda P: cone(P) - .008, lambda P: np.abs(P[:, 2] - Z - .020) - .014, (H_ + (-.16, -.18, .02), H_ + (.16, .20, .14)), t=.0040, borda=.003, alto=.002, osso='cabeca')
    if f == 'a': chapeu(.225, .20, .06, None); v.mat = 'couro'; v.cor = np.array(hexa('#4a321f')); return [h, v]
    if f == 'b': chapeu(.240, .33, .14, None, cai=.02); pn = gp('osso', '#c9bda0', 220, .0046, sujo=.3); [k.penas(pn, H_ + (.112, .02 + .02 * i, .09), (.15, .8, .8), 1, .20 - .04 * i, [['#2f7480', '#c9bda0'][i]], 'cabeca', 0, (0, 1, 0), .018) for i in range(2)]; return [h, v, pn]
    if f == 'c':
        capuz(k, h, boca=.125); o = gp('osso', '#a8987a', 900, .0058, sujo=.8)
        for s_ in (1, -1): q = lambda *u: H_ + np.array(u) * (s_, 1, 1); k.chifre(o, [q(.075, .0, .120), q(.15, .03, .185), q(.215, .04, .255), q(.225, .01, .345)], .017, .004, 'cabeca'); k.chifre(o, [q(.15, .03, .185), q(.17, -.03, .245), q(.16, -.06, .295)], .011, .003, 'cabeca'); k.chifre(o, [q(.215, .04, .255), q(.275, .05, .300), q(.300, .03, .350)], .010, .003, 'cabeca')
        fo = gp('planta', '#5c6e2c', 380, .0056); r = np.random.default_rng(4); [placa(fo, H_ + np.array((S(a) * .122, -C(a) * .142 + .01, .085 + r.uniform(-.012, .012))), (S(a), -C(a), .5), .016, .030, curva=(.03, .06), quina=.2, tipo='gota', cima=(r.uniform(-1, 1), r.uniform(-1, 1), .4), osso='cabeca', cor=H('#5c6e2c', r.uniform(.7, 1.3)), borda=0, t=.003) for a in np.linspace(0, T2, 13)[:-1]]; return [h, o, fo]
    if f == 'd':
        capuz(k, h, boca=.120)
        for i in range(9): a = math.radians(-72 + 18 * i); L_ = .06 + .085 * C(a) ** 2 * (1 if i % 2 == 0 else .6); p = H_ + np.array((S(a) * .120, -.080 - .02 * C(a), .040 + .115 * C(a))); v.cap(tuple(p), tuple(p + np.array((S(a), -.05, C(a))) * L_), .0085, .0015, osso='cabeca'); (i % 2 == 0) and lz.elip(tuple(p + np.array((S(a), -.05, C(a))) * L_ * .35 + (0, -.006, 0)), (.0075, .006, .011), osso='cabeca')
        v.alvo = 620; return [h, v, lz]
    if f == 'e':   # capuz com auréola de astros
        capuz(k, h, boca=.120, ponta=1); C0 = H_ + (0, .085, .075); v.toro(tuple(C0), .205, .0055, R=rot(90, 0, 0), osso='cabeca'); v.toro(tuple(C0), .180, .0030, R=rot(90, 0, 0), osso='cabeca')
        for i in range(12): a = i * T2 / 12; v.cap(tuple(C0 + (S(a) * .205, 0, C(a) * .205)), tuple(C0 + (S(a) * (.265 if i % 3 == 0 else .235), 0, C(a) * (.265 if i % 3 == 0 else .235))), .0065, .0014, osso='cabeca'); (i % 3 == 0) and lz.elip(tuple(C0 + (S(a) * .205, -.004, C(a) * .205)), (.014, .010, .014), osso='cabeca')
        lz.elip(tuple(H_ + (0, -.122, .118)), (.010, .008, .015), osso='cabeca'); v.alvo = 1000; v.res = .0040; return [h, v, lz]
    def mitra(P): q = np.clip((P[:, 2] - Z) / .25, 0, 1); a = .108 * (1 + .16 * S(1) * np.sin(q * math.pi)) * (1 - .55 * q ** 3); return (np.hypot(P[:, 0] / 1.0, (P[:, 1] - H_[1] - .008) / (1.14 - .75 * q)) - a) * .7
    casca(h, mitra, lambda P: np.maximum(Z - .025 - P[:, 2], P[:, 2] - Z - .25 + 1.6 * np.abs(P[:, 0]) ** 1.25), (H_ + (-.17, -.18, 0), H_ + (.17, .20, .36)), t=.0060, borda=.006, alto=.004, osso='cabeca'); g2 = lambda P: mitra(P) - .009
    casca(v, g2, lambda P: np.minimum(np.abs(P[:, 2] - Z - .0) - .018, np.maximum(np.abs(P[:, 0]) - .014, np.maximum(P[:, 2] - Z - .20, Z - P[:, 2]))), (H_ + (-.17, -.18, 0), H_ + (.17, .20, .34)), t=.0040, borda=.0035, alto=.0025, osso='cabeca'); lz.elip(tuple(H_ + (0, -.132, .165)), (.016, .010, .022), osso='cabeca')
    for s_ in (1, -1): pano(h, tuple(H_ + (s_ * .055, .125, .05)), (0, 1, .1), .026, .32, dobras=.004, nd=2, abre=1.2, raio=.3, osso=um({'cabeca': .6, 'peito': .4}), rasgo=.02, cor=T['p2'])
    v.alvo = 640; return [h, v, lz]
# ================================================================ ROSTO, CABELO, MIUDEZAS
def rosto(k, f=None):
    V, H_, J = k.V, k.H, k.J; g = gp('pele', '#a87a5e', 3300, .0042, sujo=.12); g.tinge = PELE; e1, e2 = J['eye.L']; ex = abs(e1[0]); ez = e1[2]; bo = np.array(J['oris05'][1] if 'oris05' in J else J['jaw'][1]); V.chapa(g, -.0012, lambda P: np.maximum(V.parte('cabeca', 'pescoco', 'mandibula', 'peito', 'clavicula', corte=.40, e=.12)(P), (lambda q: np.linalg.norm(np.column_stack((q[:, 0] / .13, q[:, 1] / .15, np.minimum(q[:, 2], 0) / .20)) * (1 - sst(.0, .06, q[:, 2]))[:, None], axis=1) * .15 - .15)(P - k.nk - (0, 0, .10))), (H_ - (.2, .22, .34), H_ + .20), t=.004, borda=0); base_ = np.array(hexa('#a87a5e')); jb = J['jaw'][1]
    def pinta(P):
        x = np.abs(P[:, 0]); z = P[:, 2]; fr = P[:, 1] < H_[1] - .03; c = np.repeat(base_[None], len(P), 0); sob = sst(.0066, .0030, np.abs(z - ez - .0195 + .0045 * np.clip((x - ex) / .02, -1, 1.4) ** 2)) * sst(.030, .024, np.abs(x - ex)) * fr * np.clip(.72 + .55 * fluxo(P, (np.array((1, 0, .5))), .0016, .012, 3), 0, 1) * (1 - .55 * sst(ex - .004, ex + .026, x))
        bz = jb[2] + .047; la = sst(1.1, .6, np.hypot(P[:, 0] / .026, (z - bz) / .0105)) * fr; bch = np.exp(-((x - .038) / .018) ** 2 - ((z - ez + .040) / .016) ** 2) * fr; ca = sst(.02, .06, z - ez - .035 - .02 * sst(.0, .06, P[:, 1] - H_[1] + .05)) * 0; som = np.exp(-((x - ex) / .020) ** 2 - ((z - ez - .004) / .011) ** 2) * fr
        c = c * (1 - .25 * som)[:, None]; c = c + .35 * bch[:, None] * (np.array([.72, .38, .30]) - c); c = c + .75 * la[:, None] * (np.array([.56, .29, .25]) - c); cil = np.hypot((x - ex) / .0185, (z - ez - .0005) / .0092); cil = sst(.80, .95, cil) * sst(1.32, 1.12, cil) * sst(-.001, .003, z - ez) * fr; c = c + .85 * cil[:, None] * (np.array([.09, .055, .045]) - c); return c + .92 * sob[:, None] * (np.array([.12, .085, .065]) - c)
    g.pinta = pinta; V.c.fino(); v, t = V.c.vf, V.c.tf; rec = np.minimum(np.maximum(V.parte('cabeca', 'pescoco', 'mandibula', 'peito', 'clavicula', corte=.40, e=.12)(v), (lambda q: np.linalg.norm(np.column_stack((q[:, 0] / .13, q[:, 1] / .15, np.minimum(q[:, 2], 0) / .20)) * (1 - sst(.0, .06, q[:, 2]))[:, None], axis=1) * .15 - .15)(v - k.nk - (0, 0, .10))), np.where(np.abs(v[:, 0]) < .07, H_[2] - .150, H_[2] - .10) - v[:, 2])
    W0 = V.W; g.p[:] = [(*q[:3], (lambda P: (lambda w: {**w, 'cabeca': w.get('cabeca', 0) + np.clip(1 - sum(w.values()), 0, 1)})(W0(P))), *q[4:]) for q in g.p]
    t = t[(rec[t] < 0).all(1)]; e1_, e2_ = np.array(e1), np.array(e2); u, t = np.unique(t, return_inverse=True); t = t.reshape(-1, 3); v = v[u]; tn = cKDTree(v); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); vn = np.stack([np.bincount(t.ravel(), np.repeat(fn[:, q], 3), len(v)) for q in range(3)], 1); vn /= np.linalg.norm(vn, axis=1)[:, None] + 1e-12
    def normal(P): d, i = tn.query(P, k=4); w = 1 / (d + 1e-4); n = (vn[i] * w[:, :, None]).sum(1); return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)
    g.malha = (v, t, normal); r_ = np.sort(np.linalg.norm(v - e1_, axis=1))[:12].mean() * 1.0; print('olho', e1_, e2_, r_, len(v), len(t))
    o = gp('pele', '#d8d2c8', 320, .0028, sujo=0)
    for s_ in (1, -1): o.elip((s_ * ex, e1_[1], e1_[2]), (r_, r_, r_), osso='cabeca')
    def iris(P):
        s_ = np.sign(P[:, 0]); dx = np.abs(P[:, 0]) - ex; dz = P[:, 2] - ez; q = np.hypot(dx, dz); c = np.repeat(np.array([[.86, .84, .81]]), len(P), 0) * (1 - .25 * sst(.0, .007, dz))[:, None]; ir = np.array([.16, .42, .56]) * (.75 + .8 * sst(.003, -.006, dz))[:, None]; k = sst(.0074, .0066, q)[:, None]; c = c + k * (ir - c); k = (sst(.0056, .0068, q) * sst(.0080, .0070, q))[:, None]; c = c + .8 * k * (np.array([.03, .06, .09]) - c); k = sst(.0033, .0026, q)[:, None]; c = c + k * (.015 - c); br = sst(.0019, .0012, np.hypot(dx * s_ - .0024, dz - .0028))[:, None]; return c + br * (1. - c)
    o.pinta = iris
    return [g, o]
def mechas(k, g, raizes, fim, r0=.012, r1=.003, seg=6, onda=.006, osso='cabeca', folga=.006, sem=1, cai=None):
    """Cada mecha nasce no couro cabeludo e escorre pela cabeça até o destino (fim(p) -> ponto)."""
    r = np.random.default_rng(sem); V = k.V
    for p in raizes:
        q = np.array(fim(p), float); P = [np.array(p, float) + (q - p) * t for t in np.linspace(0, 1, seg)]; ps = []
        for i, x in enumerate(P):
            y, N = V.cola(x, folga + r.uniform(0, .006)); y = y[0]
            if cai is not None and x[2] < cai: y = np.array(x) if np.linalg.norm(x[:2] - k.H[:2]) > np.linalg.norm(y[:2] - k.H[:2]) else y
            ps.append(y + r.normal(0, onda, 3) * min(i, 2) / 2)
        for i in range(seg - 1): u = lambda t: r0 + (r1 - r0) * (t / (seg - 1)) ** 1.6; g.cap(tuple(ps[i]), tuple(ps[i + 1]), u(i), u(i + 1), osso=osso if callable(osso) else osso)
def _couro_cab(k, g, inf=.007, borda=None):   # touca de cabelo colada no crânio com linha do cabelo natural
    H_ = k.H; ez = k.ey[2]; k.V.chapa(g, lambda P: inf * .55 + .003 * fluxo(P, (0, 1, -.5), .012, .10, 3), lambda P: np.maximum.reduce([(ez + .066 - .10 * sst(-.075, .0, P[:, 1] - H_[1]) - .06 * sst(.02, .09, P[:, 1] - H_[1])) - P[:, 2] + .004 * ruido(P * 60, 2)]) , (H_ - (.14, .16, .15), H_ + .16), 'cabeca', t=.0045, borda=0)
CAB = '#8c8780'
def mechao(k, g, raiz, dirs, r0, osso='cabeca', solta=.010, n=7):
    """Mecha grossa de herói: sai do couro, levanta e cai em curva, afinando na ponta. dirs = lista de avanços (m)."""
    P = [np.array(raiz, float)]; [P.append(P[-1] + np.array(d, float)) for d in dirs]; P = np.array(P); t = np.linspace(0, 1, len(P)); u = np.linspace(0, 1, n); from scipy.interpolate import CubicSpline; X = CubicSpline(t, P)(u); H_ = k.H
    for i in range(n):
        y, N = k.V.cola(X[i], .004 + solta * math.sin(math.pi * min(u[i] * 1.1, 1)) ** .7); y = y[0]
        if np.linalg.norm(y - H_) > np.linalg.norm(X[i] - H_) or i < 2: X[i] = y
    R = r0 * (1 - u ** 2.2) ** .75 * (.70 + .30 * np.sin(np.pi * np.minimum(u * 1.6, 1))) + .0014
    for i in range(n - 1): g.cap(tuple(X[i]), tuple(X[i + 1]), R[i], R[i + 1], osso=osso)
def _cr(H_, a, h, f=0.):   # ponto do couro cabeludo: a = volta (0 = testa), h = altura sobre o centro
    q = math.sqrt(max(.04, 1 - (h / .137) ** 2)); return H_ + np.array((S(a) * .088 * q, .008 - C(a) * .104 * q, h))
def cabelo_curto(k, f=None):   # penteado para trás, com topete e lados rentes
    g = gp('cabelo', CAB, 3000, .0036, k=.0016, dir=(0, .8, -.6), sujo=.1); _couro_cab(k, g, .010); H_ = k.H; r = np.random.default_rng(3)
    for h, a_, n, r0, sobe in ((.100, 1.05, 8, .0150, .034), (.122, 1.5, 7, .0155, .026), (.132, 2.6, 7, .0150, .014)):
        for i in range(n): a = -a_ + 2 * a_ * i / (n - 1) + r.normal(0, .05); p = _cr(H_, a, h - .030 * (abs(a) > .75) * (h < .11)); s_ = S(a); mechao(k, g, p, [(s_ * .010, -.004 + .012 * abs(s_), sobe), (s_ * .014 + .006, .038, sobe * .35), (s_ * .010 + .004, .046, -.018), (s_ * .004, .026, -.034)], r0 * r.uniform(.9, 1.1), solta=.014)
    for s_ in (1, -1):
        for i in range(7): a = s_ * (1.15 + .30 * i); mechao(k, g, _cr(H_, a, .074 - .004 * i), [(s_ * .003 * C(a), .016, -.012), (0, .016, -.020), (0, .010, -.020)], .0112, solta=.005, n=5)
    return [g]
def cabelo_longo(k, f=None):   # solto até o ombro, repartido
    g = gp('cabelo', CAB, 3600, .0040, k=.0018, dir=(0, .3, -1), sujo=.1); _couro_cab(k, g, .010); H_ = k.H; r = np.random.default_rng(5); W = lambda P: {'cabeca': sst(-.22, -.05, P[:, 2] - H_[2]), 'peito': 1 - sst(-.22, -.05, P[:, 2] - H_[2])}
    for cam, (n, r0, comp) in enumerate(((15, .0175, .30), (13, .0165, .25))):
        for i in range(n):
            a = math.radians(48 + 264 * i / (n - 1)) + r.normal(0, .04); s_, c_ = S(a), -C(a); L_ = comp * (.78 if abs(s_) > .9 and c_ < 0 else 1) * r.uniform(.92, 1.06); p = H_ + np.array((s_ * .016, .0 + c_ * .020 - .006, .136)); mechao(k, g, p, [(s_ * .060, c_ * .066, -.012 - .004 * cam), (s_ * .032, c_ * .036, -.072), (s_ * .010, .008 + c_ * .012, -.09), (s_ * .008, .010, -L_ * .30), (-s_ * .010, -.012, -L_ * .22)], r0, W, .012, 9)
    for s_ in (1, -1): [mechao(k, g, H_ + (s_ * (.010 + .010 * j), -.062 - .010 * j, .122 - .004 * j), [(s_ * .034, -.030 + .006 * j, .006), (s_ * .034, .010, -.040), (s_ * .012, .012, -.070), (s_ * .002, .004, -.060)], .0128, W, .010, 8) for j in range(3)]
    return [g]
def cabelo_coque(k, f=None):   # puxado para trás, nó no alto e franja solta
    g = gp('cabelo', CAB, 3000, .0036, k=.0016, dir=(0, 1, .3), sujo=.1); _couro_cab(k, g, .010); H_ = k.H; b = H_ + (0, .098, .118)
    for a in np.linspace(-2.7, 2.7, 26): p = _cr(H_, a, .078 - .060 * sst(1.1, 1.7, abs(a))); d = b - p; mechao(k, g, p, [d * .30 + (S(a) * .012, 0, .014), d * .36 + (0, 0, .008), d * .34 - (S(a) * .012, 0, .022)], .0112, solta=.006, n=6)
    g.elip(tuple(b + (0, .014, .016)), (.044, .042, .042), osso='cabeca')
    for i in range(6): a = i * T2 / 6; g.cap(tuple(b + (C(a) * .020, .030, S(a) * .020 + .016)), tuple(b + (C(a + 1.4) * .040, .022, S(a + 1.4) * .040 + .016)), .016, .010, osso='cabeca')
    for s_ in (1, -1): mechao(k, g, H_ + (s_ * .030, -.080, .108), [(s_ * .030, -.018, -.010), (s_ * .026, .006, -.050), (s_ * .004, .006, -.055)], .0086, solta=.010)
    c = gp('ouro', '#d6a44a', 90, .0046); c.toro(tuple(b + (0, -.004, .0)), .036, .007, R=rot(60), osso='cabeca'); return [g, c]
def barba(k, f=None):
    g = gp('cabelo', CAB, 2000, .0038, k=.0016, dir=(0, -.2, -1), sujo=.1); H_ = k.H; ez = k.ey[2]; jb = np.array(k.J['jaw'][1]); bz = jb[2] + .047; V = k.V; W = um({'mandibula': .75, 'cabeca': .25})
    V.chapa(g, lambda P: .0022 + .003 * fluxo(P, (0, -.2, -1), .006, .05, 3), lambda P: np.maximum.reduce([P[:, 2] - (bz + .012 + .55 * np.clip(np.abs(P[:, 0]) - .035, 0, 1)), P[:, 1] - H_[1] + .010, -(np.hypot(P[:, 0] / .029, (P[:, 2] - bz + .001) / .0072) - 1) * .01, jb[2] - .035 - P[:, 2]]), (H_ - (.12, .17, .18), H_ + (.12, .05, .05)), W, t=.0055, borda=0)
    r_b = np.random.default_rng(4)
    for i in range(80): a = math.radians(-70 + 140 * r_b.random()); u = r_b.random(); p = V.cola(jb + (S(a) * .060, .04 - .055 * C(a), .002 + .024 * u), .004)[0][0]; L_ = (.022 + .036 * C(a) ** 2) * (.75 + .5 * r_b.random()); q_ = p + (-S(a) * .010 + r_b.normal(0, .003), -.010, -L_); g.cap(tuple(p), tuple((p + q_) / 2 + (0, -.004, 0)), .0068, .0050, osso=W); g.cap(tuple((p + q_) / 2 + (0, -.004, 0)), tuple(q_), .0050, .0012, osso=W)
    for s_ in (1, -1): V.tira(g, [(0, H_[1] - .13, bz + .014), (s_ * .018, H_[1] - .13, bz + .012), (s_ * .036, H_[1] - .12, bz - .008)], .0055, .006, osso=W, n=14, t=.004, borda=0)
    return [g]
def capa(k, f=None):
    cp, nk = k.cp, k.nk; g = tinge(gp('pano', '#a39c92', 1300, .0084, dir=(0, .1, 1), sujo=.45, lama=.45), .10); pano(g, (0, cp[1] + .150, cp[2] + .01), (0, 1, .10), .200, 1.18, dobras=.030, nd=5, abre=1.75, raio=.32, osso=k.WC, rasgo=.14, sem=3, furos=.015, t=.0068, solto=.30)
    for i in range(3): g.toro((0, nk[1] + .012 + .006 * i, nk[2] - .012 + .024 * (2 - i)), .112 + .020 * i, .025 - .002 * i, R=rot(-14 + 5 * i, 4 * (-1) ** i, 0), osso='peito', achata=(1.12, .95), cor=H('#a39c92', .8 + .12 * (i % 2)))
    k.murca(g, H('#a39c92', .9), .26, .036); v = filete(TEMA['placa']['a'], 160); [placa(v, k.V.cola(nk + (s_ * .085, -.14, -.035), .050)[0][0], (s_ * .45, -1, .45), .022, .022, curva=(.05, .05), tipo='oval', osso='peito', borda=.004, alto=.0025) for s_ in (1, -1)]; return [g, v]
def mascara(k, f=None):
    V, H_, ey = k.V, k.H, k.ey; t = gp('pano', '#4a2622', 560, .0054, dir=(1, .1, .1), sujo=.8); V.chapa(t, lambda P: .0072 + .004 * fluxo(P, (1, 0, .25), .015, .12, 4), lambda P: np.maximum(P[:, 2] - ey[2] + .022 + .08 * np.abs(P[:, 0]), H_[2] - .155 - P[:, 2] + .5 * np.clip(-P[:, 1] + H_[1] - .10, 0, 1) * -1), (H_ - .20, H_ + .16), um({'cabeca': .85, 'pescoco': .15}), t=.0045, borda=.004, alto=.002)
    t.elip(tuple(H_ + (0, .118, -.045)), (.020, .016, .016), osso='cabeca'); [pano(t, tuple(H_ + (s_ * .014, .125, -.05)), (s_ * .3, 1, .1), .016, .16, dobras=.004, nd=2, abre=1.5, raio=.3, osso='cabeca', rasgo=.2, sem=s_ + 4) for s_ in (1, -1)]; return [t]
def avental(k, f=None):
    g = gp('couro', '#6a4a30', 700, .0070, gasto=1., sujo=1.); V, yq, zq = k.V, k.yq, k.zq; V.chapa(g, .030, lambda P: np.maximum.reduce([np.abs(P[:, 0]) - .125 + .30 * np.clip(P[:, 2] - k.b0 - .02, 0, 1), P[:, 1] - yq + .02, P[:, 2] - k.ch[2] - .03, zq - .01 - P[:, 2]]), None, t=.0045, borda=.005, alto=.002); pano(g, (0, yq - .190, zq + .01), (0, -1, .05), .150, .46, dobras=.008, nd=3, abre=1.12, raio=.20, osso=k.WS, rasgo=.05, sem=3); k.cinto(g, None, .03, .012, .034, 0, '#3a2516')
    for s_ in (1, -1): V.tira(g, [(s_ * .075, yq - .2, k.ch[2] + .02), k.nk + (s_ * .075, -.10, -.02), k.nk + (s_ * .070, .02, .02), k.nk + (s_ * .05, .12, -.04)], .010, .026, osso='peito', t=.0036, borda=0, cor='#3a2516')
    return [g]
# ================================================================ lista e saída
PECAS = {f'{p}_{l}' + ('' if f == 'a' else '_' + f): (globals()[f'{p}_{l}'], f) for p in ('peito', 'cabeca', 'pes') for l in ('placa', 'couro', 'pano') for f in F_} | {n: (globals()[n], None) for n in ('rosto', 'peito_nu', 'pes_nu', 'cabelo_curto', 'cabelo_longo', 'cabelo_coque', 'barba', 'capa', 'mascara', 'avental')}
def tamanho(n): return 1024 if n.startswith('peito') or n == 'rosto' else 512
def vestir_(o, arm): m = o.modifiers.new('Armature', 'ARMATURE'); m.object = arm; o.parent = arm
def fazer(raiz, n, px=None):
    limpar(); k = Kit(); fn, f = PECAS[n]; gs = [g for g in fn(k, f) if g.p]; d = esculpe('gente_' + n, gs, px or tamanho(n), sombra=14, foco=((k.H, .16, 1.6) if n in ('rosto',) else None)); o = leve(d, gs, f'{raiz}/texturas/c'); o.name = n; o.data.name = n; arm = esqueleto('Esqueleto', k.O); vestir_(o, arm); exportar(f'{raiz}/modelos/gente/{n}.glb', [arm, o]); print('PRONTO', n, 'tri', len(d['F']), flush=True)
if __name__ == '__main__':
    raiz, L = sys.argv[1], sys.argv[2]; px = int(sys.argv[3]) if len(sys.argv) > 3 else None; TMP = os.environ.get('TMPDIR', '/tmp')
    if L == 'esqueleto': import passos; passos.fazer(raiz); os._exit(0)
    L = list(PECAS) if L == 'todos' else L.split(',')
    if len(L) == 1: fazer(raiz, L[0], px); os._exit(0)
    fila = L[:]; vivos = []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, raiz, n] + sys.argv[3:], stdout=open(f'{TMP}/pes_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.4)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{TMP}/pes_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + ' ' + ' | '.join(t.splitlines()[-3:]), round(time.time() - v[1]), 's', flush=True)
