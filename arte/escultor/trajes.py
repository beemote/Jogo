"""Trajes do Ferrovento feitos no Alfaiate. uso: trajes.py <raiz> <peça,peça|todos> [textura]"""
from alfaiate import *; from motor import _obj_
def ang(a): return math.radians(a)
class Costura(Atelie):
    def __init__(k): super().__init__(); k.WS, k.WC = k.K.WS, k.K.WC; k.zc = 1.105   # zc = altura da cintura
    # ------------------------------------------------ recortes
    def bracos(k, P, t, R=.098):   # > 0 depois da cava: cone limpo em volta do braço (t = fração do braço onde começa)
        r = np.full(len(P), -9.)
        for l in ('.L', '.R'): a, q = k.V.osso('braco' + l); d = q - a; L = np.linalg.norm(d); d = d / L; s = (P - a) @ d; ra = np.linalg.norm(P - a - np.outer(s, d), axis=1); r = np.maximum(r, np.minimum(s - t * L, R + .30 * np.maximum(s, 0) - ra))
        return r
    def gola(k, P, r=.085, desce=.0, V_=0.): q = P - k.nk - (0, -.012, .02 - desce); b = r - np.linalg.norm(q * (1, 1.0, .75), axis=1); return np.maximum(b, np.where(P[:, 1] < k.yq - .03, V_ * .55 - np.abs(P[:, 0]) - (k.nk[2] - P[:, 2]) * .42, -9.)) if V_ else b
    def dobra(k, s=1, f=.034): return lambda P: fluxo(P, (.12 * s, .1, 1), f, .26, 4 + s)
    # ------------------------------------------------ peças do corpo
    def camisa(k, cor, manga=.97, z0=1.0, fo=.006, gola=.074, mat='pano', alvo=1700, **a):
        def c(P):
            r = np.maximum.reduce([z0 - P[:, 2], k.gola(P, gola) * .3, P[:, 2] - k.nk[2] + .006 - .45 * (P[:, 1] - k.nk[1])])
            for l in ('.L', '.R'): u, q = k.V.osso('antebraco' + l); d = nz(q - u); r = np.maximum(r, np.where((P[:, 0] > 0) == (l == '.L'), (P - u) @ d - manga * np.linalg.norm(q - u), -9)) if manga > 0 else r
            return np.maximum(r, k.bracos(P, .55)) if manga <= 0 else r
        return k.roupa(mat, cor, ('peito', 'coluna', 'quadril', 'clavicula', 'pescoco', 'braco', 'antebraco'), c, fo, 16, alvo, dobra=k.dobra(), amp=.005, **a)
    def calca(k, cor, fo=.007, ate=.40, alvo=1100, **a): return k.roupa('pano', cor, ('coxa', 'canela', 'quadril'), lambda P: np.maximum(ate - P[:, 2], P[:, 2] - k.zc), fo, 14, alvo, dobra=k.dobra(2, .040), amp=.005, **a)
    def colete(k, mat, cor, fo=.016, z0=None, cava=.06, gola=.080, V_=.10, alvo=1300, lisa=46, bico=0., abre=0., **a):
        z0 = z0 or k.zc - .035
        def c(P): fr = P[:, 1] < k.yq; r = np.maximum.reduce([z0 - bico * np.exp(-(P[:, 0] / .055) ** 2) * fr - P[:, 2], k.gola(P, gola, V_=V_), k.bracos(P, cava)]); return np.maximum(r, np.where(fr, abre - np.abs(P[:, 0]), -9)) if abre else r
        return k.roupa(mat, cor, ('peito', 'coluna', 'quadril', 'clavicula', 'pescoco', 'braco'), c, fo, lisa, alvo, esp=.006, **a)
    def maos(k, cor=None, fo=None, ini=.90, **a):
        def c(P):
            r = np.full(len(P), 9.)
            for l in ('.L', '.R'): u, q = k.V.osso('antebraco' + l); d = q - u; L = np.linalg.norm(d); r = np.minimum(r, np.where((P[:, 0] > 0) == (l == '.L'), ini * L - (P - u) @ (d / L), 9))
            return r
        return k.roupa('couro' if cor is not None else 'pele', '#a87a5e' if cor is None else cor, ('mao', 'antebraco'), c, (.0028 if cor is not None else -.0005) if fo is None else fo, 0, 1700, esp=.003, **({} if cor is not None else dict(tinge=PELE)), **a)
    # ------------------------------------------------ saias e panos
    def saia(k, z0, z1, mat, cor, a0=-180., a1=180., fo=.020, abre=.22, ondas=9, amp=.012, seg=44, n=7, fase=0., barra=0., esp=.004, osso=None, folga=0., fim=None, **a):
        """Pano em volta do quadril entre os ângulos a0..a1 (0 = frente), abrindo para baixo com pregas que crescem."""
        cheia = a1 - a0 >= 359; A = np.linspace(ang(a0), ang(a1), seg, endpoint=not cheia); x, y = np.array((1., 0, 0)), np.array((0, -1., 0)); o = np.array((0, k.yq - .065, 0)); th = lambda A: math.pi / 2 - A; Z = np.linspace(0, 1, n) ** .9; X = []; r0 = None
        for h in Z:
            z = z0 + (z1 - z0) * h; r1 = np.zeros(seg)
            if z > .90: rr, _ = k.raios(o + (0, 0, z), x, y, 72, fo, .32); rr = np.minimum(rr, .225); rr = g1(rr, 2., mode='wrap'); r1 = np.interp(th(A) % T2, np.arange(73) * T2 / 72, np.r_[rr, rr[0]])
            r0 = r1 if r0 is None else r0; r = np.maximum(r0 + abre * (z0 - z), r1) + folga + amp * (.12 + .88 * h) * (np.sin(A * ondas + fase + .5 * np.sin(h * 2 + fase)) + .35 * np.sin(A * ondas * 2.1 + fase * 2)); zz = z - (barra * np.cos(A * 2) if barra else 0) * h - ((fim(A) if fim else 0) * h); X.append(o + (np.sin(A)[:, None] * x + np.cos(A)[:, None] * y) * r[:, None] + np.column_stack((0 * A, 0 * A, zz * np.ones(seg))))
        X = np.stack(X, 1); m = k.vira(grade(X, cheia, esp), o, np.array((0, 0, 1.))); return k.add(m, mat, cor, osso or k.WS, e=k._so(m, X, cheia), **a)
    def _so(k, m, X, cheia):   # debrum não corre na linha da cintura
        e = m[3]; V = m[0]; z = X[:, 0, 2].min() - .004; return np.array([q for q in e if V[q[0], 2] < z or V[q[1], 2] < z])
    def capuz_caido(k, cor, **a):   # capuz deitado nas costas e nos ombros
        pass
    # ------------------------------------------------ membros
    def bracal(k, mat, cor, t0=.18, t1=.90, fo=.013, sino=.012, tira=None, fiv=None, **a):
        for l in ('.L', '.R'):
            k.manga('antebraco' + l, t0, t1, fo, 7, 16, mat, cor, infla=lambda t, an: sino * sst(t0 + .25, t0, t) + .004 * sst(t1 - .1, t1, t), **a)
            if tira is not None: [k.manga('antebraco' + l, t, t + .075, fo + .006, 3, 16, 'couro', tira, infla=lambda q, an: sino * sst(t0 + .25, t0, q), esp=.003) for t in (t0 + .20, t1 - .20)]
    def bota(k, cor, alto=.30, dobra=.0, cor2=None, fo=.017, tiras=2, T=None, mat='couro', sola='#2a1a10', **a):
        """Bota inteira: sapato de forma própria, cano justo, canhão dobrado, tiras com fivela. alto = fração da canela onde o cano começa."""
        cor2 = cor_(cor, .72) if cor2 is None else cor2
        for l, s_ in (('.L', 1), ('.R', -1)):
            ft = k.V.osso('pe' + l)[0]; dv = np.array((s_ * .10, -1, 0)); dv /= np.linalg.norm(dv); la = np.array((-dv[1], dv[0], 0)); la = la if la[0] > 0 else -la; an = np.arange(17) * T2 / 16
            def forma(tab, base_z=0., mais=0.):
                L = []
                for s, w, h, dx in tab: c, q = np.cos(an), np.sin(an); z = h * (.5 + .5 * np.sign(q) * np.abs(q) ** .75); x = (w + mais) * np.sign(c) * np.abs(c) ** .75 * (1 - .30 * (z / h) ** 2); L.append(ft * (1, 1, 0) + dv * s + la * (x + dx * s_)[:, None] + np.column_stack((0 * z, 0 * z, z + base_z)))
                return np.array(L)
            tab = [(-.082, .012, .040, 0), (-.077, .030, .066, 0), (-.055, .042, .100, 0), (-.015, .046, .128, 0), (.030, .046, .134, 0), (.070, .048, .112, .002), (.110, .053, .090, .004), (.150, .056, .074, .004), (.190, .053, .064, .002), (.222, .040, .053, -.002), (.238, .020, .036, -.004), (.242, .006, .022, -.004)]
            X = forma(tab); V, F, N, e = grade(X); c0 = X.mean((0, 1)); F, N = (F[:, ::-1], -N) if ((V - c0) * N).sum() < 0 else (F, N); W = lambda P, l=l, ft=ft, dv=dv: (lambda s: {'pe' + l: 1 - sst(.10, .17, s), 'ponta' + l: sst(.10, .17, s)})((P - ft) @ dv); k.add((V, F, N), mat, cor, W, e=[], **{x: y for x, y in a.items() if x not in ('debrum', 'larg', 'linha')})
            Y = forma([(s, w, .016, dx) for s, w, h, dx in tab], 0., .006); V, F, N, e = grade(Y); c0 = Y.mean((0, 1)); F, N = (F[:, ::-1], -N) if ((V - c0) * N).sum() < 0 else (F, N); k.add((V, F, N), 'couro', sola, W, e=[])
            k.manga('canela' + l, alto, 1.02, fo, 9, 16, mat, cor, infla=lambda t, q: .010 * sst(alto + .30, alto, t) + .006 * sst(.80, 1., t) + .0025 * np.sin(t * 34) * sst(.62, .8, t), **a)
            if dobra: k.manga('canela' + l, alto - .02, alto + dobra, fo + .012, 4, 16, mat, cor2, infla=lambda t, q: .014 * sst(alto + dobra, alto, t) + .006 * sst(alto + dobra * .6, alto + dobra, t), **a)
            for i in range(tiras):
                t = .94 - .30 * i; p = k.manga('canela' + l, t - .035, t + .035, fo + .010, 3, 16, 'couro', cor2, esp=.003, infla=lambda q, u: .006 * sst(.80, 1., q)); X = p.X[4 if s_ > 0 else 12].mean(0); A_, B_ = k.V.osso('canela' + l); n = nz((X - A_) - nz(B_ - A_) * ((X - A_) @ nz(B_ - A_))); R = base_(n); k.add(tubo(np.array([X + n * .005 + R[:, 0] * .013 * c + R[:, 1] * .013 * q for c, q in ((1, 1), (-1, 1), (-1, -1), (1, -1))]), .0035, 5, True, n), 'ouro', (T or {'o': '#d9ab45'})['o'], 'canela' + l)
    def ombro(k, l, T, G_=1., laminas=3, cor=None, cor2=None, mat='aco', bico=.02, larg=100, alto=0., espinho=None, sulco=0., deb=None, **a):
        """Ombreira em cúpula: cada lâmina é uma casca lisa com beira virada."""
        s_, a0, q0, ax, up = k.K.ombro_eixo(l); ax = nz(ax * .80 + np.array((s_ * .35, 0, 0))); up = nz(up - ax * (up @ ax)); la = np.cross(ax, up); c = a0 + up * (.004 + alto) + (0, 0, .004); cor = T['m'] if cor is None else cor; cor2 = T['m2'] if cor2 is None else cor2; deb = cor_(T['o'] if deb is None else deb)
        perf = [[(-.100, .046), (-.086, .070), (-.055, .094), (-.012, .110), (.034, .116), (.066, .114), (.082, .122)]] + [[(.050 + .056 * i, .106 - .005 * i), (.080 + .056 * i, .104 - .006 * i), (.110 + .056 * i, .100 - .006 * i), (.124 + .056 * i, .106 - .006 * i)] for i in range(laminas - 1)]
        for i in reversed(range(laminas)):
            ph = np.linspace(-1, 1, 19); X = []
            for t, R in perf[i]:
                k_ = (t - perf[i][0][0]) / (perf[i][-1][0] - perf[i][0][0]); f = ph * ang(larg - 9 * i) * (1 - .16 * (1 - k_) ** 2); tt = t + bico * np.cos(ph * math.pi / 2) ** 4 * k_ ** 2 - .020 * np.abs(ph) ** 3 * k_; R_ = R + .010 * np.exp(-(ph / .10) ** 2) * (sulco if i == 0 else sulco * .5); X.append(c + ax * (tt * G_)[:, None] + (np.cos(f)[:, None] * up + np.sin(f)[:, None] * la) * (R_ * G_)[:, None])
            X = np.stack(X, 1); m = grade(X, False, .005, True, c); w = max(0, .62 - .28 * i); k.add(m, mat, cor if i % 2 == 0 else cor2, {'clavicula' + l: w, 'braco' + l: 1 - w}, debrum=deb, larg=.0095 * G_, **a); q = X[:, -1]; k.add(tubo(q[::2], .0036, 4), 'ouro' if mat == 'aco' else mat, deb, {'clavicula' + l: w, 'braco' + l: 1 - w})
            if i == 0: k.pino(X[4, 3], nz(X[4, 3] - c), .007, deb, {'clavicula' + l: w, 'braco' + l: 1 - w}); k.pino(X[14, 3], nz(X[14, 3] - c), .007, deb, {'clavicula' + l: w, 'braco' + l: 1 - w})
            if espinho and i == 0: [k.add(tubo([X[j, 3] - nz(X[j, 3] - c) * .01, X[j, 3] + nz(X[j, 3] - c) * espinho * .5, X[j, 3] + nz(X[j, 3] - c + up * .06) * espinho], [.016, .010, .0012], 7), mat, cor2, 'braco' + l) for j in (6, 9, 12)]
        return c, up, ax
    def pelos(k, cor, cor2, n=30, filas=6, comp=.058, r=.0150, R=.074, aberto=0., **_):
        """Gola de pele: rolo cheio e tufos finos deitados para baixo, a ponta sempre rente ao rolo."""
        rg = np.random.default_rng(7); L = []; c0 = k.nk + (0, .010, .004); RT = .036
        eixo = lambda a: c0 + np.array((math.sin(a) * (R + .024), -math.cos(a) * (R + .026), .014 - .034 * max(0, math.cos(a))))
        def pt(a, b): d = np.array((math.sin(a), -math.cos(a), 0)); return eixo(a) + (d * math.cos(b) + Z_ * math.sin(b)) * RT * (1, 1, .85), nz(d * math.cos(b) + Z_ * math.sin(b))
        for f in range(filas):
            b0 = ang(118 - 31 * f)
            for i in range(n):
                a = (i + .5 * (f % 2)) * T2 / n + rg.normal(0, .035); b = b0 + rg.normal(0, .08); C_ = comp * rg.uniform(.8, 1.25); db = C_ / RT; p, u = pt(a, b); q, v = pt(a + rg.normal(0, .06), b - db * .45); w, x = pt(a + rg.normal(0, .10), b - db * .85); L.append(k.mecha([p - u * .006, q + v * .006, w + x * .011], r * rg.uniform(.85, 1.2), 0, 0, 0, 4, .5, u, 3))
        L.append(tubo(np.array([eixo(a) for a in np.arange(28) * T2 / 28]), RT, 8, True)); cc = cor_(cor2)
        def pin(P, N, c, h): f = fluxo(P, (.2, .2, -1), .004, .06, 3); q = ruido(P * 26, 4); return c + np.clip(.45 + .30 * f + .35 * q, 0, 1)[:, None] * (cc - c), h + .0012 * f
        return k.tufos(L, 'cabelo', cor, lambda P: (lambda s: {'peito': .75 - .3 * s, 'clavicula.L': (.25 + .3 * s) * (P[:, 0] > 0), 'clavicula.R': (.25 + .3 * s) * (P[:, 0] <= 0)})(sst(.08, .2, np.abs(P[:, 0]))), pinta=pin)
    def domo(k, mat, cor, r=(.108, .130, .142), corte=None, c=(0, .004, .0), baixo=.0, abre=0., nu=40, nv=26, osso='cabeca', deforma=None, esp=.006, **a):
        """Casca de elmo ou capuz: cúpula lisa, abaixo do centro desce reta (baixo) abrindo; corte < 0 fica."""
        C_ = k.H + np.array(c); th = np.linspace(0, T2, nu, endpoint=False); v = np.linspace(0, 1, nv); X = np.zeros((nu, nv, 3))
        for j, q in enumerate(v):
            if q < .62: f = q / .62 * math.pi / 2; w, h = math.sin(max(f, .02)), math.cos(f) * r[2]
            else: u = (q - .62) / .38; w, h = 1 + abre * u ** 1.6, -baixo * u
            X[:, j] = C_ + np.column_stack((np.sin(th) * r[0] * w, -np.cos(th) * r[1] * w, 0 * th + h))
        X = deforma(X) if deforma else X; V, F, N, _ = grade(X, True); 
        if ((V - C_) * N).sum() < 0: F = F[:, ::-1]
        if corte is not None: V, F = ilhas_(*recorte(V, F, corte(V)))
        N = normais(V, F); V, F, N, e = engrossa(V, F, N, esp, .010); p = P_(V, F, mat, cor, osso, N=N, **a); p.bd = amostra(V, e); p.e = e; k.L.append(p); return p
    def chifre(k, Q, r, cor, osso='cabeca', mat='couro', aneis=9, lados=7):
        X = CubicSpline(np.linspace(0, 1, len(Q)), np.array(Q, float))(np.linspace(0, 1, 13)); u = np.linspace(0, 1, 13); R = r * (1 - u) ** .8 * (1 + .07 * np.sin(u * aneis * T2 * .5)) + .0008; b = cor_(cor)
        def pin(P, N, c, h): d = np.linalg.norm(P[:, None] - X[None], axis=2).argmin(1) / 12; f = np.sin(np.linalg.norm(P - X[0], axis=1) * 260); return b * (.55 + .75 * d + .10 * f)[:, None], h + .0008 * f
        return k.add(tubo(X, R, lados, False, None, 1.), mat, cor, osso, pinta=pin)
    def gola_alta(k, mat, cor, alto=.13, abre=.07, a0=48, a1=312, R=.088, pontas=0., seg=30, **a):
        th = np.linspace(ang(a0), ang(a1), seg); X = []
        for u in np.linspace(0, 1, 6): w = R + abre * u ** 1.5; h = alto * u * (.55 + .45 * np.sin((th - th[0]) / (th[-1] - th[0]) * math.pi) ** .7) + pontas * u ** 2 * np.abs(np.cos(th * 3)); X.append(k.nk + np.column_stack((np.sin(th) * w * 1.05, .010 - np.cos(th) * w, h + .002 + .030 * np.clip(-np.cos(th), -1, 1))))
        X = np.stack(X, 1); m = grade(X, False, .006); return k.add(m, mat, cor, {'peito': .65, 'clavicula.L': .175, 'clavicula.R': .175}, **a)
    def gorjal(k, cor, T, alto=.055, **a):
        th = np.arange(26) * T2 / 26; X = np.stack([k.nk + np.column_stack((np.sin(th) * (.074 + w), .012 - np.cos(th) * (.080 + w), h - (.035 if h > 0 else .006) * np.maximum(np.cos(th), 0) + 0 * th)) for w, h in ((.040, -.030), (.026, -.018), (.010, -.004), (.006, alto * .5), (.012, alto))], 1); m = grade(X, True, .005, False, k.nk); return k.add(m, 'aco', cor, {'peito': .8, 'clavicula.L': .1, 'clavicula.R': .1}, **{**deb(T, .008, False), **a})
    def manto(k, mat, cor, R=.25, fo=.026, onda=.0, n=12, alvo=900, desce=.05, **a):   # mantelete dos ombros
        def c(P): q = P - k.nk; an = np.arctan2(q[:, 0], -q[:, 1]); return np.maximum(np.hypot(q[:, 0] * .86, q[:, 1] * 1.05) + .75 * np.maximum(-q[:, 2] - desce, 0) - R - onda * np.abs(np.cos(an * n / 2)), .076 - np.linalg.norm(q * (1, 1, .8) - (0, .012, 0), axis=1))
        return k.roupa(mat, cor, ('peito', 'clavicula', 'pescoco', 'braco'), c, fo, 60, alvo, dobra=k.dobra(3, .045), amp=.004, **a)
    def folhas(k, cor, cor2, R0=.095, filas=4, n=20, comp=.095, r=.026, fo=.022, mat='pano', ach=.14):   # camadas de folhas ou penas sobre os ombros
        rg = np.random.default_rng(3); L = []; cc = cor_(cor2)
        for f in reversed(range(filas)):
            for i in range(n):
                a = (i + .5 * (f % 2)) * T2 / n; d = np.array((math.sin(a), -math.cos(a), 0)); p = k.nk + d * (R0 + .036 * f) * (1.22, .95, 1) + Z_ * (.05 - .030 * f); X = [k.V.cola(p + d * comp * u * rg.uniform(.9, 1.1) * (1, .7, 1) - Z_ * comp * .62 * u, fo + .010 * u + .004 * (filas - f))[0][0] for u in (0, .5, 1)]; L.append(k.mecha(X, r * rg.uniform(.9, 1.1), 0, 0, 0, 5, ach, nz(d + Z_), 5))
        def pin(P, N, c, h): v = sst(.02, .30, np.linalg.norm(P - k.nk, axis=1)); q = ruido(P * 22, 4); return c + np.clip(v * .9 + .3 * q - .2, 0, 1)[:, None] * (cc - c), h
        return k.tufos(L, mat, cor, k.V.W, pinta=pin)
    def escarcela(k, T, n=3, z=None, alto=.062, abre=.22, a0=-180, a1=180, **a):   # saia de lâminas de aço
        z = z or k.zc - .005
        for i in reversed(range(n)): k.saia(z - i * alto * .80, z - i * alto * .80 - alto, 'aco', T['m'] if i % 2 == 0 else T['m2'], a0, a1, .030 + .006 * (n - i) + .002, abre, 0, 0, 34, 3, folga=abre * i * alto * .8, **{**deb(T, .007, False), **a})
    def coxote(k, T, z0=None, z1=.70, c=62, w=58, cor=None, **a):   # placa solta de cada lado do quadril
        for s_ in (1, -1): k.saia(z0 or k.zc - .01, z1, 'aco', T['m'] if cor is None else cor, s_ * c - w / 2, s_ * c + w / 2, .040, .26, 0, 0, 14, 6, fim=lambda A: .045 * np.cos((np.degrees(A) - s_ * c) / w * math.pi) ** 1., **{**deb(T, .010), **a})
    def tabardo(k, cor, T, z1=.40, w=44, ponta=.05, tras=True, z0=None, mat='pano', fo=.040, **a):
        for c in ((0, 180) if tras else (0,)): k.saia(z0 or k.zc - .01, z1, mat, cor, c - w / 2, c + w / 2, fo + .016, .265, 5, .006, 18, 9, folga=.004, fim=lambda A: ponta * (1 - np.abs((np.degrees(A) - c) / w * 2)), **{**deb(T, .014), **a})
    def joelho(k, T, s=1., cor=None, bico=.0, **a):
        for l in ('.L', '.R'):
            p = k.V.osso('canela' + l)[0]; n = np.array((0, -1, .08)); R = base_(n); th = np.arange(16) * T2 / 16; X = np.stack([p + (0, -.012, .004) + (np.cos(th)[:, None] * R[:, 0] * .056 + np.sin(th)[:, None] * R[:, 1] * .068) * w * s + R[:, 2] * (d * s + bico * (w < .1)) for w, d in ((.02, .068), (.35, .064), (.68, .052), (.90, .032), (1.0, .010), (1.12, .014))], 1); m = grade(X, True, .004, False, p); k.add(m, 'aco', T['m'] if cor is None else cor, {'coxa' + l: .5, 'canela' + l: .5}, **{**deb(T, .007, False), **a}); k.pino(p + (0, -.012, .004) + R[:, 2] * (.070 * s + bico), n, .009, T['o'], {'coxa' + l: .5, 'canela' + l: .5})
    def greva(k, T, fo=.020, t0=.10, t1=.95, cor=None, quilha=.012, **a):
        for l in ('.L', '.R'): k.manga('canela' + l, t0, t1, fo, 8, 16, 'aco', T['m'] if cor is None else cor, infla=lambda t, an: .012 * sst(t0 + .22, t0, t) + .010 * sst(.78, .98, t) + quilha * np.exp(-(an / .35) ** 2), **{**deb(T, .009), **a})
    def coxa_aco(k, T, t0=.38, t1=.86, **a):
        for l in ('.L', '.R'): k.manga('coxa' + l, t0, t1, .020, 6, 16, 'aco', T['m2'], abre=.9, infla=lambda t, an: .008 * np.exp(-(an / .4) ** 2), **{**deb(T, .008), **a})
    def fita(k, cor, u=.45, z1=.52, w=9, T=None, ab=.27, **a):   # ponta de faixa caindo do cinto
        c = math.degrees(u); k.saia(k.zc - .015, z1, 'pano', cor, c - w, c + w, .050, ab, 6, .006, 8, 8, folga=.012, **(deb(T, .008, False) if T else {}), **a)
    def cinto(k, cor, T, larg=.030, fo=.034, fiv=True, bolsas=(1.05, -1.0), **a):
        b = k.cinta((0, k.yq - .065, k.zc - .02), (0, 0, 1), larg, fo, cor=cor, debrum=cor_(cor, 1.7), larg=.006, **a); fiv and k.fivela(b, cor=T['o'], w=larg, h=larg * 1.2); [k.bolsa(b, math.pi / 2 + u, .95 - .1 * i, cor_(T['c'], 1.15)) for i, u in enumerate(bolsas)]; return b
    def frente(k, x, z, fo): return k.V.cola((x, k.yq - .24, z), fo)
