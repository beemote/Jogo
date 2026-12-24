---
name: novo-personagem
description: Cria ou refaz personagens, armaduras, armas, monstros, chefes, cenários, chãos, árvores e mapas para jogo em Godot no estilo sombrio e realista do Ferrovento (metal gravado e gasto, malha, couro, carne, osso, pedra em ruína, sol baixo e sombra quase preta), esculpidos por programa no Blender com cor, relevo e material. Use quando pedirem "cria um personagem", "novo monstro", "armadura", "faz um mapa", "árvore", "cenário", "nesse estilo", "igual a esta imagem", ou quando mandarem imagem ou vídeo de personagem, criatura ou mapa como referência.
---

# Personagem, monstro ou mapa no estilo da casa

Responda em português do Brasil. O jogo é o Ferrovento: repositório `beemote/Jogo`, branch `ferrovento`, Godot 4.3 (`gl_compatibility`, tem de rodar em celular). Antes de começar, leia [ESTUDO.md](ESTUDO.md): são as medidas e as regras tiradas da referência.

## Regras principais
- A referência ensina o **estilo**. O desenho é nosso: nada de copiar personagem, monstro, nome, marca, símbolo ou imagem de outro jogo, e nenhum arquivo de fora entra no repositório.
- Pessoas têm proporção real: cerca de 8 cabeças de altura, mão e pé pequenos. Nada de cabeção nem olho grande.
- Uma silhueta que se lê de longe (galhada, asas no elmo, corcunda, manto) mais um único ponto de brilho.
- Nada de luz pintada na cor. Quem faz a luz é o relevo, a aspereza e o metal.

## O que perguntar
Nada, se der para decidir. Basta uma imagem, um vídeo **ou** uma frase. O que faltar, escolha e diga o que escolheu.

## Passo a passo
1. **Referência, se houver.** Vídeo: `ffmpeg -i v.mp4 -vf "fps=1,scale=640:-1,tile=3x3" f_%02d.png` e olhe todas as folhas. Anote silhueta, camadas de roupa de dentro para fora, materiais, 4 cores e onde brilha. Mapa: anote chão, o que cerca a cena, o que está espalhado, de onde vem a luz. Compare os números com `python3 arte/escultor/mede.py "nome=arquivos"`.
2. **Escolha o molde:**
   | Molde | Onde | Serve para |
   |---|---|---|
   | Herói de placa | `heroi.py` (peito, pes, cabeca, capa, espada) | armaduras, soldados, cavaleiros |
   | Vidente | `monstros.py` `Vidente` | mantos, magos, cultistas |
   | Ossudo | `Ossudo` | esqueletos, mortos com armadura |
   | Carrasco | `Carrasco` | brutos e chefes de dois pés, qualquer tamanho (`bip(...)` monta o esqueleto) |
   | Carniceiro | `Carniceiro` | bichos de quatro patas |
   | Cenário | `cenario.py` | muro, arco, coluna, toco, coluna caída, entulho, braseiro, jaula, ossada, árvore, estátua, estandarte, pedras |
   | Chão | `chaos.py` | lajes, terra, grama, areia (repetem sem emenda) |
3. **Escreva** a peça nova como função (ou classe em `FERAS`) que devolve uma lista de grupos, um por material. Trabalhe de dentro para fora: corpo, pano, malha, chapa, couro, enfeite, brilho.
4. **Esculpa e fotografe:**
   - Herói: `bash arte/escultor/testa.sh <pasta> 1024 peito pes cabeca capa espada` faz `v.png` (frente, costas, perto).
   - Criatura: `bash arte/escultor/testam.sh <pasta> 1024 nome corpo arma` faz `v_nome.png`. `D`, `Y` = distância e altura da câmera; `D3`, `Y3` = as da foto de perto.
   - Cenário: `MOD=cenario.py bash arte/escultor/treina.sh <pasta> 1024 muro arco`. Chão: `python arte/escultor/chaos.py <pasta> todos 1024`.
   - Final: tamanho 2048 para o que aparece de perto.
