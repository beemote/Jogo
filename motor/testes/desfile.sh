#!/bin/bash
# desfile.sh <saida.mp4> <modelo.glb> <texturas> <pasta cenário> chave=valor... : personagem de perto em movimento
O=$1; M=$2; T=$3; C=$4; shift 4; cd "$(dirname "$0")/.."; B=${O%.mp4}
XDG_DATA_HOME=${TMPDIR:-/tmp}/des_$$ LP_NUM_THREADS=1 timeout ${TEMPO:-560} xvfb-run -a -s "-screen 0 1280x720x24" ${GODOT:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64} --path . --resolution ${RES:-1280x720} --audio-driver Dummy --fixed-fps 30 --write-movie $B.avi -s res://testes/desfile.gd -- saida=x glb=$M tex=$T cen=$C "$@" 2>&1 | grep -E "SCRIPT|sem |SHADER"
ffmpeg -v error -y -i $B.avi -vf "select=gte(n\,3)" -vsync vfr -an -c:v libx264 -crf 18 -pix_fmt yuv420p $O; rm -f $B.avi; ffprobe -v error -show_entries format=duration -of csv=p=0 $O
