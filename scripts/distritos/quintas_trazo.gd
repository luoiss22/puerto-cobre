extends "res://scripts/distritos/base_trazo.gd"

## Las Quintas y el Palacio: el oriente del centro. Caminos arbolados que serpentean entre las rondas, el cerro
## del Palacio con sus jardines, una loma para la capilla y un lago.

const NOMBRE := "LAS QUINTAS"
const PALACIO := 175.0
const LAGO_Y := 18.55
## Explanadas en la falda del cerro: [radio, grados, radio parejo, radio donde vuelve al terreno]
const LLANOS := [[233.0, -62.0, 32.0, 52.0], [238.0, 22.0, 38.0, 60.0]]
## [radio, grados, alto, radio de la cima, radio del pie]
const LOMAS := [[480.0, 19.5, 8.0, 21.0, 80.0], [768.0, 53.0, 6.0, 9.0, 48.0], [694.0, -54.0, 5.0, 15.0, 52.0], [768.0, 37.0, 4.5, 8.0, 44.0]]


static func contiene(p: Vector2) -> bool:
	return p.distance_squared_to(GranPlata.CENTRO) < PALACIO * PALACIO or gajo(p, 2, -95.0, 95.0)


static func g(radio: float, grados: float) -> Vector2:
	return GranPlata.polar(radio, deg_to_rad(grados))


static func calles() -> Array:
	return [
		["Camino de los Cipreses", _linea([[565, -83], [655, -77], [690, -69], [655, -61], [632, -54], [686, -46], [700, -38], [578, -33.5]]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Camino de los Olivos", _linea([[690, -30], [740, -24.5], [757, -16], [742, -8], [712, 0]]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Paseo de las Magnolias", _linea([[432, -90], [470, -80], [430, -71], [480, -62], [455, -52], [500, -42], [450, -32], [482, -22], [440, -13], [472, -5], [472, 0]]), StreetPlan.CALLE, Ensanche.Piso.LOSA],
		["Camino del Invernadero", _linea([[212, -90], [245, -80], [300, -70], [306, -57], [258, -46], [290, -36], [345, -26]]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Cuesta de la Capilla", _linea([[364, 12], [425, 17], [446, 11.5], [510, 11], [548, 19], [510, 27], [545, 35], [500, 44], [540, 52], [606, 53]]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Camino del Laberinto", _linea([[232, 0], [262, 9], [308, 18], [316, 31], [268, 43], [305, 55], [300, 68], [262, 80], [240, 90]]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Vuelta del Estanque", _linea([[425, 60], [398, 66], [396, 74], [430, 81.5], [500, 84], [550, 78], [556, 69], [530, 60]]), StreetPlan.ANGOSTA, Ensanche.Piso.LOSA],
		["Camino de la Viña", _linea([[712, 0], [745, 8], [702, 17], [728, 25], [690, 33], [735, 43], [702, 54], [735, 63], [690, 72], [708, 80], [606, 86]]), StreetPlan.CALLE, Ensanche.Piso.LOSA],
	]


static func _linea(puntos: Array) -> PackedVector2Array:
	var lista := []
	for q: Array in puntos:
		lista.append(g(q[0], q[1]))
	return curva(lista)


## Metros hacia afuera de la orilla del lago; negativo en el agua. La isla del templete cuenta como tierra
static func lago(p: Vector2) -> float:
	var q := p - g(474.0, 71.5)
	if q.length_squared() > 16000.0:
		return 90.0
	var a := q.angle()
	var orilla := 50.0 + 7.0 * sin(2.0 * a + 0.4) + 4.5 * sin(3.0 * a + 2.0) + 1.6 * sin(5.0 * a)
	return maxf(q.length() - orilla, 9.5 - p.distance_to(isla_lago()))


static func isla_lago() -> Vector2:
	return g(474.0, 71.5) + Vector2(-19, 8)


static func relieve(p: Vector2, y: float) -> float:
	for l: Array in LLANOS:
		var d := p.distance_to(g(l[0], l[1]))
		if d < float(l[3]):
			y = lerpf(19.0 + 22.0 * smoothstep(500.0, 130.0, float(l[0])), y, smoothstep(float(l[2]), float(l[3]), d))
	for l: Array in LOMAS:
		var c := g(l[0], l[1])
		var d := p.distance_to(c)
		if d < float(l[4]):
			y += float(l[2]) * smoothstep(float(l[4]), float(l[3]), d)
	var s := lago(p)
	if s < 34.0:
		y = lerpf(LAGO_Y + 0.45, y, smoothstep(2.0, 34.0, s)) if s > 0.0 else LAGO_Y + 0.45 - 3.0 * smoothstep(0.0, 11.0, -s)
	return y


## Aquí manda el pasto
static func pisado(_p: Vector2) -> float:
	return 0.0
