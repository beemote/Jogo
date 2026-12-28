#!/bin/bash
# baixa_base.sh <pasta> : traz as duas bases gratuitas do Escultor (só os arquivos usados). Depois: source <pasta>/base.env
#  - MakeHuman (corpo, músculos, esqueleto): recursos em CC0, uso livre inclusive comercial
#  - CMU Motion Capture (movimentos): uso livre inclusive comercial; crédito pedido: mocap.cs.cmu.edu
set -e; D=$(mkdir -p "$1" && cd "$1" && pwd)
pega() { [ -d "$D/$1/.git" ] || git clone -q --depth 1 --filter=blob:none --no-checkout "$2" "$D/$1"; cd "$D/$1"; shift 2; git sparse-checkout set --no-cone "$@"; git checkout -q; }
pega makehuman https://github.com/makehumancommunity/makehuman /LICENSE.ASSETS.md /LICENSE.md /makehuman/data/3dobjs/base.obj /makehuman/data/rigs/ '/makehuman/data/targets/macrodetails/*' /makehuman/data/targets/torso/ /makehuman/data/targets/head/ /makehuman/data/targets/armslegs/ /makehuman/data/targets/expression/ /makehuman/data/targets/eyes/ /makehuman/data/targets/chin/ /makehuman/data/targets/neck/ /makehuman/data/targets/eyebrows/ /makehuman/data/targets/mouth/ /makehuman/data/targets/nose/
M=(); for n in 02_01 02_03 02_04 02_05 02_06 02_07 02_08 02_09 09_01 14_01 16_35 20_08 28_11 54_10 55_28 62_10 79_01 79_53 80_49 80_71 90_16 90_18 91_05 91_07 104_41 104_42 111_33 120_02 120_03 120_22 124_07 132_42 137_29 144_20; do s=${n%_*}; M+=("/data/$(printf %03d $((10#$s)))/$n.bvh"); done
pega cmu-mocap https://github.com/una-dinosauria/cmu-mocap /README.md "${M[@]}"
printf 'export BASE_MH=%s\nexport BASE_MOCAP=%s\n' "$D/makehuman/makehuman/data" "$D/cmu-mocap" > "$D/base.env"; echo "ok: source $D/base.env"
