"""Monstros feitos um a um: placas em camadas, juntas, espinhos e pintura que segue o desenho de cada peça.
O esqueleto e os golpes vêm da fauna; o corpo é todo construído aqui. uso: mestre.py <raiz> <nome> [px]"""
import os, sys; AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
from bestiario import *; import bestiario
from scipy.interpolate import CubicSpline, PchipInterpolator
lerp = lambda a, b, t: a + (b - a) * t
def mistura(c, d, m): return c + np.clip(m, 0, 1)[:, None] * (np.asarray(d) - c)
def pintor(fundo, meio, borda, fibra=1., meio_em=.55, borda_em=.88, manchas=.5, linhas=5, nervo=None, brilho=.34, veio=.6):
    """fio = (u -1..1, v 0..1, número da peça). Do fundo para a borda em fibras, com veio, risco, poro e quina gasta."""
    A, B, D = cor_(fundo), cor_(meio), cor_(borda); E = cor_(nervo) if nervo else None
    def f(P, N, c, h, q):
        u, v, k = q.T; k = np.round(k); K = k * 7.31
        fi = ruido(np.column_stack((u * 26 * fibra, v * 2.2, K)), 3); fg = ruido(np.column_stack((u * 9 * fibra, v * 1.3, K + 3)), 5); po = ruido(P * 38, 4); gr = ruido(P * 7, 9); mi = ruido(P * 110, 2)
        c = np.repeat(A[None], len(P), 0) * (1 + .30 * gr + .22 * fi + .12 * mi)[:, None]
        c = mistura(c, B * 1.0, sst(meio_em - .22, meio_em + .26, v + .20 * fi + .16 * fg)); c = c * (1 + .16 * fi)[:, None]
        w = np.abs(ruido(np.column_stack((u * 7 * fibra + .25 * gr, v * 2.4, K + 8)), 11)); vv = sst(.085, .0, w) * sst(.12, .4, v) * veio; c = mistura(c, np.minimum(B * 1.9 + .10, 1), vv * .75)   # veios
        if E is not None: ne = sst(.030, .0, np.abs(u + .02 * fg)) * sst(1., .5, v); c = mistura(c, E, ne * .8)
        pin = sst(.42, .62, po) * manchas; c = mistura(c, A * .45, pin * .7)
        m = sst(borda_em - .05, borda_em + .035, v + .055 * fi + .02 * mi); c = mistura(c, D * (1 + .16 * fi + .10 * mi)[:, None], m); so = sst(borda_em - .20, borda_em - .03, v) * (1 - m); c = c * (1 - .42 * so)[:, None]
        r = sst(.62, .80, fluxo(P, (.4, 1, .2), .0045, .07, 9)); c = mistura(c, np.minimum(c * 1.9 + .06, 1), r * .5)
        an = np.sin(v * linhas * T2 + 1.2 * fg); h = h + .0016 * fi + .0010 * fg - .0022 * pin + .0014 * vv + .0011 * an - .0012 * r + .0022 * m + .0005 * mi
        return np.clip(c, 0, 1), h
    def a(P, q, c): u, v, k = q.T; return np.clip(brilho + .13 * ruido(P * 9, 7) + .10 * ruido(P * 60, 8) + .26 * sst(borda_em - .04, borda_em + .04, v), .18, .95)
    return f, a
