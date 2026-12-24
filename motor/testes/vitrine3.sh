#!/bin/bash
# vitrine3.sh <saida.png> <glb> <tex> [args comuns] : frente, costas e perto, lado a lado
O=$1; G=$2; T=$3; shift 3; D=$(dirname "$0"); B=${O%.png}; X="glb=$G tex=$T $*"
bash $D/vitrine.sh $B-a.png $X az=${A1:-25} & bash $D/vitrine.sh $B-b.png $X az=${A2:-205} & bash $D/vitrine.sh $B-c.png $X az=${A3:-12} dist=${D3:-2.3} alvo=${Y3:-1.48} & wait
python3 -c "
from PIL import Image
import sys
W=Image.new('RGB',(2100,933))
for i,f in enumerate('abc'): W.paste(Image.open('$B-'+f+'.png').convert('RGB').resize((700,933)),(700*i,0))
W.save('$O')"
