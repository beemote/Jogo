"""Criaturas que não são quadrúpedes: gente de pedra, de pau e de osso, serpentes, bichos de casca e aves."""
import sys; M_ = sys.modules.get('fauna') or sys.modules['__main__']
from feras import *
bicho, mancha, crista, juba, galhada, orelha, barriga = M_.bicho, M_.mancha, M_.crista, M_.juba, M_.galhada, M_.orelha, M_.barriga
# ================================================================ corpo de gente com outras medidas
def esqueleto_gente(fator={}, soma={}):
    """Ossos da pessoa com cada trecho esticado: fator[osso] multiplica a distância do osso até o pai (e o comprimento dele)."""
    from pessoa import Pessoa
    c, O, tec = Pessoa.base(); O = {b: o for b, o in O.items() if not b.startswith(('saia', 'capa'))}; N = {}; f = lambda b: fator.get(b, fator.get(b.split('.')[0], 1.))
    for b, (p, a, z) in O.items():
        a, z = np.array(a, float), np.array(z, float)
        if p is None: N[b] = (p, tuple(a), tuple(z)); continue
        pa = np.array(O[p][1], float); pn = np.array(N[p][1]); fp = f(p) if p not in ('raiz',) else 1.; na = pn + (a - pa) * (fp if hasattr(fp, '__len__') else np.full(3, fp)) + np.array(soma.get(b, (0, 0, 0))) * ((-1, 1, 1) if b.endswith('.R') else (1, 1, 1)); fb = f(b); N[b] = (p, tuple(na), tuple(na + (z - a) * (fb if hasattr(fb, '__len__') else np.full(3, fb))))
    z0 = min(N['ponta.L'][1][2], N['pe.L'][1][2] - .06) - min(O['ponta.L'][1][2], O['pe.L'][1][2] - .06); return {b: (p, (a[0], a[1], a[2] - z0) if p else a, (z[0], z[1], z[2] - z0) if p else z) for b, (p, a, z) in N.items()}
def clipes_gente(O, lento=1., postura={}):
    """Os movimentos de ator das pessoas em outro esqueleto (mesmos ângulos, passo do tamanho da perna)."""
    import pickle; arq = f"{os.environ.get('TMPDIR', '/tmp')}/clipes_gente.pk"
    if not os.path.exists(arq):
        import passos; A, cl = passos.clipes(); pickle.dump((A.perna, {n: ({b: R.astype(np.float32) for b, R in c.D.items()}, c.raiz, getattr(c, 'laco', False)) for n, c in cl.items()}), open(arq + str(os.getpid()), 'wb')); os.replace(arq + str(os.getpid()), arq)
    pr, cl = pickle.load(open(arq, 'rb')); A = Ator(O, postura, (), None); r = {}
    for n, (D, raiz, laco) in cl.items():
        if n in ('montado', 'cortar', 'minerar', 'colher', 'disparar'): continue
        c = Clipe({b: orto(D[b].astype(float)) for b in O if b in D}, raiz * A.perna / pr)
        if lento != 1 and n in ('parado', 'andar', 'correr', 'morrer', 'invocar', 'golpe1', 'golpe2'):
            m = int(round((c.n - 1) * lento)) + 1; x = np.linspace(0, c.n - 1, m); i = np.minimum(x.astype(int), c.n - 2); w = (x - i)[:, None, None]; c = Clipe({b: orto(R[i] * (1 - w) + R[i + 1] * w) for b, R in c.D.items()}, c.raiz[i] * (1 - w[:, :, 0]) + c.raiz[i + 1] * w[:, :, 0])
        c.laco = laco; A._resto(c); postura and A._postura(c); r[n] = c
    return A, r
from captura import orto
from captura import _rot
def cabeca_de(s, incl=0., e=1.): a = math.radians(incl); f = V3(0, -C(a), -S(a)); u = V3(0, -S(a), C(a)); s.H = np.array(s.O['cabeca'][1]); s.B = np.column_stack(((1, 0, 0), f, u)) * e; s.e = e; s.q = lambda x, y, z: s.H + s.B @ V3(x, y, z); return s.q
def rocha(g, r_, c, r, osso, R=None, q=.35, n=9, cor=None):   # pedra partida
    c = V3(*c); r = np.array(r if hasattr(r, '__len__') else (r, r, r), float); R = rot(*r_.uniform(-25, 25, 3)) if R is None else R; N_ = r_.normal(0, 1, (n, 3)); N_ /= np.linalg.norm(N_, axis=1)[:, None]; D_ = r_.uniform(1 - q, .95, n); sm = int(r_.integers(999)); mr = r.min()
    def d(P): x = ((P - c) @ R) / r; return np.maximum(np.linalg.norm(x, axis=1) - 1, (x @ N_.T - D_).max(1)) * mr * .9 + mr * .09 * ruido(P * (1.6 / mr) + sm, 5) + mr * .03 * ruido(P * (6 / mr) + sm, 6)
    g._add(d, (c - r.max() * 1.1, c + r.max() * 1.1), cor, osso, False); return g
def eixo_de(a, b): return np.array(Vector(V3(*b) - V3(*a)).to_track_quat('Z', 'Y').to_matrix())
@bicho('golem', 'golem_gelo', 'golem_brasa')
def golem(n):
    ge, br = n == 'golem_gelo', n == 'golem_brasa'; s = Fera(n); s.O = O = esqueleto_gente({'braco': 1.12, 'antebraco': 1.18, 'mao': 1.5, 'coxa': .82, 'canela': .80, 'pe': 1.3, 'ponta': 1.3, 'clavicula': 1.75, 'peito': 1.05}, {'clavicula.L': (.02, 0, .06), 'coxa.L': (.05, 0, 0), 'cabeca': (0, -.10, -.10), 'pescoco': (0, -.04, -.03)}); r = np.random.default_rng(5); h = lambda b: np.array(O[b][1]); t = lambda b: np.array(O[b][2])
    cor = '#7f94a4' if ge else '#2b2523' if br else '#6f6a60'; lu = '#6fe0ff' if ge else '#ff6a18'; g = s.g('corpo', 'pedra', cor, .004, .0135, 3000, sujo=.7, gasto=.9); g.musgo = .75 if n == 'golem' else 0; ge and setattr(g, 'topo', ('#dfe8ee', .35)); lz = s.g('luz', 'luz', lu, .02, .011, 520)
    pe, pq = h('peito'), h('quadril'); w = lambda P: {'peito': sst(pe[2] - .05, pe[2] + .06, P[:, 2]), 'coluna': 1 - sst(pe[2] - .05, pe[2] + .06, P[:, 2])}
    lz.elip(pe + (0, .02, .10), (.27, .20, .26), osso='peito'); lz.elip((pe + pq) / 2 + (0, .02, 0), (.19, .15, .20), osso='coluna'); lz.elip(pq + (0, .02, -.02), (.19, .15, .13), osso='quadril')
    for x, z, y, rr in ((.17, .22, -.10, (.20, .16, .19)), (-.17, .21, -.10, (.20, .16, .20)), (0, .02, -.14, (.17, .13, .15)), (.23, .04, -.03, (.13, .16, .17)), (-.23, .03, -.03, (.13, .16, .17)), (.13, .24, .16, (.22, .18, .22)), (-.14, .22, .16, (.21, .18, .23)), (0, .38, .06, (.26, .20, .12)), (0, .0, .17, (.24, .14, .19))): rocha(g, r, pe + (x, y, z), rr, 'peito')
    for x, y, z, rr in ((.09, -.10, 0, .115), (-.10, -.10, .01, .12), (.15, .06, 0, .125), (-.15, .06, .02, .12), (0, .12, 0, .13)): rocha(g, r, (pe + pq) / 2 + (x, y, z), (rr * 1.1, rr, rr * 1.15), 'coluna')
    for x, y, z, rr in ((.12, -.08, -.01, .13), (-.12, -.08, 0, .13), (.13, .09, .0, .14), (-.13, .09, 0, .14), (0, -.13, -.09, .10)): rocha(g, r, pq + (x, y, z), (rr * 1.15, rr, rr), 'quadril')
    for sd, l in LADOS:
        a, b = h('braco' + l), t('braco' + l); c, d = h('antebraco' + l), t('antebraco' + l); [lz.elip(p, (q,) * 3, osso=o) for p, q, o in ((a, .115, 'braco' + l), (c, .085, 'antebraco' + l), (d, .095, 'mao' + l))]
        rocha(g, r, a + (sd * .06, .01, .08), (.21, .21, .19), 'clavicula' + l); rocha(g, r, a + (sd * .16, .02, -.02), (.12, .17, .15), 'braco' + l); rocha(g, r, a * .45 + b * .55, (.115, .125, .155), 'braco' + l, eixo_de(a, b))
        Rf = eixo_de(c, d); rocha(g, r, c * .70 + d * .30, (.125, .135, .13), 'antebraco' + l, Rf); rocha(g, r, c * .28 + d * .72, (.165, .165, .175), 'antebraco' + l, Rf); rocha(g, r, c * .5 + d * .5 + (sd * .09, .05, .02), (.08, .10, .15), 'antebraco' + l, Rf)
        m = t('mao' + l); dm = (m - d) / np.linalg.norm(m - d); rocha(g, r, d + dm * .07, (.135, .145, .10), 'mao' + l); sx = np.cross(dm, (sd, 0, 0)); sx /= np.linalg.norm(sx)
        for i in range(4): rocha(g, r, d + dm * .185 + sx * (-.105 + .07 * i) + (sd * -.02, 0, 0), (.040, .042, .075), 'mao' + l, eixo_de(d, m), q=.2)
        rocha(g, r, d + dm * .11 + (-sd * .10, -.06, 0), (.045, .05, .08), 'mao' + l, q=.2)
        a, b = h('coxa' + l), t('coxa' + l); c, d = h('canela' + l), t('canela' + l); lz.elip(c, (.09,) * 3, osso='canela' + l); lz.elip(d, (.075,) * 3, osso='canela' + l); rocha(g, r, a * .55 + b * .45, (.145, .155, .20), 'coxa' + l); rocha(g, r, c + (0, -.06, .0), (.10, .09, .10), 'canela' + l); rocha(g, r, c * .45 + d * .55, (.145, .15, .19), 'canela' + l); f = h('pe' + l); rocha(g, r, (f[0], f[1] - .06, .065), (.15, .21, .085), 'pe' + l, np.eye(3)); [rocha(g, r, (f[0] + x, f[1] - .25, .045), (.052, .07, .05), 'ponta' + l, np.eye(3), .2) for x in (-.09, 0, .09)]
    q = cabeca_de(s, 6, 1.25); lz.elip(q(0, .03, .06), (.10, .10, .10), osso='cabeca'); rocha(g, r, q(0, .0, .13), (.15, .15, .10), 'cabeca'); rocha(g, r, q(0, .03, -.02), (.11, .14, .075), 'cabeca'); [rocha(g, r, q(x * .10, .01, .055), (.055, .12, .085), 'cabeca') for x in (1, -1)]; rocha(g, r, q(0, .14, .115), (.13, .05, .035), 'cabeca', np.eye(3)); rocha(g, r, q(0, .14, .035), (.032, .045, .06), 'cabeca', np.eye(3)); [lz.elip(q(x * .052, .125, .062), (.034, .030, .020), osso='cabeca') for x in (1, -1)]
    if ge or br:
        k = s.g('espinho', 'cristal' if ge else 'pedra', '#a8dcf2' if ge else '#1c1817', 0, .012, 620, gasto=1.)
        for x, y, z, L, d in ((.26, .18, .42, .42, (.35, .45, 1)), (-.22, .20, .44, .50, (-.3, .5, 1)), (.02, .24, .40, .58, (0, .6, 1)), (.14, .28, .24, .34, (.3, 1, .7)), (-.16, .28, .22, .36, (-.3, 1, .7)), (.47, .05, .30, .34, (.8, .1, 1)), (-.47, .05, .30, .38, (-.8, .1, 1))):
            a = pe + (x, y, z - .05); d = V3(*d); d /= np.linalg.norm(d); B = eixo_de((0, 0, 0), d); U = np.array([(C(i * T2 / 6 + x), S(i * T2 / 6 + x)) for i in range(6)]); w_ = .075 * (L / .45); k._add(lambda P, a=a, B=B, U=U, L=L, w_=w_: (lambda p: np.maximum((p[:, :2] @ U.T).max(1) - w_ * np.clip((1 - p[:, 2] / L) * 1.5, 0, 1), np.maximum(-p[:, 2] - .08, p[:, 2] - L)) * .8)((P - a) @ B), (np.minimum(a, a + d * L) - .12, np.maximum(a, a + d * L) + .12), None, 'peito', False)
    else:
        m = s.g('musgo', 'planta', '#4c6a2c', .02, .012, 260, dir=(0, 0, 1)); [s.folha(m, pe + (x, y, z), pe + (x * 1.15, y + .02, z - L), .035, (0, y, .1), 'peito', .006, concha=.1) for x, y, z, L in ((.32, .1, .30, .26), (-.30, .12, .32, .30), (.12, .30, .36, .28), (-.08, .32, .38, .34), (.20, .27, .30, .2))]
    A, cl = clipes_gente(O, 1.18, {'cabeca': -6}); return s, (A, cl), {}
