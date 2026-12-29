"""Bestiário do Ferrovento: acabamento limpo dos bichos e monstros (mesma construção das roupas do alfaiate).
A anatomia e os movimentos vêm de fauna.py/fauna2.py; aqui o corpo vira malha lisa, o pelo vira mechas de verdade,
a pedra vira bloco lapidado de quina chanfrada e o osso/chifre vira peça inteira. uso: bestiario.py <raiz> todos|lobo,golem [px]"""
import os, sys; os.environ['LIMPO'] = '1'; AQUI = os.path.dirname(os.path.abspath(__file__))
from alfaiate import *; from alfaiate import _pinta; from motor import _obj_; sys.path.insert(0, AQUI); import fauna, feras; from feras import *; import motor
from scipy.spatial import HalfspaceIntersection, ConvexHull
N0_ = lambda v: np.asarray(v, float) / (np.linalg.norm(v) + 1e-12)
def vinca(V, F, ang=38.):   # quina viva: separa a normal onde a dobra passa do ângulo
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); fu = nz(fn); viz = [[] for _ in V]; [viz[v].append(i) for i, t in enumerate(F) for v in t]; lim = math.cos(math.radians(ang)); V2, N2, F2, mp = [], [], np.zeros_like(F), {}
    for i, t in enumerate(F):
        for j, v in enumerate(t):
            q = [x for x in viz[v] if fu[x] @ fu[i] > lim]; n = nz(fn[q].sum(0)); ch = (v, *np.round(n, 1)); 
            if ch not in mp: mp[ch] = len(V2); V2.append(V[v]); N2.append(n)
            F2[i, j] = mp[ch]
    return np.array(V2), F2, np.array(N2)
def pedregulho(r_, c, r, R=None, n=12, q=.28, ch=.16):
    """Bloco lapidado: planos espalhados em volta, quina chanfrada, faces planas."""
    i = np.arange(n) + .5; fi = np.arccos(1 - 2 * i / n); th = math.pi * (1 + 5 ** .5) * i + r_.uniform(0, 6); D = np.column_stack((np.cos(th) * np.sin(fi), np.sin(th) * np.sin(fi), np.cos(fi))); D = nz(D + r_.normal(0, .20, (n, 3))); d = r_.uniform(1 - q, .98, n); H_ = HalfspaceIntersection(np.column_stack((D, -d)), np.zeros(3)).intersections; P, Q = [], []
    for a, b in zip(D, d):
        m = np.unique(np.round(H_[np.abs(H_ @ a - b) < 1e-6], 6), axis=0)
        if len(m) < 3: continue
        ce = m.mean(0); L = np.linalg.norm(m - ce, axis=1)[:, None]; m = ce + (m - ce) * np.maximum(1 - ch / np.maximum(L, 1e-6), .35); P.append(m); Q.append(np.repeat(a[None], len(m), 0))
    P, Q = np.concatenate(P), np.concatenate(Q); h = ConvexHull(P, qhull_options='QJ'); F = []
    for t in h.simplices: g = np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]]); F.append(t if g @ P[t].mean(0) > 0 else t[::-1])
    r = np.broadcast_to(np.asarray(r, float), (3,)); R = np.eye(3) if R is None else R; return (P * r) @ R.T + c, np.array(F), nz((Q / r) @ R.T)
# ================================================================ o que os bichos pedem -> peças
def juba_(s, rec, cor, comp=.07, alvo=700, g='juba', res=.012, dir=(0, 1, -.6), bb=None, osso=None):
    s.pedidos.append(dict(rec=rec, cor=cor, comp=comp, n=max(60, int(alvo * .16)), dir=dir, osso=osso, k=2.0)); return s.g(g, 'cabelo', cor, .01, res, 0, dir=dir)
def crista_(s, n, y0, y1, L, r, cor='#6f604c', tr=.9, g='espinho', osso=None, mat='osso', tinge=.0, alt=.0):
    if g == 'espinho': s.g(g, mat, cor); return   # sem fileira de espinho: cada bicho se reconhece pelo corpo
    cor = '#4fa8e6' if mat == 'cristal' else cor; f = s.pele(); W = s.peso(); s.g(g, mat, cor)
    for i in range(n):
        y = y0 + (y1 - y0) * (i + .5) / n; zz = np.linspace(2.9, .1, 560); d = f(np.column_stack((0 * zz, 0 * zz + y, zz))); k = np.argmax(d < 0)
        if d[k] >= 0: continue
        x = (1 if i % 2 else -1) * .16 * L * alt; a = V3(x, y, zz[k] - .03); l = L * (.62 + .38 * S((i + .5) / n * math.pi)) * (1.0 if i % 2 else .82); w = W(a[None]); b = max(w, key=lambda q: w[q][0]); v = N0_((x * 1.2, tr * .7, 1)); s.pec.append(P_(*espinho(a, v, l * 1.15, r * 1.5, .35, 6 if mat == 'cristal' else 5, mat), mat, cor, b, N=None, pinta=tinta(mat, (0, 0, 1)), tinge=tinge, ro=.3 if mat == 'cristal' else .6))
def espinho(a, v, L, r, curva=.3, lados=5, mat='osso'):
    u = np.linspace(0, 1, 5); up = N0_(np.cross(np.cross(v, (0, .6, -.8)), v)); Q = a + v * (u * L)[:, None] + up * (curva * L * u ** 2 * .6)[:, None]; R = r * (np.array((1, .95, .72, .40, .0)) if mat != 'cristal' else np.array((.85, 1, 1, .92, .0))); Q[3:] = Q[3:] if mat != 'cristal' else a + v * (np.array((.78, 1.)) * L)[:, None]; V, F, _ = tubo(Q, np.maximum(R, .0004), lados, False, None, 1., False); return vinca(*solda(V, F), 30.)[:2]
def solda(V, F, h=1e-5):   # junta vértices repetidos
    q = np.round(V / h).astype(np.int64); u, i, j = np.unique(q, axis=0, return_index=True, return_inverse=True); F = j.ravel()[F]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]; return V[i], F
