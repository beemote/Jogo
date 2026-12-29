"""Alfaiate do Ferrovento: roupa, armadura, bota, pele e cabelo como malha limpa costurada em cima do corpo.
Cada peça nasce com borda exata, espessura e debrum; a pintura é de herói (cor cheia, sombra quente no vão, luz na quina)."""
import os; os.environ['LIMPO'] = '1'
import pessoa; from pessoa import *; from motor import recorta, _obj_, leve
from scipy.sparse import coo_matrix
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d as g1
Z_ = np.array((0, 0, 1.))
def nz(v): v = np.asarray(v, float); return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)
def normais(V, F):
    a = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); n = np.zeros_like(V); [np.add.at(n, F[:, i], a) for i in range(3)]; return nz(n)
def cor_(c, f=1.): return np.clip((np.array(hexa(c)) if isinstance(c, str) else np.array(c)) * f, 0, 1)
class P_:   # uma peça pronta
    def __init__(s, V, F, mat, cor, osso, **a):
        s.V, s.F, s.mat, s.cor, s.osso = np.asarray(V, float), np.asarray(F, int), mat, cor_(cor), osso; s.debrum = None; s.larg = .012; s.linha = None; s.tinge = {'aco': .13, 'ouro': .05, 'couro': .04}.get(mat, 0.); s.brilho = 0.; s.dobra = None; s.pinta = None; s.bord = None; s.N = None; s.barra = 0.; s.gasto = .5; s.eixo = None; s.trama = 0.; s.bd = None; s.fio = None; s.grava = None; s.costura = None
        for x, v in a.items(): setattr(s, x, v)
        if s.N is None: s.N = normais(s.V, s.F)
def _beira(F, n):   # arestas de borda, na ordem do triângulo
    e = np.concatenate((F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]])); ch = np.minimum(e[:, 0], e[:, 1]) * n + np.maximum(e[:, 0], e[:, 1]); u, i, c = np.unique(ch, return_index=True, return_counts=True); return e[i[c == 1]]
def amostra(V, e, h=.003):
    if not len(e): return None
    L = [V[a] + (V[b] - V[a]) * np.linspace(0, 1, max(2, int(np.linalg.norm(V[b] - V[a]) / h)))[:, None] for a, b in e]; return cKDTree(np.concatenate(L))
def recorte(V, F, r):   # fica só r<0, com a borda cortada exatamente na linha
    V = list(V); r = list(r); novo = {}; O = []
    def meio(a, b):
        ch = (min(a, b), max(a, b))
        if ch not in novo: t = r[a] / (r[a] - r[b]); t = min(max(t, .02), .98); novo[ch] = len(V); V.append(V[a] + (V[b] - V[a]) * t); r.append(0.)
        return novo[ch]
    for t in F:
        d = [r[i] < 0 for i in t]; n = sum(d)
        if n == 3: O.append(tuple(t))
        elif n == 1: k = d.index(True); a, b, c = t[k], t[(k + 1) % 3], t[(k + 2) % 3]; O.append((a, meio(a, b), meio(a, c)))
        elif n == 2: k = d.index(False); a, b, c = t[k], t[(k + 1) % 3], t[(k + 2) % 3]; x, y = meio(a, b), meio(a, c); O += [(x, b, c), (x, c, y)]
    V = np.array(V); O = np.array(O); u, i = np.unique(O, return_inverse=True); return V[u], i.reshape(-1, 3)
def ilhas_(V, F, m=.12):   # tira retalhos soltos
    n = len(V); A = coo_matrix((np.ones(len(F) * 2), (np.r_[F[:, 0], F[:, 1]], np.r_[F[:, 1], F[:, 2]])), (n, n)); from scipy.sparse.csgraph import connected_components; q, l = connected_components(A, False); c = np.bincount(l[F[:, 0]], minlength=q); F = F[c[l[F[:, 0]]] >= m * c.max()]; u, i = np.unique(F, return_inverse=True); return V[u], i.reshape(-1, 3)
def engrossa(V, F, N, t, fundo=.012):   # beirada com espessura virada para dentro
    e = _beira(F, len(V)); u = np.unique(e); mp = {a: i for i, a in enumerate(u)}; n = len(V); m = len(u); dentro = V[u] - N[u] * t; q = np.array([(mp[a], mp[b]) for a, b in e]); viz = np.zeros((m, 3)); G_ = np.zeros((m, 3))
    ed = nz(V[e[:, 1]] - V[e[:, 0]]); fora = np.cross(ed, N[e[:, 0]]); np.add.at(G_, q[:, 0], fora); np.add.at(G_, q[:, 1], fora); G_ = nz(G_); fim = dentro - G_ * fundo
    V2 = np.concatenate((V, V[u], dentro, dentro, fim)); N2 = np.concatenate((N, G_, G_, -N[u], -N[u])); f = []
    for a, b in q: f += [(n + a, n + m + b, n + b), (n + a, n + m + a, n + m + b), (n + 2 * m + a, n + 3 * m + b, n + 2 * m + b), (n + 2 * m + a, n + 3 * m + a, n + 3 * m + b)]
    return V2, np.concatenate((F, np.array(f))), N2, e
