# Puerto Cobre

Juego personal para Luis, hecho con Godot 4 y GDScript
La referencia visual son los GTA de PSP

## Abrir el juego

Ejecuta `Jugar.cmd` en esta computadora
El archivo usa la copia portable de Godot ubicada en `.tools/godot/`

En otra computadora, importa `project.godot` en Godot 4 y pulsa **F5**

## Para explorar la ciudad

La partida empieza junto al Helicóptero Cobre, en el helipuerto de la franja sur de Puerto Cobre. Con `inicio_en_helipuerto=false` en `[mapa]` de `ajustes.cfg` empieza en la plaza de La Caleta, en el sur de Isla Brasa. Con `inicio_en_caleta=false` empieza en la Plaza del Estrecho de Isla Plata, y si además pones `inicio_en_isla=false`, en el centro de Puerto Cobre. Morir o que te arresten te deja en el hospital o la comisaría de la ciudad.

En el centro, toma la diagonal a la izquierda en el primer cruce. La Glorieta del Sol conecta seis salidas alrededor de la fuente de cobre.

Al pausar con Espacio o Esc se abre el mapa a pantalla completa, centrado en ti. Se acerca con la rueda del ratón o + y -, se mueve arrastrando, con las flechas, con WASD o con el stick, y C lo vuelve a centrar. Las flechas toman velocidad si las dejas puestas y Shift la duplica. Z o Retroceso lleva al menú de pausa, y desde ahí VER MAPA lo vuelve a abrir.

| Rumbo | Qué buscar |
| --- | --- |
| Poniente | Las Curvas sube entre casas de teja y cipreses hasta la calle del observatorio. |
| Norte | Dos diagonales cruzan los patios de la aduana entre grúas, chimeneas y contenedores. |
| Oriente | El paseo de Bahía Esmeralda serpentea entre hoteles y palmeras. Los tres muelles tienen acceso por el lado norte de la marina. |
| Sur | El óvalo rodea el Estadio Cobre, con fachada de cobre y cristal, puertas cerradas y una cubierta ondulada. Al acercarte en helicóptero se cargan la cancha, los dos niveles de gradas y los marcadores. |

El mapa de pausa es una carta de la bahía. El relieve sale de la altura del terreno cada 2 m, con sombra desde el noroeste y curvas de nivel cada 8 m. El mar se oscurece con la profundidad. Las calles llevan borde oscuro, en amarillo las avenidas y en blanco las calles. De cerca aparece el nombre de cada avenida de la cuadrícula y de las calles de Isla Plata. La franja izquierda dice en qué barrio estás y trae los símbolos; la derecha, la lista de lugares. Abajo están la escala y la rosa de los vientos. El relieve lo calcula un hilo la primera vez que juegas y se guarda en disco. El mundo entero se dibuja una vez en dos imágenes (`CityMap._bake_sheets`, en `scripts/hud.gd`) y al recorrer el mapa solo se mueve la que toca; muy de cerca se agrega un recorte con más detalle.

Los lugares se marcan con pines numerados. En la ciudad de 16 manzanas por lado aparecen en este orden.

| Número | Lugar | Qué hacer |
|---|---|---|
| 1 | Torre Cobre | Acércate desde el sur en helicóptero y aterriza en la plataforma con la H rodeada de luces, a la cota de 112 m. La torre conserva sus 760 m. |
| 2 | Gran Noria | Al norte de la marina, busca las dos coronas de luz y las veinte cabinas que giran frente a la costera. |
| 3 | Casino Imperial | Frente a la marina verás la marquesina rosa, el abanico dorado y la fuente de tres niveles. |
| 4 | Teleférico | Sigue las cabinas rojas y amarillas desde la falda de La Loma hasta el Cerro de la Cruz. |
| 5 | Galerías Cobre | Al sur del Centro Histórico, entra por la cara norte del estacionamiento de la manzana oriente. Toma la rampa del lado poniente, cruza al extremo opuesto y sube por la segunda rampa. Desde la azotea puedes cruzar a pie hasta la fachada de la plaza. |
| 6 | Puente del Pacífico | Cruza por la avenida oriental de la Zona Fabril o pasa por debajo siguiendo el dren. |
| 7 | Cristo del Puerto | Busca el halo en la ladera al noroeste del Mirador de la Cruz. |
| 8 | Refinería Norte | Al norte del canal se ven los tanques, las torres y la llama de la chimenea. |
| 9 | Crucero Reina del Cobre | Desde la orilla sur de la marina se ven los botes salvavidas y la alberca de popa. |
| 10 | Arena Cobre | Al poniente de la glorieta, dos máscaras flanquean la entrada de lucha libre. |
| 11 | Central camionera | Al sur del estadio, la terminal tiene cinco andenes. El central queda libre. |
| 12 | Autocinema Bahía | Entra por el sur y estaciona el coche mirando hacia la pantalla. |
| 13 | Panteón municipal | Desde el acceso sur, sigue el andador entre cipreses y mausoleos. |
| 14 | Motel La Sirena | Busca el letrero rosa al sureste del estadio y los cajones frente a las habitaciones. |
| 15 | Palacio de Gobierno | En el centro, busca el pórtico, la cúpula verde y la bandera. |
| 16 | Hospital General | La entrada de urgencias da al sur. Se puede aterrizar en la azotea. |
| 17 | Feria del Puerto | Frente al lado oriente del estadio se ven el carrusel, las sillas voladoras y los puestos. |
| 18 | Mina La Esperanza | Al oeste de Barrio Cobre, dos túneles atraviesan la manzana de norte a sur y se conectan a mitad del recorrido. |

La noria, el teleférico y los juegos de feria son animaciones ambientales. Los vehículos de exhibición están fijos. El casino, el centro comercial y los edificios públicos tienen fachadas cerradas.

Cinco barrios más rompen la cuadrícula en los bordes de la ciudad:

| Barrio | Dónde | Qué buscar |
| --- | --- | --- |
| Centro Histórico | Al oriente del inicio, antes del malecón | Calles empedradas que llegan torcidas al Jardín de los Portales, con kiosco, fuentes y el templo de dos torres. La Calle Real entra en diagonal y se bifurca al noreste. El Callejón del Beso apenas deja pasar un coche. |
| La Loma | Esquina noroeste | La Subida de la Cruz trepa el cerro en tres tramos con dos horquillas hasta el mirador. Tres escalinatas cortan las curvas a pie y un callejón baja por la falda este hacia el Camino del Panteón. |
| Barrio Cobre | Esquina suroeste | La Calzada de los Mineros baja en diagonal hacia el estadio. Callejones entre casas de obra negra, talleres, el Mercado del Minero y la Calle del Tianguis con puestos a los dos lados. |
| Zona Fabril | Esquina noreste | El Dren del Cobre es un canal de concreto por el que se maneja, con un hilo de agua que baja de los colectores y sube por el Cárcamo de Bombeo 3. Entra por las rampas de los extremos y pasa bajo los dos puentes de las avenidas. |
| Lomas del Mar | Esquina sureste | Mansiones con alberca en la punta. El Camino del Faro sube en curvas hasta el mirador con la torre y los cañones. La costera bordea el mar. |

En el mapa de pausa los callejones se dibujan más delgados, el dren va en gris oscuro y las escalinatas en línea punteada. En mapas más pequeños solo se generan las zonas que caben enteras dentro de los límites. En `scripts/street_plan.gd` se definen las vías que comparten el pavimento, el radar, el mapa y las rutas policiales. El trazo de los barrios nuevos está en `scripts/street_layouts.gd`.

### La costa

| Lado | Qué buscar |
| --- | --- |
| Oriente | De norte a sur: Playa La Fundidora con dunas, la Feria del Mar con la montaña rusa La Sierpe, la Concha del Estrecho, el Barrio del Cangrejo sobre pilotes, el Parque de la Ballena y Punta Lomas, unidos por una ciclovía. La marina es una dársena con canal al mar; el Puente de la Marina se levanta cuando no hay nadie cerca y deja pasar una lancha. El faro está en la punta de la escollera sur. Más al sur sale Punta Lomas. |
| Norte | Muelle de carga con dos grúas pórtico, patio de contenedores y el carguero Estrella del Norte. |
| Poniente | Con `ensanche=false`, cinco miradores sobre el acantilado y tres salidas a las puntas de tierra. Con la tierra nueva, los miradores están en su costa. |

El relieve de la costa, la dársena y el muelle está en `scripts/costa.gd`; lo construido, en `scripts/borde_mundo.gd`, `scripts/malecon.gd`, `scripts/montana_rusa.gd` y `scripts/puente_levadizo.gd`. Con `feria=false` en `[mapa]` de `ajustes.cfg`, el oriente vuelve al malecón de mosaico con canchas y pista de patinaje. El sur conserva su orilla recta porque comparte relieve con Isla Brasa.

### La tierra del poniente y el norte

La isla sigue más allá del muro poniente y del muro norte: 0.62 km² nuevos junto a los 0.83 km² de la ciudad. La cuadrícula, las misiones y los números de los lugares no cambian. Las casas de cada zona se acomodan en `scripts/riscos.gd` y en `canada()` y `valle()` de `scripts/colonial_barrios.gd`.

| Zona | Qué hay |
| --- | --- |
| Los Riscos | Cerro que baja a los acantilados del noroeste, con nueve mansiones y un helipuerto en la punta. |
| La Cañada | Barranca con calles empedradas que baja a la Cala del Norte: hileras de casas de teja que comparten muro, tienditas, vecindades, patios y huertas, unidas por veredas y escalones. Se reconoce desde lejos por el Cerro de la Cruz, la Placita de San Roque, los lavaderos y una cancha techada; tiene seis callejones de escalones (`CALLEJONES` en `scripts/ensanche.gd`). |
| Presa del Cobre | Muro de 261 m de alto y 700 de largo entre dos peñas, con su lago en la sierra. Al pie, una poza de 250 m de ancho llega al borde de la ciudad y de ahí sale el río. |
| Pueblo del Valle | Plaza con kiosco, presidencia con reloj, parroquia, portales, cantina, tianguis y cancha, donde el Camino Real llega de la ciudad. |
| Valle del Poniente | Agave, maíz y viñedo sembrados mata por mata, la Hacienda del Valle con su capilla y chacuaco, troje, establo, invernaderos, papalotes y acequias que salen del río. |
| Playa Poniente | Hotel de tres pisos con alberca, club de playa, mariscos, palapas, muelle con lanchas y el rincón de los pescadores sobre la Costera. |

La Carretera Panorámica (2.3 km) la recorre completa, de la avenida poniente a la avenida norte. La costa, el relieve y las calles están en `scripts/ensanche.gd`; el suelo, en `scripts/ensanche_mundo.gd` y `shaders/ensanche_terreno.gdshader`. `ensanche=false` en `[mapa]` regresa la costa anterior. `_perf/colonial_recorrido.tscn -- --ensanche` revisa estorbos, pendientes y recorridos.

#### Presa del Cobre

La Carretera Panorámica cruza al pie del muro. A la calle de la corona se llega de dos formas: por el Camino de la Sierra, 2.4 km que salen de Los Riscos y rodean el lago hasta la punta sur, o en los dos elevadores de coches. En el elevador entra manejando o a pie, detente adentro y la cabina sube sola en 15 segundos. La punta norte termina en una explanada para dar la vuelta. Cuatro pasarelas de 300 m salen de la corona hasta las casetas, a medio lago.

| Archivo | Contenido |
| --- | --- |
| `scripts/presa.gd` | Medidas, corte del terreno, lago, poza, río y calles de la presa |
| `scripts/presa_mundo.gd` | Agua, caídas, calzadas, mallas, rejas y el puente de la Panorámica |
| `scripts/presa_elevador.gd` | Cabina, barreras y viaje de los elevadores |
| `tools/build_presa.py` | Muro, arcos, torres y, en un modelo aparte, las pasarelas con sus casetas. Se convierte con `tools/bake_colonial.gd -- --presa --glb=carpeta` |

#### Pueblo del Valle, La Cañada, Playa Poniente y el campo