def galho(g, r, a, d, L, r0, osso, n=5, torto=.35, nv=1, folhas=None, cor=None):
    p = V3(*a); d = V3(*d); d /= np.linalg.norm(d)
    for i in range(n):
        d = d + r.normal(0, torto, 3) * .6; d /= np.linalg.norm(d); q = p + d * L / n; w = lambda k: r0 * (1 - .82 * k / n); g.cap(p, q, w(i), w(i + 1), osso=osso, cor=cor)
        if nv and i in (1, 3): galho(g, r, q, d + r.normal(0, .8, 3), L * .5, w(i + 1) * .75, osso, 3, torto, nv - 1, folhas, cor)
        p = q
    if folhas: s, ch = folhas; [s.folha(s.gs[ch], p, p + (d + r.normal(0, .7, 3)) * .10, .032, r.normal(0, 1, 3) + (0, 0, 1), osso, .004) for _ in range(3)]; s.gs[ch].alvo += 40
@bicho('ente', 'rainha_raiz')
def ente(n):
    ra = n == 'rainha_raiz'; s = Fera(n); s.O = O = esqueleto_gente({'braco': 1.20, 'antebraco': 1.30, 'mao': 1.35, 'coxa': 1.0, 'canela': 1.05, 'clavicula': 1.25 if not ra else 1.05, 'peito': 1.1, 'pescoco': 1.2}); r = np.random.default_rng(8 if ra else 4); h = lambda b: np.array(O[b][1]); t = lambda b: np.array(O[b][2]); lu = '#ff5ab8' if ra else '#b8ff4a'
    g = s.g('corpo', 'casca', '#33271c' if ra else '#4d3a28', .022, .0125, 3000, dir=(0, 0, 1), sujo=.5, gasto=.8); g.musgo = .55 if not ra else .2; lz = s.g('luz', 'luz', lu, .006, .009, 260); fo = s.g('folhas', 'planta', '#58722c' if not ra else '#7a1f3a', .0, .0085, 200, dir=(0, 0, 1)); pe, pq = h('peito'), h('quadril')
    [lz.elip(p, q, osso=o) for p, q, o in ((pe + (0, -.03, .10), (.10, .08, .13), 'peito'),)]
    for i in range(15):   # tronco de cordas de raiz, com vão no peito
        a = i * T2 / 15; k = .85 + .3 * r.random(); tw = .5; P = [(pq[0] + S(a) * .17 * k, pq[1] + C(a) * .13 * k, pq[2] - .10), (S(a + tw * .5) * .125 * k, pq[1] * .5 + pe[1] * .5 + C(a + tw * .5) * .10 * k, (pq[2] + pe[2]) / 2), (S(a + tw) * .20 * k, pe[1] + C(a + tw) * .145 * k, pe[2] + .12), (S(a + tw * 1.3) * .15 * k, pe[1] + C(a + tw * 1.3) * .11 * k, pe[2] + .33)]
        s.fio(g, P, .046, .040, ['quadril', 'coluna', 'peito'])
    for sd, l in LADOS:
        for b, r0, r1, m in (('braco', .070, .056, 4), ('antebraco', .058, .072, 5), ('coxa', .092, .068, 5), ('canela', .070, .085, 5)):
            a, c = h(b + l), t(b + l); e = eixo_de(a, c)
            for i in range(m): f = i * T2 / m; P = [a + (c - a) * u + e @ V3(C(f + 2.2 * u), S(f + 2.2 * u), 0) * (r0 + (r1 - r0) * u) * .62 for u in np.linspace(-.04, 1.04, 5)]; s.fio(g, P, r0 * .62, r1 * .60, b + l)
        a = h('braco' + l); s.fio(g, [pe + (sd * .10, .02, .30), a + (0, 0, .03), a + (sd * .06, 0, -.08)], .075, .06, ['clavicula' + l, 'braco' + l]); [galho(g, r, a + (sd * .03, .03, .06), (sd * .6, .35, 1), .34 + .1 * r.random(), .030, 'clavicula' + l, 4, .3, 1, (s, 'folhas')) for _ in range(2)]
        m0, m1 = h('mao' + l), t('mao' + l); dm = (m1 - m0) / np.linalg.norm(m1 - m0); sx = V3(0, -1, .1); g.elip(m0 + dm * .04, (.05, .065, .06), osso='mao' + l)
        for i in range(5): v = dm + sx * (.55 - .28 * i) + (-sd * .10, 0, 0); s.fio(g, [m0 + dm * .05 + sx * (.05 - .025 * i), m0 + v * .16, m0 + v * .25 + (-sd * .05, 0, -.03), m0 + v * .31 + (-sd * .09, 0, -.07)], .024, .004, 'mao' + l)
        f = h('pe' + l); [s.fio(g, [f + (0, 0, .06), (f[0] + S(a) * .09, f[1] - C(a) * .10, .05), (f[0] + S(a) * .20, f[1] - C(a) * .22, .015)], .050, .012, 'pe' + l) for a in (-1.1, -.4, .3, 1.0, 2.4, 3.8)]
    q = cabeca_de(s, 4, 1.15); s.fio(g, [pe + (0, 0, .30), h('pescoco') + (0, -.01, .02), q(0, 0, .02)], .075, .06, ['peito', 'pescoco'])
    g.elip(q(0, .03, .08), (.088, .105, .135), osso='cabeca'); g.cap(q(0, .10, .02), q(0, .10, -.07), .050, .022, osso='mandibula'); g.cap(q(0, .13, .09), q(0, .155, .03), .018, .024, osso='cabeca'); [g.cap(q(x * .015, .135, .115), q(x * .085, .09, .150), .020, .018, osso='cabeca') for x in (1, -1)]
    for x in (1, -1): g.elip(q(x * .040, .125, .085), (.026, .034, .017), osso='cabeca', corta=True); lz.elip(q(x * .040, .095, .085), (.022, .020, .016), osso='cabeca')
    g.elip(q(0, .14, -.012), (.042, .035, .011), osso='cabeca', corta=True); lz.elip(q(0, .085, -.012), (.035, .02, .012), osso='cabeca')
    if ra:   # coroa de galhos, saia de raízes, flores acesas
        for i in range(11): a = -1.9 + 3.8 * i / 10; galho(g, r, q(S(a) * .07, -.02 - .03 * C(a), .17), (S(a) * .75, .25, 1.0), .26 + .22 * C(a * .8), .022, 'cabeca', 4, .16, 1 if i % 2 else 0, None)
        for i in range(18): a = i * T2 / 18; k = r.uniform(.8, 1.15); s.fio(g, [pq + (S(a) * .15, C(a) * .12, .02), pq + (S(a) * .23, C(a) * .20, -.22), (pq[0] + S(a) * .30 * k, pq[1] + C(a) * .27 * k, .45), (pq[0] + S(a) * .40 * k, pq[1] + C(a) * .38 * k, .06 + .1 * r.random())], .034, .010, ['quadril', 'quadril', 'quadril'])
        for _ in range(9): p = q(*r.uniform((-.13, -.12, .18), (.13, .02, .34))); [s.folha(fo, p, p + V3(C(j * T2 / 5), S(j * T2 / 5), .5) * .055, .022, (0, 0, 1), 'cabeca', .004, cor='#c23a6a') for j in range(5)]; lz.elip(p + (0, 0, .015), (.013,) * 3, osso='cabeca'); fo.alvo += 40
        crista_ = [galho(g, r, pe + (x, .12, .22), (x * 3, 1., .8), .42, .030, 'peito', 5, .22, 1, (s, 'folhas')) for x in (-.16, -.06, .06, .16)]
    else:
        [galho(g, r, q(x, -.02, .17), (x * 6, .25 + .2 * r.random(), 1.), .42 + .12 * r.random(), .034, 'cabeca', 5, .28, 1, (s, 'folhas')) for x in (-.06, .02, .07)]; mu = s.g('musgo', 'planta', '#4c6a2c', .02, .012, 380, dir=(0, 0, 1)); [s.folha(mu, V3(*p), V3(*p) + (r.normal(0, .02), r.normal(0, .02), -L), .030, (p[0], p[1] - pe[1], .1), o, .006, concha=.1) for p, L, o in [((sd * .30, pe[1] + y, pe[2] + .28), .26 + .08 * r.random(), 'clavicula' + l) for sd, l in LADOS for y in (-.06, .02, .08)] + [((x, pe[1] - .13, pe[2] + .05), .24, 'peito') for x in (-.12, .10)] + [((x, h('cabeca')[1] - .12, h('cabeca')[2] - .04), .20, 'mandibula') for x in (-.05, 0, .05)]]
        cg = s.g('cogu', 'pele', '#b8743a', .004, .010, 200, sujo=.3); [cg.elip(p, (.06, .05, .018), osso=o) for p, o in ((t('coxa.L') + (.08, -.02, .16), 'coxa.L'), (h('antebraco.R') + (-.07, .0, -.10), 'antebraco.R'), (pe + (.18, .06, -.04), 'peito'))]
    A, cl = clipes_gente(O, 1.12, {'cabeca': 4}); return s, (A, cl), {}
