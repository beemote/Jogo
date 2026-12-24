"""Oficina: esculpe (campos de distância), monta malhas duras, pinta por vértice, põe ossos e anima.
Convenção: Blender Z para cima, modelo olha para -Y (vira +Z na Godot). Metros.
Cor do vértice = cor pintada. UV.x = metal, UV.y = brilho próprio, UV2.x = máscara da cor do nível."""
import bpy, math, os, sys
import numpy as np
from mathutils import Matrix, Vector, Quaternion, Euler
from mathutils.bvhtree import BVHTree
from skimage.measure import marching_cubes

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
MATS = {}
def hexa(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) / 255 for i in (0, 2, 4)])
def lin(c):
    c = np.clip(c, 0, 1); return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def rot(rx=0, ry=0, rz=0):
    return np.array(Euler((math.radians(rx), math.radians(ry), math.radians(rz))).to_matrix())

PADRAO = ['pano']; MATCOR = {}
# ------------------------------------------------------------ campos
class Grupo:
    """Um material contínuo. Peças do grupo se fundem com suavidade k."""
    def __init__(s, cor, k=.03, metal=0., brilho=0., nivel=0., res=.016, dec=.35, liso=True, mat=None):
        s.mat = mat or ('metal' if metal > .3 else 'luz' if brilho > .3 else MATCOR.get(cor if isinstance(cor, str) else '', PADRAO[0]))
        s.cor = hexa(cor) if isinstance(cor, str) else np.array(cor); s.k = k; s.metal = metal; s.brilho = brilho
        s.nivel = nivel; s.res = res; s.dec = dec; s.liso = liso; s.p = []; s.menos = []
    def _add(s, f, bb, cor, osso, corta):
        (s.menos if corta else s.p).append((f, np.array(bb, float), hexa(cor) if isinstance(cor, str) else (s.cor if cor is None else np.array(cor)), osso))
        return s
    def cap(s, a, b, r1, r2=None, osso='raiz', cor=None, corta=False, amassa=None):
        a = np.array(a, float); b = np.array(b, float); r2 = r1 if r2 is None else r2; ab = b - a; L = max(ab @ ab, 1e-9)
        am = np.array(amassa if amassa else (1, 1, 1), float)
        def f(P):
            t = np.clip(((P - a) @ ab) / L, 0, 1); q = (P - a - t[:, None] * ab) / am
            return (np.sqrt((q * q).sum(1)) - (r1 + (r2 - r1) * t)) * am.min()
        m = max(r1, r2) * am.max()
        return s._add(f, (np.minimum(a, b) - m, np.maximum(a, b) + m), cor, osso, corta)
    def elip(s, c, r, R=None, osso='raiz', cor=None, corta=False):
        c = np.array(c, float); r = np.array(r if hasattr(r, '__len__') else (r, r, r), float); R = np.eye(3) if R is None else R
        def f(P):
            q = (P - c) @ R; k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / r ** 2, axis=1) + 1e-9
            return k0 * (k0 - 1) / k1
        m = r.max(); return s._add(f, (c - m, c + m), cor, osso, corta)
    def caixa(s, c, h, ar=.01, R=None, osso='raiz', cor=None, corta=False, afina=0.):
        c = np.array(c, float); h = np.array(h, float); R = np.eye(3) if R is None else R
        def f(P):
            q = (P - c) @ R
            if afina: e = 1 - afina * (q[:, 2] / h[2] + 1) / 2; q = np.column_stack((q[:, 0] / np.maximum(e, .05), q[:, 1] / np.maximum(e, .05), q[:, 2]))
            d = np.abs(q) - h + ar
            return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - ar
        m = np.linalg.norm(h); return s._add(f, (c - m, c + m), cor, osso, corta)
    def toro(s, c, R0, r, R=None, osso='raiz', cor=None, corta=False, achata=(1, 1)):
        c = np.array(c, float); R = np.eye(3) if R is None else R
        def f(P):
            q = (P - c) @ R; q0 = np.hypot(q[:, 0] / achata[0], q[:, 1] / achata[1]) - R0
            return np.hypot(q0, q[:, 2]) - r
        m = (R0 + r) * max(achata) + .01; return s._add(f, (c - m, c + m), cor, osso, corta)
    def esp(s, nome, *a, **k):
        """Peça e o espelho em X (troca .L por .R)."""
        getattr(s, nome)(*a, **k)
        def mx(v): v = list(v); v[0] = -v[0]; return v
        a = list(a); k = dict(k)
        a[0] = mx(a[0])
        if nome == 'cap': a[1] = mx(a[1])
        if k.get('R') is not None: M = np.diag([-1., 1, 1]); k['R'] = M @ k['R'] @ M
        if 'osso' in k: k['osso'] = k['osso'].replace('.L', '.R')
        return getattr(s, nome)(*a, **k)
    def campo(s, P):
        D = np.array([f(P) for f, _, _, _ in s.p])
        if s.k > 0:
            m = D.min(0); d = m - s.k * np.log(np.exp(-(D - m) / s.k).sum(0)) if len(D) > 1 else m
        else: d = D.min(0)
        for f, _, _, _ in s.menos: d = np.maximum(d, -f(P))
        if getattr(s, 'rugas', 0): d = d + s.rugas * (ruido(P * 8.5, 21) + .55 * ruido(P * 19, 22) + .75 * np.abs(ruido(P * 12.5, 23)) - .35)
        return d, D

def _obj(nome, V, F):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(map(float, v)) for v in V], [], [tuple(map(int, f)) for f in F]); me.update()
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o
def aplicar(o, tipo, **kw):
    m = o.modifiers.new('m', tipo)
    for k, v in kw.items(): setattr(m, k, v)
    bpy.context.view_layer.objects.active = o
    with bpy.context.temp_override(object=o, active_object=o): bpy.ops.object.modifier_apply(modifier='m')

