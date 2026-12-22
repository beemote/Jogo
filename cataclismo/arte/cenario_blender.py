"""Modela no Blender todo o cenário e as peças das magias (cores pintadas nos vértices).

  python cenario_blender.py construcao|natureza|objetos|magias ../modelos/ [pasta_das_fotos]

As peças são escritas em coordenadas da Godot (y para cima, +z = lado de fora) e
convertidas ao criar a malha. Peças de construção ocupam uma célula de 1 metro.
"""
import sys, os, math
import numpy as np, bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from skimage.measure import marching_cubes

GRUPO, SAIDA = sys.argv[1], os.path.abspath(sys.argv[2])
FOTOS = sys.argv[3] if len(sys.argv) > 3 else ""
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
rng = np.random.default_rng(7)
def lin(c):
    c = np.array(c, float) / 255; return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def mix(a, b, t): return np.array(a, float) * (1 - t) + np.array(b, float) * t
mats = {}
def material(n):
    if n in mats: return mats[n]
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .9
    v = m.node_tree.nodes.new("ShaderNodeVertexColor"); v.layer_name = "cor"; m.node_tree.links.new(v.outputs["Color"], b.inputs["Base Color"])
    if n == "vidro": m.node_tree.links.new(v.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .7
    mats[n] = m; return m
prontas = []; VIRADAS = {}; CERTAS = {}

class Peca:
    def __init__(s, nome): s.nome = nome; s.V = []; s.C = []; s.F = []; s.M = []; s.S = []; s.UV = []; s.N = []; s.mats = []
    def add(s, V, F, cor, mat="pintado", liso=False, uv=None, nor=None, orienta=None):
        b = len(s.V); V = np.asarray(V, float)
        if orienta is not None:                              # garante as faces viradas para fora
            c = V.mean(0) if orienta is True else np.asarray(orienta, float); vol = 0.; cima = 0.
            for f in F:
                for k in range(1, len(f) - 1): n = np.cross(V[f[k]] - V[f[0]], V[f[k + 1]] - V[f[0]]); vol += (V[f[0]] - c) @ n; cima += n[1]
            if (vol if abs(vol) > 1e-6 else cima) < 0: F = [list(f)[::-1] for f in F]; VIRADAS[sys._getframe(1).f_code.co_name] = VIRADAS.get(sys._getframe(1).f_code.co_name, 0) + 1
            else: CERTAS[sys._getframe(1).f_code.co_name] = CERTAS.get(sys._getframe(1).f_code.co_name, 0) + 1
        cor = np.asarray(cor, float)
        if cor.ndim == 1: cor = np.tile(cor, (len(V), 1))
        if mat not in s.mats: s.mats.append(mat)
        s.V += V.tolist(); s.C += cor.tolist(); s.F += [[b + int(i) for i in f] for f in F]; s.M += [s.mats.index(mat)] * len(F); s.S += [liso] * len(F)
        s.UV += [tuple(u) for u in uv] if uv is not None else [(0, 0)] * len(V); s.N += [tuple(n) for n in nor] if nor is not None else [None] * len(V)
        return s
    # caixa chanfrada; tam = tamanho total; var = variação de cor
    def caixa(s, c, tam, cor, rot=None, ch=.02, torto=0., var=.08, mat="pintado"):
        t = np.array(tam, float) / 2; ch = min(ch, t.min() * .8); cor = np.array(cor, float) * (1 + rng.uniform(-var, var)); V, idx = [], {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    q = t * (sx, sy, sz) + rng.uniform(-torto, torto, 3)
                    for e in range(3):
                        p = q.copy()
                        for a in range(3):
                            if a != e: p[a] -= (sx, sy, sz)[a] * ch
                        idx[(sx, sy, sz, e)] = len(V); V.append(p)
        F = []
        for e in range(3):
            a, b = (e + 1) % 3, (e + 2) % 3
            for sg in (-1, 1):
                f = []
                for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    k = [0, 0, 0]; k[e] = sg; k[a] = u; k[b] = v; f.append(idx[(*k, e)])
                F.append(f if sg > 0 else f[::-1])
            for u in (-1, 1):
                for v in (-1, 1):       # chanfro da aresta paralela a e
                    f = []
                    for w, ax in ((-1, a), (1, a), (1, b), (-1, b)): k = [0, 0, 0]; k[e] = w; k[a] = u; k[b] = v; f.append(idx[(*k, ax)])
                    F.append(f if u * v < 0 else f[::-1])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1): f = [idx[(sx, sy, sz, e)] for e in range(3)]; F.append(f if sx * sy * sz > 0 else f[::-1])
        return s.add(pos(V, c, rot), F, cor, mat, orienta=True)
    # pedra encostada numa face: tronco de pirâmide de 10 triângulos
    def lasca(s, c, tam, cor, rot=None, ch=.03, var=.12, torto=.01):
        w, h, d = tam[0] / 2, tam[1] / 2, tam[2]; cor = np.array(cor, float) * (1 + rng.uniform(-var, var)); j = lambda: rng.uniform(-torto, torto)
        V = [(-w, -h, 0), (w, -h, 0), (w, h, 0), (-w, h, 0)] + [(x * (w - ch) + j(), y * (h - ch) + j(), d + j()) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        C = np.array([cor * .62] * 4 + [cor * 1.05] * 4)
        return s.add(pos(V, c, rot), [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], C, orienta=c)
    def tubo(s, pts, raios, cor, n=8, cor2=None, tampa=True, var=0., sulco=0.):
        pts = np.array(pts, float); raios = np.broadcast_to(raios, (len(pts),)); V, C, F = [], [], []; cor2 = cor if cor2 is None else cor2
        up = np.array((.13, .2, .97)); m = len(pts)
        for i in range(m):
            d = pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]; d = d / (np.linalg.norm(d) + 1e-9); a = np.cross(d, up); a /= np.linalg.norm(a) + 1e-9; b = np.cross(d, a)
            for k in range(n):
                t = k * math.tau / n; r = raios[i] * (1 + sulco * math.sin(t * 3 + i * .7)); V.append(pts[i] + (a * math.cos(t) + b * math.sin(t)) * r); C.append(mix(cor, cor2, i / (m - 1)) * (1 + rng.uniform(-var, var)))
        for i in range(m - 1):
            for k in range(n): a, b = i * n + k, i * n + (k + 1) % n; F.append((a, a + n, b + n, b))
        if tampa: F += [list(range(n)), list(range((m - 1) * n, m * n))[::-1]]
        return s.add(V, F, C, liso=True, orienta=True)
    def torno(s, perfil, cor, c=(0, 0, 0), n=14, rot=None, cor2=None, liso=True):
        V, C, F = [], [], []; m = len(perfil)
        for i, q in enumerate(perfil):
            for k in range(n): a = k * math.tau / n; V.append((q[0] * math.cos(a), q[1], q[0] * math.sin(a))); C.append(np.array(q[2] if len(q) > 2 else cor, float))
        for i in range(m - 1):
            for k in range(n): a, b = i * n + k, i * n + (k + 1) % n; F.append((a, a + n, b + n, b))
        return s.add(pos(V, c, rot), F, C, liso=liso, orienta=True)
    def massa(s, f, lo, hi, passo, cor, dec=.3, mat="pintado", liso=True):
        lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / passo).astype(int) + 1
        P = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * passo for i in range(3)], indexing="ij"), -1); V, F, _, _ = marching_cubes(f(P), 0.); V = V * passo + lo
        me = bpy.data.meshes.new("t"); me.from_pydata(V.tolist(), [], F[:, ::-1].tolist()); o = bpy.data.objects.new("t", me); cena.collection.objects.link(o)
        md = o.modifiers.new("d", "DECIMATE"); md.ratio = dec
        with bpy.context.temp_override(object=o, active_object=o): bpy.ops.object.modifier_apply(modifier="d")
        V = np.array([v.co[:] for v in o.data.vertices]); F = [list(p.vertices) for p in o.data.polygons]; bpy.data.objects.remove(o)
        return s.add(V, F, cor(V) if callable(cor) else cor, mat, liso, orienta=True)
    def fim(s, ao=.5, chao=False):
        V = [(x, -z, y) for x, y, z in s.V]; me = bpy.data.meshes.new(s.nome); me.from_pydata(V, [], s.F); me.update()
        for m in s.mats: me.materials.append(material(m))
        for p, mi, l in zip(me.polygons, s.M, s.S): p.material_index = mi; p.use_smooth = l
        uv = me.uv_layers.new(name="UVMap")
        for l in me.loops: uv.data[l.index].uv = s.UV[l.vertex_index]
        C = np.array(s.C); folha = np.zeros(len(V), bool)
        for f, mi in zip(s.F, s.M):
            if s.mats[mi].startswith("folhas") or s.mats[mi] == "vidro": folha[f] = True
        if ao > 0:
            tam = np.ptp(np.array(V), axis=0).max(); al = min(.35 * tam, 1.2); bvh = BVHTree.FromPolygons(V, s.F); D = rng.normal(size=(14, 3)); D /= np.linalg.norm(D, axis=1)[:, None]
            for i, v in enumerate(me.vertices):
                if folha[i]: continue
                liv = 0.
                for d in D:
                    d = Vector(d); d = d if d.dot(v.normal) > 0 else -d; h = bvh.ray_cast(v.co + v.normal * al * .02, d, al); liv += 1 if h[0] is None else (h[3] / al) ** .7
                    if chao and h[0] is None and d.z < 0: liv -= .5
                C[i] *= 1 - ao + ao * min(1, liv / 14 * 1.12)
        L = np.array([C[l.vertex_index] for l in me.loops]); ca = me.color_attributes.new("cor", "FLOAT_COLOR", "CORNER")
        L = np.concatenate([np.clip(np.where(folha[[l.vertex_index for l in me.loops]][:, None], L, lin(np.clip(L, 0, 255))), 0, 1), np.ones((len(L), 1))], 1); ca.data.foreach_set("color", L.ravel().astype(np.float32)); me.color_attributes.active_color = ca
        if any(n is not None for n in s.N):
            nv = [Vector((n[0], -n[2], n[1])).normalized() if n is not None else v.normal.copy() for n, v in zip(s.N, me.vertices)]; me.normals_split_custom_set([nv[l.vertex_index] for l in me.loops])
        o = bpy.data.objects.new(s.nome, me); cena.collection.objects.link(o); prontas.append(o); return o