@bicho('esqueleto')
def esqueleto_(n):
    s = Fera(n); s.O = O = esqueleto_gente({}); r = np.random.default_rng(6); h = lambda b: np.array(O[b][1]); t = lambda b: np.array(O[b][2]); g = s.g('corpo', 'osso', '#a39a7c', .004, .0072, 3000, dir=(0, 0, 1), sujo=.9, gasto=.8); pe, pq, pc = h('peito'), h('quadril'), h('pescoco'); g.pinta = mancha('#a39a7c', (lambda P: .75 * sst(.0, .5, ruido(P * 6, 5)), '#4f5a48'))
    sp = [pq + (0, .03, .0), h('coluna') + (0, .035, 0), pe + (0, .045, 0), pe + (0, .05, .16), pc + (0, .02, 0), h('cabeca') + (0, .01, .0)]; os_ = ['quadril', 'coluna', 'peito', 'peito', 'pescoco']
    for a, b, o in zip(sp, sp[1:], os_):
        m = max(2, int(np.linalg.norm(b - a) / .036))
        for i in range(m): c = a + (b - a) * (i + .5) / m; g.elip(c, (.026, .024, .014), osso=o); g.cap(c + (0, .015, 0), c + (0, .050, -.012), .010, .005, osso=o)
    es = pe + (0, -.115, .10)   # esterno e costelas
    g.cap(es + (0, .01, .12), es + (0, 0, -.06), .017, .014, osso='peito', amassa=(1.4, .7, 1))
    for i in range(8):
        z0 = pe[2] + .215 - .036 * i; w = .108 + .026 * S((i + 1) / 8 * 2.4); an = .035 + .010 * i
        for sd in (1, -1):
            if (i, sd) in ((4, 1), (6, -1)): fim = 1.75
            else: fim = math.pi * (.93 if i < 6 else .62)
            P = [(sd * S(a) * w, pe[1] + .045 - .0 + (1 - C(a)) * -.078, z0 - an * (a / math.pi) * 1.6) for a in np.linspace(.12, fim, 8)]; s.fio(g, P, .0095, .0080, 'peito')
    [g.cap(pq + (sd * .03, .05, .02), pq + (sd * .115, .01, .075), .022, .020, osso='quadril', amassa=(1, .7, 1.5)) for sd in (1, -1)]; [g.cap(pq + (sd * .115, .01, .075), pq + (sd * .10, -.02, -.03), .020, .022, osso='quadril') for sd in (1, -1)]; [g.cap(pq + (sd * .10, -.02, -.03), pq + (0, -.055, -.055), .018, .013, osso='quadril') for sd in (1, -1)]; g.cap(pq + (0, .05, .03), pq + (0, .055, -.07), .030, .010, osso='quadril')
    def longo(a, b, r0, o, dup=False):
        d = (b - a) / np.linalg.norm(b - a); lado = np.cross(d, (0, 1, 0)); lado /= np.linalg.norm(lado)
        for k in ((-1, 1) if dup else (0,)): g.cap(a + lado * k * .013, b + lado * k * .011, r0 * (.75 if dup else 1), osso=o)
        for p, e in ((a, 1), (b, -1)): [g.elip(p + d * e * .010 + lado * k * r0 * .8, (r0 * 1.15,) * 3, osso=o) for k in (-1, 1)]
    for sd, l in LADOS:
        s.fio(g, [es + (sd * .02, .015, .125), pe + (sd * .10, -.09, .245), h('braco' + l) + (0, 0, .03)], .012, .013, 'clavicula' + l); g.elip(pe + (sd * .115, .085, .13), (.050, .012, .075), osso='clavicula' + l, R=rot(0, sd * 14)); longo(h('braco' + l), t('braco' + l), .0165, 'braco' + l); longo(h('antebraco' + l), t('antebraco' + l), .0140, 'antebraco' + l, True); longo(h('coxa' + l), t('coxa' + l), .0215, 'coxa' + l); longo(h('canela' + l), t('canela' + l), .0185, 'canela' + l, True); g.elip(h('canela' + l) + (0, -.035, .005), (.022, .014, .026), osso='canela' + l)
        m0, m1 = h('mao' + l), t('mao' + l); a_ = h('arma' + l); eg = t('arma' + l) - a_; eg /= np.linalg.norm(eg); dm = (m1 - m0) / np.linalg.norm(m1 - m0); pl = np.cross(dm, eg); pl *= np.sign(pl @ (a_ - (m0 + m1) / 2)); g.elip(m0 + dm * .03, (.026, .030, .024), osso='mao' + l)
        for i in range(4): k = eg * (.034 - .023 * i); A_ = m0 + dm * .04 + k; B_ = m1 + k * 1.05; g.cap(A_, B_, .0072, osso='mao' + l); s.fio(g, [B_, B_ + dm * .026 + pl * .022, a_ + k * 1.05 + pl * .024 + dm * .018, a_ + k * 1.05 + pl * .030 - dm * .012], .0078, .0052, 'mao' + l)
        s.fio(g, [m0 + dm * .03 + eg * .03, a_ + eg * .045 - dm * .02, a_ + pl * .02 + eg * .03 - dm * .005], .0085, .006, 'mao' + l); f = h('pe' + l); pt = t('ponta' + l); g.cap(f + (0, .035, -.045), f + (0, -.02, -.01), .022, .018, osso='pe' + l)
        for i in range(5): x = (i - 2) * .017; c1 = h('ponta' + l) + (x, 0, 0); g.cap(f + (x * .5, -.03, -.02), (c1[0], c1[1], .018), .010, .009, osso='pe' + l); g.cap((c1[0], c1[1], .018), (pt[0] + x * 1.25, pt[1], .012), .009, .006, osso='ponta' + l)
    q = cabeca_de(s, 2, 1.); H = s.H; ce = H + (0, -.012, .115); k_ = s.g('cranio', 'osso', '#b0a686', .012, .0062, 900, dir=(0, 0, 1), sujo=.8); k_.pinta = mancha('#b0a686', (lambda P: .7 * sst(.1, .55, ruido(P * 9, 5)), '#5a5f49')); k_.elip(ce + (0, .015, .025), (.076, .095, .083), osso='cabeca'); k_.elip(ce + (0, -.060, -.030), (.050, .045, .050), osso='cabeca'); k_.cap(ce + (-.025, -.072, -.072), ce + (.025, -.072, -.072), .024, osso='cabeca'); [k_.cap(ce + (sd * .058, -.045, -.022), ce + (sd * .068, .0, -.022), .011, osso='cabeca') for sd in (1, -1)]; lz = s.g('luz', 'luz', '#4affd0', 0, .0045, 70)
    for sd in (1, -1): k_.elip(ce + (sd * .031, -.098, .006), (.021, .040, .018), osso='cabeca', corta=True); lz.elip(ce + (sd * .031, -.072, .005), (.0115,) * 3, osso='cabeca')
    k_.elip(ce + (0, -.110, -.030), (.011, .025, .017), osso='cabeca', corta=True); k_.cap(ce + (-.030, -.070, -.112), ce + (.030, -.070, -.112), .017, osso='mandibula'); [k_.cap(ce + (sd * .034, -.066, -.112), ce + (sd * .060, .0, -.055), .014, .011, osso='mandibula') for sd in (1, -1)]; d_ = s.g('dente', 'osso', '#c9bf9c', 0, .0042, 220); [d_.cap(ce + (x, -.094 + abs(x) * .35, -.082), ce + (x, -.095 + abs(x) * .35, -.096), .0050, .0035, osso='cabeca') for x in np.linspace(-.028, .028, 7)]; [d_.cap(ce + (x, -.088 + abs(x) * .35, -.104), ce + (x, -.090 + abs(x) * .35, -.092), .0045, .0035, osso='mandibula') for x in np.linspace(-.024, .024, 6)]
    # o que sobrou do soldado: ferro podre, trapo e alga
    f = s.g('ferro', 'ferro', '#5a5049', 0, .0085, 620, gasto=1., sujo=.8); a = h('braco.L'); [placa(f, a + (.030 + .018 * i, -.005, .045 - .042 * i), (.65 + .2 * i, -.05, .8 - .28 * i), .088, .046, curva=(.095, .12), cima=(-.7, 0, .8), osso='clavicula.L' if i < 2 else 'braco.L', borda=.007, alto=.004, t=.006) for i in range(3)]
    casca(f, lambda P: d_elip(P, ce + (0, .012, .030), (.092, .112, .096)), lambda P: np.maximum(ce[2] + .028 + .012 * ruido(P * 30, 3) - .018 * sst(-.02, .06, P[:, 1] - ce[1]) - P[:, 2], -9.), (ce - .16, ce + .17), t=.005, borda=.009, alto=.005, osso='cabeca'); c1, c2 = h('canela.R'), t('canela.R'); membro(f, c1, c2, .048, .040, (0, -1, 0), 110, .10, .85, osso='canela.R', t=.005, borda=.007, alto=.004)
    p = s.g('pano', 'pano', '#3d3a34', 0, .0095, 900, dir=(0, 0, 1), sujo=1.); WQ = lambda P: {'quadril': np.full(len(P), .55), 'coxa.L': .45 * (P[:, 0] > 0) * 1., 'coxa.R': .45 * (P[:, 0] <= 0) * 1.}
    for u, w, L, sm in ((0, .11, .50, 3), (180, .14, .55, 9), (75, .08, .40, 5), (-80, .08, .44, 7)): a = math.radians(u); pano(p, pq + (S(a) * .135, -C(a) * .10, .06), (S(a), -C(a), .05), w, L, dobras=.016, nd=4, abre=1.2, raio=.16, osso=WQ, rasgo=.5, sem=sm, furos=.16, t=.0062, cor='#4a2f28' if u in (0, 180) else None)
    [p.toro(pq + (0, 0, .062 + .02 * i), .118, .014, R=rot(4 - 8 * i), osso='quadril', cor='#3a2a1e', achata=(1.05, .85)) for i in (0, 1)]; pano(p, pe + (0, .10, .24), (0, 1, .1), .15, .60, dobras=.028, nd=4, abre=1.2, raio=.26, osso='peito', rasgo=.5, sem=13, furos=.16, t=.0065); [p.toro(pe + (0, .01, .265 + .018 * i), .105 - .010 * i, .018, R=rot(-14 + 8 * i, 6), osso='peito', achata=(1.1, 1.)) for i in range(2)]
    al = s.g('alga', 'planta', '#3f6a4a', .0, .009, 260, dir=(0, 0, 1)); [s.folha(al, V3(*a), V3(*a) + (r.normal(0, .02), -.01, -L), .018, (a[0], -.3, 0), o, .004, concha=.05) for a, L, o in ((h('braco.R') + (-.01, -.03, .03), .30, 'braco.R'), (pe + (-.07, -.115, .18), .26, 'peito'), (h('antebraco.L') + (0, -.02, 0), .22, 'antebraco.L'), (ce + (.07, .02, .06), .28, 'cabeca'), (ce + (-.06, .05, .05), .30, 'cabeca'))]
    A, cl = clipes_gente(O, 1.05, {'coluna': 6, 'peito': 6, 'cabeca': 6}); return s, (A, cl), {}
