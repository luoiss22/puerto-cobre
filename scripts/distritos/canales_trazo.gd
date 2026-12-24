extends "res://scripts/distritos/base_trazo.gd"

## Los Canales: dos canales largos a los lados de la ronda, cuatro que los unen cruzándola y la dársena grande.
## Todo se traza en grados y metros de la Ronda de la Ciudad (negativo hacia el centro, positivo hacia afuera).
## El canal de adentro va seis metros más alto que el de afuera: lo que falta lo bajan una esclusa, el molino,
## unas presitas y los puentes de la ronda, que esconden los escalones del agua.
## La forma del agua se define una sola vez aquí; canales.gd la usa para malecones, puentes y es_agua.

const NOMBRE := "LOS CANALES"
const DESDE := 42.0
const HASTA := 136.0
## Lo que baja el fondo desde la calle y desde el agua
const HONDO := 3.3
## El terreno va en cuadros de 4 m: se excava un poco más allá de la orilla para que el talud no salga del agua
const TALUD := 2.0
const CASILLA := 40.0

## nombre, media anchura, [grados, metros de la ronda, nivel de la calle], [hasta qué metros de la ronda, nivel del agua]
const CANALES := [
	["Canal de los Sauces", 6.0, [[132.5, -54, 17.6], [129, -66, 17.6], [126, -80, 17.6], [121, -88, 17.6], [116, -74, 17.6], [111, -84, 17.6], [107, -100, 17.6], [103, -92, 17.6], [98, -76, 17.6],
		[93, -84, 17.6], [88, -94, 17.6], [83, -80, 17.6], [78, -72, 17.6], [74, -86, 17.6], [69, -100, 17.6], [64, -88, 17.6], [59, -72, 17.6], [55, -78, 17.6], [51, -88, 17.6]], [[999, 16.6]]],
	["Canal de la Aduana", 6.5, [[129.5, 78, 12], [126, 92, 12], [121, 86, 12], [116, 74, 12], [111, 84, 12], [106.5, 92, 12], [101, 94, 12], [96, 82, 12], [91, 76, 12], [86, 88, 12], [81, 101, 12],
		[76, 94, 12], [71, 80, 12], [66, 86, 12], [61, 100, 12], [56, 92, 12], [52, 78, 12], [47.5, 66, 12]], [[999, 11.0]]],
	["Canal de la Noria", 5.0, [[126, -80, 17.6], [126.6, -56, 17.6], [126.2, -26, 15.1], [127, 22, 15.1], [128.4, 56, 12], [129.5, 78, 12]], [[-50, 16.6], [0, 14.1], [999, 11.0]]],
	["Canal de la Esclusa", 5.5, [[105, -97, 17.6], [104.4, -56, 17.6], [104.1, -26, 15.0], [104, 38, 15.0], [104.4, 62, 12], [104.6, 80, 12]], [[-52, 16.6], [15, 14.0], [36, 12.6], [999, 11.0]]],
	["Canal del Duende", 3.6, [[75.5, -82, 17.6], [76.4, -54, 17.4], [76.2, -26, 16.2], [75.8, 22, 16.2], [74.9, 64, 12], [75.4, 94, 12]], [[-53, 16.6], [0, 15.1], [36, 13.7], [999, 11.0]]],
	["Canal de los Patos", 5.0, [[51, -88, 17.6], [50.4, -64, 17.6], [51.1, -44, 16.4], [51.6, -25, 15.3], [51.8, 22, 15.3], [51.4, 54, 12], [52, 78, 12]], [[-60, 16.6], [-42, 15.3], [0, 14.2], [999, 11.0]]],
]
## Esquinas de la dársena
const DARSENA := [[108.2, 63], [100.8, 60], [99.6, 121], [103.2, 134], [107.6, 126]]
const DARSENA_NIVEL := 12.0
const DARSENA_AGUA := 11.0