| Archivo | Contenido |
| --- | --- |
| `scripts/pueblo_valle.gd`, `tools/build_pueblo.py` | Lugares del pueblo y sus modelos. Se hornean con `tools/bake_colonial.gd -- --glb=carpeta` |
| `canada()` en `scripts/colonial_barrios.gd`, `tools/build_canada.py` | `DE_CALLE` y `DE_LADERA` dicen qué casas van a la calle y cuáles trepan la ladera. Se hornean con `-- --urbanas --glb=carpeta` |
| `scripts/playa_poniente.gd`, `tools/build_playa.py` | Playa, muelle y Costera. Se hornean con `-- --urbanas --glb=carpeta` |
| `scripts/ladera.gd` | Tiende las hileras de casas de La Cañada siguiendo la ladera, con sus veredas, escalones y bajadas |
| `scripts/panoramica.gd`, `scripts/matas.gd`, `tools/build_riscos2.py` | Golf, tenis, casa club, caseta, autocinema, gasolinera, restaurante, tres mansiones y los manchones de nopal, órgano y pasto. Se hornean con `-- --urbanas --glb=carpeta` |
| `scripts/verdor.gd` | Arboleda de la isla grande (estadio, cerro, patios y banquetas) y las lonas y focos del mercado |
| `EXPLANADAS` en `scripts/ensanche.gd` | Terrenos emparejados a mano, como el de las canchas de tenis. Cambiarlos recalcula el terreno |
| `scripts/seis_lugares.gd` | Seis lugares propios de cada barrio: el llano y el tianguis de Barrio Cobre, el Jardín de las Olas de El Malecón, la espuela del tren en Patios de Aduana, el varadero de La Lonja, el paseo de los planetas de la Glorieta del Sol y el jardín de lavanda de Las Curvas |
| `_alameda()` en `scripts/borde_mundo.gd` | Paseo arbolado entre el golf y la ciudad, con glorieta, juegos, barras y mesas |
| `ACCESOS` en `scripts/ensanche.gd` | Entradas de coche a la gasolinera, el restaurante y el autocinema |
| `scripts/junta_lejos.gd` | De lejos junta los pedazos de suelo de la ciudad y de las islas en pocas mallas; de cerca no cambia nada |
| `scripts/campo_valle.gd`, `tools/build_campo.py` | Hacienda, corrales, invernaderos, acequias y la siembra. Las parcelas usan la misma cuenta que `shaders/ensanche_terreno.gdshader`: si cambias una, cambia la otra. La hacienda y la troje salen de `tools/build_pueblo.py` |

Los cinco `build_*.py` agregan modelos a un catálogo que ya existe: antes de correrlos copia a la carpeta de salida el `catalogo.json` de `assets/city/colonial` (pueblo) o de `assets/city/urbanas` (los demás).

#### Casas de Los Riscos

Las mansiones salen de diez modelos; el interior se simula en el cristal y solo se ven por fuera.

| Archivo | Contenido |
| --- | --- |
| `tools/build_modernas.py` | Modelos: el helipuerto, las diez mansiones y `casa_risco`, que ya no está puesta en el mapa |
| `scripts/moderna.gd`, `shaders/moderna.gdshader` | Catálogo, distancias y material: concreto, cobre, duela, alberca y cristal con cuarto simulado |
| `scripts/riscos.gd` | Casas, portales, setos, palmeras, arboleda, faroles, guardarraíl y coches estacionados |
| `CASAS` y `HELIPUERTO` en `scripts/ensanche.gd` | Modelo, centro y giro de cada casa; de ahí salen la explanada, el jardín y la entrada |

```powershell
& "$env:LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" --background --factory-startup --python tools/build_modernas.py -- C:/ruta/glb
& .\.tools\godot\Godot.exe --headless --path . --script res://tools/bake_colonial.gd -- --modernas --glb=C:/ruta/glb
```

`_perf/colonial_muestra.tscn -- --modernas` las retrata sin cargar la ciudad; `--noche` enciende las luces.

## Isla Plata

Isla Plata está al oriente de Puerto Cobre. Dos puentes de 390 m conectan la avenida del borde oriente con el malecón del Distrito Plata. Ambos tienen carriles en los dos sentidos, banquetas a los lados y letreros de destino. En **Ver mapa** aparecen marcados en dorado.

- El **Puente del Estrecho** sale de la avenida del norte (z = -156). Se reconoce por sus dos pilones atirantados y llega a la esquina norte del distrito (z = -150).
- El **Puente del Sur** sale 312 m más abajo (z = 156), pasa entre dos arcos de cobre y llega junto a la playa (z = 150). Entre los dos quedan la marina y el malecón.

La partida empieza junto al obelisco de la **Plaza del Estrecho**. Sigue el paseo de palmeras hacia la torre de cristal con franjas turquesa. Entra por el lado que da a la plaza y usa el elevador para ver las dos islas desde la azotea. El acceso de subida se cierra durante las persecuciones.

| Zona | Dónde | Qué buscar |
| --- | --- | --- |
| Distrito Plata | Frente al Puente del Estrecho | Aguja Plata, Bolsa, Banco del Estrecho, oficinas antiguas y Club Órbita. El banco y la torre tienen helipuerto. |
| Marina del Nácar | Malecón entre los puentes | Club náutico, cuatro yates, pasarela a los pantalanes y terrazas de mariscos frente a Puerto Cobre. |
| Paseo Ámbar | Al sur de la plaza | Boutiques, Cine Luz con proyección animada, pasarela, deportivos de Vértice Motors, glorieta y estacionamiento subterráneo. La rampa entra por el poniente. |
| Los Almacenes | Orilla norte | Mercado de La Lonja, taller de pintura, grúas que desplazan contenedores, bodegas, lanchas y crucero. |
| Las Terrazas | Falda poniente del cerro | Casas de madera al pie de la ladera. En las curvas superiores aparecen villas con jardines, cocheras y albercas. Seis escalinatas conectan las calles. |
| Cerro del Mirador | Cumbre y acantilado oriente | Rosa de los vientos y telescopios junto al observatorio de cúpula verde. El Circuito Costero lleva al faro. |
| Playa Bruma | Costa sur | Casino Marea, resort escalonado, club de playa con pista, hoteles, muelle y casetas de salvavidas. |

- **S o triángulo** sobre los aros turquesa para usar el elevador, consultar el saldo o comprar. Las comidas recuperan vida y Sastre 08 vende blindaje. Si ya estás al máximo, conservas tu dinero.
- **F6** alterna entre atardecer y noche en las dos islas. Se iluminan las fachadas y se escucha música cerca de Órbita y Club Bruma. El volumen sigue los ajustes de radio y sonido general.
- En **Vértice Motors** puedes subirte a los coches de exhibición. Para reparar y pintar, entra con el coche al taller junto a La Lonja y frena. Con estrellas, el radar señala el taller más cercano.
- La Bolsa, las boutiques y las mesas del casino son escenografía. Los yates permanecen amarrados. Las albercas son decorativas.

El tráfico tiene diez recorridos propios, incluido un circuito de deportivos por la glorieta de Paseo Ámbar. Dos forman un circuito que cruza por un puente y regresa por el otro, uno en cada sentido. También hay un circuito costero, una subida a la cumbre, coches estacionados en el distrito y peatones en las banquetas.

A pie se nada en el mar, en el lago de la presa, en la poza y en el río: las flechas nadan, **Z** acelera, **V** se sumerge y **Espacio** sube o trepa a un muelle o a una barda de hasta 2.5 m. Sin **Z** se nada de pecho; con **Z**, de crol. Un salto con vuelo sobre agua honda es un clavado, y después se sale a flote solo. El arma se guarda al nadar. Donde solo hay acantilado, **S** pide una lancha que te regresa a donde estabas parado antes de entrar, si no te sigue la policía; si caíste en coche o en helicóptero, te deja en la orilla o en la escalera más cercana a donde caíste. Nadar no cansa y el aire no se acaba; abajo te quedas a la altura que quieras y la cámara se sumerge contigo. Las velocidades son `velocidad_nado` y `velocidad_nado_rapido`; con `segundos_aire` mayor que 0 en `[jugador]` vuelve la barra azul de aire, y al vaciarse baja la vida.

En la presa se sale por 23 escaleras naranjas con letrero: siete en el muro del lago, tres en cada caseta y cuatro en los pilares de los arcos, que llegan a la carretera. Del lado de la ciudad hay además dos escalinatas de piedra. Al nadar ahí, el radar marca la más cercana con un punto amarillo. Nada hacia la escalera para agarrarte: adelante o **Espacio** suben, atrás baja, **Z** apura y **V** suelta. Se dibujan en `scripts/presa_salidas.gd` y se sube con `scripts/nado_escalera.gd`; `_perf/nado_salidas.tscn` revisa que se pueda salir por todas. Un coche que cae al agua se hunde y se pierde, y quien iba dentro sale nadando. El helicóptero explota si se posa en el agua. El movimiento está en `scripts/nado.gd`; las ondas, la espuma y la vista bajo el agua, en `scripts/nado_agua.gd`; la arena, las algas y los peces que rodean a la cámara cerca del agua, en `scripts/nado_fondo.gd`; qué tan transparente es el agua, en `shaders/agua_clara.gdshaderinc`. `tools/bake_nado.gd` arma el crol, la postura del clavado y la subida por escalera. Las capturas se toman con `_perf/nado_vistas.tscn`, y `_perf/nado_prueba.tscn` suelta al jugador junto a las orillas y revisa que pueda salir.

Para que las dos islas no pesen al mismo tiempo, los coches y peatones a más de 650 y 450 m de la cámara se congelan hasta que te acercas. La isla solo aparece con `manzanas_por_lado=16`. Para quitarla, pon `isla=0` en la sección `[mapa]` de `ajustes.cfg`. El trazo está en `scripts/isla.gd`, y los edificios, los puentes y el mar en `scripts/isla_mundo.gd`. Las casas, hoteles, naves, torres y el observatorio se arman en `scripts/isla_taller.gd`, y las oficinas y bodegas de ladrillo con las piezas modulares en `scripts/isla_fachadas.gd`. Los conjuntos diseñados por zona están en `scripts/plata_distrito.gd` y `scripts/plata_costa.gd`. Comparten las piezas de `scripts/plata_obra.gd` y registran las interacciones en `scripts/plata.gd`. Las capturas se toman con `_perf/isla_shots.tscn` (la serie `juego` va a la altura de la cámara del coche) y las pendientes se revisan con `_perf/isla_pendientes.tscn`.

`_perf/isla_barrido.tscn` revisa sin ventana las piezas que registra `isla_mundo.gd`, sin incluir los conjuntos de `plata_obra.gd`. El barrido cuenta los edificios, objetos, árboles o escalinatas que pisan una calzada, los puntos del perímetro de cada edificio donde la geometría queda más de 15 cm arriba del terreno y cuántas copias hay de cada modelo.

`_perf/barrido.tscn` revisa las dos islas con lo que quedó en la escena, sin importar qué script lo puso. Lanza rayos sobre cada carril de cada calle cada 2 m y anota lo sólido a más de 30 cm del asfalto. Busca piezas de MultiMesh cuya planta cae en el arroyo y vértices de cualquier malla entre 35 cm y 2 m sobre él. Mide el hueco bajo el pie de cada pieza y anota los de más de 35 cm. Al final cuenta las copias de cada modelo en cada isla y su distancia mínima. Necesita el renderizador de verdad, porque sin ventana las posiciones de los MultiMesh salen vacías:

```
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x360 res://_perf/barrido.tscn
```

`KitBatch.settle` baja un arbusto, seto, roca o puesto en una ladera hasta que ninguna orilla de su pie quede en el aire, y los letreros, puestos, carretas y pretiles se recorren o se quitan cuando pisarían el arroyo.

## Isla Amurallada

Está al oriente de Isla Plata y es la isla más grande del juego: 11.4 km² de tierra, contra 2.29 km² de Puerto Cobre con su lago. Isla Plata queda como estaba. Se llega por el Puente Real, un viaducto de ocho arcos de 340 m que da directo a la puerta poniente.

Tres muros grises la dividen en anillos. Los tres son más altos que la presa, que mide 261 m:

