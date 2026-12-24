---
name: nova-habilidade
description: Cria ou refaz habilidades de jogo (magias, golpes, auras, arremessos) em Godot no estilo de energia e shaders do Ferrovento, a partir de um vídeo de referência ou de uma descrição. Use quando pedirem "faz uma habilidade", "nova skill", "magia nesse estilo", "igual a este vídeo", ou quando mandarem vídeo de habilidade para encaixar no jogo.
---

# Nova habilidade no estilo da casa

Responda em português do Brasil. O jogo é o Ferrovento: repositório `beemote/Jogo`, branch `ferrovento`, Godot 4.3 (`gl_compatibility`, tem de rodar em celular).

## Regra principal
É habilidade de combate, não cena de cinema. Apertou, saiu.
- Dura de 1 a 1,7 segundo. Só zonas, tufões e auras duram mais.
- Não mexe na câmera, não escurece a tela, não prende quem lança.
- Vídeo de referência com câmera e pausa: aproveite cor, forma e ritmo do golpe, e corte a encenação.

## O que perguntar
Nada, se der para decidir. Basta um vídeo **ou** uma frase. O que faltar, escolha e diga o que escolheu. Só pergunte se não der para saber se é habilidade nova ou troca de uma existente.

## Passo a passo
1. **Vídeo, se houver.** Tire os quadros e monte folhas de contato: `ffmpeg -i v.mp4 -vf "fps=30,scale=480:-1,tile=6x5" f_%02d.png`. Olhe todas. Anote: quadro em que nasce, bate e some; formas (aro, corte, coluna, cristal, raiz, fumaça); 4 cores da mais escura à mais clara; o que é o "golpe" principal. Use o vídeo só como referência de estilo: nomes, textos e marcas são nossos.
2. **Escolha o desenho.** Veja em `scripts/desenho.gd` se um `d_*` já serve (tabela abaixo). Dá para juntar dois: `"suga giro"`. Só crie um `d_*` novo quando nenhum passar a ideia.
3. **Escreva** `static func d_nome(S, t, r, a, h)`. `t` são as cores do elemento, `r` o raio (ou alcance, nos golpes), `a` o quadro do impacto. 30 quadros por segundo, metros, frente em +Z.
4. **Registre** em `DES` (`"id_da_habilidade": "nome"`). Habilidade nova entra também em `Dados.HAB` com dano, alcance, recarga, energia, som e uma descrição de uma frase.
5. **Fotografe e olhe:** `RES=640x360 FPS=20 EXTRA="--h=id1,id2" bash testes/roda.sh <saida> 37` gera `folha_x.png`, duas fotos de cada.
6. **Teste:** `bash testes/v.sh` (silêncio = certo), `bash testes/logica.sh <saida> 2 4 5` (toda habilidade precisa ter efeito) e `bash testes/rede.sh <saida> 3` (o outro jogador vê).
7. **Entregue** foto ou vídeo curto do personagem andando e lutando, com nome, elemento e onde encaixou.

## Desenhos prontos
| Tipo | Nomes em `d_*` |
|---|---|
| Golpe à frente | corte, cruz, garras, pesado, estoca, estoca3, soco, mordida, cone, onda_f |
| Em volta ou no ponto | giro, laminas, suga, correntes, pilares, sol, cristais, raizes, pedras, chamas, descarga, grito, mare, flor, mandibula, nuvem, espada, meteoro, raio, mancha, vulcao, flechaceu, clarao, rede, jaula, guilhotina, gaviao, garras_v, estouro |
| Alguns segundos | z_chamas, z_neve, z_mar, z_raios, z_flechas, z_aurora, z_tremor, z_jardim, z_espinhos, z_runas, z_luz, z_maos |
| Aura | a_luz, a_grito, a_furia, a_garras, a_vento, a_vida, a_raiz, a_escudo, a_cristal, a_espinho, a_pedra, a_sombra, a_fumaca, a_runas, a_descarga, a_olho |
| Arremesso (`_projetil`) | cometa, espirito, estrela, teia, flecha, lanca, lanca_p, lasca, faca, folha, prisma, lamina, garra, machado, ave, ave_p, cobra, pedra |

| Do segundo estudo (`n_*` em `scripts/estudo.gd`) | n_coroa (rochas em brasa em volta), n_mira (sete focos e esfera), n_dragao (lança de gelo e cristais), n_lancas (lanças que caem), n_carta (carta e astro no chão), n_vulcao (chafarizes de lava), n_asas (emblema de asas), n_vazio (risco à frente e sombra), n_mares (duas ondas se chocam), n_vidro (pétalas de vidro), n_orbital (raio do céu com cúpula), n_lotus (flor gigante), n_astrolabio (anéis e planetas), n_fendas (rasgos e estacas), n_fim (cortes parados que estouram), n_estrela (seis braços de fogo), n_relogio (mostrador e lâminas), n_globo (bola de raios), n_prisma (feixes coloridos), n_punho (feixe com molas) |

Qualquer nome da tabela vale para qualquer elemento: as cores vêm de quem usa. Os `n_*` entram em `DES` com o prefixo (`"vida_g": "n_carta"`).

## Botão X
São 26. As seis primeiras ficam em `scripts/golpes.gd`; as outras são uma linha em `Golpes.ESTUDO` (desenho, cinco cores, raio, quadro do impacto) e uma linha em `Golpes.jogo` (cada golpe: quadro, x, z, raio, dano, estado, puxa ou empurra, cura; e os sons). Some também a entrada `sup_N` em `Dados.HAB` e em `SUPREMAS`, e o ícone `hud/magias/sup_N.png` (96x96). A soma do dano fica perto de 3. Fotos quadro a quadro: `EXTRA="--hs=7,8" bash testes/roda.sh <saida> 38`.

Selos prontos em `texturas/sup/` (feitos por `arte/texturas_estudo.py`): arcano, tecno, mira, astro, relogio, carta, asas, estrela. O estudo longo dos primeiros vídeos está em `scripts/supremas.gd`.

## Peças
`aro` (onda no chão), `piso` (energia girando), `selo` (círculo de magia), `halo`, `raia` (estrela do impacto), `fag` (fagulhas), `cacos`, `fumo`, `gotas`, `linguas` (fogo), `facho` (coluna de luz), `bola`, `cristal`, `solido` (pedra com sombra), `raizes`, `mao`, `S.raio` (risco reto ou relâmpago), `S.parede`, `miolo` (o recheio próprio de cada elemento), `luz`. O motor é `scripts/supremo.gd`: `S.c(shader, malha, paleta, início, fim, opções, curvas)` e `S.p(...)` para partículas. Paletas de 4 cores em `Supremo.PAL`.

## O que dá cara de profissional
- Três tempos: antecipação curta, impacto forte em 1 ou 2 quadros, resto que se rasga (`come`) em vez de só apagar.
- Uma forma principal legível, um aro no chão, partículas em dois tamanhos e um detalhe do tema.
- Branco só na borda e no instante do impacto. Se a foto virou mancha branca, baixe `forca` do halo e da bola e suba `opaco`.
- O tamanho desenhado bate com o alcance real do dano.
- Quem luta continua visível no meio do efeito.

## Limites
- Até 40 camadas por habilidade (60 nas mais raras) e uma luz. Arremesso: até 8 camadas, sem luz.
- `lerpf` não aceita `int` misturado em `lerp`; tipo de elemento de lista literal precisa ser escrito (`var i: float = ...`).
- O visual das janelas está em `scripts/estilo.gd`: não é habilidade, não sobrescreva.
