"""Escultor: campos de distância -> malha leve + textura de cor, relevo e ORM (sombra, aspereza, metal), em escala real.
Convenção: Blender Z para cima, modelo olha para -Y, metros. Reaproveita Grupo/ossos/animação de ../oficina.py.
O relevo é calculado direto do campo em cada pixel da textura (escultura de milhões de polígonos numa malha de milhares)."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from oficina import *
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates
_TAB = np.random.default_rng(77).uniform(-1, 1, (96, 96, 96)).astype(np.float32)
def ruido(P, sem=0):   # ruído de valor por tabela (20x mais rápido que o da oficina)
    I = np.floor(P); f = P - I; f = f * f * (3 - 2 * f); o = np.array([(sem * 37.) % 96, (sem * 59.) % 96, (sem * 83.) % 96]); return map_coordinates(_TAB, ((I + f + o) % 96).T, order=1, mode='grid-wrap').astype(float)
def fluxo(P, d, fino, longo, sem=0):
    d = np.array(d, float); d /= np.linalg.norm(d); a = np.cross(d, (1, .3, .2)); a /= np.linalg.norm(a); b = np.cross(d, a); return ruido(np.column_stack((P @ a / fino, P @ b / fino, P @ d / longo)), sem)
T2 = math.tau; S, C = math.sin, math.cos
def G(mat, cor, k=.006, res=.007, dec=.25, **a):
    """Grupo com material nomeado. a: orn=(tamanho da espiral, altura em m), gasto=0..1, sujo=0..1, dir=(x,y,z) do fio, brilho."""
    g = Grupo(cor, k=k, res=res, dec=dec, mat=mat, brilho=a.pop('brilho', 0.)); g.orn = None; g.gasto = .5; g.sujo = .5; g.dir = (0, .1, 1); g.esc = 1.
    for x, v in a.items(): setattr(g, x, v)
    return g
def H(c, f): return (hexa(c) if isinstance(c, str) else np.array(c)) * f
# ---------------------------------------------------------------- chapas e panos (o que tira a cara de massinha)
def _uniao(k, *ds):
    D = np.array(ds); m = D.min(0); return m if k <= 0 else m - k * np.log(np.exp(-(D - m) / k).sum(0))
def d_cap(P, a, b, r1, r2=None, am=(1, 1, 1)):
    a, b, am = np.array(a, float), np.array(b, float), np.array(am, float); r2 = r1 if r2 is None else r2; ab = b - a; t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1); q = (P - a - t[:, None] * ab) / am; return (np.sqrt((q * q).sum(1)) - (r1 + (r2 - r1) * t)) * am.min()
def d_elip(P, c, r, R=None):
    q = P - np.array(c, float); q = q if R is None else q @ R; r = np.array(r, float); k0 = np.linalg.norm(q / r, axis=1); return k0 * (k0 - 1) / (np.linalg.norm(q / r ** 2, axis=1) + 1e-9)
def casca(g, f, r, bb, t=.0035, borda=.006, alto=.0035, osso='raiz', cor=None, espelho=False, deco=None, cheia=False):
    """Chapa: tudo que está a menos de t da superfície f(P)=0 e dentro do recorte r(P)<0, com lábio saliente na beirada.
    deco(P) -> altura 0..1 da gravação (só vale em cima desta chapa)."""
    def d(P):
        a = f(P); a = np.where(a < 0, a * .02, a) if cheia else a; lon = np.abs(a) > t + alto + .03   # longe da chapa não precisa medir o recorte (é a conta cara)
        if lon.all(): return np.abs(a) - t - alto
        b = np.full(len(P), .02); pt = ~lon; b[pt] = r(P[pt]); x = np.maximum(np.abs(a) - t, b)
        return np.minimum(x, np.maximum(np.maximum(-a - t, a - t - alto), np.abs(b + borda) - borda)) if borda else x
    def nova(fd, bb, osso, dc):
        g._add(fd, bb, cor, osso, False)
        if dc: g.decos = getattr(g, 'decos', []) + [(fd, dc)]
    M = np.array([-1., 1, 1]); lo, hi = np.array(bb, float); nova(d, (lo, hi), osso, deco)
    if espelho: nova(lambda P: d(P * M), ((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2])), osso.replace('.L', '.R') if isinstance(osso, str) else (lambda P: {k.replace('.L', '.R'): v for k, v in osso(P * M).items()}), (lambda P: deco(P * M)) if deco else None)
    return g
def base(n, cima=(0, 0, 1)):   # eixos: lado, cima, para fora
    n = np.array(n, float); n /= np.linalg.norm(n); u = np.cross(np.array(cima, float), n); u /= np.linalg.norm(u); return np.column_stack((u, np.cross(n, u), n))
def forma(tipo, U, V, a, b):
    """Recorte plano (a = meia largura, b = meia altura). V para cima."""
    if tipo == 'gota': w = np.where(V < 0, np.clip(1 + V / b, 0, 1) ** .62, 1.); return np.maximum(np.abs(U) / a - np.maximum(w, .02), np.abs(V) / b - 1) * min(a, b) * .7
    if tipo == 'leque': return np.maximum(np.maximum(np.abs(U) - a * (1 - .22 * V / b), np.abs(V + .16 * a * (np.abs(U) / a) ** 2) - b), 0 * U - 9)
    if tipo == 'ponta': return np.maximum(np.abs(U) - a * (1 - .10 * V / b), np.maximum(V - b, -V - b + .55 * np.abs(U)))
    if tipo == 'asa': return np.maximum(np.maximum(np.abs(U) - a, V - b + .3 * np.abs(U)), -V - b * (.55 + .45 * np.cos(np.clip(U / a, -1, 1) * math.pi * 3)))
    if tipo == 'oval': k = np.hypot(U / a, V / b); return (k - 1) * min(a, b)
    d = np.stack((np.abs(U) - a, np.abs(V) - b), 1) + .010; return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - .010
def placa(g, c, n, a, b, curva=(.2, .5), quina=0., tipo='ret', cima=(0, 0, 1), deco=None, t=.0035, **k):
    """Escama/lâmina curva solta: centro c, normal n, raios de curvatura (lado, altura), quina = dobra no meio."""
    c = np.array(c, float); R = base(n, cima); ru, rv = curva
    def loc(P): q = (P - c) @ R; return q[:, 0], q[:, 1], q[:, 2]
    def f(P): U, V, W = loc(P); w = -(ru - np.sqrt(np.maximum(ru * ru - np.minimum(U * U, ru * ru * .92), 0))) - V * V / (2 * rv) - quina * np.abs(U); return (W - w) * .8
    def r(P): U, V, W = loc(P); return forma(tipo, U, V, a, b)
    dc = (lambda P: deco(loc(P)[0] / a, loc(P)[1] / b, a, b)) if deco else None; m = math.hypot(a, b) * 1.25 + .02; return casca(g, f, r, (c - m, c + m), t=t, deco=dc, **k)
def membro(g, a, b, r1, r2, frente, ang=75, t0=0., t1=1., ponta=.0, deco=None, am=(1, 1, 1), t=.0035, quina=0., **k):
    """Chapa que abraça um membro: cápsula a->b, aberta atrás; ang = meio ângulo coberto; ponta = bico no centro das pontas."""
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; fr = np.array(frente, float); fr -= d * (fr @ d); fr /= np.linalg.norm(fr); s = np.cross(d, fr); rm = max(r1, r2)
    def loc(P): q = P - a; return np.arctan2(q @ s, q @ fr), (q @ d) / L
    def f(P): th, T = loc(P); return d_cap(P, a, b, r1, r2, am) - quina * np.exp(-(th / .30) ** 2)
    def r(P): th, T = loc(P); w = ponta * np.cos(np.clip(th, -1.6, 1.6)) ** 6; return np.maximum((np.abs(th) - math.radians(ang)) * rm if ang < 179 else -9. + 0 * T, np.maximum(t0 - w - T, T - t1 - w) * L)
    dc = (lambda P: (lambda q: deco(q[0] / math.radians(min(ang, 170)), (q[1] - (t0 + t1) / 2) / (t1 - t0) * 2, rm * math.radians(min(ang, 170)), L * (t1 - t0) / 2))(loc(P))) if deco else None
    A = a + d * L * (t0 - ponta); B_ = a + d * L * (t1 + ponta); m = rm * max(am) + .02 + quina; return casca(g, f, r, (np.minimum(A, B_) - m, np.maximum(A, B_) + m), t=t, deco=dc, **k)
def pano(g, c, n, larg, comp, dobras=.02, nd=5, abre=1.25, raio=.4, osso='raiz', t=.0052, rasgo=.12, sem=1, cor=None, espelho=False, cai=0., furos=0., solto=.25):
    """Pano pendurado: c = centro da borda de cima, n = para fora. Dobras que crescem para baixo, barra rasgada, furos."""
    c = np.array(c, float); R = base(n); lo = min(-comp - .1, -.05)
    if limpo(): rasgo *= .12; furos = 0.; dobras *= .85
    def loc(P): q = (P - c) @ R; return q[:, 0], q[:, 1], q[:, 2]
    def onda(U, h):
        u = U / (larg * (1 + (abre - 1) * h)); am = dobras * (solto + (1 - solto) * h ** .7)
        return am * (np.sin(u * math.pi * nd + 1.1 * sem + 1.3 * np.sin(h * 2.2 + sem)) + .45 * np.sin(u * math.pi * nd * 1.9 + 2.3 * sem - h * 2.5)) - (raio - np.sqrt(np.maximum(raio ** 2 - np.minimum(U * U, raio ** 2 * .92), 0))) + cai * h ** 1.4
    def f(P): U, V, W = loc(P); h = np.clip(-V / comp, 0, 1); w = onda(U, h); dw = (onda(U + .001, h) - w) / .001; return (W - w) / np.sqrt(1 + dw * dw)
    def r(P):
        U, V, W = loc(P); h = np.clip(-V / comp, 0, 1.3); a = larg * (1 + (abre - 1) * h); Q = np.column_stack((U * 9 / max(larg, .05) * .3, 0 * U + sem, V * 1.3)); br = comp * (1 - rasgo * (.5 + .5 * ruido(Q, sem)) - rasgo * .8 * np.abs(ruido(np.column_stack((U * 15, 0 * U + sem * 3, V * 3)), sem + 3)) ** .8)
        lat = np.abs(U) - a + (0. if limpo() else .012) * np.abs(ruido(np.column_stack((V * 28, 0 * U, U * 0 + sem)), 7)); d = np.maximum(np.maximum(V, -V - br), lat)
        if furos: d = np.maximum(d, (ruido(np.column_stack((U * 22, V * 10, 0 * U + sem)), sem + 9) - (1 - furos)) * .03 * (h > .25))
        return d
    x, z = larg * max(abre, 1) + .03, comp + .03; e = [c + R @ np.array(q) for q in ((-x, .02, -.0), (x, .02, 0), (-x, -z, cai), (x, -z, cai), (0, 0, dobras * 2), (0, -z, cai + dobras * 2), (-x, -z, cai - raio * .3 - dobras * 2), (x, 0, -min(raio, x * x / (2 * raio) * 1.6) - dobras * 2), (-x, 0, -min(raio, x * x / (2 * raio) * 1.6) - dobras * 2))]; m = .02
    return casca(g, f, r, (np.min(e, 0) - m, np.max(e, 0) + m), t=t, borda=0, osso=osso, cor=cor, espelho=espelho)
# gravações: volutas e folhas em coordenadas da chapa (-1..1), espessura em metros
_VOL = {}
def _voluta(cx, cy, r0, giro, voltas, sent):   # caracol que abre em cauda
    t = np.linspace(0, 1, 260); r = r0 * (.10 + .90 * t ** .85); a = giro + sent * voltas * T2 * (1 - t); return np.column_stack((cx + r * np.cos(a), cy + r * np.sin(a))), .45 + .75 * t * (1 - .5 * t)
def filigrana(tipo='centro', gr=.0022, contorno=True):
    """tipo: centro (folha + pares de volutas), faixa (onda corrida ao longo do lado maior), so_borda."""
    def d(u, v, a, b):
        ch = (tipo, round(a, 3), round(b, 3))
        if ch not in _VOL:
            L, m = [], min(a, b)
            if tipo == 'centro':
                n = max(1, int(round(b / m)))
                for i in range(n):
                    y = (-1 + (2 * i + 1) / n) * b * .86; e = m * .98
                    for sx in (1, -1): L += [_voluta(sx * .44 * e, y + .22 * e, .30 * e, math.pi / 2 - sx * 1.9, 1.5, sx), _voluta(sx * .36 * e, y - .42 * e, .22 * e, math.pi / 2 - sx * 1.2, 1.3, -sx), (np.column_stack((sx * np.linspace(.02, .75, 90) ** 1.0 * e, y + e * (.72 - .5 * np.linspace(0, 1, 90) ** 2 * .6))), .9 - .7 * np.linspace(0, 1, 90))]
                    L.append((np.column_stack((np.zeros(120), y + np.linspace(-.8, .8, 120) * e)), .3 + 1.2 * np.sin(np.linspace(0, math.pi, 120)) ** 2))
            elif tipo == 'trama':   # rinceau: caracóis ligados, espelhados no meio, enchendo a chapa
                p = max(.026, min(.036, m * .9)); nx = max(1, int(round(a / p))); ny = max(1, int(round(2 * b / p))); px, py = a / nx, 2 * b / ny
                for i in range(nx):
                    for j in range(ny):
                        x, y = (i + .5) * px, -b + (j + .5) * py; st = 1 if (i + j) % 2 else -1; e = min(px, py)
                        for sx in (1, -1):
                            L += [_voluta(sx * x, y, .47 * e, (0 if sx > 0 else math.pi) + sx * st * 1.2, 1.45, sx * st), _voluta(sx * (x + .36 * px * st), y + .42 * py, .20 * e, 2., .9, -sx * st)]
                            tt = np.linspace(0, 1, 60); L.append((np.column_stack((sx * (x + .47 * e * st * (1 - tt) * .9 + .16 * px * np.sin(tt * math.pi)), y + tt * py * .85)), .95 - .45 * tt))
            elif tipo == 'faixa':
                lado = a > b; W, c_ = (a, b) if lado else (b, a); n = max(2, int(round(W / c_ * .8))); p = 2 * W / n
                for i in range(n):
                    x = -W + p * (i + .5); s_ = 1 if i % 2 else -1; q, w = _voluta(x, 0, min(p * .5, c_ * .78), math.pi * (i % 2), 1.55, s_); q2, w2 = _voluta(x + p * .5, s_ * c_ * .35, c_ * .26, 0, 1.1, -s_); L += [(q if lado else q[:, ::-1], w), (q2 if lado else q2[:, ::-1], w2)]
            X = np.concatenate([q for q, _ in L]) if L else np.array([[9., 9.]]); E = np.concatenate([w for _, w in L]) if L else np.ones(1); _VOL[ch] = (cKDTree(X), E)
        tr, E = _VOL[ch]; D, i = tr.query(np.column_stack((u * a, v * b)), k=min(6, len(E))); D, i = D.reshape(len(u), -1), i.reshape(len(u), -1); x = (D / (E[i] * gr)).min(1); h = sst(1.25, .55, x)
        if contorno: bd = np.minimum((1 - np.abs(u)) * a, (1 - np.abs(v)) * b); h = np.maximum(h * sst(.010, .014, bd), sst(1., .5, np.abs(bd - .0095) / (gr * .6)))
        return h
    return d
def deco_de(g, q):
    """0..1 gravação + máscara de onde existe gravação."""
    h = np.zeros(len(q)); m = np.zeros(len(q)); 
    for fd, dc in getattr(g, 'decos', []):
        k = fd(q) < .0022
        if k.any(): h[k] = np.maximum(h[k], dc(q[k])); m[k] = 1
    return h, m
# ---------------------------------------------------------------- campo com corte por vizinhança
def _perto(g, lo, hi, folga):
    a = [i for i, p in enumerate(g.p) if (p[1][0] - folga < hi).all() and (p[1][1] + folga > lo).all()]
    b = [i for i, p in enumerate(g.menos) if (p[1][0] - folga < hi).all() and (p[1][1] + folga > lo).all()]
    return a, b
def aval(g, P, a, b):
    if not a: return np.full(len(P), .5), None
    D = np.array([g.p[i][0](P) for i in a]); m = D.min(0)
    k_ = g.kf(P) if getattr(g, 'kf', None) else g.k   # kf: emenda larga no tronco, justa no rosto
    d = m - k_ * np.log(np.exp(-(D - m) / k_).sum(0)) if g.k > 0 and len(a) > 1 else m
    for i in b: d = np.maximum(d, -g.menos[i][0](P))
    if getattr(g, 'tufo', 0): q, f = g.tufo; d = d - q * (f(P) if f else 1.) * (.55 * fluxo(P, g.dir, .030, .13, 4) + .30 * fluxo(P, g.dir, .016, .08, 5) + .25 * ruido(P * 9, 6))   # pelo em mechas
    if getattr(g, 'desloca', None): d = d - g.desloca(P)
    return d, D
def malha_de(g):
    if getattr(g, 'malha', None): return g.malha[0], g.malha[1]   # superfície pronta (rosto anatômico)
    h = g.res; lo = np.min([p[1][0] for p in g.p], 0) - 3 * h - g.k; hi = np.max([p[1][1] for p in g.p], 0) + 3 * h + g.k; n = np.ceil((hi - lo) / h).astype(int) + 1; B = 20
    d = np.full(n, .5, np.float32); ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    for i in range(0, n[0], B):
        for j in range(0, n[1], B):
            for k in range(0, n[2], B):
                X, Y, Z = ax[0][i:i + B], ax[1][j:j + B], ax[2][k:k + B]; a, b = _perto(g, np.array([X[0], Y[0], Z[0]]), np.array([X[-1], Y[-1], Z[-1]]), h * 3 + g.k * 3)
                if not a: continue
                P = np.stack(np.meshgrid(X, Y, Z, indexing='ij'), -1).reshape(-1, 3); d[i:i + B, j:j + B, k:k + B] = aval(g, P, a, b)[0].reshape(len(X), len(Y), len(Z))
    if d.min() > 0: return None
    v, f, _, _ = marching_cubes(d, 0, spacing=(h, h, h))
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc   # farelo solto no ar sai
    _, c = cc(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (len(v), len(v))), directed=False); t = np.bincount(c[f[:, 0]], minlength=c.max() + 1); f = f[t[c[f[:, 0]]] >= min(90, t.max())]; u, i = np.unique(f, return_inverse=True); return v[u] + lo, i.reshape(-1, 3)[:, ::-1]
def lotes(g, P, cel=.10):
    """Texels vizinhos juntos, para só avaliar as peças de perto."""
    I = np.floor((P - P.min(0)) / cel).astype(np.int64); ch = I[:, 0] * 4000000 + I[:, 1] * 2000 + I[:, 2]; o = np.argsort(ch, kind='stable'); c = ch[o]; q = np.nonzero(np.diff(c))[0] + 1
    for s in np.split(o, q):
        for t in range(0, len(s), 40000): x = s[t:t + 40000]; a, b = _perto(g, P[x].min(0), P[x].max(0), .035 + g.k * 3); yield x, a or list(range(len(g.p))), b
E3 = np.eye(3)
def grad(f, P, e):
    return np.stack([f(P + e * E3[i]) - f(P - e * E3[i]) for i in range(3)], 1) / (2 * e)
_T4 = np.array([[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1.]])
def grad4(f, P, e): return sum(f(P + e * k)[:, None] * k for k in _T4) / (4 * e)   # tetraedro: 4 contas em vez de 6
def uni(v): return v / (np.linalg.norm(v, axis=1)[:, None] + 1e-9)
# ---------------------------------------------------------------- relevo de cada material (metros)
def eixos(N):
    ax = np.abs(N).argmax(1); return ax
def uv_de(q, ax): return np.where(ax == 0, q[:, 1], q[:, 0]), np.where(ax == 2, q[:, 1], q[:, 2])
def celulas(q, t, sem=5):
    """Voronoi: distância à divisa entre pedras e número da célula."""
    x = q / t; I = np.floor(x); U = I[np.unique(I @ np.array([1e8, 1e4, 1.]), return_index=True)[1]]; viz = np.array([(a, b, c) for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1)], float)
    K = np.unique((U[:, None] + viz[None]).reshape(-1, 3), axis=0); h = np.sin(K @ np.array([[12.9, 39.3, 73.1], [78.2, 11.1, 52.2], [37.7, 83.1, 9.4]]).T + sem) * 43758.5; h = h - np.floor(h); d, i = cKDTree(K + .15 + .7 * h).query(x, k=2); return d[:, 1] - d[:, 0], h[i[:, 0], 0], d[:, 0]
def espiral(u, v, t):
    """Marca do Ferrovento: rolos de vento encadeados, alternando o lado. 0..1 (1 = linha saltada)."""
    I = np.floor(u / t); J = np.floor(v / t); x = u / t - I - .5; y = v / t - J - .5; m = np.where((I + J) % 2 > .5, 1., -1.); x = x * m; r = np.hypot(x, y); th = np.arctan2(y, x) / T2
    s = (th + r * 4.6) % 1; l = sst(.30, .16, np.abs(s - .5)) * sst(.47, .42, r) * sst(.03, .06, r); no = sst(.085, .06, r)
    onda = sst(.075, .04, np.abs(np.abs(y) - .44 - .05 * np.sin(x * T2))) * sst(.36, .44, r); return np.clip(np.maximum(np.maximum(l, no), onda), 0, 1)
def relevo(g, q, ax):
    mt = g.mat; h = np.zeros(len(q))
    if limpo() and mt in ('aco', 'ouro', 'ferro', 'couro', 'pano', 'pele', 'carne', 'osso', 'cabelo'):
        if mt in ('aco', 'ouro', 'ferro'):
            if getattr(g, 'decos', 0): e, mk = deco_de(g, q * g.esc); h += .0016 * e
        elif mt == 'couro': h += .0006 * fluxo(q, g.dir, .03, .16, 5)
        elif mt == 'pano': h += .0024 * fluxo(q, g.dir, .030, .40, 5) + .00010 * ruido(q * (420, 420, 420), 7)
        elif mt == 'osso': h += .0006 * fluxo(q, g.dir, .008, .11, 3)
        elif mt == 'cabelo': h += .0016 * fluxo(q, g.dir, .0042, .16, 2)
        return h * getattr(g, 'relevo', 1.)
    if mt in ('aco', 'ouro', 'ferro'):
        am = 1. if mt != 'ferro' else 2.4
        h += am * (.00055 * ruido(q * 26, 3) + .00022 * ruido(q * 75, 4)) - .00030 * am * sst(.68, .88, ruido(q * 60, 8)) - .00022 * sst(.72, .86, fluxo(q, (1, .3, .6), .0035, .06, 9)) - .00018 * sst(.75, .88, fluxo(q, (.2, 1, -.7), .003, .05, 10))
        if mt == 'ferro': h += .0011 * ruido(q * 160, 6) - .0012 * sst(.3, .7, ruido(q * 95, 12))
        if getattr(g, 'decos', 0): e, mk = deco_de(g, q * g.esc); h += .0014 * e - mk * (1 - e) * .0004 * sst(.0, .5, ruido(q * 420, 5))
        if g.orn: u, v = uv_de(q, ax); e = espiral(u, v, g.orn[0]); h += g.orn[1] * e - .00035 * (1 - e) * sst(.0, .5, ruido(q * 420, 5))
    elif mt == 'malha':
        u, v = uv_de(q, ax); t = .0115
        for of in (0, 1): r_ = np.floor(v / t + .5 * of); x = (u / t + .5 * of + .25 * (r_ % 2)) % 1 - .5; y = (v / t + .5 * of) % 1 - .5; r = np.hypot(x, y * 1.05); h = np.maximum(h, .0021 * np.sqrt(np.clip(1 - ((r - .36) / .13) ** 2, 0, 1)) * (1 + .45 * np.sin(np.arctan2(y, x) + of * 3)))
    elif mt == 'couro':
        c, _, a = celulas(q, .0062, 3); h += .00035 * sst(.0, .35, c) + .0009 * ruido(q * 30, 5) - .0010 * sst(.02, .0, np.abs(fluxo(q, (1, .4, .2), .02, .07, 7))) * sst(-.1, .4, ruido(q * 9, 8)) + .00025 * ruido(q * 260, 9)
        if g.orn: u, v = uv_de(q, ax); h += g.orn[1] * espiral(u, v, g.orn[0])
    elif mt == 'pano':
        d = np.array(g.dir, float); h += .0026 * fluxo(q, d, .022, .32, 5) + .0011 * fluxo(q, d, .010, .16, 6) + .0007 * ruido(q * (150, 150, 420), 7) + .0006 * ruido(q * (420, 420, 150), 17) + .0011 * ruido(q * 24, 27)
    elif mt in ('pele', 'carne'):
        c, _, _ = celulas(q, .0045, 6); h += .00016 * sst(.0, .3, c) + .0004 * ruido(q * 45, 6) + .00012 * ruido(q * 420, 9)
        if mt == 'carne': h += .0062 * fluxo(q, g.dir, .016, .16, 3) + .0018 * fluxo(q, g.dir, .006, .07, 4) + .0030 * sst(.09, .0, np.abs(ruido(q * 11 + .4 * ruido(q * 25, 2)[:, None], 13))) + .002 * ruido(q * 32, 5)
    elif mt == 'osso': h += .0009 * fluxo(q, g.dir, .008, .11, 3) - .0026 * sst(.60, .75, fluxo(q, g.dir, .006, .09, 9)) + .0008 * ruido(q * 60, 6) - .0012 * sst(.5, .8, ruido(q * 120, 8))
    elif mt == 'cabelo': h += .0024 * fluxo(q, g.dir, .0026, .13, 2) + .0022 * fluxo(q, g.dir, .011, .16, 4)
    elif mt == 'casca':
        w = .5 + .5 * ruido(q * 2.1, 21); h += .016 * fluxo(q + .02 * ruido(q * 9, 4)[:, None], g.dir, .034, .30, 2) - .018 * sst(.12, .0, np.abs(fluxo(q + .03 * ruido(q * 5, 14)[:, None], g.dir, .055, .42, 9))) + .005 * ruido(q * 38, 5) + .0016 * ruido(q * 150, 6)
    elif mt == 'madeira': h += .0030 * fluxo(q, g.dir, .011, .5, 2) + .0011 * fluxo(q, g.dir, .004, .25, 3) - .006 * sst(.05, .0, np.abs(fluxo(q, g.dir, .05, 1.1, 9))) * sst(.0, .4, ruido(q * 3, 8)) + .0008 * ruido(q * 90, 5)
    elif mt == 'pedra':
        t = q + .05 * np.stack([ruido(q * 5, 36 + k) for k in range(3)], 1); e, _, _ = celulas(t, .30, 5); pl, idc, _ = celulas(t * (1, 1, 1.8), .11, 8)
        h += .012 * ruido(q * 7, 31) + .006 * ruido(q * 19, 32) + .0026 * ruido(q * 55, 33) + .0011 * ruido(q * 170, 34) - .016 * sst(.05, .0, e) * sst(-.2, .3, ruido(q * 2.4, 41)) + .007 * (idc - .5) * sst(.0, .12, pl) - .0035 * sst(.45, .7, ruido(q * 70, 35))
    elif mt == 'reboco': b_ = sst(.30, .55, ruido(q * 1.9, 61) + .35 * ruido(q * 6, 62)); h += .0040 * ruido(q * 6, 31) + .0018 * ruido(q * 24, 32) + .0010 * ruido(q * 110, 33) - .012 * b_ + b_ * .006 * ruido(q * 30, 35) - .004 * sst(.05, .0, np.abs(ruido(q * 3.2 + .3 * ruido(q * 11, 2)[:, None], 13)))
    elif mt == 'telha': h += .0026 * ruido(q * 34, 31) + .0012 * ruido(q * 120, 33) + .0022 * fluxo(q, g.dir, .012, .22, 3) - .004 * sst(.55, .8, ruido(q * 48, 35))
    elif mt == 'palha': h += .0060 * fluxo(q, g.dir, .010, .30, 2) + .0030 * fluxo(q, g.dir, .004, .16, 3) + .006 * ruido(q * 9, 5)
    elif mt == 'cristal': h += .0016 * ruido(q * 14, 3) + .0030 * fluxo(q, g.dir, .05, .9, 4)
    elif mt == 'neve': h += .008 * ruido(q * 7, 3) + .0014 * ruido(q * 90, 4)
    elif mt == 'planta': h += .0014 * fluxo(q, g.dir, .010, .12, 3) + .0006 * ruido(q * 120, 5)
    elif mt == 'terra': h += .010 * ruido(q * 9, 3) + .006 * ruido(q * 26, 4) + .003 * ruido(q * 80, 5)
    return h * getattr(g, 'relevo', 1.)
def limpo(): return os.environ.get('LIMPO') == '1'
def pigmento_limpo(g, q, N, h, cav, quina, A, cor, ax):
    """Pintura de herói: cor cheia, sombra quente nos vãos, luz clara nas quinas, degradê de cima para baixo. Sem mancha nem sujeira."""
    mt = g.mat; n = len(q); Q = q * g.esc; r = np.full(n, .8); m = np.zeros(n); c = cor.copy(); gr = ruido(Q * 5, 5); mult = lambda k: c * np.asarray(k)[:, None]
    pinc = fluxo(Q, g.dir, .020, .22, 5)   # pincelada larga
    if mt in ('aco', 'ouro', 'ferro', 'malha'):
        m[:] = 1.; r = .36 + .05 * gr; c = mult(1 + .07 * gr + .16 * np.clip(N[:, 2], -1, 1))
        if mt == 'malha': tt = np.clip(h / .0024, 0, 1); c = mult(.42 + .75 * tt); r = .55 - .12 * tt
        if getattr(g, 'decos', 0): e, mk = deco_de(g, q * g.esc); lat = np.array(getattr(g, 'folheado', cor * 1.25)); c = mult(1 - mk * (1 - e) * .30); k = mk * e; c = c + k[:, None] * (np.minimum(lat * 1.12, 1) - c); r = r - .06 * k
        w = np.clip(quina * 1.0, 0, 1) * .75; c = c + w[:, None] * (np.minimum(cor * 1.45 + .12, .97) - c); r = r - .08 * w
    elif mt == 'luz': return np.clip(c * (.55 + .75 * sst(-.35, .45, ruido(Q * 14, 3)))[:, None] ** np.array([.6, 1., 1.3]), .004, 1), np.full(n, .9), m
    elif mt in ('pele', 'carne'): c = mult(1 + .035 * gr); r[:] = .52
    elif mt == 'cabelo': f = fluxo(Q, g.dir, .0052, .16, 2); c = mult(1 + .26 * f + .10 * pinc); c = c + np.clip(quina * .8, 0, 1)[:, None] * (np.minimum(cor * 1.35 + .05, 1) - c); r[:] = .50
    else:
        am = dict(pano=(.05, .92), couro=(.07, .58), osso=(.05, .6), casca=(.10, .85), madeira=(.10, .8)).get(mt, (.06, .8)); c = mult(1 + am[0] * pinc + .04 * gr); r = am[1] + .04 * gr
        w = np.clip(quina, 0, 1) * (.75 if mt != 'pano' else .55); c = c + w[:, None] * (np.minimum(cor * (1.55 if mt == 'couro' else 1.35) + .05, 1) - c)
    if mt not in ('pele', 'carne'): c = mult(np.interp(Q[:, 2], (0, .5, 1.5, 1.9), (.80, .92, 1.06, 1.08)))
    s = np.clip(.80 * (1 - A) + (.75 if mt not in ('pele', 'carne') else .25) * np.clip(cav, 0, 1), 0, .85)   # vão: escurece e satura, não suja de cinza
    lum = c @ np.array([.3, .6, .1]); som = np.clip(lum[:, None] + (c - lum[:, None]) * 1.35, 0, 1) * np.array([.50, .42, .44]); c = c + s[:, None] * (som - c)
    return np.clip(c, .004, 1), np.clip(r, .18, 1), np.clip(m, 0, 1)
def pigmento(g, q, N, h, cav, quina, A, cor, ax):
    if limpo(): return pigmento_limpo(g, q, N, h, cav, quina, A, cor, ax)
    """Cor (sRGB), aspereza, metal. Nada de luz pintada: só o que a matéria é, mais sujeira e desgaste."""
    mt = g.mat; n = len(q); gr = ruido(q * 9, 5); mn = ruido(q * 33, 6); fn = ruido(q * 140, 7); suj = np.clip(g.sujo * ((.5 if mt == 'pano' else 1.5) * cav + (.5 if mt == 'pano' else .9) * (1 - A) + .35 * sst(.0, .7, gr)), 0, 1); r = np.full(n, .8); m = np.zeros(n); c = cor.copy()
    if mt in ('aco', 'ouro', 'ferro'):
        m[:] = 1.; r = .40 + .13 * gr + .10 * mn + .05 * fn; c = c * (1 + .13 * mn + .07 * gr)[:, None]
        if g.orn: u, v = uv_de(q, ax); e = espiral(u, v, g.orn[0]); c = c * (.42 + .75 * e)[:, None]; r = r + .24 * (1 - e) - .07 * e
        if getattr(g, 'decos', 0): e, mk = deco_de(g, q * g.esc); lat = np.array(getattr(g, 'folheado', cor * 1.25)); c = c * (1 - mk * (1 - e) * .45)[:, None]; k = mk * e; c = c + k[:, None] * (lat * (1 + .12 * mn)[:, None] - c); r = r + mk * (.14 * (1 - e) - .08 * e)
        fer = np.clip(suj * (.9 if mt != 'ouro' else .7) + (.55 * sst(.05, .5, ruido(q * 15, 17) + .3 * fn) if mt == 'ferro' else .22 * sst(.45, .8, ruido(q * 11, 17) + .25 * mn)), 0, 1); tf = np.array([.23, .13, .075] if mt != 'ouro' else [.10, .085, .055]); c = c * (1 - fer)[:, None] * 1. + fer[:, None] * tf * (1 + .5 * mn)[:, None]; m = m * (1 - .8 * fer); r = r + .42 * fer
        w = np.clip(quina * g.gasto * (1.1 + .8 * mn), 0, 1); c = c + w[:, None] * (np.minimum(cor * 1.75 + .10, .95) - c); r = r - .16 * w; m = np.maximum(m, w)
    elif mt == 'malha': m[:] = .9; t = np.clip(h / .0024, 0, 1); c = c * (.25 + .95 * t)[:, None] * (1 + .15 * gr)[:, None]; r = .62 - .22 * t; m = m * t
    elif mt == 'couro': c = c * (1 + .20 * gr + .14 * mn + .08 * fn)[:, None]; r = .62 + .10 * gr + .10 * mn; w = np.clip(quina * g.gasto * 1.1, 0, 1); c = c + w[:, None] * (cor * 1.7 + np.array([.05, .035, .02]) - c); r = r - .08 * w
    elif mt == 'pano': c = c * (1 + .17 * gr + .12 * fluxo(q, g.dir, .02, .3, 5) + .07 * fn)[:, None]; r[:] = .93; c = c + (np.clip(quina * .35 * g.gasto, 0, 1))[:, None] * (cor * 1.5 + .04 - c)
    elif mt in ('pele', 'carne'):
        v = sst(.25, .7, ruido(q * 6, 12)) * (mt == 'pele'); c = c * (1 + .10 * gr + .08 * mn)[:, None] * (1 + np.outer(v, (.12, -.10, -.08))); r = .55 + .08 * mn
        if mt == 'carne':   # músculo seco: fibra escura e avermelhada no fundo, pele morta cinza no alto
            f = fluxo(q, g.dir, .016, .16, 3); pal = sst(-.15, .45, ruido(q * 3.4, 19) + .35 * gr); c = c * (1 + .28 * f)[:, None]; c = c + pal[:, None] * (np.array([.36, .325, .285]) * (1 + .22 * f + .12 * mn)[:, None] - c) * .72
            fu = sst(-.1, -.7, f) * (1 - .5 * pal); c = c + fu[:, None] * (np.array([.20, .055, .04]) - c) * .7; vs = sst(.045, .0, np.abs(ruido(q * 8 + .4 * ruido(q * 25, 2)[:, None], 13))) * sst(.0, .4, pal); c = c + vs[:, None] * (np.array([.21, .17, .19]) - c) * .5; r = .56 + .16 * pal - .14 * fu
    elif mt == 'osso': c = c * (1 + .16 * gr + .10 * mn)[:, None] * (1 - .5 * sst(.6, .75, fluxo(q, g.dir, .006, .09, 9)))[:, None]; r = .60 + .12 * mn
    elif mt == 'cabelo': c = c * (1 + .50 * fluxo(q, g.dir, .0026, .13, 2))[:, None]; r[:] = .58
    elif mt in ('casca', 'madeira'):
        f = fluxo(q, g.dir, .034 if mt == 'casca' else .011, .30 if mt == 'casca' else .5, 2); c = c * (1 + .26 * f + .15 * gr + .08 * fn)[:, None]; r = .86 + .06 * mn
        if getattr(g, 'musgo', 0): k = sst(.15, .6, N[:, 2] * .7 + .5 * gr + .3 * mn + g.musgo - .5); c = c + k[:, None] * (np.array([.17, .21, .07]) * (1 + .4 * fn)[:, None] - c) * .85
        c = c + np.clip(quina * .5 * g.gasto, 0, 1)[:, None] * (cor * 1.45 + .03 - c)
    elif mt == 'pedra':
        _, idc, _ = celulas(q * (1, 1, 1.8), .11, 8); c = c * (1 + .20 * gr + .16 * mn + .10 * fn + .14 * (idc - .5))[:, None] * (1 + np.outer(sst(.1, .6, ruido(q * 3.1, 51)), (.10, .02, -.09))); r = .84 + .08 * mn; c = c + np.clip(quina * .8 * g.gasto, 0, 1)[:, None] * (cor * 1.4 + .05 - c)
        if getattr(g, 'musgo', 0): k = sst(.2, .65, N[:, 2] * .7 + .5 * gr + .35 * mn + g.musgo - .5); c = c + k[:, None] * (np.array([.16, .19, .075]) * (1 + .4 * fn)[:, None] - c) * .8; r = r + .06 * k
    elif mt == 'reboco':
        b_ = sst(.30, .55, ruido(q * 1.9, 61) + .35 * ruido(q * 6, 62)); es = sst(.1, .8, fluxo(q, (0, 0, 1), .10, 1.4, 9)); c = c * (1 + .14 * gr + .10 * mn + .06 * fn - .30 * es)[:, None]; c = c + (b_ * .75)[:, None] * (np.array([.27, .20, .145]) * (1 + .3 * mn)[:, None] - c); r = .90 + .05 * mn
    elif mt == 'telha': c = c * (1 + .16 * gr + .14 * mn + .10 * fn)[:, None]; r = .74 + .10 * mn; c = c + np.clip(quina * .55 * g.gasto, 0, 1)[:, None] * (cor * 1.5 + .04 - c)
    elif mt == 'palha': c = c * (1 + .40 * fluxo(q, g.dir, .010, .30, 2) + .15 * gr)[:, None]; r[:] = .95
    elif mt == 'cristal': c = c * (.75 + .35 * gr + .30 * sst(.2, .8, N[:, 2]))[:, None]; c = c + np.clip(quina * .9, 0, 1)[:, None] * (np.minimum(cor * 1.5 + .22, 1) - c); r = .24 + .10 * mn
    elif mt == 'neve': c = c * (1 + .05 * gr + .04 * fn)[:, None]; r[:] = .75
    elif mt == 'planta': c = c * (1 + .22 * fluxo(q, g.dir, .010, .12, 3) + .16 * gr)[:, None]; c = c + np.clip(quina * .5, 0, 1)[:, None] * (cor * 1.5 + .03 - c); r = .66 + .1 * mn
    elif mt == 'terra': c = c * (1 + .24 * gr + .20 * mn + .16 * fn)[:, None]; r[:] = .95
    elif mt == 'luz': r[:] = .9; c = np.clip(c * (.30 + 1.1 * sst(-.35, .45, ruido(q * 14, 3) + .5 * ruido(q * 40, 4)))[:, None] ** np.array([.6, 1., 1.3]), 0, 1)
    if mt not in ('luz', 'aco', 'ouro', 'ferro', 'malha'):
        c = c * (1 - .62 * suj)[:, None] + (.62 * suj)[:, None] * np.array([.075, .058, .043]); r = np.clip(r + .15 * suj, 0, 1)
    if getattr(g, 'topo', None): ct, ft = g.topo; k = sst(.30, .62, N[:, 2] + .30 * gr + .22 * mn + ft - .5); c = c + k[:, None] * (np.array(hexa(ct)) * (1 + .12 * fn + .08 * mn)[:, None] - c); r = r + (.80 - r) * k; m = m * (1 - k)   # neve, areia ou musgo que assentou por cima
    pe = sst(getattr(g, 'lama', .0), 0, q[:, 2]) if getattr(g, 'lama', 0) else 0
    if getattr(g, 'lama', 0): pe = np.clip(pe * (.75 + .6 * mn), 0, 1) * .8; c = c * (1 - pe)[:, None] + pe[:, None] * np.array([.17, .125, .085]); m = m * (1 - pe); r = r + (.92 - r) * pe
    if getattr(g, 'sangue', 0): k = sst(1 - g.sangue, 1.12 - g.sangue, .5 + .5 * ruido(q * 7, 61) + .25 * mn); c = c * (1 - k)[:, None] + k[:, None] * np.array([.13, .012, .010]); r = r - .30 * k; m = m * (1 - k)
    return np.clip(c, .004, 1), np.clip(r, .18, 1), np.clip(m, 0, 1)
# ---------------------------------------------------------------- monta e grava
def recorta(V, F, GF, foco=None, tam=2048):
    """Recorte da textura em poucas ilhas grandes: normal alisada -> direção mais próxima -> limpa ilhas miúdas -> projeta."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc
    n = len(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); ar = np.linalg.norm(fn, axis=1) + 1e-12; fu = fn / ar[:, None]
    e = np.sort(np.concatenate((F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]])), 1); fi = np.tile(np.arange(n), 3); o = np.lexsort((e[:, 1], e[:, 0])); e, fi = e[o], fi[o]; k = np.nonzero((e[1:] == e[:-1]).all(1))[0]; a, b = fi[k], fi[k + 1]; k = GF[a] == GF[b]; a, b = a[k], b[k]
    I, J = np.r_[a, b], np.r_[b, a]; A = coo_matrix((np.ones(len(I)), (I, J)), (n, n)).tocsr(); s = fn.copy()
    for _ in range(10): s = .4 * s + .6 * (A @ s) / 3
    D = np.array([(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if abs(x) + abs(y) + abs(z) in (1, 3)], float); D /= np.linalg.norm(D, axis=1)[:, None]; nd = len(D); nota = uni(s) @ D.T + .5 * (fu @ D.T); proib = fu @ D.T < .12; L = np.where(proib, -9, nota).argmax(1)
    for _ in range(12): H1 = np.eye(nd, dtype=np.float32)[L]; L = np.where(proib, -9, .55 * nota + .8 * (A @ H1)).argmax(1)
    for _ in range(6):   # ilha miúda entra na vizinha
        m = L[I] == L[J]; q, c = cc(coo_matrix((np.ones(m.sum()), (I[m], J[m])), (n, n)), directed=False); t = np.bincount(c); mi = t[c] < 40; m = mi[I] & (c[I] != c[J])
        if not m.any(): break
        viz = np.zeros((q, nd)); np.add.at(viz, (c[I[m]], L[J[m]]), t[c[J[m]]] ** .5); mau = np.zeros((q, nd)); np.add.at(mau, c, proib.astype(float)); viz = np.where(mau > .12 * t[:, None], 0, viz); novo = viz.argmax(1); ok = mi & (viz.max(1)[c] > 0); L = np.where(ok, novo[c], L)
    m = L[I] == L[J]; q, c = cc(coo_matrix((np.ones(m.sum()), (I[m], J[m])), (n, n)), directed=False); uv = np.zeros((n, 3, 2))
    for d in range(nd):
        z = D[d]; x = np.cross((0, 0, 1.) if abs(z[2]) < .9 else (0, 1., 0), z); x /= np.linalg.norm(x); y = np.cross(z, x); m = L == d; P = V[F[m]]; uv[m] = np.stack((P @ x, P @ y), -1)
    lo = np.full((q, 2), 1e9); np.minimum.at(lo, c, uv.min(1)); hi = np.full((q, 2), -1e9); np.maximum.at(hi, c, uv.max(1)); pr = np.zeros(q); np.add.at(pr, c, np.abs(np.cross(uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]))); at = np.zeros(q); np.add.at(at, c, ar); es = np.clip(np.sqrt(at / np.maximum(pr, 1e-9)), 1, 1.6)
    if foco: ce = np.zeros((q, 3)); np.add.at(ce, c, V[F].mean(1)); ce /= np.bincount(c)[:, None]; es = es * np.where(np.linalg.norm(ce - foco[0], axis=1) < foco[1], foco[2], 1)
    W = (hi - lo) * es[:, None]; gira = W[:, 0] > W[:, 1]; W[gira] = W[gira][:, ::-1]; U = (uv - lo[c][:, None]) * es[c][:, None, None]; U[gira[c]] = np.stack((U[gira[c]][..., 1], (W[c[gira[c]], 1])[:, None] - U[gira[c]][..., 0]), -1)   # gira sem espelhar
    # empacota numa grade de ocupação (cabe ilha dentro de vão de ilha)
    R = 512; mg = 1.; ordem = np.argsort(-W.max(1) * W.min(1) ** .5); porc = [np.nonzero(c == i)[0] for i in range(q)] if q < 3000 else None
    if porc is None: s_ = np.argsort(c, kind='stable'); porc = np.split(s_, np.cumsum(np.bincount(c))[:-1])
    from scipy.signal import fftconvolve; from PIL import Image, ImageDraw
    def tenta(f):
        oc = np.zeros((R, R), np.float32); pos = np.zeros((q, 2)); ul = {}
        for i in ordem:
            t = U[porc[i]] * f; w, h = (np.ceil(W[i] * f + 2 * mg).astype(int) + 1)
            if w > R or h > R: return None
            if w * h > 60: im = Image.new('L', (int(w), int(h)), 0); dr = ImageDraw.Draw(im); [dr.polygon([tuple(p + mg) for p in T_], fill=1, outline=1) for T_ in t]; M = np.asarray(im, np.float32); M = np.maximum.reduce([M, np.roll(M, 1, 0), np.roll(M, 1, 1), np.roll(M, -1, 0), np.roll(M, -1, 1)])
            else: M = np.ones((h, w), np.float32)
            s = uniform_livre(oc, M, fftconvolve)
            if s is None: return None
            y, x = s; oc[y:y + h, x:x + w] = np.maximum(oc[y:y + h, x:x + w], M); pos[i] = (x + mg, y + mg)
        return pos
    f0 = R / math.sqrt((at * es ** 2).sum() / 2); melhor = None
    for k in (.80, .74, .68, .62, .56, .50, .44, .38, .30, .22, .15, .10, .06):
        p = tenta(f0 * k)
        if p is not None:
            melhor = (p, f0 * k); sobe = k
            for z in (1.13, 1.09, 1.045):   # aproveita a folga até o próximo degrau
                p = tenta(f0 * k * z)
                if p is not None: melhor = (p, f0 * k * z); sobe = k * z; break
            k = sobe; break
    if melhor is None: return None
    p, f = melhor; print('ilhas', q, 'uso', round(k * k, 2), flush=True); return ((U * f + p[c][:, None]) / R).reshape(-1, 2)