| Muro | Alto | Qué encierra |
|---|---|---|
| Muro de la Ribera | 300 m | Campos, granjas y cuatro pueblos |
| Muro de los Campos | 330 m | Los Relojes, La Fundición, El Zoco y Los Canales |
| Muro Real | 360 m | Paseo del Cobre y Las Quintas, con el palacio a 41 m sobre el mar |

Cada muro tiene cuatro puertas, una por rumbo, y cuatro calzadas las cruzan hasta el centro. Cada calzada se endereza antes de la puerta para pasar por en medio del hueco. Arriba corre una calle de 27 m de ancho que da la vuelta completa. Se sube en coche por un elevador que hay junto a cada puerta, por dentro.

De lejos cada tramo de muro es una silueta ligera. A menos de 520 m se carga el tramo completo, con su choque, y se suelta al pasar de 680 m. Una lámina invisible dentro del muro evita dibujar lo que queda detrás.

La costa, el relieve, las calles y los nombres están en `scripts/gran_plata.gd`; el suelo, los árboles y el tráfico, en `scripts/gran_plata_mundo.gd`; el puente, en `scripts/gran_plata_puente.gd`. La forma de los muros está en `scripts/muralla.gd` y su carga en `scripts/muralla_mundo.gd`. En `[mapa]` de `ajustes.cfg`, `muralla=false` quita los muros y `gran_plata=false` quita la isla.

`_perf/superficies.tscn` mide los km² de cada isla, `_perf/gran_plata_calles.tscn` revisa pendientes y cruces de las calles nuevas y `_perf/mapa_foto.tscn` guarda una captura del mapa de pausa. El diseño de referencia de la muralla es `tools/muro_redondeado.py`, para Blender.

### La ciudad

| Distrito | Cómo es |
|---|---|
| Los Relojes | Callejones torcidos de casas de madera y la torre de los cuatro relojes |
| La Fundición | Bodegas de ladrillo, chimeneas y vías viejas |
| El Zoco | Pasajes con lonas, puestos y el mercado de la cúpula |
| Los Canales | Agua en lugar de calles, puentes y casas flotantes. Se puede nadar y salir por la orilla |
| Paseo del Cobre | Avenidas arboladas, teatro, casino y un parque con lago |
| Las Quintas | El palacio y casonas con jardín |
| La Caleta | Pueblo de pescadores en terrazas, afuera de la muralla |
| Pueblos de los Campos | El Roble Viejo, Peña Gris, Calicanto y Vuelta del Viento |

Cada distrito tiene sus modelos en `tools/ciudad/<id>.py` (Blender), que arma `assets/ciudad/<id>.bin`; su acomodo en `scripts/distritos/<id>.gd` y sus calles y terreno en `scripts/distritos/<id>_trazo.gd`. `scripts/ciudad_obra.gd` trae lo que usan todos para poner casas sin que choquen, tapen una calle o se repitan cerca, y `scripts/ciudad_mundo.gd` las carga por cercanía. Cómo hacer uno nuevo está en `tools/ciudad/GUIA.md`. `ciudad=false` en `[mapa]` de `ajustes.cfg` quita los distritos.

Cada distrito tiene su gente y sus coches: El Zoco es el más lleno, con clientes en los puestos; en el Paseo hay limusinas y deportivos, en La Fundición obreros y camiones, y en Las Quintas y los pueblos poca gente. Unos caminan y otros platican en rueda, compran, se sientan en las bancas o bailan en las plazas. Si los asustas corren y ya no regresan a su lugar. En Puerto Cobre, Isla Plata, Isla Brasa e Isla Cardenillo pasa lo mismo: `scripts/islas_vida.gd` reparte la gente y los estacionados por banquetas, plazas, playas, puestos y bancas, según la tabla `CARACTER` y el barrio de `BARRIOS`. Una banca nueva se llena sola si quien la dibuja llama a `Asientos.banca()` (`scripts/asientos.gd`), con el frente hacia +Z. El carácter de cada distrito está en la tabla `CARACTER` de `scripts/ciudad_vida.gd`, que reparte los lugares al acomodar las casas, y `scripts/ciudad_gente.gd` crea a los que quedan cerca de la cámara y quita a los que dejas atrás. Los coches que circulan están en `TRANSITO`, en `scripts/gran_plata.gd`. `gente_ciudad` y `estacionados_ciudad`, en `[mapa]`, suben o bajan la cantidad.

Los arbustos y las copas salen de `kit.follaje()`: bolas con bultos suaves, y `shaders/ciudad.gdshader` les cala la orilla para que no se vean lisas.

El acomodo se guarda en la carpeta de datos del juego la primera vez, que por eso tarda más en cargar, y se rehace solo si cambia un distrito.

`_perf/distrito.tscn` con `--choques` pasa un coche fantasma por todas las calles y los elevadores buscando estorbos. `_perf/ciudad_viva.tscn` prueba el juego completo: `--maneja` recorre calles en coche, `--nada` revisa que se salga del agua, `--trafico` que nadie se atore, `--tirones` compara los cuadros más lentos con la gente y sin ella y `--fotos=` mide cuadros y guarda capturas. `_perf/distrito.tscn -- --distrito=todos --retratos --out=carpeta` retrata a la gente de cada distrito sin cargar el juego entero. `_perf/heli_muros.tscn` cruza los tres muros en helicóptero y sube a la policía a lo alto de la Torre Cobre, y `_perf/heli_luz.tscn` revisa que su reflector no pase por techos ni muros. Hay capturas en `docs/capturas/ciudad`.

## Isla Brasa

Isla Brasa está al sur de Puerto Cobre, separada de la ciudad y de Isla Plata. Mide 1.33 km², 4.4 veces la parte antigua de Isla Plata (0.30 km²). Al centro está el Volcán Tizón, con el filo a unos 183 m sobre el mar, y adentro del cráter hay un pueblo, La Caldera. Se construye con basalto, tezontle, concreto aparente, acero corten y cal, y ningún edificio sale del catálogo de las otras dos islas. Las casas son fachadas. Puedes recorrer a pie los portales de los talleres y cruzar la bodega entre las barricas.

Se llega por el Puente del Tizón, un viaducto de basalto de 208 m con seis arcos y un portal con braseros a la mitad. Sale de la avenida x = 260 de la calle del borde sur y desemboca en Puerto Ceniza. De ahí salen la Carretera de la Costa (3.9 km, vuelta completa) y, unos 70 m al oriente, el Camino al Cráter.

| Lugar | Dónde | Qué buscar |
| --- | --- | --- |
| La Caldera | Adentro del cráter, por el Túnel del Tizón (110 m) | La torre del Crisol, de 67 m, parada sobre la poza de lava; un anillo de casas torre de hasta diez pisos con siete casas puente encima de la ronda; dos caídas de lava a los lados de la fundición La Fragua; barrios escalonados en la pared y el campanario del reloj; Hotel Caldera, Museo del Fuego, Mercado del Azufre, teatro y Café Burbuja. |
| Filo del Tizón | Camino que sigue subiendo desde la entrada del túnel | Observatorio vulcanológico volado sobre el cráter, tres miradores y el puente del elevador. |
| Puerto Ceniza | Al llegar por la calzada | Casas de seis tipos, plaza con lonja de velas de concreto, muelle, capilla de San Lorenzo y gasolinera Tizón. |
| Los Alfareros | Norte, cerca de Puerto Ceniza | Talleres de barro bajo pérgolas, hornos de tezontle y gorditas en el Comal de Lupe. |
| Viña del Sol | Oriente | Bodega de tres bóvedas, parras, barricas y jugo de uva con queso en El Lagar. |
| Las Salinas | Sur | Estanques rosados y turquesa, montones de sal y tostadas de pulpo al pie del tanque elevado. |
| Las Cometas | Poniente | Escuela de papalotes, velas de colores y pan de elote en Viento Sur. |
| Los Hervideros | Primer tramo del Camino al Cráter | Planta geotérmica con torres de enfriamiento, tubería y cuatro pozos de vapor en la subida. |
| Beneficio La Ceniza | Final del Camino de los Cafetales | Casa de portales, patios de secado, tostador y cafetos en los bancales. |
| Ermita de la Ceniza | Camino al Cráter, a un tercio de la subida | Capilla blanca que la lava rodeó en 1843, atrio con papel picado, veladoras y vista a la costa. |
| Tizón Viejo | Donde el Camino al Cráter cruza la colada | Pueblo sepultado: la torre ladeada de la parroquia, la portada hundida hasta media puerta y casas sin techo entre la lava. |
| Cantera El Rojo | Del lado del cerro, pasando La Azufrera | Gradas de tezontle, grúa de madera, sierra de disco y montones de grava. |
| El Respiro | 100 m antes del Túnel del Tizón | Atole de guayaba, mesas con sombrilla y terraza volada con catalejos. |
| La Azufrera | En El Cerrito, junto al Camino al Cráter | Mina abandonada con castillete, banda, vagonetas y montones de azufre. |
| Termas de Basalto | Cala del poniente | Rotonda con óculo, cuatro albercas con vapor, vestidores y escollera. |
| Faro del Malpaís y Las Burbujas | Punta de lava del oriente | Torre torcida de 30 m y casas de cáscara con ventanas redondas. |

Del lado contrario al puente están estos lugares:

| Lugar | Dónde | Qué buscar |
| --- | --- | --- |
| La Caleta | Sur, en los dos lados de la costera | Pueblo en tres niveles: malecón con playa de arena negra, plaza con kiosco, seis escalinatas de colores, el templo de Santa Lumbre y un muelle de 96 m con La Langosta en la punta. |
| Río de lava y Boca del Tizón | Suroeste | Sale de una gruta en la ladera, pasa debajo de la costera y llega al mar entre columnas de vapor. Quema a quien lo pisa. El mirador tiene una plataforma volada. |
| Camino del Sur | De la calle alta de La Caleta al Filo del Tizón | 600 m con cuatro curvas de horquilla. |
| Autódromo del Malpaís | Sureste | Pista de 580 m con gradas, pits y carrera propia de dos vueltas. |
| Tubo del Malpaís | De la costera del oriente al Camino al Cráter | Cueva de lava por donde cabe el coche, con grietas encendidas y derrumbes por donde entra la luz. |
| Parque Eólico Barlovento | Llano del oriente, entre la costera y el Tubo del Malpaís | Hileras de aerogeneradores de 64 m en la ladera y otras tres en Punta Barlovento, el cabo del oriente, que recorre el Camino de la Punta; subestación, casa de control y un aspa en exhibición. En ese tramo de la costera no hay casas. |
| Base Cuervo | Noroeste | Pista corta, círculo para helicóptero, hangar, torre y un búnker con rifle, escopeta, munición, blindaje y vida. |
| Parajes chicos | Por la costera del sur | Carguero encallado, Las Pozas, Panteón del Mar, campamento de surfistas, un fortín en ruinas y una milpa. |

Los desvíos de los cuatro barrios vuelven a la costera. También puedes dejar el coche y seguir los andadores hasta las plazas. En el mapa de pausa, mueve la rueda sobre la lista de lugares y haz clic en un nombre para centrarlo.

A pie, usa **S o triángulo** sobre un aro turquesa. La comida recupera vida. También hay ceviche en la lonja de Puerto Ceniza y café de olla en el Café Burbuja. El elevador comunica La Caldera con el puente del Filo del Tizón. Durante una persecución se cierra el acceso de subida.

Al salir del túnel hacia **La Caldera**, sigue la cenefa de cobre que cruza el sol de mosaico. Pasa por el letrero de **El Crisol** y sube las escaleras. En la pasarela acciona la palanca con **S o triángulo**: el crisol se voltea hacia ti, el cobre cae enfrente y la cámara sube a verlo. Si la jalas mientras se endereza, vierte otra vez. Cuando no hay nadie en la consola también vierte solo, cada dos minutos y medio. En la explanada hay un tianguis y un carrito de nieves de garrafa.

Desde la ronda de La Caldera, entra por los callejones entre los portales y las casas cueva. Las escalinatas de Los Telares y El Azahar llevan a las terrazas con ropa tendida y jardineras. Bajo el campanario, la escalinata del Reloj sube hasta la primera calle. Sigue por las otras dos escaleras para llegar a **Pan de Nube** y comprar una concha de nata. Del lado del hotel están La Forja y Las Huertas. En los patios del fondo del cráter hay un taller de cobre y una cocina de tamales.