def deb(T, larg=.011, linha=True, f=1.): return dict(debrum=cor_(T['o'], f), larg=larg, linha=cor_(T['o'], f) if linha else None)
def arabesco(z0=-9, z1=9, e=1., cx=0., brasa=False):   # gravação: volutas espelhadas dentro de uma zona; brasa = rachaduras
    def g(P, N):
        z = sst(z0, z0 + .012, P[:, 2]) * sst(z1, z1 - .012, P[:, 2])
        if brasa: a, _, _ = celulas(P * (1, 1, .8), .046, 5); return sst(.10, .035, a) * z, z * .5
        u, v = np.abs(P[:, 0] - cx) / e, P[:, 2] / e; f = np.sin(92 * u + 2.3 * np.sin(64 * v + 1)) + np.cos(80 * v + 2.3 * np.sin(74 * u)); return sst(.46, .24, np.abs(f)) * z * .85, z
    return g
# ================================================================ ROSTO E CABELO
def rosto(k, f=None):
    """Cabeça de herói: pele com cor viva, olho com íris, cílio e pálpebra, sobrancelha em fios."""
    H_, J = k.H, k.J; e1 = J['eye.L'][0]; ex, ez = abs(e1[0]), e1[2]; jb = J['jaw'][1]; W = k.V.W
    def corte(P): q = P - k.nk; return np.linalg.norm(q * (1 / .150, 1 / .160, 1 / .115), axis=1) * .11 - .11 if 0 else np.maximum(k.nk[2] - .055 - .10 * np.clip(-(P[:, 1] - k.nk[1] + .02), 0, .1) - P[:, 2], np.where(P[:, 2] < k.nk[2] + .03, np.abs(P[:, 0]) - .115, -9))
    base = cor_('#b07f63')
    def pin(P, N, c, h):
        x = np.abs(P[:, 0]); z = P[:, 2]; fr = P[:, 1] < H_[1] - .02; g = lambda cx, cz, rx, rz: np.exp(-((x - cx) / rx) ** 2 - ((z - cz) / rz) ** 2) * fr; mis = lambda c, m, q: c + m[:, None] * (np.array(q) - c)
        bz = jb[2] + .047; c = mis(c, .34 * g(.042, ez - .036, .020, .018), (.80, .42, .34)); c = mis(c, .30 * g(0, ez - .042, .013, .016), (.80, .44, .36)); c = mis(c, .30 * g(ex, ez + .002, .024, .015), (.46, .26, .22)); la = sst(1.08, .72, np.hypot(P[:, 0] / .0255, (z - bz) / .0098)) * fr; c = mis(c, .80 * la, (.62, .30, .27)); c = mis(c, .70 * sst(.0016, .0004, np.abs(z - bz - .0004)) * sst(.026, .020, x) * fr, (.26, .10, .09))
        ox, oz = ex + .001, ez - .0040; ab = np.hypot((x - ox) / .0150, (z - oz) / .0062); cil = sst(.62, .85, ab) * sst(1.42, 1.18, ab) * sst(-.0010, .0020, z - oz) * fr; c = mis(c, .92 * cil, (.05, .032, .028)); inf = sst(.70, .90, ab) * sst(1.25, 1.05, ab) * sst(.001, -.002, z - oz) * fr; c = mis(c, .40 * inf, (.28, .14, .12)); so = sst(.0062, .0030, np.abs(z - ez - .0225 + .0055 * ((x - ex) / .022) ** 2)) * sst(.026, .020, np.abs(x - ex - .001)) * fr; c = mis(c, .35 * so, (.16, .10, .08)); barb = sst(.004, -.02, z - bz + .004) * sst(.0, .03, -(P[:, 1] - H_[1] + .03)) * sst(k.nk[2] + .025, k.nk[2] + .06, z); c = mis(c, .10 * barb, (.40, .33, .32)); return c, h
    v = k.v0; m = (k.peso('cabeca', 'pescoco', 'mandibula', 'peito', 'clavicula') > .5) & (corte(v) < .02); t = k.t0[m[k.t0].all(1)]; V, F = recorte(v, t, corte(v)); al = np.bincount(np.unique(F, return_inverse=True)[1].ravel()); N = normais(V, F); print('rosto', len(F))
    o = _obj_('t', V, F); aplicar(o, 'DECIMATE', ratio=min(1, 7000 / len(F))); me = o.data; me.calc_loop_triangles(); V = np.array([q.co[:] for q in me.vertices]); F = np.array([q.vertices[:] for q in me.loop_triangles]); bpy.data.objects.remove(o); N = normais(V, F); k.L.append(P_(V, F, 'pele', base, W, N=N, tinge=PELE, pinta=pin))
    e1 = np.array(e1); r_ = np.sort(np.linalg.norm(v - e1, axis=1))[:14].mean(); print('olho', r_)
    def iris(P, N, c, h):
        s_ = np.sign(P[:, 0]); dx = np.abs(P[:, 0]) - ex - .0008; dz = P[:, 2] - ez + .0050; q = np.hypot(dx, dz) / 1.12; mis = lambda c, m, x: c + m[:, None] * (np.array(x) - c); c = np.repeat(np.array([[.88, .86, .84]]), len(P), 0) * (1 - .35 * sst(-.001, .007, dz))[:, None]; rai = ruido(np.column_stack((np.arctan2(dz, dx) * 5, q * 90, q * 0)), 3); c = mis(c, sst(.0069, .0062, q), (.10, .30, .42)); c = mis(c, sst(.0066, .0058, q) * sst(.002, -.005, dz) * .75, (.35, .68, .78)); c = c * (1 + .18 * rai * sst(.0066, .006, q))[:, None]; c = mis(c, sst(.0053, .0063, q) * sst(.0075, .0066, q) * .85, (.02, .05, .08)); c = mis(c, sst(.0030, .0024, q), (.01, .01, .012)); return mis(c, sst(.0019, .0011, np.hypot(dx * s_ - .0024, dz - .0026)), (1., 1., 1.)), h
    k.L += [P_(*bola((s_ * (ex + .0008), e1[1] + .0030, ez - .0040), .0195, None, 16, 12)[:2], 'olho', '#ddd8d0', 'cabeca', pinta=iris, tinge=PELE) for s_ in (1, -1)]
    L = []   # sobrancelha em fios deitados
    for s_ in (1, -1):
        for i in range(9): u = i / 8; p, n_ = k.V.cola((s_ * (ex - .020 + .043 * u), H_[1] - .12, ez + .0165 + .0092 * math.sin(u * 2.1) - .0015 * u), .0005); p = p[0]; d = np.array((s_ * 1., .10 + .5 * u, .50 - .95 * u)); L.append(k.mecha([p - n_[0] * .001, p + d * .008 + n_[0] * .0004, p + d * .016 - n_[0] * .001], .0056, 0, 0, 0, 4, .32, n_[0], 4))
    k.tufos(L, 'couro', '#2e1c14', 'cabeca')