def rocha_(g, r_, c, r, osso, R=None, q=.35, n=9, cor=None):
    r = np.broadcast_to(np.asarray(r, float), (3,)); R = rot(*r_.uniform(-25, 25, 3)) if R is None else R; mi = r.min(); V, F, N = pedregulho(r_, V3(*c), r * 1.04, R, 9 if mi < .07 else 13, .26, .16 if mi > .07 else .22); ATUAL[0].pec.append(P_(V, F, 'pedra', g.cor0, osso, N=N, pinta=tinta('pedra', (0, 0, 1), g), tinge=1.)); g.pedra_ = True; return g
ATUAL = [None]; fauna.juba = juba_; fauna.crista = crista_; import fauna2; fauna2.rocha = rocha_; F_ = fauna.F_
_ini = Fera.__init__
def _ini2(s, n): _ini(s, n); s.pec = []; s.pedidos = []; s.nus = set(); ATUAL[0] = s
Fera.__init__ = _ini2; _g = Fera.g
def _g2(s, ch, mat=None, cor=None, *a, **k):
    novo = ch not in s.gs; g = _g(s, ch, mat, cor, *a, **k)
    if novo: g.cor0 = cor or '#ffffff'
    return g
Fera.g = _g2
_cab, _quad = Fera.cabeca, Fera.quad; FERAS_ = ('lobo', 'onca', 'urso', 'javali'); feroz = lambda n: n.startswith(FERAS_)
Fera.cabeca = lambda s, incl, e=1.: _cab(s, incl, e)
def quad2(s, hs, hq, L, peito, ventre, garupa, pesc, cab, fr, tr, cauda, *a, **k):
    if feroz(s.nome): u = (1.10, 1.16, 1.30); fr = tuple(x * y for x, y in zip(fr, u)); tr = tuple(x * y for x, y in zip(tr, u)); peito = (peito[0] * 1.10, peito[1] * 1.05); pesc = (pesc[0] * .92, pesc[1], pesc[2] * 1.08, pesc[3] * 1.14)
    g = _quad(s, hs, hq, L, peito, ventre, garupa, pesc, cab, fr, tr, cauda, *a, **k); m = RAIO.get(s.nome, 1.)
    if m != 1:
        el, ca = g.elip, g.cap; cab_ = ('cabeca', 'mandibula'); g.elip = lambda c, r, *a, **k: el(c, np.asarray(r) * (m if k.get('osso') in cab_ else 1), *a, **k); g.cap = lambda a, b, r1, r2=None, *x, **k: ca(a, b, r1 * (m if k.get('osso') in cab_ else 1), None if r2 is None else r2 * (m if k.get('osso') in cab_ else 1), *x, **k)
    return g
RAIO = dict(urso_neve=1.48, urso=1.18, urso_sela=1.18, lobo=1.08, lobo_neve=1.08, lobo_sela=1.08)
def olho2(s, x, y, z, r, cor='#ffb03a', orb=True, pál='#17120e'):   # olho assentado na órbita: fundo escuro e íris acesa, os dois presos na pele
    lz = s.g('luz', 'luz', cor, 0, .0042, 36); nz_ = s.g('nariz', 'couro', pál, .004, .006, 40, sujo=.1); R_ = r * s.e; f = s.pele('corpo'); c = V3(*s.q(x, y, z))
    for _ in range(8): d = f(c[None])[0]; n = N0_([f((c + v)[None])[0] - f((c - v)[None])[0] for v in np.eye(3) * .004]); c = c - n * d
    B = base_(n, s.B[:, 2]); g_ = nz_.p; import types
    for sd in (1, -1):
        m = V3(sd, 1, 1); M = B * m[:, None]
        if orb: k = G('couro', pál, .004, .006); k.elip((c - n * R_ * .60) * m, np.array((R_ * 1.65, R_ * 1.25, R_ * .92)), osso='cabeca', R=M * np.array((sd, 1, 1))); nz_.p += k.p; nz_.alvo += 40
        lz.elip((c + n * R_ * .06) * m, np.array((R_ * 1.15, R_ * .80, R_ * .55)), osso='cabeca', R=M * np.array((sd, 1, 1)))
Fera.olho = olho2
def nuca(s, L, larg=.24, n=60, y1=.06, alem=0.):   # pelo curto atrás dos olhos, bochecha e nuca
    iB = np.linalg.inv(s.B); kc = CABECA.get(s.nome, 1.16 if feroz(s.nome) else 1.10); loc = lambda P: (P - s.H) @ iB.T / kc; d = s.B @ V3(0, -1, -.25); o = orelhas(s); mechas(s, s.corpo, s.base, L, larg, lambda P: ~o(P) & (lambda q: (q[:, 1] < y1) & (q[:, 1] > -.16) & (np.abs(q[:, 2]) < .22) & (np.abs(q[:, 0]) < .3))(loc(P)), n, d / s.e, .28)
