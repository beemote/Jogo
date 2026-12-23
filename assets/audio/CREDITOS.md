# Créditos e licenças dos sons do Elyndra

Todo o áudio do jogo é **CC0 1.0 / domínio público**: pode ser usado em jogo comercial (Play Store, Steam, Apple) sem pagar e sem obrigação de crédito.
Mesmo sem obrigação, os autores estão listados aqui. Gerado por `tools/inserir_sons.py` — não edite à mão.

> Nada do material de referência (Kaetram) foi usado: aquele áudio é CC-BY-SA 3.0 + licença OPL e não pode entrar no jogo.

## Fontes

- **KRPG** — Kenney — RPG Audio (RPG sounds) · Kenney (kenney.nl) · CC0 1.0 · https://kenney.nl/assets/rpg-audio (obtido de: github.com/iwenzhou/kenney — "Audio (295 files)/RPG sounds (50 sounds)")
- **KJIN** — Kenney — Music Jingles · Kenney (kenney.nl) · CC0 1.0 · https://kenney.nl/assets/music-jingles (obtido de: github.com/iwenzhou/kenney — "Audio (295 files)/Jingle sounds (85 sounds)")
- **KDIG** — Kenney — Digital Audio (Digital sounds) · Kenney (kenney.nl) · CC0 1.0 · https://kenney.nl/assets/digital-audio (obtido de: github.com/iwenzhou/kenney — "Audio (295 files)/Digital sounds (60 sounds)")
- **KIF** — Kenney — Interface Sounds · Kenney (kenney.nl) · CC0 1.0 · https://kenney.nl/assets/interface-sounds (obtido de: github.com/Calinou/kenney-interface-sounds)
- **KUI** — Kenney — UI Audio · Kenney (kenney.nl) · CC0 1.0 · https://kenney.nl/assets/ui-audio (obtido de: github.com/Calinou/kenney-ui-audio)
- **KARC** — Kenney — efeitos digitais (moeda, golpe, explosão) · Kenney (kenney.nl) · CC0 1.0 · https://kenney.nl/assets (obtido de: pacote Python "arcade" (PyPI) — arcade/resources/assets/sounds (License.txt: CC0))
- **FREEPD** — FreePD.com — músicas em domínio público · vários (ver cada música) · CC0 1.0 / domínio público · https://freepd.com (obtido de: github.com/SoundSafari/CC0-1.0-Music — pasta freepd.com/)

## Músicas

| ID | Nome no jogo | Original (FreePD) | Autor (etiqueta do arquivo) | Onde toca |
|---|---|---|---|---|
| `MUS_TITULO` | Tema do Elyndra | Heroic Adventure | — | tela de entrada e escolha de personagem |
| `MUS_VILA` | Vila | Village Tarantella | Kevin MacLeod | todas as vilas |
| `MUS_CAPITAL_AERITH` | Capital de Aerith | Royal Coupling | Kevin MacLeod | capital de Aerith |
| `MUS_CAPITAL_KARUN` | Capital de Karun | Desert Fox | — | capital de Karun |
| `MUS_CAPITAL_VYRTHEN` | Capital de Vyrthen | Nordic Wist | Kevin MacLeod | capital de Vyrthen |
| `MUS_CAMPO` | Campos | Adventure | Rafael KruxWaves.com | campos abertos (e onde não houver outra música) |
| `MUS_FLORESTA` | Floresta | Magic in the Garden | Rafael Krux | florestas |
| `MUS_DESERTO` | Deserto | The Desert | Alexander Nakarada | desertos de Karun |
| `MUS_NEVE` | Neve | Ice and Snow | — | regiões de neve e gelo |
| `MUS_ROCHOSO` | Montanhas | Lonely Mountain | — | montanhas e terreno rochoso |
| `MUS_PANTANO` | Pântano | Murder On The Bayou | Bryan Teoh | pântanos e brejos |
| `MUS_SOMBRIO` | Terras sombrias | The Land of the Dead | Rafael Krux | terra dos mortos e terra amaldiçoada |
| `MUS_VULCAO` | Vulcão | Beginning of Conflict | Rafael Krux | regiões vulcânicas |
| `MUS_MAR` | Mar | Land of Pirates | Alexander Nakarada | navegando de barco e nas praias |
| `MUS_SELVA` | Ilha Trucaí | Jungle Mission | — | Ilha Trucaí |
| `MUS_INTERIOR` | Dentro de casa | Dancing at the Inn | Kevin MacLeod | dentro de casas, lojas e tavernas |
| `MUS_FAZENDA` | Fazenda | Barnville | Rafael Krux | no seu terreno/fazenda |
| `MUS_NOITE` | Noite | Forest Night | Phase Shift | à noite, fora das cidades |
| `MUS_CHEFE` | Batalha de chefe | Epic Boss Battle | — | luta contra chefe (ligada quando os chefes entrarem) |