def eul(x=0, y=0, z=0): return np.array(Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(x, 3, "X") @ Matrix.Rotation(z, 3, "Z"))
def pos(V, c, rot): V = np.array(V, float); return (V @ np.array(rot).T if rot is not None else V) + np.array(c, float)
LADOS = [eul(y=k * math.pi / 2) for k in range(4)]
# campos de distância
def L_(p): return np.sqrt((p ** 2).sum(-1))
def elip(P, c, r): q = (P - np.array(c)) / np.array(r); k0 = L_(q); return k0 * (k0 - 1) / np.maximum(L_(q / np.array(r)), 1e-6)
def cap(P, a, b, ra, rb): a, b = np.array(a, float), np.array(b, float); h = np.clip(((P - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1); return L_(P - a - h[..., None] * (b - a)) - (ra + (rb - ra) * h)
def uni(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def onda(P, f, s=0): x, y, z = P[..., 0] * f + s, P[..., 1] * f + s * 2, P[..., 2] * f - s; return (np.sin(x + 1.7 * np.sin(y * .8)) * np.cos(y + 1.3 * np.sin(z * .9)) + np.sin(z * 1.9 + x * 1.3) * np.cos(x * 1.7 - y) * .5) / 1.5

MAD, MADE, MADC = (112, 70, 40), (84, 50, 30), (156, 106, 62)
FERRO, OURO = (62, 62, 74), (226, 168, 66)
CINZA, MUSGO = (158, 156, 164), (104, 132, 62)

# ================================================================== construção
def construcao():
    def nucleo(p, cor, prof=.94, y0=-.5, y1=.5):
        n = 3; V, C, F = [], [], []            # parede de reboco com pintura à mão (mais escura embaixo, manchas)
        for sg in (1, -1):
            b = len(V)
            for i in range(n + 1):
                for k in range(n + 1): u, v = k / n, i / n; V.append(((u - .5) * sg, y0 + (y1 - y0) * v, sg * prof / 2)); C.append(np.array(cor) * (.99 + rng.uniform(-.025, .025)))
            for i in range(n):
                for k in range(n): a = b + i * (n + 1) + k; F.append((a, a + 1, a + n + 2, a + n + 1))
        p.add(V, F, C, orienta=True); h = (y1 - y0); m = (y0 + y1) / 2; e = np.array(cor) * .72
        for sx in (1, -1): p.add([(sx * .5, y0, -prof / 2), (sx * .5, y1, -prof / 2), (sx * .5, y1, prof / 2), (sx * .5, y0, prof / 2)], [(0, 1, 2, 3)[::sx]], e, orienta=(0, m, 0))
        for y, sg in ((y1, 1), (y0, -1)): p.add([(-.5, y, -prof / 2), (-.5, y, prof / 2), (.5, y, prof / 2), (.5, y, -prof / 2)], [(0, 1, 2, 3)[::sg]], e, orienta=(0, m, 0))
    def viga(p, c, tam, rot=None, cor=MAD): p.caixa(c, tam, cor, rot, .02, .008, .12)
    F_ = .47   # face de fora
    REB = {"a": (250, 236, 206), "b": (244, 214, 168), "c": (226, 232, 224)}; TEL = {"a": (196, 74, 46), "b": (74, 108, 146), "c": (168, 104, 58)}
    for q, reb in REB.items():
        def nova(n): p = Peca(n + "_" + q); nucleo(p, reb); return p
        def moldura(p, topo=False): viga(p, (-.5, 0, F_), (.15, 1., .14)); viga(p, (-.5, 0, -F_), (.13, 1., .1)); topo and viga(p, (0, .42, F_ + .02), (1.02, .17, .16))
        p = nova("parede0"); moldura(p); p.fim(.35)
        p = nova("parede1"); moldura(p); viga(p, (0, 0, F_), (.13, 1.24, .12), eul(z=-.72)); p.fim(.35)
        p = nova("parede2"); moldura(p)                      # reboco descascado com tijolos à mostra
        for r in range(4):
            for k in range(2 + (r in (1, 2))): p.lasca((-.02 + k * .2 - r * .04 - (r in (1, 2)) * .08 + (r % 2) * .1, -.3 + r * .105, F_ - .005), (.185, .092, .035), (186, 104, 78), ch=.012)
        p.fim(.35)
        p = nova("paredetopo"); moldura(p, True); p.fim(.35)
        p = nova("canto")
        for x in (-1, 1):
            for z in (-1, 1): viga(p, (x * .4, 0, z * .4), (.26, 1., .26), cor=MADE)
        for r in LADOS: p.caixa(pos([(0, .3, .5)], (0, 0, 0), r)[0], (.6, .12, .07), MADE, r, .015); [p.lasca(pos([(x, .3, .535)], (0, 0, 0), r)[0], (.05, .05, .03), FERRO, r, .01) for x in (-.4, .4)]
        p.fim(.35)
        p = nova("janela"); moldura(p); z = F_ + .03
        p.caixa((.03, 0, F_ - .02), (.54, .62, .07), (255, 196, 92), ch=.005, mat="vidro", var=0)
        for x in (-.25, .31): viga(p, (x, 0, z), (.09, .76, .13))
        viga(p, (.03, .37, z + .02), (.76, .11, .17)); viga(p, (.03, -.36, z + .04), (.8, .09, .22)); viga(p, (.03, 0, z - .01), (.035, .66, .06)); viga(p, (.03, .04, z - .01), (.52, .035, .06))
        for s in (-1, 1):                                    # venezianas abertas
            r = eul(y=-s * .35); c0 = np.array((.03 + s * .42, 0, z + .03)); p.caixa(c0, (.2, .68, .045), TEL[q], r, .012)
            for k in range(5): p.caixa(c0 + pos([(0, -.24 + k * .12, .03)], (0, 0, 0), r)[0], (.15, .06, .03), np.array(TEL[q]) * 1.15, r @ eul(x=.4), .008)
        viga(p, (.03, -.46, z + .13), (.66, .15, .2), cor=MADC)
        for k in range(9):                                   # floreira
            x = -.24 + k * .067; h = -.33 + rng.uniform(0, .07); c = [(226, 52, 70), (250, 196, 60), (240, 236, 240), (196, 84, 190)][k % 4]
            p.lasca((x, h - .05, z + .14 + rng.uniform(-.04, .06)), (.12, .1, .05), (74, 128, 46), eul(-.5, rng.uniform(-1, 1)), .03); p.caixa((x, h + .02, z + .16 + rng.uniform(-.05, .06)), (.065, .06, .065), c, eul(rng.uniform(0, 1), rng.uniform(0, 1)), .02)
        p.fim(.35)
        for lado, esq in (("E", 1), ("D", -1)):              # empena cortada na inclinação do telhado
            p = Peca("empena%s_%s" % (lado, q)); a, z = .5, .47; V = [(-a * esq, -a), (a * esq, -a), (a * esq, a)]; W = [(x, y, z) for x, y in V] + [(x, y, -z) for x, y in V]; c = np.array(reb, float)
            f = [(0, 1, 2), (5, 4, 3), (0, 2, 5, 3), (0, 3, 4, 1), (1, 4, 5, 2)]; p.add(W, f if esq > 0 else [k[::-1] for k in f], [c * .9, c * .92, c, c * .7, c * .7, c * .7], orienta=True); viga(p, (.09 * esq, -.09, F_ + .03), (1.42, .16, .16), eul(z=esq * math.pi / 4), MADE); viga(p, (.5 * esq, -.1, F_), (.14, .8, .12)); p.fim(.3)
        # ---- telhado: placa inclinada, x sobe a rampa
        cor = np.array(TEL[q], float)
        def telhas(p, larg=1., fileiras=3, nx=4):
            for k in range(3): p.caixa((-.5 + k * .5 if fileiras == 3 else (k - 1) * .25, -.06, 0), (.49 if fileiras == 3 else .25, .07, larg), MADE, ch=.01)
            for r in range(fileiras):
                x0 = -.78 + r * .5 if fileiras == 3 else -.45 + r * .4
                for k in range(nx + r % 2):
                    z = (k + .5 - (r % 2) * .5) / nx - .5; w = 1 / nx * .97
                    if z - w / 2 < -.5: z += w / 4; w /= 2
                    elif z + w / 2 > .5: z -= w / 4; w /= 2
                    c = cor * (rng.uniform(.82, 1.14)) + rng.uniform(-6, 6, 3); h = .13 + rng.uniform(-.008, .01); V, n = [], 5; pts = [(x0 + .6, -w / 2), (x0 + .6, w / 2)] + [(x0 + .09 - .09 * math.sin(t * math.pi / (n - 1)) , w / 2 * math.cos(t * math.pi / (n - 1))) for t in range(n)]
                    for x, zz in pts: V.append((x, h - (x - x0) * .16, z + zz))
                    m = len(V); V += [(x, y - .05, zz) for x, y, zz in V]; p.add(V, [list(range(m))] + [(a, m + a, m + (a + 1) % m, (a + 1) % m) for a in range(1, m)], [c * (1.08 if x < x0 + .2 else .8) for x, _ in pts] + [c * .55] * m, orienta=True)
        p = Peca("telha_" + q); telhas(p); p.fim(.3)
        p = Peca("telhabeira_" + q); telhas(p); viga(p, (0, -.05, .47), (1.56, .24, .12), cor=MADE); viga(p, (-.72, -.12, 0), (.1, .12, 1.), cor=MADE); p.fim(.3)
        p = Peca("telhameia_" + q); telhas(p, fileiras=2); p.fim(.3)
        p = Peca("cumeeira_" + q)
        for k in range(3):
            z = -.34 + k * .34; V, C = [], []; c = cor * rng.uniform(.8, .95)
            for zz, rr in ((-.2, .17), (.16, .2), (.18, .2), (.18, .14)):
                for i in range(7): a = math.pi * i / 6; V.append((math.cos(a) * rr * 1.15, math.sin(a) * rr - .1, z + zz)); C.append(c * (1.05 if zz > 0 else .8))
            p.add(V, [(i * 7 + a, i * 7 + a + 7, i * 7 + a + 8, i * 7 + a + 1)[::-1] for i in range(3) for a in range(6)], C, liso=True, orienta=(0, -.3, z))
        p.caixa((0, -.12, 0), (.16, .16, 1.), MADE); p.fim(.3)
    REB_P = REB["a"]
    for nome, y in (("portabaixo", 0), ("portacima", 1)):
        p = Peca(nome); p.caixa((0, 0, -.08), (1., 1., .76), np.array(REB_P) * .7, ch=.004, var=0); z = .36
        for k in range(5): p.caixa((-.32 + k * .16, 0 if y == 0 else -.08, z), (.15, 1. if y == 0 else .84, .09), (134, 84, 46), ch=.015, var=.14)
        for x in (-.46, .46): viga(p, (x, 0, z + .08), (.14, 1., .22), cor=MADE)
        if y == 0:
            p.caixa((0, .22, z + .055), (.74, .09, .03), FERRO, ch=.01); p.torno([(.0, .07), (.05, .06), (.05, -.01), (.0, -.02)], OURO, (.27, .42, z + .1), 10, eul(x=math.pi / 2)); p.caixa((0, -.46, z + .28), (1., .16, .5), CINZA, ch=.03)
        else:
            viga(p, (0, .4, z + .12), (1.06, .2, .3), cor=MADE); p.caixa((0, -.2, z + .055), (.74, .09, .03), FERRO, ch=.01)
            for s in (-1, 1): p.tubo([(s * .4, .3, z + .1), (s * .4, .26, z + .3), (s * .4, .12, z + .4)], .02, FERRO, 6)
            p.caixa((-.4, .06, z + .4), (.13, .17, .13), (255, 200, 96), ch=.02, mat="vidro", var=0); p.caixa((-.4, .17, z + .4), (.19, .05, .19), FERRO)
        p.fim(.35)
    # ---- pedra: núcleo de argamassa com pedras encaixadas nas quatro faces
    def alvenaria(p, linhas, cor, y0=-.5, y1=.5, prof=.035, tapa=True, musgo=0., nx=2, m=.45):
        p.caixa((0, (y0 + y1) / 2, 0), (m * 2, y1 - y0, m * 2), np.array(cor) * .5, ch=.002, var=0); hh = (y1 - y0) / linhas
        for f, r in enumerate(LADOS):
            for l in range(linhas):
                if (l + f) % 2 == 0: cs = [(-.5, -.02), (-.02, .5)] if nx == 2 else [(-.5, -.17), (-.17, .17), (.17, .5)]
                else: cs = [(-.5, -.22), (-.22, .24), (.24, .5)]
                j = 0. if l == 0 else rng.uniform(-.02, .02)
                for a, b in cs:
                    c = mix(cor, MUSGO, .55) if rng.random() < musgo else np.array(cor); p.lasca(pos([((a + b) / 2, y0 + hh * (l + .5), m)], (0, 0, 0), r)[0], (b - a - .022, hh - .022, .05 + prof * rng.random()), c, r, .035, .13, .008)
        if tapa: p.caixa((0, y1 - .03, 0), (.98, .06, .98), np.array(cor) * .92, ch=.02)
    for k in range(3): p = Peca("base%d" % k); alvenaria(p, 3, (142, 136, 138), musgo=.3, nx=3); p.fim(.35)
    for k in range(4): p = Peca("pedra%d" % k); alvenaria(p, 2, (176, 172, 172) if k < 3 else (156, 150, 152), musgo=(0, .06, .15, .5)[k]); p.fim(.35)
    p = Peca("faixa"); alvenaria(p, 2, (196, 188, 180), prof=.01); p.caixa((0, .3, 0), (1.16, .16, 1.16), (206, 198, 188), ch=.04); p.caixa((0, .14, 0), (1.08, .1, 1.08), (186, 178, 170), ch=.03); p.fim(.35)
    p = Peca("ameia"); alvenaria(p, 2, (176, 172, 172), y1=.34); p.caixa((0, .4, 0), (1.1, .15, 1.1), (204, 198, 192), ch=.05); p.fim(.35)
    p = Peca("piso")
    for k in range(5): p.caixa((-.4 + k * .2, .42, 0), (.19, .12, 1.), MADC, ch=.015, var=.16)
    for z in (-.3, .3): p.caixa((0, .28, z), (1., .18, .16), MADE)
    p.fim(.35)
    for t in ("chamine", "chaminetopo"):
        p = Peca(t); alvenaria(p, 5, (178, 98, 78), y1=.5 if t == "chamine" else .3, prof=.012, m=.36)
        if t != "chamine": p.caixa((0, .36, 0), (1., .14, 1.), (170, 164, 164), ch=.03); [p.torno([(.13, .42), (.15, .46), (.12, .5), (.13, .74), (.16, .76), (.1, .78), (.09, .5)], (190, 104, 74), (x, 0, 0), 12) for x in (-.2, .2)]
        p.fim(.35)
    # hera que sobe pelas pedras
    for k in range(2):
        p = Peca("hera%d" % k); pts = [(-.3 + .5 * k, -.55, .54)]
        for i in range(9): q = pts[-1]; pts.append((q[0] + rng.uniform(-.13, .13), q[1] + .14, .54 + rng.uniform(0, .02)))
        p.tubo(pts, np.linspace(.03, .008, len(pts)), (96, 70, 44), 5)
        for i in range(70):
            b = pts[rng.integers(0, len(pts))]; c = np.array(b) + (rng.uniform(-.32, .32) * (1 - (b[1] + .5) * .4), rng.uniform(-.1, .1), rng.uniform(.01, .08)); t = rng.uniform(.07, .12); r = eul(rng.uniform(-.5, .3), rng.uniform(-.6, .6), rng.uniform(-1, 1)); v = rng.uniform(.75, 1.25)
            p.add(pos([(0, -t, 0), (t * .8, -t * .1, .01), (t * .45, t * .8, -.02), (0, t * .5, .03), (-t * .45, t * .8, -.02), (-t * .8, -t * .1, .01)], c, r), [(0, 1, 3), (1, 2, 3), (0, 3, 5), (3, 4, 5)], np.array((66, 122, 44)) * v)
        p.fim(0)
    # bandeira com mastro
    p = Peca("bandeira"); p.tubo([(0, -.5, 0), (0, 1.8, 0), (0, 4.2, 0)], [.07, .055, .045], MAD, 8); p.torno([(0, 4.42), (.09, 4.32), (.09, 4.24), (.04, 4.18)], OURO); V, F, C = [], [], []; nx, ny = 16, 8
    for lado in (1, -1):
        b = len(V)
        for i in range(ny + 1):
            for k in range(nx + 1):
                u, v = k / nx, i / ny; x = .05 + u * 2.1 * (1 - .22 * (1 - abs(2 * v - 1)) * (u > .8) * (u - .8) * 5); V.append((x, 4.05 - v * 1.25 - .1 * u, .16 * u * math.sin(u * 7 + v) + lado * .012)); d = math.hypot((u - .42) * 1.7, v - .5); C.append((232, 176, 70) if .16 < d < .27 or v < .08 or v > .92 or d < .08 else (156, 30, 42))
        for i in range(ny):
            for k in range(nx): a = b + i * (nx + 1) + k; F.append((a, a + nx + 1, a + nx + 2, a + 1)[::lado])
    p.add(V, F, C, liso=False); p.fim(.2)

# ================================================================== natureza
def natureza():
    def cartao(acc, p, nor, t, luz):
        f = nor + rng.normal(size=3) * .4; f /= np.linalg.norm(f); a = np.cross(f, (.31, .9, .17)); a /= np.linalg.norm(a); b = np.cross(f, a); w = rng.random() * math.tau; x = (a * math.cos(w) + b * math.sin(w)) * t; y = (b * math.cos(w) - a * math.sin(w)) * t; n = len(acc[0])
        for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)): acc[0].append(p + x * u + y * v); acc[2].append((luz, 0, 0)); acc[3].append((u * .5 + .5, v * .5 + .5)); acc[4].append(nor)
        acc[1].append((n, n + 1, n + 2, n + 3))
    def bola(acc, c, r, dens, centro, y0, y1, t=(.4, .6), ach=.8):
        for _ in range(int(dens * r * r)):
            d = rng.normal(size=3); d /= np.linalg.norm(d); p = np.array(c) + d * r * rng.uniform(.75, 1.05) * (1, ach, 1); g = p - centro; g /= np.linalg.norm(g) + 1e-6; n = d + g * .8; n /= np.linalg.norm(n); cartao(acc, p, n, rng.uniform(*t), np.clip((p[1] - y0) / (y1 - y0) * .75 + .25 * (d[1] * .5 + .5), 0, 1))
    def tronco(p, ramos, casca, casca2, raizes=5, r0=.34, passo=.07, dec=.3, listras=False):
        R = []
        for k in range(raizes): a = k * math.tau / raizes + rng.uniform(-.3, .3); R.append(((math.cos(a) * r0 * .4, .45, math.sin(a) * r0 * .4), (math.cos(a) * r0 * 2.4, -.12, math.sin(a) * r0 * 2.4), r0 * .42, .05))
        def f(P):
            d = None
            for a, b, ra, rb in ramos + R: e = cap(P, a, b, ra, rb); d = e if d is None else uni(d, e, .16)
            an = np.arctan2(P[..., 2], P[..., 0]); return d + .022 * np.sin(an * 9 + P[..., 1] * 1.6 + 2 * np.sin(P[..., 1] * 2.2)) * np.clip(-d * 8 + 1, 0, 1)
        T = np.array([q for r in ramos + R for q in (r[0], r[1])]); lo, hi = T.min(0) - .45, T.max(0) + .45; lo[1] = -.3
        def cor(V):
            an = np.arctan2(V[:, 2], V[:, 0]); t = .5 + .5 * np.sin(an * 9 + V[:, 1] * 1.6 + 2 * np.sin(V[:, 1] * 2.2)); c = np.array(casca) * (1 - t[:, None]) + np.array(casca2) * t[:, None]
            if listras: m = np.sin(V[:, 1] * 11 + np.sin(an * 2) * 1.4) > .78; c[m] = (70, 62, 62)
            g = np.clip(1 - V[:, 1] / .7, 0, 1)[:, None] * .5; return c * (1 - g) + np.array(MUSGO) * g
        p.massa(f, lo, hi, passo, cor, dec)
    def folhas(p, acc, mat): p.add(acc[0], acc[1], acc[2], mat, True, acc[3], acc[4])
    def galhos(alt, n, abre, sub=2, r0=.3, torto=.25):
        ramos, pontas = [], []; a = np.array((0., -.1, 0.)); r = r0; eixo = [a]
        for k in range(4): b = np.array((rng.uniform(-torto, torto) * (k > 0) * .8, alt * (k + 1) / 4, rng.uniform(-torto, torto) * (k > 0) * .8)); ramos.append((a, b, r, r * .8)); a = b; r *= .78; eixo.append(b)
        pontas.append((a + (0, .75, 0), 1.15)); ramos.append((a, a + np.array((.05, .6, 0)), r, .05))
        for k in range(n):
            t = k * 2.4 + rng.uniform(-.3, .3); h = alt * rng.uniform(.62, .98); o = np.array([np.interp(h, [e[1] for e in eixo], [e[i] for e in eixo]) for i in range(3)]); l = abre * rng.uniform(.8, 1.15); d = np.array((math.cos(t), rng.uniform(.25, .7), math.sin(t))); m = o + d * l * .5; f = o + d * l + (0, .3, 0)
            ramos += [(o, m, r0 * .42, r0 * .28), (m, f, r0 * .28, .05)]; pontas.append((f, rng.uniform(.85, 1.15)))
            for q in range(sub): t2 = t + (q * 2 - 1) * .8; e = m + np.array((math.cos(t2), rng.uniform(.2, .8), math.sin(t2))) * l * .5; ramos.append((m, e, r0 * .2, .035)); pontas.append((e, rng.uniform(.65, .9)))
        return ramos, pontas
    def nova(nome, alt, n, abre, casca, casca2, mat, r0=.3, listras=False, dens=62, raizes=5, esc=1., t=(.36, .56)):
        p = Peca(nome); ramos, pts = galhos(alt, n, abre, r0=r0); tronco(p, ramos, casca, casca2, raizes, r0, listras=listras); acc = ([], [], [], [], []); Y = [q[0][1] for q in pts]; c = np.array((0, np.mean(Y) - .3, 0))
        for q, r in pts: bola(acc, q, r * esc, dens, c, min(Y) - .8, max(Y) + .9, t)
        folhas(p, acc, mat); p.fim(.45)
    for k in range(3): nova("carvalho%d" % k, (2.9, 3.2, 2.6)[k], (6, 7, 6)[k], (1.65, 1.5, 1.95)[k], (104, 74, 50), (146, 108, 74), ("folhas_verde", "folhas_lima", "folhas_verde")[k])
    nova("cerejeira", 2.5, 6, 1.7, (92, 60, 58), (128, 86, 78), "folhas_rosa", .26, dens=58)
    nova("outono", 3., 6, 1.5, (98, 66, 44), (136, 96, 62), "folhas_ouro", .28)
    nova("betula", 3.9, 6, 1.05, (222, 218, 210), (240, 238, 232), "folhas_lima", .19, True, 60, 4, .85)
    for v in range(2):
        p = Peca("pinheiro%d" % v); H = (7.4, 6.2)[v]; tronco(p, [((0, -.1, 0), (.05, H * .5, .03), .27, .16), ((.05, H * .5, .03), (0, H, 0), .16, .02)], (96, 62, 42), (132, 90, 60), 5, .27); acc = ([], [], [], [], []); an = (9, 7)[v]
        for a in range(an):                                   # andares de galhos caídos
            y = 1.35 + a * (H - 1.9) / an; r = (2.05, 1.85)[v] * (1 - a / (an + .6)) ** .85; ng = int(7 + 5 * r)
            for g in range(ng):
                t = g * math.tau / ng + a * .7 + rng.uniform(-.12, .12); d = np.array((math.cos(t), 0, math.sin(t))); l = r * rng.uniform(.85, 1.12)
                for s in range(max(2, int(l / .24))):
                    q = (s + .7) / max(2, int(l / .24)); pt = d * l * q + (0, y + .55 * (1 - q) - .28 * q * q * r, 0); w = .5 * (1.12 - q * .55); lt = np.array((-d[2], 0, d[0])); n = np.array((0, .85, 0)) + d * .55
                    for sg in (-1, 1): cartao(acc, pt + lt * sg * w * .3 * q, (n + lt * sg * .4) / np.linalg.norm(n + lt * sg * .4), rng.uniform(.25, .36) * (1.15 - .3 * q), np.clip(q * .8 + rng.uniform(-.1, .2), 0, 1))
        for k in range(14): cartao(acc, np.array((0, H - .1 - k * .06, 0)) + rng.normal(size=3) * .04 * k * .3, np.array((rng.normal(), .8, rng.normal())) / 1.6, .16 + k * .01, .9)
        folhas(p, acc, "folhas_pinho"); p.fim(.45)
    for v in range(3):
        p = Peca("arbusto%d" % v); acc = ([], [], [], [], [])
        for k in range((5, 4, 6)[v]): a = k * 2.4; r = rng.uniform(.38, .6); bola(acc, (math.cos(a) * .5 * (k > 0), r * .75, math.sin(a) * .5 * (k > 0)), r, 85, np.array((0, 0, 0)), 0, 1.15, (.19, .28))
        folhas(p, acc, ("folhas_verde", "folhas_lima", "folhas_verde")[v])
        for k in range(26 if v != 1 else 0): d = rng.normal(size=3); d[1] = abs(d[1]); d /= np.linalg.norm(d); p.caixa(d * (.85, .85, .85) + (0, .12, 0), (.075,) * 3, (216, 44, 60) if v == 0 else (238, 220, 240), eul(rng.random(), rng.random()), .02)
        p.fim(0)
    for v in range(4):                                       # pedras com lascas e musgo em cima
        p = Peca("pedra%d" % v); E = [(1, .75, .85), (1.2, .6, .9), (.8, 1.1, .8), (1, .8, 1)][v]; pl = rng.normal(size=(13, 3)); pl /= np.linalg.norm(pl, axis=1)[:, None]; di = rng.uniform(.68, .95, 13)
        f = lambda P: np.maximum(L_(P / E) - 1, ((P / E) @ pl.T - di).max(-1)) + .035 * onda(P, 4, v) + .012 * onda(P, 13, v)
        def cor(V): n = V / np.linalg.norm(V, axis=1)[:, None]; m = np.clip((n[:, 1] - .45 + .3 * onda(V, 5, v)) * 4, 0, 1)[:, None]; return (np.array((146, 142, 146)) * (1 + .13 * onda(V, 3, 9)[:, None])) * (1 - m) + np.array(MUSGO) * m
        p.massa(f, (-1.4,) * 3, (1.4,) * 3, .075, cor, .22, liso=False); p.fim(.4)
    p = Peca("toco"); tronco(p, [((0, -.1, 0), (0, .62, 0), .36, .34)], (104, 74, 50), (146, 108, 74), 6, .36, .05); p.torno([(.36, .6, (150, 104, 66)), (.37, .985, (150, 104, 66)), (.33, .99, (226, 182, 122)), (.2, .995, (196, 148, 92)), (.12, 1., (230, 190, 130)), (.0, 1., (190, 140, 88))], MAD, n=20); p.fim()
    p = Peca("tronco_caido"); p.tubo([(-1.5, .3, .02), (-.7, .34, -.05), (.2, .31, .03), (1.5, .33, 0)], [.36, .32, .31, .29], (112, 80, 54), 14, var=.1, sulco=.05); p.tubo([(.2, .4, 0), (.4, .85, .25), (.45, 1.1, .3)], [.11, .08, .05], (112, 80, 54), 7)
    for k in range(9): x = rng.uniform(-1.2, 1.2); z = rng.uniform(-.2, .2); p.caixa((x, .6, z), (.4, .08, .26), MUSGO, eul(z * 1.6, rng.random() * 3), .035)
    p.fim()
    def cogu(p, x, z, h, r, cor): p.tubo([(x, -.03, z), (x + .02, h * .5, z), (x, h, z)], [r * .42, r * .27, r * .3], (240, 228, 206), 9); p.torno([(r * .2, h - r * .08, (230, 206, 176)), (r, h - r * .02, np.array(cor) * .8), (r * .98, h + r * .15), (r * .75, h + r * .5), (r * .4, h + r * .72), (0, h + r * .8)], cor, (x, 0, z), 14); [p.caixa((x + math.cos(a) * r * .62, h + r * .56, z + math.sin(a) * r * .62), (r * .24,) * 3, (250, 244, 232), eul(a), .02) for a in (0, 1.4, 2.6, 4, 5.2)]
    p = Peca("cogumelos"); cogu(p, 0, 0, .34, .2, (212, 48, 42)); cogu(p, .25, .12, .2, .13, (212, 48, 42)); cogu(p, -.16, .2, .15, .1, (226, 120, 48)); p.fim()
    # flores: caule e pétalas modeladas
    for v, (pet, mi) in enumerate([((226, 40, 44), (40, 24, 30)), ((92, 110, 236), (250, 214, 80)), ((250, 248, 242), (250, 190, 40)), ((250, 186, 50), (150, 80, 30))]):
        p = Peca("flor%d" % v); H = (.62, .5, .56, .7)[v]
        for q, (ox, oz, h) in enumerate([(0, 0, H), (.13, .08, H * .78), (-.08, .13, H * .66)]):
            p.tubo([(ox * .4, 0, oz * .4), (ox * .8, h * .5, oz * .8), (ox, h, oz)], [.011, .009, .008], (78, 134, 48), 4, tampa=False); n = (5, 6, 9, 6)[v]; l = (.1, .075, .095, .085)[v]
            for k in range(n):
                a = k * math.tau / n; d = np.array((math.cos(a), 0, math.sin(a))); t = np.array((-d[2], 0, d[0])) * l * (2.6 / n + .18); up = np.array((0, (.55, .2, .1, .7)[v] * l, 0)); c = np.array((ox, h, oz)); V = [c, c + d * l * .55 + t + up, c + d * l * 1.05 + up * 1.2, c + d * l * .55 - t + up]; p.add(V, [(0, 1, 2, 3)], [np.array(pet) * .6, np.array(pet), np.array(pet) * 1.08, np.array(pet)]); p.add(V, [(3, 2, 1, 0)], np.array(pet) * .8)
            p.torno([(.024, h - .005), (.022, h + .018), (0, h + .026)], mi, (ox, 0, oz), 6)
        for k in range(3): a = k * 2.1; d = np.array((math.cos(a), 0, math.sin(a))); t = np.array((-d[2], 0, d[0])) * .03; V = [(0, 0, 0), d * .11 + (0, .15, 0) + t, d * .2 + (0, .2, 0), d * .11 + (0, .15, 0) - t]; p.add(V, [(0, 1, 2, 3), (3, 2, 1, 0)], (84, 146, 50))
        p.fim(0)
    p = Peca("samambaia")
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-.2, .2); d = np.array((math.cos(a), 0, math.sin(a))); t = np.array((-d[2], 0, d[0])); l = rng.uniform(.6, .85)
        for s in range(9):
            q = s / 9; c = d * l * q + (0, .55 * math.sin(q * 2.3) * l, 0); w = .17 * (1 - q) + .02
            for sg in (-1, 1): V = [c - d * .02, c + t * sg * w + d * .06 + (0, .02, 0), c + d * .12 + (0, .03, 0)]; p.add(V, [(0, 1, 2), (2, 1, 0)], np.array((70, 132, 50)) * (.75 + .5 * q))
    p.fim(0)
    # montanhas do horizonte: cristas, rocha e neve
    for v in range(3):
        p = Peca("montanha%d" % v); n = 60; g = np.linspace(-1, 1, n); X, Z = np.meshgrid(g, g); R = np.hypot(X, Z); A = np.arctan2(Z, X); P3 = np.stack([X, Z * 0 + v, Z], -1)
        cr = 1 - np.abs(np.sin(A * (3 + v) / 2 + 1.5 * R + v + .5 * onda(P3, 5, v))); H = np.clip(1 - R, 0, 1) ** 1.15 * (.72 + .38 * cr) + .06 * onda(P3, 9, v) * (1 - R) * 1. + .03 * np.abs(onda(P3, 21, v)) * (R < .95); H = np.where(R < 1, H, -.06); pc = np.array((.3, 0, -.2)); R2 = np.hypot(X - .38, Z + .3) * 1.7; H = np.maximum(H, np.clip(1 - R2, 0, 1) ** 1.1 * .62 * (.8 + .3 * cr)); H[R >= 1] = -.06
        gy, gx = np.gradient(H, 2 / (n - 1)); inc = np.hypot(gx, gy); V = np.stack([X, H, Z], -1).reshape(-1, 3); h = H.ravel(); s = inc.ravel(); r_ = .5 + .5 * onda(V, 14, 3); C = np.outer(1 + .2 * (r_ - .5), (122, 122, 138)); ne = np.clip((h - .5 - .1 * r_) * 9 - (s - 1.3) * 1.2, 0, 1)[:, None]; ve = np.clip((.3 - h + .12 * r_) * 6, 0, 1)[:, None]; C = C * (1 - ve) + np.array((84, 128, 66)) * ve; C = C * (1 - ne) + np.array((242, 246, 255)) * ne
        p.add(V, [(i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1, i * n + k + 1) for i in range(n - 1) for k in range(n - 1) if min(R[i, k], R[i + 1, k + 1], R[i, k + 1], R[i + 1, k]) < 1], C, liso=False, orienta=(0, -1, 0)); p.fim(0)

