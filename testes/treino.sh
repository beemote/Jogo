#!/bin/bash
# treino.sh <n> <pasta> [q=a,b,c]  : grava os quadros da suprema n em 4 processos
cd "$(dirname "$0")/.."; G=/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64; N=$1; D=$2; Q=$3; mkdir -p $D
P=($(echo $Q | tr ',' ' ')); for i in 0 1 2 3; do L=""; for ((k=i;k<${#P[@]};k+=4)); do L="$L,${P[k]}"; done; [ -n "$L" ] && (timeout ${TEMPO:-60} xvfb-run -a -s "-screen 0 640x480x24" $G --path . --resolution 320x200 res://testes/estudio.tscn --audio-driver Dummy -- --n=$N --out=$D --q=${L:1} --w=${W:-576} 2>&1 | grep -E "ERROR|error|at:|Parse" | sort | uniq -c | head -8) & done; wait