def grade(X, fecha=False, esp=0., verso=True, para=None):   # X[nu, nv, 3] -> malha; esp > 0: frente, verso e beirada
    nu, nv = X.shape[:2]; V = X.reshape(-1, 3); I = np.arange(nu * nv).reshape(nu, nv); J = np.concatenate((I, I[:1])) if fecha else I; a, b, c, d = J[:-1, :-1].ravel(), J[1:, :-1].ravel(), J[1:, 1:].ravel(), J[:-1, 1:].ravel(); F = np.concatenate((np.column_stack((a, b, c)), np.column_stack((a, c, d)))); N = normais(V, F)
    if para is not None and ((V - para) * N).sum() < 0: F, N = F[:, ::-1], -N
    if not esp: return V, F, N, _beira(F, len(V))
    if not verso: return engrossa(V, F, N, esp, .010)
    e = _beira(F, len(V)); n = len(V); V2 = np.concatenate((V, V - N * esp)); F2 = np.concatenate((F, F[:, ::-1] + n)); u = np.unique(e); mp = {a: i for i, a in enumerate(u)}; m = len(u); ed = nz(V[e[:, 1]] - V[e[:, 0]]); fo = np.cross(ed, N[e[:, 0]]); G_ = np.zeros((m, 3)); q = np.array([(mp[a], mp[b]) for a, b in e]).reshape(-1, 2); np.add.at(G_, q[:, 0], fo); np.add.at(G_, q[:, 1], fo); G_ = nz(G_)
    f = [t for a, b in q for t in ((2 * n + a, 2 * n + m + b, 2 * n + b), (2 * n + a, 2 * n + m + a, 2 * n + m + b))]; return np.concatenate((V2, V[u], V[u] - N[u] * esp)), np.concatenate((F2, np.array(f))) if f else F2, np.concatenate((N, -N, G_, G_)), e
def fora(V, F, N, c):   # garante o lado de fora
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); return F, N
def junta(*L):
    V, F, N = [], [], []; n = 0
    for v, f, m in L: V.append(v); F.append(f + n); N.append(m); n += len(v)
    return np.concatenate(V), np.concatenate(F), np.concatenate(N)
def tubo(Q, R, lados=6, fecha=False, up=None, ach=1., tampa=True):
    """Tubo ao longo de Q (n,3) com raio R (n); ach achata no sentido up."""
    Q = np.asarray(Q, float); n = len(Q); R = np.broadcast_to(R, (n,)); d = np.roll(Q, -1, 0) - np.roll(Q, 1, 0) if fecha else np.gradient(Q, axis=0); d = nz(d); up = np.broadcast_to(np.asarray((0, 0, 1.) if up is None else up, float), (n, 3)); x = nz(np.cross(up, d)); y = np.cross(d, x)
    a = np.arange(lados) * T2 / lados; X = Q[None] + (np.cos(a)[:, None, None] * x[None] + np.sin(a)[:, None, None] * y[None] * ach) * R[None, :, None]; X = X.transpose(1, 0, 2) if fecha else X   # [volta, passo] ou [passo, volta]
    if fecha: X = np.concatenate((X, X[:, :1]), 1)[:, ::-1]; V, F, N, _ = grade(X, True); return V, F, N
    X = np.concatenate((X, X[:1])).transpose(1, 0, 2); V, F, N, _ = grade(X[:, ::-1] if 0 else X); w = lados + 1; k = np.arange(n) * w; N[k] = N[k + lados] = nz(N[k] + N[k + lados]); ce = Q.repeat(w, 0)
    if ((V - ce) * N).sum() < 0: F = F[:, ::-1]; N = -N
    if tampa:
        for i, s in ((0, -1), (n - 1, 1)):
            if R[i] > .0025: b = len(V); V = np.concatenate((V, X[i][:-1], Q[i][None])); N = np.concatenate((N, np.repeat((d[i] * s)[None], lados + 1, 0))); f = np.array([(b + j, b + (j + 1) % lados, b + lados) for j in range(lados)]); g = np.cross(V[f[0, 1]] - V[f[0, 0]], V[f[0, 2]] - V[f[0, 0]]); f = f[:, ::-1] if g @ d[i] * s < 0 else f; F = np.concatenate((F, f))
    return V, F, N
