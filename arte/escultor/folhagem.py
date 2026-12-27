"""Atlas de folhas (4x4 ramos com transparência) e cartões: copa de árvore, capim, flor. A cor vem do vértice; a textura traz a forma e a sombra.
uso: folhagem.py <texturas/folhas.png>"""
import numpy as np, sys, math; from PIL import Image, ImageDraw
S, C, T2 = math.sin, math.cos, math.tau; CE = 512; Z = 1024   # desenha a 1024 por célula e reduz para CE
NOMES = 'copa florada pinho salgueiro palma fina samambaia capim junco seca espiga flores larga flor hera galhos'.split(); CEL = {n: i for i, n in enumerate(NOMES)}
class Tela:
    def __init__(s, sem): s.im = Image.new('RGBA', (Z, Z), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im); s.r = np.random.default_rng(sem)
    def folha(s, p, a, L, w, v=1., cor=(1, 1, 1), ponta=1., nerv=True, cv=0.):   # a = ângulo; v = claridade
        p = np.array(p, float); n = 9; t = np.linspace(0, 1, n); an = a + cv * t; e = np.cumsum(np.column_stack((np.cos(an), -np.sin(an))) * L / n, 0) + p; e[0] = p; lar = w * np.sin(np.pi * t ** (.75 * ponta)) ** .8; no = np.column_stack((np.sin(an), np.cos(an))); A, B = e + no * lar[:, None], e - no * lar[:, None]; c = np.array(cor) * 235 * v; k = lambda f: tuple(np.clip(c * f, 0, 255).astype(int)) + (255,)
        s.d.polygon([tuple(q) for q in np.concatenate((A, B[::-1]))], fill=k(1.)); s.d.polygon([tuple(q) for q in np.concatenate((e, B[::-1]))], fill=k(.74))
        if nerv:
            s.d.line([tuple(q) for q in e], fill=k(1.18), width=max(2, int(w * .09)))
    def haste(s, P, w, v=.5, cor=(1, .82, .62)): c = np.array(cor) * 235 * v; s.d.line([tuple(p) for p in P], fill=tuple(np.clip(c, 0, 255).astype(int)) + (255,), width=int(w), joint='curve')
