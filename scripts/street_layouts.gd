class_name StreetLayouts
extends RefCounted

## Trazo de los cinco barrios que rompen la cuadrícula. Cada calle es una
## polilínea con su media anchura; StreetPlan la reparte al pavimento, al radar,
## al mapa, al tráfico y a la persecución. Las coordenadas son metros (X, Z).

## Centro histórico: jardín de los portales y su anillo de calles
const PLAZA := Vector2(130, -26)
const PLAZA_HALF := 21.0
## La Loma: cima del Cerro de la Cruz, altura extra y radio de la falda
const PEAK := Vector2(-290, -236)
const PEAK_RISE := 34.0
const PEAK_RADIUS := 128.0
## Lomas del Mar: punta con las mansiones y el mirador del faro
const POINT := Vector2(322, 318)
const POINT_RISE := 26.0
const POINT_RADIUS := 104.0
## Barrio Cobre: plaza del mercado
const MARKET := Vector2(-190, 262)
const MALL := Vector2(130, 78)
const GARAGE := Vector2(182, 78)
const WHEEL := Vector2(342, -105)
const CASINO := Vector2(293, 11)
const CABLE_LOW := Vector2(-181, -184)
const CABLE_HIGH := PEAK + Vector2(21, -10)
const MIRADOR_CANTERA := Vector2(-325, -261)
const REFINERY := Vector2(258, -335)
const CRUISE := Vector2(365, 40)
const BRIDGE_X := 312.0
const ARENA_LOT := Vector2(-130, -26)
const TERMINAL := Vector2(26, 390)
const DRIVE_IN := Vector2(-182, 390)
const CEMETERY := Vector2(-338, -390)
const MOTEL := Vector2(182, 390)
const PALACE := Vector2(-78, 78)
const HOSPITAL := Vector2(130, 182)
const FAIR := Vector2(130, 286)
const MINE := Vector2(-390, 234)
const DRIVEWAYS := [GARAGE, MINE, TERMINAL, DRIVE_IN, MOTEL, HOSPITAL]
const SIGHTS := {
	ARENA_LOT: "Arena Cobre", TERMINAL: "Central camionera", DRIVE_IN: "Autocinema",
	CEMETERY: "Panteón municipal", MOTEL: "Motel Sirena", PALACE: "Palacio de Gobierno",
	HOSPITAL: "Hospital General", FAIR: "Feria del Puerto", MINE: "Mina La Esperanza",
}
## Zona Fabril: eje del dren. La calzada del fondo baja DREN_DEPTH metros
const DREN := [Vector2(118, -290), Vector2(180, -292), Vector2(260, -286), Vector2(340, -292), Vector2(410, -290)]
## Zona bajo el nivel del mar que está seca: ahí no se dibuja el agua ni se ahoga nadie
const DREN_SECO := Rect2(112, -318, 304, 56)
const DREN_DEPTH := 7.0
const DREN_FLOOR := 9.0
const DREN_TOP := 17.0
const DREN_RAMP := 58.0
## Explanadas planas: centro, media anchura, margen de transición
## El cuarto valor es el punto cuyo relieve fija el nivel; sin él se usa el centro
const PADS := [
	[PLAZA, Vector2(30, 30), 28.0, PLAZA + Vector2(0, -24)],
	[PEAK, Vector2(16, 16), 18.0],
	[POINT, Vector2(15, 15), 20.0],
	[MARKET, Vector2(20, 16), 22.0],
	[MALL, Vector2(18.5, 18.5), 15.0],
	[GARAGE, Vector2(18.5, 18.5), 15.0],
	[WHEEL, Vector2(8, 17), 10.0],
	[CASINO, Vector2(11, 17), 9.0],
	[MIRADOR_CANTERA, Vector2(9, 9), 14.0],
	[REFINERY, Vector2(33, 17), 10.0],
	# Arena Cobre y el Autocinema van más arriba que el promedio de su manzana para
	# que las calles que suben al cerro no pasen de 20 %; el lado bajo queda en talud.
	[ARENA_LOT, Vector2(17, 17), 16.0, 21.0],
	[TERMINAL, Vector2(17, 17), 12.0],
	[DRIVE_IN, Vector2(17, 17), 14.0, 27.4],
	[CEMETERY, Vector2(17, 17), 14.0],
	[MOTEL, Vector2(17, 17), 12.0],
	[HOSPITAL, Vector2(17, 17), 14.0],
	[FAIR, Vector2(17, 17), 14.0],
	[MINE, Vector2(17, 17), 12.0],
	# Explanada del estadio, dentro del anillo vial. Va hundida en la cresta a
	# 23.5 m para que sus entradas desde la cuadrícula no pasen de 20 %.
	[Vector2(0, 260), Vector2(80, 66), 22.0, 23.5],
]


