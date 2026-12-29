"""O mesmo cenário do obra.py (mesmos nomes, tamanhos e origem: a colisão não muda) talhado em facetas grandes: pedra por pedra, tábua por tábua, telha por telha.
uso: obra_talhada.py <raiz> todos|casa_a,torre,... [px]"""
import os, sys; AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import obra as B; import armas_talhadas as AT; from faceta import *; from talhe import tom; import folhagem, subprocess, time
from shapely.geometry import Polygon, MultiPolygon, box as caixa2; from shapely.ops import unary_union; from skimage.measure import find_contours
S, C = math.sin, math.cos; PED, PED2, PED3, REB, MAD, MAD2, TEL = B.PED, B.PED2, B.PED3, B.REB, B.MAD, B.MAD2, B.TEL; GERAL = {}
ESTILO = dict(pedra=(1.02, .34, .26), telha=(1.05, .30, .30), madeira=(1.15, .40, .26), reboco=(1.05, .22, .12), ferro=(.9, .5, .36), ouro=(1., .5, .4), pano=(1.1, .35, .16), casca=(1.1, .5, .22), cristal=(1.05, .95, .5), planta=(1.1, .5, .2), osso=(1., .4, .2), palha=(1.05, .5, .22), terra=(1., .4, .1), neve=(1., .3, .1), couro=(1., .4, .2))
def polis(p): return [] if p.is_empty else [q for q in (p.geoms if hasattr(p, 'geoms') else [p]) if q.geom_type == 'Polygon' and q.area > 1e-4]
def tris(p):   # polígono -> pontos e triângulos (com furo)
    A = [np.array(r.coords)[:-1] for r in [p.exterior] + list(p.interiors)]; n = 0; ed = []; L = []
    for a in A: k = len(a); L.append(list(range(n, n + k))); ed += [(n + i, n + (i + 1) % k) for i in range(k)]; n += k
    v, _, f, *_ = delaunay_2d_cdt([Vector(q) for q in np.vstack(A)], ed, [], 0, 1e-6); v = np.array([tuple(q) for q in v]); f = np.array([t for q in f for t in ((q[0], q[i], q[i + 1]) for i in range(1, len(q) - 1))]); from shapely.geometry import Point; ok = [p.contains(Point(*v[t].mean(0))) for t in f]; return v, f[ok]
class GT:   # um material: guarda cor, musgo, listra e as peças
    def __init__(s, o, mat, cor, **k): s.o = o; s.mat = mat; s.cor = np.array(hexa(cor)) if isinstance(cor, str) else np.array(cor); s.p = []; s.tinge = 0.; s.brilho = 0.; s.musgo = 0.; s.lama = 0.; s.topo = None; s.listra = None; s.tom = None; s.alvo = 0; s.res = .02; s.tins = []; s.dir = None; s.k = 0; [setattr(s, a, b) for a, b in k.items()]
    def __setattr__(s, a, v): object.__setattr__(s, a, v)
    def prep(s, cor):
        c = s.cor if cor is None else cor; c = np.array(hexa(c)) if isinstance(c, str) else np.array(c, float); s.luz = c; k, f, q = ESTILO.get(s.mat, (1., .4, .25))
        if s.mat == 'luz': s.tin = c; return s
        t = tom(np.clip(c, 0, 1), k, f, q, larg=s.o.larg, traco=.035); t.marcas = []; s.tins.append(t); s.tin = t; return s
    def ho(s, corta): return s.o
    def cap(s, a, b, r1, r2=None, am=(1, 1, 1), cor=None, corta=False, **k):
        if corta: return s
        s.prep(cor); r_ = r1 if r2 is None else r2
        if max(r1, r_) < .026: s.o.vara(s, np.array(a, float), np.array(b, float), r1, r_)
        elif s.mat == 'casca': s.o.galho_(s, np.array(a, float), np.array(b, float), r1, r_)
        else: s.o.A.cap(s, a, b, r1, r2, am)
        return s
    def caixa(s, c, h, ar=.015, R=None, cor=None, corta=False, **k):
        if not corta: s.prep(cor); s.o.tijolo(s, c, h, np.eye(3) if R is None else R, ar)
        return s
    def elip(s, c, r, R=None, cor=None, corta=False, **k):
        s.prep(s.cor * .16 if corta else cor); q_ = np.broadcast_to(np.array(r, float), 3).copy()
        if q_.max() < .035: s.o.A.casco(s, np.array(c, float) + (np.vstack((np.diag(q_), -np.diag(q_))) * 1.15) @ (np.eye(3) if R is None else np.asarray(R).T)); return s
        s.o.A.elip(s, c, tuple(q_), R=R); return s
    def toro(s, c, R0, r, R=None, cor=None, **k):
        s.prep(cor); c = np.array(c, float); M = np.eye(3) if R is None else np.asarray(R); n = 6 if R0 < .1 else 8 if R0 < .3 else 14; V, F = [], []
        for t in np.arange(n) * T2 / n:
            for u in np.arange(4) * T2 / 4 + .785: w = R0 + r * 1.2 * C(u); V.append(c + M @ V3(C(t) * w, S(t) * w, r * 1.2 * S(u)))
        for a in range(n):
            for b in range(4): w = (a * 4 + b, (a + 1) % n * 4 + b, (a + 1) % n * 4 + (b + 1) % 4, a * 4 + (b + 1) % 4); F += [(w[0], w[1], w[2]), (w[0], w[2], w[3])]
        s.o.A.bota(s, np.array(V), np.array(F)[:, ::-1] if 0 else _fora(np.array(V), np.array(F), n * 4 and None, c, M)); return s
    def _add(s, d, bb, cor=None, osso='raiz', *a, **k): s.prep(cor); s.o.livre(s, d, np.array(bb[0], float), np.array(bb[1], float)); return s
def _fora(V, F, _, c, M):   # orienta o anel: normal para longe do miolo do tubo
    q = (V[F].mean(1) - c) @ M; e = np.column_stack((q[:, :2] / (np.linalg.norm(q[:, :2], axis=1)[:, None] + 1e-9), 0 * q[:, 0])); R0 = np.linalg.norm(((V - c) @ M)[:, :2], axis=1).mean(); d = (q - e * R0) @ M.T; fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); return F if (fn * d).sum() > 0 else F[:, ::-1]
