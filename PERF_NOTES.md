# Notas de rendimiento (rama fix/rendimiento)

Problema: el juego corría a ~6 fps en la laptop de Luis (RTX 3050 Laptop + Intel UHD, i5-12450H, Godot 4.8 stable, renderer GL Compatibility).

## Causa principal
1. Física: Godot Physics tardaba ~15 ms por tick (coches ~6 ms con 22 move_and_slide, peatones ~6 ms con 64). Con frames lentos el motor corre varios ticks por frame (hasta 8) y entra en espiral.
2. GPU: ~4.8 M triángulos en pantalla desde el spawn; ~3 M eran marcos de ventana de los edificios (los LOD de `urban_modules` Part1 casi no reducen). La escena completa suma 34 M tris en edificios, 13.7 M en faroles, 4.6 M en palmeras.
3. Sombras: el sol usaba 4 cortes (4 pasadas de sombra) a 100 m porque las propiedades en `scenes/main.tscn` estaban mal escritas (`directional_shadow/mode` en vez de `directional_shadow_mode`) y Godot las ignoraba.

También puede pasar que Windows corra Godot en la Intel UHD. Revisar Configuración > Pantalla > Gráficos > Godot.exe > Alto rendimiento.

## Hecho (commits)
- 55dbfd7 Jolt Physics: tick de física de ~15.3 ms a ~4.5 ms (headless, --fixed-fps 60).
- 583b698 Edificios: occlusion culling (BoxOccluder3D por edificio), muro liso hacia el patio y ventanas simplificadas a partir de 75 m. La función que aprovecha el primer LOD importado se comparte ahora en `scripts/mesh_lod.gd`. llvmpipe pasó de 2818 a 1476 ms por cuadro.
- ff5347e y d7e3d13 corrigieron las propiedades del sol. Con dos cortes a 70 m, llvmpipe pasó de ~1365 a ~1116 ms por cuadro en aquella sesión.

## Mediciones del 12 de diciembre de 2026

Godot 4.8 stable, GL Compatibility, 1152 × 648, perfil normal. Cambios acumulados en WSL con llvmpipe, Xvfb y `SHOTS=1` en `_perf/sh/run.sh`. Cada fila corresponde a una corrida desde las cuatro vistas iniciales. Los tiempos pueden variar con la carga del equipo.

| Commit | Cambio | ms por cuadro | Llamadas de dibujo |
| --- | --- | ---: | ---: |
| d7e3d13 | Base | 3078.7 | 1023 |
| b57f3b8 | Sesgo normal del sol en 2.0 | 3166.6 | 1023 |
| 81bece4 | Edificios a 150 m y niebla exponencial | 3103.0 | 926 |
| 858ff09 | Faroles simplificados desde 35 m | 3117.4 | 925 |
| 17b350d | Palmeras simplificadas sin sombra desde 48 m | 2905.0 | 920 |
| 984d0fb | Tres vehículos simplificados desde 28 m | 2791.1 | 893 |

Las rayas desaparecieron en las cuatro capturas con dos cortes a 70 m. La niebla de profundidad al 100 % dejaba siluetas blancas contra el cielo. Se eligió `fog_density = 0.0036` con `fog_sky_affect = 0.16`. El valor de `ajustes.cfg` prevalece sobre el de `scripts/ajustes.gd`.

Los faroles pasan de 30,610 a 1,050 triángulos por instancia y las palmeras de 19,100 a 12,694. Con las ruedas incluidas, Bahía GT pasa de 130,382 a 51,534, Brasa V8 de 140,620 a 53,948 y Sierra 4x4 de 176,380 a 66,809. Se contaron los índices de las mallas completas y simplificadas. Godot también aplica LOD automático a las completas.

En Windows, Godot confirmó la RTX 3050 Laptop. Se usó una copia temporal de `_perf/perf.tscn` fuera de pantalla, sin VSync ni captura del ratón. Las corridas cortas de 12 muestras variaron de 8.9 a 45.1 ms. Al ampliar el calentamiento y cada vista a 60 cuadros, d7e3d13 dio 9.6, 13.7 y 12.4 ms, y 984d0fb dio 10.6, 19.6 y 11.2 ms. La mediana pasó de 12.4 a 11.2 ms y las llamadas de dibujo de 1020 a 893. La dispersión impide asegurar esa mejora durante el juego.

