"""Chãos do estilo talhado: placas lisas de beira viva, cor chapada com degradê, folha e pedrinha recortadas. Repetem sem emenda (4 m).
uso: chao_talhado.py <raiz>   -> texturas/chao_{cor,rel}.png (8 fatias de 512: cor + altura / relevo xy + aspereza)"""
import sys, os, math, numpy as np; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from chaos import fbm, sst, cor, tinge, lajes_ids, borda, torce, JOGO; from PIL import Image, ImageDraw; from scipy.spatial import cKDTree; from scipy.ndimage import gaussian_filter
N = 1024; T2 = math.tau
def placas(m, sem, torto=.012, anis=1.):
    """Mosaico de placas retas: distância até a beira (0..1 do vão), sorteio por placa, plano inclinado."""
    r = np.random.default_rng(sem); P = np.array([((i + r.uniform(.1, .9)) / m, (j + r.uniform(.1, .9)) / m) for i in range(m) for j in range(m)]); T = np.concatenate([P + (u, v) for u in (-1, 0, 1) for v in (-1, 0, 1)]); y, x = np.mgrid[0:N, 0:N] / N; a, b = fbm(N, 6, sem + 1, 2), fbm(N, 6, sem + 2, 2); Q = np.column_stack(((x + torto * a).ravel(), (y + torto * b).ravel())); d, i = cKDTree(T).query(Q, k=2); k = i % len(P); A, B = T[i[:, 0]], T[i[:, 1]]; e = B - A; L = np.linalg.norm(e, axis=1); bd = ((A + B) / 2 - Q) * e; bd = bd.sum(1) / L * m; s = r.normal(0, 1, (len(P), 4)); D = (Q - A) * m; f = lambda q: q.reshape(N, N)
    return f(bd), [f(s[k[:, 0], j]) for j in range(4)], f((D * s[k[:, 0], :2]).sum(1))
def recorta(C, H, P, c, h, luz=1.):   # polígono repetido nas emendas
    X = np.array(P); lo = np.floor(X.min(0)).astype(int) - 1; hi = np.ceil(X.max(0)).astype(int) + 2; w, t = hi - lo; m = Image.new('L', (int(w) * 2, int(t) * 2)); ImageDraw.Draw(m).polygon([tuple((q - lo) * 2) for q in X], fill=255); m = np.asarray(m.resize((int(w), int(t)), Image.BOX)) / 255.; iy, ix = np.ix_(np.arange(lo[1], hi[1]) % N, np.arange(lo[0], hi[0]) % N); C[iy, ix] += m[..., None] * (np.clip(np.array(c) * luz, 0, 1) - C[iy, ix]); H[iy, ix] = np.maximum(H[iy, ix], m * h)
def folhinha(C, H, x, y, a, L, w, c, h): d = np.array((math.cos(a), math.sin(a))); n = np.array((-d[1], d[0])); p = np.array((x, y)); b = p + d * L; m = p + d * L * .45; lz = .5 + .5 * math.sin(a + .8); recorta(C, H, [p, m + n * w, b], c, h, 1.12 + .14 * lz); recorta(C, H, [p, b, m - n * w], c, h * .8, .92 - .16 * lz)
def pedrinha(C, H, r, x, y, R, c, h):
    n = 6; an = np.sort(r.uniform(0, T2, n)); an = np.arange(n) * T2 / n + r.uniform(-.35, .35, n); q = [np.array((x + math.cos(t) * R * r.uniform(.8, 1.15), y + math.sin(t) * R * r.uniform(.6, .95))) for t in an]; o = np.array((x - R * .12, y - R * .18)); recorta(C, H, [p + (R * .10, R * .22) for p in q], np.array(C[int(y) % N, int(x) % N]) * .55, 0)
    for i in range(n): t = (an[i] + an[(i + 1) % n] + (T2 if i == n - 1 else 0)) / 2; l = .92 - .30 * math.sin(t + .5); recorta(C, H, [q[i], q[(i + 1) % n], o + (q[(i + 1) % n] - o) * .45, o + (q[i] - o) * .45], c, h * .8, l)
    recorta(C, H, [o + (p - o) * .47 for p in q], c, h, 1.18)