# ================================================================ serpentes
@bicho('sucuri', 'boitata')
def cobra(n):
    bo = n == 'boitata'; s = Fera(n); NF, NT = 6, 7; z = .16; Lf, Lt = .30, .36; cor = '#1d1716' if bo else '#4d5230'; g = s.g('corpo', 'osso' if bo else 'pele', cor, .035, .0135, 2600, dir=(0, 1, 0), sujo=.4); g.tinge = 1.
    s.osso('quadril', 'raiz', (0, 0, z), (0, -.12, z)); pai = 'quadril'; fr, tr = [], []
    for i in range(NF): b = f'f{i}' if i < NF - 1 else 'pescoco'; s.osso(b, pai, (0, -Lf * i, z), (0, -Lf * (i + 1), z)); fr.append(b); pai = b
    pai = 'quadril'
    for i in range(NT): b = f't{i}'; s.osso(b, pai, (0, Lt * i, z), (0, Lt * (i + 1), z)); tr.append(b); pai = b
    raio = lambda y: np.interp(y, [-1.8, -1.55, -1.1, -.4, .4, 1.2, 1.9, 2.52], [.105, .105, .135, .165, .175, .135, .080, .012]); ys = np.linspace(-1.8, 2.52, 28)
    for a, b in zip(ys, ys[1:]): m = (a + b) / 2; o = fr[min(int(-m / Lf), NF - 1)] if m < 0 else tr[min(int(m / Lt), NT - 1)]; g.cap((0, a, z), (0, b, z), raio(a), raio(b), osso=o)
    s.H = V3(0, -Lf * NF, z + .01); q = s.cabeca(0, 1.55); s.O['cabeca'] = ('pescoco',) + s.O['cabeca'][1:]; g.elip(q(0, .06, .01), (.105, .13, .068), osso='cabeca'); g.cap(q(0, .12, .005), q(0, .24, -.006), .075, .048, osso='cabeca', amassa=(1, 1, .8)); [g.cap(q(x * .040, .19, .040), q(x * .075, .07, .055), .020, .026, osso='cabeca') for x in (1, -1)]; s.queixo(.0, -.03, .22, -.05); g.cap(q(0, .02, -.045), q(0, .235, -.050), .072, .042, osso='mandibula', amassa=(1, 1, .5)); s.g('boca', 'pele', '#7a1f22', .01, .008, 70).elip(q(0, .13, -.026), (.055, .11, .012), osso='mandibula')
    s.olho(.075, .150, .040, .016, '#ffcf3a' if bo else '#d8ff3a'); s.dentes([(.030, .255, -.028), (.055, .19, -.026)], (.085, .035), .0095, 'cabeca'); s.dentes([(.026, .235, -.036), (.045, .17, -.036)], (.035, .022), .008, 'mandibula', dz=(0, 0, 1)); li = s.g('lingua', 'pele', '#a8283a', .002, .005, 50); s.fio(li, [q(0, .22, -.03), q(0, .33, -.035), q(.018, .40, -.02)], .006, .002, 'mandibula'); s.fio(li, [q(0, .33, -.035), q(-.018, .40, -.02)], .004, .002, 'mandibula')
    def esc_(P): a = np.arctan2(P[:, 0], P[:, 2] - z); u = a / T2 * 26; v = P[:, 1] / .052; k = np.floor(v); x = np.abs((u + .5 * (k % 2)) % 1 - .5); y = v % 1; return (.011 * np.clip(1 - x * 1.5, 0, 1) * (1 - y) ** .8 - .004) * sst(2.5, 2.2, np.abs(a)) * (P[:, 1] > -1.92)
    g.desloca = esc_; ang = lambda P: np.abs(np.arctan2(P[:, 0], P[:, 2] - z))
    if not bo: g.pinta = mancha(cor, (lambda P: sst(1.9, 2.3, ang(P)), '#b3a56a'), (lambda P: sst(.062, .045, np.hypot((np.abs(P[:, 0]) - .06) * .9, ((P[:, 1] + .05 * np.sign(P[:, 0])) / .30 % 1 - .5) * .30 * .7)) * (ang(P) < 1.5), '#15160f'), (lambda P: .5 * sst(.15, .5, ruido(P * 7, 4)), '#6a6a34'))
    else:   # boitatá: escama negra, fogo por dentro, juba de labareda e olhos pelo corpo
        lz = s.g('luz'); fg = s.g('fogo', 'luz', '#ff6a18', .006, .011, 700); g.pinta = mancha(cor, (lambda P: sst(1.7, 2.1, ang(P)), '#5a2415'), (lambda P: .7 * sst(.1, .5, ruido(P * 5, 4)), '#3a2018')); r = s.r
        for i, y in enumerate(np.arange(-1.75, 2.2, .115)):
            m = y; o = fr[min(int(-m / Lf), NF - 1)] if m < 0 else tr[min(int(m / Lt), NT - 1)]; R = raio(y); L = (.10 + .20 * math.exp(-((y + 1.5) / .5) ** 2) + .06 * (i % 2)) * (R / .17 + .3); s.fio(fg, [(r.uniform(-.02, .02), y, z + R * .9), (r.uniform(-.05, .05), y + .05, z + R + L * .5), (r.uniform(-.04, .04), y + .16, z + R + L)], .030, .004, o)
            if i % 3 == 0 and y > -1.4 and y < 1.6: [lz.elip((sd * R * .80, y, z + R * .62), (.022, .034, .024), osso=o) for sd in (1, -1)]; lz.alvo += 20
        galhada(s, [(.055, .02, .06), (.10, -.06, .13), (.13, -.18, .17), (.12, -.30, .24)], .030, .005, [(2, (.8, -.3, .6), .10)], '#6a4a34')
    s.caudas = tr; A = Andador(s.O, {}, {}); sn = np.sin; ss = np.array([-(i + .5) * Lf for i in range(NF)]); st = np.array([(i + .5) * Lt for i in range(NT)])
    def faz(T, alt, onda, corpo=None, bocaa=None, laco=False, vel=1, rola=None):
        """alt(t) = quanto a frente sobe (0..1); onda = graus de serpenteio; corpo(t) -> (raiz xyz, guinada extra da frente, da cauda, bote 0..1)."""
        m = int(round(T * 30)) + 1; u = np.arange(m) / (m - 1); D = {}; P0 = np.zeros((m, 3)); up = alt(u) if callable(alt) else np.full(m, alt); ex = corpo(u) if corpo else {}; P0 = ex.get('raiz', P0); bote = ex.get('bote', np.zeros(m)); gf = ex.get('gf', np.zeros(m)); gt = ex.get('gt', np.zeros(m)); w = vel * T2 * u; ro = ex.get('rola', np.zeros(m)); E = lambda x, y, zz: _rot('Z', zz) @ _rot('X', x) @ _rot('Y', y)
        D['raiz'] = np.broadcast_to(np.eye(3), (m, 3, 3)).copy(); y_ = lambda q: onda * sn(q * 2.9 + w); D['quadril'] = E(np.zeros(m), ro, y_(0)); s_ = np.array([0, .25, .75, 1.0, .85, .35])
        for i, b in enumerate(fr): amp = 1 - .5 * up * s_[i]; D[b] = E(-(72 * s_[i]) * up * (1 - .72 * bote) + 14 * bote * (i > 3), ro, y_(ss[i]) * amp + gf * (i + 1) / NF)
        for i, b in enumerate(tr): D[b] = E(np.zeros(m), ro, y_(st[i]) * (1 + .12 * i) + gt * (i + 1) / NT)
        hb = ex.get('cab', np.zeros(m)); D['cabeca'] = E(8 * up + hb + 10 * bote, ro, .35 * y_(ss[-1]) + gf); bo_ = np.full(m, 3.) if bocaa is None else bocaa(u); D['mandibula'] = D['cabeca'] @ _rot('X', bo_); c = Clipe(D, np.asarray(P0, float).copy()); c.laco = laco; return c
    I = lambda *k: (lambda u: np.interp(u, [a for a, _ in k], [b for _, b in k])); sv = lambda *k: (lambda u: (lambda f: f(u))(__import__('scipy.interpolate', fromlist=['x']).PchipInterpolator([a for a, _ in k], [b for _, b in k])))
    cl = dict(parado=faz(2.43, lambda u: .80 + .05 * sn(u * T2), 26, lambda u: dict(gf=9 * sn(u * T2), cab=3 * sn(2 * u * T2)), laco=True, vel=0), andar=faz(1.03, .55, 34, laco=True), correr=faz(.63, .30, 40, laco=True))
    def par(f): return lambda u: (lambda g_: {**f(u), 'gf': f(u).get('gf', 0) * np.ones(len(u))})(0)
    cl['golpe1'] = faz(.70, sv((0, .80), (.30, 1.), (.50, .55), (.70, .6), (1, .80)), 26, lambda u: dict(raiz=col(0, sv((0, 0), (.30, .16), (.50, -.62), (.66, -.55), (1, 0))(u), 0), bote=sv((0, 0), (.32, 0), (.48, 1), (.68, .8), (1, 0))(u)), sv((0, 3), (.30, 30), (.46, 55), (.54, 2), (1, 3)), vel=0)
    cl['golpe2'] = faz(.97, sv((0, .80), (.3, .5), (.6, .4), (1, .80)), 26, lambda u: dict(gt=sv((0, 0), (.30, -70), (.55, 165), (.70, 150), (1, 0))(u), gf=sv((0, 0), (.30, 35), (.55, -40), (1, 0))(u)), sv((0, 3), (.5, 30), (1, 3)), vel=0)
    cl['invocar'] = faz(1.23, sv((0, .80), (.35, 1.12), (.8, 1.08), (1, .80)), 26, lambda u: dict(gf=6 * sn(u * 40) * sst(.25, .4, u) * sst(.95, .8, u), cab=sv((0, 0), (.35, -26), (.8, -22), (1, 0))(u)), sv((0, 3), (.35, 52), (.8, 46), (1, 3)), vel=0)
    cl['dano'] = faz(.40, sv((0, .80), (.25, .95), (1, .80)), 26, lambda u: dict(gf=sv((0, 0), (.25, 32), (.6, -10), (1, 0))(u), cab=sv((0, 0), (.25, -22), (1, 0))(u)), sv((0, 3), (.25, 34), (1, 3)), vel=0)
    cl['morrer'] = faz(1.10, sv((0, .80), (.22, 1.0), (.62, .03), (1, .0)), 26, lambda u: dict(raiz=col(0, 0, 0 * u), gf=sv((0, 0), (.25, 40), (.65, -30), (1, -34))(u), rola=sv((0, 0), (.3, 10), (.75, 150), (1, 160))(u), gt=sv((0, 0), (.6, 50), (1, 40))(u)), sv((0, 3), (.25, 40), (1, 24)), vel=0); return s, (A, cl), {}