class Copas(folhagem.Copa):
    """Folha modelada: tufos talhados e folhas dobradas em vez de cartão com foto."""
    def tri(s, P, cor, bal, luz=1.):
        P = np.array(P, float); n = np.cross(P[1] - P[0], P[2] - P[0]); L = np.linalg.norm(n)
        if L < 1e-9: return
        n = n / L; k = len(s.V); bal = bal if hasattr(bal, '__len__') else (bal,) * 3; s.V += list(P); s.UV += [(.5, .5)] * 3; s.N += [n] * 3; s.C += [(*np.clip(np.array(cor) * luz, 0, 1), b) for b in bal]; s.F.append((k, k + 1, k + 2))
    def folha(s, a, b, w, up, cor, bal=(0, 1), quina=.25, meio=.42, v=1., curva=0.):
        """Folha dobrada no veio: pé a, ponta b, meia largura w."""
        a, b, up = (np.array(q, float) for q in (a, b, up)); d = b - a; L = np.linalg.norm(d) + 1e-9; x = np.cross(d / L, up); x /= np.linalg.norm(x) + 1e-9; n = np.cross(x, d / L); n = n if n @ up > 0 else -n; m = a + d * meio + n * (w * quina + curva * L); l, r = a + d * meio + x * w + n * curva * L * .8, a + d * meio - x * w + n * curva * L * .8; b0, b1 = bal; bm = b0 + (b1 - b0) * meio
        for T, z, B_ in (((a, l, m), 1.10, (b0, bm, bm)), ((l, b, m), 1.18, (bm, b1, bm)), ((a, m, r), .82, (b0, bm, bm)), ((m, b, r), .88, (bm, b1, bm))):
            k = np.cross(T[1] - T[0], T[2] - T[0]); T = T if k @ up > 0 else (T[0], T[2], T[1]); B_ = B_ if k @ up > 0 else (B_[0], B_[2], B_[1]); s.tri(T, cor, B_, z * v)
    def massa(s, c, r, cores, n=1, R=np.eye(3), bal=1., amassa=.16, claro=1.28, esc=.50, linguas=0):
        """Tufo de copa: pedra talhada de folhas, clara em cima e escura embaixo, com línguas na barra."""
        rg = s.r; t = (1 + 5 ** .5) / 2; P = nz(np.array([(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)], float)); F = [tuple(q) for q in ConvexHull(P).simplices]
        for _ in range(n):
            K = {}; P = list(P)
            def me(a, b):
                k = (min(a, b), max(a, b))
                if k not in K: K[k] = len(P); P.append(nz(np.array(P[a]) + np.array(P[b])))
                return K[k]
            F = [q for a, b, d in F for x, y, z in ((me(a, b), me(b, d), me(d, a)),) for q in ((a, x, z), (x, b, y), (z, y, d), (x, y, z))]; P = np.array(P)
        P = np.array(P) @ rot(*rg.uniform(0, 360, 3)).T; r = np.broadcast_to(np.array(r, float), 3); P = P * (1 + amassa * rg.normal(0, 1, len(P)).clip(-1.4, 1.4))[:, None]; P[:, 2] = np.where(P[:, 2] < -.45, -.45 + (P[:, 2] + .45) * .3, P[:, 2]); V = np.array(c, float) + (P * r) @ R.T; ce = np.array(c, float); base_c = cores[int(rg.integers(len(cores)))]
        s.MA = getattr(s, 'MA', []); dono = len(s.MA); s.MA.append((ce, r.copy(), np.array(R, float))); s.DO = getattr(s, 'DO', {})
        for f in F:
            s.DO[len(s.F)] = dono; q = V[list(f)]; k = np.cross(q[1] - q[0], q[2] - q[0]); q = q if k @ (q.mean(0) - ce) > 0 else q[[0, 2, 1]]; nn = nz(np.cross(q[1] - q[0], q[2] - q[0])); h = (q.mean(0)[2] - ce[2]) / r[2]; l = esc + (claro - esc) * float(np.clip(.42 + .34 * h + .30 * nn[2], 0, 1)); cr = base_c if rg.random() < .72 else cores[int(rg.integers(len(cores)))]; s.tri(q, cr, bal, l * rg.uniform(.92, 1.08))
        for i in range(linguas):
            a = i * T2 / linguas + rg.uniform(-.2, .2); u = np.array((C(a), S(a), 0)); p = ce + (u * .84 + (0, 0, rg.uniform(-.30, .15))) * r; s.folha(p, p + (u * .52 + (0, 0, -.24)) * r * rg.uniform(.6, .95), r[:2].mean() * .24, u + (0, 0, .8), base_c, (bal, bal * 1.2), v=rg.uniform(.72, 1.0))
    def bola(s, c, r, q, cel, cores, tam, centro=None, baixo=-.35, bal=1.):
        r = np.array(r if hasattr(r, '__len__') else (r, r, r), float) + tam * .30; s.massa(c, r * (1, 1, 1.05), cores, 1 if r[0] > .62 else 0, bal=bal, esc=.46 if baixo > -.6 else .34, claro=1.30, linguas=(3 if r[0] > .62 else 2) if baixo > -.6 else 0)
    def cartao(s, cel, c, u, v, cor, n=None, bal=1., pe=False, dobra=0.):
        c, u, v = (np.array(x, float) for x in (c, u, v)); n = np.array((0, 0, 1.)) if n is None else nz(np.array(n, float)); lu, lv = np.linalg.norm(u), np.linalg.norm(v); a, b = (c, c + 2 * v) if pe else (c - v, c + v); rg = s.r; cor = np.array(cor, float); b0 = 0. if pe else bal * .6
        if cel in ('copa', 'florada', 'fina'): x = nz(u); y = nz(np.cross(n, x)); s.massa(c + (v if pe else 0), (lu * .8, lv * .8, min(lu, lv) * .55), [cor], 0, np.column_stack((x, y, np.cross(x, y))), bal)
        elif cel == 'pinho':   # galho de pinheiro: três camadas de cunha
            for k, (t0, t1, w) in enumerate(((0, .55, .62), (.25, .80, .52), (.52, 1., .38))): s.folha(a + (b - a) * t0 + n * .02 * k, a + (b - a) * t1, lu * w * 1.25, n, cor, (b0 + (bal - b0) * t0, bal), .42, .72, .86 + .13 * k)
        elif cel in ('palma', 'samambaia'):
            m = 6 if cel == 'palma' else 5; d = b - a; x = nz(np.cross(d, n)); up = nz(np.cross(x, d)); up = up if up @ n > 0 else -up; Q = [a + d * t + up * (C((t - .35) * 2.3) - C(.8)) * np.linalg.norm(d) * .22 for t in np.linspace(0, 1, m + 1)]
            for i in range(m):
                t = (i + .5) / m; w = lu * 1.5 * math.sin(math.pi * min(.18 + t * .80, 1)) ** .8; e = nz(Q[i + 1] - Q[i]); bb = b0 + (bal - b0) * t
                for sd, z in ((1, 1.12), (-1, .82)): P = [Q[i], Q[min(i + 1, m)] + up * .012, (Q[i] + Q[min(i + 1, m)]) / 2 + x * sd * w + e * w * .75 - up * w * .30]; P = P if np.cross(P[1] - P[0], P[2] - P[0]) @ up > 0 else [P[0], P[2], P[1]]; s.tri(P, cor, bb, z * rg.uniform(.9, 1.1))
            s.folha(Q[-2], Q[-1] + nz(Q[-1] - Q[-2]) * lv * .22, lu * .22, up, cor, (bal, bal), v=1.1)
        elif cel == 'salgueiro':
            for k in range(3):
                x = c + u * (k - 1) * .75 + v * rg.uniform(.7, 1.); q = [x, x - v * .8 + n * .05, x - v * rg.uniform(1.5, 2.0)]
                for i in range(2): s.folha(q[i], q[i + 1], lu * .22, n, cor, (bal * (.4 + .3 * i), bal * (.7 + .3 * i)), v=1.05 - .15 * i)
        elif cel == 'hera':
            y = nz(v); x = nz(u)
            for k in range(6): p = c + u * rg.uniform(-.75, .75) + v * rg.uniform(-.75, .75); an = rg.uniform(-.9, .9) - math.pi / 2; d = x * C(an) + y * S(an); s.folha(p - d * lu * .30, p + d * lu * .42, lu * .30, n + rg.normal(0, .25, 3), cor * rg.uniform(.8, 1.2), (.1, .25), .3, .35)
        elif cel == 'flor':
            x = nz(u); y = nz(np.cross(n, x))
            for k in range(5): an = k * T2 / 5; d = x * C(an) + y * S(an); e_ = np.cross(n, d) * lu * .42; m_ = c + d * lu * .70 + n * lu * .12; b_ = c + d * lu * 1.15 + n * lu * .35; s.tri([c, m_ + e_, b_], cor, bal, 1.10); s.tri([c, b_, m_ - e_], cor, bal, .90)
            for k in range(4): an = k * T2 / 4; P = [c + n * lu * .42] + [c + (x * C(q) + y * S(q)) * lu * .26 + n * lu * .16 for q in (an, an + T2 / 4)]; s.tri(P, np.array(hexa('#d8a03a')), bal, 1.1)
        elif cel == 'larga':
            x = nz(u); y = nz(np.cross(n, x))
            for k in range(6): an = k * T2 / 6 + rg.uniform(-.2, .2); d = x * C(an) + y * S(an); s.folha(c, c + d * lu * 1.2 + n * lu * .5, lu * .42, n, cor, (0., bal), .25, .55, rg.uniform(.85, 1.1))
        elif cel in ('galhos', 'seca'):
            for k in range(5 if cel == 'galhos' else 6):
                e = (k - 2.2) / 2.6; p1 = a + (b - a) * rg.uniform(.75, 1.05) + u * e; m_ = a + (p1 - a) * .5 + n * lu * rg.uniform(-.1, .1); xx = nz(np.cross(p1 - a, n)) * .012; s.tri([a - xx, a + xx, m_], cor, (0, 0, bal * .4)); s.tri([m_ - xx * .8, m_ + xx * .8, p1], cor, (bal * .4, bal * .4, bal), 1.1)
                if cel == 'seca': [s.folha(p1, p1 + rg.normal(0, 1, 3) * lu * .34, lu * .13, n + rg.normal(0, .4, 3), cor * rg.uniform(.9, 1.3), (bal, bal))]
        else:   # capim, junco, espiga, flores: lâminas dobradas
            m = dict(capim=5, junco=5, espiga=5, flores=4).get(cel, 5); x = nz(u)
            for k in range(m):
                e = (k - (m - 1) / 2) / (m / 2) + rg.uniform(-.12, .12); p = a + u * e * .45; q = a + (b - a) * rg.uniform(.62, 1.0) + u * e * 1.15; f = nz(np.cross(x, b - a)) * rg.choice((-1, 1)); mm = p + (q - p) * .55 + (b - a) * .06; w = lu * .13 if cel == 'capim' else lu * .075; z = cor * rg.uniform(.82, 1.15)
                for P, B_, l in (((p - x * w * .8, p + x * w * .8, mm + x * w), (b0, b0, bal * .5), .80), ((p - x * w * .8, mm + x * w, mm - x * w), (b0, bal * .5, bal * .5), .95), ((mm - x * w, mm + x * w, q), (bal * .5, bal * .5, bal), 1.15)):
                    k_ = len(s.V); s.tri(P, z, B_, l); s.N[k_:k_ + 3] = [nz(f * .4 + n)] * 3
                if cel == 'junco' and k % 2 == 0: s.folha(q - (q - mm) * .15, q + (q - mm) * .45, .030, f, np.array(hexa('#6b4226')), (bal, bal), 1., .5)
                if cel in ('espiga', 'flores'): t = q + (q - mm) * (.75 if cel == 'espiga' else .5); [s.folha(q - (q - mm) * .2, t, .034 if cel == 'espiga' else .050, f * g, np.clip(cor * (1.5, 1.3, .8) if cel == 'espiga' else cor * 1.2, 0, 1), (bal, bal), .8, .4) for g in (1,)]
