"""Todas as criaturas do jogo. uso: fauna.py <raiz do jogo> todos|lobo,urso,...   (NP = processos ao mesmo tempo)"""
from feras import *
F_ = {}
def bicho(*nomes):
    def f(fn): [F_.__setitem__(n, fn) for n in nomes]; return fn
    return f
def mancha(cor, *ps):   # ps = (função P->0..1, cor)
    c0 = np.array(hexa(cor))
    def f(P):
        c = np.repeat(c0[None], len(P), 0)
        for m, q in ps: c = c + np.clip(m(P), 0, 1)[:, None] * (np.array(hexa(q)) - c)
        return c
    return f
barriga = lambda s, k=.55, e=.12: lambda P: sst(s.hs * k + e, s.hs * k - e, P[:, 2] + .04 * ruido(P * 9, 7)) * (np.abs(P[:, 0]) < 9)
pes_ = lambda s, z=.30: lambda P: sst(z + .08, z - .08, P[:, 2] + .05 * ruido(P * 8, 3))
dorso = lambda s, z, e=.10: lambda P: sst(z - e, z + e, P[:, 2] + .06 * ruido(P * 7, 5) - .5 * np.abs(P[:, 0]))
def orelha(s, x, y, z, L, larg, cai=0., abre=.5, tras=.2, cor='#3a2a24', g='corpo'):
    for sd, l in LADOS: a = s.q(sd * x, y, z); b = a + s.B @ V3(sd * abre, -tras, 1. - cai) / np.linalg.norm((abre, tras, 1. - cai)) * L; s.folha(s.gs[g], a, b, larg, s.B @ V3(sd * .35, 1, .1), 'cabeca', .010); s.folha(s.g('dentro', 'pele', cor, 0, .006, 24), a + s.B @ V3(0, .012, .01), a + (b - a) * .82 + s.B @ V3(0, .012, 0), larg * .62, s.B @ V3(sd * .35, 1, .1), 'cabeca', .004)
def galhada(s, pts, r0, r1, ramos=(), cor='#a08c68', g='dente'):
    o = s.g(g, 'osso', cor, .006, .0065, 0, dir=(0, 0, 1), sujo=.4)
    for sd, l in LADOS:
        P = [s.q(sd * x, y, z) for x, y, z in pts]; s.fio(o, P, r0, r1, 'cabeca', cor=cor); o.alvo += 34 * len(pts)
        for i, d, L in ramos: s.fio(o, [P[i], P[i] + s.B @ (V3(sd * d[0], d[1], d[2]) * L * .6), P[i] + s.B @ (V3(sd * d[0] * .8, d[1] * 1.1, d[2] * 1.5) * L)], r0 * .62, r1 * .8, 'cabeca', cor=cor); o.alvo += 34
def crista(s, n, y0, y1, L, r, cor='#6f604c', tr=.9, g='espinho', osso=None, mat='osso', tinge=.0, alt=.0):
    """Espinhos que nascem na linha das costas."""
    f = s.pele(); o = s.g(g, mat, cor, 0, .0075, 0, dir=(0, 1, .3), sujo=.5); o.tinge = tinge; W = s.peso()
    for i in range(n):
        y = y0 + (y1 - y0) * (i + .5) / n; zz = np.linspace(2.6, .1, 500); d = f(np.column_stack((0 * zz, 0 * zz + y, zz))); k = np.argmax(d < 0)
        if d[k] >= 0: continue
        x = s.r.uniform(-.35, .35) * L * alt; a = V3(x, y, zz[k] - .02); l = L * s.r.uniform(.6, 1.1) * (.5 + .5 * S((i + .5) / n * math.pi)); w = W(a[None]); b = max(w, key=lambda q: w[q][0]); v = V3(x * 1.4 + s.r.uniform(-.15, .15), tr * .6, 1); v /= np.linalg.norm(v); o.cap(a, a + v * l * .55, r, r * .66, osso=b); o.cap(a + v * l * .55, a + (v + (0, .45, -.1)) * l, r * .66, .002, osso=b); o.alvo += 40
def juba(s, rec, cor, comp=.07, alvo=700, g='juba', res=.012, dir=(0, 1, -.6), bb=None, osso=None):
    """Tufo comprido por cima do corpo onde rec(P) < 0."""
    f = s.pele(); W = osso or s.peso(); o = s.g(g, 'cabelo', cor, .01, res, alvo, dir=dir, sujo=.4)
    def d(P): r = rec(P); h = comp * (.55 + .30 * ruido(P * 7, 3) + .50 * fluxo(P, dir, .045, .20, 4) + .25 * fluxo(P, dir, .022, .11, 5)) * sst(.0, -.07, r); return np.maximum((f(P) - h) * .7, r)
    bb = bb or ((-.8, -2.2, .1), (.8, 2.2, 2.4)); o._add(d, aperta(d, bb), None, W, False); return o
def corpo_em(s, x, z0=2.6):   # altura da pele em (x, y)
    f = s.pele(); zz = np.linspace(z0, .05, 600); d = f(np.column_stack((0 * zz + x[0], 0 * zz + x[1], zz))); return zz[np.argmax(d < 0)]
# ================================================================ caninos, felinos, ursos, porcos
@bicho('lobo', 'lobo_neve', 'lobo_sela')
def lobo(n):
    s = Fera(n); nv = n == 'lobo_neve'; se = n == 'lobo_sela'; cor = '#b9b9b6' if nv else '#54483d' if se else '#4a4440'
    g = s.quad(.98, .92, 1.02, (.205, .27), (.165, .20), (.165, .20), (.46, 34, .175, .125), None, (.085, .055, .040), (.150, .070, .038), [(.16, -.12, .060), (.30, -.32, .075), (.38, -.54, .060), (.40, -.70, .015)], cor=cor, tufo=.020, cernelha=.10, casco='#1a1512')
    q = s.cabeca(18, 1.22); g.elip(q(0, .055, .02), (.105, .13, .10), osso='cabeca'); g.cap(q(0, .12, .01), q(0, .315, -.030), .064, .036, osso='cabeca'); g.cap(q(.045, .08, -.025), q(.020, .27, -.040), .045, .028, osso='cabeca'); g.cap(q(-.045, .08, -.025), q(-.020, .27, -.040), .045, .028, osso='cabeca'); [g.cap(q(x * .030, .15, .058), q(x * .075, .06, .072), .024, .026, osso='cabeca') for x in (1, -1)]; [g.cap(q(x * .09, .02, -.03), q(x * .13, -.08, -.07), .055, .03, osso='cabeca') for x in (1, -1)]
    s.queixo(.05, -.07, .27, -.09); g.cap(q(0, .06, -.085), q(0, .275, -.092), .044, .022, osso='mandibula'); s.g('boca', 'pele', '#4a1512', 0, .006, 40).elip(q(0, .20, -.066), (.030, .11, .010), osso='mandibula'); s.g('nariz', 'couro', '#17120f', .004, .006, 40, sujo=.1).elip(q(0, .345, -.012), (.026, .022, .020), osso='cabeca')
    s.olho(.052, .128, .038, .0135, '#ffb02a' if not nv else '#7fd8ff'); orelha(s, .070, .0, .075, .17, .050, abre=.35, tras=.25); s.dentes([(.030, .285, -.052), (.036, .25, -.052), (.040, .20, -.050), (.043, .16, -.048)], (.062, .026, .024, .030), .0085, 'cabeca'); s.dentes([(.026, .262, -.078), (.032, .21, -.076), (.036, .17, -.074)], (.045, .022, .024), .0075, 'mandibula', dz=(0, 0, 1))
    g.pinta = mancha(cor, (barriga(s, .50), '#6f6356' if not nv else '#c9ccd0'), (dorso(s, .95), '#1f1c1a' if not nv else '#8d9096'), (lambda P: sst(.05, .0, np.linalg.norm((P - q(0, .30, 0)) / (1, 1.6, 1), axis=1) - .06), '#1c1917' if not nv else '#a9adb3'))
    juba(s, lambda P: np.maximum(np.linalg.norm((P - V3(0, -.60, 1.10)) / (1., 1.25, 1.1), axis=1) - .40, P[:, 1] + .22) , '#2b2623' if not nv else '#dcdde0', .085, 760)
    if not se: crista(s, 9, -.70, .35, .16, .018, '#7a6a54' if not nv else '#a8d4e8', mat='osso' if not nv else 'cristal', alt=.4); sc = s.g('ferida', 'carne', '#5a1712', 0, .008, 60, dir=(0, 0, 1))
    else: s.sela(-.02, .16, '#2f4a3a'); s.cabresto(.10, .25)
    return s, s.clipes_quad('mordida'), dict()