Fera.quad = quad2; CABECA = {'urso_neve': 1.02, 'esqueleto': 1.22, 'golem': 1.0, 'golem_gelo': 1.0, 'golem_brasa': 1.0, 'ente': 1.05, 'rainha_raiz': 1.0}; CLARO = {'urso_neve': .66, 'lobo_neve': .72, 'capivara': .95}
# ================================================================ pintura por matéria
def tinta(mat, d=(0, 1, -.35), g=None, base=None):
    musgo = getattr(g, 'musgo', 0) if g is not None else 0; topo = getattr(g, 'topo', None) if g is not None else None; n_ = ATUAL[0].nome if g is not None and ATUAL[0] else ''
    def f(P, N, c, h):
        if base is not None: c = np.clip(base(P), 0, 1)
        pl = getattr(g, 'placas', None) if g is not None else None
        if pl is not None: v = pl(P); h = h + v; c = c * np.clip(1 + (v - np.median(v)) * 55, .42, 1.18)[:, None]   # emenda de placa e escama: sulco escuro
        br = ruido(P * 7, 4); fi = ruido(P * 60, 6)
        if mat == 'cabelo': a = fluxo(P, d, .0075, .10, 3); b = fluxo(P, d, .028, .16, 5); c = c * (1.02 + .20 * a + .22 * b + .08 * br)[:, None]; h = h + .0012 * a + .0030 * b
        elif mat == 'pedra':
            ru = ruido(P * 21, 9); e, _, _ = celulas(P, .115, 8); ra = sst(.055, .0, e) * sst(-.1, .35, ruido(P * 4.5, 12)); c = c * (1.02 + .14 * br + .10 * ru + .06 * fi)[:, None]; c = c * (1 - .55 * ra)[:, None]; h = h + .0012 * ru + .0005 * fi - .004 * ra
            if musgo: k = sst(.30, .72, N[:, 2] * .8 + .45 * br + .25 * ru + (musgo - .55)); c = c + (k * .92)[:, None] * (np.array((.25, .31, .11)) * (1 + .30 * fi + .2 * ru)[:, None] - c); h = h + .003 * k * (1 + fi)
            if n_ == 'golem_brasa': bz = sst(.034, .004, e) * sst(-.25, .15, ruido(P * 4.5, 12)); ha = sst(.075, .02, e) * sst(-.25, .15, ruido(P * 4.5, 12)); c = c + (.45 * ha)[:, None] * (np.array((.55, .13, .04)) - c); c = c + bz[:, None] * (np.array((1., .52, .10)) - c)
            if topo: k = sst(.55, .85, N[:, 2] + .18 * br); c = c + .75 * k[:, None] * (np.array((.74, .84, .92)) - c); h = h + .004 * k
        elif mat in ('casca', 'madeira'):
            a = fluxo(P, d, .017, .22, 2); b = fluxo(P, d, .006, .12, 7); c = c * (1.05 + .34 * a + .14 * b + .10 * br)[:, None]; h = h + .0042 * a + .0010 * b
            if musgo: k = sst(.25, .65, N[:, 2] * .8 + .5 * br + .3 * fi + musgo - .5); c = c + (k * .85)[:, None] * (np.array((.25, .31, .12)) * (1 + .3 * fi)[:, None] - c)
        elif mat == 'osso': a = fluxo(P, d, .007, .09, 9); fe = sst(.62, .74, a); c = c * (1.03 + .10 * br + .07 * ruido(P * 26, 3))[:, None]; c = c * (1 - .35 * fe)[:, None]; h = h - .0007 * fe + .0006 * a
        elif mat in ('couro', 'escama'): e, i_, _ = celulas(P * (1, 1, 1), .030, 5); g_ = sst(.0, .22, e); c = c * (.86 + .20 * g_ + .16 * (i_ - .5) + .10 * br)[:, None]; h = h + .0022 * g_
        elif mat == 'cristal': c = c * (.92 + .22 * br)[:, None]; k = sst(-.2, .9, N[:, 2] * .6 + br * .5); c = c + (.35 * k)[:, None] * (1 - c)
        elif mat == 'planta': a = fluxo(P, d, .008, .10, 3); c = c * (.74 + .20 * a + .13 * br)[:, None]; h = h + .0008 * a
        elif mat in ('pele', 'carne'): c = c * (1 + .08 * br + .05 * fi)[:, None]; h = h + .0004 * fi
        elif mat == 'ferro': pass
        return np.clip(c, 0, 1), h
    return f
ASPERO = dict(cabelo=.62, pedra=.80, casca=.82, madeira=.78, osso=.48, couro=.50, cristal=.20, planta=.65, pele=.55, carne=.5)
METAL = dict(ferro='aco', aco='aco', ouro='ouro', malha='aco')
# ================================================================ grupo de formas -> peça lisa
def lisa(V, F, n=3):
    e = np.concatenate((F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]])); e = np.concatenate((e, e[:, ::-1])); A = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(V),) * 2).tocsr(); A.data[:] = 1; gr = np.asarray(A.sum(1)).ravel()[:, None]
    for _ in range(n):
        V = V + .55 * (A @ V / gr - V); V = V - .53 * (A @ V / gr - V)
    return V
def reduz(V, F, alvo, H=None, raio=.3):
    if len(F) <= alvo: return V, F
    o = _obj_('t', V, F); bpy.context.view_layer.objects.active = o
    if H is not None: vg = o.vertex_groups.new(name='v'); w = 1 - .9 * sst(raio * 1.25, raio * .85, np.linalg.norm(V - H, axis=1)); [vg.add([i], float(x), 'REPLACE') for i, x in enumerate(w)]
    kw = dict(vertex_group='v', vertex_group_factor=.9) if H is not None else {}; aplicar(o, 'DECIMATE', ratio=alvo / len(F), **kw); me = o.data; me.calc_loop_triangles(); V = np.array([q.co[:] for q in me.vertices]); F = np.array([q.vertices[:] for q in me.loop_triangles]); bpy.data.objects.remove(o); return V, F
def pesos_de(g):
    ps = g.p
    def f(P):
        D = np.array([p[0](P) for p in ps]); w = np.exp(-(D - D.min(0)) / max(.02, g.k * .8)); w /= w.sum(0); r = {}
        for i, p in enumerate(ps):
            for b, x in (p[3](P).items() if callable(p[3]) else ((p[3], 1.),)): r[b] = r.get(b, 0) + w[i] * x
        return r
    return f