static func build(active: Array[int]) -> void:
	if StreetPlan.HISTORICO in active:
		_historico()
	if StreetPlan.CERRO in active:
		_cerro()
	if StreetPlan.POPULAR in active:
		_popular()
	if StreetPlan.FABRIL in active:
		_fabril()
	if StreetPlan.LOMAS in active:
		_lomas()


static func _road(points: Array, half_width: float, flag := 0) -> void:
	for p: Vector2 in [points[0], points[-1]]:
		StreetPlan.tap(p)
	StreetPlan.link(points, half_width, flag)


## Calle de pendiente pareja (ver StreetPlan.link_graded)
static func _climb(points: Array, half_width: float) -> void:
	for p: Vector2 in [points[0], points[-1]]:
		if p.x <= -415.0 or p.x >= 415.0 or p.y <= -415.0 or p.y >= 415.0 or _on_grid_line(p):
			StreetPlan.tap(p)
	StreetPlan.link_graded(points, half_width, func(at: Vector2) -> float: return CityGrid.level_y(at.x, at.y))


static func _on_grid_line(p: Vector2) -> bool:
	var pitch := CityGrid.PITCH
	return is_zero_approx(fposmod(p.x, pitch)) or is_zero_approx(fposmod(p.y, pitch))


static func polar(center: Vector2, radius: float, degrees: float) -> Vector2:
	return (center + Vector2.from_angle(deg_to_rad(degrees)) * radius).snapped(Vector2.ONE * 0.5)


## Tramo que cruza la falda de un cerro cambiando de radio y de ángulo a la vez
static func traverse(center: Vector2, r0: float, a0: float, r1: float, a1: float, steps: int) -> Array:
	var points := []
	for i in steps + 1:
		var t := float(i) / steps
		points.append(polar(center, lerpf(r0, r1, t), lerpf(a0, a1, t)))
	return points


## Media vuelta cerrada entre dos radios sobre el mismo ángulo
static func hairpin(center: Vector2, r0: float, r1: float, degrees: float, bulge: float) -> Array:
	var outward := Vector2.from_angle(deg_to_rad(degrees))
	var side := Vector2(-outward.y, outward.x) * signf(bulge)
	var a := center + outward * r0
	var b := center + outward * r1
	var points := []
	for i in range(1, 6):
		var t := float(i) / 6.0
		points.append((a.lerp(b, t) + side * absf(bulge) * sin(t * PI)).snapped(Vector2.ONE * 0.5))
	return points


# --- Centro histórico ------------------------------------------------------------

static func _historico() -> void:
	var h := PLAZA_HALF + StreetPlan.CALLE + 1.0
	var c := PLAZA
	var ring := [c + Vector2(-h, -h), c + Vector2(0, -h), c + Vector2(h, -h), c + Vector2(h, 0),
		c + Vector2(h, h), c + Vector2(0, h), c + Vector2(-h, h), c + Vector2(-h, 0)]
	StreetPlan.link(ring + [ring[0]], StreetPlan.CALLE)
	StreetPlan.loops.append(PackedVector2Array(ring))
	var walk := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		walk.append(c + corner * (PLAZA_HALF - 1.0))
	StreetPlan.walks.append(walk)
	# Calle Real: la diagonal entra por la esquina suroeste y sale al noreste
	_road([Vector2(52, 52), Vector2(78, 26), ring[6]], StreetPlan.AVENIDA - 1.0)
	var fork := Vector2(182.5, -78.5)
	_road([ring[2], fork, Vector2(208, -104)], StreetPlan.AVENIDA - 1.0)
	_road([Vector2(156, -104), Vector2(166, -92), fork], StreetPlan.ANGOSTA)
	# Las cuatro calles del jardín llegan torcidas, como las trazó el tiempo
	_road([Vector2(52, -26), Vector2(78, -23), ring[7]], StreetPlan.CALLE)
	_road([ring[3], Vector2(182, -30), Vector2(208, -26)], StreetPlan.CALLE)
	_road([Vector2(130, -104), Vector2(127, -80), ring[1]], StreetPlan.CALLE)
	_road([ring[5], Vector2(134, 26), Vector2(130, 52)], StreetPlan.CALLE)
	_road([Vector2(104, 52), Vector2(97, 34), ring[6]], StreetPlan.ANGOSTA)
	# Callejón del Beso, tan angosto que los balcones casi se tocan
	_climb([Vector2(52, -78), Vector2(66, -74), Vector2(74, -84), Vector2(88, -77), ring[0]], StreetPlan.CALLEJON)
	_climb([ring[4], Vector2(172, 14), Vector2(190, 11), Vector2(208, 26)], StreetPlan.CALLEJON)
	StreetPlan.loops.append(PackedVector2Array([Vector2(52, 52), Vector2(78, 26), ring[6], ring[7],
		Vector2(78, -23), Vector2(52, -26)]))