@bicho('onca', 'onca_selada')
def onca(n):
    s = Fera(n); se = n == 'onca_selada'; cor = '#a87a40'
    g = s.quad(.84, .84, 1.12, (.20, .235), (.175, .20), (.175, .21), (.34, 22, .165, .130), None, (.092, .064, .050), (.150, .080, .046), [(.20, -.14, .046), (.42, -.36, .042), (.62, -.46, .040), (.84, -.36, .036)], cor=cor, tufo=.006, cernelha=.05, k=.05)
    q = s.cabeca(14, 1.12); g.elip(q(0, .06, .02), (.125, .13, .11), osso='cabeca'); g.cap(q(0, .13, .015), q(0, .215, -.012), .066, .048, osso='cabeca'); [g.elip(q(x * .038, .205, -.040), (.046, .052, .040), osso='cabeca') for x in (1, -1)]; [g.cap(q(x * .035, .14, .062), q(x * .085, .07, .07), .024, .028, osso='cabeca') for x in (1, -1)]; [g.elip(q(x * .095, .05, -.045), (.05, .07, .055), osso='cabeca') for x in (1, -1)]
    s.queixo(.05, -.07, .20, -.10); g.cap(q(0, .06, -.090), q(0, .195, -.100), .058, .040, osso='mandibula'); s.g('boca', 'pele', '#4a1512', 0, .006, 40).elip(q(0, .15, -.072), (.040, .08, .010), osso='mandibula'); s.g('nariz', 'couro', '#3a1f1a', .004, .006, 40, sujo=.1).elip(q(0, .262, -.002), (.030, .018, .018), osso='cabeca')
    s.olho(.055, .152, .040, .0145, '#c8ff5a'); orelha(s, .090, .01, .085, .085, .046, abre=.4, tras=.1); s.dentes([(.034, .225, -.062), (.042, .19, -.060)], (.085, .026), .0115, 'cabeca'); s.dentes([(.028, .205, -.090), (.036, .17, -.086)], (.050, .022), .009, 'mandibula', dz=(0, 0, 1))
    def ros(P):   # rosetas
        t = P + .012 * np.stack([ruido(P * 14, 11 + i) for i in range(3)], 1); h = .098; w = t / h; L_ = np.floor(w[:, 2]); w[:, 1] += .5 * (L_ % 2); r_ = np.full(len(P), 9.)
        # centros numa grade desencontrada, projetados de lado (o lado do corpo é o que se vê)
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1): cy, cz = np.floor(w[:, 1]) + dy, L_ + dz; j1 = np.sin(cy * 12.9 + cz * 78.2) * 43758.5 % 1; j2 = np.sin(cy * 39.3 + cz * 11.1) * 23421.6 % 1; r_ = np.minimum(r_, np.hypot(w[:, 1] - cy - .5 - .28 * (j1 - .5), w[:, 2] - cz - .5 - .28 * (j2 - .5)))
        pq = sst(.30, .40, P[:, 2] / s.hs - .12) * sst(-.86, -.78, P[:, 1]); an = sst(.17, .23, r_) * sst(.42, .36, r_); return np.maximum(an * (ruido(P * 30, 8) > -.38) * pq, sst(.20, .14, r_) * (1 - pq))
    lon = lambda P: sst(.05, .0, np.abs(P[:, 0]) - .06) * 0; g.pinta = mancha(cor, (barriga(s, .48), '#c9b48a'), (ros, '#1d140d'), (lambda P: ros(P * 1.0) * 0 + .30 * sst(-.1, .5, ruido(P * 5, 2)), '#6e4520'))
    if se: s.sela(.0, .16, '#7a2a22'); s.cabresto(.09, .19)
    else: crista(s, 7, -.66, .10, .10, .014, '#3a2f26', alt=.5)
    return s, s.clipes_quad('pata', rab=1.4), {}
