# Referências tiradas do jogo HTML (29/10/2026, commit 7efb7a95) — para comparar com o Godot
- `html_vila_lago.png`: o jogo HTML num celular 2400×1080 (densidade 2,625), na beira do lago da vila inicial de Aerith
  (câmera do mundo em x 35672, y 101442, 1199×539 pixels do mundo; o personagem em 36272, 101712), interface e luz de dia/noite
  escondidas, filtro "Cores vivas" ligado. Tirada com `docs/prototipo_comparacao/exportar.cjs`.
- `html_lut_cores_vivas.png`: a tabela de cores (1024×32) que o HTML monta para o filtro "Cores vivas" (tom "viva", intensidade 1).
- `html_ponte_neve.png`: mesmo jeito, na ponte de pedra entre a neve e o deserto (pedaço 57,27 — ponte, estradas e relevo);
  câmera do mundo em x 58280, y 27890 (personagem em 58880, 28160). Aparecem monstros (Golem Colossal), que no Godot entram na Etapa 5.
- `html_vila_noite.png` e `html_vila_chuva.png`: o mesmo lugar da vila do lago COM a luz e o clima ligados, hora do jogo fixada
  (`window.__elyHora(0)` = meia-noite; `__elyHora(14)` = 14h, chuva no campo). `HORA=<h> TAG=_nome node exportar.cjs ...`.
- `html_sala_ferraria.png`, `html_sala_taverna.png`, `html_sala_casa_v1.png`: as salas por dentro no HTML (celular 2400×1080, sem interface),
  abertas com `OpenWorld.scene.launch('InteriorScene', { room })` (`docs/prototipo_comparacao/interior_html.cjs`). Câmera do HTML:
  ferraria x -394 y 0 zoom 1,125 (aparece deslocada para a direita); taverna x -213 y 4 zoom 1,0625; casa_v1 x -136 y 0 zoom 1,53125.
- `html_vila_npcs.png` (30/10/2026, commit 6a7ed8e5): praça da vila inicial de Aerith com os NPCs e os nomes (Trocador de Materiais,
  Mestre Aldric, Anciã Maren, Mestre de Obras, Correio, Banco, Teleportador, Feira…). Câmera do mundo em x 35880, y 100230 (1199×539),
  personagem em 36480, 100500. `TAG=_npcs node exportar.cjs <HTML> <saída> 36480,100500`. Tem o "!" de missão (Etapa 7) e o personagem.