## nombre, media, [grados, metros de la ronda]
const CALLES := [
	["Calle de los Sauces", 4.2, [[120, -106], [116, -91.5], [111, -101.5], [107, -117.5], [103, -109.5], [98, -93], [93, -101], [90, -108]]],
	["Calle del Campanario", 4.2, [[90, -72], [88, -76], [83, -62], [78, -54], [74, -68], [69, -82], [64, -70], [60, -56]]],
	["Calle del Molino", 4.2, [[120, -130], [124, -120], [128, -106], [131.5, -92], [134.6, -62], [135.4, -25], [134.4, 0]]],
	["Muelle de la Aduana", 4.2, [[120, 104], [116, 92], [111.5, 105], [110, 128], [108.2, 143], [103, 151], [99, 143], [97, 114], [94, 97], [90, 92]]],
	["Muelle de los Toneleros", 4.2, [[90, 59], [86, 70], [81, 83], [76, 76], [71, 62], [66, 68], [60, 82]]],
	["Calle de las Redes", 4.2, [[120, 130], [125, 124], [129, 113], [132.6, 88], [134.4, 46], [132.6, 0]]],
	["Calle de la Barca", 4.2, [[60, -114], [56, -110], [52, -113], [48, -95], [46, -50], [46.4, 0]]],
	["Calle del Farol", 4.2, [[60, 128], [56, 119], [51, 106], [46.6, 94], [43.8, 58], [44.4, 0]]],
]

## Se calculan una vez, al cargar el script, y ya no cambian: por eso se pueden leer desde varios hilos.
## Cada canal: {linea, nivel, fuera (metros de la ronda), media, agua}
static var canales: Array[Dictionary] = _traza_canales()
static var darsena: PackedVector2Array = _traza_darsena()
static var _lineas: Array[PackedVector2Array] = _traza_calles()
static var _casillas: Dictionary = _reparte()


static func contiene(p: Vector2) -> bool:
	return gajo(p, 1, DESDE, HASTA)


static func calles() -> Array:
	var lista := []
	for i in CALLES.size():
		lista.append([CALLES[i][0], _lineas[i], CALLES[i][1], Ensanche.Piso.LOSA])
	return lista


## Punto en grados y metros de la ronda
static func pt(grados: float, fuera: float) -> Vector2:
	var a := deg_to_rad(grados)
	return GranPlata.polar(GranPlata._ronda_ciudad(a) + fuera, a)


## Metros hacia afuera de la ronda
static func de_ronda(p: Vector2) -> float:
	return p.distance_to(GranPlata.CENTRO) - GranPlata._ronda_ciudad(angulo(p))


static func _traza_canales() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for item: Array in CANALES:
		var puntos := []
		for q: Array in item[2]:
			puntos.append(pt(q[0], q[1]))
		var linea := curva(puntos, 5.0)
		# El nivel va parejo entre punto y punto, según lo recorrido
		var marcas := PackedFloat32Array()
		var s := 0.0
		var k := 0
		var pasos := PackedFloat32Array([0.0])
		for i in range(1, linea.size()):
			pasos.append(pasos[i - 1] + linea[i - 1].distance_to(linea[i]))
		for q: Vector2 in puntos:
			var mejor := INF
			for i in range(k, linea.size()):
				var d := linea[i].distance_to(q)
				if d < mejor:
					mejor = d
					s = pasos[i]
			marcas.append(s)
		var nivel := PackedFloat32Array()
		k = 0
		for i in linea.size():
			while k < marcas.size() - 2 and pasos[i] > marcas[k + 1]:
				k += 1
			nivel.append(lerpf(item[2][k][2], item[2][k + 1][2], smoothstep(marcas[k], marcas[k + 1], pasos[i])))
		lista.append({"nombre": item[0], "linea": linea, "nivel": nivel, "media": float(item[1]), "agua": item[3]})
	return lista


static func _traza_darsena() -> PackedVector2Array:
	var poligono := PackedVector2Array()
	for q: Array in DARSENA:
		poligono.append(pt(q[0], q[1]))
	return poligono


static func _traza_calles() -> Array[PackedVector2Array]:
	var lista: Array[PackedVector2Array] = []
	for item: Array in CALLES:
		var puntos := []
		for q: Array in item[2]:
			puntos.append(pt(q[0], q[1]))
		lista.append(curva(puntos))
	return lista


## Qué tramos de canal pasan cerca de cada cuadro, para no revisarlos todos en cada punto
static func _reparte() -> Dictionary:
	var casillas := {}
	for c in canales.size():
		var linea: PackedVector2Array = canales[c]["linea"]
		for i in linea.size() - 1:
			var r := Vector2.ONE * (float(canales[c]["media"]) + 42.0)
			var lo := Vector2i(((linea[i].min(linea[i + 1]) - r) / CASILLA).floor())
			var hi := Vector2i(((linea[i].max(linea[i + 1]) + r) / CASILLA).floor())
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					var k := Vector2i(x, y)
					if not casillas.has(k):
						casillas[k] = []
					(casillas[k] as Array).append(Vector2i(c, i))
	return casillas


