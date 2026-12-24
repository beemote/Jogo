"""Peças de cenário em ruína, no mesmo padrão. uso: cenario.py <pasta> <peça> [textura]"""
from motor import *; from motor import _uniao; import pickle
PED, PED2, PED3 = '#7d7062', '#665c52', '#8d7c66'
def P_(cor=PED, res=.028, dec=.10, **k): return G('pedra', cor, k=0, res=res, dec=dec, gasto=.9, sujo=.8, **k)
def bloco(g, c, h, r, cor=None, R=None, q=.012):   # pedra talhada gasta: cantos comidos e ligeiramente torta
    R = rot(*r.normal(0, 1.1, 3)) if R is None else R; c = np.array(c, float); h = np.array(h, float); sm = int(r.integers(9999)); cor = H(g.cor, r.uniform(.82, 1.18)) if cor is None else cor
    def d(P):
        x = (P - c) @ R; a = np.abs(x) - h + q; b = np.linalg.norm(np.maximum(a, 0), axis=1) + np.minimum(a.max(1), 0) - q; can = (np.sort(np.abs(x) - h, axis=1)[:, 1:]).sum(1) * .7   # canto = duas faces perto
        return np.maximum(b, can + .030 + .035 * ruido(P * 7 + sm, 3))
    m = np.linalg.norm(h) + .01; return g._add(d, (c - m, c + m), cor, 'raiz', False)
def fiadas(g, x0, x1, y, z0, z1, esp, r, topo=None, fura=None, hz=.24, lg=(.32, .62)):   # parede de blocos com amarração, topo quebrado
    z = z0; i = 0
    while z < z1 - .05:
        a = hz * r.uniform(.85, 1.15); x = x0 - r.uniform(0, .25)
        while x < x1:
            w = r.uniform(*lg); xm = x + w / 2; x += w; xa, xb = max(xm - w / 2, x0), min(xm + w / 2, x1)
            if xb - xa < .08 or (topo and z + a * .6 > topo(xm)) or (fura and fura((xa + xb) / 2, z + a / 2)): continue
            bloco(g, ((xa + xb) / 2, y + r.normal(0, .012), z + a / 2), ((xb - xa) / 2 - .006, esp + r.normal(0, .012), a / 2 - .006), r, R=rot(0, r.normal(0, .5), r.normal(0, .8)))
        z += a; i += 1
def muro():   # 4 m, meia altura, topo desmoronado
    r = np.random.default_rng(1); g = P_(musgo=.35, lama=.3); fiadas(g, -2, 2, 0, 0, 2.2, .24, r, topo=lambda x: 1.35 + .55 * S(x * 1.7 + 1) + .25 * S(x * 5)); [bloco(g, (r.uniform(-1.9, 1.9), r.choice((-1, 1)) * r.uniform(.45, .9), .10), r.uniform(.09, .20, 3), r, R=rot(*r.uniform(-40, 40, 3))) for _ in range(9)]; return [g]
def arco():   # portal ogival 4,4 m com colunetas, capitéis e friso
    r = np.random.default_rng(2); g = P_(res=.032, musgo=.25, lama=.35); L, zi = .95, 2.2; og = lambda x, z, f=0: (np.abs(x) < L + f) & ((z < zi) | (np.hypot(np.abs(x) + L * .55, z - zi) < L * 1.55 + f)); fiadas(g, -2.2, 2.2, 0, 0, 4.6, .32, r, topo=lambda x: 4.5 - .9 * max(0, x) ** 1.2 * .5 + .2 * S(x * 6), fura=lambda x, z: og(x, z, .16), hz=.30, lg=(.38, .72))
    for sx in (1, -1):
        for a in np.arange(5, 58, 10.6): t = math.radians(a); c = (sx * (-L * .55 + (L * 1.55 + .11) * C(t)), 0, zi + (L * 1.55 + .11) * S(t)); bloco(g, c, (.13, .40, .135), r, R=rot(0, sx * -a, 0), cor=H(PED3, r.uniform(.9, 1.1)))
        for y in (-.33, .33):
            g.cap((sx * (L + .10), y, .30), (sx * (L + .10), y, zi - .22), .085, .080, cor=PED3); g.caixa((sx * (L + .10), y, .15), (.15, .15, .15), .02, cor=PED3); g.caixa((sx * (L + .10), y, zi - .05), (.155, .155, .06), .015, cor=PED3); g.elip((sx * (L + .10), y, zi - .16), (.125, .125, .10), cor=PED3); g.toro((sx * (L + .10), y, .335), .085, .032, cor=PED3)
    [bloco(g, (r.uniform(-2.2, 2.2), r.choice((-1, 1)) * r.uniform(.5, 1.0), .10), r.uniform(.08, .20, 3), r, R=rot(*r.uniform(-40, 40, 3))) for _ in range(8)]; return [g]
