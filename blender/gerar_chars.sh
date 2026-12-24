#!/bin/bash
# Refaz personagens, monstros, bichos, montarias, barcos e animações → assets/modelos/{chars,anim} + dados/personagens3d.json   (um argumento = só os ids que casam)
cd "$(dirname "$0")"; B=${BPY:-/home/user/ferramentas/bl/bin/python}; rm -rf indice_partes; mkdir indice_partes; M=$(mktemp)
unset x; run(){ $B personagens.py "$@" 2>&1 | grep -E "ERRO|OSSO|Error|error:" ; }
if [ -n "$1" ]; then for k in 0 1 2 3; do run "$1" $k 4 & done; wait; else run 0 4 & run 1 4 & run 2 4 & (run 3 4; run anims) & wait; fi
python3 - <<'P'
import json,glob,os
o='../dados/personagens3d.json'; d=json.load(open(o)) if os.path.exists(o) else {'familias':{},'personagens':{}}
for a in glob.glob('indice_partes/*.json'):
    for k,v in json.load(open(a)).items(): d[k].update(v)
json.dump(d,open(o,'w'),ensure_ascii=False,separators=(',',':'),sort_keys=True); print(len(d['personagens']),'personagens',len(d['familias']),'famílias')
P
rm -rf indice_partes
find ../assets/modelos/chars ../assets/modelos/anim -name '*.glb' -newer $M -print0 | xargs -0 -r $B enxugar.py; $B suavizar.py ../assets/modelos/chars/*.glb; rm -f $M   # arquivos menores (só mexe nos que ainda não passaram por aqui)
