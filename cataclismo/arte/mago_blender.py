"""Modela, texturiza, monta o esqueleto e anima os dois magos no Blender.

  pip install bpy scikit-image pillow        (Python 3.11)
  python mago_blender.py jade  ../modelos/mago_jade.glb  [pasta_das_fotos]
  python mago_blender.py rubra ../modelos/mago_rubra.glb [pasta_das_fotos]

O personagem olha para +Y no Blender (= -Z na Godot). Medidas em metros.
"""
import sys, os, math, tempfile
import numpy as np, bpy
from mathutils import Matrix, Vector
from skimage.measure import marching_cubes
from PIL import Image, ImageDraw, ImageFilter

QUEM, SAIDA = sys.argv[1], os.path.abspath(sys.argv[2])
FOTOS = sys.argv[3] if len(sys.argv) > 3 else ""
ELA = QUEM == "rubra"
CORES = dict(pano=(18, 92, 104), pano2=(12, 52, 66), claro=(226, 210, 176), ouro=(232, 170, 62), cabelo=(222, 222, 228),
             pele=(236, 178, 142), couro=(98, 58, 34), calca=(52, 46, 62), gema=(90, 255, 210), lenco=(214, 120, 48))
if ELA:
    CORES.update(pano=(138, 22, 34), pano2=(66, 14, 34), claro=(238, 214, 196), cabelo=(52, 26, 30), pele=(244, 190, 158),
                 calca=(44, 30, 40), gema=(255, 120, 90), lenco=(240, 196, 120))
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
TMP = tempfile.mkdtemp()
partes = []

# ------------------------------------------------------------------ materiais
def lin(c):
    return tuple((v / 255 / 12.92) if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4 for v in c)

mats = {}
def material(nome, cor=None, img=None, rug=.8, metal=0., emis=0.):
    if nome in mats: return mats[nome]
    m = bpy.data.materials.new(nome); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rug; b.inputs["Metallic"].default_value = metal
    vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "ao"
    mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1
    if img is not None:
        cam = os.path.join(TMP, nome + ".png"); img.save(cam)
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(cam); t.image.pack()
        nt.links.new(t.outputs["Color"], mx.inputs[6])
    else:
        mx.inputs[6].default_value = (*lin(cor), 1)
    nt.links.new(vc.outputs["Color"], mx.inputs[7]); nt.links.new(mx.outputs[2], b.inputs["Base Color"])
    if emis:
        b.inputs["Emission Color"].default_value = (*lin(cor), 1); b.inputs["Emission Strength"].default_value = emis
    mats[nome] = m
    return m

def tecido(base, larg=512, alt=512, borda="", emblema=False, desenho=None):
    """Tecido pintado: trama leve, degradê, barra dourada (b=baixo t=topo l=lados) e bordado."""
    S = 2; W, H = larg * S, alt * S
    y, x = np.mgrid[0:H, 0:W]
    rng = np.random.default_rng(4)
    fino = rng.normal(0, 1, (H // 4, W // 4)); fino = np.kron(fino, np.ones((4, 4)))[:H, :W]
    f = 1.08 - .28 * (y / H) + .02 * fino
    im = Image.fromarray(np.clip(np.array(base)[None, None] * f[..., None], 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im); ou = CORES["ouro"]; oe = tuple(int(c * .55) for c in ou); e = 30 * S
    def faixa(p, q):
        (x0, y0), (x1, y1) = p, q
        d.rectangle([min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)], fill=ou)
    if "b" in borda:
        faixa((0, H - e), (W, H)); d.rectangle([0, H - e - 3 * S, W, H - e], fill=oe); faixa((0, H - e * 1.55), (W, H - e * 1.4))
        for k in range(0, W, 26 * S):
            c = (k + 13 * S, H - e // 2); r = 8 * S
            d.polygon([(c[0], c[1] - r), (c[0] + r, c[1]), (c[0], c[1] + r), (c[0] - r, c[1])], fill=oe)
    if "t" in borda: faixa((0, 0), (W, e * .7))
    if "l" in borda:
        for x0, s in ((0, 1), (W, -1)):
            faixa((x0, 0), (x0 + s * e * .8, H)); faixa((x0 + s * e * 1.15, 0), (x0 + s * e * 1.25, H - e * 1.5))
    if emblema:
        cx, cy, r = W / 2, H * .4, W * .17
        cam = Image.new("L", im.size, 0); q = ImageDraw.Draw(cam)
        q.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
        q.ellipse([cx - r * .62, cy - r * 1.12, cx + r * 1.22, cy + r * .72], fill=0)      # lua crescente
        def estrela(ex, ey, er, n=4, a0=0.):
            q.polygon([(ex + math.sin(a0 + k * math.pi / n) * er * (1 if k % 2 == 0 else .3), ey - math.cos(a0 + k * math.pi / n) * er * (1 if k % 2 == 0 else .3)) for k in range(2 * n)], fill=255)
        estrela(cx + r * .3, cy - r * .2, r * .62); estrela(cx - r * 1.35, cy - r * .9, r * .25); estrela(cx + r * 1.4, cy + r * .7, r * .3)
        for k in range(24):
            a = k * math.tau / 24; estrela(cx + math.cos(a) * r * 1.95, cy + math.sin(a) * r * 1.95 * (larg / alt) * 1.35, r * (.14 if k % 2 else .08))
        for s in (-1, 1):                                                                    # arabescos perto da barra
            for k in range(3):
                ox = cx + s * W * (.1 + .12 * k); oy = H * .845; rr = W * .05
                q.arc([ox - rr, oy - rr, ox + rr, oy + rr], 180 if s > 0 else 0, 90 if s > 0 else 270, fill=255, width=4 * S)
        im.paste(Image.new("RGB", im.size, ou), mask=cam)
    if desenho: desenho(d, W, H, S)
    return im.resize((larg, alt), Image.LANCZOS)

# ------------------------------------------------------------------ malhas
def objeto(nome, V, F, mat, pesos, uv=None, dec=None, esp=0., sub=0):
    A = np.array([v[:] for v in V], float); c = A.mean(0); vol = sum((A[f[0]] - c) @ np.cross(A[f[k]] - A[f[0]], A[f[k + 1]] - A[f[0]]) for f in F for k in range(1, len(f) - 1))
    if vol < 0:                                              # faces sempre para fora
        F = [tuple(f)[::-1] for f in F]; uv = [tuple(q)[::-1] for q in uv] if uv is not None else None; print("virada", nome)
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(map(float, v)) for v in V], [], [tuple(map(int, f)) for f in F]); me.update()
    if uv is not None:
        lay = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for li, ci in zip(p.loop_indices, range(len(p.vertices))): lay.data[li].uv = uv[p.index][ci]
    o = bpy.data.objects.new(nome, me); cena.collection.objects.link(o); me.materials.append(mat)
    bpy.context.view_layer.objects.active = o
    for tipo, kw in ((("DECIMATE", dict(ratio=dec)) if dec else None), (("SUBSURF", dict(levels=sub)) if sub else None),
                     (("SOLIDIFY", dict(thickness=esp, offset=0)) if esp else None)) if False else [t for t in (
                     ("DECIMATE", dict(ratio=dec)) if dec else None, ("SUBSURF", dict(levels=sub)) if sub else None,
                     ("SOLIDIFY", dict(thickness=esp, offset=0)) if esp else None) if t]:
        md = o.modifiers.new("m", tipo)
        for k, v in kw.items(): setattr(md, k, v)
        with bpy.context.temp_override(object=o, active_object=o): bpy.ops.object.modifier_apply(modifier="m")
    for p in o.data.polygons: p.use_smooth = True
    P = np.array([v.co[:] for v in o.data.vertices])
    w = pesos(P) if callable(pesos) else {pesos: np.ones(len(P))}
    for osso, arr in w.items():
        g = o.vertex_groups.new(name=osso)
        for i in np.nonzero(arr > .004)[0]: g.add([int(i)], float(arr[i]), "REPLACE")
    partes.append(o)
    return o

def pano(nome, fn, nu, nv, mat, pesos, fecha=False, esp=.012, sub=0):
    """Superfície paramétrica fn(u,v) -> xyz, u e v em 0..1 (v=1 embaixo)."""
    n = nu if fecha else nu + 1
    V = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(n)]
    F, uv = [], []
    for j in range(nv):
        for i in range(nu):
            a, b = j * n + i, j * n + (i + 1) % n
            F.append((a, a + n, b + n, b)); u0, u1, v0, v1 = i / nu, (i + 1) / nu, 1 - j / nv, 1 - (j + 1) / nv
            uv.append(((u0, v0), (u0, v1), (u1, v1), (u1, v0)))
    return objeto(nome, V, F, mat, pesos, uv, esp=esp, sub=sub)