def esculpir(nome, grupos, escala=1.):
    """Malha dos grupos já com cor, máscaras e pesos (atributos em numpy)."""
    Vs, Fs, Cs, Ms, Ws, Ns, Gi = [], [], [], [], [], [], []; n0 = 0
    for ig, g in enumerate(grupos):
        h = g.res; lo = np.min([b[0] for _, b, _, _ in g.p], 0) - 3 * h - g.k; hi = np.max([b[1] for _, b, _, _ in g.p], 0) + 3 * h + g.k
        n = np.ceil((hi - lo) / h).astype(int) + 1
        ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]
        P = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3)
        d = np.concatenate([g.campo(P[i:i + 200000])[0] for i in range(0, len(P), 200000)]).reshape(n)
        if d.min() > 0: print('VAZIO', nome); continue
        v, f, _, _ = marching_cubes(d, 0, spacing=(h, h, h)); v += lo
        o = _obj('t', v, f[:, ::-1])
        if g.dec < 1: aplicar(o, 'DECIMATE', ratio=g.dec)
        me = o.data; me.calc_loop_triangles(); v = np.array([q.co[:] for q in me.vertices]); f = np.array([t.vertices[:] for t in me.loop_triangles])
        bpy.data.objects.remove(o); 
        a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
        if (np.cross(a, b) * c).sum() < 0: f = f[:, ::-1]
        D = g.campo(v)[1]; e = 1e-3
        N = np.stack([g.campo(v + e * np.eye(3)[i])[0] - g.campo(v - e * np.eye(3)[i])[0] for i in range(3)], 1); N /= np.linalg.norm(N, axis=1)[:, None] + 1e-9
        m = D.min(0); wc = np.exp(-(D - m) / .006); wc /= wc.sum(0)
        wo = np.exp(-(D - m) / max(.022, g.k * .8)); wo /= wo.sum(0)
        Cs.append(wc.T @ np.array([p[2] for p in g.p])); Ms.append(np.tile([g.metal, g.brilho, g.nivel], (len(v), 1)))
        W = [{} for _ in v]
        for i, p in enumerate(g.p):
            for j in np.nonzero(wo[i] > .02)[0]: W[j][p[3]] = W[j].get(p[3], 0) + wo[i][j]
        Vs.append(v); Fs.append(f + n0); Ns.append(N); Ws += W; n0 += len(v); Gi.append(np.full(len(f), ig))
    return dict(nome=nome, V=np.concatenate(Vs) * escala, F=np.concatenate(Fs), C=np.concatenate(Cs), M=np.concatenate(Ms), W=Ws, N=np.concatenate(Ns), GF=np.concatenate(Gi))

