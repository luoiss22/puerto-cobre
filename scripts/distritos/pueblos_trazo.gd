extends "res://scripts/distritos/base_trazo.gd"

## Los cuatro pueblos de los campos y las granjas que hay entre ellos.
## Cada pueblo se traza en sus propias coordenadas: x a lo largo de la muralla (hacia donde crece el ángulo) y
## y hacia afuera, en metros desde su centro.

const NOMBRE := "PUEBLOS DE LOS CAMPOS"
enum { ROBLE, GRIS, CAL, VIENTO }
const NOMBRES := ["EL ROBLE VIEJO", "PEÑA GRIS", "CALICANTO", "VUELTA DEL VIENTO"]
const CENTROS := [Vector2(1901.6, -916.2), Vector2(5102.0, 727.9), Vector2(2992.4, 1399.4), Vector2(4221.4, -1262.6)]
const GRADOS := [207.0, 27.4, 112.0, 298.0]
const RADIOS := [106.0, 102.0, 122.0, 132.0]

## Nivel del prado de El Roble Viejo, y del agua antes y después del molino
const PRADO_Y := 9.0
const ESTANQUE_Y := 8.35
const ARROYO_Y := 7.6
const ESTANQUE := Vector2(-15, -11)
const ESTANQUE_MEDIO := Vector2(15, 9)
const CIENEGA := Vector2(-66, -66)
const ARROYO := [Vector2(-29, -10), Vector2(-46, -9), Vector2(-60, -8), Vector2(-71, -19), Vector2(-72.5, -36), Vector2(-68, -49), Vector2(-67, -62)]
const LOMA_Y := 25.5
const LOMA_CIMA := Vector2(0, 0)

## [centro, nombre]; cada una tiene su camino de terracería
const GRANJAS := [
	[Vector2(2228, -1118), "GRANJA LA BECERRA"], [Vector2(2349, -1429), "GRANJA LOS TRIGALES"], [Vector2(5098, 375), "GRANJA EL PASTOR"], [Vector2(4705, 987), "GRANJA DOS SILOS"],
	[Vector2(4061, 1331), "GRANJA SANTA RITA"], [Vector2(2881, -1436), "GRANJA LA HERRADURA"], [Vector2(3350, 1404), "GRANJA EL COLUMPIO"], [Vector2(5264, 206), "GRANJA LA ESPERA"],
	[Vector2(4536, 1253), "GRANJA LAS GALLINAS"], [Vector2(3832, 1515), "GRANJA LOS MANZANOS"], [Vector2(2577, 754), "GRANJA LA SOMBRA"], [Vector2(3153, -1557), "GRANJA EL ALMIAR"],
	[Vector2(3786, -1348), "GRANJA MEDIO SOL"], [Vector2(4575, -1125), "GRANJA LAS TRES HERMANAS"], [Vector2(4750, -848), "GRANJA EL POTRERO"], [Vector2(5135, -476), "GRANJA LA CALABAZA"]]
const GRANJA_RADIO := 35.0


# --- Coordenadas --------------------------------------------------------------------------

## Punto del mundo para (x, y) de un pueblo
static func lugar(k: int, x: float, y: float) -> Vector2:
	return (CENTROS[k] as Vector2) + rumbo(k, x, y)


static func rumbo(k: int, x: float, y: float) -> Vector2:
	var a := deg_to_rad(GRADOS[k])
	return Vector2(-sin(a), cos(a)) * x + Vector2(cos(a), sin(a)) * y


## Lo contrario de lugar()
static func adentro(k: int, p: Vector2) -> Vector2:
	var a := deg_to_rad(GRADOS[k])
	var q := p - (CENTROS[k] as Vector2)
	return Vector2(q.dot(Vector2(-sin(a), cos(a))), q.dot(Vector2(cos(a), sin(a))))


## Punto a `aparte` metros de la Ronda de los Campos (positivo hacia afuera)
static func junto_ronda(grados: float, aparte: float) -> Vector2:
	var a := deg_to_rad(grados)
	return GranPlata.polar(GranPlata._ronda_campos(a) + aparte, a)


## La y de la Ronda de los Campos a la altura x de un pueblo
static func ronda_en(k: int, x: float) -> Vector2:
	var y := 0.0
	for i in 5:
		var p := lugar(k, x, y)
		var a := angulo(p)
		y += GranPlata.CENTRO.distance_to(GranPlata.polar(GranPlata._ronda_campos(a), a)) - GranPlata.CENTRO.distance_to(p)
	return Vector2(x, y)


## El pueblo que manda en un punto, o -1
static func pueblo(p: Vector2) -> int:
	for k in 4:
		var q := p - (CENTROS[k] as Vector2)
		if absf(q.x) < RADIOS[k] and absf(q.y) < RADIOS[k] and q.length() < RADIOS[k]:
			return k
	return -1