CAB2 = '#8c8780'
def _cr(k, a, h): q = math.sqrt(max(.03, 1 - (h / .134) ** 2)); return k.H + np.array((S(a) * .090 * q, .006 - C(a) * .108 * q, h))
def touca(k, fo=.0025, desce=.0):   # base do cabelo com a linha natural da testa, têmpora e nuca
    H_ = k.H; ez = k.J['eye.L'][0][2]
    def corte(P): x = np.abs(P[:, 0]); y = P[:, 1] - H_[1]; return np.maximum(ez + .070 - .016 * sst(.0, .035, x) * sst(.075, .04, x) - (.105 + desce) * sst(-.058, .020, y) - (.050 + desce) * sst(.03, .09, y) - P[:, 2], .0)
    c = lambda P: ez + .058 - .09 * sst(-.066, .012, P[:, 1] - H_[1]) - .055 * sst(.03, .09, P[:, 1] - H_[1]) - P[:, 2]
    k.roupa('cabelo', cor_(CAB2, .88), ('cabeca',), c, fo, 10, 700, esp=.003, osso='cabeca', eixo=(0, .8, -.6))
def _mecha(k, raiz, passos, r, L, osso=None, solta=.008, n=7, ach=.30, lados=6):
    P = [np.array(raiz, float)]; [P.append(P[-1] + np.array(d, float)) for d in passos]; P = np.array(P); X = CubicSpline(np.linspace(0, 1, len(P)), P)(np.linspace(0, 1, n)); u = np.linspace(0, 1, n)
    for i in range(n):
        y, N = k.V.cola(X[i], .005 + solta * math.sin(math.pi * min(u[i] * 1.1, 1)) ** .7); y = y[0]
        if np.linalg.norm(y - k.H) > np.linalg.norm(X[i] - k.H) or i < 2: X[i] = y
    X[1:-1] = .25 * X[:-2] + .5 * X[1:-1] + .25 * X[2:]; up = nz(X - (k.H + (0, 0, -.02)) * (1, 1, 1)); up[:, 2] *= .5; R = 1.6 * r * np.maximum((1 - u ** 3) ** .8, .04) * (.60 + .40 * np.sin(np.pi * np.minimum(u * 1.4 + .15, 1))); V, F, N = tubo(X, R, lados, False, up, ach, False); k._id = getattr(k, '_id', 0) + 1; w = lados + 1; k._fio[id(V)] = np.column_stack((np.tile(np.arange(w) / lados, n), np.repeat(u, w), np.full(n * w, k._id))); k._vivo.append(V); L.append((V, F, N))