En la costa del poniente giran seis aerogeneradores y en el llano del oriente hay viñas en zocos, hoyos de ceniza con media barda de piedra seca. La vegetación es de dragos, tabaibas, agaves y nopales. Las orillas con barranco llevan piedras encaladas, sin colisión.

El Camino al Cráter cambia conforme sube: el pasto se seca, aparecen el pedregal y los manchones de ceniza negra, y arriba queda la escoria roja con tajinastes. Lo cruzan nueve coladas viejas (`Volcan.COLADAS_VIEJAS`), que cambian el color del suelo y lo que crece encima sin mover el relieve. Junto al camino hay muros de piedra seca, fumarolas, derrumbes y una línea de postes que lleva la luz de Los Hervideros a La Caldera. Los últimos 250 m tienen faroles. Las piedras encaladas de la orilla y las peñas de más de medio metro detienen a un coche; las más chicas se pisan.

El tráfico recorre la costa en los dos sentidos, entra en los barrios, sube de la costa a La Caldera y recorre el Camino de los Cafetales. Quien cae a la poza de lava se quema, también en coche. Con **F6** se encienden las ventanas, los focos y los faroles. El helicóptero sube 90 m más sobre esta isla, para librar el filo y bajar al cráter. La isla no hornea malla de navegación, así que los agentes a pie usan ahí el desvío simple.

Las carreteras se trazan con una pendiente objetivo de hasta 9.5 %. Puede haber tramos más empinados en las conexiones con otras calles. El Túnel del Tizón se excava en la cuadrícula de colisión, y la malla visible y una tapa con colisión conservan el cerro encima; el anillo del cráter pasa por ahí. `CityGrid.surface_y` decide si un coche va por la tapa o por el túnel.

El suelo va en sectores de 128 m con tres niveles de detalle: celdas de 2 m hasta 300 m de la cámara, de 4 m hasta 720 m y de 8 m más lejos.

La isla solo aparece con Isla Plata activa. Para quitarla, pon `volcan=0` en la sección `[mapa]` de `ajustes.cfg`.

El suelo, la colisión y las calles de la isla se cargan al arrancar. Los edificios, la vegetación, el tráfico y la gente se arman en segundo plano durante los primeros 10 segundos de juego: un hilo calcula las mallas y el hilo principal las agrega de a poco, más rápido si ya estás a menos de 500 m. Con `brasa_en_segundo_plano=false` en `[mapa]` todo queda listo durante la carga.

| Archivo | Contenido |
| --- | --- |
| `scripts/volcan.gd` | Relieve, carreteras, túnel y explanadas de cada paraje |
| `scripts/volcan_mundo.gd`, `shaders/volcan_terreno.gdshader` | Malla, colisión y suelo |
| `scripts/brasa.gd` | Reparte casas, vegetación, faroles, tráfico, peatones, vapor y lava |
| `scripts/brasa_caldera.gd` | La torre del Crisol, la pasarela, La Fragua, el hotel, el túnel y el filo |
| `scripts/brasa_anillo.gd`, `shaders/brasa_cascada.gdshader` | Casas torre, casas puente, tianguis y caídas de lava de La Caldera |
| `scripts/brasa_laderas.gd` | Calles en terrazas, escalinatas, casas de la pared y campanario |
| `scripts/brasa_puente.gd` | El Puente del Tizón. Su perfil está en `Volcan.puente_y` |
| `scripts/brasa_subida.gd` | Muros, postes, fumarolas y los cuatro parajes del Camino al Cráter |
| `scripts/brasa_crisol.gd`, `shaders/brasa_colada.gdshader` | Mecanismo del crisol, caída del metal y chispas |
| `scripts/brasa_costa.gd` | Los parajes de afuera |
| `scripts/brasa_sur.gd` | La Caleta, el río de lava, el Autódromo, el Tubo, la Base Cuervo y los parajes del sur. Las calles están en `Volcan._lado_sur` |
| `scripts/brasa_barrios.gd` | Plazas, andadores, paradas de carretera y puntos de interacción |
| `scripts/brasa_casas.gd` | Los seis tipos de casa y las casas cueva |
| `scripts/brasa_taller.gd` | Materiales y piezas: bóvedas, cascarones, tubos, arcos y vanos |

`_perf/volcan_pendientes.tscn` revisa sin ventana el tamaño, las pendientes, el ladeo y las curvas. Las capturas se toman con `_perf/isla_shots.tscn -- --set=volcan_juego` (a la altura de la cámara del coche) o `--set=volcan_aereo --sin_niebla`. `--set=volcan_subida` recorre el Camino al Cráter, sus parajes y el filo, y `--set=volcan_dentro`, La Caldera. `--set=volcan_sur` cubre el lado contrario al puente.

## Isla Cardenillo

Isla Cardenillo es un islote de 320 m al sureste, entre Playa Bruma e Isla Brasa. El tema es el agua: nace en un aljibe en la parte alta, baja por una escalera de piedra, cae en el patio y sigue por una acequia hasta el órgano. No tiene casas ni tiendas.

Se llega por la Calzada del Aro, que sale del circuito costero de Isla Plata detrás de Playa Bruma. Mide 390 m y a media calzada atraviesa El Aro, un anillo de cobre de unos 44 m. También puedes cruzarlo en helicóptero.

| Lugar | Qué buscar |
| --- | --- |
| Patio de los Ausentes | Memorial a los marineros perdidos, de 72 m de ancho. Entra por el norte, baja por la rampa en espiral y camina junto al agua hasta las piedras de paso. La poza es baja: tiene escalones por todo el borde y se puede cruzar a pie. Se derrama al tajo por una escalera. Con **S o triángulo** sobre el aro turquesa tocas la campana. |
| Órgano de Mar | Escalinata en la orilla poniente con 61 tubos de cobre. Cada tramo tiene su acorde, así que el sonido cambia al caminar de un lado al otro. Los escalones se suben caminando y siguen bajo el agua hasta el lecho. |
| El Cenote | Hoyo de roca con agua de mar, árboles alrededor y una plataforma de madera. |
| El Tajo | Corte por donde el mar entra al patio. Lo cruza un puente de madera. |
| Laguna y pozas de marea | La laguna del sur se derrama por un arroyo hasta las pozas de la costa. |
| Muelle | Cinco lanchas de madera en la caleta del noroeste. |

Si te hundes en el cenote o en el tajo, sales a la orilla. En mar abierto se nada como en las otras islas. Los caminos son de tierra y caben los coches; la acequia y el arroyo pasan por debajo. Con **F6** se encienden los nichos, los tubos, los escalones y El Aro. El helipuerto está en la orilla oriente.

Para quitar la isla, pon `cardenillo=0` en la sección `[mapa]` de `ajustes.cfg`. Solo aparece con Isla Plata activa.

| Archivo | Contenido |
| --- | --- |
| `scripts/cardenillo.gd` | Altura del suelo, calzada, caminos, nombres y lugares del mapa |
| `scripts/cardenillo_mundo.gd` | Malla, colisión, materiales, vegetación, sonido y gente |
| `shaders/cardenillo_*.gdshader` | Suelo, cascada y agua dulce |
| `tools/build_cardenillo.py` | Relieve y modelos; escribe en `assets/isla_cardenillo/` |
| `tools/build_cardenillo_natural.py`, `tools/fetch_cardenillo.py` | Árboles, rocas y texturas a partir de Poly Haven |

Lo que se pisa (calzada, escalones, puente, muelle) lleva su propia colisión lisa en `solidos.glb`, que no se dibuja: con los cantos de las tablas o las rayas del carril los coches se frenaban en seco.

El relieve viene ya calculado del mismo programa que modela el patio, el cenote y los muros. Si cambias uno, vuelve a correr `tools/build_cardenillo.py` completo para que sigan calzando. Las capturas se toman con `_perf/isla_shots.tscn -- --set=cardenillo`.

## Controles

Empiezas con los **puños** seleccionados. Mantén **Z + una flecha** para correr y pulsa **X** sin soltar las otras dos teclas para golpear en carrera. Mantén X para encadenar golpes. Con **F** puedes golpear aunque lleves un arma y volver a usarla al terminar el movimiento.

Distribución copiada del teclado de PPSSPP de esta computadora, con las acciones de **Liberty City Stories, Control Setup 1**
La fuente es `C:/Users/luise/OneDrive/Documentos/juego/memstick/PSP/SYSTEM/controls.ini`, consultada el 12 de diciembre de 2026
La traducción está en `scripts/controles.gd`; cambiar PPSSPP después requiere actualizar esa tabla

| Tecla | Botón PSP | A pie | En el coche |
| --- | --- | --- | --- |
| Flechas | Stick analógico | Mover respecto a la cámara | Dirigir con izquierda / derecha |
| Shift derecho + flechas | Limitador del stick | Caminar despacio | Girar menos |
| Z | Cruz | Mantener para correr o pulsar varias veces para ahorrar energía | Acelerar |
| A | Cuadrado | Saltar | Frenar y entrar en reversa |
| S | Triángulo | Subir o detener un coche del tráfico desde un costado | Bajar en parado o saltar en marcha (rueda al caer) |
| X | Círculo | Disparar o golpear | Disparar desde el coche |
| F o pulsar stick derecho | Atajo adicional | Golpe rápido | — |
| W mantenida | R | Fijar un objetivo visible | Freno de mano |
| A / Z al apuntar con arma | Cuadrado / cruz | Acercar o alejar la vista | — |
| Q + flechas | L + stick | Mover la cámara sin caminar | Mover la cámara sin dirigir |
| Toque de Q | L | Centrar detrás del personaje | Centrar detrás del coche |
| Num 4 / Num 6 | Cruceta izquierda / derecha | Cambiar arma o, con W, cambiar objetivo | Estación anterior / siguiente |
| Num 8 | Cruceta arriba | — | Iniciar o cancelar una entrega, un turno de taxi en el Taxi Cobre o el vigilante en una patrulla |
| W + Num 2 | R + cruceta abajo | Alternar apuntado libre mientras mantienes W | — |
| Num 2 | Cruceta abajo | — | Claxon o alternar la sirena de una patrulla |
| C | Select | Alternar tres distancias de cámara | Alternar tres distancias de cámara |
| Espacio | Start | Pausa | Pausa |

El stick izquierdo y los botones de un mando reconocido por Godot usan los equivalentes de PSP: botón inferior para cruz, derecho para círculo, izquierdo para cuadrado, superior para triángulo, LB para L y RB para R
No se han copiado los atajos del emulador para acelerar la emulación, rebobinar o disparo rápido

**Radio**. Usa Num 4 o Num 6 para recorrer Brisa 91.3, Neón 104.7 y el silencio. La radio empieza apagada. Cada estación tiene un instrumental original en bucle. Se recuerda la selección al cambiar de coche durante la partida.

**Entregas**. Pulsa Num 8 en cualquier coche. La ruta 1 tiene tres paradas repartidas por la ciudad, junto a la banqueta a media cuadra. Empiezas con el tiempo para llegar a la primera y cada paquete entregado suma el tiempo del siguiente tramo. Entra a 7 km/h o menos para entregar cada paquete. Al terminar se repara tu coche y Num 8 empieza la ruta siguiente, con una parada más y algo menos de margen (hasta ocho paradas). Si se acaba el tiempo, cancelas o te bajas, vuelves a la ruta 1. El mejor nivel completado se guarda en `user://puerto_cobre_record.cfg`.

**Terreno jugable**. Desde el inicio, toma la avenida central hacia el norte, en dirección a la Torre Cobre. En las primeras dos cuadras después del cruce subes 14 m. Tras la cima, la calle baja durante tres cuadras. Al sur, pasado el mercado, la subida a Barrio Cobre gana 20 m en tres cuadras. Hacia el poniente, La Loma alcanza 40 m sobre el nivel del Malecón. Todas estas calles quedan dentro del muro.

La parroquia, el zócalo y el mercado comparten una explanada a 12 m sobre el Malecón. El asfalto y su colisión usan la misma cuadrícula de alturas de 2 m. El mobiliario se carga por sectores desde el centro hacia las orillas.

