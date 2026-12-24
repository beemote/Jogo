#!/bin/bash
# testam.sh <pasta> <tamanho> <fera> [corpo arma] : esculpe, monta e fotografa uma criatura
Q=$1; T=$2; F=$3; shift 3; cd "$(dirname "$0")"; PY=${PY:-/home/user/ferramentas/venv/bin/python}; L=(); for p in "$@"; do L+=(${F}_$p); done; [ $# -gt 0 ] && MOD=monstros.py bash treina.sh $Q $T "${L[@]}"
($PY monta.py $Q $Q/$F.glb $F m_${F}_corpo & [ -f $Q/m_${F}_arma.pk ] && $PY monta.py $Q $Q/${F}_arma.glb solto m_${F}_arma; wait) 2>&1 | grep -E "Error"
E=; [ -f $Q/${F}_arma.glb ] && E=espada=$Q/${F}_arma.glb
D3=${D3:-3.6} Y3=${Y3:-2.1} bash ../../testes/vitrine3.sh $Q/v_$F.png $Q/$F.glb $Q $E dist=${D:-7.4} alvo=${Y:-1.35}