def de_grupo(s, ch, g, alvo):
    g.placas = getattr(g, 'desloca', None); g.tufo = 0; g.desloca = None; r = motor.malha_de(g)
    if r is None: return None
    V, F = r; V = lisa(V, F, (1 if g.mat == 'casca' else 4) if ch == 'corpo' else 2); H = s.H if ch == 'corpo' and hasattr(s, 'H') and 'pescoco2' in s.O else None; V, F = reduz(V, F, alvo, H, .30 * max(1., getattr(s, 'e', 1.))); f = V[F]; a = np.linalg.norm(np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]), axis=1); F = F[a > 1e-10]
    if (np.cross(V[F[:, 0]], V[F[:, 1]]) * V[F[:, 2]]).sum() < 0: F = F[:, ::-1]
    N = nz(grad(lambda P: aval(g, P, range(len(g.p)), range(len(g.menos)))[0], V, .004)); M = normais(V, F); N = np.where(((N * M).sum(1) < .5)[:, None], M, N)
    if g.mat in ('cristal',): V, F, N = vinca(V, F, 30)
    p0 = g.pinta if getattr(g, 'pinta', None) else None; mt = METAL.get(g.mat, g.mat if g.mat == 'luz' else g.mat + '_'); cor = g.cor0; ck = CLARO.get(s.nome) if ch == 'corpo' else None
    if p0 is None and len(g.p) > 1:   # cor por pedaço
        cs = np.array([p[2] for p in g.p])
        if np.ptp(cs, 0).max() > .01: p0 = lambda P: cs[np.argmin(np.array([p[0](P) for p in g.p]), 0)]
    if ck: q0 = p0 or (lambda P: np.repeat(cor_(g.cor0)[None], len(P), 0)); p0 = lambda P: q0(P) * ck
    return P_(V, F, mt, cor, pesos_de(g), N=N, pinta=None if g.mat == 'luz' or (mt in ('aco', 'ouro') and p0 is None) else tinta(g.mat, g.dir, g, p0), tinge=getattr(g, 'tinge', 0.), ro=ASPERO.get(g.mat, .7))
# ================================================================ pelagem em mechas
def pontos(V, F, m, n, r_, semente=0):   # pontos espalhados por igual na pele (m = triângulos que valem)
    T = V[F[m]]; ar = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1)
    if ar.sum() < 1e-6: return np.zeros((0, 3))
    k = r_.choice(len(T), n * 14, p=ar / ar.sum()); u = r_.random((len(k), 2)); u = np.where(u.sum(1, keepdims=True) > 1, 1 - u, u); P = T[k, 0] + (T[k, 1] - T[k, 0]) * u[:, :1] + (T[k, 2] - T[k, 0]) * u[:, 1:]; d = math.sqrt(ar.sum() / 2 / n) * .80; O = []; t = cKDTree(P); liv = np.ones(len(P), bool)
    for i in range(len(P)):
        if liv[i]: O.append(i); liv[t.query_ball_point(P[i], d)] = False
    return P[O]
def mechas(s, corpo, base, L, larg, onde=None, n=200, d=(0, 1, -.35), lift=.30, cor=None, osso=None, claro=1.12):
    """Cobre a região com mechas largas em camadas, deitadas no sentido do pelo."""
    V, F, N = corpo.V, corpo.F, corpo.N; ce = V[F].mean(1); m = onde(ce) if onde is not None else np.ones(len(F), bool)
    if not m.any(): return
    r_ = s.r; P = pontos(V, F, m, n, r_); t = cKDTree(V); _, j = t.query(P); Np = N[j]; Vs, Fs, Ns, Fi, Cs, Pe = [], [], [], [], [], []; n0 = 0; W = osso or corpo.osso; Q0 = []; d = np.asarray(d, float); comp = L(P) if callable(L) else np.full(len(P), L); wP = W(P) if callable(W) else None
    for i, (p, nn) in enumerate(zip(P, Np)):
        l = comp[i] * r_.uniform(.75, 1.25)
        if l < .012: continue
        t_ = N0_(d + r_.normal(0, .16, 3)); t_ = t_ - nn * (t_ @ nn)
        if np.linalg.norm(t_) < .15: t_ = np.cross(nn, (1, 0, .2))
        t_ = N0_(t_); up = nn; w = larg * l; Q = np.array([p - nn * l * .07 - t_ * l * .22, p + nn * l * (lift * .30) + t_ * l * .12, p + nn * l * (lift * .55) + t_ * l * .50, p + nn * l * lift * .55 + t_ * l * .98 + (0, 0, -.06 * l)]); la = np.cross(t_, nn); T_ = np.array((.55, 1., .72, .0)); A, B, C_ = Q - la * (w * T_)[:, None], Q + la * (w * T_)[:, None], Q + nn * (w * .55 * T_)[:, None]   # telha em V: lado, quina, lado
        X = np.concatenate((A[:3], C_[:3], B[:3], Q[3:])); f = []
        for a, b in ((0, 3), (3, 6)): f += [(a, b, b + 1), (a, b + 1, a + 1), (a + 1, b + 1, b + 2), (a + 1, b + 2, a + 2), (a + 2, b + 2, 9)]
        f = np.array(f); g_ = np.cross(X[f[:, 1]] - X[f[:, 0]], X[f[:, 2]] - X[f[:, 0]]); f = f[:, ::-1] if (g_ @ nn).sum() < 0 else f; M = nz(np.concatenate((np.repeat((nn * 1.0 - la * .55)[None], 3, 0), np.repeat(nn[None], 3, 0), np.repeat((nn + la * .55)[None], 3, 0), (nn + t_ * .4)[None]))); u = np.array((0, .35, .70, 0, .35, .70, 0, .35, .70, 1.)); v = np.array((0, 0, 0, .5, .5, .5, 1, 1, 1, .5))
        Vs.append(X); Fs.append(f + n0); Ns.append(M); Fi.append(np.column_stack((v, u, np.full(10, i + .5)))); n0 += 10; Q0.append(np.full(10, i))
    if not Vs: return
    V_, F__, N_, Fi_ = np.concatenate(Vs), np.concatenate(Fs), np.concatenate(Ns), np.concatenate(Fi); I = np.concatenate(Q0); w = {b: np.asarray(x)[I] for b, x in wP.items()} if wP is not None else W; b0 = cor_(cor) if cor else None; cb = base if base is not None else None; arv = cKDTree(P)
    def pt(Pp, Nn, c, h, fio):
        c = np.repeat(b0[None], len(Pp), 0) if b0 is not None else np.clip(cb(P[arv.query(Pp)[1]]), 0, 1); u = fio[:, 1]; q = ruido(np.column_stack((fio[:, 0] * 11 + fio[:, 2] * 7.3, u * 1.4, fio[:, 2] * 3.7)), 3); tom = ruido(np.column_stack((fio[:, 2] * 5.3, fio[:, 2] * 0, fio[:, 2] * 0 + .5)), 7); c = c * (.60 + .60 * sst(.05, .85, u) * claro + .20 * q + .12 * tom)[:, None]; return np.clip(c, 0, 1), h + .0010 * q
    s.pec.append(P_(V_, F__, 'pelo_', '#808080', w, N=N_, pinta=pt, tinge=corpo.tinge, ro=.60, fio=Fi_))
