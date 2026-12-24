#!/bin/bash
# Refaz TODOS os modelos do mapa e das salas (13 s em 4 processos) → assets/modelos/props/*.glb + dados/modelos3d.json
cd "$(dirname "$0")"; B=${BPY:-/home/user/ferramentas/bl/bin/python}; rm -rf indice_partes; [ -f usados.json ] || $B usados.py
run(){ $B props.py "$1" 2>&1 | grep -v "INFO\|ERROR Draco\|ERROR Mesh"; }
run 'predios|coleta|dec_.*' & run 'sala_[a-c].*|obj_[a-c].*' & run 'sala_[d-m].*|obj_[d-m].*' & run 'sala_[n-z].*|obj_[n-z].*|sala_[^a-z].*|frm.*|til.*|masm_.*' & wait
python3 - <<'P'
import json,glob
i={};c={};x={}
for a in glob.glob('indice_partes/*.json'):
    n=a.split('/')[-1]; (c if n[:5]=='cores' else x if n[:6]=='caixas' else i).update(json.load(open(a)))
json.dump(i,open('../dados/modelos3d.json','w'),separators=(',',':'),sort_keys=True); json.dump(c,open('cores.json','w')); json.dump(x,open('caixas.json','w')); print(len(i),'modelos no índice')
P
rm -rf indice_partes
$B enxugar.py ../assets/modelos/props/*.glb   # arquivos menores (só mexe nos que ainda não passaram por aqui)
$B suavizar.py ../assets/modelos/props/*.glb   # normais redondas (sem isto tudo fica facetado)
