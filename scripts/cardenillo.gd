class_name Cardenillo
extends RefCounted

## Isla Cardenillo: islote al sureste, entre Playa Bruma y la costa oriente de Isla Brasa.
## El relieve no se calcula aquí: sale de tools/build_cardenillo.py, el mismo programa que modela
## la obra en Blender, para que el patio, el cenote y los muros calcen con el suelo. Este script
## lo lee, da la altura a CityGrid y traza la calzada y los caminos en StreetPlan.
## Coordenadas en metros del mundo (X, Z). En los archivos el origen es ORIGIN y el mar está en 0.

const CARPETA := "res://assets/isla_cardenillo/"
const ORIGIN := Vector2(1180, 800)
const SEA_Y := Isla.SEA_Y
const LADO := 220
const CELL := 1.0
const BOUNDS := Rect2(960, 580, 440, 440)
const AREA := Rect2(1012, 640, 340, 340)

enum { ZONE = 18 }
const NAME := "ISLA CARDENILLO"
const MAP_COLOR := "3f7f70"

## Calzada del Aro: eje, media anchura del tablero y de la calzada, arranque en Isla Plata y final
const CAUSE_X := 1188.0
const CAUSE_HALF := 5.1
const CAUSE_Z := Vector2(276, 664)
const CAUSE_Y := 3.71 + SEA_Y
const ARO := Vector2(1188, 465)

static var enabled := false
static var datos := {}
static var _heights := PackedFloat32Array()
static var _side := LADO * 2 + 1
static var caminos: Array[PackedVector2Array] = []


static func refresh() -> void:
	enabled = Isla.enabled and Ajustes.entero("mapa", "cardenillo") != 0
	caminos.clear()
	if not enabled:
		_heights = PackedFloat32Array()
		return
	if _heights.is_empty():
		datos = JSON.parse_string(FileAccess.get_file_as_string(CARPETA + "lugares.json"))
		_heights = FileAccess.get_file_as_bytes(CARPETA + "relieve.bin").to_float32_array()
		for i in _heights.size():
			_heights[i] = maxf(Isla.SEABED, _heights[i] + SEA_Y)


static func contains(p: Vector2) -> bool:
	return enabled and BOUNDS.has_point(p)


static func heights() -> PackedFloat32Array:
	return _heights


## De las coordenadas de los archivos (x, y hacia el norte) a las del mundo
static func mundo(x: float, y: float) -> Vector2:
	return ORIGIN + Vector2(x, -y)


static func lugar(nombre: String) -> Vector2:
	return mundo(datos[nombre][0], datos[nombre][1])


## Altura del suelo en (x, z); NAN fuera de la isla
static func cached_y(x: float, z: float) -> float:
	if not enabled:
		return NAN
	var fx := (x - BOUNDS.position.x) / CELL
	var fz := (z - BOUNDS.position.y) / CELL
	var ix := floori(fx)
	var iz := floori(fz)
	if ix < 0 or iz < 0 or ix >= _side - 1 or iz >= _side - 1:
		return NAN
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * _side + ix
	# Misma diagonal que el HeightMapShape3D
	if tx + tz <= 1.0:
		return _heights[i] + (_heights[i + 1] - _heights[i]) * tx + (_heights[i + _side] - _heights[i]) * tz
	var far := _heights[i + _side + 1]
	return far + (_heights[i + _side] - far) * (1.0 - tx) + (_heights[i + 1] - far) * (1.0 - tz)


## Piso construido sobre el agua o el hueco: la calzada, la rampa del patio, su andador al ras del
## agua y el puente de madera del tajo. -INF donde no hay.
static func deck_y(x: float, z: float) -> float:
	if not enabled or x < 1010.0:
		return -INF
	if absf(x - CAUSE_X) <= CAUSE_HALF and z >= CAUSE_Z.x and z <= CAUSE_Z.y:
		return CAUSE_Y
	if z < CAUSE_Z.y:
		return -INF
	var p := Vector2(x, z)
	var patio: Array = datos["patio"]
	var d := p - lugar("centro_patio")
	var r := d.length()
	if r < float(patio[0]):
		if r > float(patio[1]) - 0.5:
			return rampa_y(atan2(-d.y, d.x))
		# Tres escalones bajan al agua desde el andador y desde el islote
		var edge := minf(r - 5.4, 26.2 - r)
		var steps := ceili(edge / 1.1) if edge > 0.0 else 0
		return maxf(float(patio[7]), float(patio[3]) - 0.305 * steps) + SEA_Y
	var bridge: Array = datos["puente"]
	var at := mundo(bridge[0], bridge[1])
	if absf(p.x - at.x) < 8.3 and absf(p.y - at.y) < 2.95:
		return float(bridge[2]) + SEA_Y - 0.25 * sin(PI * clampf((p.x - at.x + 8.2) / 16.4, 0.0, 1.0)) + 0.045
	return -INF