def pedra():
    r = np.random.default_rng(21); g = P_(PED2, res=.012, dec=.14, lama=.05); bloco(g, (0, 0, .07), (.13, .09, .075), r, R=rot(18, 9, 30), q=.02); return [g]
def lasca():
    r = np.random.default_rng(23); g = P_(PED2, res=.012, dec=.14, lama=.03); bloco(g, (0, 0, .03), (.17, .12, .030), r, R=rot(7, -6, 0), q=.012); return [g]
def _fuste(g, z0, z1, R0, r, quebra=None, n=16):
    def d(P): th = np.arctan2(P[:, 1], P[:, 0]); h = (P[:, 2] - z0) / 4.; R = R0 * (1 - .14 * h) - .020 * np.abs(np.cos(th * n / 2)) ** .5; x = np.hypot(P[:, 0], P[:, 1]) - R; x = np.maximum(x, z0 - P[:, 2]); t = z1 if quebra is None else z1 + quebra(P); return np.maximum(x, (P[:, 2] - t) * .7) + .010 * ruido(P * 9, 4) + .05 * sst(.55, .85, ruido(P * 3.3, 14))
    g._add(d, ((-R0 - .06, -R0 - .06, z0 - .05), (R0 + .06, R0 + .06, z1 + .4)), H(PED3, .95), 'raiz', False)
def _pe(g, R0): g.caixa((0, 0, .11), (R0 * 1.55, R0 * 1.55, .11), .02); g.caixa((0, 0, .27), (R0 * 1.36, R0 * 1.36, .06), .015); g.toro((0, 0, .385), R0 * 1.10, .075, cor=PED3); g.toro((0, 0, .50), R0 * 1.0, .045, cor=PED3)
def coluna():
    r = np.random.default_rng(3); g = P_(lama=.3, musgo=.15); R0 = .30; _pe(g, R0); _fuste(g, .50, 3.6, R0, r); g.toro((0, 0, 3.55), .28, .04, cor=PED3)
    for i in range(8): a = i * T2 / 8; u = np.array((C(a), S(a), 0)); g.cap(tuple(u * .26 + (0, 0, 3.62)), tuple(u * .40 + (0, 0, 3.98)), .075, .055, cor=PED3); g.elip(tuple(u * .44 + (0, 0, 3.97)), (.075, .075, .065), cor=PED3)
    g.elip((0, 0, 3.80), (.30, .30, .24), cor=PED3); bloco(g, (0, 0, 4.12), (.50, .50, .10), r, R=np.eye(3), cor=hexa(PED3)); return [g]
def toco():
    r = np.random.default_rng(4); g = P_(lama=.3, musgo=.35); R0 = .30; _pe(g, R0); _fuste(g, .50, 1.55, R0, r, quebra=lambda P: .55 * P[:, 0] + .28 * ruido(P * 4, 5)); [bloco(g, (r.normal(0, .75), r.normal(0, .75), .09), r.uniform(.07, .18, 3), r, R=rot(*r.uniform(-50, 50, 3))) for _ in range(10)]; return [g]
