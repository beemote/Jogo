#!/bin/bash
# testes/foto3d.sh <teste> [largura x altura]  → roda um teste com tela (LUGARES, SAIDA…) e mostra só o que importa
cd "$(dirname "$0")/.."; G=${GODOT:-$(command -v godot || echo /home/user/ferramentas/Godot_v4.3-stable_linux.x86_64)}
[ -n "$SEM_IMPORTAR" ] || "$G" --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error" -A1 | head -${LINHAS:-20}
timeout ${TEMPO:-100} xvfb-run -a -s "-screen 0 1920x1080x24" "$G" --audio-driver Dummy --rendering-method ${MODO:-forward_plus} --resolution ${2:-1280x720} --path . "res://testes/$1.tscn" 2>&1 | grep -vE "^\s*$|Godot Engine|OpenGL API|WARNING|generate_lods" | awk '!v[$0]++' | head -${LINHAS:-40}
