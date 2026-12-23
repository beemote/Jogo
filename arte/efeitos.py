"""Malhas das magias (feitas no Blender): cada uma tem UV pensada para o shader que faz a energia correr."""
from oficina import *
C, S, T2 = math.cos, math.sin, math.tau; L = {}
def malha(n, V, F, U):
    me = bpy.data.meshes.new(n); me.from_pydata([tuple(v) for v in V], [], [tuple(f) for f in F]); u = me.uv_layers.new(name='UV'); 
    for p in me.polygons:
        p.use_smooth = True
        for l in p.loop_indices: u.data[l].uv = U[me.loops[l].vertex_index]
    o = bpy.data.objects.new(n, me); bpy.context.collection.objects.link(o); L[n] = o
def grade(n, f, a, b):
    """superfície f(u,v) -> ponto; u ao longo, v na largura"""
    V = []; U = []; F = []
    for i in range(a + 1):
        for j in range(b + 1): V.append(f(i / a, j / b)); U.append((i / a, j / b))
    F = [(i * (b + 1) + j, (i + 1) * (b + 1) + j, (i + 1) * (b + 1) + j + 1, i * (b + 1) + j + 1) for i in range(a) for j in range(b)]; malha(n, V, F, U)
limpar(); sm = lambda t: math.sin(math.pi * t)
# cortes: crescente de 200 graus (raio 1), fina nas pontas, com leve inclinação
def corte(u, v): a = math.radians(-190 + 200 * u); w = .42 * sm(u) ** .6; r = 1 - w * (1 - v); return (C(a) * r, S(a) * r, .10 * math.sin(u * 3.1) + .05 * v)
grade('corte', corte, 28, 4)
grade('giro', lambda u, v: (C(u * T2) * (.45 + .55 * v), S(u * T2) * (.45 + .55 * v), .16 * v), 40, 4)
grade('anel', lambda u, v: (C(u * T2) * (.72 + .28 * v), S(u * T2) * (.72 + .28 * v), 0), 48, 3)
grade('onda', lambda u, v: (C(u * T2) * (1 + .12 * sm(v)), S(u * T2) * (1 + .12 * sm(v)), v * .5), 40, 5)
grade('coluna', lambda u, v: (C(u * T2), S(u * T2), v), 28, 6)
grade('redemoinho', lambda u, v: (C(u * T2) * (.28 + .72 * v ** 1.4), S(u * T2) * (.28 + .72 * v ** 1.4), v * 2.2), 28, 10)
grade('cupula', lambda u, v: (C(u * T2) * C(v * math.pi / 2), S(u * T2) * C(v * math.pi / 2), S(v * math.pi / 2)), 32, 10)
grade('esfera', lambda u, v: (C(u * T2) * S(v * math.pi), S(u * T2) * S(v * math.pi), -C(v * math.pi)), 24, 14)
grade('disco', lambda u, v: (C(u * T2) * v, S(u * T2) * v, 0), 40, 5)
grade('cone', lambda u, v: (S(math.radians(-35 + 70 * u)) * v, -C(math.radians(-35 + 70 * u)) * v, 0), 24, 8)
grade('faixa', lambda u, v: ((v - .5), -u, 0), 12, 2)
grade('espiral', lambda u, v: (C(u * T2 * 2.2) * (1 - .35 * u), S(u * T2 * 2.2) * (1 - .35 * u), u * 1.7 + v * .24), 60, 2)
grade('chama', lambda u, v: (C(u * T2) * .5 * sm(.12 + .86 * v ** .7) * (1 + .15 * S(u * T2 * 3)), S(u * T2) * .5 * sm(.12 + .86 * v ** .7) * (1 + .15 * S(u * T2 * 3)), v * 1.6), 18, 10)
def asa(u, v): a = u * 1.9; return (.25 + 1.5 * S(a * .8) * (1 - .1 * v), .35 + .25 * u, 1.2 + 1.0 * S(a) - v * (.95 * sm(.15 + .8 * u) + .1 * abs(S(u * 16))))
grade('asa', asa, 24, 5)
# sólidos: lascas, espinhos, meteoro, broca, flor, raiz, espada de luz
def solido(n, f): d = Duro(5); f(d); q = d.pronto(n); malha(n, q['V'], q['F'], [(float(v[2]), float(v[0] * .3 + .5)) for v in q['V']])
solido('espinho', lambda d: [d.cristal((0, 0, -.2), (.05, 0, 1.6), .22, '#ffffff'), d.cristal((.14, .05, -.2), (.42, .12, .95), .14, '#ffffff'), d.cristal((-.12, .1, -.2), (-.38, .22, .8), .13, '#ffffff'), d.cristal((0, -.15, -.2), (-.05, -.42, .62), .11, '#ffffff')])
solido('lasca', lambda d: d.cristal((0, .45, 0), (0, -.75, 0), .13, '#ffffff'))
solido('rochedo', lambda d: [d.pedra((0, 0, 0), .5, '#ffffff', irr=.16, det=4), d.pedra((.3, .1, .2), .28, '#ffffff'), d.pedra((-.25, -.2, .12), .26, '#ffffff')])
solido('placa', lambda d: [d.pedra((.1 * i - .2, .12 * (i % 2), .3 + .1 * i), (.22, .16, .55), '#ffffff', irr=.12) for i in range(4)])
solido('lamina', lambda d: [d._por([(-.26, 0, .1), (0, -.09, .1), (.26, 0, .1), (0, .09, .1), (-.20, 0, 2.0), (0, -.07, 2.0), (.20, 0, 2.0), (0, .07, 2.0), (0, 0, 2.6)], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 8), (5, 6, 8), (6, 7, 8), (7, 4, 8)], '#ffffff'), d.cristal((0, 0, .08), (.62, 0, .26), .11, '#ffffff'), d.cristal((0, 0, .08), (-.62, 0, .26), .11, '#ffffff'), d.cil((0, 0, -.5), (0, 0, .1), .07, .06, '#ffffff'), d.pedra((0, 0, -.58), .13, '#ffffff')])
def raizes(d):
    for k in range(6):
        a = k * 1.047; p = np.array([C(a) * .9, S(a) * .9, -.1])
        for i in range(5): q = np.array([C(a + .25 * i) * (.9 - .17 * i), S(a + .25 * i) * (.9 - .17 * i), .1 + .5 * S(i * .7)]); d.cil(tuple(p), tuple(q), .11 - .018 * i, .10 - .02 * i, '#ffffff', n=6); p = q
solido('raizes', raizes)
solido('folha', lambda d: d._por([(0, .3, 0), (.12, 0, .04), (0, -.3, 0), (-.12, 0, .04)], [(0, 1, 2, 3), (3, 2, 1, 0)], '#ffffff'))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=sys.argv[1] + '/efeitos.glb', export_format='GLB', use_selection=True, export_apply=True, export_materials='NONE', export_animations=False); print(len(L), 'malhas'); sys.stdout.flush(); os._exit(0)
