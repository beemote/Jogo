#!/bin/bash
# Refaz só os móveis das salas (sala_*) e junta no índice dados/modelos3d.json
cd "$(dirname "$0")"; B=${BPY:-/home/user/ferramentas/bl/bin/python}; rm -rf indice_partes; $B salas.py 2>&1 | grep -v "INFO\|ERROR"
run(){ $B props.py "$1" 2>&1 | grep -v "INFO\|ERROR Draco\|ERROR Mesh"; }
run 'sala_[ab].*' & run 'sala_c.*' & run 'sala_[f-p].*' & run 'sala_[t-z].*' & run 'masm_.*' & wait
python3 - <<'P'
import json,glob
f='../dados/modelos3d.json'; i=json.load(open(f))
for a in glob.glob('indice_partes/*.json'):
    if a.split('/')[-1][:5] not in('cores','caixa'): i.update(json.load(open(a)))
json.dump(i,open(f,'w'),separators=(',',':'),sort_keys=True); print(len(i),'modelos no índice')
P
rm -rf indice_partes
