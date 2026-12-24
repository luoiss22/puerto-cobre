class_name Isla
extends RefCounted

## Isla Plata: al oriente de Puerto Cobre, unida por los puentes del Estrecho y del Sur.
## Aquí viven el relieve natural de la isla y del estrecho, el trazo de sus calles y sus barrios.
## CityGrid toma de aquí la altura fuera de la ciudad, y StreetPlan recibe las calles para el
## radar, el mapa, el tráfico y la persecución. Las coordenadas son metros del mundo (X, Z).
##
## Ambos cruces nacen en la avenida oriental del mapa completo de 16 manzanas.

## Nivel del mar y fondo del estrecho
const SEA_Y := -1.6
const SEABED := -12.0
## Cima del Cerro del Mirador y radio de su falda
const PEAK := Vector2(1300, 30)
const PEAK_RISE := 54.0
const PEAK_RADIUS := 250.0
## Centro aproximado y radio medio de la costa
const CENTER := Vector2(1125, 0)
## Explanada ganada al mar donde está el distrito financiero
const DISTRICT_LEVEL := 4.0
## Cota de los muelles del norte
const DOCK_LEVEL := 2.6
## Malecón recto del oeste, frente a Puerto Cobre
const SEAWALL_X := 815.0
## Muelles rectos del norte
const DOCK_Z := -300.0
## Puente del Estrecho: de la avenida del borde oriente a la esquina norte del distrito. El del Sur
## llega a la otra punta, junto a la playa: 300 m entre los dos, con la bahía de la marina en medio
const BRIDGE_CITY := Vector2(416, -156)
const BRIDGE_START := Vector2(440, -150)
const BRIDGE_END := Vector2(830, -150)
const BRIDGE_RISE := 13.0
const BRIDGE_HALF := 8.6
const BRIDGE_SPANS := 26
const BRIDGE_STEPS := BRIDGE_SPANS * 3
const WALK_OFFSET := BRIDGE_HALF - 1.5
const SOUTH_Z := 150.0
const BRIDGE_ROWS := [BRIDGE_START.y, SOUTH_Z]
const SOUTH_CITY := Vector2(416, 156)
## Faro en la punta del acantilado oriente
const LIGHTHOUSE := Vector2(1434, 86)
## Observatorio de la cumbre
const SUMMIT := Vector2(1300, 30)

## Rectángulo que cubre la isla, el puente y el estrecho con fondo firme
const BOUNDS := Rect2(440, -420, 1060, 840)
const CACHE_CELL := 2.0

## Destinos y glorieta del acceso sur.
const ROTONDA := Vector2(970, 75)
const PLACES := {
	"Marina del Nácar": Vector2(800, 24),
	"Bolsa de Plata": Vector2(970, -126),
	"Aguja Plata · H": Vector2(971, -25),
	"Paseo Ámbar": Vector2(890, 25),
	"Vértice Motors": Vector2(991, 25),
	"Club Órbita": Vector2(1034, -8),
	"Estacionamiento": Vector2(874, 74),
	"Mercado de la Lonja": Vector2(970, -210),
	"Casino Marea": Vector2(959, 151),
	"Club Bruma": Vector2(1064, 240),
}
const DISTRICT_X := [850.0, 930.0, 1010.0]
const DISTRICT_Z := [-150.0, -100.0, -52.0, 0.0, 50.0, 100.0]
## Calles transversales del distrito con ancho de avenida
const AVENUE_ROWS := [-52.0, 100.0]

## Barrios: los ids siguen a los de StreetPlan
enum { DISTRITO = 11, MUELLES, TERRAZAS, MIRADOR, COSTA }
const AREAS := {
	DISTRITO: Rect2(818, -172, 232, 296),
	MUELLES: Rect2(840, -330, 470, 158),
	TERRAZAS: Rect2(1050, -172, 200, 470),
	MIRADOR: Rect2(1250, -172, 220, 450),
	COSTA: Rect2(818, 124, 232, 220),
}
const NAMES := {
	DISTRITO: "DISTRITO PLATA", MUELLES: "LOS ALMACENES", TERRAZAS: "LAS TERRAZAS",
	MIRADOR: "CERRO DEL MIRADOR", COSTA: "PLAYA BRUMA",
}
const MAP_COLORS := {
	DISTRITO: "6d6a72", MUELLES: "6a4b40", TERRAZAS: "6e5a4e", MIRADOR: "3f5a3c", COSTA: "a8987a",
}