# campos de distância: massinha de modelar, tudo se funde macio
def L(p): return np.sqrt((p ** 2).sum(-1))
def elip(P, c, r):
    q = (P - np.array(c)) / np.array(r); k0 = L(q); k1 = L(q / np.array(r)); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
def cap(P, a, b, ra, rb=None):
    a, b = np.array(a, float), np.array(b, float); rb = ra if rb is None else rb
    h = np.clip(((P - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1); return L(P - a - h[..., None] * (b - a)) - (ra + (rb - ra) * h)
def uni(a, b, k=.02):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def tira(a, b, k=.02): return -uni(-a, b, k)
def curva(P, pts, r0, r1, k=.01):
    d = None; n = len(pts) - 1
    for i in range(n):
        e = cap(P, pts[i], pts[i + 1], r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n); d = e if d is None else uni(d, e, k)
    return d
def massa(nome, f, lo, hi, passo, mat, pesos, dec=.3, M=None):
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / passo).astype(int) + 1
    P = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * passo for i in range(3)], indexing="ij"), -1)
    V, F, _, _ = marching_cubes(f(P), 0.); V = V * passo + lo
    if M is not None: V = V @ np.array(M.to_3x3()).T + np.array(M.translation)
    return objeto(nome, V, F[:, ::-1], mat, pesos, dec=dec)

def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def perfil(tab, z):
    zs = [t[0] for t in tab][::-1]
    return [float(np.interp(z, zs, [t[k] for t in tab][::-1])) for k in range(1, len(tab[0]))]

# ------------------------------------------------------------------ esqueleto
X = .1
OSSOS = {"quadril": ((0, 0, .84), (0, 0, 1.), None), "tronco": ((0, 0, 1.), (0, 0, 1.28), "quadril"),
         "cabeca": ((0, 0, 1.37), (0, 0, 1.7), "tronco"), "chapeu": ((0, -.06, 1.88), (0, -.2, 2.1), "cabeca"),
         "cabelo": ((0, -.13, 1.42), (0, -.17, 1.1), "cabeca")}
for s, l in ((1, "D"), (-1, "E")):
    OSSOS["braco_" + l] = ((.195 * s, 0, 1.265), (.29 * s, 0, 1.03), "tronco")
    OSSOS["ante_" + l] = ((.29 * s, 0, 1.03), (.35 * s, .02, .81), "braco_" + l)
    OSSOS["mao_" + l] = ((.35 * s, .02, .81), (.37 * s, .03, .7), "ante_" + l)
    OSSOS["coxa_" + l] = ((X * s, 0, .84), (X * s, .015, .46), "quadril")
    OSSOS["canela_" + l] = ((X * s, .015, .46), (X * s, -.01, .1), "coxa_" + l)
    OSSOS["pe_" + l] = ((X * s, -.01, .1), (X * s, .14, .03), "canela_" + l)
MAO = Vector((.372, .035, .735))
OSSOS["cajado"] = (MAO, MAO + Vector((0, .2, 0)), "mao_D")
cz = [1.27, 1.02, .76, .5, .22]; cy = [-.15, -.2, -.26, -.31, -.36]
for k in range(4): OSSOS["capa%d" % k] = ((0, cy[k], cz[k]), (0, cy[k + 1], cz[k + 1]), "tronco" if k == 0 else "capa%d" % (k - 1))
arm = bpy.data.armatures.new("esqueleto"); rig = bpy.data.objects.new("Mago", arm); cena.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT")
for n, (a, b, p) in OSSOS.items():
    e = arm.edit_bones.new(n); e.head, e.tail = a, b
    if p: e.parent = arm.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")

def p_tronco(P):
    t = sm(.94, 1.1, P[:, 2]); return {"tronco": t, "quadril": 1 - t}
def p_saia(f):
    def w(P):
        z = P[:, 2]; t = sm(.94, 1.1, z); pe = f * sm(.86, .5, z); d = sm(-.13, .13, P[:, 0]); r = (1 - t)
        return {"tronco": t, "quadril": r * (1 - pe), "coxa_D": r * pe * d, "coxa_E": r * pe * (1 - d)}
    return w
def p_braco(l):
    def w(P):
        z = P[:, 2]; a = sm(1.09, .97, z); m = sm(.83, .79, z); t = sm(1.25, 1.33, z)
        return {"tronco": t, "braco_" + l: (1 - t) * (1 - a), "ante_" + l: a * (1 - m), "mao_" + l: m}
    return w