## Tercera ronda (12 de diciembre, tarde)

Medido en llvmpipe en la nube, 4 vistas, `_perf/sh/run.sh base`. Los números de esta máquina no se comparan con la tabla de arriba, que se midió en WSL.

| Commit | Cambio | ms por cuadro | Llamadas de dibujo |
| --- | --- | ---: | ---: |
| ed28cff | Base del relevo | 876 | 932 |
| a90d463 | Sesgo normal 1.3, niebla 0.0026 con cielo 0.1, palmeras lejanas con sombra | 865 | 938 |
| 356da09 | Coches lejanos y peatones a más de 25 m sin sombra del sol | 867 | 890 |
| 69d470c | Sierra, Brasa y Bahía GT: sombra con copia de una superficie y versión lejana sin interior ni bajos | 876 | 709 |

- Con sesgo normal 1.3 las rayas de la banqueta no salen y la sombra de los coches queda más pegada que con 2.0. Con 1.0 o menos vuelven las rayas.
- Las palmeras lejanas vuelven a hacer sombra. El pase de sombra solo toma lo que cae dentro de 70 m, así que costó casi nada.
- Las sombras siguen costando ~230 ms de 867 en llvmpipe (sin sombras: 637 ms). Lo que queda en el pase de sombra es sobre todo edificios cercanos y los coches que se pueden manejar cerca del inicio.
- Física con Jolt, headless: ~4.2 ms por cuadro y ~5 ms de física por tick. La CPU ya no es el cuello.
- Los tres coches detallados (Sierra 4x4, Brasa V8, Bahía GT) tienen de 94 a 120 superficies cada uno. Ahora de cerca su sombra la hace una copia de una sola superficie (`MeshLod.shadow_proxy`) y de lejos se omiten interior, bajos y detalles chicos (`FAR_MATERIALS` en `scripts/car.gd`). En llvmpipe el tiempo no cambia porque ahí pesa el relleno de píxeles; en GPU real lo que baja es el trabajo del procesador al mandar cada llamada.
- Antes de este cambio, lo que más se dibujaba eran los coches: ~320 mil triángulos y 342 superficies en pantalla desde el inicio. Sierra 4x4 (91 superficies), Brasa V8 (72) y Bahía GT (70) son los más caros en llamadas de dibujo.
- Las manzanas ya se esconden solas pasando la distancia de dibujo (150 m) porque cada lote de edificios es por manzana con su `visibility_range`. Cargar la ciudad por partes no ahorraría dibujo.

## Pendiente
- IA lejana (peatones/tráfico) sin throttling; con Jolt ya pesa poco.
- Medir en la PC real del usuario (antes/después) con el contador de FPS del HUD (tecla toggle_fps) y modo rendimiento F4.
## Cambios posteriores a las mediciones

Las cifras anteriores corresponden a la versión previa. Queda pendiente medir los tiempos por cuadro en movimiento con los tres perfiles.

- F4 alterna entre Normal, Equilibrado y Rendimiento. F3 muestra el perfil y los FPS. Las variantes de medición `balanced` y `perf` seleccionan los dos últimos perfiles.
- Las fachadas completas cambian a su versión plana alrededor de los 75, 58 o 44 m, respectivamente. Solo los volúmenes sólidos y techos proyectan las sombras de los edificios.
- Entre 48 y 72 m del centro de cada grupo, las palmeras usan el tercer nivel de detalle importado o el último disponible. Desde 72 m cada palmera ocupa dos triángulos y el shader elige una de las 16 vistas generadas por `tools/bake_palms.gd`. El límite sigue en 128 m con 8 m de margen.
- Los cuatro coches civiles comparten una malla simplificada por modelo a partir de 45 m, con 2 m de margen. El cambio incluye las cuatro ruedas y conserva la capa de luces de freno.
- A más de 100 m de la cámara, el tráfico civil en rectas despejadas puede reutilizar sus controles hasta dos pasos de física. A más de 90 m, los peatones tranquilos revisan su entorno cada 0.4 s. Durante cruces, huidas y maniobras de evasión, el intervalo vuelve a 0.18 s.
- En rectas despejadas, los peatones lejanos fuera de cámara conservan la dirección entre observaciones y resuelven las colisiones en cada paso. Los peatones caídos y los coches destruidos pueden omitir el movimiento cuando están inmóviles sobre el suelo.
- Los objetos detectan la entrada y salida del jugador por señales y solo se animan en pantalla. El radar filtra los objetos por distancia antes de crear sus marcadores. El aviso para abordar se actualiza cada 0.08 s y al pulsar S se comprueba el acceso de inmediato.
- Las superficies con textura omiten el ruido de color del suelo. El asfalto calcula el desgaste de la pintura solo donde hay líneas o pasos peatonales. El suelo y las banquetas reciben sombras sin proyectarlas.

