#!/bin/bash
# roda.sh <saida> parte1 parte2 ... : cada parte num jogo separado, ao mesmo tempo
D=$1; shift; mkdir -p $D; cd "$(dirname "$0")/.."
E=$(timeout 40 /home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64 --headless --path . --quit-after 2 2>&1 | grep -A1 -E "SCRIPT ERROR" | head -12); if [ -n "$E" ]; then echo "$E"; exit 1; fi
for p in "$@"; do (XDG_DATA_HOME=$D/dados_$p timeout ${TEMPO:-170} xvfb-run -a -s "-screen 0 1280x720x24" /home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64 --path . --resolution ${RES:-1280x720} --audio-driver Dummy --fixed-fps ${FPS:-20} -- --roteiro=res://testes/${ROT:-roteiro}.gd --parte=$p --out=$D $EXTRA 2>&1 | grep -vE "V-Sync|vsync|^$|OpenGL API|Godot Engine|pressed\.png" > $D/log_$p.txt) & done; wait
for p in "$@"; do echo "== $p"; head -c 2500 $D/log_$p.txt; done
