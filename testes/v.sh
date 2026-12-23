#!/bin/bash
# v.sh: só confere se os scripts carregam
cd "$(dirname "$0")/.."; timeout 50 /home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64 --headless --path . --quit-after ${1:-30} -- --roteiro=res://testes/carrega.gd 2>&1 | grep -A2 -E "SCRIPT ERROR|Parse Error|SHADER ERROR" | head -30