class ObraT(B.Obra):
    def __init__(s, sem=1, res=.03, larg=.016, **k):
        super().__init__(sem, res, **k); s.larg = larg; s.copa = Copas(sem); s.of = object.__new__(Oficina); s.of.pec = []; s.of.r = np.random.default_rng(5); s.of.n = 0; s.of.passo = .012; A = object.__new__(AT.Talhada); A.o = s.of; A.r = s.of.r; A.v = 'a'; A.gs = {}; A.g = lambda q, *a, **k: q; s.A = A
    def g(s, mat, cor=None, dir=None, ch='', **k):
        n = mat + ch
        if n not in s.gs: s.gs[n] = GT(s, mat, cor or dict(pedra=PED, reboco=REB, madeira=MAD, telha=TEL, ferro=B.FER, ouro=B.OURO, luz='#ffa444', pano='#5a1d17', casca='#4a3d31', palha=B.PALHA, terra='#4a3827', neve='#c4ccd6', cristal='#7fa6b8', planta='#4a5a2a', osso='#9c8b70', couro='#5a3a22').get(mat, PED), musgo=k.get('musgo', s.musgo if mat in ('pedra', 'telha') else 0.), lama=0 if mat == 'luz' else s.lama)
        return s.gs[n]
    def bota(s, g, V, F, dentro=None): V = np.asarray(V, float); F = np.asarray(F, int); return s.A.bota(g, V, F, dentro=dentro)
    def tijolo(s, g, c, h, R, ar=.015, bate=.0):
        """Bloco de quinas cortadas; peça fina vira caixa simples."""
        h = np.array(h, float); c = np.array(c, float); R = np.asarray(R); sg = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)
        if h.min() < .062 or g.mat == 'luz': return s.A.casco(g, c + (sg * h) @ R.T)
        a = min(max(ar * 1.4, np.sort(h)[1] * .16), h.min() * .42); e = int(h.argmax()); i, j = [k for k in range(3) if k != e]; P = []
        for q in sg:
            for k in (i, j): p = q * h; p[k] -= q[k] * a; P.append(p)
        P = np.array(P); P = P + s.r.normal(0, 1, P.shape) * a * bate; return s.A.casco(g, c + P @ R.T)
    def galho_(s, g, a, b, r1, r2):   # gomo de galho: prisma aberto que entra no gomo seguinte
        n = 7 if max(r1, r2) > .13 else 5; d = nz(b - a); L = np.linalg.norm(b - a); B_ = base_(d, (.1, 1, .2) if abs(d[1]) < .9 else (1, .1, .2)); a = a - d * min(r1 * .45, L * .3); b = b + d * min(r2 * .35, L * .2); f0 = s.r.uniform(0, T2 / n); V = [q + (B_[:, 0] * C(t + f0) + B_[:, 1] * S(t + f0)) * r * s.r.uniform(.94, 1.10) for q, r in ((a, r1), (b, r2)) for t in np.arange(n) * T2 / n]
        F = [t for i in range(n) for j in ((i + 1) % n,) for t in ((i, j, n + j), (i, n + j, n + i))] + [(n, n + i, n + i + 1) for i in range(1, n - 1)]; V, F = np.array(V), np.array(F); m = V.mean(0); k = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); v = ((V[F].mean(1) - m) * k).sum(1) < 0; F[v] = F[v][:, ::-1]; s.bota(g, V, F)
    def vara(s, g, a, b, r1, r2):   # varão fino: quatro lados
        d = nz(b - a); B_ = base_(d, (.1, 1, .2) if abs(d[1]) < .9 else (1, .1, .2)); V = [q + B_[:, 0] * C(t) * r * 1.2 + B_[:, 1] * S(t) * r * 1.2 for q, r in ((a, r1), (b, r2)) for t in np.arange(4) * T2 / 4 + .785]; F = [t for i in range(4) for j in ((i + 1) % 4,) for t in ((i, j, 4 + j), (i, 4 + j, 4 + i))] + ([(4, 5, 6), (4, 6, 7), (0, 2, 1), (0, 3, 2)] if max(r1, r2) > .015 else []); s.bota(g, V, F, dentro=(a + b) / 2)
    def livre(s, g, d, lo, hi, n=None):   # forma solta: poucas facetas
        from skimage.measure import marching_cubes; from motor import _obj_; lo, hi = lo - .02, hi + .02; t = hi - lo; h = max(t.max() / 60, .006); X = [np.arange(a, b + h, h) for a, b in zip(lo, hi)]; M = np.stack(np.meshgrid(*X, indexing='ij'), -1); D = np.asarray(d(M.reshape(-1, 3))).reshape(M.shape[:3]); D = np.pad(D, 1, constant_values=.05)
        if D.min() >= 0: return s
        v, f, _, _ = marching_cubes(D, 0, spacing=(h,) * 3); v = v + lo - h; n = n or getattr(s, 'fac', None) or int(np.clip(90 + 60 * t.max(), 70, 340)); o = _obj_('t', v, f); aplicar(o, 'DECIMATE', ratio=min(1, n / len(f))); me = o.data; me.calc_loop_triangles(); V = np.array([q.co[:] for q in me.vertices]); F = np.array([q.vertices[:] for q in me.loop_triangles]); bpy.data.objects.remove(o); vol = (V[F[:, 0]] * np.cross(V[F[:, 1]], V[F[:, 2]])).sum(); s.bota(g, V, F if vol > 0 else F[:, ::-1]); return s
    def caixa(s, c, h, mat='pedra', cor=None, R=None, ar=.015, torto=0., **k):
        h = np.array(h, float); R = np.eye(3) if R is None else R; R = R @ rot(*s.r.normal(0, torto, 3)) if torto else R; g = s.mad(R @ (h * (h == h.max()))) if mat == 'madeira' else s.g(mat); g.prep(s.cc(g.cor if cor is None else cor, .10)); s.tijolo(g, s.m(c), h, s.T[:3, :3] @ R, ar, .12 if mat in ('madeira', 'pedra') and h.min() > .03 else 0); return s
    def cil(s, a, b, r1, r2, mat='pedra', cor=None, oco=0.):
        a, b = s.m(a), s.m(b); L = np.linalg.norm(b - a); u = (b - a) / L; g = s.mad(u) if mat == 'madeira' else s.g(mat); g.prep(s.cc(g.cor if cor is None else cor)); m = max(r1, r2); n = 7 if m < .12 else 8 if m < .5 else 12; e = min(m * .10, L * .25, .05); B_ = base_(u, (0, 1, .02) if abs(u[1]) < .9 else (1, 0, .02)); pr = [(r1 - e, 0), (r1, e), (r2, L - e), (r2 - e, L)] + ([(oco, L), (oco, 0)] if oco else []); an = (np.arange(n) + .5) * T2 / n; V = [a + (B_[:, 0] * C(t) + B_[:, 1] * S(t)) * r + u * z for r, z in pr for t in an]; k = len(pr); F = []; f = lambda i, j: (i % k) * n + j % n
        for i in range(k if oco else k - 1):
            for j in range(n): F += [(f(i, j), f(i, j + 1), f(i + 1, j + 1)), (f(i, j), f(i + 1, j + 1), f(i + 1, j))]
        if not oco: V += [a, b]; F += [t for j in range(n) for t in ((f(0, j + 1), f(0, j), k * n), (f(k - 1, j), f(k - 1, j + 1), k * n + 1))]
        V, F = np.array(V), np.array(F); vol = ((V[F[:, 0]] - a) * np.cross(V[F[:, 1]] - a, V[F[:, 2]] - a)).sum(); s.bota(g, V, F if vol > 0 else F[:, ::-1]); return s
    def torno(s, perfil, c=(0, 0, 0), mat='pedra', cor=None, n=0, k_=0.): g = s.g(mat); g.prep(s.cc(g.cor if cor is None else cor)); m = max(r for r, _ in perfil); s.A.torno(g, [(max(r, .001), z) for r, z in perfil], s.m(c), gomos=6 if m < .1 else 9 if m < .4 else 0); return s
    def pedra(s, c, r, mat='pedra', cor=None, R=None, n=9, achata=1., q=.35):
        g = s.g(mat); g.prep(s.cc(g.cor if cor is None else cor, .14)); r = np.array(r if hasattr(r, '__len__') else (r, r, r), float); R = rot(*s.r.uniform(-25, 25, 3) * (1, 1, 5)) if R is None else R; k = 12 if r.max() < .2 else 16 if r.max() < .5 else 22; U = nz(s.r.normal(0, 1, (k * 3, 3))); I = [0]
        for _ in range(k - 1): I.append(int(np.min([np.linalg.norm(U - U[i], axis=1) for i in I], 0).argmax()))
        U = U[I] * s.r.uniform(.84, 1.04, (k, 1)); s.A.casco(g, s.m(c) + (U * r) @ R.T); return s
    def cristal(s, a, b, r, cor=None, mat='cristal', ch='', n=6, ponta=.3):
        g = s.g(mat, ch=ch); g.prep(s.cc(g.cor if cor is None else cor, .12)); a, b = s.m(a), s.m(b); L = np.linalg.norm(b - a); R = np.array(Vector(b - a).to_track_quat('Z', 'Y').to_matrix()); an = s.r.uniform(0, 6) + np.arange(n) * T2 / n; z1 = L * (1 - ponta) + s.r.uniform(-.06, .06, n) * L; P = [(C(t) * r * .78, S(t) * r * .78, -.04) for t in an] + [(C(t) * r, S(t) * r, z) for t, z in zip(an, z1)] + [(r * .12, 0, L), (-r * .10, r * .05, L * .97)]; s.A.casco(g, a + np.array(P) @ R.T); return s
    # ---- alvenaria: pedra por pedra
    def pedaco(s, g, p, X, Y, N, o, alto, ch, funda=.05):
        """Face lapidada: polígono p no plano (o, X, Y), saindo alto na normal N, com chanfro ch."""
        for q in polis(p):
            q = q.simplify(.012); t = q.buffer(-ch, join_style=2); t = polis(t); f3 = lambda A, h: o + np.outer(A[:, 0], X) + np.outer(A[:, 1], Y) + N * h; B0 = np.array(q.exterior.coords)[:-1]; n = len(B0)
            if q.exterior.is_ccw is False: B0 = B0[::-1]
            T = np.array(t[0].exterior.coords)[:-1] if len(t) == 1 else None
            if T is None or len(T) != n or q.interiors: V2, F2 = tris(q); V = np.vstack((f3(V2, alto), f3(V2, -funda))); m = len(V2); e = {(a[i], a[(i + 1) % 3]) for a in F2.tolist() for i in range(3)}; F = [tuple(a) for a in F2] + [z for a, b in e if (b, a) not in e for z in ((a, a + m, b + m), (a, b + m, b))]
            else:
                T = T[::-1] if not t[0].exterior.is_ccw else T; k = int(np.linalg.norm(T - B0[0], axis=1).argmin()); T = np.roll(T, -k, 0); inc = s.r.normal(0, alto * .22, 2) if alto > .02 else (0, 0); c0 = T.mean(0); R_ = (T - c0) / (np.abs(T - c0).max(0) + 1e-6); V = np.vstack((f3(B0, -.02 if alto > 0 else -funda), f3(T, alto) + np.outer(R_ @ inc, N))); F = [(n, n + i, n + i + 1) for i in range(1, n - 1)]
                for i in range(n):
                    j = (i + 1) % n
                    for a, b in ((0, 1),): F += [(a * n + i, a * n + j, b * n + j), (a * n + i, b * n + j, b * n + i)]
            V, F = np.array(V), np.array(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); s.bota(g, V, F if fn[0] @ N > 0 else F[:, ::-1])
    def malha_(s, U0, U1, Z0, Z1, w, a, junta, desloca=0):   # fiadas de pedra irregulares
        r = s.r; nl = max(1, round((Z1 - Z0) / a)); Z_ = np.linspace(Z0, Z1, nl + 1); Z_[1:-1] += r.uniform(-.12, .12, max(nl - 1, 0)) * a; O = []
        for i in range(nl):
            n = max(1, round((U1 - U0) / w)); X = np.linspace(U0, U1, n + 1)
            if n > 1: X = X + (.25 if (i + desloca) % 2 else -.25) * w; X = np.r_[U0, X[1:-1] + r.uniform(-.16, .16, n - 1) * w, U1]; X = np.sort(X)
            for k in range(n):
                x0, x1, z0, z1 = X[k] + junta / 2, X[k + 1] - junta / 2, Z_[i] + junta / 2, Z_[i + 1] - junta / 2
                if x1 - x0 < .06: continue
                q = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]; q = [(x + r.normal(0, .008), z + r.normal(0, .008)) for x, z in q]
                if r.random() < .22: j = int(r.integers(4)); e = min(x1 - x0, z1 - z0) * r.uniform(.22, .40); a_, b_, c_ = (np.array(q[(j + t) % 4]) for t in (-1, 0, 1)); q[j:j + 1] = [tuple(b_ + nz(a_ - b_) * e), tuple(b_ + nz(c_ - b_) * e)]
                O.append((Polygon(q), i, k))
        return O
    def furo(s, fura, ponto, U0, U1, Z0, Z1):   # contorno do vão visto na face
        n = 72; u, z = np.meshgrid(np.linspace(U0 - .1, U1 + .1, n), np.linspace(Z0 - .1, Z1 + .1, n), indexing='ij'); D = np.asarray(fura(ponto(u.ravel(), z.ravel()))).reshape(n, n); D = np.pad(D, 1, constant_values=1.); P = []
        for q in find_contours(D, 0): q = q - 1; q = np.column_stack((U0 - .1 + q[:, 0] / (n - 1) * (U1 - U0 + .2), Z0 - .1 + q[:, 1] / (n - 1) * (Z1 - Z0 + .2))); P += polis(Polygon(q).buffer(0).simplify(.03)) if len(q) > 3 else []
        return unary_union(P) if P else Polygon()
    def parede(s, x0, x1, y0, y1, z0, z1, cor=PED, w=.52, a=.27, torto=.022, quina=True, mat='pedra', junta=.030, fura=None, topo=None):
        g = s.g(mat); cor = np.array(hexa(cor)) if isinstance(cor, str) else np.array(cor); c = np.array(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)); h = np.array((x1 - x0, y1 - y0, z1 - z0)) / 2; R = s.T[:3, :3]; w, a = w * 1.55, a * 1.45; esc = .022 + torto * .6
        if fura is None and topo is None: g.prep(cor * .52); s.tijolo(g, s.m(c), h - (.012, .012, .004), R, .01)
        maior = 0 if h[0] >= h[1] else 1
        if min(h[:2]) > .85 and z1 < .7 and fura is None:   # piso de lajes por cima da base
            for q, li, k in s.malha_(-h[0], h[0], -h[1], h[1], .95, .72, .035): g.prep(s.cc(cor * 1.12, .16)); s.pedaco(g, q, R[:, 0], R[:, 1], R[:, 2], s.m(c + (0, 0, h[2] - .012)), .012 + s.r.uniform(0, .012), .03)
        for i, (ex, sd) in enumerate(((1, -1), (1, 1), (0, 1), (0, -1))):
            o = 1 - ex; X = np.eye(3)[o]; N = np.eye(3)[ex] * sd; U = h[o] + (esc * .8 if o == maior else -.004); L = s.malha_(-U, U, -h[2], h[2], w, a, junta, i); pt = lambda u, z, f=1.: (lambda P: P)(c + np.outer(u, X) + np.outer(z, (0, 0, 1.)) + N * h[ex] * f)
            if topo is not None: L = [q for q in L if topo(np.array([X * q[0].centroid.x + N * h[ex]]), np.array([.5]))[0] > c[2] + q[0].bounds[1] + .12]
            f = s.furo(fura, pt, -U, U, -h[2], h[2]) if fura is not None else Polygon()
            for q, li, k in L:
                q = q.difference(f.buffer(.01)) if not f.is_empty else q
                if q.is_empty or q.area < .012: continue
                b = q.bounds; canto = quina and (b[0] < -U + .1 or b[2] > U - .1) and li % 2 == 0; g.prep(s.cc(cor * (1.12 if canto else 1.), .17)); s.pedaco(g, q, R @ X, R[:, 2], R @ N, s.m(c + N * h[ex]), esc * s.r.uniform(.5, 1.3) + (.03 if canto else 0), min(.045, min(b[2] - b[0], b[3] - b[1]) * .16))
            if (fura is not None or topo is not None) and ex == 1 - maior:   # miolo atrás das pedras, com o vão aberto
                p = unary_union([q[0].buffer(junta * .6, join_style=2) for q in L]).intersection(caixa2(-h[o], -h[2], h[o], h[2])); g.prep(cor * .50); p2 = [p.difference(s.furo(fura, lambda u, z, t=t: pt(u, z, t), -U, U, -h[2], h[2])) if fura is not None else p for t in (.98, .5, .06)]; M_ = [1., .75, .28, 0.]
                for t, q in enumerate(p2):
                    if t and abs(q.area - p2[t - 1].area) < .02 and abs(p2[0].area - q.area) < .02: continue
                    fim = 0. if all(abs(z.area - q.area) < .02 for z in p2[t:]) else M_[t + 1]; [s.pedaco(g, z, R @ X, R[:, 2], R @ N, s.m(c + N * h[ex] * M_[t]), -.012, 0, (M_[t] - fim) * h[ex] - .012) for z in polis(q.buffer(0))]
        return s
    def redonda(s, c, r, z0, z1, cor=PED, w=.5, a=.30, r2=None, torto=.022, fura=None, mat='pedra', junta=.030):
        g = s.g(mat); cor = np.array(hexa(cor)) if isinstance(cor, str) else np.array(cor); r2 = r if r2 is None else r2; cx = np.array((*c, 0.)); n = int(np.clip(round(T2 * r / (w * 1.45)), 7, 16)); nl = max(1, round((z1 - z0) / (a * 1.45))); Z_ = np.linspace(z0, z1, nl + 1); Rz = lambda z: r + (r2 - r) * np.clip((z - z0) / (z1 - z0), 0, 1); oco = None; F0 = lambda P: float(fura(np.array([P]))[0]) if fura is not None else 1.; ap = C(math.pi / n)
        if fura is not None and F0(cx + (0, 0, z1 - .02)) < 0 and F0(cx + (r - .02, 0, z1 - .02)) > 0: ri = next(x for x in np.linspace(0, r, 60) if F0(cx + (x, 0, z1 - .02)) > 0); fu = next((z for z in np.linspace(z1 - .02, z0, 60) if F0(cx + (0, 0, z)) > 0), z0); oco = (ri, fu)
        pr = [(r - .03, z0), (r2 - .03, z1 - .005)] + ([(oco[0], z1 - .005), (oco[0], oco[1]), (.002, oco[1])] if oco else []); porta_ = fura is not None and not oco
        if not porta_:
            an = (np.arange(n) + .5) * T2 / n; V = [cx + (C(t) * q, S(t) * q, z) for q, z in pr for t in an]; f = lambda i, j: i * n + j % n; F = [t for i in range(len(pr) - 1) for j in range(n) for t in ((f(i, j), f(i, j + 1), f(i + 1, j + 1)), (f(i, j), f(i + 1, j + 1), f(i + 1, j)))]
            if not oco: V.append(cx + (0, 0, z1 - .005)); F += [(f(1, j), f(1, j + 1), 2 * n) for j in range(n)]
            g.prep(cor * .62); s.bota(g, [s.m(v) for v in V], F)
        for i in range(nl):
            for j in range(n):
                t0, t1 = (j + .5 * (i % 2)) * T2 / n, (j + 1 + .5 * (i % 2)) * T2 / n; za, zb = Z_[i], Z_[i + 1]; tm = (t0 + t1) / 2; zm = (za + zb) / 2
                if porta_ and min(F0(cx + (C(t) * Rz(z) * .98, S(t) * Rz(z) * .98, z)) for t in (tm, tm * .7 + t0 * .3, tm * .7 + t1 * .3) for z in (zm, za * .8 + zb * .2)) < 0: continue
                e = .012 + torto * s.r.uniform(0, 1.6); jt = junta / 2 / r; q = []
                for k, (dr, dj) in enumerate(((-.16, 0), (e * .3, 0), (e, 1)) if porta_ else ((-.022, 0), (e, 1))):
                    for t, z in ((t0 + jt, za + junta / 2), (t1 - jt, za + junta / 2), (t1 - jt, zb - junta / 2), (t0 + jt, zb - junta / 2)): tt = t + (tm - t) * .14 * dj; zz = z + (zm - z) * .16 * dj; q.append(s.m(cx + (C(tt) * (Rz(zz) + dr), S(tt) * (Rz(zz) + dr), zz)))
                F = [(len(q) - 4, len(q) - 3, len(q) - 2), (len(q) - 4, len(q) - 2, len(q) - 1)] + [t for a_ in range(0, len(q) - 4, 4) for k in range(4) for t in ((a_ + k, a_ + (k + 1) % 4, a_ + 4 + (k + 1) % 4), (a_ + k, a_ + 4 + (k + 1) % 4, a_ + 4 + k))]; g.prep(s.cc(cor, .17)); s.bota(g, q, F)
        return s
    # ---- madeira e telha
    def tabuas(s, c, h, R=None, larg=.22, eixo=0, cor=MAD2, esp=.012, vert=2):
        h = np.array(h, float); R = np.eye(3) if R is None else R; n = max(1, round(2 * h[eixo] / (larg * 1.15))); l = 2 * h[eixo] / n; e3 = 3 - eixo - vert
        for i in range(n): q = h.copy(); q[eixo] = l / 2 - min(.007, l * .05); d = s.r.uniform(0, .05) * min(1, h[vert] * 1.5); q[vert] -= d / 2; q[e3] += s.r.uniform(-.3, 1) * esp * .7; o = np.zeros(3); o[eixo] = -h[eixo] + l * (i + .5); o[vert] = d / 2 * s.r.choice((-1, 1)); s.caixa(np.array(c, float) + R @ o, q, 'madeira', np.clip(hexa(cor) * s.r.uniform(.78, 1.22) if isinstance(cor, str) else np.array(cor), 0, 1), R=R, ar=.008, torto=.25)
        return s
    def telha(s, g, P, N, cor, tira=False):   # telha grossa: P = 4 cantos (cima e baixo), N = para fora
        a, b, c_, d = P; e = N; q = [a, b, c_, d] + [a - e * .02, b - e * .02, c_ - e * .075, d - e * .075]; F = [(0, 1, 2), (0, 2, 3), (3, 2, 6), (3, 6, 7), (1, 5, 6), (1, 6, 2), (0, 3, 7), (0, 7, 4)]
        if tira: x = c_ - d; m1, m2 = d + x * .28, c_ - x * .28; s0, s1 = d + (a - d) * .22, c_ + (b - c_) * .22; q = [a, b, s1, m2, m1, s0]; q = q + [a - e * .02, b - e * .02] + [z - e * .075 for z in q[2:]]; F = [(0, 1, 2), (0, 2, 5), (5, 2, 3), (5, 3, 4)] + [t for i in range(1, 6) for j in ((i + 1) % 6,) for t in ((i, i + 6, j + 6), (i, j + 6, j))]
        q, F = np.array(q), np.array(F); k = np.cross(q[F[0][1]] - q[F[0][0]], q[F[0][2]] - q[F[0][0]]); g.prep(cor); s.bota(g, q, F if k @ N > 0 else F[:, ::-1])
    def telhado(s, x0, x1, y0, y1, z0, z1, cor=TEL, passo=.30, larg=.26, sobra=.32, eixo='x', cai=.10, meia=0, cume=True, falta=.03):
        g = s.g('telha'); g.tinge = 1.; cor = np.array(hexa(cor)); ex = 0 if eixo == 'x' else 1; a0, a1, b0, b1 = (x0, x1, y0, y1) if ex == 0 else (y0, y1, x0, x1); mb = (b0 + b1) / 2; hb = (b1 - b0) / 2; inc = (z1 - z0) / hb; L = math.hypot(hb, z1 - z0); cs, sn = hb / L, (z1 - z0) / L; Lt = L + sobra; am = (a0 + a1) / 2; ha = (a1 - a0) / 2 + sobra; r = s.r
        def p(a, v, w, sd): bar = -cai * C(np.clip(a / ha, -1, 1) * math.pi / 2) * .8 + (.16 * np.clip(v / Lt, 0, 1) ** 3 if L > 1.2 else 0); w = w + bar; b = v * cs + w * sn; q = [0, 0, z1 - v * sn + w * cs]; q[ex] = am + a; q[1 - ex] = mb + sd * b; return s.m(q)
        nv = max(2, round(Lt / (passo * 1.85))); na = max(2, round(2 * ha / (larg * 2.15))); dv = Lt / nv; da = 2 * ha / na; k = min(1., dv / .42)
        for sd in (1, -1):
            Vs = np.linspace(0, Lt - .04, 5); A_ = np.linspace(-ha + .03, ha - .03, 7); V = [p(a, v, w, sd) for w in (.0, -.12 * k) for v in Vs for a in A_]; f = lambda t, i, j: t * 35 + i * 7 + j; F = [q for i in range(4) for j in range(6) for q in ((f(0, i, j), f(0, i, j + 1), f(0, i + 1, j + 1)), (f(0, i, j), f(0, i + 1, j + 1), f(0, i + 1, j)), (f(1, i, j), f(1, i + 1, j + 1), f(1, i, j + 1)), (f(1, i, j), f(1, i + 1, j), f(1, i + 1, j + 1)))]
            F += [q for j in range(6) for q in ((f(0, 4, j), f(0, 4, j + 1), f(1, 4, j + 1)), (f(0, 4, j), f(1, 4, j + 1), f(1, 4, j)))] + [q for j in (0, 6) for i in range(4) for q in ((f(0, i, j), f(0, i + 1, j), f(1, i + 1, j)), (f(0, i, j), f(1, i + 1, j), f(1, i, j)))[::1 if j else -1]]; V, F = np.array(V), np.array(F); nn = nz(s.T[:3, :3] @ ((lambda q: np.array(q))([0, sd * sn, cs] if ex == 0 else [sd * sn, 0, cs]))); fn = np.cross(V[F[0][1]] - V[F[0][0]], V[F[0][2]] - V[F[0][0]]); g2 = s.mad((1, 0, 0) if ex == 0 else (0, 1, 0)); g2.prep(hexa(MAD) * .8); s.bota(g2, V, F if fn @ nn > 0 else F[:, ::-1])
            for i in range(nv):
                X = -ha + da * (np.arange(na + 2) - .5 * (i % 2)); X[1:-1] += r.uniform(-.10, .10, na) * da
                for j in range(na + 1):
                    u0, u1 = max(X[j], -ha) + .008, min(X[j + 1], ha) - .008
                    if u1 - u0 < .10 * k: continue
                    v0, v1 = i * dv - (.02 if i else 0), (i + 1) * dv + (.09 + r.uniform(-.05, .05)) * k; lv = r.uniform(.8, 1.35); gi = r.normal(0, .012); s.telha(g, [p(u0, v0, .025 * k, sd), p(u1, v0, .025 * k, sd), p(u1, v1 + gi, .095 * k * lv, sd), p(u0, v1 - gi, .095 * k * lv, sd)], nn * k, np.clip(cor * r.uniform(.74, 1.30), 0, 1), r.random() < .30 and u1 - u0 > .3)
        if cume:
            n = max(3, int(2 * ha / .46))
            for i in range(n): t = -ha + (i + .5) * 2 * ha / n; q = [0, 0, z1 + .06 * k - cai * C(t / ha * math.pi / 2) * .8 * cs]; q[ex] = am + t; q[1 - ex] = mb; h_ = [0, .13 * k, .055 * k]; h_[ex] = ha / n * 1.05; h_[1 - ex] = .13 * k; s.caixa(q, h_, 'telha', cor * 1.0, R=rot(0, r.normal(0, 1.6) + 2.5, 0) if ex == 0 else rot(r.normal(0, 1.6) + 2.5), ar=.04)
        for t in (a0 - sobra * .92, a1 + sobra * .92):
            for sd in (1, -1): A = [0, 0, z1 - .10]; B_ = [0, 0, z0 - sobra * inc * .8 - .10]; A[ex] = B_[ex] = t; A[1 - ex] = mb; B_[1 - ex] = mb + sd * (hb + sobra * .8); s.viga(A, B_, .10 * k, e2=.20 * k)
        return s
    def cone(s, c, r, z0, z1, cor=TEL, passo=.28, larg=.26, cone_=1.25):
        g = s.g('telha'); g.tinge = 1.; cor = np.array(hexa(cor)); cx = np.array((*c, 0.)); H_ = z1 - z0; L = math.hypot(r, H_); nl = max(3, round(L / (passo * 1.6))); sn, cs = r / L, H_ / L; rg = s.r; n0 = max(8, round(r * T2 / (larg * 2.0))); s.A.torno(g.prep(cor * .55), [(r - .04, z0), (r * .55 ** cone_, z0 + H_ * .45), (.02, z1 - .02)], s.m(cx))
        for i in range(nl):
            t0, t1 = i / nl, (i + 1) / nl; n = max(5, round(n0 * (t1 + .12))); R0, R1 = r * t0 ** cone_, r * t1 ** cone_
            for j in range(n):
                a0, a1 = (j + .5 * (i % 2)) * T2 / n + .012, (j + 1 + .5 * (i % 2)) * T2 / n - .012; e = rg.uniform(.06, .11); am = (a0 + a1) / 2; N = np.array((C(am) * cs, S(am) * cs, sn)); q = lambda a, R, z, w: s.m(cx + (C(a) * R, S(a) * R, z) + N * w); z_ = lambda t: z1 - H_ * t; tt = t1 + .05 + rg.uniform(-.02, .02); Rt = r * min(tt, 1.06) ** cone_; s.telha(g, [q(a0, R0, z_(t0), .01), q(a1, R0, z_(t0), .01), q(a1, Rt, z_(tt), e), q(a0, Rt, z_(tt), e)], N, np.clip(cor * rg.uniform(.74, 1.30), 0, 1), rg.random() < .3 and i > 1)
        return s
    def pano(s, c, n, larg, comp, cor='#5a1d17', **k):
        g = s.g('pano'); g.prep(s.cc(cor)); c = s.m(c); N = nz(s.T[:3, :3] @ np.array(n, float)); dn = nz(np.array((0, 0, -1.)) + N * N[2]); Q = [c + dn * comp * t + N * (.03 * S(t * 2.6)) for t in np.linspace(0, .86, 5)]; k0 = len(s.of.pec); s.of.pano(Q, [larg, larg * 1.04, larg * 1.1], N, g.tin, 'raiz', nu=max(5, int(larg * 9) | 1), dobra=min(.05, .02 + larg * .03), esp=.02, dentes=2, rasgo=.14)
        for p in s.of.pec[k0:]: p.g_ = g
        return s