# ================================================================ sai
def pronto_(s, raiz, clipes=None, px=1024, tri=9000, vento={}, solto=False, escala=1.5):
    px = PX_ or px; pre = list(s.pec); s.pec = []; extra = EXTRA.get(s.nome); gs = {c: g for c, g in s.gs.items() if g.p and c not in s.nus}; sf = {c: max(g.alvo, 40) for c, g in gs.items()}; T = sum(v for c, v in sf.items() if c != 'corpo') or 1; at = 4200 if any(gs[c].mat != 'cabelo' for c in ('corpo',) if c in gs) else 3400; at = 6200 if 'corpo' in gs and gs['corpo'].mat == 'casca' else at; k = min(2.2, (6000 if '_sel' in s.nome or s.nome.startswith(('cavalo', 'capivara', 'touro_b')) else 3600) / T); corpo = None;
    if solto: at, k, extra = 1500, min(1., 900 / T), None   # bicho de curral: vários na tela
    pt = PINTA.get(s.nome); pt and gs['corpo'].__setattr__('pinta', pt(s, gs['corpo']))
    for c, g in gs.items():
        p = de_grupo(s, c, g, at if c == 'corpo' else int(max(60, sf[c] * k)))
        if p is None: print('VAZIO', c); continue
        s.pec.append(p)
        if c == 'corpo': corpo = p; g0 = g
    s.pec += pre; ck = CLARO.get(s.nome)
    if hasattr(s, 'H') and corpo is not None:   # cabeça de herói: cresce a partir da nuca, junto com olho, dente e orelha
        k_ = CABECA.get(s.nome, 1.16 if feroz(s.nome) else 1.10)
        for p in s.pec:
            w = p.osso; w = w(p.V) if callable(w) else {w: np.ones(len(p.V))} if isinstance(w, str) else w; hw = sum((np.asarray(w[b]) * np.ones(len(p.V)) for b in ('cabeca', 'mandibula') if b in w), np.zeros(len(p.V))); w0 = {b: np.asarray(x) * np.ones(len(p.V)) for b, x in w.items()}; p.V = s.H + (p.V - s.H) * (1 + (k_ - 1) * hw)[:, None]
            if p is not corpo: p.osso = w0
            else: corpo.w0 = w0; f_ = corpo.osso; corpo.osso = lambda P, w1=w0, tr=cKDTree(corpo.V): (lambda j: {b: x[j] for b, x in w1.items()})(tr.query(P)[1])
    if corpo is not None:
        base = g0.pinta if getattr(g0, 'pinta', None) else (lambda P: np.repeat(cor_(g0.cor0)[None], len(P), 0)); s.corpo = corpo; b_ = base; s.base = base = (lambda P: b_(P) * ck) if ck else b_
        for q in s.pedidos: R_ = q['rec']; mechas(s, corpo, base, lambda P, R_=R_, c_=q['comp']: c_ * q['k'] * (.55 + .45 * sst(.0, -.12, R_(P))), .30, lambda P, R_=R_: R_(P) < 0, q['n'], q['dir'], .42, q['cor'], q['osso'])
    extra and extra(s); print('peças', len(s.pec), {p.mat: sum(len(x.F) for x in s.pec if x.mat == p.mat) for p in s.pec}, flush=True)
    d = assa(s.nome, s.pec, px, None, AO_); o = leve(d, s.pec, f'{raiz}/texturas/c', 90); o.name = o.data.name = s.nome; q = np.array([v.co[:] for v in o.data.vertices]); s.sai_tri = len(d['F'])
    if solto: exportar(f'{raiz}/modelos/{s.nome}.glb', [o])
    else: from monta import vestir_; A, cl = clipes; arm = esqueleto('Esqueleto', s.O); vestir_(o, arm); finaliza(A, arm, cl, vento); exportar(f'{raiz}/modelos/{s.nome}.glb', [arm, o])
    print('PRONTO', s.nome, 'tri', len(o.data.polygons), 'tam', np.round(np.ptp(q, 0), 2)[[0, 2, 1]], 'ossos', len(s.O), 'sela', round(getattr(s, 'assento', 0), 2), flush=True)
Fera.pronto = pronto_; PX_ = None; AO_ = 40
# ================================================================ o que cada bicho ganha de próprio
EXTRA = {}
def _escorp(s, g):   # carapaça escura de brasa: dorso quase preto, junta e pinça cor de ferrugem viva
    a, b, c_ = (np.array(hexa(x)) for x in ('#2b2a38', '#c2542a', '#e8a04a'))
    def f(P): k = sst(.30, .85, np.abs(P[:, 0]) + .18 * ruido(P * 5, 3)); j = sst(.25, .75, .5 + .5 * np.sin(P[:, 1] * 50.3 + .9)) * (np.abs(P[:, 0]) < .34); t = sst(1.1, 1.7, P[:, 2]); m = np.clip(np.maximum(k * .95, np.maximum(j * .40, t)), 0, 1)[:, None]; c = a + (b - a) * m; return c + (c_ - c) * (sst(.75, 1.15, np.abs(P[:, 0])) * .45)[:, None]
    return f