**Helicóptero**. El Helicóptero Cobre espera en el helipuerto de la franja sur, marcado en el radar y en el mapa con una H amarilla. Pulsa S junto a él para subir y espera a que arranque el rotor. Z sube, A baja, flecha arriba o abajo avanza o retrocede, izquierda o derecha gira y con W mantenida se desplaza de lado. Avanza a 62 m/s, sube a 15 y baja a 26, y frena solo antes de tocar el piso o una azotea. Se ajusta en `[helicoptero_cobre]` de `ajustes.cfg`. Puedes posarte en azoteas. Pulsa S ya en el suelo para bajar. Un choque fuerte o posarse en el mar lo hace explotar; vuelve a su helipuerto a los 20 segundos. Desde el helicóptero no se dispara. Sube hasta 850 m (`techo`), suficiente para pasar sobre los tres muros de la Isla Amurallada y rebasar la punta de la Torre Cobre.

Atajos adicionales: ratón para mirar, clic izquierdo para disparar, clic derecho para apuntar libremente, rueda para cambiar arma, 1–5 para elegir arma, V para agacharte a pie o bucear al nadar (stick izquierdo hundido en el control) y para mirar atrás al conducir, R para recuperar, + / - para estrellas, F3 para FPS, F4 para gráficos y F6 para alternar la noche con Isla Plata activa
Esc y P también abren la pausa; Z o Enter confirman los botones del menú

R queda bloqueada mientras tengas estrellas, una entrega o un turno de taxi activo

**R** recupera al personaje o al coche dentro de la partida actual
**Ver mapa** en el menú de pausa muestra la ciudad completa, el estrecho e Isla Plata con los barrios, tu posición y los puntos del radar; el mismo botón regresa a los controles.

**Reiniciar partida** en el menú de pausa vuelve a cargar la ciudad con la misma semilla
Esta opción restaura los vehículos retirados, los peatones y los objetos recogidos, y cancela cualquier reaparición pendiente

## Armas y combate

Pulsa **1** para seleccionar los puños y **2** para sacar la pistola con 72 balas iniciales
Mantén X o el clic izquierdo para disparar cada arma a su cadencia; los puños también repiten golpes
La escopeta dispara ocho perdigones con dispersión y tiene un alcance de 24 metros
Con los puños, W permite fijar a una persona hasta a 5 metros. El golpe solo conecta dentro del alcance de `punos_alcance` (1.6 m por defecto) cuando se extiende el brazo. Sin W, el golpe sigue la dirección del personaje. Puedes seguir corriendo o saltar con A.
Los agentes tienen vida según su tipo, los peatones mueren con una bala y los coches reciben daño de los disparos
Los helicópteros tienen 600 de vida, caen girando con humo y explotan al tocar el suelo o un edificio

Al mantener W se fija un objetivo visible frente a la cámara; el objetivo se conserva hasta soltar W, perder la línea de tiro o salir de alcance
La cámara y el personaje siguen al objetivo, y Num 4 / 6 cambian entre los objetivos visibles
El indicador cambia a un círculo verde al fijarlo
Con un arma y sin W se conserva la asistencia de disparo dentro de 35 metros y un cono de 50 grados
La búsqueda prioriza agentes, helicópteros, patrullas y peatones; las balas comprueban los obstáculos mediante rayos
Con W + Num 2 alternas el apuntado libre hasta soltar W; Q permite ajustar la mira con las flechas
El clic derecho también activa el apuntado libre sobre el hombro con mira central
Al apuntar con un arma, el personaje se desplaza más despacio. A acerca la vista y Z la aleja. Al soltar la mira se restablece el zoom
Desde un coche se busca un objetivo visible en todas direcciones hasta 40 metros
Si tienes puños, escopeta o rifle seleccionados, desde el coche se usa la pistola y su munición

Recoge subfusiles, escopetas, rifles y cajas de munición en las banquetas y parques
Hay un subfusil en la banqueta a cinco metros del inicio, en dirección al cruce
Las armas aparecen en morado en el radar y la munición en amarillo
Si llevas los puños seleccionados, las armas nuevas se guardan en el inventario. Si ya llevas un arma en la mano, se equipa la nueva. Recoger una repetida suma balas hasta su límite
Las cajas dan munición a la pistola y al arma seleccionada, y los objetos reaparecen después del tiempo configurado
Al morir, ser arrestado o reiniciar desde el menú conservas puños y recuperas la pistola con su munición inicial

## Policía

Atropellar peatones o policías, chocar patrullas, robarlas, destruirlas, herir o matar agentes, golpear o matar peatones y derribar helicópteros suma puntos de búsqueda, y los puntos dan estrellas
Disparar sin estrellas con un policía a menos de 40 metros también suma puntos, con un límite de una vez cada cuatro segundos
Sin estrellas dos patrullas hacen ronda por la ciudad y salen en el radar como puntos azules fijos
Sin estrellas, ningún delito cuenta si no lo ve una patrulla, un agente o un helicóptero, ya sea el lugar o a ti en ese momento. Los civiles no te ponen estrellas. Los delitos contra la propia policía (herir o atropellar agentes, chocar, robar o destruir patrullas, derribar helicópteros, disparar cerca de un policía) cuentan siempre. Con estrellas, todo suma. Se apaga con `solo_con_testigos=false`
Si una patrulla te embiste, el choque no cuenta como delito tuyo
Con + y - puedes poner las estrellas que quieras para practicar escapes

- Las patrullas llegan por las calles fuera de la vista de la cámara y te persiguen siguiendo la cuadrícula
- Si estás a pie o casi detenido en el coche, las patrullas cercanas pueden desplegar agentes
- Con una y dos estrellas solo intentan arrestarte; desde tres disparan
- Desde cuatro estrellas llega el SWAT en camionetas oscuras y con seis el ejército en camionetas verdes
- No hay tanques
- Los helicópteros llegan desde cuatro estrellas, vuelan en círculos sobre ti, te iluminan y disparan desde cinco
- Si nadie te ve por menos de un segundo (doblaste una esquina, te metiste entre edificios) la policía y el helicóptero van a buscarte donde te vieron por última vez, suponiendo que seguiste derecho unos segundos. Si en ese rato no te vuelven a ver, pierdes las estrellas. En el HUD las estrellas parpadean mientras no te ven
- El helicóptero vuela a 30 m/s como mucho y solo te ve a 75 m en horizontal con línea libre, así que en recta un coche rápido lo deja atrás
- Sin estrellas, una falta menor sola ya no da estrella: hacen falta 2 puntos para la primera, y los puntos sueltos se olvidan a razón de uno cada 20 segundos
- Si un agente te alcanza y permaneces casi quieto, aparece el porcentaje de arresto. Dentro del coche el arresto tarda el doble. Alejarte reduce el porcentaje. Tras un arresto o al perder toda la vida reapareces sin estrellas

Las balas que te dan mientras vas en coche dañan el coche. Con poca vida el coche echa humo y al llegar a cero explota y te saca
Hay botiquines y chalecos en banquetas y parques. Aparecen en el radar y reaparecen después de un rato

Los helicópteros orbitan a 45–70 metros, con una altura base de 20–26 metros y al menos cinco metros libres entre los patines y los techos
Llegan volando bajo y suben a 14 m/s (`subida`), así que en lo alto de una torre tardan en alcanzarte. No atraviesan muros ni edificios: los rodean o los pasan por arriba. Para verte también tienen que estar a menos de 75 m de tu altura
El reflector se corta en lo primero que toca, sea techo, muro o piso
Se demoran en el sector frontal de la cámara y alternan pasadas adelantadas cuando conduces rápido
Tienen cabina redondeada, vidrio azul, patines, franja y letreros POLICÍA, con rotores principal y de cola independientes
Las luces roja, verde y blanca parpadean; el reflector conserva su SpotLight3D y añade un cono aditivo y un círculo suave sobre el suelo, compatibles con GL Compatibility
La cámara a pie permite mirar hasta 0.6 radianes hacia arriba y comprueba el espacio disponible con un barrido esférico
A pie se camina a 5.8 m/s y se corre a 12.5 m/s (`velocidad_correr` en `ajustes.cfg`). Arriba de 8.2 m/s el trote cambia a carrera abierta, con el cuerpo inclinado hacia adelante y hacia adentro de las vueltas. Al subir a un coche el personaje abre la puerta del conductor, entra y la cierra; al bajar la abre desde el asiento, sale y la cierra. La puerta se recorta de la carrocería de cada modelo en `scripts/car_doors.gd` y tarda `segundos_abrir_puerta` en abrirse. Al manejar, el conductor se acomoda al techo de cada coche: `PlayerController.cabin` busca el techo sobre la cabeza y, si no cabe, recarga más el respaldo y baja la cadera sin pasar el piso de la cabina. `_perf/cabeza.tscn` mide la holgura entre la coronilla y el techo en los 8 modelos.

A pie la cámara se acomoda detrás del personaje al avanzar y gira más rápido al correr. Mantener una dirección lateral o diagonal conserva el rumbo mientras gira la cámara. Si caminas hacia la cámara no gira, y después de mover el ratón espera 1.4 segundos antes de volver a seguirte

## Ajustes

Todos los números de juego están en `ajustes.cfg`, en la raíz del proyecto. Cambia un valor, guarda y vuelve a abrir el juego

| Sección | Qué controla |
| --- | --- |
| `[jugador]` | Vida, blindaje, daño recibido, recuperación y resistencia al correr |
| `[sonido]` | Volumen general, radio, sirenas, motor, disparos, explosiones, helicópteros y golpes. De 0 a 1, con 0 para silenciar |
| `[coches]` | Vida de los coches, daño por choque y por balas, explosiones |
| `[busqueda]` | Puntos por delito, puntos por estrella, segundos para perder estrellas y para el arresto |
| `[policia]` | Patrullas por estrella, velocidad, agentes por patrulla y desde qué estrella llegan SWAT y ejército |
| `[disparos]` | Vida, daño, cadencia y precisión de policía, SWAT y ejército |
| `[armas]` | Daño, cadencia, alcance, dispersión, munición y apuntado automático del jugador |
| `[helicopteros]` | Vida, helicópteros por estrella, máximo, disparos, altura y radio de órbita |
| `[mapa]` | Tamaño de la ciudad, parques, tráfico, peatones, coches estacionados y objetos |

En `[armas]`, cada id (`punos`, `pistola`, `subfusil`, `escopeta`, `rifle`) tiene claves con prefijo, por ejemplo `pistola_danio`
Los sufijos son `danio` (por bala, perdigón o golpe), `cadencia` (segundos), `alcance` (metros), `dispersion` (radio en grados), `municion_inicial` y `municion_maxima`
`escopeta_perdigones` controla cuántos rayos salen por cartucho
`municion_infinita=false` controla el consumo y `apuntado_automatico=true` activa la asistencia a pie

Claves nuevas de `[busqueda]`: `puntos_herir_policia`, `puntos_matar_policia`, `puntos_matar_peaton`, `puntos_golpear_peaton`, `puntos_derribar_helicoptero` y `puntos_disparar_cerca_policia`
En `[disparos]`, `policia_vida`, `swat_vida` y `ejercito_vida` controlan la resistencia de los agentes
En `[helicopteros]`, `vida` controla su resistencia, `altura=20` la altura base (limitada a 20–26 m) y `radio_orbita=68` el radio base (limitado a 45–70 m)
Los helicópteros adicionales se separan hasta esos límites y los rayos sobre la capa 1 elevan el vuelo cuando hay edificios debajo
En `[mapa]`, `armas_en_mapa` es el total de armas y munición, incluido el subfusil inicial (12 por defecto)
Los valores ausentes usan `DEFAULTS` de `scripts/ajustes.gd`

Algunos ejemplos

- Recibir menos daño: baja `multiplicador_danio` en `[jugador]`
- Que los soldados peguen menos: baja `ejercito_danio` o `ejercito_precision` en `[disparos]`
- Que nunca llegue el ejército: `ejercito_desde=7`
- Más helicópteros: sube los valores de `por_estrellas` y `maximo` en `[helicopteros]`
- Ciudad más grande: sube `manzanas_por_lado`. Con 8 mide unos 420 metros por lado; arriba de 12 puede ir lento

