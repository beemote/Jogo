"""Criaturas: quadrúpedes por medidas, aranha, e as de duas pernas (usam o esqueleto das pessoas)."""
from oficina import *
MATCOR.update({'#8e2f2a': 'pano', '#34507f': 'pano', '#5a3420': 'couro', '#2a2522': 'osso', '#e0d6c2': 'osso', '#efe8d6': 'osso', '#efe6cd': 'osso', '#d8c4a0': 'osso', '#1c1a1c': 'umido', '#1c1715': 'umido', '#8a4a42': 'umido', '#b5796a': 'umido', '#8aa84e': 'umido', '#5f7d3a': 'umido', '#ddd2b4': 'osso', '#463a52': 'pano', '#5b4330': 'casca', '#6b4a3a': 'casca', '#5f8a35': 'pano', '#8e3f5c': 'pano', '#1d1620': 'couro', '#c94f3d': 'umido', '#3b4a34': 'pano'})
S, C, T2 = math.sin, math.cos, math.tau
def quad_ossos(m):
    H, Lf, Lt, w = m['alt'], -m['comp'] / 2, m['comp'] / 2, m['larg']; cb = m['cabeca']; pz = m.get('pesc', H + .1)
    o = {'raiz': (None, (0, 0, 0), (0, 0, .2)), 'quadril': ('raiz', (0, Lt, H), (0, Lt * .3, H)), 'peito': ('quadril', (0, Lt * .3, H), (0, Lf, H)),
         'pescoco': ('peito', (0, Lf, H), (0, (Lf + cb[0]) / 2, (H + cb[1]) / 2 + .01)), 'cabeca': ('pescoco', (0, (Lf + cb[0]) / 2, (H + cb[1]) / 2 + .01), (0, cb[0] - .2, cb[1])),
         'cauda1': ('quadril', (0, Lt + .05, H), (0, Lt + .05 + m['cauda'] / 2, H - .05)), 'cauda2': ('cauda1', (0, Lt + .05 + m['cauda'] / 2, H - .05), (0, Lt + .05 + m['cauda'], H - .15))}
    for s, x in (('L', 1), ('R', -1)):
        o |= {f'fe.{s}': ('peito', (w * x, Lf + .04, H - .08), (w * x, Lf + .06, H * .48)), f'fi.{s}': (f'fe.{s}', (w * x, Lf + .06, H * .48), (w * x, Lf, .05)), f'te.{s}': ('quadril', (w * x, Lt - .04, H - .06), (w * x, Lt - .08, H * .5)), f'ti.{s}': (f'te.{s}', (w * x, Lt - .08, H * .5), (w * x, Lt + .02, .05))}
    return o
def quad_corpo(m):
    H, Lf, Lt, w = m['alt'], -m['comp'] / 2, m['comp'] / 2, m['larg']; r = m['corpo']; c = m['cor']; c2 = m.get('barriga', hexa(c) * 1.3); c3 = m.get('costas', hexa(c) * .7); q = m['perna']
    g = Grupo(c, k=m.get('k', .05) * .36, res=m.get('res', .02), dec=.32)
    g.elip((0, Lf + .06, H + m.get('cern', 0)), (r[0], r[1] * 1.0, r[2] * 1.08), osso='peito').elip((0, Lt - .08, H), (r[0] * .92, r[1], r[2] * .95), osso='quadril').elip((0, 0, H - .01), (r[0] * .92, m['comp'] * .5, r[2] * .92), osso='peito')
    g.elip((0, -.02, H - r[2] * .45), (r[0] * .7, m['comp'] * .5, r[2] * .6), osso='peito', cor=c2); g.elip((0, .02, H + r[2] * .55), (r[0] * .55, m['comp'] * .52, r[2] * .5), osso='peito', cor=c3)
    e = 'esp'; g.esp('elip', (w * .9, Lf + .05, H - .06), (q[0] * 1.3, q[0] * 1.6, q[0] * 2), osso='fe.L'); g.esp('cap', (w, Lf + .04, H - .08), (w, Lf + .06, H * .48), q[0], q[1], osso='fe.L'); g.esp('cap', (w, Lf + .06, H * .48), (w, Lf + .01, .06), q[1], q[2], osso='fi.L')
    g.esp('elip', (w * .9, Lt - .04, H - .08), (q[0] * 1.45, q[0] * 1.9, q[0] * 2.2), osso='te.L'); g.esp('cap', (w, Lt - .04, H - .08), (w, Lt - .10, H * .5), q[0] * 1.2, q[1] * 1.1, osso='te.L'); g.esp('cap', (w, Lt - .10, H * .5), (w, Lt + .06, H * .28), q[1] * 1.05, q[2], osso='ti.L'); g.esp('cap', (w, Lt + .06, H * .28), (w, Lt + .02, .06), q[2], q[2], osso='ti.L')
    return g
def pata(g, m, r, c, garra=None):
    Lf, Lt, w = -m['comp'] / 2, m['comp'] / 2, m['larg']
    for y, o in ((Lf, 'fi.L'), (Lt + .02, 'ti.L')): g.esp('elip', (w, y - r * .45, r * .62), (r * .95, r * 1.35, r * .7), osso=o, cor=c)
    if garra:
        u = Grupo(garra, k=0, res=.011, dec=.4)
        for y, o in ((Lf, 'fi.L'), (Lt + .02, 'ti.L')):
            for dx in (-.55, 0, .55): u.esp('cap', (w + dx * r, y - r * 1.4, r * .55), (w + dx * r, y - r * 2.0, .012), r * .2, .004, osso=o)
        return [u]
    return []
def olhos(p, r, cor, br=.7, res=.007): return Grupo(cor, k=0, res=res, dec=.5, brilho=br).esp('elip', p, r, osso='cabeca')
def pelos(g, pts, L, r, d, osso, c, rng):
    for p in pts: p = np.array(p); v = np.array(d) + rng.normal(0, .22, 3); v /= np.linalg.norm(v); g.cap(tuple(p), tuple(p + v * L * rng.uniform(.7, 1.2)), r, .006, osso=osso, cor=hexa(c) * rng.uniform(.8, 1.25))