def caida():   # fuste tombado em três tambores
    r = np.random.default_rng(5); g = P_(lama=.35, musgo=.35)
    for i, (x, L, inc) in enumerate(((-1.15, .55, 3), (.05, .50, -4), (1.30, .48, 14))):
        R = rot(0, 90, inc); c = np.array((x, .10 * i * (-1) ** i, .27))
        def d(P, R=R, c=c, L=L): q = (P - c) @ R; th = np.arctan2(q[:, 1], q[:, 0]); return np.maximum(np.hypot(q[:, 0], q[:, 1]) - .285 + .020 * np.abs(np.cos(th * 8)) ** .5, np.abs(q[:, 2]) - L + .10 * ruido(P * 5, 7)) + .010 * ruido(P * 9, 4)
        g._add(d, (c - .75, c + .75), H(PED3, r.uniform(.85, 1.05)), 'raiz', False)
    [bloco(g, (r.uniform(-1.8, 1.8), r.normal(0, .6), .06), r.uniform(.05, .15, 3), r, R=rot(*r.uniform(-50, 50, 3))) for _ in range(12)]; return [g]
def entulho():
    r = np.random.default_rng(6); g = P_(res=.022, lama=.3, musgo=.2)
    for i in range(46): d = abs(r.normal(0, .75)); a = r.uniform(0, T2); t = r.uniform(.05, .22) * (1.25 - .35 * min(d, 2)); h = max(0, .42 * (1 - d / 1.1)) * r.uniform(.4, 1); bloco(g, (C(a) * d * 1.3, S(a) * d, h + t * .5), (t * r.uniform(.8, 1.7), t * r.uniform(.7, 1.2), t * r.uniform(.45, .9)), r, R=rot(*r.uniform(-60, 60, 3)))
    m = G('madeira', '#40301f', k=.006, res=.022, dec=.15, sujo=.9); [m.caixa((r.normal(0, .5), r.normal(0, .5), .30 + .1 * i), (r.uniform(.5, 1.0), .055, .045), .01, R=rot(0, r.uniform(-30, 30), r.uniform(0, 180))) for i in range(4)]; return [g, m]
def braseiro():
    r = np.random.default_rng(7); f = G('ferro', '#46413d', k=0, res=.0085, dec=.10, gasto=1., folheado=np.array(hexa('#6e5333'))); taca = lambda P: np.maximum(np.abs(d_elip(P, (0, 0, 1.22), (.40, .40, .30))) - .012, P[:, 2] - 1.22); f._add(taca, ((-.45, -.45, .88), (.45, .45, 1.26)), None, 'raiz', False); f.toro((0, 0, 1.22), .40, .024)
    for i in range(12): a = i * T2 / 12; f.cap((C(a) * .40, S(a) * .40, 1.22), (C(a) * .46, S(a) * .46, 1.42), .020, .004)
    for i in range(3):
        a = i * T2 / 3; p = [(C(a) * x, S(a) * x, z) for x, z in ((.30, 1.02), (.16, .72), (.13, .42), (.34, .05))]; [f.cap(u, v, .024) for u, v in zip(p, p[1:])]; f.cap(p[3], (C(a) * .43, S(a) * .43, .02), .030, .020)
    f.toro((0, 0, .70), .155, .018); f.toro((0, 0, .44), .13, .016); f.toro((0, 0, .18), .25, .014); m = G('luz', '#ff6a1c', k=.01, res=.016, dec=.2)
    for i in range(16): m.elip((r.normal(0, .15), r.normal(0, .15), 1.15 + r.uniform(0, .10)), (.06, .05, .045))
    return [f, m]