## Editar el juego

Ejecuta `Editar.cmd` para abrir el proyecto en el editor de Godot

| Ruta | Contenido |
| --- | --- |
| `scenes/main.tscn` | Escena principal |
| `scenes/player.tscn` | Personaje con modelo animado |
| `scenes/car.tscn` | Coche con carrocería y ruedas separadas |
| `scenes/camera_rig.tscn` | Cámara en tercera persona y pivote lateral |
| `scripts/game.gd` | Interacción, pausa y recuperación |
| `scripts/controles.gd` | Teclas de PPSSPP y equivalentes de mando |
| `scripts/player.gd` | Movimiento y selección de animaciones |
| `scripts/punch_pose.gd` | Movimiento de torso y brazos que se combina con los pasos durante un golpe |
| `scripts/armory.gd` | Armería Cobre: puesto, tapetes de compra y precios |
| `scripts/vigilante.gd` | Misión de vigilante: sospechoso que huye, niveles, pago y récord |
| `scripts/street_race.gd` | Carrera contra reloj: salida, circuito, cronómetro y récord |
| `scripts/flota_marina.gd` | Amarres, veleros, lanchas, galeón y crucero de la dársena |
| `scripts/wallet.gd` | Dinero del jugador: cobros, pagos y guardado |
| `scripts/delivery.gd` | Rutas por niveles, cronómetro por tramo, marcas de entrega, récord y reparación al terminar |
| `scripts/taxi_job.gd` | Turno de taxi: pasajeros en la banqueta, destino, tarifa y propina |
| `scripts/street_props.gd` | Mobiliario de banqueta que se tumba |
| `scripts/weapons.gd` | Inventario, selección, munición, apuntado, rayos y combate desde coches |
| `scripts/weapon_arm_pose.gd` | Modificador de brazo y modelos de armas con cajas |
| `scripts/car.gd` | Conducción y animación de ruedas |
| `scripts/world.gd` | Calles, parques, tráfico, peatones y objetos |
| `scripts/stadium.gd` | Estadio Cobre, fachada y cubierta permanentes en el barrio, interior por sectores durante el vuelo |
| `scripts/monumentos.gd` | Ubicación de los monumentos y animación de la feria y la refinería |
| `scripts/escenario.gd` | Piezas de construcción y vehículos de exhibición compartidos |
| `scripts/puerto_industrial.gd` | Puente, Cristo, refinería, crucero y mina |
| `scripts/edificios_publicos.gd` | Palacio, hospital, terminal y panteón |
| `scripts/paseos.gd` | Feria, arena de lucha libre, motel y autocinema |
| `scripts/bahia.gd`, `scripts/teleferico.gd`, `scripts/cabinas.gd` | Casino, noria y teleférico con cabinas instanciadas |
| `scripts/galerias.gd` | Plaza comercial y estacionamiento de tres niveles |
| `scripts/city_grid.gd` | Cuadrícula de calles compartida por el mapa y la policía |
| `scripts/street_layouts.gd` | Calles de los cinco barrios con trazo propio, el cerro, la punta y el dren |
| `scripts/barrios_nuevos.gd` | Fachadas, plazas, mobiliario, puentes y mansiones de esos barrios |
| `scripts/lot_planner.gd` | Reparto de lotes a lo largo de las calles |
| `scripts/kit_batch.gd` | MultiMesh por sector, cajas de colisión y oclusores de los modelos de kit |
| `tools/bake_kits.gd` | Horneado de los kits CC0 de `art/kits/` en `assets/city/kits/kits.res` |
| `scripts/wanted_system.gd` | Estrellas, aparición de policía, vista, disparos y arresto |
| `scripts/police_officer.gd` | Agentes a pie |
| `scripts/police_heli.gd` | Helicópteros |
| `scripts/police_heli_model.gd` | Modelo procedural del helicóptero mientras no exista su GLB |
| `shaders/heli_ground_light.gdshader` | Círculo aditivo del reflector sobre el suelo |
| `scripts/ajustes.gd` | Lectura de `ajustes.cfg` |
| `scripts/sonidos.gd` | Efectos de `assets/sonidos/` con varias tomas de cada uno, loops 3D y reproductores reutilizables. Si falta un archivo, sintetiza uno sencillo |
| `ajustes.cfg` | Números de juego editables |
| `assets/models/` | Modelos GLB usados por Godot |
| `art/puerto_cobre.blend` | Escena editable en Blender |
| `art/cobre_gt.blend` | Carrocería propia del Cobre GT |
| `art/luis.blend` | Personaje con ropa y accesorios modelados |
| `tools/build_models.py` | Generador de modelos, exportaciones y vistas de Blender |
| `tools/build_helicopter.py` | Generador independiente del helicóptero policial |
| `tools/build_radio.py` | Generador de las dos pistas WAV de radio con Python y NumPy |

## Modelar en Blender

Ejecuta `Modelar.cmd` para abrir el personaje y el coche en Blender 5.3.1
La copia portable de Blender está en `%LOCALAPPDATA%\Programs\Blender\blender-5.3.1-windows-x64`

La escena usa metros y contiene ambos modelos con las escalas del juego
Los modelos se exportan en metros y orientados hacia el eje -Z de Godot
Las escenas de Godot instancian estos modelos sin escalas adicionales
Conserva el esqueleto y las animaciones del personaje al editarlo
Las ruedas del coche son objetos separados
Exporta los modelos terminados como GLB a `assets/models/` para utilizarlos en Godot
Conserva los nombres y la jerarquía de las piezas al reemplazar los archivos

Ejecuta `Modelar.cmd /generar` para reconstruir los modelos, las escenas editables y sus vistas con Blender
El generador reemplaza los archivos de `art/` y las exportaciones `assets/models/cobre_gt.glb`, `assets/models/luis.glb` y `assets/models/police_heli.glb`
Las modificaciones manuales de esos archivos deben incorporarse al generador antes de reconstruirlos
La referencia animada del personaje se conserva en `art/reference/man_base.glb`

La carrocería y las ruedas del Cobre GT se construyen con mallas, modificadores y materiales de Blender
Esos dos modelos ya no salen en el juego. `luis.glb` se conserva porque es el esqueleto para el que se hacen los clips

### Gente y coches

| Comando | Qué hace |
| --- | --- |
| `python tools/arma_gente.py CARPETA [nombre]` | Viste los huesos de `luis.glb` con los cuerpos de Rocketbox y escribe `assets/gente/` |
| `godot --headless --path . -s tools/bake_cuerpos.gd` | Ajusta los clips de `ual_luis.res` a esos cuerpos: `ual_hombre.res` y `ual_mujer.res` |
| `blender --background --factory-startup --python tools/arma_coches.py -- CARPETA [coche]` | Prepara los coches de vinish.dev y escribe `assets/vehicles/coches/` |
| `python tools/fichas_coches.py` | Escribe `assets/vehicles/*.tres`: medidas, conducción, pinturas y variantes |

`CARPETA` es la de las descargas originales, fuera del repositorio.
Los clips nuevos del jugador se hacen para `luis.glb`, como siempre. `scripts/cuerpo.gd` los pasa al cuerpo del jugador al cargar: los giros quedan iguales y se recalculan la cadera y los pies.
Un script que pide `blue-sedan-car`, `brown-hatchback-car` o `compact-cargo-van` recibe ese modelo o una de sus variantes, según dónde aparezca el coche. Los más largos solo circulan.
`_perf/gente_vista.tscn`, `_perf/coches_vista.tscn` y `_perf/calle_vista.tscn` sacan fotos con `-- --salida=CARPETA`.

Para generar únicamente el helicóptero, ejecuta `Modelar.cmd /helicoptero` o:

```powershell
& "$env:LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" --background --factory-startup --python tools/build_helicopter.py
```

Este script guarda `art/police_heli.blend` y exporta `assets/models/police_heli.glb`, con cuerpo de unos 10 m de largo y rotor de 10 m
Los objetos `MainRotor` y `TailRotor` tienen el pivote en su eje; Godot los gira alrededor de Y y X respectivamente
El juego carga el GLB cuando existe y usa `scripts/police_heli_model.gd` en caso contrario
En esta entrega el sandbox denegó ejecutar Blender, así que se incluye el modelo procedural y el generador, sin archivos binarios nuevos

La carpeta `art/` contiene un archivo `.gdignore` para que Godot importe las exportaciones GLB
La carpeta `.tools/` y los archivos temporales de Godot están excluidos de Git

## Barrio y variedad

La ciudad se genera como una cuadrícula de manzanas. El tamaño, la cantidad de parques y la semilla están en `[mapa]` de `ajustes.cfg`
Las cuatro manzanas del centro conservan el barrio original y el resto mezcla estilos de edificio y parques. Cada parque tiene su fuente, fresnos y tabachines de sombra que se ven desde lejos, setos y una hilera de fresnos en la orilla, faroles en las entradas, flores alrededor de la fuente y, según el parque, juegos infantiles, una media cancha de básquet o una pérgola con mesas (`scripts/landmarks.gd`)
Los edificios se dibujan por manzana y dejan de dibujarse a la distancia de `distancia_dibujo`

El barrio original contiene cuatro manzanas con 16 edificios exteriores y ocho estilos
Los estilos combinan fachadas de apartamentos y de fábrica, de una a seis plantas
Las ventanas, puertas, ladrillo y cornisas proceden de dos kits de Poly Haven con texturas de 1K
Los edificios tienen colisión y permanecen cerrados

El Bahía GT aparece junto al jugador. Al cruzar la calle hacia la siguiente manzana están el Brasa V8 y el Sierra 4x4. El Cobre GT se encuentra a unos 14 metros a espaldas del jugador. También circulan el sedán Costa S, el compacto Bahía, el furgón Costa y el Taxi Cobre.
Los tres coches de mayor detalle conservan sus interiores, ruedas independientes y materiales. Sus licencias y las del paisaje están en [CREDITS.md](CREDITS.md).
La escena contiene 13 vehículos estacionados y cuatro en circulación
Pulsa **S** junto a un coche detenido o al costado de un coche del tráfico que circule hasta a 38 km/h aproximadamente. Mantente cerca mientras frena. Pulsa S de nuevo para cancelar. Si tenía conductor, huye y se suman los puntos de búsqueda de `puntos_robar_coche`.
Los coches de tráfico siguen un recorrido y frenan al detectar obstáculos delante
Al tomar uno, queda bajo tu control hasta que bajes

Los peatones salen de 28 cuerpos distintos, con estaturas que varían de 96 a 104 %. La lista está en `Pedestrian.GENTE`
Las animaciones de peatones fuera de pantalla se suspenden mientras continúan sus recorridos

| Ruta | Contenido |
| --- | --- |
| `scenes/vehicles.tscn` | Distribución de coches y recorrido del tráfico |
| `assets/vehicles/*.tres` | Modelo, dimensiones y conducción de cada vehículo |
| `assets/city/styles/*.tres` | Plantas, anchura y módulos de cada estilo de edificio |
| `scripts/city_buildings.gd` | Carga de manzanas y cambio de detalle según la distancia |
| `scripts/facade_layout.gd` | Distribución de puertas, ventanas, letreros y balcones |
| `assets/city/facades.png` | Textura compartida de las fachadas lejanas |
| `tools/bake_facades.tscn` | Generación de las 32 vistas a partir de los modelos y estilos |
| `assets/city/palms/distant.png` | Dieciséis vistas de la palmera para los sectores lejanos |
| `tools/bake_palms.gd` | Generación de las vistas a partir de `palm_tree.glb` |
| `scripts/pedestrian.gd` | Recorridos y cuerpos de peatones |
| `scripts/ciudad_gente.gd` | Crea cerca de la cámara a la gente y los estacionados de todas las islas, y los quita al alejarte |
| `scripts/islas_vida.gd` | Dónde va cada quien en Puerto Cobre, Isla Plata, Isla Brasa e Isla Cardenillo |
| `art/urban_modules.blend` | Piezas de fachadas editables |
| `assets/city/sources.json` | Fuentes y licencia de las descargas |