static func granja(p: Vector2) -> int:
	for k in GRANJAS.size():
		var q := p - (GRANJAS[k][0] as Vector2)
		if absf(q.x) < GRANJA_RADIO and absf(q.y) < GRANJA_RADIO and q.length() < GRANJA_RADIO:
			return k
	return -1


static func contiene(p: Vector2) -> bool:
	return (pueblo(p) >= 0 or granja(p) >= 0) and GranPlata.del_muro(1, p) > 95.0 and GranPlata.del_muro(0, p) < -36.0


static func nombre_en(p: Vector2) -> String:
	var k := pueblo(p)
	if k >= 0:
		return NOMBRES[k]
	k = granja(p)
	return GRANJAS[k][1] if k >= 0 else ""


# --- Calles -------------------------------------------------------------------------------

static func _linea(k: int, puntos: Array, paso := 9.0) -> PackedVector2Array:
	var l := []
	for q: Vector2 in puntos:
		l.append(lugar(k, q.x, q.y))
	return curva(l, paso)


## La vuelta al prado: nace en la ronda y se cierra sobre sí misma
static func prado() -> PackedVector2Array:
	var entrada := _linea(ROBLE, [ronda_en(ROBLE, 20), Vector2(15, -78), Vector2(3, -60), Vector2(2, -41)])
	return entrada + _linea(ROBLE, [Vector2(2, -41), Vector2(28, -36), Vector2(46, -16), Vector2(45, 12), Vector2(26, 31), Vector2(-4, 34), Vector2(-33, 26), Vector2(-48, 7), Vector2(-43, -20), Vector2(-24, -36), Vector2(2, -41)]).slice(1)


## Punto de la calle en espiral de Peña Gris: 0 abajo y 1 en el atrio
static func espiral(t: float) -> Vector2:
	var a := deg_to_rad(-118.0 + 470.0 * t)
	return LOMA_CIMA + Vector2.from_angle(a) * lerpf(58.0, 21.5, pow(t, 0.92))


static func calles() -> Array:
	var tierra := Ensanche.Piso.TERRACERIA
	var losa := Ensanche.Piso.LOSA
	var cuesta := PackedVector2Array()
	for q in curva([lugar(GRIS, -46, ronda_en(GRIS, -46).y), lugar(GRIS, -40, -64), lugar(GRIS, espiral(0.0).x, espiral(0.0).y)], 8.0):
		cuesta.append(q)
	for i in range(1, 41):
		var q := espiral(i / 40.0)
		cuesta.append(lugar(GRIS, q.x, q.y))
	var lista := [
		["Vuelta del Prado", prado(), StreetPlan.ANGOSTA, tierra],
		["Camino del Molino", _linea(ROBLE, [Vector2(-33, 26), Vector2(-52, 40), Vector2(-78, 37), Vector2(-95, 14), Vector2(-100, -30), Vector2(-97, -70), ronda_en(ROBLE, -94)]), StreetPlan.ANGOSTA, tierra],
		["Calle de los Leñadores", _linea(ROBLE, [Vector2(46, -16), Vector2(62, -23), Vector2(80, -17), Vector2(96, -19)]), StreetPlan.ANGOSTA, tierra],
		["Cuesta de San Telmo", cuesta, StreetPlan.CALLEJON, losa],
		["Bajada de los Canteros", _linea(GRIS, [espiral(0.15), Vector2(48, -44), Vector2(63, -40), Vector2(80, -36)]), StreetPlan.CALLEJON, losa],
		["Calle del Pozo", _linea(CAL, [ronda_en(CAL, -74), Vector2(-60, -42), Vector2(-40, -21), Vector2(-14, -17), Vector2(16, -19), Vector2(40, -29), Vector2(54, -46), ronda_en(CAL, 60)]), StreetPlan.ANGOSTA, tierra],
		["Callejón de la Cal", _linea(CAL, [Vector2(20, -20), Vector2(30, 2), Vector2(50, 18), Vector2(74, 14), Vector2(90, -12), Vector2(97, -40), ronda_en(CAL, 99)]), StreetPlan.CALLEJON, tierra],
		["Camino de la Noria", _linea(CAL, [ronda_en(CAL, 6), Vector2(3, -78), Vector2(-14, -101), Vector2(-46, -104), Vector2(-86, -88), ronda_en(CAL, -100)]), StreetPlan.CALLEJON, tierra],
		["Calle de los Colores", curva([junto_ronda(293.0, 0), junto_ronda(293.9, 17), junto_ronda(295.2, 36), junto_ronda(296.8, 45), junto_ronda(298.6, 45), junto_ronda(300.0, 40), junto_ronda(301.5, 27), junto_ronda(302.7, 11), junto_ronda(303.4, 0)]), StreetPlan.ANGOSTA, losa],
	]
	for k in GRANJAS.size():
		var c: Vector2 = GRANJAS[k][0]
		var a := angulo(c)
		var pie := GranPlata.polar(GranPlata._ronda_campos(a), a)
		var lado := (c - pie).orthogonal().normalized() * pie.distance_to(c) * (0.1 if k % 2 else -0.1)
		lista.append(["Camino de la " + (GRANJAS[k][1] as String).capitalize(), curva([pie, pie.lerp(c, 0.4) + lado, c + (pie - c).normalized() * 13.0]), StreetPlan.CALLEJON, tierra])
	return lista


