"""Criaturas próprias do Ferrovento: corpo com anatomia real (corpo.py), chapa moldada no músculo, pano com ossos próprios
e movimento de ator (captura.py). uso: monstros.py <pasta> <fera>_<corpo|arma> [textura]"""
from corpo import *; from motor import _uniao; from captura import Ator, Clipe, fios, peso_fios, arco, orto, _rot; import pickle
from heroi import ACO, ACO2, ACO3, COURO, COURO2, COURO3, RUBRO, V3
MC_ = 'macrodetails/'; X_ = (1, 0, 0); Y_ = (0, 1, 0); PF = np.array(hexa('#7a5a34'))
def elos(l): return {**l}
def aneis(cx, cy, z0, z1, rx, ry, n, seg, abre=1.4, a0=0., a1=T2):   # colunas de uma saia em volta do quadril
    L = []
    for i in range(n): a = a0 + (a1 - a0) * i / (n if a1 - a0 > 6.2 else n - 1); L.append([(cx + S(a) * rx * (1 + (abre - 1) * k / seg), cy - C(a) * ry * (1 + (abre - 1) * k / seg), z0 + (z1 - z0) * k / seg) for k in range(seg + 1)])
    return L
def pelo(g, V, rec, bb, comp=.05, osso=None):   # pelagem em tufos em cima do corpo
    def d(P): r = rec(P); h = comp * (.62 + .22 * ruido(P * 8, 3) + .42 * fluxo(P, g.dir, .040, .16, 4) + .20 * fluxo(P, g.dir, .024, .10, 5)) * sst(.004, -.045, r + .020 * fluxo(P, g.dir, .040, .16, 4)); return np.maximum((V.f(P) - h) * .75, r)
    g._add(d, bb, None, osso or V.W, False)
# ---------------------------------------------------------------- movimentos que não vêm de captura
def mira(A, c, t0, t1, d, lado='.R', e=.12):
    """Entre t0 e t1 (segundos) a arma aponta para d, entrando e saindo suave."""
    t = np.arange(c.n) / 30; return segura(A, c, d, lado, sst(t0 - e, t0, t) * sst(t1 + e * 2, t1, t))
def segura(A, c, d, lado='.R', q=1.):
    """Gira o punho para a arma apontar para d (no mundo), sem quebrar o pulso."""
    m = 'mao' + lado; a = 'arma' + lado; v = np.einsum('nij,j->ni', c.D[m], A.dir[a]); R = arco(v, np.broadcast_to(np.array(d, float), v.shape)); q = np.asarray(q, float).reshape(-1, 1, 1); R = orto(X3_ * (1 - q) + R * q); c.D[m] = R @ c.D[m]; c.D[a] = c.D[m].copy(); return c
X3_ = np.eye(3)
def boca(A, c, g):   # abre a mandíbula (graus por quadro) no espaço da cabeça
    if 'mandibula' in c.D: c.D['mandibula'] = c.D['cabeca'] @ _rot('X', np.broadcast_to(np.asarray(g, float), (c.n,)))
    return c
def tranco(A, base, T=.55, f=1.):
    """Reação de dano: o impacto entra no peito e corre pela coluna com atraso."""
    n = int(T * 30) + 1; i = np.arange(n) % base.n; c = Clipe({b: base.D[b][i * 0].copy() for b in base.D}, base.raiz[i * 0].copy()); t = np.arange(n) / 30; k = lambda at, w=15: np.exp(-7.5 * np.maximum(t - at, 0)) * np.sin(np.maximum(t - at, 0) * w) * (t > at); fe = np.clip((T - t) / .15, 0, 1)
    A.soma(c, 'coluna', -26 * f * k(.0) * fe); A.soma(c, 'peito', -24 * f * k(.02) * fe); A.soma(c, 'peito', 18 * f * k(.0) * fe, 'Z'); A.soma(c, 'cabeca', 34 * f * k(.05) * fe); [A.soma(c, 'braco' + s, -22 * f * k(.04) * fe) for s in ('.L', '.R')]; c.raiz[:, 1] += .16 * f * k(0, 9) * fe; c.raiz[:, 2] -= .05 * f * np.abs(k(0)) * fe; A.chao(c) if 0 else None; return c
def _desaba(A, c, t0, t1, folga=.075, arma=(1.05, .035)):   # arma = (comprimento da mão à ponta, raio da ponta)
    """Quem morre solta os braços: ombro, cotovelo, mão e arma descem até o chão entre t0 e t1."""
    t = np.arange(c.n) / 30; q = sst(t0, t1, t)[:, None, None]
    for l in ('.L', '.R'):
        fora = c.D['peito'][-1] @ np.array((1. if l == '.L' else -1., 0, 0)); fora[2] = 0; fora /= np.linalg.norm(fora)
        for o in ('braco', 'antebraco'):
            P = A.fk(c); v = np.einsum('nij,j->ni', c.D[o + l], A.dir[o + l]); L = np.linalg.norm(A.dir[o + l]); h = v[-1] * (1, 1, 0); h = h / L + .75 * fora; h /= np.linalg.norm(h); dz = np.clip((folga + (.02 if o == 'braco' else 0) - P[o + l][:, 2]) / L, -.8, .3); d = h * np.sqrt(1 - dz ** 2)[:, None]; d[:, 2] = dz; R = orto(X3_ * (1 - q) + arco(v, d) * q); p = [b for b in A.ordem if b.endswith(l) and b[:-2] in ('braco', 'antebraco', 'mao', 'arma') and not (o == 'antebraco' and b[:-2] == 'braco')]
            for b in p: c.D[b] = R @ c.D[b]
    w = c.D['antebraco.R'][-1] @ A.dir['antebraco.R']; w[2] = 0; w /= np.linalg.norm(w); w = w + .5 * np.array((-w[1], w[0], 0)); w /= np.linalg.norm(w)
    w = np.repeat(w[None], c.n, 0); h = w[0, :2] / np.linalg.norm(w[0, :2])
    for _ in range(4): z = A.fk(c)['arma.R'][:, 2]; w[:, 2] = np.clip((arma[1] - z) / arma[0], -.6, .6); w[:, :2] = h * np.sqrt(1 - w[:, 2:] ** 2); mira(A, c, t1, 99., w, e=t1 - t0)
    return float(A.fk(c)['arma.R'][t > t1 - .1, 2].min())
def desaba(A, c, t0, t1, folga=.075, arma=(1.05, .035), cabo=.03):   # sobe o punho até o cabo descansar em cima do piso
    D0 = {b: R.copy() for b, R in c.D.items()}
    for _ in range(6):
        c.D = {b: R.copy() for b, R in D0.items()}; z = _desaba(A, c, t0, t1, folga, arma)
        if abs(z - cabo) < .008: break
        folga += (cabo - z) * .8
    print('  queda: cabo a', round(z, 3), 'm'); return c
def finaliza(A, arm, cl, vento={}):
    for n, c in cl.items(): A.pano(c, vento.get(n, 0.)); A.grava(arm, n, c)
class Molde:
    """Base: CORPO = argumentos do Corpo; TEC = tecidos (preenchido por panos())."""
    _pronto = {}; GRADE = .006
    @classmethod
    def base(K):
        if K.__name__ not in Molde._pronto:
            c = Corpo(**K.CORPO); O = ossos_de(c); ex, tec = K.panos(c, O); O |= ex; Molde._pronto[K.__name__] = (c, O, tec)
        return Molde._pronto[K.__name__]
    @classmethod
    def panos(K, c, O): return {}, []
    @classmethod
    def veste(K): c, O, tec = K.base(); V = Veste(c, K.GRADE); return V, c, O
def comperna(W, zq, yq, q=.42):   # a saia acompanha um pouco a coxa: perna aberta não sai do pano
    def g(P):
        r = dict(W(P)); x = P[:, 0]; h = q * sst(zq - .04, zq - .30, P[:, 2]) * sst(.0, .06, np.abs(x)) * sst(.20, .02, P[:, 1] - yq); r = {b: v * (1 - h) for b, v in r.items()}; r['coxa.L'] = h * (x > 0); r['coxa.R'] = h * (x <= 0); return r
    return g
