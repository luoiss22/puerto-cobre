# Puerto Cobre

Juego personal para Luis, hecho con Godot 4 y GDScript
La referencia visual son los GTA de PSP

## Abrir el juego

Ejecuta `Jugar.cmd` en esta computadora
El archivo usa la copia portable de Godot ubicada en `.tools/godot/`

En otra computadora, importa `project.godot` en Godot 4 y pulsa **F5**

## Controles

| Tecla | A pie | En el coche |
| --- | --- | --- |
| WASD o flechas | Mover respecto a la cámara | Acelerar, frenar, retroceder y dirigir |
| Ratón | Girar la cámara | Mirar alrededor del coche |
| Shift | Correr | Acelerar más |
| Espacio | Saltar | Freno de mano |
| E | Subir al coche cercano | Bajar cuando el coche esté detenido |
| R | Volver al inicio | Recuperar el coche |
| Esc o P | Pausar | Pausar |

## Editar el juego

Ejecuta `Editar.cmd` para abrir el proyecto en el editor de Godot

| Ruta | Contenido |
| --- | --- |
| `scenes/main.tscn` | Escena principal |
| `scenes/player.tscn` | Personaje con modelo animado |
| `scenes/car.tscn` | Coche con carrocería y ruedas separadas |
| `scenes/camera_rig.tscn` | Cámara con SpringArm3D |
| `scripts/game.gd` | Interacción, pausa y recuperación |
| `scripts/player.gd` | Movimiento y selección de animaciones |
| `scripts/car.gd` | Conducción y animación de ruedas |
| `scripts/world.gd` | Calles y edificios |
| `assets/models/` | Modelos GLB usados por Godot |
| `art/puerto_cobre.blend` | Escena editable en Blender |
| `art/cobre_gt.blend` | Carrocería propia del Cobre GT |
| `art/luis.blend` | Personaje con ropa y accesorios modelados |
| `tools/build_models.py` | Generador de modelos, exportaciones y vistas de Blender |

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
El generador reemplaza los archivos de `art/` y las exportaciones `assets/models/cobre_gt.glb` y `assets/models/luis.glb`
Las modificaciones manuales de esos archivos deben incorporarse al generador antes de reconstruirlos
La referencia animada del personaje se conserva en `art/reference/man_base.glb`

La carrocería y las ruedas del Cobre GT se construyen con mallas, modificadores y materiales de Blender
El personaje usa la base animada de Quaternius y vestuario modelado para este proyecto

La carpeta `art/` contiene un archivo `.gdignore` para que Godot importe las exportaciones GLB
La carpeta `.tools/` y los archivos temporales de Godot están excluidos de Git

## Barrio y variedad

El barrio contiene cuatro manzanas con 16 edificios exteriores y ocho estilos
Los estilos combinan fachadas de apartamentos y de fábrica, de una a seis plantas
Las ventanas, puertas, ladrillo y cornisas proceden de dos kits de Poly Haven con texturas de 1K
Los edificios tienen colisión y permanecen cerrados

Hay cinco modelos de vehículo: Cobre GT, sedán Costa S, compacto Bahía, furgón Costa y Taxi Cobre
La escena contiene 13 vehículos estacionados y cuatro en circulación
Acércate a un vehículo detenido y pulsa E para conducirlo
Los coches de tráfico siguen un recorrido y frenan al detectar obstáculos delante
Al tomar uno, queda bajo tu control hasta que bajes

Hay 24 peatones animados que recorren las banquetas
Comparten la base del personaje y varían los colores de la ropa
Su modelo de multitud reúne las piezas en una sola malla y material
`tools/build_pedestrian.py` reconstruye esa exportación con Blender
Las animaciones de peatones fuera de pantalla se suspenden mientras continúan sus recorridos

| Ruta | Contenido |
| --- | --- |
| `scenes/vehicles.tscn` | Distribución de coches y recorrido del tráfico |
| `assets/vehicles/*.tres` | Modelo, dimensiones y conducción de cada vehículo |
| `assets/city/styles/*.tres` | Plantas, anchura y módulos de cada estilo de edificio |
| `scripts/city_buildings.gd` | Construcción y agrupación de las fachadas |
| `scripts/pedestrian.gd` | Recorridos y vestuario de peatones |
| `art/urban_modules.blend` | Piezas de fachadas editables |
| `assets/city/sources.json` | Fuentes y licencia de las descargas |

Para obtener las fuentes originales y reconstruir las exportaciones urbanas:

```powershell
python tools/fetch_urban_assets.py C:/ruta/cache-urban-assets
& "$env:LOCALAPPDATA/Programs/Blender/blender-5.3.1-windows-x64/blender.exe" --background --factory-startup --python tools/import_urban_assets.py -- C:/ruta/cache-urban-assets
```

Este proceso escribe las exportaciones de `assets/city/`, los cuatro vehículos descargados de `assets/vehicles/` y `art/urban_modules.blend`
Los estilos de edificio y la distribución de la ciudad se editan en sus recursos y escenas

## Movimiento y rendimiento

Los cuerpos se actualizan con la física y se interpolan al dibujar
La cámara sigue la posición interpolada en cada cuadro y responde al ratón sin el retardo adicional del seguimiento anterior
Las recuperaciones y cambios de posición reinician la interpolación

El perfil gráfico usa MSAA 2x y escala 3D de 0.8, conservando la interfaz a su resolución de ventana
Las sombras de edificios se generan con sus volúmenes sólidos y techos
El detalle de las fachadas se dibuja en la vista principal
Se mantiene un solo mapa de sombras direccionales

## Trabajo pendiente

- Incorporar más modelos de personas y sus animaciones
- Añadir misión de entrega y persecución policial
- Ampliar el mapa y el detalle de las calles

Consulta [CREDITS.md](CREDITS.md) para ver los autores y las licencias de los recursos
