"""Criaturas próprias do Ferrovento no mesmo padrão do herói. uso: monstros.py <pasta> <nome da peça> [textura]"""
from motor import *; from motor import _uniao; import pickle
from heroi import maos, lado, ACO, ACO2, ACO3, COURO, COURO2, RUBRO, V3
def bip(raiz, q0, q1, c1, p1, cab, ombro, cot, pul, mao, qdl, joe, tor, pon, topo):
    O = {'raiz': (None, (0, 0, 0), (0, 0, .2)), 'quadril': ('raiz', q0, q1), 'coluna': ('quadril', q1, c1), 'peito': ('coluna', c1, p1), 'cabeca': ('peito', cab, topo)}
    for s, x in (('L', 1), ('R', -1)):
        m = lambda v: (v[0] * x, v[1], v[2])
        O |= {f'braco.{s}': ('peito', m(ombro), m(cot)), f'antebraco.{s}': (f'braco.{s}', m(cot), m(pul)), f'mao.{s}': (f'antebraco.{s}', m(pul), m(mao)), f'arma.{s}': (f'mao.{s}', m(mao), (mao[0] * x, mao[1] - .4, mao[2])), f'coxa.{s}': ('quadril', m(qdl), m(joe)), f'canela.{s}': (f'coxa.{s}', m(joe), m(tor)), f'pe.{s}': (f'canela.{s}', m(tor), m(pon))}
    O |= {'capa1': ('peito', c1, (0, c1[1] + .2, c1[2] - .4)), 'capa2': ('capa1', (0, c1[1] + .2, c1[2] - .4), (0, c1[1] + .3, c1[2] - .9)), 'saia.F': ('quadril', (0, -.2, q0[2]), (0, -.3, q0[2] - .6)), 'saia.T': ('quadril', (0, .2, q0[2]), (0, .3, q0[2] - .6))}; return O