# ------------------------------------------------------------ malhas duras
class Duro:
    """Construções e objetos: caixas chanfradas, cilindros, prismas. Cor por peça com variação."""
    def __init__(s, semente=1):
        s.V, s.F, s.C, s.M, s.n = [], [], [], [], 0; s.rng = np.random.default_rng(semente); s.T = np.eye(4)
    def _por(s, V, F, cor, var=.05, metal=0., brilho=0., nivel=0., nor=None):
        c = hexa(cor) if isinstance(cor, str) else np.array(cor); c = c * (1 + s.rng.normal(0, var)) + s.rng.normal(0, var * .25, 3)
        V = np.asarray(V, float); V = V @ s.T[:3, :3].T + s.T[:3, 3]
        if not hasattr(s, 'NN'): s.NN = []
        s.NN.append(np.full((len(V), 3), np.nan) if nor is None else np.asarray(nor, float) @ s.T[:3, :3].T)
        s.V.append(V); s.F += [tuple(i + s.n for i in f) for f in F]; s.C.append(np.tile(np.clip(c, 0, 1), (len(V), 1))); s.M.append(np.tile([metal, brilho, nivel], (len(V), 1))); s.n += len(V)
    def caixa(s, c, h, cor, R=None, ch=None, afina=0., torto=0., **k):
        h = np.array(h, float); ch = min(h.min() * .35, .05) if ch is None else ch; ch = min(ch, h.min() * .9)
        if ch <= 0:
            V = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float) * h; F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3)]
            if R is not None: V = V @ np.asarray(R).T
            s._por(V + np.array(c, float), F, cor, **k); return s
        V = []; idx = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for e in range(3):
                        p = np.array([sx, sy, sz]) * (h - ch); p[e] = (sx, sy, sz)[e] * h[e]; idx[(sx, sy, sz, e)] = len(V); V.append(p)
        F = []
        for e in range(3):
            a, b = (e + 1) % 3, (e + 2) % 3
            for sg in (-1, 1):
                q = []
                for (u, v) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    t = [0, 0, 0]; t[e] = sg; t[a] = u; t[b] = v; q.append(idx[(*t, e)])
                F.append(q if sg > 0 else q[::-1])
        for e in range(3):                                         # chanfros
            a, b = (e + 1) % 3, (e + 2) % 3
            for u in (-1, 1):
                for v in (-1, 1):
                    q = []
                    for w, ei in ((-1, a), (1, a), (1, b), (-1, b)):
                        t = [0, 0, 0]; t[e] = w; t[a] = u; t[b] = v; q.append(idx[(*t, ei)])
                    F.append(q)
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1): F.append([idx[(sx, sy, sz, e)] for e in range(3)])
        V = np.array(V)
        F = [f if np.dot(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]), V[list(f)].mean(0)) > 0 else f[::-1] for f in F]
        if afina: V[:, :2] *= (1 - afina * (V[:, 2:3] / h[2] + 1) / 2)
        if torto: V += s.rng.normal(0, torto, (2, 2, 2, 3)).reshape(8, 3).repeat(3, 0)
        if R is not None: V = V @ np.asarray(R).T
        s._por(V + np.array(c, float), F, cor, **k); return s
    def viga(s, a, b, esp, cor, esp2=None, **k):
        a = np.array(a, float); b = np.array(b, float); d = b - a; L = np.linalg.norm(d); R = np.array(Vector(d).to_track_quat('Z', 'Y').to_matrix())
        return s.caixa((a + b) / 2, (esp / 2, (esp2 or esp) / 2, L / 2), cor, R=R, **k)
    def cil(s, a, b, r1, r2, cor, n=10, tampa=True, ruido=0., **k):
        a = np.array(a, float); b = np.array(b, float); R = np.array(Vector(b - a).to_track_quat('Z', 'Y').to_matrix()); L = np.linalg.norm(b - a)
        an = np.arange(n) * 2 * math.pi / n; P = []
        c = min(.12 * L, .25 * max(r1, r2), .06)
        for z, r in ((0, r1 - c * .6), (c, r1), (L - c, r2), (L, max(r2 - c * .6, .001))):
            P.append(np.column_stack((np.cos(an) * r, np.sin(an) * r, np.full(n, z))))
        V = np.concatenate(P)
        if ruido: V[:, :2] *= 1 + s.rng.normal(0, ruido, (len(V), 1))
        F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(3) for j in range(n)]
        if tampa: F += [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))]
        s._por(V @ R.T + a, F, cor, **k); return s
    def torno(s, perfil, cor, c=(0, 0, 0), n=12, **k):
        an = np.arange(n) * 2 * math.pi / n; V = np.concatenate([np.column_stack((np.cos(an) * r, np.sin(an) * r, np.full(n, z))) for r, z in perfil]); m = len(perfil)
        F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(m - 1) for j in range(n)] + [tuple(range(n))[::-1], tuple(range((m - 1) * n, m * n))]
        s._por(V + np.array(c, float), F, cor, **k); return s
    def pedra(s, c, r, cor, achata=.7, det=2, irr=.18, R=None, **k):
        """Pedra facetada: casca convexa de pontos sorteados."""
        from scipy.spatial import ConvexHull
        n = 10 + det * 7; P = s.rng.normal(0, 1, (n, 3)); P /= np.linalg.norm(P, axis=1)[:, None]; P *= 1 + s.rng.normal(0, irr, (n, 1)); P[:, 2] *= achata
        r = np.array(r if hasattr(r, '__len__') else (r, r, r)); H = ConvexHull(P); V = P[H.vertices]; mp = {v: i for i, v in enumerate(H.vertices)}; F = []
        for t, eq in zip(H.simplices, H.equations):
            f = [mp[i] for i in t]
            if np.dot(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]), eq[:3]) < 0: f = f[::-1]
            F.append(f)
        V = V * r
        if R is not None: V = V @ np.asarray(R).T
        s._por(V + np.array(c, float), F, cor, **k); return s
    def cristal(s, a, b, r, cor, n=6, **k):
        a = np.array(a, float); b = np.array(b, float); R = np.array(Vector(b - a).to_track_quat('Z', 'Y').to_matrix()); L = np.linalg.norm(b - a); an = np.arange(n) * 2 * math.pi / n
        V = np.concatenate([np.column_stack((np.cos(an) * q, np.sin(an) * q, np.full(n, z))) for q, z in ((r * .7, 0), (r, L * .65))] + [[[0, 0, L]]])
        F = [(j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)] + [(n + j, n + (j + 1) % n, 2 * n) for j in range(n)] + [tuple(range(n))[::-1]]
        s._por(V @ R.T + a, F, cor, **k); return s
    def folha(s, V, F, cor, **k): s._por(V, F, cor, **k); return s
    def telhado(s, x0, x1, y0, y1, z0, z1, cor, linhas=7, sobra=.25, passo=.34, eixo='x', var=.09):
        """Duas águas com telhas soltas. Cumeeira ao longo do eixo."""
        def pt(u, v, w): return (u, v, w) if eixo == 'x' else (v, u, w)
        a0, a1, b0, b1 = (x0, x1, y0, y1) if eixo == 'x' else (y0, y1, x0, x1)
        bm = (b0 + b1) / 2; a0 -= sobra; a1 += sobra
        for lado in (-1, 1):
            be = (b0 if lado < 0 else b1) + lado * sobra; zz = z0 - sobra * (z1 - z0) / ((b1 - b0) / 2)
            d = np.array([bm - be, z1 - zz]); L = np.linalg.norm(d); ang = math.atan2(d[1], abs(d[0]))
            for i in range(linhas):
                t = (i + .35) / linhas; n = max(int((a1 - a0) / passo), 1); des = (i % 2) * .5
                for j in range(n + (i % 2)):
                    u = a0 + (j + .5 - des) * (a1 - a0) / n; w = (a1 - a0) / n * .48
                    if j == 0 and i % 2: u += w * .5; w *= .5
                    if j == n and i % 2: u -= w * .5; w *= .5
                    q = s.rng.normal(0, .012)
                    c = pt(u, be + d[0] * t, zz + d[1] * t + .05 + q)
                    Rm = rot((-ang if lado > 0 else ang) * 57.3 + (-4 if lado < 0 else 4) * (1), 0, 0) if eixo == 'x' else rot(0, (ang if lado > 0 else -ang) * 57.3 - (-4 if lado < 0 else 4), 0)
                    h = (w, L / linhas * .66, .035) if eixo == 'x' else (L / linhas * .66, w, .035)
                    s.caixa(c, h, cor, R=Rm, ch=0, var=var)
            # forro
            c = pt((a0 + a1) / 2, be + d[0] * .5, zz + d[1] * .5 - .03); Rm = rot((-ang if lado > 0 else ang) * 57.3, 0, 0) if eixo == 'x' else rot(0, (ang if lado > 0 else -ang) * 57.3, 0)
            s.caixa(c, ((a1 - a0) / 2 - .04, L / 2, .03) if eixo == 'x' else (L / 2, (a1 - a0) / 2 - .04, .03), hexa('#4a3324'), R=Rm)
        s.viga(pt(a0 - .05, bm, z1 + .07), pt(a1 + .05, bm, z1 + .07), .2, np.array(hexa(cor) if isinstance(cor, str) else cor) * .7)
        return s
    def pronto(s, nome, subd=0.):
        V = np.concatenate(s.V); C = np.concatenate(s.C); M = np.concatenate(s.M); NN = np.concatenate(s.NN); LM = min(.75, max(.2, np.ptp(V, 0).max() * .2)); F = []; nV, nC, nM, nN = [], [], [], []; n = len(V)
        for f in s.F:
            if len(f) == 4 and np.isnan(NN[f[0]][0]):
                q = V[list(f)]; a = max(np.linalg.norm(q[1] - q[0]), np.linalg.norm(q[2] - q[3])); b = max(np.linalg.norm(q[3] - q[0]), np.linalg.norm(q[2] - q[1])); na, nb = min(int(a / LM) + 1, 6), min(int(b / LM) + 1, 6)
                if na * nb > 1:
                    for i in range(na + 1):
                        for j in range(nb + 1): u, w = i / na, j / nb; nV.append(q[0] * (1 - u) * (1 - w) + q[1] * u * (1 - w) + q[2] * u * w + q[3] * (1 - u) * w); nC.append(C[f[0]]); nM.append(M[f[0]]); nN.append(NN[f[0]])
                    F += [(n + i * (nb + 1) + j, n + (i + 1) * (nb + 1) + j, n + (i + 1) * (nb + 1) + j + 1, n + i * (nb + 1) + j + 1) for i in range(na) for j in range(nb)]; n += (na + 1) * (nb + 1); continue
            F.append(f)
        if nV: V = np.concatenate((V, nV)); C = np.concatenate((C, nC)); M = np.concatenate((M, nM)); NN = np.concatenate((NN, nN))
        return dict(nome=nome, V=V, F=F, C=C, M=M, W=None, N=None, NN=NN)

