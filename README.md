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

## Modelar en Blender

Ejecuta `Modelar.cmd` para abrir el personaje y el coche en Blender 5.3.1
La copia portable de Blender está en `%LOCALAPPDATA%\Programs\Blender\blender-5.3.1-windows-x64`

La escena usa metros y contiene ambos modelos con las escalas del juego
Los GLB ya incluyen su escala y orientación hacia el eje -Z
Las escenas de Godot instancian estos modelos sin escalas adicionales
Conserva el esqueleto y las animaciones del personaje al editarlo
Las ruedas del coche son objetos separados
Exporta los modelos terminados como GLB a `assets/models/` para utilizarlos en Godot
Conserva los nombres y la jerarquía de las piezas al reemplazar los archivos

La carpeta `art/` contiene un archivo `.gdignore` para que Godot importe las exportaciones GLB
La carpeta `.tools/` y los archivos temporales de Godot están excluidos de Git

## Trabajo pendiente

- Confirmar con el teclado del jugador la entrada, conducción y salida del coche
- Continuar el trabajo visual del barrio
- Añadir tráfico, misión de entrega y persecución policial

Consulta [CREDITS.md](CREDITS.md) para ver los autores y las licencias de los recursos
