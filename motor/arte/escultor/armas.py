"""Armas, escudos, ferramentas e peças de mão esquerda, esculpidas no mesmo método da gente e do cenário.
20 linhas x 8 formas: a comum, b nobre, c relíquia (runa acesa), d de guerra (ferro bruto), e de osso, f de brasa, g coroada (ouro), h de cristal.
Punho na origem, lâmina para +Z. uso: armas.py <raiz do jogo> todos|espada_a,mao_tocha,... [px]   (NP = processos ao mesmo tempo)"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from motor import *; from motor import _uniao; import bpy
S, C, T2 = math.sin, math.cos, math.tau; V3 = lambda *a: np.array(a, float)
# papel: L lâmina, B peça bruta, M ferragem, P haste, C empunhadura, G pedra/luz
EST = dict(
    a=dict(L=('aco', '#aab0b6'), B=('ferro', '#6d6f73'), M=('ferro', '#7d6a4c'), P=('madeira', '#5b4029'), C=('couro', '#4a2f1e'), G=('cristal', '#7e2f2a')),
    b=dict(L=('aco', '#c3cad2'), B=('aco', '#8c96a4'), M=('ouro', '#b98d3c'), P=('madeira', '#3c2430'), C=('couro', '#3a1f2e'), G=('luz', '#4fc4ff')),
    c=dict(L=('aco', '#4b525e'), B=('ferro', '#3c424d'), M=('aco', '#59616f'), P=('madeira', '#241f29'), C=('couro', '#1e1a24'), G=('luz', '#56e6ff')),
    d=dict(L=('ferro', '#8b8883'), B=('ferro', '#4d4a48'), M=('ferro', '#5c4a38'), P=('madeira', '#33281e'), C=('couro', '#5a2a1e'), G=('cristal', '#8a231c')),
    e=dict(L=('osso', '#d6c8a6'), B=('osso', '#b9a580'), M=('couro', '#5b4028'), P=('osso', '#a8946c'), C=('pano', '#6b2c22'), G=('luz', '#ff3b2e')),
    f=dict(L=('ferro', '#3a2f2e'), B=('ferro', '#2b2322'), M=('ferro', '#5a2e1f'), P=('madeira', '#1d1614'), C=('couro', '#2a1712'), G=('luz', '#ff6a18')),
    g=dict(L=('aco', '#d9d5c8'), B=('ouro', '#a97f34'), M=('ouro', '#d3a441'), P=('madeira', '#5a3a26'), C=('pano', '#2c3f78'), G=('luz', '#4b9dff')),
    h=dict(L=('cristal', '#7fcdf0'), B=('cristal', '#7a63c4'), M=('aco', '#a8a0c4'), P=('madeira', '#332c50'), C=('couro', '#2a2448'), G=('luz', '#d56aff')))
TIN = dict(L=.20, B=.25, M=.45, P=0., C=0., G=0.); ALVO = dict(L=420, B=420, M=420, P=170, C=130, G=190)
def suave(P, n=6, fecha=True):   # curva que passa pelos pontos (Catmull-Rom)
    P = np.array(P, float); N = len(P); out = []
    for i in range(N if fecha else N - 1):
        a, b, c, d = (P[(i + j) % N] if fecha else P[min(max(i + j, 0), N - 1)] for j in (-1, 0, 1, 2))
        for t in np.arange(n) / n: out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out if fecha else out + [P[-1]])
def d_poli(U, V, Q):   # distância com sinal a um contorno fechado
    D = np.full(len(U), 9.); I = np.zeros(len(U), bool)
    for a, b in zip(Q, np.roll(Q, -1, 0)):
        e = b - a; wx, wz = U - a[0], V - a[1]; t = np.clip((wx * e[0] + wz * e[1]) / (e @ e + 1e-12), 0, 1); D = np.minimum(D, np.hypot(wx - e[0] * t, wz - e[1] * t)); I ^= ((a[1] > V) != (b[1] > V)) & (U < (b[0] - a[0]) * (V - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
    return np.where(I, -D, D)
class Arma:
    def __init__(s, v, cor=None): s.v = v; s.e = dict(EST[v]); s.gs = {}; s.r = np.random.default_rng(ord(v) * 7); s.luz = cor or s.e['G'][1]
    def g(s, q, cor=None, mat=None, k=.004, res=None, alvo=0):
        m, c = s.e[q] if q in s.e else (mat, cor); m = mat or m; c = c if cor is None else cor; ch = (q, m, c)
        if ch not in s.gs: s.gs[ch] = G(m, c, k, res or dict(L=.0055, G=.005).get(q, .0055), 1., gasto=.8 if s.v in 'ad' else .5, sujo=.55 if s.v in 'adef' else .3); s.gs[ch].alvo = 0; s.gs[ch].tinge = TIN.get(q, 0.); s.gs[ch].dir = (0, .03, 1)
        s.gs[ch].alvo += alvo; return s.gs[ch]
    def _a(s, g, d, lo, hi): lo, hi = np.minimum(lo, hi), np.maximum(lo, hi); g._add(d, (lo - .01, hi + .01), None, 'raiz', False); return s
    def cap(s, q, a, b, r1, r2=None, am=(1, 1, 1), **k): g = s.g(q, **k); m = max(r1, r2 or r1) * max(am); a, b = V3(*a), V3(*b); g.alvo += 60; return s._a(g, lambda P: d_cap(P, a, b, r1, r2, am), np.minimum(a, b) - m, np.maximum(a, b) + m)
    def fio(s, q, pts, r0, r1=None, am=(1, 1, 1), **k):   # chifre, galho, arame
        g = s.g(q, **k); pts = [V3(*p) for p in pts]; n = len(pts) - 1; r1 = r0 if r1 is None else r1; R = [r0 + (r1 - r0) * i / n for i in range(n + 1)]; A = np.array(pts); g.alvo += 26 * n
        return s._a(g, lambda P: _uniao(max(min(r0, r1) * .5, .001), *(d_cap(P, a, b, x, y, am) for a, b, x, y in zip(pts, pts[1:], R, R[1:]))), A.min(0) - r0 * max(am), A.max(0) + r0 * max(am))
    def elip(s, q, c, r, R=None, **k): g = s.g(q, **k); c = V3(*c); g.alvo += 90; m = max(r); return s._a(g, lambda P: d_elip(P, c, r, R), c - m, c + m)
    def bloco(s, q, c, h, ar=.006, R=None, **k):
        g = s.g(q, **k); c = V3(*c); h = np.array(h, float); g.alvo += 70; m = np.linalg.norm(h) if R is not None else h
        def d(P): p = P - c; p = p if R is None else p @ R; e = np.abs(p) - h + ar; return np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - ar + .0012 * ruido(P * 60, 4)
        return s._a(g, d, c - m, c + m)
    def torno(s, q, pr, c=(0, 0, 0), gomos=0, fundo=.0, giro=0., **k):   # perfil [(raio, z)]
        g = s.g(q, **k); c = V3(*c); Q = np.array([(0, pr[0][1])] + list(pr) + [(0, pr[-1][1])], float); Q = np.vstack((Q[1:-1], Q[1:-1][::-1] * (-1, 1))); R0 = max(p[0] for p in pr); g.alvo += 40 * len(pr)
        def d(P): p = P - c; r = np.hypot(p[:, 0], p[:, 1]); r = r + fundo * np.abs(np.cos((np.arctan2(p[:, 1], p[:, 0]) + giro * p[:, 2]) * gomos / 2)) if gomos else r; return d_poli(r, p[:, 2], Q) * .9
        return s._a(g, d, c + (-R0, -R0, pr[0][1]), c + (R0, R0, pr[-1][1]))
    def anel(s, q, c, R, r, eixo='y', am=1., **k):
        g = s.g(q, **k); c = V3(*c); i = 'xyz'.index(eixo); j = [x for x in range(3) if x != i]; g.alvo += 200; m = np.full(3, R + r); m[i] = r * am
        return s._a(g, lambda P: (lambda p: np.hypot(np.hypot(p[:, j[0]], p[:, j[1]]) - R, p[:, i] / am) - r)(P - c), c - m, c + m)
    def ponta(s, q, a, b, r, n=6, **k):   # espinho/cristal facetado
        g = s.g(q, **k); a, b = V3(*a), V3(*b); L = np.linalg.norm(b - a); R = np.array(Vector(b - a).to_track_quat('Z', 'Y').to_matrix()); f0 = s.r.uniform(0, 6); an = f0 + np.arange(n) * T2 / n; U = np.column_stack((np.cos(an), np.sin(an))); g.alvo += 44; t0 = .12 if s.v != 'h' else .45
        def d(P): p = (P - a) @ R; t = p[:, 2] / L; w = r * np.where(t < t0, .8 + .2 * t / t0, np.clip((1 - t) / (1 - t0), 0, 1)); return np.maximum((p[:, :2] @ U.T).max(1) - w, np.maximum(-p[:, 2] - r * .5, p[:, 2] - L)) * .85
        return s._a(g, d, np.minimum(a, b) - r, np.maximum(a, b) + r)
    def lamina(s, q, z, L, w, e, cu=0., po=.3, q2=1., base=1., onda=0., serra=0., x0=0., y0=0., inc=0., calha=True, fio1=False, **k):
        """Lâmina: losango com calha no meio e fio gasto. cu = curva para +X; po = parte que afina; q2 = quanto abre perto da ponta."""
        g = s.g(q, **k); sm = s.r.uniform(0, 50); g.alvo += 330; bruto = s.v in 'de'
        def d(P):
            t = np.clip((P[:, 2] - z) / L, 0, 1); cx = x0 + cu * t * t * L + inc * t * L + onda * np.sin(t * 15) * w; hw = w * (base + (q2 - base) * t) * np.where(t > 1 - po, np.sqrt(np.clip((1 - t) / po, 0, 1)) if not bruto else np.clip((1 - t) / po, 0, 1) ** .75, 1) * (1 - .10 * sst(.35, .7, ruido(np.column_stack((t * L * 24 + sm, 0 * t, np.sign(P[:, 0] - cx))), 4)))
            if serra: hw = hw * (1 - serra * np.abs((t * L / .045) % 1 - .35) * 1.4)
            u = (P[:, 0] - cx); a = np.abs(u) / np.maximum(hw, .002); ee = e * (1 - .45 * t); h = ee * np.clip(1.25 * (1 - a), 0, 1)
            if fio1: h = ee * np.clip(.9 * (1 - u / np.maximum(hw, .002)), 0, 1)   # um fio só, costas grossas
            if calha: h = h - ee * .42 * sst(.24, .14, a) * sst(.0, .06, t) * sst(.80, .62, t)
            y = np.abs(P[:, 1] - y0); return np.maximum(np.maximum((y - np.maximum(h, .0028)) * .85, np.abs(u) - hw), np.maximum(z - P[:, 2], P[:, 2] - z - L)) * .85
        m = w * max(q2, base) * (1 + onda) + .01; xs = [x0, x0 + (cu + inc) * L]; return s._a(g, d, V3(min(xs) - m, y0 - e, z), V3(max(xs) + m, y0 + e, z + L))
    def folha(s, q, pts, e, fio=.05, n=6, esp=1, y0=0., **k):
        """Chapa recortada com chanfro: grossa no miolo, afiada na borda (cabeça de machado, foice, asa). pts em (x, z)."""
        g = s.g(q, **k); Q = suave(pts, n) if n else np.array(pts, float); Q = Q * (esp, 1); g.alvo += 260
        def d(P): D = d_poli(P[:, 0], P[:, 2], Q); h = .003 + (e - .003) * np.clip(-D / fio, 0, 1) ** .8 + .0012 * ruido(P * 40, 5); return np.maximum(D, np.abs(P[:, 1] - y0) - h) * .85
        lo, hi = Q.min(0), Q.max(0); return s._a(g, d, V3(lo[0], y0 - e, lo[1]), V3(hi[0], y0 + e, hi[1]))
    # ---- peças prontas
    def cabo(s, a, b, r=.018, voltas=.022):
        g = s.g('C'); g.alvo += 330; s._a(g, lambda P: np.maximum(np.hypot(P[:, 0], P[:, 1]) - r * (1.04 + .10 * np.sin((P[:, 2] - a) / (b - a) * math.pi)) - .0022 * np.abs(np.sin((P[:, 2] / voltas + np.arctan2(P[:, 1], P[:, 0]) / T2) * math.pi)), np.maximum(a - P[:, 2], P[:, 2] - b)), V3(-r * 1.3, -r * 1.3, a), V3(r * 1.3, r * 1.3, b)); return s
    def pomo(s, z, e=1.):
        v = s.v
        if v == 'e': s.elip('B', (0, 0, z - .012), (.030 * e, .026 * e, .030 * e)); [s.elip('G', (x * e, -.024 * e, z - .010), (.006 * e,) * 3) for x in (-.011, .011)]; return s
        if v == 'h': return s.ponta('B', (0, 0, z + .01), (0, 0, z - .075 * e), .022 * e)
        s.torno('M', [(.014 * e, z - .046 * e), (.028 * e, z - .036 * e), (.031 * e, z - .018 * e), (.018 * e, z - .002), (.021 * e, z + .006)], gomos=8 if v in 'bg' else 0, fundo=.004); v in 'bcfg' and s.elip('G', (0, 0, z - .048 * e), (.013 * e,) * 3); v == 'd' and s.ponta('B', (0, 0, z - .03), (0, 0, z - .10 * e), .018 * e, 4); return s
    def haste(s, a, b, r):
        g = s.g('P'); g.alvo += 210; nd = .10 if s.v in 'ae' else .04; no = s.v == 'e'
        s._a(g, lambda P: np.maximum(np.hypot(P[:, 0] - nd * r * 2 * np.sin(P[:, 2] * 7), P[:, 1] - nd * r * 2 * np.cos(P[:, 2] * 5)) - r * (1 + nd * ruido(P * 14, 3) + (.28 * np.abs(np.cos(P[:, 2] * 13)) ** 8 if no else 0)), np.maximum(a - P[:, 2], P[:, 2] - b)), V3(-r * 1.6, -r * 1.6, a), V3(r * 1.6, r * 1.6, b))
        s.cabo(-.10, .10, r * 1.12); [s.torno('M', [(r * 1.1, z - .010), (r * 1.42, z - .006), (r * 1.42, z + .006), (r * 1.1, z + .010)]) for z in (-.108, .108)]
        if s.v == 'd': [s.torno('B', [(r * 1.08, z - .02), (r * 1.3, z - .016), (r * 1.3, z + .016), (r * 1.08, z + .02)]) for z in np.arange(.22, b - .1, .17)]
        if s.v in 'bg': [s.torno('M', [(r * 1.05, z - .03), (r * 1.25, z - .02), (r * 1.6, z), (r * 1.25, z + .02), (r * 1.05, z + .03)]) for z in (.26, b - .16)]
        if s.v == 'c': s.runas(.20, b - .10, r * 1.0, r * .9)
        if s.v == 'f': s.brasas(.18, b - .10, r * 1.0)
        return s
    def runas(s, z0, z1, y, w):   # sinais acesos dos dois lados
        n = max(2, int((z1 - z0) / .10))
        for i in range(n):
            z = z0 + (z1 - z0) * (i + .5) / n; t = s.r.integers(0, 4); h = .028; T = [[(0, -h, 0, h), (-w, h * .3, w, h * .9)], [(-w, -h, 0, h), (w, -h, 0, h)], [(0, -h, 0, h), (0, h, w, h * .3), (0, 0, w, -h * .5)], [(-w, 0, 0, h), (0, h, w, 0), (w, 0, 0, -h), (0, -h, -w, 0)]][t]
            for sd in (-1, 1): [s.cap('G', (a, sd * y, z + b), (c, sd * y, z + d), .0036, k=.001) for a, b, c, d in T]
        s.g('G').alvo = min(s.g('G').alvo, 700); return s
    def brasas(s, z0, z1, y, w=.012, cu=0., x0=0., L=1., z=0.):   # rachadura acesa em zigue-zague
        n = max(3, int((z1 - z0) / .06)); p = [(x0 + cu * ((q - z) / L) ** 2 * L + (s.r.uniform(.4, 1) * w * (-1) ** i), q) for i, q in enumerate(np.linspace(z0, z1, n + 1))]
        for sd in (-1, 1): s.fio('G', [(a, sd * y, b) for a, b in p], .0055, .0035, k=.001); [s.cap('G', (a, sd * y, b), (a + s.r.uniform(-1.3, 1.3) * w * 1.3, sd * y, b + .025), .0035, k=.001) for a, b in p[1:-1:2]]
        s.g('G').alvo = min(s.g('G').alvo, 620); return s
    def asa(s, z, e=1., q='M', y=0.):   # par de asas em chapa
        for k in (-1, 1): s.folha(q, [(.012 * e, z - .02 * e), (.09 * e, z - .005 * e), (.17 * e, z + .06 * e), (.235 * e, z + .17 * e), (.175 * e, z + .125 * e), (.16 * e, z + .155 * e), (.12 * e, z + .10 * e), (.10 * e, z + .125 * e), (.07 * e, z + .07 * e), (.012 * e, z + .05 * e)], .008, .02, 3, k, y)
        return s
    def gema(s, c, r, n=(0, -1, 0)): c, n = V3(*c), V3(*n); s.torno('M', [(r * 1.0, -r * .3), (r * 1.35, 0), (r * 1.0, r * .3)], c) if n[2] else s.elip('M', c, (r * 1.3, r * .7, r * 1.3)); return s.elip('G', c + n * r * .55, (r, r * .75, r))
    def caveira(s, c, e=1., chifre=True):
        c = V3(*c); g = s.g('L', '#cfc09c', 'osso', k=.012, alvo=420); y = lambda x, a, z: c + V3(x, a, z) * e
        s._a(g, lambda P: (lambda p: np.maximum(np.maximum(_uniao(.018, d_elip(P, y(0, .01, .03), (.075 * e, .092 * e, .08 * e)), d_elip(P, y(0, -.055, -.035), (.047 * e, .05 * e, .05 * e)), d_elip(P, y(0, -.05, -.085), (.038 * e, .036 * e, .022 * e))), -d_elip(P * (1, 1, 1), y(0, -.10, -.030), (.012 * e, .03 * e, .018 * e))), -np.minimum(d_elip(P, y(-.032, -.092, .008), (.021 * e, .035 * e, .019 * e)), d_elip(P, y(.032, -.092, .008), (.021 * e, .035 * e, .019 * e)))))(P), c - .13 * e, c + .13 * e)
        [s.elip('G', y(x, -.068, .008), (.012 * e,) * 3) for x in (-.032, .032)]; [s.cap('L', y(x, -.088, -.075), y(x, -.084, -.098), .006 * e, .003 * e, cor='#cfc09c', mat='osso') for x in np.linspace(-.024, .024, 5)]
        if chifre: [s.fio('B', [y(q * .06, .01, .06), y(q * .13, .015, .10), y(q * .175, .0, .17), y(q * .16, -.03, .24)], .026 * e, .006 * e) for q in (-1, 1)]
        return s
def fatia(z, e, d=0.): return [(.02, z - .055), (.10 * e, z - .075 * e), (.225 * e + d, z - .22 * e), (.285 * e, z - .06 * e), (.292 * e, z + .06 * e), (.225 * e + d, z + .22 * e), (.10 * e, z + .075 * e), (.02, z + .055)]
def espada(s, v):
    s.cabo(-.15, .10); s.pomo(-.15, 1.05); W, L, cu, po = dict(a=(.040, .78, 0, .28), b=(.036, .86, .12, .34), c=(.050, .92, 0, .22), d=(.066, 1.12, 0, .16), e=(.050, .88, .05, .30), f=(.054, .92, .26, .40), g=(.046, 1.0, 0, .26), h=(.052, .98, 0, .32))[v]
    if v == 'h': s.ponta('L', (0, 0, .12), (0, 0, .12 + L), .055, 5); [s.ponta('B', (q * .02, 0, .12), (q * (.11 + .02 * i), 0, .24 + .12 * i), .022) for q in (-1, 1) for i in range(2)]
    elif v == 'e':   # costela: osso com espinhos de vértebra
        s.lamina('L', .12, L, W, .017, cu, po, serra=.35, calha=False); [s.ponta('B', (cu * t * t * L - .02, 0, .14 + t * L), (cu * t * t * L - .11 + .05 * t, 0, .19 + t * L), .016, 4) for t in (.08, .26, .44, .62)]
    else: s.lamina('L', .12, L, W, .0135 if v != 'd' else .018, cu, po, q2=dict(f=1.35, a=.85, c=1.1).get(v, .9), fio1=v == 'f')
    if v == 'c': s.runas(.22, .85, .0085, .016); [s.lamina('B', .14, .34, .016, .009, x0=q * .055, inc=q * .10, calha=False) for q in (-1, 1)]
    if v == 'f': s.brasas(.22, .92, .0125, .016, cu, z=.12, L=L)
    if v in 'gb': s.fio('M', [(cu * t * t * L, 0, .13 + t * L) for t in np.linspace(0, .42, 5)], .0125, .004, (.6, 1.25, 1))
    gd = dict(a=.10, b=.115, c=.12, d=.17, e=.09, f=.10, g=.13, h=.09)[v]
    if v in 'ac': s.fio('M', [(-gd, 0, .125), (-gd * .5, 0, .108), (0, 0, .105), (gd * .5, 0, .108), (gd, 0, .125)], .013, .013); [s.elip('M', (q * gd, 0, .127), (.018, .017, .018)) for q in (-1, 1)]
    if v == 'b': s.fio('M', [(-gd, 0, .09), (-.04, 0, .108), (.04, 0, .108), (gd, 0, .14)], .013, .010); s.anel('M', (.02, 0, -.02), .115, .006); s.g('M').alvo += 60
    if v == 'd': s.bloco('M', (0, 0, .11), (gd, .02, .018)); [s.ponta('B', (q * .15, 0, .11), (q * .19, 0, .24), .020, 4) for q in (-1, 1)]; s.bloco('B', (0, 0, .20), (.036, .024, .07))
    if v in 'ef': [s.fio('B', [(0, 0, .105), (q * .06, 0, .10), (q * gd * 1.1, 0, .13), (q * gd * 1.2, 0, .19)], .019, .005) for q in (-1, 1)]
    if v == 'g': s.asa(.10, .75); s.bloco('M', (0, 0, .115), (.03, .022, .022))
    if v == 'h': s.torno('M', [(.02, .08), (.05, .10), (.045, .125), (.02, .14)], gomos=6, fundo=.012)
    s.elip('M', (0, 0, .112), (.026, .023, .024)); v != 'a' and s.gema((0, -.018, .112), .013); v != 'a' and s.gema((0, .018, .112), .013, (0, 1, 0))
def machado(s, v):
    s.haste(-.36, .62, .021); s.pomo(-.36); z = .45; e, d2, du = dict(a=(1., 0, 0), b=(1.05, .015, 0), c=(1.2, .03, 1), d=(1.32, 0, 1), e=(1.1, .05, 0), f=(1.25, .06, 0), g=(1.1, .03, 1), h=(1.1, .02, 1))[v]
    if v == 'h': [s.ponta('L', (q * .02, 0, z + b * .3), (q * (.30 - .04 * abs(i - 2)), 0, z + b), .042) for q in (-1, 1) for i, b in enumerate((-.16, -.08, .0, .10, .20))]
    else:
        for q in ((1, -1) if du else (1,)): s.folha('L', fatia(z, e * (1 if q > 0 else .85), d2), .017, .055, 6, q)
    if v == 'a': s.bloco('B', (-.05, 0, z), (.035, .022, .035))
    if v in 'bf': s.ponta('B', (-.02, 0, z), (-.17, 0, z + .02), .028, 4)
    if v == 'e': s.caveira((0, 0, z + .19), .85); [s.ponta('B', (-.02, 0, z - .05 + .06 * i), (-.13, 0, z - .06 + .07 * i), .02) for i in range(3)]
    if v == 'd': s.ponta('B', (0, 0, z + .1), (0, 0, z + .40), .032, 4); [s.bloco('B', (q * .11 * e, 0, z), (.016, .024, .085)) for q in (-1, 1)]
    if v == 'c': [s.runas(z - .16, z + .16, .0145, .03)]; s.ponta('L', (0, 0, z + .1), (0, 0, z + .33), .024, 4)
    if v == 'f': [s.fio('G', [(.03, sd * .013, z + .07 * i), (.10, sd * .0165, z + .10 * i + .015), (.17, sd * .0165, z + .10 * i - .012), (.25, sd * .009, z + .17 * i)], .007, .003) for sd in (-1, 1) for i in (-1, 0, 1)]
    if v == 'g': s.asa(z + .13, .7); s.elip('M', (0, 0, z + .19), (.03, .03, .045))
    s.torno('M' if v != 'e' else 'B', [(.025, z - .10), (.036, z - .085), (.033, z), (.036, z + .085), (.025, z + .10)]); v != 'a' and [s.gema((0, q * .032, z), .019, (0, q, 0)) for q in (-1, 1)]
def martelo(s, v):
    s.haste(-.36, .60, .023); s.pomo(-.36); z = .62; L, h = dict(a=(.16, .085), b=(.18, .09), c=(.20, .105), d=(.25, .125), e=(.17, .11), f=(.20, .115), g=(.19, .105), h=(.2, .1))[v]; Ry = np.array([[0, 0, 1.], [0, 1, 0], [-1, 0, 0]])
    if v == 'e': s.caveira((0, .02, z + .05), 1.75)
    elif v == 'h': [s.ponta('L', (0, 0, z), (q * .34, 0, z + .02), .105, 6) for q in (-1, 1)]; [s.ponta('B', (0, 0, z), (q * .17, a * .10, z + b * .15), .035) for q in (-1, 1) for a in (-1, 1) for b in (-1, 1)]
    elif v in 'g':
        g = s.g('L', alvo=500); s._a(g, lambda P: np.maximum(np.hypot(P[:, 1], P[:, 2] - z) - .098 - .012 * np.abs(np.cos(np.arctan2(P[:, 2] - z, P[:, 1]) * 4)), np.abs(P[:, 0]) - L), V3(-L, -.12, z - .12), V3(L, .12, z + .12)); [s.anel('M', (q * x, 0, z), .112, .016, 'x') for q in (-1, 1) for x in (L * .95, L * .3)]; s.asa(z + .11, .8)
    else:
        g = s.g('L', alvo=420); ch = .03
        def d(P): p = np.abs(P - (0, 0, z)); q = 1 + .22 * sst(.35, .8, p[:, 0] / L); a, b = p[:, 1], p[:, 2]; return np.maximum(np.maximum(np.maximum(a, b) - h * q, (a + b) * .707 - h * 1.20 * q), p[:, 0] - L + .5 * np.maximum(0, np.maximum(a, b) - h * 1.05)) * .9 + .0025 * ruido(P * 26, 5)
        s._a(g, d, V3(-L, -h * 1.3, z - h * 1.3), V3(L, h * 1.3, z + h * 1.3)); [s.bloco('M', (q * L * .33, 0, z), (.012, h * 1.07, h * 1.07), .01) for q in (-1, 1)]
        if v == 'd': [s.ponta('B', (q * L * .9, a * h * .7, z + b * h * .7), (q * (L + .09), a * h * .8, z + b * h * .8), .024, 4) for q in (-1, 1) for a in (-1, 1) for b in (-1, 1)]
        if v == 'c': [s.fio('G', [(x * .16, sd * (h + .002), z + y * .07) for x, y in ((-.9, .6), (-.35, -.5), (0, .5), (.35, -.5), (.9, .6))], .006, .006) for sd in (-1, 1)]
        if v == 'f': [s.fio('G', [(x * L * .9, sd * (h * (1.02 + .2 * (abs(x) > .7))), z + y * h) for x, y in ((-1, .3), (-.6, -.3), (-.2, .4), (.2, -.5), (.6, .2), (1, -.3))], .009, .006) for sd in (-1, 1)]; [s.elip('G', (q * L, 0, z), (.012, h * .6, h * .6)) for q in (-1, 1)]
    if v != 'e': s.torno('M', [(.03, z - h - .05), (.042, z - h - .03), (.036, z - h)]); s.torno('M', [(.045, z + h * .9), (.04, z + h + .03), (.018, z + h + .05)]); v in 'cfgbh' and s.elip('G', (0, 0, z + h + .06), (.026, .026, .034))
    v == 'a' and s.elip('B', (0, 0, z + h + .03), (.02,) * 3)
def adagas(s, v):
    s.cabo(-.08, .055, .0155, .018); s.pomo(-.08, .72); L, w, cu = dict(a=(.34, .026, 0), b=(.38, .028, .16), c=(.40, .034, -.18), d=(.46, .036, 0), e=(.36, .032, .20), f=(.42, .036, .30), g=(.42, .028, 0), h=(.44, .036, 0))[v]
    if v == 'h': s.ponta('L', (0, 0, .07), (0, 0, .07 + L), .036, 5); [s.ponta('B', (q * .01, 0, .07), (q * .07, 0, .17), .015) for q in (-1, 1)]
    else: s.lamina('L', .068, L, w, .010, cu, .45, q2=1.2 if v in 'cf' else .9, serra=.3 if v == 'e' else 0, onda=.35 if v == 'f' else 0, calha=v not in 'e')
    if v == 'e': [s.ponta('B', (.0, 0, .08 + .07 * i), (-.06, 0, .13 + .08 * i), .012, 4) for i in range(3)]
    if v == 'c': s.runas(.12, .36, .0068, .009); s.lamina('L', .06, .18, .016, .008, inc=.45, calha=False)
    if v == 'f': s.brasas(.11, .36, .0085, .010, cu, z=.068, L=L)
    if v == 'g': s.asa(.06, .42)
    elif v == 'd': s.anel('M', (0, 0, .0), .06, .010); [s.ponta('B', (.05, 0, -.03 + .03 * i), (.10, 0, -.035 + .035 * i), .011, 4) for i in range(3)]
    s.fio('M', [(-.055, 0, .075), (0, 0, .062), (.055, 0, .075)], .010, .010); v != 'a' and s.gema((0, -.012, .064), .010)
def arco(s, v):
    ab, al, gr = dict(a=(.9, .90, 1.), b=(1.1, .95, 1.), c=(1.15, 1., 1.15), d=(1.15, 1., 1.4), e=(1.0, 1.05, 1.15), f=(1.25, .95, 1.2), g=(1.05, 1.1, 1.05), h=(1.2, 1.05, 1.1))[v]; P = [(0, 0), (-.045 * ab, .14), (-.03 * ab, .31), (.05, .47), (.17 * ab, .61), (.21 * ab, .73), (.13, .84)]; P = suave([(a, b * al) for a, b in P], 3, False)
    for q in (-1, 1):
        s.fio('L' if v in 'eh' else 'P', [(0, a, q * b) for a, b in P], .026 * gr, .010 * gr, (.75, 1, 1)); s.g('L' if v in 'eh' else 'P').alvo += 120
        for i in (4, 10, 14): a, b = P[i]; s.elip('M', (0, a, q * b), (.024 * gr, .030 * gr, .016))
        a, b = P[-1]; s.fio('M' if v not in 'eh' else 'B', [(0, a, q * b), (0, a - .03, q * (b + .03)), (0, a - .075, q * (b + .035))], .013, .005)
        s.cap('X', (0, .13, q * .82 * al), (0, .13, 0), .0034, cor=s.luz if v in 'cfgh' else '#d8ccae', mat='luz' if v in 'cfgh' else 'pano', res=.004)
        if v in 'def': [s.ponta('B', (0, P[i][0] - .01, q * P[i][1]), (0, P[i][0] - .10 + .01 * j, q * (P[i][1] + .05)), .016, 4) for j, i in enumerate((5, 9, 12))]
        if v == 'b': s.fio('M', [(0, P[i][0] - .026 - .03 * S(i * .5) ** 2, q * P[i][1]) for i in range(3, 13, 2)], .006, .003)
        if v == 'c': s.fio('G', [(0, P[i][0] - .028, q * P[i][1]) for i in range(3, 16, 2)], .006, .003)
        if v == 'f': [s.fio('G', [(x * .021, P[i][0] - .006 * (-1) ** i, q * P[i][1]) for i in range(3, 15)], .005, .002) for x in (-1, 1)]
        if v == 'g': [s.ponta('M', (0, -.03, q * (.12 + .06 * i)), (0, -.17 + .03 * i, q * (.21 + .085 * i)), .017, 4) for i in range(4)]
        if v == 'h': [s.ponta('B', (0, P[i][0], q * P[i][1]), (0, P[i][0] - .12 + .02 * j, q * (P[i][1] + .09)), .020) for j, i in enumerate((4, 8, 12))]
    s.cabo(-.085, .085, .027); v != 'a' and s.gema((0, -.030, 0), .017)
COREL = dict(fogo='#ff6a1c', gelo='#58ccff', raio='#a874ff', vida='#6fe858', luz='#ffcf5a', arcano='#ff56cc', sombra='#8f3ce0', fera='#ff9a34')
def nucleo(s, el, z, r):   # o que arde na ponta do cajado: cada elemento tem a sua forma
    r = r * 1.28
    if el == 'fogo': s.elip('G', (0, 0, z - r * .2), (r * .8, r * .8, r * .75)); [s.fio('G', [(C(a) * r * .5, S(a) * r * .5, z), (C(a + .5) * r * .75, S(a + .5) * r * .75, z + r * .8), (C(a + 1.) * r * .4, S(a + 1.) * r * .4, z + r * (1.5 + .5 * (i % 2)))], r * .36, r * .06) for i, a in enumerate(np.arange(5) * T2 / 5)]
    elif el == 'gelo': s.ponta('G', (0, 0, z - r), (0, 0, z + r * 1.9), r * .55); [s.ponta('N', (C(a) * r * .3, S(a) * r * .3, z - r * .5), (C(a) * r * 1.35, S(a) * r * 1.35, z + r * (.6 + .5 * (i % 2))), r * .34, cor='#bfe6f6', mat='cristal') for i, a in enumerate(np.arange(6) * T2 / 6)]
    elif el == 'raio': s.elip('G', (0, 0, z), (r * .62,) * 3); [s.fio('G', [(0, 0, z), (C(a) * r * .9, S(a) * r * .9, z + r * .35 * (-1) ** i), (C(a + .35) * r * 1.1, S(a + .35) * r * 1.1, z + r * .75), (C(a) * r * 1.6, S(a) * r * 1.6, z + r * (1.0 + .3 * (i % 2)))], r * .16, r * .05) for i, a in enumerate(np.arange(5) * T2 / 5)]
    elif el == 'vida': s.elip('G', (0, 0, z), (r * .62, r * .62, r * .85)); [s.folha_viva((C(a) * r * .25, S(a) * r * .25, z - r * .9), a, r * 2.2, .55 + .35 * (i % 2)) for i, a in enumerate(np.arange(6) * T2 / 6)]
    elif el == 'luz': s.elip('G', (0, 0, z), (r * .75,) * 3); [s.ponta('M', (C(a) * r * .85, 0, z + S(a) * r * .85), (C(a) * r * (1.9 - .45 * (i % 2)), 0, z + S(a) * r * (1.9 - .45 * (i % 2))), r * .22, 4) for i, a in enumerate(np.arange(12) * T2 / 12)]
    elif el == 'arcano': s.ponta('G', (0, 0, z), (0, 0, z + r * 1.15), r * .6, 4); s.ponta('G', (0, 0, z), (0, 0, z - r * 1.0), r * .6, 4); s.anel('M', (0, 0, z), r * 1.25, r * .09, 'z'); s.anel('M', (0, 0, z), r * 1.45, r * .08, 'y')
    elif el == 'sombra': s.elip('G', (0, 0, z), (r * .6, r * .6, r * .8)); [s.fio('N', [(C(a) * r * .3, S(a) * r * .3, z - r), (C(a) * r * 1.2, S(a) * r * 1.2, z - r * .2), (C(a + .5) * r * 1.2, S(a + .5) * r * 1.2, z + r * .8), (C(a + 1.1) * r * .5, S(a + 1.1) * r * .5, z + r * 1.7)], r * .19, r * .03, cor='#2a2030', mat='ferro') for a in np.arange(5) * T2 / 5]
    else: s.elip('G', (0, 0, z), (r * .7, r * .7, r * .7)); [s.fio('N', [(C(a) * r * .5, S(a) * r * .5, z - r * .9), (C(a) * r * 1.35, S(a) * r * 1.35, z - r * .1), (C(a) * r * 1.2, S(a) * r * 1.2, z + r * .9), (C(a) * r * .55, S(a) * r * .55, z + r * 1.6)], r * .26, r * .04, cor='#d9c8a0', mat='osso') for a in np.arange(4) * T2 / 4 + .4]
def folha_viva(s, p, a, L, ab):
    p = V3(*p); u = V3(C(a), S(a), 0); la = V3(-S(a), C(a), 0); g = s.g('N', '#4c7a2e', 'planta', alvo=60)
    def d(P): q = P - p; t = np.clip(q[:, 2] / L, 0, 1); rx = q @ u - ab * L * .6 * np.sin(t * 2.2); w = np.abs(q @ la) - L * .16 * np.sin(np.clip(t, 0, 1) ** .7 * math.pi); return np.maximum(np.maximum(np.abs(rx + .3 * np.abs(q @ la)) - .0045, w), np.maximum(-q[:, 2], q[:, 2] - L)) * .7
    m = L * .8; s._a(g, d, p - (m, m, 0), p + (m, m, L))
Arma.folha_viva = folha_viva
def cajado(s, v, el):
    s.haste(-.68, .66, .0205); s.torno('M', [(.012, -.78), (.024, -.73), (.026, -.69), (.022, -.66)]) if v != 'h' else s.ponta('B', (0, 0, -.65), (0, 0, -.80), .026)
    s.torno('M' if v != 'e' else 'B', [(.022, .56), (.036, .585), (.027, .625), (.044, .67), (.030, .715), (.036, .73)], gomos=6 if v in 'bcg' else 0, fundo=.005)
    def garra(n, R, z0, z1, q='M', r=.016, f0=0.): [s.fio(q, [(C(a) * .02, S(a) * .02, .70), (C(a) * R, S(a) * R, z0), (C(a) * R * 1.12, S(a) * R * 1.12, (z0 + z1) / 2), (C(a) * R * .5, S(a) * R * .5, z1)], r, .005) for a in np.arange(n) * T2 / n + f0]
    if v == 'a': garra(4, .085, .76, .97, 'P' if el in ('vida', 'fera') else 'M'); nucleo(s, el, .86, .058)
    if v == 'b': s.anel('M', (0, 0, .92), .165, .013); s.anel('M', (0, 0, .92), .135, .006); [s.elip('G', (C(a) * .165, 0, .92 + S(a) * .165), (.016,) * 3) for a in (0, 1.57, 3.14)]; s.cap('M', (0, 0, .72), (0, 0, .78), .014, .01); nucleo(s, el, .92, .058)
    if v == 'c': garra(6, .15, .82, 1.16, 'L', .018); nucleo(s, el, .96, .078)
    if v == 'd': [s.fio('B', suave([(q * .02, 0, .70), (q * .15, 0, .78), (q * .205, 0, .94), (q * .14, 0, 1.12), (q * .05, 0, 1.20)], 3, False), .030, .007) for q in (-1, 1)]; [s.ponta('B', (q * .19, 0, .82 + .11 * i), (q * .29, 0, .85 + .13 * i), .018, 4) for q in (-1, 1) for i in range(3)]; nucleo(s, el, .93, .070)
    if v == 'e': s.caveira((0, 0, .86), 1.15, el not in ('sombra', 'fera')); nucleo(s, el, 1.05, .045); el == 'sombra' and s.ponta('B', (0, -.05, .84), (0, -.24, .80), .030); el == 'fera' and [s.fio('B', [(q * .05, 0, .92), (q * .12, .02, 1.0), (q * .10, 0, 1.1)], .03, .006) for q in (-1, 1)]
    if v == 'f': s.torno('B', [(.03, .72), (.10, .78), (.14, .87), (.148, .90), (.13, .90), (.10, .82), (.03, .79)], gomos=8, fundo=.01); [s.ponta('B', (C(a) * .135, S(a) * .135, .87), (C(a) * .20, S(a) * .20, 1.02), .017, 4) for a in np.arange(6) * T2 / 6]; [s.elip('G', (C(a) * .07, S(a) * .07, .87), (.045, .045, .035)) for a in np.arange(4) * T2 / 4]; nucleo(s, el, .95, .07)
    if v == 'g': s.asa(.76, 1.15); s.torno('M', [(.085, 1.03), (.095, 1.045), (.085, 1.06), (.078, 1.045)]); s.g('M').alvo += 60; [s.ponta('M', (C(a) * .088, S(a) * .088, 1.05), (C(a) * .10, S(a) * .10, 1.13), .016, 4) for a in np.arange(6) * T2 / 6]; nucleo(s, el, .91, .062)
    if v == 'h': s.ponta('L', (0, 0, .70), (0, 0, 1.20), .070); [s.ponta('B', (C(a) * .03, S(a) * .03, .72), (C(a) * .17, S(a) * .17, .94 + .10 * (i % 2)), .032) for i, a in enumerate(np.arange(6) * T2 / 6)]; nucleo(s, el, .98, .045)
def lanca(s, v):
    s.haste(-.75, .80, .0185); s.pomo(-.75, .9); s.torno('M' if v != 'e' else 'B', [(.02, .70), (.032, .72), (.026, .76), (.030, .80), (.018, .84)]); L, w = dict(a=(.30, .036), b=(.38, .044), c=(.46, .040), d=(.34, .030), e=(.42, .042), f=(.38, .044), g=(.42, .048), h=(.46, .05))[v]
    if v == 'h': s.ponta('L', (0, 0, .80), (0, 0, .80 + L), .048, 5); [s.ponta('B', (q * .015, 0, .80), (q * .12, 0, .96), .022) for q in (-1, 1)]
    else: s.lamina('L', .81, L, w, .013, 0, .62, base=.75, q2=1.1, serra=.3 if v == 'e' else 0)
    if v == 'b': [s.folha('L', [(.015, .80), (.07, .82), (.12, .90), (.085, .875), (.05, .885), (.015, .87)], .008, .02, 3, q) for q in (-1, 1)]
    if v in 'cd': [s.fio('B', [(q * .02, 0, .80), (q * .10, 0, .83), (q * .125, 0, .92), (q * .12, 0, .98)], .016, .012) or s.lamina('L', .95, .24, .018, .010, 0, .6, x0=q * .12, calha=False) for q in (-1, 1)]
    if v == 'c': s.runas(.88, 1.15, .0085, .012)
    if v == 'f': s.folha('L', [(x * .8, z + .30) for x, z in fatia(.45, .9, .05)], .014, .05); s.ponta('B', (0, 0, .75), (-.14, 0, .73), .024, 4); s.brasas(.86, 1.12, .010, .012); [s.fio('G', [(.03, y, .74), (.09, y * 1.1, .77), (.14, y, .73), (.20, y * .6, .76)], .006, .003) for y in (-.013, .013)]
    if v == 'g': s.asa(.80, .62); s.fio('X', [(.02, 0, .70), (.10, .02, .66), (.12, .0, .52), (.09, .02, .38)], .018, .035, (.9, .25, 1), cor='#8a1f24', mat='pano')
    if v == 'e': s.caveira((0, 0, .77), .55); [s.ponta('B', (0, 0, .62 - .08 * i), (q * .08, 0, .68 - .08 * i), .011, 4) for q in (-1, 1) for i in range(3)]
    if v == 'a': s.torno('X', [(.026, .60), (.034, .63), (.030, .70), (.02, .71)], cor='#7a3324', mat='pano')
    v not in 'ae' and s.gema((0, -.022, .775), .013)
def besta(s, v):
    e = dict(a=1., b=1.05, c=1.2, d=1.3, e=1.05, f=1.1, g=1.1, h=1.15)[v]; g = s.g('P', alvo=420)
    def d(P): z = P[:, 2]; y0 = .0 + .055 * sst(.02, -.16, z); h = .040 - .012 * sst(.0, .5, z) + .022 * sst(-.02, -.17, z); return np.maximum(np.maximum(np.abs(P[:, 0]) - .026 + .006 * sst(-.02, .02, np.abs(P[:, 1] - y0) - h + .015), np.abs(P[:, 1] - y0) - h), np.maximum(-.19 - z, z - .50)) * .85
    s._a(g, d, V3(-.03, -.05, -.19), V3(.03, .125, .5)); s.bloco('M', (0, -.040, .22), (.012, .010, .26), .003); s.fio('M', [(0, .05, -.02), (0, .085, .0), (0, .09, .05), (0, .05, .09)], .007, .007)
    for q in (-1, 1):
        for k in range(2 if v in 'cd' else 1):
            z = .44 - .12 * k; P = suave([(.02, z), (.16 * e, z + .02), (.30 * e, z - .04), (.38 * e, z - .13)], 3, False); s.fio('L' if v not in 'a' else 'P', [(q * a, -.02, b) for a, b in P], .023, .011, (1, .7, 1)); s.g('L').alvo += 60; s.elip('M', (q * P[4][0], -.02, P[4][1]), (.02, .02, .026)); s.elip('M', (q * .38 * e, -.02, z - .13), (.016, .015, .02))
            s.cap('X', (q * .38 * e, -.03, z - .13), (0, -.05, .10), .0034, cor=s.luz if v in 'cfh' else '#d8ccae', mat='luz' if v in 'cfh' else 'pano', res=.004)
        if v in 'defh': [s.ponta('B', (q * .11 * e * i, -.02, .455), (q * .13 * e * i, -.02, .57 - .03 * i), .017) for i in (1, 2, 3)]
    s.cap('X2', (0, -.058, .10), (0, -.058, .58), .0065, cor='#8a6a42', mat='madeira'); s.ponta('B', (0, -.058, .57), (0, -.058, .69), .017, 4); s.bloco('M', (0, -.012, .44), (.046, .044, .026)); v == 'g' and s.asa(.43, .85, y=-.02); v == 'e' and s.caveira((0, -.03, .50), .55); v != 'a' and s.gema((0, -.052, .36), .015); v == 'c' and [s.cap('G', (x, -.02, a), (x, .0, a + .05), .004) for x in (-.027, .027) for a in (.1, .2, .3)]; v == 'f' and [s.fio('G', [(x, -.01 + .015 * (-1) ** i, .05 + .06 * i) for i in range(6)], .005, .003) for x in (-.027, .027)]
def maca(s, v):
    s.haste(-.28, .47, .0195); s.pomo(-.28); z = .56; R = dict(a=.068, b=.075, c=.09, d=.105, e=.09, f=.09, g=.085, h=.1)[v]
    if v in 'de': s.elip('L', (0, 0, z), (R,) * 3); s.g('L').alvo += 160; [s.ponta('B', p * R * .8 + (0, 0, z), p * R * 1.75 + (0, 0, z), .024, 5) for i in range(14) for y in [1 - 2 * (i + .5) / 14] for p in [V3(C(i * 2.4) * math.sqrt(1 - y * y), S(i * 2.4) * math.sqrt(1 - y * y), y)]]
    elif v == 'h': [s.ponta('L', (0, 0, z - .06), (C(a) * .15, S(a) * .15, z + .06 + .10 * (i % 2)), .042) for i, a in enumerate(np.arange(8) * T2 / 8)]; s.ponta('G', (0, 0, z - .06), (0, 0, z + .24), .045)
    else:
        n = 6 if v != 'c' else 8; g = s.g('L', alvo=520); pf = lambda t: np.where(np.abs(t) < 1, (1 - np.abs(t) ** 2.2) ** .6 * (.78 + .22 * np.cos(t * 3.1)), 0)
        def d(P): r = np.hypot(P[:, 0], P[:, 1]); a = np.arctan2(P[:, 1], P[:, 0]); t = (P[:, 2] - z) / (R * 1.25); af = np.abs((a / T2 * n) % 1 - .5) * T2 / n; lat = r * np.sin(af) - .010 + .05 * np.clip(r - R * .8, 0, 1); return np.minimum(np.maximum(np.maximum(lat, r - .036 - R * 1.15 * pf(t)), np.abs(P[:, 2] - z) - R * 1.25), np.maximum(r - .038, np.abs(P[:, 2] - z) - R * 1.3)) * .8
        m = R * 1.25 + .05; s._a(g, d, V3(-m, -m, z - m), V3(m, m, z + m)); s.torno('M', [(.034, z + R * 1.25), (.030, z + R * 1.25 + .02), (.012, z + R * 1.25 + .045)])
        v in 'bcfg' and s.elip('G', (0, 0, z + R * 1.25 + .06), (.026, .026, .036)); v == 'f' and [s.cap('G', (C(a) * .035, S(a) * .035, z - .08), (C(a) * .04, S(a) * .04, z + .08), .012) for a in np.arange(6) * T2 / 6]; v == 'c' and [s.cap('G', (C(a) * .036, S(a) * .036, z - .08), (C(a) * .036, S(a) * .036, z + .08), .007) for a in np.arange(8) * T2 / 8]
        v == 'g' and s.asa(z + .02, .9)
    s.torno('M' if v != 'e' else 'B', [(.02, .40), (.034, .42), (.03, .455), (.02, .47)])
def bastao(s, v):
    s.haste(-.85, .85, .0205)
    for q in (-1, 1):
        z = lambda t: q * t; A = lambda pr: [(r, z(t)) for r, t in pr][::q]
        s.torno('M' if v != 'e' else 'B', A([(.022, .58), (.034, .60), (.034, .63), (.027, .65), (.027, .82), (.034, .84), (.030, .865), (.012, .87)]), gomos=0 if v in 'ad' else 6, fundo=.004)
        if v == 'b': s.elip('M', (0, 0, z(.90)), (.045,) * 3); s.elip('G', (0, 0, z(.945)), (.016,) * 3)
        if v == 'c': s.anel('M', (0, 0, z(.95)), .085, .010); s.elip('G', (0, 0, z(.95)), (.034,) * 3); s.folha('L', [(.02, z(.88)), (.10, z(.90)), (.15, z(1.0)), (.10, z(1.10)), (.115, z(1.0)), (.08, z(.93))], .008, .02, 4)
        if v == 'd': s.ponta('L', (0, 0, z(.85)), (0, 0, z(1.10)), .032, 4); [s.ponta('B', (C(a) * .02, S(a) * .02, z(.72)), (C(a) * .075, S(a) * .075, z(.76)), .014, 4) for a in np.arange(4) * T2 / 4]
        if v == 'e': s.elip('L', (-.028, 0, z(.90)), (.045, .04, .05)); s.elip('L', (.028, 0, z(.90)), (.045, .04, .05))
        if v == 'f': s.torno('B', A([(.03, .85), (.055, .88), (.06, .93), (.045, .935)]), gomos=6, fundo=.008); [s.fio('G', [(C(a) * .03, S(a) * .03, z(.90)), (C(a + .6) * .045, S(a + .6) * .045, z(.97)), (C(a + 1) * .02, S(a + 1) * .02, z(1.03 + .03 * (i % 2)))], .020, .004) for i, a in enumerate(np.arange(5) * T2 / 5)]
        if v == 'g': [s.ponta('M', (k * .02, 0, z(.84)), (k * (.15 - .03 * i), 0, z(.93 + .07 * i)), .016, 4) for k in (-1, 1) for i in range(2)]; s.elip('G', (0, 0, z(.93)), (.028, .028, .045))
        if v == 'h': s.ponta('L', (0, 0, z(.82)), (0, 0, z(1.12)), .042); [s.ponta('B', (0, 0, z(.84)), (C(a) * .08, S(a) * .08, z(.98)), .018) for a in np.arange(4) * T2 / 4]
def luvas(s, v):
    g = s.g('B' if v in 'def' else 'M', alvo=420); s._a(g, lambda P: (lambda a, r, z: np.maximum(np.abs(r - (.056 + .020 * np.clip(-z / .14, 0, 1) ** 1.5 + .003 * np.cos(z * 130))) - .006, np.maximum(-.15 - z, z - .02)))(0, np.hypot(P[:, 0], P[:, 1] * .92), P[:, 2]), V3(-.09, -.1, -.15), V3(.09, .1, .02))
    s.bloco('C', (0, 0, .035), (.040, .052, .05), .03); s.placa_mao(); n = dict(a=0, b=3, c=3, d=4, e=3, f=3, g=3, h=4)[v]; L = dict(a=0, b=.11, c=.30, d=.12, e=.32, f=.20, g=.14, h=.22)[v]
    for i in range(n):
        y = -.054 + .108 * i / max(1, n - 1)
        if v == 'h': s.ponta('L', (.0, y * .8, .06), (.0, y * 1.5, .10 + L), .026)
        elif v == 'd': s.ponta('L', (0, y, .08), (0, y * 1.15, .10 + L), .021, 4)
        else: s.fio('L', suave([(.03, y, .06), (.045, y * 1.1, .10 + L * .35), (.02, y * 1.2, .10 + L)], 3, False), .015, .003, (.6, 1, 1)) if v != 'g' else s.ponta('M', (0, y, .08), (0, y * 1.2, .10 + L), .022, 4)
    v == 'a' and [s.elip('B', (0, -.045 + .03 * i, .098), (.016, .015, .015)) for i in range(4)]; v == 'f' and [s.fio('G', [(-.052 - .003, .03 * (-1) ** i, -.12 + .035 * i) for i in range(5)], .006, .004)]; v == 'g' and s.asa(-.10, .5); v not in 'a' and s.gema((.046, 0, .04), .018, (0, 0, 0)) and s.elip('G', (.060, 0, .04), (.010, .016, .016))
def placa_mao(s):
    q = 'L' if s.v != 'f' else 'B'; g = s.g(q, alvo=200)
    for x in (-1, 1): s._a(g, lambda P, x=x: np.maximum(np.abs(np.hypot((P[:, 0]) * 1.0, (P[:, 1]) * .72) - .046) - .005, np.maximum(np.maximum(-P[:, 2] - .005, P[:, 2] - .082 - .008 * np.abs(np.cos(P[:, 1] * 58))), .012 - x * P[:, 0])), V3(min(0, x * .055), -.075, -.005), V3(max(0, x * .055), .075, .095))
Arma.placa_mao = placa_mao
def foice(s, v):
    s.haste(-.72, .84, .0205); s.pomo(-.72); e = dict(a=.85, b=1., c=1.2, d=1.15, e=1.05, f=1.15, g=1.05, h=1.15)[v]
    for q in ((1, -1) if v in 'dg' else (1,)):
        k = e * (1 if q > 0 else .5); arc = [(.02, .84), (.16 * k, .84 + .14 * k), (.36 * k, .84 + .15 * k), (.54 * k, .84 + .04 * k), (.67 * k, .84 - .17 * k)]; inn = [(.50 * k, .84 - .05 * k), (.33 * k, .84 + .015 * k), (.17 * k, .84 - .01 * k), (.02, .75)]
        if v == 'h': c = suave(arc, 3, False); [s.ponta('L', (c[i][0], 0, c[i][1] - .02), (c[min(i + 4, len(c) - 1)][0] + .02 * i / 8, 0, c[min(i + 4, len(c) - 1)][1] - .02), .046 - .0025 * i, 5) for i in range(0, len(c) - 2, 2)]
        else: s.folha('L', arc + inn, .012, .045, 5, q)
    v in 'ce' and [s.ponta('B', (.12 * e + .13 * i, 0, .95 - .03 * i * i), (.09 + .13 * i, 0, 1.09 - .03 * i * i), .018, 4) for i in range(3)]
    if v == 'c': [s.fio('G', [(x * e, y, .84 + zz * e) for x, zz in ((.08, .02), (.17, .09), (.26, .06), (.36, .10), (.46, .03), (.54, -.04))], .006, .003) for y in (-.011, .011)]
    if v == 'f': [s.fio('G', [(x * e, y, .84 + zz * e) for x, zz in ((.06, .0), (.14, .08), (.22, .04), (.31, .11), (.40, .04), (.50, .03), (.60, -.10))], .008, .003) for y in (-.012, .012)]
    v == 'e' and s.caveira((0, 0, .84), .8); v == 'd' and s.ponta('B', (0, 0, .84), (0, 0, 1.08), .028, 4); v == 'g' and s.asa(.86, .55)
    v != 'e' and s.torno('M', [(.024, .72), (.036, .74), (.032, .80), (.036, .87), (.02, .90)]); v not in 'ae' and [s.gema((0, q * .032, .80), .016, (0, q, 0)) for q in (-1, 1)]
def boleadeira(s, v):
    s.cabo(-.06, .06, .017); s.torno('M', [(.018, .05), (.026, .06), (.012, .075)]); R = dict(a=.052, b=.058, c=.066, d=.074, e=.062, f=.066, g=.060, h=.06)[v]; n = 4 if v == 'd' else 3
    for i in range(n):
        a = i * T2 / 3 + .4; p = V3(C(a) * .10, S(a) * .10, .40 + .10 * i); pt = [(0, 0, .06), (C(a) * .06, S(a) * .06, .17), (C(a) * .085, S(a) * .085, .28), tuple(p - (0, 0, R))]; s.fio('X', pt, .0075, .0075, cor='#6b4a2c' if v not in 'df' else '#4c4a48', mat='couro' if v not in 'df' else 'ferro')
        if v == 'h': s.ponta('L', p - (0, 0, .07), p + (0, 0, .10), R * .8); [s.ponta('B', p, p + V3(C(b), S(b), .6) * .08, .02) for b in (0, 2.1, 4.2)]
        elif v == 'e': s.caveira(p, .62, False)
        elif v == 'f': s.elip('G', p, (R * .9,) * 3); [s.anel('B', p, R, .010, x) for x in 'xyz']
        else: s.elip('L' if v != 'a' else 'Y', p, (R,) * 3, **(dict(cor='#77716a', mat='pedra') if v == 'a' else {})); s.anel('M', p, R, .009, 'z'); v in 'bg' and s.anel('M', p, R, .009, 'x')
        v in 'cd' and [s.ponta('B', p + V3(C(b), S(b), 0) * R * .8, p + V3(C(b), S(b), 0) * R * 1.6, .017, 4) for b in np.arange(5) * T2 / 5]; v == 'c' and s.elip('G', p + (0, 0, R * .8), (.026, .026, .02))
# ---------------------------------------------------------------- escudos, mão esquerda, ferramentas
MAD, FER, LAT = dict(cor='#5b4029', mat='madeira'), dict(cor='#6d6f73', mat='ferro'), dict(cor='#b98d3c', mat='ouro')
def escudo(s, v):   # olha para -Y (frente)... a face abaulada fica do lado de fora da mão
    a, b = (.31, .36) if v == 'a' else (.33, .43); Q = suave([(0, .36), (.20, .37), (.30, .30), (.31, .05), (.22, -.20), (0, -.42), (-.22, -.20), (-.31, .05), (-.30, .30), (-.20, .37)], 5) if v == 'b' else None
    f2 = (lambda P: d_poli(P[:, 0], P[:, 2], Q)) if v == 'b' else (lambda P: np.hypot(P[:, 0], P[:, 2]) - .33); w = lambda P: P[:, 1] + .085 - (P[:, 0] ** 2 + P[:, 2] ** 2) * .42
    g = s.g('face', **(MAD if v == 'a' else dict(cor='#2f4672', mat='aco')), alvo=420); g.tinge = .0 if v == 'a' else .4; g.dir = (0, 0, 1); s._a(g, lambda P: np.maximum(np.abs(w(P)) - .010 + (.004 * sst(.006, .0, np.abs((P[:, 0] / .085) % 1 - .5) * .085) if v == 'a' else 0), f2(P)) * .85, V3(-.35, -.10, -.44), V3(.35, .03, .40))
    g = s.g('aro', **(FER if v == 'a' else LAT), alvo=420); g.tinge = .45; s._a(g, lambda P: _uniao(0, np.hypot(w(P), np.maximum(np.abs(f2(P)), 0)) - .017) * .85, V3(-.35, -.12, -.45), V3(.35, .04, .41)); s.elip('aro', (0, -.088, 0), (.085, .045, .085), **(FER if v == 'a' else LAT))
    if v == 'a': [s.elip('aro', (C(t) * .24, -.085 + .024 + .008, S(t) * .24), (.014, .012, .014), **FER) for t in np.arange(8) * T2 / 8]
    else: s.g('aro', **LAT).alvo += 300; s._a(s.g('aro', **LAT), lambda P: np.maximum(np.abs(w(P) + .008) - .008, np.minimum(np.abs(P[:, 0]) - .022, np.abs(P[:, 2] - .08) - .022)) * .9 + np.maximum(f2(P), 0), V3(-.31, -.12, -.40), V3(.31, .03, .36)); s.elip('luz', (0, -.130, 0), (.032, .018, .032), cor='#4fc4ff', mat='luz')
    s.cap('tira', (-.06, .0, 0), (.06, .0, 0), .014, cor='#4a2f1e', mat='couro')
def tocha(s): s.cabo(-.16, .20, .018); s.torno('f', [(.024, .16), (.05, .20), (.062, .27), (.052, .275), (.03, .22)], **FER, gomos=6, fundo=.006); [s.fio('fogo', [(C(a) * .025, S(a) * .025, .25), (C(a + .6) * .045, S(a + .6) * .045, .35), (C(a + 1.2) * .015, S(a + 1.2) * .015, .45 + .05 * (i % 3))], .026, .004, cor='#ff7a1e', mat='luz') for i, a in enumerate(np.arange(6) * T2 / 6)]
def grimorio(s): s.bloco('capa', (0, -.05, .05), (.135, .038, .175), .012, cor='#4a1f2e', mat='couro'); s.bloco('pag', (.008, -.05, .05), (.134, .026, .162), .004, cor='#cfc09a', mat='pano'); s.anel('m', (0, -.088, .05), .055, .008, **LAT); s.elip('l', (0, -.092, .05), (.030, .014, .030), cor='#b06aff', mat='luz'); [s.bloco('m', (x * .115, -.05, .05 + z * .15), (.026, .043, .028), .006, **LAT) for x in (-1, 1) for z in (-1, 1)]; s.bloco('capa', (.13, -.05, .05), (.012, .046, .022), .006, cor='#4a1f2e', mat='couro')
def orbe(s): s.elip('l', (0, 0, .17), (.088,) * 3, cor='#7fd8ff', mat='luz'); [s.fio('m', suave([(0, 0, -.02), (C(a) * .07, S(a) * .07, .06), (C(a) * .108, S(a) * .108, .16), (C(a) * .07, S(a) * .07, .26)], 3, False), .014, .005, **LAT) for a in np.arange(4) * T2 / 4]; s.torno('m', [(.02, -.08), (.036, -.05), (.018, -.02), (.028, 0)], **LAT)
def totem(s): s.cabo(-.20, .16, .018); s.elip('m', (0, 0, .24), (.07, .065, .095), cor='#7a4e30', mat='madeira'); s.elip('m', (0, -.06, .22), (.022, .02, .035), cor='#7a4e30', mat='madeira'); [s.elip('l', (x, -.058, .262), (.017, .014, .014), cor='#9dff6a', mat='luz') for x in (-.03, .03)]; [s.fio('p', [(q * .04, .01, .29), (q * (.09 + .03 * i), .015, .37 + .02 * i), (q * (.10 + .05 * i), .0, .45 + .03 * i)], .016, .005, (1, .4, 1), cor=['#9c2f26', '#d4c39a', '#2f5f6a'][i], mat='pano') for q in (-1, 1) for i in range(3)]; [s.cap('d', (x, -.062, .185), (x, -.066, .160), .008, .002, cor='#d8c9a4', mat='osso') for x in (-.03, -.01, .01, .03)]
def chifre(s): s.fio('o', suave([(0, -.12, .02), (0, -.02, -.02), (0, .09, .03), (0, .16, .14), (0, .17, .27)], 3, False), .070, .012, cor='#cdb992', mat='osso'); [s.elip('m', (0, y, z), (r, .014, r), **LAT) for y, z, r in ((-.125, .022, .080), (.0, -.018, .066), (.10, .045, .048))]; s.elip('esc', (0, -.142, .024), (.055, .012, .055), cor='#1a1410', mat='osso')
def lanterna(s): s.anel('f', (0, 0, .0), .028, .006, **FER); s.torno('f', [(.02, -.05), (.066, -.085), (.066, -.10), (.045, -.105)], **FER, gomos=4, fundo=.006); s.torno('f', [(.05, -.275), (.066, -.27), (.066, -.25), (.045, -.245)], **FER); s.elip('l', (0, 0, -.175), (.040, .040, .062), cor='#ffc65a', mat='luz'); [s.cap('f', (C(a) * .056, S(a) * .056, -.10), (C(a) * .056, S(a) * .056, -.25), .006, **FER) for a in np.arange(6) * T2 / 6]
def amuleto(s): s.fio('t', [(0, C(a) * .10, .05 + S(a) * .10) for a in np.linspace(0, T2, 15)], .010, .010, cor='#5b4028', mat='couro'); [s.ponta('o', (0, y, -.03 - .02 * (1 - abs(y) / .1)), (0, y * 1.2, -.14 - .05 * (1 - abs(y) / .1)), .017, cor='#d8c9a4', mat='osso') for y in (-.09, -.045, .045, .09)]; s.elip('l', (0, 0, -.065), (.018, .026, .034), cor='#ff9a34', mat='luz')
def broquel(s): s.elip('m', (0, -.015, 0), (.20, .035, .20), **MAD); s.anel('f', (0, -.012, 0), .20, .018, **FER); s.elip('f', (0, -.045, 0), (.075, .05, .075), **FER); s.ponta('f', (0, -.07, 0), (0, -.18, 0), .022, 4, **FER); [s.elip('f', (C(a) * .14, -.045, S(a) * .14), (.012,) * 3, **FER) for a in np.arange(8) * T2 / 8]
def espelho(s): s.elip('l', (0, -.02, .02), (.155, .014, .215), cor='#a8dcff', mat='luz'); s.g('l', cor='#a8dcff', mat='luz'); s.fio('m', [(C(a) * .165, -.02, .02 + S(a) * .225) for a in np.linspace(0, T2, 19)], .019, .019, **LAT); [s.ponta('m', (C(a) * .17, -.02, .02 + S(a) * .23), (C(a) * .21, -.02, .02 + S(a) * .29), .016, 4, **LAT) for a in (.5, 1.05, 1.57, 2.09, 2.64)]; s.elip('g', (0, -.035, .25), (.02, .014, .02), cor='#b06aff', mat='luz')
def faca(s): s.cabo(-.08, .04, .015); s.torno('M', [(.018, .035), (.026, .042), (.018, .05)]); s.lamina('L', .045, .31, .026, .009, .10, .4, fio1=True, calha=False)
def picareta(s): s.haste(-.30, .52, .019); s.folha('L', [(-.31, .36), (-.20, .455), (-.06, .50), (.06, .50), (.20, .455), (.31, .36), (.19, .41), (.05, .44), (-.05, .44), (-.19, .41)], .022, .02, 4); s.bloco('M', (0, 0, .47), (.034, .030, .042))
def machadinha(s): s.haste(-.30, .50, .017); s.folha('L', [(x * .62, .40 + (z - .45) * .62) for x, z in fatia(.45, 1.)], .014, .04); s.bloco('M', (-.012, 0, .40), (.034, .024, .042))
def foicinha(s): s.cabo(-.28, .02, .016); s.torno('M', [(.018, .0), (.026, .015), (.014, .04)]); s.folha('L', [(-.01, .03), (-.03, .22), (.03, .42), (.17, .54), (.36, .52), (.22, .47), (.11, .38), (.055, .22), (.03, .04)], .008, .025, 5)
def vara(s): s.fio('P', [(.0, 0, -.35), (0, 0, .3), (.02, 0, .9), (.08, 0, 1.5), (.2, 0, 2.08)], .017, .005); s.cabo(-.3, .06, .021); s.torno('M', [(.022, .07), (.030, .08), (.022, .09)]); s.anel('M', (.0, -.03, -.1), .035, .012, 'x'); s.fio('X', [(.2, 0, 2.08), (.24, 0, 1.6), (.25, 0, 1.1)], .003, .003, cor='#d8ccae', mat='pano', res=.004); s.elip('Y', (.25, 0, 1.08), (.016, .016, .024), cor='#b8322a', mat='couro')
def flecha(s): s.cap('P', (0, 0, -.38), (0, 0, .40), .0075); s.lamina('L', .38, .13, .024, .008, 0, .8, calha=False); [s.folha('X', [(.006, -.38), (.042, -.36), (.040, -.27), (.006, -.22)], .003, .01, 3, q, cor='#a8322a', mat='pano') for q in (-1, 1)]
LIN = dict(espada=espada, machado=machado, martelo=martelo, adagas=adagas, arco=arco, lanca=lanca, besta=besta, maca=maca, bastao=bastao, luvas=luvas, foice=foice, boleadeira=boleadeira); F_ = {}
for l_, f_ in LIN.items():
    for v_ in 'abcdefgh': F_[f'{l_}_{v_}'] = (v_, None, lambda s, f=f_, v=v_: f(s, v))
for e_, c_ in COREL.items():
    for v_ in 'abcdefgh': F_[f'{e_}_{v_}'] = (v_, c_, lambda s, e=e_, v=v_: cajado(s, v, e))
for v_ in 'ab': F_[f'escudo_{v_}'] = ('a', None, lambda s, v=v_: escudo(s, v))
for n_, f_ in dict(tocha=tocha, grimorio=grimorio, orbe=orbe, totem=totem, chifre=chifre, lanterna=lanterna, amuleto=amuleto, broquel=broquel, espelho=espelho).items(): F_['mao_' + n_] = ('a', None, f_)
for n_, f_ in dict(faca=faca, picareta=picareta, machadinha=machadinha, foice=foicinha, vara=vara, flecha=flecha).items(): F_[n_] = ('a', None, f_)
def fazer(raiz, n, px=512):
    limpar(); v, cor, f = F_[n]; s = Arma(v, cor)
    if cor: s.e['G'] = ('luz', cor); v == 'h' and s.e.update(L=('cristal', tuple(np.clip(np.array(hexa(cor)) * .75 + .16, 0, 1))), B=('cristal', tuple(np.array(hexa(cor)) * .5 + .05)))
    f(s); gs = [g for g in s.gs.values() if g.p]
    for g in gs: g.alvo = int(np.clip(g.alvo * .8, 60, 900)); g.res = .0045 if n in ('faca', 'flecha') or n[:4] in ('adag', 'mao_') else g.res
    T = sum(g.alvo for g in gs)
    if T > 2300: [setattr(g, 'alvo', max(50, int(g.alvo * 2300 / T))) for g in gs]
    d = esculpe('arma_' + n, gs, px, escala=1., sombra=14); o = leve(d, gs, f'{raiz}/texturas/c'); q = np.array([v.co[:] for v in o.data.vertices]); o.name = o.data.name = 'arma_' + n; exportar(f'{raiz}/modelos/arma_{n}.glb', [o]); print('PRONTO', n, 'tri', len(o.data.polygons), 'de', np.round(q.min(0), 2), 'a', np.round(q.max(0), 2), flush=True)
if __name__ == '__main__':
    import subprocess, time
    L = sys.argv[2].split(','); L = list(F_) if L == ['todos'] else L; T_ = os.environ.get('TMPDIR', '/tmp')
    if len(L) == 1: fazer(sys.argv[1], L[0], *map(int, sys.argv[3:])); os._exit(0)
    fila, vivos = list(L), []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, sys.argv[1], n] + sys.argv[3:], stdout=open(f'{T_}/arma_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.2)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{T_}/arma_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + ' ' + ' | '.join(t.splitlines()[-3:]), round(time.time() - v[1]), 's', flush=True)