static var enabled := false
static var _bridge_profiles := {}
static var _cache := PackedFloat32Array()
static var _cache_count := Vector2i.ZERO
## Tramos de calle de la isla dentro de StreetPlan.segments: [primero, último + 1]
static var street_range := Vector2i.ZERO
## Recorridos del tráfico con el carril ya desplazado a la derecha
static var traffic: Array[PackedVector2Array] = []
## Recorridos de peatones
static var walks: Array[PackedVector2Array] = []
## Ejes de las calles con nombre, para letreros y para colocar edificios
static var spiral: PackedVector2Array
static var rings: Array[PackedVector2Array] = []
static var docks_road: PackedVector2Array
static var coast_road: PackedVector2Array
## Escalinatas a pie entre terrazas: [desde, hasta, ancho]
static var stairs: Array[Array] = []


static func refresh() -> void:
	enabled = CityGrid.blocks_per_side() == 16 and Ajustes.entero("mapa", "isla") != 0


static func contains(p: Vector2) -> bool:
	return enabled and BOUNDS.has_point(p)


## Barrio de la isla en p, o -1
## Pasto de parque en la orilla oriente del distrito y en la franja entre el distrito y la playa
static func park(p: Vector2) -> bool:
	if not enabled:
		return false
	if p.x > 1017.0 and p.x < 1050.0 and p.y > -146.0 and p.y < 124.0:
		return true
	# La orilla del pasto ondula para que la arena no empiece en línea recta
	var edge := 168.0 + 9.0 * sin(p.x * 0.045) + 5.0 * sin(p.x * 0.13 + 1.7)
	return p.y > 108.0 and p.y < edge and p.x > 826.0 and p.x < 1050.0 and shore(p) > 8.0


static func zone(p: Vector2) -> int:
	if not enabled:
		return -1
	for id: int in AREAS:
		if (AREAS[id] as Rect2).has_point(p):
			return id
	return -1


# --- Relieve ------------------------------------------------------------------------------

## Distancia a la costa: positiva tierra adentro y negativa mar adentro
static func shore(p: Vector2) -> float:
	var r := p - CENTER
	var a := r.angle()
	var radius := 302.0 + 22.0 * sin(2.0 * a + 1.0) + 14.0 * sin(3.0 * a - 0.6) + 8.0 * sin(5.0 * a + 2.0)
	var s := radius - r.length()
	# El malecón del distrito es recto: tablestaca frente a Puerto Cobre
	var west := (1.0 - smoothstep(182.0, 226.0, absf(p.y + 20.0))) * (1.0 - smoothstep(930.0, 1010.0, p.x))
	s = lerpf(s, p.x - SEAWALL_X, west)
	# Los muelles del norte también son rectos
	var north := (1.0 - smoothstep(170.0, 240.0, absf(p.x - 1075.0))) * (1.0 - smoothstep(-200.0, -150.0, p.y))
	s = lerpf(s, p.y - DOCK_Z, north)
	return s


## Cuánto de cada orilla es muro (malecón y muelles) en vez de playa o acantilado
static func _seawall(p: Vector2) -> float:
	var west := (1.0 - smoothstep(182.0, 226.0, absf(p.y + 20.0))) * (1.0 - smoothstep(930.0, 1010.0, p.x))
	var north := (1.0 - smoothstep(170.0, 240.0, absf(p.x - 1075.0))) * (1.0 - smoothstep(-200.0, -150.0, p.y))
	return maxf(west, north)


static func _hill(p: Vector2) -> float:
	var t := p.distance_to(PEAK) / PEAK_RADIUS
	if t >= 1.0:
		return 0.0
	var bump := 1.0 - t * t
	# Un lomo bajo baja hacia el sureste y deja una cañada antes de la playa
	return PEAK_RISE * bump * bump


## Relieve natural de la isla y del fondo del estrecho, sin calles
static func natural_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var s := shore(p)
	var wall := _seawall(p)
	# Fondo: baja rápido junto a los muros y en pendiente suave frente a las playas
	if s < 0.0:
		var slope := lerpf(0.09, 0.6, wall)
		return maxf(SEABED, SEA_Y - 0.7 + s * slope)
	# Del distrito a los muelles el piso baja en rampa suave, sin escalón
	var flat := lerpf(DISTRICT_LEVEL, DOCK_LEVEL, smoothstep(0.0, 1.0, clampf((-150.0 - p.y) / 70.0, 0.0, 1.0)))
	var hill := _hill(p)
	# Las ondulaciones solo fuera de las explanadas
	var rolling := 1.6 * sin(x * 0.021 + 1.3) * sin(z * 0.017 - 0.4) * smoothstep(0.0, 18.0, hill)
	var land := flat + hill + rolling
	# El oriente cae en acantilado; el sur y el poniente en playa o muro
	var east := smoothstep(0.15, 0.75, (p - CENTER).normalized().x) * smoothstep(8.0, 22.0, hill)
	var reach := lerpf(lerpf(34.0, 3.0, wall), 6.0, east)
	var edge := lerpf(SEA_Y - 0.5, flat if wall > 0.5 else SEA_Y + 0.9, wall)
	return lerpf(edge, land, smoothstep(0.0, reach, s))


