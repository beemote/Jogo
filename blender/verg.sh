#!/bin/bash
# blender/verg.sh saida anim[@tempo][,anim…] regex [giro]  → folhas de conferência dos personagens em pose
G=${GODOT:-/home/user/ferramentas/Godot_v4.3-stable_linux.x86_64}; D=$(cd "$(dirname "$0")"; pwd)
timeout 200 xvfb-run -a -s "-screen 0 1800x1200x24" $G --audio-driver Dummy --rendering-driver opengl3 --path "$D/ver" --resolution 1800x1200 res://gente.tscn -- gente "$@" 2>&1 | grep -iE "error|at:" | head -10
