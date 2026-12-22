#!/bin/bash
# Roda as fotos em 3 jogos ao mesmo tempo. GODOT=... DEST=... testes/fotos_paralelas.sh grupo1 grupo2 grupo3
D="$(dirname "$0")"; n=0
for g in "$@"; do n=$((n+1)); ( FOTOS=$g timeout 400 "$D/fotos_rapidas.sh" > "$DEST.$n.log" ) & done; wait
cat "$DEST".*.log | sort | uniq -c
