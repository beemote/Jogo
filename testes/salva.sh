#!/bin/bash
# salva.sh <saida> [segundos antes de matar]: joga, mata o programa sem avisar, abre de novo e confere tudo
D=$1; mkdir -p $D; cd "$(dirname "$0")/.."; export XDG_DATA_HOME=$D/dados; U=$D/dados/godot/app_userdata/Ferrovento; G=/home/user/ferramentas/godot/Godot_v4.3-stable_linux.x86_64
r(){ timeout 60 $G --headless --path . -- --roteiro=res://testes/salva.gd --out=$D --parte=$1 2>&1 | grep -E "IGUAL|FALHOU|ficha|salvar us|missao|salvou|SCRIPT|^\{"; }
[ -d "$U" ] && rm -f "$U"/ferrovento_0.json*
$G --headless --path . -- --roteiro=res://testes/salva.gd --out=$D --parte=joga --dorme=$2 > $D/joga.txt 2>&1 & X=$!
for i in $(seq 60); do grep -q PRONTO $D/joga.txt && break; sleep 1; done; kill -9 $X; grep -E "missao|salvou|SCRIPT|PRONTO" $D/joga.txt
echo "1. morto sem aviso"; r volta; ls -la "$U" | awk '{print $5,$9}' | grep ferrovento_0
echo "2. gravação mais nova cortada ao meio"; N=$(cd "$U"; for a in ferrovento_0.json ferrovento_0.json.2; do echo "$(head -1 $a | tr -d '#' | cut -d' ' -f1) $a"; done | sort -n | tail -1 | cut -d' ' -f2); truncate -s 900 "$U/$N"; r volta
echo "3. só o temporário da versão antiga"; V=$(ls -S "$U"/ferrovento_0.json* | head -1); tail -n +2 "$V" > $D/velho; rm -f "$U"/ferrovento_0.json*; cp $D/velho "$U/ferrovento_0.json.tmp"; r volta
echo "4. arquivo da versão antiga"; rm -f "$U"/ferrovento_0.json*; cp $D/velho "$U/ferrovento_0.json"; r volta
echo "5. botão Voltar, trocar de aplicativo e personagem cheio"; rm -f "$U"/ferrovento_0.json*; r botao