def p_manga(l):
    def w(P): a = sm(1.09, .97, P[:, 2]); t = sm(1.25, 1.33, P[:, 2]); return {"tronco": t, "braco_" + l: (1 - t) * (1 - a), "ante_" + l: a}
    return w
def p_perna(l):
    def w(P):
        z = P[:, 2]; q = sm(.76, .86, z); c = sm(.52, .4, z); f = sm(.13, .07, z)
        return {"quadril": q, "coxa_" + l: (1 - q) * (1 - c), "canela_" + l: c * (1 - f), "pe_" + l: f}
    return w
def p_capa(P):
    z = P[:, 2]; r = {}
    meio = [(cz[k] + cz[k + 1]) / 2 for k in range(4)]; ant = np.ones(len(P))
    for k in range(4):
        prox = sm(meio[k], meio[k + 1], z) if k < 3 else np.zeros(len(P)); r["capa%d" % k] = ant * (1 - prox); ant = ant * prox
    t = sm(1.18, 1.27, z); r = {k: v * (1 - t) for k, v in r.items()}; r["tronco"] = t; return r

# ------------------------------------------------------------------ cabeça
pele = material("pele", CORES["pele"], rug=.6)
cab = material("cabelo", CORES["cabelo"], rug=.7)
def rosto(P):
    Q = P.copy(); Q[..., 0] = np.abs(Q[..., 0]); f = .86 if ELA else 1.
    d = elip(P, (0, -.012, 1.565), (.148, .16, .16))
    d = uni(d, elip(P, (0, .035, 1.455), (.1 * f, .105, .1)), .06)                  # maxilar
    d = uni(d, elip(P, (0, .108, 1.392), (.036 * f, .032, .028)), .035)             # queixo
    d = uni(d, elip(Q, (.066, .09, 1.485), (.045, .04, .036)), .035)                # bochecha
    d = tira(d, elip(Q, (.055, .163, 1.55), (.036, .034, .026)), .028)              # órbita
    d = uni(d, cap(Q, (.02, .14, 1.588), (.088, .108, 1.592), .013, .01), .025)     # sobrancelha (osso)
    g = .75 if ELA else 1.
    d = uni(d, cap(P, (0, .142, 1.572), (0, .142 + .042 * g, 1.503), .011 * g, .019 * g), .016)   # nariz
    d = uni(d, elip(Q, (.017 * g, .152, 1.497), (.013 * g, .017, .011)), .01)
    if ELA:
        d = uni(d, elip(P, (0, .136, 1.448), (.03, .014, .0085)), .008); d = uni(d, elip(P, (0, .134, 1.433), (.026, .015, .0095)), .007)
    e = elip(Q, (.152, -.015, 1.53), (.017, .032, .044)); e = tira(e, elip(Q, (.17, .0, 1.532), (.012, .019, .029)), .008)
    d = uni(d, e, .012)
    return uni(d, cap(P, (0, -.02, 1.44), (0, -.01, 1.27), .062 * f, .075), .03)
massa("rosto", rosto, (-.2, -.2, 1.25), (.2, .23, 1.76), .005, pele, "cabeca", .22)
branco = material("olho", (250, 248, 240), rug=.25); iris = material("iris", CORES["gema"] if not ELA else (190, 90, 20), rug=.2)
preto = material("pupila", (14, 10, 16), rug=.15)
for s in (1, -1):
    c = np.array((.055 * s, .108, 1.55))
    for nome, m, r, off, k in (("olho", branco, .0315, (0, 0, 0), 1), ("iris", iris, .0185, (-.004 * s, .0168, 0), 1), ("pupila", preto, .0105, (-.004 * s, .0262, 0), 1),
                            ("brilho", branco, .0042, (.003, .0345, .006), 1)):
        massa(nome, lambda P, c=c, r=r, off=off: elip(P, c + np.array(off), (r, r, r * 1.08)), c - .05, c + .055, .0022 if r > .006 else .0012, m, "cabeca", .2)
    pts = [(.02 * s, .166, 1.592), (.05 * s, .165, 1.606), (.082 * s, .143, 1.604), (.105 * s, .115, 1.59)]
    if ELA:
        massa("sobr", lambda P: curva(P, pts, .006, .003), (-.13, .08, 1.56), (.13, .2, 1.64), .003, cab, "cabeca", .4)
        cil = [(.024 * s, .137, 1.562), (.04 * s, .143, 1.579), (.062 * s, .14, 1.583), (.082 * s, .126, 1.574), (.098 * s, .113, 1.579)]
        massa("cilio", lambda P: curva(P, cil, .0035, .0045), (-.13, .08, 1.53), (.13, .2, 1.62), .0025, preto, "cabeca", .4)
    else:
        massa("sobr", lambda P: curva(P, pts, .012, .007) + .003 * np.sin(P[..., 0] * 330 + P[..., 2] * 200), (-.14, .07, 1.55), (.14, .21, 1.65), .003, cab, "cabeca", .35)

def fios(P, f=1., a=.006):
    an = np.arctan2(P[..., 0], P[..., 1] - .02)
    return a * (np.sin(an * 22 * f + 5 * np.sin(P[..., 2] * 13)) + .6 * np.sin(an * 41 * f - P[..., 2] * 30))
def cabelo(P):
    d = elip(P, (0, -.03, 1.575), (.17, .17, .17))
    if ELA:
        d = uni(d, elip(P, (0, -.12, 1.42), (.145, .085, .2)), .06); d = uni(d, curva(P, [(0, -.15, 1.36), (.02, -.19, 1.2), (-.015, -.215, 1.06), (.01, -.225, .94)], .1, .022, .04), .05)
        for s in (1, -1): d = uni(d, curva(P, [(.12 * s, .06, 1.6), (.15 * s, .06, 1.5), (.135 * s, .085, 1.4), (.15 * s, .1, 1.3), (.13 * s, .12, 1.22)], .034, .008, .02), .025)
        corte = elip(P, (0, .13, 1.5), (.113, .125, .145))
    else:
        d = uni(d, elip(P, (0, -.09, 1.46), (.155, .1, .12)), .05)
        for k in range(7):
            a = (k - 3) * .5; q = (math.sin(a) * .15, -.05 - math.cos(a) * .12, 1.42)
            d = uni(d, curva(P, [q, (q[0] * 1.12, q[1] - .02, 1.35), (q[0] * 1.25, q[1] - .045, 1.31)], .035, .006, .02), .02)
        corte = elip(P, (0, .13, 1.52), (.14, .15, .2))
    return tira(d, corte, .02) + fios(P)
