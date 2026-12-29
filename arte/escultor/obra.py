"""Cenário do jogo no estilo do escultor: mesmas peças, mesmo tamanho e mesma origem de sempre (a colisão não muda).
uso: obra.py <raiz do projeto> <peça,peça,...> [textura]   -> modelos/<peça>.glb + texturas/c/<peça>_{cor,det}.webp"""
from motor import *; from motor import _uniao, _obj_, pinta_; from folhagem import Copa; import cenario as Z
PED, PED2, PED3, REB, MAD, MAD2, TEL, OURO, FER, PALHA = '#7a6f62', '#5f574e', '#8d7f6b', '#94836a', '#46331f', '#5b4329', '#4a4341', '#86672f', '#4b4642', '#94794a'
def hs(i, j, s=0.): x = np.sin(i * 12.9898 + j * 78.233 + s * 37.719) * 43758.5453; return x - np.floor(x)
def bloco_uv(u, z, w, a, s):
    """Fiadas de pedra: distância até a junta e sorteio da pedra (parede plana ou em volta)."""
    z = z / a; i = np.floor(z); fz = z - i; x = u / w + .5 * (i % 2) + .3 * hs(i, 3., s); k = np.floor(x); b = lambda k: k + .40 * (hs(k, i, s) - .5); k = np.where(x < b(k), k - 1, k); k = np.where(x >= b(k + 1), k + 1, k); return np.minimum(np.minimum(x - b(k), b(k + 1) - x) * w, np.minimum(fz, 1 - fz) * a), hs(k, i, s + 5), hs(k, i, s + 9)
class Obra:
    """Junta as peças por material. Cada parede ou telhado é uma função só: o detalhe de cada pedra vai para a textura."""
    def __init__(s, sem=1, res=.034, lama=.35, musgo=.18, alvo={}): s.gs = {}; s.r = np.random.default_rng(sem); s.res = res; s.lama = lama; s.musgo = musgo; s.toms = {}; s.alvo = alvo; s.copa = Copa(sem); s.T = np.eye(4); s.sem = sem
    def g(s, mat, cor=None, dir=None, ch='', **k):
        n = mat + ch
        if n not in s.gs:
            a = dict(pedra=dict(gasto=.9, sujo=.8, musgo=s.musgo), telha=dict(gasto=.8, sujo=.7, dir=(0, .4, 1), musgo=s.musgo), madeira=dict(gasto=.8, sujo=.8), reboco=dict(gasto=.4, sujo=.8), ferro=dict(gasto=1., sujo=.8), ouro=dict(gasto=1., sujo=.8), pano=dict(sujo=.8, dir=(0, 0, 1)), luz=dict(sujo=0), casca=dict(sujo=.8, musgo=.2, dir=(.1, .05, 1)), planta=dict(sujo=.5), cristal=dict(sujo=.1, dir=(.1, .1, 1))).get(mat, {}); a.update(k); base = dict(pedra=PED, reboco=REB, madeira=MAD, telha=TEL, ferro=FER, ouro=OURO, luz='#ffa444', pano='#5a1d17', casca='#4a3d31', palha=PALHA, terra='#4a3827', neve='#c4ccd6', cristal='#7fa6b8', planta='#4a5a2a', osso='#9c8b70', couro='#5a3a22').get(mat, PED); q = G(mat, cor or base, k=a.pop('k', 0), res=a.pop('res', s.res), dec=a.pop('dec', .12), **a)
            if mat not in ('luz',): q.lama = s.lama
            if dir is not None: q.dir = dir
            q.alvo = s.alvo.get(n, s.alvo.get(mat, 0)); s.gs[n] = q
        return s.gs[n]
    def mad(s, d): d = np.abs(np.array(d, float)); e = int(d.argmax()); return s.g('madeira', ch='xyz'[e], dir=np.eye(3)[e] + (.02, .03, .01))
    def m(s, p): return s.T[:3, :3] @ np.array(p, float) + s.T[:3, 3]
    def caixa(s, c, h, mat='pedra', cor=None, R=None, ar=.015, torto=0., **k):
        h = np.array(h, float); R = np.eye(3) if R is None else R; R = R @ rot(*s.r.normal(0, torto, 3)) if torto else R; g = s.mad(R @ (h * (h == h.max()))) if mat == 'madeira' else s.g(mat); g.caixa(s.m(c), h, min(ar, h.min() * .7), R=s.T[:3, :3] @ R, cor=s.cc(g.cor if cor is None else cor, .08), **k); return s
    def cc(s, c, v=.08): return np.clip(H(c, s.r.uniform(1 - v, 1 + v)), 0, 1)
    def viga(s, a, b, e, mat='madeira', cor=None, e2=None, ar=.02): a, b = np.array(a, float), np.array(b, float); d = b - a; R = np.array(Vector(d).to_track_quat('Z', 'Y').to_matrix()); return s.caixa((a + b) / 2, (e / 2, (e2 or e) / 2, np.linalg.norm(d) / 2), mat, cor, R=R, ar=ar, torto=.35 if mat == 'madeira' else 0)
    def cap(s, a, b, r1, r2=None, mat='madeira', cor=None): a, b = s.m(a), s.m(b); g = s.mad(b - a) if mat == 'madeira' else s.g(mat); g.cap(a, b, r1, r2, cor=s.cc(g.cor if cor is None else cor)); return s
    def cil(s, a, b, r1, r2, mat='pedra', cor=None, oco=0.):
        a, b = s.m(a), s.m(b); L = np.linalg.norm(b - a); u = (b - a) / L; g = s.mad(u) if mat == 'madeira' else s.g(mat); e = min(.02, r1 * .3)
        def d(P): q = P - a; t = q @ u; r = np.linalg.norm(q - t[:, None] * u, axis=1); x = r - (r1 + (r2 - r1) * np.clip(t / L, 0, 1)); x = np.maximum(x, oco - r) if oco else x; y = np.maximum(-t, t - L); return np.maximum(np.maximum(x, y), (x + y + e) * .7)
        m = max(r1, r2); g._add(d, (np.minimum(a, b) - m, np.maximum(a, b) + m), s.cc(g.cor if cor is None else cor), 'raiz', False); return s
    def torno(s, perfil, c=(0, 0, 0), mat='pedra', cor=None, n=0, k_=0.):   # perfil [(raio, z)], sólido
        g = s.g(mat); c = s.m(c); pr = np.array(perfil, float); seg = list(zip(pr[:-1], pr[1:]))
        poly = np.vstack(((0, pr[0, 1]), pr, (0, pr[-1, 1])))
        def d(P):
            q = P - c; r = np.hypot(q[:, 0], q[:, 1]); z = q[:, 2]; D = np.full(len(P), 1e9); I = np.zeros(len(P), bool)
            if n: r = r + k_ * np.abs(np.cos(np.arctan2(q[:, 1], q[:, 0]) * n / 2)) ** .5
            for i in range(len(poly)):
                a, b = poly[i], poly[(i + 1) % len(poly)]; e = b - a; wx, wz = r - a[0], z - a[1]; t = np.clip((wx * e[0] + wz * e[1]) / (e @ e + 1e-12), 0, 1); 
                if 0 < i < len(poly) - 1 or i == 0 or i == len(poly) - 2: D = np.minimum(D, np.hypot(wx - e[0] * t, wz - e[1] * t)) if i != len(poly) - 1 else D
                I ^= ((a[1] > z) != (b[1] > z)) & (r < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
            return np.where(I, -D, D)
        R0 = pr[:, 0].max(); g._add(d, (c + (-R0, -R0, pr[:, 1].min()), c + (R0, R0, pr[:, 1].max())), s.cc(g.cor if cor is None else cor), 'raiz', False); return s
    def pedra(s, c, r, mat='pedra', cor=None, R=None, n=9, achata=1., q=.35):
        """Pedra partida: esfera cortada por planos."""
        g = s.g(mat); c = s.m(c); r = np.array(r if hasattr(r, '__len__') else (r, r, r), float); R = rot(*s.r.uniform(-40, 40, 3) * (1, 1, 4)) if R is None else R; N_ = s.r.normal(0, 1, (n, 3)); N_ /= np.linalg.norm(N_, axis=1)[:, None]; D_ = s.r.uniform(1 - q, .96, n); sm = int(s.r.integers(999)); mr = r.min()
        def d(P): x = ((P - c) @ R) / r; a = np.linalg.norm(x, axis=1) - 1; return np.maximum(a, (x @ N_.T - D_).max(1)) * mr * .9 + mr * .10 * ruido(P * (1.6 / mr) + sm, 5) + mr * .03 * ruido(P * (6 / mr) + sm, 6)
        g._add(d, (c - r.max() * 1.1, c + r.max() * 1.1), s.cc(g.cor if cor is None else cor, .12), 'raiz', False); return s
    def cristal(s, a, b, r, cor=None, mat='cristal', ch='', n=6, ponta=.3):
        g = s.g(mat, ch=ch); a, b = s.m(a), s.m(b); L = np.linalg.norm(b - a); R = np.array(Vector(b - a).to_track_quat('Z', 'Y').to_matrix()); f0 = s.r.uniform(0, 6); an = f0 + np.arange(n) * T2 / n + s.r.uniform(-.15, .15, n); U = np.column_stack((np.cos(an), np.sin(an))); rr = r * s.r.uniform(.8, 1.05, n); inc = s.r.uniform(.7, 1.3, n)
        def d(P): q = (P - a) @ R; x = q[:, :2] @ U.T - rr * (.75 + .25 * np.clip(q[:, 2:3] / (L * .6), 0, 1)); t = (q[:, 2:3] - L * (1 - ponta)) / (L * ponta); return np.maximum(np.maximum(x.max(1), (x + rr * np.maximum(t, 0) * inc).max(1) * .8), -q[:, 2] - .05)
        g._add(d, (np.minimum(a, b) - r * 1.2, np.maximum(a, b) + r * 1.2), s.cc(g.cor if cor is None else cor, .1), 'raiz', False); return s
    # ---- superfícies
    def _tom(s, g, f, bb): L = s.toms.setdefault(id(g), []); L.append((f, bb)); g.tom = lambda P, L=L: _tons(P, L)
    def parede(s, x0, x1, y0, y1, z0, z1, cor=PED, w=.52, a=.27, torto=.022, quina=True, mat='pedra', junta=.030, fura=None, topo=None):
        """Sólido de alvenaria com pedras irregulares, juntas fundas, cantos reforçados."""
        g = s.g(mat); sm = s.r.uniform(0, 99); M = np.linalg.inv(s.T); c = np.array(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)); h = np.array((x1 - x0, y1 - y0, z1 - z0)) / 2
        def uvz(q): fx = np.abs(q[:, 0]) - h[0] > np.abs(q[:, 1]) - h[1]; return np.where(fx, q[:, 1] + 31.7 * np.sign(q[:, 0]), q[:, 0] + 11.3 * np.sign(q[:, 1])), q[:, 2] + c[2] + 50
        def d(P):
            q = P @ M[:3, :3].T + M[:3, 3] - c; u, z = uvz(q); j, h1, h2 = bloco_uv(u, z, w, a, sm); des = torto * 2 * (h1 - .5) - junta * sst(.030, .0, j) - .012 * sst(.07, .02, j) + .010 * ruido(P * 5, 9) + .06 * -sst(.93, .97, h2)
            if quina: cq = np.minimum(h[0] - np.abs(q[:, 0]), h[1] - np.abs(q[:, 1])); i = np.floor(z / (a * 1.5)); gr = sst(.24, .22, np.maximum(h[0] - np.abs(q[:, 0]), h[1] - np.abs(q[:, 1])) - .14 * (i % 2)); des = des * (1 - gr) + gr * (.045 - .05 * sst(.035, .0, np.minimum(z / (a * 1.5) - i, i + 1 - z / (a * 1.5)) * a * 1.5) + .008 * ruido(P * 9, 4))
            e = np.abs(q) - h - np.column_stack((des, des, 0 * des)); x = np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0)
            if fura is not None: x = np.maximum(x, -fura(P @ M[:3, :3].T + M[:3, 3]))
            if topo is not None: x = np.maximum(x, (q[:, 2] + c[2] - topo(q, h1)) * .7)
            return x * .85
        s._box(g, d, c, h + .12, cor); s._tom(g, lambda P: 1 + .42 * (bloco_uv(*uvz(P @ M[:3, :3].T + M[:3, 3] - c), w, a, sm)[1] - .5), s._bb(c, h + .12)); return s
    def _bb(s, c, h): K = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * h + c; K = K @ s.T[:3, :3].T + s.T[:3, 3]; return K.min(0), K.max(0)
    def _box(s, g, d, c, h, cor): g._add(d, s._bb(c, np.array(h)), s.cc(cor, .04), 'raiz', False)
    def redonda(s, c, r, z0, z1, cor=PED, w=.5, a=.30, r2=None, torto=.022, fura=None, mat='pedra', junta=.030):
        """Torre: alvenaria em volta."""
        g = s.g(mat); sm = s.r.uniform(0, 99); c = s.m((*c, 0)); r2 = r if r2 is None else r2; n = max(round(T2 * r / w), 4); w_ = T2 * r / n
        def uz(P): q = P - c; return (np.arctan2(q[:, 1], q[:, 0]) / T2 % 1) * T2 * r, q[:, 2] + 50
        def d(P):
            q = P - c; R = np.hypot(q[:, 0], q[:, 1]); u, z = uz(P); j, h1, h2 = bloco_uv(u, z, w_, a, sm); j = np.where((u < .10) | (u > T2 * r - .10), np.minimum(j, 1), j); des = torto * 2 * (h1 - .5) - junta * sst(.03, .0, j) - .012 * sst(.07, .02, j) + .010 * ruido(P * 5, 9) - .05 * sst(.94, .97, h2); x = np.maximum(R - (r + (r2 - r) * np.clip((q[:, 2] - z0) / (z1 - z0), 0, 1)) - des, np.maximum(z0 - q[:, 2], q[:, 2] - z1)); return (np.maximum(x, -fura(P)) if fura else x) * .85
        m = max(r, r2) + .1; g._add(d, (c + (-m, -m, z0), c + (m, m, z1)), s.cc(cor, .04), 'raiz', False); s._tom(g, lambda P: 1 + .42 * (bloco_uv(*uz(P), w_, a, sm)[1] - .5), (c + (-m, -m, z0), c + (m, m, z1))); return s
    def tabuas(s, c, h, R=None, larg=.22, eixo=0, cor=MAD2, esp=.012, vert=2):
        """Painel de tábuas: vão entre tábuas, pontas desiguais. eixo = lado em que as tábuas se repetem; vert = sentido do fio."""
        h = np.array(h, float); R = np.eye(3) if R is None else R; c = s.m(c); R = s.T[:3, :3] @ R; g = s.g('madeira', ch='xyz'[int(np.abs(R[:, vert]).argmax())], dir=np.eye(3)[int(np.abs(R[:, vert]).argmax())] + (.02, .03, .01)); sm = s.r.uniform(0, 99)
        def d(P): q = (P - c) @ R; u = q[:, eixo] / larg; k = np.floor(u); f = np.minimum(u - k, k + 1 - u) * larg; a = hs(k, 1., sm); e = np.abs(q) - h; e[:, vert] += .10 * a * min(1, h[vert]); return np.maximum(e.max(1) - esp * (a - .5) * 2, esp * 1.6 - f - .012 * (h.min() > .02)) * .85 if False else np.maximum(e.max(1) + esp * 1.6 * sst(.016, .0, f) + esp * a, 0 * u - 9) * .85
        K = np.abs(R) @ h; g._add(d, (c - K - .02, c + K + .02), s.cc(cor), 'raiz', False); s._tom(g, lambda P: 1 + .45 * (hs(np.floor(((P - c) @ R)[:, eixo] / larg), 7., sm) - .5), (c - K - .02, c + K + .02)); return s
    def telhado(s, x0, x1, y0, y1, z0, z1, cor=TEL, passo=.30, larg=.26, sobra=.32, eixo='x', cai=.10, meia=0, cume=True, falta=.03):
        """Duas águas de telhas de ardósia, com barriga e beiral arrebitado. eixo = sentido da cumeeira."""
        g = s.g('telha'); g.tinge = 1.; ex = 0 if eixo == 'x' else 1; a0, a1, b0, b1 = (x0, x1, y0, y1) if ex == 0 else (y0, y1, x0, x1); mb = (b0 + b1) / 2; hb = (b1 - b0) / 2; inc = (z1 - z0) / hb; sm = s.r.uniform(0, 99); M = np.linalg.inv(s.T); L = math.hypot(hb, z1 - z0); cs, sn = hb / L, (z1 - z0) / L; Lt = L + sobra; am = (a0 + a1) / 2; ha = (a1 - a0) / 2 + sobra
        def loc(P):
            q = P @ M[:3, :3].T + M[:3, 3]; a = q[:, ex]; b = q[:, 1 - ex] - mb; sd = np.where(b >= 0, 1., -1.); b = np.abs(b); z = z1 - q[:, 2]; v = b * cs + z * sn; w = b * sn - z * cs; return a, v, w, sd, b
        def cel(a, v, sd): x = v / passo; i = np.floor(x); u = a / larg + .5 * (i % 2) + .25 * hs(i, 2., sm); k = np.floor(u); return x - i, i, u - k, hs(k + 77 * sd, i, sm), hs(k + 77 * sd, i, sm + 3)
        def d(P):
            a, v, w, sd, b = loc(P); fv, i, fu, h1, h2 = cel(a, v, sd); bar = -cai * np.cos(np.clip((a - am) / ha, -1, 1) * math.pi / 2) * .8 + .16 * np.clip(v / Lt, 0, 1) ** 3 * (L > 1.2); f = np.minimum(fu, 1 - fu) * larg; top = .030 + .060 * fv + .030 * (h1 - .5) * fv - .038 * sst(.024, .0, f) - .035 * (h2 < falta)
            x = np.maximum(w - bar - top, -(w - bar) - .15); fim = Lt - .05 * h2; return np.maximum(np.maximum(x, v - fim), np.abs(a - am) - ha - .03 * hs(i, 4., sm)) * .8
        e0, e1 = (b0 - sobra - .1, b1 + sobra + .1); zz = (z0 - sobra * inc - .15, z1 + .15); c = np.array((am, (e0 + e1) / 2, (zz[0] + zz[1]) / 2)); h = np.array((ha + .05, (e1 - e0) / 2, (zz[1] - zz[0]) / 2))
        if ex: c = c[[1, 0, 2]]; h = h[[1, 0, 2]]
        s._box(g, d, c, h, cor); s._tom(g, lambda P: (lambda a, v, w, sd, b: (lambda fv, i, fu, h1, h2: (.66 + .62 * h1) * (1 - .55 * sst(.03, .0, np.minimum(fu, 1 - fu) * larg)) * (.52 + .48 * sst(.0, .22, fv)) * (1 + .22 * sst(.8, 1., fv)))(*cel(a, v, sd)))(*loc(P)), s._bb(c, h))
        if cume:
            n = int(2 * ha / .30)
            for i in range(n): t = -ha + (i + .5) * 2 * ha / n; p = [0, 0, z1 + .055 - cai * C(t / ha * math.pi / 2) * .8 * cs]; p[ex] = am + t; p[1 - ex] = mb; q = [0, 0]; h_ = [0, .10, .05]; h_[ex] = ha / n * 1.12; h_[1 - ex] = .11; s.caixa(p, h_, 'telha', H(cor, .85), R=rot(0, s.r.normal(0, 2) + 4, 0) if ex == 0 else rot(s.r.normal(0, 2) + 4), ar=.03)
        # testeiras e caibros
        for t in (a0 - sobra * .92, a1 + sobra * .92):
            for sd in (1, -1): A = [0, 0, z1 - .10]; B = [0, 0, z0 - sobra * inc * .8 - .10]; A[ex] = B[ex] = t; A[1 - ex] = mb; B[1 - ex] = mb + sd * (hb + sobra * .8); s.viga(A, B, .09, e2=.17)
        return s
    def cone(s, c, r, z0, z1, cor=TEL, passo=.28, larg=.26, cone_=1.25):   # telhado de torre
        g = s.g('telha'); g.tinge = 1.; c = s.m((*c, 0)); sm = s.r.uniform(0, 99); H_ = z1 - z0
        def loc(P): q = P - c; R = np.hypot(q[:, 0], q[:, 1]); t = np.clip((z1 - q[:, 2]) / H_, 0, 1); th = np.arctan2(q[:, 1], q[:, 0]); return R, t, th, q[:, 2]
        L = math.hypot(r, H_); cs = H_ / L
        def cel(t, th): x = t * L / passo; i = np.floor(x); n = np.maximum(np.round((i + 1) * passo / L * r * T2 / larg), 5); u = (th / T2 + .5) * n + .5 * (i % 2); k = np.floor(u) % n; return x - i, i, (u - np.floor(u)), hs(k, i, sm), hs(k, i, sm + 3)
        def d(P): R, t, th, z = loc(P); fv, i, fu, h1, h2 = cel(t, th); f = np.minimum(fu, 1 - fu) * larg; w = (R - r * t ** cone_) * cs; top = .02 + .060 * fv + .030 * (h1 - .5) * fv - .038 * sst(.024, .0, f) - .03 * (h2 < .03); return np.maximum(np.maximum(w - top, z0 - .03 * h2 - z), z - z1 - .02) * .7
        bb = (c + (-r - .12, -r - .12, z0 - .05), c + (r + .12, r + .12, z1 + .05)); g._add(d, bb, s.cc(cor, .03), 'raiz', False); s._tom(g, lambda P: (lambda R, t, th, z: (lambda fv, i, fu, h1, h2: (.66 + .62 * h1) * (1 - .55 * sst(.03, .0, np.minimum(fu, 1 - fu) * larg)) * (.52 + .48 * sst(.0, .22, fv)))(*cel(t, th)))(*loc(P)), bb); return s
    def pano(s, c, n, larg, comp, cor='#5a1d17', **k): g = s.g('pano'); pano(g, s.m(c), s.T[:3, :3] @ np.array(n, float), larg, comp, cor=s.cc(cor), **k); return s
    def lona(s, f, bb, cor, listras=None):   # superfície fina definida por função
        g = s.g('pano'); g._add(f, bb, hexa(cor), 'raiz', False)
        if listras: s._tom(g, listras, bb)
        return s
    def pronto(s): return [g for g in s.gs.values() if g.p]