def bola(c, r, R=None, nu=10, nv=6):
    a = np.arange(nu + 1) * T2 / nu; b = np.linspace(-math.pi / 2, math.pi / 2, nv + 1); U = np.stack((np.cos(a)[:, None] * np.cos(b), np.sin(a)[:, None] * np.cos(b), np.broadcast_to(np.sin(b), (nu + 1, nv + 1))), -1); r = np.broadcast_to(r, (3,)); X = U * r; N = nz(U / r)
    if R is not None: X, N = X @ R.T, N @ R.T
    V, F, _, _ = grade(X + c); return V, F, N.reshape(-1, 3)
def bloco(c, h, R=np.eye(3), ch=.25):   # caixa de canto chanfrado (h = meias medidas)
    h = np.array(h, float); c = np.array(c, float); m = min(h) * ch; import itertools; P, Q = [], []
    for ax in range(3):
        for s in (1, -1):
            u, v = (ax + 1) % 3, (ax + 2) % 3
            for a, b in ((1, 1), (-1, 1), (-1, -1), (1, -1)): p = np.zeros(3); p[ax] = s * h[ax]; p[u] = a * (h[u] - m); p[v] = b * (h[v] - m); P.append(p); q = np.zeros(3); q[ax] = s; Q.append(q)
    P = np.array(P); from scipy.spatial import ConvexHull; H_ = ConvexHull(P); F = []
    for t, eq in zip(H_.simplices, H_.equations): n = np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]]); F.append(t if n @ eq[:3] > 0 else t[::-1])
    P = P @ R.T + c; Q = np.array(Q) @ R.T; return P, np.array(F), Q