# ------------------------------------------------------------ textura pintada
def ruido(P, sem=0):
    I = np.floor(P).astype(np.int64); f = P - I; f = f * f * (3 - 2 * f); r = 0.
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = ((I[:, 0] + dx) * 73856093 ^ (I[:, 1] + dy) * 19349663 ^ (I[:, 2] + dz) * 83492791 ^ sem * 2654435) & 0x7fffffff; h = (h * 1103515245 + 12345) & 0x7fffffff
                r = r + ((h >> 8) % 4096) / 4095. * (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
    return r * 2 - 1
def fluxo(P, d, fino, longo, sem=0):
    '''Ruído esticado na direção d: pelo, cabelo, risco de pincel.'''
    d = np.array(d, float); d /= np.linalg.norm(d); a = np.cross(d, (1, .3, .2)); a /= np.linalg.norm(a); b = np.cross(d, a)
    return ruido(np.column_stack((P @ a / fino, P @ b / fino, P @ d / longo)), sem)
def sst(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def pintar(d, grupos, tam=1024, fl=(0, .9, -.45), escala=1.):
    '''Abre a malha, e pinta cada texel no espaço 3D conforme o material do grupo.'''
    V, F = d['V'], d['F']; o = _obj('pint', V, F); me = o.data; bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.004, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    uv = np.zeros(len(me.loops) * 2); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2); F = np.array([p.vertices[:] for p in me.polygons]); bvh = BVHTree.FromPolygons([Vector(v) for v in V], [tuple(map(int, f)) for f in F] + [], epsilon=0)
    # sombra por vértice
    tm = max(np.ptp(V, 0)); dist = min(max(tm * .16, .1), .5); R = 24; i = np.arange(R); fi = np.arccos(1 - (i + .5) / R * .95); th = math.pi * (1 + 5 ** .5) * i; H = [Vector(h) for h in np.column_stack((np.cos(th) * np.sin(fi), np.sin(th) * np.sin(fi), np.cos(fi)))]; ao = np.ones(len(V))
    for j in range(len(V)):
        n = Vector(d['N'][j]); q = n.to_track_quat('Z', 'Y'); p = Vector(V[j]) + n * .003; s_ = 0.
        for h in H:
            r = bvh.ray_cast(p, q @ h, dist)
            if r[0] is not None: s_ += 1 - (r[3] / dist) ** .7
        ao[j] = 1 - s_ / R
    bpy.data.objects.remove(o)
    # preenche os triângulos no espaço da textura
    T = tam; PX = uv * T - .5; pos = np.zeros((T, T, 3)); nor = np.zeros((T, T, 3)); som = np.ones((T, T)); gi = np.full((T, T), -1)
    for k in range(len(F)):
        t = PX[k]; x0, y0 = np.floor(t.min(0) - .5).astype(int); x1, y1 = np.ceil(t.max(0) + .5).astype(int); x0 = max(x0, 0); y0 = max(y0, 0); x1 = min(x1, T - 1); y1 = min(y1, T - 1)
        if x1 < x0 or y1 < y0: continue
        a, b, c = t; D = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(D) < 1e-9: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); w1 = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / D; w2 = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / D; w0 = 1 - w1 - w2; m = (w0 > -.06) & (w1 > -.06) & (w2 > -.06)
        if not m.any(): continue
        yy, xx = gy[m], gx[m]; W = np.column_stack((w0[m], w1[m], w2[m])); f = F[k]; pos[yy, xx] = W @ V[f]; nor[yy, xx] = W @ d['N'][f]; som[yy, xx] = W @ ao[f]; gi[yy, xx] = d['GF'][k]
    IM = np.zeros((T, T, 3)); E3 = np.eye(3)
    for g_i, g in enumerate(grupos):
        m = gi == g_i
        if not m.any(): continue
        P = pos[m]; N = nor[m]; N /= np.linalg.norm(N, axis=1)[:, None] + 1e-9; A = np.clip(som[m], 0, 1); n = len(P); lote = 60000
        C = np.zeros((n, 3)); cv = np.zeros(n); cores = np.array([p[2] for p in g.p]); e = .009 * escala
        for k in range(0, n, lote):
            Q = P[k:k + lote]; d0, D = g.campo(Q); w = np.exp(-(D - D.min(0)) / .0016); w /= w.sum(0); C[k:k + lote] = w.T @ cores
            cv[k:k + lote] = (sum(g.campo(Q + e * E3[a] * s)[0] for a in range(3) for s in (1, -1)) - 6 * d0) / (e * 1.6)
        q = P / escala; quina = sst(.10, .75, cv); fundo = sst(.05, .6, -cv); pin = fluxo(q, (.3, .2, 1), .02, .07, 3); gr = ruido(q * 16, 5); fn = ruido(q * 160, 7); mt = g.mat
        L = np.clip(N @ (np.array([-.38, -.52, .77])), -1, 1); luz = .80 + .26 * L; br = np.zeros(n); q_f = .5; s_f = 1.
        if mt == 'metal':
            h = N[:, 2] + .10 * gr + .05 * fluxo(q, (1, .2, 0), .008, .09, 1); faixa = np.exp(-((h - .42) / .16) ** 2) * .62 - np.exp(-((h + .05) / .20) ** 2) * .34 + np.exp(-((h - .92) / .12) ** 2) * .22; luz = .82 + .20 * L + faixa; risco = sst(.62, .8, fluxo(q, (1, .1, .5), .004, .06, 9)); luz += .16 * risco - .07 * sst(.5, .9, fluxo(q, (.4, .1, 1), .005, .05, 11)); q_f = 1.0
        elif mt == 'malha':
            ax = np.abs(N).argmax(1); u = np.where(ax == 0, q[:, 1], q[:, 0]); v = np.where(ax == 2, q[:, 1], q[:, 2]); t = .017; r_ = np.floor(v / t); uu = (u / t + .5 * (r_ % 2)) % 1 - .5; vv = (v / t) % 1 - .5; rr = np.hypot(uu, vv * 1.15); luz = luz * (.55 + .75 * np.exp(-((rr - .33) / .11) ** 2) * (1 + .5 * vv)); 
        elif mt == 'couro': luz = luz * (1 + .10 * gr + .07 * fn + .10 * pin) + .10 * sst(.55, .8, ruido(q * 42, 8)); q_f = .75
        elif mt in ('pelo', 'curto', 'onca'):
            am = (.34 if mt != 'pelo' else 1.) * (.45 if C.mean() > .62 else 1.)
            if mt == 'onca':
                cel = .062; I = np.floor(q / cel); mn = np.full(n, 9.); 
                for a in range(-1, 2):
                    for b in range(-1, 2):
                        for c in range(-1, 2):
                            K = I + (a, b, c); h = np.sin(K @ np.array([[12.9, 39.3, 73.1], [78.2, 11.1, 52.2], [37.7, 83.1, 9.4]]).T) * 43758.5; mn = np.minimum(mn, np.linalg.norm(q / cel - K - .22 - .56 * (h - np.floor(h)), axis=1))
                mn = mn + .10 * ruido(q * 40, 3); mk = sst(.46, .40, mn) * (1 - .8 * sst(.22, .16, mn)) * sst(.10, .3, -C[:, 2] + .55); C = C * (1 - .84 * mk[:, None])
            fx = fluxo(q, fl, .0085, .075, 2); fy = fluxo(q, fl, .022, .13, 4); luz = luz * (1 + am * (.24 * fx + .16 * fy)) + am * .16 * sst(.45, .85, fx); q_f = .35
        elif mt == 'cabelo': fx = fluxo(q, (0, .25, 1), .006, .11, 2); luz = luz * (1 + .26 * fx) + .20 * np.exp(-((N[:, 2] - .55) / .18) ** 2); q_f = .4
        elif mt == 'pele': luz = .88 + .19 * L + .03 * gr; C = C * (1 + np.outer(sst(.1, .9, ruido(q * 9, 6)) * .05, (1.4, -.2, -.4))); q_f = .22
        elif mt == 'casca': fx = fluxo(q, (0, .0, 1), .016, .16, 2); luz = luz * (1 + .30 * fx) - .24 * sst(.35, .6, fluxo(q, (.1, 0, 1), .02, .2, 9)); q_f = .5
        elif mt == 'osso': luz = luz * (1 + .08 * gr + .06 * pin) - .16 * sst(.6, .75, fluxo(q, (.2, .3, 1), .006, .07, 9)); q_f = .4
        elif mt == 'umido': luz = luz * (1 + .10 * gr) + .26 * sst(.80, .97, N @ np.array([-.3, -.45, .84])); mch = sst(.25, .45, ruido(q * 7, 12)); C = C * (1 - .28 * mch[:, None])
        elif mt == 'luz': luz = np.ones(n) + .12 * gr
        elif mt == 'rocha':   # pedra bruta: placas, pontilhado, lascas claras nas quinas e fendas em brasa
            pl = ruido(q * 6, 31) * .5 + ruido(q * 14, 32) * .3 + ruido(q * 34, 33) * .2; luz = luz * (1 + .42 * pl + .16 * fn) + .22 * sst(.35, .7, ruido(q * 55, 34)) * sst(-.1, .4, L) - .20 * sst(.45, .7, ruido(q * 24, 35)); q_f = 1.15
            t = q + .035 * np.stack([ruido(q * 13, 36 + k) for k in range(3)], 1); from scipy.spatial import cKDTree; rg = np.random.default_rng(5); lo, hi = q.min(0) - .1, q.max(0) + .1; vol = np.prod(hi - lo); dd, _ = cKDTree(rg.uniform(lo, hi, (int(vol / .19 ** 3), 3))).query(t, k=2); e1 = dd[:, 1] - dd[:, 0]; dd, _ = cKDTree(rg.uniform(lo, hi, (int(vol / .085 ** 3), 3))).query(t, k=2); e2 = dd[:, 1] - dd[:, 0]
            onde = sst(-.12, .22, ruido(q * 3.4, 41) + .12); trinca = np.maximum(sst(.013, .002, e1), .8 * sst(.006, .001, e2)); quente_ = sst(.0085, .003, e1) * onde; borda_ = np.exp(-e1 / .022) * onde * .5
            for c0, n0, R0 in g.runas:
                n0 = np.array(n0, float); n0 /= np.linalg.norm(n0); a = np.cross(n0, (0, 0, 1.)); a /= np.linalg.norm(a); b = np.cross(n0, a); v = P - np.array(c0); x_, y_ = v @ a, v @ b; r_ = np.hypot(x_, y_); an = np.arctan2(y_, x_); fr = (N @ n0 > .15) & (v @ n0 > 0)
                ri = np.maximum(sst(.009, .005, np.abs(r_ - R0)), sst(.007, .004, np.abs(r_ - R0 * .72))); s8 = (an * 10 / (2 * np.pi)) % 1; ri = np.maximum(ri, sst(.10, .05, np.abs(s8 - .5)) * (np.abs(r_ - R0 * .86) < R0 * .10)); s3 = np.abs(((an * 3 / (2 * np.pi)) % 1) - .5) * 2; ri = np.maximum(ri, sst(.010, .005, np.abs(r_ * (.5 + .5 * s3) - R0 * .28)) * (r_ < R0 * .6)); quente_ = np.maximum(quente_, ri * fr); borda_ = np.maximum(borda_, np.exp(-np.abs(r_ - R0 * .86) / .03) * fr * .5)
            luz = luz * (1 - .75 * trinca)
        else:   # pano: trama, dobras a pincel
            tr = np.sin(q[:, 2] * 780) * np.sin((q[:, 0] + q[:, 1]) * 780) * .035; db = fluxo(q, (.05, .05, 1), .035, .30, 5); luz = luz * (1 + .15 * db + .07 * pin) + tr + .06 * fn; q_f = .42
        if getattr(g, 'veia', None) is not None and mt != 'rocha':   # veios de luz sob a pele: g.veia = (cor, tamanho da malha, quanto cobre 0..1)
            from scipy.spatial import cKDTree
            tc, cob = g.veia[1], g.veia[2]; rg = np.random.default_rng(5); t = q + .035 * np.stack([ruido(q * 13, 36 + k) for k in range(3)], 1); lo, hi = q.min(0) - .1, q.max(0) + .1
            dd, _ = cKDTree(rg.uniform(lo, hi, (max(4, int(np.prod(hi - lo) / tc ** 3)), 3))).query(t, k=2); e1 = dd[:, 1] - dd[:, 0]; onde = sst(-.05, .25, ruido(q * 3.4, 41) - .55 + cob)
            quente_ = sst(.0105, .003, e1) * onde; borda_ = np.exp(-e1 / .02) * onde * .55; g.brasa = hexa(g.veia[0]); luz = luz * (1 - .6 * sst(.03, .006, e1) * onde)
        else: quente_ = borda_ = None if mt != 'rocha' else (quente_, borda_)
        if mt == 'rocha': quente_, borda_ = quente_
        if mt != 'luz':
            ks = 1 - A; luz = luz * (1 - .78 * ks) + quina * q_f * .5; C2 = C * luz[:, None]; frio = np.clip(1.05 - luz, 0, .6)[:, None]; quente = np.clip(luz - 1.02, 0, .5)[:, None]
            C2 = C2 * (1 + frio * np.array([-.16, -.04, .34])) + quente * np.array([.10, .075, .02]); C2 *= (1 - .42 * fundo)[:, None]
            if quente_ is not None: C2 = C2 * (1 - np.clip(borda_, 0, 1) * .3)[:, None] + np.outer(borda_ * .55, g.brasa) * .8; C2 = C2 * (1 - quente_)[:, None] + np.outer(quente_, g.brasa)
            alt = (P[:, 2] - V[:, 2].min()) / max(np.ptp(V[:, 2]), .01); C2 *= (.90 + .16 * alt)[:, None]
        else: C2 = C * luz[:, None]
        IM[m] = np.clip(C2, 0, 1)
    # sangra as bordas
    ok = gi >= 0
    for _ in range(6):
        ac = np.zeros((T, T, 3)); ct = np.zeros((T, T))
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): k = np.roll(ok, (dy, dx), (0, 1)); ac += np.roll(IM, (dy, dx), (0, 1)) * k[..., None]; ct += k
        nv = ~ok & (ct > 0); IM[nv] = ac[nv] / ct[nv][:, None]; ok = ok | nv
    IM[~ok] = IM[gi >= 0].mean(0)
    d = dict(d); d['F'] = F; d['uv'] = uv.reshape(-1, 2); d['img'] = (IM * 255).astype(np.uint8); return d