# --- Relieve ------------------------------------------------------------------------------

## Metros de un punto (en coordenadas del pueblo) al eje del arroyo
static func arroyo(q: Vector2) -> float:
	var d := INF
	for i in ARROYO.size() - 1:
		d = minf(d, Geometry2D.get_closest_point_to_segment(q, ARROYO[i], ARROYO[i + 1]).distance_to(q))
	return d


## 0 en el centro del estanque, 1 en su orilla
static func estanque(q: Vector2) -> float:
	var v := (q - ESTANQUE) / ESTANQUE_MEDIO
	return v.length() * (1.0 + 0.07 * sin(v.angle() * 3.0 + 1.0))


static func cienega(q: Vector2) -> float:
	return ((q - CIENEGA) / Vector2(13, 10)).length()


## Donde hay agua en El Roble Viejo no cabe nada
static func mojado(q: Vector2) -> bool:
	return estanque(q) < 1.12 or cienega(q) < 1.1 or arroyo(q) < 4.4


static func relieve(p: Vector2, y: float) -> float:
	var k := pueblo(p)
	if k < 0:
		return y
	var q := adentro(k, p)
	var d := q.length()
	match k:
		ROBLE:
			var llano := PRADO_Y + 0.3 * sin(q.x * 0.07) * sin(q.y * 0.06 + 1.0) - 0.006 * q.x
			var fin := lerpf(llano, y, smoothstep(66.0, 100.0, d))
			fin = lerpf(PRADO_Y - 2.0, fin, smoothstep(0.7, 1.3, estanque(q)))
			fin = lerpf(ARROYO_Y - 1.0, fin, smoothstep(0.7, 1.35, cienega(q)))
			return minf(fin, lerpf(ARROYO_Y - 1.0, fin, smoothstep(1.8, 10.0, arroyo(q))))
		GRIS:
			var base := lerpf(9.0, y, smoothstep(58.0, 98.0, d))
			return lerpf(LOMA_Y, base, smoothstep(17.0, 72.0, q.distance_to(LOMA_CIMA)))
		CAL:
			return lerpf(8.4 - 0.012 * q.y, y, smoothstep(50.0, 108.0, d))
		_:
			# Baja parejo hacia afuera, de lado a lado de la calle
			return lerpf(8.6 - 0.030 * q.y, y, smoothstep(44.0, 76.0, absf(q.y)) if d < 100.0 else maxf(smoothstep(44.0, 76.0, absf(q.y)), smoothstep(100.0, 130.0, d)))


static func pisado(p: Vector2) -> float:
	var k := pueblo(p)
	if k < 0:
		k = granja(p)
		return 0.95 * (1.0 - smoothstep(13.0, 23.0, p.distance_to(GRANJAS[k][0]))) if k >= 0 else 0.0
	var q := adentro(k, p)
	var d := q.length()
	match k:
		ROBLE:
			return 0.0 if q.y > -80.0 else 0.6
		GRIS:
			# Tierra junto a la calle y en el atrio; lo demás de la loma es pasto
			var cerca := maxf(0.0, d - 20.0)
			var g := rad_to_deg((q - LOMA_CIMA).angle()) + 118.0
			for n in 3:
				var t := (g + 360.0 * (n - 1)) / 470.0
				if t >= 0.0 and t <= 1.0:
					cerca = minf(cerca, absf(d - lerpf(58.0, 21.5, pow(t, 0.92))))
			return 0.9 * (1.0 - smoothstep(6.0, 13.0, cerca)) if q.y > -62.0 else 0.7 * (1.0 - smoothstep(60.0, 90.0, absf(q.x)))
		CAL:
			# Los surcos de las huertas quedan del otro lado de la ronda
			return 1.0 - smoothstep(-62.0, -68.0, q.y) * smoothstep(12.0, 20.0, q.distance_to(Vector2(-38, -84))) if q.y > -110.0 else 0.0
		_:
			return 0.95 * (1.0 - smoothstep(62.0, 72.0, absf(q.y))) if q.y > -26.0 else 0.0