# ================================================================ aranha, escorpião, vespa
def artropode(s, z, pernas, r0, cor, mat, alvo=1400, res=.0115):
    """pernas = [(y no corpo, ângulo aberto em graus, alcance, altura do joelho)]"""
    g = s.g('pata', mat, cor, .006, res, alvo, dir=(0, 0, 1), sujo=.4); fases = {}
    for i, (y, a, L, zj) in enumerate(pernas):
        for sd, l in LADOS:
            an = math.radians(a); u = V3(sd * C(an), -S(an), 0); p0 = V3(sd * .11, y, z); p1 = p0 + u * L * .40 + (0, 0, zj - z); p2 = p0 + u * L; p2[2] = 0; a_, b_ = f'pa{i}{l}', f'pb{i}{l}'; s.osso(a_, 'quadril', p0, p1); s.osso(b_, a_, p1, p2); s.M[f'p{i}{l}'] = (a_, b_, None); s.dedo[f'p{i}{l}'] = p2; fases[f'p{i}{l}'] = (.5 * ((i + (sd > 0)) % 2) + .08 * i) % 1
            m = (p0 + p1) / 2 + (0, 0, .03); s.fio(g, [p0, m, p1], r0 * .85, r0, a_); c1 = p1 + (p2 - p1) * .18 + (0, 0, .015); c2 = p1 + (p2 - p1) * .58 + u * .03; s.fio(g, [p1, c1, c2, p2 + (0, 0, .012)], r0 * 1.05, r0 * .22, b_)
    return g, fases
def clipes_inseto(s, fases, z, livre, tand=.80, tcor=.47, passo=.34, rit={}):
    A = Andador(s.O, s.M, s.dedo); Zr = lambda n: np.zeros((n, 3)); sn = np.sin; n = 62; t = np.arange(n) / (n - 1) * T2; cl = {}
    cl['parado'] = A.faz(n, {'raiz': col(.008 * sn(t), 0, .018 * sn(2 * t)), 'quadril': col(1.5 * sn(2 * t), 0, 1.5 * sn(t))}, {m: Zr(n) for m in s.M}, {}, True, livre('parado', t / T2)); co = lambda k: (lambda t: {'raiz': col(.012 * sn(t), 0, .014 * k * sn(2 * t)), 'quadril': col(1.5 * k * sn(2 * t), 1.5 * sn(t), 2 * sn(t))})
    cl['andar'] = A.passo(tand, passo, .12, fases, .55, co(1), 0, 0, lambda t: livre('andar', t / T2)); cl['correr'] = A.passo(tcor, passo * 1.6, .18, fases, .45, co(1.8), 0, 0, lambda t: livre('correr', t / T2)); D = dict(dict(golpe1=.70, golpe2=.97, invocar=1.10, dano=.40, morrer=.95), **rit); fr = [m for m in s.M if m[1] == '0']
    def acao(nome, raiz, quad, pis={}):
        T = D[nome]; n = int(round(T * 30)) + 1; u = np.arange(n) / (n - 1); cv = lambda ks: curva(n, *[(q * T, v) for q, v in ks]); fim = [] if nome == 'morrer' else [(1, (0, 0, 0))]; cl[nome] = A.faz(n, {'raiz': cv([(0, (0, 0, 0)), *raiz, *fim]), 'quadril': cv([(0, (0, 0, 0)), *quad, *fim])}, {m: cv([(0, (0, 0, 0)), *pis[m], *fim]) for m in pis}, {}, False, livre(nome, u))
    lad = lambda m: 1 if m.endswith('.L') else -1
    acao('golpe1', [(.32, (0, .12, .06)), (.50, (0, -.34, -.02)), (.70, (0, -.28, 0))], [(.32, (-14, 0, 0)), (.50, (10, 0, 0)), (.70, (6, 0, 0))], {m: [(.32, (-.1 * lad(m), .05, .55)), (.50, (-.2 * lad(m), -.50, .10)), (.70, (-.2 * lad(m), -.45, 0))] for m in fr})
    acao('golpe2', [(.36, (0, .10, .16)), (.58, (0, -.30, -.08)), (.75, (0, -.25, -.04))], [(.36, (-24, 0, 0)), (.58, (14, 0, 0)), (.75, (8, 0, 0))], {m: [(.36, (.05 * lad(m), .05, .85)), (.56, (-.15 * lad(m), -.55, .0)), (.75, (-.15 * lad(m), -.5, 0))] for m in fr})
    acao('invocar', [(.3, (0, .05, .14)), (.8, (0, .05, .14))], [(.3, (-20, 0, 0)), (.5, (-20, 4, 0)), (.65, (-20, -4, 0)), (.8, (-20, 0, 0))], {m: [(.3, (.10 * lad(m), -.10, .80)), (.8, (.10 * lad(m), -.10, .75))] for m in fr}); acao('dano', [(.25, (.03, .12, -.05))], [(.25, (-9, 8, 10))])
    acao('morrer', [(.25, (0, .05, .20)), (.65, (0, .05, -z * .55 + .16)), (1, (0, .05, -z * .55 + .14))], [(.25, (0, 40, 0)), (.62, (0, 172, 0)), (1, (0, 178, 0))], {m: [(.3, (0, 0, .3)), (.65, (-s.dedo[m][0] * 1.55, -s.dedo[m][1] * .6, z * 1.10)), (1, (-s.dedo[m][0] * 1.72, -s.dedo[m][1] * .7, z * .95))] for m in s.M}); return A, cl
@bicho('aranha')
def aranha(n):
    s = Fera(n); z = .52; cor = '#2a2026'; s.osso('quadril', 'raiz', (0, 0, z), (0, -.25, z)); s.osso('coluna', 'quadril', (0, .20, z + .02), (0, .85, z + .16)); g = s.g('corpo', 'cabelo', cor, .035, .0125, 1300, dir=(0, 1, -.2), sujo=.4); g.tufo = (.024, None); g.elip((0, -.10, z), (.24, .32, .15), osso='quadril'); g.elip((0, -.30, z + .02), (.17, .16, .13), osso='quadril'); g.cap((0, .15, z), (0, .30, z + .03), .07, .10, osso='coluna'); g.elip((0, .62, z + .14), (.36, .43, .31), osso='coluna')
    g.pinta = mancha(cor, (lambda P: sst(.05, .03, np.abs(np.abs(P[:, 0]) - .13 * (1 + .5 * np.sin(P[:, 1] * 16)))) * (P[:, 1] > .25) * (P[:, 2] > z + .2), '#a8321f'), (lambda P: .6 * sst(.1, .5, ruido(P * 5, 6)), '#4a3a3c')); p, fases = artropode(s, z, [(-.28, 58, 1.02, 1.00), (-.12, 20, 1.05, 1.02), (.02, -16, 1.02, .98), (.14, -50, 1.12, 1.00)], .052, '#33272c', 'cabelo'); p.tufo = (.016, None); an = lambda P: sst(.0, .03, np.abs(((np.linalg.norm(P, axis=1)) / .24) % 1 - .5) * .24 - .05); p.pinta = lambda P: np.array(hexa('#33272c')) + (1 - an(P))[:, None] * (np.array(hexa('#8a3a22')) - np.array(hexa('#33272c')))
    qu = s.g('garra', 'osso', '#1a1212', .004, .0085, 260, sujo=.1)
    for sd, l in LADOS: s.osso('quel' + l, 'quadril', (sd * .07, -.40, z - .02), (sd * .07, -.50, z - .20)); g.elip((sd * .075, -.44, z - .05), (.070, .085, .10), osso='quel' + l); s.fio(qu, [(sd * .075, -.50, z - .11), (sd * .07, -.55, z - .20), (sd * .045, -.52, z - .33)], .030, .003, 'quel' + l); s.fio(p, [(sd * .14, -.36, z - .02), (sd * .24, -.55, z + .06), (sd * .20, -.72, z - .18)], .036, .022, 'quadril')
    lz = s.g('luz', 'luz', '#c86aff', 0, .0065, 170); [lz.elip((sd * x, y, z + zz), (r,) * 3, osso='quadril') for sd in (1, -1) for x, y, zz, r in ((.042, -.445, .075, .024), (.10, -.415, .085, .018), (.055, -.40, .120, .016), (.135, -.36, .075, .014))]; crista(s, 9, .30, 1.0, .13, .016, '#5a4a44', alt=1.)
    def livre(k, u):
        n = len(u); w = np.sin(u * T2); b = 6 * np.abs(np.sin(u * T2 * 2)) if k in ('parado', 'andar', 'correr') else np.interp(u, [0, .3, .5, .7, 1], [0, 45, -10, 5, 0]); return {'coluna': col(2 * w if k in ('parado', 'andar', 'correr') else np.interp(u, [0, .3, .55, 1], [0, 16, -8, 0 if k != 'morrer' else -20]), 0, 0)} | {'quel' + l: col(-b, 0, 0) for l in ('.L', '.R')}
    return s, clipes_inseto(s, fases, z, livre), {}