def lobo(cor='#6d7078', b='#b9b4a8', ol='#ffc23c'):
    m = dict(alt=.72, comp=.92, larg=.13, corpo=(.17, .25, .21), perna=(.075, .05, .038), cabeca=(-.72, .98), cauda=.55, cor=cor, barriga=b, costas=hexa(cor) * .55); g = quad_corpo(m); G = pata(g, m, .062, hexa(cor) * .8, '#2a2522'); r = np.random.default_rng(3)
    g.cap((0, -.42, .80), (0, -.66, .95), .155, .12, osso='pescoco'); g.elip((0, -.70, .99), (.115, .125, .105), osso='cabeca'); g.cap((0, -.76, .965), (0, -.96, .925), .066, .042, osso='cabeca', cor=hexa(b)); g.cap((0, -.76, 1.0), (0, -.95, .955), .052, .034, osso='cabeca')
    n = Grupo('#1c1a1c', k=0, res=.009, dec=.4); n.elip((0, -.995, .955), (.026, .02, .02), osso='cabeca')
    f = Grupo(cor, k=.012, res=.0125, dec=.33); f.esp('cap', (.065, -.655, 1.07), (.092, -.62, 1.20), .045, .008, osso='cabeca')
    pelos(f, [(S(a) * .13, -.50 + .05 * j, .86 + C(a) * .13 - .05 * j) for j in range(3) for a in np.linspace(-2.6, 2.6, 9)], .17, .045, (0, .9, .05), 'pescoco', hexa_s(hexa(cor) * .72), r)
    pelos(f, [(0, y, .90) for y in np.linspace(-.3, .4, 7)], .13, .04, (0, 1, .35), 'peito', hexa_s(hexa(cor) * .6), r)
    f.cap((0, .48, .76), (0, .74, .66), .05, .085, osso='cauda1'); f.cap((0, .74, .66), (0, 1.02, .52), .085, .015, osso='cauda2', cor=hexa(cor) * .7)
    d = Grupo('#efe8d6', k=0, res=.008, dec=.5); [d.esp('cap', (.045 + .012 * i, -.945 + .06 * i, .915), (.044 + .012 * i, -.95 + .06 * i, .858 + .02 * i), .012, .003, osso='cabeca') for i in range(3)]
    return m, [g, n, f, d, olhos((.070, -.80, 1.032), (.021, .026, .017), ol)] + G
def hexa_s(c): return '#%02x%02x%02x' % tuple(int(255 * min(max(v, 0), 1)) for v in c)
def javali():
    c = '#5b4334'; m = dict(alt=.62, comp=.80, larg=.13, corpo=(.23, .28, .27), perna=(.08, .05, .036), cabeca=(-.68, .60), cauda=.25, cor=c, barriga='#6f5644', costas='#33251d', cern=.05); g = quad_corpo(m); r = np.random.default_rng(3)
    for y, o in ((-.40, 'fi.L'), (.42, 'ti.L')): g.esp('caixa', (.13, y - .015, .035), (.034, .045, .035), .01, osso=o, cor='#221a16')
    g.cap((0, -.38, .66), (0, -.62, .62), .22, .165, osso='cabeca'); g.cap((0, -.62, .60), (0, -.90, .50), .135, .078, osso='cabeca', cor='#6f5240')
    n = Grupo('#b5796a', k=.004, res=.01, dec=.4); n.cap((0, -.925, .495), (0, -.95, .49), .072, .068, osso='cabeca'); n.esp('elip', (.028, -1.02, .497), (.015, .02, .02), osso='cabeca', corta=True)
    d = Grupo('#efe6cd', k=.006, res=.0095, dec=.45); d.esp('cap', (.07, -.83, .46), (.125, -.90, .50), .024, .018, osso='cabeca'); d.esp('cap', (.125, -.90, .50), (.135, -.90, .60), .018, .004, osso='cabeca')
    f = Grupo('#33251d', k=.012, res=.0135, dec=.33); pelos(f, [(x, y, .88 + .05 * C(y * 3)) for y in np.linspace(-.58, .35, 11) for x in (-.03, .03)], .19, .04, (0, .55, .85), 'peito', '#3a2a20', r); f.esp('cap', (.11, -.52, .76), (.17, -.47, .87), .05, .01, osso='cabeca', cor='#4c372a'); f.cap((0, .42, .66), (0, .60, .52), .025, .014, osso='cauda1'); f.elip((0, .62, .49), (.03, .03, .05), osso='cauda2')
    return m, [g, n, d, f, olhos((.118, -.71, .70), (.024, .03, .02), '#ff6a3a', .5)]
def urso(cor='#5a3d2a', ol='#ffb347'):
    m = dict(alt=.95, comp=1.15, larg=.22, corpo=(.36, .42, .37), perna=(.15, .115, .095), cabeca=(-.98, 1.05), cauda=.15, cor=cor, barriga=hexa(cor) * 1.2, cern=.08, k=.07, res=.028); g = quad_corpo(m); G = pata(g, m, .12, hexa(cor) * .75, '#e0d6c2'); r = np.random.default_rng(5)
    g.cap((0, -.55, 1.08), (0, -.85, 1.10), .30, .22, osso='pescoco'); g.elip((0, -.96, 1.12), (.20, .20, .185), osso='cabeca'); g.cap((0, -1.05, 1.07), (0, -1.25, 1.03), .115, .078, osso='cabeca', cor='#a07a58')
    f = Grupo(cor, k=.02, res=.018, dec=.33); f.esp('elip', (.15, -.88, 1.29), (.07, .04, .07), osso='cabeca'); pelos(f, [(S(a) * .27, -.62 + .13 * j, 1.08 + C(a) * .27) for j in range(4) for a in np.linspace(-1.9, 1.9, 8)], .22, .075, (0, .9, .25), 'pescoco', cor, r)
    n = Grupo('#1c1715', k=0, res=.011, dec=.4); n.elip((0, -1.32, 1.065), (.045, .03, .032), osso='cabeca'); d = Grupo('#efe8d6', k=0, res=.01, dec=.5); d.esp('cap', (.05, -1.24, 1.0), (.05, -1.245, .935), .016, .004, osso='cabeca')
    return m, [g, f, n, d, olhos((.100, -1.115, 1.185), (.026, .03, .024), ol)] + G
def cervo():
    c = '#a06a3c'; m = dict(alt=.95, comp=.85, larg=.11, corpo=(.165, .25, .20), perna=(.07, .038, .026), cabeca=(-.70, 1.48), cauda=.14, cor=c, barriga='#e2cda6', costas='#7a4c2a', k=.045); g = quad_corpo(m)
    for y, o in ((-.42, 'fi.L'), (.445, 'ti.L')): g.esp('caixa', (.11, y - .012, .035), (.024, .035, .035), .008, osso=o, cor='#2d211a')
    g.cap((0, -.38, 1.02), (0, -.60, 1.40), .125, .078, osso='pescoco'); g.cap((0, -.44, .98), (0, -.62, 1.30), .10, .07, osso='pescoco', cor='#e2cda6'); g.elip((0, -.66, 1.46), (.082, .10, .085), osso='cabeca'); g.cap((0, -.72, 1.44), (0, -.90, 1.37), .062, .04, osso='cabeca')
    n = Grupo('#1c1715', k=0, res=.008, dec=.4); n.elip((0, -.935, 1.38), (.026, .018, .02), osso='cabeca'); f = Grupo(c, k=.01, res=.0115, dec=.35); f.esp('cap', (.07, -.60, 1.51), (.19, -.55, 1.56), .035, .010, osso='cabeca'); f.cap((0, .44, 1.02), (0, .52, .93), .05, .02, osso='cauda1', cor='#f0e4c8')
    h = Grupo('#d8c4a0', k=.008, res=.0125, dec=.4); P = [(.04, -.60, 1.54), (.12, -.54, 1.72), (.24, -.50, 1.88), (.27, -.58, 2.06)]
    for a, b, r1 in zip(P, P[1:], (.022, .019, .015)): h.esp('cap', a, b, r1, r1 * .8, osso='cabeca')
    for a, b in ((P[1], (.10, -.70, 1.84)), (P[2], (.20, -.66, 2.02)), (P[2], (.36, -.48, 2.0))): h.esp('cap', a, b, .015, .005, osso='cabeca')
    return m, [g, n, f, h, olhos((.068, -.705, 1.49), (.014, .02, .018), '#1a1412', 0)]
