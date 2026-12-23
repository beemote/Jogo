#!/bin/bash
# gente.sh pasta_trabalho pasta_fotos : esculpe, pinta e fotografa
PY=/home/user/ferramentas/venv/bin/python; cd "$(dirname "$0")"
echo peito_placa,barba peito_pano,cabelo_coque peito_couro,capa pes_placa,cabelo_longo pes_couro,cabelo_curto peito_nu,mascara cabeca_placa,avental cabeca_pano,rosto cabeca_couro,pes_pano pes_nu | tr ' ' '\n' | xargs -P4 -I{} timeout 250 $PY gente.py $1 {} 2>&1 | grep -E 'Error|line [0-9]+|VAZIO'
seq 0 4 | xargs -P3 -I{} timeout 100 $PY ver_gente.py $1 $2 {} 2>&1 | grep -E 'Error|line [0-9]+'
$PY colar.py $2/gente.png 5 $2/{nu,placa,couro,pano,costas}.png
