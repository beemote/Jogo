#!/bin/bash
# celular.sh <jogo.apk> <saida> partes...  Abre o PRÓPRIO APK no modo gráfico do celular (OpenGL ES) com a proteção de memória do Android.
# parte 0 = só abrir até o menu. Rodar SEMPRE antes de entregar um APK. Precisa de libegl1 e gcc.
cd "$(dirname "$0")"; T=$PWD; A=$(realpath "$1"); O=$2; shift 2; mkdir -p "$O"; G=${GODOT:-/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64}
if grep -l 'type="CompressedTexture2DArray"' ../texturas/*.import | xargs grep -l "compress/mode=2"; then echo "RUIM: Texture2DArray comprimida derruba o Android"; fi
gcc -O2 -shared -fPIC -fno-builtin -o "$O/guarda.so" guarda.c ; [ -n "$JA" ] || { rm -rf "$O/apk"; mkdir "$O/apk"; unzip -q "$A" "assets/*" -d "$O/apk"; }; mkdir -p "$O/apk/assets/testes"; cp *.gd "$O/apk/assets/testes/"
for p in "$@"; do
	if [ $p = 0 ]; then F="--quit-after 40"; E=; else F=; E="-- --roteiro=res://testes/roteiro.gd --parte=$p --fixo --out=$O $EXTRA"; fi
	XDG_DATA_HOME=$O/d$p timeout ${TEMPO:-100} xvfb-run -a -s "-screen 0 1280x720x24" env LD_PRELOAD=$O/guarda.so $G --path "$O/apk/assets" --rendering-driver opengl3_es --resolution 1280x720 --audio-driver Dummy --fixed-fps 20 $F $E > "$O/c$p.txt" 2>&1
	R=$?; N=$(grep -c "crashed\|SCRIPT ERROR\|SHADER ERROR\|Failed loading" "$O/c$p.txt"); echo "parte $p saida $R erros $N"; done