# ================================================================== objetos do vilarejo
def objetos():
    p = Peca("barril"); N = 14
    for k in range(N):
        a = k * math.tau / N; r = eul(y=a)
        for y, h, i in ((-.24, .5, .09), (.24, .5, -.09)): p.caixa(pos([(0, y, .335)], (0, 0, 0), r)[0], (.165, h, .06), MADC, r @ eul(x=i * 1.3), .012, .0, .1)
    for y, q in ((-.36, .365), (-.13, .4), (.13, .4), (.36, .365)): p.torno([(q - .02, y - .03), (q + .015, y - .025), (q + .015, y + .025), (q - .02, y + .03)], FERRO, n=18)
    for y in (-.42, .42): p.torno([(0, y + .01), (.32, y + .01), (.32, y - .01), (0, y - .01)], MAD, n=14, liso=False)
    p.fim()
    p = Peca("caixote")
    for r in LADOS:
        for k in range(4): p.caixa(pos([(0, -.33 + k * .22, .41)], (0, 0, 0), r)[0], (.84, .2, .05), MADC, r, .012, .004, .14)
        for x in (-.4, .4): p.caixa(pos([(x, 0, .45)], (0, 0, 0), r)[0], (.12, .92, .06), MAD, r, .015)
        p.caixa(pos([(0, 0, .45)], (0, 0, 0), r)[0], (.1, 1.0, .045), MAD, r @ eul(z=.72), .012)
    for k in range(4): p.caixa((-.33 + k * .22, .42, 0), (.2, .06, .86), MADC, ch=.012, var=.14); p.caixa((-.33 + k * .22, -.42, 0), (.2, .06, .86), MAD)
    p.fim()
    p = Peca("cerca")
    for z in (-1, 0): p.caixa((0, 0, z), (.17, 1.4, .17), (150, 110, 74), eul(rng.uniform(-.05, .05), 0, rng.uniform(-.05, .05)), .03, .01); p.caixa((0, .72, z), (.13, .08, .13), (170, 128, 88), ch=.04)
    for y in (-.08, .32): p.caixa((.11, y, 0), (.055, .15, 2.08), (166, 124, 84), eul(rng.uniform(-.03, .03)), .02, .012); [p.caixa((.145, y, z), (.03, .04, .04), FERRO) for z in (-1, 0)]
    p.fim()
    p = Peca("poco")
    for l in range(4):
        for k in range(12): a = (k + (l % 2) * .5) * math.tau / 12; r = eul(y=a); p.caixa(pos([(0, .12 + l * .22, .88)], (0, 0, 0), r)[0], (.46, .21, .26), (166, 162, 166) if rng.random() > .25 else mix(CINZA, MUSGO, .5), r, .035, .012, .14)
    for k in range(12): a = k * math.tau / 12; r = eul(y=a); p.caixa(pos([(0, .97, .9)], (0, 0, 0), r)[0], (.5, .11, .36), (194, 188, 184), r, .03, .008)
    p.torno([(0, .5), (.8, .5)], (52, 116, 150), n=16)
    for x in (-.86, .86): p.caixa((x, 1.7, 0), (.15, 1.7, .15), MAD, ch=.02)
    p.tubo([(-.95, 2.02, 0), (1.1, 2.02, 0)], .07, MADC, 9); p.tubo([(1.1, 2.02, 0), (1.12, 1.8, .1), (1.3, 1.8, .1)], .03, FERRO, 6); p.tubo([(0, 2., .07), (0, 1.42, .07)], .02, (206, 176, 120), 5); p.torno([(0, 1.12), (.13, 1.12), (.17, 1.42), (.15, 1.42), (.12, 1.16)], MADC, (0, 0, .07), 10)
    for s in (-1, 1):
        r = eul(x=s * .72); p.caixa((0, 2.72, s * .38), (2.3, .05, 1.08), MADE, r)
        for l in range(3):
            for k in range(8): p.caixa(np.array((-1.0 + k * .286 + (l % 2) * .06, 2.45 + l * .235, s * (.74 - l * .27))), (.27, .045, .4), (196, 74, 46), r, .015, .006, .15)
    p.fim()
    p = Peca("lampiao"); p.torno([(.17, -.05), (.17, .12), (.1, .2), (.07, .3), (.055, 1.4), (.05, 2.7), (.07, 2.74), (.0, 2.8)], FERRO, n=10); p.tubo([(0, 2.55, 0), (.2, 2.82, 0), (.45, 2.84, 0), (.55, 2.7, 0)], .028, FERRO, 7); p.caixa((.55, 2.45, 0), (.17, .26, .17), (255, 204, 104), ch=.02, mat="vidro", var=0); p.torno([(.17, 2.6), (.1, 2.68), (.03, 2.74), (0, 2.76)], FERRO, (.55, 0, 0), 4); p.caixa((.55, 2.3, 0), (.22, .05, .22), FERRO)
    for x in (-1, 1):
        for z in (-1, 1): p.caixa((.55 + x * .09, 2.45, z * .09), (.025, .28, .025), FERRO)
    p.fim()
    p = Peca("carroca")
    for k in range(5): p.caixa((0, .78, -.44 + k * .22), (2., .07, .21), MADC, ch=.012, var=.14)
    for z in (-.56, .56):
        for y in (.95, 1.16): p.caixa((0, y, z), (2.05, .18, .05), MAD, eul(x=.12 * np.sign(z)), .012)
        for x in (-.9, 0, .9): p.caixa((x, 1.02, z * 1.06), (.08, .56, .06), MADE)
        p.caixa((1.65, .74, z * .75), (1.4, .09, .08), MAD)
        R, zz = .55, z * 1.35                                     # rodas raiadas
        for k in range(12): a = k * math.tau / 12; p.caixa((math.cos(a) * R - .15, .5 + math.sin(a) * R, zz), (.1, .3, .09), MADE, eul(z=a), .015); 
        for k in range(8): a = k * math.tau / 8; p.caixa((math.cos(a) * .28 - .15, .5 + math.sin(a) * .28, zz), (.5, .05, .05), MADC, eul(z=a), .01)
        p.torno([(0, -.1), (.1, -.09), (.1, .09), (0, .1)], FERRO, (-.15, .5, zz), 10, eul(x=math.pi / 2))
    p.caixa((-1., 1.03, 0), (.06, .42, 1.1), MAD)
    f = lambda P: elip(P, (-.05, 1.02, 0), (.92, .5, .5)) + .05 * onda(P, 8) + .025 * onda(P, 23); p.massa(f, (-1.2, .8, -.7), (1.1, 1.8, .7), .06, lambda V: np.outer(1 + .16 * onda(V, 17, 4), (232, 190, 92)), .4, liso=False); p.fim()
    p = Peca("feno"); f = lambda P: np.maximum(np.hypot(P[..., 1], P[..., 2]) - .62, np.abs(P[..., 0]) - .55) + .02 * onda(P, 14) + .012 * onda(P, 34); p.massa(f, (-.75,) * 3, (.75,) * 3, .05, lambda V: np.outer(1 + .16 * np.sin(np.arctan2(V[:, 1], V[:, 2]) * 2 + np.hypot(V[:, 1], V[:, 2]) * 26) * .8, (228, 184, 88)), .35, liso=False); [p.torno([(.635, x - .025), (.65, x), (.635, x + .025)], (150, 100, 56), n=22, rot=eul(z=math.pi / 2)) for x in (-.27, .27)]; p.fim()
    p = Peca("placa"); p.caixa((0, .8, 0), (.13, 1.8, .13), MAD, ch=.025)
    for y, s, w in ((1.42, 1, .8), (1.1, -1, .66)): p.caixa((s * .22, y, .09), (w, .24, .06), MADC, eul(z=.04 * s), .02); p.caixa((s * (.22 + w / 2), y + .015, .09), (.17, .17, .058), MADC, eul(z=math.pi / 4 + .04 * s), .015); [p.caixa((s * .22 + x, y, .125), (.1, .03, .01), MADE) for x in (-.2, -.05, .1)]
    p.fim()
    p = Peca("banca")                                          # banca de feira com toldo listrado
    for x in (-1.1, 1.1):
        for z, h in ((-.55, 2.5), (.55, 2.15)): p.caixa((x, h / 2, z), (.1, h, .1), MAD)
    for k in range(5): p.caixa((0, .9, -.3 + k * .17), (2.3, .06, .16), MADC)
    for k in range(9): p.caixa((-1. + k * .25, .5, .5), (.24, .76, .04), MAD, ch=.01, var=.14)
    for k in range(10):
        x0, x1 = -1.3 + k * .26, -1.04 + k * .26; c = (206, 50, 48) if k % 2 else (246, 236, 214); Y = [(2.62, -.72), (2.5, -.1), (2.3, .5), (2.16, .86), (1.92, .9)]; V = [(x, y + .02 * math.sin(i * 2 + k), z) for i, (y, z) in enumerate(Y) for x in (x0, x1)]; V[-1] = (x1, 1.96, .9); V.append(((x0 + x1) / 2, 1.8, .9)); fs = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(4)] + [(8, 10, 9)]; p.add(V, fs, c); p.add(np.array(V) - (0, .02, .01), [f[::-1] for f in fs], np.array(c) * .7)
    for k, (x, c) in enumerate(((-.75, (212, 52, 46)), (0, (240, 150, 40)), (.75, (120, 170, 60)))):
        p.caixa((x, 1., .05), (.6, .14, .6), MAD); [p.torno([(0, -.07), (.055, -.04), (.07, .01), (.045, .06), (0, .05)], c, (x - .2 + (i % 4) * .133, 1.1 + .05 * (i % 3 == 0), -.12 + (i // 4) * .14), 8) for i in range(12)]
    p.fim()
    p = Peca("fonte"); PC = (186, 180, 178)                    # chafariz da praça
    p.torno([(2.0, -.3), (2.0, .5), (2.12, .54), (2.12, .7), (1.78, .7), (1.74, .5), (1.74, .1)], PC, n=8, liso=False); p.torno([(1.76, .52, (70, 150, 190)), (1., .53, (120, 200, 224)), (.3, .52, (170, 226, 240))], PC, n=24)
    p.torno([(.42, .1), (.36, .4), (.22, .6), (.18, 1.1), (.28, 1.25), (.85, 1.42), (.92, 1.56), (.82, 1.56), (.7, 1.48)], PC, n=16); p.torno([(.8, 1.52, (110, 190, 220)), (.15, 1.54, (190, 234, 244))], PC, n=16); p.torno([(.15, 1.4), (.13, 1.8), (.2, 1.9), (.44, 1.98), (.46, 2.06), (.12, 2.04), (.1, 2.25), (.0, 2.27)], PC, n=14)
    p.massa(lambda P: np.maximum(np.abs(np.hypot(P[..., 0], P[..., 1] - 2.62) - .0) - .36, np.maximum(np.abs(P[..., 2]) - .07, .33 - np.hypot(P[..., 0] - .16, P[..., 1] - 2.7))), (-.5, 2.1, -.2), (.5, 3.1, .2), .03, OURO, .3)
    for k in range(16):
        a = k * math.tau / 16; d = np.array((math.cos(a), 0, math.sin(a))); p.tubo([d * .86 + (0, 1.5, 0), d * .98 + (0, 1.35, 0), d * 1.06 + (0, 1.0, 0), d * 1.1 + (0, .52, 0)], [.03, .035, .035, .05], (196, 234, 246), 5, tampa=False)
    p.fim()
    SET = 12                                                   # calçamento em anéis, cortado em setores que se soltam
    for faixa_, (a0, a1) in enumerate(((0, 4), (4, 8), (8, 11))):
        for se in range(SET):
            p = Peca("praca_%d_%d" % (faixa_, se)); ang = (se + .5) * math.tau / SET; rm = 2.4 + (a0 + a1 - 1) / 2 * .42; o = np.array((math.sin(ang) * rm, 0, math.cos(ang) * rm))
            for an in range(a0, a1):
                r = 2.4 + an * .42; n = int(math.tau * r / .52 / SET)
                for k in range(n):
                    if an > 7 and rng.random() < (an - 7) * .24: continue
                    a = (se + (k + .5 + rng.uniform(-.05, .05)) / n) * math.tau / SET; R = eul(y=a) @ eul(x=-math.pi / 2); p.lasca(np.array((math.sin(a) * r, -.03, math.cos(a) * r)) - o, (math.tau * r / SET / n * .95, .39, .09 + rng.uniform(0, .03)), (172, 160, 150) if (an % 4) else (134, 124, 128), R, .045, .14, .015)
            p.fim(0)
    p = Peca("abobora"); p.massa(lambda P: elip(P, (0, .2, 0), (.27, .2, .27)) + .022 * np.abs(np.sin(np.arctan2(P[..., 2], P[..., 0]) * 4.5)) , (-.35, -.05, -.35), (.35, .5, .35), .03, (232, 124, 36), .5); p.tubo([(0, .36, 0), (.02, .45, 0), (.07, .5, 0)], [.035, .025, .02], (92, 120, 50), 6); p.fim()

# ================================================================== peças das magias
def magias():
    def cristal(V, F, C, base, eixo, h, r, n=6):
        eixo = np.array(eixo, float) / np.linalg.norm(eixo); a = np.cross(eixo, (.2, .1, .97)); a /= np.linalg.norm(a); b = np.cross(a, eixo); b0 = len(V); giro = rng.random() * 6; irr = rng.uniform(.75, 1.2, n); top = eixo * h + a * r * rng.uniform(-.4, .4)
        for q, rr in ((0, .8), (.12, 1.), (.68, .82)):
            for k in range(n): t = giro + k * math.tau / n; V.append(np.array(base) + eixo * h * (q + (rng.uniform(-.06, .06) if q > .5 else 0)) + (a * math.cos(t) + b * math.sin(t)) * r * rr * irr[k]); C.append(mix((60, 128, 214), (190, 236, 255), q * 1.1))
        V.append(np.array(base) + top); C.append((250, 254, 255)); F += [(b0 + i * n + k, b0 + i * n + n + k, b0 + i * n + n + (k + 1) % n, b0 + i * n + (k + 1) % n) for i in range(2) for k in range(n)] + [(b0 + 2 * n + k, b0 + 3 * n, b0 + 2 * n + (k + 1) % n) for k in range(n)]
    for v in range(3):                                       # altura 1: o jogo escala
        p = Peca("gelo%d" % v); V, F, C = [], [], []; cristal(V, F, C, (0, -.05, 0), (.02, 1, .03), 1.05, .13)
        for k in range(8 + v): a = k * 2.4 + rng.uniform(-.3, .3); q = rng.uniform(.25, .55); cristal(V, F, C, (math.cos(a) * .07, -.04, math.sin(a) * .07), (math.cos(a) * (1.05 - q), 1, math.sin(a) * (1.05 - q)), q, .055 + q * .07)
        p.add(V, F, C, "gelo", orienta=True); p.fim(.15)
    p = Peca("prisao"); V, F, C = [], [], []; cristal(V, F, C, (0, -.1, 0), (0, 1, 0), 3., .85, 7)
    for k in range(9): a = k * 2.4; cristal(V, F, C, (math.cos(a) * .5, -.1, math.sin(a) * .5), (math.cos(a) * .4, 1, math.sin(a) * .4), rng.uniform(1, 2.2), .3)
    p.add(V, F, C, "gelo", orienta=True); p.fim(0)
    p = Peca("meteoro"); pl = rng.normal(size=(18, 3)); pl /= np.linalg.norm(pl, axis=1)[:, None]; cr = rng.normal(size=(9, 3)); cr /= np.linalg.norm(cr, axis=1)[:, None]
    def fm(P):
        d = np.maximum(L_(P) - 1, (P @ pl.T).max(-1) - .86) + .05 * onda(P, 4) + .02 * onda(P, 11)
        for c in cr: d = np.maximum(d, .24 - L_(P - c * 1.02))
        return d
    def cm(V): r = np.linalg.norm(V, axis=1); f = np.abs(onda(V, 3.1, 5) + .3 * onda(V, 7, 2)); q = np.clip(1 - f * 9, 0, 1)[:, None]; q = np.maximum(q, np.clip((.84 - r) * 7, 0, 1)[:, None] * .8); return np.array((58, 42, 40)) * (1 - q) + np.array((255, 150, 40)) * q
    p.massa(fm, (-1.15,) * 3, (1.15,) * 3, .035, cm, .5, "lava", False); p.fim(0)
    p = Peca("cratera"); n = 26                              # borda de terra levantada e pedras
    for k in range(n):
        a = k * math.tau / n + rng.uniform(-.08, .08); r = rng.uniform(.8, 1.05); h = rng.uniform(.12, .32); p.caixa((math.cos(a) * r, h * .2, math.sin(a) * r), (.3, h, .2), (104, 78, 60) if k % 3 else (120, 114, 116), eul(y=-a + math.pi / 2) @ eul(x=-.7 + rng.uniform(-.2, .2)), .04, .03, .2)
    p.torno([(.9, .1, (92, 66, 50)), (.7, .02, (50, 34, 30)), (.4, .03, (38, 24, 24)), (.18, .035, (230, 96, 24)), (0, .035, (255, 190, 70))], MAD, n=26); p.torno([(1.3, -.02, (100, 80, 54)), (1.05, .1, (112, 82, 60)), (.9, .1, (92, 66, 50))], MAD, n=26); p.fim(.4)
    for v in range(3):                                       # baforada de explosão
        p = Peca("baforada%d" % v); cs = [(np.zeros(3), .72)]
        for k in range(16): d = rng.normal(size=3); d /= np.linalg.norm(d); cs.append((d * .62, rng.uniform(.26, .44)))
        def fb(P):
            d = None
            for c, r in cs: e = L_(P - c) - r; d = e if d is None else uni(d, e, .06)
            return d
        p.massa(fb, (-1.2,) * 3, (1.2,) * 3, .06, (255, 255, 255), .35, "explosao"); p.fim(.75)
    for v in range(2):                                       # raízes gigantes com espinhos e folhas
        p = Peca("raiz%d" % v); pts, rs = [], []; N = 22
        for k in range(N): t = k / (N - 1); a = t * (7.5 + v * 2); R = .34 * (1 - t) * math.sin(min(1, t * 2.5) * 1.57) + .1 * t; pts.append((math.cos(a) * R + .28 * t * t * (1 if v else -1), t * 1. - .08, math.sin(a) * R)); rs.append(.085 * (1 - t) ** .8 + .008)
        p.tubo(pts, rs, (92, 64, 40), 9, (110, 146, 58), sulco=.12, var=.1)
        for k in range(2, N - 2):
            c = np.array(pts[k]); d = c * (1, 0, 1) + rng.normal(size=3) * .05; d[1] = .04; d /= np.linalg.norm(d); p.tubo([c, c + d * (rs[k] + .07)], [.024, .002], (206, 186, 130), 5)
            for q in range(4): r = eul(rng.uniform(-1, .5), rng.random() * 6, rng.uniform(-.6, .6)); l = rng.uniform(.03, .06); p.add(pos([(0, 0, 0), (l * .5, .01, l * .7), (0, .03, l * 1.7), (-l * .5, .01, l * .7), (0, -.02, l * .8)], c, r), [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0), (1, 4, 0), (2, 4, 1), (3, 4, 2), (0, 4, 3)], np.array((88, 172, 56)) * rng.uniform(.75, 1.25))
        p.fim(.4)
    p = Peca("lamina_vento"); V, F, uv = [], [], []; n = 30   # meia-lua cortante
    for k in range(n + 1):
        t = k / n; a = (t - .5) * 2.7; w = .34 * math.sin(t * math.pi) ** .8
        for q in range(5): r = 1 - w * q / 4; V.append((math.sin(a) * r, .1 * math.sin(q * .78) * w * 2, -math.cos(a) * r)); uv.append((t, q / 4))
    F = [(k * 5 + q, k * 5 + q + 1, k * 5 + q + 6, k * 5 + q + 5) for k in range(n) for q in range(4)]; p.add(V, F, (255, 255, 255), "vento", True, uv); p.fim(0)
    p = Peca("funil"); V, F, uv = [], [], []; N, M_ = 40, 30  # tornado: casca com nervuras em espiral (altura 1)
    for i in range(M_ + 1):
        h = i / M_; r = .045 + .3 * h ** 1.55 + .05 * math.exp(-h * 16)
        for k in range(N + 1): a = k * math.tau / N; q = r * (1 + .09 * math.sin(a * 3 + h * 26) + .05 * math.sin(a * 5 - h * 15)); V.append((math.cos(a) * q, h, math.sin(a) * q)); uv.append((k / N, h))
    p.add(V, [(i * (N + 1) + k, (i + 1) * (N + 1) + k, (i + 1) * (N + 1) + k + 1, i * (N + 1) + k + 1) for i in range(M_) for k in range(N)], (255, 255, 255), "funil", True, uv); p.fim(0)
    p = Peca("fenix"); N = 9                                   # ave de fogo que leva a bola de fogo colossal (voa para -z)
    p.massa(lambda P: uni(uni(uni(elip(P, (0, 0, 0), (.42, .4, .75)), cap(P, (0, .1, -.55), (0, .42, -1.1), .26, .17), .2), elip(P, (0, .46, -1.22), (.2, .19, .24)), .12), cap(P, (0, .44, -1.4), (0, .34, -1.68), .1, .012), .06) + .02 * onda(P, 12), (-.7, -.6, -1.9), (.7, .9, 1.), .05, (255, 255, 255), .5, "fogo")
    for s in (-1, 1):
        p.massa(lambda P: elip(P, (s * .13, .52, -1.33), (.05, .05, .06)), (s * .13 - .1, .4, -1.45), (s * .13 + .1, .65, -1.2), .02, (40, 0, 0), .5, "olho_fogo")
        for cam in range(2):
            for k in range(N):
                t = k / (N - 1); o = np.array((s * (.3 + 1.35 * t), .12 + .75 * math.sin(t * 1.9) - cam * .05, -.35 + .25 * t * t)); l = (1.15 + .9 * math.sin(t * 2.6)) * (1 - cam * .4); d = np.array((s * (.25 + 1.0 * t), -.05 + .2 * t, 1.1 - .5 * t)); d /= np.linalg.norm(d); w = np.array((.17, .03, -.1 * s)); V = [o - w * .5, o + w * .5, o + d * l * .6 + w, o + d * l, o + d * l * .6 - w]; p.add(V, [(0, 1, 2, 4), (4, 2, 3), (4, 2, 1, 0), (3, 2, 4)], (255, 255, 255), "fogo", uv=[(0, 0), (1, 0), (1, .6), (.5, 1), (0, .6)])
    for k in range(7): a = (k - 3) * .16; d = np.array((math.sin(a), .1 * math.cos(k * 2), math.cos(a))); l = 2.6 - abs(k - 3) * .3; o = np.array((a * .5, 0, .55)); w = np.array((.13, .02, 0)); p.add([o - w * .6, o + w * .6, o + d * l * .75 + w, o + d * l, o + d * l * .75 - w], [(0, 1, 2, 4), (4, 2, 3), (4, 2, 1, 0), (3, 2, 4)], (255, 255, 255), "fogo", uv=[(0, 0), (1, 0), (1, .7), (.5, 1), (0, .7)])
    for k in range(4): a = -.5 + k * .33; p.tubo([(0, .6, -1.15), (0, .8 + .05 * k, -1.05 + a * .1), (0, .95 - .05 * k, -.85 + a * .3)], [.04, .025, .004], (255, 255, 255), 5)
    p.mats = ["fogo" if m == "pintado" else m for m in p.mats]; p.fim(0)

    # onda gigante: parede d'água que enrola na crista (largura 2, altura 1, anda para -z)
    p = Peca("onda"); V, F, uv, C = [], [], [], []; NX, NP = 56, 22; per = [(.0, .75), (.12, .5), (.35, .28), (.62, .14), (.84, .02), (.97, -.16), (1., -.32), (.93, -.46), (.8, -.52), (.7, -.47)]
    for i in range(NX + 1):
        x = i / NX * 2 - 1; al = (1 - abs(x) ** 3.2) * (1 + .13 * math.sin(x * 9) + .07 * math.sin(x * 21 + 1)); cv = .25 * x * x
        for k in range(NP + 1):
            t = k / NP * (len(per) - 1); q = min(int(t), len(per) - 2); h, z = np.array(per[q]) * (1 - (t - q)) + np.array(per[q + 1]) * (t - q); V.append((x, h * al - .04, z * (.5 + .5 * al) + cv)); uv.append((i / NX, k / NP)); C.append((255 * np.clip((k / NP - .5) * 2.2, 0, 1),) * 3)
    F = [(i * (NP + 1) + k, i * (NP + 1) + k + 1, (i + 1) * (NP + 1) + k + 1, (i + 1) * (NP + 1) + k) for i in range(NX) for k in range(NP)]
    b = len(V); V2 = [(x, max(0, y * .9), .8 + z * .2) for x, y, z in V]; p.add(V, F, C, "onda", True, uv); p.fim(0)
    # torrões de terra com grama em cima (o chão arrancado)
    for v in range(3):
        p = Peca("torrao%d" % v); t = (.9, .7, .8)[v]; p.caixa((0, -.05, 0), (t, .75, t), (122, 82, 50), eul(0, v), .07, .06); p.caixa((0, .36, 0), (t * 1.04, .16, t * 1.04), (92, 142, 48), eul(0, v), .05, .03)
        for k in range(9): r = eul(rng.random() * 6, rng.random() * 6); p.caixa(pos([(0, 0, .42 * t)], (0, -.08, 0), LADOS[k % 4])[0] + rng.uniform(-.2, .2, 3) * (1, 1, 1), (.17, .15, .13), (104, 68, 42) if k % 3 else (150, 144, 142), r, .04)
        for k in range(12): x, z = rng.uniform(-.38, .38, 2) * t; p.add([(x - .03, .42, z), (x + .03, .42, z), (x + rng.uniform(-.1, .1), .42 + rng.uniform(.16, .3), z + rng.uniform(-.1, .1))], [(0, 1, 2), (2, 1, 0)], (110, 168, 52))
        p.fim(.4)

globals()[GRUPO]()
tri = sum(len(p.vertices) - 2 for o in prontas for p in o.data.polygons)
bpy.ops.object.select_all(action="SELECT"); os.makedirs(SAIDA, exist_ok=True); arq = os.path.join(SAIDA, GRUPO + ".glb")
bpy.ops.export_scene.gltf(filepath=arq, export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("viradas", VIRADAS, "certas", CERTAS); print("SALVO", arq, os.path.getsize(arq) // 1024, "KB", len(prontas), "peças", tri, "triângulos")
for o in prontas: print("  ", o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), end=";")
if FOTOS:
    os.makedirs(FOTOS, exist_ok=True); n = len(prontas); col = math.ceil(math.sqrt(n * 1.6)); x = 0
    for m in mats.values():
        if m.name.startswith("folhas"): b = m.node_tree.nodes["Principled BSDF"]; m.node_tree.links.remove(b.inputs["Base Color"].links[0]); b.inputs["Base Color"].default_value = (.15, .4, .06, 1)
    for i, o in enumerate(prontas):
        d = max(max(abs(c) for c in v) for v in o.bound_box); o.scale = (.42 / d,) * 3; o.location = (i % col, 0, -(i // col)); o.rotation_euler = (.35, 0, .5)
    cena.render.engine = "CYCLES"; cena.cycles.samples = 12; cena.cycles.use_denoising = True; cena.cycles.max_bounces = 2; lin_ = math.ceil(n / col); cena.render.resolution_x = 1600; cena.render.resolution_y = int(1600 * lin_ / col); cena.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); cena.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.45, .55, .7, 1); s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = 3; s.rotation_euler = (.8, .3, .5); cena.collection.objects.link(s)
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); c.data.type = "ORTHO"; c.data.ortho_scale = max(col, 1); c.location = ((col - 1) / 2, -10, -(lin_ - 1) / 2); c.rotation_euler = (math.pi / 2, 0, 0); cena.collection.objects.link(c); cena.camera = c; cena.render.filepath = os.path.join(FOTOS, GRUPO + ".png"); bpy.ops.render.render(write_still=True)