def caps(e=1., extra=()): return dict(capsulas=[('coxa.L', 'canela.L', .095 * e), ('coxa.R', 'canela.R', .095 * e), ('canela.L', 'pe.L', .07 * e), ('canela.R', 'pe.R', .07 * e), ('quadril', 'peito', .15 * e), *extra])
# ================================================================ CARRASCO
class Carrasco(Molde):
    """Bruto da forja, 2,65 m: costas e braços enormes, máscara de ferro com galhada, pele rachada de brasa, malho de bigorna."""
    GRADE = .009
    CORPO = dict(alvos={MC_ + 'caucasian-male-young': 1, MC_ + 'universal-male-young-maxmuscle-maxweight': .60, MC_ + 'universal-male-young-maxmuscle-averageweight': .70, 'torso/torso-muscle-dorsi-incr': 1., 'torso/torso-muscle-pectoral-incr': .7, 'torso/torso-vshape-incr': .7},
        pose={'spine03': [(10, X_)], 'spine01': [(12, X_)], 'neck01': [(20, X_)], 'head': [(-30, X_)], 'upperleg01.L': [(-12, X_), (-3, Y_)], 'lowerleg01.L': [(18, X_)], 'foot.L': [(-6, X_)]},
        escala={'head': (.80, .80), 'upperarm01.L': (1.22, 1.12), 'upperarm02.L': (1.22, 1.12), 'lowerarm01.L': (1.32, 1.15), 'lowerarm02.L': (1.32, 1.15), 'wrist.L': (1.4, 1.35), 'clavicle.L': (1.15, 1.2), 'shoulder01.L': (1.25, 1.2), 'neck01': (1.25, .8), 'neck02': (1.2, .8), 'spine02': (1.12, 1.), 'spine01': (1.15, 1.), 'foot.L': (1.15, 1.15)}, alt=2.65, nitido=.8, punho={'.L': 62, '.R': 72})
    @classmethod
    def panos(K, c, O):
        z = c.J['upperleg01.L'][0][2] + .16; y = c.J['root'][0][1] - .03; K.zq, K.yq = z, y; a, t = fios('saia', 'quadril', aneis(0, y, z, .62, .33, .30, 10, 4, 1.25)); return a, [t]
    @classmethod
    def corpo(K):
        V, c, O = K.veste(); J = V.J; r = np.random.default_rng(5); zq, yq = K.zq, K.yq; sai = {b: o for b, o in O.items() if b.startswith('saia')}; WS = peso_fios(sai, 'quadril', zq, .10); L = '.L'
        g = G('carne', '#74584a', k=.012, res=.0135, dec=.17, dir=(.1, .1, 1), sujo=.55, relevo=.30); V.pele(g); g.k = 0
        lz = G('luz', '#ff6a1c', k=0, res=.0075, dec=.22)   # veias de brasa: rachaduras que abrem no peito e no ombro direito
        o1, o2 = V.osso('braco.R'); pe = J['spine02'][1]
        def racha(P): e, _, _ = celulas(P + .03 * np.stack([ruido(P * 9, 6 + k) for k in range(3)], 1), .125, 7); d = np.minimum(np.linalg.norm((P - o1) / (.42, .40, .46), axis=1), np.linalg.norm((P - (pe + (-.10, -.25, .02))) / (.36, .34, .34), axis=1)); return (e - .11 * np.clip(1.05 - d, 0, 1)) * .06
        V.chapa(lz, .0005, lambda P: racha(P), t=.0045, borda=0)
        o = G('osso', '#74644e', k=.010, res=.0095, dec=.16, dir=(1, .2, .2), sujo=.9); H_ = V.cc; e = V.ch[0] / .205
        ga = [((.09, .02, .10), (.24, .10, .26), .040), ((.24, .10, .26), (.40, .12, .32), .033), ((.40, .12, .32), (.52, .04, .47), .026), ((.24, .10, .26), (.23, .03, .47), .026), ((.40, .12, .32), (.41, .01, .52), .022), ((.52, .04, .47), (.54, -.07, .62), .017), ((.12, .04, .14), (.17, -.13, .25), .022), ((.40, .12, .32), (.55, .16, .33), .016)]
        for i, (a, b, r0) in enumerate(ga):
            for s_ in (1, -1):
                if s_ < 0 and i in (4, 5): continue
                q = lambda v: tuple(H_ + np.array(v) * (s_, 1, 1) * e); o.cap(q(a), q(b), r0 * e, (r0 * .74 if i in (0, 1, 2) else .004) * e, osso='cabeca')
        sp = [J[b][0] for b in ('neck01', 'spine01', 'spine02', 'spine03', 'spine04')]   # espinhos quebrados nas costas, irregulares
        for i in range(7):
            t = i / 6 * 2.7; k = int(t); p = sp[k] + (sp[k + 1] - sp[k]) * (t - k) + (r.uniform(-.05, .05), .3, .04); X, N = V.cola(p, -.02); L_ = r.uniform(.13, .27) * (1.15 - .10 * i); d = N[0] + (r.uniform(-.25, .25), .25, .35); d /= np.linalg.norm(d); w = max((w_ := V.W(X)), key=lambda q: w_[q][0]); m = X[0] + d * L_ * .55; o.cap(tuple(X[0]), tuple(m), .040, .026, osso=w); o.cap(tuple(m), tuple(m + (d + (r.uniform(-.2, .2), .1, .4)) * L_ * .45), .026, .005 if i % 3 else .016, osso=w)
        f = G('ferro', '#55504c', k=0, res=.0088, dec=.12, gasto=1., folheado=PF)
        ey = J['eye.L'][0]; ex, ez = abs(ey[0]), ey[2]   # máscara: chapa colada no rosto, frestas, grade na boca
        def fenda(P): x = np.abs(P[:, 0]); z = P[:, 2] - ez; ol = np.maximum(np.abs(z - .20 * (x - ex)) - .015 * e, np.maximum(.016 * e - x, x - .072 * e)); gr = np.min([np.maximum(np.abs(x - q * e) - .0065 * e, np.abs(z + .125 * e) - (.050 - .5 * q) * e) for q in (0., .027, .054)], 0); return np.maximum(np.minimum(ol, gr), P[:, 1] - H_[1])
        V.chapa(f, lambda P: .018 + .022 * np.exp(-(P[:, 0] / (.020 * e)) ** 2) * (P[:, 1] < H_[1]), lambda P: np.maximum.reduce([-fenda(P), P[:, 1] - H_[1] - .050 * e - .5 * (P[:, 2] - H_[2]) * (P[:, 2] > H_[2]), H_[2] - .135 * e - P[:, 2]]), (H_ - .24 * e, H_ + .24 * e), 'cabeca', t=.0085, borda=.011, alto=.007)
        V.chapa(f, .030, lambda P: np.maximum(np.abs(P[:, 2] - ez - .052 * e + .25 * np.abs(P[:, 0])) - .017 * e, P[:, 1] - H_[1] - .06 * e), (H_ - .24 * e, H_ + .24 * e), 'cabeca', t=.007, borda=.005, alto=.004, cor=ACO); [lz.elip((x * ex, ey[1] - .004 * e, ez), (.020 * e, .012 * e, .010 * e), osso='cabeca') for x in (1, -1)]
        a, b = V.osso('braco.L'); ax = (b - a) / np.linalg.norm(b - a); up = np.cross(np.cross(ax, (0, 0, 1)), ax); up /= np.linalg.norm(up); ou = up * .75 + np.array((.5, 0, .2)); ou /= np.linalg.norm(ou)   # ombreira: lâminas em telha que descem pelo braço
        for i in range(5):
            t = -.14 + .145 * i; p = a + (b - a) * t; q = ou + ax * (-.42 + .10 * i); q /= np.linalg.norm(q); X, N = V.cola(p + q * .20, .030 + .013 * (4 - i)); w = {'clavicula.L': max(0, .75 - .22 * i), 'braco.L': min(1, .25 + .22 * i)}
            placa(f, X[0], q, .225 - .012 * i, .092, curva=(.205, .30), quina=.05, cima=-ax, osso=(lambda w: lambda P: {k: np.full(len(P), v) for k, v in w.items()})(w), cor=ACO2 if i % 2 else None, deco=filigrana('centro', .0060), borda=.014, alto=.009, t=.0095)
            if i in (0, 1, 2): [f.cap(tuple(X[0] + np.cross(q, ax) * s_ * .10 - q * .01), tuple(X[0] + np.cross(q, ax) * s_ * .13 + (q * .8 + (0, 0, .3)) * (.20 - .03 * i)), .034, .004, osso='braco.L', cor=ACO) for s_ in ((-1, 1) if i != 1 else (0,))]
        for s_ in ('.L', '.R'):   # braçais e grevas moldados no músculo
            a, b = V.osso('antebraco' + s_); rc, bb = V.trecho(a, b, .16 if s_ == '.L' else .45, .90, .24); V.chapa(f, .016, rc, bb, 'antebraco' + s_, t=.010, borda=.015, alto=.009, deco=None)
            for i in range(4 if s_ == '.L' else 2): p = a + (b - a) * (.30 + .16 * i if s_ == '.L' else .56 + .2 * i); X, N = V.cola(p + np.array((.25 * (1 if s_ == '.L' else -1), .02, .16)), .02); f.cap(tuple(X[0]), tuple(X[0] + N[0] * .13), .026, .003, osso='antebraco' + s_, cor=ACO)
            a, b = V.osso('canela' + s_); rc, bb = V.trecho(a, b, .10, .84, .22, 118); V.chapa(f, .018, rc, bb, 'canela' + s_, t=.010, borda=.014, alto=.009); X, N = V.cola(a + (0, -.2, .01), .034); placa(f, X[0], N[0], .105, .115, curva=(.12, .16), quina=.2, tipo='oval', osso='canela' + s_, borda=.013, alto=.009, t=.009, cor=ACO)
        X, N = V.cola((0, yq - .5, zq - .06), .055); placa(f, X[0], (0, -1, .05), .15, .17, curva=(.26, .4), quina=.1, tipo='gota', osso='quadril', deco=filigrana('centro', .0060), borda=.014, alto=.010, t=.011, cor=ACO)
        c_ = G('couro', COURO, k=0, res=.0105, dec=.14, gasto=1.); q = V.parte('quadril', 'coluna', 'coxa', corte=.35, e=.3)
        for z, al, fo, co in ((zq, .075, .030, None), (zq + .10, .034, .024, COURO2)): V.chapa(c_, fo, lambda P, z=z, al=al: np.maximum(np.abs(P[:, 2] - z - .10 * (P[:, 1] - yq)) - al, q(P)), None, 'quadril', t=.010, borda=.008, alto=.005, cor=co)
        p1, p2 = J['shoulder01.R'][0], J['upperleg01.L'][0]; V.tira(c_, [p1 + (.02, .16, .08), p1 + (.10, -.10, .10), J['spine02'][0] + (0, -.4, .02), p2 + (.14, -.2, .22), p2 + (.16, .1, .20)], .048, .014, t=.008, borda=.007, alto=.004, cor=COURO2)
        a, b = V.osso('antebraco.R'); [V.chapa(c_, .010 + .006 * (i % 2), *V.trecho(a + (0, .02 * (-1) ** i, 0), b, .10 + .055 * i, .165 + .055 * i, .24), 'antebraco.R', t=.007, borda=0) for i in range(6)]
        a, b = V.osso('braco.R'); [V.chapa(c_, .009 + .005 * (i % 2), *V.trecho(a, b, .62 + .06 * i, .69 + .06 * i, .24), 'braco.R', t=.007, borda=0, cor='#4a3a2a') for i in range(4)]
        pr = G('ferro', '#3a3533', k=0, res=.0080, dec=.2, gasto=1.); V.corrente(pr, [p1 + (-.02, .20, .06), p1 + (.05, -.12, .14), J['spine02'][1] + (-.02, -.4, -.02), J['spine03'][0] + (.16, -.3, 0), J['spine04'][0] + (.36, .05, 0)], .040, .0115, .024); a = np.array(p1); [pr.toro(tuple(V.osso('antebraco.L')[1] + ((V.osso('antebraco.L')[0] - V.osso('antebraco.L')[1]) * .02) + (0, 0, -.055 * i - .06)), .034, .010, R=rot(0 if i % 2 else 90, 90, 0), osso='antebraco.L', achata=(1.3, .75)) for i in range(5)]
        pl = G('cabelo', '#2a211b', k=.02, res=.0125, dec=.20, dir=(0, .35, -1), sujo=.6); nk = J['neck01'][0]   # manto de pele nos ombros
        pelo(pl, V, lambda P: np.maximum.reduce([np.linalg.norm((P - nk - (0, .06, -.02)) / (.44, .34, .22), axis=1) * .3 - .3 + .06 * ruido(P * 7, 8), P[:, 2] - nk[2] - .16, .05 - np.linalg.norm(P - V.cc, axis=1) + .10 * e]), (nk - (.6, .55, .5), nk + (.6, .6, .35)), .070)
        t_ = G('pano', '#3f2219', k=0, res=.0105, dec=.15, dir=(0, 0, 1), sujo=1., lama=.7, sangue=.15)
        for a, w, h, co, sm in ((0, .17, .80, None, 2), (180, .24, .86, None, 5), (62, .17, .62, '#2c241d', 7), (-62, .17, .60, '#2c241d', 9), (118, .16, .70, '#352a20', 11), (-118, .16, .66, '#352a20', 13)): u = math.radians(a); pano(t_, (S(u) * .33, yq - C(u) * .30, zq + .0), (S(u), -C(u), .06), w, h, dobras=.032, nd=4, abre=1.25, raio=.36, osso=WS, rasgo=.42, sem=sm, furos=.09, t=.0105, cor=co)
        return [g, lz, o, f, c_, pr, pl, t_]
    @classmethod
    def arma(K):
        """Malho de bigorna com brasa no meio."""
        f = G('ferro', '#4a4745', k=0, res=.0105, dec=.14, gasto=1., folheado=np.array(hexa('#7a5a34'))); cx = lambda P: np.linalg.norm(np.maximum(np.abs(P - (0, 0, 1.42)) - (.15, .27, .15) + .03, 0), axis=1) - .03; f._add(lambda P: np.maximum(cx(P), -(np.maximum(np.abs(np.abs(P[:, 1]) - .10) - .014, .118 - np.abs(P[:, 0])) * .9)), ((-.16, -.28, 1.26), (.16, .28, 1.58)), None, 'arma', False)
        for y in (-.27, .27): f.caixa((0, y, 1.42), (.175, .040, .175), .016, osso='arma', cor=ACO); [f.elip((x, y * 1.16, z), .022, osso='arma') for x in (-.11, .11) for z in (1.31, 1.53)]
        f.cap((0, 0, 1.56), (0, 0, 1.84), .046, .004, osso='arma'); f.cap((0, 0, 1.16), (0, 0, 1.30), .052, .060, osso='arma'); f.cap((0, 0, -.42), (0, 0, -.30), .012, .050, osso='arma'); [f.toro((0, 0, z), .046, .014, osso='arma') for z in (-.28, .30, 1.16)]
        l = G('luz', '#ff6a1c', k=0, res=.013, dec=.2); l.caixa((0, 0, 1.42), (.128, .22, .128), .02, osso='arma'); m = G('madeira', '#3b2a1c', k=.01, res=.011, dec=.2); m.cap((0, 0, -.32), (0, 0, 1.25), .038, .036, osso='arma'); c = G('couro', COURO2, k=.003, res=.009, dec=.2); [c.toro((0, 0, -.24 + .036 * i), .038, .010, R=rot(14), osso='arma') for i in range(14)]; return [f, l, m, c]
    @classmethod
    def animar(K, arm):
        c, O, tec = K.base(); A = Ator(O, {}, tec, caps(1.55)); B = Ator(O, {'coluna': 9, 'peito': 9, 'cabeca': -14}, tec, caps(1.55))
        P = A.ciclo('80_49', 850, 1012, 100, 160, vel=.8); A.soma(P, 'braco.L', 10, 'Y'); segura(A, P, (-.35, -.75, -.35)); n = P.n; t = np.arange(n) / (n - 1) * T2; A.soma(P, 'peito', 2.2 * np.sin(t)); boca(A, P, 5 + 5 * np.sin(t))
        cl = dict(parado=P, andar=A.ciclo('132_42', 180, 680, 115, 200, vel=.78), correr=B.ciclo('16_35', 1, 160, 70, 100, vel=.72), golpe1=A.golpe('79_01', [(57, 0), (95, .42), (114, .66), (133, .86), (150, 1.05), (215, 1.6)], P, bate=133), golpe2=A.golpe('120_02', [(640, 0), (690, .5), (712, .72), (766, 1.0), (783, 1.18), (840, 1.75)], P, bate=766), girar=A.golpe('124_07', [(300, 0), (322, .5), (341, .72), (380, 1.0), (440, 1.55)], P, bate=336),
            invocar=A.golpe('120_03', [(245, 0), (320, .5), (350, .85), (391, 1.05), (440, 1.4), (590, 2.0)], P, bate=391), dano=tranco(A, P, .6, .7), morrer=A.golpe('90_18', [(64, 0), (100, .55), (140, 1.05), (240, 1.9)], P, sai=0, bate=70, preso=False))
        segura(A, cl['andar'], (-.40, -.62, -.42), q=.8); segura(A, cl['correr'], (-.45, -.35, .75), q=.75); mira(A, cl['golpe1'], .84, 1.15, (-.05, -.86, -.50)); mira(A, cl['golpe2'], .98, 1.35, (-.10, -.98, -.10)); desaba(A, cl['morrer'], 0.75, 1.25)
        for k in ('golpe1', 'golpe2', 'girar', 'invocar'): m = cl[k].n; boca(A, cl[k], 24 * np.sin(np.linspace(0, math.pi, m)) ** .7)
        finaliza(A, arm, cl, dict(andar=1.4, correr=4.5))
