#!/bin/bash
# folha.sh <saida.png> <modelo.glb> <texturas> chave=valor... : quadros da animação lado a lado
O=$1; M=$2; T=$3; shift 3; cd "$(dirname "$0")/.."; X=${TMPDIR:-/tmp}/fol_$$
XDG_DATA_HOME=$X timeout ${TEMPO:-110} xvfb-run -a -s "-screen 0 800x800x24" ${GODOT:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64} --path . --resolution 280x280 --audio-driver Dummy --fixed-fps 30 -s res://testes/folha.gd -- saida=$O glb=$M tex=$T "$@" 2>&1 | grep -E "SCRIPT|rror:|sem |Parse" | grep -vE "V-Sync|leaked|Paged|freed" | head