def desenha(n):
    t = Tela(CEL[n] + 3); r = t.r; M = Z / 2
    if n in ('copa', 'florada'):   # ramos que abrem do centro: contorno recortado, com vãos, e não um disco
        F = []; nr = 13
        for i in range(nr):
            a = i * T2 / nr + r.normal(0, .16); L = r.uniform(.30, .475) * Z * (1 if i % 3 else .80); cv = r.normal(0, .45); P = [np.array((M, M))]
            for k in range(9): b = a + cv * k / 9; P.append(P[-1] + np.array((C(b), -S(b))) * L / 9)
            t.haste([tuple(q) for q in P], 10, .34); t.haste([tuple(q) for q in P[5:]], 6, .42)
            for k in range(2, 10):
                q = P[k]; b = a + cv * k / 9; f = k / 9
                if n == 'copa':
                    for sd in (-1, 1): F.append((f + r.uniform(-.1, .1), 'f', q + r.normal(0, 9, 2), b + sd * r.uniform(.45, 1.15), r.uniform(74, 104) * (1.1 - .25 * f), r.uniform(21, 29)))
                    if k > 4: s2 = 1 if k % 2 else -1; e = q + np.array((C(b + s2 * .8), -S(b + s2 * .8))) * r.uniform(50, 92); t.haste([tuple(q), tuple(e)], 5, .40); F += [(f, 'f', e, b + s2 * .8 + w, r.uniform(64, 88), 21) for w in (-.7, 0, .7)]
                elif k > 2: F.append((f + r.uniform(-.1, .1), 'c', q + r.normal(0, 26, 2), b, r.uniform(50, 66), 0))
            if n == 'copa': F.append((1.02, 'f', P[-1], a + cv, 100, 27))
        F += [(r.uniform(.75, 1.1), 'f' if n == 'copa' else 'c', np.array((M, M)) + r.normal(0, .085, 2) * Z, r.uniform(0, T2), r.uniform(70, 98) if n == 'copa' else 58, 25) for _ in range(34 if n == 'copa' else 22)]
        for z, q, p, a, L, w in sorted(F, key=lambda x: x[0]):
            v = (.40 + .60 * z) * r.uniform(.76, 1.16)
            if q == 'f': t.folha(p, a, L, w, v, (r.uniform(.92, 1.08), 1, r.uniform(.72, .98)))
            else: b = r.uniform(0, T2); [t.folha(p, b + k * T2 / 5, L, L * .42, v * r.uniform(.9, 1.1), (1, .97, .92), .8) for k in range(5)]; t.d.ellipse([p[0] - 11, p[1] - 11, p[0] + 11, p[1] + 11], fill=(int(150 * min(v, 1)), int(105 * min(v, 1)), int(60 * min(v, 1)), 255))
    elif n == 'hera':
        for i in range(26): a = r.uniform(0, T2); R = r.uniform(.2, .40) * Z; t.haste([(M, M), (M + C(a) * R, M - S(a) * R)], 9, .38)
        for i in range(170): z = i / 170; R = Z * .41 * math.sqrt(r.uniform(0, 1)) * (1.04 - .42 * z); a = r.uniform(0, T2); p = (M + C(a) * R, M - S(a) * R * .92); v = (.42 + .62 * z) * r.uniform(.82, 1.12); [t.folha(p, a + k * .95, 78 - 16 * abs(k), 22, v) for k in (-1, 1, 0)]
    elif n == 'pinho':
        for lado in range(-4, 5):
            a = math.pi / 2 + lado * .30; P0 = np.array((M, Z * .97)); L = Z * (.90 - .08 * abs(lado)); e = P0 + np.array((C(a), -S(a))) * L; t.haste([P0, e], 13, .42)
            for i in range(80):
                k = .10 + .90 * i / 80; q = P0 + (e - P0) * k
                for sd in (-1, 1): t.folha(q, a + sd * r.uniform(.45, .85), r.uniform(75, 115) * (1.05 - .45 * k), 7, (.45 + .55 * k) * r.uniform(.8, 1.2), (1, 1, 1), 1, False)
    elif n == 'salgueiro':
        for x in np.linspace(.10, .90, 11):
            x0 = x * Z; L = r.uniform(.70, .97) * Z; P = [(x0 + 22 * S(k * 5 + x * 9), k * L) for k in np.linspace(0, 1, 14)]; t.haste(P, 6, .5)
            for i in range(34): k = i / 34; j = min(int(k * 13), 12); q = P[j]; q = (q[0], k * L); t.folha(q, -math.pi / 2 + (1 if i % 2 else -1) * r.uniform(.35, .7), r.uniform(80, 115), 13, r.uniform(.55, 1.05))
    elif n in ('palma', 'samambaia'):
        P = [(M + 60 * S(k * 1.5), Z * (1 - k * .97)) for k in np.linspace(0, 1, 20)]; t.haste(P, 16 if n == 'palma' else 10, .7)
        for i in range(46):
            k = .06 + .93 * i / 46; j = min(int(k * 19), 18); q = P[j]; q = (q[0], Z * (1 - k * .97)); L = (.46 if n == 'palma' else .40) * Z * (math.sin(math.pi * min(k * .82 + .16, 1)) ** .7)
            for sd in (-1, 1):
                if n == 'palma': t.folha(q, math.pi / 2 - sd * r.uniform(.72, 1.0), L, 17, r.uniform(.6, 1.05), cv=sd * .55)
                else:
                    a = math.pi / 2 - sd * 1.15; [t.folha((q[0] + C(a) * L * f, q[1] - S(a) * L * f), a + (.9 if g % 2 else -.9), 44 * (1 - f * .6), 11, (.55 + .5 * f) * r.uniform(.85, 1.1), nerv=False) for g, f in enumerate(np.linspace(.05, .95, 11))]
    elif n == 'fina':
        for i in range(34):
            z = i / 34; a = r.uniform(0, T2); R = r.uniform(0, .20) * Z; p = np.array((M + C(a) * R, M - S(a) * R)); b = a + r.normal(0, .5); L = r.uniform(.20, .30) * Z; e = p + np.array((C(b), -S(b))) * L; t.haste([p, e], 5, .45)
            for k in np.linspace(.1, 1, 15): [t.folha(p + (e - p) * k, b + sd * 1.1, 40, 9, (.5 + .55 * z) * r.uniform(.85, 1.1), nerv=False) for sd in (-1, 1)]
    elif n in ('capim', 'junco', 'espiga', 'flores'):
        q = dict(capim=60, junco=30, espiga=34, flores=30)[n]
        for i in range(q): z = i / q; x = M + r.normal(0, .13) * Z; a = math.pi / 2 - (x - M) / Z * 1.7 + r.normal(0, .16); t.folha((x, Z * .995), a, r.uniform(.45, .95 if n == 'capim' else .8) * Z, r.uniform(7, 13), (.45 + .6 * z) * r.uniform(.85, 1.1), (1, 1, .9), .55, cv=r.normal(0, .35))
        if n != 'capim':
            for i in range(9 if n != 'flores' else 13):
                x = M + r.uniform(-.36, .36) * Z; h = r.uniform(.70, .96) * Z; x1 = M + (x - M) * 1.15; b = M + (x - M) * .4; t.haste([(b, Z), ((b + x1) / 2, Z - h * .55), (x1, Z - h)], 7, .7, (1, 1, .8))
                if n == 'junco': t.haste([(x1, Z - h + 10), (x1 + 3, Z - h + 150)], 30, .62, (1, .62, .36))
                elif n == 'espiga': [t.folha((x1, Z - h + 16 * k), math.pi / 2 + (.5 if k % 2 else -.5), 50, 12, r.uniform(.8, 1.1), (1, .92, .6), nerv=False) for k in range(13)]
                else: [t.folha((x1, Z - h + 34 * k), math.pi / 2 + (1.0 if k % 2 else -1.0), 66, 17, r.uniform(.7, 1.05)) for k in range(2, 12)]
    elif n == 'larga':
        for i in range(11): z = i / 11; a = r.uniform(0, T2) if i < 8 else r.uniform(.6, 2.5); t.folha((M, M * 1.1), a, r.uniform(.36, .47) * Z, r.uniform(75, 105), (.5 + .5 * z) * r.uniform(.9, 1.08), cv=r.normal(0, .3))
    elif n == 'flor':
        for k in range(16): t.folha((M, M), k * T2 / 8 + (.4 if k < 8 else 0), Z * (.46 if k < 8 else .34), 105 if k < 8 else 80, (.62 if k < 8 else .95) * r.uniform(.92, 1.06), (1, .97, .95), .8)
        [t.d.ellipse([M + C(a) * R - 24, M + S(a) * R - 24, M + C(a) * R + 24, M + S(a) * R + 24], fill=(int(210 * v), int(140 * v), int(50 * v), 255)) for a, R, v in [(r.uniform(0, T2), r.uniform(0, 85), r.uniform(.7, 1.15)) for _ in range(60)]]
    elif n in ('galhos', 'seca'):
        def ramo(p, a, L, w):
            if L < 40: return
            e = (p[0] + C(a) * L, p[1] - S(a) * L); t.haste([p, e], max(w, 4), r.uniform(.5, .8), (1, .85, .70)); [ramo(e, a + r.normal(0, .2) + sd, L * r.uniform(.62, .8), w * .66) for sd in (r.uniform(.25, .6), -r.uniform(.25, .6))]
            if n == 'seca' and L < 160: [t.folha(e, a + r.normal(0, 1), r.uniform(50, 80), 17, r.uniform(.5, 1.05), (1, .9, .75)) for _ in range(2)]
        for a0 in np.linspace(.35, math.pi - .35, 6 if n == 'galhos' else 9): ramo((M, Z * .99), a0, Z * .27, 16 if n == 'galhos' else 10)
    im = t.im.resize((CE, CE), Image.LANCZOS); A = np.asarray(im).astype(float); a = A[..., 3:] / 255; cor = A[..., :3]
    from scipy.ndimage import gaussian_filter   # a cor vaza por baixo do recorte para não dar borda escura
    fund = np.dstack([gaussian_filter(cor[..., k] * a[..., 0], 12) for k in range(3)]) / (gaussian_filter(a[..., 0], 12)[..., None] + 1e-3); cor = np.where(a > .4, cor, np.where(a + gaussian_filter(a[..., 0], 12)[..., None] > .02, fund, (cor * a).sum((0, 1)) / a.sum())); return np.dstack((np.clip(cor, 0, 255), A[..., 3])).astype(np.uint8)