@bicho('urso', 'urso_neve', 'urso_sela')
def urso(n):
    s = Fera(n); nv = n == 'urso_neve'; se = n == 'urso_sela'; e = 1.34 if nv else 1.; cor = '#c3c2bb' if nv else '#3f2c20'
    g = s.quad(1.10 * e, 1.02 * e, 1.12 * e, (.32 * e, .36 * e), (.31 * e, .33 * e), (.30 * e, .31 * e), (.40 * e, 12, .25 * e, .19 * e), None, (.150 * e, .115 * e, .090 * e), (.200 * e, .125 * e, .088 * e), [(.08 * e, -.06 * e, .07 * e), (.11 * e, -.14 * e, .03 * e)], cor=cor, tufo=.030 * e, cernelha=.16 * e, k=.06, res=.0145, casco='#d0c09a' if nv else '#1a1512', lx=(.19 * e, .19 * e), alvo=2100, joelho=-.03)
    q = s.cabeca(16, 1.42 * e); g.elip(q(0, .05, .015), (.135, .14, .125), osso='cabeca'); g.cap(q(0, .13, -.005), q(0, .275, -.035), .066, .048, osso='cabeca'); [g.elip(q(x * .10, .03, -.04), (.06, .08, .07), osso='cabeca') for x in (1, -1)]; [g.cap(q(x * .035, .145, .055), q(x * .08, .08, .075), .022, .026, osso='cabeca') for x in (1, -1)]
    s.queixo(.05, -.07, .24, -.10); g.cap(q(0, .06, -.095), q(0, .235, -.098), .052, .032, osso='mandibula'); s.g('boca', 'pele', '#4a1512', 0, .007, 40).elip(q(0, .18, -.070), (.036, .10, .010), osso='mandibula'); s.g('nariz', 'couro', '#17120f', .004, .006, 40, sujo=.1).elip(q(0, .322, -.018), (.032, .022, .024), osso='cabeca')
    s.olho(.058, .150, .036, .0115, '#ff8a2a' if not nv else '#7fd8ff'); orelha(s, .10, .0, .09, .075, .050, abre=.5, tras=.0); s.dentes([(.036, .255, -.062), (.042, .21, -.060), (.045, .17, -.058)], (.068, .024, .026), .0110, 'cabeca'); s.dentes([(.030, .235, -.086), (.036, .19, -.084)], (.050, .022), .009, 'mandibula', dz=(0, 0, 1))
    g.pinta = mancha(cor, (pes_(s, .35), '#1c1410' if not nv else '#8f8d86'), (dorso(s, 1.12 * e, .16), '#5e4029' if not nv else '#e4e6e8'), (lambda P: sst(.04, .0, np.linalg.norm((P - q(0, .27, -.03)), axis=1) - .11 * e), '#6a4c34' if not nv else '#a7a49b'))
    if se: s.sela(.02, .18, '#4a2a5a'); s.cabresto(.12, .24)
    else: crista(s, 11, -.75 * e, .35 * e, .20 * e, .026 * e, '#8a7a62' if not nv else '#a6d8f0', mat='osso' if not nv else 'cristal', alt=.6, tinge=0.)
    if nv: juba(s, lambda P: np.linalg.norm((P - V3(0, -.95, 1.15)) / (1.1, 1., 1.), axis=1) - .48, '#e2e6ea', .12, 700, res=.017)
    return s, s.clipes_quad('pata', peso=1.6, tcor=.63, tand=1.23, rit=dict(golpe1=.80, golpe2=1.13) if nv else {}), {}
@bicho('javali', 'javali_sela')
def javali(n):
    s = Fera(n); se = n == 'javali_sela'; cor = '#3d322a'
    g = s.quad(.92, .80, .92, (.225, .33), (.21, .25), (.175, .23), (.30, 2, .235, .185), None, (.095, .058, .036), (.140, .066, .034), [(.05, -.10, .022), (.07, -.22, .016), (.06, -.32, .022)], pe='fenda', cor=cor, tufo=.018, cernelha=.17, lx=(.13, .12))
    q = s.cabeca(30, 1.30); g.elip(q(0, .04, .01), (.115, .15, .13), osso='cabeca'); g.cap(q(0, .12, .0), q(0, .37, -.045), .088, .050, osso='cabeca'); [g.elip(q(x * .085, .07, -.05), (.05, .09, .06), osso='cabeca') for x in (1, -1)]; [g.cap(q(x * .045, .17, .055), q(x * .09, .08, .075), .022, .026, osso='cabeca') for x in (1, -1)]
    s.queixo(.05, -.09, .32, -.11); g.cap(q(0, .06, -.11), q(0, .32, -.108), .052, .034, osso='mandibula'); na = s.g('nariz', 'couro', '#5a3a34', .004, .006, 90, sujo=.4); na.elip(q(0, .405, -.048), (.056, .022, .050), osso='cabeca'); [na.elip(q(x * .022, .428, -.046), (.011, .014, .015), osso='cabeca', corta=True) for x in (1, -1)]
    s.olho(.070, .165, .042, .0105, '#ff5a2a'); orelha(s, .085, .0, .10, .13, .046, abre=.6, tras=.15); o = s.g('dente', 'osso', '#d2c6a4', 0, .0065, 160, dir=(0, 0, 1), sujo=.3)
    for sd, l in LADOS: s.fio(o, [s.q(sd * .045, .30, -.085), s.q(sd * .095, .335, -.06), s.q(sd * .125, .345, .02), s.q(sd * .115, .32, .105)], .020 * s.e, .003, 'mandibula'); s.fio(o, [s.q(sd * .045, .24, -.045), s.q(sd * .085, .26, -.05), s.q(sd * .105, .265, -.005)], .015 * s.e, .003, 'cabeca')
    juba(s, lambda P: np.maximum(np.abs(P[:, 0]) - .085, np.maximum(np.maximum(-.95 - P[:, 1], P[:, 1] - .32), .80 - P[:, 2])), '#1a1613', .15, 520, dir=(0, .55, 1), res=.012); g.pinta = mancha(cor, (pes_(s, .32), '#171310'), (barriga(s, .55), '#5a4a3c'))
    if se: s.sela(.02, .15, '#7a5a22'); s.cabresto(.10, .27)
    else: [s.fio(s.g('flecha', 'madeira', '#6b4a2c', 0, .006, 40), [(.12, .0 + .12 * i, .80), (.30 + .05 * i, .10 + .16 * i, 1.10)], .009, .009, 'coluna') for i in range(2)]; [s.folha(s.g('pena', 'pano', '#8a2a22', 0, .006, 30), (.255 + .05 * i, .075 + .16 * i, 1.03), (.31 + .05 * i, .105 + .16 * i, 1.12), .025, (0, 1, 0), 'coluna', .004) for i in range(2)]
    return s, s.clipes_quad('chifre', peso=1.2, tcor=.50), {}
# ================================================================ bois, cavalos, cervos, cabras, capivara
def boi(s, e, cor, chif, g_mat='cabelo', tufo=.008, chifre='#8d7c60', leve=False):
    g = s.quad(1.36 * e, 1.26 * e, 1.34 * e, (.33 * e, .44 * e), (.32 * e, .38 * e), (.27 * e, .34 * e), (.46 * e, 6, .29 * e, .20 * e), None, (.150 * e, .088 * e, .058 * e), (.200 * e, .105 * e, .056 * e), [(.05 * e, -.22 * e, .030 * e), (.06 * e, -.55 * e, .020 * e), (.05 * e, -.72 * e, .050 * e), (.05 * e, -.86 * e, .012 * e)], pe='fenda', mat=g_mat, cor=cor, tufo=tufo, cernelha=(.20 if not leve else .05) * e, lx=(.20 * e, .18 * e), k=.06, res=.0155, alvo=2100)
    q = s.cabeca(38, 1.55 * e); g.elip(q(0, .03, .01), (.125, .13, .125), osso='cabeca'); g.cap(q(0, .10, .0), q(0, .34, -.03), .092, .066, osso='cabeca'); [g.cap(q(x * .055, .10, -.04), q(x * .03, .31, -.055), .058, .044, osso='cabeca') for x in (1, -1)]; [g.cap(q(x * .055, .14, .055), q(x * .105, .05, .065), .028, .032, osso='cabeca') for x in (1, -1)]; g.cap(q(-.10, -.02, .10), q(.10, -.02, .10), .055, osso='cabeca')
    s.queixo(.05, -.09, .30, -.11); g.cap(q(0, .06, -.105), q(0, .30, -.105), .050, .042, osso='mandibula'); na = s.g('nariz', 'couro', '#2a1f1b', .006, .007, 110, sujo=.3); na.elip(q(0, .385, -.030), (.066, .036, .048), osso='cabeca'); [na.elip(q(x * .034, .418, -.022), (.014, .018, .016), osso='cabeca', corta=True) for x in (1, -1)]
    orelha(s, .115, .0, .055, .155, .046, abre=1.2, tras=.25, cai=.75); chif and galhada(s, chif, .042 * s.e, .004, cor=chifre); return g, q
