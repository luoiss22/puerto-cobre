# Recursos del proyecto

## Personajes

El jugador, los peatones, la policía, las fuerzas especiales y el ejército vienen de [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox), bajo licencia MIT, Copyright (c) 2020 Microsoft. El texto de la licencia está en `assets/gente/LICENCIA.txt`.
`tools/arma_gente.py` pone esos cuerpos sobre los huesos de `luis.glb`, junta sus texturas y cambia las insignias por las de Puerto Cobre.
El esqueleto parte de [Man de Quaternius](https://poly.pizza/m/HMnuH5geEG), publicado bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

## Helicópteros

Modelado para Puerto Cobre, con cabina redondeada, patines, franja policial y rotores separados
[Helicopter](https://vinish.dev/free-3d-models/aircraft) de [vinish.dev](https://vinish.dev/free-3d-models/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). `tools/arma_heli.py` lo modifica: reduce los materiales, cambia la pintura y agrega puertas marcadas, letreros, matrícula, antenas y, en el de la policía, faro buscador y cámara.

Salen dos versiones: `assets/vehicles/heli/cobre.glb` para el jugador (`scripts/flyable_heli.gd`) y `assets/vehicles/heli/policia.glb` (`scripts/police_heli.gd`). La tripulación usa los cuerpos de `assets/gente`.

`tools/arma_flota.py` hace los demás de `assets/vehicles/heli` a partir del mismo modelo: `obsidiana`, `mosco`, `canal8`, `gaviota` y `jaguar` cambian fuselaje, cola, tren y equipo. `mula`, el carguero de dos rotores, es diseño propio y solo toma las palas. `scripts/helicopteros.gd` los reparte por las islas.

El helicóptero anterior, propio y hecho por código, se conserva sin uso en `scripts/police_heli_model.gd`, `tools/build_helicopter.py`, `art/police_heli.blend` y `assets/models/police_heli.glb`.

## Torre Cobre

Rascacielos de unos 920 m modelado para Puerto Cobre en Blender mediante `tools/build_tower.py`
La malla solo tiene la silueta, con podio, cuatro tramos escalonados, aletas de cobre y aguja, en 414 triángulos
Pisos, ventanas, vestíbulo y la bruma que esconde la punta los dibuja `shaders/tower.gdshader`
El archivo editable está en `art/torre_cobre.blend`. Se regenera con `Modelar.cmd /torre`

## Tipografías

Barlow y Barlow Condensed de Jeremy Tribby
La licencia SIL Open Font License está en `assets/fonts/OFL.txt`

## Herramientas

- [Godot Engine, licencia MIT](https://godotengine.org/license/)
- [Blender, licencia GNU GPL](https://www.blender.org/about/license/)

## Fachadas de Poly Haven

Dos kits publicados bajo [CC0](https://polyhaven.com/license), descargados con sus texturas de 1K
Se seleccionaron y combinaron paredes, ventanas, puertas y cornisas para construir los edificios del barrio

- [Modular Urban Apartments Facade](https://polyhaven.com/a/modular_urban_apartments_facade)
- [Modular Factory Facade](https://polyhaven.com/a/modular_factory_facade)

Las piezas preparadas se conservan en `art/urban_modules.blend` y se exportan a `assets/city/urban_modules.glb`

## Vehículos de Vinish

Todos los coches, camionetas y camiones son de [vinish.dev](https://vinish.dev/free-3d-models/), bajo [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/):

- [Realistic Cars](https://vinish.dev/free-3d-models/realistic-cars): Executive Sedan, Sport Sedan, Luxury Limousine, Boxy Off-Roader, Luxury SUV, Rear-Engine Sports Coupe, Grand Tourer, Muscle Coupe, Hot Hatchback, Retro City Car, Electric Fastback y Mid-Engine Supercar.
- [Premium Vehicles](https://vinish.dev/free-3d-models/premium-vehicles): VIP Luxury Van, Luxury Crew-Cab Pickup y Desert Performance Pickup.
- [Premium Work Vehicles](https://vinish.dev/free-3d-models/premium-work-vehicles): Police Pursuit Saloon, Box Delivery Truck, Food Truck y Ambulance Van.

Cambios: `tools/arma_coches.py` reduce los materiales, quita piezas que no se ven, separa puertas y ruedas, agrega la versión lejana y pinta el Taxi Cobre, la patrulla, las fuerzas especiales y el ejército.

## Malecón

Materiales y modelos de [Poly Haven](https://polyhaven.com/license) con licencia [CC0](https://creativecommons.org/publicdomain/zero/1.0/).

- [Worn Asphalt](https://polyhaven.com/a/worn_asphalt) y [Concrete Pavement 02](https://polyhaven.com/a/concrete_pavement_02) para calzadas y banquetas, color y normales en 4K y rugosidad en 2K.
- [Grass Ground](https://polyhaven.com/a/grass_ground) y [Sandy Gravel](https://polyhaven.com/a/sandy_gravel) para parques y caminos.
- [Qwantani Late Afternoon Pure Sky](https://polyhaven.com/a/qwantani_late_afternoon_puresky) para cielo y reflejos HDR en 4K.
- [Street Lamp 01](https://polyhaven.com/a/street_lamp_01) de Josh Dean para el alumbrado de las calles.

[Palm Tree](https://mint.gg/free-3d-models/palm-tree) de Mint bajo CC0, con variaciones de escala y giro por manzana.

## Animaciones

[Universal Animation Library](https://quaternius.itch.io/universal-animation-library) (versión Standard) de Quaternius, bajo CC0.
`_perf/bake_ual.gd` pasa sus clips al esqueleto de Luis, de los peatones y de la policía (`assets/animations/ual_luis.res`, `nado_luis.res` y `ual_peaton.res`). El original está en `assets/anim_src/ual/`. `tools/bake_cuerpos.gd` los ajusta a los cuerpos nuevos (`ual_hombre.res` y `ual_mujer.res`).

## Plazas y puerto

Modelos de [Poly Haven](https://polyhaven.com/license) con licencia [CC0](https://creativecommons.org/publicdomain/zero/1.0/), con texturas de 1K. `tools/fetch_landmarks.py` los descarga en `assets/city/landmarks/` y `scripts/landmarks.gd` los coloca.

- [Modular Wooden Pier](https://polyhaven.com/a/modular_wooden_pier), [Lifebuoy](https://polyhaven.com/a/lifebuoy) y [Barrel 03](https://polyhaven.com/a/barrel_03): muelle del malecón.
- [Ocean Buoy](https://polyhaven.com/a/ocean_buoy) y [Lateral Sea Marker](https://polyhaven.com/a/lateral_sea_marker): boyas y marcas de la bahía.
- [Modular Street Seating](https://polyhaven.com/a/modular_street_seating): bancas de las plazas y del malecón.
- [Metal Trash Can](https://polyhaven.com/a/metal_trash_can): botes de basura.
- [Planter Pot Clay](https://polyhaven.com/a/planter_pot_clay): macetas alrededor de las fuentes.
- [Utility Box 02](https://polyhaven.com/a/utility_box_02): gabinete de luz en la esquina de las plazas.
- [Coffee Cart 01](https://polyhaven.com/a/CoffeeCart_01), [Plastic Monobloc Chair 01](https://polyhaven.com/a/plastic_monobloc_chair_01) y [Outdoor Table Chair Set 01](https://polyhaven.com/a/outdoor_table_chair_set_01): carritos de café en las plazas.

## Edificios de los barrios

Los 28 modelos de `assets/city/barrios/barrios.glb` y otros 33 de `assets/city/barrios/distritos.glb` proceden de [Low Poly City Kit](https://kkyqr.itch.io/low-poly-city-kit) de Kayque Rotondo. Se usó [esta revisión del catálogo original](https://github.com/kayquer/kit-cidade-lowpoly/tree/4545073dfe82620e6ebaf4173121d79f39f48e3f) con licencia [CC0 1.0](assets/city/barrios/LICENSE.txt).

Los otros 60 edificios de `distritos.glb` son de Kenney y se distribuyen bajo CC0 1.0.

- [City Kit Commercial 2.1](https://kenney.nl/assets/city-kit-commercial) aporta 14 locales y 5 torres. [Licencia](assets/city/barrios/Kenney_commercial.txt).
- [City Kit Industrial 2.0](https://kenney.nl/assets/city-kit-industrial) aporta 20 naves y talleres. [Licencia](assets/city/barrios/Kenney_industrial.txt).
- [City Kit Suburban 2.0](https://kenney.nl/assets/city-kit-suburban) aporta 21 viviendas. [Licencia](assets/city/barrios/Kenney_suburban.txt).

Se adaptaron las paletas de Kenney a cada barrio y se conservaron las letras del catálogo con los prefijos `local_`, `torre_`, `nave_` y `villa_`. Se orientaron los frentes hacia +Z y se centró la altura en la superficie de cada lote. Se horneó la oclusión ambiental en los colores de vértice y se combinaron los materiales en una superficie por modelo. El acabado de los muros reutiliza la textura de aplanado de Poly Haven que ya usa la ciudad. Los rótulos, cimientos y colisiones se colocan al construir cada barrio.

## Barrios con trazo propio

Los modelos nuevos de los cinco barrios se hornearon en `assets/city/kits/kits.res` con `tools/bake_kits.gd`. Los archivos originales están en `art/kits/` junto con la licencia de cada paquete. Todos se publicaron bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

- [Fantasy Town Kit 1.0](https://kenney.nl/assets/fantasy-town-kit) de Kenney. Sus muros, arcos, columnas, techos y escalones se armaron en casonas, portales, el templo, las casas de La Loma, las viviendas populares y los talleres. También aportó los puestos del tianguis, carretas, faroles, fuentes, setos y estandartes. [Licencia](art/kits/fantasy_town/License.txt).
- [Nature Kit 2.1](https://kenney.nl/assets/nature-kit) de Kenney: flores, rocas, nopales, obelisco, columna, macetas y leña. [Licencia](art/kits/nature/License.txt).
- [Pirate Kit 1.1](https://kenney.nl/assets/pirate-kit) de Kenney: el galeón de la marina, la torre del Mirador del Faro, los cañones, la lancha de remos y las rocas de la costa. [Licencia](art/kits/pirate/License.txt).
- [Watercraft Pack](https://kenney.nl/assets/watercraft-pack) de Kenney: lanchas y barcos amarrados en la marina. [Licencia](art/kits/watercraft/License.txt).
- [Ultimate Stylized Nature Pack](https://quaternius.com/packs/ultimatestylizednature.html) de Quaternius (mayo de 2022, CC0): fresnos, tabachines, palmeras, pinos y arbustos con textura. Los pinos de Las Curvas, los laureles del zócalo y los arbustos de las macetas de los parques salen de este paquete. Se tomaron los FBX de la copia pública [walterpalladino/godot-quaternius-ultimate-stylized-nature](https://github.com/walterpalladino/godot-quaternius-ultimate-stylized-nature); las texturas se redujeron a 256 y 512 px. Los originales están en `art/kits/quaternius_nature/`.
- [KayKit City Builder Bits 1.0](https://kaylousberg.itch.io/city-builder-bits) de Kay Lousberg: edificios de departamentos de Barrio Cobre, torre de agua, contenedores de basura, luminarias, hidrantes, semáforos y cajas. Se tomó del [repositorio oficial](https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0). [Licencia](art/kits/kaykit_city/LICENSE.txt).

Texturas de [Poly Haven](https://polyhaven.com/license) con licencia [CC0](https://creativecommons.org/publicdomain/zero/1.0/), reducidas a 512 px en `assets/city/kits/surfaces/`. `shaders/kit.gdshader` las proyecta sobre las casas de los barrios con trazo propio. Se tomaron de la copia pública [zuujis-cc0](https://github.com/zuujis-cc0), que conserva los archivos de Poly Haven y su licencia.

- [Clay Roof Tiles 02](https://polyhaven.com/a/clay_roof_tiles_02): teja de barro de los techos inclinados.
- [Clay Plaster](https://polyhaven.com/a/clay_plaster): grano del aplanado de los muros.
- [Stone Wall 05](https://polyhaven.com/a/stone_wall_05): mampostería de los zócalos y muros de contención.

Los paquetes de Kenney se descargaron de la copia pública [ETdoFresh/kenney.nl](https://github.com/ETdoFresh/kenney.nl), que reproduce los zip originales sin cambios y conserva el archivo de licencia de cada uno.

El horneado cambia los colores de los materiales por una paleta común (cantera, teja, madera, follaje), pinta los muros con el color de cada lote, quita los postes de madera de estilo europeo de los muros del Fantasy Town Kit y genera los niveles de detalle. Las texturas de KayKit se convirtieron en color de vértice muestreando su paleta.

## Isla Plata

Modelos y texturas de Quaternius bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Las texturas se redujeron a 1024 px (color) y 512 px (normales y ORM).

- [Downtown City MegaKit](https://quaternius.com/packs/downtowncitymegakit.html), versión gratuita. Las piezas de muro, ventanas, puertas, cornisas, mansardas y azoteas en `assets/isla/piezas/` se arman por código en las oficinas de ladrillo, cantera y vidrio y en las bodegas de ladrillo (`scripts/isla_fachadas.gd`). Sus interiores falsos se ven tras las ventanas de todos los edificios de la isla y sus texturas cubren el asfalto, las banquetas, el faro y los muelles. [Licencia](assets/isla/edificios/LICENSE.txt).
- [Stylized Nature MegaKit](https://quaternius.com/packs/stylizednaturemegakit.html): las rocas de la costa en `assets/isla/arboles/`. [Licencia](assets/isla/arboles/LICENSE.txt).
- [Ultimate Stylized Nature Pack](https://quaternius.com/packs/ultimatestylizednature.html): los abedules (verdes y con el follaje teñido de dorado), los abetos (el pino con el follaje teñido de azul oscuro) y los árboles secos del acantilado, y las matas y el pasto de costa (Plant_1, Plant_2, Plant_Flowers y Grass_Large, el pasto teñido de verde plateado), horneados con `tools/bake_kits.gd` como `isla_abedul_*`, `isla_abedul_oro_*`, `isla_abeto_*`, `isla_seco_*`, `isla_mata_*` e `isla_pasto`. La ciudad no usa ninguno. Se tomaron de [walterpalladino/godot-quaternius-ultimate-stylized-nature](https://github.com/walterpalladino/godot-quaternius-ultimate-stylized-nature).
- [Modular Streets Pack](https://quaternius.com/packs/modularstreets.html): faroles de `assets/isla/calle/`.
- [Ships Pack](https://quaternius.com/packs/ships.html): el crucero, las lanchas y los botes de remo de `assets/isla/barcos/`. [Licencia](assets/isla/barcos/LICENSE.txt).

Los dos MegaKits se tomaron de la copia pública [tilakpatell/tilakverse-assets](https://github.com/tilakpatell/tilakverse-assets) y los faroles y barcos de [trebeljahr/quaternius-showcase](https://github.com/trebeljahr/quaternius-showcase). Las dos conservan los archivos y la licencia de Quaternius.

Texturas de [ambientCG](https://ambientcg.com/) y [Poly Haven](https://polyhaven.com/license), todas bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), en `assets/isla/superficies/` reducidas a 512 px (las fachadas a 1024 px). Se tomaron de las copias públicas de [zuujis-cc0](https://github.com/zuujis-cc0), que conservan los archivos originales y su licencia ([copia](assets/isla/superficies/LICENSE.txt)). `scripts/isla_taller.gd` arma con ellas las casas, hoteles, naves, torres, contenedores, bancas y el observatorio.

- ambientCG [WoodSiding009](https://ambientcg.com/view?id=WoodSiding009), [WoodSiding004](https://ambientcg.com/view?id=WoodSiding004) y [WoodSiding013](https://ambientcg.com/view?id=WoodSiding013): tablas pintadas, tablas viejas y tejamanil de las casas de Las Terrazas.
- ambientCG [RoofingTiles003](https://ambientcg.com/view?id=RoofingTiles003), [RoofingTiles001](https://ambientcg.com/view?id=RoofingTiles001) y [RoofingTiles013A](https://ambientcg.com/view?id=RoofingTiles013A): pizarra, pizarra de escama y teja negra de los techos.
- ambientCG [CorrugatedSteel007A](https://ambientcg.com/view?id=CorrugatedSteel007A), [CorrugatedSteel005](https://ambientcg.com/view?id=CorrugatedSteel005) y [CorrugatedSteel007B](https://ambientcg.com/view?id=CorrugatedSteel007B): lámina de las naves, techos y contenedores de Los Almacenes.
- ambientCG [PaintedPlaster017](https://ambientcg.com/view?id=PaintedPlaster017): aplanado de los hoteles de Playa Bruma y de las oficinas de aplanado.
- ambientCG [Facade001](https://ambientcg.com/view?id=Facade001), [Facade006](https://ambientcg.com/view?id=Facade006), [Facade018A](https://ambientcg.com/view?id=Facade018A), [Facade019A](https://ambientcg.com/view?id=Facade019A), [Facade020A](https://ambientcg.com/view?id=Facade020A), [Facade021A](https://ambientcg.com/view?id=Facade021A), [Facade022A](https://ambientcg.com/view?id=Facade022A) y [Facade024A](https://ambientcg.com/view?id=Facade024A): fachadas de las torres del Distrito Plata.
- Poly Haven [Old Stone Wall](https://polyhaven.com/a/old_stone_wall): mampostería de cimientos y zócalos.
- Poly Haven [Large Sandstone Blocks](https://polyhaven.com/a/large_sandstone_blocks): sillares de escalinatas, basamentos de las torres, oficinas de cantera y el observatorio.

El pasto y la arena del suelo de la isla reutilizan las texturas de Poly Haven del malecón. El Puente del Estrecho, el obelisco, el faro, el muelle de la playa, las casetas y las grúas del muelle se modelaron por código para Puerto Cobre.

## Isla Brasa

Los edificios, el túnel, la maquinaria y las plantas se modelaron por código para Puerto Cobre (`scripts/brasa_*.gd`). Las texturas son de [Poly Haven](https://polyhaven.com/license) bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), reducidas a 768 px en `assets/isla_brasa/superficies/` ([lista](assets/isla_brasa/superficies/LICENSE.txt)).

- [Volcanic Rock Tiles](https://polyhaven.com/a/volcanic_rock_tiles): basalto de zócalos, muros y portales.
- [Volcanic Herringbone 01](https://polyhaven.com/a/volcanic_herringbone_01): adoquín de La Caldera, plazas y banquetas.
- [Rock Wall 10](https://polyhaven.com/a/rock_wall_10): piedra seca, bóveda del túnel y rocas del malpaís.
- [Stacked Stone Wall](https://polyhaven.com/a/stacked_stone_wall): tezontle.
- [Concrete Layers 02](https://polyhaven.com/a/concrete_layers_02): concreto aparente.
- [Rust Coarse 01](https://polyhaven.com/a/rust_coarse_01): acero corten.

Las rocas usan los modelos de Quaternius y las lanchas los del Ships Pack que ya estaban en Isla Plata. Las palmeras son las del malecón.

## Isla Cardenillo

El patio, el órgano, El Aro, la calzada, el muelle y las lanchas se modelaron por código para Puerto Cobre (`tools/build_cardenillo.py`). El sonido de los tubos, la cascada y la campana es sintetizado. Los modelos y texturas de [Poly Haven](https://polyhaven.com/license) son [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ([copia](assets/isla_cardenillo/LICENSE.txt)) y se tomaron de la copia pública [zuujis-cc0](https://github.com/zuujis-cc0), simplificados y reducidos a 512 px (el acantilado a 1024 px).

- Árboles: [Island Tree 01](https://polyhaven.com/a/island_tree_01) y [Island Tree 02](https://polyhaven.com/a/island_tree_02).
- Rocas: [Namaqualand Boulder 02](https://polyhaven.com/a/namaqualand_boulder_02), [03](https://polyhaven.com/a/namaqualand_boulder_03), [05](https://polyhaven.com/a/namaqualand_boulder_05), [06](https://polyhaven.com/a/namaqualand_boulder_06) y [Rock Moss Set 02](https://polyhaven.com/a/rock_moss_set_02).
- Obra: [Medieval Blocks 05](https://polyhaven.com/a/medieval_blocks_05), [Concrete Pavement](https://polyhaven.com/a/concrete_pavement), [Concrete Wall 008](https://polyhaven.com/a/concrete_wall_008) y [Brown Planks 03](https://polyhaven.com/a/brown_planks_03).
- Suelo: [Aerial Grass Rock](https://polyhaven.com/a/aerial_grass_rock), [Withered Grass](https://polyhaven.com/a/withered_grass), [Rocky Trail](https://polyhaven.com/a/rocky_trail), [Coast Sand 01](https://polyhaven.com/a/coast_sand_01), [Marble Cliff 03](https://polyhaven.com/a/marble_cliff_03) y [Marble Cliff 05](https://polyhaven.com/a/marble_cliff_05).

Las matas y el pasto alto son los de Isla Plata.

## Sonidos

Grabaciones de [OpenGameArt](https://opengameart.org/) publicadas bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). `tools/build_sonidos.py` las baja, las recorta, las mezcla y las deja en `assets/sonidos/`. La lista de archivos está en `assets/sonidos/sources.json`.

- [Gunshot Sounds](https://opengameart.org/content/gunshot-sounds) de Tabasco y [Gunshots](https://opengameart.org/content/gunshots) de kurt: disparos.
- [Chunky Explosion](https://opengameart.org/content/chunky-explosion) de Joth y [Various Sound Effects](https://opengameart.org/content/various-sound-effects-0) de Spring Spring: explosiones.
- [Crash Collision](https://opengameart.org/content/crash-collision) y [Punch](https://opengameart.org/content/punch) de qubodup, [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx) de rubberduck, [33 Metal Clang Sounds](https://opengameart.org/content/33-metal-clang-sounds-cast-iron-pans) de bart y [Metal Impact Sounds](https://opengameart.org/content/metal-impact-sounds) de BMacZero: choques, golpes y polea del crisol.
- [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) de Fantozzi y qubodup y [42 Snow and Gravel Footsteps](https://opengameart.org/content/42-snow-and-gravel-footsteps) de Corsica_S y qubodup: pasos.
- [Helicopter SFX](https://opengameart.org/content/helicopter-sfx) de WuxiaScrub: helicópteros.

La sirena, el claxon, el motor, el derrape y el hervor de la lava los genera el mismo programa.

## Ladera del Volcán Tizón

Modelos y texturas de [Poly Haven](https://polyhaven.com/license) con licencia [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), con texturas de 1K. `tools/fetch_brasa.py` los descarga y `scripts/brasa.gd` les baja las caras al cargar.

- Rocas en `assets/isla_brasa/rocas/`: [Rock 07](https://polyhaven.com/a/rock_07), [Rock 09](https://polyhaven.com/a/rock_09), [Moon Rock 02](https://polyhaven.com/a/moon_rock_02), [03](https://polyhaven.com/a/moon_rock_03), [04](https://polyhaven.com/a/moon_rock_04), [06](https://polyhaven.com/a/moon_rock_06). Las lunares se tiñen de basalto y de tezontle.
- [Dead Quiver Trunk](https://polyhaven.com/a/dead_quiver_trunk): dragos secos.
- Suelos en `assets/isla_brasa/superficies/`: [Terrain Red 01](https://polyhaven.com/a/terrain_red_01) (`picon`), [Red Laterite Soil Stones](https://polyhaven.com/a/red_laterite_soil_stones) (`escoria`), [Rocky Trail](https://polyhaven.com/a/rocky_trail) (`pedregal`) y [Cliff Side](https://polyhaven.com/a/cliff_side) (`corte`).

## Ciudad colonial

Los edificios, la herrería, las farolas, el kiosco, las fuentes y los puestos de la isla grande, y los del Pueblo del Valle, se modelaron por código para Puerto Cobre (`tools/build_colonial.py`, `tools/build_pueblo.py`). Las texturas son de [Poly Haven](https://polyhaven.com/license) con licencia [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), en 1K. `tools/fetch_colonial.py` las descarga y `tools/bake_colonial.gd` las guarda en `assets/city/colonial/`.

- Edificios: [White Plaster Rough 01](https://polyhaven.com/a/white_plaster_rough_01), [Red Brick Plaster Patch 02](https://polyhaven.com/a/red_brick_plaster_patch_02), [Seaworn Sandstone Brick](https://polyhaven.com/a/seaworn_sandstone_brick), [Coral Stone Wall](https://polyhaven.com/a/coral_stone_wall), [Distressed Painted Planks](https://polyhaven.com/a/distressed_painted_planks), [Clay Roof Tiles 02](https://polyhaven.com/a/clay_roof_tiles_02), [Concrete Floor Worn 001](https://polyhaven.com/a/concrete_floor_worn_001) y [Weathered Planks](https://polyhaven.com/a/weathered_planks).
- Calles: [Cobblestone 05](https://polyhaven.com/a/cobblestone_05) y [Rock Tile Floor](https://polyhaven.com/a/rock_tile_floor). El pasto y la terracería son los que ya usaba la ciudad.

## Casas de Los Riscos

La Casa del Risco, las mansiones y el helipuerto se modelaron por código para Puerto Cobre (`tools/build_modernas.py`), con diseño propio. Usan texturas que ya estaban en el proyecto y que se acreditan en las secciones anteriores.

La Presa del Cobre se modeló por código para Puerto Cobre (`tools/build_presa.py`), con diseño propio y las mismas texturas.

## Edificios modernos de la ciudad

Las torres, los edificios de esquina, los lofts, los locales, las casas de La Cañada, los edificios de Playa Poniente, los corrales e invernaderos del campo y los del golf, el autocinema y la Carretera Panorámica se modelaron por código para Puerto Cobre (`tools/build_urbanas.py`, `tools/build_canada.py`, `tools/build_playa.py`, `tools/build_campo.py`, `tools/build_riscos2.py`), con las mismas texturas que las casas de Los Riscos. El ladrillo, la lámina, la teja y los cristales los dibuja `shaders/moderna.gdshader`. Los nombres de los letreros son inventados.

## Frentes del norte y poniente

Los nueve modelos iniciales con prefijo `pc_` de `assets/city/urbanas/modelos/` y los detalles nuevos de traspatio se crearon en Blender para Puerto Cobre. La geometría original añadida por `tools/build_frentes.py`, `tools/traspatio.py` y `scripts/patios_ensanche.gd` (agaves y faroles) se ofrece bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Se reutilizan los materiales del proyecto acreditados arriba, sin texturas ni descargas adicionales.

## Cubiertas y mirador de la Cantera

Las cuatro variantes `pc_alta_*`, `tira_mansarda`, `tira_fogon` y los remates de las hileras A, D y F son originales de Puerto Cobre, generados en Blender con `tools/cubiertas.py`, `tools/build_frentes.py`, `tools/build_altos.py` y `tools/build_canada.py`. Estas adiciones y la geometría nueva de `scripts/mirador_cantera.gd` y `scripts/carga_puerto.gd` se ofrecen bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Los fresnos, los tabachines y los materiales pertenecen al catálogo ya acreditado del juego.

## Flota de la dársena

Los ocho modelos de `assets/flota` y la geometría de los pantalanes de `scripts/flota_marina.gd` son originales de Puerto Cobre y se ofrecen bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Se modelaron en Blender con `tools/astillero.py` y se convirtieron a mallas de Godot con `tools/hornear_flota.gd`. Usan color por vértice sin texturas externas.