def cabelo_curto(k, f=None):   # para trás, topete alto e lados rentes
    touca(k); r = np.random.default_rng(3); L = []
    for h, am, n, r0, al, co in ((.058, .80, 10, .018, .040, 1.), (.092, 1.0, 9, .021, .034, 1.05), (.112, 1.35, 9, .022, .026, 1.), (.128, 2.4, 9, .022, .012, .9)):
        for i in range(n): a = -am + 2 * am * i / (n - 1) + r.normal(0, .04); s_ = S(a); _mecha(k, _cr(k, a, h), [(s_ * .010, -.010 + .016 * abs(s_), al), (s_ * .012 + .004, .034 * co, al * .45), (s_ * .008 + .003, .046 * co, -.016), (s_ * .002, .032 * co, -.040)], r0 * r.uniform(.9, 1.1), L, solta=.016)
    for s_ in (1, -1):
        for j in range(2):
            for i in range(7): a = s_ * (1.12 + .29 * i); _mecha(k, _cr(k, a, .078 - .030 * j), [(s_ * .002, .014, -.010), (0, .018, -.020), (-s_ * .002, .012, -.022)], .0155, L, solta=.004, n=5)
    for h, n, am in ((.040, 8, 1.15), (.070, 8, 1.2), (.098, 8, 1.3), (.122, 7, 1.4)):   # nuca e redemoinho: fecham a parte de trás
        for i in range(n): a = math.pi - am + 2 * am * i / (n - 1) + r.normal(0, .04); _mecha(k, _cr(k, a, h), [(S(a) * .010, -C(a) * .016, -.014), (S(a) * .006, -C(a) * .010, -.024), (0, -C(a) * .002, -.024)], .0195, L, solta=.006, n=6)
    k.tufos(L, 'cabelo', CAB2, 'cabeca')
def cabelo_base(k, f=None):   # só a base e os lados: vai por baixo de chapéu e coroa
    touca(k); r = np.random.default_rng(3); L = []
    for s_ in (1, -1):
        for j in range(2):
            for i in range(7): a = s_ * (1.12 + .29 * i); _mecha(k, _cr(k, a, .070 - .030 * j), [(s_ * .002, .012, -.010), (0, .016, -.020), (-s_ * .002, .012, -.022)], .0150, L, solta=.002, n=5)
    k.tufos(L, 'cabelo', CAB2, 'cabeca')
def cabelo_longo(k, f=None):   # solto até o ombro, repartido ao lado
    touca(k); r = np.random.default_rng(5); L = []; H_ = k.H; W = lambda P: (lambda s: {'cabeca': s, 'peito': 1 - s})(sst(-.24, -.07, P[:, 2] - H_[2]))
    for cam, (n, r0, comp) in enumerate(((21, .026, .27), (19, .024, .22), (15, .022, .17))):
        for i in range(n):
            a = math.radians(50 + 260 * i / (n - 1)) + r.normal(0, .03); s_, c_ = S(a), -C(a); lat = abs(s_); L_ = comp * r.uniform(.93, 1.06); yy = c_ * .078; p = H_ + np.array((.012 + s_ * .006, yy, .136 * math.sqrt(1 - (yy / .112) ** 2))); _mecha(k, p, [(s_ * .058, c_ * .016, -.016 - .002 * cam), (s_ * .030, c_ * .036, -.070), (s_ * .010, .006 + c_ * .012, -.090), (s_ * .012, .010, -L_ * .32), (-s_ * .014, -.014, -L_ * .30)], r0, L, None, .014, 9)
    for s_ in (1, -1): [_mecha(k, H_ + (.012 + s_ * .003, -.074 - .009 * j, .098 - .013 * j), [(s_ * .034, -.004 + .004 * j, -.008), (s_ * .034, .022, -.034), (s_ * .012, .014, -.066), (s_ * .000, .004, -.055)], .019, L, None, .008, 8) for j in range(3)]
    k.tufos(L, 'cabelo', CAB2, W)
def cabelo_coque(k, f=None):   # puxado para trás e preso no alto, com franja
    touca(k); r = np.random.default_rng(6); L = []; H_ = k.H; b = H_ + (0, .100, .112)
    for a in np.linspace(-2.75, 2.75, 24): p = _cr(k, a, .068 - .075 * sst(1.0, 1.7, abs(a))); d = b - p; _mecha(k, p, [d * .30 + (S(a) * .014, 0, .016), d * .36 + (0, 0, .010), d * .34 - (S(a) * .014, 0, .026)], .0185, L, solta=.007, n=6)
    for i in range(11): a = i * T2 / 11; q = b + (0, .012, .016); _mecha(k, q + (C(a) * .012, -.010, S(a) * .012), [(C(a) * .036, .006, S(a) * .036), (C(a + .7) * .022, .030, S(a + .7) * .022), (-C(a) * .020, .016, -S(a) * .020)], .019, L, solta=0, n=6)
    for s_ in (1, -1): [_mecha(k, H_ + (s_ * (.022 + .012 * j), -.094 + .006 * j, .066 - .002 * j), [(s_ * .024, .004, -.006), (s_ * .018, .016, -.036), (-s_ * .002, .008, -.050 - .01 * j)], .0105, L, None, .005) for j in range(2)]
    k.tufos(L, 'cabelo', CAB2, 'cabeca'); a = np.arange(12) * T2 / 12; k.add(tubo(b + np.column_stack((np.cos(a) * .034, 0 * a - .004, np.sin(a) * .034)), .0075, 6, True, np.array((0, 1., 0))), 'ouro', '#d6a44a', 'cabeca')
def barba(k, f=None):   # barba cheia em mechas curtas
    H_ = k.H; jb = k.J['jaw'][1]; bz = jb[2] + .047; r = np.random.default_rng(4); L = []; W = {'mandibula': .75, 'cabeca': .25}
    c = lambda P: np.maximum.reduce([P[:, 2] - (bz + .013 + .62 * np.clip(np.abs(P[:, 0]) - .034, 0, 1)), P[:, 1] - H_[1] + .004, -(np.hypot(P[:, 0] / .030, (P[:, 2] - bz + .0005) / .0088) - 1) * .012, jb[2] - .026 - P[:, 2]]); k.roupa('cabelo', cor_(CAB2, .7), ('mandibula', 'cabeca', 'pescoco'), c, .0035, 4, 900, esp=.003, osso=W, eixo=(0, -.2, -1))
    for cam, (n, z, co) in enumerate(((13, .000, .050), (12, .014, .040), (11, .030, .034))):
        for i in range(n): a = math.radians(-78 + 156 * i / (n - 1)); p = k.V.cola(jb + (S(a) * .064, .045 - .064 * C(a), z + .030 * abs(S(a)) ** 2), .003)[0][0]; if_ = co * (.70 + .45 * C(a)) * r.uniform(.9, 1.1); L.append(k.mecha([p, p + (S(a) * .006, -.010 * C(a), -if_ * .5), p + (-S(a) * .006, -.006 * C(a) + .004, -if_)], .0125, 0, 0, 0, 5, .5, (S(a), -C(a), .1), 5))
    vf = k.v0[k.peso('cabeca', 'mandibula') > .3]
    def frente(x, z, d): m = vf[(np.abs(vf[:, 0] - x) < .007) & (np.abs(vf[:, 2] - z) < .005) & (vf[:, 1] < H_[1])]; return np.array((x, m[:, 1].min() - d, z))
    for s_ in (1, -1):
        for j in range(4): zz = bz + .0125 - .0018 * j; L.append(k.mecha([frente(s_ * (.001 + .005 * j), zz, .001), frente(s_ * (.012 + .005 * j), zz - .001, .004), frente(s_ * (.023 + .004 * j), zz - .009 - .002 * j, .003), frente(s_ * (.029 + .003 * j), zz - .022 - .002 * j, .002)], .0052, 0, 0, 0, 6, .50, (0, -1, .2), 5))
    k.tufos(L, 'cabelo', CAB2, W)
