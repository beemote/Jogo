#!/bin/bash
# testa.sh <pasta> <tamanho> peças... : esculpe só as peças pedidas, monta o herói e fotografa (v.png)
Q=$1; T=$2; shift 2; cd "$(dirname "$0")"; PY=${PY:-/home/user/ferramentas/venv/bin/python}; [ $# -gt 0 ] && bash treina.sh $Q $T "$@"
($PY monta.py $Q $Q/heroi.glb gente h_peito,h_pes,h_cabeca,h_capa & $PY monta.py $Q $Q/espada.glb solto h_espada; wait) 2>&1 | grep -E "Error"
bash ../../testes/vitrine3.sh $Q/v.png $Q/heroi.glb $Q espada=$Q/espada.glb