# ================================================================ SOLDADO MORTO
class Ossudo(Molde):
    """Penitente: soldado que apodreceu dentro da armadura. Carne seca, olhos verdes, couraça comida de ferrugem, saia de malha."""
    CORPO = dict(alvos={MC_ + 'caucasian-male-young': 1, MC_ + 'universal-male-young-averagemuscle-averageweight': .4, MC_ + 'universal-male-old-averagemuscle-averageweight': .5, MC_ + 'universal-male-young-maxmuscle-averageweight': .55, 'torso/torso-vshape-incr': .4}, pose={'spine02': [(8, X_)], 'neck01': [(8, X_)], 'head': [(-10, X_)], 'jaw': [(9, X_)]}, alt=1.86, nitido=.8, punho={'.L': 35, '.R': 74})
    @classmethod
    def panos(K, c, O):
        z = c.J['upperleg01.L'][0][2] + .06; y = c.J['root'][0][1] - .02; K.zq, K.yq = z, y; a, t = fios('saia', 'quadril', aneis(0, y, z, .50, .175, .15, 10, 4, 1.3)); p = np.array(c.J['spine01'][1]); col = [[(x * (1 + .10 * k), p[1] + .125 + .03 * k, p[2] - .02 - .21 * k) for k in range(5)] for x in (-.13, -.045, .045, .13)]; b, u = fios('capa', 'peito', col); K.cp = p; return a | b, [t, u]
    @classmethod
    def corpo(K):
        V, c, O = K.veste(); J = V.J; r = np.random.default_rng(3); zq, yq = K.zq, K.yq; WS = peso_fios({b: o for b, o in O.items() if b.startswith('saia')}, 'quadril', zq, .06); WC = peso_fios({b: o for b, o in O.items() if b.startswith('capa')}, 'peito', K.cp[2] - .02, .05); H_ = V.cc
        g = G('carne', '#6d6552', k=.006, res=.0088, dec=.16, dir=(.1, .1, 1), sujo=.8, relevo=.24); V.pele(g); g.k = 0; ey = J['eye.L'][0]
        for s_ in (1, -1): g.elip((ey[0] * s_, ey[1] - .004, ey[2] - .002), (.0185, .020, .0145), osso='cabeca', corta=True)
        lz = G('luz', '#8dff6a', k=0, res=.0042, dec=.3); [lz.elip((ey[0] * s_, ey[1] + .010, ey[2] - .001), .0092, osso='cabeca') for s_ in (1, -1)]
        f = G('ferro', '#5a5049', k=0, res=.0054, dec=.12, gasto=1., folheado=PF); tr = V.parte('braco', 'antebraco', 'mao', 'clavicula', corte=.40, e=-.10); nk = J['neck01'][0]; b0 = J['spine04'][0][2] + .01
        V.chapa(f, lambda P: .020 + .012 * np.exp(-(P[:, 0] / .03) ** 2) * (P[:, 1] < yq), lambda P: np.maximum.reduce([tr(P), b0 - .05 * np.exp(-(P[:, 0] / .07) ** 2) * (P[:, 1] < yq) - P[:, 2], .108 - np.linalg.norm((P - nk - (0, -.03, .05)) * (1, 1, .62), axis=1), (.20 - ruido(P * 14, 4)) * .02 * (P[:, 0] < -.02) * (P[:, 2] < b0 + .13) - .9 * ((P[:, 0] >= -.02) | (P[:, 2] >= b0 + .13)), P[:, 2] - nk[2] - .005]), None, t=.0046, borda=.007, alto=.0040, deco=None)
        for i in range(3): V.chapa(f, .021 - .002 * i, lambda P, z=b0 - .010 - .036 * i: np.maximum(np.abs(P[:, 2] - z + .02 * np.exp(-(P[:, 0] / .06) ** 2) * (P[:, 1] < yq)) - .026, V.parte('braco', 'antebraco', 'mao', 'coxa', corte=.4, e=-.1)(P)), None, t=.0040, borda=.0045, alto=.003, cor=ACO2 if i % 2 else None)
        a, b = V.osso('braco.L'); ax = (b - a) / np.linalg.norm(b - a); up = np.array((.55, 0, .85)); up -= ax * (up @ ax); up /= np.linalg.norm(up)
        for i in range(4): t = -.12 + .19 * i; q = up * (1 - .06 * i) + ax * (-.4 + .16 * i); q /= np.linalg.norm(q); X, N = V.cola(a + (b - a) * t + q * .1, .022 + .005 * (3 - i)); w = {'clavicula.L': max(0, .7 - .25 * i), 'braco.L': min(1, .3 + .25 * i)}; placa(f, X[0], q, .100 - .005 * i, .046, curva=(.098, .14), quina=.05, cima=-ax, osso=(lambda w: lambda P: {k: np.full(len(P), v) for k, v in w.items()})(w), borda=.006, alto=.004, t=.0045, cor=ACO2 if i % 2 else None, deco=filigrana('trama', .0024))
        a, b = V.osso('antebraco.L'); V.chapa(f, .011, *V.trecho(a, b, .16, .92, .10), 'antebraco.L', t=.0045, borda=.006, alto=.004)
        for s_ in ('.L', '.R'): a, b = V.osso('canela' + s_); V.chapa(f, .013, *V.trecho(a, b, .10, .86, .11, 112), 'canela' + s_, t=.0045, borda=.006, alto=.004); X, N = V.cola(a + (0, -.1, .01), .024); placa(f, X[0], N[0], .052, .058, curva=(.058, .08), quina=.18, tipo='oval', osso='canela' + s_, borda=.006, alto=.004, t=.0045)
        zt = ey[2] + .032; V.chapa(f, .016, lambda P: np.maximum.reduce([zt - .055 * sst(-.02, .05, P[:, 1] - H_[1]) + .006 * ruido(P * 50, 4) - P[:, 2]]), (H_ - .16, H_ + .17), 'cabeca', t=.0046, borda=.007, alto=.0045); V.chapa(f, lambda P: .018 + .016 * np.exp(-(P[:, 0] / .006) ** 2), lambda P: np.maximum(np.abs(P[:, 0]) - .009, np.maximum(zt - .070 - P[:, 2], P[:, 1] - H_[1] + .02)), (H_ - .16, H_ + .17), 'cabeca', t=.004, borda=0, cor=ACO); f.cap(tuple(H_ + (0, 0, .125)), tuple(H_ + (.004, .01, .185)), .012, .003, osso='cabeca')
        m = G('malha', '#6a635b', k=0, res=.0070, dec=.10, sujo=1.); br = V.soma('braco'); a, b = V.osso('braco.R'); V.chapa(m, .010, V.trecho(a, b, -.35, .72, .12)[0], (np.minimum(a, b) - .16, np.maximum(a, b) + .16), t=.0045, borda=0); V.chapa(m, .012, lambda P: np.maximum(np.linalg.norm((P - nk - (0, .0, .03)) / (.115, .125, .085), axis=1) * .1 - .1, -9), (nk - .18, nk + .18), t=.005, borda=0)
        def sai(P): th = np.arctan2(P[:, 0], -(P[:, 1] - yq)); h = np.clip((zq + .02 - P[:, 2]) / .30, 0, 1.2); R = 1 + .16 * h + .04 * h * np.sin(th * 11 + 1); return (np.hypot(P[:, 0] / (.170 * R), (P[:, 1] - yq) / (.140 * R)) - 1) * .13
        casca(m, sai, lambda P: np.maximum(P[:, 2] - zq - .03, zq - .26 + .05 * ruido(np.column_stack((np.arctan2(P[:, 0], P[:, 1] - yq) * 3, 0 * P[:, 0], 0 * P[:, 0])), 3) - P[:, 2]), ((-.27, yq - .24, zq - .34), (.27, yq + .24, zq + .05)), t=.0050, borda=0, osso=WS)
        k = G('couro', COURO, k=0, res=.0060, dec=.13, gasto=1.); V.chapa(k, .024, lambda P: np.maximum(np.abs(P[:, 2] - zq - .035 - .08 * P[:, 0]) - .024, V.parte('braco', 'antebraco', 'mao', corte=.4, e=-.1)(P)), None, 'quadril', t=.0045, borda=.0035, alto=.002); V.tira(k, [J['shoulder01.R'][0] + (0, .08, .04), J['shoulder01.R'][0] + (.03, -.04, .05), J['spine02'][0] + (0, -.2, 0), J['upperleg01.L'][0] + (.07, -.1, .12), J['upperleg01.L'][0] + (.09, .08, .11)], .020, .031, t=.004, borda=.003, alto=.0016, cor=COURO2)
        a, b = V.osso('antebraco.R'); [V.chapa(k, .005 + .003 * (i % 2), *V.trecho(a, b, .30 + .08 * i, .40 + .08 * i, .09), 'antebraco.R', t=.0035, borda=0, cor='#4c4032') for i in range(7)]
        for s_ in ('.L', '.R'): V.chapa(k, .007, lambda P, s_=s_: np.maximum(V.parte('pe' + s_, 'ponta' + s_, 'canela' + s_, corte=.5, e=.1)(P), P[:, 2] - .20 - .01 * ruido(P * 20, 3)), (np.array(J['foot' + s_][0]) - (.12, .28, .12), np.array(J['foot' + s_][0]) + (.12, .16, .16)), t=.005, borda=0, cor=COURO2)
        t = G('pano', '#3a3830', k=0, res=.0064, dec=.15, dir=(0, 0, 1), sujo=1., lama=.55); V.chapa(t, lambda P: .008 + .006 * fluxo(P, (0, 0, 1), .03, .3, 4), lambda P: np.maximum(V.parte('coxa', 'canela', 'quadril', corte=.5, e=.1)(P), J['lowerleg01.L'][0][2] - .12 + .06 * ruido(P * 8, 3) - P[:, 2]), None, t=.0042, borda=0)
        for u, w, h, sm in ((0, .095, .62, 3), (180, .12, .60, 9)): q = math.radians(u); pano(t, (S(q) * .17, yq - C(q) * .165, zq + .03), (S(q), -C(q), .05), w, h, dobras=.016, nd=4, abre=1.2, raio=.18, osso=WS, rasgo=.45, sem=sm, furos=.12, cor='#40211b')
        pano(t, (0, K.cp[1] + .125, K.cp[2] - .01), (0, 1, .08), .17, .90, dobras=.030, nd=5, abre=1.25, raio=.28, osso=WC, rasgo=.5, sem=13, furos=.14, cor='#33201c'); [t.toro((0, nk[1] - .005, nk[2] - .01 + .022 * i), .115 - .012 * i, .021, R=rot(-16 + 8 * i, 7 * (-1) ** i, 0), osso='peito', cor='#33201c', achata=(1.05, 1.)) for i in range(3)]
        return [g, lz, f, m, k, t]
    @classmethod
    def arma(K): import heroi; g = heroi.espada(); g[0].mat = 'ferro'; g[0].cor = np.array(hexa('#6a5f55')); g[0].sangue = .3; return g
    @classmethod
    def animar(K, arm):
        c, O, tec = K.base(); A = Ator(O, {'coluna': 6, 'peito': 8, 'cabeca': 6}, tec, caps(1.)); P = A.ciclo('91_07', 84, 400, 150, 260, vel=.9); n = P.n; t = np.arange(n) / (n - 1) * T2
        for s_, g_ in (('.L', 50), ('.R', 42)): A.soma(P, 'braco' + s_, g_)
        segura(A, P, (-.25, -.80, -.45)); A.soma(P, 'peito', 5 * np.sin(t), 'Y'); A.soma(P, 'cabeca', 9 * np.sin(t + 1), 'Y'); boca(A, P, 7 + 5 * np.sin(2 * t))
        W = A.ciclo('120_22', 285, 900, 110, 240, vel=.95); A.soma(W, 'braco.R', 8); segura(A, W, (-.2, -.75, -.5), q=.8); boca(A, W, 9)
        E = Ator(O, {'coluna': 12, 'peito': 12, 'cabeca': -4}, tec, caps(1.)); cl = dict(parado=P, andar=W, correr=E.ciclo('02_03', 1, 170, 70, 105, vel=.9), golpe1=A.golpe('02_07', [(1395, 0), (1440, .42), (1460, .58), (1500, .80), (1540, 1.25)], P, bate=1465, espelho=True), golpe2=A.golpe('02_07', [(1786, 0), (1835, .34), (1865, .50), (1900, .70), (1945, 1.2)], P, bate=1870, espelho=True), invocar=A.golpe('120_03', [(245, 0), (320, .4), (391, .8), (440, 1.1), (590, 1.6)], P, bate=391), dano=tranco(A, P, .55, 1.1), morrer=A.golpe('90_18', [(64, 0), (100, .32), (140, .66), (240, 1.4)], P, sai=0, bate=70, preso=False))
        desaba(A, cl['morrer'], 0.55, 0.95)
        for k in ('golpe1', 'golpe2', 'invocar'): boca(A, cl[k], 20 * np.sin(np.linspace(0, math.pi, cl[k].n)))
        finaliza(A, arm, cl, dict(andar=1.0, correr=4.))
# ================================================================ FERA (quatro apoios)
def _base2(u, n):
    u = u / np.linalg.norm(u, axis=-1, keepdims=True); n = n - (n * u).sum(-1, keepdims=True) * u; n = n / np.linalg.norm(n, axis=-1, keepdims=True); return np.stack((u, n, np.cross(u, n)), -1)
