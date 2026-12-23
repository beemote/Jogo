from oficina import *; import pickle
from multiprocessing import Pool
q, sai = sys.argv[1], sys.argv[2]
def f(a):
    n, ps, az = a; limpar(); 
    ds = [pickle.load(open(f'{q}/{p}.pk', 'rb')) for p in ps.split()]
    for i, d in enumerate(ds): vira_objeto(d)
    foto(f'{sai}/{n}.png', (0, 0, 1.0), 6.0, az, 14, 460, 640, 24, lente=95)
L = [('nu', 'rosto cabelo_curto barba peito_nu pes_nu', 28), ('placa', 'rosto cabeca_placa peito_placa pes_placa', 28), ('couro', 'rosto cabeca_couro peito_couro pes_couro', 28), ('pano', 'rosto cabeca_pano cabelo_longo peito_pano pes_pano', 28), ('costas', 'rosto cabelo_coque peito_placa pes_placa capa', 200)]
if __name__ == '__main__':
    f(L[int(sys.argv[3])]); os._exit(0)
