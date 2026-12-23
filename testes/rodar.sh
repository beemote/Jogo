#!/bin/bash
# Roda um teste: testes/rodar.sh <nome>   (ex.: etapa1). GODOT = caminho do executável do Godot 4.3. TEMPO = segundos (padrão 600).
# Testes "_foto" precisam de tela: rodam com xvfb-run (tela virtual) quando não há monitor.
# Erro de código num teste faz o Godot ficar parado: o tempo máximo garante que nunca trava (e o erro aparece na saída).
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-godot}
"$GODOT" --headless --path . --import > /dev/null 2>&1   # importa o que for novo (desenhos, sons, complementos); a 1ª vez leva 1–2 min
if [[ "$1" == *_foto || "$1" == *_celular ]]; then
  if [ -z "$DISPLAY" ] && command -v xvfb-run > /dev/null; then
    timeout "${TEMPO:-600}" xvfb-run -a -s "-screen 0 2560x1440x24" stdbuf -oL -eL "$GODOT" --rendering-driver opengl3 --resolution ${TELA:-2400x1080} --path . "res://testes/$1.tscn"
  else
    timeout "${TEMPO:-600}" stdbuf -oL -eL "$GODOT" --resolution ${TELA:-2400x1080} --path . "res://testes/$1.tscn"
  fi
else
  timeout "${TEMPO:-600}" stdbuf -oL -eL "$GODOT" --headless --path . "res://testes/$1.tscn"
fi
s=$?
[ $s -eq 124 ] && echo "TEMPO ESGOTADO (erro de código? veja SCRIPT ERROR acima)"
exit $s