massa("cabelo", cabelo, (-.23, -.3, .9), (.23, .2, 1.77), .0065, cab, (lambda P: {"cabeca": 1 - sm(1.42, 1.25, P[:, 2]) * (P[:, 1] < .02), "cabelo": sm(1.42, 1.25, P[:, 2]) * (P[:, 1] < .02)}), .25)
if not ELA:
    def barba(P):
        d = elip(P, (0, .085, 1.4), (.118, .075, .085)); d = tira(d, elip(P, (0, .15, 1.5), (.088, .1, .075)), .02)
        for s in (1, -1): d = uni(d, curva(P, [(.142 * s, .02, 1.56), (.138 * s, .05, 1.47), (.1 * s, .09, 1.4)], .017, .04, .03), .03)
        for k in range(5):
            x = (k - 2) * .042; c = 1.05 + abs(k - 2) * .055
            d = uni(d, curva(P, [(x, .12, 1.38), (x * 1.05, .165, 1.27), (x * .75, .175, 1.17), (x * .3 + .012, .19, c)], .046, .006, .03), .03)
        return d + .0045 * np.sin(P[..., 0] * 210 + 5 * np.sin(P[..., 2] * 22)) + .002 * np.sin(P[..., 0] * 420 - P[..., 2] * 40)
    massa("barba", barba, (-.2, -.04, 1.), (.2, .27, 1.62), .005, cab, lambda P: {"cabeca": sm(1.08, 1.32, P[:, 2]), "tronco": 1 - sm(1.08, 1.32, P[:, 2])}, .22)
    massa("bigode", lambda P: np.minimum(*[curva(P, [(.006 * s, .172, 1.482), (.04 * s, .172, 1.468), (.078 * s, .152, 1.435), (.1 * s, .145, 1.4), (.118 * s, .15, 1.385)], .019, .004) for s in (1, -1)])
          + .002 * np.sin(P[..., 0] * 160 + P[..., 2] * 380), (-.15, .1, 1.36), (.15, .21, 1.52), .0035, cab, "cabeca", .3)

# ------------------------------------------------------------------ chapéu
ouro = material("ouro", CORES["ouro"], rug=.35, metal=.55); couro = material("couro", CORES["couro"], rug=.6)
gema = material("gema", CORES["gema"], rug=.1, emis=2.5)
m_ch = material("chapeu", img=tecido(CORES["pano"], 512, 256)); m_aba = material("aba", img=tecido(CORES["pano"], 512, 256, "b"))
Tch = Matrix.Translation((0, -.03, 1.645)) @ Matrix.Rotation(math.radians(13), 4, "X")
espinha = [(0, 0, 0, .19), (0, 0, .07, .178), (0, -.005, .15, .15), (.005, -.02, .23, .122), (.012, -.055, .31, .098), (.024, -.11, .375, .075), (.04, -.18, .41, .054), (.058, -.25, .405, .034), (.07, -.305, .37, .016), (.074, -.325, .345, .003)]
esp = np.array(espinha)
def cone(u, v):
    t = (1 - v) * (len(esp) - 1); i = min(int(t), len(esp) - 2); q = esp[i] + (esp[i + 1] - esp[i]) * (t - i); d = esp[min(i + 1, len(esp) - 1)][:3] - esp[max(i - 1, 0)][:3]
    d = Vector(d).normalized(); ax = Vector((1, 0, 0)); ay = d.cross(ax).normalized(); ax = ay.cross(d); a = -u * math.tau
    h = 1 - v; r = q[3] * (1 + .075 * math.sin(h * 34 + 1.6 * math.sin(a)) * math.sin(h * math.pi) + .03 * math.sin(a * 3 + h * 9))
    return Tch @ (Vector(q[:3]) + ax * math.cos(a) * r + ay * math.sin(a) * r)
def p_chapeu(P): t = sm(1.84, 1.98, P[:, 2]) * .9; return {"cabeca": 1 - t, "chapeu": t}
def p_ponta(P): t = np.maximum(sm(1.84, 1.98, P[:, 2]), sm(-.14, -.24, P[:, 1])); return {"cabeca": 1 - t, "chapeu": t}
pano("cone", cone, 40, 44, m_ch, p_ponta, True, .006)
def aba(u, v):
    a = -u * math.tau; r = .18 + .21 * v; z = -.012 + .02 * math.sin(v * 2.5) - .05 * v * v + .028 * v * math.sin(a * 2 + .8) + .012 * v * math.sin(a * 5) - .035 * v * max(0, math.sin(a))
    return Tch @ Vector((math.cos(a) * r, math.sin(a) * r * 1.04, z))
pano("aba", aba, 64, 10, m_aba, "cabeca", True, .012)
def faixa(z0, z1, r0, r1, g):
    def f(u, v):
        a = -u * math.tau; b = v * math.tau; r = (r0 + r1) / 2 + g * math.cos(b) + (r1 - r0) * -math.sin(b) / 2; return Tch @ Vector((math.cos(a) * r, math.sin(a) * r, (z0 + z1) / 2 - (z1 - z0) / 2 * math.sin(b)))
    return f
pano("fita", faixa(.005, .062, .192, .181, .008), 40, 10, couro, "cabeca", True, 0)
for z in (.004, .062): pano("fio", faixa(z - .005, z + .005, .195 if z < .03 else .184, .195 if z < .03 else .184, .008), 40, 8, ouro, "cabeca", True, 0)
massa("broche", lambda P: np.maximum(elip(P, (0, .198, .034), (.034, .014, .038)), -elip(P, (0, .215, .034), (.021, .02, .025))), (-.05, .17, -.02), (.05, .225, .09), .003, ouro, "cabeca", .4, Tch)
massa("gema_ch", lambda P: elip(P, (0, .2, .034), (.02, .013, .024)), (-.03, .18, 0), (.03, .22, .07), .003, gema, "cabeca", .4, Tch)
# pena na fita
def pena(u, v):
    s = u * 2 - 1; t = 1 - v; w = .034 * math.sin(math.pi * min(1, t * .92 + .08)) ** .6 * (1 + .12 * math.sin(t * 60)); return Tch @ Vector((.185 + .05 * t + abs(s) * .008, -.02 - .3 * t - s * w * .3, .03 + .2 * t - .16 * t * t + s * w))
pano("pena", pena, 6, 30, material("pena", CORES["lenco"], rug=.8), "cabeca", False, .003)

# ------------------------------------------------------------------ corpo
CORPO = [(1.345, .075, .07), (1.31, .13, .1), (1.26, .195, .125), (1.14, .197, .142), (1.02, .168, .126), (.96, .164, .126), (.86, .2, .158), (.6, .243, .205), (.4, .28, .24), (.26, .305, .268)]
if ELA: CORPO = [(z, rx * (.9 if z > .9 else 1), ry * (1.02 if 1.1 < z < 1.2 else .92)) for z, rx, ry in CORPO]
def dobra(a, z, n=9, amp=.022):
    h = float(sm(.95, .35, np.array(z))); return amp * h * (math.sin(a * n + .8 * math.sin(a * 2) + z * 2) + .45 * math.sin(a * n * 1.7 + 2)) + .004 * math.sin(a * 5 + z * 40) * float(sm(.86, .96, np.array(z)) * sm(1.12, 1.02, np.array(z)))
