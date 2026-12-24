#!/bin/bash
# arena.sh <saida.png> <pasta modelos> <pasta cenário> chave=valor...
O=$1; M=$2; C=$3; shift 3; cd "$(dirname "$0")/.."
XDG_DATA_HOME=${TMPDIR:-/tmp}/are_$$ timeout ${TEMPO:-170} xvfb-run -a -s "-screen 0 1920x1080x24" ${GODOT:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64} --path . --resolution ${RES:-1600x900} --audio-driver Dummy --fixed-fps 30 -s res://testes/arena.gd -- saida=$O mod=$M cen=$C "$@" 2>&1 | grep -E "ERROR|Error|at:" | grep -vE "V-Sync|vsync|leaked|PagedAll|paged_all|Dependency" | head -${ERR:-10}
