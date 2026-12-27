"""Movimentos das pessoas: captura de ator (CMU) no nosso esqueleto, mais braços por cinemática inversa onde a cena pede (arco, montaria).
Grava modelos/gente.glb = esqueleto + rosto + 22 animações."""
from pessoa import *; from captura import _rot, X3
def ik(A, c, l, alvo, polo, membro='braco', q=1., solta=True):
    """Leva a mão (ou o pé) até alvo (n,3) no mundo; polo = lado para onde o cotovelo/joelho aponta."""
    a, b, m = {'braco': ('braco', 'antebraco', 'mao'), 'coxa': ('coxa', 'canela', 'pe')}[membro]; a, b, m = a + l, b + l, m + l; P = A.fk(c); al = np.broadcast_to(np.asarray(alvo, float), (c.n, 3)); q = np.broadcast_to(np.asarray(q, float), (c.n,))[:, None]; al = P[m] * (1 - q) + al * q
    L1, L2 = np.linalg.norm(A.dir[a]), np.linalg.norm(A.dir[b]); d = al - P[a]; D = np.linalg.norm(d, axis=1); D_ = np.clip(D, .05, (L1 + L2) * .995); u = d / D[:, None]; k = (L1 ** 2 + D_ ** 2 - L2 ** 2) / (2 * L1 * D_); ang = np.arccos(np.clip(k, -1, 1)); po = np.broadcast_to(np.asarray(polo, float), (c.n, 3)); po = po - (po * u).sum(1)[:, None] * u; po /= np.linalg.norm(po, axis=1)[:, None] + 1e-9
    cot = P[a] + u * (L1 * np.cos(ang))[:, None] + po * (L1 * np.sin(ang))[:, None]; fim = P[a] + u * D_[:, None]; v1 = np.einsum('nij,j->ni', c.D[a], A.dir[a]); R1 = arco(v1, cot - P[a]); Rm = c.D[m].copy(); D1 = R1 @ c.D[a]; v2 = np.einsum('nij,j->ni', R1 @ c.D[b], A.dir[b]); R2 = arco(v2, fim - cot); w = q[:, None]; nova = {a: D1, b: R2 @ R1 @ c.D[b]}
    for o, X in nova.items(): c.D[o] = orto(c.D[o] * (1 - w) + X * w)
    fi = [m] + (['arma' + l] if membro == 'braco' else ['ponta' + l])
    for o in fi: c.D[o] = (R2 @ R1 @ c.D[o]) if solta else c.D[o]
    return c
def pose(A, base, T): n = int(round(T * 30)) + 1; c = Clipe({b: np.repeat(base.D[b][:1], n, 0) for b in base.D}, np.repeat(base.raiz[:1], n, 0)); c.laco = False; return c, np.arange(n) / 30
# ---------------------------------------------------------------- ofícios: cada gesto é uma lista de poses (segundo, valores), braços e pernas por cinemática inversa
def eixo_arma(A):
    """Matriz de repouso do osso da arma (x = fio da lâmina, y = cabo) igual à que o Blender dá ao osso."""
    import bpy; from mathutils import Vector
    d = bpy.data.armatures.new('t'); o = bpy.data.objects.new('t', d); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT'); b = d.edit_bones.new('b'); b.head = Vector(A.cab['arma.R']); b.tail = Vector(A.cab['arma.R'] + A.dir['arma.R']); bpy.ops.object.mode_set(mode='OBJECT'); M = np.array(d.bones['b'].matrix_local.to_3x3()); bpy.data.objects.remove(o); bpy.data.armatures.remove(d); return M