## Altura de la rampa en espiral según el ángulo (0 al oriente, crece hacia el norte)
static func rampa_y(angle: float) -> float:
	var patio: Array = datos["patio"]
	var from: float = patio[5]
	var sweep: float = TAU - (from - float(patio[4]))
	var t := fposmod(angle - from, TAU) / sweep
	if t > 1.0:
		# El hueco de la cascada: abajo hay agua
		return -INF
	return lerpf(patio[2], patio[3], t) + SEA_Y


# --- Calles -------------------------------------------------------------------------------

static func build_streets() -> void:
	caminos.clear()
	if not enabled:
		return
	StreetPlan.active.append(ZONE)
	# Sale del circuito costero de Isla Plata, detrás de Playa Bruma, y baja al nivel del tablero
	var start := _nearest_node(Vector2(CAUSE_X + 3.0, 248.0))
	var shore := Vector2(CAUSE_X, CAUSE_Z.x)
	StreetPlan.node_levels[shore] = CAUSE_Y
	StreetPlan.link_graded([start, start.lerp(shore, 0.5).round(), shore], StreetPlan.ANGOSTA,
		func(at: Vector2) -> float: return lerpf(float(StreetPlan.node_levels.get(start, CAUSE_Y)), CAUSE_Y, clampf(at.distance_to(start) / shore.distance_to(start), 0.0, 1.0)))
	var deck := []
	for i in 13:
		deck.append(Vector2(CAUSE_X, lerpf(CAUSE_Z.x, CAUSE_Z.y, i / 12.0)).round())
	StreetPlan.link(deck, StreetPlan.ANGOSTA, StreetPlan.DECK)
	# Caminos de tierra, cada uno enganchado al nodo más cercano de los anteriores
	var nodes: Array[Vector2] = [deck[-1]]
	for item: Array in datos["caminos"]:
		var line := PackedVector2Array()
		for q: Array in item:
			line.append(mundo(q[0], q[1]).snapped(Vector2.ONE * 0.5))
		for tip: Vector2 in [line[0], line[-1]]:
			var near := _closest(nodes, tip)
			if near != tip and near.distance_to(tip) < 24.0:
				StreetPlan.link([near, tip], StreetPlan.CALLEJON)
		StreetPlan.link(Array(line), StreetPlan.CALLEJON)
		nodes.append_array(Array(line))
		caminos.append(line)
	# Un recorrido de tráfico va y viene por la calzada; da la vuelta en el estacionamiento
	var path := PackedVector2Array([start, start.lerp(shore, 0.5).round(), shore])
	for p: Vector2 in deck.slice(1):
		path.append(p)
	var loop := Isla.lane(path, 1.9, false)
	var park := lugar("estacionamiento")
	for deg: float in [150.0, 110.0, 70.0, 30.0, -10.0]:
		loop.append(park + Vector2(0, -1) + Vector2.from_angle(deg_to_rad(deg)) * 5.0)
	path.reverse()
	loop.append_array(Isla.lane(path, 1.9, false))
	# El último recorrido de Isla Plata lleva un coche especial: este va antes
	Isla.traffic.insert(maxi(0, Isla.traffic.size() - 1), loop)


static func _nearest_node(p: Vector2) -> Vector2:
	var best := p
	var reach := INF
	for index in range(Isla.street_range.x, Isla.street_range.y):
		var edge := StreetPlan.segments[index]
		for q: Vector2 in [Vector2(edge.x, edge.y), Vector2(edge.z, edge.w)]:
			if q.distance_squared_to(p) < reach:
				reach = q.distance_squared_to(p)
				best = q
	return best


static func _closest(nodes: Array[Vector2], p: Vector2) -> Vector2:
	var best := nodes[0]
	for q in nodes:
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best


# --- HUD, mapa y suelo --------------------------------------------------------------------

static func ground(p: Vector2) -> CityGrid.Ground:
	if deck_y(p.x, p.y) > -INF or p.distance_to(lugar("organo")) < 58.5:
		return CityGrid.Ground.PAVEMENT
	return CityGrid.Ground.DIRT if StreetPlan.street_distance(p) < 7.0 else CityGrid.Ground.GRASS


static func district(p: Vector2) -> String:
	if not enabled:
		return ""
	if absf(p.x - CAUSE_X) < 24.0 and p.y > CAUSE_Z.x and p.y < CAUSE_Z.y - 10.0:
		return "CALZADA DEL ARO"
	if not AREA.has_point(p):
		return ""
	if p.distance_to(lugar("centro_patio")) < 42.0:
		return "PATIO DE LOS AUSENTES"
	if p.distance_to(lugar("organo")) < 66.0:
		return "ÓRGANO DE MAR"
	if p.distance_to(lugar("cenote")) < 28.0:
		return "EL CENOTE"
	return NAME


static func places() -> Dictionary:
	if not enabled:
		return {}
	return {
		"El Aro": ARO,
		"Patio de los Ausentes": lugar("centro_patio"),
		"Órgano de Mar": lugar("organo") + Vector2(44, 0),
		"El Cenote": lugar("cenote"),
		"Muelle de Cardenillo": lugar("muelle"),
		"Cardenillo · H": lugar("helipuerto"),
	}
