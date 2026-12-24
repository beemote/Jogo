#!/bin/bash
# treina.sh <pasta> <tamanho> peça... : esculpe peças em paralelo (no máximo 4)
Q=$1; T=$2; shift 2; mkdir -p $Q; cd "$(dirname "$0")"; PY=${PY:-/home/user/ferramentas/venv/bin/python}
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c "OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 timeout 560 $PY ${MOD:-heroi.py} $Q {} $T > $Q/{}.txt 2>&1 || true"
for p in "$@"; do echo "== $p: $(grep -E 'triângulos|VAZIO' $Q/$p.txt | tr '\n' ' ') $(tail -1 $Q/$p.txt)"; grep -B3 -E "^[A-Za-z]*Error" $Q/$p.txt | head -8; done