# ================================================================ PLACA
def peito_placa(k, f):
    T = TEMA['placa'][f]; esc = cor_(T['c'], .62); gr = dict(grava=arabesco(1.26, 1.50, brasa=f == 'd')) if f in 'def' else {}
    k.camisa(cor_(T['p'], .8), mat='pano' if f != 'c' else 'couro'); k.maos(cor_(T['c'], .8))
    k.saia(k.zc + .01, .72 if f in 'ac' else .66, 'pano', cor_(T['p'], .85), -178, 178, .016, .24, 10, .012, 40, **(deb(T) if f != 'a' else dict(debrum=cor_(T['p'], .6))))
    k.colete('aco', T['m'], .024 if f != 'c' else .021, V_=0, gola=.088, cava=.03, bico=.05, lisa=52, **deb(T, .012), **gr)
    k.colete('aco', T['m2'], .034, k.zc + .10, .16, .16, .0, 800, 60, bico=-.05, **deb(T, .010)) if f in 'bef' else None
    if f in 'ab': k.escarcela(T, 3)
    if f == 'c': k.saia(k.zc, .62, 'couro', T['c'], 25, 335, .034, .26, 13, .014, 44, debrum=esc, fim=lambda A: .05 * np.abs(np.sin(A * 7)))
    if f in 'def': k.escarcela(T, 2); k.coxote(T, z1=.72 if f != 'f' else .70, **(dict(grava=arabesco(.74, 1.0, brasa=f == 'd')) if f != 'e' else {}))
    if f in 'bdef': k.tabardo(T['p2'], T, {'b': .46, 'd': .34, 'e': .32, 'f': .30}[f], 50 if f != 'd' else 42, .10 if f == 'd' else .05)
    b = k.cinto(esc, T, .032, .044, bolsas=(1.05, -1.0) if f in 'abc' else ()); k.gorjal(T['m2'], T, .050 if f != 'c' else .03)
    G_ = dict(a=1.0, b=1.08, c=1.08, d=1.18, e=1.16, f=1.24)[f]; n = dict(a=2, b=3, c=2, d=3, e=3, f=3)[f]
    for l in ('.L', '.R'):
        c, up, ax = k.ombro(l, T, G_, n, sulco=.8 if f in 'def' else 0, bico=.05 if f in 'de' else .02, espinho={'c': .07, 'd': .10}.get(f), **(dict(grava=arabesco(brasa=f == 'd')) if f in 'df' else {}))
        if f in 'ef': k.gema(c + up * .121 * G_ + ax * .012, up, .020, T, 'braco' + l)
    for l in ('.L', '.R'):
        k.manga('antebraco' + l, .12, .92, .017, 7, 16, 'aco', T['m'], infla=lambda t, an: .020 * sst(.42, .12, t) + .006 * sst(.8, .92, t) + .008 * np.exp(-(an / .4) ** 2), verso=True, **deb(T, .009), **(dict(grava=lambda P, N: arabesco()(P, N)) if f in 'f' else {})); a0, q0 = k.V.osso('antebraco' + l); d = nz(q0 - a0); n_ = nz(np.array((0, .9, .2)) - d * d[1] * .9); R = base_(n_, d); k.add(bola(a0 + n_ * .030, (.052, .058, .046), R, 10, 6), 'aco', T['m2'], {'braco' + l: .5, 'antebraco' + l: .5})
    if f == 'b': k.pelos('#4a3a2a', '#a58a66', R=.082)
    if f == 'c':
        k.pelos('#3a2a20', '#8a6a4a', R=.088); b = k.cinta((0, k.yq - .07, 1.30), nz(np.array((-.58, .10, .80))), .022, .036, cor=esc, debrum=cor_(T['c'], 1.6), larg=.005); k.fivela(b, math.pi / 2 - .25, .022, .024, T['o'])
        for i in range(7): x = -.09 + .03 * i; q, n_ = k.frente(x, 1.40 - .045 * math.cos(x * 14), .034); k.chifre([q[0], q[0] + (0, -.012, -.030), q[0] + (0, -.004, -.060 - .012 * (i % 2))], .010, T['o'], 'peito', aneis=3, lados=5)
    if f == 'd': k.gola_alta('aco', T['m'], .15, .06, 66, 294, .100, .05, **deb(T, .009)); q, n_ = k.frente(0, 1.36, .030); k.gema(q[0], n_[0], .030, T, 'peito')
    if f == 'e': q, n_ = k.frente(0, 1.37, .042); k.gema(q[0], n_[0], .030, T, 'peito')
    if f == 'f': k.gola_alta('pano', T['p2'], .13, .06, 60, 300, .100, **deb(T, .012)); q, n_ = k.frente(0, 1.36, .044); k.gema(q[0], n_[0], .032, T, 'peito'); [k.add(tubo([q[0] + (s_ * .034, 0, .004), k.frente(s_ * .085, 1.39, .042)[0][0], k.frente(s_ * .135, 1.43, .040)[0][0]], [.010, .008, .003], 6), 'ouro', T['o'], 'peito') for s_ in (1, -1)]
def pes_placa(k, f):
    T = TEMA['placa'][f]; k.calca(cor_(T['p'], .6)); gv = dict(grava=arabesco(brasa=f == 'd')) if f in 'df' else {}
    if f == 'c': k.bota(T['c'], .22, .16, T=T, debrum=cor_(T['c'], .55), larg=.009); k.greva(T, .026, .26, .78, quilha=.016)
    else: k.bota(T['m2'], .50, 0, mat='aco', tiras=0, T=T, sola='#241a16'); k.greva(T, **gv)
    k.joelho(T, 1.08 if f in 'def' else .95, bico=.03 if f == 'd' else 0); k.coxa_aco(T) if f not in 'c' else None
    if f in 'ef': [k.gema(k.V.cola(k.V.osso('canela' + l)[0] * .72 + k.V.osso('canela' + l)[1] * .28 + (0, -.1, 0), .036)[0][0], (0, -1, 0), .015, T, 'canela' + l) for l in ('.L', '.R')]
    if f == 'e': [k.chifre([p := k.V.osso('pe' + l)[0] + (s_ * .055, .01, .06), p + (s_ * .03, .05, .05), p + (s_ * .035, .10, .12)], .016, T['o'], 'pe' + l, 'ouro', 0) for l, s_ in (('.L', 1), ('.R', -1))]
def _face(k, w=.050, z0=.040, z1=-.20, w2=None):   # > 0 na abertura do rosto
    def g(P): q = P - k.H; ww = np.interp(q[:, 2], (z1, z0), (w2 or w, w)); return np.where(q[:, 1] < -.005, np.minimum(ww - np.abs(q[:, 0]), np.minimum(z0 - q[:, 2] - .25 * np.abs(q[:, 0]), q[:, 2] - z1)), -9)
    return g
def cabeca_placa(k, f):
    T = TEMA['placa'][f]; H_ = k.H; ez = k.J['eye.L'][0][2] - H_[2]; gv = dict(grava=arabesco(brasa=f == 'd')) if f in 'df' else {}; D = deb(T, .010); r = (.106, .132, .142)
    fundo = lambda P, a=.095, b=.135: (H_[2] - a - (b - a) * sst(.0, .09, P[:, 1] - H_[1])) - P[:, 2]
    if f in 'abc':
        F = _face(k, .062, .036); k.domo('aco', T['m'], r, lambda P: np.maximum(F(P), fundo(P, .055 if f == 'c' else .125)), baixo=.15, abre=.10, **D); k.domo('pano', cor_(T['p'], .6), (.100, .124, .134), lambda P: np.maximum(_face(k, .058, .030)(P), fundo(P, .06, .09)), baixo=.15)
        k.add(tubo([H_ + (0, -.134, .060), H_ + (0, -.142, .030), H_ + (0, -.146, -.012)], [.010, .012, .015], 6, False, (0, -1, 0), .45), 'aco', T['o'] if f != 'a' else T['m2'], 'cabeca')
        k.add(tubo([H_ + (0, .004 - .136 * C(a), .147 * S(a)) for a in np.linspace(.35, math.pi - .1, 12)], .0085, 6), 'ouro', T['o'], 'cabeca')
        if f == 'b': L = [k.mecha([p := H_ + (0, .004 - .134 * C(a), .144 * S(a)), p + (0, -.03 * C(a) + .03, .060 * S(a) + .012), p + (rg * .010, .075 - .03 * C(a), .050 * S(a) - .015)], .017, 0, 0, 0, 6, .5, (1, 0, 0), 5) for a, rg in zip(np.linspace(.8, 2.9, 17), np.random.default_rng(2).normal(0, 1, 17))]; k.tufos(L, 'cabelo', T['p2'], 'cabeca')
        if f == 'c': [k.chifre([H_ + (s_ * .096, -.01, .060), H_ + (s_ * .165, -.02, .075), H_ + (s_ * .205, -.06, .130), H_ + (s_ * .195, -.11, .205)], .032, T['o']) for s_ in (1, -1)]; [k.add(tubo([H_ + (s_ * .098, -.01, .060) , H_ + (s_ * .110, -.012, .062)], .036, 9), 'ouro', T['m2'], 'cabeca') for s_ in (1, -1)]
        if f == 'b': [k.pino(H_ + (s_ * .108, .0, .0), (s_, 0, 0), .016, T['o'], 'cabeca') for s_ in (1, -1)]
    else:
        olho = lambda P: np.where(P[:, 1] < H_[1] - .03, .0085 + (.10 * np.abs(P[:, 0]) if f == 'd' else 0) - np.abs(P[:, 2] - H_[2] - ez - .16 * np.abs(P[:, 0]) + .004), -9); resp = lambda P: np.where((P[:, 1] < H_[1] - .03) & (P[:, 2] < H_[2] + ez - .03), .0045 - np.abs(P[:, 0]), -9)
        bico = lambda X: X + np.stack((0 * X[..., 0], -.030 * np.exp(-((X[..., 0] - H_[0]) / .045) ** 2) * (X[..., 1] < H_[1]) * sst(.09, -.03, X[..., 2] - H_[2]), 0 * X[..., 0]), -1)
        k.domo('aco', T['m'], (.108, .134, .146), lambda P: np.maximum.reduce([np.minimum(olho(P), .074 - np.abs(P[:, 0])), np.minimum(resp(P), 9), fundo(P, .150, .140)]), baixo=.165, abre=.06, deforma=bico, nu=56, nv=34, **D, **gv)
        k.domo('luz' if f == 'd' else 'pano', T['l'] if f == 'd' else '#0c0a10', (.096, .118, .13), lambda P: np.maximum(P[:, 1] - H_[1], np.abs(P[:, 2] - H_[2] - ez) - .04), baixo=.10)
        k.add(tubo([H_ + (0, .004 - .140 * C(a), .152 * S(a)) for a in np.linspace(.25, math.pi - .1, 14)], .011, 6), 'ouro', T['o'], 'cabeca')
        if f == 'd': [k.chifre([H_ + (s_ * .085, -.05, .085), H_ + (s_ * .140, -.05, .135), H_ + (s_ * .165, .03, .200), H_ + (s_ * .145, .13, .245)], .030, '#8a7a72') for s_ in (1, -1)]; [k.chifre([H_ + (s_ * .104, -.02, -.02), H_ + (s_ * .150, .01, -.01), H_ + (s_ * .175, .07, .03)], .018, '#8a7a72') for s_ in (1, -1)]
        if f == 'e': [k.add(k.mecha([H_ + (s_ * .104, .005, .02 + .012 * i), H_ + (s_ * (.140 + .008 * i), .06 + .012 * i, .070 + .024 * i), H_ + (s_ * (.130 + .010 * i), .13 + .014 * i - .02 * abs(i - 2), .105 + .048 * i)], .020, 0, 0, 0, 6, .22, (1, 0, 0), 6), 'aco', T['o'], 'cabeca') for s_ in (1, -1) for i in range(5)]; k.gema(H_ + (0, -.142, .078), (0, -1, .5), .018, T, 'cabeca')
        if f == 'f':
            th = np.linspace(0, T2, 41)[:-1]; X = np.stack([H_ + (0, .004, 0) + np.column_stack((np.sin(th) * .116 * w, -np.cos(th) * .142 * w, h + p_ * (.036 * np.abs(np.cos(th * 4)) ** 1.5 + .016 * np.maximum(np.cos(th), 0) ** 3))) for w, h, p_ in ((1.0, .040, 0), (1.03, .060, 0), (1.02, .074, 0), (1.09, .092, 1))], 1); k.add(grade(X, True, .006), 'ouro', T['o'], 'cabeca'); k.gema(H_ + (0, -.146, .068), (0, -1, .1), .016, T, 'cabeca')
            L = [k.mecha([p := H_ + (0, .10, .140) + (s * .010, 0, 0), p + (s * .022, .035, .075 - .012 * abs(s)), p + (s * .045, .120, .060 - .04 * i), p + (s * .060, .175, -.030 - .05 * i)], .026, 0, 0, 0, 8, .45, (1, 0, 0), 5) for s in (-1, -.4, .3, 1) for i in range(3)]; k.tufos(L, 'cabelo', T['p2'], 'cabeca')
