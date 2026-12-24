#!/bin/bash
# filme_arena.sh <saida.mp4> <modelos> <cenário> <partes> <s por parte> chave=valor... : grava em pedaços paralelos (4 por vez) e junta
O=$1; M=$2; C=$3; N=$4; L=$5; shift 5; cd "$(dirname "$0")/.."; B=${O%.mp4}; G=${GODOT:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64}
for i in $(seq 0 $((N-1))); do t=$(python3 -c "print(max(.04,$i*$L))"); echo $i $t; done | xargs -P 4 -L 1 sh -c 'XDG_DATA_HOME=${TMPDIR:-/tmp}/fil_$$ LP_NUM_THREADS=1 timeout 1500 xvfb-run -a -s "-screen 0 1280x720x24" '"$G"' --path . --resolution '"${RES:-1280x720}"' --audio-driver Dummy --fixed-fps 30 --write-movie '"$B"'_$0.avi -s res://testes/arena.gd -- saida=x mod='"$M"' cen='"$C"' filme=$1 dura='"$L $*"' > '"$B"'_$0.txt 2>&1'
for i in $(seq 0 $((N-1))); do ffmpeg -v error -y -i ${B}_$i.avi -vf "select=gte(n\,${PULA:-3})" -vsync vfr -an -c:v libx264 -crf 18 -pix_fmt yuv420p ${B}_$i.mp4; echo "file '${B}_$i.mp4'"; done > $B.lst
ffmpeg -v error -y -f concat -safe 0 -i $B.lst -c copy $O; rm -f ${B}_*.avi; ffprobe -v error -show_entries format=duration -of csv=p=0 $O