def _tons(P, L):
    t = np.ones(len(P))
    for f, bb in L:
        m = ((P > bb[0] - .01) & (P < bb[1] + .01)).all(1)
        if m.any(): t[m] = f(P[m])
    return t
# ================================================================ peças de casa
def eix(x, y, d, e): return (lambda u, v, z: (x + u, y + d * v, z)) if e == 'x' else (lambda u, v, z: (x + d * v, y + u, z))
def _t(e, a, b, c): return (a, b, c) if e == 'x' else (b, a, c)
def porta(o, x, y, z, l=.52, h=1.10, d=-1, e='x', arco=True, folhas=1):
    p = eix(x, y, d, e); n = 13   # moldura de pedra em arco apontado
    for s in (1, -1):
        for i in range(4): o.caixa(p(s * (l + .13), .06, z + .20 + i * .40 * h / 1.1), _t(e, .13 + .03 * (i % 2), .15, .19 * h / 1.1), 'pedra', PED3, torto=1.)
    if arco:
        R0 = l * 1.9
        for s in (1, -1):
            for i in range(5): a = math.radians(8 + i * 12.5); q = (s * (-R0 + l + .13 + (R0) * C(a)), z + 1.72 * h / 1.1 + R0 * S(a) * .95); o.caixa(p(q[0], .06, q[1]), _t(e, .13, .16, .115), 'pedra', PED3, R=rot(0, -s * math.degrees(a), 0) if e == 'x' else rot(s * math.degrees(a), 0, 0), torto=1.)
        o.caixa(p(0, .08, z + 1.72 * h / 1.1 + R0 * .72), _t(e, .10, .18, .17), 'pedra', PED3)
    else: o.caixa(p(0, .08, z + 2 * h + .10), _t(e, l + .30, .16, .13), 'pedra', PED3)
    o.tabuas(p(0, .02, z + h + .12), _t(e, l, .06, h + .12), larg=l / 2.2, eixo=0 if e == 'x' else 1, cor='#4a3320')
    for zz in (.42, 1.15, 1.80): o.caixa(p(-l * .15, .085, z + zz * h / 1.05), _t(e, l * .8, .018, .035), 'ferro')
    o.g('ferro').toro(o.m(p(l * .62, .12, z + h * .98)), .065, .014, R=rot(90) if e == 'x' else rot(0, 90)); [o.g('ferro').elip(o.m(p(-l * .8 + k * l * .32, .10, z + zz * h / 1.05)), .024) for k in range(5) for zz in (.42, 1.15, 1.80)]; o.caixa(p(0, .26, z - .03), _t(e, l + .22, .26, .08), 'pedra', PED2)
def janela(o, x, y, z, d=-1, e='x', l=.30, h=.44, arco=True, grade=True, venez=False):
    p = eix(x, y, d, e); f = lambda P: 0
    o.caixa(p(0, -.01, z), _t(e, l, .03, h), 'luz', '#ffb050')
    if arco: 
        for s in (1, -1): o.caixa(p(s * l * .72, .035, z + h * .98), _t(e, l * .62, .05, .10), 'pedra', PED3, R=rot(0, -s * 38, 0) if e == 'x' else rot(s * 38, 0, 0))
    for s in (1, -1): o.caixa(p(s * (l + .07), .04, z), _t(e, .075, .09, h + .05), 'pedra' if not venez else 'madeira', PED3 if not venez else MAD)
    o.caixa(p(0, .05, z + h + (.20 if arco else .06)), _t(e, l + (.06 if arco else .16), .10, .075), 'pedra' if not venez else 'madeira', PED3 if not venez else MAD); o.caixa(p(0, .08, z - h - .06), _t(e, l + .17, .14, .06), 'pedra' if not venez else 'madeira', PED3 if not venez else MAD)
    for k in (-.5, 0, .5): o.cap(p(k * l * 1.2, .035, z - h), p(k * l * 1.2, .035, z + h), .014, mat='ferro')
    for k in (-.5, 0, .5): o.cap(p(-l, .035, z + k * h * 1.2), p(l, .035, z + k * h * 1.2), .012, mat='ferro')
    if venez: [o.tabuas(p(s * (l + .30), .07 + .03 * (s > 0), z), _t(e, .17, .025, h), larg=.115, eixo=0 if e == 'x' else 1, cor='#3b3a34') for s in (1, -1)]
def enxaimel(o, x0, x1, y0, y1, z0, z1, v=3, w=2, reb=REB, faces='FTED'):
    o.caixa(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2 - .05, (y1 - y0) / 2 - .05, (z1 - z0) / 2), 'reboco', reb); r = o.r
    for fc in faces:
        e = 'x' if fc in 'FT' else 'y'; a0, a1 = (x0, x1) if e == 'x' else (y0, y1); k = {'F': y0, 'T': y1, 'E': x0, 'D': x1}[fc]; n = v if e == 'x' else w; p = (lambda u, z: (u, k, z)) if e == 'x' else (lambda u, z: (k, u, z)); X = np.linspace(a0, a1, n + 1)
        for z in (z0 + .08, z1 - .08): o.viga(p(a0 - .07, z), p(a1 + .07, z), .17, e2=.17)
        for i, u in enumerate(X): o.viga(p(u, z0), p(u + r.normal(0, .02), z1), .16)
        for i in range(n):
            if i in (0, n - 1) or n < 3: a, b = X[i] + .06, X[i + 1] - .06; q = i % 2; zm = (z0 + z1) / 2; o.viga(p(a if q else b, z0 + .14), p(b if q else a, z1 - .14), .11, e2=.10)
def empena(o, x0, x1, y0, y1, z0, z1, eixo='x', cor=REB, tab=False):
    """Triângulo sob o telhado, com tesoura de madeira."""
    ex = 0 if eixo == 'x' else 1; b0, b1 = (y0, y1) if ex == 0 else (x0, x1); a0, a1 = (x0, x1) if ex == 0 else (y0, y1); mb = (b0 + b1) / 2; hb = (b1 - b0) / 2; z1 = z1 - .20; H_ = z1 - z0; L = math.hypot(hb, H_); g = o.g('reboco'); M = np.linalg.inv(o.T)
    def d(P): q = P @ M[:3, :3].T + M[:3, 3]; b = np.abs(q[:, 1 - ex] - mb); return np.maximum(np.maximum(((b - hb) * H_ + (q[:, 2] - z0) * hb) / L, z0 - q[:, 2]), np.abs(q[:, ex] - (a0 + a1) / 2) - (a1 - a0) / 2 + .06)
    c = np.array(((a0 + a1) / 2, mb, (z0 + z1) / 2)); h = np.array(((a1 - a0) / 2, hb, H_ / 2)); c, h = (c[[1, 0, 2]], h[[1, 0, 2]]) if ex else (c, h); o._box(g, d, c, h, cor)
    for a in (a0, a1):
        p = (lambda b, z: (a, b, z)) if ex == 0 else (lambda b, z: (b, a, z)); o.viga(p(mb - hb, z0), p(mb, z1), .15); o.viga(p(mb + hb, z0), p(mb, z1), .15); o.viga(p(mb, z0), p(mb, z1), .13); o.viga(p(mb - hb * .5, z0 + .05), p(mb, z0 + H_ * .62), .10); o.viga(p(mb + hb * .5, z0 + .05), p(mb, z0 + H_ * .62), .10); o.viga(p(mb - hb, z0 + .06), p(mb + hb, z0 + .06), .16)
def chamine(o, x, y, z0, z1): o.parede(x - .27, x + .27, y - .27, y + .27, z0, z1, PED2, .27, .15, quina=False); o.caixa((x, y, z1), (.36, .36, .07), 'pedra', PED3); o.parede(x - .2, x + .2, y - .2, y + .2, z1, z1 + .22, PED2, .2, .11, quina=False); o.caixa((x, y, z1 + .22), (.12, .12, .03), 'ferro', '#1c1815')
def lampiao(o, x, y, z, e=1.):
    o.caixa((x, y, z), (.055 * e, .055 * e, .085 * e), 'luz', '#ffb050'); o.torno([(.13 * e, .10 * e), (.10 * e, .15 * e), (.03 * e, .24 * e), (.01, .27 * e)], (x, y, z), 'ferro'); o.torno([(.03 * e, -.17 * e), (.10 * e, -.12 * e), (.10 * e, -.095 * e)], (x, y, z), 'ferro'); [o.cap((x + a * .078 * e, y + b * .078 * e, z - .11 * e), (x + a * .078 * e, y + b * .078 * e, z + .12 * e), .012 * e, mat='ferro') for a in (-1, 1) for b in (-1, 1)]; o.g('ferro').toro(o.m((x, y, z + .30 * e)), .03 * e, .008 * e, R=rot(90))
def braco(o, x, y, z, d=-1): o.cap((x, y, z + .45), (x, y + d * .34, z + .45), .02, mat='ferro'); o.cap((x, y, z + .22), (x, y + d * .26, z + .43), .014, mat='ferro'); lampiao(o, x, y + d * .32, z + .10)
def barril(o, x, y, z=0, e=1., deita=None):
    g = o.mad((0, 0, 1)); c = o.m((x, y, z)); H_ = .70 * e; sm = o.r.uniform(0, 9)
    def d(P): q = P - c; t = np.clip(q[:, 2] / H_, 0, 1); R = np.hypot(q[:, 0], q[:, 1]); th = np.arctan2(q[:, 1], q[:, 0]) / T2 * 14; f = np.minimum(th - np.floor(th), np.ceil(th) - th); x = R - (.235 + .075 * np.sin(math.pi * t)) * e + .010 * sst(.09, .0, f); return np.maximum(np.maximum(x, -q[:, 2]), np.where(R < .22 * e, q[:, 2] - H_ + .03 * e, q[:, 2] - H_)) * .85
    g._add(d, (c + (-.33 * e, -.33 * e, 0), c + (.33 * e, .33 * e, H_)), o.cc(MAD2), 'raiz', False)
    for q in (.10, .24, .46, .60): r = (.235 + .075 * S(math.pi * q / .7)) * e; o.cil((x, y, z + (q - .02) * e), (x, y, z + (q + .02) * e), r + .010 * e, r + .010 * e, 'ferro')
def caixote(o, x, y, z=0, e=.32, r=0):
    R = rot(0, 0, r); c = np.array((x, y, z + e)); w = lambda p: c + R @ np.array(p) * e
    o.caixa(c, (e * .88,) * 3, 'madeira', '#4a3622', R=R)
    for s in (1, -1):
        for k in range(4): u = -.66 + .44 * k; o.caixa(w((u, s * .91, 0)), (e * .205, e * .05, e * .95), 'madeira', MAD2, R=R, torto=.8); o.caixa(w((s * .91, u, 0)), (e * .05, e * .205, e * .95), 'madeira', MAD2, R=R, torto=.8)
        for t in (1, -1): o.caixa(w((0, s * .98, t * .86)), (e * 1.02, e * .06, e * .12), 'madeira', MAD, R=R); o.caixa(w((s * .98, 0, t * .86)), (e * .06, e * 1.02, e * .12), 'madeira', MAD, R=R); o.caixa(w((s * .93, t * .93, 0)), (e * .10, e * .10, e * .9), 'madeira', MAD, R=R)
    for k in range(4): o.caixa(w((-.66 + .44 * k, 0, .93)), (e * .20, e * .95, e * .05), 'madeira', MAD2, R=R, torto=.6)
def placa(o, x, y, z, sim, d=-1, cor='#4a3018'):
    o.cap((x, y, z + .62), (x, y + d * 1.02, z + .62), .026, mat='ferro'); o.cap((x, y, z + .30), (x, y + d * .42, z + .61), .016, mat='ferro'); [o.cap((x, y + d * k, z + .61), (x, y + d * k, z + .44), .010, mat='ferro') for k in (.32, .88)]; o.caixa((x, y + d * .6, z + .1), (.035, .36, .34), 'madeira', cor); [o.caixa((x, y + d * .6 + s * .37, z + .1), (.05, .03, .38), 'ferro') for s in (1, -1)]; [o.caixa((x, y + d * .6, z + .1 + s * .35), (.05, .40, .03), 'ferro') for s in (1, -1)]
    for s in (-1, 1):
        for a, b, w in sim: o.viga((x + s * .05, y + d * (.6 + a[0]), z + .1 + a[1]), (x + s * .05, y + d * (.6 + b[0]), z + .1 + b[1]), w, 'ouro', e2=.03)
def era(o, x, y, z, larg, alt, n=(0, -1, 0), q=9, cor=(.40, .45, .22)):   # hera subindo na parede
    n = np.array(n, float); u = np.cross((0, 0, 1.), n)
    for i in range(q): t = o.r.uniform(0, 1); p = np.array((x, y, z)) + u * o.r.normal(0, .5) * larg * (1 - .5 * t) + np.array((0, 0, 1.)) * t * alt + n * .07; T = .34 * o.r.uniform(.8, 1.3) * (1 - .3 * t); a = o.r.uniform(-.5, .5); o.copa.cartao('hera', p, (u * C(a) + np.array((0, 0, S(a)))) * T, (np.array((0, 0, C(a))) - u * S(a)) * T, np.array(cor) * o.r.uniform(.7, 1.3), n + (0, 0, .6), .2)
def quadra(o, x0, x1, y0, y1, z0, z1): o.parede(x0, x1, y0, y1, z0, z1, PED2, .6, .3, quina=False)
def contraforte(o, x, y, h, d=(0, -1), l=.24, p=.42):   # pilastra inclinada de pedra
    for i, (f, z0, z1) in enumerate(((1., -.4, h * .45), (.68, h * .45, h * .78), (.4, h * .78, h))): e = p * f; o.parede(x - (l if d[0] == 0 else 0) + min(0, d[0] * e), x + (l if d[0] == 0 else 0) + max(0, d[0] * e), y - (l if d[1] == 0 else 0) + min(0, d[1] * e), y + (l if d[1] == 0 else 0) + max(0, d[1] * e), z0, z1, PED3, .4, .24, quina=False); c = (x + d[0] * e * .55, y + d[1] * e * .55, z1); o.caixa(c, (l + .05 if d[0] == 0 else e * .6, l + .05 if d[1] == 0 else e * .6, .045), 'pedra', PED2, R=rot(d[1] * -14 * -1 if d[0] == 0 else 0, 0 if d[0] == 0 else d[0] * 14, 0))
