#!/bin/bash
# filme.sh <saida.mp4> argumentos do roteiro 41 (--zona= --l= --arma= --roupa= --hs= --dentro=)
O=$1; shift; cd "$(dirname "$0")/.."; B=${O%.mp4}; XDG_DATA_HOME=${TMPDIR:-/tmp}/fil_$$ timeout ${TEMPO:-900} xvfb-run -a -s "-screen 0 1280x720x24" ${GODOT:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64} --path . --resolution ${RES:-960x540} --audio-driver Dummy --fixed-fps 24 --write-movie $B.avi -- --roteiro=res://testes/roteiro.gd --parte=41 "$@" 2>&1 | grep -A2 "SCRIPT\|Parse"
ffmpeg -v error -y -i $B.avi -vf "trim=start=${CORTE:-1.6},setpts=PTS-STARTPTS" -c:v libx264 -crf 19 -pix_fmt yuv420p -c:a aac -af "atrim=start=${CORTE:-1.6},asetpts=PTS-STARTPTS" $O; rm -f $B.avi; ffprobe -v error -show_entries format=duration -of csv=p=0 $O