### Carga por manzana

La semilla elige los edificios en el orden original. Se reutiliza un diseño por estilo y esquina, con un máximo de 32 combinaciones. Los cuerpos estáticos, los volúmenes de oclusión, los interiores y las azoteas se crean al inicio para toda la ciudad.

Cada interior es un bloque sólido. Los cuatro bloques y los cuatro techos comparten un `MultiMesh` por manzana con color por instancia. En las fachadas cercanas, las molduras y los barandales comparten otro lote y los toldos se agrupan en uno propio. Cada toldo pasó de 500 a 20 triángulos al dibujar sus 25 franjas en el shader sobre la misma curva de diez segmentos.

En el perfil Normal, con 150 m de alcance, la malla plana se prepara a 174 m del borde de la manzana y se libera a 196 m. El detalle se prepara a 99 m del centro y se libera a 121 m. Al acercarse, la cámara activa los modelos 3D a 72 m del centro. Al alejarse vuelve a las fachadas planas a 78 m. El margen de 3 m a ambos lados del umbral evita cambios repetidos al maniobrar.

Cada edificio lejano aporta cuatro rectángulos a la misma malla de la manzana. Son 32 triángulos para las 16 paredes, además de los techos y los volúmenes interiores. Las fachadas comparten un material con una textura de 1024 × 2048 píxeles. Cada fila contiene un estilo y las cuatro columnas corresponden al frente, el costado y las dos caras de patio. Cada celda tiene 12 píxeles de margen para reducir el sangrado entre imágenes al filtrar la textura. La escena `tools/bake_facades.tscn` genera la textura fuera de la partida.

La primera vista y los saltos de posición dan prioridad al entorno inmediato. Durante los recorridos se incorpora una capa por cuadro como máximo. Al cambiar de perfil se actualizan las capas existentes y las siguientes toman los nuevos límites.

Los dos mapas de relieve de 4K y los dos de rugosidad de 2K del asfalto y las banquetas se solicitan en segundo plano, uno por uno. Una vez cargados se comparten en toda la ciudad. Los materiales mantienen su textura base mientras llega el detalle.

## Cómo medir (Linux, sin GPU)
Herramientas en `_perf/` (no las usa el juego):
- `_perf/sh/run.sh <variante>`: corre `_perf/perf.tscn` en xvfb con llvmpipe, 4 vistas desde el spawn, imprime `RESULT ... frame_ms=`. Con `SHOTS=1` guarda capturas en /home/user/shots. Variantes en `_perf/perf.gd` (`_apply_variant`): noshadow, nobuild, nopalms, nocars, split2, split4, palmnoshadow, d150, d120, lod4, perf, noblend, bias, showmode. Se combinan con coma. Ajustar la ruta del binario de Godot 4.8 en el script.
- `_perf/tri.tscn` estima triángulos por LOD e instancias. Puede sumar ambas versiones de una malla porque omite `visibility_range_begin`. El contador de primitivas en Compatibility tampoco multiplica las instancias de MultiMesh con LOD.
- `_perf/ft.tscn`: tiempo por frame headless con `--fixed-fps 60`, con perfilado por sistema (`_perf/prof.gd`).
- Importar primero con Godot 4.8 (`--headless --import`); con 4.3 el proyecto falla (usa diccionarios tipados).
- Ruido de llvmpipe: repetir una medición da diferencias de ~10 ms. Cada corrida tarda ~2-3 min.