@bicho('touro', 'touro_sela', 'touro_bronze', 'vaca')
def touro(n):
    s = Fera(n); se = n == 'touro_sela'; br = n == 'touro_bronze'; va = n == 'vaca'; e = dict(touro=1.12, touro_sela=.98, touro_bronze=1.05, vaca=.92)[n]
    ch = [(.10, -.02, .11), (.21, -.02, .13), (.30, .04, .17), (.33, .13, .25), (.30, .19, .34)] if not va else [(.09, -.02, .11), (.16, .0, .14), (.20, .05, .19)]
    if br:   # touro de bronze: autômato de chapas com fornalha dentro
        g, q = boi(s, e, '#7d5a2c', ch, 'ouro', 0., '#c9a45a'); g.gasto = .9; g.sujo = .8; s.olho(.092, .165, .045, .016, '#ff7a1a', False); f = s.pele(); ju = lambda P: sst(.010, .003, np.minimum.reduce([np.abs(P[:, 1] + .62), np.abs(P[:, 1] + .22), np.abs(P[:, 1] - .20), np.abs(P[:, 1] - .58), np.abs(P[:, 2] - .92) + (P[:, 1] > .9) + (P[:, 1] < -.95)])); g.desloca = lambda P: -.012 * ju(P); g.pinta = mancha('#7d5a2c', (ju, '#1f150c'), (lambda P: .6 * sst(.1, .6, ruido(P * 4, 9)), '#3f6a58')); g.tinge = .0
        rb = s.g('rebite', 'ouro', '#d0a458', 0, .007, 300); W = s.peso()
        for y in (-.67, -.57, -.27, -.17, .15, .25, .53, .63):
            for a in np.linspace(-.9, .9, 7):
                x = S(a * 1.5); o_ = V3(0, y, .98 * e); d_ = V3(S(a * 1.7), 0, C(a * 1.7)); t = np.linspace(0, .8, 200); k = np.argmax(f(o_ + t[:, None] * d_) > 0); p = o_ + t[k] * d_; w = W(p[None]); rb.elip(p, (.017,) * 3, osso=max(w, key=lambda q: w[q][0]))
        lz = s.g('luz'); [lz.elip((x * .335 * e, -.42 + .09 * i, .95 * e), (.03, .018, .10), osso='peito') for x in (1, -1) for i in range(4)]; lz.alvo += 160; crista(s, 6, -.72, .5, .22, .035, '#b98d3c', mat='ouro'); s.sela(.05, .18, '#2a2f5a', alto=.01); return s, s.clipes_quad('chifre', peso=1.8, tcor=.73, tand=1.43, rit=dict(golpe1=.87, golpe2=1.20)), {}
    cor = '#2e2420' if n == 'touro' else '#5a3a26' if se else '#cbbfa8'; g, q = boi(s, e, cor, ch, tufo=.014 if n == 'touro' else .005, chifre='#3a3029' if n == 'touro' else '#a8967a', leve=va); s.olho(.092, .165, .045, .0125, '#ff3a1a' if n == 'touro' else '#3a2414', True)
    if n == 'touro':
        juba(s, lambda P: np.maximum(np.linalg.norm((P - V3(0, -.72 * e, 1.40 * e)) / (1.1, 1.15, 1.), axis=1) - .58, P[:, 1] + .28), '#17110f', .13, 800, res=.018); g.pinta = mancha(cor, (barriga(s, .5), '#4a3a30'), (pes_(s, .4), '#151110')); crista(s, 7, -.55, .6, .20, .030, '#5a4c3e', alt=.4); f = s.g('argola', 'ferro', '#6a5a44', 0, .006, 90); f.toro(q(0, .372, -.082), .045, .009, R=rot(20), osso='cabeca')
        co = s.g('corrente', 'ferro', '#4a4440', 0, .008, 260, gasto=1.); pf = s.pele(); casca(co, lambda P: pf(P) - .05, lambda P: np.abs((P[:, 1] + .98 * e) * .9 - (P[:, 2] - 1.15 * e) * .3) - .045, ((-.6, -1.6, .5), (.6, -.6, 1.9)), t=.012, borda=.014, alto=.008, osso=s.peso('pescoco', 'peito'), cheia=True)
        for i in range(6): co.toro((.02 * (i % 2), -1.10 * e + .01 * i, .92 * e - .075 * i), .042, .011, R=rot(90 if i % 2 else 0, 90, 0), osso='peito', achata=(1.3, .75))
    elif va: g.pinta = mancha(cor, (lambda P: sst(.05, .12, ruido(P * 2.1, 14) + .15 * ruido(P * 7, 4)), '#3a2219'), (lambda P: sst(.03, .0, np.linalg.norm(P - q(0, .36, -.05), axis=1) - .09), '#a8867a')); u = s.g('ubre', 'pele', '#b08a7c', .02, .010, 120); u.elip((0, .50 * e, .62 * e), (.13, .16, .11), osso='quadril'); [u.cap((x * .06, .50 * e + y * .06, .56 * e), (x * .07, .50 * e + y * .07, .48 * e), .017, .013, osso='quadril') for x in (1, -1) for y in (1, -1)]; so = s.g('metal', 'ferro', '#8d7440', 0, .007, 120); so.cap((0, -1.02 * e, .82 * e), (0, -1.02 * e, .74 * e), .035, .055, osso='pescoco'); s.fio(s.g('couro', 'couro', '#5a3a24', 0, .0085, 90), [V3(S(a) * .23, -.93 * e - C(a) * .06, 1.08 * e - C(a) * .24) for a in np.linspace(-3.0, 3.0, 13)], .014, .014, 'pescoco')
    else: g.pinta = mancha(cor, (barriga(s, .5), '#8a6446'), (lambda P: sst(.05, -.02, np.abs(P[:, 0]) - .035) * (np.linalg.norm(P - q(0, .2, .06), axis=1) < .3), '#cdb898')); s.sela(.05, .18, '#6a2a22'); s.cabresto(.13, .29)
    return s, s.clipes_quad('chifre', peso=1.7, tcor=.73, tand=1.43, rit=dict(golpe1=.87, golpe2=1.20)), {}