def material_img(nome, img):
    m = bpy.data.materials.new('tex_' + nome); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .7; H, W, _ = img.shape
    im = bpy.data.images.new(nome, W, H); a = np.ones((H, W, 4), np.float32); a[..., :3] = img / 255.; im.pixels.foreach_set(a.ravel()); im.file_format = 'PNG'; im.pack()
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; nt.links.new(t.outputs[0], b.inputs['Base Color'])
    ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = 'Cor'; sp = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(ca.outputs[0], sp.inputs[0]); mu = nt.nodes.new('ShaderNodeMath'); mu.operation = 'MULTIPLY'; mu.inputs[1].default_value = 2.; nt.links.new(sp.outputs[1], mu.inputs[0]); nt.links.new(mu.outputs[0], b.inputs['Emission Strength']); nt.links.new(t.outputs[0], b.inputs['Emission Color'])
    k = nt.nodes.new('ShaderNodeMath'); k.operation = 'MULTIPLY_ADD'; k.inputs[1].default_value = -.35; k.inputs[2].default_value = .72; nt.links.new(sp.outputs[0], k.inputs[0]); nt.links.new(k.outputs[0], b.inputs['Roughness']); return m
# ------------------------------------------------------------ pintura e montagem
def material():
    if 'v' in MATS: return MATS['v']
    m = bpy.data.materials.new('pintado'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .75
    a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Cor'; nt.links.new(a.outputs[0], b.inputs['Base Color'])
    uv = nt.nodes.new('ShaderNodeUVMap'); uv.uv_map = 'UV1'; sp = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(uv.outputs[0], sp.inputs[0])
    nt.links.new(sp.outputs[0], b.inputs['Metallic'])
    r = nt.nodes.new('ShaderNodeMath'); r.operation = 'MULTIPLY_ADD'; r.inputs[1].default_value = -.42; r.inputs[2].default_value = .75; nt.links.new(sp.outputs[0], r.inputs[0]); nt.links.new(r.outputs[0], b.inputs['Roughness'])
    nt.links.new(a.outputs[0], b.inputs['Emission Color']); e = nt.nodes.new('ShaderNodeMath'); e.operation = 'MULTIPLY'; e.inputs[1].default_value = 3.; nt.links.new(sp.outputs[1], e.inputs[0]); nt.links.new(e.outputs[0], b.inputs['Emission Strength'])
    MATS['v'] = m; return m

def marca_pele(d):
    """0..1 por vértice: 1 onde a pintura tem cor de pele (só nas peças de gente)."""
    n = d['nome']
    if not (n in ('rosto',) or n.startswith(('peito', 'pes', 'avental'))): return np.zeros(len(d['V']))
    im = np.asarray(d['img'], float); im = im / 255 if im.max() > 1.5 else im
    h, w = im.shape[:2]; uv = d['uv']; c = im[np.clip((uv[:, 1] * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * w).astype(int), 0, w - 1), :3]  # linha 0 = embaixo
    if len(uv) != len(d['V']):  # amostra por canto -> média por vértice
        idx = np.concatenate([np.asarray(f) for f in d['F']]); q = np.zeros((len(d['V']), 3)); np.add.at(q, idx, c); c = q / np.maximum(np.bincount(idx, minlength=len(q)), 1)[:, None]
    r, g, b = c[:, 0], np.maximum(c[:, 1], .01), np.maximum(c[:, 2], .01); q = lambda x, a, z: np.clip((x - a) / (z - a), 0, 1)
    if n == 'rosto': return q(r / g, 1.08, 1.16) * q(r / b, 1.14, 1.26) * q(r, .28, .38)  # no rosto tudo é pele, menos olhos e sobrancelhas
    return q(r / g, 1.20, 1.28) * (1 - q(r / g, 1.52, 1.60)) * q(r / b, 1.45, 1.55) * (1 - q(r / b, 2.05, 2.25)) * q(r, .42, .52)

def vira_objeto(d, ao=.75, borda=.35, chao=True, liso=None, raios=28, dist=None, extra=None, grad=.12):
    """dict -> objeto pintado: sombra nos cantos, quinas claras, degradê de altura. extra: outros dicts que também fazem sombra."""
    if 'img' in d:
        o = _obj(d['nome'], d['V'], d['F']); me = o.data; u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', d['uv'].ravel().astype(np.float32))
        ca = me.color_attributes.new('Cor', 'FLOAT_COLOR', 'POINT'); buf = np.ones((len(d['V']), 4)); buf[:, :3] = d['M']; buf[:, 3] = 1 - marca_pele(d); ca.data.foreach_set('color', buf.ravel().astype(np.float32)); me.color_attributes.active_color_index = 0; me.color_attributes.render_color_index = 0
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([tuple(n) for n in d['N']]); me.materials.append(material_img(d['nome'], d['img'])); pesar(o, d); return o
    V, F, C = d['V'], d['F'], d['C'].copy(); liso = d['N'] is not None if liso is None else liso
    o = _obj(d['nome'], V, F); me = o.data
    tam = max(np.ptp(V, 0)); dist = dist or min(max(tam * .28, .15), 2.2)
    # normais por vértice (malha dura: cada peça tem vértices próprios, cantos já chanfrados)
    N = np.array([v.normal[:] for v in me.vertices]) if d['N'] is None else d['N']
    VV, FF = V, [tuple(f) for f in F]
    for e in extra or []:
        k = len(VV); VV = np.concatenate((VV, e['V'])); FF = FF + [tuple(i + k for i in f) for f in e['F']]
    if chao and V[:, 2].min() > -.6:
        k = len(VV); c = V.mean(0); R = tam * 2 + 1; VV = np.concatenate((VV, [[c[0] - R, c[1] - R, -.01], [c[0] + R, c[1] - R, -.01], [c[0] + R, c[1] + R, -.01], [c[0] - R, c[1] + R, -.01]])); FF = FF + [(k, k + 1, k + 2, k + 3)]
    bvh = BVHTree.FromPolygons([Vector(v) for v in VV], FF)
    i = np.arange(raios); fi = np.arccos(1 - (i + .5) / raios * .95); th = math.pi * (1 + 5 ** .5) * i; H = np.column_stack((np.cos(th) * np.sin(fi), np.sin(th) * np.sin(fi), np.cos(fi)))
    A = np.ones(len(V)); dv = tam * .004 + .002
    for j in range(len(V)):
        n = Vector(N[j]); 
        if n.length < .1: continue
        q = n.to_track_quat('Z', 'Y'); p = Vector(V[j]) + n * dv; s = 0.
        for h in H:
            r = bvh.ray_cast(p, q @ Vector(h), dist)
            if r[0] is not None: s += 1 - (r[3] / dist) ** .7
        A[j] = 1 - s / raios
    # convexidade: média dos vizinhos em relação à normal
    E = np.array([e.vertices[:] for e in me.edges]); S = np.zeros((len(V), 3)); n = np.zeros(len(V))
    np.add.at(S, E[:, 0], V[E[:, 1]] - V[E[:, 0]]); np.add.at(S, E[:, 1], V[E[:, 0]] - V[E[:, 1]]); np.add.at(n, E[:, 0], 1); np.add.at(n, E[:, 1], 1)
    S /= np.maximum(n, 1)[:, None]; L = np.zeros(len(V)); le = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1); np.add.at(L, E[:, 0], le); np.add.at(L, E[:, 1], le); L /= np.maximum(n, 1)
    cv = np.clip(-(S * N).sum(1) / (L + 1e-9), -.6, .6) if d['N'] is not None else np.zeros(len(V))
    som = 1 - ao * (1 - np.clip(A, 0, 1)); z = (V[:, 2] - V[:, 2].min()) / max(np.ptp(V[:, 2]), .01)
    luz = som * (1 + borda * cv) * (1 - grad + 2 * grad * z)
    frio = np.array([.80, .84, 1.10]); C = C * luz[:, None] * (1 + (frio - 1) * np.clip((1 - som) * 1.1, 0, 1)[:, None])
    br = d['M'][:, 1:2]; C = C * (1 - br) + d['C'] * br
    ca = me.color_attributes.new('Cor', 'FLOAT_COLOR', 'POINT'); buf = np.ones((len(V), 4)); buf[:, :3] = lin(C); ca.data.foreach_set('color', buf.ravel().astype(np.float32))
    li = np.array([l.vertex_index for l in me.loops])
    u1 = me.uv_layers.new(name='UV1'); u1.data.foreach_set('uv', d['M'][li][:, :2].ravel().astype(np.float32))
    u2 = me.uv_layers.new(name='UV2'); q = np.zeros((len(li), 2)); q[:, 0] = d['M'][li][:, 2]; u2.data.foreach_set('uv', q.ravel().astype(np.float32))
    me.color_attributes.active_color_index = 0; me.color_attributes.render_color_index = 0
    me.polygons.foreach_set('use_smooth', [bool(liso)] * len(me.polygons)); me.materials.append(material())
    nn = d.get('NN')
    if nn is not None and not np.isnan(nn).all():
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); L_ = []
        for p in me.polygons:
            for v in p.vertices: L_.append(tuple(nn[v]) if not np.isnan(nn[v][0]) else tuple(p.normal))
        me.normals_split_custom_set(L_)
    pesar(o, d); return o