# ================================================================ peças que mudam de receita
def empena(o, x0, x1, y0, y1, z0, z1, eixo='x', cor=REB, tab=False):
    ex = 0 if eixo == 'x' else 1; b0, b1 = (y0, y1) if ex == 0 else (x0, x1); a0, a1 = (x0, x1) if ex == 0 else (y0, y1); mb = (b0 + b1) / 2; hb = (b1 - b0) / 2; z1 = z1 - .20; H_ = z1 - z0; g = o.g('reboco'); g.prep(o.cc(cor)); P = [(a, b, z) if ex == 0 else (b, a, z) for a in (a0 + .06, a1 - .06) for b, z in ((mb - hb, z0), (mb + hb, z0), (mb, z1))]; o.A.casco(g, [o.m(p) for p in P])
    for a in (a0, a1):
        p = (lambda b, z: (a, b, z)) if ex == 0 else (lambda b, z: (b, a, z)); o.viga(p(mb - hb, z0), p(mb, z1), .17); o.viga(p(mb + hb, z0), p(mb, z1), .17); o.viga(p(mb, z0), p(mb, z1), .15); o.viga(p(mb - hb * .5, z0 + .05), p(mb, z0 + H_ * .62), .12); o.viga(p(mb + hb * .5, z0 + .05), p(mb, z0 + H_ * .62), .12); o.viga(p(mb - hb, z0 + .06), p(mb + hb, z0 + .06), .18)