Para obtener las fuentes originales y reconstruir las exportaciones urbanas:

```powershell
python tools/fetch_urban_assets.py C:/ruta/cache-urban-assets
& "$env:LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" --background --factory-startup --python tools/import_urban_assets.py -- C:/ruta/cache-urban-assets
```

Este proceso escribe las exportaciones de `assets/city/`, los cuatro vehículos descargados de `assets/vehicles/` y `art/urban_modules.blend`
Los estilos de edificio y la distribución de la ciudad se editan en sus recursos y escenas

Si cambias las fachadas o la palmera, regenera la textura correspondiente desde la raíz del proyecto con Godot y una sesión gráfica. El primer comando genera las fachadas y el segundo genera las palmeras. Al terminar, ejecuta el último comando para importar los cambios antes de abrir `Jugar.cmd`.

```powershell
Start-Process -FilePath .\.tools\godot\Godot.exe -ArgumentList '--path . res://tools/bake_facades.tscn' -Wait -WindowStyle Hidden
Start-Process -FilePath .\.tools\godot\Godot.exe -ArgumentList '--path . --script res://tools/bake_palms.gd' -Wait -WindowStyle Hidden
Start-Process -FilePath .\.tools\godot\Godot.exe -ArgumentList '--path . --headless --import' -Wait -WindowStyle Hidden
```

## Barrios con trazo propio

Cada calle de `scripts/street_layouts.gd` es una polilínea con su media anchura de avenida (7 m), calle (5 m), angosta (4.2 m) o callejón (3.2 m). Las que llegan al borde de un barrio parten la avenida de la cuadrícula en ese punto, así la persecución y la navegación las encuentran conectadas. El tráfico solo recorre las calles de dos carriles. Los puentes a Isla Plata tienen sus propios recorridos en `scripts/isla.gd`.

El relieve se calcula en una cuadrícula de 2 m, la misma de la colisión. Sobre el relieve natural se suman el Cerro de la Cruz y la punta de las Lomas, se aplanan la plaza, la cima, el mercado y la punta, y cada calle de un barrio queda a nivel de lado a lado aunque cruce la ladera. Junto a cada calle el cerro baja o sube en un talud de unos 30 grados (`CityGrid.BANK`), así se puede caminar por la ladera y bajar del coche en ella. Las calles con rasante propia siguen el relieve suavizado sin pasar de 15 % (`StreetPlan.GRADE`). Las escalinatas se parten en tramos entre calle y calle; cada tramo es una rampa recta en el relieve con peldaños encima y una rampa sólida que pisa el jugador. La malla visible del suelo usa la misma diagonal que la colisión de Jolt, para que lo que se ve coincida con lo que se pisa. El dren se excava al final; los puentes son losas aparte y `CityGrid.surface_y` decide si un coche va arriba o abajo.

`scripts/barrios_nuevos.gd` coloca las fachadas con `scripts/lot_planner.gd`: cada lote mira a su calle, respeta la banqueta y no pisa otra calle ni otro lote. Las casas de La Loma se asientan en el punto más alto de su planta y un zócalo de piedra baja hasta el más bajo; en los demás barrios la casa se entierra un poco cuesta arriba.

Los modelos de los barrios nuevos se dibujan con un MultiMesh por modelo y por sector de 104 m (`scripts/kit_batch.gd`), comparten un solo material (`shaders/kit.gdshader`) y tienen niveles de detalle generados al hornear. Los fresnos, tabachines y arbustos de Quaternius traen su corteza y follaje con textura (`assets/city/kits/textures/`) y usan su propio material. Las colisiones son cajas de la planta de cada edificio y los edificios grandes llevan un volumen de oclusión. Las arcadas de los portales quedan libres para caminar.

Para volver a hornear los modelos después de cambiar `tools/bake_kits.gd` o los archivos de `art/kits/`:

```powershell
& .\.tools\godot\Godot.exe --headless --path . --script res://tools/bake_kits.gd
```

## Ciudad colonial

La isla grande usa edificios de puerto colonial hechos con `tools/build_colonial.py`: casonas con patio, portales, casas de balcón de madera, esquinas en ochavo, bodegas de tres hastiales, miradores, ruinas, accesorias, el Palacio, el Hospital, el mercado y la parroquia. Para regresar a los edificios anteriores, pon `colonial=false` en `[mapa]` de `ajustes.cfg`.

| Archivo | Contenido |
| --- | --- |
| `tools/colonial_piezas.py`, `tools/build_colonial.py` | Piezas (vanos, rejas, balcones, cornisas, techos) y los edificios que se arman con ellas |
| `tools/fetch_colonial.py`, `tools/bake_colonial.gd` | Texturas y horneado a `assets/city/colonial/` |
| `scripts/colonial.gd`, `shaders/colonial.gdshader` | Catálogo, colores de cal y material con humedad, escurrimientos y descarapelado |
| `scripts/colonial_mundo.gd`, `scripts/colonial_obra.gd` | Manzanas en rehilete, fachadas corridas, bardas, escalones, banquetas y farolas |
| `scripts/colonial_barrios.gd` | Qué lleva cada barrio |
| `shaders/colonial_suelo.gdshaderinc` | Empedrado, banqueta, asfalto y patios |

Cada edificio tiene tres versiones: completa hasta 38 m, sencilla hasta 74 m y pura silueta hasta `distancia_dibujo`; de ahí sigue la maqueta. La colisión es un volumen liso aparte. Un edificio se asienta casi en el punto más alto de su frente, y las puertas que quedan en alto reciben escalones, que no llevan colisión.

En una manzana de la cuadrícula caben cuatro edificios de 18 x 11.4 m, cada uno con frente a una calle y remate en la esquina. En los barrios con calles torcidas se usan lotes sueltos, uno pegado al otro, y donde no cabe una casa sigue una barda.

Para cambiar o agregar un edificio:

```powershell
python tools/fetch_colonial.py C:/ruta/texturas
& "$env:LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" --background --factory-startup --python tools/build_colonial.py -- C:/ruta/glb
& .\.tools\godot\Godot.exe --headless --path . --script res://tools/bake_colonial.gd -- --glb=C:/ruta/glb --tex=C:/ruta/texturas
```

`_perf/colonial_muestra.tscn` retrata cada edificio sin cargar la ciudad, `_perf/colonial_cuenta.tscn` dice cuánto pesa cada parte de una vista, `_perf/colonial_fps.tscn` mide el tiempo de cuadro en vistas fijas y `_perf/colonial_recorrido.tscn` revisa que nada estorbe en las calles. `_perf/isla_shots.tscn` acepta `--vistas=archivo.txt` con cámaras fijas.

### Edificios modernos

La ciudad mezcla los coloniales con 43 modelos de `tools/build_urbanas.py`: torres de una manzana, edificios de esquina, lotes, casas con jardín, naves, locales chicos y las casas de La Cañada. Algunos son injertos: fachada vieja abajo y cristal arriba.

| Dónde | Qué se decide |
| --- | --- |
| `MEZCLA` en `scripts/colonial_mundo.gd` | Por zona de la cuadrícula: probabilidad de torre, de esquina moderna y los modelos que entran |
| `scripts/colonial_barrios.gd` | Lo que lleva cada barrio con trazo propio |
| `CALES` en `scripts/colonial.gd` | Colores de fachada por zona |
| `empedrado_en()` en `shaders/colonial_suelo.gdshaderinc` | Dónde hay empedrado y cantera, y dónde asfalto y concreto |
| `COMERCIOS` y `EDIFICIOS` en `scripts/colonial_mundo.gd` | Nombres de los letreros |

`Colonial` y `Moderna` comparten catálogo: se colocan igual y cambia el material. Donde no cabe una casa, `_lindero()` alterna locales, rejas con jardín y barda.

```powershell
& "$env:LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" --background --factory-startup --python tools/build_urbanas.py -- C:/ruta/glb
& .\.tools\godot\Godot.exe --headless --path . --script res://tools/bake_colonial.gd -- --urbanas --glb=C:/ruta/glb
```

`_perf/colonial_muestra.tscn -- --urbanas` los retrata sin cargar la ciudad.

#### Edificios que se recorren

Dos edificios tienen interior: el Hotel La Brisa en la Bahía y una casa de La Cañada. Los dos salen en el mapa. En el hotel se camina por el vestíbulo, el bar y la recepción, y dos elevadores suben a la alberca y a la azotea; la casa de La Cañada tiene cocina, recámara y azotea.

| Archivo | Qué hace |
| --- | --- |
| `tools/muebles.py` | Muros, losas con hueco, escaleras, barandales, muebles y luces de adentro. `abre(M)` convierte un modelo en recorrible |
| `Moderna.abrir()` en `scripts/moderna.gd` | Pone los muebles, el cristal transparente, las lámparas y los elevadores; solo se dibujan de cerca |
| `_casa_abierta()` en `scripts/colonial_barrios.gd` | Elige el lote más parejo con la calle para la casa de La Cañada |
| `_perf/interiores.tscn` | Con `-- --out=carpeta` los retrata (`--noche` de noche); con `-- --caminar` los recorre con el personaje y dice dónde se atora |

#### Lo que tapa cada edificio

El catálogo trae hasta cuatro cajas de oclusión por modelo (`oclusores()` en `tools/build_colonial.py`), que siempre quedan dentro de sus muros. `scripts/relieve_oclusor.gd` hace lo mismo con los cerros: una lámina burda por debajo del suelo. Las tres distancias de detalle de un edificio cambian sin margen, porque con margen un edificio que entraba a cuadro justo en la franja del cambio no se dibujaba.

## Movimiento y rendimiento

En el coche, mantén **A** para frenar y entrar en reversa después de una pequeña pausa
La caja automática tiene cuatro velocidades y el tablero muestra la marcha de **D1** a **D4**
El sonido del motor sigue las revoluciones y baja al cambiar de marcha
Mantén **Z** para acelerar; cada vehículo conserva su velocidad máxima y su caja automática
Las luces traseras se encienden al frenar y cuando el tráfico espera para ceder el paso
Mantén **V** para mirar hacia atrás y suéltala para recuperar la vista anterior
Al retroceder o mirar atrás en parado, el tablero indica la distancia a obstáculos a menos de cuatro metros de la defensa trasera
La lectura corresponde a la franja detrás del coche y cambia de color al acercarte
Con **W** bloqueas las ruedas traseras para derrapar
El freno de mano aumenta el giro de forma progresiva entre 22 y 40 km/h. Con mando, las ruedas se enderezan más rápido al aflojar la palanca.
Al tomar una curva, la rueda delantera interior gira más que la exterior
Al subir a la banqueta, la carrocería se inclina según la altura del suelo bajo cada llanta
El agarre regresa poco a poco al soltar el freno de mano. Las marcas de las llantas se desvanecen en 15 segundos
En el pasto y la tierra disminuye el agarre según cuántas llantas salieron del pavimento
El coche tarda más en frenar y las llantas solo dejan marcas de hule en superficies pavimentadas
En `ajustes.cfg` puedes ajustar por separado los volúmenes de `choque`, `derrape` y `pasos`

En un choque importan la masa de cada vehículo, la velocidad con la que se acercan y el ángulo del golpe
Un roce lateral deja que el coche siga deslizándose junto a la pared
Si dos coches siguen en contacto, se empujan según sus masas y recuperan el agarre gradualmente
Al bajar con **S**, el personaje busca espacio libre y da preferencia a la banqueta
En marcha, mantén **S** durante 0.38 segundos para saltar por un costado libre. Conservas parte de la velocidad y puedes perder vida o blindaje por encima de 29 km/h. El coche sigue rodando.
Los peatones cercanos reaccionan al claxon y a los impactos fuertes. Un choque frontal a más de 25 km/h puede tumbar una farola.

