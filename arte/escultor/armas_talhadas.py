"""As mesmas armas do armas.py (mesmos nomes, tamanhos e pegada), com as peças talhadas em facetas grandes e pintura chapada.
uso: armas_talhadas.py <raiz> todos|espada_a,mao_tocha,... [px]"""
import os, sys; AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import armas as AR; from faceta import *; from armas import suave, F_, TIN; import subprocess, time; from shapely.geometry import Polygon, MultiPolygon; from skimage.measure import marching_cubes
from talhe import tom
EXTRA = dict(osso=(1., .5, .22), aco=(.86, .62, .42), ferro=(.86, .55, .36), ouro=(.86, .5, .34), madeira=(.95, .5, .22), couro=(.95, .45, .22), pano=(.95, .4, .18), cristal=(.88, .95, .5), planta=(.95, .5, .2))
class _G:   # guarda a cor de um papel da arma
    def __init__(s, mat, cor): k, f, q = EXTRA.get(mat, (.9, .5, .3)); s.mat = mat; s.tin = AR.hexa(cor) if mat == 'luz' else tom(cor, k, f, q); s.luz = cor; s.alvo = 0; s.tinge = 0.; s.dir = None; s.res = 0; s.p = []
class Talhada(AR.Arma):
    def __init__(s, v, cor=None): super().__init__(v, cor); s.o = object.__new__(Oficina); s.o.pec = []; s.o.r = np.random.default_rng(5); s.o.n = 0
    def g(s, q, cor=None, mat=None, k=.004, res=None, alvo=0):
        m, c = s.e[q] if q in s.e else (mat, cor); m = mat or m; c = c if cor is None else cor; ch = (q, m, str(c))
        if ch not in s.gs: s.gs[ch] = _G(m, c); s.gs[ch].tinge = TIN.get(q, 0.)
        return s.gs[ch]
    def bota(s, g, V, F, dentro=None, **a):
        p = s.o.peca(V, F, g.luz if g.mat == 'luz' else g.tin, 'raiz', dentro=dentro, **({'mat': 'luz'} if g.mat == 'luz' else {}), **a); p.g_ = g; return p
    def casco(s, g, P): P = np.array(P, float); H = ConvexHull(P); u, i = np.unique(H.simplices, return_inverse=True); return s.bota(g, P[u], i.reshape(-1, 3), P[u].mean(0)) if 0 else s.bota(g, P[u], __import__('faceta')._vira(P[u], i.reshape(-1, 3)))
    def _a(s, g, d, lo, hi):   # forma livre: talha em poucas facetas
        lo, hi = np.minimum(lo, hi) - .01, np.maximum(lo, hi) + .01; h = max(hi - lo) / 46; X = [np.arange(a, b + h, h) for a, b in zip(lo, hi)]; M = np.stack(np.meshgrid(*X, indexing='ij'), -1); D = np.asarray(d(M.reshape(-1, 3))).reshape(M.shape[:3]); D = np.pad(D, 1, constant_values=.05)
        if D.min() >= 0: return s
        v, f, _, _ = marching_cubes(D, 0, spacing=(h,) * 3); v = v + lo - h; o = _obj_('t', v, f); aplicar(o, 'DECIMATE', ratio=min(1, 210 / len(f))); me = o.data; me.calc_loop_triangles(); V = np.array([q.co[:] for q in me.vertices]); F = np.array([q.vertices[:] for q in me.loop_triangles]); bpy.data.objects.remove(o); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); c = V[F].mean(1); F = F if (c * fn).sum() > 0 else F[:, ::-1]; s.bota(g, V, F); return s
    def tubo(s, g, Q, R, lados=6, am=(1, 1, 1), fase=.3, pontas=(0, 0)):
        Q = np.array(Q, float); d = nz(np.gradient(Q, axis=0)); up = V3(0, 1, 0) if abs(nz(Q[-1] - Q[0])[1]) < .9 else V3(0, 0, 1); x = nz(np.cross(np.broadcast_to(up, d.shape), d)); y = np.cross(d, x); n = len(Q); am = np.array(am, float); V = [Q[i] + (x[i] * math.cos(a) + y[i] * math.sin(a)) * R[i] * am for i in range(n) for a in fase + np.arange(lados) * T2 / lados] + [Q[0] - d[0] * pontas[0], Q[-1] + d[-1] * pontas[1]]; c = lambda i, j: i * lados + j % lados
        F = [t for i in range(n - 1) for j in range(lados) for q in ((c(i, j), c(i, j + 1), c(i + 1, j + 1), c(i + 1, j)),) for t in (((q[0], q[1], q[2]), (q[0], q[2], q[3])) if (i + j) % 2 else ((q[0], q[1], q[3]), (q[1], q[2], q[3])))] + [t for j in range(lados) for t in ((c(0, j + 1), c(0, j), n * lados), (c(n - 1, j), c(n - 1, j + 1), n * lados + 1))]
        V, F = np.array(V), np.array(F); ax = np.vstack((np.repeat(Q, lados, 0), Q[[0, -1]])); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F = F if ((V[F].mean(1) - ax[F].mean(1)) * fn).sum() > 0 else F[:, ::-1]; s.bota(g, V, F, fio=[(i / (n - 1), 0) for i in range(n) for _ in range(lados)] + [(0, 0), (1, 0)]); return s
    def cap(s, q, a, b, r1, r2=None, am=(1, 1, 1), **k):
        g = s.g(q, **k); a, b = V3(*a), V3(*b); r2 = r1 if r2 is None else r2; L = np.linalg.norm(b - a)
        if L < r1 * .4: s.elip(q, (a + b) / 2, tuple(np.array(am) * r1), **k); return s
        d = (b - a) / L; fino = r1 < .006; return s.tubo(g, [a - d * r1 * .55, a, b, b + d * r2 * .55], [r1 * .6, r1, r2, r2 * .5], 4 if fino else 6, am) if not fino else s.tubo(g, [a - d * r1, b + d * r2], [r1 * 1.15, r2 * 1.15], 4, am)
    def fio(s, q, pts, r0, r1=None, am=(1, 1, 1), **k):
        g = s.g(q, **k); P = np.array(pts, float); r1 = r0 if r1 is None else r1
        if len(P) > 8:   # menos cortes, facetas maiores
            i = np.unique(np.linspace(0, len(P) - 1, max(6, min(10, int(len(P) * .55)))).round().astype(int)); P = P[i]
        n = len(P); return s.tubo(g, P, [max(r0 + (r1 - r0) * i / (n - 1), .0015) for i in range(n)], 4 if r0 < .010 else 6, am, pontas=(r0 * .4, r1 * .5))
    def elip(s, q, c, r, R=None, **k):
        g = s.g(q, **k); c = V3(*c); r = np.array(r, float); m = r.max(); nu, nv = (5, 2) if m < .012 else (6, 3) if m < .03 else (8, 4); P = [V3(0, 0, r[2]), V3(0, 0, -r[2])] + [V3(r[0] * C_(b) * C_(a), r[1] * C_(b) * S_(a), r[2] * S_(b)) for t, b in enumerate(np.linspace(-math.pi / 2, math.pi / 2, nv + 1)[1:-1]) for a in (np.arange(nu) + .5 * (t % 2)) * T2 / nu]; P = np.array(P); s.casco(g, c + (P if R is None else P @ np.asarray(R).T)); return s
    def bloco(s, q, c, h, ar=.006, R=None, **k):
        g = s.g(q, **k); h = np.array(h, float); a = min(max(ar, h.max() * .10), h.min() * .45); P = [np.array(e) * (h - a * (1 - np.eye(3)[i])) for e in np.ndindex(2, 2, 2) for e in (np.array(e) * 2 - 1,) for i in range(3)]; P = np.array(P); s.casco(g, V3(*c) + (P if R is None else P @ np.asarray(R).T)); return s
    def torno(s, q, pr, c=(0, 0, 0), gomos=0, fundo=.0, giro=0., **k):
        g = s.g(q, **k); n = gomos if 5 <= gomos <= 9 else gomos * 2 if gomos in (3, 4) else 8; c = V3(*c); z0, z1 = pr[0][1], pr[-1][1]; Q = [c + V3(0, 0, z) for _, z in pr]; n_ = len(pr); V = [c + V3(C_(a) * r, S_(a) * r, z) * (1, 1, 1) for r, z in pr for a in (np.arange(n) + .5) * T2 / n] + [Q[0], Q[-1]]; f = lambda i, j: i * n + j % n; F = [t for i in range(n_ - 1) for j in range(n) for t in ((f(i, j), f(i, j + 1), f(i + 1, j + 1)), (f(i, j), f(i + 1, j + 1), f(i + 1, j)))] + [t for j in range(n) for t in ((f(0, j + 1), f(0, j), n_ * n), (f(n_ - 1, j), f(n_ - 1, j + 1), n_ * n + 1))]; V, F = np.array(V), np.array(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); vol = (V[F[:, 0]] - c - V3(0, 0, (z0 + z1) / 2)) * fn; s.bota(g, V, F if vol.sum() > 0 else F[:, ::-1]); return s
    def anel(s, q, c, R, r, eixo='y', am=1., **k):
        g = s.g(q, **k); c = V3(*c); i = 'xyz'.index(eixo); j = [x for x in range(3) if x != i]; n = 6 if R < .03 else 10; V, F = [], []
        for t in np.arange(n) * T2 / n:
            for u in np.arange(4) * T2 / 4 + .785: p = np.zeros(3); w = R + r * 1.2 * C_(u); p[j[0]] = C_(t) * w; p[j[1]] = S_(t) * w; p[i] = r * 1.2 * am * S_(u); V.append(c + p)
        for a in range(n):
            for b in range(4): w = (a * 4 + b, (a + 1) % n * 4 + b, (a + 1) % n * 4 + (b + 1) % 4, a * 4 + (b + 1) % 4); F += [(w[0], w[1], w[2]), (w[0], w[2], w[3])]
        V, F = np.array(V), np.array(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); s.bota(g, V, F if ((V[F].mean(1) - c) * fn).sum() > 0 else F[:, ::-1]); return s
    def ponta(s, q, a, b, r, n=6, **k):
        a, b = V3(*a), V3(*b); d = b - a; t0 = .12 if s.v != 'h' else .45; L = np.linalg.norm(d); return s.tubo(s.g(q, **k), [a - d / L * r * .4, a + d * t0, b], [r * .8, r, .0008], n, fase=s.r.uniform(0, 6))
    def lamina(s, q, z, L, w, e, cu=0., po=.3, q2=1., base=1., onda=0., serra=0., x0=0., y0=0., inc=0., calha=True, fio1=False, **k):
        """Lâmina de seção talhada: gume em cunha larga e miolo rebaixado; dentes e mossas são cortes de verdade."""
        g = s.g(q, **k); K = np.r_[np.linspace(0, 1 - po, 4 if not (cu or onda) else 6), np.linspace(1 - po, 1, 5)[1:]]; e = e * 1.25
        if serra: m = max(4, int(L / .11)); K = np.unique(np.r_[0, np.concatenate([[(i + .72) / m, (i + .98) / m] for i in range(m)]), 1])
        r = np.random.default_rng(int(L * 1e4)); V = []; tr = []
        for i, t in enumerate(K):
            cx = x0 + cu * t * t * L + inc * t * L + onda * S_(t * 15) * w; af = max((1 - t) / po, 0) if t > 1 - po else 1.; hw = w * (base + (q2 - base) * t) * min(1, (af ** .62 if s.v not in 'de' else af ** .8)); hw = max(hw, .0012)
            if serra: hw *= 1.12 if i % 2 == 1 else .74
            if s.v in 'ad' and 0 < i < len(K) - 3 and not fio1: hw *= 1 - .07 * r.random()
            ee = e * (1 - .45 * t) * min(1, af * 3 + .1); h = ee * (.55 if calha and t < .8 else 1.15)
            S = [(-hw, 0), (-hw * .52, -ee), (0, -h), (hw * .52, -ee), (hw, 0), (hw * .52, ee), (0, h), (-hw * .52, ee)] if not fio1 else [(-hw, -ee * .8), (-hw * .55, -ee * 1.1), (hw * .1, -ee), (hw * .35, -ee * .75), (hw, 0), (hw * .35, ee * .75), (hw * .1, ee), (-hw, ee * .8)]
            V += [V3(cx + a, y0 + b, z + t * L) for a, b in S]; tr += [(t, a / hw) for a, b in S]
        n, m = 8, len(K); f = lambda i, j: i * n + j % n; F = [t for i in range(m - 1) for j in range(n) for t in ((f(i, j), f(i, j + 1), f(i + 1, j + 1)), (f(i, j), f(i + 1, j + 1), f(i + 1, j)))] + [t for j in range(1, n - 1) for t in ((0, j + 1, j), (f(m - 1, 0), f(m - 1, j), f(m - 1, j + 1)))]; s.bota(g, V, F, fio=tr); return s
    def folha(s, q, pts, e, fio=.05, n=6, esp=1, y0=0., **k):
        """Chapa de contorno livre: miolo grosso e plano, gume largo em cunha."""
        g = s.g(q, **k); Q = np.array(suave(pts, 2) if n and len(pts) < 14 else pts, float) * (esp, 1); P = Polygon(Q).buffer(0); P = max(P.geoms, key=lambda a: a.area) if isinstance(P, MultiPolygon) else P; Q = np.array(P.simplify(.0016).exterior.coords)[:-1]; e = e * 1.2; I = None
        for f in (1., .7, .5, .35, .22, .12):
            r = P.buffer(-fio * f, join_style=2)
            if not r.is_empty: r = max(r.geoms, key=lambda a: a.area) if isinstance(r, MultiPolygon) else r
            if not r.is_empty and r.area > P.area * .10: I = np.array(r.simplify(.003).exterior.coords)[:-1]; break
        if I is None: I = np.array([P.representative_point().coords[0]])
        a, b = len(Q), len(I); ed = [(i, (i + 1) % a) for i in range(a)] + ([(a + i, a + (i + 1) % b) for i in range(b)] if b > 2 else []); laco = list(range(a)); laco = laco if Polygon(Q).exterior.is_ccw else laco[::-1]; v2, _, f2, ov, _, _ = delaunay_2d_cdt([Vector(w) for w in np.vstack((Q, I))], ed, [laco], 1, 1e-6); v2 = np.array([tuple(w) for w in v2]); H = np.array([e if o and o[0] >= a else .0018 for o in ov]); f2 = np.array([t for w in f2 for t in ((w[0], w[i], w[i + 1]) for i in range(1, len(w) - 1))])
        A = np.column_stack((v2[:, 0], y0 - H, v2[:, 1])); B = np.column_stack((v2[:, 0], y0 + H, v2[:, 1])); m = len(A); bo = {(t[i], t[(i + 1) % 3]) for t in f2.tolist() for i in range(3)}; F = np.array([tuple(t) for t in f2] + [(t[0] + m, t[2] + m, t[1] + m) for t in f2] + [t for x, y in bo if (y, x) not in bo for t in ((x, x + m, y + m), (x, y + m, y))]); fn = np.cross(A[f2[0][1]] - A[f2[0][0]], A[f2[0][2]] - A[f2[0][0]]); s.bota(g, np.vstack((A, B)), F if fn[1] < 0 else F[:, ::-1]); return s
    def cabo(s, a, b, r=.018, voltas=.022):   # empunhadura enrolada em tiras grossas
        g = s.g('C'); n = max(4, int(round((b - a) / .034))); Z_ = np.linspace(a, b, n + 1); Q, R = [], []
        for z0, z1 in zip(Z_, Z_[1:]): Q += [(0, 0, z0 + .001), (0, 0, z0 + (z1 - z0) * .30), (0, 0, z0 + (z1 - z0) * .86)]; R += [r * .98, r * 1.17, r * 1.08]
        return s.tubo(g, Q + [(0, 0, b)], R + [r], 6)
    def haste(s, a, b, r):
        g = s.g('P'); n = max(5, int((b - a) / .17)); Z_ = np.linspace(a, b, n + 1); nd = .5 if s.v in 'ae' else .18; s.tubo(g, [(nd * r * S_(z * 7), nd * r * C_(z * 5), z) for z in Z_], [r * (1.04 + .10 * (-1) ** i * (1.6 if s.v == 'e' else 1)) for i in range(n + 1)], 6); s.cabo(-.10, .10, r * 1.16); [s.torno('M', [(r * 1.25, z - .012), (r * 1.62, z - .007), (r * 1.62, z + .007), (r * 1.25, z + .012)]) for z in (-.110, .110)]
        if s.v in 'dbg': [s.torno('M' if s.v != 'd' else 'B', [(r * 1.12, z - .024), (r * 1.55, z - .014), (r * 1.55, z + .014), (r * 1.12, z + .024)]) for z in ((.27, b - .16) if s.v != 'd' else np.arange(.24, b - .1, .22))]
        if s.v == 'c': s.runas(.20, b - .10, r * 1.12, r * .8)
        if s.v == 'f': s.brasas(.18, b - .10, r * 1.10)
        return s
    def runas(s, z0, z1, y, w):   # sinais acesos, cavados em traço grosso
        n = max(2, int((z1 - z0) / .13))
        for i in range(n):
            z = z0 + (z1 - z0) * (i + .5) / n; t = s.r.integers(0, 4); h = .030; T = [[(0, -h, 0, h), (-w, h * .3, w, h * .9)], [(-w, -h, 0, h), (w, -h, 0, h)], [(0, -h, 0, h), (0, h, w, h * .3)], [(-w, 0, 0, h), (0, h, w, 0), (w, 0, 0, -h), (0, -h, -w, 0)]][t]
            for sd in (-1, 1): [s.tubo(s.g('G'), [(a, sd * y * 1.1, z + b), (c, sd * y * 1.1, z + d)], [.0052] * 2, 4) for a, b, c, d in T]
        return s
    def caveira(s, c, e=1., chifre=True):
        c = V3(*c); e = e * .86; g = s.g('L', '#cfc09c', 'osso'); n = s.g('N_', '#2a2226', 'couro'); P = lambda L: [c + V3(x * q, y, z) * e for x, y, z in L for q in ((1, -1) if x else (1,))]
        s.casco(g, P([(.050, -.078, .050), (.074, -.030, .045), (.076, .040, .035), (.045, .095, .030), (.050, -.02, .105), (.030, .05, .105), (.030, -.070, .090), (.060, -.055, -.012), (.055, .05, -.030), (.045, -.080, .010)])); s.casco(g, P([(.050, -.060, -.010), (.034, -.100, -.020), (.030, -.094, -.075), (.040, -.045, -.075), (.040, .0, -.02), (.012, -.108, -.012)])); s.casco(g, P([(.026, -.090, -.088), (.036, -.040, -.090), (.022, -.084, -.118), (.032, -.030, -.112)]))
        for q in (-1, 1): s.casco(n, [c + V3(q * x, y, z) * e for x, y, z in ((.014, -.086, .008), (.052, -.074, .020), (.050, -.072, -.010), (.020, -.092, -.014), (.016, -.088, .024), (.034, -.060, .005), (.036, -.094, .004))]); s.elip('G', c + V3(q * .034, -.094, .004) * e, (.010 * e,) * 3)
        s.casco(n, [c + V3(x, y, z) * e for x, y, z in ((0, -.106, -.018), (-.011, -.104, -.042), (.011, -.104, -.042), (0, -.085, -.03), (0, -.112, -.036))]); [s.casco(g, [c + V3(x + a, -.092 + b, z) * e for a in (-.005, .005) for b in (-.008, .008) for z in (-.070, -.094)]) for x in (-.024, -.008, .008, .024)]; return s
    def gema(s, c, r, n=(0, -1, 0)):
        c, n = V3(*c), V3(*n); 
        if n[2]: s.torno('M', [(r * 1.1, -r * .3), (r * 1.5, 0), (r * 1.1, r * .3)], c)
        else: s.anel('M', c, r * 1.15, r * .34, 'xyz'[int(np.argmax(np.abs(n)))])
        return s.elip('G', c + n * r * .3, (r, r, r))
