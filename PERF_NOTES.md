# Notas de rendimiento (rama fix/rendimiento)

Problema: el juego corría a ~6 fps en la laptop de Luis (RTX 3050 Laptop + Intel UHD, i5-12450H, Godot 4.8 stable, renderer GL Compatibility).

## Causa principal
1. Física: Godot Physics tardaba ~15 ms por tick (coches ~6 ms con 22 move_and_slide, peatones ~6 ms con 64). Con frames lentos el motor corre varios ticks por frame (hasta 8) y entra en espiral.
2. GPU: ~4.8 M triángulos en pantalla desde el spawn; ~3 M eran marcos de ventana de los edificios (los LOD de `urban_modules` Part1 casi no reducen). La escena completa suma 34 M tris en edificios, 13.7 M en faroles, 4.6 M en palmeras.
3. Sombras: el sol usaba 4 cortes (4 pasadas de sombra) a 100 m porque las propiedades en `scenes/main.tscn` estaban mal escritas (`directional_shadow/mode` en vez de `directional_shadow_mode`) y Godot las ignoraba.

También puede pasar que Windows corra Godot en la Intel UHD. Revisar Configuración > Pantalla > Gráficos > Godot.exe > Alto rendimiento.

## Hecho (commits)
- 55dbfd7 Jolt Physics: tick de física de ~15.3 ms a ~4.5 ms (headless, --fixed-fps 60).
- 583b698 Edificios: occlusion culling (BoxOccluder3D por edificio), caras interiores de manzana con muro liso, y marcos de ventana más allá de 75 m con malla simplificada (`_simplified` en `scripts/city_buildings.gd`, usa el LOD más bajo del mesh como índice). llvmpipe: 2818 ms a 1476 ms por frame.
- ff5347e + WIP siguiente: sol a 2 cortes y propiedades de sombra corregidas (`directional_shadow_mode = 1`, `directional_shadow_blend_splits`, `directional_shadow_max_distance = 70`). llvmpipe: ~1365 ms a ~1116 ms.

## Pendiente
- BUG VISUAL del último commit (WIP): con 2 cortes y 70 m aparecen rayas de shadow acne en la banqueta (ver capturas de `_perf`). Ni quitar blend_splits ni subir shadow_bias a 0.1 lo quitan. Probar shadow_normal_bias, `rendering/lights_and_shadows/directional_shadow/size` o volver a 4 cortes con max_distance 70 y comparar. Si no se arregla rápido, revertir a `directional_shadow_mode = 2` dejando corregidos los otros dos nombres.
- Distancia de dibujo: medido en llvmpipe 230 m = 1376 ms, 150 m = 1182, 120 m = 1099. Propuesta: default 150 en `scripts/ajustes.gd` (`distancia_dibujo`) y subir `fog_density` (0.0017) para tapar el corte. Revisar capturas antes.
- Palmeras sin sombra: -44 ms aprox. (1145 a 1101). Palma de 19 k tris con LOD solo a 12.7 k; hacer malla simplificada para lejos o sombra solo cerca.
- Faroles: `street_lamp_01_1k.gltf` 30 k tris por farol, multimesh por manzana. Crear versión lejana con `_simplified` o decimar el glTF.
- Coches del jugador pesados: grand-tourer 87 k, muscle-coupe 102 k, boxy-off-roader 137 k tris.
- IA lejana (peatones/tráfico) sin throttling; con Jolt ya pesa poco.
- Medir en la PC real del usuario (antes/después) con el contador de FPS del HUD (tecla toggle_fps) y modo rendimiento F4.

## Cómo medir (Linux, sin GPU)
Herramientas en `_perf/` (no las usa el juego):
- `_perf/sh/run.sh <variante>`: corre `_perf/perf.tscn` en xvfb con llvmpipe, 4 vistas desde el spawn, imprime `RESULT ... frame_ms=`. Con `SHOTS=1` guarda capturas en /home/user/shots. Variantes en `_perf/perf.gd` (`_apply_variant`): noshadow, nobuild, nopalms, nocars, split2, split4, palmnoshadow, d150, d120, lod4, perf, noblend, bias, showmode. Se combinan con coma. Ajustar la ruta del binario de Godot 4.8 en el script.
- `_perf/tri.tscn`: triángulos reales en pantalla tras LOD x instancias. No fiarse del contador de primitivas de Godot en Compatibility: no multiplica instancias de multimesh con LOD.
- `_perf/ft.tscn`: tiempo por frame headless con `--fixed-fps 60`, con perfilado por sistema (`_perf/prof.gd`).
- Importar primero con Godot 4.8 (`--headless --import`); con 4.3 el proyecto falla (usa diccionarios tipados).
- Ruido de llvmpipe: repetir una medición da diferencias de ~10 ms. Cada corrida tarda ~2-3 min.