def tunica(u, v):
    z = 1.33 - .88 * v; rx, ry = perfil(CORPO, z); a = -u * math.tau; d = dobra(a, z, 8, .012); return ((rx - .016 + d) * math.cos(a), (ry - .016 + d) * math.sin(a), z)
pano("tunica", tunica, 56, 40, material("tunica", img=tecido(CORES["claro"], 512, 512, "b")), p_saia(.8), True, 0)
def casaco(u, v):
    z = 1.335 - 1.06 * v; rx, ry = perfil(CORPO, z); ab = .1 + .5 * float(sm(1., .3, np.array(z))) + .28 * float(sm(1.08, 1.32, np.array(z)))
    a = math.pi / 2 + ab + u * (math.tau - 2 * ab); d = dobra(a, z) + .008 + .012 * float(sm(.35, .27, np.array(z)))
    return ((rx + d) * math.cos(a), (ry + d) * math.sin(a), z)
pano("casaco", casaco, 84, 56, material("casaco", img=tecido(CORES["pano"], 1024, 512, "bl")), p_saia(.72), False, .014)
# cinto, fivela, bolsas, poções, pergaminho
def anel(z, h, f, g=.012):
    rx, ry = perfil(CORPO, z)
    def fn(u, v): a = -u * math.tau; b = v * math.tau; k = f + g * math.cos(b); return ((rx + k) * math.cos(a), (ry + k) * math.sin(a), z - h * math.sin(b) + .012 * math.cos(a - .6))
    return fn
def forma(p, n=5): return lambda x: np.sign(x) * np.abs(x) ** (2 / n)
pano("cinto", anel(.975, .03, .02), 48, 12, couro, "quadril", True, 0)
pano("cinto2", anel(.915, .014, .034, .009), 48, 10, couro, "quadril", True, 0)
def caixa(P, c, r, a=.012): q = np.abs(P - np.array(c)) - np.array(r) + a; return L(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - a
massa("fivela", lambda P: np.maximum(caixa(P, (0, .162, .985), (.046, .012, .04)), -caixa(P, (0, .16, .985), (.027, .05, .022), .006)), (-.06, .13, .93), (.06, .19, 1.04), .003, ouro, "quadril", .35)
for s, y in ((-1, .06), (1, .07)):
    c = np.array((.2 * s, y, .885)); massa("bolsa", lambda P, c=c: uni(caixa(P, c, (.03, .05, .055), .022), caixa(P, c + (.006 * s, 0, .03), (.032, .054, .03), .014), .004), c - .09, c + .09, .004, couro, "quadril", .3)
    massa("botao", lambda P, c=c, s=s: elip(P, c + (.039 * s, 0, .008), (.008, .011, .011)), c - .06, c + .06, .003, ouro, "quadril", .5)
vidro = material("pocao", (255, 90, 160) if not ELA else (120, 210, 255), rug=.1, emis=.8); rolha = material("rolha", (190, 140, 90))
for k, x in enumerate((-.1, .11)):
    c = np.array((x, .175, .885)); massa("frasco", lambda P, c=c: uni(elip(P, c, (.024, .022, .026)), cap(P, c, c + (0, 0, .038), .009), .012), c - .05, c + .06, .003, vidro, "quadril", .3)
    massa("rolha", lambda P, c=c: cap(P, c + (0, 0, .036), c + (0, 0, .05), .0105), c - .02, c + .075, .003, rolha, "quadril", .5)
# pernas e botas
calca = material("calca", CORES["calca"], rug=.9)
for s, l in ((1, "D"), (-1, "E")):
    def perna(u, v, s=s):
        z = .86 - .56 * v; r = float(np.interp(z, [.3, .36, .5, .7, .86], [.06, .083, .085, .1, .105])); a = -u * math.tau; r += .005 * math.sin(z * 90 + a * 2) * float(sm(.5, .36, np.array(z))); return (X * s + r * math.cos(a), .008 + r * math.sin(a), z)
    pano("calca", perna, 20, 24, calca, p_perna(l), True, 0)
    def bota(P, s=s):
        d = curva(P, [(X * s, .005, .38), (X * s, .0, .2), (X * s, -.01, .08)], .078, .062, .02); d = uni(d, elip(P, (X * s, .075, .055), (.062, .125, .056)), .05); d = uni(d, elip(P, (X * s, -.03, .05), (.055, .06, .055)), .03)
        d = uni(d, elip(P, (X * s, .175, .085), (.032, .045, .035)), .05)            # bico levantado
        d = d + .0035 * np.sin(P[..., 2] * 130 + P[..., 1] * 30) * np.exp(-((P[..., 2] - .17) / .06) ** 2); return np.maximum(d, np.maximum(.012 - P[..., 2], P[..., 2] - .36))
    massa("bota", bota, (X * s - .1, -.12, 0), (X * s + .1, .25, .4), .006, couro, p_perna(l), .25)
    massa("sola", lambda P, s=s: np.maximum(uni(elip(P, (X * s, .075, .02), (.07, .135, .04)), elip(P, (X * s, -.03, .02), (.062, .068, .04)), .03), np.maximum(-P[..., 2] + .0, P[..., 2] - .022)), (X * s - .1, -.12, -.01), (X * s + .1, .25, .04), .005, material("sola", (48, 30, 22)), "pe_" + l, .25)
    def cano(u, v, s=s): a = -u * math.tau; r = .09 + .012 * math.sin(v * math.pi) - .006 * v; return (X * s + r * math.cos(a), .006 + r * math.sin(a), .4 - .075 * v + .014 * math.sin(a))
    pano("cano", cano, 28, 6, material("cano", (130, 84, 52), rug=.7), "canela_" + l, True, .014)
    massa("fivela_b", lambda P, s=s: np.maximum(caixa(P, (X * s, .078, .2), (.026, .01, .022), .006), -caixa(P, (X * s, .078, .2), (.014, .04, .011), .004)), (X * s - .04, .04, .16), (X * s + .04, .11, .24), .003, ouro, "canela_" + l, .4)

# ------------------------------------------------------------------ braços, mangas e mãos
for s, l in ((1, "D"), (-1, "E")):
    A, B, C = [np.array(OSSOS[n + l][0]) for n in ("braco_", "ante_", "mao_")]
    def manga(u, v, s=s, A=A, B=B, C=C):
        t = v * 2.02; c = A + (B - A) * min(t, 1) + (C - B) * max(0, t - 1); a = -u * math.tau; r = float(np.interp(v, [0, .12, .4, .55, .8, 1], [.05, .085, .076, .08, .112, .15]))
        r += .006 * math.sin(v * 45 + a * 2) * math.sin(math.pi * min(1, v * 1.4)) + .014 * v ** 3 * math.sin(a * 6 + 1); cai = -.05 * v ** 4 * max(0, -math.sin(a))
        return (c[0] + r * math.cos(a), c[1] + r * math.sin(a) * 1.06, c[2] + .03 * (1 - v) * (1 - v) + s * r * math.cos(a) * .3 + cai)
    pano("manga", manga, 44, 40, material("manga", img=tecido(CORES["pano"], 512, 512, "b")), p_manga(l), True, .012)
    pano("manga2", lambda u, v, C=C, B=B: tuple(B + (C - B) * (.2 + .72 * v) + np.array((math.cos(-u * math.tau), math.sin(-u * math.tau), 0)) * (.058 - .012 * v + .003 * math.sin(v * 50))), 24, 16, material("tunica2", CORES["claro"]), "ante_" + l, True, .006)
    # mão: fechada no cajado (direita) ou aberta relaxada (esquerda). O cajado, no repouso, corre no eixo Y.
    def mao(P, s=s, C=C, fecha=(l == "D")):
        m = np.array((MAO[0] * s, MAO[1], MAO[2])); d = cap(P, C + (0, 0, .06), C - (0, 0, .015), .034, .03)
        d = uni(d, caixa(P, m + (.026 * s, 0, .026), (.019, .046, .046), .017), .03)
        for k in range(4):
            y = m[1] + (k - 1.5) * -.0235; r = (.0118, .0128, .0128, .0125)[k]; w = .024
            pts = [(m[0] + .026 * s, y, m[2] - .01), (m[0] + .02 * s, y, m[2] - .034), (m[0] - .008 * s, y, m[2] - .04), (m[0] - .03 * s, y, m[2] - .022), (m[0] - .026 * s, y, m[2] + .0)] if fecha else \
                  [(m[0] + .026 * s, y, m[2] - .01), (m[0] + .024 * s, y * 1.05 - .002, m[2] - .047), (m[0] + .01 * s, y * 1.08 - .003, m[2] - (.078 if k in (1, 2) else .068))]
            d = uni(d, curva(P, pts, r + .001, r - .002, .006), .007)
        pol = [(m[0] + .012 * s, m[1] + .03, m[2] + .05), (m[0] - .02 * s, m[1] + .046, m[2] + .03), (m[0] - .036 * s, m[1] + .03, m[2] + .002)] if fecha else [(m[0] + .018 * s, m[1] + .035, m[2] + .05), (m[0] + .0 * s, m[1] + .06, m[2] + .022), (m[0] - .01 * s, m[1] + .068, m[2] - .008)]
        return uni(d, curva(P, pol, .016, .011, .008), .014)
    massa("mao", mao, (MAO[0] * s - .09, -.07, .62), (MAO[0] * s + .09, .14, .9), .0042, pele, "mao_" + l, .25)
    def pulso(u, v, C=C, B=B): a = -u * math.tau; c = B + (C - B) * (.8 + .22 * v); r = .046 + .006 * math.cos(v * math.tau); return (c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2])
    pano("pulso", pulso, 24, 6, ouro, "ante_" + l, True, .008)