def base_(n, cima=(0, 0, 1.)): z = nz(n); y = np.array(cima, float); y = nz(y - z * (y @ z)); return np.column_stack((np.cross(y, z), y, z))
class Atelie:
    def __init__(k):
        k.K = Kit(); k.V = k.K.V; k.J = k.V.J; k.H = k.K.H; k.zq, k.yq, k.nk = k.K.zq, k.K.yq, k.K.nk; k.L = []; k._fio = {}; k._vivo = []; k.c = k.K.c; k.c.fino(); k.v0, k.t0 = k.c.vf, k.c.tf; n = len(k.v0); e = np.concatenate((k.t0[:, [0, 1]], k.t0[:, [1, 2]], k.t0[:, [2, 0]])); e = np.concatenate((e, e[:, ::-1])); A = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)).tocsr(); A.data[:] = 1; k.A = A; k.gr = np.asarray(A.sum(1)).ravel()[:, None]; k._l = {0: k.v0}; W = k.V.W(k.v0); k.w0 = W
    def f(k, P): return k.V.f(np.asarray(P, float))
    def liso(k, n):
        if n not in k._l:
            v = k.v0.copy()
            for i in range(n): v = .35 * v + .65 * (k.A @ v) / k.gr
            k._l[n] = v
        return k._l[n]
    def peso(k, *ns): return sum((k.w0.get(a, np.zeros(len(k.v0))) for a in k.w0 if a.split('.')[0] in ns or a in ns), np.zeros(len(k.v0)))
    def roupa(k, mat, cor, ossos, corte, fo=.006, lisa=24, alvo=1500, esp=.004, dobra=None, amp=.004, osso=None, **a):
        v = k.liso(lisa); m = k.peso(*ossos) > .30; m = m[k.t0].any(1); r = corte(v); m &= (r[k.t0] < .035).any(1); u, t = np.unique(k.t0[m], return_inverse=True); t = t.reshape(-1, 3); o = _obj_('t', v[u], t); aplicar(o, 'DECIMATE', ratio=min(1, alvo / len(t))); me = o.data; me.calc_loop_triangles(); V = np.array([q.co[:] for q in me.vertices]); F = np.array([q.vertices[:] for q in me.loop_triangles]); bpy.data.objects.remove(o)
        N = normais(V, F); ff = fo(V) if callable(fo) else fo
        for _ in range(3): d = k.f(V); V = V + N * np.maximum(ff - d, 0)[:, None]
        N = normais(V, F)
        if dobra is not None: V = V + N * (amp * np.maximum(dobra(V), -.6))[:, None]
        V, F = ilhas_(*recorte(V, F, corte(V))); N = normais(V, F); V, F, N, e = engrossa(V, F, N, esp); p = P_(V, F, mat, cor, osso or k.V.W, N=N, **a); p.laco = V; p.bd = amostra(V, e); p.e = e; k.L.append(p); return p
    def add(k, m, mat, cor, osso, e=None, **a):
        V, F, N = m[:3]; p = P_(V, F, mat, cor, osso, N=N, **a); p.bd = amostra(V, e if e is not None else (m[3] if len(m) > 3 else [])); k.L.append(p); return p
    def lacos(k, p):   # beiradas em ordem
        nx = {a: b for a, b in p.e}; L = []
        while nx:
            a, b = next(iter(nx.items())); q = [a]; del nx[a]
            while b in nx: q.append(b); c = nx.pop(b); b = c
            L.append((np.array([p.V[i] for i in q]), np.array([p.N[i] for i in q]), b == q[0]))
        return L
    def cordao(k, p, cor, r=.0045, mat='ouro', passo=.022, quais=None, lados=5, osso=None, **a):   # debrum em relevo na beirada
        for i, (Q, N, f) in enumerate(k.lacos(p)):
            s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.concatenate((Q, Q[:1])), axis=0), axis=1))]; L = s[-1]
            if L < .06 or (quais is not None and i not in quais): continue
            n = max(6, int(L / passo)); u = np.linspace(0, L, n, endpoint=not f); X = np.column_stack([np.interp(u, s if f else s[:-1], np.r_[Q[:, j], Q[0, j]] if f else Q[:, j]) for j in range(3)]); M = nz(np.column_stack([np.interp(u, s if f else s[:-1], np.r_[N[:, j], N[0, j]] if f else N[:, j]) for j in range(3)])); [X.__setitem__(slice(None), .5 * X + .25 * (np.roll(X, 1, 0) + np.roll(X, -1, 0))) for _ in range(2) if f]; k.add(tubo(X - M * r * .2, r, lados, f, M), mat, cor, osso or p.osso, **a)
    # ------------------------------------------------ fatias do corpo
    def raios(k, o, x, y, seg, fo, rmax=.34, a0=0., a1=T2, passo=.004):   # do eixo para fora até a pele + folga
        a = np.linspace(a0, a1, seg, endpoint=a1 - a0 < 6.2); D = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y; R = np.arange(.012, rmax, passo); P = o + D[:, None] * R[None, :, None]; d = k.f(P.reshape(-1, 3)).reshape(seg, -1) - fo; m = d > 0; i = np.where(m.any(1), m.argmax(1), len(R) - 1); i1 = np.maximum(i - 1, 0); d0, d1 = d[np.arange(seg), i1], d[np.arange(seg), i]; t = np.where(i > 0, np.clip(-d0 / (d1 - d0 + 1e-9), 0, 1), 0); return R[i1] + (R[i] - R[i1]) * t, D
    def manga(k, osso, t0, t1, fo, n=8, seg=16, mat='couro', cor='#74421f', frente=(0, -1, 0), abre=None, esp=.004, infla=None, liso=1.4, ini=None, passo=None, pes=None, verso=False, **a):
        """Peça em volta de um osso: anéis limpos. infla(t, ang) soma raio; abre = meio ângulo aberto atrás."""
        A, B = (np.array(q) for q in k.V.osso(osso)); d = nz(B - A); y = np.array(frente, float); y = nz(y - d * (y @ d)); x = np.cross(d, y); T = np.linspace(t0, t1, n); a0, a1 = (math.pi / 2 - math.pi + abre, math.pi / 2 + math.pi - abre) if abre else (math.pi / 2, math.pi / 2 + T2); Rs = []
        for t in T: r, D = k.raios(A + (B - A) * t, x, y, seg, fo, .20, a0, a1); r = np.minimum(r, np.median(r) * 1.5); Rs.append(r)
        Rs = np.array(Rs); Rs = g1(g1(Rs, liso, 1, mode='nearest' if abre else 'wrap'), .8, 0, mode='nearest'); ang = np.linspace(a0, a1, seg, endpoint=bool(abre)) - math.pi / 2
        for i, t in enumerate(T): Rs[i] += infla(t, ang) if infla else 0
        X = np.stack([A + (B - A) * t + D * Rs[i][:, None] for i, t in enumerate(T)], 1); m = grade(X, not abre, esp, verso, np.repeat((A + np.outer(T, B - A))[None], seg, 0).reshape(-1, 3)); p = k.add(m, mat, cor, pes or osso, **a); p.X = X; p.e = m[3]; return p
    def vira(k, m, A, d):   # casca fechada: as duas faces já olham para fora
        V, F, N, e = m; n = len(V); q = V - A; q = q - np.outer(q @ d, d); f = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); vol = (V[F[:, 0]] * f).sum(); return (V, F[:, ::-1], -N, e) if vol < 0 else m
    def cinta(k, o, n, alt, fo, seg=36, mat='couro', cor='#5a3420', osso=None, frente=(0, -1, 0), casca_=True, esp=.005, perfil=None, **a):
        """Cinta esticada em volta do tronco no plano (o, n)."""
        n = nz(n); y = np.array(frente, float); y = nz(y - n * (y @ n)); x = np.cross(n, y); o = np.array(o, float); r, D = k.raios(o, x, y, 72, fo, .32); r = np.minimum(r, np.median(r) * 1.6); Q = np.column_stack((D @ x, D @ y)) * r[:, None]
        if casca_:
            from scipy.spatial import ConvexHull; h = ConvexHull(Q); hv = Q[h.vertices]; hv = np.concatenate((hv, hv[:1])); an = np.arctan2(D @ y, D @ x); r2 = np.zeros(72)
            for i in range(72):
                u = np.array((math.cos(an[i]), math.sin(an[i]))); b = 0
                for p, q in zip(hv, hv[1:]):
                    M = np.array((u, p - q)).T; de = np.linalg.det(M)
                    if abs(de) > 1e-12: t, s = np.linalg.solve(M, p); b = t if -1e-6 <= s <= 1 + 1e-6 and t > b else b
                r2[i] = b
            r = g1(np.maximum(r2, r * .98), 1.2, mode='wrap')
        i = np.arange(seg) * 72 / seg; r = np.interp(i, np.arange(73), np.r_[r, r[0]]); an = i * T2 / 72; D = np.cos(an)[:, None] * x + np.sin(an)[:, None] * y; pf = perfil or [(-1, -.0015), (-.8, .001), (.8, .001), (1, -.0015)]; X = np.stack([o + n * alt * h + D * (r + q)[:, None] for h, q in pf], 1); m = grade(X, True, esp, False, o); p = k.add(m, mat, cor, osso or k.V.W, **a); p.anel = lambda u: o + (np.cos(u) * x + np.sin(u) * y) * np.interp(u % T2, np.r_[an, T2], np.r_[r, r[0]]); p.dir_ = lambda u: np.cos(u) * x + np.sin(u) * y; p.n = n; p.e = m[3]; return p
    # ------------------------------------------------ enfeites
    def fivela(k, p, u=math.pi / 2, w=.024, h=.026, cor='#d9ab45', osso=None):
        c = p.anel(u) + p.dir_(u) * .008; R = base_(p.dir_(u), p.n); q = R[:, 0]; y = R[:, 1]; Q = np.array([c + q * w * a + y * h * b for a, b in ((1, .75), (.75, 1), (-.75, 1), (-1, .75), (-1, -.75), (-.75, -1), (.75, -1), (1, -.75))]); k.add(tubo(Q, .0052, 6, True, R[:, 2]), 'ouro', cor, osso or p.osso); k.add(tubo([c - q * w * 1.0, c + q * w * .9], .0032, 5, False, R[:, 2]), 'ouro', cor, osso or p.osso)
    def bolsa(k, p, u, s=1., cor='#8a5630', osso=None, cai=-.022):
        d = p.dir_(u); c = p.anel(u) + d * .020 * s + Z_ * cai; R = base_(d); o_ = osso or p.osso; k.add(bloco(c, (.034 * s, .036 * s, .019 * s), R, .45), 'couro', cor, o_); k.add(bloco(c + R[:, 1] * .020 * s + d * .004, (.0365 * s, .020 * s, .0195 * s), R, .45), 'couro', cor_(cor, .72), o_); k.add(bola(c + d * .024 * s + R[:, 1] * .004 * s, (.006, .006, .005), R, 6, 4), 'ouro', '#d9ab45', o_)
    def pino(k, x, n, r=.007, cor='#d9ab45', osso=None, mat='ouro'): k.add(bola(np.array(x), (r, r, r * .6), base_(n), 7, 4), mat, cor, osso or k.V.W)
    def gema(k, x, n, r, T, osso, cor=None): R = base_(n); x = np.array(x, float); a = np.arange(12) * T2 / 12; k.add(tubo(x + (np.cos(a)[:, None] * R[:, 0] + np.sin(a)[:, None] * R[:, 1] * 1.15) * r, r * .26, 6, True, R[:, 2]), 'ouro', T['o'], osso); k.add(bola(x, (r * .92, r * 1.06, r * .62), R, 10, 6), 'luz', cor or T['l'] or '#7fd8ff', osso)
    def mecha(k, Q, r, mat, cor, osso, lados=5, ach=.5, up=None, n=6, **a):
        Q = np.asarray(Q, float); X = CubicSpline(np.linspace(0, 1, len(Q)), Q)(np.linspace(0, 1, n)); u = np.linspace(0, 1, n); R = r * np.maximum((1 - u ** 2.4) ** .8, .04) * (.62 + .38 * np.sin(np.pi * np.minimum(u * 1.5 + .12, 1))); V, F, N = tubo(X, R, lados, False, up, ach, False); k._id = getattr(k, '_id', 0) + 1; w = lados + 1; k._fio[id(V)] = np.column_stack((np.tile(np.arange(w) / lados, n), np.repeat(u, w), np.full(n * w, k._id))); k._vivo.append(V); return V, F, N
    def tufos(k, L, mat, cor, osso, **a): V, F, N = junta(*L); fio = np.concatenate([k._fio.get(id(q[0]), np.zeros((len(q[0]), 3))) for q in L]); return k.add((V, F, N), mat, cor, osso, fio=fio, **a)