@bicho('escorpiao')
def escorpiao(n):
    s = Fera(n); z = .42; cor = '#2c221c'; s.osso('quadril', 'raiz', (0, 0, z), (0, -.3, z)); g = s.g('corpo', 'osso', cor, .010, .0125, 1700, dir=(0, 1, 0), sujo=.6, gasto=1.); g.tinge = .12; g.elip((0, -.34, z), (.25, .24, .125), osso='quadril')
    for i in range(6): y = -.14 + .125 * i; w = .28 - .018 * abs(i - 1.5) ** 1.6; g.elip((0, y, z + .015), (w, .100, .135), osso='quadril', R=rot(-14)); [g.cap((sd * w * .92, y, z - .01), (sd * (w + .06), y + .05, z - .015), .026, .006, osso='quadril') for sd in (1, -1)]
    pts = [V3(0, .58, z + .02), V3(0, .86, z + .14), V3(0, 1.06, z + .40), V3(0, 1.08, z + .72), V3(0, .92, z + 1.02), V3(0, .62, z + 1.20), V3(0, .34, z + 1.20)]; cd = []
    for i in range(6): b = f'cauda{i}'; s.osso(b, cd[-1] if cd else 'quadril', pts[i], pts[i + 1]); cd.append(b); R = eixo_de(pts[i], pts[i + 1]); c = (pts[i] + pts[i + 1]) / 2; L = np.linalg.norm(pts[i + 1] - pts[i]); g.elip(c, (.105 - .008 * i, .110 - .008 * i, L * .56), osso=b, R=R); g.cap(c + R @ V3(0, .09, L * .2), c + R @ V3(0, .15, L * .45), .022, .004, osso=b)
    lz = s.g('luz', 'luz', '#a8ff3a', 0, .008, 200); e = pts[-1]; g.elip(e + (0, -.08, -.02), (.10, .14, .10), osso='cauda5'); lz.elip(e + (0, -.10, .055), (.055, .08, .05), osso='cauda5'); s.fio(s.g('garra', 'osso', '#120d0b', .004, .0085, 200, sujo=.1), [e + (0, -.18, -.03), e + (0, -.30, -.10), e + (0, -.33, -.26)], .040, .003, 'cauda5')
    for sd, l in LADOS:
        a, b, c, d = V3(sd * .17, -.46, z), V3(sd * .44, -.66, z + .10), V3(sd * .42, -.98, z + .04), V3(sd * .30, -1.32, z - .02); s.osso('pin1' + l, 'quadril', a, b); s.osso('pin2' + l, 'pin1' + l, b, c); s.osso('pin3' + l, 'pin2' + l, c, d); s.osso('dedo' + l, 'pin3' + l, c + (-sd * .05, -.14, 0), d); g.cap(a, b, .062, .070, osso='pin1' + l); g.cap(b, c, .072, .062, osso='pin2' + l); g.elip(c + (0, -.13, 0), (.135, .19, .105), osso='pin3' + l); s.fio(g, [c + (sd * .06, -.22, 0), c + (sd * .06, -.38, 0), c + (-sd * .04, -.52, 0)], .055, .008, 'pin3' + l); s.fio(g, [c + (-sd * .08, -.20, 0), c + (-sd * .12, -.34, 0), c + (-sd * .06, -.47, 0)], .044, .007, 'dedo' + l); [g.cap(c + (sd * .03, -.28 - .07 * i, 0), c + (-sd * .01, -.29 - .07 * i, 0), .014, .004, osso='pin3' + l) for i in range(3)]
        s.fio(s.g('garra'), [(sd * .05, -.55, z - .02), (sd * .06, -.64, z - .04), (sd * .015, -.68, z - .06)], .028, .005, 'quadril')
    [lz.elip((sd * x, y, z + zz), (r,) * 3, osso='quadril') for sd in (1, -1) for x, y, zz, r in ((.035, -.50, .080, .020), (.12, -.51, .050, .014), (.15, -.48, .045, .013))]; p, fases = artropode(s, z - .03, [(-.32, 42, .86, .72), (-.14, 14, .92, .76), (.05, -12, .95, .76), (.24, -40, 1.02, .74)], .045, '#3a2c22', 'osso', 1300); g.pinta = mancha(cor, (lambda P: .7 * sst(.0, .5, ruido(P * 5, 6)), '#4a3422'))
    def livre(k, u):
        w = np.sin(u * T2); lac = k in ('parado', 'andar', 'correr'); r = {}; ca = {'golpe1': [0, -10, 6, 4, 0], 'golpe2': [0, -16, 26, 18, 0], 'invocar': [0, -12, -12, -12, 0], 'dano': [0, -8, 4, 0, 0], 'morrer': [0, -10, 12, 16, 16]}.get(k); pin = {'golpe1': [0, 30, -28, -10, 0], 'golpe2': [0, 24, 10, 6, 0], 'invocar': [0, 34, 30, 34, 0], 'dano': [0, 10, 0, 0, 0], 'morrer': [0, 10, -10, -16, -16]}.get(k)
        for i, b in enumerate(cd): r[b] = col(1.6 * np.sin(u * T2 - i * .5) if lac else np.interp(u, [0, .32, .52, .7, 1], ca), 0, 3 * np.sin(u * T2 - .5 * i) if lac else 0 * u)
        for sd, l in LADOS: v = 4 * np.sin(u * T2 + sd) if lac else np.interp(u, [0, .32, .5, .7, 1], pin); r['pin1' + l] = col(0 * u, 0, sd * v); r['pin2' + l] = col(0 * u, 0, sd * v * .6); r['dedo' + l] = col(0 * u, 0, -sd * (8 + 8 * np.sin(u * T2 * 2)) if lac else -sd * np.interp(u, [0, .3, .5, .6, 1], [8, 34, 30, 0, 8]))
        return r
    return s, clipes_inseto(s, fases, z, livre), {}