PINTA = dict(escorpiao=_escorp)
def extra(*ns):
    def f(fn): [EXTRA.__setitem__(n, fn) for n in ns]; return fn
    return f
def orelhas(s):   # a orelha fica sem mecha em cima
    iB = np.linalg.inv(s.B); kc = CABECA.get(s.nome, 1.16 if feroz(s.nome) else 1.10); return lambda P: (lambda q: (q[:, 2] > .078) & (np.abs(q[:, 0]) > .035) & (np.abs(q[:, 1]) < .13))((P - s.H) @ iB.T / kc)
def fora_da_cabeca(s, e=.17): q = s.q(0, .10, 0); o = orelhas(s); return lambda P: (np.linalg.norm((P - q) / (1, 1.5, 1), axis=1) > e * s.e) & ~o(P)
@extra('lobo', 'lobo_neve', 'lobo_sela')
def _(s):
    lo = fora_da_cabeca(s, .125); hs = s.hs; se = s.nome.endswith('sela'); z = lambda P: P[:, 2]; mechas(s, s.corpo, s.base, lambda P: .105 + .055 * sst(.3, -.6, P[:, 1]) * sst(.5, .9, z(P)), .21, lambda P: lo(P) & (z(P) > .44 * hs) & ((not se) | (np.abs(P[:, 1]) > .34)), 300, (0, 1, -.40), .26)
    mechas(s, s.corpo, s.base, .20, .15, lambda P: (P[:, 1] > .60), 54, (0, .8, -.6), .45); mechas(s, s.corpo, s.base, .11, .20, lambda P: (P[:, 1] < -.25) & lo(P) & (z(P) < .85) & (z(P) > .55), 46, (0, .5, -1), .42)
    mechas(s, s.corpo, s.base, .070, .24, lambda P: (z(P) < .50 * hs) & (z(P) > .24 * hs), 70, (0, .6, -1), .30); nuca(s, .085, .22, 60, .05)
@extra('urso', 'urso_neve', 'urso_sela')
def _(s):
    lo = fora_da_cabeca(s, .165); hs = s.hs; se = s.nome.endswith('sela'); e = hs / 1.10; z = lambda P: P[:, 2]; mechas(s, s.corpo, s.base, lambda P: .15 * e * (.8 + .4 * sst(.4, .9, z(P) / hs)), .21, lambda P: lo(P) & (z(P) > .34 * hs) & ((not se) | (np.abs(P[:, 1]) > .36)), 380, (0, 1, -.55), .24); mechas(s, s.corpo, s.base, .15 * e, .21, lambda P: (z(P) < .62 * hs) & (z(P) > .24 * hs), 120, (0, .35, -1), .30); nuca(s, .10 * e, .24, 80, .075)
@extra('onca', 'onca_selada')
def _(s): lo = fora_da_cabeca(s, .12); mechas(s, s.corpo, s.base, .060, .30, lambda P: (P[:, 1] < -.30) & (P[:, 1] > -.75) & lo(P) & (P[:, 2] < .95) & (P[:, 2] > .50), 60, (0, .5, -1), .35)
@extra('ema', 'ema_brava', 'ema_sela')
def _(s):
    se = s.nome.endswith('sela'); W = s.corpo.osso; z0 = s.O['quadril'][1][2]
    def tronco(P): w = W(P); q = sum((np.asarray(w[b]) for b in w if b in ('quadril', 'coluna', 'peito')), np.zeros(len(P))); return (q > .62) & (P[:, 2] > z0 - .30) & ((not se) | (np.abs(P[:, 1]) > .24))
    mechas(s, s.corpo, s.base, .17, .26, tronco, 190, (0, 1, -.35), .22); mechas(s, s.corpo, s.base, .24, .22, lambda P: tronco(P) & (P[:, 1] > .12), 46, (0, 1, -.75), .30)
@extra('ente', 'rainha_raiz')
def _(s):   # dedos de raiz, um por um
    O = s.O
    for sd, l in LADOS:
        m0, m1 = (np.array(O['mao' + l][i]) for i in (1, 2)); dm = N0_(m1 - m0); sx = V3(0, -1, .1); L = [tubo([m0 - dm * .06 + sx * (.03 - .015 * i), m0 + dm * .06 + sx * (.055 - .028 * i), m0 + v * .17, m0 + v * .26 + (-sd * .05, 0, -.03), m0 + v * .33 + (-sd * .10, 0, -.08)], np.array((.040, .036, .028, .020, .002)), 6, False, (0, 0, 1), 1., False) for i in range(5) for v in [dm + sx * (.55 - .28 * i) + (-sd * .10, 0, 0)]]; s_add(s, junta(*L), 'casca_', s.gs['corpo'].cor0, 'mao' + l, pinta=tinta('casca', (0, 0, 1), s.gs['corpo']), ro=.82)
# ---------------------------------------------------------------- ferro velho e trapo para quem anda em pé
def concha(s, c, n, cima, lg, al, curva, osso, mat='aco', cor='#6b625c', nu=9, nv=6, bico=.0, esp=.006, **a):
    """Placa curva de armadura: centro c, olhando para n; lg/al em metros; curva = quanto abraça (radianos)."""
    B = base_(n, cima); U = np.linspace(-1, 1, nu); W = np.linspace(-1, 1, nv); X = np.zeros((nu, nv, 3))
    for i, u in enumerate(U):
        for j, w in enumerate(W): an = u * curva[0]; be = w * curva[1]; r = lg / max(S(curva[0]), .2); q = al / max(S(curva[1]), .2); pt = V3(S(an) * r * (1 - .16 * max(-w, 0) ** 2), S(be) * q - bico * (1 - abs(u)) * (w < 0) * -w, (C(an) - 1) * r + (C(be) - 1) * q); X[i, j] = V3(*c) + B @ pt
    m = grade(X, False, esp, True, V3(*c) - N0_(n) * .5); return s_add(s, m, mat, cor, osso, **a)
