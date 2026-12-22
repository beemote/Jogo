#!/bin/bash
# Uso: GODOT=/caminho/godot DEST=pasta [FOTOS=02_vilarejo,11_buraco_negro] testes/fotos_rapidas.sh
cd "$(dirname "$0")/.." && mkdir -p "$DEST"
xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --rendering-driver opengl3 --resolution 1600x900 --path . res://testes/fotos.tscn 2>&1 | grep -E "FOTO|TUDO|ERROR|error|rror:|at:.*res://" | grep -vE "status < 0|ALSA" | sort -u