class Carrasco:
    """Bruto da forja: 2,9 m, corcunda, carne viva e ferro pregado, brasa no peito aberto, galhada de osso."""
    OM, CO, PU, MA = (.52, -.02, 2.12), (.80, .06, 1.56), (.90, -.22, 1.02), (.93, -.30, .84); QD, JO, TO, PO = (.21, .04, 1.18), (.31, -.10, .66), (.34, .08, .15), (.38, -.26, .05)
    OSSOS = bip(0, (0, .06, 1.15), (0, .04, 1.38), (0, .04, 1.70), (0, -.08, 2.12), (0, -.36, 2.20), OM, CO, PU, MA, QD, JO, TO, PO, (0, -.62, 2.42))
    @staticmethod
    def animar(arm):
        import anima_gente as A
        for n, (d, f) in A.A.items():
            if n in ('parado', 'andar', 'correr', 'golpe1', 'golpe2', 'dano', 'morrer', 'invocar'):
                def g(t, f=f): p = dict(A.completa(f)(t)); p['antebraco.R'] = tuple(np.array(p.get('antebraco.R', (0, 0, 0)), float) * .7); return p
                animar(arm, n, d * 1.35, g, qps=15)
    @classmethod
    def corpo(K):
        r = np.random.default_rng(5); OM, CO, PU, MA, QD, JO, TO, PO = K.OM, K.CO, K.PU, K.MA, K.QD, K.JO, K.TO, K.PO; g = G('carne', '#5a3a30', k=.030, res=.017, dec=.16, dir=(.25, .1, 1), sujo=.6)
        g.elip((0, -.04, 1.98), (.42, .30, .34), osso='peito'); g.elip((0, .12, 2.14), (.40, .26, .26), osso='peito'); g.elip((0, .02, 1.58), (.31, .24, .30), osso='coluna'); g.elip((0, .05, 1.22), (.30, .23, .22), osso='quadril')
        g.esp('elip', (.19, -.27, 2.00), (.22, .13, .17), R=rot(10, 0, -14), osso='peito', cor='#5f3c31'); g.esp('cap', (.10, -.08, 2.28), OM, .17, .21, osso='peito'); g.cap((0, -.10, 2.18), (0, -.42, 2.27), .20, .14, osso='peito'); g.esp('cap', (.12, -.02, 2.30), (.05, -.38, 2.30), .07, .045, osso='peito')
        for i in range(4): g.esp('elip', (.085, -.215 + .006 * i, 1.70 - .115 * i), (.085, .055, .055), osso='coluna' if i < 3 else 'quadril', cor=H('#5a3a30', 1.0 + .1 * (i % 2)))
        for i in range(5): g.esp('cap', (.30 - .02 * i, -.06, 1.86 - .085 * i), (.16, -.24, 1.76 - .085 * i), .034, .022, osso='coluna' if i else 'peito', cor='#6a4a3c')
        g.esp('elip', (.56, -.02, 2.12), (.21, .22, .22), osso='braco.L', cor='#5c3a30'); g.esp('cap', OM, CO, .165, .115, osso='braco.L'); g.esp('elip', (.66, -.10, 1.88), (.11, .11, .20), R=rot(8, 24, 0), osso='braco.L', cor='#664236'); g.esp('elip', (.68, .10, 1.84), (.10, .11, .20), R=rot(0, 24, 0), osso='braco.L')
        g.esp('cap', CO, V3(CO, PU, .45), .125, .125, osso='antebraco.L'); g.esp('cap', V3(CO, PU, .45), PU, .120, .078, osso='antebraco.L'); g.esp('elip', (.88, -.02, 1.40), (.09, .11, .19), osso='antebraco.L', cor='#664236')
        g.esp('caixa', (.925, -.28, .90), (.050, .115, .110), .04, R=rot(0, -8, 0), osso='mao.L')
        for i in range(4): y = -.375 + i * .063; l = (.0, .014, .010, -.008)[i]; g.esp('cap', (.955, y, .83), (.965, y - .01, .745 - l), .036, .032, osso='mao.L'); g.esp('cap', (.965, y - .01, .745 - l), (.895, y - .01, .70 - l), .031, .027, osso='mao.L'); g.esp('cap', (.895, y - .01, .70 - l), (.855, y, .745 - l), .026, .020, osso='mao.L')
        g.esp('cap', (.895, -.35, .92), (.845, -.41, .83), .042, .036, osso='mao.L'); g.esp('cap', (.845, -.41, .83), (.86, -.41, .75), .034, .024, osso='mao.L')
        g.esp('cap', QD, JO, .185, .120, osso='coxa.L'); g.esp('elip', (.27, -.10, .94), (.14, .13, .24), osso='coxa.L', cor='#5c3a30'); g.esp('cap', JO, TO, .105, .072, osso='canela.L'); g.esp('elip', (.335, .06, .46), (.095, .11, .18), osso='canela.L'); g.esp('cap', (.34, .10, .07), (.37, -.20, .05), .088, .070, osso='pe.L')
        for i in range(3): g.esp('cap', (.31 + .055 * i, -.18, .055), (.315 + .062 * i, -.30, .035), .042, .030, osso='pe.L')
        g.esp('elip', (.10, -.36, 1.90), (.135, .16, .17), osso='peito', corta=True); g.elip((0, -.36, 1.84), (.11, .17, .20), osso='peito', corta=True)   # peito aberto
        lz = G('luz', '#ff6a1c', k=.02, res=.016, dec=.2); lz.elip((0, -.17, 1.86), (.17, .10, .19), osso='peito'); [lz.elip((x, -.735, 2.265), (.017, .013, .010), osso='cabeca') for x in (-.052, .052)]
        o = G('osso', '#a08f74', k=.012, res=.0105, dec=.18, dir=(1, .2, .2), sujo=.9, orn=None)
        for i in range(4): z = 2.02 - .075 * i; o.esp('cap', (.235 - .012 * i, -.255, z + .02), (.13, -.345, z - .01), .021, .019, osso='peito'); o.esp('cap', (.13, -.345, z - .01), (.055 - .008 * i + r.uniform(-.02, .02), -.335, z - .035), .019, .009, osso='peito')
        for i in range(7): z = 2.40 - .150 * i; y = .30 + .11 * S(i * .55) - .03 * i; o.cap((0, y - .08, z), (0, y + .10 + .05 * (i % 2), z + .09), .050, .008, osso='peito' if i < 3 else 'coluna' if i < 6 else 'quadril')
        for a, b, c_, r0 in (((.60, .08, 2.30), (.72, .16, 2.52), (.70, .10, 2.74), .050), ((.50, .14, 2.33), (.56, .26, 2.52), (.52, .26, 2.68), .040), ((.70, .02, 2.22), (.86, .04, 2.36), (.90, -.02, 2.52), .040)): o.cap(tuple(-np.array(a) * (1, -1, -1)), tuple(-np.array(b) * (1, -1, -1)), r0, r0 * .7, osso='braco.R'); o.cap(tuple(-np.array(b) * (1, -1, -1)), tuple(-np.array(c_) * (1, -1, -1)), r0 * .7, .006, osso='braco.R')
        ga = [((.09, -.52, 2.40), (.22, -.44, 2.56), .036), ((.22, -.44, 2.56), (.36, -.42, 2.62), .030), ((.36, -.42, 2.62), (.47, -.48, 2.76), .024), ((.22, -.44, 2.56), (.21, -.50, 2.76), .024), ((.36, -.42, 2.62), (.37, -.52, 2.80), .020), ((.47, -.48, 2.76), (.50, -.58, 2.90), .016), ((.12, -.50, 2.44), (.16, -.66, 2.54), .020)]
        for i, (a, b, r0) in enumerate(ga): o.esp('cap', a, b, r0, r0 * .72 if i in (0, 1, 2) else .005, osso='cabeca')
        for i in range(3): o.esp('cap', (.32 + .062 * i, -.29, .045), (.325 + .066 * i, -.37, .012), .022, .005, osso='pe.L', cor='#5a4c3c')
        f = G('ferro', '#4d4a48', k=0, res=.0100, dec=.12, gasto=1., folheado=np.array(hexa('#7a5a34')))   # máscara, ombreira, placas pregadas
        cab = lambda P: _uniao(.02, d_elip(P, (0, -.54, 2.30), (.135, .175, .155)), d_cap(P, (0, -.62, 2.24), (0, -.66, 2.10), .100, .062))
        def olhos(P): x = np.abs(P[:, 0]); z = P[:, 2] - 2.265; e = np.maximum(np.abs(z - .22 * (x - .05)) - .014, np.maximum(.020 - x, x - .095)); f_ = np.min([np.maximum(np.abs(x - q) - .0055, np.abs(z + .105) - .050 + .5 * q) for q in (0., .026, .052)], 0); return np.maximum(np.minimum(e, f_), P[:, 1] + .60)
        casca(f, lambda P: cab(P) - .014 - .016 * np.exp(-(P[:, 0] / .016) ** 2), lambda P: np.maximum.reduce([-olhos(P), P[:, 1] + .44 + .25 * (2.36 - P[:, 2])]), ((-.18, -.80, 1.98), (.18, -.36, 2.52)), t=.0075, borda=.009, alto=.006, osso='cabeca')
        for i, (R0, phi, a, h) in enumerate(((.285, 76, .26, .125), (.310, 44, .285, .110), (.300, 13, .275, .100), (.275, -15, .24, .092))): p = math.radians(phi); placa(f, np.array((.53, -.01, 2.10)) + R0 * np.array((C(p), 0, S(p))), (C(p), 0, S(p)), a, h, curva=(a * 1.1, .26), cima=(-S(p), 0, C(p)), quina=.08, osso='braco.L', cor=ACO2 if i % 2 else None, deco=filigrana('centro', .0060), borda=.013, alto=.009, t=.009)
        for i, (dx, z, L) in enumerate(((.62, 2.48, .24), (.78, 2.38, .21), (.50, 2.46, .17))): f.cap((dx, -.02 + .09 * i, z - .06), (dx + .10, -.04 + .12 * i, z + L), .034, .003, osso='braco.L', cor=ACO)
        membro(f, V3(CO, PU, .16), V3(CO, PU, .92), .137, .100, (1, -.3, .2), 118, ponta=.08, quina=.02, osso='antebraco.L', espelho=True, deco=filigrana('centro', .0055), borda=.012, alto=.008, t=.0085)
        for i in range(4): f.esp('cap', (.955 - .0 * i, -.17 + .0 * i, 1.34 - .085 * i), (1.075 - .012 * i, -.16, 1.38 - .085 * i), .024, .003, osso='antebraco.L')
        placa(f, (.315, -.225, .68), (.12, -1, .1), .105, .125, curva=(.125, .16), quina=.2, tipo='oval', osso='canela.L', espelho=True, borda=.012, alto=.008, t=.008); membro(f, (.315, -.06, .58), (.34, .05, .20), .118, .092, (.1, -1, 0), 105, ponta=.08, quina=.02, osso='canela.L', espelho=True, borda=.011, alto=.007, t=.008, cor=ACO2)
        casca(f, lambda P: d_elip(P * (1, 1, 0) + (0, 0, 1.22), (0, .05, 1.22), (.315, .245, .3)) - .02, lambda P: np.abs(P[:, 2] - 1.30) - .055, ((-.38, -.26, 1.2), (.38, .36, 1.4)), t=.010, borda=.012, alto=.008, osso='quadril')
        placa(f, (0, -.235, 1.24), (0, -1, .08), .13, .16, curva=(.24, .4), quina=.1, tipo='gota', osso='quadril', deco=filigrana('centro', .0055), borda=.013, alto=.009, t=.010, cor=ACO2)
        pr = G('ferro', '#2f2b29', k=0, res=.0085, dec=.2); 
        for x, y, z, os_ in ((.24, -.375, 2.13, 'peito'), (.33, -.33, 2.06, 'peito'), (.27, -.38, 2.20, 'peito'), (.37, -.30, 1.96, 'peito')): pr.esp('cap', (x * .9, y * .9, z), (x * 1.06, y * 1.10, z + .02), .018, .015, osso=os_); pr.esp('elip', (x * 1.06, y * 1.10, z + .02), (.027, .020, .027), osso=os_)
        A_ = [np.array(p, float) for p in ((-.40, -.30, 2.24), (-.18, -.44, 2.02), (.05, -.42, 1.66), (.28, -.27, 1.40), (.33, .02, 1.33))]; N = 26   # corrente cruzada no peito
        for i in range(N):
            t = i / (N - 1) * (len(A_) - 1); k_ = min(int(t), len(A_) - 2); u = t - k_; p0, p1, p2, p3 = [A_[max(0, min(len(A_) - 1, k_ + d))] for d in (-1, 0, 1, 2)]; pt = .5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u ** 3); dv = (p2 - p0) * .5 * (1 - u) + (p3 - p1) * .5 * u; dv /= np.linalg.norm(dv); n = np.array((pt[0], pt[1], 0)); n /= np.linalg.norm(n); s = np.cross(dv, n); ex = (s if i % 2 else n * .9 + s * .3); ex /= np.linalg.norm(ex); pr.toro(tuple(pt + n * .02), .034, .0095, R=np.column_stack((dv, ex, np.cross(dv, ex))), osso='peito' if pt[2] > 1.72 else 'coluna' if pt[2] > 1.42 else 'quadril', achata=(1.25, .72))
        t_ = G('pano', '#3a2018', k=0, res=.0115, dec=.16, dir=(0, 0, 1), sujo=1., lama=.7, sangue=.2); pano(t_, (0, -.215, 1.25), (0, -1, .05), .17, .72, dobras=.032, nd=4, abre=1.3, raio=.33, osso='saia.F', rasgo=.4, sem=2, furos=.1, t=.011); pano(t_, (0, .30, 1.25), (0, 1, .05), .24, .78, dobras=.036, nd=5, abre=1.3, raio=.36, osso='saia.T', rasgo=.4, sem=5, furos=.1, t=.011)
        for sx in (1, -1): pano(t_, (sx * .30, .04, 1.24), (sx, 0, .05), .19, .50, dobras=.03, nd=4, abre=1.2, raio=.3, osso='coxa.L' if sx > 0 else 'coxa.R', rasgo=.45, sem=7 + sx, furos=.1, t=.011, cor=COURO2)
        c = G('couro', COURO, k=.004, res=.0115, dec=.16, gasto=1.)
        for q in (.05, .16, .27): c.esp('toro', V3(PU, V3(CO, PU, .0), q), .088 + .06 * q, .014, R=rot(12, -14, 0), osso='antebraco.L')
        for i in range(7): c.esp('toro', V3(TO, JO, .02 + .055 * i), .080 + .003 * i, .017, R=rot(9 * (-1) ** i, 6, 0), osso='canela.L')
        return [g, lz, o, f, pr, t_, c]
    @classmethod
    def arma(K):
        """Malho de bigorna com brasa no meio."""
        f = G('ferro', '#4a4745', k=0, res=.0105, dec=.14, gasto=1., folheado=np.array(hexa('#7a5a34'))); cx = lambda P: np.linalg.norm(np.maximum(np.abs(P - (0, 0, 1.42)) - (.15, .27, .15) + .03, 0), axis=1) - .03; f._add(lambda P: np.maximum(cx(P), -(np.maximum(np.abs(np.abs(P[:, 1]) - .10) - .014, .118 - np.abs(P[:, 0])) * .9)), ((-.16, -.28, 1.26), (.16, .28, 1.58)), None, 'arma', False)
        for y in (-.27, .27): f.caixa((0, y, 1.42), (.175, .040, .175), .016, osso='arma', cor=ACO); [f.elip((x, y * 1.16, z), .022, osso='arma') for x in (-.11, .11) for z in (1.31, 1.53)]
        f.cap((0, 0, 1.56), (0, 0, 1.84), .046, .004, osso='arma'); f.cap((0, 0, 1.16), (0, 0, 1.30), .052, .060, osso='arma'); f.cap((0, 0, -.42), (0, 0, -.30), .012, .050, osso='arma'); [f.toro((0, 0, z), .046, .014, osso='arma') for z in (-.28, .30, 1.16)]
        l = G('luz', '#ff6a1c', k=0, res=.013, dec=.2); l.caixa((0, 0, 1.42), (.128, .22, .128), .02, osso='arma'); m = G('madeira', '#3b2a1c', k=.01, res=.011, dec=.2); m.cap((0, 0, -.32), (0, 0, 1.25), .038, .036, osso='arma'); c = G('couro', COURO2, k=.003, res=.009, dec=.2); [c.toro((0, 0, -.24 + .036 * i), .038, .010, R=rot(14), osso='arma') for i in range(14)]; return [f, l, m, c]
