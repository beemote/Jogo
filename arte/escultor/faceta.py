"""Estilo talhado: facetas grandes, quina viva, cor lisa com degradê, friso modelado à parte, pano dobrado de barra rasgada.
uso: faceta.py <raiz> <nome> [px]"""
import os, sys; AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
from bestiario import *; import bestiario, alfaiate, motor
from fauna2 import esqueleto_gente, clipes_gente
from mathutils.geometry import delaunay_2d_cdt
from scipy.spatial import ConvexHull
lerp = lambda a, b, t: np.asarray(a, float) + (np.asarray(b, float) - np.asarray(a, float)) * t
_rec = motor.recorta
def _recorta(V, F, GF, foco=None, tam=2048):   # a malha tem vértice repetido por faceta; o recorte enxerga ela soldada
    g = np.zeros(len(V)); g[F.ravel()] = np.repeat(GF, 3); _, i = np.unique(np.round(np.column_stack((V * 1e5, g))).astype(np.int64), axis=0, return_inverse=True); i = i.ravel(); U = np.zeros((i.max() + 1, 3)); U[i] = V; return _rec(U, i[F], GF, foco, tam)
alfaiate.recorta = _recorta
# ------------------------------------------------------------------ cor
class Tinta:
    """cor lisa: escuro embaixo/dentro -> cor -> claro em cima; quina clara fina; pincelada larga e fraca. pinga = (cor, início) tinge a ponta; marcas = [f(P, fio) -> (máscara, cor)]."""
    def __init__(s, cor, claro=None, escuro=None, quina=.45, larg=.006, traco=.030, brilho=.80, pinga=None, marcas=(), faces=.18):
        s.c = cor_(cor); s.a = cor_(claro) if claro is not None else np.clip(s.c * 1.28 + .02, 0, 1); s.e = cor_(escuro) if escuro is not None else s.c * .62; s.q, s.l, s.t, s.b, s.pinga, s.marcas, s.v = quina, larg, traco, brilho, pinga, list(marcas), faces
    def com(s, **k): n = Tinta.__new__(Tinta); n.__dict__.update(s.__dict__); [setattr(n, a, b) for a, b in k.items()]; return n
    def pintor(s, cx, cv, eixo):
        def f(P, N, c, h, fio):
            t, u, k = fio.T; k = np.round(k); val = np.sin(k * 12.9898) * 43758.5; val = val - np.floor(val)
            m = np.clip(.46 + .34 * N[:, 2] + .16 * (.5 - np.abs(t - .45)) + s.v * (val - .5) + .07 * ruido(P * 5, 3), 0, 1); c = s.e + (s.c - s.e) * sst(.05, .46, m)[:, None]; c = c + (s.a - c) * (sst(.55, .95, m) * .85)[:, None]
            tr = fluxo(P, eixo, .010, .16, 5); c = c * (1 + s.t * tr + s.t * .5 * ruido(P * (13, 13, 5), 6))[:, None]
            for g in s.marcas:
                w, q = g(P, fio, N); c = c + (np.clip(w, 0, 1) * (.92 + .08 * tr))[:, None] * (cor_(q) * (.86 + .28 * m)[:, None] - c)
            if s.pinga: q, ini = s.pinga; w = sst(ini - .012, ini + .012, t + .055 * ruido(np.column_stack((u * 5, t * 1.2, k * 0)), 8) + .035 * np.abs(np.sin(u * 9 + 2 * t))); c = c + w[:, None] * (cor_(q) * (.8 + .5 * m)[:, None] - c)
            if cx is not None: d = cx.query(P)[0]; r = ruido(P * 30, 9); w = sst(s.l * (1.05 + .5 * r), s.l * .30, d) * s.q; c = c + w[:, None] * (np.minimum(c * 1.55 + .055, 1) - c)
            if cv is not None: d = cv.query(P)[0]; c = c * (1 - .42 * sst(s.l * 2.4, 0, d))[:, None]
            return np.clip(c, 0, 1), h
        return f, (lambda P, fio, c: np.full(len(P), s.b) + .05 * ruido(P * 12, 7))
def faixa(cor, u0, u1, t0=0., t1=1., tor=.0):   # listra pintada ao longo da peça
    return lambda P, fio, N: ((lambda u, t: sst(.012, -.006, np.abs(u - (u0 + u1) / 2) - (u1 - u0) / 2) * sst(.012, -.006, np.abs(t - (t0 + t1) / 2) - (t1 - t0) / 2))(fio[:, 1] + tor * ruido(P * 9, 4) * .2, fio[:, 0] + .01 * ruido(P * 30, 4)), cor)