def jaula():
    f = G('ferro', '#5a4636', k=0, res=.0125, dec=.10, gasto=.8, lama=.3); 
    for i in range(20): a = i * T2 / 20; f.cap((C(a) * .55, S(a) * .55, .05), (C(a) * .55, S(a) * .55, 1.55), .015); f.cap((C(a) * .55, S(a) * .55, 1.55), (C(a) * .06, S(a) * .06, 2.02), .015)
    for z in (.06, .55, 1.05, 1.55):
        def d(P, z=z): return np.maximum(np.abs(np.hypot(P[:, 0], P[:, 1]) - .55) - .012, np.abs(P[:, 2] - z) - .032)
        f._add(d, ((-.6, -.6, z - .05), (.6, .6, z + .05)), None, 'raiz', False)
    f.toro((0, 0, 2.08), .07, .018, R=rot(90)); m = G('madeira', '#3c2d1e', k=0, res=.02, dec=.15, lama=.2); [m.caixa((x, 0, .045), (.085, math.sqrt(max(.55 ** 2 - x * x, .02)), .025), .006) for x in np.arange(-.45, .5, .18)]; return [f, m] + ossos_(.0, .12, .75)
def cranio(o, c, R, e=1.):
    c = np.array(c, float); f = lambda q: c + R @ np.array(q) * e; o.elip(f((0, .02, .10)), np.array((.072, .090, .078)) * e, R=R); o.elip(f((0, -.055, .055)), np.array((.050, .045, .055)) * e, R=R); o.cap(f((-.045, -.06, .085)), f((.045, -.06, .085)), .022 * e); o.cap(f((-.03, -.075, .005)), f((.03, -.075, .005)), .018 * e)
    for sx in (1, -1): o.elip(f((sx * .028, -.105, .082)), np.array((.020, .03, .018)) * e, R=R, corta=True)
    o.elip(f((0, -.110, .048)), np.array((.011, .03, .017)) * e, R=R, corta=True)
def ossos_(x, z, e=1.):
    r = np.random.default_rng(8); o = G('osso', '#9c8b70', k=.006, res=.0095, dec=.16, dir=(1, .3, .1), sujo=1., lama=.12); b = lambda p: (x + p[0] * e, p[1] * e, z + p[2] * e)
    for i in range(7):
        u = -.42 + .10 * i; o.elip(b((u, 0, .10)), np.array((.040, .035, .032)) * e); R0 = .16 - .012 * abs(i - 3)
        for s in (1, -1):
            q = [b((u + .02 * t, s * R0 * S(a) * 1.0, .10 + R0 * (1 - C(a)) * .85)) for t, a in enumerate(np.linspace(0, 2.5 if r.uniform() < .8 else 1.4, 6))]; [o.cap(m, n, .012 * e, .010 * e) for m, n in zip(q, q[1:])]
    cranio(o, b((-.62, .06, .02)), rot(-20, 20, -70), 1.25 * e)
    for (a, c_) in (((.35, .15, .04), (.75, .32, .04)), ((.38, -.12, .04), (.80, -.05, .04)), ((-.2, .32, .03), (.15, .48, .04))): a, c_ = b(a), b(c_); o.cap(a, c_, .016 * e); [o.elip(np.array(q) + d_, .025 * e) for q in (a, c_) for d_ in ((0, .012, 0), (0, -.012, .008))]
    return [o]
def ossada(): return ossos_(0, 0, 1.6)
def arvore():   # árvore morta retorcida com raízes
    r = np.random.default_rng(11); g = G('casca', '#4a3d31', k=.05, res=.026, dec=.12, dir=(.1, .05, 1), sujo=.8, musgo=.25)
    def ramo(p, d, R0, L, n, nv):
        p = np.array(p, float); d = np.array(d, float); t = 0
        for i in range(n):
            d = d + r.normal(0, .20 + .10 * nv, 3) + (0, 0, .05); d /= np.linalg.norm(d); q = p + d * L / n; r1 = R0 * (1 - .75 * (i + 1) / n) + .004; r0 = R0 * (1 - .75 * i / n) + .004; g.cap(p, q, max(r0, .016), max(r1, .012), cor=H('#4a3d31', r.uniform(.85, 1.15)))
            if nv < 3 and i >= (1 if nv else 2) and r.uniform() < (.95 if nv < 2 else .6): e = np.cross(d, r.normal(0, 1, 3)); e /= np.linalg.norm(e); ramo(q, d * .55 + e * .85 + (0, 0, .15), r1 * .72, L * r.uniform(.48, .68), max(3, n - 1), nv + 1)
            p = q
    ramo((0, 0, .1), (.12, .05, 1), .27, 3.6, 7, 0); ramo((.05, .0, 1.5), (-.7, .3, .7), .14, 2.4, 5, 1)
    for i in range(8): a = i * T2 / 8 + r.normal(0, .2); u = np.array((C(a), S(a), 0)); L = r.uniform(.7, 1.3); m = u * L * .5 + (0, 0, .10); e = u * L + np.array((-S(a), C(a), 0)) * r.normal(0, .25) + (0, 0, -.06); g.cap((0, 0, .45), tuple(u * .26 + (0, 0, .18)), .14, .11); g.cap(tuple(u * .26 + (0, 0, .18)), tuple(m), .11, .065); g.cap(tuple(m), tuple(e), .065, .015)
    return [g]