def s_add(s, m, mat, cor, osso, e=None, **a): V, F, N = m[:3]; p = P_(V, F, mat, cor, osso, N=N, **a); p.bd = amostra(V, e if e is not None else (m[3] if len(m) > 3 else [])); s.pec.append(p); return p
def argola(s, a, d, r, alt, mat, cor, osso, seg=18, esp=.012, **k):   # braçadeira em volta de um eixo
    B = base_(d, (0, 1, .01)); an = np.arange(seg) * T2 / seg; pf = [(-1, 0), (-.9, 1), (-.35, .72), (.35, .72), (.9, 1), (1, 0)]; X = np.stack([V3(*a) + B[:, 2] * alt * h + (np.cos(an)[:, None] * B[:, 0] + np.sin(an)[:, None] * B[:, 1]) * (r + esp * q) for h, q in pf], 1); V, F, N, e = grade(X, True, 0, True, V3(*a)); return s_add(s, vinca(V, F, 40) + ([],), mat, cor, osso, **k)
def rebites(s, a, d, r, n, t, osso, cor='#8d8078', mat='aco'):
    B = base_(d, (0, 1, .01)); L = [bola(V3(*a) + (B[:, 0] * C(x) + B[:, 1] * S(x)) * r, t, None, 6, 4) for x in np.arange(n) * T2 / n]; s_add(s, junta(*L), mat, cor, osso)
def trapo(s, c, n, lg, comp, osso, cor, nu=10, nv=7, dobra=.02, abre=1.15, raio=.35, rasgo=.12, **a):   # pano pendurado de barra rasgada
    B = base_(n, (0, 0, 1)); X = np.zeros((nu, nv, 3)); f = s.r.uniform(0, 6)
    for i, u in enumerate(np.linspace(-1, 1, nu)):
        l = comp * (1 - rasgo * (i % 2) - rasgo * .8 * s.r.random())
        for j, v in enumerate(np.linspace(0, 1, nv)): k = lg * (1 + (abre - 1) * v); X[i, j] = V3(*c) + B[:, 0] * u * k + V3(0, 0, -1) * l * v + B[:, 2] * (.05 * v - raio * (1 - C(u * .8)) * .5 + dobra * (.25 + v) * S(u * 7 + f))
    return s_add(s, grade(X, False, .005, True, V3(*c) - V3(*n)), 'pano', cor, osso, **a)
def musgo_pendurado(s, pts, L, osso, cor='#5f7a2e', n=5):
    Q = []
    for p in pts:
        for _ in range(n): a = V3(*p) + s.r.normal(0, .045, 3) * (1, 1, .3); l = L * s.r.uniform(.6, 1.2); Q.append(tubo([a + (0, 0, .03), a + (0, 0, -.4 * l), a + (s.r.normal(0, .012), s.r.normal(0, .012), -l)], np.array((.020, .017, .002)), 4, False, (0, 1, 0), .45, False))
    s_add(s, junta(*Q), 'planta_', cor, osso, pinta=tinta('planta', (0, 0, 1)), ro=.7)
def grama(s, c, r, n, L, osso, cor='#6f9a34'):
    Q = [tubo([V3(*c) + V3(C(a), S(a), 0) * r * q, V3(*c) + V3(C(a), S(a), 0) * r * q * 1.2 + (0, 0, L * .6 * h), V3(*c) + V3(C(a), S(a), 0) * (r * q * 1.4 + L * .3) + (0, 0, L * h)], np.array((.011, .009, .0006)), 3, False, None, .5, False) for a, q, h in zip(s.r.uniform(0, T2, n), s.r.uniform(.1, 1, n), s.r.uniform(.6, 1.2, n))]; s_add(s, junta(*Q), 'planta_', cor, osso, pinta=tinta('planta', (0, 0, 1)), ro=.7)
@extra('golem', 'golem_gelo', 'golem_brasa')
def _(s):
    O = s.O; h = lambda b: np.array(O[b][1]); t = lambda b: np.array(O[b][2]); n = s.nome; ge, br = n == 'golem_gelo', n == 'golem_brasa'; fe = '#57616b' if ge else '#4a3a34' if br else '#6a5344'; ou = '#9fb4c4' if ge else '#c07a34' if br else '#a8834a'; pe, pq = h('peito'), h('quadril')
    for sd, l in LADOS:   # algema de ferro com elo partido: já serviram a alguém
        c, d = h('antebraco' + l), t('antebraco' + l); v = N0_(d - c); a = c * .52 + d * .48; argola(s, a, v, .185, .050, 'aco', fe, 'antebraco' + l, 20, .020); rebites(s, a, v, .204, 8, .014, 'antebraco' + l, ou, 'ouro')
        q = a + V3(sd * .19, -.05, -.02); [s_add(s, tubo([q + rot(90 * (i % 2), 0, 0) @ V3(C(x) * .024, S(x) * .010, S(x) * .038) + (sd * .01, 0, -.055 * i) for x in np.arange(10) * T2 / 10], .0085, 5, True), 'aco', fe, 'antebraco' + l) for i in range(3)]
    argola(s, pq + (0, .02, .07), (0, 0, 1), .245, .040, 'aco', fe, 'quadril', 24, .022); B_ = pq + (0, -.262, .07); s_add(s, bola(B_, (.070, .030, .070), None, 12, 6), 'ouro', ou, 'quadril'); s_add(s, bola(B_ + (0, -.022, 0), (.036, .022, .036), None, 10, 6), 'luz', s.gs['luz'].cor0, 'quadril')
    if n == 'golem':
        musgo_pendurado(s, [h('braco' + l) + V3(sd * x, y, .06) for sd, l in LADOS[:1] for x, y in ((.02, -.17), (.16, -.12), (.20, .05), (.05, .18))], .24, 'clavicula.L'); musgo_pendurado(s, [h('braco.R') + V3(-x, y, .06) for x, y in ((.02, -.17), (.16, -.12), (.05, .18))], .24, 'clavicula.R'); [grama(s, h('braco' + l) + V3(sd * .06, .02, .22), .12, 26, .13, 'clavicula' + l) for sd, l in LADOS]; grama(s, s.q(0, 0, .20), .09, 14, .10, 'cabeca')
