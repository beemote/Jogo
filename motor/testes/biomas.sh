#!/bin/bash
# biomas.sh <saida> zona:bichos:arma:roupa ... (duas de cada vez)
D=$1; shift; cd "$(dirname "$0")/.."; for q in "$@"; do IFS=: read z l a r <<< "$q"; while [ $(jobs -r | wc -l) -ge 2 ]; do sleep .5; done; (EXTRA="--zona=$z --l=$l --arma=$a --roupa=$r $MAIS" bash testes/roda.sh $D/$z 40 | grep -v "^==\|^$" ) & done; wait