def cavalo(cor='#8a5a36', crina='#2e211a', arreio='#8e2f2a'):
    m = dict(alt=1.18, comp=1.10, larg=.16, corpo=(.245, .34, .27), perna=(.105, .062, .046), cabeca=(-.98, 1.86), cauda=.6, cor=cor, barriga=hexa(cor) * 1.12, costas=hexa(cor) * .85, k=.06, res=.024); g = quad_corpo(m)
    for y, o in ((-.55, 'fi.L'), (.57, 'ti.L')): g.esp('cap', (.16, y - .01, .10), (.16, y - .025, .035), .055, .07, osso=o, cor='#2a201a'); g.esp('cap', (.16, y, .22), (.16, y, .12), .048, .05, osso=o, cor='#e9dfcf')
    g.cap((0, -.46, 1.26), (0, -.80, 1.76), .20, .125, osso='pescoco'); g.elip((0, -.86, 1.84), (.105, .135, .12), osso='cabeca'); g.cap((0, -.92, 1.80), (0, -1.20, 1.60), .098, .068, osso='cabeca'); g.elip((0, -1.24, 1.575), (.07, .06, .065), osso='cabeca', cor=hexa(cor) * .6)
    h = Grupo(crina, k=.014, res=.017, dec=.33); r = np.random.default_rng(2)
    for i in range(11): t = i / 10; p = np.array([0, -.80 + .42 * t, 1.93 - .50 * t]); h.cap(tuple(p), tuple(p + np.array([.10 + .03 * (i % 2), .07, -.16])), .048, .014, osso='pescoco' if t > .15 else 'cabeca', cor=hexa(crina) * r.uniform(.8, 1.4))
    h.cap((0, -.84, 1.95), (0, -.98, 1.86), .04, .016, osso='cabeca')
    for i in range(6): x = (i - 2.5) * .025; h.cap((x, .60, 1.22), (x * 1.6, .86, 1.02), .045, .055, osso='cauda1', cor=hexa(crina) * r.uniform(.8, 1.4)); h.cap((x * 1.6, .86, 1.02), (x * 2, 1.0 + .02 * i, .60 - .03 * (i % 2)), .05, .014, osso='cauda2', cor=hexa(crina) * r.uniform(.8, 1.4))
    f = Grupo(cor, k=.01, res=.0135, dec=.35); f.esp('cap', (.055, -.82, 1.93), (.075, -.82, 2.05), .036, .009, osso='cabeca')
    t = Grupo(arreio, k=.012, res=.017, dec=.33); t.elip((0, .06, 1.27), (.275, .29, .205), osso='peito'); t.caixa((0, .06, 1.0), (.4, .4, .1), 0, osso='peito', corta=True)
    s = Grupo('#5a3420', k=.02, res=.016, dec=.33); s.elip((0, .06, 1.44), (.17, .24, .07), osso='peito').cap((-.10, .27, 1.50), (.10, .27, 1.50), .05, osso='peito').cap((0, -.15, 1.47), (0, -.18, 1.56), .045, .035, osso='peito'); s.esp('cap', (.25, .0, 1.36), (.30, -.02, .98), .022, osso='peito')
    o = Grupo('#cfa044', k=.004, res=.0125, dec=.4, metal=.8, nivel=1.); o.esp('toro', (.305, -.02, .90), .055, .012, R=rot(90, 0, 0), osso='peito'); o.toro((0, -1.10, 1.665), .094, .012, R=rot(52), osso='cabeca'); o.toro((0, -.90, 1.80), .135, .011, R=rot(20), osso='cabeca'); o.elip((0, -.985, 1.845), (.024, .02, .03), osso='cabeca')
    return m, [g, h, f, t, s, o, olhos((.092, -.95, 1.84), (.016, .024, .022), '#17110e', 0)]
def sapo():
    c = '#5f7d3a'; m = dict(alt=.42, comp=.55, larg=.32, corpo=(.40, .38, .32), perna=(.11, .08, .06), cabeca=(-.52, .62), cauda=.05, cor=c, barriga='#d6d08a', costas='#3f5a2c', k=.06, res=.024); g = quad_corpo(m); r = np.random.default_rng(8)
    g.elip((0, -.34, .56), (.36, .27, .22), osso='cabeca'); g.elip((0, -.40, .44), (.33, .25, .13), osso='cabeca', cor='#d6d08a'); g.esp('elip', (.19, -.42, .76), (.095, .095, .095), osso='cabeca')
    for y, o in ((-.30, 'fi.L'), (.30, 'ti.L')):
        for dx in (-.10, 0, .10): g.esp('cap', (.32, y, .06), (.34 + dx * 1.3, y - .20, .03), .045, .03, osso=o, cor='#7b9a45')
    v = Grupo('#8aa84e', k=.004, res=.016, dec=.4)
    for i in range(22): a = r.uniform(-1.2, 1.2); y = r.uniform(-.15, .42); R0 = .40 * math.sqrt(max(.15, 1 - (y / .55) ** 2)); v.elip((S(a) * R0, y, .43 + C(a) * R0 * .82), r.uniform(.025, .06), osso='peito', cor=hexa('#8aa84e') * r.uniform(.8, 1.2))
    p = Grupo('#1a1412', k=0, res=.01, dec=.4); p.esp('elip', (.215, -.505, .775), (.05, .02, .022), osso='cabeca'); b = Grupo('#3a2a20', k=0, res=.014, dec=.4); [b.esp('cap', (.0 + .05 * i, -.602 + .012 * i * i * .5, .515 + .006 * i), (.05 + .05 * i, -.602 + .012 * (i + 1) ** 2 * .5, .515 + .006 * (i + 1)), .012, osso='cabeca') for i in range(5)]
    return m, [g, v, p, b, olhos((.20, -.455, .77), (.08, .06, .07), '#ffcf4a', .35, .012)]