def pesar(o, d):
    if d['W'] is not None:
        gs = {}
        for j, w in enumerate(d['W']):
            for b, x in sorted(w.items(), key=lambda t: -t[1])[:4]:
                if b not in gs: gs[b] = o.vertex_groups.new(name=b)
                gs[b].add([j], x, 'REPLACE')

def esqueleto(nome, ossos):
    """ossos: {nome: (pai, cabeça, ponta)}"""
    ar = bpy.data.armatures.new(nome); o = bpy.data.objects.new(nome, ar); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT')
    for n, (p, a, b) in ossos.items():
        e = ar.edit_bones.new(n); e.head = a; e.tail = b; e.roll = 0
        if p: e.parent = ar.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    for p in o.pose.bones: p.rotation_mode = 'QUATERNION'
    return o
def vestir(o, arm):
    o.parent = arm; m = o.modifiers.new('ossos', 'ARMATURE'); m.object = arm

def animar(arm, nome, dur, fn, qps=15, laco=True):
    """fn(t 0..1) -> {osso: (rx,ry,rz) graus nos eixos do modelo, ou ((rx,ry,rz),(dx,dy,dz))}"""
    arm.animation_data_create(); ac = bpy.data.actions.new(nome); arm.animation_data.action = ac; n = max(int(round(dur * qps)), 2)
    esc = 30 / qps; bpy.context.scene.render.fps = 30; ant = {}
    for k in range(n + 1):
        pose = fn(k / n)
        for b in arm.pose.bones:
            v = pose.get(b.name, (0, 0, 0)); d = (0, 0, 0)
            if len(v) == 2: v, d = v
            R = b.bone.matrix_local.to_3x3(); D = Euler([math.radians(x) for x in v]).to_matrix(); q = (R.transposed() @ D @ R).to_quaternion()
            if b.name in ant and ant[b.name].dot(q) < 0: q.negate()
            ant[b.name] = q; b.rotation_quaternion = q; b.location = R.transposed() @ Vector(d); f = 1 + k * esc
            b.keyframe_insert('rotation_quaternion', frame=f)
            if any(d) or b.name in ('raiz', 'quadril'): b.keyframe_insert('location', frame=f)
    t = arm.animation_data.nla_tracks.new(); t.name = nome; t.strips.new(nome, 1, ac); t.mute = True; arm.animation_data.action = None
    for b in arm.pose.bones: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)