## Altura alrededor de la ciudad: la orilla del muro baja hasta el fondo del mar
static func outer_y(x: float, z: float, city_edge: float) -> float:
	var b := CityGrid.border()
	var out := maxf(absf(x), absf(z)) - b
	var sea := Costa.outer(Vector2(x, z), city_edge) if Costa.activa() else lerpf(city_edge, SEABED, smoothstep(2.0, 70.0, out))
	if Ensanche.contains(Vector2(x, z)):
		sea = Ensanche.relieve(Vector2(x, z), city_edge, sea)
	if Volcan.enabled and z > b and Volcan.BOUNDS.has_point(Vector2(x, z)):
		sea = maxf(sea, Volcan.natural_y(x, z))
	if enabled and x > b:
		return maxf(maxf(sea, natural_y(x, z)), GranPlata.relieve(Vector2(x, z)))
	return sea


# --- Altura horneada ----------------------------------------------------------------------

static func bake(shaped: Callable) -> void:
	_cache = PackedFloat32Array()
	if not enabled:
		return
	var count := Vector2i(ceili(BOUNDS.size.x / CACHE_CELL) + 1, ceili(BOUNDS.size.y / CACHE_CELL) + 1)
	var heights := PackedFloat32Array()
	heights.resize(count.x * count.y)
	for row in count.y:
		var z := BOUNDS.position.y + row * CACHE_CELL
		for column in count.x:
			var x := BOUNDS.position.x + column * CACHE_CELL
			var h: float = shaped.call(x, z)
			# El estacionamiento y la rampa comparten malla, mapa de colisión y altura de las ruedas.
			if x >= 860 and x <= 918 and z >= 60 and z <= 88:
				var ramp := clampf((x - 860.0) / 24.0, 0.0, 1.0)
				var inset := minf(918.0 - x, 14.0 - absf(z - 74.0))
				h = lerpf(h, 0.0, ramp * clampf(inset / 2.0, 0.0, 1.0))
			# Arena compactada bajo la tarima del club, con transición antes de la carretera.
			elif absf(x - 1064) <= 24 and absf(z - 240) <= 14:
				var edge := maxf(absf(x - 1064) - 17.0, absf(z - 240) - 8.0)
				h = lerpf(3.0, h, smoothstep(0.0, 6.0, edge))
			heights[row * count.x + column] = h
	_cache = heights
	_cache_count = count


## Altura horneada en (x, z); NAN fuera de la isla
static func cached_y(x: float, z: float) -> float:
	if _cache.is_empty():
		return NAN
	var fx := (x - BOUNDS.position.x) / CACHE_CELL
	var fz := (z - BOUNDS.position.y) / CACHE_CELL
	var ix := floori(fx)
	var iz := floori(fz)
	if ix < 0 or iz < 0 or ix >= _cache_count.x - 1 or iz >= _cache_count.y - 1:
		return NAN
	var tx := fx - ix
	var tz := fz - iz
	var w := _cache_count.x
	var i := iz * w + ix
	# Misma diagonal que el HeightMapShape3D
	if tx + tz <= 1.0:
		return _cache[i] + (_cache[i + 1] - _cache[i]) * tx + (_cache[i + w] - _cache[i]) * tz
	var far := _cache[i + w + 1]
	return far + (_cache[i + w] - far) * (1.0 - tx) + (_cache[i + 1] - far) * (1.0 - tz)


static func heights() -> PackedFloat32Array:
	return _cache


static func cache_count() -> Vector2i:
	return _cache_count


static func is_water(p: Vector2) -> bool:
	if StreetLayouts.DREN_SECO.has_point(p):
		return false
	return CityGrid.ground_y(p.x, p.y) < SEA_Y - 0.2


## Superficie del agua en este punto, sea el mar o el lago, la poza y el río de la presa; -INF si está seco
static func water_y(p: Vector2) -> float:
	# El fondo de la poza y del río también queda bajo el nivel del mar: el agua dulce va primero
	var dulce := Presa.agua(p)
	if dulce == -INF:
		dulce = Ciudad.agua(p)
	return dulce if dulce > -INF else SEA_Y if is_water(p) else -INF


# --- Puente -------------------------------------------------------------------------------

static func bridge_city(z: float) -> Vector2:
	return SOUTH_CITY if z == SOUTH_Z else BRIDGE_CITY