def anima_quad(arm, m, pes=1.):
    def pose(d): return {k.replace('_', '.', 1) if k[:2] in ('fe', 'fi', 'te', 'ti') else k: v for k, v in d.items()}
    def par(t): s = S(T2 * t); return pose(dict(quadril=((0, 0, 0), (0, 0, .008 * s)), peito=(1 * s, 0, 0), pescoco=(2 * s, 0, 4 * S(T2 * t + 1)), cabeca=(-3 * s, 0, 5 * S(T2 * t + .6)), cauda1=(6, 0, 12 * s), cauda2=(4, 0, 14 * S(T2 * t - 1))))
    def cor(t):
        def p(f, a=38): x = S(T2 * (t + f)); y = C(T2 * (t + f)); return a * x, -46 * max(0, y), 
        a, b, c, d = p(0), p(.12), p(.55), p(.67); s = S(T2 * t)
        return pose({'quadril': ((7 * s, 0, 0), (0, 0, m['alt'] * .07 * C(T2 * t))), 'peito': (-13 * s, 0, 0), 'pescoco': (9 * s - 4, 0, 0), 'cabeca': (5 * s, 0, 0), 'fe_L': (a[0], 0, 0), 'fi_L': (-a[1] * 1.1, 0, 0), 'fe_R': (b[0], 0, 0), 'fi_R': (-b[1] * 1.1, 0, 0), 'te_L': (c[0], 0, 0), 'ti_L': (c[1] * -.7 - 8, 0, 0), 'te_R': (d[0], 0, 0), 'ti_R': (d[1] * -.7 - 8, 0, 0), 'cauda1': (22 + 8 * s, 0, 0), 'cauda2': (8 * S(T2 * t - 1), 0, 0)})
    Z = par(0)
    b0 = pose({**Z, 'quadril': ((-10, 0, 0), (0, .16, -.08)), 'peito': (-6, 0, 0), 'pescoco': (-16, 0, 0), 'cabeca': (14, 0, 0), 'fe_L': (24, 0, 0), 'fe_R': (24, 0, 0), 'te_L': (-24, 0, 0), 'te_R': (-24, 0, 0), 'ti_L': (30, 0, 0), 'ti_R': (30, 0, 0)}); b1 = pose({**Z, 'quadril': ((-12, 0, 0), (0, -.32, .10)), 'peito': (-6, 0, 0), 'pescoco': (24, 0, 0), 'cabeca': (-22, 0, 0), 'fe_L': (-58, 0, 0), 'fe_R': (-46, 0, 0), 'fi_L': (26, 0, 0), 'fi_R': (30, 0, 0), 'te_L': (34, 0, 0), 'te_R': (28, 0, 0)}); b2 = pose({**Z, 'quadril': ((6, 0, 0), (0, -.24, -.05)), 'pescoco': (30, 0, 10), 'cabeca': (12, 0, 14), 'fe_L': (-20, 0, 0), 'fe_R': (-14, 0, 0), 'te_L': (14, 0, 0), 'te_R': (10, 0, 0)})
    u = pose({**Z, 'peito': (-6, 0, 0), 'pescoco': (-34, 0, 0), 'cabeca': (-30, 0, 0), 'cauda1': (-20, 0, 0)}); em = pose({**Z, 'quadril': ((-38, 0, 0), (0, .12, .10 * m['alt'])), 'pescoco': (-6, 0, 0), 'cabeca': (22, 0, 0), 'fe_L': (-60, 0, 0), 'fi_L': (70, 0, 0), 'fe_R': (-44, 0, 0), 'fi_R': (84, 0, 0), 'te_L': (38, 0, 0), 'te_R': (38, 0, 0)})
    dn = pose({**Z, 'quadril': ((0, 0, 8), (0, .08, -.04)), 'pescoco': (-14, 0, 18), 'cabeca': (-10, 0, 14)}); w = m['larg'] + m['corpo'][0] * .4
    mo = lambda k, a: pose({'raiz': ((0, a, 0), (0, 0, k)), 'pescoco': (14, 0, 0), 'cabeca': (10, 0, 0), 'fe_L': (-26, 0, 0), 'fi_L': (40, 0, 0), 'fe_R': (-8, 0, 0), 'fi_R': (30, 0, 0), 'te_L': (20, 0, 0), 'ti_L': (-30, 0, 0), 'te_R': (4, 0, 0), 'ti_R': (-20, 0, 0), 'cauda1': (-20, 0, 0)})
    def anda(t):
        def p(f): x = S(T2 * (t + f)); return 20 * x, 26 * max(0, C(T2 * (t + f)))
        a, b, c, d = p(0), p(.5), p(.75), p(.25); return pose({'quadril': ((0, 0, 0), (0, 0, .01 * S(2 * T2 * t))), 'pescoco': (4 * S(2 * T2 * t), 0, 0), 'fe_L': (a[0], 0, 0), 'fi_L': (a[1], 0, 0), 'fe_R': (b[0], 0, 0), 'fi_R': (b[1], 0, 0), 'te_L': (c[0], 0, 0), 'ti_L': (-c[1] * .6, 0, 0), 'te_R': (d[0], 0, 0), 'ti_R': (-d[1] * .6, 0, 0), 'cauda1': (0, 0, 10 * S(T2 * t))})
    for n, d, f in (('parado', 2.4, par), ('andar', 1.0 * pes, anda), ('correr', .52 * pes, cor), ('golpe1', .6 * pes, chaves([(0, Z), (.35, b0), (.55, b1), (.7, b2), (1, Z)])), ('golpe2', .9 * pes, chaves([(0, Z), (.45, em), (.55, em), (.72, b2), (1, Z)])), ('invocar', 1.2, chaves([(0, Z), (.3, u), (.75, u), (1, Z)])), ('dano', .3, chaves([(0, Z), (.35, dn), (1, Z)])), ('morrer', .9, chaves([(0, Z), (.25, dn), (.75, mo(w, 84)), (1, mo(w * .9, 88))]))):
        animar(arm, n, d, f, qps=20 if d < 1.1 else 10)