class Quatro:
    """Animação de bicho de quatro apoios por cinemática inversa: mãos e pés presos no chão, coluna ondulando, cabeça com atraso."""
    def __init__(s, A): s.A = A; s.fim = {('coxa', l): A.cab['pe' + l] for l in ('.L', '.R')} | {('braco', l): A.cab['mao' + l] for l in ('.L', '.R')}
    def faz(s, n, corpo, apoio={}, laco=False):
        """corpo[osso] = (n,3) graus em X, Y, Z do modelo; corpo['raiz'] = (n,3) metros; apoio[(membro, lado)] = (n,3) metros a partir do descanso; apoio['mao.L'] = graus do punho."""
        A = s.A; D = {}; P = {}; z3 = np.zeros((n, 3)); R0 = np.broadcast_to(np.eye(3), (n, 3, 3)); rz = corpo.get('raiz', z3)
        for b in A.ordem:
            p = A.O[b][0]
            if p is None: D[b] = R0.copy(); P[b] = np.broadcast_to(A.cab[b], (n, 3)); continue
            P[b] = (A.cab[b] + rz) if b == 'quadril' else P[p] + np.einsum('nij,j->ni', D[p], A.cab[b] - A.cab[p]); m, l = b[:-2], b[-2:]
            if m in ('coxa', 'braco'):
                f = {'coxa': 'canela', 'braco': 'antebraco'}[m] + l; v1, v2 = A.dir[b], A.dir[f]; L1, L2 = np.linalg.norm(v1), np.linalg.norm(v2); al = s.fim[(m, l)] + apoio.get((m, l), z3); d = al - P[b]; q = np.linalg.norm(d, axis=1); q_ = np.clip(q, abs(L1 - L2) * 1.05, (L1 + L2) * .992); u = d / q[:, None]
                no = np.cross(v1, v2); no = no / np.linalg.norm(no); nn = np.einsum('nij,j->ni', D[p] * .5 + R0 * .5, no); nn = nn - (nn * u).sum(1)[:, None] * u; nn /= np.linalg.norm(nn, axis=1)[:, None]; c_ = (L1 ** 2 + q_ ** 2 - L2 ** 2) / (2 * L1 * q_); a = np.arccos(np.clip(c_, -1, 1)); lado = np.cross(u, nn); w1 = u * np.cos(a)[:, None] + lado * np.sin(a)[:, None]
                if (np.cross(w1[0], u[0] * q_[0] - w1[0] * L1) @ nn[0]) < 0: w1 = u * np.cos(a)[:, None] - lado * np.sin(a)[:, None]
                w2 = u * q_[:, None] - w1 * L1; B1, B2 = _base2(v1, no), _base2(v2, no); D[b] = _base2(w1, nn) @ B1.T; D[f] = _base2(w2, nn) @ B2.T
            elif m in ('canela', 'antebraco'): pass
            elif m in ('mao', 'pe'): D[b] = _rot('X', apoio.get(b, np.zeros(n)))
            elif m == 'ponta': D[b] = _rot('X', np.minimum(0, -apoio.get('pe' + l, np.zeros(n)) * .8)) @ D[p]
            else:
                D[b] = D[p].copy()
                if b in corpo: e = corpo[b]; D[b] = _rot('Z', e[:, 2]) @ _rot('Y', e[:, 1]) @ _rot('X', e[:, 0]) @ D[b]
        c = Clipe(D, np.asarray(rz, float).copy()); c.laco = laco; return c
    def passo(s, T, comp, alto, fases, contato, corpo):
        """Ciclo de andar/correr. comp = passada (m), fases por apoio (fe, fd, te, td), contato = fração no chão."""
        n = int(round(T * 30)) + 1; t = np.arange(n) / (n - 1); ap = {}
        for (m, l), f in zip((('braco', '.L'), ('braco', '.R'), ('coxa', '.L'), ('coxa', '.R')), fases):
            u = (t + f) % 1; ch = u < contato; w = np.clip((u - contato) / (1 - contato), 0, 1); w2 = w * w * (3 - 2 * w); y = np.where(ch, -comp / 2 + comp * u / contato, comp / 2 - comp * w2); z = np.where(ch, 0, alto * np.sin(math.pi * w) ** .8); ap[(m, l)] = np.column_stack((0 * y, y, z)); ap[('mao' if m == 'braco' else 'pe') + l] = np.where(ch, np.clip((u / contato - .7) / .3, 0, 1) * 28, 60 * np.sin(math.pi * w) ** .8 * (1 - w) + 28 * (1 - w))
        return s.faz(n, corpo(t * T2), ap, True)
def curva(n, *ks):   # [(segundo, valor(es)), ...] suave
    from scipy.interpolate import PchipInterpolator as I; a = np.array([k[0] for k in ks], float); v = np.array([np.atleast_1d(k[1]) for k in ks], float); r = I(a, v)(np.clip(np.arange(n) / 30, a[0], a[-1])); return r[:, 0] if r.shape[1] == 1 else r