def base(c, *k): return np.ones((N, N, 1)) * cor(c)
def tom3(C, v, ca, cb, f=.8): return tinge(tinge(C, f * sst(.55, .6, v), ca), f * sst(-.55, -.6, v), cb)   # três tons chapados
def grama(cA='#5d7436', cB='#6d8440', cC='#4c622e', sem=1, q=420, cl=('#73893f', '#59702f', '#84934c')):
    b, s, t = placas(5, sem, .03); b2, s2, t2 = placas(11, sem + 9, .02); r = np.random.default_rng(sem); C = tom3(base(cA), s[0], cB, cC, .55); C = tom3(C, s2[0] * .8, cB, cC, .30); C = C * (1 + .05 * fbm(N, 3, sem + 3) + .035 * t2)[..., None]; C = tinge(C, .22 * sst(.06, .0, b2) * (s2[1] > 0), cC); H = .25 + .06 * s2[2] + .0 * b; h2 = np.zeros((N, N))
    for i in range(q):
        x, y = r.uniform(0, N, 2); c = cor(cl[r.integers(len(cl))]) * r.uniform(.90, 1.10); a0 = r.uniform(0, T2)
        for k in range(int(r.integers(2, 5))): folhinha(C, h2, x, y, a0 + k * r.uniform(.5, .9), r.uniform(26, 58), r.uniform(5, 9), c, r.uniform(.45, .8))
    return C, np.maximum(H, h2), .95
def terra(cA='#7a5e42', cB='#8a6c4c', cC='#665039', sem=21, ped=('#94816a', '#7d6d5b', '#a3917a')):
    b, s, t = placas(6, sem, .035); b2, s2, t2 = placas(15, sem + 3, .02); C = tom3(base(cA), s[0], cB, cC, .55); C = tom3(C, s2[0] * .75, cB, cC, .28); C = C * (1 + .045 * t2 + .05 * fbm(N, 4, sem + 5))[..., None]; H = .30 + .05 * s2[2] + .04 * t2; r = np.random.default_rng(sem); h = np.zeros((N, N))
    for i in range(46): pedrinha(C, h, r, *r.uniform(0, N, 2), min(8 + r.pareto(2.2) * 9, 34), cor(ped[r.integers(3)]) * r.uniform(.85, 1.1), .85)
    return C, np.maximum(H, h), .94
def pedra(cA='#77706a', cB='#8a8278', cC='#625c58', sem=41, m=5):
    b, s, t = placas(m, sem, .010); b2, s2, t2 = placas(m * 2 + 2, sem + 5, .012); C = tom3(base(cA), s[0], cB, cC, .7); C = C * (1 + .16 * np.clip(t, -1.2, 1.2) * .6 + .06 * np.clip(t2, -1, 1))[..., None]; C = tinge(C, .40 * sst(.17, .10, b) * sst(.05, .08, b), '#b3a998'); C = tinge(C, .75 * sst(.055, .0, b), '#3a332e'); return C, .35 + .45 * sst(.0, .16, b) + .05 * s[2] + .05 * t, .9
def lajes(sem=7):
    ids, k = lajes_ids(N, sem, 6, (3, 6)); ids = torce(ids, 5 * fbm(N, 5, 4, 2), 5 * fbm(N, 5, 5, 2)); D = borda(ids); v = lambda q: np.random.default_rng(q).uniform(-1, 1, k + 999)[ids]; y, x = np.mgrid[0:N, 0:N] / N; C = base('#8b8072'); C = tom3(C, v(1) * 1.0, '#9c907f', '#746a60', .8); C = C * (1 + .07 * v(2) + .05 * fbm(N, 4, 9) + .04 * np.sin(T2 * (x + v(5))) * v(6))[..., None]; b2, s2, t2 = placas(9, sem + 2, .02); C = C * (1 + .05 * np.clip(t2, -1, 1) * (v(3) > .1))[..., None]; C = tinge(C, .55 * sst(20, 13, D) * sst(6, 9, D), '#bdb09a'); C = tinge(C, .85 * sst(8, 3, D), '#40362c'); H = .25 + .55 * sst(3, 18, D) + .07 * v(4); r = np.random.default_rng(3); h = np.zeros((N, N)); P = np.argwhere(D < 3)
    for i in range(60): yy, xx = P[r.integers(len(P))]; [folhinha(C, h, xx, yy, r.uniform(0, T2), r.uniform(12, 26), r.uniform(4, 6), cor(('#66763a', '#56662f')[z % 2]), .6) for z in range(3)]
    return C, H, .88