static func bridge_name(z: float) -> String:
	return "PUENTE DEL SUR" if z == SOUTH_Z else "PUENTE DEL ESTRECHO"


static func bridge_clearance(z: float) -> float:
	return minf(absf(z - BRIDGE_START.y), absf(z - SOUTH_Z)) - BRIDGE_HALF


## Incluye los accesos hasta las primeras intersecciones de cada orilla.
static func on_crossing(p: Vector2, margin := 0.0) -> bool:
	if not enabled or p.x < BRIDGE_CITY.x - margin or p.x > DISTRICT_X[0] + margin:
		return false
	return absf(p.y - crossing_axis(p)) <= BRIDGE_HALF + margin


## Eje de cuál de los dos puentes le toca a este lado del estrecho
static func bridge_row(z: float) -> float:
	return BRIDGE_START.y if z < (BRIDGE_START.y + SOUTH_Z) * 0.5 else SOUTH_Z


## Las calles de la ciudad quedan a z = ±156 y las losas a ±150: el acceso se alinea en 24 m
static func crossing_axis(p: Vector2) -> float:
	var row := bridge_row(p.y)
	var blend := clampf(inverse_lerp(SOUTH_CITY.x, BRIDGE_START.x, p.x), 0, 1)
	return lerpf(bridge_city(row).y, row, blend)


## Ida y vuelta por la banqueta más próxima, sin cruzar los carriles.
static func bridge_walk(p: Vector2) -> PackedVector3Array:
	var path := PackedVector3Array()
	var axis := crossing_axis(p)
	var row := bridge_row(p.y)
	var side := -1.0 if p.y < axis else 1.0
	var z := row + side * WALK_OFFSET
	var west := Vector2(BRIDGE_CITY.x + 10.0, row)
	path.append(CityGrid.lift(Vector3(west.x, 0.2, crossing_axis(west) + side * WALK_OFFSET)))
	for i in BRIDGE_SPANS + 1:
		var x := lerpf(BRIDGE_START.x, BRIDGE_END.x, float(i) / BRIDGE_SPANS)
		path.append(CityGrid.lift(Vector3(x, 0.2, z)))
	path.append(CityGrid.lift(Vector3(DISTRICT_X[0] - 10.0, 0.2, z)))
	for i in range(path.size() - 2, 0, -1):
		path.append(path[i])
	return path


## Perfil horizontal en ambos estribos.
static func bridge_y(x: float, z := BRIDGE_START.y) -> float:
	var t := clampf((x - BRIDGE_START.x) / (BRIDGE_END.x - BRIDGE_START.x), 0.0, 1.0)
	var y0 := CityGrid.level_y(BRIDGE_START.x, z)
	var arch := sin(PI * t)
	var rise := 8.0 if z == SOUTH_Z else BRIDGE_RISE
	return lerpf(y0, DISTRICT_LEVEL, smoothstep(0.0, 1.0, t)) + rise * arch * arch


## La suspensión y la recuperación del coche usan los mismos planos de 5 m
## que la malla de colisión, incluso en los vértices entre dos tramos.
static func deck_y(x: float, z: float) -> float:
	if not enabled or x < BRIDGE_START.x or x > BRIDGE_END.x or bridge_clearance(z) > 0.0:
		return -INF
	var row := SOUTH_Z if absf(z - SOUTH_Z) <= BRIDGE_HALF else BRIDGE_START.y
	var step := (BRIDGE_END.x - BRIDGE_START.x) / BRIDGE_STEPS
	var u := (x - BRIDGE_START.x) / step
	var i := mini(floori(u), BRIDGE_STEPS - 1)
	var heights: PackedFloat32Array = _bridge_profiles[row]
	return lerpf(heights[i], heights[i + 1], u - i)


# --- Calles -------------------------------------------------------------------------------

static func polar(r: float, degrees: float) -> Vector2:
	return PEAK + Vector2.from_angle(deg_to_rad(degrees)) * r


## Pendiente máxima de las calles de la isla, más suave que la de la ciudad
const ISLAND_GRADE := 0.105