def atlas(sai):
    o = np.zeros((CE * 4, CE * 4, 4), np.uint8)
    for n, i in CEL.items(): o[i // 4 * CE:i // 4 * CE + CE, i % 4 * CE:i % 4 * CE + CE] = desenha(n)
    Image.fromarray(o).save(sai)
class Copa:
    """Junta cartões. cor em 0..1 linear de pintura (sRGB); balanço no alfa."""
    def __init__(s, sem=1): s.V, s.UV, s.N, s.C, s.F = [], [], [], [], []; s.r = np.random.default_rng(sem)
    def cartao(s, cel, c, u, v, cor, n=None, bal=1., pe=False, dobra=0.):
        """c centro (ou pé, se pe), u meia largura, v meia altura (vetores)."""
        c, u, v = (np.array(x, float) for x in (c, u, v)); c = c + v if pe else c; i = CEL[cel]; x0, y0 = i % 4 / 4 + .002, 1 - (i // 4) / 4 - .002; d = .246; k = len(s.V); n = np.array((0, 0, 1.)) if n is None else np.array(n, float); n = n / np.linalg.norm(n); f = np.cross(u, v); f = f / (np.linalg.norm(f) + 1e-9) * dobra * np.linalg.norm(u)
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)): s.V.append(c + a * u + b * v - f); s.UV.append((x0 + (a + 1) / 2 * d, y0 - d + (b + 1) / 2 * d)); s.N.append(n); s.C.append((*cor, (0. if pe and b < 0 else bal)))
        if dobra: s.V.append(c + f); s.UV.append((x0 + d / 2, y0 - d / 2)); s.N.append(n); s.C.append((*cor, bal)); s.F += [(k + a, k + (a + 1) % 4, k + 4) for a in range(4)]
        else: s.F += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    def bola(s, c, r, q, cel, cores, tam, centro=None, baixo=-.35, bal=1.):
        """Cartões na casca de uma bola, deitados para fora, com normal arredondada (a copa vira um volume só na luz)."""
        c = np.array(c, float); r = np.array(r if hasattr(r, '__len__') else (r, r, r), float); ce = c if centro is None else np.array(centro, float); rg = s.r
        for i in range(q):
            z = 1 - (1 - baixo) * (i + .5) / q; a = i * 2.39996 + rg.uniform(-.4, .4); h = math.sqrt(max(0, 1 - z * z)); d = np.array((C(a) * h, S(a) * h, z)); p = c + d * r * rg.uniform(.62, .95); n = d * .75 + rg.normal(0, .35, 3); n /= np.linalg.norm(n); t = np.cross(n, (0, 0, 1.)) + 1e-3; t /= np.linalg.norm(t); b = np.cross(n, t); an = rg.uniform(0, T2); L = tam * rg.uniform(.8, 1.2); u = (t * C(an) + b * S(an)) * L; v = (-t * S(an) + b * C(an)) * L; m = p - ce; m = m / (np.linalg.norm(m) + 1e-6); m = m + (0, 0, .35); k = cores[int(rg.integers(len(cores)))]; f = (.62 + .42 * (z - baixo) / (1 - baixo)) * rg.uniform(.85, 1.15); s.cartao(cel, p, u, v, np.clip(np.array(k) * f, 0, 1), m, bal, dobra=.22)
    def objeto(s, nome='folhas'):
        from motor import _obj_, pinta_, bpy
        o = _obj_(nome, np.array(s.V), np.array(s.F)); me = o.data; uv = np.array(s.UV)[np.array(s.F).ravel()]; me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv.ravel().astype(np.float32)); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([tuple(x / np.linalg.norm(x)) for x in s.N]); m = bpy.data.materials.new('folha'); me.materials.append(m); pinta_(o, s.C); return o
if __name__ == '__main__': atlas(sys.argv[1])