def flecha(o, x, y, z, e=1.): o.torno([(.05 * e, 0), (.03 * e, .15 * e), (.075 * e, .22 * e), (.03 * e, .29 * e), (.022 * e, .55 * e), (.002, .80 * e)], (x, y, z), 'ferro')
def casa(o, larg=4.4, prof=3.6, and_=2, tel=TEL, reb=REB, jl=True):
    w, p = larg / 2, prof / 2; quadra(o, -w - .08, w + .08, -p - .08, p + .08, -.4, .45); o.parede(-w, w, -p, p, .45, 2.35, PED); porta(o, -w * .42, -p, .1); janela(o, w * .45, -p, 1.42); janela(o, w, .2, 1.45, 1, 'y'); janela(o, -w, -.2, 1.45, -1, 'y'); z = 2.35; [contraforte(o, x, -p, 1.9) for x in ((w - .25), )]
    if and_ > 1:
        b = .28; enxaimel(o, -w - b, w + b, -p - b, p + b, 2.42, 4.4, 4, 3, reb)
        for x in np.linspace(-w, w, 6): o.viga((x, -p - b - .10, 2.33), (x, -p + .1, 2.33), .15); o.viga((x, -p + .02, 1.95), (x, -p - b, 2.28), .09)
        [janela(o, x, -p - b - .02, 3.42, h=.40, arco=False, venez=True) for x in (-w * .5, w * .5)]; janela(o, w + b + .02, .55, 3.42, 1, 'y', h=.4, arco=False); janela(o, -w - b - .02, -.55, 3.42, -1, 'y', h=.4, arco=False); z = 4.4; w += b; p += b
    empena(o, -w, w, -p, p, z, z + p * 1.02, 'x', reb); o.telhado(-w, w, -p, p, z, z + p * 1.05, tel); chamine(o, w * .55, p * .45, z + .2, z + p * 1.05 + .62); braco(o, -larg * .21 + .92, -prof / 2, 1.75); barril(o, larg / 2 - .75, -prof / 2 - .38, 0, .9); flecha(o, -w - .28, 0, z + p * 1.05); era(o, larg / 2, .9, .2, 1.3, 2.4, (1, 0, 0), 12); era(o, -larg / 2 + .2, -prof / 2, .1, .5, 1.8, (0, -1, 0), 5); return w, p, z
def casa_a(o): casa(o)
def casa_b(o): casa(o, 5.2, 3.8, 2, reb='#86725a')
def casa_c(o): casa(o, 4.0, 3.4, 1, reb='#9a8a70')
def torrinha(o, x, y, r, z1, zt): o.redonda((x, y), r * 1.1, -.4, .5, PED2, .42); o.redonda((x, y), r, .5, z1); o.cil((x, y, z1 - .12), (x, y, z1 + .06), r * 1.10, r * 1.20, 'pedra', PED3); [o.caixa((x + C(a) * r * 1.03, y + S(a) * r * 1.03, z1 - .22), (.09, .10, .13), 'pedra', PED3, R=rot(0, 0, math.degrees(a))) for a in np.arange(12) * T2 / 12]; o.cone((x, y), r * 1.36, z1, zt); flecha(o, x, y, zt - .12)
def casa_torre(o): casa(o, 4.6, 4.0, 2); torrinha(o, 2.3, -1.9, .98, 5.35, 7.85); janela(o, 2.3, -2.86, 3.6, l=.2); janela(o, 2.3, -2.86, 1.6, l=.2)
def prefeitura(o):
    casa(o, 6.6, 4.8, 2); o.caixa((0, -2.75, 3.4), (1.2, .55, 1.9), 'reboco'); enxaimel(o, -1.25, 1.25, -3.3, -2.3, 2.4, 5.4, 2, 1); empena(o, -1.25, 1.25, -3.3, -1.4, 5.4, 7.0, 'y'); o.telhado(-1.25, 1.25, -3.3, -.4, 5.4, 7.0, sobra=.28, eixo='y'); janela(o, 0, -3.32, 4.2, l=.42, h=.62)
    for x in (-1.12, 1.12): o.cil((x, -3.16, .30), (x, -3.16, 2.20), .17, .15, 'pedra', PED3); o.caixa((x, -3.16, .12), (.24, .24, .20), 'pedra', PED2); o.caixa((x, -3.16, 2.26), (.23, .23, .09), 'pedra', PED3)
    [o.pano((x, -2.84, 4.15), (0, -1, 0), .36, 1.7, '#6a1f18', dobras=.03, nd=3, raio=9., rasgo=.2, t=.010, sem=2) for x in (-2.6, 2.6)]; [contraforte(o, x, y, 2.1, d) for x, y, d in ((3.3, -1.6, (1, 0)), (-3.3, -1.6, (-1, 0)), (3.3, 1.6, (1, 0)), (-3.3, 1.6, (-1, 0)))]; [o.caixa((0, -2.75 - .28 * i, .16 - .14 * i), (1.35 + .1 * i, .30, .09), 'pedra', PED2, ar=.03) for i in range(3)]
def telheiro(o, w, p, h, inc=.82, chao=True, piso='pedra'):
    if chao: o.parede(-w - .3, w + .3, -p - .3, p + .3, -.25, .12, PED2, .6, .3, quina=False) if piso == 'pedra' else (o.caixa((0, 0, -.06), (w + .3, p + .3, .14), 'terra', '#5a452e'), [o.tabuas((0, 0, .07), (w + .28, p + .28, .035), larg=.27, eixo=0, vert=1)])
    for x in (-w, w):
        for y in (-p, p): o.caixa((x, y, .18), (.21, .21, .20), 'pedra', PED3); o.viga((x, y, .2), (x, y, h), .23); sx = np.sign(x); sy = np.sign(y); o.viga((x, y, h - .8), (x - .65 * sx, y, h - .06), .12); o.viga((x, y, h - .8), (x, y - .65 * sy, h - .06), .12)
    for y in (-p, p): o.viga((-w - .2, y, h), (w + .2, y, h), .2)
    for x in (-w, w): o.viga((x, -p - .15, h - .02), (x, p + .15, h - .02), .18)
    empena(o, -w, w, -p, p, h, h + p * .8, 'x', '#6f5c44'); o.telhado(-w, w, -p, p, h + .05, h + p * inc, sobra=.38)
    era(o, -w, -p - .1, .2, .35, 2.2, (0, -1, 0), 5)
def fogo(o, x, y, z, e=1.):
    for i in range(16): a = o.r.uniform(0, T2); R = abs(o.r.normal(0, .16)) * e; o.pedra((x + C(a) * R, y + S(a) * R, z + .02), (.06 * e, .055 * e, .05 * e), 'luz', ('#ff5a14', '#ff8a2a', '#e03a0c')[i % 3])
def forja(o):
    telheiro(o, 2.7, 2.0, 2.9); o.parede(.6, 2.5, .4, 2.0, .1, 1.2, PED, .42, .22); o.caixa((1.55, 1.2, 1.22), (1.02, .86, .06), 'pedra', PED2); o.caixa((1.55, .95, 1.28), (.62, .42, .05), 'ferro', '#241d18'); fogo(o, 1.55, .95, 1.32, 1.7); o.parede(1.05, 2.05, 1.35, 2.0, 1.2, 2.5, PED, .36, .2); [o.viga((1.55 + s * .75, 1.3, 1.95), (1.55 + s * .45, 1.55, 2.7), .10, 'pedra', PED3) for s in (1, -1)]; chamine(o, 1.55, 1.7, 2.3, 5.3)
    o.cil((-.7, -.4, .1), (-.7, -.4, .62), .27, .24, 'madeira', MAD2); [o.cil((-.7, -.4, z), (-.7, -.4, z + .05), .275, .272, 'ferro') for z in (.2, .5)]; b = o.g('ferro', ch='b', cor='#5c5a5a'); b.caixa((-.7, -.4, .68), (.22, .13, .06), .02); b.caixa((-.7, -.4, .78), (.12, .09, .08), .03); b.caixa((-.62, -.4, .90), (.36, .13, .075), .02); b.cap((-.95, -.4, .90), (-1.36, -.4, .925), .085, .012, amassa=(1, .9, .7)); o.caixa((-.58, -.42, .985), (.26, .025, .012), 'luz', '#ff7a24')
    barril(o, -2.1, 1.3, .1); caixote(o, -1.3, 1.5, .12, .32, 14); [o.viga((-2.4 + .22 * i, 1.94, .4), (-2.4 + .22 * i, 1.94, 1.7), .04, 'ferro', '#6b6966') for i in range(5)]; [o.cap((-2.4 + .22 * i, 1.94, 1.62), (-2.4 + .22 * i + .10 * (i % 2), 1.94, 1.86), .05, .03, 'ferro', '#6b6966') for i in range(5)]; o.caixa((-2.0, 1.97, 1.1), (.65, .05, .07), 'madeira'); placa(o, 2.75, -2.0, 1.9, [((-.16, -.18), (.12, .12), .07), ((.0, .20), (.22, .02), .13)]); braco(o, -2.7, -2.12, 1.9); o.cil((.1, -1.4, .1), (.1, -1.4, .55), .34, .37, 'madeira'); o.cil((.1, -1.4, .50), (.1, -1.4, .53), .31, .31, 'ferro', '#1b2226')