# ------------------------------------------------------------------ manto dos ombros, lenço, capa
def manto(u, v):
    a = math.pi / 2 + .2 + u * (math.tau - .4); h = v ** .9; ponta = .5 + .5 * math.cos(a * 8); rx = float(np.interp(v, [0, .25, .5, .8, 1], [.085, .17, .245, .282, .295])); ry = float(np.interp(v, [0, .25, .5, .8, 1], [.085, .135, .172, .2, .212]))
    d = .009 * v * math.sin(a * 11); z = 1.375 - float(np.interp(v, [0, .25, .5, .8, 1], [0, .045, .1, .19, .245])) - .028 * v ** 4 * ponta + .03 * abs(math.sin(a)) * -v; return ((rx + d) * math.cos(a), (ry + d) * math.sin(a) - .012, z)
def p_manto(P): t = sm(.2, .3, np.abs(P[:, 0])) * .45; return {"tronco": 1 - t, "braco_D": t * (P[:, 0] > 0), "braco_E": t * (P[:, 0] < 0)}
pano("manto", manto, 88, 22, material("manto", img=tecido(CORES["pano2"], 1024, 256, "bl")), p_manto, False, .014)
def lenco(u, v):
    a = -u * math.tau; b = v * math.tau; r = .034 * (1 + .16 * math.sin(a * 3 + b * 2) + .1 * math.sin(b * 5 + a)); R = .105; return ((R + r * 1.1 * math.cos(b)) * math.cos(a) * 1.05, (R + r * 1.1 * math.cos(b)) * math.sin(a) - .005, 1.355 - r * 1.15 * math.sin(b) - .025 * math.sin(a))
pano("lenco", lenco, 48, 18, material("lenco", CORES["lenco"], rug=.9), "tronco", True, 0)
massa("fecho", lambda P: np.maximum(elip(P, (0, .175, 1.27), (.036, .016, .036)), -elip(P, (0, .19, 1.27), (.021, .02, .021))), (-.05, .14, 1.22), (.05, .2, 1.32), .003, ouro, "tronco", .35)
massa("gema_f", lambda P: elip(P, (0, .178, 1.27), (.021, .014, .021)), (-.03, .15, 1.23), (.03, .2, 1.31), .003, gema, "tronco", .4)
def capa(u, v):
    s = 1 - u * 2; z = 1.3 - 1.12 * v - .03 * v * math.cos(s * 3); w = .15 + .27 * v ** .75; y = -float(np.interp(z, cz[::-1], [-q for q in cy[::-1]])) if False else -float(np.interp(-z, [-q for q in cz], [-q for q in cy])) * -1
    f = (.03 * v ** .8 + .006) * (math.cos(s * 11 + .4) + .35 * math.sin(s * 19 + v * 3)); return (w * s, -abs(y) - .015 - f + (.1 + .16 * v) * abs(s) ** 2.6, z)
pano("capa", capa, 72, 56, material("capa", img=tecido(CORES["pano2"], 512, 1024, "bl", True)), p_capa, False, .014)
# tomo preso nas costas da cintura (aparece quando a capa voa)
massa("tomo", lambda P: caixa(P, (0, -.18, .93), (.075, .03, .05), .01), (-.1, -.24, .86), (.1, -.13, 1.), .005, couro, "quadril", .2)

