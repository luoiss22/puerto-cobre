extends "res://scripts/distritos/base_trazo.gd"

## El Zoco: la ciudad de tierra a los lados de la puerta del oriente. Siete calles torcidas para coches y,
## entre ellas, los pasajes a pie, que no son calles del juego: los arma zoco.gd con piso y casas.
##
## Los puntos van en [grados, t]: t = 0 al pie del muro de adentro y 1 al pie del de afuera (la Ronda anda en .49).

const NOMBRE := "EL ZOCO"
const A0 := -60.0
const A1 := 42.0

const CALLES := [
	["Calle de los Herreros", [[0.0, 0.28], [-4.5, 0.21], [-10.0, 0.275], [-16.0, 0.23], [-22.0, 0.31], [-26.5, 0.24], [-30.0, 0.26]], 4.2],
	["Calle de los Baños", [[-30.0, 0.26], [-36.0, 0.18], [-42.0, 0.29], [-48.0, 0.32], [-54.0, 0.22], [-60.0, 0.27]], 4.2],
	["Calle del Caravasar", [[-3.6, 0.49], [-6.0, 0.6], [-8.8, 0.77], [-13.5, 0.84], [-19.0, 0.8], [-24.0, 0.72], [-30.0, 0.79]], 5.0],
	["Calle de la Nieve", [[-30.0, 0.79], [-35.0, 0.7], [-41.0, 0.665], [-46.5, 0.73], [-51.5, 0.62], [-53.0, 0.49]], 4.2],
	["Calle de las Especias", [[0.0, 0.28], [3.0, 0.345], [8.5, 0.375], [14.0, 0.35], [19.5, 0.24], [25.0, 0.27], [30.0, 0.2]], 4.2],
	["Calle del Aljibe", [[30.0, 0.2], [34.0, 0.15], [37.6, 0.21], [38.8, 0.36], [36.6, 0.49]], 4.2],
	["Calle de los Curtidores", [[0.0, 0.7], [4.0, 0.77], [9.0, 0.72], [15.0, 0.62], [20.0, 0.655], [25.0, 0.755], [30.0, 0.71], [34.5, 0.65], [38.4, 0.715]], 5.0],
]

