"""Oito texturas de chão que se repetem sem emenda, pintadas por conta. Saem lado a lado numa imagem só."""
import numpy as np, os; from PIL import Image; from scipy.ndimage import gaussian_filter
N = 512; SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'texturas'); g = np.random.default_rng(5)
def n(e, s=0, an=None): r = np.random.default_rng(s).normal(0, 1, (N, N)); q = gaussian_filter(r, an or e, mode='wrap'); return q / q.std()
def st(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def vor(k, s, el=1.):
    r = np.random.default_rng(s); P = np.array([((i + r.uniform(.1, .9)) / k, (j + r.uniform(.1, .9)) / k) for i in range(k) for j in range(k)]); y, x = np.mgrid[0:N, 0:N] / N; d1 = np.full((N, N), 9.); d2 = d1.copy(); idx = np.zeros((N, N), int)
    for q, p in enumerate(P):
        dx = abs(x - p[0]); dx = np.minimum(dx, 1 - dx); dy = abs(y - p[1]); dy = np.minimum(dy, 1 - dy) * el; d = np.hypot(dx, dy); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); idx = np.where(m, q, idx); d1 = np.where(m, d, d1)
    return d1 * k, d2 * k, idx
def cor(c, f): return np.array(c, float) * f[..., None]
def riscos(c, qtd, L, larg, s, dirv=1.):
    """pinceladas curvas (folhas de grama) desenhadas com repetição"""
    from PIL import ImageDraw
    S = 2; im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((N * S, N * S)); d = ImageDraw.Draw(im); r = np.random.default_rng(s); base = np.array(im).astype(float)
    for _ in range(qtd):
        x, y = r.uniform(0, N * S, 2); a = -np.pi / 2 + r.normal(0, .55) * dirv; l = L * S * r.uniform(.6, 1.3); k = r.normal(0, .5); b = base[int(y) % (N * S), int(x) % (N * S)] * r.uniform(.72, 1.34) + np.array([10, 12, 0]) * r.uniform(-1, 1.5); p = [(x, y)]
        for q in range(4): a += k * .25; p.append((p[-1][0] + np.cos(a) * l / 4, p[-1][1] + np.sin(a) * l / 4))
        nx, ny = -np.sin(a) * larg * S, np.cos(a) * larg * S; pol = [(p[0][0] - nx, p[0][1] - ny), (p[0][0] + nx, p[0][1] + ny), (p[2][0] + nx * .7, p[2][1] + ny * .7), p[4], (p[2][0] - nx * .7, p[2][1] - ny * .7)]
        for ox in (0, N * S, -N * S):
            for oy in (0, N * S, -N * S):
                q = [(u + ox, v + oy) for u, v in pol]
                if max(u for u, _ in q) < 0 or min(u for u, _ in q) > N * S or max(v for _, v in q) < 0 or min(v for _, v in q) > N * S: continue
                d.polygon(q, fill=tuple(int(np.clip(v, 0, 255)) for v in b))
    return np.array(im.resize((N, N), Image.LANCZOS)).astype(float)
gr = riscos(cor((112, 142, 62), 1 + .10 * n(26, 1) + .05 * n(7, 2)), 9000, 20, 1.5, 3)
te = cor((146, 112, 76), 1 + .09 * n(20, 4) + .07 * n(4, 5) + .04 * n(1, 6)); d1, d2, i = vor(17, 7); m = (d1 < .36 * np.random.default_rng(8).uniform(-1.1, 1.0, 289)[i]); te = np.where(m[..., None], cor((170, 146, 116), 1.12 - .9 * d1), te * (1 - .22 * st(.5, .33, d1) * 1)[..., None])
d1, d2, i = vor(6, 9, 1.4); b = d2 - d1; v = np.random.default_rng(1).uniform(.82, 1.14, 36)[i]; pe = cor((134, 126, 118), v * (.62 + .42 * st(.0, .16, b)) * (1 + .08 * n(9, 10, (3, 12)) + .05 * n(1.4, 11))) + 26 * (st(.05, .12, b) * st(.24, .13, b))[..., None]
d1, d2, i = vor(9, 12, 1.1); b = d2 - d1; v = np.random.default_rng(2).uniform(.80, 1.12, 81)[i]; t = np.random.default_rng(3).normal(0, 6, (81, 1))[i] * np.array([1, .6, .1]); ca = (np.array((178, 164, 144)) + t) * (v * (.40 + .62 * st(.03, .20, b)) * (1 + .05 * n(3, 13) + .03 * n(1, 14)))[..., None] + 24 * (st(.10, .2, b) * st(.42, .22, b))[..., None]; ca = ca * (st(.0, .08, b) * .5 + .5)[..., None] + (1 - st(0, .1, b))[..., None] * np.array((52, 56, 30)) * .6
y, x = np.mgrid[0:N, 0:N] / N; on = np.sin(2 * np.pi * (y * 9 + .25 * np.sin(2 * np.pi * x * 2) + .10 * n(24, 15))); ar = cor((200, 118, 78), 1 + .065 * on + .07 * n(24, 16) + .035 * n(1.2, 17)); d1, d2, i = vor(13, 18); m = d1 < .2 * np.random.default_rng(4).uniform(0, 1.1, 169)[i]; ar = np.where(m[..., None], cor((158, 84, 58), 1.2 - 1.4 * d1), ar)
ne = cor((226, 234, 245), 1 + .035 * n(24, 19, (10, 34)) + .022 * n(6, 20) + .012 * n(1, 21)); ne -= np.array([22, 13, 3]) * st(.3, 1.6, n(16, 22))[..., None]
la = cor((104, 92, 62), 1 + .13 * n(18, 23) + .08 * n(5, 24) + .03 * n(1, 25)); p = st(.75, 1.05, n(15, 26)); la = la * (1 - p)[..., None] + np.array((70, 84, 68)) * (p * (1 + .2 * st(0, 2, n(8, 27))))[..., None]; la = riscos(la, 1400, 14, 1.4, 28, 2.)
fo = riscos(cor((92, 92, 48), 1 + .1 * n(16, 29)), 2500, 15, 1.4, 30); from PIL import ImageDraw; F = Image.fromarray(np.clip(fo, 0, 255).astype(np.uint8)); D = ImageDraw.Draw(F)
for _ in range(620):
    X, Y = g.uniform(0, N, 2); a = g.uniform(0, 6.28); L = g.uniform(6, 12); c = [(168, 112, 48), (146, 82, 42), (184, 146, 62), (110, 104, 48)][g.integers(4)]; c = tuple(int(v * g.uniform(.75, 1.15)) for v in c); u = np.array([np.cos(a), np.sin(a)]) * L; w = np.array([-u[1], u[0]]) * .42
    for ox in (0, N, -N):
        for oy in (0, N, -N): q = np.array([X + ox, Y + oy]); D.polygon([tuple(q - u), tuple(q + w), tuple(q + u), tuple(q - w)], fill=c); D.line([tuple(q - u), tuple(q + u)], fill=tuple(int(v * .7) for v in c))
fo = np.array(F).astype(float); os.makedirs(SAI, exist_ok=True)
L = [np.clip(v, 0, 255).astype(np.uint8) for v in (gr, te, pe, ca, ar, ne, la, fo)]; Image.fromarray(np.concatenate(L, 0)).save(f'{SAI}/chao.png')
r = np.stack([n(24, 40), n(8, 41), n(2.2, 42)], -1); Image.fromarray(np.clip(127 + r * 42, 0, 255).astype(np.uint8)).save(f'{SAI}/ruido.png')