# --- La Loma: Cerro de la Cruz ------------------------------------------------------

static func _cerro() -> void:
	var p := PEAK
	# Subida de la Cruz: tres tramos con dos horquillas por la falda sur y un
	# remate a la explanada. Entre tramo y tramo quedan unos 20 m de ladera,
	# suficiente para que el talud no pase de 30 grados.
	var climb := []
	climb += traverse(p, 118, 62, 96, 148, 7)
	climb += hairpin(p, 96, 70, 152, 9.0)
	climb += traverse(p, 70, 150, 64, 40, 7)
	climb += hairpin(p, 64, 40, 36, -8.0)
	climb += traverse(p, 40, 40, 34, 150, 7)
	climb += [polar(p, 26, 153), polar(p, 19, 150)]
	_climb(climb, StreetPlan.CALLE)
	var foot: Vector2 = climb[0]
	_road([Vector2(-208, -104), Vector2(-214, -122), foot], StreetPlan.CALLE)
	_road([foot, Vector2(-192, -150), Vector2(-156, -156)], StreetPlan.CALLE)
	var west: Vector2 = climb[7]
	# Camino del Panteón: rodea la falda norte y baja a la avenida de la aduana
	var north := traverse(p, 104, -172, 104, -8, 10)
	_road([Vector2(-416, -268)] + north + [Vector2(-176, -228), Vector2(-156, -208)], StreetPlan.CALLE)
	_road([north[5], Vector2(-262, -350), Vector2(-260, -364)], StreetPlan.CALLE)
	_climb([west, polar(p, 98, 170), north[0]], StreetPlan.ANGOSTA)
	_climb([climb[26], polar(p, 46, 8), polar(p, 62, -24), polar(p, 84, -44), north[7]], StreetPlan.CALLEJON)
	var tour: Array = [foot, Vector2(-192, -150), Vector2(-156, -156), Vector2(-156, -208), Vector2(-176, -228)]
	var back := north.duplicate()
	back.reverse()
	tour += back
	tour += [polar(p, 98, 170), west]
	for i in range(6, 0, -1):
		tour.append(climb[i])
	StreetPlan.loops.append(PackedVector2Array(tour))
	# Escalinatas rectas que cortan las curvas para quien va a pie
	for degrees: float in [100.0, 128.0, 70.0]:
		StreetPlan.stairs.append([polar(p, 112, degrees), polar(p, 18, degrees), 3.4])
	StreetPlan.walks.append(PackedVector2Array([polar(p, 12, 0), polar(p, 12, 90), polar(p, 12, 180), polar(p, 12, 270)]))


# --- Barrio Cobre --------------------------------------------------------------------