def chaves(ks):
    """[(t, pose)...] -> fn suave entre poses."""
    def fn(t):
        for (a, p), (b, q) in zip(ks, ks[1:]):
            if t <= b + 1e-9:
                u = 0 if b == a else max(0, (t - a) / (b - a)); u = u * u * (3 - 2 * u); r = {}
                for o in set(p) | set(q):
                    def ab(v): return (v if len(v) == 2 else (v, (0, 0, 0)))
                    x, y = ab(p.get(o, (0, 0, 0))), ab(q.get(o, (0, 0, 0)))
                    r[o] = tuple(tuple(i + (j - i) * u for i, j in zip(s1, s2)) for s1, s2 in zip(x, y))
                return r
        return ks[-1][1]
    return fn

def exportar(cam, objs):
    os.makedirs(os.path.dirname(os.path.abspath(cam)), exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=cam, export_format='GLB', use_selection=True, export_yup=True, export_animation_mode='NLA_TRACKS', export_materials='EXPORT', export_normals=True,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_skins=True, export_optimize_animation_size=True, export_image_format='AUTO') if 'export_vertex_color' in bpy.ops.export_scene.gltf.get_rna_type().properties else \
    bpy.ops.export_scene.gltf(filepath=cam, export_format='GLB', use_selection=True, export_yup=True, export_animation_mode='NLA_TRACKS', export_skins=True, export_image_format='AUTO')