@bicho('vespa')
def vespa(n):
    s = Fera(n); z = 1.12; cor = '#241a12'; s.osso('quadril', 'raiz', (0, 0, z), (0, -.25, z)); s.osso('coluna', 'quadril', (0, .20, z), (0, .95, z - .30)); s.osso('cabeca', 'quadril', (0, -.32, z + .02), (0, -.6, z)); s.H = V3(0, -.32, z + .02); g = s.g('corpo', 'osso', cor, .02, .0115, 1700, dir=(0, 1, 0), sujo=.3); g.elip((0, -.06, z + .02), (.19, .26, .19), osso='quadril'); g.cap((0, .16, z), (0, .28, z - .02), .055, .05, osso='coluna'); ax = V3(0, .90, -.42); ax /= np.linalg.norm(ax); R = eixo_de((0, 0, 0), ax); P0 = V3(0, .26, z - .01)
    for i in range(6): r = (.13, .19, .205, .185, .14, .08)[i]; g.elip(P0 + ax * (.08 + .125 * i), (r, r, .095), osso='coluna', R=R)
    s.fio(s.g('garra', 'osso', '#0f0b09', .003, .008, 220, sujo=.1), [P0 + ax * .74, P0 + ax * .88 + (0, -.02, -.02), P0 + ax * 1.02 + (0, -.07, -.05)], .045, .003, 'coluna'); ye = lambda P: (sst(.35, .45, np.abs(((P - P0) @ ax / .125) % 1 - .5) + 0) * 0 + sst(.02, .0, np.abs((((P - P0) @ ax - .02) / .125) % 1 - .5) * .125 - .030)) * (P[:, 1] > .30); g.pinta = mancha(cor, (ye, '#e09a1a'), (lambda P: .9 * sst(.02, .0, np.abs(np.abs(P[:, 0]) - .09) - .016) * (np.abs(P[:, 1]) < .22) * (P[:, 2] > z + .05), '#c8861a'))
    f = s.pele(); j = s.g('juba', 'cabelo', '#6a4a1a', .01, .0115, 320, dir=(0, 1, .3)); j._add(lambda P: np.maximum((f(P) - .035 * (.6 + .5 * ruido(P * 18, 3) + .5 * fluxo(P, (0, 1, .3), .02, .08, 4))) * .7, np.linalg.norm(P - V3(0, -.20, z + .06), axis=1) - .20), ((-.3, -.45, z - .2), (.3, .1, z + .35)), None, 'quadril', False)
    g.elip((0, -.42, z + .01), (.145, .10, .135), osso='cabeca'); lz = s.g('luz', 'luz', '#ffae2a', 0, .009, 200); [lz.elip((sd * .115, -.46, z + .045), (.050, .062, .088), osso='cabeca', R=rot(0, sd * -14)) for sd in (1, -1)]; ga = s.g('garra')
    for sd in (1, -1): s.fio(ga, [(sd * .055, -.50, z - .09), (sd * .085, -.585, z - .13), (sd * .02, -.63, z - .16)], .026, .005, 'cabeca'); s.fio(ga, [(sd * .04, -.50, z + .11), (sd * .11, -.62, z + .22), (sd * .20, -.78, z + .16)], .015, .008, 'cabeca')
    p = s.g('pata', 'osso', '#c8861a', .004, .0095, 700, dir=(0, 0, 1), sujo=.3)
    for i in range(3):
        for sd, l in LADOS: b = f'per{i}{l}'; y = -.16 + .12 * i; s.osso(b, 'quadril', (sd * .09, y, z - .12), (sd * .3, y, z - .35)); s.fio(p, [(sd * .09, y, z - .13), (sd * .26, y - .04 + .06 * i, z - .10), (sd * .33, y + .08 * i, z - .36), (sd * .27, y + .14 * i, z - .60), (sd * .30, y + .10 * i - .06, z - .66)], .026, .007, b)
    a = s.g('asa', 'pano', '#b8a888', 0, .0085, 1100, dir=(1, .2, 0), sujo=.1); a.brilho = .22
    def asa(P, sd, c0, L, w, inc):   # asa com nervura
        q = P - c0; u = q[:, 0] * sd; v = q[:, 1] - inc * u; t = np.clip(u / L, 0, 1); esp = .0055 + .006 * sst(.012, .0, np.minimum.reduce([np.abs(v + w * .5 * np.sin(t ** .6 * 2.9) * .92), np.abs(v - .05 * t), np.abs(v - .16 * t * w / .16), np.abs((t * 5) % 1 - .5) * L / 5 + .004])); return np.maximum(np.maximum(np.abs(q[:, 2] - .12 * u) - esp, np.abs(v) - w * np.sin(np.clip(t * .93 + .07, 0, 1) ** .6 * 2.95)), np.maximum(-u, u - L)) * .8
    for sd, l in LADOS:
        for k, (c0, L, w, inc) in enumerate((((sd * .10, -.08, z + .17), .92, .155, .32), ((sd * .10, .06, z + .16), .66, .12, .75))): b = f'asa{k}{l}'; s.osso(b, 'quadril', c0, V3(*c0) + (sd * L, inc * L, .1)); c0 = V3(*c0); a._add(lambda P, sd=sd, c0=c0, L=L, w=w, inc=inc: asa(P, sd, c0, L, w, inc), (c0 + (min(0, sd * L), -.2, -.05), c0 + (max(0, sd * L), L * inc + .2, .2)), None, b, False)
    A = Andador(s.O, {}, {}); sn = np.sin; cl = {}
    def faz(T, raiz, corpo, laco=False):
        n = int(round(T * 30)) + 1; n += (1 - n) % 4 if laco else 0; f_ = np.arange(n); u = f_ / (n - 1); r = {}
        for sd, l in LADOS: [r.__setitem__(f'asa{k}{l}', col(0 * u, -sd * (8 + 46 * np.array([0, 1, 0, -1])[(f_ + k) % 4]), 0)) for k in (0, 1)]; [r.__setitem__(f'per{i}{l}', col(6 * sn(u * T2 + i), sd * 5 * sn(u * T2 + i), 0)) for i in range(3)]
        c = {k: v for k, v in corpo(u).items()}; ex = {b: v for b, v in c.items() if b != 'quadril'}; return A.faz(n, {'raiz': raiz(u), 'quadril': c['quadril']}, {}, {}, laco, r | ex)
    I = lambda u, x, *v: curva(len(u), *[(q * (len(u) - 1) / 30, w) for q, w in zip(x, v)]); z3 = (0, 0, 0)
    cl['parado'] = faz(2.43, lambda u: col(.04 * sn(u * T2), .03 * sn(2 * u * T2), .07 * sn(2 * u * T2 + 1)), lambda u: dict(quadril=col(-8 + 2 * sn(u * T2), 3 * sn(u * T2), 0), coluna=col(-6 + 5 * sn(2 * u * T2), 0, 0), cabeca=col(6, 0, 6 * sn(u * T2))), True); cl['andar'] = faz(1.03, lambda u: col(.03 * sn(u * T2), 0, .06 * sn(u * T2)), lambda u: dict(quadril=col(8, 3 * sn(u * T2), 0), coluna=col(-4 + 4 * sn(u * T2), 0, 0), cabeca=col(-4 + 0 * u, 0, 0)), True); cl['correr'] = faz(.53, lambda u: col(0, 0, .05 * sn(u * T2)), lambda u: dict(quadril=col(18, 0, 3 * sn(u * T2)), coluna=col(8 + 3 * sn(u * T2), 0, 0), cabeca=col(-14 + 0 * u, 0, 0)), True)
    X = (0, .32, .52, .70, 1); cl['golpe1'] = faz(.70, lambda u: I(u, X, z3, (0, .2, .12), (0, -.42, -.25), (0, -.35, -.18), z3), lambda u: dict(quadril=I(u, X, z3, (-22, 0, 0), (-34, 0, 0), (-24, 0, 0), z3), coluna=I(u, X, z3, (14, 0, 0), (-66, 0, 0), (-50, 0, 0), z3), cabeca=I(u, X, z3, (10, 0, 0), (20, 0, 0), (12, 0, 0), z3))); cl['golpe2'] = faz(.97, lambda u: I(u, X, z3, (0, .25, .45), (0, -.45, -.45), (0, -.4, -.35), z3), lambda u: dict(quadril=I(u, X, z3, (-30, 0, 0), (-20, 0, 0), (-14, 0, 0), z3), coluna=I(u, X, z3, (20, 0, 0), (-78, 0, 0), (-60, 0, 0), z3), cabeca=I(u, X, z3, z3, (14, 0, 0), z3, z3)))
    cl['invocar'] = faz(1.23, lambda u: I(u, X, z3, (0, 0, .25), (0, 0, .25), (0, 0, .22), z3), lambda u: dict(quadril=I(u, X, z3, (-30, 0, 0), (-30, 0, 30), (-30, 0, -30), z3), coluna=I(u, X, z3, (-20, 0, 0), (10, 0, 0), (-20, 0, 0), z3), cabeca=I(u, X, z3, (14, 0, 0), (14, 0, 0), (14, 0, 0), z3))); cl['dano'] = faz(.40, lambda u: I(u, (0, .25, 1), z3, (.05, .16, .05), z3), lambda u: dict(quadril=I(u, (0, .25, 1), z3, (-16, 14, 14), z3))); q = -z + .22
    cl['morrer'] = faz(1.0, lambda u: I(u, (0, .2, .6, .72, 1), z3, (.05, .1, .12), (.1, .1, q), (.1, .1, q + .05), (.1, .1, q)), lambda u: dict(quadril=I(u, (0, .2, .6, 1), z3, (-20, 30, 20), (0, 160, 40), (0, 172, 44)), coluna=I(u, (0, .6, 1), z3, (-40, 0, 0), (-55, 0, 0)))); s.sai = {}; return s, (A, cl), {}