static func _popular() -> void:
	# Calzada de los Mineros: la diagonal que baja del cerro al estadio
	var calzada := [Vector2(-104, 104), Vector2(-150, 142), Vector2(-206, 186), Vector2(-246, 238),
		Vector2(-292, 296), Vector2(-332, 334), Vector2(-364, 364)]
	_road(calzada, StreetPlan.AVENIDA)
	# Calle del Tianguis: angosta, con puestos a los dos lados
	var tianguis := [Vector2(-104, 208), Vector2(-136, 214), Vector2(-170, 208), Vector2(-206, 186)]
	_road(tianguis, StreetPlan.ANGOSTA)
	# Avenida Obrera cruza la calzada y sigue hasta la orilla sur
	var obrera := [Vector2(-260, 104), Vector2(-262, 150), Vector2(-252, 200), calzada[3],
		Vector2(-230, 300), Vector2(-208, 364)]
	_road(obrera, StreetPlan.CALLE)
	# Calle del mercado alrededor de la plaza
	var m := MARKET
	var square := [m + Vector2(-26, -22), m + Vector2(26, -22), m + Vector2(26, 22), m + Vector2(-26, 22)]
	StreetPlan.link(square + [square[0]], StreetPlan.CALLE)
	StreetPlan.link([calzada[3], square[0]], StreetPlan.CALLE)
	_road([square[2], Vector2(-150, 300), Vector2(-104, 312)], StreetPlan.CALLE)
	_road([square[1], Vector2(-140, 236), Vector2(-104, 260)], StreetPlan.ANGOSTA)
	_road([square[3], Vector2(-200, 320), Vector2(-182, 364)], StreetPlan.ANGOSTA)
	StreetPlan.loops.append(PackedVector2Array(square))
	StreetPlan.walks.append(PackedVector2Array([m + Vector2(-17, -13), m + Vector2(17, -13), m + Vector2(17, 13), m + Vector2(-17, 13)]))
	StreetPlan.walks.append(PackedVector2Array(tianguis + [Vector2(-172, 200), Vector2(-136, 206)]))
	# Callejones que se cuelan entre las casas
	_road([calzada[1], Vector2(-150, 176), tianguis[1]], StreetPlan.CALLEJON)
	_road([Vector2(-364, 208), Vector2(-322, 214), Vector2(-292, 204), obrera[2]], StreetPlan.CALLEJON)
	_road([Vector2(-364, 156), Vector2(-318, 160), obrera[1]], StreetPlan.ANGOSTA)
	_road([calzada[4], Vector2(-310, 254), Vector2(-322, 214)], StreetPlan.CALLEJON)
	_road([obrera[4], Vector2(-262, 330), Vector2(-260, 364)], StreetPlan.CALLEJON)
	_road([calzada[2], Vector2(-212, 150), Vector2(-208, 104)], StreetPlan.CALLEJON)
	_road([Vector2(-312, 364), Vector2(-300, 340), calzada[4]], StreetPlan.CALLEJON)
	StreetPlan.loops.append(PackedVector2Array([calzada[0], calzada[1], calzada[2], calzada[3], obrera[2],
		obrera[1], Vector2(-260, 104), Vector2(-208, 104), Vector2(-156, 104)]))


# --- Zona Fabril -------------------------------------------------------------------

static func _fabril() -> void:
	# Calzada del dren: va por el fondo del canal y pasa bajo dos puentes
	var dren: Array = DREN.duplicate()
	_road([Vector2(104, -290)] + dren + [Vector2(416, -290)], StreetPlan.CALLE, StreetPlan.SUNKEN)
	# Avenidas que cruzan el dren por puente
	for x: float in [208.0, 312.0]:
		var span := _dren_span(x)
		_road([Vector2(x, -416), Vector2(x, -360), Vector2(x, span.x)], StreetPlan.AVENIDA)
		StreetPlan.link([Vector2(x, span.x), Vector2(x, span.y)], StreetPlan.AVENIDA, StreetPlan.DECK)
		StreetPlan.decks.append([Vector2(x, span.x), Vector2(x, span.y), StreetPlan.AVENIDA + 1.2])
		_road([Vector2(x, span.y), Vector2(x, -226), Vector2(x, -156)], StreetPlan.AVENIDA)
	# Calle de los Fundidores al norte y avenida de la aduana al sur, con curvas suaves
	_road([Vector2(104, -364), Vector2(156, -360), Vector2(208, -360), Vector2(262, -366),
		Vector2(312, -360), Vector2(366, -372), Vector2(416, -376)], StreetPlan.CALLE)
	_road([Vector2(104, -208), Vector2(156, -218), Vector2(208, -226), Vector2(260, -230),
		Vector2(312, -226), Vector2(366, -234), Vector2(416, -236)], StreetPlan.AVENIDA)
	# Vía del ferrocarril: la diagonal de servicio que lleva a la bahía
	_road([Vector2(260, -230), Vector2(282, -190), Vector2(300, -156)], StreetPlan.CALLE)
	_road([Vector2(156, -416), Vector2(150, -388), Vector2(156, -360)], StreetPlan.CALLEJON)
	_road([Vector2(366, -372), Vector2(372, -400), Vector2(364, -416)], StreetPlan.CALLEJON)
	StreetPlan.loops.append(PackedVector2Array([Vector2(208, -360), Vector2(262, -366), Vector2(312, -360),
		Vector2(312, _dren_span(312.0).x), Vector2(312, _dren_span(312.0).y), Vector2(312, -226),
		Vector2(260, -230), Vector2(208, -226), Vector2(208, _dren_span(208.0).y), Vector2(208, _dren_span(208.0).x)]))