def gesto(A, P, T, K, pes=((.17, -.24), (-.20, .16)), laco=True, joelho=None, mao2=-.17, polo=((.7, .3, -1), (-.7, .3, -1))):
    """K = [(t, col, tw, cab, raiz, mao direita, cabo, fio, mao esquerda ou None)]; col = curva para a frente, tw = giro (+ esquerda). mao2 = onde a esquerda pega no cabo."""
    from scipy.interpolate import PchipInterpolator as I
    c, y = pose(A, P, T); K = sorted(K, key=lambda k: k[0]); tt = np.array([k[0] for k in K]); X = [np.concatenate([np.atleast_1d(np.asarray(v, float)) for v in k[1:8]] + [np.asarray(k[8] if k[8] is not None else (0, 0, 0), float), [float(k[8] is not None)]]) for k in K]; X = np.array(X)
    if laco: tt = np.concatenate((tt[:-1] - T, tt, tt[1:] + T)); X = np.concatenate((X[:-1], X, X[1:]))
    v = I(tt, X)(y); col, tw, cab, rz, mr, cb, fi, ml, s2 = v[:, 0], v[:, 1], v[:, 2], v[:, 3:6], v[:, 6:9], v[:, 9:12], v[:, 12:15], v[:, 15:18], v[:, 18]
    for o in c.D: c.D[o] = np.repeat(np.eye(3)[None], c.n, 0)
    c.raiz = rz.copy(); A.soma(c, 'coluna', tw * .45, 'Z'); A.soma(c, 'peito', tw * .55, 'Z'); A.soma(c, 'cabeca', -tw * .8, 'Z'); q = .30 * tw; A.soma(c, 'quadril', q, 'Z')
    f = np.radians(tw + q); lado = np.stack((np.cos(f), np.sin(f), 0 * f), 1)   # dobra em torno do ombro, não do mundo
    def dobra(o, g):
        a = np.radians(g); k = lado; Kx = np.zeros((c.n, 3, 3)); Kx[:, 0, 1], Kx[:, 0, 2], Kx[:, 1, 0], Kx[:, 1, 2], Kx[:, 2, 0], Kx[:, 2, 1] = -k[:, 2], k[:, 1], k[:, 2], -k[:, 0], -k[:, 1], k[:, 0]; R = X3 + np.sin(a)[:, None, None] * Kx + (1 - np.cos(a))[:, None, None] * Kx @ Kx; alvo = {o}
        for b in A.ordem:
            if A.O[b][0] in alvo: alvo.add(b)
        for b in alvo: c.D[b] = R @ c.D[b]
    dobra('quadril', col * .30); dobra('coluna', col * .40); dobra('peito', col * .30); dobra('cabeca', cab - col * .55)
    for (l, s_), (x, yy) in zip((('.L', 1), ('.R', -1)), pes):
        h = A.cab['pe' + l][2] + (.09 if joelho == l else 0); ik(A, c, l, np.array((x, A.cab['pe' + l][1] + yy, h)), (s_ * .25, -1, -.2 if joelho == l else .1), 'coxa'); g = 48. if joelho == l else 0.; c.D['pe' + l] = _rot('X', np.full(c.n, g)); c.D['pe' + l] = _rot('Z', np.full(c.n, s_ * 14.)) @ c.D['pe' + l]; c.D['ponta' + l] = _rot('Z', np.full(c.n, s_ * 14.))
    cb = cb / np.linalg.norm(cb, axis=1)[:, None]; fi = fi - (fi * cb).sum(1)[:, None] * cb; fi /= np.linalg.norm(fi, axis=1)[:, None]; M = np.stack((fi, cb, np.cross(fi, cb)), 2) @ eixo_arma(A).T
    ik(A, c, '.R', mr, polo[1]); c.D['mao.R'] = M.copy(); c.D['arma.R'] = M.copy(); alvo = (mr + cb * mao2) * (1 - s2)[:, None] + ml * s2[:, None]; ik(A, c, '.L', alvo, polo[0]); c.laco = laco; return c
