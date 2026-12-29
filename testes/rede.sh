#!/bin/bash
# rede.sh <saida> <parte...>: um servidor e três jogos por parte, cada parte em uma porta
D=$1; shift; cd "$(dirname "$0")/.."; G=/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64; mkdir -p $D; N=0
E=$(timeout 40 $G --headless --path . --quit-after 3 -- --roteiro=res://testes/rede.gd --parte=0 2>&1 | grep -A1 "Parse Error" | head); if [ -n "$E" ]; then echo "$E"; exit 1; fi
for p in "$@"; do
  X=$D/r$p; rm -rf $X; mkdir -p $X; N=$((N+1)); PT=$((7710+${p%b}))
  ( $G --headless --path . -- --servidor --porta=$PT --dados=$X/mundo > $X/servidor.txt 2>&1 & S=$!; PO=; if [ ${p%b} -ge 7 ]; then if [ -n "$WRANGLER" ]; then (cd servidor/ponte; exec node $WRANGLER dev --port $((7810+p)) --persist-to $X/wr > $X/ponte.txt 2>&1) & PO=$!; sleep 9; else PORT=$((7810+p)) ${BUN:-bun} servidor/ponte/ponte.js > $X/ponte.txt 2>&1 & PO=$!; fi; fi; sleep 1.5
    for q in ${PAPEIS:-a b c}; do (XDG_DATA_HOME=$X/d_$q timeout ${TEMPO:-150} $([ "$FOTO" = $q ] && echo "xvfb-run -a $G --resolution ${RES:-1280x720} --audio-driver Dummy" || echo "$G --headless") --max-fps 30 --path . -- --roteiro=res://testes/rede.gd --parte=$p --papel=$q --porta=$PT $([ $p = 6b ] || echo --ponte=ws://127.0.0.1:$((7810+p))) --out=$X $EXTRA > $X/$q.txt 2>&1) & W="$W $!"; done; wait $W; kill $S $PO ) &
done; wait
for p in "$@"; do echo "=== parte $p"; grep -h "RUINS\|FALHOU\|SCRIPT ERROR\|at: .*res://" $D/r$p/*.txt | sort | uniq -c | sort -rn | head -${LIN:-25}; echo "ok: $(cat $D/r$p/*.txt | grep -c '   ok ')"; done