# ================================================================ COURO
def peito_couro(k, f):
    T = TEMA['couro'][f]; ouro = deb(T); cs = cor_(T['c'], .62); CL = dict(debrum=cs, larg=.012, linha=cor_(T['c'], 1.5))
    k.camisa(T['p'], manga=.97); k.maos(None if f in 'ac' else cor_(T['c'], .8 if f == 'd' else 1))
    if f == 'c': [k.manga('antebraco' + l, .62, .68, .012, 3, 14, 'couro', cs) for l in ('.L', '.R')]
    longo = f in 'ef'
    if longo: k.saia(k.zc + .01, .72, 'pano', cor_(T['p'], .8), -178, 178, .014, .22, 9, .010, 34); k.saia(k.zc + .015, .36, 'couro', T['p2'], 24, 176, .030, .25, 8, .016, 26, 10, **ouro); k.saia(k.zc + .015, .36, 'couro', T['p2'], -176, -24, .030, .25, 8, .016, 26, 10, **ouro)
    else:
        k.saia(k.zc + .01, .70, 'pano', cor_(T['p2'], .92), -178, 178, .016, .26, 10, .012, **(ouro if f != 'a' else dict(debrum=cor_(T['p2'], .6))))
        if f in 'bd': k.saia(k.zc + .015, .80, 'couro', T['c'], 30, 174, .034, .265, 10, .012, 24, debrum=cs, larg=.010, folga=.004); k.saia(k.zc + .015, .80, 'couro', T['c'], -174, -30, .034, .265, 10, .012, 24, debrum=cs, larg=.010, folga=.004)
        if f == 'c': [k.saia(k.zc + .005, .74 - .03 * (i % 2), 'couro', cor_(T['c'], 1 - .15 * (i % 2)), a - 13, a + 13, .036, .27, 0, 0, 6, 5, debrum=cs, larg=.007, fim=lambda A, a=a: .035 * (1 - np.abs(np.degrees(A) - a) / 13)) for i, a in enumerate(range(0, 360, 30))]
    if f in 'bd': k.roupa('couro', T['c'], ('peito', 'coluna', 'quadril'), lambda P: np.maximum(k.zc - .035 - P[:, 2], P[:, 2] - k.zc - .10), .015, 40, 500, esp=.004); k.colete('aco', T['m2'], .021, k.zc + .055, .02, .100, .06, 900, 60, bico=.03, **deb(T, .008, False), **(dict(grava=arabesco(1.2, 1.45)) if f == 'd' else {}))
    elif longo: k.colete('couro', T['p2'], .018, V_=.12, **ouro); k.colete('couro', T['c'], .025, k.zc + .04, .10, .11, .15, 900, 52, bico=.03, debrum=cor_(T['o']), larg=.008, grava=arabesco(1.18, 1.44) if f == 'f' else None)
    else: k.colete('couro', T['c'], .018, V_=.13, **CL)
    if f == 'a': [k.add(tubo([k.frente(s_ * .020, z, .024)[0][0], k.frente(-s_ * .020, z - .030, .024)[0][0]], .0035, 5), 'couro', '#d8c49a', 'peito') for z in (1.42, 1.38, 1.34, 1.30, 1.26) for s_ in (1, -1)]
    k.cinto(cs, T, bolsas=(1.05, -1.0, 1.75) if f in 'abc' else (1.05,), fo=.036)
    for s_ in ((1, -1) if f in 'd' else (1,)): n = nz(np.array((.58 * s_, .10, .80))); b = k.cinta((0, k.yq - .07, 1.30), n, .019, .032, cor=cs, debrum=cor_(T['c'], 1.3), larg=.005); k.fivela(b, math.pi / 2 + .25 * s_, .020, .022, T['o'])
    k.bracal('couro', T['c'], tira=cs, debrum=cs, larg=.010) if f != 'f' else k.bracal('couro', T['c'], **deb(T, .009))
    if f == 'a': k.ombro('.L', T, .92, 2, T['c'], cor_(T['c'], .8), 'couro', deb=cor_(T['c'], 1.6))
    if f == 'b': [k.ombro(l, T, 1., 3) for l in ('.L', '.R')]; k.pelos('#4a3a2a', '#a58a66')
    if f == 'c': k.pelos('#5a4030', '#b08a62', comp=.075, R=.092); k.ombro('.L', T, 1.05, 3, T['c'], cor_(T['c'], .75), 'couro', deb=T['o'], espinho=.06); [k.chifre([k.frente(x, 1.41 - .05 * math.cos(x * 13), .030)[0][0] + (0, -.004, .010), k.frente(x, 1.38 - .05 * math.cos(x * 13), .040)[0][0], k.frente(x, 1.352 - .05 * math.cos(x * 13), .034)[0][0]], .0085, T['o'], 'peito', aneis=3, lados=5) for x in np.linspace(-.10, .10, 8)]
    if f == 'd': k.manto('pano', cor_(T['p'], 1.3), .215, .028, .018, 14, debrum=cor_(T['o']), larg=.008); k.gola_alta('pano', cor_(T['p'], 1.3), .10, .035, 25, 335, .084, debrum=cor_(T['o']), larg=.008); k.ombro('.R', T, 1.08, 3, sulco=.8, bico=.05, espinho=.07); k.fita(T['p2'], .5, .50, T=T)
    if f == 'e': k.manto('pano', T['p'], .235, .028, .012, 16, **deb(T, .012)); k.folhas(T['p2'], '#cfe4ff', .118, 2, 18, .075, .022, .036, 'pano'); q, n_ = k.frente(0, 1.45, .040); k.gema(q[0], n_[0], .022, T, 'peito')
    if f == 'f': k.gola_alta('couro', T['p2'], .13, .055, 52, 308, .092, **deb(T, .010)); [k.ombro(l, T, 1.04, 3, T['p2'], T['c'], 'couro', grava=lambda P, N: arabesco()(P, N)) for l in ('.L', '.R')]; q, n_ = k.frente(0, 1.47, .030); k.gema(q[0], n_[0], .018, T, 'peito'); L = [k.mecha([k.frente(s * .008, 1.465, .030)[0][0], k.frente(s * .024, 1.43, .040)[0][0], k.frente(s * .030, 1.385 - .01 * abs(s), .034)[0][0]], .022, 0, 0, 0, 6, .4, (0, -1, 0), 5) for s in (-1.3, -.5, .5, 1.3)]; k.tufos(L, 'pano', '#efe6d4', 'peito'); k.fita(T['p2'], .5, .55, T=T)
def pes_couro(k, f):
    T = TEMA['couro'][f]; k.calca(cor_(T['p'], .72), ate=.24 if f in 'ac' else .38)
    if f == 'c': k.bota(T['c'], .30, 0, T=T, tiras=3, debrum=cor_(T['c'], .6), larg=.008); [k.tufos([k.mecha([p := a0 + (q0 - a0) * (.30 + .05 * r_) + np.array((C(a), S(a), 0)) * .055, p + np.array((C(a), S(a), 0)) * .026 - Z_ * .012, p + np.array((C(a), S(a), 0)) * .022 - Z_ * .055], .015, 0, 0, 0, 4, .5, (C(a), S(a), 0), 4) for r_ in (0, 1) for a in np.arange(14) * T2 / 14 + .2 * r_], 'cabelo', '#a58a66', 'canela' + l) for l in ('.L', '.R') for a0, q0 in (k.V.osso('canela' + l),)]
    else: k.bota(cor_(T['c'], .75 if f == 'd' else 1), dict(a=.42, b=.20, d=.10, e=.06, f=.04)[f], dict(a=0, b=.17, d=0, e=.16, f=.20)[f], T=T, tiras=dict(a=1, b=2, d=4, e=2, f=1)[f], cor2=T['p2'] if f in 'ef' else None, **(deb(T, .009) if f in 'ef' else dict(debrum=cor_(T['c'], 1.45), larg=.008)))
    if f in 'bd': [k.manga('coxa' + l, .46, .53, .014, 3, 16, 'couro', cor_(T['c'], .7), esp=.003) for l in ('.L', '.R')]
    if f in 'df': k.joelho(T, .9, bico=.015 if f == 'd' else 0)
def _capuz(k, mat, cor, w=.074, bico=.05, sombra=True, **a):   # capuz com queda atrás e boca arredondada
    H_ = k.H; F = _face(k, w, .066, -.30, .012)
    def df(X): q = X - H_; t = sst(-.02, .10, q[..., 1]); return X + np.stack((q[..., 0] * -.10 * t * sst(0, .14, q[..., 2]), bico * t * sst(-.12, .10, q[..., 2]) - .026 * sst(-.02, -.10, q[..., 1]) * sst(-.10, .08, q[..., 2]), bico * .4 * t * sst(0, .1, q[..., 2])), -1)
    ff = lambda P: np.maximum(F(P), H_[2] - .175 - P[:, 2]); return k.domo(mat, cor, (.114, .134, .150), ff, baixo=.19, abre=.34, deforma=df, osso=lambda P: (lambda s: {'cabeca': s, 'pescoco': (1 - s) * .5, 'peito': (1 - s) * .5})(sst(-.17, -.06, P[:, 2] - H_[2])), nu=44, nv=28, **a)