# ------------------------------------------------------------------ cajado (feito em pé e deitado no eixo Y)
Tcj = Matrix.Translation(MAO) @ Matrix.Rotation(-math.pi / 2, 4, "X")
mad = material("madeira", (122, 80, 46), rug=.8)
def vara(P):
    pts = [(.012 * math.sin(k * 1.3), .012 * math.cos(k * 1.7), -.78 + k * .155) for k in range(11)]; pts[4] = (0, 0, -.16); pts[5] = (0, 0, -.005); pts[6] = (0, 0, .15); d = curva(P, pts, .015, .021, .012)
    for z in (-.55, .33, .62): d = uni(d, elip(P, (.008, .004, z), (.028, .027, .03)), .02)
    # galhos que abraçam o cristal
    for g in range(3):
        a0 = g * math.tau / 3; gal = [(math.cos(a0 + k * .24) * R, math.sin(a0 + k * .24) * R, z) for k, (R, z) in enumerate([(.01, .74), (.055, .8), (.088, .87), (.09, .95), (.062, 1.03), (.03, 1.085), (.045, 1.12)])]; d = uni(d, curva(P, gal, .02, .005, .012), .015)
    an = np.arctan2(P[..., 1], P[..., 0]); return d + .0022 * np.sin(an * 4 + P[..., 2] * 45)
massa("vara", vara, (-.13, -.13, -.82), (.13, .13, 1.15), .0055, mad, "cajado", .22, Tcj)
for z in (-.77, -.2, .19, .72): massa("anel", lambda P, z=z: np.maximum(L(P[..., :2]) - .028, np.abs(P[..., 2] - z) - .014) - .003, (-.045, -.045, z - .03), (.045, .045, z + .03), .003, ouro, "cajado", .3, Tcj)
V = [(0, 0, .82), *[(.042 * math.cos(k * math.pi / 3), .042 * math.sin(k * math.pi / 3), z) for z in (.89, .95) for k in range(6)], (0, 0, 1.03)]
F = [f for k in range(6) for f in ((0, 1 + (k + 1) % 6, 1 + k), (1 + k, 1 + (k + 1) % 6, 7 + (k + 1) % 6, 7 + k), (7 + k, 7 + (k + 1) % 6, 13))]
o = objeto("cristal", [Tcj @ Vector(v) for v in V], F, material("cristal", (255, 255, 255), rug=.1, emis=3.), "cajado")
for p in o.data.polygons: p.use_smooth = False

# ------------------------------------------------------------------ sombra pintada (oclusão por raios) nos vértices
from mathutils.bvhtree import BVHTree
vs, fs = [], []
for o in partes:
    b = len(vs); vs += [v.co[:] for v in o.data.vertices]; fs += [[b + i for i in p.vertices] for p in o.data.polygons]
bvh = BVHTree.FromPolygons(vs, fs); rg = np.random.default_rng(1); dirs = rg.normal(size=(20, 3)); dirs /= np.linalg.norm(dirs, axis=1)[:, None]
for o in partes:
    ca = o.data.color_attributes.new("ao", "BYTE_COLOR", "POINT"); emis = o.data.materials[0].name in ("cristal", "gema", "olho", "iris", "pupila")
    for i, v in enumerate(o.data.vertices):
        n = v.normal; livre = 0.
        if not emis:
            for d in dirs:
                d = Vector(d); d = d if d.dot(n) > 0 else -d; h = bvh.ray_cast(v.co + n * .005, d, .22); livre += 1 if h[0] is None else (h[3] / .22) ** .7
        k = 1. if emis else .42 + .58 * min(1, livre / 20 * 1.15)
        ca.data[i].color = (k, k * .985 + .0, k * .97 + .03, 1)
    o.data.color_attributes.active_color = ca
# junta tudo num corpo só
bpy.ops.object.select_all(action="DESELECT")
for o in partes: o.select_set(True)
bpy.context.view_layer.objects.active = partes[0]; bpy.ops.object.join(); corpo = partes[0]; corpo.name = "corpo"
corpo.parent = rig; md = corpo.modifiers.new("esq", "ARMATURE"); md.object = rig
print("triângulos:", sum(len(p.vertices) - 2 for p in corpo.data.polygons), "materiais:", len(corpo.data.materials))