def barril(o, x, y, z=0, e=1., deita=None):
    H_ = .70 * e; n = 9; r = o.r; Rz = lambda t: (.235 + .075 * S(math.pi * t)) * e
    for j in range(n):   # aduelas
        a0, a1 = j * T2 / n + .02, (j + 1) * T2 / n - .02; g = o.mad((0, 0, 1)); g.prep(o.cc(hexa(MAD2) * r.uniform(.82, 1.2), 0)); V = [o.m((x + C(a) * Rz(t) * k, y + S(a) * Rz(t) * k, z + H_ * t)) for k in (1., .86) for t in (0, .3, .7, 1.) for a in (a0, a1)]; F = [q for i in range(3) for w in (((i * 2, i * 2 + 1, i * 2 + 3), (i * 2, i * 2 + 3, i * 2 + 2)),) for q in w] + [(6, 7, 15), (6, 15, 14)] + [q for i in range(3) for q in ((i * 2, i * 2 + 2, i * 2 + 10), (i * 2, i * 2 + 10, i * 2 + 8), (i * 2 + 1, i * 2 + 9, i * 2 + 11), (i * 2 + 1, i * 2 + 11, i * 2 + 3))]; o.bota(g, V, F)
    o.cil((x, y, z + H_ * .1), (x, y, z + H_ - .04 * e), .20 * e, .20 * e, 'madeira', hexa(MAD2) * .7)
    for q in (.16, .84): w = Rz(q) + .012 * e; o.cil((x, y, z + (q * .7 - .03) * e), (x, y, z + (q * .7 + .03) * e), w, w, 'ferro', oco=w - .03 * e)