static func _graded(coarse: Array, half: float) -> void:
	# Nodos cada 8 m: así la pendiente cambia poco a poco y el asfalto no hace quiebres
	var points: Array = [coarse[0]]
	for i in range(1, coarse.size()):
		var a: Vector2 = coarse[i - 1]
		var b: Vector2 = coarse[i]
		var pieces := maxi(1, ceili(a.distance_to(b) / 8.0))
		for k in range(1, pieces + 1):
			points.append(a.lerp(b, float(k) / pieces) if k < pieces else b)
	# Rasante propia: relieve suavizado y limitado a ISLAND_GRADE, respetando el nivel de
	# las calles que ya pasan por los extremos. StreetPlan la toma como nivel de cada nodo.
	var count := points.size()
	var walked := PackedFloat32Array([0.0])
	for i in range(1, count):
		walked.append(walked[i - 1] + (points[i - 1] as Vector2).distance_to(points[i]))
	var level := PackedFloat32Array()
	var fixed := []
	var known := []
	for p: Vector2 in points:
		fixed.append(StreetPlan.node_levels.has(p))
		known.append(StreetPlan.node_levels.has(p))
		# Junto a la costa la calle nunca baja del agua: el relieve hace un terraplén bajo ella
		level.append(StreetPlan.node_levels.get(p, maxf(CityGrid.level_y(p.x, p.y), SEA_Y + 2.4)))
	var total := walked[count - 1]
	if absf(level[count - 1] - level[0]) > ISLAND_GRADE * 0.9 * total:
		# Los extremos piden más que el límite: pendiente pareja entre ellos
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = lerpf(level[0], level[count - 1], walked[i] / total)
		fixed.fill(true)
		fixed[0] = true
	for _pass in 24:
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = (level[i - 1] + level[i] * 2.0 + level[i + 1]) * 0.25
	for _pass in 2:
		for i in range(1, count):
			if not fixed[i]:
				var run := walked[i] - walked[i - 1]
				level[i] = clampf(level[i], level[i - 1] - ISLAND_GRADE * run, level[i - 1] + ISLAND_GRADE * run)
		for i in range(count - 2, -1, -1):
			if not fixed[i]:
				var run := walked[i + 1] - walked[i]
				level[i] = clampf(level[i], level[i + 1] - ISLAND_GRADE * run, level[i + 1] + ISLAND_GRADE * run)
	# Redondea los cambios de pendiente que deja el límite
	for _pass in 4:
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = (level[i - 1] + level[i] * 2.0 + level[i + 1]) * 0.25
	# Las calles con las que se cruzan van a nivel (terrazas, distrito, muelles, la cumbre):
	# los últimos 24 m de cada punta llegan planos con una curva, sin quiebre en el cruce
	for end: int in [0, count - 1]:
		var step := 1 if end == 0 else -1
		var j := end
		while j + step > 0 and j + step < count - 1 and not known[j + step] and absf(walked[j + step] - walked[end]) <= 24.0 \
				and absf(walked[j + step] - walked[end]) < total * 0.4:
			j += step
		var span := absf(walked[j] - walked[end])
		if span < 12.0 or j + step < 0 or j + step >= count:
			continue
		var outside := j + step
		var grade := (level[j] - level[outside]) / maxf(0.001, absf(walked[j] - walked[outside]))
		var h0 := level[j]
		var h1 := level[end]
		var m0 := grade * span
		var i := end + step
		while i != j:
			var t := absf(walked[i] - walked[j]) / span
			var t2 := t * t
			var t3 := t2 * t
			level[i] = (2.0 * t3 - 3.0 * t2 + 1.0) * h0 + (t3 - 2.0 * t2 + t) * m0 + (-2.0 * t3 + 3.0 * t2) * h1
			i += step
	for i in count:
		if not known[i]:
			StreetPlan.node_levels[points[i]] = level[i]
	StreetPlan.link_graded(points, half, func(at: Vector2) -> float: return CityGrid.level_y(at.x, at.y))


## Arco de calle alrededor del cerro, a radio fijo
static func _arc(r: float, from_deg: float, to_deg: float, step := 12.0) -> PackedVector2Array:
	var arc := PackedVector2Array()
	var count := maxi(2, ceili(absf(to_deg - from_deg) / step))
	for i in count + 1:
		arc.append(polar(r, lerpf(from_deg, to_deg, float(i) / count)).round())
	return arc