S_, C_ = math.sin, math.cos; from motor import _obj_
def fazer(raiz, n, px=512):
    limpar(); v, cor, f = F_[n]; s = Talhada(v, cor)
    if cor: s.e['G'] = ('luz', cor); v == 'h' and s.e.update(L=('cristal', tuple(np.clip(np.array(hexa(cor)) * .75 + .16, 0, 1))), B=('cristal', tuple(np.array(hexa(cor)) * .5 + .05)))
    f(s); s.o.tampa()
    for p in s.o.pec: p.tinge = p.g_.tinge if p.mat != 'luz' else 0.
    d = assa('arma_' + n, s.o.pec, px, None, 48); o = leve(d, s.o.pec, f'{raiz}/texturas/c', 92); q = np.array([v.co[:] for v in o.data.vertices]); o.name = o.data.name = 'arma_' + n; exportar(f'{raiz}/modelos/arma_{n}.glb', [o]); print('PRONTO', n, 'tri', len(o.data.polygons), 'de', np.round(q.min(0), 2), 'a', np.round(q.max(0), 2), flush=True)
if __name__ == '__main__':
    L = sys.argv[2].split(','); L = list(F_) if L == ['todos'] else L; T_ = os.environ.get('TMPDIR', '/tmp')
    if len(L) == 1: fazer(sys.argv[1], L[0], *map(int, sys.argv[3:])); os._exit(0)
    fila, vivos = list(L), []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, sys.argv[1], n] + sys.argv[3:], stdout=open(f'{T_}/arma_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.1)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{T_}/arma_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + ' ' + ' | '.join(q[:200] for q in t.splitlines()[-4:]), round(time.time() - v[1]), 's', flush=True)