def estatua():   # guardião de pedra: a armadura do herói talhada em rocha, sem um braço
    import heroi; r = np.random.default_rng(12); g = P_(res=.022, dec=.10, musgo=.4, lama=.25); e = 1.75; ps = [x for f in (heroi.peito, heroi.pes, heroi.cabeca) for x in f() if x.mat not in ('malha',)]; base_ = .75
    for x in ps:
        for (d, bb, c, o) in x.p: g._add(lambda P, d=d: d((P - (0, 0, base_)) / e) * e - .006, (bb[0] * e + (0, 0, base_) - .02, bb[1] * e + (0, 0, base_) + .02), H(PED3, .95), 'raiz', False)
    g.caixa((-.95, .0, 2.55), (.45, .6, .62), .02, corta=True, R=rot(0, 14, 0)); g.caixa((0, 0, .12), (.75, .75, .12), .02); g.caixa((0, 0, .45), (.60, .60, .24), .02); g.caixa((0, 0, .72), (.68, .68, .05), .015); g.k = 0; return [g]
def estandarte():
    m = G('madeira', '#3a2b1d', k=0, res=.012, dec=.14, dir=(0, 0, 1), lama=.3); m.cap((0, 0, 0), (0, 0, 3.5), .035, .028); m.cap((-.62, -.04, 3.2), (.62, -.04, 3.2), .024); f = G('ouro', '#7d6236', k=0, res=.010, dec=.2, sujo=1.); f.cap((0, 0, 3.5), (0, 0, 3.82), .035, .003); [f.elip((s * .63, -.04, 3.2), .036) for s in (1, -1)]
    p = G('pano', '#4d1712', k=0, res=.013, dec=.10, dir=(0, 0, 1), sujo=.9); pano(p, (0, -.055, 3.2), (0, -1, .02), .52, 2.1, dobras=.05, nd=4, abre=1.02, raio=6., rasgo=.35, sem=4, furos=.12, t=.012); f2 = np.array(hexa('#a5813f')) * .8
    return [m, f, p]
PECAS = {k: v for k, v in dict(pedra=pedra, lasca=lasca, muro=muro, arco=arco, coluna=coluna, toco=toco, caida=caida, entulho=entulho, braseiro=braseiro, jaula=jaula, ossada=ossada, arvore=arvore, estatua=estatua, estandarte=estandarte).items()}
TAMS = dict(arco=2048, estatua=2048, muro=2048, arvore=2048); ESC = dict(pedra=1.2, lasca=1.2, braseiro=1.4, jaula=1.4, ossada=1.4, estandarte=1.6)
if __name__ == '__main__':
    q, n = sys.argv[1:3]; t = int(sys.argv[3]) if len(sys.argv) > 3 else 1024; limpar(); t = t * TAMS.get(n, 1024) // 1024; d = esculpe('c_' + n, PECAS[n](), t, escala=ESC.get(n, 2.6), sombra=16); salva_tex(d, q); [d.pop(k) for k in ('cor', 'rel', 'orm')]; d['W'] = None; o = objeto(d); exportar(f'{q}/c_{n}.glb', [o]); print('ok', n, len(d['F']), flush=True); os._exit(0)