# ------- aranha
def aranha(c='#3b2f3f', pe='#5b4560'):
    O = {'raiz': (None, (0, 0, 0), (0, 0, .2)), 'corpo': ('raiz', (0, 0, .5), (0, -.3, .5)), 'abdome': ('corpo', (0, .12, .52), (0, .7, .62)), 'cabeca': ('corpo', (0, -.25, .5), (0, -.5, .45))}
    g = Grupo(c, k=.03, res=.02, dec=.32); g.elip((0, -.06, .50), (.23, .27, .16), osso='corpo'); g.elip((0, -.30, .47), (.15, .13, .12), osso='cabeca'); a = Grupo('#4a3350', k=.03, res=.024, dec=.32); a.elip((0, .50, .66), (.34, .42, .32), osso='abdome')
    m = Grupo('#c94f3d', k=.004, res=.016, dec=.4, brilho=.25); [m.esp('elip', (.10 + .02 * i, .30 + .17 * i, .955 - .015 * i * i), (.055, .05, .03), osso='abdome') for i in range(3)]; m.elip((0, .38, .97), (.03, .10, .025), osso='abdome')
    L = Grupo(c, k=.012, res=.0165, dec=.33); P = {}
    for i, an in enumerate((-58, -22, 18, 52)):
        r = math.radians(an); dx, dy = C(r), S(r); a0 = (.17 * dx, -.06 + .2 * dy, .5); b = (a0[0] + .42 * dx, a0[1] + .42 * dy, .92); d = (a0[0] + .92 * dx, a0[1] + .92 * dy, .30); e = (a0[0] + 1.06 * dx, a0[1] + 1.06 * dy, .0)
        for s, x in (('L', 1), ('R', -1)): f = lambda v: (v[0] * x, v[1], v[2]); O |= {f'p{i}a.{s}': ('corpo', f(a0), f(b)), f'p{i}b.{s}': (f'p{i}a.{s}', f(b), f(e))}
        L.esp('cap', a0, b, .055, .042, osso=f'p{i}a.L'); L.esp('cap', b, d, .05, .03, osso=f'p{i}b.L', cor=pe); L.esp('cap', d, e, .03, .008, osso=f'p{i}b.L')
    q = Grupo('#1d1620', k=.006, res=.012, dec=.4); q.esp('cap', (.06, -.40, .44), (.08, -.50, .38), .04, .03, osso='cabeca'); q.esp('cap', (.08, -.50, .38), (.04, -.52, .26), .022, .004, osso='cabeca')
    ol = Grupo('#ff4a4a', k=0, res=.008, dec=.5, brilho=.9); [ol.esp('elip', p, r, osso='cabeca') for p, r in (((.035, -.425, .52), .025), ((.09, -.40, .53), .02), ((.05, -.39, .575), .015))]
    def par(t): s = S(T2 * t); r = {'corpo': ((0, 0, 0), (0, 0, .02 * s)), 'abdome': (3 * s, 0, 0)}; return r
    def cor(t):
        r = {'corpo': ((2 * S(2 * T2 * t), 0, 0), (0, 0, .02 * S(2 * T2 * t))), 'abdome': (4 * S(2 * T2 * t), 0, 0)}
        for i in range(4):
            for s, x in (('L', 1), ('R', -1)): f = T2 * (t + (.5 if (i + (x > 0)) % 2 else 0)); r[f'p{i}a.{s}'] = (0, -x * 16 * max(0, C(f)), x * 22 * S(f))
        return r
    Z = par(0); up = {**Z, 'corpo': ((-26, 0, 0), (0, .10, .12)), 'p0a.L': (0, -44, -14), 'p0a.R': (0, 44, 14), 'p0b.L': (0, 30, 0), 'p0b.R': (0, -30, 0)}; dn = {**Z, 'corpo': ((14, 0, 0), (0, -.25, -.06)), 'cabeca': (16, 0, 0)}
    mo = {'corpo': ((180, 0, 0), (0, 0, .15)), **{f'p{i}a.{s}': (0, -x * 40, 0) for i in range(4) for s, x in (('L', 1), ('R', -1))}, **{f'p{i}b.{s}': (0, x * 74, 0) for i in range(4) for s, x in (('L', 1), ('R', -1))}}
    def an(arm):
        for n, d, f in (('parado', 2., par), ('andar', .7, cor), ('correr', .4, cor), ('golpe1', .6, chaves([(0, Z), (.4, up), (.6, dn), (1, Z)])), ('golpe2', .9, chaves([(0, Z), (.5, up), (.7, dn), (1, Z)])), ('invocar', 1., chaves([(0, Z), (.4, up), (.7, up), (1, Z)])), ('dano', .3, chaves([(0, Z), (.4, {**Z, 'corpo': ((0, 0, 14), (0, .08, -.05))}), (1, Z)])), ('morrer', .8, chaves([(0, Z), (.7, mo), (1, mo)]))): animar(arm, n, d, f, qps=20)
    return O, [g, a, m, L, q, ol], an
def onca():
    c = '#d99a3c'; m = dict(alt=.66, comp=.95, larg=.14, corpo=(.175, .26, .20), perna=(.082, .058, .048), cabeca=(-.70, .84), cauda=.8, cor=c, barriga='#f2e3bf', costas='#c07f2a'); g = quad_corpo(m); G = pata(g, m, .072, hexa(c), '#2a2522'); r = np.random.default_rng(4)
    g.cap((0, -.44, .74), (0, -.64, .82), .15, .125, osso='pescoco'); g.elip((0, -.70, .86), (.128, .13, .115), osso='cabeca'); g.cap((0, -.78, .825), (0, -.86, .81), .075, .06, osso='cabeca', cor='#f2e3bf')
    g.cap((0, .50, .70), (0, .88, .50), .042, .036, osso='cauda1'); g.cap((0, .88, .50), (0, 1.22, .58), .036, .032, osso='cauda2', cor='#c07f2a'); g.elip((0, 1.24, .59), (.042, .05, .042), osso='cauda2', cor='#2a1d14')
    f = Grupo(c, k=.01, res=.012, dec=.35); f.esp('elip', (.092, -.655, .97), (.042, .022, .042), osso='cabeca'); f.esp('elip', (.092, -.672, .97), (.026, .014, .026), osso='cabeca', cor='#f0c9a8')
    n = Grupo('#8a4a42', k=0, res=.009, dec=.4); n.elip((0, -.925, .85), (.028, .02, .02), osso='cabeca')
    g.mat = 'onca'; f.mat = 'curto'
    return m, [g, f, n, olhos((.058, -.795, .892), (.022, .024, .018), '#c8ff5a', .8)] + G
def sela(H, y=.04, esc=1., pano='#8e2f2a', larg=.2, tras=0.):
    e = esc; t = Grupo(pano, k=.012, res=.016, dec=.33); t.elip((0, y, H), (larg * 1.18 * e, .27 * e, .22 * e), osso='peito'); t.caixa((0, y, H - .30 * e), (.5, .5, .14 * e), 0, osso='peito', corta=True)
    s = Grupo('#5a3420', k=.018, res=.014, dec=.33); z = H + .22 * e; s.elip((0, y, z), (.15 * e, .22 * e, .06 * e), osso='peito').cap((-.10 * e, y + .20 * e, z + .06 * e), (.10 * e, y + .20 * e, z + .06 * e), .045 * e, osso='peito').cap((0, y - .19 * e, z + .03 * e), (0, y - .22 * e, z + .12 * e), .04 * e, .03 * e, osso='peito'); s.esp('cap', (larg * 1.16 * e, y - .02, H - .02), (larg * 1.4 * e, y - .04, H - .36 * e), .02 * e, osso='peito')
    o = Grupo('#cfa044', k=.004, res=.0115, dec=.4, metal=.8, nivel=1.); o.esp('toro', (larg * 1.42 * e, y - .04, H - .42 * e), .05 * e, .011 * e, R=rot(90, 0, 0), osso='peito'); return [t, s, o]