## Agrega las calles de la isla a StreetPlan, después de los barrios de la ciudad
static func build_streets() -> void:
	traffic.clear()
	walks.clear()
	rings.clear()
	stairs.clear()
	_bridge_profiles.clear()
	if not enabled:
		return
	var first := StreetPlan.segments.size()
	for id: int in AREAS:
		StreetPlan.active.append(id)
	# Nodos compartidos con las dos avenidas, para rutas en ambos sentidos.
	for z: float in BRIDGE_ROWS:
		var start := Vector2(BRIDGE_START.x, z)
		var end := Vector2(BRIDGE_END.x, z)
		var heights := PackedFloat32Array()
		for i in BRIDGE_STEPS + 1:
			heights.append(bridge_y(lerpf(start.x, end.x, float(i) / BRIDGE_STEPS), z))
		_bridge_profiles[z] = heights
		StreetPlan.link([bridge_city(z), start], StreetPlan.AVENIDA)
		var nodes := []
		for i in BRIDGE_SPANS + 1:
			nodes.append(start.lerp(end, float(i) / BRIDGE_SPANS).round())
		StreetPlan.link(nodes, StreetPlan.AVENIDA, StreetPlan.DECK)
		StreetPlan.link([end, Vector2(DISTRICT_X[0], z)], StreetPlan.AVENIDA)
	# Distrito: avenidas largas norte-sur y calles cortas, como manzanas de oficinas
	for i in DISTRICT_X.size():
		for j in DISTRICT_Z.size():
			var p := Vector2(DISTRICT_X[i], DISTRICT_Z[j])
			if i > 0:
				var half := StreetPlan.AVENIDA if DISTRICT_Z[j] in AVENUE_ROWS else StreetPlan.CALLE
				StreetPlan.link([Vector2(DISTRICT_X[i - 1], DISTRICT_Z[j]), p], half)
			if j > 0:
				StreetPlan.link([Vector2(DISTRICT_X[i], DISTRICT_Z[j - 1]), p], StreetPlan.AVENIDA)
	# Dos diagonales enlazan las esquinas opuestas con la glorieta del puente sur.
	var circle: Array[Vector2] = []
	for i in 16:
		circle.append((ROTONDA + Vector2.from_angle(i * TAU / 16) * 12.0).round())
	circle.append(circle[0])
	StreetPlan.link(circle, StreetPlan.ANGOSTA)
	StreetPlan.link([Vector2(930, 50), circle[9]], StreetPlan.CALLE)
	StreetPlan.link([circle[1], Vector2(1010, 100)], StreetPlan.CALLE)
	# Los Almacenes: calle de los muelles a lo largo de la orilla norte
	docks_road = PackedVector2Array([Vector2(850, -150), Vector2(856, -196), Vector2(878, -232), Vector2(930, -238),
		Vector2(1010, -238), Vector2(1090, -238), Vector2(1170, -240), Vector2(1250, -234)])
	StreetPlan.link(Array(docks_road), StreetPlan.CALLE)
	for x: float in [930.0, 1010.0]:
		StreetPlan.link([Vector2(x, -150), Vector2(x, -238)], StreetPlan.CALLE)
	# Circuito costero: rodea el cerro por el acantilado y vuelve por la playa
	coast_road = PackedVector2Array([Vector2(1250, -234), Vector2(1306, -198), Vector2(1356, -150), Vector2(1394, -98),
		Vector2(1422, -40), Vector2(1424, 14), Vector2(1412, 66), Vector2(1384, 130), Vector2(1352, 172), Vector2(1302, 222), Vector2(1214, 256),
		# Frente a la playa va por la orilla de la explanada, a nivel 4, con la arena abajo
		Vector2(1170, 240), Vector2(1120, 226), Vector2(1075, 218), Vector2(1030, 208), Vector2(990, 204), Vector2(952, 196),
		Vector2(920, 184), Vector2(892, 168), Vector2(870, 154),
		# Cruce del Puente del Sur, a nivel con su estribo
		Vector2(DISTRICT_X[0], SOUTH_Z), Vector2(DISTRICT_X[0], 100.0)])
	StreetPlan.node_levels[Vector2(DISTRICT_X[0], SOUTH_Z)] = DISTRICT_LEVEL
	_graded(Array(coast_road), StreetPlan.CALLE)
	# Las Terrazas: tres calles a nivel que rodean el cerro y suben de una a otra en caracol
	var outer := _arc(215.0, 150.0, 214.0)
	# Las terrazas media y alta terminan antes de correr junto al caracol y bajan a él
	# en diagonal: si corrieran pegadas a distinto nivel, el talud entre las dos sería muy empinado
	var middle := _arc(160.0, 140.0, 262.0)
	var inner := _arc(108.0, 152.0, 316.0)
	rings = [outer, middle, inner]
	# Calzada del Mirador: caracol que sube de la terraza baja a la cumbre
	spiral = PackedVector2Array()
	var degrees := 214.0
	var r := 215.0
	while degrees <= 420.0:
		spiral.append(polar(r, degrees).round())
		degrees += 12.0
		r = maxf(30.0, 215.0 - (degrees - 214.0) * 0.9)
	_graded(Array(spiral), StreetPlan.CALLE)
	for ring in rings:
		_graded(Array(ring), StreetPlan.CALLE)
	# Cada terraza empalma con el caracol un tramo más adelante
	for ring: PackedVector2Array in [middle, inner]:
		# El nodo del caracol a 30-80 m con la pendiente más suave hacia el remate de la terraza
		var end := ring[-1]
		var end_level: float = StreetPlan.node_levels.get(end, CityGrid.level_y(end.x, end.y))
		var best := spiral[0]
		var best_grade := INF
		for q in spiral:
			var run := q.distance_to(end)
			if run < 30.0 or run > 80.0:
				continue
			var grade := absf(float(StreetPlan.node_levels.get(q, 0.0)) - end_level) / run
			if grade < best_grade:
				best_grade = grade
				best = q
		_graded([end, best], StreetPlan.CALLE)
	# Entradas desde el distrito y bajadas a la playa
	_graded([Vector2(1010, -52), Vector2(1050, -50), outer[outer.size() / 2]], StreetPlan.AVENIDA)
	_graded([Vector2(1010, 50), Vector2(1052, 64), outer[1]], StreetPlan.CALLE)
	_graded([Vector2(1010, 100), Vector2(1060, 118), outer[0]], StreetPlan.CALLE)
	# Del remate sur de la terraza media a la playa hay 19 m: baja en zigzag para no pasar de 12 %
	_graded([middle[0], Vector2(1148, 152), Vector2(1194, 198), coast_road[10]], StreetPlan.CALLE)
	_graded([outer[-1], Vector2(1092, -150), Vector2(1090, -238)], StreetPlan.CALLE)
	# Anillo de la cumbre alrededor del observatorio
	var top := spiral[-1]
	var crown := _arc(30.0, 0.0, 360.0, 30.0)
	crown[-1] = crown[0]
	# La cumbre queda a nivel con el remate del caracol: una explanada para el observatorio
	var summit_level: float = StreetPlan.node_levels.get(top, CityGrid.level_y(top.x, top.y))
	for p in crown:
		StreetPlan.node_levels[p] = summit_level
	_graded(Array(crown), StreetPlan.ANGOSTA)
	_graded([top, _nearest(crown, top)], StreetPlan.ANGOSTA)
	# Escalinatas entre terrazas, a pie
	for degrees_stair: float in [170.0, 196.0, 232.0]:
		stairs.append([polar(214.0 - 7.0, degrees_stair), polar(161.0 + 7.0, degrees_stair), 3.2])
		stairs.append([polar(159.0 - 7.0, degrees_stair + 6.0), polar(109.0 + 7.0, degrees_stair + 6.0), 3.2])
	# Las escalinatas de la isla las arma isla_mundo.gd con su propio estilo; no van en
	# StreetPlan.stairs, que la ciudad arma con sus muros de concreto y su rampa de terreno
	street_range = Vector2i(first, StreetPlan.segments.size())
	_routes(outer, middle, inner, crown)
	# El recorrido comparte los vértices de la glorieta con la malla vial.
	var paseo := PackedVector2Array([Vector2(930, 50)])
	for i in range(9, 0, -1):
		paseo.append(circle[i])
	paseo.append_array(PackedVector2Array([Vector2(1010, 100), Vector2(930, 100)]))
	traffic.append(lane(paseo, 1.8))


