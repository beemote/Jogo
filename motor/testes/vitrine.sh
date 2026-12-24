#!/bin/bash
# vitrine.sh <saida.png> chave=valor ... : foto de um modelo esculpido (várias chamadas em paralelo com &)
O=$1; shift; cd "$(dirname "$0")/.."
XDG_DATA_HOME=${TMPDIR:-/tmp}/vit_$$ timeout 100 xvfb-run -a -s "-screen 0 1280x1280x24" ${GODOT:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64} --path . --resolution ${RES:-900x1200} --audio-driver Dummy --fixed-fps 30 -s res://testes/vitrine.gd -- saida=$O "$@" 2>&1 | grep -E "ERROR|Error" | grep -vE "vento_t|V-Sync" | head -${ERR:-6}
