"""Movimentos das pessoas: captura de ator (CMU) no nosso esqueleto, mais braços por cinemática inversa onde a cena pede (arco, montaria).
Grava modelos/gente.glb = esqueleto + rosto + 17 animações."""
from pessoa import *; from captura import _rot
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
def suave(t, a, b): return sst(a, b, t)
def clipes():
    c, O, tec = Pessoa.base(); K = caps(1.12); A = Ator(O, {'cabeca': 8}, tec, K); up = (-.30, -.72, -.62)
    P = A.ciclo('02_07', 2105, 2250, 80, 140, vel=.45, espelho=True); t = np.arange(P.n) / (P.n - 1) * T2; A.soma(P, 'peito', 2.6 * np.sin(2 * t)); A.soma(P, 'coluna', 2.5 * np.sin(t), 'Z'); A.soma(P, 'cabeca', 6 * np.sin(t + .7), 'Z'); P.raiz[:, 0] += .022 * np.sin(t); P.raiz[:, 2] -= .010 * (1 - np.cos(2 * t)); segura(A, P, (-.28, -.80, -.30), q=.7)
    W = A.ciclo('02_01', 20, 320, 110, 150, vel=1.1); R = Ator(O, {'cabeca': 5, 'coluna': 4, 'peito': 3}, tec, K).ciclo('09_01', 8, 146, 70, 96, vel=1.05); segura(A, W, (-.30, -.62, -.70), q=.85); segura(A, R, (-.45, -.45, -.62), q=.8); cl = dict(parado=P, andar=W, correr=R)
    qz = c.J['upperleg01.L'][0][2]; ik(A, P, '.L', np.column_stack((.33 + .008 * np.sin(t), np.full(P.n, -.13), qz + .02 + .008 * np.sin(2 * t))), (.7, .8, -.3), q=.9); ik(A, P, '.R', np.column_stack((-.34 + .008 * np.sin(t), np.full(P.n, -.20), qz + .09 + .010 * np.sin(2 * t))), (-.7, .8, -.3), q=.9); segura(A, P, (-.30, -.86, .30), q=.85)   # guarda aberta: mãos longe do corpo
    cl['parado'] = P
    g = lambda nome, r, **k: A.golpe(nome, r, P, **k)
    cl['golpe1'] = g('02_07', [(1786, 0), (1835, .14), (1865, .24), (1895, .36), (1945, .66)], bate=1865, espelho=True, ent=.08, sai=.22); cl['golpe2'] = g('02_08', [(1045, 0), (1100, .18), (1145, .30), (1170, .44), (1205, .78)], bate=1145, ent=.08, sai=.24)
    y1 = np.arange(cl['golpe1'].n) / 30; er = suave(y1, .06, .20) * (1 - suave(y1, .42, .62)); [A.soma(cl['golpe1'], b, -12 * er) for b in ('coluna', 'peito')]
    cl['girar'] = g('124_07', [(300, 0), (322, .20), (341, .30), (380, .48), (440, .80)], bate=339, ent=.08, sai=.24); cl['conjurar'] = g('02_09', [(200, 0), (232, .13), (268, .24), (300, .40), (340, .66)], bate=268, ent=.08, sai=.22)
    cl['invocar'] = g('120_03', [(587, 0), (640, .18), (684, .36), (733, .52), (782, .66), (930, 1.05)], bate=782, ent=.10, sai=.28); cl['dano'] = tranco(A, P, .36, .8); cl['morrer'] = g('90_18', [(64, 0), (100, .26), (140, .55), (240, 1.2)], sai=0, bate=70, preso=False)
    e = g('02_05', [(130, 0), (152, .12), (180, .22), (205, .34), (240, .56)], bate=180, ent=.06, sai=.18); y = np.arange(e.n) / 30; av = suave(y, .10, .22) * (1 - suave(y, .32, .54)); e.raiz[:, 1] -= .16 * av; e.raiz[:, 2] -= .05 * av; ik(A, e, '.L', A.fk(e)['pe.L'] + np.array((0, -.12, 0)) * av[:, None], (0, -1, 0), 'coxa', av, False); mira(A, e, .14, .34, (-.02, -.99, .02), e=.06); A.chao(e); cl['estocada'] = e
    s = g('02_04', [(80, 0), (100, .14), (125, .32), (150, .52), (190, .70), (240, .90)], bate=125, ent=.08, sai=.16, preso=True); segura(A, s, (-.35, -.6, .35), q=.8); cl['saltar'] = s
    for n, src, r in (('cortar', '124_07', [(296, 0), (318, .26), (341, .44), (372, .60), (420, 1.0)]), ('minerar', '79_01', [(57, 0), (95, .28), (114, .42), (133, .52), (150, .66), (215, 1.0)])):
        k = g(src, r, bate=r[2][0], ent=.12, sai=.26); k.laco = True; y = np.arange(k.n) / 30; w = suave(y, .02, .14) * (1 - suave(y, .84, .98)); X = A.fk(k); h = X['mao.R'] + np.einsum('nij,j->ni', k.D['arma.R'], A.dir['arma.R'] / np.linalg.norm(A.dir['arma.R'])) * -.16; ik(A, k, '.L', h, (.6, .2, -1), q=w * .9); cl[n] = k
    co = g('02_06', [(1050, 0), (1100, .30), (1154, .52), (1175, .66), (1226, 1.05)], bate=1154, ent=.14, sai=.20); co.laco = True; cl['colher'] = co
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