def _humano(arm):
    import anima_gente as A; A.bonecos(arm)
class Ossudo:
    """Soldado morto: esqueleto com restos de armadura enferrujada, no esqueleto do herói."""
    import heroi as _h; OSSOS = _h.OSSOS; animar = staticmethod(_humano)
    @classmethod
    def corpo(K):
        from heroi import OMB, COT, PUL, QDL, JOE, TOR; r = np.random.default_rng(3); o = G('osso', '#7d6d55', k=.006, res=.0062, dec=.16, dir=(.1, .2, 1), sujo=1., lama=.35)
        for i in range(16): z = 1.02 + .040 * i; y = .035 + .022 * S((z - 1.0) * 5); o.elip((0, y, z), (.024, .024, .018), osso='quadril' if z < 1.08 else 'coluna' if z < 1.28 else 'peito'); o.cap((0, y + .02, z), (0, y + .055, z - .012), .010, .005, osso='quadril' if z < 1.08 else 'coluna' if z < 1.28 else 'peito')
        for i in range(8):   # costelas
            z = 1.50 - .036 * i; R0 = (.085, .115, .132, .140, .142, .138, .128, .112)[i]; pts = [(R0 * S(a), .045 - .115 * (1 - C(a)) * .62, z - .060 * (1 - C(a)) * .5) for a in np.linspace(.15, 2.75 if i < 6 else 1.9, 9)]
            for s in (1, -1):
                if (i, s) in ((3, -1), (5, 1)): pts_ = pts[:5]
                else: pts_ = pts
                [o.cap((p[0] * s, p[1], p[2]), (q[0] * s, q[1], q[2]), .0092, .0088, osso='peito') for p, q in zip(pts_, pts_[1:])]
        o.cap((0, -.098, 1.47), (0, -.104, 1.30), .015, .010, osso='peito', cor=None); o.esp('cap', (.015, -.07, 1.515), (.165, -.005, 1.535), .011, .012, osso='peito'); o.esp('elip', (.105, .070, 1.43), (.050, .010, .068), osso='peito')
        o.esp('elip', (.074, .030, 1.050), (.060, .016, .052), R=rot(24, 14, 34), osso='quadril'); o.esp('cap', (.088, .010, 1.02), (.092, .004, .985), .024, osso='quadril'); o.elip((0, .055, 1.01), (.04, .025, .055), osso='quadril'); o.esp('cap', (.04, -.045, .985), (0, -.055, .975), .015, osso='quadril')
        def osso_(a, b, r0, n, e=1.7): o.esp('cap', a, b, r0, r0 * .92, osso=n); o.esp('elip', a, r0 * e, osso=n); o.esp('elip', b, r0 * e * .95, osso=n)
        osso_(OMB, COT, .0165, 'braco.L'); a, b = np.array(COT), np.array(PUL); osso_(tuple(a + (.008, -.01, 0)), tuple(b + (.010, -.010, 0)), .0105, 'antebraco.L'); osso_(tuple(a + (-.010, .012, 0)), tuple(b + (-.012, .010, 0)), .0095, 'antebraco.L'); osso_(QDL, JOE, .0215, 'coxa.L', 1.6); a, b = np.array(JOE), np.array(TOR); osso_(tuple(a + (-.006, -.006, -.02)), tuple(b), .0185, 'canela.L', 1.5); osso_(tuple(a + (.022, .012, -.03)), tuple(b + (.020, .008, 0)), .0085, 'canela.L'); o.esp('elip', (JOE[0], JOE[1] - .035, JOE[2]), (.022, .014, .024), osso='canela.L')
        for i in range(4): o.esp('cap', (.128 + .010 * (i - 1.5), -.005, .055), (.140 + .016 * (i - 1.5), -.150 + .012 * i, .018), .0095, .0070, osso='pe.L')
        o.esp('elip', (.130, .045, .045), (.024, .040, .030), osso='pe.L'); ma = maos('osso', '#7d6d55', -.0045); ma.sujo = 1.
        c = np.array((0, -.004, 1.735)); o.elip(c + (0, .018, .035), (.074, .092, .080), osso='cabeca'); o.elip(c + (0, -.055, -.020), (.052, .042, .055), osso='cabeca'); o.esp('cap', (.060, -.050, 1.715), (.030, -.088, 1.705), .013, .012, osso='cabeca'); o.cap((-.04, -.082, 1.756), (.04, -.082, 1.756), .015, osso='cabeca')
        o.cap((-.030, -.078, 1.632), (.030, -.078, 1.632), .013, osso='cabeca'); o.esp('cap', (.032, -.076, 1.634), (.060, -.010, 1.690), .012, .011, osso='cabeca'); o.esp('elip', (.030, -.100, 1.732), (.0195, .034, .0175), osso='cabeca', corta=True); o.elip((0, -.104, 1.700), (.011, .03, .017), osso='cabeca', corta=True); [o.cap((x, -.090, 1.676), (x, -.090, 1.658), .0052, .0042, osso='cabeca') for x in np.linspace(-.028, .028, 7)]; [o.cap((x, -.088, 1.645), (x, -.090, 1.655), .005, .004, osso='cabeca') for x in np.linspace(-.025, .025, 6)]
        cn = G('carne', '#43302a', k=.010, res=.0085, dec=.16, dir=(.1, .1, 1), sujo=1.); cn.cap((0, .035, 1.50), (0, .020, 1.655), .030, .026, osso='peito'); cn.esp('cap', (.035, .02, 1.655), (.10, -.02, 1.53), .011, .008, osso='peito'); cn.esp('cap', V3(OMB, COT, .1), V3(OMB, COT, .7), .024, .014, osso='braco.L'); cn.esp('cap', (.100, .012, .93), V3(QDL, JOE, .7), .034, .018, osso='coxa.L'); cn.elip((.050, .02, 1.40), (.070, .05, .085), osso='peito'); cn.elip((0, .03, 1.03), (.085, .040, .05), osso='quadril')   # tendão e carne seca
        lz = G('luz', '#7dff5a', k=0, res=.005, dec=.3); [lz.elip((x, -.074, 1.732), .0085, osso='cabeca') for x in (-.030, .030)]
        f = G('ferro', '#54483e', k=0, res=.0056, dec=.14, gasto=1., folheado=np.array(hexa('#6b5335')))
        casca(f, lambda P: d_elip(P, (0, .012, 1.765), (.086, .108, .096)), lambda P: np.maximum(1.738 + .035 * sst(-.02, .08, -P[:, 1]) + .010 * ruido(P * 60, 4) - P[:, 2], -9), ((-.12, -.14, 1.70), (.12, .15, 1.92)), t=.0045, borda=.006, alto=.0035, osso='cabeca'); placa(f, (0, -.118, 1.725), (0, -1, 0), .010, .042, curva=(.03, .2), tipo='gota', osso='cabeca', borda=.003, alto=.002)
        for i, (R0, phi, a_, h) in enumerate(((.085, 58, .078, .046), (.088, 24, .076, .040), (.082, -6, .068, .038))): p = math.radians(phi); placa(f, np.array((.188, .012, 1.505)) + R0 * np.array((C(p), 0, S(p))), (C(p), 0, S(p)), a_, h, curva=(a_ * 1.12, .11), cima=(-S(p), 0, C(p)), osso='braco.L', borda=.0055, alto=.0035, deco=filigrana('trama', .0020))
        membro(f, V3(COT, PUL, .20), V3(COT, PUL, .92), .038, .032, (.8, -.5, .3), 120, ponta=.08, osso='antebraco.R' if 0 else 'antebraco.L', borda=.005, alto=.003); membro(f, V3(JOE, TOR, .10), V3(JOE, TOR, .88), .050, .040, (.1, -1, 0), 100, ponta=.12, quina=.008, osso='canela.L', espelho=True, borda=.005, alto=.003)
        casca(f, lambda P: d_elip(P * (1, 1, 0) + (0, 0, 1.02), (0, .01, 1.02), (.150, .115, .3)), lambda P: np.abs(P[:, 2] - 1.02) - .026, ((-.18, -.14, .97), (.18, .16, 1.07)), t=.005, borda=.005, alto=.003, osso='quadril', cor=COURO)
        t = G('pano', '#3b3a33', k=0, res=.0066, dec=.16, dir=(0, 0, 1), sujo=1., lama=.6); pano(t, (0, -.112, 1.02), (0, -1, .05), .10, .50, dobras=.018, nd=4, abre=1.2, raio=.17, osso='saia.F', rasgo=.45, sem=3, furos=.16); pano(t, (0, .122, 1.02), (0, 1, .05), .125, .56, dobras=.022, nd=5, abre=1.2, raio=.2, osso='saia.T', rasgo=.45, sem=9, furos=.16)
        pano(t, (0, .110, 1.545), (0, 1, .1), .145, .95, dobras=.03, nd=5, abre=1.3, raio=.28, osso=lambda P: {'peito': 1 - sst(1.45, 1.30, P[:, 2]), 'capa1': sst(1.45, 1.30, P[:, 2])}, rasgo=.5, sem=13, furos=.2, cor='#33201c'); [t.toro((0, .02, 1.545 - .016 * i), .100 + .012 * i, .017, R=rot(-14 + 8 * i, 6 * (-1) ** i, 0), osso='peito', cor='#33201c') for i in range(3)]
        return [o, ma, cn, lz, f, t]