def equino(s, e, cor, crin, cab_cor=None, mat='cabelo'):
    g = s.quad(1.46 * e, 1.44 * e, 1.20 * e, (.235 * e, .34 * e), (.235 * e, .29 * e), (.240 * e, .29 * e), (.74 * e, 48, .22 * e, .115 * e), None, (.115 * e, .062 * e, .043 * e), (.185 * e, .088 * e, .044 * e), [(.10 * e, -.06 * e, .05 * e), (.16 * e, -.30 * e, .05 * e)], pe='casco', mat=mat, cor=cor, tufo=.0, cernelha=.05 * e, lx=(.145 * e, .135 * e), k=.05, kb=.8, res=.0145, alvo=2000)
    q = s.cabeca(46, 1.42 * e); g.elip(q(0, .02, .0), (.082, .11, .105), osso='cabeca'); g.cap(q(0, .06, .01), q(0, .36, -.025), .080, .050, osso='cabeca'); [g.elip(q(x * .040, .06, -.075), (.038, .085, .070), osso='cabeca') for x in (1, -1)]; g.elip(q(0, .385, -.045), (.052, .050, .056), osso='cabeca'); [g.cap(q(x * .048, .13, .050), q(x * .070, .05, .055), .018, .022, osso='cabeca') for x in (1, -1)]
    s.queixo(.08, -.10, .36, -.10); g.cap(q(0, .08, -.115), q(0, .36, -.098), .036, .030, osso='mandibula'); na = s.g('nariz', 'couro', '#1c1614', .004, .006, 60, sujo=.2); [na.elip(q(x * .034, .425, -.030), (.015, .013, .020), osso='cabeca') for x in (1, -1)]; orelha(s, .046, -.03, .095, .12, .032, abre=.22, tras=-.15)
    a, b = np.array(s.O['pescoco'][1]), s.H; cr = juba(s, lambda P: np.maximum(np.abs(P[:, 0] - .02) - .055, np.maximum(-((P - a) @ (b - a)) / ((b - a) @ (b - a)) - .02, (P - b) @ (b - a) / np.linalg.norm(b - a) - .10)) + .09 * sst(.10, -.05, (P - a) @ np.array((0, S(math.radians(48)), C(math.radians(48))))), crin, .11 * e, 420, dir=(.35, .75, -.6), res=.014, osso=s.peso('pescoco', 'pescoco2', 'cabeca', 'peito')); s.fio(cr, [q(0, -.02, .11), q(.02, .08, .095), q(.02, .15, .062)], .032 * e, .012, 'cabeca')
    c = s.rabo[-1]; cr2 = s.g('juba'); s.osso('cauda2', 'cauda1', c, c + V3(0, .10, -.38) * e); s.osso('cauda3', 'cauda2', c + V3(0, .10, -.38) * e, c + V3(0, .10, -.78) * e); s.caudas += ['cauda2', 'cauda3']
    pts = [s.rabo[1] + (0, 0, .02), c, c + V3(0, .10, -.38) * e, c + V3(0, .10, -.72) * e, c + V3(0, .08, -.86) * e]; [cr2.cap(p, r, x, y, osso=o) for p, r, x, y, o in zip(pts, pts[1:], (.06 * e, .075 * e, .085 * e, .06 * e), (.075 * e, .085 * e, .06 * e, .02), ('cauda1', 'cauda2', 'cauda3', 'cauda3'))]; cr2.k = .02; cr2.tufo = (.035, None); cr2.alvo += 260; return g, q
@bicho('cavalo', 'cavalo_guerra', 'cavalo_negro')
def cavalo(n):
    s = Fera(n); ne = n == 'cavalo_negro'; gu = n == 'cavalo_guerra'; cor = '#1a1717' if ne else '#4a3f3a' if gu else '#6b4226'; g, q = equino(s, 1., cor, '#0d0b0b' if ne else '#191310'); s.olho(.066, .125, .030, .0135, '#ff4a2a' if ne else '#2a1810'); g.pinta = mancha(cor, (pes_(s, .42), '#120e0c' if not gu else '#1f1a18'), (lambda P: (0 if ne else 1) * sst(.03, -.01, np.abs(P[:, 0]) - .026) * sst(.33, .27, np.linalg.norm(P - q(0, .2, .06), axis=1)), '#cdbfa8'), (lambda P: .35 * sst(.0, .6, ruido(P * 3, 5)), '#2a1a12' if not ne else '#0e0c0d'))
    if gu:   # cavalo encouraçado
        f = s.pele(); a = s.g('placa', 'aco', '#7d858e', 0, .0095, 900, gasto=1., sujo=.6); a.tinge = .45; W = s.peso(); a.decos = []; yf = -.60
        casca(a, lambda P: f(P) - .040, lambda P: np.maximum(np.maximum(P[:, 1] - yf + .02 + .25 * (P[:, 2] - 1.1), .82 - P[:, 2] - .06 * np.cos(P[:, 0] * 26)), P[:, 2] - 1.46), ((-.5, -1.2, .7), (.5, -.35, 1.55)), t=.010, borda=.02, alto=.008, osso=s.peso('peito', 'pescoco'), cheia=True)
        for i in range(5): t = (i + .5) / 5; A, B = np.array(s.O['pescoco'][1]), s.H; u = (B - A) / np.linalg.norm(B - A); c0 = A + (B - A) * t; casca(a, lambda P, i=i: f(P) - .026 - .004 * (i % 2), lambda P, c0=c0: np.maximum(np.abs((P - c0) @ u) - .085, -((P - c0) @ np.array((0, u[2], -u[1])) * 1.) * -1 + .02), (c0 - .4, c0 + .4), t=.008, borda=.012, alto=.006, osso=s.peso('pescoco', 'pescoco2'), cheia=True, cor='#69717a' if i % 2 else None)
        casca(a, lambda P: f(P) - .018, lambda P: (lambda k: np.maximum(np.maximum(.03 - k[:, 1], k[:, 1] - .36), np.maximum(.0 - k[:, 2] + .0, np.hypot((np.abs(k[:, 0]) - .066) / 1., (k[:, 1] - .125) / 1.) * -1 + .034)))((P - s.H) @ np.linalg.inv(s.B).T), (s.H - .8, s.H + .5), t=.008, borda=.010, alto=.006, osso='cabeca', cheia=True); a.cap(q(0, .16, .07), q(0, .22, .26), .022, .003, osso='cabeca')
        casca(a, lambda P: f(P) - .034, lambda P: np.maximum(np.maximum(.44 - P[:, 1], .92 - P[:, 2] - .05 * np.cos(P[:, 1] * 24)), np.hypot(P[:, 0], P[:, 2] - 1.20) * -1 + .02) + 9 * (P[:, 1] > .98), ((-.5, .3, .8), (.5, 1.05, 1.65)), t=.010, borda=.02, alto=.008, osso=s.peso('quadril', 'cauda0'), cheia=True)
    s.sela(.02, .17, '#23365a' if gu else '#2a2224' if ne else '#7a2a22', cor2='#b98d3c' if not ne else '#a8322a'); not gu and s.cabresto(.11, .33)
    return s, s.clipes_quad('coice', peso=1.1, tcor=.53, tand=1.10, rab=.7), {}