def cabeca_couro(k, f):
    T = TEMA['couro'][f]; H_ = k.H; cs = cor_(T['c'], .62)
    if f == 'a': k.domo('couro', T['c'], (.103, .127, .139), lambda P: np.maximum(H_[2] + .045 - .10 * sst(-.03, .06, P[:, 1] - H_[1]) - P[:, 2], 0) if 0 else H_[2] + .050 - .115 * sst(-.05, .05, P[:, 1] - H_[1]) - P[:, 2], baixo=.10, debrum=cs, larg=.010, linha=cor_(T['c'], 1.5)); [k.add(tubo([H_ + (.104 * C(p) * S(a), .004 - .128 * C(a), .140 * S(p) + 0), ] if 0 else [H_ + (0, .004 - .129 * C(a), .141 * S(a)) for a in np.linspace(.5, math.pi - .15, 10)], .006, 5), 'couro', cs, 'cabeca') for p in (0,)]; [k.domo('couro', cor_(T['c'], .85), (.107, .131, .142), lambda P, s_=s_: np.maximum.reduce([np.abs(P[:, 1] - H_[1] - .004) - .030, P[:, 2] - H_[2] - .03, H_[2] - .085 - P[:, 2], -s_ * (P[:, 0] - s_ * .06)]), baixo=.12, debrum=cs, larg=.007) for s_ in (1, -1)]
    if f == 'b': _capuz(k, 'pano', T['p2'], **deb(T, .010))
    if f == 'c':
        _capuz(k, 'couro', T['c'], .078, .03, debrum=cs, larg=.010); L = [k.mecha([p := H_ + (.090 * S(a) * w, .004 - .150 * C(a) * (1 if abs(a) < 1.2 else .9), z), p + (S(a) * .020, -.030 * C(a), .016), p + (S(a) * .030, -.036 * C(a) - .004, -.024)], .018, 0, 0, 0, 5, .5, (S(a), -C(a), .3), 4) for a, z, w in [(a, .072 + .03 * C(a), 1.1) for a in np.linspace(-1.15, 1.15, 17)] + [(s_ * 1.15, z, 1.12) for s_ in (1, -1) for z in np.linspace(.06, -.14, 9)]]; k.tufos(L, 'cabelo', '#b08a62', 'cabeca')
        for s_ in (1, -1): k.chifre(M := [H_ + (s_ * .060, .0, .125), H_ + (s_ * .110, .02, .200), H_ + (s_ * .165, .02, .260), H_ + (s_ * .175, -.02, .350)], .019, T['o'], aneis=4); k.chifre([M[1], M[1] + (s_ * -.01, -.05, .050), M[1] + (s_ * .0, -.075, .110)], .012, T['o'], aneis=3); k.chifre([M[2], M[2] + (s_ * .05, .0, .030), M[2] + (s_ * .080, -.01, .085)], .011, T['o'], aneis=3)
    if f == 'd': _capuz(k, 'pano', cor_(T['p'], 1.3), .070, .06, debrum=cor_(T['o']), larg=.009); k.roupa('couro', cor_(T['c'], .8), ('cabeca', 'mandibula', 'pescoco'), lambda P: np.maximum.reduce([P[:, 2] - k.J['eye.L'][0][2] + .022 + .25 * np.abs(P[:, 0]), k.nk[2] + .02 - P[:, 2], P[:, 1] - H_[1] - .02]), .010, 18, 500, osso={'cabeca': .7, 'mandibula': .3}, debrum=cor_(T['o']), larg=.006)
    if f == 'e': _capuz(k, 'pano', T['p2'], .074, .06, **deb(T, .011)); k.gema(H_ + (0, -.158, .092), (0, -1, .5), .016, T, 'cabeca'); [k.add(k.mecha([H_ + (s_ * .112, -.03, .05 + .01 * i), H_ + (s_ * .146, .03, .09 + .03 * i), H_ + (s_ * .150, .09, .12 + .055 * i)], .020, 0, 0, 0, 6, .2, (1, 0, 0), 5), 'pano', '#cfe4ff' if i % 2 else T['p2'], 'cabeca') for s_ in (1, -1) for i in range(4)]
    if f == 'f':
        th = np.arange(40) * T2 / 40; c0 = H_ + (0, .006, .062); X = np.stack([c0 + np.column_stack((np.sin(th) * w * (1 + .10 * (w > .13)), -np.cos(th) * w * 1.12, h + (.055 * np.abs(np.sin(th)) ** 2 if w > .17 else .012 * np.abs(np.sin(th))) * (w > .13))) for w, h in ((.006, .118), (.060, .118), (.092, .104), (.102, .060), (.106, .004), (.150, -.004), (.200, .004), (.222, .010))], 1); k.add(grade(X, True, .006), 'couro', T['p2'], 'cabeca', **deb(T, .012)); k.add(tubo([c0 + (S(a) * .108, -C(a) * .121, .018) for a in th], .013, 6, True, np.array((0, 0, 1.)), .5), 'couro', T['c'], 'cabeca'); L = [k.mecha([p := c0 + (.105, .02 * i, .02), p + (.030, .05, .090 + .01 * i), p + (.045, .140 + .02 * i, .110 - .03 * i), p + (.030, .230, .050 - .05 * i)], .030, 0, 0, 0, 8, .30, (1, 0, .3), 5) for i in range(3)]; k.tufos(L, 'cabelo', '#efe6d4', 'cabeca'); k.gema(c0 + (.0, -.124, .022), (0, -1, 0), .014, T, 'cabeca')
# ================================================================ PANO
def peito_pano(k, f):
    T = TEMA['pano'][f]; D = deb(T, .013); c1 = T['p2'] if f not in 'f' else T['p']; c2 = T['p'] if f != 'f' else T['p2']; z1 = dict(a=.42, b=.30, c=.46, d=.30, e=.26, f=.26)[f]
    k.camisa(c2, manga=.22 if f != 'c' else .60); k.maos(None if f in 'acf' else cor_(T['c'], .8))
    k.saia(k.zc + .012, z1, 'pano', cor_(c1, .95), -180, 180, .018, .19, 13, .015, 52, 11, **(D if f != 'a' else dict(debrum=cor_(c1, .6))))
    if f in 'bdef': [k.saia(k.zc + .014, z1 + .06, 'pano', c2, a, b, .028, .20, 11, .014, 24, 10, **D) for a, b in ((34, 176), (-176, -34))]
    k.colete('pano', c1, .017, V_=.10, cava=.10, **(D if f != 'a' else dict(debrum=cor_(c1, .6), larg=.010)))
    for l in ('.L', '.R'):   # manga larga de mago
        if f == 'c': k.bracal('couro', T['c'], tira=cor_(T['c'], .6), debrum=cor_(T['c'], .6), larg=.010); break
        ab = dict(a=.018, b=.045, d=.040, e=.060, f=.055)[f]; k.manga('antebraco' + l, .0, .84 if f != 'a' else .80, .015, 7, 18, 'pano', c1, infla=lambda t, an: ab * sst(.15, .84, t) ** 1.4 * (1 + .55 * (np.cos(an) < 0) * np.abs(np.cos(an))) + .003 * np.sin(an * 6) * t, verso=True, **(D if f != 'a' else {})); k.manga('braco' + l, .10, 1.05, .019, 5, 16, 'pano', c1, infla=lambda t, an: .003 * np.sin(t * 26), pes=k.V.W); k.manga('antebraco' + l, .62, .93, .009, 4, 14, 'couro' if f != 'f' else 'pano', T['c'] if f != 'f' else T['p2'], **deb(T, .007, False))
    b = k.cinta((0, k.yq - .065, k.zc - .005), (0, 0, 1), .046, .034, mat='pano', cor=c2 if f != 'a' else T['c'], **deb(T, .008, False)); k.fivela(b, cor=T['o'], w=.026, h=.036) if f in 'ac' else k.gema(b.anel(math.pi / 2) + (0, -.010, 0), (0, -1, 0), .030, T, k.V.W, None if T['l'] else '#5ad8c8'); k.fita(c2, .38, .50, 7, T if f != 'a' else None, .215); k.bolsa(b, math.pi / 2 - 1.05, .95, cor_(T['c'], 1.15)) if f in 'abc' else None
    if f == 'a': k.manto('pano', cor_(T['p2'], .8), .185, .026, 0, debrum=cor_(T['c']), larg=.008)
    if f == 'b': k.manto('pano', T['p'], .245, .028, .014, 14, **D); q, n_ = k.frente(0, 1.46, .040); k.gema(q[0], n_[0], .020, T, 'peito', '#5ad8c8'); k.gola_alta('pano', T['p'], .07, .03, 40, 320, .088, **deb(T, .008, False))
    if f == 'c': k.folhas(T['p'], T['p2'], .098, 4, 20, .100, .028, .024); [k.chifre([k.frente(x, 1.39 - .05 * math.cos(x * 13), .050)[0][0], k.frente(x, 1.36 - .05 * math.cos(x * 13), .056)[0][0], k.frente(x, 1.33 - .05 * math.cos(x * 13), .046)[0][0]], .008, T['o'], 'peito', aneis=3, lados=5) for x in np.linspace(-.09, .09, 7)]
    if f == 'd': k.manto('pano', cor_(T['p'], .8), .225, .028, .034, 14, **D); k.gola_alta('pano', T['p2'], .17, .085, 50, 310, .094, .035, **D); [k.ombro(l, T, .98, 2, T['m'], T['m2'], bico=.05, espinho=.07) for l in ('.L', '.R')]; q, n_ = k.frente(0, 1.42, .040); k.gema(q[0], n_[0], .026, T, 'peito')
    if f == 'e': k.manto('pano', T['p'], .250, .028, .020, 10, **D); k.gola_alta('pano', T['p'], .19, .075, 54, 306, .094, 0, **D); [k.ombro(l, T, .92, 1, T['m'], sulco=.8, bico=.05) for l in ('.L', '.R')]; q, n_ = k.frente(0, 1.43, .042); k.gema(q[0], n_[0], .026, T, 'peito')
    if f == 'f': k.manto('pano', T['p2'], .235, .028, 0, **deb(T, .018)); [k.ombro(l, T, 1.04, 2, T['m2'], T['m'], sulco=.6, grava=lambda P, N: arabesco()(P, N)) for l in ('.L', '.R')]; k.gola_alta('pano', T['p'], .10, .045, 44, 316, .092, **D); q, n_ = k.frente(0, 1.44, .042); k.gema(q[0], n_[0], .026, T, 'peito'); k.tabardo(T['p2'], T, .34, 26, 0, False, fo=.034, grava=lambda P, N: arabesco(.36, .75)(P, N))
def pes_pano(k, f):
    T = TEMA['pano'][f]; k.calca(cor_(T['p'] if f != 'f' else '#b8a888', .6), alvo=900, ate=.16 if f in 'ac' else .30)
    if f in 'ac': k.bota(T['c'], .62, 0, T=T, tiras=1, debrum=cor_(T['c'], 1.4), larg=.007); [k.manga('canela' + l, t, t + .07, .010, 3, 14, 'pano', '#b8a888', esp=.003) for l in ('.L', '.R') for t in np.arange(.16, .60, .062)]
    else: k.bota(T['c'] if f != 'f' else '#d8ccb0', .34, .13, T=T, tiras=1, cor2=T['p2'], **deb(T, .009))