static func _nearest(points: PackedVector2Array, p: Vector2) -> Vector2:
	var best := points[0]
	for q in points:
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


## Desplaza una polilínea a su derecha (sentido de avance) para circular por el carril
static func lane(points: PackedVector2Array, offset := 2.7, closed := true) -> PackedVector2Array:
	var result := PackedVector2Array()
	var n := points.size()
	for i in n:
		var prev := points[(i - 1 + n) % n] if closed or i > 0 else points[i] * 2.0 - points[i + 1]
		var next := points[(i + 1) % n] if closed or i < n - 1 else points[i] * 2.0 - points[i - 1]
		var d0 := (points[i] - prev).normalized()
		var d1 := (next - points[i]).normalized()
		var normal := Vector2(-(d0 + d1).y, (d0 + d1).x).normalized()
		var miter := 1.0 / maxf(0.5, normal.dot(Vector2(-d1.y, d1.x)))
		# En Godot -Z es el frente: la derecha de una dirección (x, z) es (-z, x)
		result.append(points[i] + normal * offset * miter)
	return result


## Ida y vuelta por la misma calle: cada sentido en su carril
static func there_and_back(path: PackedVector2Array) -> PackedVector2Array:
	var back := path.duplicate()
	back.reverse()
	var loop := lane(path, 2.7, false)
	loop.append_array(lane(back, 2.7, false))
	return loop