@extra('esqueleto')
def _(s):
    O = s.O; h = lambda b: np.array(O[b][1]); t = lambda b: np.array(O[b][2]); pe, pq = h('peito'), h('quadril'); fe, fe2, ou = '#6d6660', '#8a7a68', '#b08848'
    c = s.corpo; c.V = c.V + c.N * .0045   # osso mais grosso
    for sd, l in LADOS:   # ombreira em três lâminas, braçadeira e caneleira
        a = h('braco' + l)
        for i in range(3 if sd > 0 else 2): concha(s, a + (sd * (.045 + .030 * i), -.005, .055 - .048 * i), (sd * (.70 + .25 * i), -.12, .95 - .42 * i), (-sd * .8, 0, .8), .105 - .006 * i, .068, (1.15, .75), 'clavicula' + l if i < 2 else 'braco' + l, 'aco', fe, 9, 5, .012, debrum=cor_(ou), larg=.010, gasto=.9)
        q, d = h('antebraco' + l), t('antebraco' + l); v = N0_(d - q); argola(s, q * .35 + d * .65, v, .040, .060, 'couro', '#5a3a26', 'antebraco' + l, 12, .010); q, d = h('canela' + l), t('canela' + l); [concha(s, q * (1 - u) + d * u + (0, -.045, 0), (0, -1, .12), (0, 0, 1), .052 - .006 * j, .085 if j == 0 else .10, (1.2, .35), 'canela' + l, 'aco', fe, 8, 5, .014, debrum=cor_(ou), larg=.008, gasto=.9) for j, u in enumerate((.16, .56)) if sd > 0 or j == 1]
    argola(s, pq + (0, .0, .075), (0, 0, 1), .125, .024, 'couro', '#54331f', 'quadril', 20, .012); s_add(s, bola(pq + (0, -.142, .075), (.034, .014, .034), None, 12, 6), 'ouro', ou, 'quadril'); concha(s, pe + (0, -.095, .245), (0, -.9, .6), (0, 0, 1), .105, .050, (1.1, .5), 'peito', 'aco', fe, 11, 5, .035, debrum=cor_(ou), larg=.009, gasto=.9)
    WQ = lambda P: {'quadril': np.full(len(P), .5), 'coxa.L': .5 * sst(-.05, .05, P[:, 0]), 'coxa.R': .5 * sst(.05, -.05, P[:, 0])}
    for u, w, L in ((0, .080, .44), (180, .11, .50), (72, .075, .36), (-72, .075, .38), (118, .06, .42), (-118, .06, .40)): a = math.radians(u); trapo(s, pq + (S(a) * .140, -C(a) * .135, .075), (S(a), -C(a), .05), w, L, WQ, '#6a2f2a' if u in (0, 180) else '#4a4238', 8, 6, .012, 1.25, .10, .18, debrum=cor_('#b08848') if u == 0 else None, larg=.008)
    trapo(s, pe + (0, .130, .23), (0, 1, .1), .17, .78, 'peito', '#6a2f2a', 12, 8, .028, 1.35, .25, .22)
    H = s.H + (V3(0, -.012, .150) * 1.22); an = np.arange(20) * T2 / 20; pf = [(.112, -.016), (.130, -.024), (.132, -.010), (.106, .014), (.104, .045), (.080, .090), (.036, .120), (.0, .128)]; X = np.stack([H + np.column_stack((np.cos(an) * r, np.sin(an) * r * 1.16, np.full(20, z) + .018 * np.sin(an) * (r > .11))) for r, z in pf], 1); V, F, N, _ = grade(X, True, 0, True, H); s_add(s, (V, F, N, []), 'aco', fe2, 'cabeca', gasto=1.); s_add(s, tubo([H + (0, -.128, .018), H + (0, -.075, .096), H + (0, .0, .132), H + (0, .080, .092), H + (0, .120, .020)], .011, 6), 'ouro', ou, 'cabeca')
    Q = [tubo([H + (0, -.02 + .024 * i, .125 - .3 * (.02 * i) ** 1), H + (0, .05 + .03 * i, .215 - .012 * i), H + (.0, .14 + .034 * i, .20 - .030 * i)], np.array((.012, .018, .001)), 4, False, (1, 0, 0), .4, False) for i in range(5)]; s_add(s, junta(*Q), 'pano', '#8a2f2a', 'cabeca')
_c0 = F_['capivara']
def _cap(n): r = _c0(n); r[0].nus.add('dente'); return r
F_['capivara'] = _cap; _e0 = F_['esqueleto']
def _esq(n): r = _e0(n); r[0].nus |= {'ferro', 'pano'}; return r
F_['esqueleto'] = _esq
# ================================================================ linha de comando
def fazer(raiz, n):
    limpar(); s, cl, vento = F_[n](n); s.pronto(raiz, cl, vento=vento, **getattr(s, 'sai', {}))
if __name__ == '__main__':
    import subprocess, time; sys.modules['bestiario'] = sys.modules['__main__']; raiz, L = sys.argv[1], sys.argv[2]; PX_ = int(sys.argv[3]) if len(sys.argv) > 3 else None; L = list(F_) if L == 'todos' else L.split(','); T_ = os.environ.get('TMPDIR', '/tmp')
    if len(L) == 1: fazer(raiz, L[0]); os._exit(0)
    fila, vivos = list(L), []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, raiz, n] + sys.argv[3:], stdout=open(f'{T_}/best_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.3)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{T_}/best_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + ' ' + ' | '.join(x[:300] for x in t.splitlines()[-5:]), round(time.time() - v[1]), 's', flush=True)
