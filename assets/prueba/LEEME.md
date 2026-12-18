# Modelos de prueba (solo rama personajes-prueba)

Todo aquí es CC0 (dominio público). Nada de esto se usa en el juego; solo lo carga `_perf/personajes.gd` para comparar.

- `ual/`: Universal Animation Library (versión gratis Standard) de Quaternius, 46 clips y su maniquí. Copia del espejo J-Ponzo/gltf-universal-animation-library (itch.io de Quaternius, 2025-06-10). Licencia en `ual/LICENSE`.
- `ubc/`: Universal Base Characters de Quaternius, cuerpo masculino y pelo. Copia del proyecto open-theft-auto (carpeta assets/characters/ubc, acreditada ahí como Quaternius CC0). Texturas reducidas a 512 px.
- `kaykit/`: KayKit Character Animations 1.1 de Kay Lousberg (clips sobre el esqueleto Rig_Medium) y su maniquí Mannequin_Medium. Licencia en `kaykit/LICENSE.txt`.

## Cómo verlo

`_perf/lineup.gd` arma una fila de cinco figuras frente al jugador y copia la pose de cada clip al modelo (retarget por rotaciones en el mundo, todas las poses de reposo son pose T). El plan del bot `personajes` saca seis capturas: golpe, agachado, conducir, pistola, muerte y correr.

    xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1152x648 --fixed-fps 60 res://_perf/bot.tscn -- --plan=personajes

Figuras: 1 modelo actual con sus 11 clips, 2 modelo actual con clips UAL, 3 Quaternius UBC con clips UAL, 4 maniquí UAL, 5 maniquí KayKit con clips KayKit.