## Efeitos

| ID | Nome | Arquivos (fonte_original) | Onde toca |
|---|---|---|---|
| `SFX_UI_CLIQUE` | Clique de botão | kui_click1, kui_click2, kui_click3 | qualquer botão, aba ou item clicado |
| `SFX_UI_ABRIR` | Abrir janela | kif_open_001 | abrir janela (inventário, personagem, mapa, loja…) |
| `SFX_UI_FECHAR` | Fechar janela | kif_close_001 | fechar janela; ação recusada antiga |
| `SFX_UI_ERRO` | Não pode | kif_error_004, kif_error_008 | ação recusada (sem espaço, sem dinheiro, missão não entregue) |
| `SFX_UI_CONFIRMA` | Confirmar | kif_confirmation_001 | confirmar uma escolha |
| `SFX_UI_ABA` | Trocar de aba | kif_select_001, kif_select_002 | abas das janelas |
| `SFX_UI_ALTERNAR` | Liga/desliga | kif_toggle_001, kif_toggle_002 | opções de liga/desliga |
| `SFX_LIVRO_ABRIR` | Abrir o livro de missões | krpg_bookopen | janela Missões e conquistas |
| `SFX_LIVRO_PAGINA` | Virar página | krpg_bookflip2, krpg_bookflip3 | abas do livro de missões |
| `SFX_LIVRO_FECHAR` | Fechar o livro | krpg_bookclose | fechar o livro de missões |
| `SFX_NPC_FALA` | Conversa com NPC | kui_rollover3, kui_rollover4 | abrir a conversa com qualquer NPC |
| `SFX_ITEM_PEGAR` | Pegar item | krpg_handlesmallleather, krpg_handlesmallleather2 | pegar item do chão, receber item |
| `SFX_ITEM_SOLTAR` | Largar item | krpg_dropleather | largar/guardar item |
| `SFX_EQUIPAR` | Equipar | krpg_clothbelt, krpg_clothbelt2, krpg_belthandle1 | equipar arma, armadura ou acessório |
| `SFX_MOEDAS` | Moedas | krpg_handlecoins, krpg_handlecoins2 | comprar, vender, trocar moeda, receber recompensa |
| `SFX_POCAO` | Beber poção | kif_glass_002, kif_glass_005 | usar poção de vida ou de mana |
| `SFX_BAU` | Baú / banco | krpg_metallatch, krpg_creak3 | guardar no banco ou no baú da casa |
| `SFX_PACOTE` | Pacote | krpg_bookplace1, krpg_bookplace2 | fazer pacote na máquina, carregar no veículo |
| `SFX_PORTA_ABRIR` | Porta abrindo | krpg_dooropen_1 | entrar numa casa ou loja |
| `SFX_PORTA_FECHAR` | Porta fechando | krpg_doorclose_1, krpg_doorclose_2 | sair de uma casa ou loja |
| `SFX_PASSO` | Passos | krpg_footstep00, krpg_footstep01, krpg_footstep02, krpg_footstep03, krpg_footstep04, krpg_footstep05, krpg_footstep06, krpg_footstep07, krpg_footstep08, krpg_footstep09 | andando a pé (10 variações) |
| `SFX_BARCO` | Madeira do barco | krpg_creak1, krpg_creak2 | chamar o barco, embarcar e desembarcar |
| `SFX_ATAQUE_CORPO` | Golpe de arma | krpg_drawknife1, krpg_drawknife2, krpg_drawknife3 | ataque básico corpo a corpo |
| `SFX_ATAQUE_PESADO` | Golpe pesado | krpg_chop, karc_rockhit2 | habilidades de guerreiro/ladino, picareta |
| `SFX_ARCO` | Disparo de arco | kif_pluck_002 | flechas do arqueiro |
| `SFX_MAGIA` | Magia | kdig_phaserup1, kdig_phaserup3, kdig_phaserup6 | magias do mago e do alquimista |
| `SFX_MAGIA_GELO` | Magia de gelo | kif_glass_004, kdig_highup | magias de gelo |
| `SFX_MAGIA_SOMBRA` | Magia sombria | kdig_lowdown, kdig_phaserdown3 | magias do bruxo |
| `SFX_ACERTO` | Acertou o alvo | karc_hit1, karc_hit2, karc_hit3 | golpe acertando monstro |
| `SFX_CORTE` | Corte | krpg_knifeslice, krpg_knifeslice2 | cortar plantação, foice |
| `SFX_DANO_JOGADOR` | Você levou dano | karc_hurt1, karc_hurt2, karc_hurt3 | personagem ferido; peixe escapando |
| `SFX_MONSTRO_MORRE` | Monstro derrotado | kdig_phaserdown1, kdig_phaserdown2 | monstro morrendo |
| `SFX_CURA` | Cura | kdig_powerup2, kdig_powerup5 | cura, descanso, reparo, água |
| `SFX_CANHAO` | Tiro de canhão | karc_explosion2 | canhão do barco |
| `SFX_EXPLOSAO` | Explosão | karc_explosion1 | bala acertando, barco afundando |
| `SFX_SUCESSO` | Deu certo | kjin_jingles_pizza04 | criação pronta, obra concluída, pesca, recompensa |
| `SFX_FALHA` | Não deu | kjin_jingles_pizza09 | peixe escapou, tempo acabou |
| `SFX_NIVEL` | Subiu de nível | kjin_jingles_pizza02 | subir de nível |
| `SFX_MISSAO_ACEITA` | Missão aceita | kjin_jingles_pizza08 | aceitar missão |
| `SFX_MISSAO_PRONTA` | Missão pronta para entregar | kjin_jingles_pizza16 | objetivos completos |
| `SFX_MISSAO_CONCLUIDA` | Missão concluída | kjin_jingles_pizza10 | entregar missão |
| `SFX_CONQUISTA` | Conquista | kjin_jingles_pizza15 | conquista desbloqueada |
| `SFX_ZONA_SEGURA` | Chegou num lugar seguro | kjin_jingles_pizza13 | entrar numa vila ou capital |
| `SFX_MORTE` | Você morreu | kjin_jingles_pizza01 | morte do personagem |
| `SFX_CHEFE_ALERTA` | Chefe à vista | kjin_jingles_hit15 | chefe aparecendo (usado quando os chefes entrarem) |
| `SFX_COLETA_MADEIRA` | Machado na madeira | krpg_chop | cortar árvore |
| `SFX_COLETA_MINERIO` | Picareta na pedra | karc_rockhit2, krpg_metalclick | minerar |
| `SFX_COLETA_PLANTA` | Colher erva | krpg_cloth1, krpg_cloth3, krpg_cloth4 | colher ervas e fibras |
| `SFX_PLANTAR` | Plantar | krpg_cloth2 | plantar semente ou muda |
| `SFX_REGAR` | Água | *(sintetizado)* | regar, encher o balde (som sintetizado — falta gravação) |
| `SFX_COLHER` | Colheita | kif_pluck_001 | colher a plantação |
| `SFX_ANIMAL` | Produto do animal | krpg_handlesmallleather2 | recolher ovo, leite, lã (falta a voz do animal) |
| `SFX_PESCA_LANCAR` | Lançar a linha | *(sintetizado)* | lançar a vara (som sintetizado) |
| `SFX_PESCA_AGUA` | Peixe na água | *(sintetizado)* | boia caindo, peixe pulando (som sintetizado — falta gravação) |
| `SFX_PESCA_FISGADA` | Fisgou | kif_drop_002, kif_drop_003 | peixe mordeu a isca |
| `SFX_FORJA` | Metal na forja | krpg_metalpot1, krpg_metalpot2, krpg_metalpot3 | ferreiro, fundição, evoluir arma |
| `SFX_CRAFT` | Criar item | krpg_metalclick, krpg_metallatch | criar item nas outras bancadas |
| `SFX_GEMA` | Gema | kif_glass_001 | joalheiro, lapidar e colocar gema |
| `SFX_ENCANTAR` | Encantamento | kdig_powerup1, kdig_zapthreetoneup | encantar equipamento |
| `SFX_OBRA` | Obra | krpg_chop, krpg_creak2 | entregar material na obra (barco, cerca, casa) |

## Feitos por programa (CC0)

Sintetizados do zero por `tools/gerar_sons_programa.py` (numpy + ffmpeg), sem nenhuma gravação ou música de terceiros: obra original do Elyndra, liberada em CC0 (domínio público). Arquivos `assets/audio/sfx/prg_*.mp3` e `assets/audio/musica/mus_masm_*.mp3`.

## Sons de combate (CC0, 28/10)

Golpes, acertos, arco, besta, garra e magias (`assets/audio/sfx/cmb_*.mp3`): sintetizados do zero por `tools/sons_combate.py` — obra original do Elyndra, CC0.
