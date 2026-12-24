#!/bin/bash
# provador.sh <saida.png> <lista> [k=v]
O=$1; L=$2; shift 2; cd "$(dirname "$0")/.."; X=$(mktemp -d); XDG_DATA_HOME=$X timeout 170 xvfb-run -a -s "-screen 0 800x800x24" ${G:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64} --path . --resolution 64x64 --audio-driver Dummy -s testes/provador.gd -- saida=$O "L=$L" "$@" 2>&1 | grep -E "ERROR|at:|SCRIPT" | grep -v -i leak | head -${ERR:-12}; ls $O >/dev/null