def lida(A, P):
    N_ = None; r = {}
    r['minerar'] = gesto(A, P, 1.10, [   # picareta: sobe por cima da cabeça, desce com o corpo todo, fica presa um instante
        (0, 16, 4, 0, (0, .02, -.05), (-.10, -.46, 1.02), (.05, -.95, -.05), (0, -.2, -1), N_), (.20, 0, -8, 0, (0, .05, -.02), (-.20, -.34, 1.40), (-.05, -.35, .95), (0, -1, -.3), N_), (.42, -16, -14, 6, (0, .09, .0), (-.15, -.06, 1.80), (.05, .80, .62), (0, -.6, .8), N_),
        (.55, 40, 6, 4, (0, -.10, -.15), (-.06, -.62, .86), (.03, -.90, -.42), (0, .4, -.9), N_), (.68, 42, 7, 4, (0, -.11, -.16), (-.06, -.62, .84), (.03, -.90, -.42), (0, .4, -.9), N_), (1.10, 16, 4, 0, (0, .02, -.05), (-.10, -.46, 1.02), (.05, -.95, -.05), (0, -.2, -1), N_)])
    r['cortar'] = gesto(A, P, 1.10, [   # machado: gira o tronco, bate de lado na altura da cintura
        (0, 14, -6, 0, (0, .02, -.05), (-.22, -.44, 1.06), (.10, -.95, .15), (1, .1, -.2), N_), (.40, 2, -52, 4, (-.03, .07, -.03), (-.40, .02, 1.40), (-.55, .55, .62), (.2, -.7, .5), N_), (.55, 20, 26, 0, (.02, -.07, -.11), (-.02, -.60, 1.02), (.32, -.94, -.06), (1, .3, -.25), N_),
        (.68, 21, 28, 0, (.02, -.07, -.11), (.0, -.60, 1.00), (.34, -.94, -.08), (1, .3, -.25), N_), (1.10, 14, -6, 0, (0, .02, -.05), (-.22, -.44, 1.06), (.10, -.95, .15), (1, .1, -.2), N_)], pes=((.24, -.20), (-.26, .12)))
    r['ceifar'] = gesto(A, P, 1.00, [   # foice: a esquerda junta o feixe, a direita corta rente ao chão puxando para dentro
        (0, 56, 4, 8, (0, .10, -.24), (-.40, -.52, .52), (-.35, -.90, -.20), (1, -.3, 0), (.14, -.66, .62)), (.30, 60, -16, 10, (0, .11, -.26), (-.58, -.42, .46), (-.70, -.68, -.18), (.7, -.7, 0), (.12, -.74, .54)), (.52, 64, 22, 8, (0, .06, -.30), (.02, -.58, .38), (.30, -.93, -.18), (1, .3, 0), (.18, -.66, .52)),
        (.72, 46, 26, 4, (0, .08, -.22), (.06, -.50, .56), (.45, -.85, .05), (1, .4, 0), (.30, -.50, .80)), (1.00, 56, 4, 8, (0, .10, -.24), (-.40, -.52, .52), (-.35, -.90, -.20), (1, -.3, 0), (.14, -.66, .62))], pes=((.22, -.26), (-.22, .20)))
    f = lambda t, a, b: (t, 50 + a * 8, 6 + a * 12, 10, (0, .04, -.47 + a * .02), (-.12 + a * .17, -.52 - b * .13, .38 + b * .09), (.25 + a * .15, -.86, -.42), (.2, -.3, -1), (.20, -.58, .30 - a * .02))
    r['esfolar'] = gesto(A, P, .90, [f(0, 0, 0), f(.16, -1, 1), f(.34, 1, -1), f(.50, -.6, .8), f(.68, 1, -.6), f(.90, 0, 0)], pes=((.20, -.30), (-.18, .34)), joelho='.R')
    b = lambda t, a: (t, 4 + a, -10 + a, 0, (0, .02, -.03 - .004 * a), (-.10, -.36, 1.05 + .006 * a), (.06, -.84, .50 + .02 * a), (0, .5, .84), N_)
    r['pescar'] = gesto(A, P, 2.4, [b(0, 0), b(.6, 1), b(1.2, 0), b(1.8, -1), b(2.4, 0)])
    r['lancar_vara'] = gesto(A, P, .95, [b(0, 0), (.34, -10, -32, 0, (0, .08, -.02), (-.34, .02, 1.50), (-.12, .78, .62), (0, .6, -.8), N_), (.52, 20, 8, -4, (0, -.08, -.08), (-.08, -.56, 1.22), (.05, -.98, .10), (0, .1, 1), N_), (.64, 18, 6, -4, (0, -.07, -.07), (-.08, -.54, 1.16), (.05, -.97, .20), (0, .2, 1), N_), b(.95, 0)], laco=False)
    z = lambda t, a: (t, -14 - a * 3, -14 + a * 4, 6, (0, .13 + .01 * a, -.13), (-.10 + .012 * a, -.32, 1.16 + .02 * a), (.06 + .05 * a, -.52, .85), (0, .85, .52), N_)
    r['fisgar'] = gesto(A, P, .60, [z(0, 0), z(.15, 1), z(.30, 0), z(.45, -1), z(.60, 0)], pes=((.20, -.30), (-.22, .20)))
    return r
