extends Node

## Señales compartidas entre coches, peatones, policía y el juego

signal crimen(tipo: String, posicion: Vector3)
signal coche_destruido(coche: Node3D)
signal explosion(posicion: Vector3)
signal disparo(posicion: Vector3, del_jugador: bool)

signal peaton_caido(posicion: Vector3)
signal alboroto(posicion: Vector3, radio: float)
signal impacto(intensidad: float)
signal salto(distancia: float, segundos: float)
signal derrape(segundos: float, metros: float)
