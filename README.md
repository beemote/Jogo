# Elyndra 3D

O jogo Elyndra refeito em 3D no **Godot 4.3**, com todos os modelos feitos por programa no **Blender** (pasta `blender/`).
As regras, os dados e o servidor são os mesmos do Elyndra em Godot; o que mudou foi tudo o que aparece no mundo.

## Abrir
1. Baixe a branch `elyndra-3d` e abra a pasta no Godot 4.3 (`project.godot`). A primeira vez demora: ele importa os modelos.
2. Servidor: `godot --headless --path . -- --servidor --porta=8080 --banco=elyndra.db`
3. Jogo: aperte F5 no Godot.

## Câmera
Botão direito (ou dois dedos) gira e inclina; rodinha (ou pinça) aproxima.

Leia também: `AGENTS.md` (regras para quem mexe no projeto) e `docs/PLANO_3D.md` (o que está pronto e o que falta).
