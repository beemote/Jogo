"""Corpo humano de verdade (malha MakeHuman, CC0) como barro: mistura de biotipos, pose, engrossa/alonga por osso
e vira campo de distância para o escultor. As chapas usam o mesmo campo, então vestem o corpo sem folga.
BASE_MH = pasta makehuman/data (ver baixa_base.sh)."""
import json, os
from motor import *
from scipy.ndimage import label, map_coordinates as _mc
MH = os.environ.get('BASE_MH', '/home/user/makehumancommunity/makehuman/makehuman/data')
_C = {}
def _base():
    if 'V' in _C: return _C
    V, F, gr = [], [], None
    for l in open(MH + '/3dobjs/base.obj'):
        p = l.split()
        if not p: continue
        if p[0] == 'v': V.append([float(x) for x in p[1:4]])
        elif p[0] == 'g': gr = p[1]
        elif p[0] == 'f' and gr == 'body': F.append([int(x.split('/')[0]) - 1 for x in p[1:]])
    _C['V'] = np.array(V); _C['F'] = F; sk = json.load(open(MH + '/rigs/default.mhskel')); _C['sk'] = sk; W = json.load(open(MH + '/rigs/default_weights.mhw'))['weights']; ns = list(sk['bones']); _C['ns'] = ns
    w = np.zeros((len(V), len(ns)), np.float32)
    for b, l in W.items():
        for i, x in l: w[i, ns.index(b)] = x
    _C['w'] = w / np.maximum(w.sum(1, keepdims=True), 1e-6); return _C
def alvo(n):
    k = 't:' + n
    if k not in _C:
        D = np.zeros_like(_base()['V'])
        for l in open(f'{MH}/targets/{n}.target'):
            if l[0] != '#' and l.strip(): i, x, y, z = l.split(); D[int(i)] = float(x), float(y), float(z)
        _C[k] = D
    return _C[k]
def rotv(ang, eixo):   # rotação em graus em torno de um eixo do mundo
    a = np.array(eixo, float); a /= np.linalg.norm(a); t = math.radians(ang); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K
def _leitor(D, lo, h):
    """Lê a grade: rápido longe da superfície (vizinho mais próximo), cúbico perto dela."""
    m = np.array(D.shape) - 1
    def f(P):
        q = (P - lo) / h; I = np.clip(q + .5, 0, m).astype(np.int32); d = D[I[:, 0], I[:, 1], I[:, 2]].astype(float); k = np.abs(d) < .055
        if k.any(): d[k] = _mc(D, q[k].T, order=3, mode='nearest', prefilter=False)
        return d
    return f