GRAU = .66   # densidade da malha (1 = estátua de vitrine)
q_ = lambda n, m: max(m, int(round(n * GRAU)))
class Mestre:
    def __init__(s, nome): s.f, cl, s.vento = F_[nome](nome); s.cl = cl; s.n = 0; s.f.pec = []; s.nome = nome; s.O = s.f.O; s.r = np.random.default_rng(7)
    def poe(s, m, X, UV, osso, tin, tinge=0., **a):
        V, F, N = m[:3]; s.n += 1; t = cKDTree(X.reshape(-1, 3)); q = UV.reshape(-1, 2)[t.query(V)[1]]; p = P_(V, F, 'mestre_', '#808080', osso, N=N, fio=np.column_stack((q, np.full(len(V), s.n))), pinta=tin[0], aspero=tin[1], tinge=tinge, **a)
        if len(m) > 3 and len(m[3]): p.bd = amostra(V, m[3])
        s.f.pec.append(p); return p
    def arco(s, y0, y1, z, w, h, osso, tin, ang=104, nu=27, nv=8, sobe=.05, pontas=((0, .22), (.45, .13), (1, .30)), quilhas=((0, .09), (.45, .06)), esp=.010, conico=.86, cai=0., eixo=None, tinge=0., bico=.10, verso=False):
        """Placa que abraça o corpo de y0 a y1; a beira final sobe e acaba em pontas."""
        nu, nv = q_(nu, 13) | 1, q_(nv, 6); U = np.linspace(-1, 1, nu); W = np.linspace(0, 1, nv) ** .85; X = np.zeros((nu, nv, 3)); UV = np.zeros((nu, nv, 2)); se = lambda x, e: np.sign(x) * abs(x) ** e
        for i, u in enumerate(U):
            th = math.radians(ang) * u; q = 1 + sum(a * math.exp(-((abs(u) - c) / .075) ** 2) for c, a in quilhas); pt = sum(a * max(0, 1 - abs(abs(u) - c) / .17) ** 1.25 for c, a in pontas)
            for j, v in enumerate(W): k = lerp(conico, 1., v ** .7) * (1 + (q - 1) * (.35 + .65 * v)) + sobe / h * sst(.62, 1., v) * .5; y = lerp(y0, y1, v) + (y1 - y0) * pt * v ** 2.2; X[i, j] = (w * k * se(S(th), .86), y, z + h * k * se(C(th), .88) - cai * v + bico * 0); UV[i, j] = u, v
        return s.poe(grade(X, False, esp, verso, V3(0, (y0 + y1) / 2, z)), X, UV, osso, tin, tinge), X
    def membro(s, Q, rx, ry, osso, tin, up=(0, 0, 1), seg=10, n=9, quina=.14, tinge=0., v0=0., v1=1.):
        """Peça roliça de seção variável com aresta em cima e embaixo; Q = pontos do eixo."""
        seg, n = q_(seg, 6), q_(n, 4); Q = np.array(Q, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; t /= t[-1]; T_ = np.linspace(0, 1, n); q = CubicSpline(t, Q)(T_) if len(Q) > 2 else Q[0] + (Q[1] - Q[0]) * T_[:, None]; r = [PchipInterpolator(np.linspace(0, 1, len(x)), x)(T_) for x in (rx, ry)]; d = nz(np.gradient(q, axis=0)); x = nz(np.cross(np.broadcast_to(up, d.shape), d)); y = np.cross(d, x); a = np.linspace(0, T2, seg + 1); k = 1 + quina * np.abs(np.sin(a)) ** 6
        X = q[:, None] + (np.cos(a) * k)[None, :, None] * x[:, None] * r[0][:, None, None] + (np.sin(a) * k)[None, :, None] * y[:, None] * r[1][:, None, None]; UV = np.stack(np.broadcast_arrays((a / math.pi - 1)[None], lerp(v0, v1, T_)[:, None]), -1); V, F, N, _ = grade(X); w = seg + 1; i = np.arange(n) * w; N[i] = N[i + seg] = nz(N[i] + N[i + seg])
        if ((V - q.repeat(w, 0)) * N).sum() < 0: F, N = F[:, ::-1], -N
        s.n += 1; p = P_(V, F, 'mestre_', '#808080', osso, N=N, fio=np.column_stack((UV.reshape(-1, 2), np.full(len(V), s.n))), pinta=tin[0], aspero=tin[1], tinge=tinge); s.f.pec.append(p); return q, x, y, r
    def telha(s, Q, rx, ry, osso, tin, up, ang=105, nu=15, n=8, esp=.008, pontas=((0, .16),), sobe=.10, quilhas=((0, .10),), ini=.0, tinge=0., verso=False):
        """Placa que cobre o lado de cima (up) de um membro, aberta embaixo, com beira erguida e pontuda."""
        nu, n = q_(nu, 9) | 1, q_(n, 5); Q = np.array(Q, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; L = t[-1]; t /= L; W = np.linspace(0, 1, n) ** .9; q = CubicSpline(t, Q)(W) if len(Q) > 2 else Q[0] + (Q[1] - Q[0]) * W[:, None]; r = [PchipInterpolator(np.linspace(0, 1, len(x)), x)(W) for x in (rx, ry)]; d = nz(np.gradient(q, axis=0)); x = nz(np.cross(np.broadcast_to(up, d.shape), d)); y = np.cross(d, x); y = y * np.sign((y @ np.asarray(up, float)))[:, None]; U = np.linspace(-1, 1, nu); X = np.zeros((nu, n, 3)); UV = np.zeros((nu, n, 2))
        for i, u in enumerate(U):
            th = math.radians(ang) * u; k = 1 + sum(a * math.exp(-((abs(u) - c) / .13) ** 2) for c, a in quilhas); pt = sum(a * max(0, 1 - abs(abs(u) - c) / .30) ** 1.2 for c, a in pontas); lat = 1 - .22 * abs(u) ** 2
            for j, v in enumerate(W): e = k * (1 + sobe * sst(.70, 1., v)); v_ = lat if v > .5 else 1 - (1 - lat) * -1 * 0; X[i, j] = q[j] + x[j] * S(th) * r[0][j] * e + y[j] * C(th) * r[1][j] * e + d[j] * L * (pt * v ** 3 - (1 - lat) * v ** 2 + (1 - lat) * .8 * (1 - v) ** 2); UV[i, j] = u, v
        return s.poe(grade(X, False, esp, verso, q.mean(0)), X, UV, osso, tin, tinge)
    def espinhos(s, L, osso, tin, lados=5, n=4):
        """L = (raiz, direção, comprimento, raio, para onde curva)."""
        Ms, Fi = [], []
        for a, d, c, r, k in L:
            a, d, k = V3(*a), N0_(d), np.asarray(k, float); t = np.linspace(0, 1, n); Q = a - d * r * .6 + d * (c * t)[:, None] + k * (c * t ** 2)[:, None]; m = tubo(Q, r * (1 - t) ** .75 + .0006, lados, up=np.cross(d, (.31, .2, .93)), tampa=False); s.n += 1; v = np.repeat(t, lados + 1); u = np.tile(np.linspace(-1, 1, lados + 1), n); Ms.append(m); Fi.append(np.column_stack((u, v, np.full(len(v), s.n))))
        V, F, N = junta(*Ms); s.f.pec.append(P_(V, F, 'mestre_', '#808080', osso, N=N, fio=np.concatenate(Fi), pinta=tin[0], aspero=tin[1]))
    def luz(s, m, cor, osso, esc=.03):
        a = cor_(cor)
        def f(P, N, c, h): w = np.abs(ruido(P / esc, 3)) + .5 * np.abs(ruido(P / esc * 2.3, 5)); k = sst(.05, .75, w)[:, None]; b = sst(-.9, .5, N[:, 2])[:, None]; return a * (.20 + .62 * k) * (.55 + .45 * b) * np.array([1, .92, .8]) , h
        s.f.pec.append(P_(m[0], m[1], 'luz', cor, osso, N=m[2], pinta=f))
    def sai(s, raiz, px=2048):
        f = s.f; print('peças', len(f.pec), 'tri', sum(len(p.F) for p in f.pec), flush=True); d = assa(s.nome, f.pec, px, None, 48 if px > 1024 else 12); o = leve(d, f.pec, f'{raiz}/texturas/c', 92); o.name = o.data.name = s.nome
        from monta import vestir_; A, cl = s.cl; arm = esqueleto('Esqueleto', s.O); vestir_(o, arm); finaliza(A, arm, cl, s.vento); exportar(f'{raiz}/modelos/{s.nome}.glb', [arm, o]); print('PRONTO', s.nome, 'tri', len(o.data.polygons), flush=True)
MONSTROS = {}
def monstro(n): return lambda f: MONSTROS.setdefault(n, f)
@monstro('escorpiao')
def _(s):
    """Couraça de obsidiana e sangue com beira de osso, brasa sob as placas e a peçonha presa numa gaiola de costelas."""
    z = .42; O = s.O; J = lambda b, i: V3(*O[b][i]); BR = '#ff8a2a'
    CA = pintor('#1c1d29', '#5e1a14', '#d6c095', meio_em=.62); ES = pintor('#121318', '#2a2422', '#5a4a3c', fibra=.6, meio_em=.70, borda_em=1.1, brilho=.36, linhas=9); OS = pintor('#3a2018', '#b59a70', '#efe2c2', meio_em=.24, borda_em=.80, manchas=.25, linhas=9, brilho=.42, veio=.25); GA = pintor('#101117', '#5a1812', '#e8803a', meio_em=.66, borda_em=.97, manchas=.2, brilho=.24, veio=.3)
    s.membro([(0, -.52, z - .02), (0, -.1, z - .035), (0, .30, z - .02), (0, .60, z + .03)], (.10, .21, .20, .17, .07), (.07, .10, .10, .09, .06), 'quadril', ES, seg=16, n=12, quina=.0)
    for i in range(6):   # placas do dorso
        t = i / 5; y0 = -.20 + .125 * i; w = (.285, .305, .30, .275, .235, .18)[i]; h = (.165, .180, .178, .165, .145, .12)[i]; zz = z + .012 * i
        s.arco(y0, y0 + .165, zz, w, h, 'quadril', CA, sobe=.075); r = .95; a = np.linspace(-1.35, 1.35, 19); s.luz(tubo(np.column_stack((w * r * np.sin(a), np.full(19, y0 + .150), zz + h * r * np.cos(a))), .014, 5), BR, 'quadril')
        L = []
        for sd in (1, -1): c = .25 * (1 - .45 * abs(t - .35)); L += [((sd * w * .80, y0 + .11, zz + h * .68), (sd * .62, .55, .62), c, .024, (sd * -.10, .20, .32)), ((sd * w * 1.02, y0 + .10, zz - .01), (sd * .95, .55, .0), c * .55, .018, (0, .35, -.10))]
        s.espinhos(L + [((0, y0 + .12, zz + h * 1.10), (0, .75, .6), .085, .017, (0, .1, .3))], 'quadril', OS)
    # escudo da cabeça em duas camadas, com a cara embaixo da aba
    s.arco(-.08, -.40, z + .03, .325, .215, 'quadril', CA, ang=102, nu=33, nv=9, sobe=.05, pontas=((0, .20), (.34, .12), (.70, .24)), quilhas=((0, .09), (.34, .10), (.70, .08)), conico=.92, esp=.012)
    s.arco(-.26, -.60, z + .0, .30, .185, 'quadril', CA, ang=100, nu=37, nv=10, sobe=.02, pontas=((0, .05), (.36, .44), (.80, .12)), quilhas=((0, .05), (.36, .16), (.74, .05)), conico=.95, esp=.016, verso=True)
    s.membro([(0, -.36, z), (0, -.50, z), (0, -.59, z - .005), (0, -.63, z - .02)], (.20, .215, .17, .06), (.12, .135, .115, .03), 'quadril', ES, seg=16, n=9, quina=0)
    for sd in (1, -1):
        for x, y, zz, r in ((.060, -.598, .040, .027), (.120, -.572, .050, .021), (.165, -.535, .045, .015), (.038, -.612, -.004, .012)):
            c = V3(sd * x, y, z + zz); n_ = N0_(V3(sd * x * 1.6, -.5, .12)); s.luz(bola(c, (r, r * .85, r), None, 12, 8), '#ffb02a', 'quadril', r * .7); a = np.arange(11) * T2 / 11; B = base_(n_); ar = tubo(c + n_ * r * .18 + (np.cos(a)[:, None] * B[:, 0] + np.sin(a)[:, None] * B[:, 1]) * r * 1.02, r * .34, 6, True, up=n_); X = ar[0]; s.poe(ar, X, np.zeros((len(X), 2)) + (0, .3), 'quadril', ES)
        s.membro([(sd * .055, -.56, z - .05), (sd * .09, -.67, z - .07), (sd * .065, -.75, z - .12), (sd * .012, -.76, z - .18)], (.040, .046, .028, .002), (.042, .052, .030, .002), 'quadril', GA, seg=9, n=10, quina=.2); s.telha([(sd * .058, -.565, z - .045), (sd * .088, -.655, z - .062), (sd * .078, -.72, z - .095)], (.046, .054, .040), (.048, .058, .042), 'quadril', CA, (sd * .5, -.3, 1), ang=100, nu=11, n=6)
        s.espinhos([((sd * .325 * math.sin(math.radians(102) * u), -.36 + .22 * abs(u - .70), z + .03 + .215 * math.cos(math.radians(102) * u)), (sd * .7, -.55, .30), l, .018, (0, .30, .30)) for u, l in ((.60, .10), (.76, .14), (.92, .11))], 'quadril', OS)
    # pernas: núcleo escuro e placas sobrepostas
    for i in range(4):
        for sd, l in LADOS:
            a, b, c = J(f'pa{i}{l}', 1), J(f'pa{i}{l}', 2), J(f'pb{i}{l}', 2); A_, B_ = f'pa{i}{l}', f'pb{i}{l}'; d = N0_(b - a); lado = N0_(np.cross((0, 0, 1), d)); cima = np.cross(d, lado); cima = cima * np.sign(cima[2]); fo = N0_(V3(d[0], d[1], 0)); e = N0_(c - b); c = c + V3(0, 0, -.004); p = lambda q: lerp(b, c, q) + fo * .045 * math.sin(math.pi * min(q * 1.15, 1))
            s.membro([a, lerp(a, b, .25), lerp(a, b, .7), b], (.034, .032, .028, .026, .024), (.040, .036, .032, .030, .026), A_, ES, up=cima, seg=8, n=8)
            s.telha([lerp(a, b, .04), lerp(a, b, .30) + cima * .010, lerp(a, b, .56) + cima * .006], (.040, .056, .048), (.048, .074, .056), A_, CA, cima, nu=13, n=7); s.telha([lerp(a, b, .44), lerp(a, b, .72) + cima * .012, lerp(a, b, .97) + cima * .010], (.034, .048, .042), (.040, .062, .052), A_, CA, cima, nu=13, n=7)
            s.luz(bola(b - fo * .004, .027, None, 7, 4), BR, B_); s.membro([p(0), p(.3), p(.62), p(.84), c], (.024, .027, .024, .021, .015, .002), (.026, .031, .028, .024, .016, .002), B_, GA, up=fo, seg=8, n=13, quina=.25)
            s.telha([b + V3(0, 0, .055) - fo * .035, b + V3(0, 0, .040) + fo * .035, p(.17) + fo * .012], (.028, .050, .040), (.026, .046, .052), B_, CA, N0_(fo + V3(0, 0, .8)), nu=13, n=8, pontas=((0, .30),)); s.telha([p(.14), p(.27) + fo * .008, p(.42) + fo * .006], (.032, .044, .036), (.034, .056, .046), B_, CA, fo, nu=13, n=7, pontas=((0, .26),)); s.telha([p(.40), p(.50) + fo * .004, p(.62) + fo * .003], (.026, .034, .028), (.028, .042, .034), B_, CA, fo, nu=11, n=6, pontas=((0, .30),))
            s.espinhos([(b + V3(0, 0, .055) + fo * .03, N0_(V3(0, 0, 1) + fo * .45), .15, .024, fo * .25)] + [(p(q) + fo * r_, N0_(fo + e * .5), g_, .013, e * .2) for q, r_, g_ in ((.24, .062, .075), (.37, .055, .06), (.55, .042, .05), (.70, .018, .038), (.79, .014, .03))], B_, OS); s.espinhos([(lerp(a, b, q) + cima * .070, N0_(cima + d * .6), .07, .014, d * .2) for q in (.44, .84)], A_, OS)
    for sd, l in LADOS:   # braços e pinças
        a, b, c = J('pin1' + l, 1), J('pin2' + l, 1), J('pin3' + l, 1); P1, P2, P3 = 'pin1' + l, 'pin2' + l, 'pin3' + l; ex = V3(sd * .75, 0, .66)
        s.membro([a, (a + b) / 2, b], (.050, .058, .060), (.052, .060, .062), P1, ES, seg=10, n=6); s.luz(bola(b, .062, None, 10, 6), BR, P2); s.membro([b, (b + c) / 2, c], (.050, .064, .058), (.052, .064, .056), P2, ES, seg=10, n=6); s.luz(bola(c, .060, None, 10, 6), BR, P3)
        s.telha([a, lerp(a, b, .5) + V3(0, 0, .02), lerp(a, b, .98)], (.070, .100, .088), (.072, .104, .092), P1, CA, V3(0, .35, 1), nu=19, n=8, pontas=((0, .16), (.62, .14)), quilhas=((0, .10), (.62, .08)), ang=118)
        s.telha([b, lerp(b, c, .32) + ex * .012, lerp(b, c, .60)], (.066, .108, .096), (.068, .108, .096), P2, CA, ex, nu=19, n=8, pontas=((0, .20), (.62, .16)), quilhas=((0, .10), (.62, .08)), ang=118); s.telha([lerp(b, c, .46), lerp(b, c, .74) + ex * .010, lerp(b, c, .99)], (.070, .098, .080), (.070, .098, .080), P2, CA, ex, nu=19, n=8, pontas=((0, .20), (.62, .16)), quilhas=((0, .10), (.62, .08)), ang=118)
        s.espinhos([(lerp(a, b, q) + V3(sd * .02, .02, .110), (sd * .3, .5, .8), .11, .020, (0, .2, .1)) for q in (.45, .85)], P1, OS); s.espinhos([(lerp(b, c, q) + V3(sd * .085, 0, .078), (sd * .8, .45, .6), .15 - .06 * abs(q - .4), .023, (0, .25, .2)) for q in (.30, .52, .84)], P2, OS)
        W = lambda x, y, h=0.: c + V3(sd * x, -y, h)
        s.membro([W(0, -.01), W(.02, .13, .0), W(.035, .27), W(.05, .36)], (.050, .130, .155, .120, .050), (.050, .090, .100, .075, .035), P3, ES, seg=16, n=10, quina=.06)
        s.telha([W(0, .0, .01), W(.03, .10, .02), W(.05, .20, .02)], (.066, .150, .172), (.060, .115, .125), P3, CA, V3(sd * .22, 0, 1), ang=112, nu=25, n=9, esp=.012, pontas=((0, .22), (.42, .16), (.85, .20)), quilhas=((0, .08), (.42, .10)), sobe=.06); s.telha([W(.03, .13, .015), W(.05, .24, .02), W(.07, .355, .012)], (.140, .165, .120), (.100, .115, .085), P3, CA, V3(sd * .22, 0, 1), ang=112, nu=25, n=9, esp=.012, pontas=((0, .18), (.42, .20), (.85, .14)), quilhas=((0, .08), (.42, .10)), sobe=.05)
        s.membro([W(.10, .24), W(.175, .38, .01), W(.14, .54, -.01), W(.02, .66, -.04)], (.075, .068, .048, .028, .001), (.085, .082, .058, .032, .001), P3, GA, seg=10, n=13, quina=.35); s.membro([W(-.075, .21), W(-.135, .34, .01), W(-.105, .49, -.01), W(-.015, .60, -.035)], (.058, .054, .040, .022, .001), (.066, .064, .046, .026, .001), 'dedo' + l, GA, seg=10, n=13, quina=.35)
        s.telha([W(.125, .26, .01), W(.190, .375, .015), W(.170, .48, .0)], (.074, .078, .056), (.080, .086, .062), P3, CA, V3(sd * .9, .15, .5), nu=15, n=8, pontas=((0, .32),)); s.telha([W(-.090, .22, .01), W(-.142, .33, .015), W(-.130, .42, .0)], (.062, .064, .048), (.068, .070, .050), 'dedo' + l, CA, V3(-sd * .9, .1, .6), nu=13, n=7, pontas=((0, .32),))
        s.espinhos([(W(.115 - .024 * abs(i - 1.6), .345 + .050 * i), (-sd, -.25, 0), .070 - .008 * i, .019, (0, -.2, 0)) for i in range(5)] , P3, OS, 5, 4); s.espinhos([(W(-.090 + .012 * i, .33 + .048 * i), (sd, -.25, 0), .060 - .007 * i, .017, (0, -.2, 0)) for i in range(5)], 'dedo' + l, OS, 5, 4)
        s.espinhos([(W(x, y, h), (sd * dx, .30, dz), q, .027, (0, .35, .15)) for x, y, h, dx, dz, q in ((.175, .14, .05, .9, .45, .15), (.215, .27, .04, .95, .35, .20), (.09, .19, .135, .25, .9, .14), (-.02, .21, .13, -.15, 1, .11), (.20, .42, .05, .9, .3, .10))], P3, OS)
    ce = V3(0, .30, 1.0)   # cauda
    for i in range(6):
        a, b = J(f'cauda{i}', 1), J(f'cauda{i}', 2); B_ = f'cauda{i}'; d = N0_(b - a); m = (a + b) / 2; do = m - ce; do = N0_(do - d * (do @ d)); r = .128 - .009 * i; s.luz(bola(a, r * .66, None, 12, 7), BR, B_); s.membro([a, m, b], (r * .50, r * .70, r * .72, r * .60), (r * .50, r * .70, r * .72, r * .60), B_, ES, up=do, seg=12, n=8, quina=.05)
        s.telha([lerp(a, b, .03), m + do * .018, lerp(a, b, 1.02) + do * .012], (r * .62, r * 1.0, r * 1.06), (r * .62, r * 1.04, r * 1.10), B_, CA, do, ang=128, nu=21, n=9, esp=.010, pontas=((0, .20), (.36, .24), (.95, .18)), quilhas=((0, .05), (.36, .15)), sobe=.06, verso=True)
        s.telha([lerp(a, b, .16) - do * r * .06, m - do * .012, lerp(a, b, .92)], (r * .55, r * .82, r * .80), (r * .60, r * .92, r * .86), B_, ES, -do, ang=75, nu=11, n=6, pontas=((0, .2),)); lx = np.cross(d, do); L = []
        for sd in (1, -1): L += [(m + do * r * .98 + lx * sd * r * .55 + d * .06, do * .85 + d * .55 + lx * sd * .40, .17 - .012 * i, .023, d * .25), (m + lx * sd * r * 1.02 + d * .05, lx * sd + d * .6, .085, .017, d * .2)]
        s.espinhos(L, B_, OS)
    e = J('cauda5', 2); c = e + V3(0, -.14, -.01); s.luz(bola(c, (.098, .145, .102), None, 16, 10), '#ff9a1e', 'cauda5', .045)
    for q in range(7): an = q * T2 / 7 + .22; t = np.linspace(.12, math.pi - .12, 9); s.membro([c + V3(.116 * S(x) * C(an), .175 * C(x), .120 * S(x) * S(an)) for x in t], (.013, .020, .020, .012), (.016, .025, .025, .013), 'cauda5', OS, up=(.3, .1, .9), seg=6, n=10, quina=.2, v0=.25, v1=.8)
    s.telha([e + V3(0, .06, 0), e + V3(0, -.01, .005), e + V3(0, -.085, .005)], (.070, .108, .124), (.070, .108, .126), 'cauda5', CA, V3(0, 0, 1), ang=178, nu=25, n=7, pontas=((0, .4), (.33, .4), (.66, .4), (1, .4)), quilhas=((0, .1), (.33, .1), (.66, .1), (1, .1)))
    s.membro([c + V3(0, -.12, .0), c + V3(0, -.24, -.01), c + V3(0, -.33, -.12), c + V3(0, -.31, -.30)], (.066, .062, .040, .022, .0012), (.070, .068, .046, .024, .0012), 'cauda5', GA, up=(1, 0, 0), seg=10, n=18, quina=.3); s.espinhos([(c + V3(sd * .03, -.20, .02), (sd * .7, -.5, .5), .12, .021, (0, .1, -.5)) for sd in (1, -1)] + [(c + V3(sd * .02, -.30, -.10), (sd * .8, -.35, -.2), .06, .014, (0, .1, -.5)) for sd in (1, -1)], 'cauda5', OS)
if __name__ == '__main__':
    limpar(); raiz, n = sys.argv[1:3]; m = Mestre(n); MONSTROS[n](m); m.sai(raiz, int(sys.argv[3]) if len(sys.argv) > 3 else 2048); os._exit(0)