def col(*x): return np.column_stack(np.broadcast_arrays(*[np.asarray(v, float) for v in x]))
class Carniceiro(Molde):
    """Devorador: fera de quatro apoios, ombros enormes, crânio alongado com chifres, crina, correntes de quem já foi preso."""
    CORPO = dict(alvos={MC_ + 'caucasian-male-young': 1, MC_ + 'universal-male-young-maxmuscle-averageweight': 1.35, 'torso/torso-muscle-dorsi-incr': 1., 'torso/torso-vshape-incr': 1.},
        pose={'root': [(50, X_)], 'spine03': [(8, X_)], 'spine01': [(6, X_)], 'neck01': [(-14, X_)], 'head': [(-34, X_)], 'upperleg01.L': [(-104, X_), (-9, Y_)], 'lowerleg01.L': [(92, X_)], 'foot.L': [(-38, X_)], 'upperarm01.L': [(-50, X_), (30, Y_)], 'lowerarm01.L': [(14, X_), (14, Y_)], 'wrist.L': [(-20, X_)]},
        escala={'upperarm01.L': (1.30, 1.3), 'upperarm02.L': (1.30, 1.3), 'lowerarm01.L': (1.42, 1.4), 'lowerarm02.L': (1.42, 1.4), 'wrist.L': (1.6, 1.4), 'clavicle.L': (1.1, 1.1), 'shoulder01.L': (1.3, 1.1), 'neck01': (1.6, 1.3), 'neck02': (1.5, 1.3), 'neck03': (1.35, 1.2), 'spine02': (1.22, 1.), 'spine01': (1.28, 1.), 'upperleg01.L': (1.2, .9), 'upperleg02.L': (1.2, .9), 'lowerleg01.L': (1.15, .95), 'head': (.95, .95), 'foot.L': (1.2, 1.2)}, alt=1.45, nitido=.9, punho={'.L': 20, '.R': 20})
    @classmethod
    def panos(K, c, O):
        q = np.array(c.J['root'][0]); cr = [[(x * (1 + .15 * k), q[1] + .20 + .03 * k, q[2] + .10 - .13 * k) for k in range(4)] for x in (-.10, .10)]; a, t = fios('trapo', 'quadril', cr); K.q = q; return a, [t]
    @classmethod
    def corpo(K):
        V, c, O = K.veste(); J = V.J; r = np.random.default_rng(4); WS = peso_fios({b: o for b, o in O.items() if b.startswith('trapo')}, 'quadril', K.q[2] + .06, .06)
        g = G('carne', '#4d423c', k=.010, res=.0105, dec=.16, dir=(.1, 1, .3), sujo=.6, relevo=.30); V.pele(g)
        o = G('osso', '#5d4f3d', k=.018, res=.0078, dec=.15, dir=(.1, 1, .1), sujo=1.); os_ = G('osso', '#5d4f3d', k=.003, res=.0060, dec=.20, dir=(.1, 1, .1), sujo=.8); H_ = V.cc; ey = J['eye.L'][0]; ex, e = abs(ey[0]), V.ch[0] / .165; fr = np.array((0, -1., -.30)); fr /= np.linalg.norm(fr); ci = np.cross((1, 0, 0), fr); ci = ci * np.sign(ci[2]); B = np.column_stack(((1, 0, 0), -fr, ci)); q = lambda x, y, z: tuple(H_ + B @ np.array((x, y, z)) * e)   # x lado, -y focinho, z cima
        V.chapa(o, .006, lambda P: np.maximum((P - H_) @ B[:, 1] - .02 * e, -.030 * e - (P - H_) @ B[:, 2]), (H_ - .22 * e, H_ + .22 * e), 'cabeca', t=.010, borda=0)
        o.cap(q(0, -.04, .045), q(0, -.30, -.012), .054 * e, .027 * e, osso='cabeca'); [o.cap(q(s_ * .085, .00, -.005), q(s_ * .034, -.19, -.028), .030 * e, .022 * e, osso='cabeca') for s_ in (1, -1)]; [o.cap(q(s_ * .030, -.17, -.025), q(s_ * .020, -.325, -.040), .026 * e, .019 * e, osso='cabeca') for s_ in (1, -1)]; [o.cap(q(s_ * .030, -.10, .085), q(s_ * .085, -.03, .075), .024 * e, .026 * e, osso='cabeca') for s_ in (1, -1)]
        for s_ in (1, -1): o.elip(q(s_ * .058, -.100, .034), (.027 * e, .040 * e, .021 * e), osso='cabeca', corta=True); o.elip(q(s_ * .013, -.330, .002), (.0085 * e, .045 * e, .014 * e), osso='cabeca', corta=True)
        for s_ in (1, -1): o.cap(q(s_ * .070, .03, -.075), q(s_ * .026, -.30, -.125), .026 * e, .018 * e, osso='mandibula')
        o.cap(q(-.026, -.30, -.125), q(.026, -.30, -.125), .020 * e, osso='mandibula')
        for i in range(8):
            y = -.33 + .036 * i; x = .026 + .0062 * i; L_ = (.036, .088, .050, .044, .048, .040, .036, .030)[i]
            for s_ in (1, -1): os_.cap(q(s_ * x, y, -.050), q(s_ * (x + .008), y - .012, -.052 - L_), .0105 * e, .002, osso='cabeca', cor='#94846a'); os_.cap(q(s_ * (x - .003), y + .018, -.110), q(s_ * x, y + .012, -.110 + L_ * .85), .0095 * e, .002, osso='mandibula', cor='#94846a')
        for s_ in (1, -1):   # chifres em espiral aberta, um quebrado
            pt = [q(s_ * (.070 + .17 * S(t * 2.6)), .02 + .34 * t, .075 + .17 * S(t * 2.4) - .16 * t ** 3) for t in np.linspace(0, 1 if s_ > 0 else .62, 10)]; [os_.cap(a, b, (.029 - .026 * i / 9) * e, (.029 - .026 * (i + 1) / 9) * e, osso='cabeca', cor=H('#3d342a', 1 + .25 * (i % 2))) for i, (a, b) in enumerate(zip(pt, pt[1:]))]
        sp = [J[b][0] for b in ('neck03', 'neck01', 'spine01', 'spine02', 'spine03', 'spine04', 'root')]
        for i in range(17):   # espinhaço: tamanhos e lados desencontrados
            t = i / 16 * 5.6; k = int(t); p = sp[k] + (sp[k + 1] - sp[k]) * (t - k) + (r.uniform(-.045, .045), .12, .28); X, N = V.cola(p, -.015); L_ = r.uniform(.07, .24) * (1 - .035 * i); d = N[0] + (r.uniform(-.35, .35), .75 + r.uniform(-.2, .3), 0); d /= np.linalg.norm(d); w_ = V.W(X); w = max(w_, key=lambda q: w_[q][0]); m = X[0] + d * L_ * .55; os_.cap(tuple(X[0]), tuple(m), .026, .017, osso=w, cor='#6f604c'); os_.cap(tuple(m), tuple(m + (d + (r.uniform(-.25, .25), .35, -.05)) * L_ * .5), .017, .003 if r.random() > .25 else .012, osso=w, cor='#7a6a54')
        for l in ('.L', '.R'):   # garras em cada dedo
            for d in range(1, 6): a, b = J[f'finger{d}-3{l}']; v = (b - a) / np.linalg.norm(b - a); os_.cap(tuple(b - v * .012), tuple(b + v * .030 + (0, -.012, -.006)), .0155, .012, osso='mao' + l, cor='#3a3026'); os_.cap(tuple(b + v * .030 + (0, -.012, -.006)), tuple(b + v * .075 + (0, -.030, -.040)), .012, .002, osso='mao' + l, cor='#2c241d')
            for d in range(1, 6): b = J[f'toe{d}-{2 if d == 1 else 3}{l}'][1]; os_.cap(tuple(b + (0, .01, .004)), tuple(b + (0, -.050, -.014)), .012, .002, osso='ponta' + l, cor='#2c241d')
        lz = G('luz', '#ff5a18', k=0, res=.0052, dec=.3); [lz.elip(q(s_ * .052, -.096, .034), (.013 * e, .015 * e, .010 * e), osso='cabeca') for s_ in (1, -1)]; lz.elip(q(0, -.08, -.075), (.030 * e, .11 * e, .016 * e), osso='cabeca')
        pl = G('cabelo', '#241d19', k=.02, res=.0105, dec=.18, dir=(0, 1, -.5), sujo=.5); a, b = J['neck02'][0], J['spine03'][0]; ab = b - a
        def crina(P, a=a, ab=ab): t = np.clip(((P - a) @ ab) / (ab @ ab), -.25, 1.25); m = P - a - t[:, None] * ab; return np.maximum(np.hypot(m[:, 0] * 1.25, np.maximum(0, .12 - m[:, 2])) - .23 + .05 * np.abs(t - .4) + .05 * ruido(P * 8, 5), np.abs(t - .5) * .5 - .37)
        pelo(pl, V, crina, (np.minimum(a, b) - .5, np.maximum(a, b) + .5), .068)
        for l in ('.L', '.R'): a1, b1 = V.osso('antebraco' + l); pelo(pl, V, V.trecho(a1, b1, .10, .72, .2, 80, (0, 1, .2))[0], (np.minimum(a1, b1) - .2, np.maximum(a1, b1) + .2), .045)
        f = G('ferro', '#4a4440', k=0, res=.0075, dec=.15, gasto=1., folheado=PF); a, b = J['neck01'][0], J['neck03'][1]; rc, bb = V.trecho(a, b, .32, .66, .28); V.chapa(f, .050, rc, bb, 'pescoco', t=.009, borda=.012, alto=.007); X, N = V.cola(a + (b - a) * .5 + (0, -.1, -.25), .062)
        for i in range(8): f.toro(tuple(X[0] + (.012 * (i % 2), -.004 * i, -.048 * i)), .030, .0085, R=rot(90 if i % 2 else 0, 90, 0), osso='pescoco', achata=(1.3, .75))
        for l in ('.L', '.R'): a, b = V.osso('antebraco' + l); rc, bb = V.trecho(a, b, .78, .92, .2); V.chapa(f, .012, rc, bb, 'antebraco' + l, t=.008, borda=.010, alto=.006)
        t_ = G('pano', '#3a2219', k=0, res=.0095, dec=.16, dir=(0, 0, 1), sujo=1., lama=.3); V.chapa(t_, .020, lambda P: np.maximum(np.abs((P - K.q) @ (0, .77, -.64) + .02) - .062, V.parte('quadril', 'coluna', corte=.3, e=.2)(P)), None, 'quadril', t=.008, borda=0); pano(t_, (0, K.q[1] + .19, K.q[2] + .10), (0, 1, .35), .17, .40, dobras=.028, nd=4, abre=1.2, raio=.3, osso=WS, rasgo=.5, sem=4, furos=.12, t=.009); V.chapa(t_, .014, lambda P: np.maximum(V.parte('coxa', 'quadril', corte=.5, e=.12)(P), J['upperleg01.L'][0][2] - .16 + .06 * ruido(P * 9, 3) - P[:, 2] - .5 * np.clip(-P[:, 1] - .2, 0, 1)), None, t=.007, borda=0, cor='#2b2019')
        return [g, o, os_, lz, pl, f, t_]
    @classmethod
    def animar(K, arm):
        c, O, tec = K.base(); A = Ator(O, {}, tec, caps(1.1)); Q = Quatro(A); s = np.sin; n = 76; t = np.arange(n) / (n - 1) * T2; dz = -min(A.cab['mao.L'][2] - .10, .9)
        base_ap = {('braco', l): (0, 0, dz) for l in ('.L', '.R')}; soma = lambda ap, n: {**ap, **{k: ap.get(k, np.zeros((n, 3))) + np.array(v) for k, v in base_ap.items()}}; faz0 = Q.faz; Q.faz = lambda n, co, ap={}, laco=False: faz0(n, co, soma(ap, n), laco)
        P = Q.faz(n, {'raiz': col(.030 * s(t), 0, -.02 + .014 * s(2 * t)), 'quadril': col(1.5 * s(2 * t), 0, 2 * s(t)), 'coluna': col(-2.2 * s(2 * t), 0, 0), 'peito': col(2.5 * s(2 * t + .5), 1.5 * s(t), -3 * s(t)), 'pescoco': col(8 + 5 * s(t + .6), 0, 11 * s(t - .4)), 'cabeca': col(6 * s(2 * t - .8), 9 * s(t - .9), 13 * s(t - .9))}, {}, True); boca(A, P, 8 + 6 * s(2 * t))
        W = Q.passo(1.15, .62, .17, (.0, .5, .75, .25), .64, lambda t: {'raiz': col(.035 * s(t), 0, -.03 + .022 * s(2 * t + 1)), 'quadril': col(2 * s(2 * t), 3 * s(t), 7 * s(t)), 'coluna': col(0, 0, -5 * s(t)), 'peito': col(3 * s(2 * t + 1), -5 * s(t + .5), -9 * s(t)), 'pescoco': col(10 + 4 * s(2 * t), 0, 4 * s(t)), 'cabeca': col(-4 + 4 * s(2 * t - 1), 4 * s(t), 7 * s(t - .7))}); boca(A, W, 8.)
        R = Q.passo(.56, 1.25, .26, (.02, .14, .56, .44), .34, lambda t: {'raiz': col(0, .05 * s(t), .05 + .085 * s(t + 2.6)), 'quadril': col(-15 * s(t + .5), 0, 0), 'coluna': col(16 * s(t + .1), 0, 0), 'peito': col(13 * s(t - .4), 0, 4 * s(t)), 'pescoco': col(4 - 10 * s(t - .7), 0, 0), 'cabeca': col(-9 * s(t - 1.0) - 6, 0, 0)}); boca(A, R, 14.)
        z0 = P; n = 40; cl = dict(parado=P, andar=W, correr=R)
        g1 = Q.faz(n, {'raiz': curva(n, (0, (0, 0, 0)), (.34, (.05, .20, -.06)), (.50, (-.04, -.34, .02)), (.72, (-.06, -.26, -.05)), (1.3, (0, 0, 0))), 'quadril': curva(n, (0, (0, 0, 0)), (.34, (-10, 0, -12)), (.50, (8, 0, 14)), (.72, (6, 0, 12)), (1.3, (0, 0, 0))), 'coluna': curva(n, (0, (0, 0, 0)), (.34, (-10, 0, -16)), (.52, (8, 0, 14)), (1.3, (0, 0, 0))), 'peito': curva(n, (0, (0, 0, 0)), (.34, (-14, 14, -22)), (.54, (10, -16, 26)), (.74, (10, -12, 22)), (1.3, (0, 0, 0))), 'pescoco': curva(n, (0, (0, 0, 0)), (.34, (4, 0, 18)), (.54, (-6, 0, -14)), (1.3, (0, 0, 0))), 'cabeca': curva(n, (0, (0, 0, 0)), (.36, (-10, 0, 14)), (.56, (-6, 0, -14)), (1.3, (0, 0, 0)))},
            {('braco', '.R'): curva(n, (0, (0, 0, 0)), (.18, (-.10, .05, .35)), (.36, (-.45, .10, 1.05)), (.45, (-.25, -.65, .85)), (.54, (.45, -.62, .28)), (.72, (.50, -.20, .06)), (1.0, (.1, .0, .14)), (1.3, (0, 0, 0))), 'mao.R': curva(n, (0, 0), (.34, -70), (.50, -20), (.72, 10), (1.3, 0)), ('coxa', '.L'): curva(n, (0, (0, 0, 0)), (.40, (0, 0, 0)), (.50, (0, -.22, .05)), (.58, (0, -.28, 0)), (.95, (0, -.28, 0)), (1.1, (0, -.1, .08)), (1.3, (0, 0, 0)))})
        n2 = 48; g2 = Q.faz(n2, {'raiz': curva(n2, (0, (0, 0, 0)), (.25, (0, .16, -.12)), (.55, (0, -.05, .34)), (.72, (0, -.42, .02)), (.95, (0, -.40, -.08)), (1.55, (0, 0, 0))), 'quadril': curva(n2, (0, (0, 0, 0)), (.25, (6, 0, 0)), (.55, (-46, 0, 0)), (.74, (10, 0, 0)), (1.0, (8, 0, 0)), (1.55, (0, 0, 0))), 'coluna': curva(n2, (0, (0, 0, 0)), (.55, (-14, 0, 0)), (.76, (14, 0, 0)), (1.55, (0, 0, 0))), 'peito': curva(n2, (0, (0, 0, 0)), (.58, (-18, 0, 0)), (.78, (18, 0, 0)), (1.55, (0, 0, 0))), 'pescoco': curva(n2, (0, (0, 0, 0)), (.6, (16, 0, 0)), (.8, (-14, 0, 0)), (1.55, (0, 0, 0))), 'cabeca': curva(n2, (0, (0, 0, 0)), (.6, (18, 0, 0)), (.82, (-16, 0, 0)), (1.55, (0, 0, 0)))},
            {('braco', l): curva(n2, (0, (0, 0, 0)), (.22, (0, .04, 0)), (.40, (x * .10, -.15, .9)), (.58, (x * .22, -.18, 1.75)), (.66, (x * .10, -.75, 1.2)), (.74, (0, -.72, 0)), (1.05, (0, -.72, 0)), (1.3, (0, -.3, .16)), (1.55, (0, 0, 0))) for l, x in (('.L', 1), ('.R', -1))} | {'mao' + l: curva(n2, (0, 0), (.5, -60), (.66, -30), (.74, 0), (1.55, 0)) for l in ('.L', '.R')})
        n3 = 60; tr = np.arange(n3) / 30; env = np.clip(np.minimum((tr - .45) / .2, (1.6 - tr) / .3), 0, 1); tm = env * np.sin(tr * 46) * 1.8; ru = Q.faz(n3, {'raiz': curva(n3, (0, (0, 0, 0)), (.35, (0, .10, -.10)), (.65, (0, -.10, .10)), (1.6, (0, -.10, .08)), (1.97, (0, 0, 0))), 'quadril': curva(n3, (0, (0, 0, 0)), (.35, (6, 0, 0)), (.65, (-14, 0, 0)), (1.6, (-12, 0, 0)), (1.97, (0, 0, 0))), 'peito': curva(n3, (0, (0, 0, 0)), (.35, (12, 0, 0)), (.65, (-16, 0, 0)), (1.6, (-14, 0, 0)), (1.97, (0, 0, 0))) + col(tm, 0, tm), 'pescoco': curva(n3, (0, (0, 0, 0)), (.35, (18, 0, 0)), (.68, (-16, 0, 0)), (1.6, (-14, 0, 0)), (1.97, (0, 0, 0))) + P.D['quadril'][0, 0, 0] * 0, 'cabeca': curva(n3, (0, (0, 0, 0)), (.35, (16, 0, 0)), (.70, (-26, 0, 0)), (1.6, (-24, 0, 0)), (1.97, (0, 0, 0))) + col(tm, tm, tm * 1.6)}, {}); n4 = 18
        da = Q.faz(n4, {'raiz': curva(n4, (0, (0, 0, 0)), (.10, (.05, .16, -.05)), (.56, (0, 0, 0))), 'peito': curva(n4, (0, (0, 0, 0)), (.08, (-12, 10, 20)), (.25, (5, -3, -6)), (.56, (0, 0, 0))), 'pescoco': curva(n4, (0, (0, 0, 0)), (.12, (-12, 0, 24)), (.3, (6, 0, -8)), (.56, (0, 0, 0))), 'cabeca': curva(n4, (0, (0, 0, 0)), (.14, (-16, 20, 26)), (.34, (6, -4, -8)), (.56, (0, 0, 0)))}); n5 = 50
        mo = Q.faz(n5, {'raiz': curva(n5, (0, (0, 0, 0)), (.25, (.05, .10, .06)), (.60, (.22, .02, -.26)), (.80, (.34, 0, -.44)), (.90, (.35, 0, -.41)), (1.05, (.36, 0, -.45)), (1.6, (.36, 0, -.45))), 'quadril': curva(n5, (0, (0, 0, 0)), (.25, (-12, -6, 0)), (.60, (-22, 34, 4)), (.82, (-30, 72, 8)), (1.05, (-32, 78, 8)), (1.6, (-32, 78, 8))), 'peito': curva(n5, (0, (0, 0, 0)), (.25, (-16, 0, 12)), (.7, (10, 8, -6)), (1., (16, 8, -10)), (1.6, (16, 8, -10))), 'pescoco': curva(n5, (0, (0, 0, 0)), (.3, (-20, 0, 10)), (.85, (10, 6, 0)), (1., (14, 10, 0)), (1.6, (14, 10, 0))), 'cabeca': curva(n5, (0, (0, 0, 0)), (.3, (-24, 0, 14)), (.9, (12, 8, 0)), (1.05, (4, 10, 0)), (1.6, (4, 10, 0)))},
            {('braco', '.R'): curva(n5, (0, (0, 0, 0)), (.4, (0, -.1, .3)), (.8, (.55, -.35, .30)), (1.05, (.62, -.38, .12)), (1.6, (.62, -.38, .12))), ('braco', '.L'): curva(n5, (0, (0, 0, 0)), (.8, (.32, -.25, 0)), (1.6, (.32, -.25, 0))), ('coxa', '.R'): curva(n5, (0, (0, 0, 0)), (.5, (.05, -.05, .20)), (.85, (.45, -.12, .22)), (1.1, (.50, -.12, .08)), (1.6, (.50, -.12, .08))), ('coxa', '.L'): curva(n5, (0, (0, 0, 0)), (.8, (.22, -.10, 0)), (1.6, (.22, -.10, 0)))})
        boca(A, g1, curva(n, (0, 8), (.36, 30), (.8, 20), (1.3, 8))); boca(A, g2, curva(n2, (0, 8), (.5, 38), (.9, 26), (1.55, 8))); boca(A, ru, curva(n3, (0, 8), (.35, 2), (.7, 46), (1.6, 42), (1.97, 8))); boca(A, da, 24.); boca(A, mo, curva(n5, (0, 8), (.3, 40), (1.1, 22), (1.6, 22))); cl |= dict(golpe1=g1, golpe2=g2, invocar=ru, dano=da, morrer=mo); finaliza(A, arm, cl, dict(andar=1.2, correr=6.))
