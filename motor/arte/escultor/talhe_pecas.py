"""As peças de vestir no estilo talhado: rosto, cabelos, 18 roupas, 18 calças com bota, 18 elmos, capa e avulsas."""
from faceta import *
def _imp():   # as ferramentas moram no talhe.py, que chama este arquivo
    import sys; m = sys.modules.get('talhe') or sys.modules['__main__']; return m
class _P:
    def __getattr__(s, n): return getattr(_imp(), n)
G = _P(); S_ = math.sin; C_ = math.cos; FS = 'abcdef'
# ================================================================ rosto
LIN = [  # queixo -> alto da cabeça; colunas: centro, junto, meio, maçã, lado, orelha, nuca lateral, nuca
    [(0, -.222, 1.610), (.015, -.220, 1.611), (.028, -.208, 1.617), (.044, -.180, 1.632), (.058, -.150, 1.650), (.062, -.118, 1.662), (.048, -.045, 1.650), (0, -.026, 1.648)],
    [(0, -.243, 1.626), (.015, -.239, 1.627), (.030, -.221, 1.633), (.049, -.188, 1.648), (.066, -.152, 1.668), (.071, -.116, 1.682), (.058, -.038, 1.675), (0, -.014, 1.675)],
    [(0, -.234, 1.644), (.013, -.232, 1.644), (.029, -.221, 1.648), (.051, -.193, 1.662), (.069, -.154, 1.684), (.074, -.116, 1.698), (.064, -.032, 1.695), (0, -.006, 1.696)],
    [(0, -.246, 1.653), (.012, -.243, 1.654), (.026, -.226, 1.659), (.053, -.197, 1.674), (.071, -.156, 1.695), (.076, -.116, 1.708), (.067, -.029, 1.706), (0, -.002, 1.708)],
    [(0, -.241, 1.662), (.012, -.238, 1.662), (.027, -.225, 1.664), (.055, -.200, 1.682), (.072, -.157, 1.702), (.077, -.116, 1.715), (.068, -.028, 1.716), (0, -.001, 1.718)],
    [(0, -.249, 1.671), (.009, -.247, 1.672), (.027, -.227, 1.668), (.057, -.203, 1.690), (.073, -.158, 1.709), (.078, -.116, 1.722), (.069, -.028, 1.726), (0, .000, 1.728)],
    [(0, -.246, 1.685), (.012, -.241, 1.685), (.027, -.230, 1.686), (.059, -.206, 1.700), (.074, -.158, 1.716), (.078, -.116, 1.729), (.070, -.027, 1.736), (0, .001, 1.738)],
    [(0, -.275, 1.693), (.015, -.251, 1.690), (.026, -.234, 1.702), (.061, -.209, 1.712), (.075, -.158, 1.724), (.078, -.116, 1.736), (.070, -.027, 1.746), (0, .001, 1.748)],
    [(0, -.266, 1.712), (.010, -.250, 1.710), (.030, -.234, 1.720), (.061, -.208, 1.724), (.075, -.158, 1.732), (.078, -.116, 1.744), (.071, -.026, 1.756), (0, .002, 1.758)],
    [(0, -.253, 1.733), (.013, -.236, 1.732), (.033, -.229, 1.731), (.056, -.211, 1.734), (.075, -.159, 1.742), (.078, -.116, 1.752), (.071, -.026, 1.768), (0, .002, 1.770)],
    [(0, -.248, 1.749), (.013, -.234, 1.749), (.033, -.229, 1.753), (.056, -.212, 1.750), (.075, -.160, 1.754), (.078, -.115, 1.764), (.071, -.026, 1.782), (0, .001, 1.784)],
    [(0, -.253, 1.762), (.014, -.252, 1.759), (.035, -.247, 1.766), (.059, -.219, 1.764), (.076, -.160, 1.768), (.079, -.114, 1.778), (.070, -.027, 1.798), (0, -.001, 1.800)],
    [(0, -.249, 1.792), (.016, -.247, 1.792), (.037, -.237, 1.792), (.059, -.207, 1.790), (.074, -.153, 1.794), (.076, -.110, 1.800), (.064, -.034, 1.818), (0, -.008, 1.820)],
    [(0, -.226, 1.828), (.016, -.224, 1.828), (.034, -.214, 1.826), (.050, -.187, 1.824), (.060, -.143, 1.826), (.060, -.108, 1.828), (.048, -.050, 1.838), (0, -.030, 1.842)]]
def _planos():   # bochecha, lado e nuca em planos grandes: só os anéis-âncora mandam, o resto fica reto entre eles
    for j in range(3, 8):
        for r0, r1 in ((1, 7), (7, 11), (11, 13)):
            for i in range(r0 + 1, r1): t = (i - r0) / (r1 - r0); LIN[i][j] = tuple(np.array(LIN[r0][j]) * (1 - t) + np.array(LIN[r1][j]) * t)
_planos()
def _cara(s, fora=0., linhas=None, cols=8):   # malha simétrica do rosto; fora = engorda
    L = np.array(LIN if linhas is None else linhas, float); n, m = L.shape[:2]; V = []; idx = {}
    for i in range(n):
        for j in range(m):
            for sd in ((1,) if j in (0, m - 1) else (1, -1)): idx[i, j, sd] = len(V); V.append(L[i, j] * (sd, 1, 1))
    I = lambda i, j, sd: idx[i, j, 1 if j in (0, m - 1) else sd]; F = []
    for sd in (1, -1):
        for i in range(n - 1):
            for j in range(m - 1):
                a, b, c, d = I(i, j, sd), I(i, j + 1, sd), I(i + 1, j + 1, sd), I(i + 1, j, sd); q = [(a, b, c), (a, c, d)] if (i + j) % 2 else [(a, b, d), (b, c, d)]; F += q if sd > 0 else [t[::-1] for t in q]
    return np.array(V), F, I, n, m
def rosto(s):
    pele = G.PELE_; V, F, I, n, m = _cara(s); t, b = len(V), len(V) + 1; V = np.vstack((V, [(0, -.125, 1.858), (0, -.120, 1.640)]))
    for sd in (1, -1):
        for j in range(m - 1): a, c = I(n - 1, j, sd), I(n - 1, j + 1, sd); F += [(a, c, t) if sd > 0 else (c, a, t)]; a, c = I(0, j, sd), I(0, j + 1, sd); F += [(c, a, b) if sd > 0 else (a, c, b)]
    fr = lambda f: (lambda P, fio, N: (lambda w, c: (w * (P[:, 1] < -.19), c))(*f(P, fio, N))); lab = '#8a5446'
    p = pele.com(marcas=[fr(mancha_(lab, [(-.026, 1.665), (-.010, 1.6735), (0, 1.6715), (.010, 1.6735), (.026, 1.665), (.012, 1.6535), (-.012, 1.6535)], .001)), fr(risco('#4a2a26', [(-.026, 1.6645), (0, 1.6625), (.026, 1.6645)], .0022))]); p.tg = 1.
    W = lambda P: (lambda q: {'cabeca': 1 - q, 'mandibula': q})(np.clip(sst(1.668, 1.640, P[:, 2]) * sst(-.14, -.18, P[:, 1]), 0, .85)); s.peca(V, F, p, W, np.tile((.4, 0.), (len(V), 1)), dentro=V3(0, -.125, 1.73), duro=22)
    s.membro([(0, -.082, 1.50), (0, -.090, 1.56), (0, -.108, 1.62), (0, -.120, 1.665)], [(.066, .066), (.058, .060), (.054, .058), (.052, .060)], pele, ['peito', {'peito': .4, 'pescoco': .6}, 'pescoco', {'pescoco': .4, 'cabeca': .6}], 8, FR, irr=0)
    BR, PR, SO = Tinta('#d8d2c8', '#ece6de', '#9a9088', quina=0, faces=.0), Tinta('#1c1512', '#2a201c', '#0e0a0a', quina=0), Tinta('#2e2019', '#4a3428', '#1a120e', quina=.1)
    for sd in (1, -1):
        Q = lambda L, y0, e: [V3(sd * x, y, z) for x, y, z in L] + [V3(sd * x * .98, y + e, z) for x, y, z in L]
        s.casco(Q([(.0165, -.2345, 1.740), (.026, -.2365, 1.7475), (.040, -.2335, 1.7485), (.0535, -.2185, 1.743), (.040, -.2325, 1.7345), (.026, -.2355, 1.7345)], 0, .010), BR, 'cabeca'); s.casco(Q([(.0295, -.2385, 1.7485), (.0415, -.2355, 1.7485), (.0435, -.2340, 1.741), (.0395, -.2355, 1.7345), (.0310, -.2375, 1.7345), (.0275, -.2385, 1.741)], 0, .006), Tinta('#3a5a6a', '#5a8294', '#1a2a34', quina=0), 'cabeca'); s.casco(Q([(.0325, -.2395, 1.745), (.0385, -.2380, 1.745), (.0385, -.2380, 1.738), (.0325, -.2395, 1.738)], 0, .004), PR, 'cabeca')
        s.casco(Q([(.0140, -.2370, 1.7440), (.026, -.2400, 1.7525), (.041, -.2370, 1.7535), (.0570, -.2190, 1.7475), (.041, -.2370, 1.7480), (.026, -.2400, 1.7470)], 0, .008), PR, 'cabeca')
        s.casco(Q([(.012, -.2570, 1.7605), (.016, -.2580, 1.7700), (.040, -.2510, 1.7780), (.062, -.2220, 1.7690), (.040, -.2510, 1.7690)], 0, .008), SO, 'cabeca')
        s.casco([V3(sd * x, y, z) for x, y, z in ((.076, -.128, 1.765), (.092, -.112, 1.775), (.090, -.100, 1.752), (.078, -.122, 1.708), (.084, -.112, 1.715), (.074, -.105, 1.765), (.074, -.112, 1.712), (.095, -.108, 1.762))], pele, 'cabeca')