## [nombre, puntos, metros del eje a la fachada, animación: 0 vecindad, 1 con puestos, 2 el mero zoco]
const PASAJES := [
	# Alrededor del mercado
	["Pasaje de las Lonas", [[10.3, 0.185], [12.6, 0.15], [15.2, 0.165], [17.6, 0.115], [20.6, 0.125], [23.6, 0.085], [27.0, 0.11], [30.0, 0.09]], 3.3, 2],
	["Pasaje de la Puerta", [[0.0, 0.205], [2.2, 0.225], [4.0, 0.185], [5.6, 0.195]], 3.4, 2],
	["Pasaje de los Perfumes", [[6.6, 0.1], [9.0, 0.045], [12.0, 0.06], [14.8, 0.04], [17.6, 0.115]], 2.6, 1],
	["Pasaje del Azafrán", [[8.4, 0.3], [8.2, 0.375]], 3.4, 2],
	["Pasaje de la Canela", [[15.2, 0.165], [15.9, 0.24], [16.2, 0.305]], 2.6, 1],
	["Pasaje de las Babuchas", [[14.4, 0.49], [15.2, 0.425], [18.0, 0.385], [20.4, 0.33], [21.6, 0.25]], 2.7, 2],
	["Pasaje de la Sombra", [[18.0, 0.385], [21.6, 0.395], [24.6, 0.365], [27.2, 0.385], [30.0, 0.35]], 2.5, 1],
	["Pasaje del Pan", [[24.6, 0.365], [24.9, 0.27]], 2.5, 0],
	["Pasaje del Sastre", [[21.6, 0.395], [22.4, 0.49]], 2.5, 0],
	# Los curtidores
	["Pasaje del Cuero", [[0.0, 0.86], [3.4, 0.885], [6.8, 0.845], [10.6, 0.87], [14.0, 0.8], [17.3, 0.83]], 2.8, 1],
	["Pasaje de los Tintes", [[18.4, 0.49], [19.2, 0.565], [20.0, 0.655], [20.2, 0.745]], 3.0, 2],
	["Pasaje de la Lana", [[5.6, 0.49], [6.6, 0.565], [5.6, 0.65], [5.9, 0.755]], 2.6, 1],
	["Pasaje del Huso", [[6.6, 0.565], [9.6, 0.585], [12.0, 0.55], [13.2, 0.49]], 2.5, 0],
	["Pasaje del Pozo", [[10.2, 0.705], [10.6, 0.785], [10.6, 0.87], [11.4, 0.955]], 2.5, 0],
	["Pasaje de las Azoteas", [[23.4, 0.86], [26.2, 0.895], [30.0, 0.86], [33.4, 0.875], [36.6, 0.83]], 2.6, 1],
	["Pasaje del Telar", [[25.0, 0.755], [24.0, 0.66], [25.6, 0.575], [25.2, 0.49]], 2.6, 1],
	["Pasaje del Gato", [[25.6, 0.575], [30.0, 0.59]], 2.4, 0],
	# Hacia el aljibe
	["Pasaje del Agua", [[34.6, 0.49], [35.4, 0.565], [34.5, 0.65], [34.0, 0.76], [33.4, 0.875]], 2.7, 1],
	["Pasaje de la Higuera", [[30.0, 0.35], [33.0, 0.33], [35.4, 0.36], [38.8, 0.345]], 2.6, 1],
	["Pasaje del Ciego", [[32.4, 0.49], [33.0, 0.33], [32.8, 0.24], [33.6, 0.155]], 2.5, 0],
	["Pasaje de la Sal", [[38.6, 0.3], [41.0, 0.31], [41.0, 0.41], [40.0, 0.49]], 2.6, 0],
	# Los herreros y los tapetes
	["Pasaje de los Tapetes", [[-4.8, 0.49], [-5.5, 0.43], [-7.6, 0.385], [-11.0, 0.405], [-14.4, 0.365], [-18.0, 0.405], [-22.0, 0.42], [-25.6, 0.375], [-30.0, 0.395]], 3.0, 2],
	["Pasaje del Hilo", [[-7.6, 0.385], [-8.4, 0.265]], 2.7, 1],
	["Pasaje del Yunque", [[-18.0, 0.405], [-17.2, 0.33], [-17.8, 0.245]], 2.6, 1],
	["Pasaje del Clavo", [[-20.8, 0.415], [-20.2, 0.49]], 2.6, 0],
	["Pasaje de las Fraguas", [[-5.0, 0.21], [-6.6, 0.125], [-9.6, 0.095], [-13.0, 0.13], [-16.6, 0.085], [-20.6, 0.145], [-24.6, 0.105], [-27.4, 0.14], [-30.0, 0.1]], 2.8, 1],
	["Pasaje del Fuelle", [[-13.0, 0.13], [-12.4, 0.255]], 2.6, 0],
	["Pasaje del Cobre", [[-20.6, 0.145], [-21.4, 0.3]], 2.7, 1],
	# El caravasar
	["Pasaje del Farol", [[0.0, 0.615], [-2.4, 0.66], [-3.4, 0.75], [-5.8, 0.86], [-9.6, 0.93], [-14.6, 0.95], [-19.6, 0.905], [-24.6, 0.93], [-30.0, 0.9]], 2.7, 1],
	["Pasaje del Nudo", [[-3.4, 0.75], [-7.6, 0.7]], 2.5, 0],
	["Pasaje del Camello", [[-19.6, 0.905], [-19.4, 0.8]], 2.6, 0],
	["Pasaje de los Dátiles", [[-19.6, 0.49], [-20.0, 0.57], [-21.6, 0.655], [-22.0, 0.745]], 2.8, 1],
	["Pasaje de la Alheña", [[-20.0, 0.57], [-24.4, 0.6], [-27.2, 0.56], [-30.0, 0.6]], 2.6, 1],
	# Los baños
	["Pasaje del Vapor", [[-30.0, 0.395], [-34.6, 0.385], [-38.6, 0.42], [-43.0, 0.395], [-47.4, 0.42], [-52.0, 0.385], [-56.0, 0.355], [-60.0, 0.39]], 2.8, 1],
	["Pasaje del Jabón", [[-34.0, 0.49], [-34.6, 0.385], [-34.0, 0.29], [-34.6, 0.19]], 2.6, 1],
	["Pasaje de las Ánforas", [[-52.0, 0.385], [-51.4, 0.265]], 2.5, 0],
	["Pasaje del Eco", [[-36.0, 0.18], [-37.4, 0.1], [-40.4, 0.075]], 2.6, 0],
	["Pasaje del Cedro", [[-47.0, 0.135], [-50.0, 0.155], [-53.4, 0.105], [-57.0, 0.13], [-60.0, 0.09]], 2.6, 1],
	["Pasaje del Tejedor", [[-43.6, 0.49], [-43.0, 0.395], [-43.6, 0.3]], 2.6, 0],
	# La nevería y el palmeral
	["Pasaje del Hielo", [[-30.0, 0.9], [-34.0, 0.885], [-37.4, 0.855]], 2.7, 1],
	["Pasaje de los Vientos", [[-38.6, 0.49], [-39.6, 0.575], [-39.8, 0.67], [-40.0, 0.765]], 3.0, 2],
	["Pasaje de la Menta", [[-30.0, 0.6], [-34.6, 0.58], [-39.6, 0.575], [-44.0, 0.6], [-47.6, 0.565], [-47.0, 0.49]], 2.6, 1],
	["Pasaje del Halcón", [[-42.6, 0.85], [-46.6, 0.88], [-51.0, 0.835], [-55.6, 0.86], [-60.0, 0.82]], 2.7, 1],
	["Pasaje del Palomar", [[-51.6, 0.615], [-54.4, 0.66]], 2.8, 0],
	["Pasaje de las Palmas", [[-56.6, 0.73], [-55.6, 0.86]], 2.6, 0],
]