def rubra(): return (lambda A: (A[0], A[1], .93))(terra('#a4603c', '#b7704a', '#8a4c30', 61, ('#b98363', '#8f5238', '#c69474')))
def neve():
    b, s, t = placas(4, 81, .05); b2, s2, t2 = placas(9, 84, .03); C = tom3(base('#c6d2de'), s[0], '#d6dfe8', '#b1c1d2', .7); C = C * (1 + .035 * np.clip(t, -1.5, 1.5) + .025 * np.clip(t2, -1.5, 1.5) * (s2[1] > 0))[..., None]; r = np.random.default_rng(5); h = np.zeros((N, N)); [pedrinha(C, h, r, *r.uniform(0, N, 2), r.uniform(8, 18), cor('#8d96a3'), .8) for _ in range(7)]; return C, np.maximum(.4 + .10 * np.clip(t, -1.5, 1.5) + .05 * s[2], h), .85
def lama():
    C, H, _ = terra('#4c4732', '#5a543a', '#3d3a2a', 101, ('#6b6650', '#59563f', '#777059')); a = fbm(N, 4, 102, 3); w = sst(.16, .19, a); C = tinge(C, w * .9, '#2a3029'); C = tinge(C, .5 * sst(.13, .155, a) * sst(.185, .165, a), '#6d6a4a'); return C, H * (1 - w) + .06 * w, .94 - .62 * w
def folhas():
    C, H, _ = terra('#5b4630', '#69512f', '#4a3927', 121, ('#7d6d5b', '#6d5e4c', '#8a7a64')); r = np.random.default_rng(12); h = np.zeros((N, N)); K = ('#a0622a', '#8a4a22', '#b5813a', '#74502c', '#6c7434')
    for i in range(520): x, y = r.uniform(0, N, 2); L = r.uniform(26, 52); folhinha(C, h, x, y, r.uniform(0, T2), L, L * r.uniform(.24, .36), cor(K[r.integers(5)]) * r.uniform(.78, 1.08), r.uniform(.4, .85))
    return C, np.maximum(H, h), .94
F_ = dict(grama=grama, terra=terra, pedra=pedra, lajes=lajes, rubra=rubra, neve=neve, lama=lama, folhas=folhas, areia=lambda: terra('#b0946c', '#c0a47c', '#9c815c', 141, ('#c4ac88', '#a58e6c', '#d0bb98')))
def fecha(C, H, R):
    H = np.clip(H, 0, 1); K = gaussian_filter(H, .8, mode='wrap') * .030; px = 4 / N; gx = (np.roll(K, -1, 1) - np.roll(K, 1, 1)) / (2 * px); gy = (np.roll(K, -1, 0) - np.roll(K, 1, 0)) / (2 * px); q = np.stack((-gx, gy, np.ones_like(K)), -1); q /= np.linalg.norm(q, axis=-1, keepdims=True); q = q * .5 + .5; im = lambda a: np.stack([np.asarray(Image.fromarray((np.clip(a[..., c], 0, 1) * 255 + .5).astype(np.uint8)).resize((512, 512), Image.BOX)) for c in range(a.shape[2])], -1); return im(np.dstack((C, .35 + .5 * H))), im(np.dstack((q[..., :2], np.broadcast_to(R, H.shape))))
if __name__ == '__main__':
    A = [fecha(*F_[t]()) for t in JOGO]; d = sys.argv[1] + '/texturas'; Image.fromarray(np.concatenate([a for a, _ in A])).save(d + '/chao_cor.png'); Image.fromarray(np.concatenate([b for _, b in A])).save(d + '/chao_rel.png'); print('PRONTO chao', JOGO)