class Carniceiro:
    """Cão carniceiro: couro cinza repuxado, costelas à mostra, focinho de osso, crina de espinhos."""
    M = dict(alt=.92, comp=1.06, larg=.155, cabeca=(-.92, 1.05), cauda=.75, corpo=(.15, .26, .22), perna=(.07, .045, .035))
    import bichos as _b; OSSOS = _b.quad_ossos(M)
    @staticmethod
    def animar(arm): import bichos as B; B.anima_quad(arm, Carniceiro.M)
    @classmethod
    def corpo(K):
        r = np.random.default_rng(4); g = G('carne', '#4d3b35', k=.022, res=.0115, dec=.15, dir=(.1, 1, .25), sujo=.8); J = .92; Lf, Lt = -.53, .53; w = .155
        g.elip((0, Lf + .10, J + .03), (.150, .26, .225), osso='peito'); g.elip((0, -.02, J + .02), (.108, .34, .150), osso='peito'); g.elip((0, Lt - .10, J + .02), (.125, .19, .165), osso='quadril'); g.cap((0, Lf + .05, J + .16), (0, Lt - .05, J + .13), .062, .060, osso='peito')
        for i in range(7): y = -.40 + .085 * i; R0 = .168 - .012 * abs(i - 1.5); g.esp('cap', (.030, y + .02, J + .155), (R0 * .92, y, J + .06), .019, .018, osso='peito', cor='#77665a'); g.esp('cap', (R0 * .92, y, J + .06), (R0 * .62, y - .035, J - .110 + .015 * i), .018, .011, osso='peito', cor='#77665a')
        g.cap((0, -.44, J + .10), (0, -.74, 1.06), .125, .092, osso='pescoco'); g.esp('cap', (.06, -.44, J + .0), (.05, -.78, .99), .050, .034, osso='pescoco'); g.elip((0, -.84, 1.06), (.095, .125, .090), osso='cabeca'); g.esp('elip', (.062, -.84, 1.02), (.040, .080, .055), osso='cabeca')
        g.esp('elip', (w * .85, Lf + .06, J - .02), (.075, .125, .175), osso='fe.L', cor='#5d4740'); g.esp('cap', (w, Lf + .08, J - .08), (w + .01, Lf + .10, .50), .068, .044, osso='fe.L'); g.esp('cap', (w + .01, Lf + .10, .50), (w, Lf + .0, .14), .042, .030, osso='fi.L'); g.esp('elip', (w + .008, Lf + .11, .42), (.040, .048, .11), osso='fi.L')
        g.esp('elip', (w * .85, Lt - .04, J - .08), (.078, .145, .200), osso='te.L', cor='#5d4740'); g.esp('cap', (w, Lt - .02, J - .10), (w + .01, Lt - .14, .52), .080, .050, osso='te.L'); g.esp('cap', (w + .01, Lt - .14, .52), (w, Lt + .10, .33), .048, .028, osso='ti.L'); g.esp('cap', (w, Lt + .10, .33), (w, Lt + .02, .10), .028, .028, osso='ti.L')
        for y, o_ in ((Lf - .02, 'fi.L'), (Lt + .0, 'ti.L')): g.esp('elip', (w, y - .02, .055), (.052, .075, .045), osso=o_); [g.esp('cap', (w + dx, y - .04, .055), (w + dx * 1.5, y - .115, .035), .024, .017, osso=o_) for dx in (-.032, 0, .032)]
        g.cap((0, Lt, J + .08), (0, Lt + .35, J + .02), .046, .030, osso='cauda1'); g.cap((0, Lt + .35, J + .02), (0, Lt + .80, J - .16), .030, .010, osso='cauda2')
        o = G('osso', '#a29276', k=.006, res=.0082, dec=.15, dir=(.1, 1, .1), sujo=1.); o.cap((0, -.86, 1.120), (0, -1.16, 1.030), .056, .030, osso='cabeca'); o.esp('cap', (.052, -.90, 1.085), (.022, -1.15, 1.020), .030, .018, osso='cabeca'); o.elip((0, -.84, 1.135), (.072, .085, .034), osso='cabeca'); o.esp('elip', (.054, -.930, 1.100), (.026, .032, .020), osso='cabeca', corta=True); o.esp('elip', (.012, -1.175, 1.040), (.008, .03, .010), osso='cabeca', corta=True)
        o.cap((-.020, -1.10, .915), (.020, -1.10, .915), .018, osso='cabeca'); o.esp('cap', (.020, -1.10, .915), (.056, -.84, .985), .017, .022, osso='cabeca')
        for i in range(6): y = -1.13 + .040 * i; x = .020 + .0050 * i; L = .062 if i == 1 else .034; o.esp('cap', (x, y, 1.012 + .004 * i), (x, y - .006, 1.012 - L), .0088, .002, osso='cabeca'); o.esp('cap', (x - .002, y + .018, .925 + .009 * i), (x - .002, y + .012, .925 + .009 * i + L * .85), .0075, .002, osso='cabeca')
        for i in range(12): y = -.70 + .105 * i; z = J + (.22 if y < -.4 else .205) + (.02 if y < -.5 else 0); L = .20 * (1 - abs(i - 3) * .075); os_ = 'pescoco' if y < -.52 else 'peito' if y < .22 else 'quadril'; o.cap((0, y, z - .04), (0, y + L * .45, z + L * .55), .026, .015, osso=os_, cor='#6f604c'); o.cap((0, y + L * .45, z + L * .55), (0, y + L * 1.1, z + L * .75), .015, .003, osso=os_, cor='#8f7f65')
        o.esp('cap', (.05, -.80, 1.13), (.115, -.66, 1.25), .030, .020, osso='cabeca', cor='#6f604c'); o.esp('cap', (.115, -.66, 1.25), (.10, -.56, 1.38), .020, .003, osso='cabeca', cor='#8f7f65'); o.esp('cap', (w + .05, Lf + .10, J + .10), (w + .13, Lf + .26, J + .22), .030, .003, osso='fe.L', cor='#6f604c')
        for y, o_ in ((Lf - .02, 'fi.L'), (Lt + .0, 'ti.L')): [o.esp('cap', (w + dx * 1.5, y - .110, .042), (w + dx * 1.7, y - .165, .008), .014, .003, osso=o_, cor='#3a3026') for dx in (-.032, 0, .032)]
        for i in range(6): t = i / 5; o.cap((0, Lt + .10 + .62 * t, J + .10 - .2 * t), (0, Lt + .18 + .62 * t, J + .17 - .22 * t), .014 - .006 * t, .002, osso='cauda1' if t < .4 else 'cauda2', cor='#6f604c')
        lz = G('luz', '#ff5a18', k=0, res=.006, dec=.3); lz.esp('elip', (.047, -.928, 1.098), (.014, .017, .011), osso='cabeca'); lz.elip((0, -.96, .985), (.024, .09, .016), osso='cabeca')
        f = G('ferro', '#4a4440', k=0, res=.0075, dec=.16, gasto=1.); dv = np.array((0, -.95, .32)); dv /= np.linalg.norm(dv); casca(f, lambda P: d_cap(P, (0, -.44, J + .10), (0, -.74, 1.06), .137, .106), lambda P: np.abs((P - (0, -.60, 1.04)) @ dv) - .036, ((-.2, -.75, .84), (.2, -.45, 1.24)), t=.006, borda=.007, alto=.004, osso='pescoco')
        for i in range(9): a = (i + .5) * T2 / 9; u = np.array((S(a), 0, C(a))); e_ = np.cross(dv, (1, 0, 0)); q = S(a) * np.array((1, 0, 0)) + C(a) * e_ / np.linalg.norm(e_); c_ = np.array((0, -.60, 1.055)); f.cap(tuple(c_ + q * .118), tuple(c_ + q * .185), .013, .002, osso='pescoco')
        for i in range(5): f.toro((.0 + .012 * (i % 2), -.655 - .012 * i, .90 - .043 * i), .020, .0056, R=rot(90 if i % 2 else 0, 90, 0), osso='pescoco', achata=(1.3, .75))
        return [g, o, lz, f]
