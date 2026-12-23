#!/bin/bash
# blender/ver.sh pasta_saida pacote[#filtro] …  → folhas de conferência
G=${GODOT:-/home/user/ferramentas/Godot_v4.3-stable_linux.x86_64}; D=$(cd "$(dirname "$0")"; pwd); O=$1; shift; A=()
for p in "$@"; do f=${p%%#*}; r=""; [[ $p == *#* ]] && r="#${p#*#}"; [ -f "$f" ] || f=$D/../assets/modelos/props/$f.glb; b=$(basename "${p%%#*}" .glb); A+=("$f$r" "$O/$b"); done
timeout 300 xvfb-run -a -s "-screen 0 1800x1200x24" $G --audio-driver Dummy --rendering-driver opengl3 --path "$D/ver" --resolution 1800x1200 -- "${A[@]}" 2>&1 | grep -iE "error" | head -10