def capivara():
    c = '#8d6238'; m = dict(alt=.92, comp=1.15, larg=.24, corpo=(.40, .46, .40), perna=(.13, .085, .07), cabeca=(-1.02, 1.08), cauda=.06, cor=c, barriga='#b08a5a', costas='#6b4828', k=.07, res=.026); g = quad_corpo(m)
    for y, o in ((-.575, 'fi.L'), (.60, 'ti.L')): [g.esp('cap', (.24, y, .06), (.24 + dx, y - .13, .03), .05, .032, osso=o, cor='#4a3524') for dx in (-.06, 0, .06)]
    g.cap((0, -.55, 1.05), (0, -.92, 1.18), .30, .20, osso='pescoco'); g.caixa((0, -1.08, 1.16), (.155, .24, .15), .10, osso='cabeca'); g.caixa((0, -1.30, 1.12), (.125, .08, .135), .06, osso='cabeca', cor='#6b4a30')
    f = Grupo('#4a3524', k=.01, res=.013, dec=.35); f.esp('elip', (.13, -.90, 1.34), (.045, .03, .05), osso='cabeca'); f.esp('elip', (.05, -1.385, 1.19), (.022, .015, .02), osso='cabeca', cor='#1c1715')
    a = Grupo('#5a3420', k=.012, res=.018, dec=.33)                                                                  # alforjes de carga
    a.esp('caixa', (.50, .36, .92), (.13, .25, .21), .06, osso='quadril'); a.esp('caixa', (.55, .36, 1.06), (.11, .26, .08), .05, osso='quadril', cor='#7a4a2a'); a.cap((-.46, .36, 1.12), (.46, .36, 1.12), .05, osso='quadril')
    r = Grupo('#b59a6a', k=.01, res=.018, dec=.33, mat='pano'); r.cap((-.34, .50, 1.46), (.34, .50, 1.46), .12, osso='quadril'); r.cap((-.30, .27, 1.50), (.30, .27, 1.50), .10, osso='quadril', cor='#6f7d52'); [r.toro((x, .50, 1.46), .125, .014, R=rot(0, 90), osso='quadril', cor='#5a3420') for x in (-.2, .2)]
    return m, [g, f, a, r, olhos((.142, -1.03, 1.25), (.02, .028, .024), '#1a1210', 0)] + sela(1.12, -.14, 1.15, '#3b4a34', .30)
def onca_selada(): m, G = onca(); return m, G + sela(.66, .02, .92, '#34507f', .165)
def cavalo_guerra():
    m, G = cavalo('#cfc8bb', '#8f887a', '#34507f'); p = Grupo('#8f99a6', k=.01, metal=.85, res=.0165, dec=.33)
    p.cap((0, -.93, 1.83), (0, -1.16, 1.655), .118, .082, osso='cabeca'); p.caixa((0, -.96, 1.60), (.3, .4, .11), 0, R=rot(38), osso='cabeca', corta=True); p.esp('elip', (.10, -.95, 1.835), (.05, .055, .045), osso='cabeca', corta=True)
    for i in range(6): t = i / 5; p.elip((0, -.84 + .40 * t, 1.90 - .50 * t), (.145 + .05 * t, .10, .105), R=rot(-48), osso='pescoco' if t > .1 else 'cabeca', cor='#a9b3bf' if i % 2 else None)
    p.elip((0, -.60, 1.22), (.285, .23, .27), osso='peito'); p.caixa((0, -.55, .93), (.4, .4, .13), 0, osso='peito', corta=True); p.elip((0, .50, 1.30), (.275, .32, .20), osso='quadril'); p.caixa((0, .5, 1.12), (.5, .5, .10), 0, osso='quadril', corta=True)
    o = Grupo('#cfa044', k=.004, res=.0125, dec=.4, metal=.85, nivel=1.); o.cap((0, -.92, 1.965), (0, -1.06, 2.12), .022, .004, osso='cabeca'); o.elip((0, -.825, 1.28), (.05, .025, .07), osso='peito'); [o.esp('elip', (.17, -.75, 1.10 + .13 * i), .018, osso='peito') for i in range(3)]
    b = Grupo('#34507f', k=.02, res=.018, dec=.33)
    for i in range(13): a = (i - 6) * .30; x, y = S(a) * .275, .50 + (1 - abs(S(a))) * .30; b.cap((x, min(y, .82), 1.24), (x * 1.18, min(y, .82) + .03, .80 + .05 * (i % 2)), .045, .05, osso='quadril', cor=hexa('#34507f') * (1.15 if i % 2 else .92))
    return m, G + [p, o, b]
def vaca():
    c = '#efe6d8'; m = dict(alt=1.0, comp=1.15, larg=.21, corpo=(.33, .42, .36), perna=(.105, .062, .05), cabeca=(-1.02, 1.22), cauda=.5, cor=c, barriga='#f8f2e8', costas='#e6dac8', k=.06, res=.025); g = quad_corpo(m)
    for y, o in ((-.575, 'fi.L'), (.61, 'ti.L')): g.esp('caixa', (.21, y - .012, .05), (.052, .062, .05), .015, osso=o, cor='#2d211a')
    for p, r in (((.24, -.22, 1.12), (.15, .24, .2)), ((-.22, .18, 1.10), (.18, .27, .22)), ((.22, .46, 1.0), (.16, .16, .22)), ((-.25, -.48, 1.02), (.13, .15, .2))): g.elip(p, r, osso='peito' if p[1] < .3 else 'quadril', cor='#5a3524')
    g.cap((0, -.52, 1.10), (0, -.88, 1.24), .22, .14, osso='pescoco'); g.elip((0, -.98, 1.26), (.135, .17, .14), osso='cabeca', cor='#5a3524'); g.cap((0, -1.04, 1.22), (0, -1.25, 1.10), .105, .09, osso='cabeca'); g.elip((0, -1.30, 1.09), (.10, .05, .075), osso='cabeca', cor='#d8a090'); g.elip((0, .30, .66), (.13, .15, .10), osso='quadril', cor='#e8b0a0')
    f = Grupo('#5a3524', k=.01, res=.014, dec=.35); f.esp('elip', (.20, -.92, 1.30), (.10, .035, .05), osso='cabeca'); f.cap((0, 1.05, .60), (0, 1.07, .46), .05, .02, osso='cauda2')
    h = Grupo('#d8c4a0', k=.008, res=.013, dec=.4); h.esp('cap', (.09, -.92, 1.38), (.21, -.94, 1.44), .032, .024, osso='cabeca'); h.esp('cap', (.21, -.94, 1.44), (.24, -.98, 1.56), .024, .006, osso='cabeca')
    return m, [g, f, h, olhos((.118, -1.06, 1.29), (.018, .025, .024), '#1a1210', 0)]
def cabra():
    c = '#cfc0a8'; m = dict(alt=.66, comp=.62, larg=.105, corpo=(.165, .24, .185), perna=(.055, .034, .026), cabeca=(-.58, .98), cauda=.12, cor=c, barriga='#e8dcc8', costas='#8a6a4a', k=.045, res=.017); g = quad_corpo(m)
    for y, o in ((-.31, 'fi.L'), (.33, 'ti.L')): g.esp('caixa', (.105, y - .012, .03), (.026, .035, .03), .008, osso=o, cor='#2d211a')
    g.cap((0, -.28, .74), (0, -.46, .94), .105, .07, osso='pescoco'); g.elip((0, -.52, .98), (.07, .09, .075), osso='cabeca'); g.cap((0, -.56, .96), (0, -.70, .88), .055, .038, osso='cabeca'); g.cap((0, -.66, .86), (0, -.67, .74), .024, .006, osso='cabeca', cor='#8a6a4a')
    f = Grupo('#8a6a4a', k=.01, res=.011, dec=.35); f.esp('cap', (.06, -.49, .99), (.16, -.47, .95), .028, .010, osso='cabeca')
    h = Grupo('#6b5a48', k=.008, res=.0115, dec=.4); P = [(.03, -.49, 1.04), (.05, -.42, 1.17), (.08, -.30, 1.20), (.11, -.22, 1.13)]; [h.esp('cap', a, b, r, r * .75, osso='cabeca') for a, b, r in zip(P, P[1:], (.024, .019, .014))]
    return m, [g, f, h, olhos((.058, -.565, 1.0), (.012, .018, .016), '#e8a030', .1)]