def m_piso(o):
    r = o.r; g = o.g('pedra'); g.prep(hexa(PED) * .5); o.A.casco(g, [(x, y, z) for x in (-2, 2) for y in (-2, 2) for z in (-.07, -.012)])
    for q, i, k in o.malha_(-2, 2, -2, 2, 1.15, .80, .035): g.prep(o.cc(hexa(PED), .15)); o.pedaco(g, q, V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), V3(0, 0, 0), .014 + r.uniform(0, .016), .03, .02)
def madeira_1(o):   # arvoreta de lenha: três troncos grossos à mostra e a copa fechada por cima
    r = o.copa.r = np.random.default_rng(6); g = o.g('casca', cor='#6a4c34'); g.musgo = .15; co = [.55 * np.array(B.pal('oliva')[i]) + .45 * np.array(B.pal('verde')[i]) for i in range(3)]
    for a, x, z, q in ((.3, .44, 2.25, .56), (2.5, .42, 2.50, .52), (4.5, .44, 2.10, .48)):
        u = np.array((C(a), S(a), 0)); g.cap(u * .10 + (0, 0, -.06), u * x * .55 + (0, 0, z * .48), .11, .085, cor=o.cc('#6a4c34', .1)); g.cap(u * x * .55 + (0, 0, z * .48), u * x + (0, 0, z - .06), .085, .05, cor=o.cc('#6a4c34', .1)); o.copa.massa(u * x + (0, 0, z), (q, q, q * .72), co, 1, linguas=2, esc=.46)
        b = a + .9; g.cap(u * .08 + (0, 0, .10), u * .30 + (0, 0, -.05), .060, .015)
def arbusto(o):   # moita: um tufo grande e dois menores encostados
    o.copa.r = np.random.default_rng(8); co = B.pal('verde')
    for c, q, li, n_ in (((0, .04, .34), (.50, .44, .42), 5, 1), ((.46, -.12, .22), (.32, .30, .28), 4, 0), ((-.42, -.20, .20), (.34, .28, .26), 4, 0)): o.copa.massa(c, q, co, n_, linguas=li, esc=.46)