@bicho('cervo', 'cervo_sela')
def cervo(n):
    s = Fera(n); se = n == 'cervo_sela'; e = 1.22 if se else 1.; cor = '#6f4e33'
    g = s.quad(1.12 * e, 1.14 * e, .92 * e, (.165 * e, .245 * e), (.165 * e, .20 * e), (.165 * e, .21 * e), (.56 * e, 58, .135 * e, .080 * e), None, (.080 * e, .044 * e, .030 * e), (.135 * e, .060 * e, .031 * e), [(.05 * e, -.05 * e, .034 * e), (.08 * e, -.15 * e, .02 * e)], pe='fenda', cor=cor, tufo=.006, lx=(.10 * e, .10 * e), k=.04, kb=.8, res=.0125, alvo=1700)
    q = s.cabeca(24, 1.12 * e); g.elip(q(0, .03, .01), (.080, .10, .085), osso='cabeca'); g.cap(q(0, .08, .0), q(0, .28, -.025), .062, .036, osso='cabeca'); [g.cap(q(x * .040, .12, .045), q(x * .066, .05, .05), .018, .022, osso='cabeca') for x in (1, -1)]; s.queixo(.05, -.06, .25, -.07); g.cap(q(0, .05, -.065), q(0, .25, -.066), .032, .022, osso='mandibula'); s.g('nariz', 'couro', '#17120f', .004, .006, 40, sujo=.1).elip(q(0, .312, -.018), (.026, .018, .022), osso='cabeca'); s.olho(.062, .105, .025, .0135, '#ffd27a' if not se else '#2a1810'); orelha(s, .070, -.02, .050, .16, .044, abre=1.0, tras=.3, cai=.4)
    galhada(s, [(.035, -.01, .085), (.07, -.05, .17), (.17, -.10, .28), (.26, -.09, .42), (.27, -.02, .58), (.22, .04, .70)], .022 * e, .005, [(1, (.1, .9, .5), .20), (2, (.2, .8, .7), .24), (3, (.4, .7, .7), .24), (4, (.7, .1, .7), .16)], '#8d7657')
    juba(s, lambda P: np.maximum(np.linalg.norm((P - V3(0, -.68 * e, 1.02 * e)) / (1., .9, 1.3), axis=1) - .24 * e, P[:, 1] + .48 * e), '#a48a68', .07, 420, dir=(0, .2, -1)); g.pinta = mancha(cor, (barriga(s, .55), '#b79f7c'), (lambda P: sst(.020, .012, celulas(P, .115, 6)[2] if False else np.linalg.norm((P / .115) % 1 - .5 + .25 * np.stack([ruido(np.floor(P / .115) * 3.7, k) for k in (1, 2, 3)], 1), axis=1) * .115 - .004) * (P[:, 2] > .86 * e) * (P[:, 1] > -.35 * e), '#d8c6a2'), (pes_(s, .35), '#3a281c'))
    mu = s.g('musgo', 'planta', '#4c6a2c', .02, .010, 120); [mu.elip((s.r.uniform(-.07, .07), y, corpo_em(s, (0, y)) - .0), (.07, .08, .03), osso='coluna') for y in (-.25, -.05, .15)] if not se else None
    if se: s.sela(.02, .15, '#2f4a3a'); s.cabresto(.09, .22)
    return s, s.clipes_quad('chifre', tcor=.55, cor_=1.1, rab=.5), {}
@bicho('cabra')
def cabra(n):
    s = Fera(n); cor = '#b7a68c'; g = s.quad(.70, .72, .62, (.135, .185), (.150, .18), (.125, .155), (.30, 46, .110, .072), None, (.056, .035, .025), (.090, .044, .025), [(.05, .05, .022), (.09, .09, .016)], pe='fenda', cor=cor, tufo=.014, lx=(.085, .085), k=.032, res=.0095, alvo=1300)
    q = s.cabeca(30, .92); g.elip(q(0, .03, .01), (.070, .085, .078), osso='cabeca'); g.cap(q(0, .07, .0), q(0, .225, -.03), .056, .036, osso='cabeca'); s.queixo(.05, -.06, .20, -.07); g.cap(q(0, .05, -.062), q(0, .20, -.068), .032, .024, osso='mandibula'); s.fio(s.g('juba', 'cabelo', '#7a6a54', .008, .009, 80, dir=(0, 0, 1)), [q(0, .17, -.08), q(0, .16, -.14), q(0, .13, -.21)], .026, .005, 'mandibula'); s.g('nariz', 'couro', '#3a2a26', .004, .006, 30, sujo=.1).elip(q(0, .255, -.025), (.022, .014, .018), osso='cabeca'); s.olho(.058, .09, .022, .0115, '#e8b84a'); orelha(s, .064, -.01, .035, .13, .032, abre=1.2, tras=.1, cai=1.2); galhada(s, [(.028, .0, .08), (.045, -.05, .16), (.07, -.13, .19), (.10, -.19, .15), (.12, -.20, .08)], .019, .004, cor='#6f604c')
    g.pinta = mancha(cor, (lambda P: sst(.0, .15, ruido(P * 3.4, 21) + (P[:, 1] < -.30) * .35), '#5a4636'), (pes_(s, .2), '#3f3128')); return s, s.clipes_quad('chifre', tcor=.45, tand=.85), {}
@bicho('capivara')
def capivara(n):
    s = Fera(n); cor = '#6e4a2c'; e = 1.5; g = s.quad(.66 * e, .70 * e, .74 * e, (.20 * e, .25 * e), (.225 * e, .26 * e), (.21 * e, .25 * e), (.22 * e, 24, .175 * e, .150 * e), None, (.085 * e, .062 * e, .045 * e), (.125 * e, .070 * e, .044 * e), [(.02 * e, -.03, .04), (.03 * e, -.05, .02)], cor=cor, tufo=.018, lx=(.125 * e, .125 * e), k=.055, res=.0145, alvo=1800)
    q = s.cabeca(10, 1.10 * e); g.elip(q(0, .05, .01), (.110, .14, .120), osso='cabeca'); g.cap(q(0, .12, .015), q(0, .27, .0), .100, .078, osso='cabeca'); g.elip(q(0, .295, -.02), (.080, .052, .088), osso='cabeca'); s.queixo(.05, -.08, .25, -.10); g.cap(q(0, .06, -.095), q(0, .25, -.105), .060, .044, osso='mandibula'); na = s.g('nariz', 'couro', '#2a1c16', .004, .007, 60, sujo=.2); [na.elip(q(x * .030, .345, .022), (.017, .014, .016), osso='cabeca') for x in (1, -1)]; s.olho(.095, .115, .075, .0135, '#2a1810'); orelha(s, .080, -.02, .115, .055, .034, abre=.4, tras=.1); s.dentes([(.013, .325, -.085)], (.045,), .014, 'cabeca')
    g.pinta = mancha(cor, (dorso(s, .95), '#4a2f1d'), (barriga(s, .5), '#94714a'), (pes_(s, .2), '#33221a')); s.sela(.02, .17, '#7a5a22'); c = s.g('couro'); z = s.assento
    for sd in (1, -1): c.caixa((sd * .40, .30, z - .22), (.10, .19, .15), .03, osso='quadril'); c.caixa((sd * .41, .30, z - .09), (.11, .20, .035), .02, osso='quadril', cor='#6e4a2c')
    c.alvo += 260; s.cabresto(.10, .25); return s, s.clipes_quad('mordida', peso=1.3, tcor=.50, tand=.95), {}