def uniform_livre(oc, M, conv):
    h, w = M.shape; r = conv(oc, M[::-1, ::-1], 'valid') if M.size > 60 else None
    if r is None: C = np.pad(oc.cumsum(0).cumsum(1), ((1, 0), (1, 0))); r = C[h:, w:] - C[:-h, w:] - C[h:, :-w] + C[:-h, :-w]
    i = np.nonzero(r.ravel() < .5)[0]; return None if not len(i) else np.unravel_index(i[0], r.shape)
def enxuga(o, alvo, res):
    """Pano fino e furado trava a redução: solda os túneis miúdos e reduz de novo até chegar perto do alvo."""
    import bmesh
    for k in (.9, 1.5, 2.4, 3.4):
        if len(o.data.polygons) <= alvo * (1.25 if alvo < 330 else 2.3): return   # soldar demais amassa parede e barril
        b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=res * k); b.to_mesh(o.data); b.free(); n = len(o.data.polygons)
        if n > alvo: aplicar(o, 'DECIMATE', ratio=alvo / n)
def esculpe(nome, grupos, tam=2048, escala=1., dens=None, sombra=24, foco=None):
    """DEC=.4 no ambiente = versão leve para celular. grupos -> dict pronto para objeto(): malha, pesos, uv e as três texturas."""
    import time; t0 = time.time(); Vs, Fs, Ws, Ns, GF = [], [], [], [], []; n0 = 0
    for ig, g in enumerate(grupos):
        r = malha_de(g)
        if r is None: print('VAZIO', nome, ig); continue
        o = _obj_('t', *r); al_ = getattr(g, 'alvo', 0); aplicar(o, 'DECIMATE', ratio=(min(1, al_ / len(r[1])) if al_ else g.dec) * float(os.environ.get('DEC', 1))); al_ and enxuga(o, al_, g.res); me = o.data; me.calc_loop_triangles(); v = np.array([q.co[:] for q in me.vertices]); f = np.array([t.vertices[:] for t in me.loop_triangles]); bpy.data.objects.remove(o)
        a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; ok = np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-10; f = f[ok]
        if (np.cross(v[f[:, 0]], v[f[:, 1]]) * v[f[:, 2]]).sum() < 0: f = f[:, ::-1]
        N = np.zeros_like(v); W = [{} for _ in v]; dl_, tf_ = getattr(g, 'desloca', None), getattr(g, 'tufo', 0); g.desloca, g.tufo = None, 0   # normal lisa: escama e pelo só entram no relevo
        for x, ia, ib in lotes(g, v, .16):
            N[x] = grad(lambda P: aval(g, P, ia, ib)[0], v[x], .0012); D = aval(g, v[x], ia, ib)[1]; w = np.exp(-(D - D.min(0)) / max(.018, g.k * .9)); w /= w.sum(0)
            for i, p in enumerate(ia):
                
                js = np.nonzero(w[i] > .03 * w.max(0))[0]; os_ = g.p[p][3]
                if callable(os_):
                    for nb, pw in os_(v[x][js]).items():
                        for j, y in zip(js, pw * np.ones(len(js))): W[x[j]][nb] = W[x[j]].get(nb, 0) + w[i][j] * y
                else:
                    for j in js: W[x[j]][os_] = W[x[j]].get(os_, 0) + w[i][j]
        g.desloca, g.tufo = dl_, tf_
        if getattr(g, 'malha', None): N = g.malha[2](v)
        fn_ = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); fv = (fn_ * N[f].sum(1)).sum(1) < 0
        if not getattr(g, 'malha', None) and fv.any():   # na dúvida, mede a própria forma dos dois lados do triângulo (peça reta engana a normal do canto)
            q_ = np.nonzero(fv)[0]; ce = v[f[q_]].mean(1); nn = uni(fn_[q_]) * g.res * .6; g.desloca, g.tufo = None, 0; di = np.zeros(len(q_))
            for x, ia, ib in lotes(g, ce, .16): di[x] = aval(g, ce[x] + nn[x], ia, ib)[0] - aval(g, ce[x] - nn[x], ia, ib)[0]
            g.desloca, g.tufo = dl_, tf_; fv[q_] = di < -.25 * g.res
        f = np.where(fv[:, None], f[:, ::-1], f)   # triângulo dobrado pela redução volta para fora (senão vira buraco)
        if not getattr(g, 'malha', None):   # canto de peça reta: a normal da forma pode apontar para trás; aí vale a média dos triângulos
            fa = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); gn = np.zeros_like(v); [np.add.at(gn, f[:, k_], fa) for k_ in range(3)]; gn = uni(gn); un = uni(N); N = np.where(((gn * un).sum(1) < .62)[:, None], gn, un)
        Vs.append(v); Fs.append(f + n0); Ns.append(uni(N)); Ws += W; n0 += len(v); GF.append(np.full(len(f), ig))
    V, F, N, GF = np.concatenate(Vs), np.concatenate(Fs), np.concatenate(Ns), np.concatenate(GF); u_ = np.sort(np.unique(np.sort(F, 1), axis=0, return_index=True)[1]); u_ = u_[(F[u_, 0] != F[u_, 1]) & (F[u_, 1] != F[u_, 2]) & (F[u_, 0] != F[u_, 2])]; F, GF = F[u_], GF[u_]; print(nome, 'triângulos', len(F), round(time.time() - t0, 1), 's', flush=True)
    for w in Ws:
        q = sorted(w.items(), key=lambda t: -t[1])[:4]; s = sum(x for _, x in q); w.clear(); w.update({a: x / s for a, x in q})
    o = _obj_(nome, V, F); me = o.data; assert len(me.polygons) == len(F), 'malha mudou'; uv0 = recorta(V, F, GF, foco, tam); me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv0.ravel().astype(np.float32)); print('recorte', round(time.time() - t0, 1), flush=True)
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([tuple(x) for x in N]); me.calc_tangents(); L = len(me.loops); uv = np.zeros(L * 2); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
    tg = np.zeros(L * 3); me.loops.foreach_get('tangent', tg); tg = tg.reshape(-1, 3, 3); sg = np.zeros(L); me.loops.foreach_get('bitangent_sign', sg); sg = sg.reshape(-1, 3); F = np.array([p.vertices[:] for p in me.polygons])
    bvh = BVHTree.FromPolygons([Vector(v) for v in V], [tuple(map(int, f)) for f in F]); tm = np.ptp(V, 0).max(); dist = min(max(tm * .14, .06), .6); i = np.arange(sombra); fi = np.arccos(1 - (i + .5) / sombra * .95); th = math.pi * (1 + 5 ** .5) * i; Hs = [Vector(h) for h in np.column_stack((np.cos(th) * np.sin(fi), np.sin(th) * np.sin(fi), np.cos(fi)))]; ao = np.ones(len(V))
    for j in range(len(V)):
        n = Vector(N[j]); q = n.to_track_quat('Z', 'Y'); p = Vector(V[j]) + n * .0025; ao[j] = 1 - sum(1 - (r[3] / dist) ** .6 for r in (bvh.ray_cast(p, q @ h, dist) for h in Hs) if r[0] is not None) / sombra
    bpy.data.objects.remove(o); print(nome, 'sombra', round(time.time() - t0, 1), flush=True)
    T = tam; PX = uv.reshape(-1, 3, 2) * T - .5; pos = np.zeros((T, T, 3), np.float32); nor = np.zeros((T, T, 3), np.float32); tan = np.zeros((T, T, 4), np.float32); som = np.ones((T, T), np.float32); gi = np.full((T, T), -1, np.int16)
    for k in range(len(F)):
        t = PX[k]; x0, y0 = np.maximum(np.floor(t.min(0) - .5).astype(int), 0); x1, y1 = np.minimum(np.ceil(t.max(0) + .5).astype(int), T - 1)
        if x1 < x0 or y1 < y0: continue
        a, b, c = t; D = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(D) < 1e-9: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); w1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / D; w2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / D; w0 = 1 - w1 - w2; m = (w0 > -.08) & (w1 > -.08) & (w2 > -.08)
        if not m.any(): continue
        yy, xx = gy[m], gx[m]; W = np.column_stack((w0[m], w1[m], w2[m])); f = F[k]; pos[yy, xx] = W @ V[f]; nor[yy, xx] = W @ N[f]; som[yy, xx] = W @ ao[f]; gi[yy, xx] = GF[k]; tan[yy, xx, :3] = W @ tg[k]; tan[yy, xx, 3] = sg[k][0]
    COR = np.zeros((T, T, 4), np.float32); COR[..., 3] = 1; REL = np.zeros((T, T, 3), np.float32); REL[:] = (.5, .5, 1); ORM = np.zeros((T, T, 3), np.float32)
    for ig, g in enumerate(grupos):
        m = gi == ig
        if not m.any(): continue
        P = pos[m].astype(float); N0 = uni(nor[m].astype(float)); A = np.clip(som[m].astype(float), 0, 1); TG = tan[m].astype(float); n = len(P); ax = eixos(N0); nn = np.zeros((n, 3)); al = np.zeros((n, 3)); ro = np.zeros(n); me_ = np.zeros(n); e = max(.0007, .0007 * escala); g.esc = escala
        for x, ia, ib in lotes(g, P, .10 * max(1, escala * .8)):
            f = lambda Q: aval(g, Q, ia, ib)[0]; Q = P[x]; d0, D = aval(g, Q, ia, ib); pr = bool(getattr(g, 'malha', None)); d0 = d0 * 0 if pr else d0; Q = Q - N0[x] * np.clip(d0, -.006 * escala, .006 * escala)[:, None]; g0 = N0[x] if pr else uni(grad4(f, Q, .0018 * escala)); vira = (g0 * N0[x]).sum(1); g0 = np.where((vira < .25)[:, None], N0[x], g0); a_ = ax[x]; q_ = Q / escala
            gh = grad4(lambda Z: relevo(g, Z / escala, a_) * escala, Q, e) if g.mat != 'luz' else 0 * Q; un = uni(g0); gt = gh - un * (gh * un).sum(1)[:, None]; s_ = np.linalg.norm(gt, axis=1); gt = gt * (np.tanh(s_ * .8) / .8 / (s_ + 1e-9))[:, None]; nn[x] = uni(un - gt)
            c1 = (.0032 if g.mat == 'pano' else .006) * escala; cv = (sum(f(Q + c1 * k * .577) for k in _T4) * 1.5 - 6 * f(Q)) / (c1 * 1.5); h = relevo(g, q_, a_); w = np.exp(-(D - D.min(0)) / .0012); w /= w.sum(0); cor = w.T @ np.array([g.p[i][2] for i in ia]); tm_ = getattr(g, 'tom', None); pt_ = getattr(g, 'pinta', None); cor = pt_(Q) if pt_ else cor; cor = cor * tm_(Q)[:, None] if tm_ else cor
            al[x], ro[x], me_[x] = pigmento(g, q_, un, h, sst(.03, .5, -cv), sst(.10, .7, cv), A[x], cor, a_)
        t = TG[:, :3] - N0 * (TG[:, :3] * N0).sum(1)[:, None]; t = uni(t); b = np.cross(N0, t) * TG[:, 3:4]; tn = np.column_stack(((nn * t).sum(1), (nn * b).sum(1), np.maximum((nn * N0).sum(1), .08))); tn = uni(tn)
        REL[m] = tn * .5 + .5; COR[m] = np.column_stack((al * (.55 + .45 * A)[:, None] if g.mat != 'luz' else al, np.full(n, 1. if g.mat != 'luz' else .25) if not g.brilho else np.full(n, 1 - .75 * g.brilho))); ORM[m] = np.column_stack((A, ro, me_))
        print('  ', ig, g.mat, n, round(time.time() - t0, 1), flush=True)
    ok = gi >= 0
    for _ in range(8):
        ct = np.zeros((T, T), np.float32); ac = [np.zeros_like(I) for I in (COR, REL, ORM)]
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            k = np.roll(ok, (dy, dx), (0, 1)); ct += k
            for a_, I in zip(ac, (COR, REL, ORM)): a_ += np.roll(I, (dy, dx), (0, 1)) * k[..., None]
        nv = ~ok & (ct > 0)
        for a_, I in zip(ac, (COR, REL, ORM)): I[nv] = a_[nv] / ct[nv][:, None]
        ok = ok | nv
    GV = np.zeros(len(V), int); GV[F.ravel()] = np.repeat(GF, 3); return dict(nome=nome, V=V, F=F, N=N, W=Ws, uv=uv, ao=ao, GV=GV, cor=(COR * 255 + .5).astype(np.uint8), rel=(REL * 255 + .5).astype(np.uint8), orm=(ORM * 255 + .5).astype(np.uint8))