# ------------------------------------------------------------------ animações (ângulos em graus, nos eixos do mundo; +x leva para a frente)
def R(x=0, y=0, z=0): return (Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X"))
rig.animation_data_create(); cena.render.fps = 30
for pb in rig.pose.bones: pb.rotation_mode = "QUATERNION"
def anima(nome, dur, pose, passo=2):
    ac = bpy.data.actions.new(nome); rig.animation_data.action = ac
    for q in range(0, dur + 1, passo):
        P = pose(q / dur); G = {}
        for n, (_, _, pai) in OSSOS.items():
            Gp = G[pai] if pai else Matrix.Identity(3); r = P.get(n, R())
            if n == "cajado": r = Gp.inverted() @ P["cajado"]                    # o cajado recebe a inclinação final
            G[n] = Gp @ r; pb = rig.pose.bones[n]; M = pb.bone.matrix_local.to_3x3(); pb.rotation_quaternion = (M.inverted() @ r @ M).to_quaternion(); pb.keyframe_insert("rotation_quaternion", frame=q)
        pb = rig.pose.bones["quadril"]; pb.location = pb.bone.matrix_local.to_3x3().inverted() @ Vector(P.get("_pos", (0, 0, 0))); pb.keyframe_insert("location", frame=q)
    tr = rig.animation_data.nla_tracks.new(); tr.name = nome; tr.strips.new(nome, 0, ac); rig.animation_data.action = None; tr.mute = True
    return ac
S, Cc, T = math.sin, math.cos, math.tau
def cajado(x=0, y=0): return R(0, y) @ R(90 + x)
def parado(t):
    b = S(t * T); c = Cc(t * T)
    return {"_pos": (0.008 * b, 0, -.012 - .006 * c), "quadril": R(0, 1.2 * b, 4), "tronco": R(-1.5 - 1.2 * c, -1.2 * b, -3), "cabeca": R(1.5 * c, 0, 3 + 4 * b), "chapeu": R(3 * b),
            "coxa_D": R(7, 3, -4), "canela_D": R(-9), "pe_D": R(2, -3), "coxa_E": R(-3, -4, 8), "canela_E": R(-6), "pe_E": R(9, 4),
            "braco_D": R(26 + 2 * c, -8), "ante_D": R(66, 0, 10), "cajado": cajado(-4 + b, 4), "braco_E": R(6 + 2 * c, 9), "ante_E": R(28 + 3 * b, 0, 6), "mao_E": R(8),
            "cabelo": R(-2 + 2 * b), **{"capa%d" % k: R(-1 - 2 * S(t * T - k * .9), 0, 1.2 * S(t * T - k)) for k in range(4)}}
def correr(t):
    s = S(t * T); c = Cc(t * T); d = {}
    for l, f in (("D", 0), ("E", .5)):
        a = S((t + f) * T); k = Cc((t + f) * T)
        d["coxa_" + l] = R(12 + 42 * a); d["canela_" + l] = R(-18 - 62 * max(0, k) ** 1.2 - 12 * max(0, -a)); d["pe_" + l] = R(14 * a - 6 * k)
    return {**d, "_pos": (0, 0, -.03 + .035 * abs(Cc(t * T + .5))), "quadril": R(-9, 2 * c, 9 * s), "tronco": R(-7, 0, -17 * s), "cabeca": R(12, 0, 8 * s), "chapeu": R(-10 + 5 * S(2 * t * T)), "cabelo": R(-22 + 7 * S(2 * t * T - 1)),
            "braco_D": R(24 - 14 * s, -14), "ante_D": R(72), "cajado": cajado(-24 - 6 * s, 6), "braco_E": R(-4 + 44 * s, 12), "ante_E": R(62 + 16 * s, 0, 8), "mao_E": R(10),
            **{"capa%d" % k: R([-24, -14, -8, -2][k] + 9 * S(2 * t * T - k * 1.1), 0, 5 * S(t * T - k)) for k in range(4)}}
def ar(t):
    b = S(t * T); return {"quadril": R(-5), "tronco": R(-3), "cabeca": R(4), "coxa_D": R(52), "canela_D": R(-72), "pe_D": R(-18), "coxa_E": R(-12), "canela_E": R(-38), "pe_E": R(-28), "chapeu": R(12), "cabelo": R(-30 + 5 * b),
            "braco_D": R(42, -26), "ante_D": R(58), "cajado": cajado(-14, 12), "braco_E": R(18, 58), "ante_E": R(30), "mao_E": R(10, -20), **{"capa%d" % k: R([-34, -20, -12, -6][k] + 7 * S(t * T - k)) for k in range(4)}}
def chaves(tab):
    def f(t):
        i = max(j for j in range(len(tab)) if tab[j][0] <= t); a = tab[i]; b = tab[min(i + 1, len(tab) - 1)]; k = 0 if b[0] == a[0] else float(sm(a[0], b[0], np.array(t))); r = {}
        for n in a[1]:
            r[n] = tuple(x + (y - x) * k for x, y in zip(a[1][n], b[1][n])) if n == "_pos" else a[1][n].to_quaternion().slerp(b[1][n].to_quaternion(), k).to_matrix()
        return r
    return f
P0 = parado(0)
P1 = {**P0, "_pos": (0, -.03, -.05), "tronco": R(8, 0, -26), "cabeca": R(-4, 0, 22), "braco_D": R(-30, -34), "ante_D": R(96), "cajado": cajado(28, -14), "braco_E": R(70, 14), "ante_E": R(34, 0, 10), "capa0": R(-10), "capa1": R(-8)}
P2 = {**P0, "_pos": (0, .05, -.06), "quadril": R(-4, 0, 8), "tronco": R(-13, 0, 22), "cabeca": R(8, 0, -22), "coxa_D": R(-16), "canela_D": R(-14), "pe_D": R(20), "coxa_E": R(34), "canela_E": R(-30), "pe_E": R(2),
      "braco_D": R(104, -8), "ante_D": R(14), "cajado": cajado(-50, 0), "braco_E": R(-34, 46), "ante_E": R(34), "chapeu": R(-16), "cabelo": R(-26), "capa0": R(-20), "capa1": R(-12), "capa2": R(-6), "capa3": R(6)}
P3 = {**P2, "_pos": (0, .04, -.05), "tronco": R(-10, 0, 18), "cajado": cajado(-44, 0), "capa0": R(-14), "capa1": R(-12), "chapeu": R(8)}
anima("parado", 90, parado, 5); anima("correr", 20, correr, 1); anima("ar", 30, ar, 3)
anima("magia", 24, chaves([(0, P0), (.22, P1), (.42, P2), (.7, P3), (1, P0)]), 1)

for q in rig.animation_data.nla_tracks: q.mute = False
if os.environ.get("LEVE"):                                   # versão de celular: menos triângulos, texturas menores
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        d = o.modifiers.new("leve", "DECIMATE"); d.ratio = .12; bpy.ops.object.modifier_move_to_index(modifier=d.name, index=0); bpy.ops.object.modifier_apply(modifier=d.name)
        print("leve", o.name, len(o.data.polygons))
    for im in bpy.data.images:
        if im.size[0] > 512: im.scale(512, 512 * im.size[1] // im.size[0])
bpy.ops.object.select_all(action="SELECT")
os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_yup=True, export_animations=True, export_animation_mode="NLA_TRACKS", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_image_format="AUTO", export_materials="EXPORT")
print("salvo", SAIDA, os.path.getsize(SAIDA) // 1024, "KB")

# ------------------------------------------------------------------ fotos de conferência
if FOTOS:
    os.makedirs(FOTOS, exist_ok=True); cena.render.engine = "CYCLES"; cena.cycles.samples = 14; cena.cycles.use_denoising = True; cena.cycles.max_bounces = 3
    cena.render.resolution_x, cena.render.resolution_y = 560, 760; cena.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); cena.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.42, .55, .75, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .8
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); sol.data.energy = 3.2; sol.data.angle = .1; cena.collection.objects.link(sol)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); cena.collection.objects.link(cam); cena.camera = cam
    def foto(nome, anim, q, ang, dist=4.3, z=1.12, lente=50):
        for t in rig.animation_data.nla_tracks: t.mute = t.name != anim
        cena.frame_set(q); a = math.radians(ang); cam.data.lens = lente; cam.location = (S(a) * dist, Cc(a) * dist, z + dist * .12); cam.rotation_euler = (Vector((0, 0, z)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sol.rotation_euler = (math.radians(48), 0, math.pi - a + .7); cena.render.filepath = os.path.join(FOTOS, nome + ".png"); bpy.ops.render.render(write_still=True)
    foto("1_frente", "parado", 0, 22); foto("2_costas", "parado", 0, 195); foto("3_rosto", "parado", 0, 25, 1.7, 1.58); foto("4_correr", "correr", 5, 245); foto("5_magia", "magia", 11, 60); foto("6_correr_costas", "correr", 15, 180)