# ================================================================ VIDENTE
class Vidente(Molde):
    """Vidente do vendaval: manto em camadas que voa com o corpo, capuz fundo, máscara de bronze sobre rosto de gente, cajado."""
    CORPO = dict(alvos={MC_ + 'caucasian-female-young': 1, MC_ + 'universal-female-young-averagemuscle-averageweight': 1.}, alt=1.78, punho={'.L': 24, '.R': 74})
    @classmethod
    def panos(K, c, O):
        z = c.J['spine04'][0][2] + .03; y = c.J['root'][0][1] - .02; K.zq, K.yq = z, y; a, t = fios('saia', 'quadril', aneis(0, y, z, .10, .150, .125, 12, 5, 2.0)); p = np.array(c.J['spine01'][1]); K.cp = p; b, u = fios('capa', 'peito', [[(x * (1 + .16 * k), p[1] + .115 + .035 * k, p[2] - .03 - .235 * k) for k in range(6)] for x in (-.13, -.045, .045, .13)]); ex, tc = a | b, [t, u]
        for l, s_ in (('.L', 1), ('.R', -1)): q = np.array(c.J['wrist' + l][0]); co = np.array(c.J['lowerarm01' + l][0]); m = co + (q - co) * .82; d, w = fios('manga' + l[1], 'antebraco' + l, [[tuple(m + (.0, .01, -.03)), tuple(m + (0, .05, -.15)), tuple(m + (0, .08, -.27))]]); ex |= d; tc.append(w)
        return ex, tc
    @classmethod
    def corpo(K):
        V, c, O = K.veste(); J = V.J; r = np.random.default_rng(9); zq, yq = K.zq, K.yq; pick = lambda n: {b: o for b, o in O.items() if b.startswith(n)}; WS = comperna(peso_fios(pick('saia'), 'quadril', zq - .01, .06), zq, yq); WC = peso_fios(pick('capa'), 'peito', K.cp[2] - .03, .05); H_ = V.cc; ey = J['eye.L'][0]; nk = J['neck01'][0]
        ESC, AZ, CR = '#26262b', '#2c4048', '#6d5b41'; BR = np.array(hexa('#75603c')); g = G('pele', '#8d6a55', k=0, res=.0085, dec=.16, sujo=.3); V.chapa(g, -.004, V.parte('cabeca', 'pescoco', 'mandibula', 'mao', 'pe', 'ponta', corte=.35, e=.12), None, t=.004, borda=0)
        b = G('pano', ESC, k=0, res=.0072, dec=.13, dir=(.2, .1, 1), sujo=.6); V.chapa(b, lambda P: .009 + .004 * fluxo(P, (.3, 0, 1), .025, .25, 4), lambda P: np.maximum(V.parte('peito', 'coluna', 'quadril', 'clavicula', 'braco', 'antebraco', corte=.45, e=.12)(P), np.maximum(zq - .08 - P[:, 2], .072 - np.linalg.norm(P - nk - (0, -.03, .05), axis=1))), None, t=.0045, borda=0)
        V.chapa(b, .006, V.parte('coxa', 'canela', 'quadril', corte=.45, e=.12), None, t=.0045, borda=0, cor='#1d1c1f'); t = G('pano', AZ, k=0, res=.0070, dec=.12, dir=(0, 0, 1), sujo=.7, lama=.36)
        def sino(z0, z1, a0, a1, amp, n, sem, cor, solta=.05, g=t):
            def d(P): th = np.arctan2(P[:, 0], -(P[:, 1] - yq)); q = np.clip((z0 - P[:, 2]) / (z0 - z1), 0, 1.1); R = a0 + (a1 - a0) * q ** 1.15 + amp * (.25 + .75 * q) * (np.sin(th * n + sem + 1.2 * np.sin(q * 2 + sem)) + .4 * np.sin(th * n * 2 + sem * 2)); return (np.hypot(P[:, 0], (P[:, 1] - yq + .028) * 1.06) - R) * .86
            rc = lambda P: np.maximum(P[:, 2] - z0, z1 + solta * (ruido(np.column_stack((np.arctan2(P[:, 0], P[:, 1] - yq) * 4, 0 * P[:, 0], 0 * P[:, 0] + sem)), 5) + np.abs(ruido(np.column_stack((np.arctan2(P[:, 0], P[:, 1] - yq) * 17, 0 * P[:, 0], P[:, 2] * 3)), 6))) - P[:, 2]); m = a1 + amp * 1.6 + .02; casca(g, d, rc, ((-m, yq - m, z1 - .08), (m, yq + m, z0 + .01)), t=.0052, borda=0, osso=WS, cor=cor)
        sino(zq + .02, .05, .158, .335, .016, 11, 1, ESC, .05); sino(zq + .03, .40, .168, .300, .014, 9, 4, AZ, .20); sino(zq + .035, .76, .176, .250, .012, 7, 2, CR, .10)
        pano(t, (0, yq - .172, zq + .02), (0, -1, .10), .070, .90, dobras=.010, nd=3, abre=1.25, raio=.2, osso=WS, rasgo=.16, sem=6, cor='#5a2119')
        pano(t, (0, K.cp[1] + .115, K.cp[2] - .01), (0, 1, .1), .185, 1.14, dobras=.034, nd=6, abre=1.6, raio=.28, osso=WC, rasgo=.22, sem=3, furos=.05, cor=AZ)
        for l, s_ in (('.L', 1), ('.R', -1)):   # manga em sino
            a, q = V.osso('antebraco' + l); d = q - a; L_ = np.linalg.norm(d); d /= L_; WM = peso_fios(pick('manga' + l[1]), 'antebraco' + l, a[2] + (q[2] - a[2]) * .9, .10)
            def fm(P, a=a, d=d, L_=L_): v = P - a; T = (v @ d) / L_; ax = v - np.outer(v @ d, d); th = np.arctan2(ax[:, 0], ax[:, 2]); cai = np.clip(-ax[:, 2], 0, 1); R = .050 + .062 * sst(.15, 1.05, T) + .010 * np.sin(th * 6 + 2 * T) * T; return (np.sqrt(ax[:, 0] ** 2 + ax[:, 1] ** 2 + np.where(ax[:, 2] < 0, ax[:, 2] / (1 + 1.6 * sst(.3, 1., T)), ax[:, 2]) ** 2) - R) * .7
            casca(t, fm, lambda P, a=a, d=d, L_=L_: np.maximum(.02 - ((P - a) @ d) / L_, ((P - a) @ d) / L_ - 1.02 - .06 * ruido(P * 14, 5)) * L_, (np.minimum(a, q) - (.16, .16, .30), np.maximum(a, q) + .16), t=.0050, borda=0, osso=WM, cor=ESC); casca(t, lambda P, fm=fm: fm(P) - .004, lambda P, a=a, d=d, L_=L_: np.abs(((P - a) @ d) / L_ - .97) * L_ - .013, (np.minimum(a, q) - (.16, .16, .30), np.maximum(a, q) + .16), t=.0050, borda=0, osso=WM, cor=CR)
        h = G('pano', ESC, k=0, res=.0066, dec=.14, dir=(.1, .5, 1), sujo=.6)   # capuz fundo + ombreira de pano
        def capz(P): Q = P - H_; return _uniao(.03, d_elip(Q, (0, .012, .022), (.122, .150, .150)), d_cap(Q, (0, .04, -.02), (0, .035, -.17), .108, .125)) - .007 * fluxo(P, (0, 1, .5), .03, .3, 6)
        casca(h, capz, lambda P: np.maximum.reduce([.112 - np.sqrt(((P - H_ - (0, -.150, -.030)) ** 2 * (1.55, .55, .72)).sum(1)), H_[2] - .19 - P[:, 2]]), (H_ - .26, H_ + .24), t=.0052, borda=.006, alto=.0045, osso='cabeca')
        V.chapa(h, lambda P: .022 + .008 * fluxo(P, (1, .2, .2), .03, .2, 5), lambda P: np.maximum(np.linalg.norm((P - nk - (0, .02, -.04)) / (.235, .20, .15), axis=1) * .15 - .15 + .012 * ruido(P * 22, 3), .070 - np.linalg.norm(P - nk - (0, -.03, .06), axis=1)), (nk - .3, nk + .25), t=.0052, borda=0, cor=CR); [h.toro((0, nk[1] + .002, nk[2] + .008 + .022 * i), .098 - .010 * i, .020, R=rot(-13 + 8 * i, 6 * (-1) ** i, 0), osso='peito', cor=H(CR, .8 + .2 * i)) for i in range(3)]
        o = G('ouro', BR, k=0, res=.0038, dec=.14, gasto=1., sujo=1.25, folheado=np.array(hexa('#9a8054'))); ex = abs(ey[0]); jb = J['jaw'][1]   # máscara colada num rosto de verdade
        def ol(P): x = np.abs(P[:, 0]); return np.minimum(np.hypot((x - ex) / 1.9, P[:, 2] - ey[2] - .10 * (x - ex)) - .0062, np.maximum(np.abs(P[:, 0]) - .017, np.abs(P[:, 2] - jb[2] - .030) - .0014))
        V.chapa(o, .0055, lambda P: np.maximum.reduce([-ol(P), P[:, 1] - H_[1] + .028, np.linalg.norm((P - H_ - (0, -.05, -.008)) * (1.32, .3, 1), axis=1) - .104]), (H_ - .15, H_ + .15), 'cabeca', t=.0034, borda=.0042, alto=.0026, deco=lambda P: filigrana('trama', .0014, False)(P[:, 0] / .07, (P[:, 2] - ey[2] - .055) / .035, .07, .035) * (np.abs(P[:, 2] - ey[2] - .055) < .034) + filigrana('centro', .0013, False)((np.abs(P[:, 0]) - .048) / .02, (P[:, 2] - ey[2] + .045) / .032, .02, .032) * (np.abs(P[:, 2] - ey[2] + .045) < .031) * (np.abs(np.abs(P[:, 0]) - .048) < .019))
        lz = G('luz', '#9fefff', k=0, res=.0034, dec=.4); [lz.elip((s_ * ex, J['eye.L'][1][1] - .001, ey[2]), (.0125, .006, .0058), osso='cabeca') for s_ in (1, -1)]
        for i in range(9): a = math.radians(-64 + 16 * i); L_ = .055 + .055 * C(a) ** 2 * (1 if i % 2 == 0 else .55); p = H_ + np.array((S(a) * .118, -.085 - .02 * C(a), .035 + .118 * C(a))); o.cap(tuple(p), tuple(p + np.array((S(a), -.12, C(a))) * L_), .0058, .0012, osso='cabeca')
        casca(o, lambda P: capz(P) - .008, lambda P: np.maximum(np.abs(np.sqrt(((P - H_ - (0, -.150, -.030)) ** 2 * (1.55, .55, .72)).sum(1)) - .119) - .006, H_[2] - .09 - P[:, 2]), (H_ - .26, H_ + .24), t=.004, borda=0, osso='cabeca')
        for s_ in (1, -1):
            a, q = V.osso('braco.L'); ax = (q - a) / np.linalg.norm(q - a); up = np.array((.6, 0, .8)); up -= ax * (up @ ax); up /= np.linalg.norm(up); M = np.array((s_, 1, 1))
            for i in range(3): qn = up * (1 - .1 * i) + ax * (-.35 + .25 * i); qn /= np.linalg.norm(qn); X, N = V.cola(a + (q - a) * (-.10 + .16 * i) + qn * .08, .028 + .004 * (2 - i)); placa(o, X[0] * M, qn * M, .078 - .008 * i, .036, curva=(.080, .12), quina=.05, tipo='leque' if i else 'ret', cima=tuple(-ax * M), osso='clavicula' + ('.L' if s_ > 0 else '.R') if i == 0 else 'braco' + ('.L' if s_ > 0 else '.R'), borda=.0045, alto=.003, t=.0036, deco=filigrana('trama', .0018))
        tz = J['spine04'][0][2]; pf = V.parte('braco', 'antebraco', 'mao', 'coxa', corte=.4, e=-.1); V.chapa(o, .022, lambda P: np.maximum(np.abs(P[:, 2] - tz - .035 + .30 * np.exp(-(P[:, 0] / .07) ** 2) * .15 * (P[:, 1] < yq)) - .017, pf(P)), None, 'coluna', t=.0036, borda=.004, alto=.0026); X, N = V.cola((0, yq - .3, tz + .02), .030); placa(o, X[0], (0, -1, .1), .034, .052, curva=(.08, .2), tipo='gota', osso='coluna', borda=.0045, alto=.003, t=.0036, deco=filigrana('centro', .0016)); X, N = V.cola((0, yq - .3, J['spine02'][1][2] + .01), .020); placa(o, X[0], (0, -1, .15), .040, .046, curva=(.10, .2), tipo='gota', osso='peito', borda=.0045, alto=.003, t=.0036, deco=filigrana('centro', .0016)); [o.elip(tuple(X[0] + (0, -.006, .0)), (.012, .008, .015), osso='peito')]
        k = G('couro', COURO, k=0, res=.0058, dec=.14, gasto=1.); V.chapa(k, .017, lambda P: np.maximum(np.abs(P[:, 2] - tz - .015) - .050, pf(P)), None, 'coluna', t=.0042, borda=.003, alto=.0018); k.caixa((.155, yq - .02, zq - .06), (.022, .034, .040), .012, osso='saia3_0', cor=COURO2); [k.cap((-.150 - .010 * i, yq - .05 + .03 * i, zq - .02), (-.158 - .010 * i, yq - .055 + .03 * i, zq - .11), .013, .012, osso='saia9_0', cor=(COURO2, '#4a5a4a', COURO)[i]) for i in range(3)]
        return [g, b, t, h, o, lz, k]
    @classmethod
    def arma(K):
        m = G('madeira', '#3b2c20', k=.01, res=.0070, dec=.2, dir=(0, 0, 1)); q = [(.0, .0, -.75), (.012, .0, -.35), (-.008, .01, .1), (.010, -.006, .5), (0, 0, .80)]; [m.cap(a, b, .0155, .0155, osso='arma') for a, b in zip(q, q[1:])]
        o = G('ouro', '#8a6a3a', k=.002, res=.0055, dec=.2, sujo=.9); [o.toro((0, 0, z), .018, .006, osso='arma') for z in (.55, .60, .80)]
        for s in (1, -1):
            pt = [(s * (.13 * S(t * 2.7) + .012), 0, .80 + .30 * t + .02 * C(t * 5)) for t in np.linspace(0, 1, 11)]; [o.cap(a, b, .013 - .0085 * i / 10, .013 - .0085 * (i + 1) / 10, osso='arma') for i, (a, b) in enumerate(zip(pt, pt[1:]))]; o.cap((s * .10, 0, .92), (s * .20, 0, 1.0), .008, .002, osso='arma'); o.cap((s * .11, 0, 1.0), (s * .18, 0, 1.12), .007, .002, osso='arma')
        l = G('luz', '#7fe9ff', k=.0, res=.007, dec=.25); l._add(lambda P: np.max(np.abs((P - (0, 0, .945)) @ rot(0, 45, 0)) - .036, 1), ((-.06, -.06, .88), (.06, .06, 1.01)), None, 'arma', False); return [m, o, l]
    @classmethod
    def animar(K, arm):
        c, O, tec = K.base(); A = Ator(O, {}, tec, caps(1.05)); P = A.ciclo('02_08', 1360, 1499, 90, 138, vel=.55); n = P.n; t = np.arange(n) / (n - 1) * T2; up = (-.12, -.18, 1.)
        A.soma(P, 'braco.R', 8); segura(A, P, up); A.soma(P, 'braco.L', 5 * np.sin(t)); A.soma(P, 'peito', 1.8 * np.sin(t)); A.soma(P, 'cabeca', 5 * np.sin(t + .7), 'Z'); P.raiz[:, 0] += .018 * np.sin(t); W = A.ciclo('02_01', 20, 320, 110, 150, vel=.9); R = A.ciclo('09_01', 8, 146, 70, 96, vel=.95)
        for q in (W, R): A.soma(q, 'antebraco.R', -38); segura(A, q, (-.1, -.55, .9), q=.85)
        cl = dict(parado=P, andar=W, correr=R, conjurar=A.golpe('02_09', [(200, 0), (232, .30), (268, .52), (300, .90), (340, 1.4)], P, bate=268), golpe1=A.golpe('79_01', [(57, 0), (95, .26), (114, .40), (133, .54), (150, .72), (215, 1.2)], P, bate=133), golpe2=A.golpe('02_08', [(1040, 0), (1093, .30), (1145, .50), (1185, .75), (1230, 1.2)], P, bate=1150), dano=tranco(A, P, .55, 1.), morrer=A.golpe('90_18', [(64, 0), (100, .34), (140, .70), (240, 1.5)], P, sai=0, bate=70, preso=False)); desaba(A, cl['morrer'], 0.55, 0.95); cl['invocar'] = A.golpe('120_03', [(587, 0), (640, .3), (684, .6), (733, .85), (782, 1.1), (930, 1.7)], P, bate=782); finaliza(A, arm, cl, dict(andar=1.4, correr=4.2))
