# Puerto Cobre

Proyecto personal para Luis, hecho con Godot 4 y GDScript
La idea es crear un juego de mundo abierto con estética de los GTA de PSP

## Abrir el proyecto

1. Abre Godot 4 con la edición estándar
2. Selecciona **Importar** en el administrador de proyectos
3. Elige el archivo `project.godot` de este repositorio
4. Abre el proyecto
5. Pulsa **F6** en `scenes/main.tscn` para ver la escena inicial

La escena inicial contiene una calle, dos edificios, iluminación de atardecer y una cámara fija
El punto `PlayerSpawn` marca dónde colocar al personaje

## Estado

Este repositorio contiene la base del proyecto de Godot
El personaje controlable, los vehículos y las misiones están pendientes de implementación en Godot

La [primera versión para navegador](https://puerto-cobre-luis-1211.santosmartinezluisen.chatgpt.site) queda como referencia del juego

## Siguiente trabajo

- Añadir movimiento del personaje y cámara en tercera persona
- Implementar un coche con entrada y salida
- Construir el barrio y añadir tráfico
- Incorporar la misión de entrega y la persecución policial

## Archivos

| Ruta | Contenido |
| --- | --- |
| `project.godot` | Configuración de Godot y escena de inicio |
| `scenes/main.tscn` | Escena 3D inicial |
| `icon.svg` | Icono del proyecto |

Godot guarda sus archivos de importación en `.godot/`, que Git ignora
Guarda las futuras exportaciones en `builds/` o `exports/`