def _obj_(nome, V, F):
    me = bpy.data.meshes.new(nome); V = np.asarray(V, np.float32); F = np.asarray(F, np.int32); me.vertices.add(len(V)); me.vertices.foreach_set('co', V.ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index', F.ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start', np.arange(0, F.size, 3, dtype=np.int32)); me.update(calc_edges=True); me.validate()
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o
def objeto(d):
    o = _obj_(d['nome'], d['V'], d['F']); me = o.data; u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', d['uv'].ravel().astype(np.float32)); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([tuple(n) for n in d['N']])
    m = bpy.data.materials.new(d['nome']); m.use_nodes = True; me.materials.append(m)
    if d['W'] and any(d['W'][0]): pesar(o, d)
    return o
METAIS = ('aco', 'ouro', 'ferro', 'malha')
def pinta_(o, C):   # cor do vértice: R metal, G sombra, B brilho próprio, A parte que muda de cor (telhado, nível)
    C = np.clip(np.array(C, float), 0, 1)   # acima de 1 dá a volta e vira preto
    a = o.data.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='POINT'); a.data.foreach_set('color', np.asarray(C, np.float32).ravel()); o.data.color_attributes.active_color = a
def leve(d, grupos, pasta, q=88):
    """Formato do jogo: duas texturas (cor / relevo xy + aspereza) e o resto na cor do vértice. Devolve o objeto pronto."""
    from PIL import Image; os.makedirs(pasta, exist_ok=True); det = np.dstack((d['rel'][..., :2], d['orm'][..., 1])); Image.fromarray(d['cor'][::-1, :, :3]).save(f"{pasta}/{d['nome']}_cor.webp", quality=q, method=4); Image.fromarray(det[::-1]).save(f"{pasta}/{d['nome']}_det.webp", quality=q + 4, method=4)
    v = np.array([(g.mat in METAIS, 1, 1. if g.mat == 'luz' else g.brilho, getattr(g, 'tinge', 0.)) for g in grupos], float)[d['GV']]; v[:, 1] = d['ao']; o = objeto(d); pinta_(o, v); o.data.materials[0].name = 'esc'; return o
def salva_tex(d, pasta):
    from PIL import Image
    for k in ('cor', 'rel', 'orm'): Image.fromarray(d[k][::-1]).save(f"{pasta}/{d['nome']}_{k}.png")
