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
        """L = (raiz, direção, comprimento, raio, para onde curva). Só o escorpião usa: espinho em tudo deixou os bichos iguais."""
        if s.nome != 'escorpiao': return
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
# ================================================================ feras de quatro patas: o corpo da fauna com placas que se moldam à pele
from mathutils.bvhtree import BVHTree; from mathutils import Vector
from scipy.ndimage import gaussian_filter, median_filter
class Vestido(Mestre):
    """Veste uma fera já pronta: s.f = Fera (com corpo, base e pesos)."""
    def __init__(s, f): s.f = f; s.O = f.O; s.n = 50; s.nome = f.nome; s.r = np.random.default_rng(11); c = f.corpo; s.T = BVHTree.FromPolygons([tuple(v) for v in c.V], [tuple(map(int, x)) for x in c.F]); s.e = getattr(f, 'e', 1.); s.W = c.osso
    def sem_cabeca(s, P): w = s.W(P); return sum((np.asarray(w[b]) * np.ones(len(P)) for b in ('cabeca', 'mandibula') if b in w), np.zeros(len(P))) < .35
    def olhos(s, cor=None, k=1.25, fenda=True, pal='#15110f'):
        """Troca os dois olhos por globo aceso, fenda e pálpebra grossa."""
        from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
        L = [p for p in s.f.pec if p.mat == 'luz']
        if not L or 'cabeca' not in s.O: return
        H = np.array(s.O['cabeca'][1], float); fr = N0_(np.array(s.O['cabeca'][2]) - H); C_ = []
        for p in L:
            _, g = connected_components(coo_matrix((np.ones(len(p.F) * 3), (np.r_[p.F[:, 0], p.F[:, 1], p.F[:, 2]], np.r_[p.F[:, 1], p.F[:, 2], p.F[:, 0]])), shape=(len(p.V),) * 2), False)
            for i in np.unique(g[p.F[:, 0]]): v = p.V[g == i]; C_.append((np.ptp(v, 0).max(), v.mean(0), p, i, g))
        for sd in (1, -1):
            q = [x for x in C_ if x[1][0] * sd > .01 and np.linalg.norm(x[1] - H) < .62 * s.e and x[0] < .17 * s.e and (x[1] - H) @ fr > -.02 * s.e]
            if not q: continue
            tam, c, p, i, g = max(q, key=lambda x: x[0]); m = g[p.F[:, 0]] != i; p.F = p.F[m] if m.any() else p.F[:0]; r = tam * .5 * k; n = N0_(V3(sd * .85, 0, .22) + fr * .45); c = c - n * r * .25; s.luz(bola(c, r, None, 12, 8), cor or '#ffb02a', 'cabeca', r * .6)
            cima = N0_(V3(0, 0, 1) - n * n[2]); a = np.linspace(-1, 1, 7)
            if fenda: Q = c + (np.sin(a * 1.0)[:, None] * cima + np.cos(a * 1.0)[:, None] * n) * r * 1.03; s.f.pec.append(P_(*(lambda z: (z[0], z[1]))(tubo(Q, r * .20 * np.cos(a * 1.3) + .001, 6)), 'couro', '#050304', 'cabeca'))
            a = np.arange(12) * T2 / 12; x = np.cross(cima, n); Q = c + n * r * .42 + (np.cos(a)[:, None] * x * 1.12 + np.sin(a)[:, None] * cima * .86) * r; ar = tubo(Q, r * .24, 6, True, up=n); s.f.pec.append(P_(ar[0], ar[1], 'couro', pal, 'cabeca', N=ar[2]))
        s.f.pec[:] = [p for p in s.f.pec if len(p.F)]
    def tudo(s):
        """Passa a moldar sobre todas as peças, não só o corpo."""
        P = [p for p in s.f.pec if p.mat not in ('luz', 'mestre_')]; s.T = BVHTree.FromPolygons([tuple(v) for v in np.concatenate([p.V for p in P])], [tuple(int(x) for x in f) for f in np.concatenate([p.F + n for p, n in zip(P, np.r_[0, np.cumsum([len(p.V) for p in P])[:-1]])])])
    def cara_ave(s, PL, ES, olho, crista=True):
        """Cabeça de ave: capacete em duas placas, olho aceso com pálpebra e crista de lâminas."""
        H = V3(*s.O['cabeca'][1]); f = N0_(V3(*s.O['cabeca'][2]) - H); cima = N0_(V3(0, 0, 1) - f * f[2]); L = .12 * s.e; s.f.pec[:] = [p for p in s.f.pec if p.mat != 'luz']
        s.molda([H + f * L * .55, H + f * L * .05, H - f * L * .55], cima, 78, 'cabeca', PL, fo=.006, sobe=.022, lim=.3, nu=21, pontas=((0, .3), (.6, .3))); X = s.molda([H + f * L * 1.15, H + f * L * .7, H + f * L * .2], cima, 58, 'cabeca', PL, fo=.010, sobe=.012, lim=.3, nu=17, pontas=((0, .4),))
        for sd in (1, -1):
            n = N0_(V3(sd, 0, .10) + f * .35); r = s.raio(H + f * L * .35, n, .4 * s.e); r = .06 * s.e if np.isnan(r) else r; c = H + f * L * .35 + n * r * .93; q = .022 * s.e; s.luz(bola(c, q, None, 12, 8), olho, 'cabeca', q); a = np.arange(12) * T2 / 12; y = N0_(cima - n * (n @ cima)); x = np.cross(y, n); Q = c + n * q * .45 + (np.cos(a)[:, None] * x * 1.15 + np.sin(a)[:, None] * y * .9) * q; ar = tubo(Q, q * .3, 6, True, up=n); s.f.pec.append(P_(ar[0], ar[1], 'couro', '#15110f', 'cabeca', N=ar[2]))
        if crista: s.espinhos([(H - f * L * (.35 * i - .3) + cima * .075 * s.e, cima - f * (.7 + .25 * i), (.15 - .025 * i) * s.e, .015 * s.e, -f * .3) for i in range(4)], 'cabeca', ES)
    def raio(s, q, d, lim):
        h = s.T.ray_cast(Vector(q), Vector(d), lim); return h[3] if h[0] is not None else np.nan
    def molda(s, Q, up, ang, osso, tin, fo=.012, nu=17, n=8, pontas=((0, .16),), sobe=.03, quilhas=((0, .012),), esp=.010, lim=.8, verso=False, estreita=.0, a0=0.):
        """Placa sobre a pele: do eixo Q, olhando para up; fo = folga, sobe = quanto a beira final levanta (m)."""
        nu, n = q_(nu, 9) | 1, q_(n, 5); fo, sobe, esp = fo * s.e, sobe * s.e, esp * s.e; Q = np.array(Q, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; L = t[-1]; t /= L; W = np.linspace(0, 1, n); q = CubicSpline(t, Q)(W) if len(Q) > 2 else Q[0] + (Q[1] - Q[0]) * W[:, None]; d = nz(np.gradient(q, axis=0)); up = np.asarray(up, float); y = nz(up - d * (d @ up)[:, None]); x = np.cross(d, y); U = np.linspace(-1, 1, nu); R = np.full((nu, n), np.nan); D = np.zeros((nu, n, 3))
        for i, u in enumerate(U):
            for j, v in enumerate(W): th = math.radians(a0 + ang * u * (1 - estreita * v)); D[i, j] = x[j] * S(th) + y[j] * C(th); R[i, j] = s.raio(q[j], D[i, j], lim * s.e)
        if np.isnan(R).all(): return None
        md = np.nanmedian(R); R = np.where(np.isnan(R), md, R); R = np.minimum(R, md * 1.9); R = gaussian_filter(np.maximum(median_filter(R, 3, mode='nearest'), R * .97), (1., .7), mode='nearest'); X = np.zeros((nu, n, 3)); UV = np.zeros((nu, n, 2))
        for i, u in enumerate(U):
            k = sum(a * math.exp(-((abs(u) - c) / .14) ** 2) for c, a in quilhas) * s.e; pt = sum(a * max(0, 1 - abs(abs(u) - c) / .30) ** 1.2 for c, a in pontas); lat = .16 * u * u
            for j, v in enumerate(W): X[i, j] = q[j] + D[i, j] * (R[i, j] + fo + k * (.3 + .7 * v) + sobe * sst(.55, 1., v)) + d[j] * L * (pt * v ** 3 - lat * v ** 2 + lat * (1 - v) ** 2); UV[i, j] = u, v
        p = s.poe(grade(X, False, esp, verso, q.mean(0) - y.mean(0) * .02), X, UV, osso, tin); return X
    def eixo(s): O = s.O; return np.array([O['cauda0'][1], O['quadril'][1], O['coluna'][1], O['peito'][1], O['peito'][2], O['pescoco'][2], O['pescoco2'][2]], float) if 'cauda0' in O else np.array([np.array(O['quadril'][1]) + (0, .22, -.08), O['quadril'][1], O['coluna'][1], O['peito'][1], O['peito'][2], O['pescoco2'][2]], float)
    def dorso(s, tin, n=8, y0=.02, y1=.86, ang=74, larg=1.5, esp_=None, esp_c=(.10, .16), luz=None, E=None, desce=0., **k):
        """Fileira de placas do rabo à nuca; cada uma por cima da de trás. Devolve o meio da beira de cada uma."""
        E = s.eixo() if E is None else np.array(E, float); E = E - np.array([0, 0, desce * s.e]); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(E, axis=0), axis=1))]; t /= t[-1]; f = PchipInterpolator(t, E); P = []; h = (y1 - y0) / n
        for i in range(n):
            a = y0 + h * i; b = a + h * larg; X = s.molda([f(min(b, 1)), f((a + min(b, 1)) / 2), f(a)], (0, 0, 1), ang * (1 - .25 * abs(i / max(n - 1, 1) - .55)), s.W, tin, **k)
            if X is None: continue
            m = X.shape[0] // 2; P.append((X, m, a))
            if luz: Z = X[1:-1, -2] - np.array([0, 0, .012]) * s.e; s.luz(tubo(Z, .010 * s.e, 5), luz, s.W)
            if esp_: tt = math.sin(math.pi * (i + .8) / (n + .6)); s.espinhos([(X[m, -1], (0, .75, .75), lerp(*esp_c, tt) * s.e, .020 * s.e, (0, .25, .1))] + [(X[m + sd * max(2, m // 2), -1], X[m + sd * max(2, m // 2), -1] - f(a) + V3(0, .12, 0) * s.e, lerp(*esp_c, tt) * .7 * s.e, .016 * s.e, (0, .2, .1)) for sd in (1, -1)], s.W, esp_)
        return P
    def patas(s, tin, esp_=None, partes=('ombro', 'braco', 'coxa', 'canela'), fo=.012, ang=80):
        O = s.O; g = lambda b, i: V3(*O[b][i]); e = s.e; tem_b = 'braco.L' in O
        for sd, l in LADOS:
            a, b, c = [g(x + l, 1) for x in (('braco', 'antebraco', 'mao') if tem_b else ('coxa', 'canela', 'pe'))]; lado = V3(sd, 0, 0); fr = N0_(V3(sd * .55, -1, 0)); L_ = {}
            if 'ombro' in partes: L_['ombro'] = [('braco' + l, [a + V3(0, 0, .16 * e) * .9, a + V3(0, 0, .02 * e), lerp(a, b, .45)], N0_(V3(sd, -.25, .25)), ang * .85), ('braco' + l, [lerp(a, b, .12), lerp(a, b, .55), lerp(a, b, .98)], N0_(V3(sd, -.3, 0)), ang * .9)]
            if 'braco' in partes: L_['braco'] = [('antebraco' + l, [lerp(b, c, .02), lerp(b, c, .35), lerp(b, c, .66)], fr, ang), ('antebraco' + l, [lerp(b, c, .48), lerp(b, c, .75), lerp(b, c, 1.05)], fr, ang)]
            a, b, c = g('coxa' + l, 1), g('canela' + l, 1), g('pe' + l, 1)
            if 'coxa' in partes: L_['coxa'] = [('coxa' + l, [a + V3(0, 0, .12 * e), a, lerp(a, b, .50)], N0_(V3(sd, .1, .2)), ang * .8), ('coxa' + l, [lerp(a, b, .22), lerp(a, b, .6), lerp(a, b, 1.0)], N0_(V3(sd, -.35, 0)), ang * .85)]
            if 'canela' in partes: L_['canela'] = [('canela' + l, [lerp(b, c, .25), lerp(b, c, .6), lerp(b, c, .98)], N0_(V3(sd * .7, .6, .3)), ang * .85)]
            for k, G_ in L_.items():
                for j, (o, Q, up, an) in reversed(list(enumerate(G_))):
                    X = s.molda(Q, up, an, s.W, tin, fo=fo + .010 * (len(G_) - 1 - j), pontas=((0, .22),), sobe=.028, lim=.5)
                    if X is not None and esp_ and (j == 0): m = X.shape[0] // 2; q = X[m, -1]; s.espinhos([(q, N0_(up + V3(0, .5, .35)), .11 * e * (1.25 if k == 'ombro' else .8), .018 * e, (0, .3, .15))] + ([(X[m + w, -2], N0_(up + V3(0, .4, .5)), .085 * e, .015 * e, (0, .3, .15)) for w in (-2, 2)] if k in ('ombro', 'coxa') else []), s.W, esp_)
    def cauda(s, tin, esp_=None, fo=.010, ang=100, luz=None, c=.10):
        for b in reversed([x for x in s.O if x.startswith('cauda')]):
            A, B = V3(*s.O[b][1]), V3(*s.O[b][2])
            for j in (1, 0):
                X = s.molda([lerp(A, B, .5 * j), lerp(A, B, .5 * j + .34), lerp(A, B, .5 * j + .68)], (0, 0, 1), ang, b, tin, fo=fo, sobe=.018, lim=.5, pontas=((0, .3), (.6, .2)))
                if X is not None and esp_: m = X.shape[0] // 2; s.espinhos([(X[m, -1], (0, .7, .75), c * s.e, .016 * s.e, (0, .2, .1))], b, esp_)
    def mascara(s, tin, ate=.74, ang=46, esp_=None, chifre=None, fo=.010, camadas=2, olho=None):
        """Máscara de placa da nuca ao focinho; chifre = (comprimento, raio, abertura, curva)."""
        s.ma = None; s.olhos(olho); H = np.array(s.O['cabeca'][1], float); f = N0_(np.array(s.O['cabeca'][2]) - H); cima = N0_(V3(0, 0, 1) - f * f[2]); L = s.raio(H, f, 2.); L = .5 * s.e if np.isnan(L) else L; o = 'cabeca'; X = None
        for i in range(camadas): a, b = (-.02, .52) if i == 0 and camadas > 1 else (.22 if camadas > 1 else 0., ate); X = s.molda([H + f * L * b, H + f * L * (a + b) / 2, H + f * L * a], cima, ang * (1.12 if i == 0 else .82), o, tin, fo=fo + (.004 if i else .012), pontas=((0, .10), (.62, .26)), quilhas=((0, .012), (.62, .012)), sobe=.020, lim=.6); s.ma = X if i == 0 or s.ma is None else s.ma
        if chifre and s.ma is not None:
            c, r, ab, cv = chifre; X = s.ma; m = X.shape[0] // 2
            for sd in (1, -1): q = X[m + sd * (m // 2 + 1), X.shape[1] // 2]; s.espinhos([(q, N0_(V3(sd * ab, .35, .8) - f * .1), c * s.e, r * s.e, np.array(cv) * (sd, 1, 1))], o, esp_, 8, 9)
    def bafo(s, onde, cor, n, r): pass
    def pelo(s, L, larg, onde, n, d=(0, 1, -.45), lift=.34, cor=None, claro=1.25): c = s.f.corpo; cb = s.sem_cabeca; o0 = onde; onde = lambda P: o0(P) & cb(P); mechas(s.f, c, s.f.base, L * s.e, larg, onde, n, d, lift, cor, None, claro)
FERAS_ = {}
def fera(*ns, antigo=False, pinta=None, claro=None):
    def f(fn):
        for n in ns: FERAS_[n] = (fn, antigo, pinta, claro)
        return fn
    return f
def corpo_(dorso, lado, ventre, z0, z1, veio=None, riscas=0., foco=6.):
    """Pele com dorso escuro, flanco e barriga, fibra do pelo e veio aceso opcional."""
    a, b, c_ = cor_(dorso), cor_(lado), cor_(ventre); v_ = cor_(veio) if veio else None
    def g(P):
        k = (P[:, 2] - z0) / (z1 - z0) + .12 * ruido(P * foco, 3) + .06 * ruido(P * foco * 4, 5); c = c_ + (b - c_) * sst(.05, .42, k)[:, None]; c = c + (a - c) * sst(.45, .92, k)[:, None]; f_ = fluxo(P, (0, 1, -.35), .010, .13, 4); c = c * (1 + .34 * f_ + .14 * ruido(P * 9, 8))[:, None]
        if riscas: r = sst(.18, .02, np.abs(ruido(P * (2.2, 5.5, 2.2), 14))); c = c * (1 - riscas * r)[:, None]
        if v_ is not None: w = sst(.045, .0, np.abs(ruido(P * 5.5, 21))) * sst(.55, .2, k); c = c + (v_ - c) * (w * .85)[:, None]
        return np.clip(c, 0, 1)
    return g
OSSO = lambda: (pintor('#5a4430', '#a48e6a', '#e6d9ba', meio_em=.30, borda_em=.86, manchas=.6, linhas=6, brilho=.46, veio=.45), pintor('#2c1c14', '#a08a62', '#f3e9cf', meio_em=.24, borda_em=.80, manchas=.2, linhas=9, brilho=.40, veio=.2))
def lobo_(m, PL, ES, a, b, c, luz=None):
    m.pelo(.23, .13, lambda P: (P[:, 1] < -.36) & (P[:, 1] > -.95) & (P[:, 2] > .62), 230, cor=a, lift=.40); m.pelo(.15, .13, lambda P: (P[:, 1] >= -.36) & (P[:, 1] < .62) & (P[:, 2] > .66), 210, cor=b, lift=.24); m.pelo(.21, .13, lambda P: P[:, 1] > .60, 80, d=(0, .5, -1), cor=a, lift=.3); m.pelo(.13, .15, lambda P: (P[:, 2] < .66) & (P[:, 2] > .34), 80, d=(0, .6, -.8), cor=c, lift=.3)
    if PL: m.mascara(PL, .84, 50, None, None)
    else: m.olhos(luz)
@fera('lobo', pinta=lambda s, g: corpo_('#15161f', '#3a3540', '#7a6a60', .1, 1.25))
def _(m): lobo_(m, *OSSO(), '#1a1a24', '#24222c', '#332e36')   # lobo de cemitério
@fera('lobo_neve', pinta=lambda s, g: corpo_('#4d5f72', '#8b9aa8', '#b4bcc2', .1, 1.25))
def _(m): lobo_(m, None, None, '#7f8fa0', '#93a1ae', '#6d7d8d', '#4fc4ff')
def urso_(m, PL, ES, a, b, c, luz=None):
    m.pelo(.19, .13, lambda P: (P[:, 1] < -.55) & (P[:, 1] > -1.42) & (P[:, 2] > .70), 300, cor=a, lift=.36); m.pelo(.15, .13, lambda P: (P[:, 1] >= -.55) & (P[:, 2] > .80), 330, cor=b, lift=.24); m.pelo(.13, .15, lambda P: (P[:, 2] <= .80) & (P[:, 2] > .34), 150, d=(0, .5, -.9), cor=c, lift=.3)
    m.dorso(PL, *(luz or (7, .04, .80)), 54, fo=.032, sobe=.040); m.olhos()
@fera('urso_neve', pinta=lambda s, g: corpo_('#74889a', '#a3afb8', '#7c8894', .1, 2.0))
def _(m): urso_(m, pintor('#0d2238', '#235f8c', '#b4d6e6', meio_em=.45, borda_em=.86, manchas=.3, linhas=5, brilho=.20, veio=.7), pintor('#164a78', '#4f9ec8', '#d9eef8', meio_em=.35, borda_em=.80, manchas=.0, linhas=3, brilho=.16, veio=.5), '#8d99a3', '#7f8c97', '#6b7884', (5, .34, .84))
@fera('urso', pinta=lambda s, g: corpo_('#241710', '#4a2e1c', '#5f4630', .1, 1.9))
def _(m): urso_(m, pintor('#241a12', '#5a4526', '#66703c', meio_em=.50, borda_em=.84, manchas=.6, linhas=10, brilho=.62, veio=.5), OSSO()[1], '#3a2214', '#4a2c18', '#2c1c12')   # urso da mata: casca de árvore com beira de musgo
@fera('onca', antigo=True)
def _(m):   # onça-guardiã: obsidiana e ouro de templo
    OB = pintor('#0b1414', '#12302c', '#a87c34', meio_em=.55, borda_em=.86, manchas=.2, linhas=6, brilho=.24, veio=.5); OU = pintor('#4a2a0e', '#a8741f', '#f0d080', meio_em=.25, borda_em=.82, manchas=.2, linhas=8, brilho=.28, veio=.2)
    m.patas(OB, OU, ang=70, fo=.010, partes=('ombro',)); m.mascara(OB, .94, 50, OU, None)
@fera('javali', pinta=lambda s, g: corpo_('#1a1412', '#46302a', '#5a453c', .1, 1.1))
def _(m):   # javali de guerra: ferro velho e crina de espeto
    FE = pintor('#1e1c1e', '#4a3a34', '#a8623a', meio_em=.55, borda_em=.86, manchas=.8, linhas=4, brilho=.36, veio=.3); PO = OSSO()[1]; z = np.percentile(m.f.corpo.V[:, 2], 60)
    m.pelo(.17, .12, lambda P: (P[:, 2] > z) & (np.abs(P[:, 0]) < .16 * m.e), 170, cor='#15100f', lift=.75, d=(0, .8, .2)); m.pelo(.09, .15, lambda P: P[:, 2] > z * .55, 220, cor='#3a2822', lift=.22); m.patas(FE, PO, ang=70, fo=.016, partes=('ombro',)); m.mascara(FE, .72, 54, PO, None)
@fera('touro', pinta=lambda s, g: corpo_('#12121a', '#2e2830', '#4a3a36', .1, 1.8))
def _(m):   # touro da tempestade: bronze escuro com raio preso embaixo
    BZ = pintor('#1b1a22', '#5e3f22', '#d0a050', meio_em=.55, borda_em=.86, manchas=.5, linhas=5, brilho=.30, veio=.4); PO = OSSO()[1]
    m.pelo(.21, .13, lambda P: (P[:, 1] < -.30 * m.e) & (P[:, 2] > .62 * m.e), 260, cor='#0f0f16', lift=.36); m.pelo(.10, .15, lambda P: P[:, 1] >= -.3 * m.e, 200, cor='#26222a', lift=.2); m.mascara(BZ, .80, 50, None, None)
@fera('tatu', pinta=lambda s, g: corpo_('#2a1f1a', '#4a362c', '#7a604c', .05, .9))
def _(m):   # tatu-fortaleza: telhas de pedra vermelha com beira de cal
    m.f.pec = [p for p in m.f.pec if p is m.f.corpo or p.mat in ('luz', 'olho') or getattr(p, 'cor', None) is not None and len(p.F) < 900]; TE = pintor('#2c1a16', '#7a3a22', '#d9c39a', meio_em=.50, borda_em=.85, manchas=.7, linhas=7, brilho=.52, veio=.5); PO = OSSO()[1]
    m.dorso(TE, 10, .02, .84, 112, larg=1.55, esp_=PO, esp_c=(.06, .13), fo=.040, sobe=.030, nu=27, desce=.13); m.cauda(TE, PO, c=.06); m.mascara(TE, .82, 62, PO, None)
@fera('jacare', pinta=lambda s, g: corpo_('#161c14', '#38452a', '#8a8a5c', .05, .75))
def _(m):   # jacaré-açu ancião: escudos de pedra com limo
    PE = pintor('#141c18', '#33432c', '#8c8a5a', meio_em=.55, borda_em=.87, manchas=.7, linhas=7, brilho=.34, veio=.5); PO = OSSO()[1]
    m.dorso(PE, 10, .02, .90, 72, esp_=PO, esp_c=(.05, .13), fo=.012, sobe=.032, pontas=((0, .3), (.5, .24), (1, .1)), quilhas=((0, .02), (.5, .018))); m.cauda(PE, PO, ang=84, c=.09); m.mascara(PE, .93, 66, PO, None, fo=.006)
@fera('sapo', antigo=True, pinta=lambda s, g: corpo_('#0f1c2a', '#1f5a5a', '#c9b46a', .05, .8, veio='#ff8a2a', foco=4.))
def _(m):   # sapo de peçonha: pele escura de aviso, veio laranja
    m.olhos('#ffb52a', 1.0)
@monstro('aranha')
def _(s):
    """Viúva de cripta: carapaça roxo-negra de beira lilás, abdome em gomos com fogo-fátuo dentro."""
    z = .52; O = s.O; J = lambda b, i: V3(*O[b][i]); LU = '#b45cff'; CA = pintor('#15111c', '#3e1c46', '#b79ac4', meio_em=.62); ES = pintor('#100e14', '#241e28', '#4a4050', fibra=.6, meio_em=.7, borda_em=1.1, brilho=.34, linhas=9); OS = pintor('#2a1a30', '#8a7490', '#e8dcea', meio_em=.24, borda_em=.80, manchas=.2, linhas=9, brilho=.36, veio=.2); GA = pintor('#0d0c11', '#3e1c46', '#c07aff', meio_em=.7, borda_em=.95, manchas=.2, brilho=.22, veio=.3)
    s.membro([(0, -.50, z), (0, -.20, z + .01), (0, .12, z), (0, .22, z + .01)], (.07, .19, .17, .05), (.06, .12, .12, .05), 'quadril', ES, seg=16, n=10, quina=0)
    s.arco(-.02, -.46, z + .02, .215, .165, 'quadril', CA, ang=100, nu=31, nv=9, sobe=.03, pontas=((0, .08), (.34, .26), (.78, .16)), quilhas=((0, .06), (.34, .12)), conico=.90, verso=True)
    # abdome: miolo aceso e gomos por cima, do ferrão para a frente
    ax = N0_(V3(0, .65, .14)); C0 = V3(0, .54, z + .16); s.luz(bola(C0, (.225, .315, .205), None, 18, 11), LU, 'coluna', .06)
    for i in range(6):
        t = i / 5; y = .23 + .105 * i; r = math.sin(math.pi * (.16 + .70 * t)) ** .7; p = V3(0, y, z + .16 + .02 * i); s.telha([p - ax * .03, p + ax * .055, p + ax * .15], (.275 * r * .93, .275 * r, .27 * r), (.26 * r * .93, .26 * r, .255 * r), 'coluna', CA, (0, -.1, 1), ang=136, nu=29, n=8, esp=.011, pontas=((0, .34), (.36, .22), (.72, .26)), quilhas=((0, .07), (.36, .06)), sobe=.05)
        s.espinhos([(p + ax * .11 + V3(0, 0, .27 * r), (0, .6, .8), .12, .019, (0, .3, .1))] + [(p + ax * .11 + V3(sd * .205 * r, 0, .185 * r), (sd * .7, .6, .6), .10, .016, (0, .3, .1)) for sd in (1, -1)], 'coluna', OS)
    s.membro([(0, .80, z + .16), (0, .90, z + .12), (0, .97, z + .04)], (.09, .05, .004), (.08, .05, .004), 'coluna', GA, seg=10, n=6)
    for sd, l in LADOS:
        for x, y, zz, r in ((.040, -.475, .055, .028), (.090, -.450, .062, .022), (.125, -.41, .062, .016), (.050, -.485, .005, .016), (.018, -.49, .02, .011)): c = V3(sd * x, y, z + zz); s.luz(bola(c, r, None, 11, 7), '#c86aff', 'quadril', r * .7); n_ = N0_(V3(sd * x, -.6, .15)); a = np.arange(9) * T2 / 9; B = base_(n_); ar = tubo(c + n_ * r * .15 + (np.cos(a)[:, None] * B[:, 0] + np.sin(a)[:, None] * B[:, 1]) * r * 1.02, r * .32, 5, True, up=n_); s.poe(ar, ar[0], np.zeros((len(ar[0]), 2)) + (0, .3), 'quadril', ES)
        q = 'quel' + l; s.membro([(sd * .07, -.42, z - .02), (sd * .085, -.52, z - .10), (sd * .08, -.54, z - .19)], (.050, .060, .040), (.052, .062, .040), q, ES, seg=10, n=6); s.telha([(sd * .07, -.42, z + .0), (sd * .088, -.53, z - .08), (sd * .082, -.555, z - .17)], (.055, .068, .050), (.058, .070, .050), q, CA, (sd * .3, -1, .3), ang=95, nu=13, n=7); s.membro([(sd * .08, -.53, z - .18), (sd * .075, -.56, z - .28), (sd * .03, -.50, z - .38)], (.034, .024, .001), (.036, .026, .001), q, GA, up=(1, 0, 0), seg=8, n=8)
        s.membro([(sd * .13, -.38, z), (sd * .25, -.58, z + .08), (sd * .21, -.76, z - .16)], (.034, .034, .012), (.036, .038, .012), 'quadril', ES, seg=8, n=8); s.telha([(sd * .23, -.53, z + .08), (sd * .25, -.62, z + .04), (sd * .22, -.74, z - .10)], (.036, .046, .028), (.040, .050, .030), 'quadril', CA, (sd * .4, -.6, .7), ang=95, nu=11, n=6)
    for i in range(4):
        for sd, l in LADOS:
            a, b, c = J(f'pa{i}{l}', 1), J(f'pa{i}{l}', 2), J(f'pb{i}{l}', 2); A_, B_ = f'pa{i}{l}', f'pb{i}{l}'; d = N0_(b - a); lado = N0_(np.cross((0, 0, 1), d)); cima = np.cross(d, lado); cima = cima * np.sign(cima[2]); fo = N0_(V3(d[0], d[1], 0)); e = N0_(c - b); c = c + V3(0, 0, -.004); p = lambda q: lerp(b, c, q) + fo * .06 * math.sin(math.pi * min(q * 1.1, 1))
            s.luz(bola(a + d * .03, .036, None, 8, 5), LU, A_); s.membro([a, lerp(a, b, .3), lerp(a, b, .7), b], (.030, .028, .024, .022), (.036, .032, .028, .024), A_, ES, up=cima, seg=8, n=8); s.telha([lerp(a, b, .06), lerp(a, b, .28) + cima * .010, lerp(a, b, .52) + cima * .006], (.036, .052, .042), (.044, .066, .050), A_, CA, cima, nu=13, n=7); s.telha([lerp(a, b, .44), lerp(a, b, .72) + cima * .010, lerp(a, b, .98) + cima * .010], (.030, .044, .038), (.036, .056, .046), A_, CA, cima, nu=13, n=7)
            s.luz(bola(b - fo * .004, .024, None, 7, 4), LU, B_); s.membro([p(0), p(.3), p(.62), p(.84), c], (.022, .024, .021, .016, .001), (.024, .028, .025, .018, .001), B_, GA, up=fo, seg=8, n=15, quina=.25)
            s.telha([b + V3(0, 0, .050) - fo * .03, b + V3(0, 0, .036) + fo * .030, p(.15) + fo * .012], (.025, .044, .034), (.024, .040, .044), B_, CA, N0_(fo + V3(0, 0, .8)), nu=13, n=8, pontas=((0, .3),)); s.telha([p(.13), p(.24) + fo * .008, p(.37) + fo * .006], (.028, .038, .030), (.030, .048, .038), B_, CA, fo, nu=13, n=7, pontas=((0, .3),)); s.telha([p(.36), p(.46) + fo * .004, p(.58) + fo * .003], (.024, .030, .024), (.025, .037, .030), B_, CA, fo, nu=11, n=6, pontas=((0, .3),))
            s.espinhos([(b + V3(0, 0, .05) + fo * .025, N0_(V3(0, 0, 1) + fo * .45), .13, .021, fo * .25)] + [(p(q) + fo * r_, N0_(fo + e * .5), g_, .012, e * .2) for q, r_, g_ in ((.22, .052, .07), (.33, .046, .06), (.53, .034, .05), (.68, .014, .036))], B_, OS)
def serpente(m, PL, ES, n, luz=None, chifre=None, olho=None, **k):
    L = [b for b in ('t6', 't5', 't4', 't3', 't2', 't1', 't0') if b in m.O]; E = [m.O[b][2] for b in L] + [m.O[b][1] for b in ('quadril',)] + [m.O[f'f{i}'][2] for i in range(9) if f'f{i}' in m.O] + [m.O['pescoco'][2]]; m.dorso(PL, n, .02, .97, 98, larg=1.6, esp_=ES, E=E, luz=luz, **k); m.mascara(PL, .86, 66, ES, chifre, olho=olho)
def _pele_sucuri(s, g):
    b = corpo_('#141c10', '#46522c', '#b39a5c', .0, .36)(None) if False else corpo_('#141c10', '#46522c', '#b39a5c', .0, .36)
    def f(P):   # manchas ovais escuras de miolo claro ao longo do dorso
        c = b(P); i = np.round(P[:, 1] / .17); y = P[:, 1] - i * .17; w = np.sqrt((y / .062) ** 2 + (P[:, 0] / .115) ** 2) + .16 * ruido(P * 16, 5); to = sst(.10, .20, P[:, 2]); c = c * (1 - .80 * sst(1.12, .92, w) * to)[:, None]; k = sst(.62, .48, w) * to; return np.clip(c + (k * .8)[:, None] * (cor_('#8f7c3c') - c), 0, 1)
    return f
@fera('sucuri', pinta=_pele_sucuri)
def _(m): m.olhos('#c8e04a')
@fera('boitata', antigo=True, pinta=lambda s, g: corpo_('#0d0b0c', '#2a1512', '#7a2a12', .0, .36, veio='#ff7a1e'))
def _(m): serpente(m, pintor('#100e10', '#4a1810', '#d08a3a', meio_em=.55, borda_em=.87, manchas=.4, linhas=6, brilho=.26, veio=.8), OSSO()[1], 24, luz='#ff7a1e', esp_c=(.02, .05), fo=.010, sobe=.030, olho='#ffd23a')
# ================================================================ gigantes de duas pernas: núcleo escuro e placas grossas
def folhas(s, L, osso, tin):
    Ms, Fi = [], []
    for p, d, c, w in L:
        p, d = V3(*p), N0_(d); x = np.cross(d, (.13, .2, .97)); x = N0_(x); y = np.cross(x, d); t = np.linspace(0, 1, 5); la = np.sin(np.pi * np.clip(t * .92 + .05, 0, 1)) ** .8 * w; X = np.stack([p + d * (c * t)[:, None] - y * (c * .30 * t ** 2)[:, None] + x * (la * k)[:, None] + y * (abs(k) * la * .28)[:, None] for k in (-1, 0, 1)]); m = grade(X, False, .003, True, p.mean() * 0 + p - y * 9); s.n += 1; tr = cKDTree(X.reshape(-1, 3)); q = np.stack(np.meshgrid((-1, 0, 1), t, indexing='ij'), -1).reshape(-1, 2)[tr.query(m[0])[1]]; Ms.append(m[:3]); Fi.append(np.column_stack((q, np.full(len(q), s.n))))
    V, F, N = junta(*Ms); s.f.pec.append(P_(V, F, 'mestre_', '#808080', osso, N=N, fio=np.concatenate(Fi), pinta=tin[0], aspero=tin[1]))
def gigante(s, PL, NU, ES, luz, g=1., dedo=1., ombro=1., cabeca=1., runa=True, pe=True, perna=1.):
    O = s.O; J = lambda b, i: V3(*O[b][i]); Z = V3(0, 0, 1); FR = V3(0, -1, 0); q0, c0, p0, p1 = J('quadril', 1), J('coluna', 1), J('peito', 1), J('peito', 2); w = np.linalg.norm(J('braco.L', 1) - J('braco.R', 1)) / 2; al = p1[2] - q0[2]; G_ = g * w
    s.membro([q0 - Z * al * .16, c0, p0, lerp(p0, p1, .6), p1 + Z * al * .04], (.42 * w, .50 * w, .62 * w, .74 * w, .36 * w), (.36 * w, .38 * w, .46 * w, .52 * w, .28 * w), 'peito', NU, up=FR, seg=16, n=10, quina=.04)
    def runas(X, o, vs=(.35, .6)):
        if not runa: return
        n = X.shape[0]; k = X.shape[1]
        for v in vs: j = int(round(v * (k - 1))); m = n // 2; Q = X[m - 2:m + 3, j] + nz(X[m - 2:m + 3, j] - X.reshape(-1, 3).mean(0)) * .006; s.luz(tubo(Q, .011 * g, 5), luz, o)
        s.luz(tubo(X[n // 2, 1:-2] + nz(X[n // 2, 1:-2] - X.reshape(-1, 3).mean(0)) * .006, .012 * g, 5), luz, o)
    # tronco: três cintas e peitoral de duas folhas, costas inteiras
    for i, (za, zb, k, o) in enumerate(((-.20, .10, .60, 'quadril'), (.04, .34, .62, 'coluna'), (.24, .56, .72, 'peito'))):
        for up in (FR, -FR): c = lerp(q0, p1, 0); s.telha([V3(c[0], c[1], q0[2] + al * zb), V3(c[0], c[1], q0[2] + al * (za + zb) / 2), V3(c[0], c[1], q0[2] + al * za)], (k * w * .92, k * w, k * w), (k * w * .74, k * w * .80, k * w * .84), o, PL, up, ang=92, nu=19, n=6, esp=.016 * g, pontas=((0, .30), (.5, .16)), sobe=.10)
    m_ = p1 + Z * al * .02
    _, = [s.telha([m_ + FR * -.02 * w, lerp(m_, p0, .5), lerp(m_, p0, 1.0)], (.44 * w, .92 * w, .74 * w), (.40 * w, .70 * w, .60 * w), 'peito', PL, FR, ang=94, nu=25, n=9, esp=.022 * g, pontas=((0, .22), (.45, .10)), quilhas=((0, .10), (.45, .06)), sobe=.10)]; P = s.f.pec[-1]
    s.telha([m_ + Z * .05 * w, lerp(m_, p0, .45), lerp(m_, p0, 1.05)], (.50 * w, .98 * w, .74 * w), (.42 * w, .78 * w, .60 * w), 'peito', PL, -FR, ang=94, nu=25, n=9, esp=.022 * g, pontas=((0, .24), (.5, .14)), quilhas=((0, .12), (.5, .05)), sobe=.10)
    gm = lerp(m_, p0, .52) + FR * .78 * w; s.luz(bola(gm, (.13 * w, .08 * w, .17 * w), None, 12, 8), luz, 'peito', .05); a = np.arange(16) * T2 / 16; s.poe((lambda z: z)(tubo(gm + np.column_stack((np.cos(a) * .15 * w, np.zeros(16), np.sin(a) * .20 * w)), .042 * w, 6, True, up=FR)), np.zeros((1, 3)), np.array([[0., .9]]), 'peito', PL)
    if runa:
        for sd in (1, -1): s.luz(tubo([gm + V3(sd * .20 * w, .02 * w, .05 * w), gm + V3(sd * .36 * w, .10 * w, .16 * w), gm + V3(sd * .48 * w, .20 * w, .10 * w)], .012 * g, 5), luz, 'peito')
    s.espinhos([(lerp(m_, p0, .05 + .3 * i) + V3(0, .62 * w + .10 * w * (i == 1), 0), (0, .8, .7 - .25 * i), .30 * w, .06 * w, (0, .1, .4)) for i in range(3)], 'peito', ES, 7, 6)
    for sd, l in LADOS:
        a, b, c, d = J('braco' + l, 1), J('antebraco' + l, 1), J('mao' + l, 1), J('mao' + l, 2); lado = V3(sd, 0, 0); r = .30 * w * ombro; o1, o2, o3 = 'braco' + l, 'antebraco' + l, 'mao' + l; u1 = N0_(lado * .8 + Z * .6 + FR * .25); u2 = N0_(lado * .75 + FR * .35 + Z * .55)
        s.luz(bola(a, r * .62, None, 10, 6), luz, o1); s.membro([a, lerp(a, b, .5), b], (r * .62, r * .66, r * .52), (r * .62, r * .66, r * .52), o1, NU, seg=10, n=6); s.luz(bola(b, r * .56, None, 10, 6), luz, o2); s.membro([b, lerp(b, c, .5), c], (r * .52, r * .70, r * .56), (r * .52, r * .70, r * .56), o2, NU, seg=10, n=6)
        s.telha([lerp(a, b, .30), lerp(a, b, .64), lerp(a, b, .98)], (r * .72, r * .90, r * .80), (r * .74, r * .92, r * .82), o1, PL, u1, ang=112, nu=19, n=7, esp=.014 * g, pontas=((0, .24), (.6, .16)))
        ca = J('clavicula' + l, 1); e1 = N0_(V3(a[0] - ca[0], 0, 0))
        for j, (k, x0, x1, dz) in enumerate(((1.02, -.10, 1.02, -.10), (1.30, -.62, .62, .02))): s.telha([a + e1 * r * x0 + Z * dz * w, a + e1 * r * (x0 + x1) / 2 + Z * (dz + .02) * w, a + e1 * r * x1 + Z * (dz - .10) * w], (r * .80 * k, r * 1.02 * k, r * .98 * k), (r * .72 * k, r * .98 * k, r * .86 * k), o1 if j == 0 else 'clavicula' + l, PL, Z, ang=100, nu=23, n=9, esp=.020 * g, pontas=((0, .30), (.5, .20), (1, .16)), quilhas=((0, .10), (.5, .08)), sobe=.12)
        s.espinhos([(a + e1 * r * x + V3(0, y * r, r * z), (sd * dx, y * .4, 1), .34 * w * h, .065 * w, (sd * .3, 0, .1)) for x, y, z, dx, h in ((.45, 0, 1.18, .7, 1.), (.05, .35, 1.16, .3, 1.15), (.2, -.55, 1.0, .5, .75))], 'clavicula' + l, ES, 7, 6)
        s.telha([b - N0_(c - b) * r * .25, lerp(b, c, .35), lerp(b, c, .72)], (r * .74, r * 1.18, r * 1.06), (r * .76, r * 1.20, r * 1.08), o2, PL, u2, ang=124, nu=23, n=8, esp=.018 * g, pontas=((0, .24), (.5, .20)), quilhas=((0, .10), (.5, .06))); s.telha([lerp(b, c, .44), lerp(b, c, .75), lerp(b, c, 1.10)], (r * .90, r * 1.10, r * .94), (r * .92, r * 1.12, r * .96), o2, PL, u2, ang=124, nu=23, n=7, esp=.018 * g, pontas=((0, .26), (.5, .18)))
        s.espinhos([(b + u2 * r * .85, N0_(N0_(b - c) + u2 * .5), .36 * w, .062 * w, u2 * .2)], o2, ES, 7, 6); f = N0_(d - c); x = N0_(np.cross(f, u2)); s.luz(bola(c, r * .52, None, 9, 5), luz, o3); s.membro([c - f * r * .1, lerp(c, d, .5), d], (r * .55, r * .82, r * .72), (r * .46, r * .56, r * .48), o3, NU, up=u2, seg=10, n=5); s.telha([c, lerp(c, d, .55), d + f * r * .12], (r * .66, r * .98, r * .86), (r * .58, r * .72, r * .62), o3, PL, u2, ang=88, nu=15, n=6, esp=.012 * g)
        for i in range(4):   # dedos fechados para a palma
            k = (i - 1.5) * .44 * r; h = d + x * k; L = r * .62 * dedo; h1 = h + f * L * .85; h2 = h1 - u2 * L * .85 + f * L * .1; h3 = h2 - f * L * .8 - u2 * L * .1; s.membro([h - f * r * .1, h1, h2, h3], (r * .22, r * .24, r * .20, r * .10), (r * .22, r * .24, r * .20, r * .08), o3, PL if dedo <= 1 else ES, up=x, seg=7, n=9, quina=.12)
        if not perna: continue
        a, b, c = J('coxa' + l, 1), J('canela' + l, 1), J('pe' + l, 1); r = .27 * w * perna; o1, o2 = 'coxa' + l, 'canela' + l; uf = N0_(FR + lado * .45); s.membro([a, lerp(a, b, .5), b], (r * .92, r * .90, r * .66), (r * .92, r * .90, r * .66), o1, NU, up=FR, seg=10, n=6); s.luz(bola(b, r * .70, None, 10, 6), luz, o2); s.membro([b, lerp(b, c, .4), c], (r * .62, r * .78, r * .62), (r * .62, r * .78, r * .62), o2, NU, up=FR, seg=10, n=6)
        s.telha([a + Z * r * .2, lerp(a, b, .38), lerp(a, b, .80)], (r * 1.02, r * 1.22, r * 1.06), (r * 1.02, r * 1.22, r * 1.06), o1, PL, uf, ang=116, nu=21, n=8, esp=.018 * g, pontas=((0, .22), (.55, .16)))
        s.telha([b + Z * r * .62, b + FR * r * .15, lerp(b, c, .30)], (r * .62, r * .98, r * .84), (r * .66, r * 1.10, r * .92), o2, PL, FR, ang=98, nu=17, n=7, esp=.016 * g, pontas=((0, .3),)); s.telha([lerp(b, c, .16), lerp(b, c, .55), lerp(b, c, 1.02)], (r * .84, r * 1.16, r * 1.22), (r * .86, r * 1.16, r * 1.20), o2, PL, uf, ang=140, nu=23, n=8, esp=.018 * g, pontas=((0, .16), (.55, .14))); s.espinhos([(b + FR * r * .95, N0_(FR + Z * .8), .20 * w, .045 * w, Z * .2)], o2, ES, 6, 5)
        if pe:
            t = J('pe' + l, 2); h = .30 * r; s.membro([V3(c[0], c[1] + r * 1.1, h * 1.2), V3(c[0], c[1], h * 1.5), V3(t[0], t[1], h), V3(t[0], t[1] - r * .7, h * .7)], (r * .62, r * 1.05, r * 1.12, r * .70), (h * 1.1, h * 1.5, h, h * .6), 'pe' + l, NU, seg=10, n=8); s.telha([V3(c[0], c[1] + r * .1, h * 1.5), lerp(c, t, .6) * (1, 1, 0) + Z * h * 1.3, V3(t[0], t[1] - r * .55, h * .8)], (r * 1.02, r * 1.24, r * 1.04), (r * .95, r * .78, h * .95), 'pe' + l, PL, Z, ang=92, nu=17, n=7, esp=.014 * g, pontas=((0, .2), (.5, .2)))
    H = J('cabeca', 1); T = J('cabeca', 2); e = np.linalg.norm(T - H) * cabeca; H = H + Z * e * .05; cx = H + Z * e * .55
    s.membro([H - Z * e * .25, H + Z * e * .25, H + Z * e * .75, H + Z * e * 1.05], (.40 * e, .56 * e, .58 * e, .25 * e), (.42 * e, .58 * e, .60 * e, .25 * e), 'cabeca', NU, up=FR, seg=12, n=8)
    s.telha([H + Z * e * 1.08, H + Z * e * .55 - FR * e * .06, H - Z * e * .15 - FR * e * .04], (.30 * e, .70 * e, .60 * e), (.26 * e, .66 * e, .56 * e), 'cabeca', PL, -FR, ang=118, nu=23, n=8, esp=.014 * g, pontas=((0, .24), (.5, .12)), quilhas=((0, .10), (.5, .05)))
    s.telha([H + Z * e * 1.12 + FR * e * .0, H + Z * e * .92 + FR * e * .06, H + Z * e * .60 + FR * e * .14], (.24 * e, .58 * e, .66 * e), (.20 * e, .52 * e, .62 * e), 'cabeca', PL, FR, ang=100, nu=21, n=7, esp=.018 * g, pontas=((0, .55), (.62, .10)), quilhas=((0, .16), (.5, .08)))
    s.telha([H + Z * e * .42 + FR * e * .06, H + Z * e * .02 + FR * e * .10, H - Z * e * .46 + FR * e * .14], (.60 * e, .62 * e, .34 * e), (.58 * e, .64 * e, .44 * e), 'cabeca', PL, FR, ang=98, nu=19, n=7, esp=.014 * g, pontas=((0, .3), (.5, .1)))
    for sd in (1, -1): s.luz(bola(cx + V3(sd * .26 * e, -.60 * e, .02 * e), (.13 * e, .07 * e, .065 * e), rot(0, sd * -16), 10, 6), luz, 'cabeca', .03)
    return dict(w=w, al=al, H=H, e=e, cx=cx, m=m_, p0=p0, runas=runas)
def _golem(cores, luz, esp, musgo=None):
    def f(s):
        PL = pintor(*cores, fibra=.5, meio_em=.45, borda_em=.88, manchas=.9, linhas=3, brilho=.62, veio=.7); NU = pintor('#141414', '#2a2724', '#4a4540', fibra=.5, meio_em=.7, borda_em=1.1, manchas=.9, brilho=.70); ES = pintor(*esp, meio_em=.35, borda_em=.82, manchas=.4, linhas=4, brilho=.45, veio=.4); d = gigante(s, PL, NU, ES, luz, 1.25, ombro=1.34, cabeca=1.45, perna=1.34); w = d['w']; r_ = np.random.default_rng(5); RO = []
        for sd, l in LADOS:
            a, b, c = (V3(*s.O[x + l][1]) for x in ('braco', 'antebraco', 'mao')); RO += [('clavicula' + l, a + V3(sd * .02, .10, .46) * w, (.34, .30, .26)), ('clavicula' + l, a + V3(-sd * .30, .30, .34) * w, (.28, .26, .24)), ('clavicula' + l, a + V3(sd * .30, -.10, .34) * w, (.22, .24, .20)), ('antebraco' + l, lerp(b, c, .30) + V3(sd * .32, .06, .20) * w, (.22, .26, .20))]
        RO += [('peito', d['m'] + V3(x, .52, z) * w, (.30, .22, .28)) for x, z in ((-.28, -.10), (.28, -.14), (0, .10), (.05, -.42))]
        for o, c, r3 in RO: V, F, N = pedregulho(r_, c, np.array(r3) * w * 1.1, None, 12); s.n += 1; s.f.pec.append(P_(V, F, 'mestre_', '#808080', o, N=N, fio=np.column_stack((V[:, 0] * 4 + V[:, 1] * 3, np.full(len(V), .30) + .25 * (N[:, 2] > .5), np.full(len(V), s.n))), pinta=PL[0], aspero=PL[1]))
        if musgo:
            V_ = pintor(*musgo, meio_em=.4, borda_em=.9, manchas=.3, brilho=.75); r = s.r
            for sd, l in LADOS: a = V3(*s.O['braco' + l][1]); folhas(s, [(a + V3(r.uniform(-.22, .22) * w, r.uniform(-.25, .3) * w, .36 * w), (r.normal(0, .5), r.normal(0, .5), 1.), .20 * w * r.uniform(.7, 1.3), .022 * w) for _ in range(26)], 'clavicula' + l, V_); folhas(s, [(a + V3(sd * r.uniform(.0, .42) * w, sd * 0 + r.uniform(-.36, .36) * w, .16 * w), (sd * .3, r.normal(0, .3), -1), .30 * w * r.uniform(.6, 1.2), .03 * w) for _ in range(12)], 'clavicula' + l, V_)
    return f
MONSTROS['golem'] = _golem(('#2a2b2a', '#6d675a', '#c2b796'), '#ff8a2a', ('#2c2a26', '#7d7564', '#d8ccaa'), ('#22300f', '#4c6a22', '#93a84a'))
MONSTROS['golem_gelo'] = _golem(('#0c2036', '#2a6488', '#b4d2e0'), '#5fd8ff', ('#1a4f7c', '#69b4d6', '#ecf8ff'))
MONSTROS['golem_brasa'] = _golem(('#121011', '#3a1a14', '#a85a2a'), '#ff6a14', ('#161213', '#4a1a12', '#ff9a4a'))
def galhos(s, L, osso, tin):
    """L = (pontos, raio inicial). Galho que afina, com raminhos."""
    P = []
    for Q, r in L: s.membro(Q, (r, r * .8, r * .5, .003), (r, r * .8, r * .5, .003), osso, tin, up=(.2, .1, .97), seg=8, n=9, quina=.25, v0=.1, v1=.8); P.append(np.array(Q, float))
    return P
def _ente(rainha):
    def f(s):
        PL = pintor('#1c120c', '#6a5236' if rainha else '#50391f', '#bfa87e' if rainha else '#5c6330', fibra=1.5, meio_em=.40, borda_em=.86, manchas=.7, linhas=2, brilho=.70, veio=.8); NU = pintor('#120c08', '#2f2014', '#4a3420', fibra=1.6, meio_em=.6, borda_em=1.1, manchas=.6, brilho=.75); ES = pintor('#24170e', '#5d4426', '#a88c56', fibra=1.4, meio_em=.3, borda_em=.9, linhas=5, brilho=.6); luz = '#e04a8a' if rainha else '#c8e84a'; FO = pintor('#3a0a14', '#a01f34', '#f08a7a') if rainha else pintor('#16240c', '#456a1e', '#a8b84a')
        d = gigante(s, PL, NU, ES, luz, 1.0, dedo=1.7, ombro=.86 if rainha else 1., cabeca=1.15, runa=False, perna=0 if rainha else 1.); w, H, e, r = d['w'], d['H'], d['e'], s.r; Z = V3(0, 0, 1); L = []; FL = []
        for sd in (1, -1):
            c = H + Z * e * .95; A = [[c + V3(sd * .3 * e, 0, 0), c + V3(sd * .8 * e, .1 * e, .6 * e), c + V3(sd * 1.0 * e, .2 * e, 1.4 * e), c + V3(sd * (1.5 if rainha else 1.25) * e, 0, 2.3 * e)], [c + V3(sd * .8 * e, .1 * e, .6 * e), c + V3(sd * 1.4 * e, -.1 * e, .9 * e), c + V3(sd * 1.8 * e, -.2 * e, 1.5 * e), c + V3(sd * 2.2 * e, -.2 * e, 1.7 * e)], [c + V3(sd * .1 * e, .1 * e, .1 * e), c + V3(sd * .3 * e, .2 * e, .9 * e), c + V3(sd * .2 * e, .1 * e, 1.6 * e), c + V3(sd * .5 * e, .0, 2.4 * e)]]; P = galhos(s, [(q, .17 * e) for q in A], 'cabeca', ES)
            Lc = [(q[i] + (q[i + 1] - q[i]) * t, N0_(r.normal(0, .7, 3) + (0, 0, .4)), .80 * e * r.uniform(.7, 1.3), .20 * e) for q in P for i in (1, 2) for t in (.15, .4, .65, .9) for _ in range(2)]; folhas(s, Lc, 'cabeca', FO); a = V3(*s.O['braco' + ('.L' if sd > 0 else '.R')][1]); o = 'clavicula' + ('.L' if sd > 0 else '.R')
            P = galhos(s, [([a + Z * .2 * w, a + V3(sd * .25 * w, .2 * w, .6 * w), a + V3(sd * .3 * w, .35 * w, 1.0 * w), a + V3(sd * .6 * w, .3 * w, 1.4 * w)], .09 * w), ([a + V3(0, .1 * w, .2 * w), a + V3(sd * .0 * w, .45 * w, .5 * w), a + V3(-sd * .1 * w, .6 * w, .9 * w), a + V3(0, .7 * w, 1.3 * w)], .08 * w)], o, ES); folhas(s, [(q[i] + (q[i + 1] - q[i]) * t, N0_(r.normal(0, .7, 3) + (0, 0, .3)), .30 * w * r.uniform(.7, 1.3), .07 * w) for q in P for i in (1, 2) for t in (.2, .45, .7, .95) for _ in range(2)] + [(a + V3(r.uniform(-.3, .3) * w, r.uniform(-.3, .3) * w, .33 * w), (sd * .5 + r.normal(0, .4), r.normal(0, .5), .4), .26 * w, .07 * w) for _ in range(16)], o, FO)
        if not rainha: folhas(s, [(H + V3(r.uniform(-.38, .38) * e, -.55 * e, -.15 * e - r.random() * .2 * e), (r.normal(0, .12), -.25, -1), e * r.uniform(.8, 1.3), .12 * e) for _ in range(22)], 'cabeca', pintor('#1e2a10', '#5a7030', '#a9b070'))   # barba de musgo
        else:   # saia de raízes: não anda de perna, desliza
            q = V3(*s.O['quadril'][1]); z = q[2]
            for i in range(20): an = i * T2 / 20 + r.normal(0, .06); u = V3(math.cos(an), math.sin(an), 0); k = r.uniform(.85, 1.2); s.membro([q + u * .42 * w, q + u * .72 * w * k - Z * z * .35, q + u * .85 * w * k - Z * z * .72, q + u * 1.35 * w * k - Z * (z - .02)], (.11 * w, .15 * w, .10 * w, .004), (.10 * w, .12 * w, .09 * w, .004), 'quadril', PL if i % 2 else ES, up=u, seg=8, n=9, quina=.2, v0=.1, v1=.95)
            folhas(s, [(q + V3(math.cos(a), math.sin(a), 0) * .62 * w + Z * .06 * w, (math.cos(a), math.sin(a), -.7), .55 * w, .15 * w) for a in np.arange(14) * T2 / 14], 'quadril', FO)
    return f
MONSTROS['ente'] = _ente(False); MONSTROS['rainha_raiz'] = _ente(True)
@monstro('vespa')
def _(s):
    """Vespa-lanceira: aço escuro e âmbar, abdome em gomos com ferrão de lança e asas de vitral."""
    z = 1.12; FR = V3(0, -1, 0); Z = V3(0, 0, 1); O = s.O; CA = pintor('#15120f', '#8a5410', '#f0cf7a', meio_em=.50, borda_em=.87, manchas=.4, linhas=5, brilho=.26, veio=.6); ES = pintor('#0f0d0c', '#241c14', '#4a3a24', fibra=.6, meio_em=.7, borda_em=1.1, brilho=.34, linhas=9); OS = pintor('#2a1a0c', '#a0762c', '#fbe6b0', meio_em=.24, borda_em=.80, manchas=.2, linhas=9, brilho=.36, veio=.2); GA = pintor('#0c0b0a', '#3a2210', '#ffb040', meio_em=.7, borda_em=.95, manchas=.2, brilho=.22, veio=.3); LU = '#ffa82a'
    s.membro([(0, -.32, z + .02), (0, -.18, z + .03), (0, .06, z + .02), (0, .22, z)], (.08, .16, .16, .05), (.08, .17, .17, .05), 'quadril', ES, seg=14, n=9, quina=0)
    for i, (y0, y1, k) in enumerate(((.10, .28, .84), (-.06, .16, 1.), (-.30, .04, .98))): s.arco(y0, y1, z + .02, .195 * k, .205 * k, 'quadril', CA, ang=118, nu=25, nv=8, sobe=.03, pontas=((0, .26), (.45, .20), (.95, .2)), quilhas=((0, .08), (.45, .08)))
    s.espinhos([(V3(sd * .06, -.10 + .12 * i, z + .22), (sd * .3, .7, .8), .13, .018, (0, .2, .1)) for sd in (1, -1) for i in range(3)], 'quadril', OS)
    ax = N0_(V3(0, .90, -.42)); P0 = V3(0, .26, z - .01); nn = N0_(Z - ax * ax[2]); s.membro([(0, .16, z), (0, .22, z), P0], (.05, .040, .06), (.05, .040, .06), 'coluna', ES, seg=9, n=4); s.luz(bola(P0 + ax * .34, (.15, .15, .15), None, 14, 9), LU, 'coluna', .05); s.membro([P0, P0 + ax * .36, P0 + ax * .74], (.05, .165, .03), (.05, .165, .03), 'coluna', ES, seg=12, n=8, quina=0)
    R_ = (.135, .185, .205, .190, .150, .095)
    for i in range(6): p = P0 + ax * (.02 + .118 * i); r = R_[i]; s.telha([p, p + ax * .08, p + ax * .165], (r * .84, r, r * .98), (r * .84, r, r * .98), 'coluna', CA, nn, ang=150, nu=27, n=7, esp=.010, pontas=((0, .3), (.36, .2), (.72, .24)), quilhas=((0, .07), (.36, .05)), sobe=.05); s.espinhos([(p + ax * .13 + nn * r * 1.02, nn * .7 + ax * .8, .10, .017, ax * .2)], 'coluna', OS)
    s.membro([P0 + ax * .68, P0 + ax * .84, P0 + ax * 1.04 + V3(0, -.04, -.04), P0 + ax * 1.26 + V3(0, -.14, -.10)], (.070, .055, .030, .001), (.075, .060, .034, .001), 'coluna', GA, up=(1, 0, 0), seg=9, n=12, quina=.3); s.espinhos([(P0 + ax * .86 + V3(sd * .04, 0, 0), (sd * .8, .1, .3), .09, .016, ax * -.3) for sd in (1, -1)], 'coluna', OS)
    H = V3(0, -.42, z + .01); s.membro([H + V3(0, .12, 0), H, H + V3(0, -.10, -.03), H + V3(0, -.15, -.08)], (.07, .14, .10, .03), (.07, .13, .11, .03), 'cabeca', ES, seg=12, n=8, quina=0); s.telha([H + V3(0, -.12, .02), H + V3(0, -.03, .02), H + V3(0, .10, .02)], (.09, .125, .12), (.10, .135, .13), 'cabeca', CA, Z, ang=70, nu=19, n=7, pontas=((0, .3), (.6, .3)), quilhas=((0, .12), (.6, .10)), sobe=.10)
    for sd, l in LADOS:
        s.luz(bola(H + V3(sd * .105, -.045, .015), (.052, .078, .092), rot(0, sd * -14), 14, 9), LU, 'cabeca', .022); a = np.arange(14) * T2 / 14; n_ = N0_(V3(sd, -.35, .1)); B = base_(n_); c = H + V3(sd * .118, -.05, .015); s.poe(tubo(c + np.cos(a)[:, None] * B[:, 0] * .076 + np.sin(a)[:, None] * B[:, 1] * .094, .013, 6, True, up=n_), np.zeros((1, 3)), np.array([[0., .92]]), 'cabeca', CA)
        s.membro([H + V3(sd * .055, -.09, -.09), H + V3(sd * .10, -.18, -.13), H + V3(sd * .02, -.25, -.17)], (.030, .028, .001), (.034, .032, .001), 'cabeca', GA, up=(0, 0, 1), seg=8, n=8); s.membro([H + V3(sd * .04, -.08, .10), H + V3(sd * .11, -.20, .24), H + V3(sd * .20, -.38, .26), H + V3(sd * .28, -.52, .14)], (.016, .013, .010, .012), (.016, .013, .010, .012), 'cabeca', ES, seg=6, n=12); s.luz(bola(H + V3(sd * .28, -.52, .14), .020, None, 7, 5), LU, 'cabeca')
        for i in range(3):
            b = f'per{i}{l}'; y = -.16 + .12 * i; Q = [V3(sd * .09, y, z - .11), V3(sd * .27, y - .04 + .06 * i, z - .08), V3(sd * .34, y + .08 * i, z - .36), V3(sd * .28, y + .14 * i, z - .62), V3(sd * .31, y + .10 * i - .06, z - .70)]; s.membro([Q[0], lerp(Q[0], Q[1], .5), Q[1]], (.024, .030, .020), (.026, .034, .022), b, ES, seg=7, n=5); s.membro([Q[1], lerp(Q[1], Q[2], .5), Q[2]], (.022, .024, .016), (.024, .028, .018), b, GA, seg=7, n=5); s.membro([Q[2], Q[3], Q[4]], (.018, .013, .001), (.020, .014, .001), b, GA, seg=6, n=6); fo = N0_(V3(sd, 0, .2)); s.telha([Q[0], lerp(Q[0], Q[1], .5) + Z * .006, Q[1] + Z * .004], (.030, .042, .034), (.034, .050, .038), b, CA, Z, nu=11, n=6, pontas=((0, .3),)); s.telha([Q[1] + Z * .02, lerp(Q[1], Q[2], .35), lerp(Q[1], Q[2], .8)], (.028, .038, .030), (.030, .044, .034), b, CA, fo, nu=11, n=6, pontas=((0, .3),)); s.espinhos([(Q[1] + Z * .02, (sd * .5, 0, 1), .08, .014, (0, 0, 0)), (lerp(Q[1], Q[2], .6) + fo * .03, (sd, 0, -.4), .06, .011, (0, 0, -.2))], b, OS)
        for k, (c0, L, w, inc) in enumerate((((sd * .10, -.08, z + .17), 1.0, .19, .32), ((sd * .10, .06, z + .16), .74, .15, .75))):
            U = np.linspace(0, 1, 13); W = np.linspace(-1, 1, 7); X = np.zeros((13, 7, 3)); UV = np.zeros((13, 7, 2)); 
            for i, u in enumerate(U):
                la = w * np.sin(np.clip(u * .93 + .06, 0, 1) ** .62 * 2.98)
                for j, v in enumerate(W): X[i, j] = V3(*c0) + V3(sd * u * L, inc * u * L + v * la * (1.15 if v > 0 else .75) + (.02 * math.sin(u * 40) if v == 1 else 0), .12 * u * L - .05 * u * u + .012 * math.cos(v * 9)); UV[i, j] = v, u
            s.poe(grade(X, False, .005, True, V3(*c0) - Z), X, UV, f'asa{k}{l}', pintor('#d8b060', '#a85c1a', '#2a1a10', fibra=.5, meio_em=.55, borda_em=.93, manchas=.2, linhas=0, brilho=.22, veio=1.)); E_ = [X[:, 1], X[:, 3], X[:, 5]]
            for Q in E_: s.membro(Q[::3], (.014, .010, .007, .003), (.014, .010, .007, .003), f'asa{k}{l}', ES, seg=6, n=8)
@fera('ema_brava', antigo=True, pinta=lambda s, g: corpo_('#0f1a20', '#1f3a40', '#4a3a30', .8, 1.7))
def _(m):
    """Ema de guerra: plumagem petróleo, colarinhos de cobre no pescoço e bico em machado."""
    CO = pintor('#17201f', '#5a3a22', '#c98a4a', meio_em=.5, borda_em=.86, manchas=.5, linhas=5, brilho=.30, veio=.5); PO = OSSO()[1]; O = m.O; J = lambda b, i: V3(*O[b][i]); m.tudo(); m.cara_ave(CO, PO, '#ff6a2a'); Q = [J('pescoco', 1), J('pescoco', 2), J('pescoco2', 2)]; f = PchipInterpolator((0, .5, 1), Q)
    for i in range(7): t = .10 + .115 * i; m.molda([f(t + .13), f(t + .06), f(t)], (0, -1, .1), 150, 'pescoco' if t < .5 else 'pescoco2', CO, fo=.006, nu=21, lim=.25, sobe=.012, pontas=((0, .3), (.5, .2)))
    m.patas(CO, PO, partes=('canela',), ang=84, fo=.008)
    q = J('quadril', 1); r = m.r; L = [(q + V3(r.uniform(-.2, .2), .42 + r.uniform(0, .1), .18 + r.uniform(-.1, .12)), (r.uniform(-.6, .6), 1, r.uniform(.2, 1.1)), r.uniform(.45, .8), .055) for _ in range(20)]; folhas(m, [(J('cabeca', 1) + V3(.012 * (i - 2), .03 * j, .05), (.12 * (i - 2), .9, .8 + .3 * j), .26, .03) for i in range(5) for j in range(2)] , 'cabeca', pintor('#101a22', '#1f5a62', '#d08a4a', fibra=1.6, meio_em=.45, borda_em=.90, manchas=.0, brilho=.34, veio=.3)); folhas(m, L, 'coluna', pintor('#101a22', '#1f5a62', '#d08a4a', fibra=1.6, meio_em=.45, borda_em=.90, manchas=.0, brilho=.34, veio=.3))
@fera('esqueleto', antigo=True, pinta=lambda s, g: (lambda P: np.clip(cor_('#8f8264') * (1 + .28 * ruido(P * 14, 3) + .16 * ruido(P * 60, 5))[:, None] * (1 - .55 * sst(.10, .0, np.abs(ruido(P * 26, 9))))[:, None], 0, 1)))
def _(m):
    """Legionário morto: ferro roído de zinabre sobre osso encardido."""
    FE = pintor('#17191b', '#3f3a34', '#4f9a84', meio_em=.55, borda_em=.86, manchas=1., linhas=4, brilho=.40, veio=.4); O = m.O; J = lambda b, i: V3(*O[b][i]); Z = V3(0, 0, 1); FR = V3(0, -1, 0); PO = OSSO()[1]
    for sd, l in LADOS:
        a, b, c = J('braco' + l, 1), J('antebraco' + l, 1), J('mao' + l, 1); u = N0_(V3(sd * .8, -.3, .5))
        for j, (k, x0, x1, dz) in enumerate(((.9, -.02, .13, -.035), (1.12, -.09, .09, .01))): s_ = V3(sd, 0, 0); m.telha([a + s_ * x0 + Z * dz, a + s_ * (x0 + x1) / 2 + Z * (dz + .012), a + s_ * x1 + Z * (dz - .05)], (.075 * k, .098 * k, .094 * k), (.07 * k, .095 * k, .085 * k), 'braco' + l if j == 0 else 'clavicula' + l, FE, Z, ang=100, nu=21, n=8, pontas=((0, .3), (.5, .22), (1, .15)))
        m.espinhos([(a + V3(sd * x, y, .10), (sd * .5, y * 3, 1), h, .016, (sd * .3, 0, .1)) for x, y, h in ((.05, 0, .14), (.0, .05, .10))], 'clavicula' + l, PO); m.telha([b, lerp(b, c, .45), lerp(b, c, 1.0)], (.044, .058, .050), (.046, .060, .052), 'antebraco' + l, FE, u, ang=112, nu=17, n=8, pontas=((0, .22), (.5, .16))); a, b, c = J('coxa' + l, 1), J('canela' + l, 1), J('pe' + l, 1); m.telha([b + Z * .07, b + FR * .01, lerp(b, c, .22)], (.044, .068, .058), (.046, .074, .062), 'canela' + l, FE, FR, ang=98, nu=15, n=7, pontas=((0, .3),)); m.telha([lerp(b, c, .14), lerp(b, c, .5), lerp(b, c, .98)], (.056, .072, .062), (.058, .078, .064), 'canela' + l, FE, FR, ang=112, nu=17, n=8, pontas=((0, .2), (.5, .16)))
# ================================================================ montarias: só máscara e pernas, a sela fica como está
def _montaria(PL, ES, partes=('ombro', 'braco', 'coxa', 'canela'), chifre=None, ate=.80, ang=66, olho=None, fo=.012, ave=None):
    def f(m):
        if ave: m.tudo()
        m.patas(PL, ES, ang=ang, fo=fo, partes=partes)
        if ave: m.cara_ave(PL, ES or OSSO()[1], ave)
        elif ate: m.mascara(PL, ate, 50, ES, chifre, olho=olho)
    return f
_FE = lambda a, b, c, br=.30: pintor(a, b, c, meio_em=.55, borda_em=.86, manchas=.5, linhas=5, brilho=br, veio=.4)
_MO = dict(lobo_sela=(_FE('#1a1c24', '#4a4650', '#c9b48a'), None, dict(partes=('ombro',))), onca_selada=(_FE('#0b1414', '#12302c', '#a87c34', .24), None, dict(partes=('ombro',), ate=.94, fo=.010)), urso_sela=(_FE('#1e1c1a', '#5a4526', '#b08a4a'), None, dict(partes=('ombro',), fo=.016)),
    javali_sela=(_FE('#1e1c1e', '#4a3a34', '#a8623a', .36), None, dict(partes=('ombro',), ate=.72)), touro_sela=(_FE('#1b1a22', '#5e3f22', '#d0a050'), None, dict(partes=(), fo=.014)), touro_bronze=(_FE('#1a120c', '#7a4a1e', '#e0a850', .24), None, dict(partes=('ombro', 'coxa'), fo=.016)), cavalo_guerra=(_FE('#1a1c22', '#474c58', '#c8a45a', .26), None, dict(partes=('ombro', 'coxa'), ate=0)), cavalo_negro=(_FE('#0c0b10', '#2a2030', '#6a4a90', .24), None, dict(partes=('ombro',), ate=.88)),
    ema_sela=(_FE('#17201f', '#5a3a22', '#c98a4a'), None, dict(partes=(), ave='#ffb02a', fo=.008)))
for _n, (_a, _b, _k) in _MO.items(): FERAS_[_n] = (_montaria(_a, _b, **_k), True, None, None)
if __name__ == '__main__':
    limpar(); raiz, n = sys.argv[1:3]; px = int(sys.argv[3]) if len(sys.argv) > 3 else 2048
    if n in FERAS_:
        fn, antigo, pinta, claro = FERAS_[n]; a_ = EXTRA.get(n); bestiario.EXTRA[n] = lambda s: ((a_ and antigo and a_(s)), fn(Vestido(s))); bestiario.PX_ = px
        if pinta: bestiario.PINTA[n] = pinta
        bestiario.CLARO.pop(n, None); bestiario.AO_ = 48 if px > 1024 else 12; bestiario.fazer(raiz, n)
    else: m = Mestre(n); MONSTROS[n](m); m.sai(raiz, px)
    os._exit(0)