def fornalha(o):
    quadra(o, -2.2, 2.2, -2.0, 2.0, -.3, .14); f = lambda P: np.maximum(np.abs(P[:, 0]) - .36 + np.maximum(P[:, 2] - .75, 0) * .9, np.maximum(P[:, 1] + .5, np.abs(P[:, 2] - .65) - .52)); o.redonda((0, .2), 1.38, .1, 3.45, '#6b4a3a', .34, .19, .74, fura=f); o.caixa((0, -.72, .5), (.38, .10, .36), 'luz', '#ff6a1c'); [o.cil((0, .2, z), (0, .2, z + .10), r, r - .02, 'ferro') for z, r in ((1.25, 1.21), (2.45, .98))]; o.cil((0, .2, 3.42), (0, .2, 3.72), .84, .92, 'pedra', PED3, oco=.62); o.cil((0, .2, 3.45), (0, .2, 3.62), .63, .63, 'luz', '#ff5a14')
    for s in (1, -1): o.parede(s * .52 - .14, s * .52 + .14, -1.42, -.95, .1, 1.12, PED3, .28, .2, quina=False)
    for i in range(7): a = math.radians(12 + 26 * i); o.caixa((C(a) * .55, -1.18, 1.05 + S(a) * .38), (.13, .24, .10), 'pedra', PED3, R=rot(0, 90 - math.degrees(a), 0))
    for i in range(9): o.pedra((1.55 + .25 * (i % 3) - .2, -1.2 + .24 * (i // 3), .22), (.17, .16, .14), 'pedra', '#5c4a3c'); 
    for i in range(6): o.pedra((1.5 + .25 * (i % 3) - .2, -1.15 + .24 * (i // 3), .37), (.10, .09, .08), 'ouro', '#a8602c')
    [o.caixa((-1.65, -1.2 + .22 * i, .19 + .10 * k), (.30, .085, .045), 'ouro', '#9a5a30', R=rot(0, 0, 0)) for i in range(3) for k in range(2)]; o.viga((-1.9, 1.2, 0), (-1.9, 1.2, 2.75), .15); placa(o, -1.9, 1.2, 2.0, [((-.18, -.1), (.18, -.1), .13), ((-.10, .08), (.10, .08), .13)], 1)
def serraria(o):
    telheiro(o, 2.7, 1.6, 2.8, piso='mad'); 
    for x in (-1.3, .9): [o.viga((x, -.3 + s * .32, .1), (x, -.3 - s * .10, 1.0), .11) for s in (1, -1)]; o.viga((x, -.75, .85), (x, .15, .85), .13)
    o.cil((-1.95, -.3, 1.15), (1.5, -.3, 1.15), .27, .25, 'casca', '#5a4632'); [o.cil((x0, -.3, 1.15), (x1, -.3, 1.15), .235, .235, 'palha', '#a07c4e') for x0, x1 in ((-1.97, -1.9), (1.45, 1.52))]; f = o.g('ferro', ch='b', cor='#77736e')
    def serra(P): q = P - (.1, -.3, 1.15); r = np.hypot(q[:, 1], q[:, 2]); t = np.arctan2(q[:, 2], q[:, 1]) / T2 * 22; return np.maximum(np.abs(q[:, 0]) - .012, r - .70 - .08 * (t - np.floor(t))) * .8
    f._add(serra, ((.07, -1.12, .33), (.13, .52, 1.97)), None, 'raiz', False); o.cil((-.02, -.3, 1.15), (.22, -.3, 1.15), .12, .12, 'ferro'); o.cap((-.2, .35, .3), (.35, .35, .3), .16, mat='ferro')
    [o.caixa((1.9, .9 - .28 * (i % 3), .16 + .10 * (i // 3)), (.88, .125, .040), 'madeira', '#7d6140', torto=1.2) for i in range(12)]
    for i in range(3): y, z = .7 + .5 * (i % 2) - .25 * (i // 2), .34 + .42 * (i // 2); o.cil((-2.45, y, z), (-.65, y, z), .23, .21, 'casca', '#5a4632'); o.cil((-2.47, y, z), (-.63, y, z), .185, .18, 'palha', '#a07c4e')
    placa(o, 2.75, -1.6, 1.8, [((-.2, -.16), (.2, .16), .10), ((-.2, .16), (.2, -.16), .10)]); braco(o, -2.7, -1.72, 1.8)
def pele_(o, x, y, z, e, cor):   # couro esticado
    g = o.g('couro'); c = np.array((x, y, z)); 
    def d(P): q = (P - c) / e; a = np.abs(q[:, 0]); h = q[:, 2]; w = .30 + .10 * np.cos(h * 7) + .12 * sst(.35, .6, np.abs(h)); return np.maximum(np.maximum(np.abs(q[:, 1] - .03 * np.sin(q[:, 0] * 9 + h * 4)) - .012, a - w), np.abs(h) - .62 + .10 * np.cos(a * 9)) * e * .6
    g._add(d, (c - (.5 * e, .08, .7 * e), c + (.5 * e, .08, .7 * e)), o.cc(cor), 'raiz', False)
def curtume(o):
    telheiro(o, 2.4, 1.6, 2.7, piso='mad')
    for x, c in ((-1.5, '#7a5230'), (0, '#5a3a22'), (1.5, '#8d6f4c')):
        [o.cap((x + s * .60, -.92, .05), (x + s * .52, -.82, 2.0), .05) for s in (-1, 1)]; [o.cap((x - .66, -.86, zz), (x + .66, -.86, zz), .045) for zz in (1.92, .35)]; pele_(o, x, -.86, 1.13, 1.12, c); [o.cap((x + s * .30, -.86, 1.13 + t * .60), (x + s * .52, -.86, 1.13 + t * .74), .012, mat='couro') for s in (1, -1) for t in (1, -1)]
    for x in (-1.2, .3): o.cil((x, .7, .1), (x, .7, .75), .52, .60, 'madeira', MAD2); [o.cil((x, .7, zz), (x, .7, zz + .05), .55 + zz * .06, .55 + zz * .06, 'ferro') for zz in (.22, .60)]; o.cil((x, .7, .70), (x, .7, .765), .53, .53, 'terra', '#4a2412')
    [o.cil((1.6, .5 + .32 * i, .27), (2.3, .5 + .32 * i, .27), .15, .15, 'couro', ('#7a5230', '#5a3a22', '#8d6f4c')[i]) for i in range(3)]; placa(o, 2.45, -1.6, 1.8, [((-.16, .16), (.16, .16), .10), ((0, .16), (0, -.2), .22)]); braco(o, -2.4, -1.72, 1.8)
def tear(o):
    telheiro(o, 2.3, 1.6, 2.7, piso='mad'); [o.viga((x, y, .1), (x, y, 1.9), .13) for x in (-1.4, .4) for y in (-.6, .3)]; [o.viga((-1.5, y, z), (.5, y, z), .12) for y, z in ((-.6, .8), (-.6, 1.85), (.3, 1.85), (.3, .8))]; [o.cap((-1.25 + i * .1, -.6, .85), (-1.25 + i * .1, .3, 1.8), .012, mat='palha', cor='#a89a80') for i in range(16)]; o.cil((-1.4, -.6, .95), (.4, -.6, .95), .09, .09, 'madeira'); o.pano((-.5, -.70, 1.0), (0, -1, 0), .78, .85, '#6a2430', dobras=.03, nd=5, raio=9., rasgo=.05, t=.012)
    for i, c in enumerate(('#6a2430', '#80602a', '#2f4a5a', '#48552e', '#94866c', '#4a3050')): x, z = 1.0 + .42 * (i % 3), .28 + .3 * (i // 3); o.g('pano').cap((x, .85, z), (x, 1.35, z), .15, cor=o.cc(c))
    o.cap((1.4, -.5, .1), (1.4, -.5, 1.1), .03); o.cap((1.4, -.5, .25), (1.7, -.35, .1), .025); o.cap((1.4, -.5, .25), (1.15, -.3, .1), .025); [o.cap((1.4, -.5, .85), (1.4 + C(a) * .42, -.5, .85 + S(a) * .42), .016) for a in np.arange(8) * T2 / 8]; o.mad((1, 0, 0)).toro((1.4, -.5, .85), .43, .028, R=rot(90)); o.g('palha').elip((1.4, -.35, 1.15), (.11, .11, .16), cor=hexa('#a89a80')); placa(o, 2.35, -1.6, 1.8, [((-.18, .12), (.18, .12), .07), ((-.18, 0), (.18, 0), .07), ((-.18, -.12), (.18, -.12), .07)]); braco(o, -2.3, -1.72, 1.8)
def cantaria(o):
    telheiro(o, 2.3, 1.7, 2.7); r = o.r; B = lambda c, h, **k: Z.bloco(o.g('pedra'), c, h, r, **k); B((-.6, -.2, .62), (.6, .5, .5), cor=hexa(PED3)); o.pedra((-.6, -.2, 1.35), (.36, .32, .34), 'pedra', '#988b78', n=7); [B((1.5 + .02 * i, .8 - .5 * (i % 3), .27 + .3 * (i // 3)), (.42, .22, .14), cor=H(PED3, r.uniform(.85, 1.1))) for i in range(9)]; o.torno([(.36, .1), (.36, .24), (.28, .30), (.24, .36), (.21, 1.25), (.27, 1.32), (.34, 1.44), (.34, 1.55)], (-1.8, 1.1, 0), 'pedra', '#988b78', n=14, k_=.02); [o.pedra((.4 + .3 * i, -1.3 + r.normal(0, .1), .2), (.20, .18, .15), 'pedra') for i in range(3)]; [o.pedra((r.uniform(-1.6, .6), r.uniform(-1.2, .8), .13), r.uniform(.03, .07), 'pedra', PED3) for _ in range(14)]
    o.cap((-.05, -.75, 1.0), (-.05, -.2, 1.16), .022); o.caixa((-.05, -.18, 1.17), (.06, .13, .06), 'ferro'); placa(o, 2.35, -1.7, 1.8, [((-.18, -.12), (.18, -.12), .16), ((-.1, .08), (.1, .08), .16)]); braco(o, -2.3, -1.82, 1.8)
def mercado(o):
    quadra(o, -5, 5, -3.6, 3.6, -.35, .16); w, p, h = 4.4, 3.0, 3.6
    for x in (-w, -w / 3, w / 3, w):
        for y in (-p, p): o.parede(x - .33, x + .33, y - .33, y + .33, .1, .8, PED3, .4, .24, quina=False); o.torno([(.27, .8), (.24, .9), (.20, .98), (.18, h - .55), (.23, h - .5), (.30, h - .32), (.31, h - .2)], (x, y, 0), 'pedra', PED3, n=10, k_=.015); [o.viga((x, y, h - .75), (x + s * .75, y, h - .05), .13) for s in (1, -1) if abs(x + s * .75) < w + .1]
    for y in (-p, p): o.viga((-w - .4, y, h + .02), (w + .4, y, h + .02), .28)
    for x in (-w, w): o.viga((x, -p - .2, h), (x, p + .2, h), .26)
    empena(o, -w, w, -p, p, h + .1, h + 2.6, 'x'); o.telhado(-w, w, -p, p, h + .2, h + 2.7, sobra=.5, passo=.34, larg=.30); C3 = (('#6e2418', '#8a5a1e'), ('#4d6a78', '#5b4a78'), ('#5a3a22', '#5f5a55'))
    for i, x in enumerate((-2.9, 0, 2.9)):
        o.tabuas((x, -.6, .80), (1.0, .45, .04), larg=.22, eixo=1, vert=0); [o.viga((x + a, -.6 + b, .1), (x + a, -.6 + b, .78), .1) for a in (-.85, .85) for b in (-.35, .35)]; o.pano((x, -1.07, .80), (0, -1, 0), .9, .5, ('#5a1d17', '#24424a', '#5a4420')[i], dobras=.03, nd=6, raio=9., rasgo=.15, t=.010, sem=i)
        for k in range(12): c = (x - .75 + .28 * (k % 6), -.78 + .32 * (k // 6), .91); o.pedra(c, .09, ('planta', 'cristal', 'couro')[i], C3[i][k % 2])
    barril(o, 3.9, 2.2, .1); caixote(o, -3.6, 2.1, .14, .4, 10); caixote(o, -3.55, 2.1, .94, .28, 30); caixote(o, -2.7, 2.2, .14, .33, -8); [o.pano((x, -p - .24, h - .05), (0, -1, 0), .46, 1.6, '#6a1f18', dobras=.035, nd=3, raio=9., rasgo=.2, t=.012, sem=3) for x in (-w * .66, w * .66)]; [braco(o, x, -p - .3, h - 1.4) for x in (-w / 3, w / 3)]
def banco(o):
    quadra(o, -2.8, 2.8, -2.2, 2.2, -.4, .6); o.parede(-2.6, 2.6, -2.0, 2.0, .6, 3.55, PED3, .62, .32); [o.caixa((0, 0, z), (2.74, 2.14, .08), 'pedra', PED) for z in (.65, 3.5, 3.76)]
    for x in (-2.1, -1.0, 1.0, 2.1): o.caixa((x, -2.35, .72), (.27, .27, .12), 'pedra', PED); o.torno([(.24, .82), (.24, .90), (.19, .97), (.165, 3.05), (.20, 3.1), (.27, 3.28)], (x, -2.35, 0), 'pedra', PED3, n=12, k_=.018); o.caixa((x, -2.35, 3.36), (.28, .28, .09), 'pedra', PED)
    o.caixa((0, -2.3, 3.62), (2.8, .5, .15), 'pedra', PED3); empena(o, -2.75, 2.75, -2.7, 2.1, 3.84, 5.2, 'y', '#8a7c68'); o.telhado(-2.75, 2.75, -2.6, 2.0, 3.84, 5.25, sobra=.25, eixo='y'); porta(o, 0, -2.0, .6, .62, 1.05); [o.caixa((0, -2.6 - .3 * i, .42 - .2 * i), (1.3 + .1 * i, .3, .11), 'pedra', PED2, ar=.03) for i in range(3)]; o.g('ouro').toro((0, -2.80, 4.35), .30, .05, R=rot(90)); o.g('ouro').elip((0, -2.80, 4.35), (.17, .05, .17)); [lampiao(o, x, -2.72, 2.2) for x in (-1.0, 1.0)]; [janela(o, s * 2.6, 0, 2.1, s, 'y', l=.26, h=.5) for s in (1, -1)]; era(o, 2.62, 1.3, .3, 1., 2.6, (1, 0, 0), 9)
def estabulo(o):
    telheiro(o, 3.1, 1.9, 2.8, piso='mad'); r = o.r
    for x in (-3.1, -1.03, 1.03, 3.1): [o.viga((x, -1.8, z), (x, 1.8, z + r.normal(0, .02)), .11) for z in (.5, .95, 1.4)]; o.viga((x, -1.8, 0), (x, -1.8, 1.6), .17)
    o.tabuas((0, 1.88, .82), (3.05, .04, .72), larg=.24); g = o.g('palha'); [g.cil if False else o.cil((-2.6, .9 - .78 * i, .46), (-1.7, .9 - .78 * i, .46), .36, .36, 'palha') for i in range(2)]; [o.pedra((r.uniform(-.8, 2.9), r.uniform(-1.2, 1.2), .08), (.30, .28, .06), 'palha') for _ in range(9)]; o.caixa((2.05, 1.4, .4), (.8, .25, .2), 'madeira', MAD2); o.caixa((2.05, 1.4, .59), (.72, .18, .025), 'ferro', '#1b2a30'); placa(o, 3.15, -1.9, 1.9, [((-.14, .16), (-.16, -.12), .08), ((.14, .16), (.16, -.12), .08), ((-.16, -.14), (.16, -.14), .08)]); braco(o, -3.1, -2.02, 1.8)
def ameias(o, x0, x1, y, z, n, h=.36): L = (x1 - x0); [Z.bloco(o.g('pedra'), (x0 + (i + .5) * L / n, y, z + h * o.r.uniform(.85, 1.05)), (.33, .17, h), o.r, cor=H(PED, o.r.uniform(.85, 1.15))) for i in range(n) if o.r.uniform() > .06]
def muralha(o):
    L, h = 8.05, 3.4; o.parede(-L / 2, L / 2, -.66, .66, -.6, h, PED, .72, .36, quina=False, torto=.03, junta=.04); o.parede(-L / 2, L / 2, -.80, .80, -.6, .5, PED2, .85, .42, quina=False, torto=.03); o.caixa((0, 0, h + .05), (L / 2, .90, .11), 'pedra', PED3); [o.caixa((x, y, h - .16), (.12, .11, .13), 'pedra', PED3) for x in np.linspace(-3.7, 3.7, 9) for y in (-.72, .72)]; [ameias(o, -L / 2, L / 2, y, h + .16, 7) for y in (-.74, .74)]
    for x in (-2, 2): contraforte(o, x, -.66, 2.7, (0, -1), .28, .30)
    era(o, -.4, -.72, .1, 1.6, 2.6, (0, -1, 0), 15); era(o, 3, .72, .1, 1.2, 2.2, (0, 1, 0), 9)
def torre(o, r=1.75, h=5.4, x=0):
    o.redonda((x, 0), r * 1.10, -.6, .55, PED2, .6, .38, r * 1.05); o.redonda((x, 0), r, .55, h, PED, .55, .33, r * .97); o.cil((x, 0, h - .06), (x, 0, h + .12), r * 1.16, r * 1.24, 'pedra', PED3)
    for a in np.arange(14) * T2 / 14: o.caixa((x + C(a) * r * 1.06, S(a) * r * 1.06, h - .24), (.13, .11, .17), 'pedra', PED3, R=rot(0, 0, math.degrees(a)))
    for a in np.arange(10) * T2 / 10: Z.bloco(o.g('pedra'), (x + C(a) * r * 1.13, S(a) * r * 1.13, h + .42), (.15, .28, .32), o.r, cor=H(PED, o.r.uniform(.85, 1.15)), R=rot(0, 0, math.degrees(a)))
    for a in np.arange(6) * T2 / 6 + .2: o.viga((x + C(a) * r * .84, S(a) * r * .84, h), (x + C(a) * r * .84, S(a) * r * .84, h + 1.75), .15)
    z0 = h + 1.62; o.cil((x, 0, z0 - .12), (x, 0, z0), r * 1.0, r * 1.0, 'madeira'); o.cone((x, 0), r * 1.52, z0 - .1, z0 + 2.45); flecha(o, x, 0, z0 + 2.30, 1.25)
    for z, a in ((2.0, -90), (3.6, -90), (3.0, 0), (3.0, 180)): t = math.radians(a); o.caixa((x + C(t) * r * .99, S(t) * r * .99, z), (.03, .07, .34), 'ferro', '#120f0d', R=rot(0, 0, a)); [o.caixa((x + C(t) * r - S(t) * s * .13, S(t) * r + C(t) * s * .13, z), (.07, .06, .42), 'pedra', PED3, R=rot(0, 0, a)) for s in (1, -1)]; o.caixa((x + C(t) * r, S(t) * r, z + .42), (.09, .22, .07), 'pedra', PED3, R=rot(0, 0, a))
def torre_(o): torre(o); era(o, 0, -1.78, .1, 1.4, 3.2, (0, -1, 0), 14)
def portao(o):
    for x in (-3.0, 3.0): torre(o, 1.45, 5.0, x)
    arco = lambda P: np.maximum(np.maximum(np.hypot(np.abs(P[:, 0]) + .9, np.maximum(P[:, 2] - 2.1, 0)) - 2.55, 0 * P[:, 0] - 9), np.abs(P[:, 1]) - 2); o.parede(-1.8, 1.8, -.8, .8, 2.2, 4.95, PED, .6, .33, quina=False, fura=arco)
    for s in (1, -1):
        for y in (-.84, .84):
            for i in range(7): a = math.radians(4 + 9.6 * i); o.caixa((s * (-.9 + 2.62 * C(a)), y, 2.1 + 2.62 * S(a)), (.15, .14, .21), 'pedra', PED3, R=rot(0, -s * math.degrees(a), 0), torto=1)
    o.caixa((0, 0, 5.0), (1.9, .92, .09), 'pedra', PED3); [ameias(o, -1.7, 1.7, y, 5.08, 4) for y in (-.76, .76)]
    for x in np.linspace(-1.35, 1.35, 7): o.caixa((x, 0, 3.75), (.045, .045, .60), 'ferro'); o.g('ferro').cap((x, 0, 3.2), (x, 0, 2.98), .05, .005)   # grade levantada
    for z in (3.45, 3.95): o.caixa((0, 0, z), (1.5, .035, .045), 'ferro')
    o.pano((0, -.96, 4.92), (0, -1, 0), .75, 1.35, '#6a1f18', dobras=.03, nd=4, raio=9., rasgo=.18, t=.012, sem=5); o.g('ouro').toro((0, -1.02, 4.35), .24, .035, R=rot(90)); [braco(o, x, -.95, 2.4) for x in (-1.75, 1.75)]; era(o, -3.0, -1.5, .1, 1.2, 3.4, (0, -1, 0), 12); era(o, 3.3, -1.5, .1, .9, 2.4, (0, -1, 0), 8)
def fonte(o):
    f = lambda P: np.hypot(P[:, 0], P[:, 1]) - 1.95; o.redonda((0, 0), 2.25, -.2, .48, PED, .5, .24, fura=lambda P: np.maximum(f(P), .06 - P[:, 2])); o.cil((0, 0, .46), (0, 0, .60), 2.35, 2.32, 'pedra', PED3, oco=1.90); a = o.g('cristal', cor='#22424a', ch='agua'); a.relevo = 3.; a.gasto = 0; a.caixa((0, 0, .32), (1.4, 1.4, .02), .01) if False else o.cil((0, 0, .1), (0, 0, .36), 1.97, 1.97, 'cristal', '#1d3a42'); o.torno([(.55, .1), (.50, .5), (.30, .62), (.26, 1.15), (.36, 1.32), (.95, 1.58), (1.0, 1.74), (.80, 1.70), (.3, 1.60)], (0, 0, 0), 'pedra', PED3, n=16, k_=.03); o.cil((0, 0, 1.58), (0, 0, 1.68), .86, .86, 'cristal', '#1d3a42')
    o.torno([(.22, 1.6), (.16, 1.9), (.14, 2.3), (.26, 2.45), (.42, 2.62), (.36, 2.66), (.12, 2.6), (.10, 2.95), (.17, 3.05), (.05, 3.2)], (0, 0, 0), 'pedra', PED3); o.torno([(.02, 3.1), (.13, 3.3), (.02, 3.95)], (0, 0, 0), 'luz', '#ffb24a')
    for i in range(4): t = i * T2 / 4 + .78; o.cap((C(t) * .12, S(t) * .12, 3.0), (C(t) * .34, S(t) * .34, 3.35), .035, .02, 'ouro'); o.cap((C(t) * .34, S(t) * .34, 3.35), (C(t) * .10, S(t) * .10, 3.98), .02, .006, 'ouro')
def poco(o):
    o.redonda((0, 0), .92, -.1, .86, PED, .42, .22, fura=lambda P: np.maximum(np.hypot(P[:, 0], P[:, 1]) - .60, .2 - P[:, 2])); o.cil((0, 0, .82), (0, 0, .94), .98, .96, 'pedra', PED3, oco=.58); o.cil((0, 0, .1), (0, 0, .4), .62, .62, 'ferro', '#141c1f'); [o.viga((x, 0, 0), (x, 0, 2.05), .15) for x in (-.95, .95)]; o.cil((-.95, 0, 1.6), (.95, 0, 1.6), .08, .08, 'madeira', MAD2); [o.g('palha').toro((x, 0, 1.6), .095, .02, R=rot(0, 90)) for x in np.arange(-.2, .25, .045)]; o.telhado(-.85, .85, -.6, .6, 2.0, 2.6, sobra=.14, passo=.2, larg=.18, cai=.04); o.cap((0, 0, 1.5), (0, 0, 1.15), .016, mat='palha'); o.cil((0, 0, .90), (0, 0, 1.14), .11, .14, 'madeira'); [o.cil((0, 0, z), (0, 0, z + .025), .13 + .02 * k, .13 + .02 * k, 'ferro') for k, z in enumerate((.94, 1.06))]; era(o, .3, -.95, 0, .8, .8, (0, -1, 0), 5)
def tenda(o, cor='#6a2a1e', cor2='#8a7858'):
    n = 10; R0, h = 1.7, 1.22; a = np.arange(n) * T2 / n; fr = lambda P: np.arctan2(P[:, 1], P[:, 0])
    def pol(P, k=.0): t = fr(P); q = (t / T2 * n) % 1 - .5; return np.hypot(P[:, 0], P[:, 1]) * (1 - k * (1 - np.cos(q * T2 / n * 2)) * 6) + .025 * np.sin(q * math.pi * 2 + P[:, 2] * 3) 
    porta_ = lambda P: np.maximum(np.abs(np.arctan2(P[:, 0], -P[:, 1])) - .26 - .10 * (1.3 - P[:, 2]) * .4, -9.)
    saia = lambda P: np.maximum(np.maximum(np.abs(pol(P) - R0 + .10 * P[:, 2] / h * 0 + .02 * ruido(P * 5, 3)) - .034, np.maximum(-.02 - P[:, 2], P[:, 2] - h - .05)), -porta_(P)) * .7
    teto = lambda P: np.maximum(np.maximum(np.maximum((P[:, 2] - 2.72 + (1.55) * np.clip(np.hypot(P[:, 0], P[:, 1]) / (R0 * 1.09), 0, 1) ** .78 + .035 * np.cos(fr(P) * n) * np.clip(np.hypot(P[:, 0], P[:, 1]), 0, 1)) * .72 - .016, -((P[:, 2] - 2.72 + (1.55) * np.clip(np.hypot(P[:, 0], P[:, 1]) / (R0 * 1.09), 0, 1) ** .78 + .035 * np.cos(fr(P) * n) * np.clip(np.hypot(P[:, 0], P[:, 1]), 0, 1)) * .72) - .10), np.hypot(P[:, 0], P[:, 1]) - R0 * 1.09), -9.) * .8
    barra = lambda P: np.maximum(np.abs(np.hypot(P[:, 0], P[:, 1]) - R0 * 1.08) - .014, np.maximum(P[:, 2] - 1.24, .86 + .13 * np.abs(np.sin(fr(P) * n)) - P[:, 2])) * .7
    g = o.g('pano', cor=cor); c2 = np.array(hexa(cor2)) / np.maximum(hexa(cor), .02); m = R0 * 1.12
    for f, z0, z1 in ((saia, 0, h + .06), (teto, 1.0, 2.8), (barra, .85, 1.26)): g._add(f, ((-m, -m, z0 - .02), (m, m, z1)), None, 'raiz', False)
    g.listra = (lambda P: (np.floor((fr(P) / T2 + 1) * n) % 2), hexa(cor2)); o.cap((0, 0, 0), (0, 0, 2.95), .06, .04); o.pano((.02, 0, 2.95), (0, -1, .1), .02, .02) if False else None
    for t in a[::2] + .3: e = np.array((C(t), S(t), 0)); o.cap(e * 1.80 + (0, 0, 1.18), e * 2.0 * .92 + (0, 0, .02), .011, mat='palha'); o.cap(e * 1.86 + (0, 0, .18), e * 1.80 + (0, 0, -.05), .03, .02)
    [o.cap((s * .42, -1.66, 0), (s * .40, -1.60, 1.3), .035) for s in (1, -1)]
def tenda_b(o): tenda(o, '#2f3f48', '#6f6c62')
def fogueira(o):
    r = o.r; [o.pedra((C(i * T2 / 10) * .62, S(i * T2 / 10) * .62, .08), (r.uniform(.13, .19), .14, .13), 'pedra', PED2) for i in range(10)]; o.cil((0, 0, -.04), (0, 0, .05), .52, .46, 'terra', '#1b1613')
    for i in range(6): a = i * T2 / 6 + .2; o.cap((C(a) * .48, S(a) * .48, .06), (C(a + .3) * .06, S(a + .3) * .06, .46), .065, .045, 'casca', '#2a1f17')
    fogo(o, 0, 0, .12, 1.5); [o.pedra((r.normal(0, .1), r.normal(0, .1), .10 + r.uniform(0, .25)), .045, 'luz', '#ff5a14') for _ in range(9)]
def totem(o):   # caveiras empilhadas numa estaca, chifres e panos
    o.cap((0, 0, -.1), (0, 0, 2.7), .13, .10, 'casca', '#3d2f22'); b = o.g('osso', res=.016)
    for i, z in enumerate((.75, 1.50, 2.20)): Z.cranio(b, (0, -.13, z), rot(8, 0, (-8, 10, 0)[i]), 2.1 - .1 * i)
    for s in (1, -1):
        P = [(s * .12, -.05, 2.42), (s * .38, -.03, 2.50), (s * .60, -.02, 2.72), (s * .72, 0, 3.0)]; [b.cap(p, q, .075 - .02 * k, .055 - .02 * k) for k, (p, q) in enumerate(zip(P, P[1:]))]
        for z in (.8, 1.55): o.g('luz', ch='olho').elip((s * .058, -.30, z + .16), .035, cor=hexa('#ff7a24'))
    o.cap((-.6, 0, 1.98), (.6, 0, 2.02), .045, .04, 'casca', '#3d2f22'); [o.pano((s * .42, -.05, 2.0), (0, -1, 0), .15, .8, '#5a1d17', dobras=.02, nd=2, raio=5., rasgo=.4, t=.010, sem=s + 3) for s in (1, -1)]; [o.g('palha').toro((0, 0, z), .13, .02) for z in (1.25, 1.30, 1.35, 2.0, 2.05)]; [o.pedra((C(a) * .34, S(a) * .28, .06), .14, 'pedra', PED2) for a in np.arange(6) * T2 / 6]
def palicada(o):
    r = o.r; g = o.g('casca', cor='#4d3b29')
    for i in range(9): x = -1.6 + i * .4; h = 1.66 + r.uniform(-.14, .12); y = r.normal(0, .03); g.cap((x, y, -.1), (x + r.normal(0, .03), y, h - .1), .175, .16, cor=o.cc('#4d3b29', .14)); g.cap((x, y, h - .1), (x, y, h + .32), .155, .004, cor=o.cc('#6b5337', .1))
    for z in (.55, 1.25): o.viga((-1.8, -.2, z), (1.8, -.2, z), .11); [o.g('palha').toro((-1.6 + i * .4, 0, z), .19, .016, cor=hexa('#6b5836')) for i in range(0, 9, 2)]
def cerca(o): r = o.r; [o.viga((x, 0, -.1), (x + r.normal(0, .03), 0, .98), .14) for x in (-1.0, 0, 1.0)]; [o.viga((-1.1, -.07, z + r.normal(0, .02)), (1.1, -.07, z + r.normal(0, .04)), .10, e2=.05) for z in (.38, .74)]
def poste(o): o.parede(-.17, .17, -.17, .17, -.05, .28, PED2, .2, .16, quina=False); o.torno([(.09, .28), (.055, .40), (.04, .5), (.036, 2.45), (.06, 2.5), (.03, 2.58), (.02, 2.74)], (0, 0, 0), 'ferro'); P = [(0, 0, 2.30), (.18, 0, 2.52), (.36, 0, 2.58), (.46, 0, 2.52)]; [o.cap(a, b, .018, mat='ferro') for a, b in zip(P, P[1:])]; o.cap((0, 0, 2.05), (.2, 0, 2.50), .012, mat='ferro'); lampiao(o, .46, 0, 2.18, 1.15); o.g('ferro').toro((0, 0, 1.2), .05, .014)
def barraca(o, cor='#6a1f18'):
    r = o.r; o.tabuas((0, 0, .77), (1.2, .5, .035), larg=.25, eixo=1, vert=0); o.tabuas((0, -.42, .40), (1.15, .03, .36), larg=.21, cor=MAD); [o.viga((x, y, 0), (x, y, 2.3 if y > 0 else 2.0), .1) for x in (-1.15, 1.15) for y in (-.5, .55)]; g = o.g('pano', cor=cor); cai = lambda x: .06 * np.cos(x * math.pi / 1.15)
    teto = lambda P: np.maximum(np.maximum(np.abs((P[:, 2] - 2.13 - .30 * P[:, 1] - cai(P[:, 0]) + .10 * (1 - ((P[:, 1] + .1) / .75) ** 2)) * .95 + .01 * ruido(P * 6, 2)) - .016, np.abs(P[:, 0]) - 1.3), np.abs(P[:, 1] + .1) - .75) * .8
    aba = lambda P: np.maximum(np.maximum(np.abs(P[:, 1] + .85 + .02 * np.sin(P[:, 0] * 9)) - .014, np.abs(P[:, 0]) - 1.3), np.maximum(P[:, 2] - 1.95, 1.68 + .10 * np.abs(np.sin(P[:, 0] * math.pi / .325)) - P[:, 2])) * .8
    g._add(teto, ((-1.32, -.88, 1.7), (1.32, .68, 2.45)), None, 'raiz', False); g._add(aba, ((-1.32, -.9, 1.62), (1.32, -.8, 2.0)), None, 'raiz', False); g.listra = (lambda P: np.floor(P[:, 0] / .325 + 90) % 2, hexa('#8a7a5e'))
    for k in range(3): x = -.78 + .78 * k; o.caixa((x, -.02, .85), (.34, .40, .06), 'madeira', MAD2); [o.pedra((x + r.uniform(-.25, .25), r.uniform(-.32, .28), .94), .075, 'planta', (('#8a3a1c', '#7a2418'), ('#5a6a2a', '#7a7a34'), ('#8a6a24', '#5a3a5a'))[k][i % 2]) for i in range(9)]
def barraca_b(o): barraca(o, '#23444c')
def roda(o, c, R, n=(1, 0, 0), raios=8, g=None):
    c = np.array(c, float); o.mad((0, 1, 0)).toro(c, R, .035, R=rot(0, 90)); o.g('ferro').toro(c, R + .03, .018, R=rot(0, 90)); o.cil(c - (.09, 0, 0), c + (.09, 0, 0), .08, .08, 'madeira'); [o.cap(c, c + np.array((0, C(a), S(a))) * R, .024) for a in np.arange(raios) * T2 / raios]
def carroca(o):
    o.tabuas((0, 0, .85), (.75, 1.2, .035), larg=.25, eixo=0, vert=1); [o.tabuas((x, 0, 1.10), (.03, 1.2, .22), larg=.21, eixo=2, vert=1) for x in (-.74, .74)]; [o.tabuas((0, y, 1.10), (.72, .03, .22), larg=.21, eixo=2, vert=0) for y in (-1.17, 1.17)]; [o.viga((x, -1.1, .78), (x, -2.4, .62), .09) for x in (-.5, .5)]; o.cap((-.9, .2, .55), (.9, .2, .55), .04); [roda(o, (s * .86, .2, .55), .50) for s in (1, -1)]; [o.cil((-.45 + .45 * i, -.6, 1.10), (-.45 + .45 * i, .9, 1.10), .20, .20, 'palha') for i in range(3)]; o.pano((.2, .3, 1.36), (.2, .1, 1), .5, .7, '#4a3a28', dobras=.03, nd=3, raio=2., rasgo=.2, t=.012)
def moedas(o, x0, x1, y0, y1, z, n=60):
    g = o.g('ouro', cor='#a07a30', ch='m', res=.010); g.alvo = 700; g.elip(((x0 + x1) / 2, (y0 + y1) / 2, z - .02), ((x1 - x0) / 2, (y1 - y0) / 2, .09))
    for _ in range(n): u = o.r.uniform(-1, 1); v = o.r.uniform(-1, 1); c = np.array(((x0 + x1) / 2 + u * (x1 - x0) * .48, (y0 + y1) / 2 + v * (y1 - y0) * .48, z + .07 * max(0, 1 - u * u - v * v) + .012)); R = rot(*o.r.uniform(-25, 25, 3)); g._add(lambda P, c=c, R=R: (lambda q: np.maximum(np.hypot(q[:, 0], q[:, 1]) - .036, np.abs(q[:, 2]) - .008))((P - c) @ R), (c - .045, c + .045), None, 'raiz', False)
def bau(o, aberto=False):
    F = lambda *a, **k: o.caixa(*a, mat='ferro', **k); o.tabuas((0, 0, .25), (.46, .31, .25), larg=.125, eixo=2, vert=0, cor='#4a3220') if not aberto else [o.caixa(c, h, 'madeira', '#4a3220') for c, h in (((0, 0, .04), (.46, .31, .04)), ((0, -.29, .26), (.46, .025, .25)), ((0, .29, .26), (.46, .025, .25)), ((-.44, 0, .26), (.025, .31, .25)), ((.44, 0, .26), (.025, .31, .25)))]
    for x in (-.42, -.15, .15, .42): [F((x, s * .32, .26), (.035, .012, .26)) for s in (1, -1)]
    for s in (1, -1): [F((s * .47, y, .26), (.012, .035, .26)) for y in (-.28, .28)]; o.g('ferro').toro((s * .50, 0, .30), .075, .014, R=rot(0, 90)); [F((0, s * .325, z), (.48, .012, .028)) for z in (.03, .49)]
    [o.g('ferro').elip((x, -.335, z), .014) for x in (-.42, -.15, .15, .42) for z in (.06, .16, .27, .38, .48)]
    R = rot(-105 + 30) if aberto else np.eye(3); c = np.array((0, .30, .52)) if aberto else np.array((0, 0, .52)); f0 = np.array((0, -.30, 0)) if aberto else np.zeros(3); g = o.g('madeira', ch='x', dir=(1, .02, .02)); fe = o.g('ferro')
    def tampa(P, e, x0, x1): q = (P - c) @ R - f0; r = np.hypot(q[:, 1], q[:, 2] * 1.35); t = np.arctan2(q[:, 2], q[:, 1]) / math.pi * 6; f = np.minimum(t - np.floor(t), np.ceil(t) - t); x = np.maximum(np.maximum(r - .325 - e, -q[:, 2]), np.maximum(x0 - q[:, 0], q[:, 0] - x1)); x = np.maximum(x + (.008 * sst(.12, 0, f) if e == 0 else 0), .275 - r if aberto and e == 0 else -9); return x * .75
    m = c + R @ (f0 + np.array((0, 0, .13))); g._add(lambda P: tampa(P, 0, -.46, .46), (m - (.5, .36, .36), m + (.5, .36, .36)), hexa('#4a3220'), 'raiz', False); [fe._add(lambda P, x=x: tampa(P, .012, x - .035, x + .035) if not aberto else np.maximum(tampa(P, .012, x - .035, x + .035), .30 - np.hypot(((P - c) @ R - f0)[:, 1], ((P - c) @ R - f0)[:, 2] * 1.35)), (m - (.5, .36, .36), m + (.5, .36, .36)), None, 'raiz', False) for x in (-.42, -.15, .15, .42)]
    if aberto: moedas(o, -.42, .42, -.26, .26, .44); [o.cristal((x, y, .48), (x + .03, y, .58), .035, c_) for x, y, c_ in ((-.2, -.1, '#8a1f1a'), (.1, .08, '#1f4a7a'), (.27, -.12, '#2a6a3a'))]
    else: o.caixa((0, -.345, .47), (.075, .025, .10), 'ouro'); o.g('ferro').elip((0, -.37, .45), (.016, .01, .022), cor=hexa('#0a0806'))
def bau_aberto(o): bau(o, True)
def portal(o):
    r = o.r; quadra(o, -2.15, 2.15, -.88, .88, -.1, .16); o.caixa((0, 0, .20), (1.7, .62, .06), 'pedra', PED3)
    for i, a in enumerate(np.linspace(-.92, math.pi + .92, 17)): Z.bloco(o.g('pedra'), (C(a) * 1.72, 0, 1.78 + S(a) * 1.72), (.27, .33 + .05 * (i % 2), .285), r, cor=H(PED, r.uniform(.8, 1.15)), R=rot(0, -math.degrees(a) + 90, 0)); 
    for i, a in enumerate(np.linspace(-.7, math.pi + .7, 11)): c = np.array((C(a) * 1.72, -.36, 1.78 + S(a) * 1.72)); o.g('luz', ch='r').caixa(c, (.018, .03, .10), .005, R=rot(0, -math.degrees(a) + 90, 0), cor=hexa('#8a5cff')); o.g('luz', ch='r').caixa(c, (.06, .03, .018), .005, R=rot(0, -math.degrees(a) + 60, 0), cor=hexa('#8a5cff'))
    g = o.g('luz', ch='v', cor='#5a34c8')
    def disco(P): q = P - (0, 0, 1.78); R = np.hypot(q[:, 0], q[:, 2]); t = np.arctan2(q[:, 2], q[:, 0]); return np.maximum(np.abs(q[:, 1]) - .02 - .05 * (.5 + .5 * np.sin(3 * t + R * 7)) * np.clip(1.4 - R, 0, 1), R - 1.46) * .7
    g._add(disco, ((-1.5, -.1, .28), (1.5, .1, 3.28)), None, 'raiz', False); L = o.toms; o._tom(g, lambda P: (lambda R, t: .35 + 1.3 * sst(.2, 1., .5 + .5 * np.sin(3 * t + R * 7 + 1.2 * ruido(P * 3, 2))) + .9 * sst(.5, .0, R))(np.hypot(P[:, 0], P[:, 2] - 1.78), np.arctan2(P[:, 2] - 1.78, P[:, 0])), (np.array((-1.5, -.1, .28)), np.array((1.5, .1, 3.28))))
    for s in (1, -1): [o.cristal((s * (1.85 + dx), -.45 + dy, .1), (s * (1.95 + dx * 1.8), -.55 + dy * 1.6, h), .10, '#5a4a9a') for dx, dy, h in ((0, 0, 1.0), (.10, .12, .6), (-.10, -.10, .5))]
def ponte(o):
    r = o.r
    for i in range(17): y = -3.2 + i * .4; o.caixa((r.normal(0, .02), y, .35 + .35 * C(y * .45)), (1.3, .182, .055), 'madeira', MAD2, R=rot(-math.degrees(math.atan(.35 * .45 * S(y * .45))), 0, r.normal(0, .7)))
    for s in (1, -1):
        for y0, y1 in zip(np.linspace(-3.3, 3.3, 7), np.linspace(-3.3, 3.3, 7)[1:]): o.viga((s * 1.12, y0, .24 + .35 * C(y0 * .45)), (s * 1.12, y1, .24 + .35 * C(y1 * .45)), .16)
        for y in (-3.3, 0, 3.3): z = .35 + .35 * C(y * .45); o.viga((s * 1.25, y, z - 1.1), (s * 1.25, y, z + .95), .17); o.caixa((s * 1.25, y, z + .98), (.11, .11, .04), 'madeira')
        for y0, y1 in ((-3.3, -1.65), (-1.65, 0), (0, 1.65), (1.65, 3.3)): zz = lambda y: 1.08 + .35 * C(y * .45) - .10 * (abs(abs(y) - 1.65) < .1); [o.cap((s * 1.25, y0, zz(y0) - k), (s * 1.25, y1, zz(y1) - k), .035, mat='palha', cor='#6b5836') for k in (0, .38)]
def caixotes(o): caixote(o, 0, 0, 0, .38, 8); caixote(o, .85, .1, 0, .32, -12); caixote(o, .2, .05, .76, .28, 25)
def barris(o): barril(o, 0, 0); barril(o, .65, .1); barril(o, .3, -.55, 0, .85)
# ================================================================ masmorra
def m_piso(o):
    g = o.g('pedra'); sm = 7.
    def cel(P): return bloco_uv(P[:, 0] + 20, P[:, 1] + 20.02, .82, .67, sm)
    def d(P): j, h1, h2 = cel(P); return np.maximum(np.maximum(P[:, 2] - .035 * (h1 - .5) - .018 + .034 * sst(.035, .0, j) + .012 * sst(.09, .02, j) - .006 * ruido(P * 4, 3), -.07 - P[:, 2]), np.abs(P[:, :2]).max(1) - 2.02) * .8
    g._add(d, ((-2.03, -2.03, -.08), (2.03, 2.03, .06)), hexa(PED), 'raiz', False); o._tom(g, lambda P: .80 + .42 * cel(P)[1], (np.array((-2.03, -2.03, -.08)), np.array((2.03, 2.03, .06))))
def m_parede(o, nicho=False):
    f = (lambda P: np.maximum(np.maximum(np.hypot(np.abs(P[:, 0]) + .35, np.maximum(P[:, 2] - 1.55, 0)) - .95, .42 - P[:, 2]), P[:, 1] - .22)) if nicho else None; o.parede(-2, 2, -.40, .40, 0, 3.1, PED, .62, .34, quina=False, fura=f); o.parede(-2, 2, -.54, .50, 0, .38, PED2, .8, .38, quina=False); o.caixa((0, 0, 3.12), (2, .52, .10), 'pedra', PED3); o.caixa((0, 0, 3.32), (2, .45, .12), 'pedra', PED2); [o.caixa((x, -.46, 2.95), (.10, .10, .12), 'pedra', PED3) for x in np.linspace(-1.75, 1.75, 8)]
    if nicho:
        for s in (1, -1): [o.caixa((s * (-.35 + 1.04 * C(t)), -.42, 1.55 + 1.04 * S(t)), (.10, .12, .135), 'pedra', PED3, R=rot(0, -s * math.degrees(t), 0)) for t in np.radians(np.arange(6, 72, 14))]; [o.caixa((s * .69, -.42, .56 + .33 * k), (.10, .12, .155), 'pedra', PED3) for k in range(3)]
        o.torno([(.16, .42), (.10, .55), (.10, .75), (.30, .95), (.32, 1.02), (.24, .98)], (0, -.05, 0), 'ferro'); fogo(o, 0, -.05, .98, 1.1)
def m_nicho(o): m_parede(o, True)
def m_mureta(o): o.parede(-2, 2, -.28, .28, -.05, .44, PED, .62, .24, quina=False); o.caixa((0, 0, .50), (2, .36, .065), 'pedra', PED3, ar=.03)
def m_pilar(o): o.caixa((0, 0, .16), (.62, .62, .18), 'pedra', PED2, ar=.04); o.caixa((0, 0, .42), (.52, .52, .09), 'pedra', PED, ar=.03); [o.cil((C(a) * .27, S(a) * .27, .5), (C(a) * .27, S(a) * .27, 2.9), .13, .12, 'pedra', PED3) for a in np.arange(8) * T2 / 8]; o.redonda((0, 0), .30, .5, 2.95, PED, .5, .4); o.torno([(.36, .5), (.42, .56), (.36, .64)], (0, 0, 0), 'pedra', PED3); o.torno([(.36, 2.75), (.42, 2.82), (.40, 2.9), (.55, 3.12), (.58, 3.2)], (0, 0, 0), 'pedra', PED3); o.caixa((0, 0, 3.32), (.62, .62, .13), 'pedra', PED2, ar=.03); o.caixa((0, 0, 3.52), (.54, .54, .08), 'pedra', PED, ar=.03)
def m_braseiro(o):
    z = lambda g: g; gs = Z.braseiro(); T = lambda P: P
    for g in gs: o.gs['z' + g.mat] = g; g.lama = 0; g.alvo = 1500 if g.mat != 'luz' else 260
def arquibancada(o):
    r = o.r
    for i in range(4): y = 1.0 - (3 - i) * .62 + .0; o.parede(-2, 2, -1.25 + i * .62, 1.25, i * .52, (i + 1) * .52, PED, .7, .26, quina=False); o.caixa((0, -1.25 + i * .62 + .30, (i + 1) * .52 + .03), (2, .32, .045), 'pedra', PED3, ar=.02)
    [o.viga((x, 1.12, 2.0), (x, 1.12, 4.55), .13) for x in (-1.9, 1.9)]; o.viga((-2, 1.12, 4.4), (2, 1.12, 4.4), .12); [o.pano((x, 1.03, 4.36), (0, -1, 0), .52, 2.0, '#6a1f18' if x == 0 else '#3a2a20', dobras=.04, nd=4, raio=9., rasgo=.2, t=.012, sem=abs(int(x * 3)) + 1) for x in (-1.25, 0, 1.25)]
def trono(o):
    for i, (w, p, z) in enumerate(((2.6, 2.0, .16), (2.2, 1.65, .48), (1.8, 1.3, .80))): quadra(o, -w, w, -p, p, z - .20, z + .16)
    P = '#3b3639'; o.parede(-1.05, 1.05, -.2, .95, .95, 1.75, P, .5, .3); o.caixa((0, .25, 1.82), (.85, .62, .10), 'pedra', '#4a4347'); o.parede(-1.05, 1.05, .62, 1.05, 1.7, 4.0, P, .5, .32, topo=lambda q, h: 4.2 - .8 * np.abs(q[:, 0])); [o.parede(s * .92 - .17, s * .92 + .17, -.55, .8, 1.7, 2.35, P, .34, .2) for s in (1, -1)]; b = o.g('osso', res=.02); [Z.cranio(b, (s * .92, -.60, 2.32), rot(0, 0, 0), 1.7) for s in (1, -1)]
    f = o.g('ferro', ch='l', cor='#5a5552')
    for i in range(13): a = -1.05 + i * .175; L = 1.75 - .35 * abs(a); p = np.array((S(a) * .95, .92, 3.5)); e = np.array((S(a) * (.95 + L), .95 + .1 * (i % 2), 3.45 + C(a) * L)); f.cap(p, p + (e - p) * .82, .055, .042, amassa=(1, .4, 1)); f.cap(p + (e - p) * .82, e, .042, .003, amassa=(1, .4, 1)); f.caixa(p + (e - p) * .30, (.15, .035, .03), .008, R=rot(0, math.degrees(a), 0))
    o.g('luz', ch='r').elip((0, .55, 3.35), (.13, .10, .19), cor=hexa('#e01c10')); o.g('ouro').toro((0, .56, 3.35), .18, .03, R=rot(90), achata=(1, 1.35)); o.pano((0, -.42, 1.93), (0, -.35, 1), .5, .9, '#4d1210', dobras=.02, nd=3, raio=5., rasgo=.2, t=.02)
def entrada(o):   # boca da masmorra
    r = o.r; arco = lambda P: np.maximum(np.hypot(np.abs(P[:, 0]) + .55, np.maximum(P[:, 2] - 1.75, 0)) - 1.75, np.abs(P[:, 1] + .6) - 1.6); o.parede(-1.95, 1.95, -.7, .7, 0, 3.9, PED, .62, .34, fura=arco, topo=lambda q, h: 3.95 - .35 * np.abs(q[:, 0]) - .25 * h)
    for s in (1, -1): [o.caixa((s * (-.55 + 1.9 * C(t)), -.72, 1.75 + 1.9 * S(t)), (.15, .20, .20), 'pedra', PED3, R=rot(0, -s * math.degrees(t), 0), torto=1.) for t in np.radians(np.arange(5, 70, 11))]; [o.caixa((s * 1.35, -.72, .2 + .40 * k), (.16, .20, .19), 'pedra', PED3, torto=1.) for k in range(4)]
    o.g('luz', ch='v', cor='#4a34b0').caixa((0, .1, 1.7), (1.3, .03, 1.75), .01); Z.cranio(o.g('osso', res=.018), (0, -.72, 3.45), rot(0, 0, 0), 3.0); [o.caixa((0, -1.0 - .32 * i, .16 - .10 * i), (1.7 + .2 * i, .30, .09), 'pedra', PED2, ar=.03) for i in range(3)]
    for s in (1, -1): o.torno([(.17, 0), (.13, .2), (.11, .8), (.24, 1.0), (.26, 1.08), (.2, 1.02)], (s * 1.9, -1.15, 0), 'ferro'); fogo(o, s * 1.9, -1.15, 1.05, .95); [o.pedra((s * r.uniform(2.1, 2.8), r.uniform(-.9, 1.1), .3), (r.uniform(.35, .6), r.uniform(.35, .55), r.uniform(.3, .65)), 'pedra', PED2) for _ in range(4)]; o.pedra((s * 2.4, .5, .8), (.62, .6, .95), 'pedra', PED2)
def coroa(o):
    o.res = .006; o.lama = 0; f = o.g('ferro', cor='#4a4340', res=.004); f.toro((0, 0, .02), .165, .016); f._add(lambda P: np.maximum(np.abs(np.hypot(P[:, 0], P[:, 1]) - .165) - .009, np.abs(P[:, 2] - .035) - .035), ((-.18, -.18, -.01), (.18, .18, .08)), None, 'raiz', False); f.toro((0, 0, .072), .167, .010)
    for i in range(9): a = i * T2 / 9; L = .12 if i % 3 else .15; f.cap((C(a) * .166, S(a) * .166, .06), (C(a) * .195, S(a) * .195, .06 + L), .018, .001); (o.g('luz', ch='r', res=.004).elip((C(a) * .178, S(a) * .178, .042), .014, cor=hexa('#e0200c')) if i % 3 == 0 else None)
# ================================================================ ruínas e enfeites
def _de(o, gs, dx=(0, 0, 0)):
    for i, g in enumerate(gs): o.gs[f'{i}{g.mat}'] = g; g.res = max(g.res, .02)
def arco_ruina(o):
    _de(o, Z.arco()); era(o, -1.5, -.35, 0, .8, 3., (0, -1, 0), 9); era(o, 1.7, .35, 0, .6, 2., (0, 1, 0), 5)
def muro_ruina(o): _de(o, Z.muro()); era(o, -1.2, -.27, 0, 1., 1.3, (0, -1, 0), 7)
def coluna(o): _de(o, Z.toco()); g = o.gs['0pedra']; Z._fuste(g, 1.3, 2.3, .29, o.r, quebra=lambda P: .5 * P[:, 0] + .28 * ruido(P * 4, 5)); era(o, 0, -.3, .2, .4, 1.6, (0, -1, 0), 4)
def coluna_inteira(o): _de(o, Z.coluna()); 
def ossada(o):   # carcaça de fera grande
    r = np.random.default_rng(4); b = o.g('osso', res=.022); b.lama = .3; sp = [np.array((.12 * S(t * 3), -1.0 + 3.0 * t, .62 + .42 * S(t * 2.4 + .3) - .5 * t)) for t in np.linspace(0, 1, 15)]
    for i, p in enumerate(sp):
        b.elip(p, (.085, .07, .08)); b.cap(p, p + (0, .03, .20 * (1 - i / 20)), .03, .012)
        if i < 10:
            R0 = .62 * S(math.pi * (.25 + i / 14)); 
            for s in (1, -1):
                T_ = 2.5 if r.uniform() < .8 else 1.5; q = [p + np.array((s * R0 * S(a) * 1.05, .02 * k, R0 * (C(a) - 1) * .62 + .04)) for k, a in enumerate(np.linspace(0, T_, 6))]; q = [np.array((u[0], u[1], max(u[2], .03))) for u in q]; [b.cap(m, n, .040 - .003 * k, .037 - .003 * k) for k, (m, n) in enumerate(zip(q, q[1:]))]
    Z.cranio(b, (.05, -1.55, .10), rot(-15, 12, 8), 4.2); [[b.cap(P0, P1, .085 - .025 * k, .06 - .02 * k) for k, (P0, P1) in enumerate((((s * .26 + .05, -1.35, .55), (s * .62, -1.3, .62)), ((s * .62, -1.3, .62), (s * .80, -1.62, .82))))] for s in (1, -1)]
def tronco_caido(o):
    r = o.r; g = o.g('casca', cor='#46382a', res=.018); g.musgo = .55
    g._add(lambda P: np.maximum(np.maximum(np.hypot(P[:, 1], P[:, 2] - .26) - .27 + .03 * P[:, 0] + .035 * ruido(P * 4, 2), np.abs(P[:, 0]) - 1.08 - .08 * ruido(P * 6, 5)), .17 - np.hypot(P[:, 1], P[:, 2] - .26) - np.maximum(0, .9 - np.abs(P[:, 0])) * .6) * .8, ((-1.2, -.36, -.08), (1.2, .36, .60)), None, 'raiz', False); g.cap((.3, 0, .42), (.62, .22, .84), .075, .045); g.cap((-.5, -.1, .4), (-.62, -.3, .62), .06, .03); m = o.g('planta', cor='#7a5a3a', ch='c'); [m.elip((x, -.27, z), (.09, .075, .022), cor=o.cc('#8a6a44')) for x, z in ((-.35, .32), (-.2, .24), (-.05, .36), (.55, .25))]; [o.copa.cartao('samambaia', (x, y, .02), (.26 * C(a), .26 * S(a), 0), (-S(a) * .28, C(a) * .28, .26), (.17, .23, .09), (0, 0, 1), 1, True) for x, y, a in ((-.8, .25, .4), (.9, -.3, 3.4), (.2, .32, 0))]
def toco(o): r = o.r; g = o.g('casca', cor='#4a3a2a', k=.05, res=.016); g.cap((0, 0, -.05), (0, 0, .42), .26, .22); g.caixa((0, 0, .70), (.5, .5, .20), .01, corta=True, R=rot(7, -5, 0)); [g.cap((C(a) * .16, S(a) * .16, .16), (C(a) * r.uniform(.42, .5), S(a) * .46, -.06), .10, .03) for a in np.arange(6) * T2 / 6 + .3]; o.cil((0, 0, .3), (0, 0, .505), .205, .20, 'palha', '#8a6a44')
def placa_venda(o): [o.viga((x, .03, -.1), (x, .03, 1.5), .12) for x in (-.8, .8)]; o.tabuas((0, -.04, 1.08), (.96, .03, .36), larg=.24, eixo=2, vert=0); o.caixa((0, -.09, 1.16), (.62, .012, .035), 'ouro'); o.caixa((-.1, -.09, 1.02), (.5, .012, .03), 'ouro'); [o.g('ferro').elip((x, -.08, z), .025) for x in (-.8, .8) for z in (.86, 1.1, 1.32)]; o.telhado(-.9, .9, -.12, .16, 1.48, 1.60, sobra=.05, passo=.1, larg=.14, cai=.02)
def cocho(o): o.tabuas((0, 0, .10), (.78, .30, .03), larg=.2, eixo=1, vert=0); [o.tabuas((0, s * .31, .32), (.80, .03, .23), larg=.23, eixo=2, vert=0) for s in (1, -1)]; [o.caixa((s * .78, 0, .30), (.04, .34, .28), 'madeira') for s in (1, -1)]; o.g('palha').elip((0, 0, .32), (.74, .27, .20)); [o.pedra((o.r.uniform(-.6, .6), o.r.uniform(-.2, .2), .46), (.14, .10, .05), 'palha') for _ in range(8)]
def ninho(o):
    g = o.g('casca', cor='#4a3a28', res=.014); r = o.r
    for i in range(110): a = r.uniform(0, T2); R = r.normal(.62, .07); z = r.uniform(.02, .30); p = np.array((C(a) * R, S(a) * R, z)); t = np.array((-S(a), C(a), 0)) * r.uniform(.15, .30) + r.normal(0, .05, 3); g.cap(p - t, p + t, .020, .010, cor=o.cc('#54432e', .2))
    o.g('palha', res=.02).elip((0, 0, .06), (.58, .58, .10)); b = o.g('osso', ch='o', cor='#8d8674', res=.014); b.relevo = .3; [b.elip((C(a) * .2, S(a) * .2, .30), (.15, .15, .22), R=rot(r.uniform(-15, 15), r.uniform(-15, 15), 0)) for a in (0, 2.1, 4.2)]
def colmeia(o): [o.viga((x, y, 0), (x * .92, y * .92, .5), .08) for x in (-.36, .36) for y in (-.32, .32)]; [o.tabuas((0, 0, .62 + .26 * i), (.44, .39, .125), larg=.13, eixo=2, vert=0, cor='#6b5330') for i in range(3)]; o.telhado(-.44, .44, -.42, .42, 1.26, 1.46, sobra=.08, passo=.14, larg=.15, cai=.02); o.caixa((0, -.40, .56), (.18, .012, .03), 'ferro', '#120f0d'); [o.g('luz', ch='m').elip((x, -.40, z), (.05, .02, .06), cor=hexa('#c07a1a')) for x, z in ((-.1, .75), (.12, .98))]
def canteiro(o): [o.viga((s * 1.05, -1.1, .12), (s * 1.05, 1.1, .12), .13, e2=.24) for s in (1, -1)]; [o.viga((-1.1, s * 1.05, .12), (1.1, s * 1.05, .12), .13, e2=.24) for s in (1, -1)]; o.g('terra')._add(lambda P: np.maximum(P[:, 2] - .16 - .09 * np.abs(np.cos(P[:, 0] * math.pi / .5)) + .02 * ruido(P * 6, 2), np.abs(P[:, :2]).max(1) - 1.02) * .7, ((-1.05, -1.05, 0), (1.05, 1.05, .3)), None, 'raiz', False)
def boia(o): o.res = .004; o.lama = 0; o.torno([(.02, -.05), (.07, 0), (.08, .04)], (0, 0, 0), 'pano', '#7a241a'); o.torno([(.08, .04), (.06, .09), (.015, .13), (.012, .18)], (0, 0, 0), 'osso', '#a89a80')
# ================================================================ pedras e minérios
def rochas(o, Q, cor, topo=None, musgo=.3, mat='pedra'):
    g = o.g('pedra', cor=cor); g.musgo = musgo if not topo else 0; g.topo = topo; g.lama = .22
    for c, r, n in Q: o.pedra(c, r, 'pedra', cor, n=n, q=.42)
P1 = [((-.12, .05, .38), (.72, .56, .62), 11), ((.52, -.14, .20), (.36, .34, .32), 9), ((.40, .30, .12), (.26, .22, .20), 8)]; P2 = [((0, .05, .85), (.86, .66, 1.35), 13), ((-.62, -.28, .40), (.50, .48, .62), 10), ((.70, -.20, .36), (.46, .46, .55), 10), ((.35, -.52, .18), (.32, .30, .28), 9), ((-.2, .5, .5), (.5, .4, .7), 9)]
CR = dict(rocha=('#6d675d', None, .45), rocha_neve=('#5f656d', ('#b9c3cf', .62), 0), rocha_rubra=('#84503a', ('#96684a', .30), 0), rocha_cinza=('#4a4542', None, 0), rocha_luz=('#4b4358', None, 0))
def _rocha(n):
    def f(o): b = n.replace('_grande', ''); cor, tp, m = CR[b]; rochas(o, P2 if 'grande' in n else P1, cor, tp, m); [o.cristal((x, y, z), (x * 1.3, y * 1.3, z + h), .07, '#5f8fb0') for x, y, z, h in ((-.4, .2, .5, .42), (.1, -.2, .6, .30), (.55, 0, .35, .30), (-.55, -.15, .3, .28))] if b == 'rocha_luz' else None
    return f
def seixos(o): rochas(o, [((-.1, 0, .10), (.20, .17, .15), 8), ((.2, .08, .06), (.12, .11, .09), 7), ((.05, -.18, .05), (.09, .08, .07), 7)], '#6d675d', None, 0)
def pedra_vazia(o): rochas(o, [((C(a) * .34, S(a) * .42, .06), (o.r.uniform(.14, .24), .17, o.r.uniform(.10, .18)), 8) for a in np.arange(8) * T2 / 8], PED2, None, .1)
MIN = [((0, .05, .50), (.62, .52, .80), 12), ((-.55, -.25, .30), (.46, .42, .46), 10), ((.55, -.20, .28), (.46, .44, .42), 10), ((.15, .45, .35), (.50, .36, .50), 9), ((-.05, -.55, .18), (.36, .28, .28), 9), ((.82, .25, .14), (.22, .22, .20), 8)]
CM = {2: ('#5a4a3e', 'v', '#b3622c'), 3: ('#544640', 'v', '#8a3a24'), 4: ('#4a4a4a', 'c', '#9aa2a8'), 5: ('#3d3a48', 'c', '#2f54b0'), 6: ('#443a30', 'v', '#c79a34'), 7: ('#352c2b', 'c', '#b0221a'), 8: ('#4d4f63', 'c', '#d2d8ea')}
def _minerio(t):
    def f(o):
        c, tp, m = CM[t]; rochas(o, MIN, c, None, 0); r = o.r; D = [((0, .05, 1.15), (.1, 0, 1)), ((-.45, -.35, .62), (-.6, -.5, .8)), ((.5, -.45, .55), (.5, -.7, .7)), ((.2, .1, 1.0), (.7, .1, .8)), ((-.3, .1, .95), (-.6, .2, .9)), ((.75, -.05, .45), (1, 0, .5)), ((-.05, -.72, .32), (0, -1, .5)), ((-.8, -.1, .4), (-1, 0, .5))]
        for i, (p, d) in enumerate(D):
            d = np.array(d, float); d /= np.linalg.norm(d); p = np.array(p)
            for k in range(4):
                q = p + r.normal(0, .09, 3) - d * .05; e = d + r.normal(0, .35, 3); L = r.uniform(.16, .40) * (1.15 if k == 0 else .8)
                if tp == 'c': o.cristal(q, q + e * L, r.uniform(.045, .085), m)
                else: g = o.g('ouro', cor=m, ch='m', res=.02); g.sujo = .4; g.gasto = 1.; g.caixa(q + d * .05, r.uniform(.05, .10, 3), .015, R=rot(*r.uniform(-60, 60, 3)), cor=o.cc(m, .2))
        if tp == 'c': o.gs['cristal'].brilho = .22 if t > 4 else 0
    return f
CP = {1: ('#7d6f5c', None, None), 2: ('#5e665a', None, None), 3: ('#6a5140', None, None), 4: ('#8d7f6b', None, None), 5: ('#38333c', None, '#4a3f6a'), 6: ('#6f7a8c', ('#b9c3cf', .40), None), 7: ('#6a2e22', None, None), 8: ('#8a8896', None, '#4a93a6')}
def _pedra(t):   # afloramento de pedra de corte: blocos quadrados saindo da rocha
    def f(o):
        c, tp, cr = CP[t]; rochas(o, MIN[:1] + MIN[2:4], c, tp, .25 if t < 4 else 0); r = o.r; g = o.g('pedra')
        for i, (p, h, a) in enumerate((((-.55, -.25, .30), (.40, .34, .30), 12), ((-.35, -.15, .82), (.30, .26, .22), -20), ((.25, -.55, .22), (.34, .24, .22), 35), ((.62, .1, .62), (.24, .28, .20), 8), ((-.05, .1, 1.25), (.26, .24, .17), 28), ((.85, -.45, .13), (.18, .15, .13), 50))): Z.bloco(g, p, h, r, cor=H(c, r.uniform(1., 1.25)), R=rot(r.normal(0, 5), r.normal(0, 5), a), q=.02)
        if cr: [o.cristal(p, np.array(p) + e, .06, cr) for p, e in (((0, -.3, .9), (.1, -.25, .3)), ((.5, -.3, .5), (.25, -.2, .3)), ((-.7, 0, .6), (-.2, 0, .35)), ((.1, .2, 1.3), (.05, 0, .32)))]
    return f
def cristal(o, cor='#4f8aa8', luz=.35):
    rochas(o, [((C(a) * .42, S(a) * .45, .06), (.34, .30, .24), 9) for a in np.arange(6) * T2 / 6], '#413b40', None, 0); r = o.r; o.cristal((0, 0, .0), (.05, .05, 2.12), .26, cor)
    for i in range(9): a = i * 2.4; R = r.uniform(.18, .42); L = r.uniform(.6, 1.5) * (1.2 - R); p = np.array((C(a) * R, S(a) * R, 0)); o.cristal(p, p + (C(a) * L * .38, S(a) * L * .38, L), r.uniform(.09, .17), cor)
    o.gs['cristal'].brilho = luz
def cristal_luz(o): cristal(o, '#7a4fb0', .5)
def cogumelos(o, cor='#7a2a1c', luz=0):
    g = o.g('planta', cor=cor, res=.007); h = o.g('osso', cor='#8a7d66', res=.007, ch='p'); h.relevo = .5; o.lama = 0
    for x, y, a, r in ((0, 0, .40, .20), (.20, .08, .24, .12), (-.16, .12, .17, .09), (.05, -.18, .13, .07), (-.12, -.10, .22, .08)):
        h.cap((x, y, -.02), (x + .02, y, a), r * .22, r * .16); c = np.array((x + .02, y, a)); g._add(lambda P, c=c, r=r: np.maximum(d_elip(P, c, (r, r, r * .75)), (c[2] - .02 * r / .2 - P[:, 2] + .12 * np.hypot(P[:, 0] - c[0], P[:, 1] - c[1]))) * .8, (c - r, c + r), o.cc(cor, .1), 'raiz', False); [h.elip(c + np.array((C(k * 2.4) * r * .55 * (k % 3) / 2, S(k * 2.4) * r * .55 * (k % 3) / 2, r * .72 * math.sqrt(max(0, 1 - (.55 * (k % 3) / 2) ** 2)))), r * .09, cor=hexa('#a89c84')) for k in range(8)]; 
    g.brilho = luz
def cogumelos_azul(o): cogumelos(o, '#2f8a96', .6)
# ================================================================ árvores: tronco esculpido e copa de cartões
VD = lambda c: np.array(hexa(c)); PAL = dict(verde=('#5f6b34', '#4d5c2c', '#6f7638'), escuro=('#3d4a28', '#465230', '#34402a'), oliva=('#737236', '#5f6330', '#807a44'), amarelo=('#b8862a', '#a87420', '#c79a3a'), rosa=('#96506a', '#a8647a', '#7d3f58'), branco=('#a59c98', '#b5aeaa', '#8f8784'), roxo=('#5f4680', '#4f3a70', '#75589a'), vermelho=('#8f3a1e', '#7a2e1a', '#a04c24'), lilas=('#9a8fae', '#ada4bd', '#83789a'), seco=('#7a6540', '#6a5838', '#8a7448'), azul=('#4a5478', '#3d4868', '#5a628a'), neve=('#a9b3bd', '#8f9aa6', '#5a6660'), junco=('#6a6a3a', '#585c32', '#7a7444'))
pal = lambda n: [VD(c) for c in PAL[n]]
def tronco(o, h, r0, cor, sem=3, ab=.75, niv=2, ini=.42, raiz=True, L0=.55, musgo=.25, torto=.16, res=.03, alvo=1100, filhos=4, sobe=.25):
    """Tronco com galhos que abrem; devolve as pontas (onde vai a folha)."""
    r = np.random.default_rng(sem); g = o.g('casca', cor=cor, k=.045, res=res); g.musgo = musgo; g.alvo = alvo; pts = []
    def ramo(p, d, R0, L, n, nv):
        p = np.array(p, float); d = np.array(d, float); d /= np.linalg.norm(d)
        for i in range(n):
            d = d + r.normal(0, torto * (1 + .4 * nv), 3) + (0, 0, .06); d /= np.linalg.norm(d); q = p + d * L / n; a, b = (R0 * (1 - .62 * (i + k) / n) for k in (0, 1)); g.cap(p, q, max(a, .018), max(b, .014), cor=o.cc(cor, .1)); t = (i + 1) / n
            if nv < niv and t >= (ini if nv == 0 else .4):
                for _ in range(1 if nv else max(1, round(filhos / (n * (1 - ini) + 1)))): an = r.uniform(0, T2) if nv else (len(pts) + i) * 2.4 + r.uniform(-.4, .4); e = np.array((C(an), S(an), 0)); ramo(q, d * (1 - ab) + e * ab + (0, 0, sobe), b * .72, L * L0 * r.uniform(.8, 1.15), max(3, n - 2), nv + 1)
            p = q
        pts.append(p)
    ramo((0, 0, -.1), (r.normal(0, .06), r.normal(0, .06), 1), r0, h, 6, 0)
    if raiz:
        for i in range(6): a = i * T2 / 6 + r.normal(0, .2); u = np.array((C(a), S(a), 0)); L = r0 * r.uniform(2.6, 3.6); g.cap((0, 0, r0 * 1.8), u * r0 * .9 + (0, 0, r0 * .7), r0 * .6, r0 * .42); g.cap(u * r0 * .9 + (0, 0, r0 * .7), u * L + (0, 0, -.06), r0 * .42, r0 * .10)
    return pts
def frondosa(o, h, larg, cores, casca='#4a3b2c', cel='copa', sem=3, q=96, tam=.52, tr=.44, r0=.17, ach=.62, nuv=6, raio=.40, **k):
    """Árvore de copa: o tronco abre em braços e cada braço carrega uma nuvem de folhas; as nuvens se encostam e deixam vãos com sombra entre elas."""
    tr = (h * tr + 1.45) / (h + 1.45); h += 1.45; r0 *= 1.12   # copa no alto: da câmera do jogo se vê o tronco inteiro e o chão limpo embaixo
    r = np.random.default_rng(sem + 1); o.copa.r = r; g = o.g('casca', cor=casca, k=.05, res=.03); g.musgo = .25; g.alvo = 1000; R = larg / 2; cz = h - R * ach * .95; T = np.array((r.normal(0, .12), r.normal(0, .12), h * tr))
    pt = lambda A, B, B2, n: [(1 - t) ** 2 * A + 2 * t * (1 - t) * B + t * t * B2 for t in np.linspace(0, 1, n)]
    def galho(P, a, b): [g.cap(P[i], P[i + 1], a + (b - a) * i / (len(P) - 1), a + (b - a) * (i + 1) / (len(P) - 1), cor=o.cc(casca, .10)) for i in range(len(P) - 1)]
    galho(pt(np.array((0, 0, -.12)), np.array((r.normal(0, .16), r.normal(0, .16), h * tr * .5)), T, 6), r0 * 1.12, r0 * .74)
    for i in range(6): a = i * T2 / 6 + r.normal(0, .22); u = np.array((C(a), S(a), 0)); L = r0 * r.uniform(2.4, 3.8); g.cap((0, 0, r0 * 1.9), u * r0 * .9 + (0, 0, r0 * .7), r0 * .62, r0 * .44); g.cap(u * r0 * .9 + (0, 0, r0 * .7), u * L + (0, 0, -.07), r0 * .44, r0 * .10)
    N = [(np.array((r.normal(0, .08), r.normal(0, .08), cz + R * ach * .52)), 1.10)]
    for i in range(nuv): a = i * T2 / nuv + r.normal(0, .20); b = R * r.uniform(.52, .66); N.append((np.array((C(a) * b, S(a) * b, cz + R * ach * r.uniform(-.16, .20))), r.uniform(.86, 1.08)))
    for i in range(nuv // 2): a = (i + .5) * T2 / (nuv // 2) + r.normal(0, .25); b = R * r.uniform(.30, .74); N.append((np.array((C(a) * b, S(a) * b, cz - R * ach * r.uniform(.42, .60))), r.uniform(.60, .74)))
    qn = q / sum(e * e for _, e in N); meio = np.array((0, 0, cz - R * ach * .5))
    for i, (c, e) in enumerate(N):
        galho(pt(T - (0, 0, r.uniform(0, .25) * h * tr if i else 0), T * (.55, .55, .8) + c * (.45, .45, .2), c, 5), r0 * (.62 if e > .8 else .42), .03)
        x = R * raio * e; o.copa.bola(c, (x, x, x * .66), max(5, round(qn * e * e)), cel, [k * (1.0 if e > .8 else .86) for k in cores], tam * r.uniform(.9, 1.05) * (1 if e > .8 else .85), centro=c * .62 + meio * .38, baixo=-.12)
    o.copa.bola((0, 0, cz - R * ach * .10), (R * .52, R * .52, R * ach * .42), int(q * .14), cel, [x * .42 for x in cores], tam, baixo=-.9)
def pinheiro(o, h=5.4, larg=2.8, cores=None, casca='#3f3128', cores2=None, sem=5, nb=9):
    h += 1.2; tronco(o, h * .74, .17, casca, sem, niv=0, torto=.03, alvo=500, musgo=.2); r = np.random.default_rng(sem); cores = cores or pal('escuro')
    for i in range(nb):
        t = i / (nb - 1); z = 2.45 + (h - 3.05) * t; R = (larg / 2) * (1 - t) ** .85 + .26; q = max(5, int(9 - 4 * t))
        for j in range(q): a = j * T2 / q + i * 1.3 + r.normal(0, .12); u = np.array((C(a), S(a), 0)); lat = np.array((-S(a), C(a), 0)); L = R * r.uniform(.88, 1.1); d = u * C(.42) + np.array((0, 0, -S(.42) * (1 - .5 * t))); cr = cores[int(r.integers(len(cores)))] * r.uniform(.8, 1.2) * (.75 + .35 * t); o.copa.cartao('pinho', np.array((0, 0, z + .22)) + u * .03, lat * L * .52, d * L * .54, np.clip(cr, 0, 1), u * .6 + (0, 0, .8), .5 + .5 * t, True)
    o.gs['casca'].cap((0, 0, h * .62), (0, 0, h - .45), .065, .03, cor=o.cc(casca, .1))   # guia do pinheiro: liga o tronco à ponta
    for k in range(5): a = k * T2 / 5; o.copa.cartao('pinho', (0, 0, h - .22), np.array((-S(a), C(a), 0)) * .24, (C(a) * .17, S(a) * .17, -.24), np.clip(cores[0] * 1.1, 0, 1), (C(a), S(a), .6), 1, True)
def acacia(o): frondosa(o, 4.6, 4.0, pal('oliva'), '#5a4632', 'fina', 4, 110, .58, .56, .15, .30, nuv=7, raio=.36)
def carvalho(o): frondosa(o, 4.6, 3.8, pal('verde'), '#4a3b2c', 'copa', 3)
def carvalho_b(o): frondosa(o, 3.8, 3.2, pal('oliva'), '#4a3b2c', 'copa', 8, 84, .48)
def ipe(cor, sem, h, l): return lambda o: frondosa(o, h, l, pal(cor), '#54463a', 'florada', sem, 96, .50, .42, .15)
def salgueiro(o):
    frondosa(o, 3.95, 2.7, pal('junco'), '#4a4030', 'copa', 9, 70, .46, .48, .20, ach=.6); r = np.random.default_rng(3)
    for i in range(20): a = i * T2 / 20 + r.normal(0, .1); R = r.uniform(1.0, 1.35); u = np.array((C(a), S(a), 0)); L = r.uniform(.95, 1.45); z = 4.35 + r.uniform(-.1, .3); o.copa.cartao('salgueiro', u * R + (0, 0, z - L), np.array((-S(a), C(a), 0)) * .36, (u[0] * -.10, u[1] * -.10, L), pal('junco')[i % 3] * r.uniform(.75, 1.15), u + (0, 0, .6), 1.4)
def buriti(o):
    g = o.g('casca', cor='#5d4d38', res=.022); g.alvo = 900; P = [(0, 0, -.1), (.06, 0, 1.2), (.02, .05, 2.5), (.08, 0, 3.7)]; [g.cap(a, b, .17 - .02 * k, .15 - .02 * k) for k, (a, b) in enumerate(zip(P, P[1:]))]; [g.toro((.05 * S(z), 0, z), .15 - .015 * z / 1.2, .022) for z in np.arange(.2, 3.6, .24)]; r = np.random.default_rng(2)
    for i in range(20): a = i * 2.4; el = .95 - 1.25 * i / 20; u = np.array((C(a) * C(el), S(a) * C(el), S(el))); L = r.uniform(.72, .86); c = np.array((.08, 0, 3.7)); lat = np.array((-S(a), C(a), 0)); cr = pal('verde')[i % 3] * r.uniform(.8, 1.15) * (1 if i < 15 else .8); o.copa.cartao('palma', c, lat * .46, u * L, cr, u + (0, 0, 1), .8, True, .10)
    [o.pedra((.08 + C(a) * .2, S(a) * .2, 3.5), .09, 'planta', '#6a2f1a') for a in np.arange(7) * T2 / 7]
def morta(o, casca='#3d342b', alt=1., topo=None): 
    p = tronco(o, 3.3 * alt, .19, casca, 11, .8, 2, .30, alvo=1700, torto=.22, L0=.6, filhos=6, res=.024); o.gs['casca'].topo = topo; r = np.random.default_rng(1)
    for q in p[:-1]: a = r.uniform(0, T2); o.copa.cartao('galhos', q - (0, 0, .05), np.array((C(a), S(a), 0)) * .36, (r.normal(0, .1), r.normal(0, .1), .34), VD('#4a3f34') * .8, (0, 0, 1), .4, True)
def morta_b(o): morta(o, '#4b3a30', .84)
def morta_c(o): morta(o, '#2c2826', .95); [o.cristal((x, y, z), (x * 1.2, y * 1.2, z + .4), .06, '#5a3f8a') for x, y, z in ((.2, -.2, 0), (-.25, .1, 0), (.1, .28, 0))]
def mandacaru(o):
    g = o.g('planta', cor='#43512c', res=.014, k=.03); g.dir = (0, 0, 1)
    def braco_(P, R):
        P = [np.array(p, float) for p in P]
        def d(X):
            m = np.full(len(X), 9.)
            for a, b in zip(P, P[1:]): v = b - a; L = np.linalg.norm(v); u = v / L; t = np.clip((X - a) @ u, 0, L); q = X - a - t[:, None] * u; e1 = np.cross(u, (.3, 1, .2)); e1 /= np.linalg.norm(e1); e2 = np.cross(u, e1); th = np.arctan2(q @ e2, q @ e1); m = np.minimum(m, np.linalg.norm(q, axis=1) - R * (1 + .16 * np.cos(th * 8)))
            return m * .8
        A = np.array(P); g._add(d, (A.min(0) - R * 1.3, A.max(0) + R * 1.3), None, 'raiz', False)
    braco_([(0, 0, -.05), (.02, 0, 1.3), (0, 0, 2.42)], .19); braco_([(.1, 0, .85), (.46, .02, .95), (.55, .02, 1.25), (.54, .02, 1.75)], .125); braco_([(-.1, 0, 1.2), (-.42, 0, 1.32), (-.50, 0, 1.6), (-.50, 0, 2.2)], .12); [o.copa.cartao('flor', c, (.10, 0, 0), (0, .10, 0), VD('#b0485a'), (0, 0, 1), 0, dobra=-.3) for c in ((0, 0, 2.63), (.54, .02, 1.90))]
    r = o.r; [o.copa.cartao('galhos', (x, y, z), (.06, 0, 0), (0, 0, .06), VD('#a89a78'), (0, -1, .5), 0) for x, y, z in ()]
def arbusto(o, cores=None, cel='copa', q=22, seco=False): 
    cores = cores or pal('verde'); r = o.copa.r; o.copa.bola((0, 0, .26), (.52, .42, .36), q, cel, cores, .33, baixo=-.1); g = o.g('casca', cor='#4a3a2a', res=.02); g.alvo = 160; [g.cap((0, 0, 0), (C(a) * .34, S(a) * .28, .42), .03, .012) for a in np.arange(5) * T2 / 5]
def arbusto_seco(o):
    g = o.g('casca', cor='#4a3a2a', res=.02); g.alvo = 200; [g.cap((0, 0, 0), (C(a) * .30, S(a) * .26, .40), .03, .010) for a in np.arange(6) * T2 / 6]
    for i in range(9): a = i * T2 / 9 * 2; o.copa.cartao('seca', (C(a) * .14, S(a) * .12, .0), np.array((-S(a), C(a), 0)) * .42, (C(a) * .22, S(a) * .2, .36), pal('seco')[i % 3] * o.r.uniform(.7, 1.1), (C(a), S(a), 1), .6, True)
    for i in range(5): a = i * 2.51; o.copa.cartao('seca', (C(a) * .12, S(a) * .10, .30 + .03 * i), (.30 * C(a), .30 * S(a), .05), (-.28 * S(a), .28 * C(a), .08), pal('seco')[i % 3] * o.r.uniform(.8, 1.1), (C(a) * .3, S(a) * .3, 1), .8, dobra=-.3)
def tufos(o, cel, cores, q, R, larg, alt, incl=.35, col2=None):
    r = o.copa.r
    for i in range(q): a = i * 2.4 + r.uniform(-.3, .3); b = R * math.sqrt((i + .3) / q); t = r.uniform(0, math.pi); u = np.array((C(t), S(t), 0)); h = alt * r.uniform(.75, 1.15); o.copa.cartao(cel, (C(a) * b, S(a) * b, -.02), u * larg * r.uniform(.85, 1.15), (C(a) * incl * h * b / max(R, .01), S(a) * incl * h * b / max(R, .01), h / 2), cores[i % len(cores)] * r.uniform(.8, 1.2), (C(a) * .3, S(a) * .3, 1), 1, True)
def tufo(o): tufos(o, 'capim', [np.array((1., 1, 1)) * .92], 3, .10, .30, .50, .5)
def tufo_alto(o): tufos(o, 'capim', pal('oliva'), 4, .16, .36, .86, .4)
def flores_(cor, sem): 
    def f(o): tufos(o, 'capim', pal('verde'), 2, .08, .18, .30); r = np.random.default_rng(sem); [o.copa.cartao('flor', (C(a) * R, S(a) * R, z), (.085, 0, 0), (0, .085, 0), VD(cor) * r.uniform(.85, 1.1), (C(a) * .3, S(a) * .3, 1), 1, dobra=-.35) for a, R, z in ((0.3, .06, .38), (2.2, .13, .30), (4.2, .13, .26), (5.4, .15, .32))]
    return f
def samambaia(o): r = o.copa.r; [o.copa.cartao('samambaia', (0, 0, .02), np.array((-S(a), C(a), 0)) * .24, np.array((C(a) * C(e), S(a) * C(e), S(e))) * .36, pal('escuro')[i % 3] * r.uniform(1.0, 1.45), (C(a) * .4, S(a) * .4, 1), .8, True, .12) for i, (a, e) in enumerate([(k * 2.4, .25 + .6 * (k / 11)) for k in range(11)])]
def junco(o): tufos(o, 'junco', pal('junco'), 6, .24, .40, 1.5, .25)
def _fibra(t):
    C_ = {1: 'junco', 2: '#a8a05a', 3: '#a89f8c', 4: '#8f2a3a', 5: '#5a3a8a', 6: '#9aa3b0', 7: '#a03a1c', 8: '#b0a0c8'}[t]
    def f(o):
        h = .95 + .07 * t; tufos(o, 'capim', pal('verde' if t < 5 else 'escuro'), 6, .45, .42, h * .7, .4); c = pal('oliva') if t == 1 else [VD(C_), VD(C_) * .85, VD(C_) * 1.1]; tufos(o, 'flores', [np.clip(x, 0, 1) for x in c], 7, .52, .40, h * 1.05, .35); r = o.copa.r
        if t > 1:
            for i in range(9): a = i * 2.4; R = .62 * math.sqrt((i + 1) / 9); o.copa.cartao('flor', (C(a) * R, S(a) * R, h * r.uniform(.75, 1.05)), (.10, 0, 0), (0, .10, 0), np.clip(c[i % 3] * 1.15, 0, 1), (C(a) * .4, S(a) * .4, 1), 1, dobra=-.35)
    return f
def fibra_vazia(o): tufos(o, 'capim', pal('seco'), 2, .06, .16, .22)
def broto(o): r = o.copa.r; [o.copa.cartao('larga', (x + r.normal(0, .04), y + r.normal(0, .04), .09), (.10, 0, 0), (0, .10, .02), pal('verde')[k % 3] * 1.2, (0, 0, 1), .5, dobra=-.3) for k, (x, y) in enumerate([(-.75 + .5 * i, -.75 + .5 * j) for i in range(4) for j in range(4)])]
def fileiras(n, R=.85): return [(-R + 2 * R * i / (n - 1), -R + 2 * R * j / (n - 1)) for i in range(n) for j in range(n)]
def _planta(t):
    def f(o):
        r = o.copa.r; ct = o.copa.cartao; frutos = lambda L, e, cor, mat='planta', ch='f': [(o.g(mat, cor=cor, ch=ch, res=.02).elip(p, e, cor=o.cc(cor, .15))) for p in L]; pe = lambda L, h, w=.022: [o.g('casca', cor='#4a5030', res=.02).cap((x, y, 0), (x + r.normal(0, .03), y + r.normal(0, .03), h), w, w * .6) for x, y in L]
        F = fileiras(4)
        if t == 2: [ct('espiga', (x + r.normal(0, .06), y, 0), np.array((C(a), S(a), 0)) * .34, (0, 0, .82), pal('oliva')[k % 3] * r.uniform(.95, 1.3), (0, 0, 1), 1, True) for k, (x, y) in enumerate(F) for a in (r.uniform(0, 3.1),)]
        elif t == 3: pe(F[::2], .85); [ct('larga', (x, y, .92 + .1 * k), np.array((C(a), S(a), 0)) * .34, np.array((-S(a), C(a), 0)) * .34, pal('verde')[k] * r.uniform(.8, 1.1), (0, 0, 1), 1, dobra=.25) for x, y in F[::2] for k in range(2) for a in (r.uniform(0, 6),)]
        elif t == 4: L = [(x, y, .13) for x, y in fileiras(3, .75)]; g = o.g('planta', cor='#9a4f1a', res=.022); [g._add(lambda P, c=np.array(c): (d_elip(P, c, (.20, .20, .15)) + .022 * np.abs(np.cos(np.arctan2(P[:, 1] - c[1], P[:, 0] - c[0]) * 5)) ** .5) * .8, (np.array(c) - .24, np.array(c) + .24), o.cc('#9a4f1a', .18), 'raiz', False) for c in L]; [ct('larga', (x + C(a) * .3, y + S(a) * .3, .16 + .06 * k), (.24, 0, 0), (0, .24, 0), pal('escuro')[k % 3] * 1.3, (0, 0, 1), .5, dobra=.2) for x, y, _ in L for k in range(2) for a in (r.uniform(0, 6),)]
        elif t == 5: [ct('flores', (x, y, 0), np.array((C(a), S(a), 0)) * .30, (0, 0, .46), pal('verde')[k % 3] * r.uniform(.8, 1.2), (0, 0, 1), 1, True) for k, (x, y) in enumerate(F) for a in (0.3, 1.9)]; [ct('copa', (x, y, .5), (.26, 0, 0), (0, .26, 0), pal('escuro')[k % 3] * 1.2, (0, 0, 1), 1, dobra=.3) for k, (x, y) in enumerate(F)]; frutos([(x + r.normal(0, .12), y + r.normal(0, .12), .55) for x, y in F for _ in (0, 1)], .035, '#6a1f24')
        elif t == 6: L = [(-.55, -.5), (.6, -.45), (-.45, .6), (.55, .55), (0, 0)]; pe(L, 1.2, .05); [ct('palma', (x, y, 1.18), np.array((-S(a), C(a), 0)) * .22, np.array((C(a) * .9, S(a) * .9, .35)) * .30, pal('verde')[k % 3], (0, 0, 1), 1, True) for x, y in L for k, a in enumerate(np.arange(7) * T2 / 7)]; frutos([(x + C(a) * .10, y + S(a) * .10, z) for x, y in L for a, z in ((0, .95), (2, 1.05), (4, .85))], (.06, .06, .10), '#a8701e')
        elif t == 7: [ct('copa', (x, y, .36 + .2 * k), np.array((.25, 0, .05)), np.array((0, .25, .05)), pal('verde')[k] * r.uniform(.8, 1.1), (0, 0, 1), 1, dobra=.3) for x, y in F for k in range(2)]; pe(F, .4, .015); frutos([(x + r.normal(0, .13), y + r.normal(0, .13), r.uniform(.35, .62)) for x, y in F for _ in range(3)], (.024, .024, .065), '#a01c10')
        else: [ct('flores', (x, y, 0), np.array((C(a), S(a), 0)) * .28, (0, 0, .44), VD('#7a4a9a') * r.uniform(.8, 1.2), (0, 0, 1), 1, True) for x, y in F for a in (.3, 1.9)]; [ct('flor', (x + r.normal(0, .08), y + r.normal(0, .08), .80), (.11, 0, 0), (0, .11, 0), VD('#8a5ab0') * r.uniform(.9, 1.2), (0, 0, 1), 1, dobra=-.3) for x, y in F]
    return f
def madeira_1(o): p = tronco(o, 1.5, .10, '#5a4634', 5, .7, 1, .3, alvo=500, res=.02); o.copa.bola((0, 0, .38), (.58, .48, .34), 22, 'copa', pal('oliva'), .32, baixo=-.1)
MD = {2: ('oliva', '#5d4c38', 4.0, 3.1, 21), 3: ('verde', '#54402c', 4.8, 3.7, 22), 5: ('roxo', '#40343a', 5.3, 4.1, 24), 6: ('amarelo', '#6a5a44', 5.6, 4.4, 25), 7: ('vermelho', '#3c2a24', 5.45, 4.3, 26), 8: ('lilas', '#8a8478', 6.0, 4.5, 27)}
def _madeira(t):
    if t == 4: return lambda o: pinheiro(o, 6.0, 4.0, pal('escuro'), '#4a3528', sem=9, nb=10)
    return lambda o: frondosa(o, MD[t][2], MD[t][3], pal(MD[t][0]), MD[t][1], 'florada' if t == 8 else 'copa', MD[t][4], 104, .56, .44, .19)
F_ = dict(casa_a=casa_a, casa_b=casa_b, casa_c=casa_c, casa_torre=casa_torre, prefeitura=prefeitura, forja=forja, fornalha=fornalha, serraria=serraria, curtume=curtume, tear=tear, cantaria=cantaria, mercado=mercado, banco=banco, estabulo=estabulo, muralha=muralha, torre=torre_, portao=portao, fonte=fonte, poco=poco, tenda=tenda, tenda_b=tenda_b, fogueira=fogueira, totem=totem, palicada=palicada, cerca=cerca, poste=poste, barraca=barraca, barraca_b=barraca_b, carroca=carroca, bau=bau, bau_aberto=bau_aberto, portal=portal, ponte=ponte, caixotes=caixotes, barris=barris,
 m_piso=m_piso, m_parede=m_parede, m_nicho=m_nicho, m_mureta=m_mureta, m_pilar=m_pilar, m_braseiro=m_braseiro, arquibancada=arquibancada, trono=trono, entrada=entrada, coroa=coroa, arco_ruina=arco_ruina, muro_ruina=muro_ruina, coluna=coluna, coluna_inteira=coluna_inteira, ossada=ossada, tronco_caido=tronco_caido, toco=toco, placa_venda=placa_venda, cocho=cocho, ninho=ninho, colmeia=colmeia, canteiro=canteiro, boia=boia,
 seixos=seixos, pedra_vazia=pedra_vazia, cristal=cristal, cristal_luz=cristal_luz, cogumelos=cogumelos, cogumelos_azul=cogumelos_azul, acacia=acacia, carvalho=carvalho, carvalho_b=carvalho_b, ipe_amarelo=ipe('amarelo', 12, 4.8, 3.9), ipe_rosa=ipe('rosa', 13, 5.0, 4.0), ipe_branco=ipe('branco', 14, 4.4, 3.5), salgueiro=salgueiro, buriti=buriti, morta=morta, morta_b=morta_b, morta_c=morta_c, mandacaru=mandacaru, pinheiro=pinheiro, pinheiro_neve=lambda o: pinheiro(o, 5.5, 2.9, pal('neve')), pinheiro_luz=lambda o: pinheiro(o, 5.5, 2.9, pal('azul'), '#2f2a30'),
 arbusto=arbusto, arbusto_seco=arbusto_seco, tufo=tufo, tufo_alto=tufo_alto, flor_a=flores_('#b0a48c', 1), flor_b=flores_('#9a3040', 2), flor_c=flores_('#b08024', 3), samambaia=samambaia, junco=junco, fibra_vazia=fibra_vazia, broto=broto, madeira_1=madeira_1)
F_.update({n: _rocha(n) for b in CR for n in (b, b + '_grande') if n != 'rocha_luz_grande'}); F_.update({f'minerio_{t}': _minerio(t) for t in CM}); F_.update({f'pedra_{t}': _pedra(t) for t in CP}); F_.update({f'fibra_{t}': _fibra(t) for t in range(1, 9)}); F_.update({f'planta_{t}': _planta(t) for t in range(2, 9)}); F_.update({f'madeira_{t}': _madeira(t) for t in range(2, 9)})
GRANDE = set('casa_a casa_b casa_c casa_torre prefeitura forja fornalha serraria curtume tear cantaria mercado banco estabulo muralha torre portao trono entrada arquibancada'.split())
AG = dict(pedra=2300, telha=1900, madeirax=700, madeiray=500, madeiraz=900, madeira=600, reboco=350, ferro=700, ferrob=250, luz=220, pano=420, ouro=260, palha=400, casca=400, terra=200, cristal=300, couro=260, planta=300, osso=500)
MEDIO = dict(pedra=900, telha=600, madeirax=380, madeiray=380, madeiraz=420, ferro=420, luz=160, pano=520, ouro=200, palha=260, casca=600, terra=200, cristal=520, couro=200, planta=420, osso=700, neve=100)
PEQ = dict(rocha=260, seixos=110, pedra_vazia=200, cerca=0, m_piso=420, m_mureta=700, m_parede=3000, m_nicho=3200, m_pilar=900)
TX = dict(prefeitura=1536, mercado=1536, portao=1536, casa_torre=1536, muralha=1024, m_parede=1024, m_nicho=1024, m_piso=1024)
def fazer(raiz, n, px=None):
    g_ = n in GRANDE; base = n.replace('_neve', '').replace('_rubra', '').replace('_cinza', '').replace('_luz', ''); al = dict(AG if g_ else MEDIO)
    if n.startswith('rocha'): al['pedra'] = 520 if 'grande' in n else 280
    if n in PEQ and PEQ[n]: al = {k: min(v, PEQ[n]) for k, v in al.items()}
    if n.startswith('m_') and n in PEQ: al['pedra'] = PEQ[n]
    if n in ('arco_ruina', 'muro_ruina', 'coluna', 'coluna_inteira', 'totem'): al['pedra'] = 2000
    if n in ('torre', 'portao', 'casa_torre'): al['pedra'] = 5200
    if n in ('bau', 'bau_aberto', 'barris', 'caixotes'): al.update(madeira=900, madeirax=900, madeiray=700, madeiraz=1100)
    if n.startswith('tenda'): al['pano'] = 1100
    if n in ('coroa', 'boia'): al = {k: min(v, 700) for k, v in al.items()}
    limpar(); o = Obra(sum(map(ord, base)) % 997, res=.036 if g_ else .024, alvo=al); F_[n](o); gs = o.pronto(); objs = []; px = px or TX.get(n, 1024 if g_ else 512)
    for g in gs:
        if n.startswith('madeira') or 'casca' == g.mat and not g.alvo: g.alvo = g.alvo or 900
        if not getattr(g, 'alvo', 0): g.alvo = al.get(g.mat, 400)
        li = getattr(g, 'listra', None)
        if li: f, c2 = li; c1 = np.array(g.cor); g.pinta = lambda P, f=f, c1=c1, c2=np.array(c2): c1 + f(P)[:, None] * (c2 - c1)
    if gs:
        # tamanho do grão: peça grande vista de longe tem relevo maior
        d = esculpe(n, gs, px, escala=dict(casa=2.2).get(n[:4], 2.2 if g_ else 1.5), sombra=14); objs.append(leve(d, gs, f'{raiz}/texturas/c'))
    if o.copa.F: objs.append(o.copa.objeto())
    T = sum(len(x.data.polygons) for x in objs); V = np.concatenate([np.array([v.co[:] for v in x.data.vertices]) for x in objs])
    if len(objs) > 1: bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in objs]; bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); objs = [objs[0]]; objs[0].data.color_attributes.active_color_index = 0
    objs[0].name = n; objs[0].data.name = n; exportar(f'{raiz}/modelos/{n}.glb', objs); print('PRONTO', n, 'tri', T, 'tam', np.round(np.ptp(V, 0), 2)[[0, 2, 1]], flush=True)
if __name__ == '__main__':
    import subprocess, time
    L = sys.argv[2].split(','); L = list(F_) if L == ['todos'] else L; px = int(sys.argv[3]) if len(sys.argv) > 3 else None
    if len(L) == 1: fazer(sys.argv[1], L[0], px); os._exit(0)
    fila = sorted(L, key=lambda n: (n not in GRANDE)); vivos = []   # quatro de cada vez, um processo por peça
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, sys.argv[1], n] + sys.argv[3:], stdout=open(f'{os.environ.get("TMPDIR", "/tmp")}/obra_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.4)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{os.environ.get("TMPDIR", "/tmp")}/obra_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + ' ' + ' | '.join(t.splitlines()[-3:]), round(time.time() - v[1]), 's', flush=True)