# ================================================================ HERÓI
def desloca(gs, d):   # leva peças prontas (coordenadas do boneco antigo) para outro lugar
    d = np.array(d, float)
    for g in gs:
        mapa = {id(p[0]): (lambda f: lambda P: f(P - d))(p[0]) for p in g.p}; g.p = [(mapa[id(p[0])], (np.array(p[1][0]) + d, np.array(p[1][1]) + d), *p[2:]) for p in g.p]
        if getattr(g, 'decos', 0): g.decos = [(mapa.get(id(a), (lambda f: lambda P: f(P - d))(a)), (lambda f: lambda P: f(P - d))(b)) for a, b in g.decos]
    return gs
class Guerreiro(Molde):
    """Herói, 1,88 m: placa gravada sobre malha e couro, elmo alado, capa pesada de verdade."""
    CORPO = dict(alvos={MC_ + 'caucasian-male-young': 1, MC_ + 'universal-male-young-maxmuscle-averageweight': .85, MC_ + 'universal-male-young-averagemuscle-averageweight': .15, 'torso/torso-vshape-incr': .6, 'torso/torso-muscle-dorsi-incr': .4}, pose={'spine02': [(3, X_)]}, alt=1.86, nitido=.6, punho={'.L': 62, '.R': 74})
    @classmethod
    def panos(K, c, O):
        z = c.J['upperleg01.L'][0][2] + .07; y = c.J['root'][0][1] - .02; K.zq, K.yq = z, y; a, t = fios('saia', 'quadril', aneis(0, y, z, .42, .195, .165, 10, 4, 1.25)); p = np.array(c.J['spine01'][1]); K.cp = p
        b, u = fios('capa', 'peito', [[(x * (1 + .17 * k), p[1] + .150 + .030 * k, p[2] - .02 - .225 * k) for k in range(7)] for x in (-.16, -.055, .055, .16)]); return a | b, [t, u]
    @classmethod
    def corpo(K):
        import heroi; V, c, O = K.veste(); J = V.J; r = np.random.default_rng(3); zq, yq = K.zq, K.yq; pick = lambda n: {b: o for b, o in O.items() if b.startswith(n)}; WS = comperna(peso_fios(pick('saia'), 'quadril', zq, .06), zq, yq, .35); WC = peso_fios(pick('capa'), 'peito', K.cp[2] - .02, .06); H_ = V.cc; nk = J['neck01'][0]; pf = V.parte('braco', 'antebraco', 'mao', corte=.4, e=-.10); OU = np.array(hexa('#a07c42')); b0 = J['spine04'][0][2] + .02; ch = J['spine02'][1]
        b = G('pano', '#2b2722', k=0, res=.0085, dec=.12, dir=(.2, .1, 1), sujo=.9); V.chapa(b, lambda P: .007 + .005 * fluxo(P, (.1, 0, 1), .028, .25, 4), V.parte('coxa', 'canela', 'quadril', 'coluna', 'peito', 'clavicula', 'antebraco', 'braco', 'pescoco', corte=.45, e=.12), None, t=.005, borda=0)
        m = G('malha', '#777572', k=0, res=.0074, dec=.10, sujo=.8)
        for l in ('.L', '.R'): a, q = V.osso('braco' + l); V.chapa(m, .014, V.trecho(a, q, -.35, .96, .12)[0], (np.minimum(a, q) - .16, np.maximum(a, q) + .16), t=.0045, borda=0)
        def sai(P): th = np.arctan2(P[:, 0], -(P[:, 1] - yq)); h = np.clip((zq + .02 - P[:, 2]) / .30, 0, 1.2); R = 1 + .20 * h + .04 * h * np.sin(th * 12 + 1); return (np.hypot(P[:, 0] / (.178 * R), (P[:, 1] - yq) / (.148 * R)) - 1) * .14
        casca(m, sai, lambda P: np.maximum(P[:, 2] - zq - .03, zq - .25 + .03 * np.sin(np.arctan2(P[:, 0], P[:, 1] - yq) * 9) - P[:, 2]), ((-.29, yq - .26, zq - .32), (.29, yq + .26, zq + .05)), t=.0050, borda=0, osso=WS)
        p = G('aco', ACO, k=0, res=.0052, dec=.11, gasto=.9, folheado=OU)   # couraça com quilha e gravação
        V.chapa(p, lambda P: .024 + .014 * np.exp(-(P[:, 0] / .024) ** 2) * (P[:, 1] < yq) * sst(b0, b0 + .1, P[:, 2]), lambda P: np.maximum.reduce([pf(P), b0 - .05 * np.exp(-(P[:, 0] / .06) ** 2) * (P[:, 1] < yq) - P[:, 2], .110 - np.linalg.norm((P - nk - (0, -.03, .05)) * (1, 1, .62), axis=1), P[:, 2] - nk[2] - .005]), None, t=.0046, borda=.0070, alto=.0040,
            deco=lambda P: filigrana('centro', .0036, False)(P[:, 0] / .125, (P[:, 2] - ch[2] - .005) / .115, .125, .115) * (P[:, 1] < yq - .04) * sst(.128, .118, np.abs(P[:, 0])) * sst(.118, .108, np.abs(P[:, 2] - ch[2] - .005)))
        f = G('aco', ACO2, k=0, res=.0050, dec=.11, gasto=1., folheado=OU); pq = V.parte('braco', 'antebraco', 'mao', 'coxa', corte=.4, e=-.1)
        for i in range(3): V.chapa(f, .026 - .002 * i, lambda P, z=b0 - .012 - .036 * i: np.maximum(np.abs(P[:, 2] - z + .022 * np.exp(-(P[:, 0] / .06) ** 2) * (P[:, 1] < yq)) - .026, pq(P)), None, t=.0040, borda=.0048, alto=.003, cor=ACO if i % 2 else None)
        for s_ in (1, -1):   # escarcelas: laterais e da frente, presas na saia
            for (x, y), n, lg in (((.205, 0), (1, -.1), .085), ((.118, -.150), (.45, -1), .058)):
                for j in range(4): k = 1 + .045 * j; placa(f, (s_ * x * k, yq + y * k, zq - .020 - .058 * j), (s_ * n[0], n[1], .20), lg - .003 * j, .040 if j < 3 else .062, curva=(.115, .3), quina=.10, tipo='ret' if j < 3 else 'gota', osso=WS, cor=ACO if j % 2 else None, deco=filigrana('trama', .0020), borda=.005, alto=.003)
        e = G('aco', ACO2, k=0, res=.0050, dec=.12, gasto=1., folheado=OU)
        for l, s_ in (('.L', 1), ('.R', -1)):   # ombreiras: a esquerda grande, a direita leve
            a, q = V.osso('braco' + l); ax = (q - a) / np.linalg.norm(q - a); up = np.array((.55 * s_, 0, .85)); up -= ax * (up @ ax); up /= np.linalg.norm(up); G_ = 1. if s_ > 0 else .80
            for i in range(5 if s_ > 0 else 4): t = -.16 + .185 * i; n = up * (1 - .05 * i) + ax * (-.45 + .16 * i); n /= np.linalg.norm(n); X, N = V.cola(a + (q - a) * t + n * .1, (.034 if s_ > 0 else .026) + .006 * (4 - i)); w = {'clavicula' + l: max(0, .7 - .25 * i), 'braco' + l: min(1, .3 + .25 * i)}; placa(e, X[0], n, (.122 - .006 * i) * G_, .052 * G_, curva=(.116 * G_, .14), quina=.06, cima=-ax, osso=(lambda w: lambda P: {k: np.full(len(P), v) for k, v in w.items()})(w), borda=.0065, alto=.0042, t=.0046, cor=ACO if i % 2 == 0 else None, deco=filigrana('trama', .0025))
        placa(e, tuple(nk + (.122, .0, .052)), (.85, -.05, .50), .092, .044, curva=(.13, .16), tipo='leque', cima=(-.3, 0, 1), osso='clavicula.L', cor=ACO, deco=filigrana('trama', .0022), borda=.006, alto=.004)
        w = G('aco', ACO, k=0, res=.0050, dec=.13, gasto=1., folheado=OU, lama=.25)
        for l, s_ in (('.L', 1), ('.R', -1)):
            a, q = V.osso('antebraco' + l); rc, bb = V.trecho(a, q, .16, .96, .11); L_ = np.linalg.norm(q - a); d = (q - a) / L_; V.chapa(w, lambda P, a=a, d=d, L_=L_: .012 + .012 * sst(.35, .15, ((P - a) @ d) / L_) + .008 * sst(.85, .97, ((P - a) @ d) / L_), rc, bb, 'antebraco' + l, t=.0044, borda=.0058, alto=.0036, deco=(lambda a, d, L_: lambda P: sst(.10, .16, np.abs((((P - a) @ d) / L_ * 9) % 1 - .5)) * 0 + (np.abs(((P - a) @ d) / L_ - .5) < .018) * 1.)(a, d, L_))
            X, N = V.cola(a + (s_ * .03, .12, .0), .030); placa(w, X[0], N[0], .046, .052, curva=(.052, .060), quina=.12, tipo='oval', osso='antebraco' + l, cor=ACO3, borda=.005, alto=.003); n = N[0] + (s_ * 1.2, 0, 0); n /= np.linalg.norm(n); X, N = V.cola(a + (s_ * .1, .02, 0), .034); placa(w, X[0], n, .044, .036, curva=(.08, .1), tipo='leque', osso='antebraco' + l, borda=.005, alto=.003, cor=ACO2)
            h1, h2 = J['wrist' + l][0], J['finger3-1' + l][0]; dh = J['finger2-1' + l][0] - J['finger5-1' + l][0]; nm = np.cross(h2 - h1, dh) * -s_; nm /= np.linalg.norm(nm); X, N = V.cola(.45 * h1 + .55 * h2 + nm * .05, .010); placa(w, X[0], N[0], .040, .038, curva=(.055, .1), tipo='leque', cima=tuple(h1 - h2), osso='mao' + l, borda=.004, alto=.0025, cor=ACO2)
            for i in range(2, 6):
                for k in (1, 2): a1, b1 = J[f'finger{i}-{k}{l}']; X, N = V.cola(.5 * (a1 + b1) + nm * (.03 if k == 1 else .02) + (h2 - h1) * (.25 if k == 2 else 0), .004); placa(w, X[0], N[0], .0098, .5 * np.linalg.norm(b1 - a1) + .002, curva=(.012, .05), cima=tuple(a1 - b1), osso='mao' + l, borda=0, t=.0028, cor=ACO2)
            a, q = V.osso('coxa' + l); rc, bb = V.trecho(a, q, .34, .88, .14, 96, (s_ * .3, -1, 0)); V.chapa(w, .020, rc, bb, 'coxa' + l, t=.0046, borda=.006, alto=.0038, deco=(lambda a, q: lambda P: filigrana('faixa', .0026, False)((P[:, 0] - a[0] - .5 * (q - a)[0]) / .05, (P[:, 2] - .42 * a[2] - .58 * q[2]) / .075, .05, .075) * (P[:, 1] < a[1] - .02) * (np.abs(P[:, 2] - .42 * a[2] - .58 * q[2]) < .074) * (np.abs(P[:, 0] - a[0] - .5 * (q - a)[0]) < .049))(a, q))
            a, q = V.osso('canela' + l); rc, bb = V.trecho(a, q, .12, .92, .11, 118); V.chapa(w, lambda P, a=a: .016 + .010 * np.exp(-((P[:, 0] - a[0] - s_ * .01) / .010) ** 2) * (P[:, 1] < a[1]), rc, bb, 'canela' + l, t=.0046, borda=.0062, alto=.0040); X, N = V.cola(a + (0, -.12, .015), .032); placa(w, X[0], N[0], .054, .060, curva=(.056, .070), quina=.16, tipo='oval', osso='canela' + l, cor=ACO3, borda=.006, alto=.0038); X2, N2 = V.cola(a + (s_ * .1, -.01, .01), .034); placa(w, X2[0], N2[0], .044, .046, curva=(.12, .12), tipo='leque', cima=(0, .3, 1), osso='canela' + l, borda=.005, alto=.003, cor=ACO2, deco=filigrana('centro', .0014))
            for dz, o_ in ((.072, 'coxa' + l), (-.066, 'canela' + l)): X, N = V.cola(a + (0, -.12, .015 + dz), .024); placa(w, X[0], N[0], .056, .024, curva=(.066, .2), quina=.1, osso=o_, cor=ACO2, borda=.004, alto=.0025)
            ft, tp = J['foot' + l][0], .5 * (J['toe2-1' + l][0] + J['toe3-1' + l][0]); dv = (tp - ft) * (1, 1, 0); Lp = np.linalg.norm(dv); dv /= Lp; pp = V.parte('pe' + l, 'ponta' + l, corte=.5, e=.1)   # sapato de lâminas
            for i in range(6): t0 = -.02 + .040 * i; V.chapa(w, .0135 + .0016 * (5 - i), lambda P, t0=t0, ft=ft, dv=dv, pp=pp: np.maximum.reduce([pp(P), np.abs((P - ft) @ dv - t0) - (.026 if i < 5 else .045), .022 - P[:, 2]]), (np.minimum(ft, tp) - (.09, .16, .1), np.maximum(ft, tp) + (.09, .10, .06)), lambda P, l=l: {'pe' + l: 1 - sst(.10, .16, -(P[:, 1] - J['foot' + l][0][1])), 'ponta' + l: sst(.10, .16, -(P[:, 1] - J['foot' + l][0][1]))}, t=.0036, borda=.0035, alto=.0022, cor=ACO if i % 2 else ACO2)
        k = G('couro', COURO, k=0, res=.0060, dec=.13, gasto=1.)
        for l in ('.L', '.R'): V.chapa(k, .0075, lambda P, l=l: np.maximum(V.parte('pe' + l, 'ponta' + l, 'canela' + l, corte=.5, e=.1)(P), P[:, 2] - .20), (np.array(J['foot' + l][0]) - (.12, .30, .12), np.array(J['foot' + l][0]) + (.12, .16, .16)), t=.005, borda=0, cor=COURO2); V.chapa(k, .0045, V.parte('mao' + l, corte=.4, e=.08), (V.osso('mao' + l)[0] - .22, V.osso('mao' + l)[0] + .22), t=.0032, borda=0, cor=COURO2); ft = J['foot' + l][0]; k.caixa((ft[0] + (.018 if l == '.L' else -.018), ft[1] - .070, .008), (.046, .135, .008), .008, R=rot(0, 0, 8 if l == '.L' else -8), osso='pe' + l, cor='#1a120c')
        for z, inc, fo, al, co in ((zq + .040, 0, .026, .022, None), (zq - .005, 9, .036, .015, COURO3)): V.chapa(k, fo, lambda P, z=z, inc=inc, al=al: np.maximum(np.abs(P[:, 2] - z - P[:, 0] * math.tan(math.radians(inc))) - al, pf(P)), None, 'quadril', t=.0045, borda=.0034, alto=.002, cor=co)
        sh = J['shoulder01.R'][0]; V.tira(k, [sh + (.01, .12, .03), sh + (.045, .0, .055), sh + (.075, -.12, 0), J['spine02'][0] + (0, -.22, .0), J['upperleg01.L'][0] + (.06, -.10, .13), J['upperleg01.L'][0] + (.09, .06, .13)], .021, .038, t=.0042, borda=.0032, alto=.0018, cor=COURO3)
        k.caixa((-.205, yq - .055, zq - .055), (.032, .024, .042), .012, R=rot(0, 6, 55), osso=WS); k.caixa((.150, yq + .125, zq - .045), (.042, .024, .038), .012, R=rot(0, 0, 30), osso=WS); k.cap((-.140, yq + .125, zq - .01), (-.150, yq + .140, zq - .10), .021, .019, osso=WS, cor=COURO3)
        v = G('ouro', '#8a6c3c', k=.002, res=.0044, dec=.28, gasto=1., sujo=.9); X, N = V.cola((0, yq - .3, zq + .040), .036); heroi.fivela(v, X[0], t=1.25); X, N = V.cola((.045, yq - .3, zq + .002), .044); heroi.fivela(v, X[0], rot(0, -9, 0), t=.9)
        t = G('pano', '#5a1a16', k=0, res=.0062, dec=.13, dir=(0, 0, 1), sujo=.8, lama=.55); pano(t, (0, yq - .185, zq + .01), (0, -1, .06), .080, .58, dobras=.016, nd=4, abre=1.3, raio=.17, osso=WS, rasgo=.26, sem=2, furos=.05); pano(t, (0, yq + .172, zq + .01), (0, 1, .06), .10, .60, dobras=.020, nd=5, abre=1.3, raio=.20, osso=WS, rasgo=.28, sem=5, cor=H('#5a1a16', .8), furos=.05)
        cp = K.cp; g2 = G('pano', '#33363a', k=0, res=.0078, dec=.16, dir=(0, .1, 1), sujo=.45, lama=.45); pano(g2, (0, cp[1] + .150, cp[2] + .01), (0, 1, .10), .205, 1.30, dobras=.028, nd=5, abre=1.7, raio=.32, osso=WC, rasgo=.20, sem=3, furos=.03, t=.0068, solto=.30)
        for i in range(3): g2.toro((0, nk[1] + .012 + .006 * i, nk[2] - .012 + .024 * (2 - i)), .112 + .020 * i, .025 - .002 * i, R=rot(-14 + 5 * i, 4 * (-1) ** i, 0), osso='peito', achata=(1.12, .95), cor=H('#33302b', 1 + .15 * (i % 2)))
        ca = [x for x in heroi.cabeca() if x.mat in ('aco', 'couro', 'malha')]; desloca(ca, H_ - np.array((0, .012, 1.752))); return [b, m, p, f, e, w, k, v, t, g2] + ca
    @classmethod
    def arma(K): import heroi; return heroi.espada()
    @classmethod
    def animar(K, arm):
        c, O, tec = K.base(); A = Ator(O, {'cabeca': 10}, tec, caps(1.15)); up = (-.30, -.80, .42); P = A.ciclo('02_07', 2105, 2250, 80, 140, vel=.75, espelho=True); n = P.n; t = np.arange(n) / (n - 1) * T2; A.soma(P, 'peito', 3 * np.sin(2 * t)); A.soma(P, 'coluna', 2.5 * np.sin(t), 'Z'); A.soma(P, 'cabeca', 7 * np.sin(t + .7), 'Z'); P.raiz[:, 0] += .025 * np.sin(t); P.raiz[:, 2] -= .012 * (1 - np.cos(2 * t))
        W = A.ciclo('02_01', 20, 320, 110, 150, vel=1.05); R = Ator(O, {'cabeca': 6, 'coluna': 4}, tec, caps(1.15)).ciclo('09_01', 8, 146, 70, 96, vel=1.05); segura(A, W, (-.30, -.62, -.70), q=.85); segura(A, R, (-.55, .35, -.55), q=.8)
        cl = dict(parado=P, andar=W, correr=R, golpe1=A.golpe('02_07', [(1786, 0), (1835, .22), (1865, .36), (1895, .52), (1945, .95)], P, bate=1865, espelho=True), golpe2=A.golpe('02_07', [(1945, 0), (1966, .18), (1987, .32), (2020, .50), (2075, .92)], P, bate=1987, espelho=True), golpe3=A.golpe('02_08', [(1045, 0), (1100, .28), (1145, .48), (1170, .66), (1205, 1.10)], P, bate=1145), girar=A.golpe('124_07', [(300, 0), (322, .30), (341, .44), (380, .72), (440, 1.15)], P, bate=339), conjurar=A.golpe('02_09', [(200, 0), (232, .22), (268, .40), (300, .70), (340, 1.1)], P, bate=268), dano=tranco(A, P, .5, .9), morrer=A.golpe('90_18', [(64, 0), (100, .32), (140, .66), (240, 1.4)], P, sai=0, bate=70, preso=False)); desaba(A, cl['morrer'], 0.55, 0.95); finaliza(A, arm, cl, dict(andar=1.4, correr=4.8))
FERAS = {'carrasco': Carrasco, 'ossudo': Ossudo, 'carniceiro': Carniceiro, 'vidente': Vidente, 'guerreiro': Guerreiro}; ESCALA = {'carrasco': 1.4, 'carniceiro': 1.15}
if __name__ == '__main__':
    q, n = sys.argv[1:3]; t = int(sys.argv[3]) if len(sys.argv) > 3 else 2048; limpar(); fe, p = n.split('_', 1); t = t if p == 'corpo' else t // 2; d = esculpe('m_' + n, getattr(FERAS[fe], p)(), t, escala=ESCALA.get(fe, 1.), foco=(lambda c: (.5 * (np.array(c.J['head'][0]) + c.J['head'][1]), .19 * c.alt / 1.9 * (1.4 if fe == 'carniceiro' else 1), 1.7))(FERAS[fe].base()[0]) if p == 'corpo' else None); salva_tex(d, q); [d.pop(k) for k in ('cor', 'rel', 'orm')]; pickle.dump(d, open(f'{q}/m_{n}.pk', 'wb')); print('ok', n, flush=True); os._exit(0)