# ================================================================ tatu, jacaré, sapo
@bicho('tatu', 'tatu_sela')
def tatu(n):
    s = Fera(n); se = n == 'tatu_sela'; e = 1.42; cor = '#7a6248'; g = s.quad(.56 * e, .60 * e, .70 * e, (.22 * e, .24 * e), (.265 * e, .27 * e), (.23 * e, .25 * e), (.22 * e, -4, .130 * e, .095 * e), None, (.080 * e, .062 * e, .050 * e), (.105 * e, .068 * e, .050 * e), [(.10 * e, -.12 * e, .075 * e), (.26 * e, -.25 * e, .060 * e), (.44 * e, -.32 * e, .042 * e), (.62 * e, -.30 * e, .022 * e), (.76 * e, -.25 * e, .008)], mat='couro', cor='#5f4a3a', lx=(.155 * e, .155 * e), k=.05, res=.0145, alvo=1200, casco='#cdbb94')
    q = s.cabeca(24, 1.10 * e); g.elip(q(0, .04, .0), (.085, .12, .085), osso='cabeca'); g.cap(q(0, .10, -.01), q(0, .36, -.05), .062, .024, osso='cabeca'); s.queixo(.05, -.05, .30, -.08); g.cap(q(0, .06, -.06), q(0, .31, -.075), .034, .014, osso='mandibula'); s.olho(.066, .11, .02, .0105, '#ff9a3a'); orelha(s, .058, -.03, .06, .085, .026, abre=.35, tras=.4)
    f = s.pele(); c = s.g('casco', 'osso', '#8a6f4e', 0, .0125, 2300, dir=(0, 0, 1), sujo=.7, gasto=1.); c.tinge = .25; yy = lambda P: P[:, 1]; Wq = s.peso('quadril', 'coluna', 'peito')
    def ban(P): y = P[:, 1]; m = (y > -.26 * e) & (y < .26 * e); w = .075 * e; u = (y / w) % 1; return np.where(m, .026 * u ** .7 * sst(1., .74, u) + .004, .026)
    def esc_(P): a = np.arctan2(P[:, 0], P[:, 2] - .30 * e); u, v = a * .30 * e / .058, P[:, 1] / .050; r = np.floor(v); x = np.abs((u + .5 * (r % 2)) % 1 - .5); y = np.abs(v % 1 - .5); return .007 * sst(.5, .30, np.maximum(x, y))
    c.desloca = lambda P: ban(P) + esc_(P); casca(c, lambda P: f(P) - .035, lambda P: np.maximum(np.maximum(.30 * e - P[:, 2] + .05 * np.cos(P[:, 1] * 8.5 / e), P[:, 1] - .60 * e), -.58 * e - P[:, 1] + .22 * np.abs(P[:, 0])), ((-.75, -.95, .3), (.75, .95, 1.4)), t=.020, borda=.03, alto=.012, osso=Wq, cheia=True)
    el = s.g('casco'); casca(el, lambda P: f(P) - .014, lambda P: (lambda k: np.maximum(np.maximum(-.05 - k[:, 1], k[:, 1] - .24 + 1.2 * np.abs(k[:, 0])), .018 - k[:, 2]))((P - s.H) @ np.linalg.inv(s.B).T), (s.H - .5, s.H + .4), t=.010, borda=.012, alto=.007, osso='cabeca', cheia=True)
    for i, b in enumerate(s.caudas[:4]): A, B = np.array(s.O[b][1]), np.array(s.O[b][2]); [el.toro(A + (B - A) * t, (.072 - .013 * i - .006 * t) * e, .014, R=np.array(Vector(B - A).to_track_quat('Z', 'Y').to_matrix()), osso=b) for t in (.15, .5, .85)]
    if not se: crista(s, 6, -.45 * e, .45 * e, .22, .034, '#a8926a', alt=.0, g='casco')
    else: s.sela(.0, .19, '#2f4a5a', alto=.055); s.cabresto(.10, .22)
    return s, s.clipes_quad('pata', peso=1.6, tcor=.45, tand=.85, cor_=.85, rab=.8), {}
@bicho('jacare', 'jacare_sela')
def jacare(n):
    s = Fera(n); se = n == 'jacare_sela'; cor = '#4a4a2e'; g = s.quad(.52, .52, 1.36, (.27, .20), (.33, .22), (.26, .19), (.26, -6, .205, .180), None, (.080, .060, .050), (.105, .065, .050), [(.20, -.10, .170), (.52, -.20, .135), (.86, -.27, .100), (1.20, -.30, .062), (1.52, -.28, .012)], mat='couro', cor=cor, lx=(.26, .25), k=.055, res=.0150, alvo=1700, abre=.35, joelho=.05, casco='#17130f')
    q = s.cabeca(2, 1.25); g.elip(q(0, .06, .0), (.150, .16, .085), osso='cabeca'); g.cap(q(.05, .15, -.012), q(.028, .62, -.030), .062, .036, osso='cabeca'); g.cap(q(-.05, .15, -.012), q(-.028, .62, -.030), .062, .036, osso='cabeca'); g.elip(q(0, .64, -.010), (.058, .045, .042), osso='cabeca'); [g.elip(q(x * .075, .12, .072), (.040, .060, .040), osso='cabeca') for x in (1, -1)]; s.queixo(.02, -.07, .55, -.09); [g.cap(q(x * .07, .02, -.080), q(x * .024, .60, -.085), .052, .028, osso='mandibula') for x in (1, -1)]; s.g('boca', 'pele', '#6a2a22', .01, .008, 90).cap(q(0, .10, -.058), q(0, .56, -.066), .052, .026, osso='mandibula', amassa=(1, 1, .3))
    s.olho(.100, .135, .085, .0145, '#d8ff3a'); y = np.linspace(.58, .16, 9); s.dentes([(.052 + .055 * (.62 - v), v, -.048) for v in y], (.055, .034, .050, .030), .0105, 'cabeca'); s.dentes([(.046 + .055 * (.62 - v), v + .02, -.066) for v in y[:8]], (.046, .030), .009, 'mandibula', dz=(0, 0, 1))
    def esc_(P): c, i, a = celulas(P * (1, 1, 1), .055, 9); return .010 * sst(.0, .012, c) * sst(.22, .42, P[:, 2]) + .004 * sst(.0, .008, c)
    g.desloca = esc_; g.pinta = mancha(cor, (barriga(s, .50, .08), '#9a8f62'), (lambda P: .8 * sst(.1, .4, np.sin(P[:, 1] * 11 + 2 * ruido(P * 4, 3)) * sst(.3, .5, P[:, 2])), '#23241a'), (lambda P: .5 * sst(.1, .6, ruido(P * 5, 12)), '#5a6a34'))
    f = s.pele(); o = s.g('espinho', 'osso', '#3a3a26', .004, .0095, 0, dir=(0, 1, 0), sujo=.6); W = s.peso()
    for yv in np.arange(-.72, 1.95, .115):
        for x in ((-.10, 0, .10) if yv < .75 else (-.045, .045) if yv < 1.45 else (0,)):
            if se and -.35 < yv < .50: continue
            z = corpo_em(s, (x * (1 if yv < .5 else .8), yv), 1.2); p = V3(x * (1 if yv < .5 else .8), yv, z); w = W(p[None]); b = max(w, key=lambda t: w[t][0]); o.cap(p - (0, .035, .012), p + (0, .045, .055 if x or yv > .75 else .04), .032, .006, osso=b, amassa=(.6, 1, 1)); o.alvo += 16
    if se: s.sela(.05, .19, '#2a5a4a'); s.cabresto(.12, .42)
    A, cl = s.clipes_quad('mordida', peso=1.5, tcor=.50, tand=1.0, cor_=1.35, rab=2.0, desc=.10); return s, (A, cl), {}