# ================================================================ pintura
def _pinta(p, P, N, A, cv, bdq, fio):
    n = len(P); mt = p.mat; base = p.cor; c = np.repeat(base[None], n, 0); h = np.zeros(n); br = .5 + .5 * ruido(P * (9, 9, 5), 4); br2 = ruido(P * 31, 6); metal = mt in ('aco', 'ouro')
    if p.pinta is not None: c, h = p.pinta(P, N, c, h, fio) if fio is not None and mt in ('pelo_', 'mestre_') else p.pinta(P, N, c, h)
    if mt == 'pano':
        d = fluxo(P, (.05, .05, 1), .026, .34, 5); tr = np.sin(P[:, 2] * 1900) * np.sin((P[:, 0] + P[:, 1]) * 1900); h = h + .0016 * d + .00012 * tr; c = c * (1 + .13 * d + .09 * br2 + .05 * tr)[:, None]; ro = .90 + .05 * br2
    elif mt == 'couro':
        e, _, _ = celulas(P, .0052, 3); g = sst(.0, .30, e); h = h + .00026 * g + .0007 * ruido(P * 34, 5); ris = sst(.72, .86, fluxo(P, (1, .4, .3), .0040, .05, 9)); c = c * (.80 + .22 * br + .10 * br2 + .10 * g)[:, None]; c = c + .28 * ris[:, None] * (np.minimum(c * 1.7 + .05, 1) - c); ro = .56 + .12 * br - .08 * g
    elif metal:
        es = fluxo(P, (.2, .1, 1), .0024, .10, 9); ris = sst(.76, .88, fluxo(P, (1, .3, .6), .0030, .055, 11)); bat = ruido(P * 52, 12); h = h + .00030 * bat - .00018 * ris; c = c * (.76 + .22 * br + .10 * br2 + .06 * es)[:, None]; ro = .30 + .16 * br + .08 * br2 + .10 * ris; c = c + .35 * ris[:, None] * (np.minimum(c * 1.5 + .08, 1) - c)
    elif mt == 'cabelo':
        if fio is not None: f = ruido(np.column_stack((fio[:, 0] * 15 + fio[:, 2] * 7.3, fio[:, 1] * 1.6, fio[:, 2] * 3.7)), 3); tom = ruido(np.column_stack((fio[:, 2] * 5.3, fio[:, 2] * 0, fio[:, 2] * 0 + .5)), 7); c = c * (.62 + .62 * sst(.0, .75, fio[:, 1]) + .30 * f + .14 * tom)[:, None]
        else: f = fluxo(P, p.eixo or (0, .3, -1), .0045, .12, 3); c = c * (.62 + .24 * f)[:, None]
        h = h + .0009 * f; ro = .50 + .06 * f
    elif mt == 'pele': ro = .50 + .06 * br2; c = c * (1 + .035 * br2)[:, None]
    elif mt == 'luz': return np.clip(c * (.65 + .5 * br)[:, None], .004, 1), h, np.full(n, .3)
    elif mt == 'olho': return c * np.clip(.55 + .45 * A, 0, 1)[:, None], h, np.full(n, .18)
    elif mt == 'mestre_': ro = p.aspero(P, fio, c)
    else: ro = np.full(n, getattr(p, 'ro', .7))
    if p.grava is not None:   # gravação em relevo, com fundo escuro e fio dourado
        g, zona = p.grava(P, N); cg = np.array(p.debrum if p.debrum is not None else base * 1.4); c = c * (1 - .38 * zona * (1 - g))[:, None]; c = c + (g * .92)[:, None] * (cg * (.85 + .25 * br)[:, None] - c); h = h + .0012 * g; ro = ro - .06 * g
    if p.debrum is not None and p.bd is not None:
        d = bdq; w = p.larg; m = sst(w, w - .0011, d); per = sst(.0, .0022, d) * sst(w, w - .0026, d); h = h + .0013 * per; som = sst(w + .008, w, d) * (1 - m); c = c * (1 - .45 * som)[:, None]; cd = np.array(p.debrum) * (.74 + .26 * br + .10 * br2 + .16 * per)[:, None]; c = c + m[:, None] * (cd - c); ro = ro + m * ((.40 if metal else ro) - ro)
        if p.linha is not None: q = sst(.0021, .0009, np.abs(d - w - .0085)); c = c + (q * .9)[:, None] * (np.array(p.linha) * (.8 + .25 * br)[:, None] - c); h = h + .0006 * q
        elif metal: q = sst(.0016, .0005, np.abs(d - w - .0075)); c = c * (1 - .42 * q)[:, None]; h = h - .0007 * q
        elif mt == 'couro': tr = sst(-.2, .3, np.sin((P[:, 0] + P[:, 1] + P[:, 2]) * 720)); q = sst(.0013, .0006, np.abs(d - w - .0045)) * tr; c = c + (q * .8)[:, None] * (np.minimum(base * 1.9 + .12, 1) - c); h = h + .0004 * q
    if p.bd is not None and mt not in ('pele', 'cabelo'): q = sst(.0050, .0004, bdq) * (.35 + .5 * sst(-.3, .5, br2)) * p.gasto * 1.6; c = c + q[:, None] * (np.minimum(c * 1.6 + .06, 1) - c)
    if mt not in ('pele', 'cabelo'):
        q = np.clip(cv * .5, 0, .5) * (1. if metal or mt == 'couro' else .4); c = c + q[:, None] * (np.minimum(c * 1.45 + .05, 1) - c); c = c * np.interp(P[:, 2], (0, .35, 1.5, 1.9), (.70, .90, 1.04, 1.06))[:, None]
    s = np.clip((1.10 if mt not in ('pele', 'olho') else .55) * (1 - A), 0, .86); lum = (c @ np.array([.3, .6, .1]))[:, None]; som = np.clip(lum + (c - lum) * 1.25, 0, 1) * ((.42, .34, .35) if mt != 'pele' else (.66, .40, .36)); c = c + s[:, None] * (som - c); return np.clip(c, .004, 1), h, np.clip(ro, .2, 1)
