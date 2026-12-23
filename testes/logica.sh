#!/bin/bash
# logica.sh <saida> 1 2 3
D=$1; shift; mkdir -p $D; cd "$(dirname "$0")/.."
E=$(timeout 40 /home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64 --headless --path . --quit-after 2 2>&1 | grep -A1 -E "SCRIPT ERROR" | head -12); if [ -n "$E" ]; then echo "$E"; exit 1; fi
for p in "$@"; do (XDG_DATA_HOME=$D/dl_$p timeout ${TEMPO:-100} /home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64 --headless --path . --fixed-fps 20 -- --roteiro=res://testes/logica.gd --parte=$p --out=$D $EXTRA > $D/logl_$p.txt 2>&1 & X=$!; while kill -0 $X 2>/dev/null; do sleep 1; grep -q "Parse Error" $D/logl_$p.txt && kill $X; done; wait $X; echo "saida $?" >> $D/logl_$p.txt) & done; wait
for p in "$@"; do echo "== logica $p"; grep -v "leaked\|^$\|Parameter \"m\"\|mesh_get_surface\|cleanup\|still in use\|resource.cpp\|Godot Engine" $D/logl_$p.txt | head -c 3500; done
