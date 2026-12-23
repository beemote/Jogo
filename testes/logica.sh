#!/bin/bash
# logica.sh <saida> 1 2 3
D=$1; shift; mkdir -p $D; cd "$(dirname "$0")/.."
for p in "$@"; do (XDG_DATA_HOME=$D/dl_$p timeout ${TEMPO:-100} /home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64 --headless --path . --fixed-fps 20 -- --roteiro=res://testes/logica.gd --parte=$p --out=$D $EXTRA > $D/logl_$p.txt 2>&1; echo "saida $?" >> $D/logl_$p.txt) & done; wait
for p in "$@"; do echo "== logica $p"; grep -v "leaked\|^$\|Parameter \"m\"\|mesh_get_surface\|cleanup\|still in use\|resource.cpp\|Godot Engine" $D/logl_$p.txt | head -c 3500; done
