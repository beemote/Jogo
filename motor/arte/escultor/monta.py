"""Junta as peças (.pk) num GLB com esqueleto e animações; as texturas ficam ao lado (.png).
uso: monta.py <pasta> <saida.glb> <gente|nome da criatura> peça[,peça]"""
from motor import *; import pickle
def vestir_(o, arm): m = o.modifiers.new('Armature', 'ARMATURE'); m.object = arm; o.parent = arm
if __name__ == '__main__':
    q, sai, tipo, ps = sys.argv[1:5]; limpar()
    if tipo == 'solto':
        O = []
        for n in ps.split(','): d = pickle.load(open(f'{q}/{n}.pk', 'rb')); d['W'] = None; O.append(objeto(d))
        exportar(sai, O); print('ok', sai, flush=True); os._exit(0)
    if tipo == 'gente': import heroi as M; import anima_gente; an = anima_gente.bonecos
    else: import monstros; M = monstros.FERAS[tipo]; M.OSSOS = M.base()[1]; an = M.animar
    arm = esqueleto('Esqueleto', M.OSSOS); O = [arm]
    for n in ps.split(','): o = objeto(pickle.load(open(f'{q}/{n}.pk', 'rb'))); vestir_(o, arm); O.append(o)
    an(arm); exportar(sai, O); print('ok', sai, flush=True); os._exit(0)