def suave(t, a, b): return sst(a, b, t)
def clipes():
    c, O, tec = Pessoa.base(); K = caps(1.12); A = Ator(O, {'cabeca': 8}, tec, K); up = (-.30, -.72, -.62)
    P = A.ciclo('02_07', 2105, 2250, 80, 140, vel=.45, espelho=True); t = np.arange(P.n) / (P.n - 1) * T2; A.soma(P, 'peito', 2.6 * np.sin(2 * t)); A.soma(P, 'coluna', 2.5 * np.sin(t), 'Z'); A.soma(P, 'cabeca', 6 * np.sin(t + .7), 'Z'); P.raiz[:, 0] += .022 * np.sin(t); P.raiz[:, 2] -= .010 * (1 - np.cos(2 * t)); segura(A, P, (-.28, -.80, -.30), q=.7)
    W = A.ciclo('02_01', 20, 320, 110, 150, vel=1.1); R = Ator(O, {'cabeca': 5, 'coluna': 4, 'peito': 3}, tec, K).ciclo('09_01', 8, 146, 70, 96, vel=1.05); 
    for l in ('.L', '.R'): v = np.einsum('nij,j->ni', R.D['coxa' + l], A.dir['coxa' + l]); A.soma(R, 'coxa' + l, -.26 * np.degrees(np.arctan2(-v[:, 1], -v[:, 2])))   # passada mais larga: 5 m/s sem o pé patinar
    A.chao(R); segura(A, W, (-.30, -.62, -.70), q=.85); segura(A, R, (-.45, -.45, -.62), q=.8); cl = dict(parado=P, andar=W, correr=R)
    qz = c.J['upperleg01.L'][0][2]; ik(A, P, '.L', np.column_stack((.33 + .008 * np.sin(t), np.full(P.n, -.13), qz + .02 + .008 * np.sin(2 * t))), (.7, .8, -.3), q=.9); ik(A, P, '.R', np.column_stack((-.34 + .008 * np.sin(t), np.full(P.n, -.20), qz + .09 + .010 * np.sin(2 * t))), (-.7, .8, -.3), q=.9); segura(A, P, (-.30, -.86, .30), q=.85)   # guarda aberta: mãos longe do corpo
    cl['parado'] = P
    g = lambda nome, r, **k: A.golpe(nome, r, P, **k)
    cl['golpe1'] = g('02_07', [(1786, 0), (1835, .14), (1865, .24), (1895, .36), (1945, .66)], bate=1865, espelho=True, ent=.08, sai=.22); cl['golpe2'] = g('02_08', [(1045, 0), (1100, .18), (1145, .30), (1170, .44), (1205, .78)], bate=1145, ent=.08, sai=.24)
    y1 = np.arange(cl['golpe1'].n) / 30; er = suave(y1, .06, .20) * (1 - suave(y1, .42, .62)); [A.soma(cl['golpe1'], b, -12 * er) for b in ('coluna', 'peito')]
    cl['girar'] = g('124_07', [(300, 0), (322, .20), (341, .30), (380, .48), (440, .80)], bate=339, ent=.08, sai=.24); cl['conjurar'] = g('02_09', [(200, 0), (232, .13), (268, .24), (300, .40), (340, .66)], bate=268, ent=.08, sai=.22)
    cl['invocar'] = g('120_03', [(587, 0), (640, .18), (684, .36), (733, .52), (782, .66), (930, 1.05)], bate=782, ent=.10, sai=.28); cl['dano'] = tranco(A, P, .36, .8); cl['morrer'] = g('90_18', [(64, 0), (100, .26), (140, .55), (240, 1.2)], sai=0, bate=70, preso=False)
    e = g('02_05', [(130, 0), (152, .12), (180, .22), (205, .34), (240, .56)], bate=180, ent=.06, sai=.18); y = np.arange(e.n) / 30; av = suave(y, .10, .22) * (1 - suave(y, .32, .54)); e.raiz[:, 1] -= .16 * av; e.raiz[:, 2] -= .05 * av; ik(A, e, '.L', A.fk(e)['pe.L'] + np.array((0, -.12, 0)) * av[:, None], (0, -1, 0), 'coxa', av, False); mira(A, e, .14, .34, (-.02, -.99, .02), e=.06); A.chao(e); cl['estocada'] = e
    s = g('02_04', [(80, 0), (100, .14), (125, .32), (150, .52), (190, .70), (240, .90)], bate=125, ent=.08, sai=.16, preso=True); segura(A, s, (-.35, -.6, .35), q=.8); cl['saltar'] = s
    cl |= lida(A, P)
    # arco: corpo de lado, braço esquerdo firme à frente, a direita puxa a corda até o queixo e solta
    d, y = pose(A, P, .66); A.soma(d, 'coluna', -34 * suave(y, 0, .10) * (1 - suave(y, .48, .66)), 'Z'); A.soma(d, 'peito', -26 * suave(y, 0, .10) * (1 - suave(y, .48, .66)), 'Z'); [A.soma(d, o, 56 * suave(y, 0, .10) * (1 - suave(y, .48, .66)), 'Z') for o in ('cabeca',)]
    q = suave(y, .0, .10) * (1 - suave(y, .50, .66)); X = A.fk(d); om = X['braco.L']; alvo = om + np.array((-.02, -.60, .02)); ik(A, d, '.L', alvo, (.3, 0, -1), q=q); pu = suave(y, .08, .26); so = suave(y, .30, .36); cab = A.fk(d)['cabeca']; frente = alvo + (0, .12, 0); queixo = cab + np.array((-.06, -.02, .02)); mao = frente * (1 - pu)[:, None] + queixo * pu[:, None]; mao = mao + np.array((-.10, .14, .04)) * so[:, None]; ik(A, d, '.R', mao, (-1, .3, .2), q=q); segura(A, d, (0, -.15, 1), '.L', q); cl['disparar'] = d
    m, y = pose(A, P, .66); m.laco = True; b = np.sin(y / .66 * T2); z = c.J['upperleg01.L'][0][2]   # montado: sela no quadril, joelhos abertos, rédea nas mãos
    for o in m.D: m.D[o] = np.repeat(np.eye(3)[None], m.n, 0)
    m.raiz[:] = 0; m.raiz[:, 2] = -.10 + .022 * b; A.soma(m, 'coluna', 6 + 3 * b); A.soma(m, 'peito', 4 - 3 * b); A.soma(m, 'cabeca', -8 + 2 * b)
    for l, s_ in (('.L', 1), ('.R', -1)): ik(A, m, l, A.cab['pe' + l] * (0, 0, 0) + (s_ * .36, -.10, .42), (s_ * .55, -1, .1), 'coxa'); m.D['pe' + l] = _rot('X', np.full(m.n, 8.)); m.D['ponta' + l] = m.D['pe' + l].copy(); X = A.fk(m); ik(A, m, l, np.column_stack((np.full(m.n, s_ * .10), np.full(m.n, -.42), 1.10 + .012 * b)), (s_ * .8, .5, -1), 'braco')
    segura(A, m, (-.5, -.6, .3)); cl['montado'] = m; return A, cl
def fazer(raiz):
    limpar(); A, cl = clipes(); k = Kit(); gs = rosto(k); d = esculpe('gente_rosto', gs, 512, sombra=14, foco=(k.H, .16, 1.6)); o = leve(d, gs, f'{raiz}/texturas/c'); o.name = 'rosto'; o.data.name = 'rosto'; arm = esqueleto('Esqueleto', k.O); vestir_(o, arm)
    finaliza(A, arm, cl, dict(andar=1.4, correr=4.4, montado=3.)); exportar(f'{raiz}/modelos/gente.glb', [arm, o]); print('PRONTO esqueleto', {n: round((c.n - 1) / 30, 2) for n, c in cl.items()}, flush=True)
if __name__ == '__main__': fazer(sys.argv[1]); os._exit(0)