QUADS = dict(vaca=vaca, cabra=cabra, onca=onca, capivara=capivara, onca_selada=onca_selada, cavalo_guerra=cavalo_guerra, lobo=lobo, lobo_neve=lambda: lobo('#cfd6df', '#f4f4f2', '#7fe6ff'), javali=javali, urso=urso, urso_neve=lambda: urso('#dfe3e6', '#7fe6ff'), cervo=cervo, cavalo=cavalo, cavalo_negro=lambda: cavalo('#35313a', '#0f0d12', '#34507f'), sapo=sapo)
# ------- duas pernas
from gente import OSSOS, OMB, COT, PUL, MAO, QDL, JOE, TOR, tronco, PECAS
def esqueleto_vivo():
    b = '#ddd2b4'; g = Grupo(b, k=.008, res=.0115, dec=.33); g.elip((0, .01, 1.72), (.112, .13, .115), osso='cabeca'); g.elip((0, -.045, 1.635), (.075, .08, .055), osso='cabeca')
    for p, r in (((.045, -.125, 1.705), (.032, .04, .034)),): g.esp('elip', p, r, osso='cabeca', corta=True)
    g.elip((0, -.14, 1.655), (.014, .03, .022), osso='cabeca', corta=True); [g.caixa((x, -.13, 1.605), (.004, .03, .018), 0, osso='cabeca', corta=True) for x in (-.03, -.01, .01, .03)]
    for i in range(9): z = 1.0 + i * .062; g.elip((0, .055, z), (.028, .032, .024), osso='coluna' if z < 1.24 else 'peito')
    for i in range(5):
        z = 1.44 - i * .058; r = .135 + .02 * S(i * .8)
        for j in range(8): a0, a1 = (j / 8) * math.pi, ((j + 1) / 8) * math.pi; p = lambda a: (S(a) * r, .055 - (1 - C(a)) / 2 * .17, z - .03 * (1 - C(a))); g.esp('cap', p(a0), p(a1), .0125, osso='peito')
    g.cap((0, -.115, 1.43), (0, -.118, 1.22), .02, .012, osso='peito'); g.esp('cap', (.03, -.09, 1.46), OMB, .016, .024, osso='peito'); g.esp('elip', (.075, .02, .97), (.07, .035, .06), osso='quadril'); g.cap((-.05, .04, .95), (.05, .04, .95), .03, osso='quadril')
    for a, c, o, r in ((OMB, COT, 'braco.L', .021), (COT, PUL, 'antebraco.L', .018), (QDL, JOE, 'coxa.L', .026), (JOE, TOR, 'canela.L', .022)): a_, c_ = np.array(a), np.array(c); g.esp('cap', a, c, r, osso=o); g.esp('elip', a, r * 1.75, osso=o); g.esp('elip', c, r * 1.6, osso=o)
    for i in range(4): y = -.09 + .022 * i; g.esp('cap', (.468, -.045, .92), (.485, y, .85), .010, osso='mao.L'); g.esp('cap', (.485, y, .85), (.455, y, .83), .009, osso='mao.L')
    for dx in (-.03, 0, .03): g.esp('cap', (.14, .03, .06), (.145 + dx, -.14, .03), .02, .014, osso='pe.L')
    o = Grupo('#6fe8ff', k=0, brilho=1., res=.008, dec=.5); o.esp('elip', (.045, -.095, 1.705), .017, osso='cabeca')
    t = Grupo('#463a52', k=.012, res=.0135, dec=.33); r = np.random.default_rng(4)
    for i in range(12): a = i * T2 / 12; x, y = S(a), -C(a); L = r.uniform(.22, .42); t.cap((x * .135, .01 + y * .10, 1.0), (x * .18, .01 + y * .15, 1.0 - L), .036, .014, osso='saia.F' if y < -.35 else 'saia.T' if y > .35 else ('coxa.L' if x > 0 else 'coxa.R'), cor=hexa('#463a52') * r.uniform(.75, 1.2))
    f = Grupo('#7b6a54', k=.006, res=.012, dec=.35, metal=.6); f.elip((.235, 0, 1.45), (.10, .10, .06), R=rot(0, 32), osso='braco.L'); f.toro((0, .01, 1.01), .14, .022, osso='quadril', achata=(1, .8))
    return [g, o, t, f]
def golem(cor='#6b6a6c', luz_='#ff8a1e', escuro='#3f3e42'):
    """Colosso de blocos: ombros largos, braços que chegam ao chão, pernas curtas, fendas em brasa e um selo no ombro."""
    r = np.random.default_rng(6); g = Grupo(cor, k=.012, res=.0165, dec=.30, mat='rocha'); g.rugas = .020; g.brasa = hexa(luz_); claro, esc = hexa(cor) * 1.18, hexa(cor) * .72; g.runas = [((.40, -.06, 1.56), (.75, -.45, .55), .135)]
    def b(c, h, o, cc=None, esp_=True, g_=12, **k):
        a = r.uniform(-g_, g_, 3); (g.esp if esp_ else lambda n, *x, **y: getattr(g, n)(*x, **y))('caixa', c, h, min(h) * .42, R=rot(*a), osso=o, cor=cc, **k)
    b((0, .03, 1.42), (.25, .20, .17), 'peito', esp_=False, g_=4); b((.15, -.11, 1.46), (.14, .10, .13), 'peito', claro); b((.12, .15, 1.52), (.15, .11, .15), 'peito', esc); b((0, .02, 1.18), (.19, .15, .12), 'coluna', esc, esp_=False); b((.09, -.10, 1.20), (.085, .07, .09), 'coluna'); b((0, .02, .99), (.18, .14, .09), 'quadril', esc, esp_=False); b((0, -.13, .95), (.09, .05, .12), 'quadril', claro, esp_=False)
    b((.40, .0, 1.55), (.17, .16, .15), 'braco.L', claro, g_=16); b((.36, .12, 1.66), (.10, .09, .08), 'braco.L', esc); b((.47, -.06, 1.43), (.09, .10, .10), 'braco.L'); b((.40, .01, 1.27), (.085, .085, .12), 'braco.L', esc)
    b((.46, .0, 1.05), (.125, .13, .15), 'antebraco.L', claro, g_=14); b((.50, .09, 1.12), (.08, .08, .11), 'antebraco.L', esc); b((.52, -.08, .99), (.07, .06, .11), 'antebraco.L')
    b((.50, -.03, .78), (.115, .125, .10), 'mao.L'); [b((.45 + .062 * i, -.13, .72), (.030, .055, .06), 'mao.L', claro if i % 2 else None, g_=8) for i in range(3)]; b((.40, -.08, .76), (.035, .06, .05), 'mao.L', esc)
    b((.15, .01, .76), (.095, .10, .13), 'coxa.L', esc); b((.165, .0, .44), (.12, .12, .15), 'canela.L'); b((.17, -.10, .50), (.07, .05, .09), 'canela.L', claro); b((.175, -.05, .12), (.125, .16, .10), 'pe.L', claro, g_=6); [b((.115 + .06 * i, -.21, .06), (.028, .05, .05), 'pe.L', g_=6) for i in range(3)]
    b((0, -.07, 1.70), (.105, .115, .105), 'cabeca', esp_=False, g_=5); b((0, -.17, 1.765), (.105, .045, .035), 'cabeca', claro, esp_=False, g_=4); b((0, -.16, 1.62), (.075, .055, .04), 'cabeca', esc, esp_=False, g_=4); b((.09, .0, 1.76), (.045, .07, .06), 'cabeca', esc)
    [b((r.uniform(-.2, .2), .20 + r.uniform(-.03, .05), 1.35 + .11 * i), (.05, .06, .07), 'peito', claro if i % 2 else esc, esp_=False, g_=35) for i in range(4)]
    o = Grupo(luz_, k=0, brilho=1., res=.009, dec=.5); o.esp('elip', (.045, -.186, 1.708), (.024, .014, .013), osso='cabeca'); return _p([g, o])