# ================================================================ cabelos: gomos grandes entalhados
def _cb(k=1.): t = Tinta(np.full(3, .66 * k), np.full(3, .86 * k), np.full(3, .30 * k), quina=.26, faces=.55, traco=.10); return t
def _touca(s, k=.92, fr=1.800, baixo=1.70):
    L = [[(x * 1.10 + (.004 if x else 0), (y + .12) * 1.09 - .12, (z - 1.74) * 1.07 + 1.742) for x, y, z in l] for l in LIN]; P = []
    for i, l in enumerate(L):
        for j, (x, y, z) in enumerate(l):
            if (j <= 3 and LIN[i][j][2] >= 1.788) or (j == 4 and z > 1.757) or (j == 5 and z > 1.775) or (j >= 6 and z > baixo): P += [(x, y, z), (-x, y, z)]
    P += [(0, -.125, 1.888), (.03, -.17, 1.880), (-.03, -.17, 1.880), (.035, -.08, 1.880), (-.035, -.08, 1.880)]; s.casco(P, _cb(k), 'cabeca')
def _gomo(s, Q, w, e, tin, osso='cabeca', up=None, lados=5): Q = np.array(Q, float); n = len(Q); k = np.interp(np.linspace(0, 1, n), (0, .35, .7, 1), (.75, 1, .8, .06)); s.membro(Q, [(w * q, e * q) for q in k], tin, osso, lados, up if up is not None else N0_(Q[n // 2] - s.H), irr=.04)
def cabelo_base(s): _touca(s, .92)
def cabelo_curto(s):
    _touca(s, .85); H = s.H
    for i, (x, L, a) in enumerate(((-.052, .10, -.30), (-.022, .13, -.10), (.012, .14, .08), (.044, .11, .26))): s_ = x; _gomo(s, [H + V3(x, -.108 + abs(x) * .4, .066), H + V3(x * 1.10 + a * .03, -.120 + abs(x) * .4, .118), H + V3(x * 1.1 + a * .08, -.060, .158), H + V3(x + a * .12, .030, .150)], .026, .022, _cb(1.05 if i % 2 else .92))
    for sd in (1, -1):
        for i in range(3): _gomo(s, [H + V3(sd * (.072 - .008 * i), -.090 + .055 * i, .075), H + V3(sd * (.094 - .004 * i), -.050 + .055 * i, .055), H + V3(sd * (.088 - .008 * i), .005 + .050 * i, -.005 - .012 * i)], .028, .014, _cb(.96 if i % 2 else .84))
    for x in (-.045, 0, .045): _gomo(s, [H + V3(x, .060, .120), H + V3(x * 1.2, .128 - abs(x) * .3, .060), H + V3(x * 1.1, .126 - abs(x) * .3, -.035)], .030, .016, _cb(.90))
def cabelo_longo(s):
    _touca(s, .85, baixo=1.68); H = s.H; W = lambda P: (lambda t: {'cabeca': 1 - t, 'peito': t})(sst(1.66, 1.52, P[:, 2]) * .7)
    for sd in (1, -1):
        for i, (y, L, w) in enumerate(((-.080, .24, .024), (-.030, .30, .030), (.025, .34, .032), (.075, .35, .032))): x = .078 - .012 * max(0, i - 1) ; _gomo(s, [H + V3(sd * x * .55, y * .8 - .01, .118), H + V3(sd * (x + .022), y, .040), H + V3(sd * (x + .030), y + .012, -.070), H + V3(sd * (x + .020 + .02 * (i == 0)), y + .015, -.070 - L * .55), H + V3(sd * (x + .005), y + .005, .02 - L)], w, .016, _cb((.95, .82, 1.0, .86)[i]), W, V3(sd, 0, 0))
        _gomo(s, [H + V3(sd * .010, -.112, .100), H + V3(sd * .050, -.118, .085), H + V3(sd * .086, -.092, .030), H + V3(sd * .092, -.085, -.045)], .020, .014, _cb(1.05))
    for x in (-.03, .03): _gomo(s, [H + V3(x, .05, .125), H + V3(x * 1.4, .135, .050), H + V3(x * 1.5, .140, -.08), H + V3(x, .125, -.29)], .034, .016, _cb(.92), W, V3(0, 1, 0))
def cabelo_coque(s):
    _touca(s, .85); H = s.H
    for i, a in enumerate(np.linspace(-1.9, 1.9, 9)): q = V3(S_(a) * .090, .010 - C_(a) * .118, .070 - .020 * abs(a)); _gomo(s, [H + q, H + q * V3(.85, .8, 1) + V3(0, .03, .055), H + V3(S_(a) * .022, .062, .148)], .024, .012, _cb(1.02 if i % 2 else .86))
    s.argola(H + V3(0, .068, .148), (0, .45, 1), .020, .022, .014, G.tom('#7a2a24'), 'cabeca', 7); s.bola(H + V3(0, .080, .182), (.044, .042, .040), _cb(1.), 'cabeca', 7, 4); [_gomo(s, [H + V3(sd * .02, .08, .20), H + V3(sd * .06, .10, .21), H + V3(sd * .085, .12, .175)], .013, .010, _cb(.9)) for sd in (1, -1)]
def barba(s):
    W = lambda P: (lambda t: {'cabeca': 1 - t, 'mandibula': t})(sst(1.700, 1.655, P[:, 2]) * sst(-.13, -.17, P[:, 1]) * .9); f = lambda i, j, e: (lambda q: q + N0_((q - s.H) * (1, 1, .5)) * e)(V3(*LIN[i][j]))
    G_ = [[f(i, j, e) for i, e in ((5 if j > 2 else 2, .002), (3 if j > 2 else 1, .009), (1 if j > 2 else 1, .012), (0, .010))] for j in range(6)]
    for sd in (1, -1):
        for j in range(4):
            a, b = G_[j], G_[j + 1]; tp = [lerp(a[i], b[i], .5) * (sd, 1, 1) for i in range(4)]; q = tp[-1] + V3(0, -.004, -.050 + .008 * j); _gomo(s, tp + [q], (.017, .018, .020, .021, .020)[j], .013, _cb((.95, .82, .98, .84, .92)[j]), W, V3(sd * .3 * j, -1, 0))
        _gomo(s, [V3(sd * .003, -.256, 1.680), V3(sd * .020, -.246, 1.678), V3(sd * .036, -.226, 1.660), V3(sd * .042, -.215, 1.638)], .0075, .010, _cb(1.05), W, FR)
    _gomo(s, [V3(0, -.240, 1.646), V3(0, -.258, 1.622), V3(0, -.248, 1.560)], .018, .015, _cb(1.02), W, FR)
# ================================================================ peito: PLACA
def _saia_curta(s, T, tin, L=.30, n=8, forma='reta', friso=None, w=.085, f=.012, abre=.26):
    for i in range(n): s.folha(360 / n * (i + .5), L + .02 * (i % 2), w * .82, w * 1.12, tin, forma, f + .005 * (i % 2), abre, friso, bico=.05)
def _tabardo(s, T, tin, L, forma, friso, marca=None, w=.080, w1=.095, az=0, f=.040, abre=.20): t = tin.com(marcas=marca) if marca else tin; t.tg = 0.; s.folha(az, L, w, w1, t, forma, f, abre, friso)
def _marca(f, cor, z, k=1.):   # desenho pintado no pano da frente
    if f == 'a': return [risco(cor, [(-.055, z + .34), (-.055, z + .02), (0, z - .03), (.055, z + .02), (.055, z + .34)], .012), carimbo(cor, (0, z + .11), (.030, .036))]
    if f == 'b': return [risco(cor, [(0, z + .34), (0, z - .02)], .010)] + [risco(cor, [(0, z + .06 + .07 * i), (sd * .045, z + .11 + .07 * i)], .009) for i in range(3) for sd in (1, -1)]
    if f == 'c': return [risco(cor, [(-.10, z + .02 + .035 * i), (-.05, z + .05 + .035 * i), (0, z + .02 + .035 * i), (.05, z + .05 + .035 * i), (.10, z + .02 + .035 * i)], .011) for i in range(3)]
    if f == 'd': return [mancha_(cor, [(-.10, z - .10), (-.08, z + .06), (-.05, z + .01), (-.02, z + .13), (.01, z + .03), (.045, z + .10), (.07, z + .02), (.10, z + .07), (.10, z - .10)], .006)]
    if f == 'e': return [risco(cor, [(-.06, z + .34), (-.06, z + .06), (0, z + .0), (.06, z + .06), (.06, z + .34)], .008), mancha_(cor, [(0, z + .20), (.022, z + .14), (0, z + .08), (-.022, z + .14)], .002)]
    return [risco(cor, [(-.05, z + .34), (-.05, z - .02)], .010), risco(cor, [(.05, z + .34), (.05, z - .02)], .010)] + [mancha_(cor, [(S_(a) * r, z + .14 + C_(a) * r) for a, r in ((q * T2 / 16, .034 if q % 2 else .014) for q in range(16))], .001)]
def peito_placa(s, f):
    T = G.tons('placa', f); c = T.c; s.tronco(T.P, .92, 1.56); s.braco(T.P, T.P); s.maos(T.C)
    # saia e tabardo
    _saia_curta(s, T, T.P, {'a': .30, 'b': .34, 'c': .26, 'd': .36, 'e': .40, 'f': .40}[f], 8, {'a': 'reta', 'b': 'bico', 'c': 'dente', 'd': 'dente', 'e': 'bico', 'f': 'onda'}[f], T.O if f in 'ef' else None)
    LT = dict(a=.46, b=.52, c=.40, d=.58, e=.62, f=.66)[f]; fm = dict(a='bico', b='bico', c='dente', d='dente', e='cauda', f='bico')[f]; _tabardo(s, T, T.D, LT, fm, T.O if f != 'c' else None, _marca(f, c['o'] if f != 'f' else c['m2'], s.zc - LT + .12)); _tabardo(s, T, T.D, LT * .95, fm, T.O if f != 'c' else None, None, az=180)
    # peitoral em duas chapas com quilha, barriga em lâminas, costas
    g = s.gt(0, .016); pt = {'a': 1.19, 'b': 1.17, 'c': 1.22, 'd': 1.18, 'e': 1.16, 'f': 1.17}[f]
    if f == 'c':
        for i in range(4): z = 1.45 - .085 * i; w = .150 - .010 * i; s.cap(g, [(-w, z + .030), (0, z + .040), (w, z + .030), (w * .95, z - .035), (0, z - .055), (-w * .95, z - .035)], T.M if i % 2 == 0 else T.B, s.WT, [(0, z + .02, .020), (0, z - .04, .014)], friso=None); s.membro([g(-w * .9, z, .010), g(-w * .9, z, .03)], [.012, .008], T.O, s.WT, 5)
    else:
        q = [(-.165, 1.40), (-.120, 1.495), (-.060, 1.500), (0, 1.470), (.060, 1.500), (.120, 1.495), (.165, 1.40), (.150, 1.27), (.085, pt + .045), (0, pt - .015), (-.085, pt + .045), (-.150, 1.27)]; s.cap(g, q, T.M, s.WT, [(-.085, 1.40, .030), (0, 1.35, .044), (.085, 1.40, .030), (0, 1.23, .030)], friso=T.O, larg=.015)
        for i in range(2): z = 1.165 - .048 * i; w = .135 + .010 * i; s.cap(s.gt(0, .010 + .005 * (1 - i)), [(-w, z + .030), (w, z + .030), (w, z - .018), (0, z - .034), (-w, z - .018)], T.M2 if i == 0 else T.M, s.WT, [(0, z + .01, .012)], friso=T.O, larg=.010)
    gb = s.gt(180, .016); s.cap(gb, [(-.155, 1.42), (-.090, 1.51), (.090, 1.51), (.155, 1.42), (.125, 1.24), (0, 1.17), (-.125, 1.24)], T.M if f != 'c' else T.C, s.WT, [(-.07, 1.42, .020), (0, 1.36, .012), (.07, 1.42, .020)], friso=T.O, larg=.014)
    s.emblema(f, T, s.gt(0, .060)(0, 1.385), 1.05) if f != 'c' else None
    s.cinto(T.C, T.O, bolsas=(58,) if f in 'abc' else ()); s.gola(T.M if f != 'c' else T.B, T.O, .050, .022, 0, 360, (.074, .078), 10) if f not in 'cf' else None
    # escarcelas: maior de um lado
    for az, L, w in ((62, .20, .085), (-62, .26, .095), (-110, .20, .080)): s.folha(az, L, w * .8, w, T.M, 'bico', .048, .30, T.O, s.zc - .02, .014, bico=.05, dobra=.018, meio=.5)
    # ombros: o esquerdo é o grande
    if f == 'a': s.ombreira('.L', 3, T.M, T.O, .145, .092, .118, .010, tins=[T.M, T.M2]); s.ombreira('.R', 2, T.M, T.O, .115, .085, .104, .008); s.emblema('a', T, s.gm('braco.L', N0_(V3(.62, -.10, .78)), R=.12, raio=((0, .15), (1, .15)))(.075, .0), .8, s.WO('.L', .5))
    if f == 'b': s.ombreira('.L', 3, T.M, T.O, .140, .100, .116, .050, tins=[T.M, T.D]); s.ombreira('.R', 3, T.D, T.O, .110, .085, .100, .045, tins=[T.D, T.M])
    if f == 'c':
        s.pelo(G.tom('#4a3428', .9, .5), .17); s.ombreira('.L', 2, T.B, None, .135, .110, .118, .030, .02); s.ombreira('.R', 2, T.C, None, .105, .085, .102, .010); b = s.J('braco.L')
        s.casco([b + V3(x, y, z) for x, y, z in ((-.02, -.085, .10), (.02, -.115, .075), (.075, -.10, .055), (.02, .06, .125), (.09, .05, .075), (.03, -.03, .150), (.09, -.04, .105), (-.03, -.02, .125))], T.B, s.WO('.L', .5)); [s.pedra(b + V3(.052 + dx, -.104, .078 + dz), (.013, .010, .015), T.N, s.WO('.L', .5), n=9) for dx, dz in ((-.022, .012), (.018, -.004))]
    if f == 'd':
        s.ombreira('.L', 3, T.M, T.O, .150, .100, .122, .012, .015, tins=[T.M, T.M2]); s.ombreira('.R', 2, T.M, T.O, .120, .090, .106, .012); gl = s.gm('braco.L', N0_(V3(.62, -.10, .78)), R=.12, raio=((0, .150), (1, .150)))
        for x in (-.05, 0, .05): s.membro([gl(x - .010, .040, -.02), gl(x + .006, .005, .0), gl(x - .006, -.035, -.015)], [.004, .010, .004], T.l, s.WO('.L', .5), 4, mat='luz')
        for x in (-.075, .075): s.membro([(x, .055, 1.42), (x * 1.15, .085, 1.56), (x * 1.25, .100, 1.68)], [.030, .028, .036], T.M2, 'peito', 7, FR, irr=.01); s.argola(V3(x * 1.24, .099, 1.665), (x * .8, .1, 1), .030, .022, .012, T.O, 'peito', 7); s.luz(V3(x * 1.25, .100, 1.682), (.026, .026, .006), T.l, 'peito', nu=7)
    if f == 'e':
        s.ombreira('.L', 3, T.M, T.O, .145, .098, .118, .055, tins=[T.M, T.M2]); s.ombreira('.R', 2, T.M, T.O, .110, .085, .104, .040); gl = s.gm('braco.L', N0_(V3(.62, -.10, .78)), R=.12, raio=((0, .148), (1, .148))); s.membro([gl(S_(a) * .040, C_(a) * .040 - .01) for a in np.linspace(.7, T2 - .7, 8)], [.004, .010, .014, .016, .016, .014, .010, .004], T.O, s.WO('.L', .5), 4, irr=0)
    if f == 'f':
        s.ombreira('.L', 3, T.M, T.O, .150, .095, .120, .020, tins=[T.M, T.M2], cava=.02); s.ombreira('.R', 3, T.M, T.O, .125, .085, .108, .016, tins=[T.M, T.M2], cava=.02)
        for sd in (1, -1):   # gola em asas
            for i in range(3): a = math.radians(108 + 26 * i); p = s.nk + V3(sd * S_(a) * .115, .012 - C_(a) * .110, -.03); d = N0_(V3(sd * S_(a) * .55, -C_(a) * .5, 1.)); s.placa([(-.030, 0), (.030, 0), (.044, .075), (.026, .105 - .012 * i), (-.026, .105 - .012 * i), (-.044, .075)], (p, N0_(np.cross(d, V3(sd * S_(a), -C_(a), 0))), d, N0_(V3(-sd * S_(a), C_(a), .3))), T.M if i % 2 == 0 else T.O, 'peito', [(0, 0, -.01), (0, .10, -.012)], (0, 0), .01, .010, T.O if i % 2 == 0 else None, .008, .005)
    for sd, l in ((1, '.L'), (-1, '.R')): s.bracal(l, T.M, T.O, .12, .92, .150 if sd > 0 else .135, .030 if sd > 0 else .016); s.argola(lerp(s.J('antebraco' + l), s.J('mao' + l), .05), s.J('mao' + l) - s.J('antebraco' + l), .058, .040, .016, T.C, 'antebraco' + l, 8)
    if f == 'a': _cachecol(s, T.D)
def _cachecol(s, tin, cai=True, k=1.):
    for i, (z, r, e) in enumerate(((1.535, .098, .030), (1.572, .084, .027))): s.corda([s.nk + V3(math.sin(a) * r * 1.06, .006 - math.cos(a) * r, z - 1.555 - .016 * max(0, math.cos(a)) + .006 * math.sin(3 * a + i)) for a in np.arange(9) * T2 / 9], e * k, tin, 'peito', 6, True)
    if cai: s.pano([V3(.045, -.215, 1.52), V3(.058, -.245, 1.44), V3(.050, -.262, 1.33), V3(.062, -.262, 1.22)], (.026, .040, .046, .044), FR, tin, 'peito', 4, .008, .010, 1, .12); s.pedra(V3(.045, -.215, 1.525), (.032, .026, .028), tin, 'peito', n=14)
# ================================================================ peito: COURO
def peito_couro(s, f):
    T = G.tons('couro', f); c = T.c; CL = G.tom(c['c'], 1.25, .45, .28, .04); s.tronco(T.P, .92, 1.56); s.braco(T.P, T.P); s.maos(T.C)
    g = s.gt(0, .014)
    # colete de duas folhas cruzadas, costas inteiras, fivelas
    s.cap(g, [(-.170, 1.42), (-.115, 1.500), (-.050, 1.500), (.030, 1.36), (.075, 1.24), (.085, 1.06), (-.140, 1.05), (-.150, 1.24)], T.C, s.WT, [(-.085, 1.40, .024), (-.05, 1.26, .018), (-.04, 1.10, .012)], friso=CL, larg=.012)
    s.cap(s.gt(0, .006), [(.170, 1.42), (.115, 1.500), (.050, 1.500), (-.02, 1.40), (-.01, 1.05), (.140, 1.05), (.150, 1.24)], CL, s.WT, [(.085, 1.40, .022), (.09, 1.24, .012)], friso=T.C, larg=.012)
    s.cap(s.gt(180, .014), [(-.160, 1.42), (-.100, 1.505), (.100, 1.505), (.160, 1.42), (.145, 1.24), (.135, 1.05), (-.135, 1.05), (-.145, 1.24)], T.C, s.WT, [(-.07, 1.42, .016), (0, 1.28, .006), (.07, 1.42, .016)], friso=CL, larg=.012)
    for i in range(3): z = 1.33 - .085 * i; p = s.gt(0, .030)(.045 + .014 * i, z); s.membro([p + V3(-.050, .004, .004), p, p + V3(.045, .008, -.004)], [(.010, .007)] * 3, T.N, s.WT, 4, FR, irr=0); s.pedra(p + V3(-.005, -.008, 0), (.013, .008, .013), T.O, s.WT, n=11)
    # abas do casaco
    L, fm = dict(a=(.34, 'reta'), b=(.40, 'bico'), c=(.34, 'dente'), d=(.46, 'dente'), e=(.58, 'cauda'), f=(.60, 'bico'))[f]
    for i, az in enumerate((-32, 34, 78, 118, 158, 202, 242, 282)): s.folha(az, L * (.78 if i < 2 else 1.) + (.04 if az > 180 else 0), .066, .086 if i < 2 else .092, T.C if i % 2 == 0 else CL, fm, .020 + .006 * (i % 2), .26, (T.O if f in 'ef' else None), bico=.07)
    _tabardo(s, T, T.P, L * .92, 'reta' if f in 'ad' else 'bico', None, _marca(f, c['o'], s.zc - L * .92 + .10), .050, .060, 0, .012)
    s.cinto(T.N if f in 'de' else CL, T.O, bolsas=(52, -58, -100)); s.bandoleira(CL if f != 'e' else T.N, T.O, 1, .042, dict(a=0, b=0, c=0, d=3, e=0, f=0)[f])
    for sd, l in ((1, '.L'), (-1, '.R')):
        a, b = s.J('antebraco' + l), s.J('mao' + l)
        if sd > 0 or f in 'ef': s.bracal(l, T.C, CL if f != 'f' else T.O, .20, .90, .140, .012)
        else: [s.argola(lerp(a, b, t), b - a + V3(.02 * (-1) ** i, 0, .02), .060 - .010 * t, .030, .010, CL if i % 2 else T.C, 'antebraco' + l, 7) for i, t in enumerate((.30, .45, .60, .75))]
    # um ombro só, e a marca de cada conjunto
    if f == 'a':
        s.ombreira('.L', 2, T.C, CL, .125, .085, .106, .008); _cachecol(s, T.D); cc = s.gq(-75, .060, .1)(0, -.06)
        for k in range(3): s.corda([cc + V3(.012 * k, S_(a) * .060, C_(a) * .075 - .03) for a in np.arange(9) * T2 / 9], .011, G.tom('#a88a58'), 'quadril', 5, True)
    if f == 'b':
        for i, (x, z, w, L_) in enumerate(((-.15, 1.50, .075, .30), (-.06, 1.52, .07, .24), (.07, 1.52, .07, .22), (.16, 1.50, .075, .26))): az = -95 + 63 * i; s.cap(s.gt(az, .034 + .008 * (i % 2)), [(-w, 1.515), (w, 1.515), (w * 1.05, 1.42), (0, 1.515 - L_ * .85), (-w * 1.05, 1.42)], T.D if i % 2 else T.P, 'peito', [(0, 1.50, .012), (0, 1.40, .020)], friso=T.O, larg=.009)
        s.ombreira('.L', 3, T.D, T.O, .120, .090, .108, .050, tins=[T.D, T.C]); s.ombreira('.R', 2, T.D, T.O, .105, .080, .098, .045)
    if f == 'c':
        s.pelo(G.tom('#5a4232', .95, .5), .16, 11, .10); s.ombreira('.R', 2, T.B, None, .115, .095, .106, .025)
        for i in range(5): x = -.07 + .035 * i; p = s.gt(0, .050)(x, 1.425 - .020 * (2 - abs(i - 2))); s.garra([p + Z * .012, p, p - Z * .022, p - Z * .050 + V3(0, .004, 0)], .010, T.B, 'peito', FR)
        for i, a in enumerate((-30, -8, 14)): x = math.radians(a); d = N0_(V3(S_(x), .25, C_(x))); p = V3(.10, .06, 1.50); _pena(s, p, d, .24 - .03 * i, (T.D, T.B, T.D)[i], 'peito')
    if f == 'd':
        s.ombreira('.L', 3, T.M2, T.O, .130, .085, .110, .010, tins=[T.M, T.C]); s.casco([(x, y, z) for x, y, z in ((-.09, .075, 1.44), (.09, .075, 1.44), (-.08, .070, 1.16), (.08, .070, 1.16), (-.07, .165, 1.41), (.07, .165, 1.41), (-.06, .160, 1.19), (.06, .160, 1.19))], T.M2, s.WT); s.membro([V3(0, .12, 1.42), V3(0, .125, 1.50)], [.030, .022], T.O, 'peito', 7); s.gema(V3(0, .172, 1.31), .030, T.l, s.WT, T.O, (0, 1, 0)); s.corda([(.07, .13, 1.40), (.18, .10, 1.44), (.235, -.03, 1.42), (.30, -.08, 1.30)], .014, T.N, ['peito', 'peito', 'clavicula.L', 'braco.L'])
    if f == 'e':
        s.ombreira('.R', 2, T.M, T.O, .115, .085, .102, .040); _cachecol(s, T.D, False)
        for sd, L_ in ((1, .62), (-1, .50)): s.pano([V3(sd * .045, .035, 1.55), V3(sd * .07, .115, 1.46), V3(sd * .085, .150, 1.46 - L_ * .5), V3(sd * .095, .190, 1.46 - L_)], (.036, .060, .070, .064), (0, 1, 0), T.D.com(marcas=[faixa(c['o'], -1, 1, .70, .76)]), s.WC, 4, .010, .012, 1, .14)
        for i in range(4): p = s.gt(0, .046)(.075 - .042 * i, 1.415 - .068 * i); s.casco([p + V3(x, y, z) for x, y, z in ((-.008, 0, .024), (.008, 0, .024), (0, -.010, .02), (0, .0, -.040), (-.010, 0, 0), (.010, 0, 0), (0, -.012, 0))], T.M, s.WT)
    if f == 'f':
        for az, w, z1 in ((0, .115, 1.20), (180, .125, 1.12)): s.cap(s.gt(az, .040), [(-w * .5, 1.535), (0, 1.50), (w * .5, 1.535), (w * 1.35, 1.46), (w * 1.05, 1.34), (0, z1), (-w * 1.05, 1.34), (-w * 1.35, 1.46)], T.D.com(marcas=[risco(c['o'], [(-.13, 1.33), (0, 1.235), (.13, 1.33)], .008)]), s.WT, [(0, 1.47, .012), (0, 1.32, .022)], friso=T.O, larg=.014)
        s.ombreira('.L', 2, T.D, T.O, .150, .130, .112, .020); s.ombreira('.R', 2, T.D, T.O, .150, .130, .112, .020); s.emblema('f', T, s.gt(0, .072)(0, 1.40), 1.)
def _pena(s, p, d, L, tin, osso, w=.022):
    n = N0_(np.cross(d, N0_(V3(1, .2, 0)))); X = np.cross(d, n); s.casco([p, p + d * L * .35 + X * w * .8, p + d * L * .30 - X * w * .7, p + d * L * .75 + X * w, p + d * L * .72 - X * w * .9, p + d * L, p + d * L * .5 + n * .007, p + d * L * .5 - n * .007], tin.com(pinga=('#1e1a20', 2.)), osso)
# ================================================================ peito: PANO
def _manga_larga(s, tin, friso, k=1., comp=1.0, dentro=None):
    for sd, l in LADOS:
        A, B = 'braco' + l, 'antebraco' + l; a, b, c = s.J(A), s.J(B), s.J('mao' + l); d = N0_(c - b); e = lerp(b, c, .92 * comp); q = V3(0, 0, -1) - d * (V3(0, 0, -1) @ d); q = N0_(q); s.membro([lerp(a, b, .80), lerp(b, c, .25) + q * .008, lerp(b, c, .62) + q * .022 * k, e + q * .045 * k, e + q * .042 * k - d * .020], [(.070, .070), (.076, .080), (.086, .100 * k), (.100 * k, .135 * k), (.082 * k, .115 * k)], tin, [{A: .6, B: .4}, B, B, B, B], 8, q, irr=.02)
        if friso: V = base_(d, q); s.corda([e + q * .045 * k - d * .008 + (V[:, 0] * math.cos(x) * .100 * k + V[:, 1] * math.sin(x) * .135 * k) if abs(V[:, 1] @ q) > .7 else e + q * .045 * k - d * .008 + (V[:, 1] * math.cos(x) * .100 * k + V[:, 0] * math.sin(x) * .135 * k) for x in np.arange(10) * T2 / 10], .011, friso, B, 5, True)
def peito_pano(s, f):
    T = G.tons('pano', f); c = T.c; PC = G.tom(c['p'], 1.35, .4, .16); s.tronco(T.P, .92, 1.56); s.braco(T.P, T.D if f in 'ac' else T.P); s.maos(T.C if f in 'bd' else G.PELE_)
    L = dict(a=.66, b=.74, c=.62, d=.72, e=.78, f=.78)[f]; fm = dict(a='dente', b='reta', c='bico', d='dente', e='cauda', f='onda')[f]; fr = T.O if f in 'bef' else None
    for i, az in enumerate(range(24, 360, 39)): s.folha(az, L - .05 * (i % 2), .066, .118, T.P if i % 2 == 0 else PC, fm, .010 + .008 * (i % 2), .23, fr, bico=.075, larg=.012)
    g = s.gt(0, .014); z0 = 1.05
    s.cap(g, [(-.150, 1.44), (-.075, 1.52), (.01, 1.40), (.055, 1.22), (.060, 1.05), (-.135, 1.05), (-.140, 1.24)], T.D, s.WT, [(-.075, 1.40, .020), (-.04, 1.20, .014)], friso=T.O, larg=.012); s.cap(s.gt(0, .007), [(.150, 1.44), (.075, 1.52), (-.02, 1.42), (0, 1.05), (.135, 1.05), (.140, 1.24)], PC, s.WT, [(.075, 1.40, .018)], friso=T.O, larg=.010); s.cap(s.gt(180, .010), [(-.150, 1.44), (-.08, 1.52), (.08, 1.52), (.150, 1.44), (.135, 1.05), (-.135, 1.05)], T.P, s.WT, [(0, 1.45, .012), (0, 1.2, .008)], friso=None)
    LT = L * .92; _tabardo(s, T, T.D if f != 'f' else T.D, LT, dict(a='dente', b='bico', c='bico', d='dente', e='cauda', f='bico')[f], T.O if f != 'a' else None, _marca(f, c['o'], s.zc - LT + .12), .060, .085, 0, .036, .22)
    k = dict(a=.85, b=1.05, c=.85, d=1.05, e=1.15, f=1.15)[f]; _manga_larga(s, T.P if f != 'c' else T.D, T.O if f != 'a' else None, k)
    # faixa na cintura com nó e pontas
    s.cinto(T.D if f != 'd' else T.N, T.O, alt=.082, f=.018, fivela=f in 'ef'); s.corda_(0, T.O if f in 'ef' else G.tom('#a88a58'), s.zc + .002, .010, .034, .012, 1)
    if f not in 'ef':
        p = s.gt(0, .050)(.030, s.zc); s.pedra(p, (.024, .020, .022), G.tom('#a88a58'), 'quadril', n=14)
        for x, L_ in ((.012, .24), (.045, .19)): s.membro([p, p + V3(x * .4, -.022, -L_ * .4), p + V3(x, -.055, -L_ * .9), p + V3(x, -.060, -L_)], [.008, .010, .012, .018], G.tom('#a88a58'), s.WS, 5)
    # mantelete de folhas dobradas, como pano grosso
    def mant(n, z1, tin, tin2, fr_, w=.095, f0=.036, forma=0.):
        for i in range(n):
            az = 360 / n * (i + .5); q = abs(math.sin(math.radians(az))) ** 2; z = z1 + .05 * q
            def g_(x, y, h=0., az=az):
                a = math.radians(az) + x / .17; t = np.clip((1.555 - y) / .22, 0, 1.4); sx = .078 + .185 * min(t, 1) ** .62 + max(t - 1, 0) * .02; sy = .082 + .095 * min(t, 1) ** .7; zz = y - .02 * abs(math.sin(a)) * t; return V3((sx + f0 + h) * math.sin(a), -.085 - (sy + f0 * .8 + h) * math.cos(a), zz + .02 + h * .4)
            s.cap(g_, [(-w * .55, 1.565), (w * .55, 1.565), (w, 1.46), (w * (1 + forma), z + .035), (0, z - .02), (-w * (1 + forma), z + .035), (-w, 1.46)], tin if i % 2 == 0 else tin2, (lambda P: (lambda u: {'peito': 1 - u, 'clavicula.L': u * .6 * (P[:, 0] > 0), 'braco.L': u * .4 * (P[:, 0] > 0), 'clavicula.R': u * .6 * (P[:, 0] <= 0), 'braco.R': u * .4 * (P[:, 0] <= 0)})(sst(.08, .24, np.abs(P[:, 0])))), [(0, 1.55, .008), (0, 1.44, .020), (0, z + .02, .012)], friso=fr_, larg=.011)
    if f == 'a': mant(8, 1.36, T.D, PC, None); [s.pedra(s.gt(0, .060)(math.sin(a) * .075, 1.455 - .10 * math.cos(a) ** 2 * (1 if abs(a) < 1.6 else 0)), .015, T.C if i % 2 else T.O, 'peito', n=11) for i, a in enumerate(np.linspace(-1.4, 1.4, 9))]
    if f == 'b':
        mant(8, 1.39, T.P, T.D, T.O); [(s.membro([s.gq(-72 + 24 * i, .060, .1)(-.05, -.06), s.gq(-72 + 24 * i, .060, .1)(.05, -.075)], [.022, .022], T.B, 'quadril', 7), s.argola(s.gq(-72 + 24 * i, .060, .1)(.0, -.068), s.gq(-72 + 24 * i, .060, .1)(.05, -.075) - s.gq(-72 + 24 * i, .060, .1)(-.05, -.06), .020, .022, .008, T.D, 'quadril', 7)) for i in range(2)]; p = s.gq(66, .055, .1)(0, -.09); s.casco([p + V3(x, y, z) for x in (-.018, .022) for y in (-.050, .050) for z in (-.060, .060)], T.C, 'quadril'); s.gema(s.gt(0, .070)(0, 1.42), .020, '#5ad8c8', 'peito', T.O)
    if f == 'c':
        mant(9, 1.40, T.D, T.P, None, .085, .030); mant(7, 1.46, T.P, T.D, None, .090, .048)
    if f == 'd': mant(8, 1.35, T.D, T.N, T.O, forma=.1); s.gola(T.N, T.O, .11, .055, 45, 315, pontas=.03); s.gema(s.gt(0, .074)(0, 1.41), .026, T.l, 'peito', T.O)
    if f == 'e':
        mant(8, 1.39, T.P, T.D, T.O); c0 = V3(0, .115, 1.50); s.argola(c0, (0, 1, .15), .235, .020, .022, T.O, 'peito', 16, Z); s.argola(c0 + V3(0, .02, 0), (.3, 1, .4), .185, .014, .014, T.M, 'peito', 14, Z); [s.luz(c0 + V3(S_(a) * .246, -.0, C_(a) * .246), .016, T.l, 'peito', nu=6) for a in (-1.2, -.4, .5, 1.3, 2.4)]; s.gema(s.gt(0, .070)(0, 1.42), .020, T.l, 'peito', T.O); s.membro([(0, .06, 1.45), (0, .12, 1.48)], [.02, .03], T.O, 'peito', 5)
    if f == 'f': mant(8, 1.38, T.P, T.D, T.O); s.gola(T.D, T.O, .15, .075, 58, 302, pontas=.02); s.emblema('f', T, s.gt(0, .080)(0, 1.40), 1.15)
# ================================================================ pés
def pes_placa(s, f):
    T = G.tons('placa', f); s.pernas(T.P, T.P); s.bota(T.M2, T.N, .20, 1.04, .010 if f in 'be' else 0., None, T.O, T.M)
    for sd, l in LADOS:
        up = V3(sd * .12, -1, 0); g = s.gm('canela' + l, up, .004, .075, ((0, .080), (.3, .084), (.7, .070), (1, .066))); L = g.L; tp = {'b': .05, 'e': .07}.get(f, .02); s.cap(g, [(-.105, -.075), (0, -.045 + tp * .5), (.105, -.075), (.100, -L * .55), (.075, -L * .93), (0, -L * .98), (-.075, -L * .93), (-.100, -L * .55)], T.M, 'canela' + l, [(0, -.07, .022), (0, -L * .5, .016), (0, -L * .92, .010)], friso=T.O, larg=.013); s.cap(s.gm('canela' + l, -up, .018, .085, ((0, .076), (.3, .084), (1, .062))), [(-.090, -.08), (.090, -.08), (.065, -L * .9), (-.065, -L * .9)], T.M2, 'canela' + l, [(0, -L * .3, .014), (0, -L * .7, .012)], friso=None)
        k = s.J('canela' + l) + V3(0, -.010, .010); s.placa([(-.056, .030), (0, .078 + tp * .5), (.056, .030), (.046, -.040), (0, -.066), (-.046, -.040)], (k + V3(0, -.068, 0), LAT, Z, FR), T.M if f != 'c' else T.B, {'coxa' + l: .5, 'canela' + l: .5}, [(0, .045, .020), (0, -.03, .026)], (7, 5), .02, .012, T.O, .012, .008)
        if sd > 0 or f in 'df': s.cap(s.gm('coxa' + l, V3(sd * .5, -1, 0), .0, .095, ((0, .112), (.5, .104), (1, .086))), [(-.11, -.16), (0, -.13), (.11, -.16), (.090, -.36), (0, -.39), (-.090, -.36)], T.M2, 'coxa' + l, [(0, -.16, .012), (0, -.34, .012)], friso=T.O, larg=.012)
def pes_couro(s, f):
    T = G.tons('couro', f); CL = G.tom(T.c['c'], 1.25, .45, .28, .04); s.pernas(T.P if f != 'a' else G.tom('#5a5040'), T.P); s.bota(T.C, T.N, .40, 1.0, .0, CL if f != 'c' else G.tom('#5a4232', .95, .5), T.N)
    for sd, l in LADOS:
        a, b = s.J('canela' + l), s.J('pe' + l); [s.argola(lerp(a, b, t), b - a, .076 - .018 * t, .022, .010, T.N, 'canela' + l, 8, FR) for t in (.45, .66)]; [s.pedra(lerp(a, b, t) + V3(sd * .02, -.082 + .012 * t, 0), (.014, .010, .014), T.O, 'canela' + l, n=11) for t in (.45, .66)]
        if sd < 0: s.argola(lerp(s.J('coxa' + l), a, .55), a - s.J('coxa' + l), .086, .036, .012, CL, 'coxa' + l, 8, FR); p = lerp(s.J('coxa' + l), a, .55) + V3(-.100, -.01, -.01); s.casco([p + V3(x, y, z) for x in (-.022, .012) for y in (-.030, .030) for z in (-.045, .030)], T.C, 'coxa' + l)
        elif f in 'cef': k = a + V3(0, -.080, .005); s.placa([(-.050, .035), (0, .065), (.050, .035), (.040, -.045), (0, -.065), (-.040, -.045)], (k, LAT, Z, FR), CL if f != 'c' else T.B, {'coxa' + l: .5, 'canela' + l: .5}, [(0, 0, .022)], (7, 5), .02, .012, T.O if f != 'c' else None, .010, .006)
def pes_pano(s, f):
    T = G.tons('pano', f); s.pernas(T.P if f not in 'f' else G.tom('#8a8068'), T.P); s.bota(T.C if f != 'f' else G.tom('#c8bca0', .9), T.N, .24 if f in 'ac' else .36, .97, .012 if f in 'bef' else 0., T.D if f not in 'ac' else None, T.O)
    if f in 'ac':
        for sd, l in LADOS: a, b = s.J('canela' + l), s.J('pe' + l); [s.argola(lerp(a, b, t), b - a + V3(.03 * (-1) ** i, 0, 0), .070 - .012 * t, .042, .009, G.tom('#b0a080', .85), 'canela' + l, 8, FR) for i, t in enumerate((.10, .23, .36, .49, .62))]
# ================================================================ cabeça
def _casco_(s, tin, friso, f=.021, aberto=.052, baixo=-.105, testa=.030, nuca=-.115, topo=None, quilha=.012, osso='cabeca'):
    """Elmo: calota em gomos, com a cara aberta; aberto = meia abertura."""
    N = 12; Z_ = [(baixo, 1.02), (-.045, 1.04), (.020, 1.03), (.075, .93), (.118, .70), (.146, .38)]; V, T, F = [], [], []; R = lambda z, k, a: s.H + V3((.092 + f) * k * S_(a), .004 - (.120 + f) * k * C_(a) + .0, z)
    ab = lambda i, a: Z_[i][0] < testa and abs((a + math.pi) % T2 - math.pi) < 1e-6
    A = np.array([0, .46, .80, 1.25, 1.75, 2.35, math.pi, T2 - 2.35, T2 - 1.75, T2 - 1.25, T2 - .80, T2 - .46]); I = lambda i, j: i * N + j % N
    for i, (z, k) in enumerate(Z_):
        for j, a in enumerate(A): V.append(R(z if not (i == 0 and 4 <= j <= 8) else nuca, k * (1.07 if 4 <= j <= 8 and i < 4 else 1) * (1 + (quilha if j in (0, 6) else 0) * 6 * (i > 2)), a)); T.append((.8 - i * .15, 0))
    V.append(s.H + V3(0, .0, .154 + f + (topo or 0))); T.append((0, 0)); fora = lambda i, j: Z_[i + 1][0] <= testa and j % N in (0, N - 1)
    for i in range(len(Z_) - 1):
        for j in range(N):
            if fora(i, j): continue
            a, b, c, d = I(i, j), I(i, j + 1), I(i + 1, j + 1), I(i + 1, j); F += [(a, b, c), (a, c, d)] if j < 6 else [(a, b, d), (b, c, d)]
    t = len(V) - 1; F += [(I(5, j), I(5, j + 1), t) for j in range(N)]; V = np.array(V); c = s.H; m = len(V); V2 = c + (V - c) * .93; e = {(q[i], q[(i + 1) % 3]) for q in F for i in range(3)}; F2 = F + [(x + m, z + m, y + m) for x, y, z in F] + [q for x, y in e if (y, x) not in e for q in ((x, x + m, y + m), (x, y + m, y))]; s.peca(np.vstack((V, V2)), F2, tin, osso, np.tile(T, (2, 1)))
    if friso: s.membro([V[I(i, 1)] for i in range(0, 3)] + [lerp(V[I(2, 1)], V[I(2, 0)], 1.) + V3(0, -.004, .004)] + [V[I(i, N - 1)] for i in range(2, -1, -1)], [.010] * 7, friso, osso, 5, FR, irr=0)
    return V, I
def _capuz(s, tin, friso, bico=.05, ombro=True, sombra=True, f=.024):
    H = s.H; A = np.linspace(-2.80, 2.80, 11); G_ = []
    for k, (y, z, w, h) in enumerate(((-.128, -.02, .098, .150), (-.080, 0, .118, .172), (.010, .010, .124, .178), (.085, .005, .104, .150 + bico * .6))):
        G_.append([H + V3(S_(a) * (w + f - .02), y + .050 * (abs(a) / 2.80) ** 2 * (1 if k == 0 else .5), z + (C_(a) * (h if C_(a) > 0 else .150) + (.015 if k == 0 and abs(a) < .1 else 0))) for a in A])
    s.eixo_ = H + V3(0, .0, 0); s._lamina(np.array(G_)[::-1], tin, lambda P: (lambda t: {'cabeca': 1 - t, 'peito': t})(sst(1.64, 1.56, P[:, 2]) * .6), .012, friso, .011); q = G_[-1]; p = H + V3(0, .150 + bico, .060); V = np.array(q + [p]); s.peca(V, [(i, i + 1, 11) for i in range(10)] + [(10, 0, 11)], tin, 'cabeca', dentro=H); s.peca(H + (V - H) * .93, [(i, i + 1, 11) for i in range(10)] + [(10, 0, 11)], tin.com(c=tin.c * .45, a=tin.a * .4), 'cabeca', dentro=H + V3(0, .6, 0)); s.membro([H + V3(0, .020, -.085), H + V3(0, .032, -.135), H + V3(0, .040, -.200)], [(.082, .092), (.086, .092), (.100, .100)], tin, [{'cabeca': .6, 'pescoco': .4}, 'pescoco', 'peito'], 8, FR, irr=.02); 
    if ombro:
        for sd in (1, -1): s.casco([H + V3(sd * x, y, z) for x, y, z in ((.055, -.105, -.125), (.108, -.040, -.135), (.125, .030, -.150), (.06, .110, -.150), (0, .120, -.150), (.05, -.110, -.185), (.13, -.02, -.195), (.12, .06, -.205), (0, .135, -.215), (.03, -.05, -.13))], tin, 'peito')
    del s.eixo_
def cabeca_placa(s, f):
    T = G.tons('placa', f); H = s.H
    if f == 'a':
        V, I = _casco_(s, T.M, T.O); s.placa([(-.105, -.012), (0, -.020), (.105, -.012), (.095, .022), (0, .040), (-.095, .022)], (H + V3(0, -.138, .058), LAT, N0_(V3(0, .25, 1)), FR), T.M2, 'cabeca', [(0, 0, .018)], (7.4, 0), .02, .012, T.O, .009, .006); [s.placa([(-.030, .050), (.034, .045), (.030, -.045), (-.010, -.075), (-.028, -.040)], (H + V3(sd * .098, -.062, -.052), N0_(V3(0, -1, 0)) if sd > 0 else N0_(V3(0, 1, 0)), Z, V3(sd, 0, 0)), T.M2, 'cabeca', [(0, 0, .012)], (0, 0), .01, .010, T.O, .008, .005) for sd in (1, -1)]
        s.membro([H + V3(0, -.110, .135), H + V3(0, -.02, .190), H + V3(0, .090, .165), H + V3(0, .150, .07)], [(.014, .018), (.018, .030), (.018, .032), (.012, .018)], T.D, 'cabeca', 6, LAT)
    if f == 'b':
        _casco_(s, T.M, T.O, topo=.03); s.placa([(-.100, -.020), (0, -.035), (.100, -.020), (.080, .030), (0, .100), (-.080, .030)], (H + V3(0, -.138, .070), LAT, N0_(V3(0, .4, 1)), N0_(V3(0, -1, .3))), T.D, 'cabeca', [(0, 0, .020), (0, .08, .012)], (7, 0), .02, .012, T.O, .010, .006)
        for sd in (1, -1):
            for i in range(3): d = N0_(V3(sd * .45, .75 + .1 * i, .75 - .45 * i)); p = H + V3(sd * .100, .0 + .02 * i, .045 - .03 * i); _pena(s, p, d, .20 - .03 * i, (T.D, T.O, T.D)[i], 'cabeca', .026)
    if f == 'c':
        _casco_(s, T.C, None, .012, testa=.02); W = T.B; s.casco([H + V3(*q) for q in ((-.085, -.110, .085), (.085, -.110, .085), (0, -.165, .100), (-.060, -.150, .045), (.060, -.150, .045), (0, -.205, .040), (-.035, -.195, .030), (.035, -.195, .030), (0, -.06, .175), (-.07, -.03, .150), (.07, -.03, .150), (0, .05, .175))], W, 'cabeca')
        for sd in (1, -1): s.argola(H + V3(sd * .100, -.045, .060), (sd, -.2, 0), .024, .020, .012, W, 'cabeca', 8); [_pena(s, H + V3(sd * .100, -.02 + .03 * i, .055), N0_(V3(sd * .22, .9, .25 - .45 * i)), .20 - .02 * i, (T.D, W, T.D)[i], 'cabeca', .024) for i in range(3)]; s.pedra(H + V3(sd * .038, -.158, .078), (.014, .012, .011), T.N, 'cabeca', n=10); s.garra([H + V3(sd * .030, -.195, .032), H + V3(sd * .032, -.200, .010), H + V3(sd * .028, -.196, -.018)], .008, W, 'cabeca'); s.pano([H + V3(sd * .085, .05, .02), H + V3(sd * .095, .08, -.08), H + V3(sd * .085, .10, -.20)], (.030, .040, .030), (sd, .5, 0), G.tom('#4a3428', .9, .5), {'cabeca': .5, 'peito': .5}, 4, .008, .012, 1, .2)
    if f in 'def':   # elmo fechado com fenda
        _casco_(s, T.M, None, .018, testa=.0)
        g = s.gh(0, .024); K = {'d': [(-.095, .035), (-.045, .018), (0, .030), (.045, .018), (.095, .035), (.100, .070), (0, .105), (-.100, .070)], 'e': [(-.095, .025), (0, .012), (.095, .025), (.090, .070), (0, .160), (-.090, .070)], 'f': [(-.100, .020), (0, .020), (.100, .020), (.105, .070), (0, .090), (-.105, .070)]}[f]; s.cap(g, K, T.M2, 'cabeca', [(0, .055, .018)], friso=T.O, larg=.010)
        s.cap(g, {'d': [(-.100, .010), (-.030, -.010), (0, .004), (.030, -.010), (.100, .010), (.090, -.070), (.040, -.105), (0, -.125), (-.040, -.105), (-.090, -.070)], 'e': [(-.100, .004), (0, -.008), (.100, .004), (.085, -.070), (0, -.140), (-.085, -.070)], 'f': [(-.105, .000), (-.012, .0), (-.012, -.050), (.012, -.050), (.012, .0), (.105, .000), (.095, -.080), (0, -.120), (-.095, -.080)]}[f], T.M, 'cabeca', [(0, -.055, .034), (0, -.10, .020)], friso=T.O, larg=.010)
        cor = T.l; [s.luz(H + V3(sd * .038, -.133, .010), (.020, .008, .006), cor, 'cabeca', rot(0, 0, sd * 16) @ rot(0, sd * (-14 if f == 'd' else 0), 0), nu=6) for sd in (1, -1)]; s.casco([H + V3(*q) for q in ((-.09, -.09, .03), (.09, -.09, .03), (-.09, -.09, -.01), (.09, -.09, -.01), (0, -.128, .03), (0, -.128, -.01), (-.05, -.118, .01), (.05, -.118, .01), (0, 0, .02))], T.N, 'cabeca'); s.membro([H + V3(0, .0, -.12), H + V3(0, .012, -.175)], [.070, .078], T.N, {'pescoco': 1.}, 8, FR)
        if f == 'd':
            s.membro([H + V3(0, -.110, .135), H + V3(0, -.03, .195), H + V3(0, .080, .180), H + V3(0, .160, .08), H + V3(0, .175, -.03)], [(.012, .014), (.020, .026), (.022, .030), (.020, .026), (.014, .014)], T.M2, 'cabeca', 6, LAT); [s.argola(H + V3(sd * .118, -.02, .030), (sd, 0, 0), .030, .026, .012, T.O, 'cabeca', 8, Z) for sd in (1, -1)]; [s.luz(H + V3(sd * .120, -.02, .030), (.006, .022, .022), T.l, 'cabeca', nu=7) for sd in (1, -1)]
            [s.membro([H + V3(x, -.158, -.045), H + V3(x * .8, -.150, -.085)], [.005, .003], T.l, 'cabeca', 4, mat='luz') for x in (-.045, -.022, .022, .045)]
        if f == 'e':
            for sd in (1, -1): s.argola(H + V3(sd * .116, -.015, .030), (sd, 0, 0), .026, .024, .011, T.O, 'cabeca', 8, Z); s.casco([H + V3(sd * x, -.015 + y, .030 + z) for x, y, z in ((.112, -.022, 0), (.112, .022, 0), (.112, 0, .022), (.112, 0, -.022), (.130, 0, 0))], T.D, 'cabeca')   # dobradiça da viseira
            s.membro([H + V3(0, -.070, .158), H + V3(0, -.005, .182), H + V3(0, .062, .162), H + V3(0, .122, .085), H + V3(0, .138, -.01)], [(.010, .010), (.014, .016), (.015, .018), (.014, .016), (.010, .010)], T.O, 'cabeca', 5, LAT)   # nervura rente ao casco
            s.gema(H + V3(0, -.134, .092), .016, T.l, 'cabeca', T.O)
        if f == 'f':
            for i, a in enumerate(np.linspace(-1.25, 1.25, 7)): p = H + V3(S_(a) * .105, .010 - C_(a) * .130, .085); d = N0_(V3(S_(a) * .35, -C_(a) * .22, 1)); s.membro([p, p + d * .05, p + d * (.085 if i % 2 else .068)], [(.024, .009), (.020, .009), (.010, .007)], T.O, 'cabeca', 4, FR)
            s.pano([H + V3(0, .07, .150), H + V3(0, .165, .115), H + V3(0, .200, .0), H + V3(0, .195, -.13), H + V3(0, .215, -.27)], (.030, .044, .050, .046, .036), (0, 1, .4), T.D, {'cabeca': .8, 'peito': .2}, 5, .012, .014, 1, .16)
def _chapeu(s, tin, fita, R=.235, alt=.13, cai=.02, ponta=None, topo=(.070, .085), mole=None, c=None):
    c = s.H + V3(0, .006, .070) if c is None else c; n = 12; V = []; pf = [(.100, .118, .010, 0), (R * .75, R * .80, -cai * .3, 0), (R, R * 1.06, -cai, 0)]; A = np.arange(n) * T2 / n; onda = lambda a: .018 * math.sin(2 * a + 1)
    for a_, b_, z, _ in pf: V += [c + V3(S_(a) * a_, -C_(a) * b_, z + onda(a) * (a_ > .12)) for a in A]
    V2 = [v - Z * .014 for v in V]; I = lambda i, j: i * n + j % n; F = [q for i in range(2) for j in range(n) for a, b, e, d in ((I(i, j), I(i, j + 1), I(i + 1, j + 1), I(i + 1, j)),) for q in ((a, e, b), (a, d, e))]; m = len(V); F2 = F + [q[::-1] for q in (np.array(F) + m).tolist()] + [q for j in range(n) for a, b in ((I(2, j), I(2, j + 1)),) for q in ((a, a + m, b), (b, a + m, b + m))]; s.peca(np.vstack((V, V2)), F2, tin, 'cabeca', dentro=c - Z * .007)
    Q, R_ = ([c + V3(0, 0, -.01), c + V3(0, .0, alt * .6), c + V3(0, .004, alt)], [(.102, .120), (topo[0] * 1.2, topo[1] * 1.2), topo]) if mole is None else mole; s.membro(Q, R_, tin, 'cabeca', 9, FR, irr=.02); s.argola(c + V3(0, 0, .014), Z, .101, .034, .010, fita, 'cabeca', 12, FR, 1.17)
def cabeca_couro(s, f):
    T = G.tons('couro', f); H = s.H; CL = G.tom(T.c['c'], 1.25, .45, .28, .04)
    if f == 'a':
        _casco_(s, T.C, CL, .010, testa=.03, quilha=.0); s.membro([H + V3(-.105, -.02, .070), H + V3(-.075, -.100, .080), H + V3(0, -.138, .082), H + V3(.075, -.100, .080), H + V3(.105, -.02, .070)], [(.012, .010)] * 5, T.N, 'cabeca', 4, Z, irr=0)
        for sd in (1, -1): s.argola(H + V3(sd * .038, -.146, .088), N0_(V3(sd * .25, -1, .15)), .022, .030, .010, T.O, 'cabeca', 8, Z); s.membro([H + V3(sd * .036, -.130, .088), H + V3(sd * .040, -.156, .090)], [.022, .021], _vidro(), 'cabeca', 8, Z)
    if f == 'b': _capuz(s, T.D, T.O, .05); [_pena(s, H + V3(.105, .0, .05), N0_(V3(.25, .8, .7 - .3 * i)), .19, T.O if i else T.B, 'cabeca') for i in range(2)]
    if f == 'c':   # cabeça de onça-parda por capuz
        PE_ = G.tom('#8a5c34', 1., .5); _capuz(s, PE_, None, .03); s.casco([H + V3(*q) for q in ((-.075, -.120, .125), (.075, -.120, .125), (-.055, -.205, .100), (.055, -.205, .100), (-.030, -.235, .092), (.030, -.235, .092), (-.035, -.225, .125), (.035, -.225, .125), (0, -.150, .185), (-.07, -.05, .185), (.07, -.05, .185), (0, .0, .20))], PE_, 'cabeca'); s.casco([H + V3(*q) for q in ((-.016, -.236, .118), (.016, -.236, .118), (0, -.242, .104), (0, -.215, .128))], T.N, 'cabeca')
        for sd in (1, -1): s.casco([H + V3(sd * x, y, z) for x, y, z in ((.050, -.06, .175), (.098, -.05, .160), (.092, -.045, .235), (.07, -.03, .17))], PE_, 'cabeca'); s.luz(H + V3(sd * .045, -.172, .152), (.012, .010, .007), '#ffb84a', 'cabeca', nu=6); s.garra([H + V3(sd * .030, -.222, .095), H + V3(sd * .030, -.224, .072), H + V3(sd * .027, -.218, .045)], .008, T.B, 'cabeca')
    if f == 'd':   # máscara de fuligem com respirador
        _capuz(s, T.P, CL, .04); s.casco([H + V3(*q) for q in ((-.068, -.090, -.010), (.068, -.090, -.010), (0, -.140, .0), (-.055, -.115, -.075), (.055, -.115, -.075), (0, -.158, -.045), (0, -.135, -.105), (-.04, -.135, -.02), (.04, -.135, -.02))], T.C, 'cabeca')
        for sd in (1, -1): s.membro([H + V3(sd * .040, -.120, -.055), H + V3(sd * .068, -.165, -.075)], [.024, .026], T.M2, 'cabeca', 7); s.argola(H + V3(sd * .064, -.158, -.072), N0_(V3(.028 * sd, -.045, -.02)), .022, .018, .010, T.O, 'cabeca', 7); s.argola(H + V3(sd * .037, -.133, .012), N0_(V3(sd * .3, -1, 0)), .020, .022, .009, T.O, 'cabeca', 8, Z); s.luz(H + V3(sd * .037, -.134, .012), (.018, .008, .018), T.l, 'cabeca', nu=7)
    if f == 'e': _capuz(s, T.P, T.O, .08); s.casco([H + V3(*q) for q in ((-.074, -.085, -.012), (.074, -.085, -.012), (0, -.150, -.006), (-.050, -.110, -.085), (.050, -.110, -.085), (0, -.135, -.110), (0, -.150, -.05))], T.D, 'cabeca'); s.placa([(-.045, -.015), (0, -.030), (.045, -.015), (.030, .020), (0, .075), (-.030, .020)], (H + V3(0, -.148, .105), LAT, N0_(V3(0, .3, 1)), FR), T.M, 'cabeca', [(0, .01, .012)], (7, 0), .01, .010, T.O, .008, .005); s.gema(H + V3(0, -.168, .110), .011, T.l, 'cabeca')
    if f == 'f': _chapeu(s, T.D, T.O, .240, .125, .012); _pena(s, H + V3(.100, .02, .10), N0_(V3(.35, .75, .75)), .27, T.B, 'cabeca', .034); s.emblema('f', T, H + V3(0, -.150, .100), .62, 'cabeca')
def _vidro(): return Tinta('#2a4a54', '#6a9aa4', '#101c24', quina=.3, faces=.5)
def cabeca_pano(s, f):
    T = G.tons('pano', f); H = s.H
    if f == 'a': PL = G.tom('#b89858', .95, .55, .3); _chapeu(s, PL, T.D, .265, .10, .060, topo=(.030, .034)); s.membro([H + V3(-.09, -.06, .06), H + V3(-.075, -.09, -.06), H + V3(0, -.105, -.130), H + V3(.075, -.09, -.06), H + V3(.09, -.06, .06)], [.006] * 5, T.D, 'cabeca', 4)
    if f == 'b': c = H + V3(0, .006, .065); _chapeu(s, T.D, T.O, .245, .2, .020, mole=([c - Z * .01, c + V3(0, .01, .10), c + V3(.02, .03, .20), c + V3(.055, .085, .270), c + V3(.10, .155, .265)], [(.102, .120), (.080, .092), (.052, .060), (.032, .034), (.004, .004)]), c=c); s.gema(H + V3(0, -.142, .082), .018, '#5ad8c8', 'cabeca', T.O)
    if f == 'c':   # coroa de folha e galhada
        for i in range(11): a = i * T2 / 11; d = V3(S_(a), -C_(a), 0); p = H + V3(S_(a) * .100, .006 - C_(a) * .124, .068); s.casco([p, p + d * .03 + Z * .035 + V3(C_(a), S_(a), 0) * .020, p + d * .03 + Z * .035 - V3(C_(a), S_(a), 0) * .020, p + d * .045 + Z * (.085 if i % 2 else .065), p + d * .005 + Z * .04, p + d * .035 + Z * .03], T.D if i % 2 else G.tom(T.c['p2'], 1.3), 'cabeca')
        s.corda([H + V3(S_(a) * .102, .006 - C_(a) * .126, .066) for a in np.arange(12) * T2 / 12], .013, T.C, 'cabeca', 6, True)
        for sd in (1, -1): s.garra([H + V3(sd * .07, -.02, .09), H + V3(sd * .125, 0, .165), H + V3(sd * .175, .01, .235), H + V3(sd * .165, -.03, .335)], .018, T.B, 'cabeca'); s.garra([H + V3(sd * .125, 0, .165), H + V3(sd * .13, -.05, .21), H + V3(sd * .135, -.06, .270)], .011, T.B, 'cabeca'); s.garra([H + V3(sd * .172, .01, .225), H + V3(sd * .22, .01, .255), H + V3(sd * .245, 0, .31)], .010, T.B, 'cabeca')
    if f == 'd':
        _capuz(s, T.D, T.O, .07); s.casco([H + V3(*q) for q in ((-.070, -.095, .045), (.070, -.095, .045), (0, -.140, .055), (-.066, -.100, -.02), (.066, -.100, -.02), (0, -.165, -.01), (-.040, -.115, -.085), (.040, -.115, -.085), (0, -.150, -.115))], T.N, 'cabeca'); [s.luz(H + V3(sd * .034, -.139, .012), (.017, .008, .008), T.l, 'cabeca', rot(0, sd * -18, 0), nu=6) for sd in (1, -1)]
        s.placa([(-.050, -.010), (0, -.030), (.050, -.010), (.058, .040), (.022, .062), (.012, .115), (-.016, .070), (-.055, .050)], (H + V3(0, -.150, .135), LAT, N0_(V3(0, .35, 1)), FR), T.O, 'cabeca', [(0, .02, .014)], (6, 0), .01, .012, T.N, .008, .004); s.gema(H + V3(0, -.166, .150), .014, T.l, 'cabeca')
    if f == 'e':
        _capuz(s, T.P, T.O, .10); s.gema(H + V3(0, -.150, .120), .016, T.l, 'cabeca', T.O); s.membro([H + V3(S_(a) * .175, .055, .075 + C_(a) * .175) for a in np.linspace(-2.2, 2.2, 13)], [.003, .008, .012, .014, .016, .017, .017, .017, .016, .014, .012, .008, .003], T.O, 'cabeca', 5, (0, 1, 0), irr=0); [s.luz(H + V3(S_(a) * .195, .050, .075 + C_(a) * .195), .011, T.l, 'cabeca', nu=6) for a in (-1.1, -.55, 0, .55, 1.1)]
    if f == 'f':
        c = H + V3(0, .006, .050); s.argola(c + V3(0, 0, .010), Z, .098, .044, .014, T.O, 'cabeca', 12, FR, 1.17)
        for y, sg in ((-.075, -1), (.075, 1)): s.placa([(-.095, 0), (.095, 0), (.112, .11), (.062, .20), (0, .275), (-.062, .20), (-.112, .11)], (c + V3(0, y * 1.35, .020), LAT, N0_(V3(0, -sg * .22, 1)), V3(0, sg, 0)), T.P, 'cabeca', [(0, .02, .020), (0, .20, .016)], (6.0, 0), .02, .014, T.O, .014, .008)
        s.casco([c + V3(x, y, z) for x, y, z in ((-.09, -.05, .02), (.09, -.05, .02), (-.09, .05, .02), (.09, .05, .02), (0, -.02, .20), (0, .02, .20), (-.08, 0, .13), (.08, 0, .13))], T.D, 'cabeca'); s.emblema('f', T, c + V3(0, -.142, .105), .9, 'cabeca')
        for sd in (1, -1): s.pano([H + V3(sd * .045, .120, .07), H + V3(sd * .050, .155, -.04), H + V3(sd * .052, .150, -.19)], (.026, .032, .034), (0, 1, 0), T.D, {'cabeca': .7, 'peito': .3}, 4, .006, .010, 1, .1)
# ================================================================ soltas
def peito_nu(s):
    LI, CO = G.tom('#b3a486', .92, .38, .16), G.tom('#6a4428'); s.tronco(LI, .92, 1.56); s.braco(LI, G.PELE_, r=(.080, .084, .074, .070)); s.maos(G.PELE_)
    for sd, l in LADOS: a, b = s.J('antebraco' + l), s.J('mao' + l); s.argola(lerp(a, b, .16), b - a, .060, .050, .018, G.tom('#c4b698', .9), 'antebraco' + l, 8)
    for i in range(9): s.folha(40 * i, .27 + .02 * (i % 2), .060, .086, LI if i % 2 else G.tom('#a0906f', .92), 'reta', .008 + .007 * (i % 2), .24)
    s.cap(s.gt(0, .008), [(-.055, 1.525), (0, 1.40), (.055, 1.525), (.075, 1.50), (.012, 1.34), (-.012, 1.34), (-.075, 1.50)], G.tom('#8a7450'), 'peito', friso=None); s.cinto(CO, G.tom('#b8a070'), bolsas=(60,)); s.bandoleira(CO, None, -1, .034)
def pes_nu(s): s.pernas(G.tom('#5c5040')); s.bota(G.tom('#5a3f2a'), G.tom('#2a2630'), .22, .98, 0., G.tom('#7a5a3c'), G.tom('#3a2a20'))
def capa(s):
    """Capa grossa de folhas dobradas, com gola e barra em pontas; a cor vem do jogo."""
    A, B, F_ = (Tinta(np.full(3, q), np.full(3, min(q * 1.35, 1)), np.full(3, q * .42), quina=.16, faces=.35, traco=.03) for q in (.62, .50, .86)); n = 9; U = np.linspace(-1, 1, n); G_ = []
    for k, t in enumerate((0, .10, .28, .52, .78, 1.0)):
        w = .125 + .10 * min(t * 5, 1) + .125 * t; y = s.nk[1] + .108 + .070 * math.sin(min(t * 4, 1.5)) + .13 * t; L = []
        for j, u in enumerate(U): d = (.020 + .030 * t) * (1 if j % 2 else -1); L.append(V3(u * w, y + d - (.110 - .05 * t) * abs(u) ** 2.2, 1.548 - 1.08 * t + (.035 * (1 if j % 2 == 0 else -1) if k == 5 else 0) + .03 * abs(u) * t))
        G_.append(L)
    s.eixo_ = V3(0, -1.5, 1.0); s._lamina(np.array(G_), A.com(marcas=[lambda P, f, N: (sst(.86, .875, f[:, 0]) * sst(.965, .95, f[:, 0]) * (P[:, 1] > -1), np.full(3, .92))]), s.WC, .014, F_, .010); del s.eixo_
    for i, az in enumerate((180, 128, 232)):
        q = V3(0, 0, 0)
        def g_(x, y, h=0., az=az): a = math.radians(az) + x / .16; t = np.clip((1.565 - y) / .2, 0, 1.2); return V3((.095 + .13 * t ** .7 + h) * S_(a), -.075 - (.105 + .085 * t ** .7 + h) * C_(a), y + h * .4)
        s.cap(g_, [(-.075, 1.575), (.075, 1.575), (.105, 1.45), (0, 1.36), (-.105, 1.45)], B if i else A, 'peito', [(0, 1.56, .008), (0, 1.44, .018)], friso=F_, larg=.012)
    for sd in (1, -1): p = s.gt(0, .046)(sd * .105, 1.485); s.pedra(p, (.024, .016, .024), F_, 'peito', n=14); s.membro([p, V3(sd * .150, -.075, 1.560), V3(sd * .120, .03, 1.560)], [(.016, .010)] * 3, B, 'peito', 5, irr=0)
def mascara(s): H = s.H; V = G.tom('#7a2a26'); s.casco([H + V3(*q) for q in ((-.080, -.080, -.018), (.080, -.080, -.018), (0, -.154, -.022), (-.052, -.112, -.095), (.052, -.112, -.095), (0, -.135, -.125), (0, -.150, -.06), (-.045, -.128, -.03), (.045, -.128, -.03), (-.082, -.01, -.03), (.082, -.01, -.03), (-.065, -.02, -.08), (.065, -.02, -.08))], V, {'cabeca': .85, 'mandibula': .15}); s.pedra(H + V3(0, .118, -.035), (.024, .020, .020), V, 'cabeca'); [s.pano([H + V3(sd * .01, .120, -.04), H + V3(sd * .035, .145, -.10), H + V3(sd * .040, .150, -.20)], (.016, .026, .022), (0, 1, 0), V, 'cabeca', 3, .006, .010, 1, .2) for sd in (1, -1)]; s.membro([H + V3(sd * .088, y, -.022) for sd, y in ((1, -.06), (1, .04))] + [H + V3(0, .125, -.030)] + [H + V3(sd * .088, y, -.022) for sd, y in ((-1, .04), (-1, -.06))], [(.016, .008)] * 5, V, 'cabeca', 4, Z, irr=0)
def avental(s):
    C, D = G.tom('#7a5030'), G.tom('#4a2e1a'); s.cap(s.gt(0, .036), [(-.085, 1.42), (.085, 1.42), (.130, 1.20), (.135, 1.06), (-.135, 1.06), (-.130, 1.20)], C, s.WT, [(0, 1.38, .010), (0, 1.15, .016)], friso=D, larg=.012); s.folha(0, .44, .135, .150, C, 'reta', .046, .22, D); s.cinto(D, G.tom('#a88a58'), f=.050, bolsas=(28, -28))
    for sd in (1, -1): s.membro([s.gt(0, .046)(sd * .075, 1.41), V3(sd * .105, -.175, 1.535), V3(sd * .100, -.075, 1.590), s.gt(180, .040)(sd * -.075, 1.45), s.gt(180, .040)(sd * -.02, 1.12)], [(.014, .008)] * 5, D, s.WT, 4, irr=0)
PECAS = {f'{p}_{t}' + ('' if f == 'a' else '_' + f): (globals()[f'{p}_{t}'], (f,)) for p in ('peito', 'pes', 'cabeca') for t in ('placa', 'couro', 'pano') for f in FS} | {n: (globals()[n], ()) for n in ('rosto', 'cabelo_curto', 'cabelo_longo', 'cabelo_coque', 'cabelo_base', 'barba', 'peito_nu', 'pes_nu', 'capa', 'mascara', 'avental')}