def cabeca_pano(k, f):
    T = TEMA['pano'][f]; H_ = k.H; D = deb(T, .011)
    if f == 'a': _capuz(k, 'pano', cor_(T['p2'], .85), .076, .05, debrum=cor_(T['c']), larg=.009)
    if f == 'b':   # chapéu de sábio, com ponta caída
        c0 = H_ + (0, .008, .060); th = np.arange(36) * T2 / 36; X = np.stack([c0 + np.column_stack((np.sin(th) * w + dx, -np.cos(th) * w * 1.10 + dy, h + .016 * np.sin(th * 2 + 1) * (w > .17))) for w, h, dx, dy in ((.004, .330, .055, .150), (.022, .335, .045, .118), (.040, .300, .022, .075), (.058, .235, .004, .042), (.080, .150, 0, .018), (.098, .070, 0, .004), (.107, .010, 0, 0), (.160, -.010, 0, 0), (.215, -.018, 0, 0), (.245, -.012, 0, 0))], 1); k.add(grade(X, True, .006), 'pano', T['p2'], 'cabeca', **D); k.add(tubo([c0 + (S(a) * .108, -C(a) * .119, .022) for a in th], .017, 6, True, np.array((0, 0, 1.)), .45), 'pano', T['p'], 'cabeca'); k.gema(c0 + (0, -.124, .026), (0, -1, .1), .018, T, 'cabeca', '#5ad8c8')
    if f == 'c':   # coroa de folhas e galhada, com cabelo de base
        r = np.random.default_rng(1); L = [k.mecha([p := H_ + (S(a) * .104, .006 - C(a) * .126, .070 + .012 * (i % 2)), p + (S(a) * .020 + C(a) * .02, -C(a) * .020 + S(a) * .02, .030), p + (S(a) * .034 + C(a) * .045, -C(a) * .034 + S(a) * .045, .045 + .02 * (i % 3))], .020, 0, 0, 0, 5, .18, (S(a), -C(a), .5), 4) for i, a in enumerate(np.arange(26) * T2 / 26)]; k.tufos(L, 'pano', T['p2'], 'cabeca'); k.add(tubo([H_ + (S(a) * .104, .006 - C(a) * .126, .070) for a in np.arange(20) * T2 / 20], .010, 6, True), 'couro', T['c'], 'cabeca')
        for s_ in (1, -1): k.chifre(M := [H_ + (s_ * .070, -.02, .100), H_ + (s_ * .125, .0, .170), H_ + (s_ * .180, .01, .235), H_ + (s_ * .170, -.03, .330)], .017, T['o'], aneis=4); k.chifre([M[1], M[1] + (0, -.045, .045), M[1] + (s_ * .01, -.06, .105)], .011, T['o'], aneis=3); k.chifre([M[2], M[2] + (s_ * .045, 0, .025), M[2] + (s_ * .070, -.01, .080)], .010, T['o'], aneis=3)
    if f == 'd': _capuz(k, 'pano', T['p2'], .074, .07, **D); k.gema(H_ + (0, -.160, .096), (0, -1, .5), .020, T, 'cabeca'); [k.chifre([H_ + (s_ * .085, -.05, .090), H_ + (s_ * .130, -.07, .150), H_ + (s_ * .125, -.04, .230), H_ + (s_ * .080, .0, .290)], .026, '#5a4038') for s_ in (1, -1)]
    if f == 'e': _capuz(k, 'pano', T['p'], .076, .09, **D); k.gema(H_ + (0, -.160, .098), (0, -1, .5), .020, T, 'cabeca'); a = np.linspace(-2.2, 2.2, 22); k.add(tubo(H_ + (0, .055, .06) + np.column_stack((np.sin(a) * .185, 0 * a, np.cos(a) * .185)), .009 * np.maximum(np.cos(a / 2.25 * math.pi / 2), .1), 6, False, (0, 1, 0), .6), 'ouro', T['o'], 'cabeca'); [k.gema(H_ + (S(q) * .185, .050, .06 + C(q) * .185), (0, -1, 0), .013, T, 'cabeca') for q in (-1.1, -.55, 0, .55, 1.1)]
    if f == 'f':   # mitra com raios de ouro
        c0 = H_ + (0, .006, .056); th = np.arange(36) * T2 / 36; X = np.stack([c0 + np.column_stack((np.sin(th) * .106 * w, -np.cos(th) * .124 * d, h * (1 + 0 * th) - dz * np.abs(np.sin(th)) ** 1.5)) for w, d, h, dz in ((1, 1, -.004, 0), (1.05, 1.03, .06, 0), (1.08, .95, .12, .010), (1.02, .72, .19, .050), (.70, .40, .25, .10), (.10, .24, .285, .13))], 1); k.add(grade(X, True, .006, True), 'pano', T['p'], 'cabeca', **deb(T, .014), grava=lambda P, N: arabesco(H_[2] + .09, H_[2] + .29)(P, N)); k.add(tubo([c0 + (S(a) * .108, -C(a) * .126, .010) for a in th], .012, 6, True, np.array((0, 0, 1.)), .5), 'ouro', T['o'], 'cabeca'); k.gema(c0 + (0, -.132, .085), (0, -1, 0), .022, T, 'cabeca'); [k.saia if 0 else k.add(k.mecha([H_ + (s_ * .045, .125, .06), H_ + (s_ * .050, .150, -.04), H_ + (s_ * .052, .140, -.17)], .030, 0, 0, 0, 7, .12, (0, 1, 0), 5), 'pano', T['p2'], 'cabeca') for s_ in (1, -1)]
# ================================================================ roupa simples, capa, máscara e avental
def peito_nu(k, f=None): k.camisa('#b3a486', manga=.55, debrum=cor_('#7a6648'), larg=.008); k.maos(None, ini=.45); k.saia(k.zc + .01, .82, 'pano', '#a89878', -178, 178, .014, .22, 10, .010, 34, debrum=cor_('#7a6648'), larg=.008); b = k.cinta((0, k.yq - .065, k.zc - .01), (0, 0, 1), .022, .028, cor='#5a3a24', debrum=cor_('#8a5a38'), larg=.005); k.fivela(b, cor='#b8a070', w=.022, h=.026)
def pes_nu(k, f=None): k.calca('#5c5040', ate=.13); k.bota('#5a3f2a', .72, 0, tiras=1, debrum=cor_('#7a5638'), larg=.006)
def capa(k, f=None):
    s = np.linspace(-1, 1, 25); X = []; y0 = k.nk[1]; zt = k.nk[2] - .02
    for u in np.linspace(0, 1, 15): w = .118 + .115 * u ** .6 + .10 * u; y = y0 + .098 + .085 * math.sin(min(u * 3.2, 1.2)) + .13 * u - (.120 - .06 * u) * np.abs(s) ** 2.2; on = u ** .7 * (.020 * np.sin(s * 9.5 + .4) + .010 * np.sin(s * 19 + 2)); X.append(np.column_stack((s * w, y + on, zt + .012 - .012 * (s * s) - 1.16 * u + .035 * np.abs(s) ** 2 * u)))
    X = np.stack(X, 1); X = X.reshape(-1, 3)
    for _ in range(40): d = k.f(X); X[:, 1] += np.where((d < .060 + .034 * sst(1.34, 1.18, X[:, 2])) & (X[:, 2] > .78), .005, 0)
    X = X.reshape(25, 15, 3); X[:, 1:, 1] = np.maximum(X[:, 1:, 1], g1(X[:, 1:, 1], 1.2, 1)); X[..., 1] = g1(X[..., 1], 1., 1, mode='nearest'); m = grade(X, False, .006)
    k.add(m, 'pano', '#b4aca2', k.WC, debrum=cor_('#e8dcc0'), larg=.020, linha=cor_('#e8dcc0'), tinge=.10)
    X = np.stack([np.column_stack((s * (.112 + .030 * u), y0 + .012 + (.092 + .028 * u) * np.cos(s * 1.75), zt + .020 - .030 * u - .030 * (1 - np.cos(s * 1.4)) + .018 * math.sin(u * math.pi))) for u in np.linspace(0, 1, 5)], 1); k.add(grade(X, False, .006), 'pano', '#a0988e', 'peito', debrum=cor_('#e8dcc0'), larg=.010)
    for s_ in (1, -1): p = np.array((s_ * .105, y0 - .055, zt - .045)); p = k.V.cola(p, .045)[0][0]; k.add(tubo([np.array((s_ * .112, y0 + .02, zt)), .5 * (p + np.array((s_ * .118, y0 + .02, zt))) + (0, 0, .012), p], .010, 6), 'pano', '#a0988e', 'peito'); k.add(bola(p, (.020, .020, .010), base_((s_ * .3, -1, .3)), 10, 5), 'ouro', '#e8dcc0', 'peito')
def mascara(k, f=None): ez = k.J['eye.L'][0][2]; k.roupa('pano', '#6a2e2a', ('cabeca', 'mandibula', 'pescoco'), lambda P: np.maximum(P[:, 2] - ez + .022 + .10 * np.abs(P[:, 0]), k.nk[2] + .015 - P[:, 2]), .008, 16, 700, osso={'cabeca': .8, 'mandibula': .1, 'pescoco': .1}, debrum=cor_('#c8a070'), larg=.006); [k.add(k.mecha([k.H + (s_ * .01, .118, -.05), k.H + (s_ * .035, .150, -.09), k.H + (s_ * .040, .155, -.19)], .022, 0, 0, 0, 6, .2, (0, 1, 0), 5), 'pano', '#6a2e2a', 'cabeca') for s_ in (1, -1)]
def avental(k, f=None):
    k.saia(k.zc + .02, .62, 'couro', '#7a5030', -58, 58, .052, .27, 5, .006, 20, 8, debrum=cor_('#4a2e1a'), larg=.012, linha=cor_('#d8b88a'), fim=lambda A: .03 * np.cos(A)); b = k.cinta((0, k.yq - .065, k.zc + .01), (0, 0, 1), .016, .054, cor='#4a2e1a'); k.bolsa(b, math.pi / 2 + .5, 1.1, '#8a5c38'); k.bolsa(b, math.pi / 2 - .5, 1.1, '#8a5c38')
    s = np.linspace(-1, 1, 11); X = np.stack([np.array([k.frente(x * (.115 - .035 * u), k.zc + .02 + .30 * u, .044)[0][0] for x in s]) for u in np.linspace(0, 1, 7)], 1); k.add(grade(X, False, .005, True), 'couro', '#7a5030', k.V.W, debrum=cor_('#4a2e1a'), larg=.010, linha=cor_('#d8b88a'))
    for s_ in (1, -1): k.add(tubo([X[5 + 5 * s_, -1], k.V.cola((s_ * .085, k.nk[1] - .05, k.nk[2] - .02), .04)[0][0], k.V.cola((s_ * .070, k.nk[1] + .06, k.nk[2] - .02), .04)[0][0]], .012, 6, False, None, .4), 'couro', '#4a2e1a', 'peito')
# ================================================================ saída
SOLTAS = {n: (n, None) for n in ('rosto', 'cabelo_curto', 'cabelo_longo', 'cabelo_coque', 'cabelo_base', 'barba', 'peito_nu', 'pes_nu', 'capa', 'mascara', 'avental')}
PECAS2 = {f'{p}_{t}' + ('' if f == 'a' else '_' + f): (p + '_' + t, f) for p in ('peito', 'pes', 'cabeca') for t in ('placa', 'couro', 'pano') for f in F_} | SOLTAS
def fazer(raiz, n, px=None):
    limpar(); k = Costura(); fn, f = PECAS2.get(n, (n, None)); globals()[fn](k, f); d = assa('gente_' + n, k.L, px or (1024 if n.startswith('peito') or n == 'rosto' else 512), (k.v0, k.t0) if n != 'rosto' else None); o = leve(d, k.L, f'{raiz}/texturas/c', 90); o.name = n; o.data.name = n; arm = esqueleto('Esqueleto', k.K.O); pessoa.vestir_(o, arm); exportar(f'{raiz}/modelos/gente/{n}.glb', [arm, o]); print('PRONTO', n, 'tri', len(d['F']), flush=True)
if __name__ == '__main__':
    raiz, L = sys.argv[1], sys.argv[2]; px = int(sys.argv[3]) if len(sys.argv) > 3 else None; TMP = os.environ.get('TMPDIR', '/tmp'); L = [n for n in PECAS2 if PECAS2[n][0] in globals()] if L == 'todos' else L.split(',')
    if len(L) == 1: fazer(raiz, L[0], px); os._exit(0)
    fila = L[:]; vivos = []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 3)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, raiz, n] + sys.argv[3:], stdout=open(f'{TMP}/tr_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.3)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{TMP}/tr_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + '\n' + '\n'.join(q[:300] for q in t.splitlines()[-7:]), round(time.time() - v[1]), 's', flush=True)