# ================================================================ aves
@bicho('ema', 'ema_brava', 'ema_sela', 'galinha')
def ave(n):
    ga = n == 'galinha'; br, se = n == 'ema_brava', n == 'ema_sela'; s = Fera(n); e = .36 if ga else dict(ema=.80, ema_brava=1.32, ema_sela=1.22)[n]; cor = '#a86a34' if ga else '#3a3230' if br else '#6a5a4a'; hq = (.72 if ga else 1.02) * e; r = s.r; g = s.g('corpo', 'cabelo', cor, .04 * e, .0115 * min(1, e + .35), 1500, dir=(0, 1, -.45), sujo=.35); g.tinge = 1.; g.tufo = (.040 * e, None)
    s.osso('quadril', 'raiz', (0, .10 * e, hq), (0, -.20 * e, hq + .04 * e)); s.osso('coluna', 'quadril', (0, .25 * e, hq + .02 * e), (0, .70 * e, hq)); g.elip((0, .0, hq + .06 * e), (.27 * e, .44 * e, .28 * e), osso='quadril'); g.elip((0, -.22 * e, hq + .06 * e), (.20 * e, .24 * e, .22 * e), osso='quadril'); g.elip((0, .42 * e, hq + (.12 if ga else -.02) * e), (.20 * e, .30 * e, .17 * e), osso='coluna')
    p0 = V3(0, -.36 * e, hq + .12 * e); alt = .34 if ga else .86; pm = p0 + V3(0, -.12, alt * .5) * e; p1 = p0 + V3(0, -.10, alt) * e; s.osso('pescoco', 'quadril', p0, pm); s.osso('pescoco2', 'pescoco', pm, p1); s.H = p1; nk = s.g('pescoco', 'cabelo' if ga or br else 'pele', cor if ga else '#4a3f3a' if br else '#8a7468', .02 * e, .0095 * min(1, e + .35), 420, dir=(0, 0, -1), sujo=.3); nk.tinge = 1.; ga and setattr(nk, 'tufo', (.03 * e, None)); w0, w1 = (.13, .085) if ga else (.105, .052); nk.cap(p0 + (0, .10 * e, -.05 * e), pm, w0 * e, (w0 + w1) / 2 * e, osso='pescoco'); nk.cap(pm, p1, (w0 + w1) / 2 * e, w1 * e, osso='pescoco2')
    q = s.cabeca(8, e * (1.15 if not ga else 1.0)); nk.elip(q(0, .03, .02), np.array((.066, .085, .066)) * e, osso='cabeca'); bi = s.g('bico', 'osso', '#d09a34' if ga else '#3a332c', .003, .0065, 120, sujo=.2); s.fio(bi, [q(0, .09, .022), q(0, .16, .016), q(0, .225 if not ga else .19, -.012 if br else .0)], .030 * e, .006 * e, 'cabeca', am=(1.15, 1, .8)); s.queixo(.05, -.01, .18, -.01); s.fio(bi, [q(0, .07, -.012), q(0, .195 if not ga else .16, -.012)], .022 * e, .007 * e, 'mandibula', am=(1.15, 1, .6)); s.olho(.054, .068, .034, .0125, '#ff4a1a' if br else '#2a1810')
    if ga: cr = s.g('crista', 'pele', '#b02a22', .006, .006, 120, sujo=.1); [cr.elip(q(0, .06 - .035 * i, .085 + .012 * (i == 1)), (.007, .012, .020), osso='cabeca') for i in range(4)]; [cr.elip(q(sd * .018, .09, -.045), (.008, .012, .024), osso='cabeca') for sd in (1, -1)]
    pn = s.g('penas', 'pano', cor if ga else '#4a3f38' if not br else '#241f20', 0, .0085 * min(1, e + .4), 0, dir=(0, 1, -.3), sujo=.3); pn.tinge = 1.
    def pena(a, d, L, w, o, cor=None): a = V3(*a); d = V3(*d); s.folha(pn, a, a + d / np.linalg.norm(d) * L, w, (a[0], -.2, .8), o, .006 * min(1, e + .3), cor=cor, concha=.25); pn.alvo += 20
    for i in range(9 if ga else 13): a = (i / (8 if ga else 12) - .5) * 2.; pena((S(a) * .10 * e, .52 * e, hq + .08 * e + C(a) * .05 * e), (S(a) * .8, 1.0, .9 if ga else -.35 + .3 * (i % 2)), (.34 if ga else .46) * e, .060 * e, 'coluna', '#1f2a22' if ga else None)
    for sd, l in LADOS:   # asas
        s.osso('asa' + l, 'quadril', (sd * .22 * e, -.18 * e, hq + .16 * e), (sd * .28 * e, .35 * e, hq + .02 * e)); g.elip((sd * .245 * e, -.02 * e, hq + .08 * e), (.05 * e, .24 * e, .15 * e), osso='asa' + l); [pena((sd * .285 * e, (-.10 + .055 * i) * e, hq + (.12 - .03 * (i % 3)) * e), (sd * .15, 1., -.55), (.30 + .02 * i) * e, .050 * e, 'asa' + l) for i in range(7)]
    pt = s.g('perna', 'couro', '#d0a044' if ga else '#8a7a68', .006, .0085 * min(1, e + .35), 700, sujo=.4)
    for sd, l in LADOS:
        X = sd * .13 * e; a, b, c, d = V3(X * .9, .10 * e, hq - .06 * e), V3(X * 1.05, -.10 * e, hq * .66), V3(X, .13 * e, hq * .36), V3(X, .0, 0); s.osso('coxa' + l, 'quadril', a, b); s.osso('canela' + l, 'coxa' + l, b, c); s.osso('pe' + l, 'canela' + l, c, d); s.M['t' + l] = ('coxa' + l, 'canela' + l, 'pe' + l); s.dedo['t' + l] = d; g.cap(a, b, .125 * e, .085 * e, osso='coxa' + l); pt.cap(b, b + (c - b) * .45, .072 * e, .040 * e, osso='canela' + l); pt.cap(b + (c - b) * .45, c, .040 * e, .030 * e, osso='canela' + l); pt.elip(c, (.036 * e,) * 3, osso='pe' + l); pt.cap(c, d + (0, 0, .03 * e), .028 * e, .026 * e, osso='pe' + l); un = s.g('garra', 'osso', '#1c1815', 0, .006, 40)
        for an in ((-.5, 0, .5, 3.14) if ga else (-.42, 0, .42)): v = V3(S(an), -C(an), 0) * (.17 if an != 3.14 else .09) * e; pt.cap(d + (0, 0, .028 * e), d + v + (0, 0, .018 * e), .026 * e, .017 * e, osso='pe' + l); s.fio(un, [d + v + (0, 0, .018 * e), d + v * 1.28 + (0, 0, .006 * e)], .013 * e, .002, 'pe' + l)
    if br: crista(s, 7, -.30 * e, .35 * e, .16, .018, '#7a6a54', alt=.8); galhada(s, [(.02, -.02, .07), (.035, -.08, .13), (.04, -.15, .15)], .016 * e, .003)
    s.hs = hq * 1.05; s.L = .8 * e
    if se: t_ = g.tufo; g.tufo = (t_[0], lambda P: 1 - .85 * sst(.52, .34, np.abs(P[:, 1])) * (P[:, 2] > hq - .1)); s.sela(.0, .15, '#2a5a5a', rolo=False, alto=.02)
    if n in ('ema', 'galinha'): s.sai = dict(solto=True, px=512, tri=1300); return s, None, {}
    A = Andador(s.O, s.M, s.dedo); sn = np.sin; cl = {}; n_ = 74; t = np.arange(n_) / (n_ - 1) * T2; Z = {m: np.zeros((n_, 3)) for m in s.M}; asa = lambda v: {'asa' + l: col(0 * v, -sd * v, sd * v * .3) for sd, l in LADOS}
    cl['parado'] = A.faz(n_, {'raiz': col(.01 * sn(t), 0, .012 * sn(2 * t)), 'quadril': col(1.5 * sn(2 * t), 0, 2 * sn(t)), 'pescoco': col(5 * sn(t), 0, 10 * sn(t - .3)), 'pescoco2': col(-6 * sn(t), 0, 8 * sn(t - .6)), 'cabeca': col(0, 0, 14 * np.tanh(3 * sn(t - .8)))}, Z, {}, True, asa(3 + 3 * sn(2 * t)))
    bal = lambda k: lambda t: {'raiz': col(.02 * sn(t), 0, .025 * k * sn(2 * t)), 'quadril': col(4 * k + 2 * sn(2 * t), 3 * sn(t), 4 * sn(t)), 'pescoco': col(8 * k + 9 * sn(2 * t), 0, 0), 'pescoco2': col(-9 * sn(2 * t + .3), 0, 0), 'cabeca': col(-8 * k + 3 * sn(2 * t), 0, 0)}
    cl['andar'] = A.passo(.95, .62 * e, .20 * e, {'t.L': 0., 't.R': .5}, .58, bal(1.), 50, 24, lambda t: asa(4 + 3 * sn(2 * t))); cl['correr'] = A.passo(.53, 1.15 * e, .34 * e, {'t.L': 0., 't.R': .5}, .40, bal(2.2), 70, 30, lambda t: asa(26 + 8 * sn(2 * t)))
    def acao(nome, T, corpo, pis={}, gi={}, bo=None, as_=None):
        m = int(round(T * 30)) + 1; cv = lambda ks: curva(m, *[(q * T, v) for q, v in ks]); z = (0, 0, 0); fe = lambda ks, z0: [(0, z0), *ks] + ([(1, z0)] if nome != 'morrer' else []); c = {b: cv(fe(ks, z)) for b, ks in corpo.items()}
        if bo: c['mandibula'] = col(cv(fe(bo, 0)), 0, 0)
        cl[nome] = A.faz(m, c, {k: cv(fe(v, z)) * e for k, v in pis.items()}, {k: cv(fe(v, 0)) for k, v in gi.items()}, False, asa(cv(fe(as_ or [(.4, 45), (.7, 30)], 3))))
    acao('golpe1', .67, {'raiz': [(.30, (0, .08, .02)), (.50, (0, -.22, -.06)), (.68, (0, -.18, -.04))], 'quadril': [(.30, (-8, 0, 0)), (.50, (20, 0, 0)), (.68, (14, 0, 0))], 'pescoco': [(.30, (-26, 0, 0)), (.50, (52, 0, 0)), (.68, (30, 0, 0))], 'pescoco2': [(.30, (-14, 0, 0)), (.50, (20, 0, 0))], 'cabeca': [(.30, (30, 0, 0)), (.50, (-34, 0, 0)), (.68, (-10, 0, 0))]}, bo=[(.40, 34), (.52, 2)])
    acao('golpe2', .97, {'raiz': [(.30, (0, .06, .10)), (.50, (0, -.12, .16)), (.68, (0, -.16, -.03))], 'quadril': [(.30, (-14, 0, 0)), (.50, (-26, 0, 0)), (.70, (6, 0, 0))], 'pescoco': [(.50, (-10, 0, 0)), (.7, (10, 0, 0))], 'cabeca': [(.50, (18, 0, 0))]}, {'t.R': [(.28, (0, -.10, .45)), (.44, (0, -.75, .85)), (.56, (0, -.70, .45)), (.70, (0, -.40, 0)), (.86, (0, -.15, .05))]}, {'t.R': [(.28, 40), (.44, -60), (.56, -40), (.70, 0)]}, [(.45, 30)], [(.4, 75), (.6, 60), (.8, 20)])
    acao('invocar', 1.23, {'raiz': [(.3, (0, 0, .06)), (.8, (0, 0, .05))], 'quadril': [(.3, (-14, 0, 0)), (.8, (-12, 0, 0))], 'pescoco': [(.3, (-12, 0, 0)), (.8, (-10, 0, 0))], 'cabeca': [(.3, (-18, 0, 0)), (.5, (-16, 0, 8)), (.65, (-18, 0, -8)), (.8, (-16, 0, 0))]}, bo=[(.3, 36), (.8, 32)], as_=[(.3, 80), (.45, 50), (.6, 84), (.8, 60)]); acao('dano', .40, {'raiz': [(.25, (.03, .10, -.03))], 'quadril': [(.25, (-10, 6, 12))], 'pescoco': [(.25, (-22, 0, 18))], 'cabeca': [(.25, (0, 0, 20))]}, bo=[(.25, 28)])
    q_ = -hq + .24 * e; acao('morrer', 1.05, {'raiz': [(.2, (.04, .06, .05)), (.6, (.20, 0, q_)), (.72, (.22, 0, q_ + .04)), (.84, (.22, 0, q_)), (1, (.22, 0, q_))], 'quadril': [(.2, (-14, 8, 0)), (.6, (0, 74, 0)), (1, (0, 82, 0))], 'pescoco': [(.2, (-20, 0, 14)), (.65, (20, 10, 0)), (1, (34, 8, 0))], 'pescoco2': [(.7, (20, 0, 0)), (1, (26, 0, 0))], 'cabeca': [(.7, (20, 0, 0)), (1, (16, 0, 0))]}, {'t.R': [(.6, (.50, -.20, .55)), (1, (.55, -.3, .45))], 't.L': [(.6, (.60, .10, .10)), (1, (.65, .1, .08))]}, {'t.R': [(.6, 40), (1, 50)], 't.L': [(.6, 20), (1, 20)]}, [(.2, 34), (1, 14)], [(.2, 70), (.7, 40), (1, 20)]); return s, (A, cl), {}