## Metros a la orilla del agua: negativo adentro. Lejos regresa 40
static func orilla(p: Vector2) -> float:
	var mejor := 40.0
	for e: Vector2i in _casillas.get(Vector2i((p / CASILLA).floor()), []):
		var linea: PackedVector2Array = canales[e.x]["linea"]
		var q := Geometry2D.get_closest_point_to_segment(p, linea[e.y], linea[e.y + 1])
		mejor = minf(mejor, q.distance_to(p) - float(canales[e.x]["media"]))
	return minf(mejor, _de_darsena(p))


static func _de_darsena(p: Vector2) -> float:
	var d := INF
	for i in darsena.size():
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, darsena[i], darsena[(i + 1) % darsena.size()]).distance_to(p))
	return -d if Geometry2D.is_point_in_polygon(p, darsena) else d


## Nivel de la calle junto al agua, revuelto con el relieve natural `y` al alejarse
static func nivel(p: Vector2, y: float) -> float:
	var cerca := {}
	for e: Vector2i in _casillas.get(Vector2i((p / CASILLA).floor()), []):
		var linea: PackedVector2Array = canales[e.x]["linea"]
		var a := linea[e.y]
		var b := linea[e.y + 1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_to(p) - float(canales[e.x]["media"])
		if d < 40.0 and (not cerca.has(e.x) or d < (cerca[e.x] as Vector2).x):
			var alturas: PackedFloat32Array = canales[e.x]["nivel"]
			cerca[e.x] = Vector2(d, lerpf(alturas[e.y], alturas[e.y + 1], a.distance_to(q) / maxf(0.01, a.distance_to(b))))
	var borde := _de_darsena(p)
	if borde < 40.0:
		cerca[-1] = Vector2(borde, DARSENA_NIVEL)
	if cerca.is_empty():
		return y
	var suma := 0.0
	var peso := 0.0
	var manda := 0.0
	for item: Vector2 in cerca.values():
		var w := pow(1.0 - smoothstep(6.0, 40.0, item.x), 2.0) + 0.0001
		suma += item.y * w
		peso += w
		manda = maxf(manda, 1.0 - smoothstep(16.0, 40.0, item.x))
	return lerpf(y, suma / peso, manda)


## Nivel del agua de un canal en un punto suyo
static func agua_de(c: int, p: Vector2) -> float:
	var fuera := de_ronda(p)
	for tope: Array in canales[c]["agua"]:
		if fuera < float(tope[0]):
			return tope[1]
	return DARSENA_AGUA


## Nivel del agua más cercana
static func agua(p: Vector2) -> float:
	var mejor := _de_darsena(p)
	var y := DARSENA_AGUA
	for e: Vector2i in _casillas.get(Vector2i((p / CASILLA).floor()), []):
		var linea: PackedVector2Array = canales[e.x]["linea"]
		var q := Geometry2D.get_closest_point_to_segment(p, linea[e.y], linea[e.y + 1])
		var d := q.distance_to(p) - float(canales[e.x]["media"])
		if d < mejor:
			mejor = d
			y = agua_de(e.x, q)
	return y


## Debajo de una calle no se excava: el puente va relleno
static func _bajo_calle(p: Vector2) -> bool:
	if absf(de_ronda(p)) < 8.5:
		return true
	var q := p - GranPlata.CENTRO
	for item: Vector2 in [Vector2(60.0, 6.5), Vector2(90.0, 8.5), Vector2(120.0, 6.5)]:
		if absf(q.cross(Vector2.from_angle(deg_to_rad(item.x)))) < item.y:
			return true
	for linea in _lineas:
		for i in linea.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, linea[i], linea[i + 1]).distance_squared_to(p) < 25.0:
				return true
	return false


static func relieve(p: Vector2, y: float) -> float:
	var calle := nivel(p, y)
	if orilla(p) > TALUD or _bajo_calle(p):
		return calle
	return minf(calle - HONDO, agua(p) - HONDO + 1.0)


## Junto al agua todo es piso; en los patios de atrás sale el pasto
static func pisado(p: Vector2) -> float:
	var d := orilla(p)
	var verde := smoothstep(-0.15, 0.5, sin(p.x * 0.047 + 0.8) * sin(p.y * 0.053 - 0.3) + 0.45 * sin(p.x * 0.11 - p.y * 0.09))
	return clampf(1.0 - verde * smoothstep(12.0, 26.0, d), 0.12, 1.0)