static func _routes(outer: PackedVector2Array, middle: PackedVector2Array, inner: PackedVector2Array, crown: PackedVector2Array) -> void:
	var x0: float = DISTRICT_X[0]
	var x1: float = DISTRICT_X[1]
	var x2: float = DISTRICT_X[2]
	# Del malecón de Puerto Cobre a la isla y de regreso
	# Circuito en ambos sentidos para evitar vueltas en U frente a los accesos.
	var crossing := PackedVector2Array([BRIDGE_CITY, BRIDGE_START, BRIDGE_END,
		Vector2(x0, BRIDGE_END.y), Vector2(x0, SOUTH_Z), Vector2(BRIDGE_END.x, SOUTH_Z),
		Vector2(BRIDGE_START.x, SOUTH_Z), SOUTH_CITY])
	traffic.append(lane(crossing))
	crossing.reverse()
	traffic.append(lane(crossing))
	# Vuelta a las manzanas del distrito
	traffic.append(lane(PackedVector2Array([Vector2(x0, -150), Vector2(x2, -150), Vector2(x2, 100), Vector2(x0, 100)])))
	traffic.append(lane(PackedVector2Array([Vector2(x1, -100), Vector2(x1, 50), Vector2(x2, 50), Vector2(x2, -100)])))
	# Circuito largo: muelles, acantilado, playa y malecón
	var tour := docks_road.duplicate()
	tour.append_array(coast_road.slice(1))
	tour.append(Vector2(x0, 50))
	tour.append(Vector2(x0, -100))
	traffic.append(lane(tour))
	traffic.append(lane(tour.slice(0, tour.size()), 2.7))
	# Subida y bajada del caracol a la cumbre
	var climb := PackedVector2Array([Vector2(x2, -52), Vector2(1050, -50), outer[outer.size() / 2]])
	climb.append_array(outer.slice(outer.size() / 2 + 1))
	climb.append_array(spiral.slice(1))
	traffic.append(there_and_back(climb))
	traffic.append(there_and_back(middle))
	traffic.append(there_and_back(inner))
	# Peatones: banquetas del distrito, la terraza media y el mirador
	for i in 2:
		for j in range(0, DISTRICT_Z.size() - 1, 2):
			var a := Vector2(DISTRICT_X[i], DISTRICT_Z[j])
			var b := Vector2(DISTRICT_X[i + 1], DISTRICT_Z[j + 1])
			var inset := 8.6
			walks.append(PackedVector2Array([a + Vector2(inset, inset), Vector2(b.x - inset, a.y + inset), b - Vector2(inset, inset), Vector2(a.x + inset, b.y - inset)]))
	# Paseos interiores, mercado y malecón. El paso elevado deja libre la banqueta.
	for path: Array in [
		[Vector2(862, -38), Vector2(917, -38)],
		[Vector2(874, 20), Vector2(911, 20)],
		[Vector2(873, 30), Vector2(909, 30)],
		[Vector2(818.5, -31), Vector2(818.5, 9)],
		[Vector2(818.5, 34), Vector2(818.5, 83)],
		[Vector2(952, -201), Vector2(989, -201)],
		[Vector2(935, 174), Vector2(1015, 174)],
		[Vector2(1030, -12), Vector2(1036, -12), Vector2(1036, -4), Vector2(1030, -4)],
		[Vector2(1069, 237), Vector2(1076, 237), Vector2(1076, 241), Vector2(1069, 241)],
	]:
		walks.append(PackedVector2Array(path))
	walks.append(lane(middle, 7.6, false))
	walks.append(lane(outer, -7.6, false))
	walks.append(lane(crown, -6.0))
	walks.append(PackedVector2Array([Vector2(x0 - 9.5, -140), Vector2(x0 - 9.5, 90)]))


static var _outline := PackedVector2Array()


## Contorno de la costa para el mapa de pausa
static func outline() -> PackedVector2Array:
	if not _outline.is_empty() or not enabled:
		return _outline
	for i in 96:
		var dir := Vector2.from_angle(TAU * i / 96.0)
		var lo := 60.0
		var hi := 520.0
		for _step in 18:
			var mid := (lo + hi) * 0.5
			if shore(CENTER + dir * mid) > 0.0:
				lo = mid
			else:
				hi = mid
		_outline.append(CENTER + dir * lo)
	return _outline


## Nombre del barrio para el HUD, o "" fuera de la isla
static func district(p: Vector2) -> String:
	if on_crossing(p):
		return bridge_name(bridge_row(p.y))
	if enabled:
		if Rect2(766, -34, 78, 125).has_point(p):
			return "MARINA DEL NÁCAR"
		if Rect2(854, 4, 152, 91).has_point(p):
			return "PASEO ÁMBAR"
		if Rect2(1049, 224, 120, 95).has_point(p):
			return "PLAYA BRUMA"
	var id := zone(p)
	if id >= 0:
		return NAMES[id]
	var nueva := GranPlata.district(p)
	if nueva != "":
		return nueva
	if enabled and p.x > CityGrid.border() and p.x < 1500.0 and absf(p.y) < 500.0:
		return "EL ESTRECHO"
	return ""