@bicho('sapo', 'sapo_sela')
def sapo(n):
    s = Fera(n); se = n == 'sapo_sela'; cor = '#4d5a2a'; g = s.quad(.62, .46, .74, (.36, .30), (.42, .30), (.32, .23), (.10, 12, .30, .30), None, (.105, .078, .060), (.150, .095, .062), [], mat='pele', cor=cor, lx=(.32, .34), k=.07, res=.0165, alvo=2300, abre=.22, joelho=.35, casco='#2a2416', desce=.02)
    q = s.cabeca(4, 1.); g.elip(q(0, .10, .04), (.36, .26, .20), osso='cabeca'); g.elip(q(0, .26, .01), (.28, .15, .12), osso='cabeca'); [g.elip(q(x * .20, .10, .20), (.095, .10, .095), osso='cabeca') for x in (1, -1)]; s.queixo(.0, -.09, .34, -.13); g.elip(q(0, .14, -.115), (.33, .24, .085), osso='mandibula'); g.elip(q(0, .27, -.045), (.40, .24, .017), osso='cabeca', corta=True); s.g('boca', 'pele', '#7a2a2a', .01, .010, 90).elip(q(0, .17, -.048), (.28, .20, .020), osso='mandibula'); lz = s.g('luz', 'luz', '#ffc83a', 0, .008, 90); pu = s.g('nariz', 'couro', '#0d0b08', 0, .006, 50, sujo=.0)
    for x in (1, -1): lz.elip(q(x * .235, .145, .215), (.062, .062, .062), osso='cabeca'); pu.elip(q(x * .272, .180, .222), (.030, .032, .014), osso='cabeca')
    f = s.pele(); ve = s.g('verruga', 'pele', '#6d7a34', .012, .010, 520, sujo=.4); W = s.peso(); br = s.g('luz'); 
    for i in range(46): x, y = s.r.uniform(-.33, .33), s.r.uniform(-.55, .52); z = corpo_em(s, (x, y), 1.3); p = V3(x, y, z); w = W(p[None]); b = max(w, key=lambda t: w[t][0]); r = s.r.uniform(.018, .045); (0 if se and abs(y) < .35 and abs(x) < .3 else ve.elip(p, (r, r, r * .8), osso=b, cor='#7f8a3c' if i % 3 else '#a89a4a'))
    g.pinta = mancha(cor, (barriga(s, .48, .10), '#a89a6a'), (lambda P: .85 * sst(.12, .3, ruido(P * 3.6, 23)), '#26301a'), (lambda P: .5 * sst(.2, .5, ruido(P * 8, 5)), '#7a7a34'))
    if se: s.sela(-.02, .19, '#7a2a5a')
    else:
        co = s.g('cogu', 'pele', '#a8502a', .006, .010, 420, sujo=.3)
        for x, y, e in ((.10, .12, 1.2), (-.12, .20, .9), (.0, -.05, 1.), (.18, -.08, .7), (-.16, .0, .75)): z = corpo_em(s, (x, y), 1.3); w = W(V3(x, y, z)[None]); b = max(w, key=lambda t: w[t][0]); co.cap((x, y, z - .02), (x * 1.15, y, z + .10 * e), .022 * e, .016 * e, osso=b, cor='#c8b48a'); co._add(lambda P, c=V3(x * 1.15, y, z + .095 * e), e=e: np.maximum(d_elip(P, c, (.085 * e, .085 * e, .062 * e)), c[2] - .006 - P[:, 2]), ((x * 1.15 - .1 * e, y - .1 * e, z + .06 * e), (x * 1.15 + .1 * e, y + .1 * e, z + .18 * e)), None, b, False); br.elip((x * 1.15 + .03 * e, y - .05 * e, z + .125 * e), (.014 * e,) * 3, osso=b)
    A, cl = s.clipes_quad('mordida', peso=1.2, desc=.04); sn = np.sin; h = s.hs
    def salto(T, alt, comp):   # anda aos pulos
        k = int(round(T * 30)) + 1; t = np.arange(k) / (k - 1); w = np.clip((t - .28) / .52, 0, 1); ar = np.sin(math.pi * w); ch = t < .28; y = np.where(ch, -comp / 2 + comp * t / .28 * .5, 0); ab = sst(0, .28, t) * (1 - sst(.28, .36, t)) + sst(.80, .86, t) * (1 - sst(.88, 1., t)); zc = alt * ar; pi_, gi = {}, {}
        for m in s.M: a = m[0] == 'f'; pi_[m] = np.column_stack((0 * t, np.where(w > 0, (.22 if not a else -.10) * ar, 0), zc * (.8 if a else .75) + (.06 * ar if a else 0))); gi[m] = (55 if not a else 20) * ar
        return A.faz(k, {'raiz': col(0, 0, zc - .10 * ab), 'quadril': col(-13 * np.sin(math.pi * 2 * w) * (w > 0) * 1. - 4 * ab, 0, 0), 'cabeca': col(8 * ar, 0, 0)}, pi_, gi, True)
    cl['andar'] = salto(1.05, .16, .5); cl['correr'] = salto(.63, .38, .9); return s, (A, cl), {}
def fazer(raiz, n):
    limpar(); s, cl, vento = F_[n](n); s.pronto(raiz, cl, vento=vento, **getattr(s, 'sai', {}))
if __name__ == '__main__':
    import subprocess, time
    try: import fauna2
    except ImportError: pass
    F_ = sys.modules.get('fauna', sys.modules['__main__']).F_ | F_; L = sys.argv[2].split(','); L = list(F_) if L == ['todos'] else L; T_ = os.environ.get('TMPDIR', '/tmp')
    if len(L) == 1: fazer(sys.argv[1], L[0]); os._exit(0)
    fila, vivos = list(L), []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, sys.argv[1], n], stdout=open(f'{T_}/fauna_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.3)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{T_}/fauna_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + ' ' + ' | '.join(t.splitlines()[-4:]), round(time.time() - v[1]), 's', flush=True)