def assa(nome, L, tam, corpo=None, ao=48):
    """Peças -> dicionário do formato do jogo (malha, pesos, UV, cor, relevo, aspereza)."""
    t0 = time.time(); Vs, Fs, Ns, GF, GV, cvs, Ws, Fi = [], [], [], [], [], [], [], []; n = 0
    for i, p in enumerate(L):
        V, F, N = p.V, p.F, nz(p.N); a = np.linalg.norm(np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]), axis=1); F = F[a > 1e-9]; Vs.append(V); Fs.append(F + n); Ns.append(N); GF.append(np.full(len(F), i)); GV.append(np.full(len(V), i)); n += len(V); Fi.append(p.fio if p.fio is not None else np.zeros((len(V), 3)))
        e = np.concatenate((F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]])); e = np.concatenate((e, e[:, ::-1])); s = np.zeros(len(V)); ct = np.zeros(len(V)); dl = V[e[:, 1]] - V[e[:, 0]]; np.add.at(s, e[:, 0], -(dl * N[e[:, 0]]).sum(1) / (np.linalg.norm(dl, axis=1) + 1e-6)); np.add.at(ct, e[:, 0], 1); cvs.append(s / np.maximum(ct, 1))
        w = p.osso; w = {w: np.ones(len(V))} if isinstance(w, str) else {a: b * np.ones(len(V)) for a, b in w.items()} if isinstance(w, dict) else w(V); ks = list(w); M = np.column_stack([np.broadcast_to(w[a], (len(V),)) for a in ks]); o = np.argsort(-M, 1)[:, :4]
        for j in range(len(V)): q = {ks[x]: float(M[j, x]) for x in o[j] if M[j, x] > .01}; s_ = sum(q.values()); Ws.append({a: b / s_ for a, b in q.items()} if s_ else {ks[0]: 1.})
    V, F, N, GF, GV, cv = (np.concatenate(q) for q in (Vs, Fs, Ns, GF, GV, cvs)); u_ = np.sort(np.unique(np.sort(F, 1), axis=0, return_index=True)[1]); F, GF = F[u_], GF[u_]; o = _obj_(nome, V, F); me = o.data; assert len(me.polygons) == len(F), 'malha mudou'; uv = recorta(V, F, GF, None, tam).reshape(-1, 3, 2); me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv.ravel().astype(np.float32)); print(nome, 'tri', len(F), 'recorte', round(time.time() - t0, 1), flush=True)
    me.polygons.foreach_set('use_smooth', [True] * len(F)); me.normals_split_custom_set_from_vertices([tuple(x) for x in N])
    # sombra de contato pelo Cycles
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = ao; sc.world = sc.world or bpy.data.worlds.new('w'); sc.world.light_settings.distance = globals().get("AO_DIST", .16); im = bpy.data.images.new('ao', tam, tam, float_buffer=True, is_data=True); m = bpy.data.materials.new('b'); m.use_nodes = True; tx = m.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = im; m.node_tree.nodes.active = tx; me.materials.append(m); oc = None
    if corpo is not None: oc = _obj_('corpo', *corpo)
    sc.render.bake.margin = 6; sc.render.bake.use_selected_to_active = False; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.bake(type='AO'); AO = np.zeros(tam * tam * 4, np.float32); im.pixels.foreach_get(AO); AO = AO.reshape(tam, tam, 4)[..., 0]; bpy.data.objects.remove(o); oc and bpy.data.objects.remove(oc); print('sombra', round(time.time() - t0, 1), flush=True)
    T = tam; PX = uv * T - .5; pos = np.zeros((T, T, 3), np.float32); nor = np.zeros((T, T, 3), np.float32); cu = np.zeros((T, T), np.float32); gi = np.full((T, T), -1, np.int16); mpt = np.ones((T, T), np.float32); FI = np.zeros((T, T, 3), np.float32); Fi = np.concatenate(Fi)
    for k in range(len(F)):
        t = PX[k]; x0, y0 = np.maximum(np.floor(t.min(0) - .5).astype(int), 0); x1, y1 = np.minimum(np.ceil(t.max(0) + .5).astype(int), T - 1)
        if x1 < x0 or y1 < y0: continue
        a, b, c = t; D = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(D) < 1e-9: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); w1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / D; w2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / D; w0 = 1 - w1 - w2; m = (w0 > -.1) & (w1 > -.1) & (w2 > -.1)
        if not m.any(): continue
        yy, xx = gy[m], gx[m]; W = np.column_stack((w0[m], w1[m], w2[m])); f = F[k]; pos[yy, xx] = W @ V[f]; nor[yy, xx] = W @ N[f]; cu[yy, xx] = W @ cv[f]; FI[yy, xx] = W @ Fi[f]; gi[yy, xx] = GF[k]; mpt[yy, xx] = math.sqrt(np.linalg.norm(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]])) / abs(D))
    COR = np.zeros((T, T, 3), np.float32); ALT = np.zeros((T, T), np.float32); RUG = np.zeros((T, T), np.float32)
    for i, p in enumerate(L):
        m = gi == i
        if not m.any(): continue
        P = pos[m].astype(float); b = p.bd.query(P)[0] if p.bd is not None else None; COR[m], ALT[m], RUG[m] = _pinta(p, P, nz(nor[m].astype(float)), np.clip(AO[m].astype(float), 0, 1), cu[m] * 4, b, FI[m] if p.fio is not None else None)
    ok = gi >= 0; X = [COR, ALT[..., None], RUG[..., None]]; ok2 = ok.copy()
    for _ in range(6):
        ct = np.zeros((T, T), np.float32); ac = [np.zeros_like(I) for I in X]
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            q = np.roll(ok2, (dy, dx), (0, 1)); ct += q
            for a_, I in zip(ac, X): a_ += np.roll(I, (dy, dx), (0, 1)) * q[..., None]
        nv = ~ok2 & (ct > 0)
        for a_, I in zip(ac, X): I[nv] = a_[nv] / ct[nv][:, None]
        ok2 |= nv
    A_ = X[1][..., 0]; gx = (np.roll(A_, -1, 1) - np.roll(A_, 1, 1)) / 2 / mpt; gy = (np.roll(A_, -1, 0) - np.roll(A_, 1, 0)) / 2 / mpt; gx[~ok] = 0; gy[~ok] = 0; REL = nz(np.dstack((-np.clip(gx, -1.2, 1.2), -np.clip(gy, -1.2, 1.2), np.ones((T, T))))) * .5 + .5; av = np.ones(len(V)); ix = np.clip(np.round(PX).astype(int), 0, T - 1); av[F.ravel()] = np.clip(AO[ix[..., 1], ix[..., 0]].ravel(), 0, 1)
    print('pintura', round(time.time() - t0, 1), flush=True); q8 = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8); ORM = np.dstack((AO, X[2][..., 0], 0 * AO)); return dict(nome=nome, V=V, F=F, N=N, W=Ws, uv=uv.reshape(-1, 2), ao=av, GV=GV, cor=q8(COR), rel=q8(REL), orm=q8(ORM))