class Corpo:
    """alvos: {arquivo: peso}; pose: {osso MH: [(graus, eixo do mundo), ...]}; escala: {osso MH: (grossura, comprimento)}; alt = altura final (m).
    Espelha sozinho o que vier com .L. Resultado em Z para cima, olhando para -Y."""
    def __init__(s, alvos, pose={}, escala={}, alt=1.85, nitido=0., molda=None, punho={}):
        B = _base(); V = B['V'].copy()
        for n, p in alvos.items(): V += p * alvo(n)
        V = np.column_stack((V[:, 0], -V[:, 2], V[:, 1])); sk = B['sk']; J = {k: V[i].mean(0) for k, i in sk['joints'].items()}; nb = B['ns']; O = sk['bones']
        esp = lambda d, f: {**d, **{k[:-2] + '.R': f(v) for k, v in d.items() if k.endswith('.L') and k[:-2] + '.R' not in d}}
        pose = esp(pose, lambda l: [(-g, (e[0], -e[1], -e[2])) if False else (g, (e[0], -e[1], -e[2])) for g, e in l]); escala = esp(escala, lambda v: v)
        for l, g in punho.items():   # fecha a mão: cada junta dobra para dentro da palma
            w0, a_, b_ = J[O['wrist' + l]['head']], J[O['finger2-1' + l]['head']], J[O['finger5-1' + l]['head']]; pa = np.cross(a_ - w0, b_ - w0) * (-1 if l == '.L' else 1); pa /= np.linalg.norm(pa); s_ = 1
            for d in range(2, 6):
                for k in (1, 2, 3): n = f'finger{d}-{k}{l}'; v = J[O[n]['tail']] - J[O[n]['head']]; pose = {**pose, n: [(g * (.95, 1.15, .7)[k - 1], tuple(np.cross(v, pa)))]}
            for k in (1, 2, 3): n = f'finger1-{k}{l}'; v = J[O[n]['tail']] - J[O[n]['head']]; q = .5 * (a_ + b_) - J[O[n]['head']]; pose = {**pose, n: [(g * (.25, .45, .5)[k - 1], tuple(np.cross(v, q)))]}
        ordem = []; 
        def poe(b):
            if b in ordem: return
            if O[b]['parent']: poe(O[b]['parent'])
            ordem.append(b)
        [poe(b) for b in nb]; R, T, s.J = {}, {}, {}; X = np.zeros_like(V)
        for b in ordem:
            h, t = J[O[b]['head']], J[O[b]['tail']]; p = O[b]['parent']; Rp = R[p] if p else np.eye(3); r = np.eye(3)
            for g, e in pose.get(b, []): r = rotv(g, e) @ r
            R[b] = Rp @ r; pos = T[p](h) if p else h.copy()   # cabeça segue a ponta do pai (já alongada)
            g_, c_ = escala.get(b, (1, 1)); d = (t - h) / (np.linalg.norm(t - h) + 1e-9); M = g_ * np.eye(3) + (c_ - g_) * np.outer(d, d) if np.ndim(g_) == 0 else np.diag(g_) @ (np.eye(3) + (c_ - 1) * np.outer(d, d))
            T[b] = (lambda A, h, pos: lambda P: (P - h) @ A.T + pos)(R[b] @ M, h, pos); s.J[b] = (pos, T[b](t))
        if nitido:   # realça o músculo: afasta cada ponto da versão alisada
            E = np.array([(q[i], q[(i + 1) % len(q)]) for q in B['F'] for i in range(len(q))]); E = np.concatenate((E, E[:, ::-1])); g = np.maximum(np.bincount(E[:, 0], minlength=len(V)), 1)[:, None]; L = V.copy()
            for _ in range(14): L = .5 * L + .5 * np.column_stack([np.bincount(E[:, 0], L[E[:, 1], k], len(V)) for k in range(3)]) / g
            mk = 1 - np.clip(B['w'][:, [i for i, b in enumerate(nb) if b.startswith(('finger', 'metac', 'toe', 'foot', 'wrist', 'head', 'jaw', 'oris', 'orb', 'levator', 'temporalis', 'risorius', 'eye', 'special', 'tongue', 'oculi', 'breast'))]].sum(1), 0, 1); V = V + nitido * (V - L) * mk[:, None]
        w = B['w']
        for i, b in enumerate(nb):
            k = w[:, i] > 0
            if k.any(): X[k] += w[k, i][:, None] * T[b](V[k])
        us = np.unique(np.concatenate([np.array(f) for f in B['F']])); e = alt / np.ptp(X[us, 2]) if alt else .1; z0 = X[us, 2].min(); y0 = s.J['root'][0][1]
        f = lambda P: (P - (0, y0, z0)) * e
        s.J = {b: (f(a), f(c)) for b, (a, c) in s.J.items()}; s.R = R
        for l in punho:   # trava: os dedos têm de fechar para o lado da palma (o lado para onde a mão aberta já curva)
            q = lambda b: s.J[b][0]; n_ = np.cross(q('finger2-1' + l) - q('wrist' + l), q('finger5-1' + l) - q('wrist' + l)) * (-1 if l == '.L' else 1); assert (q('finger3-2' + l) - q('finger3-1' + l)) @ n_ > 0, 'mão ao contrário' + l
        s.e = e; s.alt = alt; mp = np.full(len(V), -1); mp[us] = np.arange(len(us)); s.V = f(X[us]) if molda is None else molda(f(X[us]), s.J); s.F = [[mp[i] for i in q] for q in B['F']]; s.w = w[us]
    def fino(s):
        """Subdivide (Catmull-Clark) e devolve nuvem densa de pontos com normal lisa."""
        if hasattr(s, 'P'): return
        me = bpy.data.meshes.new('c'); me.from_pydata([tuple(v) for v in s.V], [], [tuple(map(int, q)) for q in s.F]); o = bpy.data.objects.new('c', me); bpy.context.scene.collection.objects.link(o); aplicar(o, 'SUBSURF', levels=1, render_levels=1); me = o.data; me.calc_loop_triangles()
        v = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3); n = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get('normal', n); n = n.reshape(-1, 3); t = np.array([q.vertices[:] for q in me.loop_triangles]); bpy.data.objects.remove(o)
        A = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1) / 2; r = np.random.default_rng(1); i = r.choice(len(t), 900000, p=A / A.sum()); a = r.random((len(i), 2)); f = a.sum(1) > 1; a[f] = 1 - a[f]; b = np.column_stack((1 - a.sum(1), a))
        s.P = (v[t[i]] * b[:, :, None]).sum(1); q = (n[t[i]] * b[:, :, None]).sum(1); s.N = q / np.linalg.norm(q, axis=1)[:, None]; s.tr = cKDTree(s.P); s.tv = cKDTree(s.V); s.vf, s.tf = v, t
    def campo(s, h=.006, folga=.10):
        """Distância com sinal numa grade; devolve função P -> distância (lisa)."""
        s.fino(); import hashlib; ch = f"{os.environ.get('TMPDIR', '/tmp')}/campo_{hashlib.md5(s.P.astype(np.float32).tobytes() + str((h, folga)).encode()).hexdigest()}.npy"; lo = s.P.min(0) - folga; s.bb = (s.P.min(0), s.P.max(0))
        if os.path.exists(ch): D = np.load(ch, mmap_mode='r'); D = np.array(D); s.f = _leitor(D, lo, h); return s.f   # campo guardado: o mesmo corpo não é medido duas vezes
        n = np.ceil((np.ptp(s.P, 0) + 2 * folga) / h).astype(int); D = np.full(n, folga, np.float32); X = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing='ij'), -1).reshape(-1, 3)
        oc = np.zeros(n, bool); I = ((s.P - lo) / h).round().astype(int); oc[I[:, 0], I[:, 1], I[:, 2]] = True; from scipy.ndimage import binary_dilation as bd; L, m = label(~bd(oc, iterations=3)); fora = bd(L == L[0, 0, 0], iterations=3) & ~oc
        from scipy.ndimage import distance_transform_edt as edt; E = edt(~oc).astype(np.float32) * h; D = np.where(fora, 1, -1) * np.minimum(E, folga); D = D.astype(np.float32); per = np.nonzero(E.ravel() < .075)[0]
        for q in np.array_split(per, max(1, len(per) // 300000)):   # só a casca em volta da pele é medida ponto a ponto
            p = X[q] * h + lo; i0, i1, i2 = X[q].T; k = E[i0, i1, i2] < 2.6 * h; d = np.empty(len(q)); fo = fora[i0, i1, i2]
            if (~k).any(): d[~k] = s.tr.query(p[~k])[0] * np.where(fo[~k], 1, -1)
            if k.any(): a, io = s.tr.query(p[k], k=4); dd = ((p[k][:, None] - s.P[io]) * s.N[io]).sum(2).mean(1); d0 = a[:, 0]; sg = np.where(d0 < 1.8 * h, np.sign(dd), np.where(fo[k], 1, -1)); d[k] = sg * np.where(d0 < .006, np.abs(dd), d0)
            D[i0, i1, i2] = d
        from scipy.ndimage import spline_filter; D = spline_filter(D.astype(np.float32), order=3, output=np.float32); np.save(ch[:-4] + f'.{os.getpid()}.npy', D); os.replace(ch[:-4] + f'.{os.getpid()}.npy', ch)
        def f(P): return _leitor(D, lo, h)(P)
        s.f = f; return f
    def peso(s, mapa):
        """mapa: osso MH -> osso do jogo. Devolve P -> {osso: peso} pelo vértice mais próximo."""
        ns = _base()['ns']; al = sorted(set(mapa(b) for b in ns)); M = np.zeros((len(ns), len(al)), np.float32); [M.__setitem__((i, al.index(mapa(b))), 1) for i, b in enumerate(ns)]; Wj = s.w @ M; s.fino()
        def g(P): d, i = s.tv.query(P, k=6); k = 1 / (d + .002) ** 2; k /= k.sum(1)[:, None]; w = (Wj[i] * k[:, :, None]).sum(1); return {a: w[:, j] for j, a in enumerate(al) if w[:, j].max(initial=0) > .02}
        return g
def mapa_jogo(b):
    """Do esqueleto MakeHuman (163 ossos) para o nosso (26)."""
    s = b[-2:] if b[-2:] in ('.L', '.R') else ''; c = b[:-2] if s else b
    if c in ('root', 'pelvis', 'spine05'): return 'quadril'
    if c in ('spine04', 'spine03'): return 'coluna'
    if c in ('spine02', 'spine01', 'breast'): return 'peito'
    if c.startswith('neck'): return 'pescoco'
    if c in ('clavicle', 'shoulder01'): return 'clavicula' + s
    for a, o in (('upperarm', 'braco'), ('lowerarm', 'antebraco'), ('wrist', 'mao'), ('metacarpal', 'mao'), ('finger', 'mao'), ('upperleg', 'coxa'), ('lowerleg', 'canela'), ('foot', 'pe'), ('toe', 'ponta')):
        if c.startswith(a): return o + s
    return 'mandibula' if c == 'jaw' or c.startswith('tongue') or c == 'special04' or c.startswith('oris0') and c[4:6] in ('01', '02', '06', '07') else 'cabeca'
def ossos_de(c, arma=.14):
    """Esqueleto do jogo tirado das juntas do corpo já deformado."""
    J = c.J; h = lambda b: tuple(J[b][0]); t = lambda b: tuple(J[b][1]); O = {'raiz': (None, (0, 0, 0), (0, 0, .2)), 'quadril': ('raiz', h('root'), t('spine05')), 'coluna': ('quadril', h('spine04'), t('spine03')), 'peito': ('coluna', h('spine02'), t('spine01')), 'pescoco': ('peito', h('neck01'), t('neck03')), 'cabeca': ('pescoco', h('head'), t('head')), 'mandibula': ('cabeca', h('jaw'), t('jaw'))}
    for s in ('.L', '.R'):
        pu = np.array(h('wrist' + s)); ei = np.array(h('finger2-1' + s)) - np.array(h('finger5-1' + s)); ei /= np.linalg.norm(ei); m = np.mean([(np.array(h(f'finger{i}-1' + s)) + np.array(h(f'finger{i}-3' + s)) + np.array(t(f'finger{i}-3' + s))) / 3 for i in (3, 4)], 0)
        O |= {'clavicula' + s: ('peito', h('clavicle' + s), h('upperarm01' + s)), 'braco' + s: ('clavicula' + s, h('upperarm01' + s), h('lowerarm01' + s)), 'antebraco' + s: ('braco' + s, h('lowerarm01' + s), tuple(pu)), 'mao' + s: ('antebraco' + s, tuple(pu), t('finger3-1' + s)), 'arma' + s: ('mao' + s, tuple(m), tuple(m + .3 * ei)),
              'coxa' + s: ('quadril', h('upperleg01' + s), h('lowerleg01' + s)), 'canela' + s: ('coxa' + s, h('lowerleg01' + s), h('foot' + s)), 'pe' + s: ('canela' + s, h('foot' + s), h('toe2-1' + s)), 'ponta' + s: ('pe' + s, h('toe2-1' + s), t('toe2-3' + s))}
    return O
class Veste:
    """Corpo pronto para vestir: f = superfície, W = pesos, e recortes por membro. Toda chapa sai daqui, justa no músculo."""
    def __init__(s, c, h=.006):
        s.c = c; s.f = c.campo(h); s.W = c.peso(mapa_jogo); s.J = {k: (np.array(a), np.array(b)) for k, (a, b) in c.J.items()}; s.bb = (tuple(s.f and c.P.min(0) - .12), tuple(c.P.max(0) + .12)); s.OS = ossos_de(c); i = c.w[:, _base()['ns'].index('head')] > .9; s.cc = .5 * (c.V[i].min(0) + c.V[i].max(0)); s.ch = np.ptp(c.V[i], 0)
    def soma(s, *os_):
        def g(P): w = s.W(P); return sum((w[b] for b in w if b in os_ or b[:-2] in os_ and b[-2:] in ('.L', '.R')), np.zeros(len(P)))
        return g
    def parte(s, *os_, corte=.5, e=.12): g = s.soma(*os_); return lambda P: (corte - g(P)) * e   # <0 onde o corpo pertence a esses ossos
    def trecho(s, a, b, t0, t1, R=9., ang=180, frente=(0, -1, 0)):
        """a, b = pontos; recorte em fatia do membro (t 0..1) e meio ângulo em volta dele."""
        a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; fr = np.array(frente, float); fr -= d * (fr @ d); fr /= np.linalg.norm(fr); la = np.cross(d, fr)
        def r(P): q = P - a; T = (q @ d) / L; ra = np.linalg.norm(q - np.outer(q @ d, d), axis=1); x = np.maximum((t0 - T) * L, (T - t1) * L); x = np.maximum(x, ra - R); return x if ang >= 180 else np.maximum(x, (np.abs(np.arctan2(q @ la, q @ fr)) - math.radians(ang)) * np.minimum(ra, .3))
        m = R if R < 2 else .3; A, B = a + d * L * t0, a + d * L * t1; return r, (np.minimum(A, B) - m, np.maximum(A, B) + m)
    def osso(s, n): o = s.OS[n]; return np.array(o[1], float), np.array(o[2], float)
    def cola(s, p, fora=.0):
        """Leva pontos até a superfície do corpo (mais 'fora' metros)."""
        P = np.atleast_2d(np.array(p, float)).copy(); d, i = s.c.tr.query(P); lon = d > .07; P[lon] = s.c.P[i[lon]] + s.c.N[i[lon]] * max(fora, 0)
        for _ in range(12): g = grad(s.f, P, .004); g /= np.linalg.norm(g, axis=1)[:, None] + 1e-9; P -= g * np.clip(s.f(P) - fora, -.05, .05)[:, None]
        return P, g
    def pele(s, g, inf=0., osso=None): g._add((lambda P: s.f(P) - inf), s.bb, None, osso or s.W, False); return g
    def chapa(s, g, fora, rec, bb=None, osso=None, **k): return casca(g, (lambda P: s.f(P) - (fora(P) if callable(fora) else fora)), rec, bb or s.bb, osso=osso or s.W, **k)
    def tira(s, g, pts, larg, fora=.006, osso=None, n=40, **k):
        """Correia que acompanha o corpo por uma linha de pontos."""
        from scipy.interpolate import CubicSpline; P = np.array(pts, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; X, _ = s.cola(CubicSpline(u, P)(np.linspace(0, u[-1], n)), fora); t = cKDTree(X); T = np.gradient(X, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
        def r(Q): d, i = t.query(Q); v = Q - X[i]; v = v - (v * T[i]).sum(1)[:, None] * T[i]; return np.linalg.norm(v, axis=1) - larg
        return casca(g, lambda Q: s.f(Q) - fora, r, (X.min(0) - larg - .03, X.max(0) + larg + .03), osso=osso or s.W, **k)
    def corrente(s, g, pts, raio=.02, fio=.006, fora=.012, osso=None):
        from scipy.interpolate import CubicSpline; P = np.array(pts, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = max(3, int(u[-1] / (raio * 1.75))); X, N = s.cola(CubicSpline(u, P)(np.linspace(0, u[-1], n)), fora); T = np.gradient(X, axis=0)
        for i in range(n):
            d = T[i] / (np.linalg.norm(T[i]) + 1e-9); m = N[i] - d * (N[i] @ d) + 1e-6; m /= np.linalg.norm(m); l = np.cross(d, m); e = l if i % 2 else (m * .8 + l * .6); e /= np.linalg.norm(e); w = s.W(X[i:i + 1]); b = osso or max(w, key=lambda k: w[k][0]); g.toro(tuple(X[i]), raio, fio, R=np.column_stack((d, e, np.cross(d, e))), osso=b, achata=(1.3, .75))
def ver(c, arq, vistas=((0, 0), (90, 0), (180, 0)), tam=420):
    """Prévia rápida em argila (Cycles, poucas amostras)."""
    c.fino(); sc = bpy.context.scene; [bpy.data.objects.remove(q) for q in list(sc.objects)]; me = bpy.data.meshes.new('v'); me.from_pydata([tuple(v) for v in c.vf], [], [tuple(map(int, q)) for q in c.tf]); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); o = bpy.data.objects.new('v', me); sc.collection.objects.link(o)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.cycles.use_denoising = False; sc.render.resolution_x = tam; sc.render.resolution_y = int(tam * 1.25); l = bpy.data.lights.new('s', 'SUN'); l.energy = 3.2; lo = bpy.data.objects.new('s', l); lo.rotation_euler = (.9, 0, -.7); sc.collection.objects.link(lo)
    if not sc.world: sc.world = bpy.data.worlds.new('w')
    sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[1].default_value = .35; cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; H_ = max(np.ptp(c.vf[:, 2]) * 1.06, np.ptp(c.vf[:, :2], 0).max() * 1.3); cd.ortho_scale = H_; co = bpy.data.objects.new('c', cd); sc.collection.objects.link(co); sc.camera = co; ims = []
    for i, (az, el) in enumerate(vistas):
        a = math.radians(az); m = Vector((0, float(c.vf[:, 1].mean()), float(c.vf[:, 2].mean()))); co.location = m + Vector((math.sin(a) * 9, -math.cos(a) * 9, 1.5)); co.rotation_euler = (m - co.location).to_track_quat('-Z', 'Y').to_euler(); lo.rotation_euler = (.9, 0, a - .7); sc.render.filepath = f'{arq}_{i}.png'; bpy.ops.render.render(write_still=True); ims.append(f'{arq}_{i}.png')
    from PIL import Image; I = [Image.open(x).convert('RGB') for x in ims]; W = Image.new('RGB', (sum(i.width for i in I), I[0].height)); x = 0
    for i in I: W.paste(i, (x, 0)); x += i.width
    W.save(arq + '.png'); [os.remove(x) for x in ims]; [bpy.data.objects.remove(q) for q in (o, lo, co)]