def ente(cor='#5b4330', folha='#5f8a35', coroa=False):
    r = np.random.default_rng(9); g = Grupo(cor, k=.03, res=.0175, dec=.33); c2 = hexa(cor) * 1.3; c3 = hexa(cor) * .7
    for i in range(9): a = i * T2 / 9; x, y = S(a), C(a); cc = c2 if i % 3 == 0 else c3 if i % 3 == 1 else None; g.cap((x * .10, y * .09, .92), (x * .17, y * .13, 1.25), .055, .065, osso='coluna', cor=cc); g.cap((x * .17, y * .13, 1.25), (x * .15, y * .11, 1.50), .07, .05, osso='peito', cor=cc)
    g.elip((0, -.02, 1.64), (.12, .12, .16), osso='cabeca'); g.elip((0, 0, .93), (.17, .14, .12), osso='quadril'); [g.esp('cap', (.04 + .05 * i, .0, 1.74), (.07 + .11 * i, .05 * i, 1.98 - .05 * i), .035, .008, osso='cabeca', cor=c3) for i in range(3)]
    for a, b, o, r1, r2 in ((OMB, COT, 'braco.L', .08, .062), (COT, PUL, 'antebraco.L', .07, .10), (QDL, JOE, 'coxa.L', .10, .08), (JOE, TOR, 'canela.L', .085, .10)):
        for j in range(3): v = r.normal(0, .028, 3); g.esp('cap', tuple(np.array(a) + v), tuple(np.array(b) - v), r1 * .75, r2 * .72, osso=o, cor=(None, c2, c3)[j])
    for i in range(4): y = -.13 + .05 * i; g.esp('cap', PUL, (.52, y, .82), .05, .032, osso='mao.L', cor=c3); g.esp('cap', (.52, y, .82), (.49, y * 1.2 - .02, .68), .030, .006, osso='mao.L')
    for i in range(5): a = -1.6 + i * .8; g.esp('cap', (.14, .02, .10), (.14 + S(a) * .16, -.02 - C(a) * .20, .015), .06, .014, osso='pe.L', cor=c3)
    g.esp('elip', (.05, -.13, 1.675), (.035, .04, .026), osso='cabeca', corta=True); g.elip((0, -.13, 1.575), (.05, .035, .018), osso='cabeca', corta=True)
    o = Grupo('#a6ff5c' if not coroa else '#ffcf4a', k=0, brilho=1., res=.009, dec=.5); o.esp('elip', (.05, -.105, 1.675), (.021, .016, .016), osso='cabeca')
    f = Grupo(folha, k=.01, res=.02, dec=.4)
    for i in range(34):
        a = r.uniform(0, T2); z = r.uniform(1.38, 1.56); R = .2; p = np.array([S(a) * R * 1.2, C(a) * R * .85 + .03, z]); f.elip(tuple(p), (.08, .06, .045), R=rot(*r.uniform(-50, 50, 3)), osso='peito', cor=hexa(folha) * r.uniform(.7, 1.3))
    for i in range(12): a = r.uniform(0, T2); f.elip((S(a) * .09, C(a) * .09 + .02, 1.80 + r.uniform(-.03, .06)), (.07, .05, .04), R=rot(*r.uniform(-50, 50, 3)), osso='cabeca', cor=hexa(folha) * r.uniform(.7, 1.3))
    G = [g, o, f]
    if coroa:
        k = Grupo('#d9a63e', k=.006, metal=.85, res=.012, dec=.4); k.toro((0, 0, 1.79), .135, .02, osso='cabeca')
        for i in range(8): a = i * T2 / 8; k.cap((S(a) * .135, C(a) * .135, 1.79), (S(a) * .175, C(a) * .175, 1.95 + .04 * (i % 2)), .02, .005, osso='cabeca')
        h = Grupo('#ff5a8a', k=0, brilho=.8, res=.01, dec=.5); [h.elip((S(i * T2 / 8) * .155, C(i * T2 / 8) * .155, 1.80), .018, osso='cabeca') for i in range(0, 8, 2)]; G += [k, h]
    return G
def _p(G): return pintar(esculpir('corpo', G), G, 1024)
BIPEDES = dict(esqueleto=lambda: _p(esqueleto_vivo()), golem=golem, golem_brasa=lambda: golem('#454046', '#ff5a10'), golem_gelo=lambda: golem('#8296ac', '#30c8ff'), ente=lambda: _p(ente()), rainha_raiz=lambda: _p(ente('#6b4a3a', '#8e3f5c', True)))
def fazer(a):
    n, sai, ft = a; limpar()
    if n in QUADS:
        m, G = QUADS[n](); PADRAO[0] = 'pelo'; m_, G = QUADS[n](); arm = esqueleto('Esqueleto', quad_ossos(m)); G[0].mat = 'curto' if n.startswith(('cavalo', 'cervo')) else G[0].mat; ds = [pintar(esculpir('corpo', G), G, 1024, escala=1.5 if m['alt'] > .9 else 1.)]; an = lambda ar: anima_quad(ar, m, 1.35 if n in ('urso', 'urso_neve') else 1.)
    elif n == 'aranha': PADRAO[0] = 'couro'; O, G, an = aranha(); arm = esqueleto('Esqueleto', O); ds = [pintar(esculpir('corpo', G), G, 1024)]
    else:
        from anima_gente import bonecos; arm = esqueleto('Esqueleto', OSSOS); ds = [BIPEDES[n]()]; ds[0]['nome'] = 'corpo'; an = bonecos
    obs = [vira_objeto(d, raios=20, liso=None) for d in ds]; [vestir(o, arm) for o in obs]
    if ft:
        z = max(d['V'][:, 2].max() for d in ds); foto(f'{ft}/b_{n}.png', (0, 0, z * .5), max(z, 1.2) * 3.3, 38, 18, 460, 460, 20, lente=70)
    an(arm); exportar(f'{sai}/{n}.glb', [arm] + obs)
    print(n, sum(len(d['F']) for d in ds), flush=True)
if __name__ == '__main__':
    fazer((sys.argv[3], sys.argv[1], sys.argv[2])); os._exit(0)