def foto(cam, alvo=(0, 0, .9), dist=5., az=30, el=22, larg=700, alt=700, am=20, transp=False, lente=60, fundo=(.32, .36, .42), orto=None):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = am; sc.cycles.use_denoising = False
    try: sc.cycles.use_denoising = True; sc.cycles.denoiser = 'OPENIMAGEDENOISE'
    except Exception: pass
    if not sc.world: sc.world = bpy.data.worlds.new('w')
    sc.world.use_nodes = True; bg = sc.world.node_tree.nodes.get('Background') or sc.world.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value = (*fundo, 1); bg.inputs[1].default_value = 1.
    for o in [o for o in sc.objects if o.type in ('CAMERA', 'LIGHT')]: bpy.data.objects.remove(o)
    def luz(e, r, cor, ang): l = bpy.data.lights.new('l', 'SUN'); l.energy = e; l.color = cor; l.angle = ang; ob = bpy.data.objects.new('l', l); ob.rotation_euler = [math.radians(x) for x in r]; sc.collection.objects.link(ob)
    luz(3.6, (48, 0, az - 38), (1, .93, .82), .1); luz(1.3, (62, 0, az + 150), (.6, .75, 1), .3)
    a, e = math.radians(az), math.radians(el); alvo = Vector(alvo); p = alvo + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    c = bpy.data.cameras.new('c'); c.lens = lente; co = bpy.data.objects.new('c', c); co.location = p; co.rotation_euler = (alvo - p).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(co); sc.camera = co
    if orto: c.type = 'ORTHO'; c.ortho_scale = orto
    sc.render.resolution_x = larg; sc.render.resolution_y = alt; sc.render.film_transparent = transp; sc.view_settings.view_transform = 'Standard'; sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA' if transp else 'RGB'
    sc.render.filepath = cam; bpy.ops.render.render(write_still=True)