def risco(cor, L, w):   # traço pintado por pontos (x, z) vistos de frente
    A = np.array(L, float)
    def f(P, fio, N):
        q = P[:, [0, 2]]; d = np.full(len(P), 9.)
        for a, b in zip(A, A[1:]): v = b - a; t = np.clip((q - a) @ v / (v @ v), 0, 1); d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * v, axis=1))
        return sst(w / 2 + .0025, w / 2 - .0015, d + .0022 * ruido(P * 70, 4)), cor
    return f
def mancha_(cor, L, borra=.012):   # área pintada de contorno livre e beira roída
    A = np.array(L, float); B = np.roll(A, -1, 0)
    def f(P, fio, N):
        q = P[:, [0, 2]] + np.column_stack((ruido(P * 55, 3), ruido(P * 55, 8))) * borra * .5; den = np.zeros(len(P), bool); d = np.full(len(P), 9.)
        for a, b in zip(A, B): v = b - a; t = np.clip((q - a) @ v / (v @ v), 0, 1); d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * v, axis=1)); c = (a[1] > q[:, 1]) != (b[1] > q[:, 1]); den ^= c & (q[:, 0] < (b[0] - a[0]) * (q[:, 1] - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
        return sst(-.0015, .0015, np.where(den, d, -d)), cor
    return f
def carimbo(cor, c, h, gira=0.):   # selo quadrado: moldura e labirinto próprio
    R = np.array(((math.cos(gira), math.sin(gira)), (-math.sin(gira), math.cos(gira)))); T_ = ['1011101', '1010001', '1110111', '0000100', '1110101', '1010001', '1011111', '0010000', '1110111']
    def f(P, fio, N):
        q = (P[:, [0, 2]] - np.array(c)) @ R.T / np.array(h); m = np.abs(q).max(1); w = sst(1.02, .98, m) * sst(.84, .88, m); i = np.clip(((q[:, 0] / .74 + 1) * 3.5).astype(int), 0, 6); j = np.clip(((1 - q[:, 1] / .80) * 4.5).astype(int), 0, 8); L = np.array([[int(z) for z in l] for l in T_]); return np.maximum(w, L[j, i] * (m < .78)) * (.86 + .3 * ruido(P * 80, 3)), cor
    return f
# ------------------------------------------------------------------ oficina
class Oficina:
    def __init__(s, nome, fator, soma={}, postura={}, lento=1.18, altura=None, pose=None, abre=10., perna=3., juntas=None):
        s.nome = nome; s.pec = []; s.O = esqueleto_gente(fator, soma); s.Ra = s._juntas(juntas) if juntas else {}; s.J = lambda b, i=1: V3(*s.O[b][i]); s.altura = altura; s.cl = clipes_gente(s.O, lento, postura); s._pose(pose, abre, perna); s.r = np.random.default_rng(3); s.n = 0
    def _juntas(s, J):
        """Esqueleto na pose do desenho: J = {osso: (x, y, z)}, 'osso!' = ponta. Devolve o giro de cada osso até o repouso das pessoas."""
        V0 = {b: (V3(*o[1]), V3(*o[2])) for b, o in s.O.items()}; N = {}
        for b, (p, a, z) in s.O.items():
            h, f = V0[b]; n = V3(*J[b]) if b in J else (N[p][0] + (h - V0[p][0]) if p else h); N[b] = [n, None]
        for b, (p, a, z) in s.O.items():
            fi = [q for q in s.O if s.O[q][0] == b and q.split('.')[0] in dict(quadril=('coluna',), coluna=('peito',), pescoco=('cabeca',), clavicula=('braco',), braco=('antebraco',), antebraco=('mao',), coxa=('canela',), canela=('pe',), pe=('ponta',)).get(b.split('.')[0], ())]; N[b][1] = V3(*J[b + '!']) if b + '!' in J else N[fi[0]][0] if fi else N[b][0] + (V0[b][1] - V0[b][0])
        R = {}
        for b in s.O:
            k = b.split('.')[0]
            if k in ('braco', 'antebraco', 'mao', 'coxa', 'canela'):
                q = Vector(N[b][1] - N[b][0]).rotation_difference(Vector(V0[b][1] - V0[b][0])); q = q if k not in ('coxa', 'canela') else q.__class__().slerp(q, .6); R[b] = np.array(q.to_matrix())
        for l in ('.L', '.R'): R['arma' + l] = R['mao' + l]
        s.O = {b: (s.O[b][0], tuple(N[b][0]), tuple(N[b][1])) for b in s.O}; return R
    def _pose(s, pose, abre, perna):
        """Parado próprio (peso baixo, respiração) e braço/perna mais abertos nos golpes de ator. pose = {osso: (frente, abre)} em graus; frente > 0 inclina para a frente."""
        A, cl = s.cl; rx = lambda a: (lambda c, k: np.moveaxis(np.array([[1 + 0 * c, 0 * c, 0 * c], [0 * c, c, -k], [0 * c, k, c]]), -1, 0))(np.cos(np.radians(a)), np.sin(np.radians(a))); ry = lambda a: (lambda c, k: np.moveaxis(np.array([[c, 0 * c, k], [0 * c, 1 + 0 * c, 0 * c], [-k, 0 * c, c]]), -1, 0))(np.cos(np.radians(a)), np.sin(np.radians(a)))
        for n, c in cl.items():
            for b, R in s.Ra.items():
                if b in c.D: c.D[b] = c.D[b] @ R
            if n in ('morrer',): continue
            f = c.D['quadril'][:, :, 1] * (1, 1, 0); f = f / np.linalg.norm(f, axis=1)[:, None]
            for b in c.D:
                a = abre if b[:-2] in ('braco', 'antebraco', 'mao', 'arma') else perna if b[:-2] in ('coxa', 'canela') else 0
                if a: t = math.radians(-a if b.endswith('.L') else a); K = np.zeros((c.n, 3, 3)); K[:, 0, 1], K[:, 0, 2], K[:, 1, 0], K[:, 1, 2], K[:, 2, 0], K[:, 2, 1] = -f[:, 2], f[:, 1], f[:, 2], -f[:, 0], -f[:, 1], f[:, 0]; c.D[b] = (X3 + math.sin(t) * K + (1 - math.cos(t)) * K @ K) @ c.D[b]
            if s.Ra and n not in ('pular',): A.chao(c)
        P = dict(quadril=(4, 0), coluna=(8, 0), peito=(14, 0), clavicula=(10, 0), pescoco=(18, 0), cabeca=(8, 0), mandibula=(8, 0), braco=(-2, 24), antebraco=(-10, 40), mao=(-6, 44), arma=(-6, 44), coxa=(-20, -5), canela=(16, -2), pe=(0, 0), ponta=(0, 0)); P = {} if s.Ra else P; P.update(pose or {}); n = 73; ph = np.arange(n) / (n - 1) * T2; D = {}
        at = dict(quadril=(.4, .0, 0), coluna=(.9, 0, .3), peito=(1.6, 0, .5), clavicula=(1.8, 1.2, .6), pescoco=(1.0, 0, .9), cabeca=(1.6, 0, 1.4), mandibula=(1.6, 0, 1.4), braco=(1.4, 1.8, .9), antebraco=(3.2, 2.2, 1.5), mao=(5., 2.6, 2.1), arma=(5., 2.6, 2.1))
        for b in s.O:
            k = b.split('.')[0]; sd = 1 if b.endswith('.L') else -1 if b.endswith('.R') else 0; fr, ab = P.get(b, P.get(k, (0, 0))); q = at.get(k, (0, 0, 0)); D[b] = ry(sd * (ab + q[1] * np.sin(ph - q[2]))) @ rx(fr + q[0] * np.sin(ph - q[2] - (.5 if sd < 0 else 0)))
        c = type(cl['parado'])(D, np.zeros((n, 3))); c.laco = True; A.chao(c); cl['parado'] = c
    def peca(s, V, F, tin, osso, fio=None, eixo=(0, .1, 1), dentro=None, duro=16, mat='mestre_', **a):
        """Malha soldada -> facetas planas, com quinas vivas e vales guardados para a pintura."""
        V = np.asarray(V, float); F = np.asarray(F, int); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); ar = np.linalg.norm(fn, axis=1); F, fn, ar = F[ar > 1e-10], fn[ar > 1e-10], ar[ar > 1e-10]; fn = fn / ar[:, None]
        if dentro is not None and ((V[F].mean(1) - np.asarray(dentro)) * fn * ar[:, None]).sum() < 0: F = F[:, ::-1]; fn = -fn
        ce = V[F].mean(1); A = {}
        for i, t in enumerate(F):
            for a_, b_ in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])): A.setdefault((min(a_, b_), max(a_, b_)), []).append(i)
        X, Y = [], []; lim = math.cos(math.radians(duro)); g = np.arange(len(F))
        def raiz(i):
            while g[i] != i: i = g[i]
            return i
        for (a_, b_), L in A.items():
            if len(L) != 2: X.append((a_, b_)); continue
            i, j = L; co = fn[i] @ fn[j]
            if co > .996: g[raiz(i)] = raiz(j)
            if co < lim: (X if (ce[j] - ce[i]) @ fn[i] < 0 else Y).append((a_, b_))
        g = np.array([raiz(i) for i in range(len(F))]); ps = getattr(s, "passo", .004); cx, cv = amostra(V, X, ps), amostra(V, Y, ps); fio = np.zeros((len(V), 2)) + .5 if fio is None else np.asarray(fio, float); n = len(F) * 3; s.n += 1
        w = osso
        if isinstance(osso, list):   # um dicionário por vértice
            tr = cKDTree(V); ks = sorted({k for d in osso for k in d}); M = np.array([[d.get(k, 0.) for k in ks] for d in osso]); w = lambda P: (lambda q: {k: M[q, i] for i, k in enumerate(ks)})(tr.query(P)[1])
        Vs = V[F].reshape(-1, 3); Ns = np.repeat(fn, 3, 0)
        if mat == 'luz': p = P_(Vs, np.arange(n).reshape(-1, 3), 'luz', tin, w, N=Ns, pinta=lambda P, N, c, h: (c * (.72 + .40 * np.clip(.5 + .5 * N[:, 2], 0, 1))[:, None], h))
        else: f, r = tin.pintor(cx, cv, eixo); p = P_(Vs, np.arange(n).reshape(-1, 3), mat, '#808080', w, N=Ns, fio=np.column_stack((fio[F].reshape(-1, 2), np.repeat(g + 7. * s.n, 3))), pinta=f, aspero=r, **a)
        p.tinge = getattr(tin, 'tg', 0.) if mat != 'luz' else 0.; s.pec.append(p); return p
    def membro(s, Q, R, tin, osso, lados=6, up=(0, 0, 1), fase=0., irr=.05, pontas=(0, 0), **a):
        """Anéis exatos: Q pontos, R raio ou (rx, ry[, giro]). osso: nome, dict ou lista por anel. pontas = quanto a tampa avança."""
        Q = np.array(Q, float); n = len(Q); R = [(q, q, 0) if not hasattr(q, '__len__') else (tuple(q) + (0,))[:3] for q in R]; d = nz(np.gradient(Q, axis=0)); up = np.asarray(up, float); x = nz(np.cross(np.broadcast_to(up, d.shape), d)); y = np.cross(d, x); V, T = [], []; L_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; L_ = L_ / L_[-1]
        for i in range(n):
            for j in range(lados): an = fase + j * T2 / lados + R[i][2] + (.5 * T2 / lados if False else 0); k = 1 + irr * s.r.normal(); V.append(Q[i] + x[i] * math.cos(an) * R[i][0] * k + y[i] * math.sin(an) * R[i][1] * k); T.append((L_[i], 2 * j / lados - 1))
        c = lambda i, j: i * lados + j % lados; F = []
        for i in range(n - 1):
            for j in range(lados): q = (c(i, j), c(i, j + 1), c(i + 1, j + 1), c(i + 1, j)); F += [(q[0], q[1], q[2]), (q[0], q[2], q[3])] if (i + j) % 2 else [(q[0], q[1], q[3]), (q[1], q[2], q[3])]
        for i, sg in ((0, -1), (n - 1, 1)): b = len(V); V.append(Q[i] + d[i] * sg * pontas[0 if i == 0 else 1]); T.append((L_[i], 0)); F += [((c(i, j + 1), c(i, j), b) if sg < 0 else (c(i, j), c(i, j + 1), b)) for j in range(lados)]
        os_ = osso
        if isinstance(osso, (list, tuple)): D = [q if isinstance(q, dict) else {q: 1.} for q in osso]; os_ = [D[i] for i in range(n) for _ in range(lados)] + [D[0], D[-1]]
        m = Q.mean(0); V = np.array(V); F = np.array(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); ax = np.vstack((np.repeat(Q, lados, 0), Q[[0, -1]])); 
        if ((V[F].mean(1) - ax[F].mean(1)) * fn).sum() < 0: F = F[:, ::-1]
        return s.peca(V, F, tin, os_, T, tuple(nz(Q[-1] - Q[0])), **a)
    def garra(s, Q, r, tin, osso, up=(0, 0, 1), ach=1.25): Q = np.array(Q, float); n = len(Q); k = np.interp(np.linspace(0, 1, n), (0, .30, .65, 1), (.72, 1., .62, .02)); return s.membro(Q, [(r * q, r * q * ach) for q in k], tin, osso, 4, up, irr=0, pontas=(r * .5, 0))
    def casco(s, P, tin, osso, **a): P = np.array(P, float); H = ConvexHull(P); u, i = np.unique(H.simplices, return_inverse=True); return s.peca(P[u], i.reshape(-1, 3)[np.arange(len(H.simplices))] if 0 else _vira(P[u], i.reshape(-1, 3)), tin, osso, **a)
    def pedra(s, c, r, tin, osso, R=np.eye(3), n=14, **a): U = nz(s.r.normal(0, 1, (n, 3))); return s.casco(V3(*c) + (U * np.broadcast_to(r, 3)) @ R.T, tin, osso, **a)
    def bola(s, c, r, tin, osso, nu=8, nv=4, R=np.eye(3), **a):
        r = np.broadcast_to(r, 3); P = [V3(0, 0, r[2]), V3(0, 0, -r[2])] + [V3(r[0] * math.cos(b) * math.cos(x), r[1] * math.cos(b) * math.sin(x), r[2] * math.sin(b)) for b in np.linspace(-math.pi / 2, math.pi / 2, nv + 1)[1:-1] for x in np.arange(nu) * T2 / nu]; return s.casco(V3(*c) + np.array(P) @ R.T, tin, osso, **a)
    def argola(s, c, eixo, r, alt, esp, tin, osso, lados=8, up=(0, 1, .01), k=1.):
        """Braçadeira facetada: anel fechado de seção chanfrada."""
        B = base_(eixo, up); a = (np.arange(lados) + .5) * T2 / lados; pf = [(-.5, 0), (-.5, .7), (-.28, 1), (.28, 1), (.5, .7), (.5, 0)]; V = np.array([V3(*c) + (B[:, 0] * math.cos(x) + B[:, 1] * math.sin(x) * k) * (r + esp * q) + B[:, 2] * alt * h for x in a for h, q in pf]); m = len(pf); F = []
        for i in range(lados):
            for j in range(m): q = (i * m + j, ((i + 1) % lados) * m + j, ((i + 1) % lados) * m + (j + 1) % m, i * m + (j + 1) % m); F += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
        F = np.array(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); f0 = V[F].mean(1) - V3(*c); ra = f0 - np.outer(f0 @ B[:, 2], B[:, 2]); F = F if (fn * ra).sum() > 0 else F[:, ::-1]; return s.peca(V, F, tin, osso, eixo=tuple(B[:, 0]))
    def corda(s, Q, r, tin, osso, lados=6, fecha=False):
        Q = np.array(Q, float); Q = np.vstack((Q, Q[:1])) if fecha else Q; m = Q.mean(0); up = nz(np.cross(Q[1] - Q[0], Q[len(Q) // 2] - Q[0]) + 1e-6); return s.membro(Q, [r] * len(Q), tin, osso, lados, up, irr=.04)
    def placa(s, borda, M, tin, osso, vinco=(), curva=(0, 0), alto=.03, esp=.02, friso=None, larg=.025, sobe=.010, g=None, tf=None):
        """Placa de contorno livre. borda = [(x, y)]; M = (centro, X, Y, N); vinco = [(x, y, altura)]; curva = 1/raio em x e y; friso = tinta do friso (True nas arestas todas)."""
        b = np.array(borda, float); ar = .5 * np.sum(b[:, 0] * np.roll(b[:, 1], -1) - np.roll(b[:, 0], -1) * b[:, 1]); b = b if ar > 0 else b[::-1]
        if g is None:
            c, X, Y, N = (np.asarray(q, float) for q in M); X, Y, N = nz(X), nz(Y), nz(N)
            def g(x, y, h=0.): kx, ky = curva; dx = math.sin(x * kx) / kx if kx else x; dy = math.sin(y * ky) / ky if ky else y; dn = (((math.cos(x * kx) - 1) / kx) if kx else 0) + (((math.cos(y * ky) - 1) / ky) if ky else 0); return c + X * dx + Y * dy + N * (dn + h)
        q = b.mean(0); o_ = g(*q); Y = nz(g(q[0], q[1] + .01) - o_); mao = np.sign(np.cross(g(q[0] + .01, q[1]) - o_, Y) @ (g(q[0], q[1], .01) - o_))
        vi = [(q[0], q[1], q[2] if len(q) > 2 else alto) for q in vinco]; n = len(b); P2 = [Vector(q) for q in b] + [Vector(q[:2]) for q in vi]; ed = [(i, (i + 1) % n) for i in range(n)] + [(n + i, n + i + 1) for i in range(len(vi) - 1)]
        v2, _, f2, ov, _, _ = delaunay_2d_cdt(P2, ed, [list(range(n))], 1, 1e-5); H = [vi[o[0] - n][2] if o and o[0] >= n else 0. for o in ov]; v2 = np.array([tuple(q) for q in v2]); f2 = np.array([t for q in f2 for t in ((q[0], q[i], q[i + 1]) for i in range(1, len(q) - 1))])
        T = np.array([g(x, y, h) for (x, y), h in zip(v2, H)]); D = np.array([g(x, y, h - esp) for (x, y), h in zip(v2, H)]); m = len(T); F = np.concatenate((f2, f2[:, ::-1] + m)); co = {}
        for t in f2:
            for a_, b_ in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])): co[(a_, b_)] = 1
        lad = [t for (a_, b_) in co if (b_, a_) not in co for t in ((a_, a_ + m, b_ + m), (a_, b_ + m, b_))]; F = np.concatenate((F, np.array(lad))); F = F if mao > 0 else F[:, ::-1]
        lo, hi = b.min(0), b.max(0); fio = np.tile(np.column_stack(((hi[1] - v2[:, 1]) / (hi[1] - lo[1]), 2 * (v2[:, 0] - lo[0]) / (hi[0] - lo[0]) - 1)), (2, 1)); s.peca(np.vstack((T, D)), F, tin, osso, fio, tuple(Y))
        if friso is not None:
            e = nz(np.roll(b, -1, 0) - b); nn = np.column_stack((-e[:, 1], e[:, 0])); mi = nz(nn + np.roll(nn, 1, 0)); es = 1 / np.clip((mi * nn).sum(1), .45, 1); I = b + mi * (larg * es)[:, None]; Oo = b - mi * (larg * .22 * es)[:, None]; hI = np.zeros(n)
            if len(vi):   # altura da placa por baixo do friso
                from scipy.interpolate import LinearNDInterpolator; q = LinearNDInterpolator(v2, H, 0.)(I); hI = np.nan_to_num(q)
            W = np.array([[g(*Oo[i], -esp * 1.05), g(*Oo[i], sobe * .55), g(*lerp(Oo[i], I[i], .3), sobe + hI[i] * .3), g(*lerp(Oo[i], I[i], .75), sobe + hI[i] * .75), g(*I[i], hI[i] - .003)] for i in range(n)]).reshape(-1, 3); F = []
            for i in range(n):
                for j in range(5): a_, b_ = i * 5 + j, i * 5 + (j + 1) % 5; a2, b2 = ((i + 1) % n) * 5 + j, ((i + 1) % n) * 5 + (j + 1) % 5; F += [(a_, a2, b2), (a_, b2, b_)]
            F = np.array(F); F = F if mao > 0 else F[:, ::-1]; s.peca(W, F, friso, osso, None, tuple(Y))
        return g
    def aba(s, borda, tin, osso, dentro=(), vincos=(), esp=.020, **a):
        """Folha grossa vista de frente: borda = [(x, z, frente)], dentro = pontos do vinco, vincos = pares de índices (borda e depois dentro)."""
        b = [tuple(q) for q in borda]; T0 = b + [tuple(q) for q in dentro]; n = len(b); ar = sum(b[i][0] * b[(i + 1) % n][1] - b[(i + 1) % n][0] * b[i][1] for i in range(n)); laco = list(range(n)) if ar > 0 else list(range(n))[::-1]
        v2, _, f2, ov, _, _ = delaunay_2d_cdt([Vector(q[:2]) for q in T0], [(laco[i], laco[(i + 1) % n]) for i in range(n)] + list(vincos), [laco], 1, 1e-6); v2 = np.array([tuple(q) for q in v2]); tr = cKDTree(np.array(T0)[:, :2]); H = np.array([np.array(T0)[o[0], 2] if o else np.array(T0)[tr.query(q)[1], 2] for q, o in zip(v2, ov)]); f2 = np.array([t for q in f2 for t in ((q[0], q[i], q[i + 1]) for i in range(1, len(q) - 1))])
        T = np.column_stack((v2[:, 0], -H, v2[:, 1])); vn = normais(T, f2); vn = vn * np.where((vn[:, 1] > 0)[:, None], -1, 1); D = T - vn * esp; m = len(T); F = np.concatenate((f2, f2[:, ::-1] + m)); e = {(t[i], t[(i + 1) % 3]) for t in f2.tolist() for i in range(3)}; F = np.concatenate((F, np.array([t for a_, b_ in e if (b_, a_) not in e for t in ((a_, a_ + m, b_ + m), (a_, b_ + m, b_))])))
        fn = np.cross(T[f2[:, 1]] - T[f2[:, 0]], T[f2[:, 2]] - T[f2[:, 0]]); F = F[:, ::-1] if fn[:, 1].sum() > 0 else F; lo, hi = v2.min(0), v2.max(0); return s.peca(np.vstack((T, D)), F, tin, osso, np.tile(np.column_stack(((hi[1] - v2[:, 1]) / (hi[1] - lo[1]), 2 * (v2[:, 0] - lo[0]) / (hi[0] - lo[0]) - 1)), (2, 1)), (0, 0, 1), **a)
    def laje(s, b, frente, fundo, tin, osso, chanfro=.022):
        """Pedra lapidada: contorno (x, z) com face da frente recuada."""
        b = np.array([q[:2] for q in b], float); c = b.mean(0); i = b + nz(c - b) * chanfro; return s.casco([(x, -frente, z) for x, z in i] + [(x, -frente + chanfro * 1.1, z) for x, z in b] + [(x, -fundo, z) for x, z in i], tin, osso)
    def pano(s, Q, larg, N, tin, osso, nu=5, dobra=.02, esp=.012, dentes=3, rasgo=.16, fase=0., torto=0., concha=0.):
        """Tira de pano grosso pelo eixo Q; larg por ponto; N = para onde olha (um ou por ponto); barra em línguas."""
        Q = np.array(Q, float); n = len(Q); d = nz(np.gradient(Q, axis=0)); N = np.broadcast_to(np.asarray(N, float), (n, 3)); N = nz(N - d * (N * d).sum(1)[:, None]); X = np.cross(d, N); la = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(larg)), larg); L = np.linalg.norm(np.diff(Q, axis=0), axis=1).sum(); U = np.linspace(-1, 1, nu); P = np.zeros((n, nu, 3)); T = np.zeros((n, nu, 2))
        for i in range(n):
            t = i / (n - 1)
            for j, u in enumerate(U): P[i, j] = Q[i] + X[i] * (u + torto * t) * la[i] + N[i] * (dobra * (1 if (j + int(fase)) % 2 else -1) * (.35 + .65 * t) - concha * u * u) ; T[i, j] = t * .86, u
        V = P.reshape(-1, 3).tolist(); T = T.reshape(-1, 2).tolist(); F = []; c = lambda i, j: i * nu + j
        for i in range(n - 1):
            for j in range(nu - 1): q = (c(i, j), c(i, j + 1), c(i + 1, j + 1), c(i + 1, j)); F += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
        for j in range(nu - 1):   # línguas rasgadas em cada gomo
            a_, b_ = P[-1, j], P[-1, j + 1]; k = dentes; meio = (1 - abs((U[j] + U[j + 1]) / 2) * .55) * (.55 + .9 * ((j * 7 + int(fase) * 3) % 5) / 4); ant = c(n - 1, j)
            for z in range(k): p0, p1 = z / k, (z + 1) / k; l = L * rasgo * meio * (.45 + .85 * s.r.random()) * (1 if z != k // 2 else 1.25); pt = lerp(a_, b_, p0 + (p1 - p0) * s.r.uniform(.3, .7)) + d[-1] * l; V.append(pt.tolist()); T.append((1., U[j])); ip = len(V) - 1; prox = c(n - 1, j + 1); 
            # malha simples: cada língua é um triângulo entre dois pontos da barra
            base = [ant]
            for z in range(1, k): V.append((lerp(a_, b_, z / k) + d[-1] * L * rasgo * .12 * s.r.random()).tolist()); T.append((.90, U[j])); base.append(len(V) - 1)
            base.append(c(n - 1, j + 1)); pts = [len(V) - (k - 1) - k + z for z in range(k)]
            for z in range(k): F.append((base[z], base[z + 1], pts[z]))
            for z in range(1, k): F.append((ant, base[z + 1] if z + 1 <= k else base[-1], base[z])) if z < k else None
        V = np.array(V); F = np.array(F); T = np.array(T); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); q = cKDTree(Q).query(V[F].mean(1))[1]; inv = (fn * N[q]).sum(1) < 0; F[inv] = F[inv][:, ::-1]
        vn = normais(V, F); m = len(V); V2 = np.vstack((V, V - vn * esp)); F2 = np.concatenate((F, F[:, ::-1] + m)); e = {}
        for t in F:
            for a_, b_ in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])): e[(a_, b_)] = 1
        F2 = np.concatenate((F2, np.array([t for (a_, b_) in e if (b_, a_) not in e for t in ((a_, a_ + m, b_ + m), (a_, b_ + m, b_))]))); return s.peca(V2, F2, tin, osso, np.tile(T, (2, 1)), tuple(d.mean(0)))
    def luz(s, c, r, cor, osso, R=np.eye(3), nu=8, nv=4): s.bola(c, r, cor, osso, nu, nv, R, mat='luz')
    def tampa(s):
        """Tira as faces que ninguém vê (peça dentro de peça): sobra mais textura para o que aparece."""
        from mathutils.bvhtree import BVHTree; V = np.vstack([p.V for p in s.pec]); F, n = [], 0
        for p in s.pec: F.append(p.F + n); n += len(p.V)
        T = BVHTree.FromPolygons([tuple(v) for v in V], [tuple(int(i) for i in f) for f in np.concatenate(F)]); g = np.random.default_rng(1).normal(0, 1, (26, 3)); g = [Vector(q) for q in nz(g)]; tot = 0
        for p in s.pec:
            if p.mat == 'luz': continue
            fica = np.ones(len(p.F), bool)
            for i, f in enumerate(p.F):
                a, b, c = p.V[f]; nn = np.cross(b - a, c - a); L = np.linalg.norm(nn)
                if L < 1e-10: continue
                nv = Vector(nn / L); visto = False
                for w in ((.34, .33, .33), (.8, .1, .1), (.1, .8, .1), (.1, .1, .8), (.45, .45, .1), (.1, .45, .45), (.45, .1, .45)):
                    o = Vector(a * w[0] + b * w[1] + c * w[2]) + nv * .0015
                    for d in g:
                        k = d.dot(nv)
                        if k < 0: d = -d
                        if T.ray_cast(o, d, .40)[0] is None: visto = True; break
                    if visto: break
                fica[i] = visto
            if fica.any() and not fica.all(): p.F = p.F[fica]; tot += (~fica).sum()
        s.pec = [p for p in s.pec if len(p.F)]; print('escondidas', tot, flush=True)
    def sai(s, raiz, px):
        s.tampa()
        if s.altura:   # tamanho de hoje no jogo
            k = s.altura / max(p.V[:, 2].max() for p in s.pec)
            for p in s.pec: p.V = p.V * k; w = p.osso; p.osso = (lambda P, w=w: w(P / k)) if callable(w) else w; f = p.pinta; p.pinta = (lambda P, N, c, h, *a, f=f: f(P / k, N, c, h, *a)); r = getattr(p, 'aspero', None); p.aspero = r and (lambda P, fio, c, r=r: r(P / k, fio, c))
            s.O = {b: (o[0], tuple(np.multiply(o[1], k)), tuple(np.multiply(o[2], k))) for b, o in s.O.items()}; [setattr(c, 'raiz', c.raiz * k) for c in s.cl[1].values()]
        print('peças', len(s.pec), 'tri', sum(len(p.F) for p in s.pec), flush=True); d = assa(s.nome, s.pec, px, None, 48 if px > 1024 else 72); o = leve(d, s.pec, f'{raiz}/texturas/c', 92); o.name = o.data.name = s.nome
        from monta import vestir_; A, cl = s.cl; arm = esqueleto('Esqueleto', s.O); vestir_(o, arm); finaliza(A, arm, cl, {}); exportar(f'{raiz}/modelos/{s.nome}.glb', [arm, o]); print('PRONTO', s.nome, 'tri', len(o.data.polygons), flush=True)
def _vira(V, F): c = V.mean(0); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); i = ((V[F].mean(1) - c) * fn).sum(1) < 0; F = F.copy(); F[i] = F[i][:, ::-1]; return F
CRIA = {}
def cria(n): return lambda f: CRIA.setdefault(n, f)
X3 = np.eye(3); FR, Z, LAT = V3(0, -1, 0), V3(0, 0, 1), V3(1, 0, 0)
if __name__ == '__main__':
    limpar(); raiz, n = sys.argv[1:3]; px = int(sys.argv[3]) if len(sys.argv) > 3 else 2048; sys.modules['faceta'] = sys.modules['__main__']; import criaturas; m = CRIA[n](); m.sai(raiz, px); os._exit(0)