## Orillas del dren sobre la vertical x: z norte y z sur donde se apoya el puente
static func _dren_span(x: float) -> Vector2:
	var center := dren_axis(Vector2(x, -290))
	var half := DREN_TOP + 3.0
	return Vector2(center.y - half, center.y + half).snapped(Vector2.ONE * 0.5)


## Punto del eje del dren más cercano y avance a lo largo del eje en metros
static func dren_axis(p: Vector2) -> Vector2:
	var best := INF
	var result := p
	for i in range(1, DREN.size()):
		var a: Vector2 = DREN[i - 1]
		var b: Vector2 = DREN[i]
		var at := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := at.distance_squared_to(p)
		if d < best:
			best = d
			result = at
	return result


## Profundidad del dren bajo el terreno natural en p (0 fuera del canal)
static func dren_depth(p: Vector2) -> float:
	if p.x < 90.0 or p.x > 430.0 or p.y < -330.0 or p.y > -250.0:
		return 0.0
	var best := INF
	var along := 0.0
	var walked := 0.0
	for i in range(1, DREN.size()):
		var a: Vector2 = DREN[i - 1]
		var b: Vector2 = DREN[i]
		var at := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := at.distance_to(p)
		if d < best:
			best = d
			along = walked + a.distance_to(at)
		walked += a.distance_to(b)
	# Rampas en los dos extremos y un talud de concreto a cada lado
	var first: Vector2 = DREN[0]
	var last: Vector2 = DREN[-1]
	if p.x < first.x:
		along = -first.distance_to(p)
	if p.x > last.x:
		along = walked + last.distance_to(p)
	var ramp := smoothstep(-6.0, DREN_RAMP, along) * smoothstep(-6.0, DREN_RAMP, walked - along)
	var bank := 1.0 - smoothstep(DREN_FLOOR, DREN_TOP, best)
	return DREN_DEPTH * ramp * bank


# --- Lomas del Mar ----------------------------------------------------------------

static func _lomas() -> void:
	var p := POINT
	# Camino del Faro: sube en tres tramos hasta el mirador de la punta
	var climb := []
	climb += traverse(p, 100, -130, 76, -200, 6)
	climb += hairpin(p, 76, 54, -204, -8.0)
	climb += traverse(p, 54, -200, 40, -90, 6)
	climb += hairpin(p, 40, 24, -86, 7.0)
	climb += traverse(p, 24, -90, 15, -170, 3)
	_climb(climb, StreetPlan.CALLE)
	var foot: Vector2 = climb[0]
	_road([Vector2(260, 156), Vector2(262, 192), foot], StreetPlan.CALLE)
	# Costera: bordea el mar por la orilla este y vuelve a la bahía
	var coast := [Vector2(364, 156), Vector2(388, 196), Vector2(402, 250), Vector2(398, 318),
		Vector2(388, 372), Vector2(364, 416)]
	_road(coast, StreetPlan.CALLE)
	# Paseo de las Buganvilias: corta la falda oeste con dos cerradas
	var paseo := [Vector2(208, 260), Vector2(232, 270), polar(p, 94, 168), polar(p, 96, 140),
		polar(p, 98, 116), Vector2(300, 416)]
	_road(paseo, StreetPlan.CALLE)
	_road([Vector2(208, 364), Vector2(240, 360), paseo[4]], StreetPlan.CALLE)
	_road([foot, polar(p, 104, -100), polar(p, 100, -60), coast[1]], StreetPlan.CALLE)
	_climb([climb[8], polar(p, 70, -150), polar(p, 66, -176)], StreetPlan.ANGOSTA)
	StreetPlan.link([paseo[3], polar(p, 74, 130), polar(p, 70, 100)], StreetPlan.ANGOSTA)
	StreetPlan.link([coast[3], polar(p, 66, 10), polar(p, 58, 40)], StreetPlan.ANGOSTA)
	StreetPlan.loops.append(PackedVector2Array([Vector2(260, 156), Vector2(262, 192), foot,
		polar(p, 104, -100), polar(p, 100, -60), coast[1], coast[0]]))
	StreetPlan.walks.append(PackedVector2Array(coast.slice(0, 5)))


## Cerradas al final de cada calle angosta de las Lomas, con su glorieta
static func culs_de_sac() -> Array[Vector2]:
	var p := POINT
	return [polar(p, 66, -176), polar(p, 70, 100), polar(p, 58, 40)]