5. **Olhe a foto e corrija.** Sempre. Duas ou três voltas é o normal.
6. **Ponha na cena de verdade:** `bash testes/arena.sh <foto.png> <pasta modelos> <pasta cenário> cam=jogo` (`cam=medio|heroi|perto|fera`, `mapa=ruina|mata`). Precisa do herói, carrasco, ossudo, carniceiro e vidente prontos na pasta de modelos; com `grupo=0` só dos dois primeiros. Filme em movimento: `bash testes/filme_arena.sh <saida.mp4> <modelos> <cenário> 8 1`.
7. **Entregue** a foto lado a lado com a referência, a cena na câmera do jogo e o que ainda está diferente. Só depois do sim, leve para dentro do jogo e rode os testes dele.

Python com `bpy` 4.2, numpy, scipy, scikit-image e Pillow: defina `PY`. Godot 4.3: defina `GODOT`.

## Como se esculpe (`motor.py`)
`g = G(material, cor, k=fusão, res=tamanho do voxel, dec=quanto sobra dos triângulos, gasto=0..1, sujo=0..1, dir=fio, lama=altura, musgo=0..1, sangue=0..1)`

Materiais: `aco ferro ouro malha couro pano pele carne osso cabelo casca madeira pedra luz`. Cada um já traz relevo fino, desgaste na quina, sujeira no canto e aspereza.

| Peça | Para quê |
|---|---|
| `g.cap elip caixa toro` e `g.esp(...)` | massas; `esp` espelha e troca `.L` por `.R`; `corta=True` escava |
| `placa(g, centro, normal, a, b, curva, quina, tipo, deco)` | lâmina solta: ombreira, escarcela, joelheira. `tipo`: ret, gota, leque, ponta, asa, oval |
| `membro(g, a, b, r1, r2, frente, ang)` | chapa que abraça braço ou perna |
| `casca(g, superfície, recorte, caixa)` | chapa moldada em qualquer forma: couraça, elmo com fenda de olhos, cinto |
| `pano(g, centro, normal, largura, comprimento, dobras, nd, rasgo, furos)` | capa, tabardo, trapo com dobras e barra rasgada |
| `filigrana('trama'\|'centro'\|'faixa', grossura)` | gravação em `deco`; a cor vem de `folheado` do grupo |
| `osso=` | nome do osso, ou função que devolve pesos por altura (saia, capa) |

## O que dá cara de profissional
- Chapa é `placa`/`membro`/`casca`, nunca cápsula. Cápsula vira massinha.
- `k=0` em metal e pano; `k` de .01 a .03 em carne e couro.
- Camadas sobrepostas (3 a 5 lâminas por ombro), rebites, fivela, corrente, tira de couro.
- `res` menor que a espessura da chapa: 5 mm para chapa de 7 mm. Se a peça sair furada, é isto.
- `escala=` igual ao tamanho do bicho (1,5 para o carrasco, 2,6 para muro): o grão acompanha.
- Metal nunca muito preto: a cor base fica entre `#43444a` e `#7b7a78`.
- Mapa: chão calmo no meio, borda cheia e escura, coisa quebrada espalhada em montes, e sombra comprida de algo que está fora da tela.
- Tudo respira: capim e folha com `mato.gdshader`, fogo com `fogueira.gdshader`, poeira no ar, faíscas, facho de sol.
- Mata fechada precisa de bem mais luz ambiente que a ruína (1,9 contra 0,30), senão as copas apagam a cena. Meça com `mede.py`: metade da tela entre .14 e .22.
- Um clarão fraco e neutro acompanha o herói para ele nunca sumir na sombra.

## Limites
- Celular: esculpa a versão do jogo com `DEC=.4` e textura 1024. A versão cheia é para foto e PC.
- No máximo 4 esculturas ao mesmo tempo.
- Peça lenta costuma ser ruído demais dentro da forma: ponha o detalhe fino no material, não no campo.
- Emenda nas chapas quando o braço sobe muito é normal; confira `golpe2`, `girar` e `correr`.