class Vidente:
    """Vidente do vendaval: manto em camadas, máscara de bronze, xale rasgado. Serve de herói (pano) e de inimiga."""
    import heroi as _h; OSSOS = _h.OSSOS; animar = staticmethod(_humano)
    @classmethod
    def corpo(K):
        import heroi as h; from heroi import OMB, COT, PUL, TOR; r = np.random.default_rng(9); ESC, AZ, CR = '#25262b', '#2f3b42', '#6a5c47'; BR = np.array(hexa('#b08a4c')); T = h.tronco
        b = G('pano', ESC, k=.018, res=.0085, dec=.16, dir=(.2, .1, 1)); b._add(lambda P: T(P * (1.10, 1.04, 1), 0), ((-.17, -.13, .9), (.17, .13, 1.57)), None, lambda P: {'peito': sst(1.24, 1.32, P[:, 2]), 'coluna': sst(1.24, 1.32, 2.56 - P[:, 2]) * sst(1.05, 1.12, P[:, 2]), 'quadril': sst(1.05, 1.12, 2.17 - P[:, 2])}, False); b.cap((0, .018, 1.50), (0, .012, 1.62), .056, .050, osso='peito'); b.esp('elip', (.158, .012, 1.500), (.062, .062, .060), osso='braco.L'); b.esp('cap', OMB, COT, .052, .044, osso='braco.L')
        t = G('pano', AZ, k=0, res=.0074, dec=.12, dir=(0, 0, 1), sujo=.9, lama=.42)
        def sino(z0, z1, a0, a1, amp, n, os_, sem, cor, solta=.05):   # saia em sino com pregas
            def d(P): th = np.arctan2(P[:, 0], -P[:, 1]); q = np.clip((z0 - P[:, 2]) / (z0 - z1), 0, 1.1); R = a0 + (a1 - a0) * q ** 1.15 + amp * (.25 + .75 * q) * (np.sin(th * n + sem + 1.2 * np.sin(q * 2 + sem)) + .4 * np.sin(th * n * 2 + sem * 2)); return (np.hypot(P[:, 0], P[:, 1] * 1.16) - R) * .82
            rc = lambda P: np.maximum(P[:, 2] - z0, z1 + solta * (ruido(np.column_stack((np.arctan2(P[:, 0], P[:, 1]) * 4, 0 * P[:, 0], 0 * P[:, 0] + sem)), 5) + np.abs(ruido(np.column_stack((np.arctan2(P[:, 0], P[:, 1]) * 17, 0 * P[:, 0], P[:, 2] * 3)), 6))) - P[:, 2]); m = a1 + amp * 1.6 + .02; casca(t, d, rc, ((-m, -m, z1 - .08), (m, m, z0 + .01)), t=.0056, borda=0, osso=os_, cor=cor)
        def pernas(P): x, y = P[:, 0], P[:, 1]; q = sst(1.05, .70, P[:, 2]); l = sst(-.10, .10, x); fr = sst(.13, .03, np.abs(x)); return {'quadril': 1 - q, 'coxa.L': q * l * (1 - fr) , 'coxa.R': q * (1 - l) * (1 - fr), 'saia.F': q * fr * (y < 0), 'saia.T': q * fr * (y >= 0)}
        sino(1.10, .10, .128, .270, .013, 11, pernas, 1, ESC, .05); sino(1.12, .42, .134, .240, .012, 9, pernas, 4, AZ, .22)
        pano(t, (0, -.140, 1.09), (0, -1, .10), .072, .88, dobras=.010, nd=3, abre=1.25, raio=.2, osso='saia.F', rasgo=.18, sem=6, cor=CR); pano(t, (0, .115, 1.555), (0, 1, .1), .165, .98, dobras=.032, nd=5, abre=1.4, raio=.26, osso=lambda P: {'peito': 1 - sst(1.45, 1.30, P[:, 2]), 'capa1': sst(1.45, 1.30, P[:, 2]) * (1 - sst(1.1, .9, P[:, 2])), 'capa2': sst(1.1, .9, P[:, 2])}, rasgo=.35, sem=8, furos=.08, cor='#3c2a24')
        ma = np.array((PUL[0], PUL[1], PUL[2])); d_ = ma - np.array(COT); d_ /= np.linalg.norm(d_)   # mangas boca de sino
        def manga(P): q = (P - np.array(COT)) @ d_; e = P - np.array(COT) - q[:, None] * d_; h_ = np.clip(q / .30, 0, 1.2); th = np.arctan2(e[:, 1], e[:, 0]); R = .046 + .060 * h_ ** 1.5 + .008 * h_ * np.sin(th * 6); baixo = .05 * h_ ** 2; e = e + np.array((0, 0, 1)) * (baixo * .5)[:, None]; return (np.linalg.norm(e, axis=1) - R) * .8
        casca(t, manga, lambda P: (lambda q: np.maximum(-q - .03, q - .31 - .03 * ruido(P * 22, 5)))((P - np.array(COT)) @ d_), ((.20, -.16, .85), (.52, .16, 1.30)), t=.0052, borda=0, osso='antebraco.L', espelho=True, cor=AZ)
        g2 = G('pano', '#3c2a24', k=.008, res=.0068, dec=.18, dir=(1, .2, .1), sujo=.8); [g2.toro((0, .012, 1.575 - .024 * i), .098 + .020 * i, .021, R=rot(-14 + 6 * (i % 2), 6 * (-1) ** i, 0), osso='peito', achata=(1.06, .92), cor=H('#3c2a24', r.uniform(.8, 1.3))) for i in range(4)]
        Z = 1.735; cz = G('pano', ESC, k=.0, res=.0068, dec=.14, dir=(.1, .8, .5), sujo=.7)   # capuz fundo
        fc = lambda P: _uniao(.02, d_elip(P, (0, .030, Z + .015), (.104, .125, .128)), d_cap(P, (0, .10, Z + .07), (0, .20, Z + .01), .045, .010), d_cap(P, (0, .03, Z - .05), (0, .03, 1.575), .098, .118)) + .006 * np.sin(np.arctan2(P[:, 0], P[:, 1]) * 9 + P[:, 2] * 12); casca(cz, fc, lambda P: np.maximum(-((np.hypot(P[:, 0] / .074, (P[:, 2] - Z + .020) / .112) - 1) * .074 * 1.0) - np.clip(P[:, 1] + .02, 0, 1) * 3 if 0 else np.where(P[:, 1] < .0, (1 - np.hypot(P[:, 0] / .076, (P[:, 2] - Z + .020) / .112)) * .076, -.2), 1.56 - P[:, 2]), ((-.15, -.13, 1.53), (.15, .24, 1.92)), t=.0062, borda=0, osso='cabeca')
        es = G('couro', '#0b0a0a', k=.01, res=.009, dec=.2, sujo=0.); es.elip((0, .022, Z), (.080, .096, .105), osso='cabeca')
        m = G('ouro', '#9a7a45', k=0, res=.0042, dec=.16, gasto=.9, sujo=.9, folheado=BR * 1.1)   # máscara lisa com olhos riscados
        fm = lambda P: _uniao(.010, d_elip(P, (0, .006, Z - .006), (.071, .094, .100)), d_cap(P, (0, -.086, Z + .012), (0, -.100, Z - .030), .008, .011))
        rm = lambda P: np.maximum(np.maximum(P[:, 1] + .028, np.hypot(P[:, 0] / .066, (P[:, 2] - Z + .010) / .095) * .066 - .066), -np.minimum(np.maximum(np.abs(P[:, 2] - Z - .012 + .35 * np.abs(np.abs(P[:, 0]) - .030)) - .0052, np.abs(np.abs(P[:, 0]) - .030) - .018), np.maximum(np.abs(P[:, 0]) - .0022, np.abs(P[:, 2] - Z + .070) - .018)))
        casca(m, fm, rm, ((-.09, -.13, Z - .13), (.09, .0, Z + .12)), t=.0036, borda=.0034, alto=.0022, osso='cabeca', deco=lambda P: filigrana('trama', .0016, False)(P[:, 0] / .06, (P[:, 2] - Z - .055) / .03, .06, .03) * (np.abs(P[:, 2] - Z - .055) < .029))
        for i in range(7): a = math.radians(-54 + 18 * i); m.cap((S(a) * .088, -.055, Z + .020 + C(a) * .088), (S(a) * (.150 + .02 * (i % 2 == 1)), -.035, Z + .020 + C(a) * (.150 + .03 * (i % 2 == 1))), .0062, .0015, osso='cabeca')   # raios
        lz = G('luz', '#7fe9ff', k=0, res=.0050, dec=.3); [lz.elip((x, -.070, Z + .010), (.015, .010, .007), osso='cabeca') for x in (-.030, .030)]; lz.elip((0, -.142, 1.385), (.014, .010, .018), osso='peito')
        placa(m, (0, -.128, 1.385), (0, -1, .1), .040, .050, curva=(.09, .12), tipo='gota', osso='peito', borda=.005, alto=.003, deco=filigrana('centro', .0016)); casca(m, lambda P: T(P * (1.10, 1.04, 1), .012), lambda P: np.abs(P[:, 2] - 1.105) - .026, ((-.17, -.15, 1.06), (.17, .15, 1.15)), t=.0038, borda=.0045, alto=.0026, osso='quadril', deco=lambda P: filigrana('faixa', .0018, False)(P[:, 0] / .13, (P[:, 2] - 1.105) / .024, .13, .024) * (P[:, 1] < 0) * (np.abs(P[:, 0]) < .128)); placa(m, (0, -.142, 1.085), (0, -1, .05), .038, .055, curva=(.10, .2), tipo='gota', osso='quadril', borda=.005, alto=.003, deco=filigrana('centro', .0016))
        for i, (R0, phi, a_, h_) in enumerate(((.078, 58, .068, .040), (.080, 22, .066, .036))): p = math.radians(phi); placa(m, np.array((.180, .012, 1.505)) + R0 * np.array((C(p), 0, S(p))), (C(p), 0, S(p)), a_, h_, curva=(a_ * 1.12, .10), cima=(-S(p), 0, C(p)), osso='braco.L', espelho=True, borda=.0045, alto=.003, deco=filigrana('trama', .0018))
        mo = maos('pele', '#8a6a55', -.003); bt = G('couro', COURO2, k=.01, res=.0075, dec=.2, lama=.15); bt.esp('elip', (.132, .040, .050), (.034, .044, .042), osso='pe.L'); bt.esp('cap', (.133, .0, .046), (.144, -.140, .030), .035, .026, osso='pe.L'); bt.esp('cap', (.128, .03, .28), (.130, .032, .07), .044, .040, osso='canela.L')
        c = G('couro', COURO, k=.002, res=.0052, dec=.2); [c.cap((.02 + .018 * i, -.146, 1.075), (.024 + .020 * i, -.158 - .006 * i, .90 - .05 * (i % 2)), .0042, osso='saia.F') for i in range(3)]; c.caixa((-.130, -.110, 1.02), (.030, .018, .034), .008, R=rot(0, 0, -40), osso='quadril'); return [b, t, g2, cz, es, m, lz, mo, bt, c]
    @classmethod
    def arma(K):
        m = G('madeira', '#3b2c20', k=.01, res=.0070, dec=.2, dir=(0, 0, 1)); q = [(.0, .0, -.75), (.012, .0, -.35), (-.008, .01, .1), (.010, -.006, .5), (0, 0, .80)]; [m.cap(a, b, .0155, .0155, osso='arma') for a, b in zip(q, q[1:])]
        o = G('ouro', '#8a6a3a', k=.002, res=.0055, dec=.2, sujo=.9); [o.toro((0, 0, z), .018, .006, osso='arma') for z in (.55, .60, .80)]
        for s in (1, -1):
            pt = [(s * (.13 * S(t * 2.7) + .012), 0, .80 + .30 * t + .02 * C(t * 5)) for t in np.linspace(0, 1, 11)]; [o.cap(a, b, .013 - .0085 * i / 10, .013 - .0085 * (i + 1) / 10, osso='arma') for i, (a, b) in enumerate(zip(pt, pt[1:]))]; o.cap((s * .10, 0, .92), (s * .20, 0, 1.0), .008, .002, osso='arma'); o.cap((s * .11, 0, 1.0), (s * .18, 0, 1.12), .007, .002, osso='arma')
        l = G('luz', '#7fe9ff', k=.0, res=.007, dec=.25); l._add(lambda P: np.max(np.abs((P - (0, 0, .945)) @ rot(0, 45, 0)) - .036, 1), ((-.06, -.06, .88), (.06, .06, 1.01)), None, 'arma', False); return [m, o, l]
FERAS = {'carrasco': Carrasco, 'ossudo': Ossudo, 'carniceiro': Carniceiro, 'vidente': Vidente}; ESCALA = {'carrasco': 1.5, 'carniceiro': 1.15}
if __name__ == '__main__':
    q, n = sys.argv[1:3]; t = int(sys.argv[3]) if len(sys.argv) > 3 else 2048; limpar(); fe, p = n.split('_', 1); t = t if p == 'corpo' else t // 2; d = esculpe('m_' + n, getattr(FERAS[fe], p)(), t, escala=ESCALA.get(fe, 1.)); salva_tex(d, q); [d.pop(k) for k in ('cor', 'rel', 'orm')]; pickle.dump(d, open(f'{q}/m_{n}.pk', 'wb')); print('ok', n, flush=True); os._exit(0)