def tenda(o, cor='#6a2a1e', cor2='#8a7858'):
    n = 10; R0 = 1.7; h = 1.22; r = o.r; g = o.g('pano', cor=cor); q = lambda i, R, z: np.array((C((i - .5) * T2 / n - math.pi / 2) * R, S((i - .5) * T2 / n - math.pi / 2) * R, z)); c1, c2 = hexa(cor), hexa(cor2)
    for i in range(n):   # gomos de lona dobrados, um de cada cor
        c = c1 if i % 2 else c2; v = lambda t, R, z: (q(i, R, z) * (1 - t) + q(i + 1, R, z) * t); P = [((0, 0, 2.74),) * 3] + [(v(0, R, z), v(.5, R, z) * ((1, 1, 1) if 0 else (1 + b, 1 + b, 1)), v(1, R, z)) for R, z, b in ((.62, 1.92, -.05), (1.25, 1.44, -.05), (1.86, 1.16, -.02))]; F = []
        W = [np.array(p, float) for L in P for p in L]; f = lambda a, b: a * 3 + b; F = [t for a in range(3) for b in range(2) for t in (((f(a, b), f(a + 1, b), f(a + 1, b + 1)), (f(a, b), f(a + 1, b + 1), f(a, b + 1))))]; nw = len(W); W += [w - (0, 0, .03) for w in W]; F += [(a + nw, b + nw, c_ + nw)[::-1] for a, b, c_ in F] ; g.prep(o.cc(c, .06)); o.bota(g, W, [t for t in F if len(set(map(lambda k: tuple(np.round(W[k], 4)), t))) == 3], dentro=(0, 0, -1.))
        a, m_, b = v(0, 1.85, 1.17), v(.5, 1.83, 1.17), v(1, 1.85, 1.17); e = nz(m_ * (1, 1, 0)); L_ = [a, b, b - (0, 0, .13), (b + m_) / 2 - (0, 0, .30), m_ - (0, 0, .36), (a + m_) / 2 - (0, 0, .30), a - (0, 0, .13)]; g.prep(o.cc(c2 if i % 2 else c1, .06)); o.bota(g, L_ + [p - e * .03 for p in L_], [(0, k, k + 1) for k in range(1, 6)] + [(7, 7 + k + 1, 7 + k) for k in range(1, 6)] + [t for k in range(7) for j in ((k + 1) % 7,) for t in ((k, k + 7, j + 7), (k, j + 7, j))], dentro=tuple(-e * 5 + (0, 0, 1)))
        if i: P = [v(t, R0 * (1 + b), z) for z in (0, h) for t, b in ((0, 0), (.25, -.035), (.5, .02), (.75, -.035), (1, 0))]; F = [t for k in range(4) for t in ((k, k + 1, k + 6), (k, k + 6, k + 5))]; g.prep(o.cc(c, .06)); o.bota(g, P + [p * (.975, .975, 1) for p in P], F + [(a + 10, c_ + 10, b + 10) for a, b, c_ in F] + [(4, 14, 19), (4, 19, 9), (0, 15, 10), (0, 5, 15)], dentro=(0, 0, .6))
    for s_ in (1, -1): p0, p1 = q(0 if s_ < 0 else 1, R0, 0), q(0 if s_ < 0 else 1, R0, h); x = nz(q(1, 1, 0) - q(0, 1, 0)) * -s_; g.prep(o.cc(c2, .06)); W = [p0, p1, p1 + x * .42 + (0, 0, 0), p1 + x * .16 - (0, 0, .62), p0 + x * .30]; e = nz(p0 * (1, 1, 0)) * .05; o.bota(g, [w + e for w in W] + [w + e * .3 for w in W], [(0, 3, 1), (1, 3, 2), (0, 4, 3), (5, 6, 8), (6, 7, 8), (5, 8, 9), (4, 9, 8), (4, 8, 3), (3, 8, 7), (3, 7, 2)], dentro=tuple(-e * 60))
    o.cap((0, 0, 0), (0, 0, 3.0), .06, .045); o.torno([(.09, 2.70), (.13, 2.78), (.05, 2.92)], mat='ferro'); a = np.arange(n) * T2 / n
    for t in a[::2] + .3: e = np.array((C(t), S(t), 0)); o.cap(e * 1.80 + (0, 0, 1.18), e * 1.84 + (0, 0, .02), .014, mat='palha'); o.cap(e * 1.86 + (0, 0, .18), e * 1.80 + (0, 0, -.05), .035, .02)
    [o.cap((s_ * .50, -1.66, 0), (s_ * .50, -1.62, 1.3), .04) for s_ in (1, -1)]
def tenda_b(o): tenda(o, '#2f3f48', '#6f6c62')
def bloco(g, c, h, r, cor=None, R=None, q=.012): h = np.array(h, float) if hasattr(h, '__len__') else h; g.prep(np.clip(np.array(g.cor) * r.uniform(.82, 1.18), 0, 1) if cor is None else cor); g.o.tijolo(g, c, np.broadcast_to(h, 3), rot(*r.normal(0, 1.1, 3)) if R is None else R, .03, .25); return g
def fuste(g, z0, z1, R0, r, quebra=None, n=16):   # fuste de oito faces em tambores
    k = max(1, round((z1 - z0) / .75)); Z_ = np.linspace(z0, z1, k + 1)
    for i in range(k):
        R1 = R0 * (1 - .035 * (Z_[i] - z0)); g.prep(np.clip(hexa(PED3) * r.uniform(.88, 1.1), 0, 1)); a = (np.arange(8) + .5) * T2 / 8 + r.normal(0, .02); fim = i == k - 1 and quebra is not None; V = [(C(t) * q * R1, S(t) * q * R1, z if not (fim and j > 1) else z + .5 * C(t) * q * R1 + r.uniform(-.12, .10)) for j, (q, z) in enumerate(((.93, Z_[i] + .01), (1, Z_[i] + .05), (1, Z_[i + 1] - .05), (.93, Z_[i + 1] - .01))) for t in a]; f = lambda i_, j: i_ * 8 + j % 8; m = np.mean(V[24:], 0); V += [(0, 0, Z_[i]), tuple(m)]; F = [t for i_ in range(3) for j in range(8) for t in ((f(i_, j), f(i_, j + 1), f(i_ + 1, j + 1)), (f(i_, j), f(i_ + 1, j + 1), f(i_ + 1, j)))] + [t for j in range(8) for t in ((f(0, j + 1), f(0, j), 32), (f(3, j), f(3, j + 1), 33))]; g.o.bota(g, V, F)
def _de(o, gs, dx=(0, 0, 0)): pass
ATUAL = [None]
def ruina(f):   # as peças de ruína do cenario.py criam o próprio grupo: aqui ele já nasce talhado
    Z = B.Z; nomes = ('P_', 'G', 'bloco', '_fuste')
    def novo(o, *a, **k):
        Z.P_ = lambda cor=PED, **q: o.g('pedra', cor=cor, musgo=q.get('musgo', 0.)); Z.G = lambda mat, cor, **q: o.g(mat, cor=cor, ch='z'); Z.bloco = bloco; Z._fuste = fuste; o.gs.setdefault('0pedra', o.g('pedra')); return f(o, *a, **k)
    return novo
def tronco_caido(o):
    r = o.r; g = o.g('casca', cor='#46382a'); g.musgo = .6; n = 8; an = np.arange(n) * T2 / n + .2; V = []; X = (-1.12, -.7, 0, .65, 1.1)
    for x in X: V += [(x + (r.uniform(-.12, .12) if abs(x) > 1 else 0), C(a) * .28 * r.uniform(.92, 1.08), .26 + S(a) * .28 * r.uniform(.92, 1.06)) for a in an]
    for x in (1.02, -1.02): V += [(x, C(a) * .19, .26 + S(a) * .19) for a in an]
    m = len(X); f = lambda i, j: i * n + j % n; F = [t for i in range(m - 1) for j in range(n) for t in ((f(i, j), f(i, j + 1), f(i + 1, j + 1)), (f(i, j), f(i + 1, j + 1), f(i + 1, j)))]; F += [t for a_, b_ in ((m - 1, m), (m + 1, 0)) for j in range(n) for t in ((f(a_, j), f(a_, j + 1), f(b_, j + 1)), (f(a_, j), f(b_, j + 1), f(b_, j)))]; g.prep(None); V = np.array(V); F = np.array(F); o.bota(g, V, F, dentro=(0, 0, .26)); h = o.g('palha', cor='#8a6a44', ch='t')
    for x in (1.0, -1.0): h.prep('#5a432a'); o.A.casco(h, [(x + d, C(a) * .20, .26 + S(a) * .20) for a in an for d in (-.03, .03)])
    g.cap((.3, 0, .42), (.62, .22, .84), .085, .05); g.cap((-.5, -.1, .4), (-.62, -.3, .62), .07, .035); c = o.g('planta', cor='#7a5a3a', ch='c'); [c.elip((x, -.27, z), (.11, .09, .03), cor=o.cc('#8a6a44')) for x, z in ((-.35, .32), (-.2, .22), (-.05, .38), (.55, .25))]; [o.copa.cartao('samambaia', (x, y, .02), (.26 * C(a), .26 * S(a), 0), (-S(a) * .28, C(a) * .28, .26), (.17, .23, .09), (0, 0, 1), 1, True) for x, y, a in ((-.8, .25, .4), (.9, -.3, 3.4), (.2, .32, 0))]
def ninho(o):
    r = o.r; g = o.g('casca', cor='#54432e')
    for i in range(30): a = i * 2.4; R = r.normal(.60, .05); z = .04 + .26 * (i / 30); p = np.array((C(a) * R, S(a) * R, z)); t = np.array((-S(a), C(a), 0)) * r.uniform(.24, .38) + r.normal(0, .05, 3); g.cap(p - t, p + t, .038, .020, cor=o.cc('#54432e', .25))
    o.g('palha').elip((0, 0, .06), (.58, .58, .10)); b = o.g('osso', ch='o', cor='#a89f88'); [b.elip((C(a) * .2, S(a) * .2, .30), (.15, .15, .22), R=rot(r.uniform(-15, 15), r.uniform(-15, 15), 0)) for a in (0, 2.1, 4.2)]
def moedas(o, x0, x1, y0, y1, z, n=60):
    g = o.g('ouro', cor='#b08630', ch='m'); g.elip(((x0 + x1) / 2, (y0 + y1) / 2, z - .02), ((x1 - x0) / 2, (y1 - y0) / 2, .10))
    for _ in range(26): u, v = o.r.uniform(-1, 1, 2); c = np.array(((x0 + x1) / 2 + u * (x1 - x0) * .42, (y0 + y1) / 2 + v * (y1 - y0) * .42, z + .08 * max(0, 1 - u * u - v * v) + .01)); R = rot(*o.r.uniform(-25, 25, 3)); g.prep(o.cc('#c89a3a', .15)); o.A.casco(g, [c + R @ np.array((C(a) * .045, S(a) * .045, q)) for a in np.arange(6) * T2 / 6 for q in (-.011, .011)])