A pie puedes pulsar **A** justo antes de aterrizar o cuando acabas de dejar un borde
Suelta **A** durante la subida para hacer un salto corto o mantenla presionada para alcanzar la altura completa.
Al correr y saltar con impulso ganas un poco de altura. Al aterrizar, el personaje amortigua la caída.
La barra bajo el blindaje aparece al gastar energía. Mantener **Z** en movimiento permite correr 12 segundos. Dale toques rápidos para mantener el ritmo y ahorrar energía. Al agotarte, recupera el 30 % para volver a correr. Puedes cambiar `segundos_carrera` y `segundos_recuperacion` en `[jugador]`. Usa `segundos_carrera=0` para resistencia ilimitada.
Mantén **X** con los puños seleccionados o usa **F** para combinar tres golpes. El segundo cambia de brazo y el tercero empuja más. El contador aparece junto a PUÑOS.
La animación se ajusta a la distancia recorrida, también cuando te deslizas junto a una pared
Los pasos cambian de sonido entre pavimento, tierra y pasto, y el golpe al aterrizar depende de la velocidad de caída

Los cuerpos se actualizan con la física y se interpolan al dibujar
La cámara sigue la posición interpolada en cada cuadro y responde al ratón sin el retardo adicional del seguimiento anterior
Las recuperaciones y cambios de posición reinician la interpolación

Con **F3** puedes ver los FPS y el perfil activo debajo del nombre de la ciudad
El juego inicia en **Equilibrado** si todavía no has guardado una preferencia. Con **F4** o desde la pausa puedes cambiar de perfil durante la partida.
El juego recuerda el último perfil en `user://puerto_cobre_video.cfg`

- **Normal** usa MSAA 4x, resolución 3D nativa y sombras del sol hasta 70 metros
- **Equilibrado** usa MSAA 2x, escala 3D de 0.85 y sombras del sol hasta 52 metros
- **Rendimiento** usa escala 3D de 0.68, desactiva MSAA y las sombras del sol y limita el alcance de las fachadas lejanas a 145 metros

Los tres perfiles conservan la resolución de la interfaz, las colisiones y la cantidad de coches y peatones
Las fachadas cambian de modelo 3D a textura plana alrededor de los 75, 58 o 44 metros según el perfil. La distancia se mide hasta el centro de la manzana y tiene un margen de 3 metros en cada dirección
Los coches se dibujan como una sola malla a partir de unos 32 metros
Las palmeras usan una malla simplificada a 48 metros del centro de su grupo. A 72 metros cada palmera muestra una de 16 vistas según el ángulo de la cámara
Las sombras de edificios se generan con sus volúmenes sólidos y techos
Cada manzana agrupa sus cuatro techos y los cuatro bloques sólidos detrás de las fachadas en un solo lote de dibujo
Los edificios conservan sus colisiones individuales y comparten las formas que tienen las mismas dimensiones
Las fachadas lejanas usan una sola malla por manzana. Al acercarte se activa la geometría de las ventanas, los letreros, los balcones y los escaparates
Al alejarte se liberan esas piezas. Los edificios conservan su posición y estilo al volver
El relieve, las máscaras del suelo de Isla Brasa y la profundidad del mar se calculan una vez y se guardan en `user://horneado/` (`scripts/horneado.gd`). Se recalculan solos cuando cambian los scripts del terreno o los ajustes que lo afectan. Borrar esa carpeta solo hace más lenta la siguiente carga
Lo que se ve de lejos son maquetas (`scripts/maqueta.gd`, `shaders/maqueta.gdshader`): una versión de pocas caras de cada edificio, hecha a partir de sus propias mallas, que aparece a la distancia en que el edificio de verdad se apaga. De noche llevan ventanas prendidas. También se guardan en `user://horneado/` y, si la ciudad cambia, se rehacen en segundo plano mientras juegas; tarda unos 15 segundos. La cámara ve hasta 4.5 km y los coches y objetos sueltos se dejan de dibujar a 480 m
Las texturas de color de calles y banquetas están disponibles desde el inicio. El relieve y la rugosidad se cargan en segundo plano
Se mantiene un solo mapa de sombras direccionales
Los coches estacionados se duermen y no gastan física hasta que algo los toca. El tráfico a más de 100 m y los peatones a más de 28 m (45 y 9 m si quedan fuera de cuadro) hacen su cálculo completo cada 3 o 5 pasos y en los demás solo avanzan. A más de 500 m los coches se congelan, y la gente a más de 175 m

### Reglas para lugares nuevos

Con esto un lugar nuevo no baja los cuadros:

- Junta la decoración fija en pocas mallas por sector (`GeoBatch`, `KitBatch`, `IslaTaller`). Una malla por objeto cuesta una llamada de dibujo cada una
- Pon `visibility_range_end` a todo lo visible: 60 a 120 m para mobiliario, 150 a 400 m para edificios. Entre 140 y 1500 m, y con 3.5 m de alto o más, la maqueta lejana se hace sola
- Lo que gire o se mueva y tenga alcance de 140 m o más lleva `set_meta("movil", true)`, o la maqueta lo deja fijo donde estaba
- Las luces `OmniLight3D` van a `plata.lights` para que solo existan de noche, sin sombra salvo que haga falta
- Nada de `_process` o `_physics_process` por objeto si puede ir en uno solo que revise la distancia a la cámara
- Quien mueva un coche ajeno por código llama a `car.wake()`

`python _perf/perfil.py` mide función por función en cuatro sitios de la ciudad. Úsalo antes y después de agregar algo grande

## Daño de los coches

Con poca vida el coche echa humo. Al llegar a cero se incendia y explota a los 5 segundos (`segundos_fuego` en `[coches]`); bájate antes, porque quedarte dentro hace mucho daño (`danio_explosion_dentro`)

## Dinero

Tu dinero aparece arriba a la derecha, debajo de las estrellas, y se guarda en `user://puerto_cobre_record.cfg` junto con los récords
Empiezas con $300. Ganas con cada viaje de taxi (tarifa más propina) y al terminar una ruta de entregas ($45 por parada, un poco más en cada nivel)
Lo gastas en el taller de pintura, y pierdes $150 si te arrestan y $100 si sales del hospital, sin bajar nunca de $0
Todas las cantidades están en la sección `[cartera]` de `ajustes.cfg`; para empezar de cero borra la sección `[cartera]` del archivo de récords

## Taller de pintura

Pintura Cobre está en la franja de arena del sur, frente a la avenida del borde, a media cuadra al oeste del centro
Con estrellas aparece como un cuadro rosa en el borde del radar
Entra con el coche y frena: la cortina baja, el coche sale reparado, con otro color y sin estrellas
Si una patrulla o un agente te está viendo cuando entras no te atienden; piérdelos y vuelve
Después de cada servicio el taller tarda 25 segundos en volver a abrir
El servicio cuesta $100, o $250 si además te quita las estrellas; si no te alcanza, el taller te dice cuánto te falta

## Armería Cobre

En el parque más cercano al inicio hay un puesto con cuatro tapetes; en el radar es el cuadro verde con una mira
Párate a pie en un tapete y pulsa S para comprar: chaleco, botiquín, parque para todas tus armas o rifle
No atienden con estrellas. Los precios están en `[cartera]` de `ajustes.cfg`

## Carrera

En la avenida del sur hay una bandera con el letrero CARRERA y en la recta del Autódromo del Malpaís otra con el letrero AUTÓDROMO; en el radar y en el mapa es la bandera a cuadros
Frena dentro con cualquier coche, espera la cuenta de 3 y pasa por los anillos azules hasta la META
El circuito siempre es el mismo para la misma semilla. Vencer el tiempo paga `premio_carrera` más $10 por segundo de sobra y el mejor tiempo queda en `user://puerto_cobre_record.cfg`
Num 8 o bajarte del coche cancelan la carrera

## Marina

Los ocho modelos de `assets/flota` se generan desde la raíz del proyecto con Blender y Godot. Usa una carpeta temporal vacía para los archivos intermedios y la escena editable.

```sh
blender --background --factory-startup --python tools/astillero.py -- CARPETA_TEMPORAL
godot --headless --script res://tools/hornear_flota.gd -- CARPETA_TEMPORAL
```

## Barricadas

Desde 3 estrellas la policía cierra tu calle más adelante con dos patrullas atravesadas y sus agentes.
Dejan huecos para pasar con cuidado. Se ajustan con `barricada_desde` y `segundos_entre_barricadas` en `[policia]`.

## Vigilante

En una patrulla robada y sin estrellas, Num 8 marca a un sospechoso que huye (flecha roja
encima y rombo rojo en el radar). Chócalo hasta que su resistencia llegue a cero estando
cerca y se rinde; cada arresto sube el nivel y paga más. Termina si se aleja más de 230 m
por 7 s, si se acaba el tiempo, si te bajas o si te vuelve a buscar la policía. Ajustes en
`[vigilante]` de `ajustes.cfg`.

## Sirenas

Los coches civiles se orillan y frenan cuando una patrulla con sirena viene detrás, también si eres tú en una patrulla robada con la sirena encendida (Num 2). Se desactiva con `ceder_a_sirenas=false` en la sección `[trafico]` de `ajustes.cfg`.

## Taxi

En el Taxi Cobre, Num 8 empieza un turno de taxi en vez de una ruta de entregas
Frena en el círculo amarillo junto al pasajero, espera a que suba y llévalo al círculo verde
La tarifa depende de la distancia; llegar rápido y sin choques da propina
El mejor turno se guarda junto al récord de entregas

## Mobiliario de las banquetas

Las banquetas tienen botes de basura, bancas, hidrantes, jardineras, expendedores de periódico y paradas de camión
Los coches, los disparos y las explosiones los tumban; un hidrante tumbado echa agua unos segundos
Las paradas no se rompen
Se quitan con `[mapa] mobiliario_calles=false`

El HUD muestra el barrio: Centro, El Malecón, La Loma, La Aduana y Barrio Cobre

## Trabajo pendiente

- Placas legibles en los coches

Consulta [CREDITS.md](CREDITS.md) para ver los autores y las licencias de los recursos


## Reacciones del barrio

Los estacionados quedan junto a la banqueta y tienen cajones blancos
Los pasos de cebra se alinean con las rutas peatonales y dejan despejado el centro del cruce
Algunos peatones recorren dos manzanas y miran si se acerca un coche antes de cruzar
Si el paso queda bloqueado, regresan por la banqueta
El tráfico civil les cede el paso y vuelve a avanzar cuando queda libre el carril
Las líneas de carril y los pasos de cebra se dibujan en el material del asfalto
El borde inclinado de la banqueta usa las mismas esquinas para el dibujo y la colisión
El tráfico espera ante obstáculos inmóviles, toca el claxon a personas y comprueba el carril contrario antes de rodearlos y regresar a su recorrido
Si sigue atorado, intenta retroceder
Los coches destruidos se retiran después de 45 segundos fuera de cámara
Las patrullas apagan la sirena al perder las estrellas y salen por las calles hasta quedar fuera de cámara
Una patrulla desplegada vuelve a circular cuando sus agentes ya no están activos

Los peatones corren por la banqueta ante disparos, explosiones, atropellos cercanos y coches que se aproximan rápido
Cuanto más rápido conduces, antes empiezan a huir los peatones que están en tu trayectoria.
Intentan esquivar, se separan de otros peatones y algunos se detienen a mirar las persecuciones
Después de la huida retoman su ruta desde el tramo más cercano

La ciudad hornea al arrancar una malla de navegación desde las colisiones estáticas de capa 1, con celdas de 0.5 m y radio de 0.4 m
El horneado se ejecuta en segundo plano
Mientras termina, los agentes conservan el desvío anterior
Los agentes rodean edificios, evitan amontonarse, flanquean y mantienen distancias según su unidad
Con poca vida buscan cobertura detrás de su patrulla cercana
Si el jugador se aleja en coche, regresan a la patrulla y suben
Quienes se quedan se retiran fuera de cámara

Claves nuevas en `ajustes.cfg`, con los mismos valores de respaldo en `scripts/ajustes.gd`:

| Sección | Claves y valores iniciales |
| --- | --- |
| `trafico` | `segundos_antes_rodear=2.5`, `segundos_antes_reversa=8`, `segundos_retirar_destruido=45` |
| `peatones` | `distancia_reaccion=28`, `segundos_huida=6`, `velocidad_huida=4.5` |
| `policia` | `distancia_volver_patrulla=35`, `distancia_tiro_policia=10`, `distancia_tiro_swat=17`, `distancia_tiro_ejercito=22` |
| `sonido` | `claxon=0.55` |