## Explanadas: [nombre, grados, t, radio a nivel, radio donde acaba de suavizarse, altura]
const EXPLANADAS := [
	["mercado", 8.0, 0.2, 44.0, 62.0, 18.6],
	["curtidores", 20.4, 0.86, 28.0, 44.0, 11.6],
	["caravasar", -14.0, 0.655, 40.0, 54.0, 14.4],
	["nieve", -40.0, 0.85, 26.0, 42.0, 11.4],
	["banos", -43.8, 0.13, 25.0, 40.0, 18.9],
	["noria", 39.3, 0.8, 24.0, 40.0, 13.0],
	["tapetes", -7.6, 0.385, 17.0, 30.0, 16.2],
	["palomar", -56.6, 0.67, 22.0, 40.0, 14.0],
]


static func f(q: Array) -> Vector2:
	return franja(1, deg_to_rad(float(q[0])), float(q[1]))


static func linea(puntos: Array, paso := 9.0) -> PackedVector2Array:
	var lista := []
	for q: Array in puntos:
		lista.append(f(q))
	return curva(lista, paso)


static func contiene(p: Vector2) -> bool:
	return gajo(p, 1, A0, A1)


static func calles() -> Array:
	var salen := []
	for item: Array in CALLES:
		salen.append([item[0], linea(item[1]), item[2], Ensanche.Piso.LOSA])
	return salen


## Sólo se empareja donde hay plaza
static func relieve(p: Vector2, y: float) -> float:
	for e: Array in EXPLANADAS:
		var d := p.distance_to(f([e[1], e[2]]))
		if d < float(e[4]):
			y = lerpf(float(e[5]), y, smoothstep(float(e[3]), float(e[4]), d))
	return y


## El palmeral del palomar queda con pasto
static func pisado(p: Vector2) -> float:
	return smoothstep(20.0, 42.0, p.distance_to(f([-56.6, 0.67]))) * 0.75 + 0.25