def barraca(o, cor='#6a1f18'):
    r = o.r; o.tabuas((0, 0, .77), (1.2, .5, .035), larg=.25, eixo=1, vert=0); o.tabuas((0, -.42, .40), (1.15, .03, .36), larg=.21, cor=MAD); [o.viga((x, y, 0), (x, y, 2.28 if y > 0 else 1.98), .1) for x in (-1.15, 1.15) for y in (-.5, .55)]; g = o.g('pano', cor=cor); n = 8; X = np.linspace(-1.3, 1.3, n + 1); K = (hexa(cor) * 1.15, hexa('#a3926f')); zt = lambda x, y: 2.13 + .30 * y - .07 * (1 - ((y + .1) / .75) ** 2)
    for i in range(n):   # toldo: tiras de lona dobradas no meio, com aba recortada
        a, b = X[i], X[i + 1]; m = (a + b) / 2; Y = (.65, .15, -.35, -.85); P = [(x, y, zt(x, y) + d) for y in Y for x, d in ((a, 0), (m, .035), (b, 0))]; F = [t for j in range(3) for k in range(2) for t in ((j * 3 + k, j * 3 + k + 3, j * 3 + k + 4), (j * 3 + k, j * 3 + k + 4, j * 3 + k + 1))]; q = len(P); g.prep(o.cc(K[i % 2], .06)); P = P + [(x, y, z - .03) for x, y, z in P]; F = F + [(c + q, b_ + q, a_ + q) for a_, b_, c in F] + [t for j in range(3) for e in (0, 2) for t in ((j * 3 + e, j * 3 + e + q, j * 3 + e + 3 + q), (j * 3 + e, j * 3 + e + 3 + q, j * 3 + e + 3))]; P = np.array(P); F = np.array(F); f0 = np.cross(P[F[0][1]] - P[F[0][0]], P[F[0][2]] - P[F[0][0]]); o.bota(g, P, F if f0[2] > 0 else F[:, ::-1]); z = zt(m, -.85); L_ = [(a, z + .02), (b, z + .02), (b, z - .15), (m, z - .27), (a, z - .15)]; g.prep(o.cc(K[(i + 1) % 2], .06)); o.A.casco(g, [(x, y, w) for x, w in L_ for y in (-.855, -.885)])
    o.viga((-1.3, .62, zt(0, .62) - .06), (1.3, .62, zt(0, .62) - .06), .08); o.viga((-1.3, -.55, zt(0, -.55) - .07), (1.3, -.55, zt(0, -.55) - .07), .08)
    for k in range(3): x = -.78 + .78 * k; o.caixa((x, -.02, .85), (.34, .40, .06), 'madeira', MAD2); [o.pedra((x + r.uniform(-.25, .25), r.uniform(-.32, .28), .95), .085, 'planta', (('#a8461f', '#8a2a1c'), ('#6a7a2e', '#8a8a3a'), ('#a8802a', '#6a445f'))[k][i % 2]) for i in range(8)]
def barraca_b(o): barraca(o, '#23444c')
for n_ in ('barraca', 'barraca_b', 'empena', 'barril', 'tenda', 'tenda_b', '_de', 'moedas'): setattr(B, n_, globals()[n_])
F_ = dict(B.F_); F_.update(madeira_1=madeira_1, arbusto=arbusto, barraca=barraca, barraca_b=barraca_b, tenda=tenda, tenda_b=tenda_b, m_piso=m_piso, tronco_caido=tronco_caido, ninho=ninho); F_.update({n: ruina(F_[n]) for n in F_ if n in ('arco_ruina', 'muro_ruina', 'coluna', 'coluna_inteira', 'portal', 'm_braseiro', 'ossada', 'totem', 'trono', 'entrada', 'arquibancada') or n.startswith(('pedra_', 'muralha', 'torre', 'portao'))})
def pronto(o):   # tinta de chão, musgo, neve e listra por cima da cor
    vis = []
    for g in {id(g): g for g in o.gs.values()}.values():
        for t in g.tins:
            if g.listra: f, c2 = g.listra; t.marcas.append(lambda P, fio, N, f=f, c2=c2: (np.asarray(f(P), float), c2))
            if g.topo is not None: c2, k = g.topo; t.marcas.append(lambda P, fio, N, c2=c2, k=k: (sst(k - .06, k + .06, N[:, 2] + .10 * B.ruido(P * 4, 3)), c2))
            if g.musgo > .02: t.marcas.append(lambda P, fio, N, k=g.musgo: (sst(.05, .12, k * 1.05 - .62 + .5 * N[:, 2] * (N[:, 2] > 0) + .42 * B.ruido(P * 1.7, 5) - .05 * P[:, 2]) * .85, '#565e30'))
            if g.lama: t.marcas.append(lambda P, fio, N, k=g.lama: (sst(.42, .0, P[:, 2] + .10 * B.ruido(P * 3, 6)) * k * .9, '#4a3a28'))
    for p in o.of.pec:
        g = p.g_; p.tinge = g.tinge; p.brilho = g.brilho
        if g.mat == 'luz': c = np.array(g.luz) if not hasattr(p, 'corl') else p.corl
        ch = p.V[p.F]; nn = np.cross(ch[:, 1] - ch[:, 0], ch[:, 2] - ch[:, 0]); L = np.linalg.norm(nn, axis=1) + 1e-12; ok = ~((nn[:, 2] / L < -.55) & (ch[:, :, 2].max(1) < .06)) & (ch[:, :, 2].max(1) > -.10); p.F = p.F[ok]
        if len(p.F): vis.append(p)
    o.of.pec = vis
def emagrece(o, n):   # tira o que nunca aparece: folha e galho dentro da copa, costas e fundo das paredes da masmorra
    MA = getattr(o.copa, 'MA', []); MA_ = [(i, m) for i, m in enumerate(MA) if m[1].min() > .16]
    if MA_:
        def dentro(P, fora=-1, k=.86):   # P (n, 3, 3): os três cantos dentro da mesma massa
            tira = np.zeros(len(P), bool)
            for i, (c, r, R) in MA_: q = ((P - c) @ R) / r; tira |= ((np.linalg.norm(q, axis=2) < k) & (q[:, :, 2] > -.34)).all(1) & (np.asarray(fora) != i)
            return tira
        V = np.array(o.copa.V); F = np.array(o.copa.F); t = dentro(V[F], np.array([o.copa.DO.get(i, -1) for i in range(len(F))])); o.copa.F = [tuple(int(x) for x in f) for f in F[~t]]; a = b = 0
        for p in o.of.pec: t2 = dentro(p.V[p.F]); a += t2.sum(); p.F = p.F[~t2]
        o.of.pec = [p for p in o.of.pec if len(p.F)]; print('copa enxuta: folhas', int(t.sum()), 'galhos', int(a), flush=True)
    if n in ('m_parede', 'm_nicho'):
        for p in o.of.pec: ch = p.V[p.F]; nn = nz(np.cross(ch[:, 1] - ch[:, 0], ch[:, 2] - ch[:, 0])); p.F = p.F[~((nn[:, 1] > .30) | (nn[:, 2] < -.60) | ((ch[:, :, 1].min(1) > .12) & (nn[:, 2] < .5)))]
        o.of.pec = [p for p in o.of.pec if len(p.F)]
GRANDES = B.GRANDE; TX = dict(B.TX)
def fazer(raiz, n, px=None):
    import alfaiate; g_ = n in GRANDES; base = n.replace('_neve', '').replace('_rubra', '').replace('_cinza', '').replace('_luz', ''); limpar(); o = ObraT(sum(map(ord, base)) % 997, larg=.020 if g_ else .012 if n not in ('coroa', 'boia') else .003); ATUAL[0] = o; F_[n](o); [setattr(g, 'musgo', g.musgo * .35) for g in {id(g): g for g in o.gs.values()}.values() if n.startswith('m_')]; pronto(o); emagrece(o, n); objs = []; px = px or TX.get(n, 1024 if g_ else 512); alfaiate.AO_DIST = .55 if g_ else .30
    if o.of.pec: o.of.tampa()
    if o.of.pec: d = assa(n, o.of.pec, px, None, 40); objs.append(leve(d, o.of.pec, f'{raiz}/texturas/c'))
    if o.copa.F: objs.append(o.copa.objeto())
    T = [len(x.data.polygons) for x in objs]; V = np.concatenate([np.array([v.co[:] for v in x.data.vertices]) for x in objs])
    if len(objs) > 1: bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in objs]; bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); objs = [objs[0]]; objs[0].data.color_attributes.active_color_index = 0
    objs[0].name = n; objs[0].data.name = n; exportar(f'{raiz}/modelos/{n}.glb', objs); print('PRONTO', n, 'tri', T, 'tam', np.round(np.ptp(V, 0), 2)[[0, 2, 1]], flush=True)
if __name__ == '__main__':
    L = sys.argv[2].split(','); L = list(F_) if L == ['todos'] else L; T_ = os.environ.get('TMPDIR', '/tmp'); px = int(sys.argv[3]) if len(sys.argv) > 3 else None
    if len(L) == 1: fazer(sys.argv[1], L[0], px); os._exit(0)
    fila, vivos = sorted(L, key=lambda n: n not in GRANDES), []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, sys.argv[1], n] + sys.argv[3:], stdout=open(f'{T_}/obra_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.2)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{T_}/obra_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + ' ' + ' | '.join(q[:220] for q in t.splitlines()[-5:]), round(time.time() - v[1]), 's', flush=True)
