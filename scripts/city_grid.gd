class_name CityGrid
extends RefCounted

## Cuadrícula de calles compartida por el mapa, el tráfico y la policía

const PITCH := 52.0
const ROAD_HALF := 7.0
const BLOCK_SIZE := 37.0
const SIDEWALK_Y := 0.125
const CROSSWALK_OFFSET := 8.8
const ASPHALT_HALF := ROAD_HALF + 0.3
const LAWN_HALF := 15.5
const PATH_HALF := 1.5

enum Ground { PAVEMENT, GRASS, DIRT }

static var _park_cells := {}
static var _street_limit := 0.0
static var _pad := Vector2.INF
static var _pad_height := 0.0


## El rectángulo entre la parroquia y el mercado comparte una cota plana.
## Las cimas coinciden con cruces transitables y las pendientes se suavizan al llegar.
const CENTER_HEIGHT := 12.0
const MAX_GROUND_Y := CENTER_HEIGHT + 28.0


static func prepare_terrain() -> void:
	StreetPlan.build(roads())
	var pad := helipad()
	_pad = Vector2(pad.x, pad.z)
	_pad_height = _natural_y(pad.x, pad.z)


static func ground_y(x: float, z: float) -> float:
	var height := _natural_y(x, z)
	if absf(z - _pad.y) < 26.0 and absf(x - _pad.x) < 26.0:
		var distance := Vector2(x, z).distance_to(_pad)
		return lerpf(_pad_height, height, smoothstep(11.0, 26.0, distance))
	return height


static func _natural_y(x: float, z: float) -> float:
	var west := smoothstep(2.0 * PITCH, 6.0 * PITCH, -x)
	# Ensanchar la cumbre del sur para apoyar la cancha sobre una terraza.
	var terrace := 1.0 - smoothstep(32.0, 130.0, absf(z - 260.0))
	var east := smoothstep(48.0 * terrace, 3.0 * PITCH + 48.0 * terrace, x)
	var height := CENTER_HEIGHT + 28.0 * west - CENTER_HEIGHT * east
	height -= 8.0 * smoothstep(6.0 * PITCH, 8.0 * PITCH, -x)
	# La cresta norte arranca justo delante del jugador. El sur sube tras el mercado.
	var ridge := 0.0
	if z < 0.0:
		ridge = 14.0 * (smoothstep(0.0, 2.0 * PITCH, -z) - smoothstep(2.0 * PITCH, 5.0 * PITCH, -z))
	elif z > 2.0 * PITCH:
		var slope := maxf(0.0, absf(z - 260.0) - 30.0) / 126.0
		ridge = 20.0 * (1.0 - smoothstep(0.0, 1.0, slope))
	var coast := smoothstep(PITCH, 6.0 * PITCH, x)
	return height + ridge * (1.0 - west) * (1.0 - coast)


## Devuelve el punto con su altura sumada a la del suelo en esa posición
static func lift(point: Vector3) -> Vector3:
	return Vector3(point.x, point.y + ground_y(point.x, point.z), point.z)


## Centro del helipuerto, en la franja de arena del sur
static func helipad() -> Vector3:
	return Vector3(-PITCH * 2.5, 0.0, half_extent() + 23.0)


## Centro del taller de pintura, al sur de la calle del borde
static func paint_shop() -> Vector3:
	return Vector3(-PITCH * 0.5, 0.0, half_extent() + 8.6)


static func register_ground(parks: Array[Vector2]) -> void:
	_street_limit = half_extent()
	_park_cells.clear()
	for center in parks:
		_park_cells[(center / PITCH).floor()] = true


static func near_loose_ground(point: Vector3) -> bool:
	if maxf(absf(point.x), absf(point.z)) > _street_limit + ASPHALT_HALF - 3.0:
		return true
	var p := Vector2(point.x, point.z)
	return _park_cells.has((p / PITCH).floor()) or StreetPlan.zone(p) != StreetPlan.GRID


static func ground_at(point: Vector3) -> Ground:
	var position := Vector2(point.x, point.z)
	var zone := StreetPlan.zone(position)
	if zone != StreetPlan.GRID:
		if StreetPlan.street_distance(position) <= 9.0:
			return Ground.PAVEMENT
		if zone == StreetPlan.HILLS or zone == StreetPlan.ARENA:
			return Ground.GRASS
		return Ground.DIRT if zone == StreetPlan.COAST else Ground.PAVEMENT
	var cell := (position / PITCH).floor()
	var local := (position - (cell + Vector2.ONE * 0.5) * PITCH).abs()
	if _park_cells.has(cell) and maxf(local.x, local.y) <= LAWN_HALF:
		if maxf(local.x, local.y) <= 2.5:
			return Ground.PAVEMENT
		return Ground.DIRT if minf(local.x, local.y) <= PATH_HALF else Ground.GRASS
	# Las avenidas continúan hasta el borde exterior del mapa
	if maxf(absf(point.x), absf(point.z)) > _street_limit + ASPHALT_HALF:
		var road_x := clampf(roundf(point.x / PITCH) * PITCH, -_street_limit, _street_limit)
		var road_z := clampf(roundf(point.z / PITCH) * PITCH, -_street_limit, _street_limit)
		if minf(absf(point.x - road_x), absf(point.z - road_z)) > ASPHALT_HALF:
			return Ground.DIRT
	return Ground.PAVEMENT


static func on_sidewalk(point: Vector3) -> bool:
	var p := Vector2(point.x, point.z)
	if StreetPlan.zone(p) != StreetPlan.GRID:
		var gap := StreetPlan.street_distance(p)
		return gap > ROAD_HALF and gap <= 9.0
	var limit := half_extent()
	return absf(point.x) < limit and absf(point.z) < limit \
		and absf(point.x - nearest_road(point.x)) >= ROAD_HALF + 0.5 \
		and absf(point.z - nearest_road(point.z)) >= ROAD_HALF + 0.5


static func _settings() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Ajustes")


static func blocks_per_side() -> int:
	var count := clampi(int(_settings().entero("mapa", "manzanas_por_lado")), 2, 16)
	if count % 2 == 1:
		count += 1
	return count


static func half_extent() -> float:
	return float(blocks_per_side()) * 0.5 * PITCH


static func border() -> float:
	return half_extent() + 40.0


static func roads() -> Array[float]:
	var result: Array[float] = []
	var count := blocks_per_side()
	for index in range(count + 1):
		result.append((float(index) - float(count) * 0.5) * PITCH)
	return result


static func block_centers() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var lines := roads()
	for ix in range(lines.size() - 1):
		for iz in range(lines.size() - 1):
			var center := Vector2(lines[ix] + PITCH * 0.5, lines[iz] + PITCH * 0.5)
			if StreetPlan.zone(center) == StreetPlan.GRID:
				result.append(center)
	return result


## Manzanas que ocupa un lugar emblemático en vez de casas: el zócalo frente a la
## parroquia, con el mercado municipal a un costado, como en el centro de cualquier puerto
const SPECIAL := {
	Vector2(-26.0, 26.0): "zocalo",
	Vector2(-78.0, 26.0): "parroquia",
	Vector2(-26.0, 78.0): "mercado",
}


static func special_kind(center: Vector2) -> String:
	return SPECIAL.get(center.round(), "")


static func is_park(center: Vector2) -> bool:
	if center.length() < 40.0 or SPECIAL.has(center.round()):
		return false
	var settings := _settings()
	var generator := RandomNumberGenerator.new()
	generator.seed = hash([roundi(center.x), roundi(center.y), int(settings.entero("mapa", "semilla"))])
	return generator.randf() < float(settings.num("mapa", "porcentaje_parques"))


static func nearest_road(value: float) -> float:
	var limit := half_extent()
	return clampf(roundf(value / PITCH) * PITCH, -limit, limit)


## Siguiente punto hacia el objetivo siguiendo las calles
static func pursuit_waypoint(from: Vector3, to: Vector3) -> Vector3:
	var next := StreetPlan.waypoint(Vector2(from.x, from.z), Vector2(to.x, to.z))
	return Vector3(next.x, from.y, next.y)


## Lleva un punto a la calle más cercana
static func snap_to_road(point: Vector3) -> Dictionary:
	var p := Vector2(point.x, point.z)
	if StreetPlan.zone(p) != StreetPlan.GRID:
		var best := INF
		var result := {}
		for edge in StreetPlan.segments:
			var a := Vector2(edge.x, edge.y)
			var b := Vector2(edge.z, edge.w)
			var at := Geometry2D.get_closest_point_to_segment(p, a, b)
			var distance := p.distance_squared_to(at)
			if distance < best:
				best = distance
				result = {"position": lift(Vector3(at.x, 0.05, at.y)), "vertical": absf(a.y - b.y) > absf(a.x - b.x)}
		return result
	var rx := nearest_road(point.x)
	var rz := nearest_road(point.z)
	var limit := half_extent()
	if absf(point.x - rx) < absf(point.z - rz):
		return {"position": lift(Vector3(rx, 0.05, clampf(point.z, -limit, limit))), "vertical": true}
	return {"position": lift(Vector3(clampf(point.x, -limit, limit), 0.05, rz)), "vertical": false}


static func loop_route(center: Vector2) -> PackedVector3Array:
	var lo := center - Vector2.ONE * CityGrid.PITCH * 0.5
	var hi := center + Vector2.ONE * CityGrid.PITCH * 0.5
	var route := PackedVector3Array([
		Vector3(lo.x + 8.0, 0.05, lo.y + 2.7), Vector3(hi.x - 8.0, 0.05, lo.y + 2.7),
		Vector3(hi.x - 2.7, 0.05, lo.y + 8.0), Vector3(hi.x - 2.7, 0.05, hi.y - 8.0),
		Vector3(hi.x - 8.0, 0.05, hi.y - 2.7), Vector3(lo.x + 8.0, 0.05, hi.y - 2.7),
		Vector3(lo.x + 2.7, 0.05, hi.y - 8.0), Vector3(lo.x + 2.7, 0.05, lo.y + 8.0),
	])
	for index in route.size():
		route[index] = lift(route[index])
	return route


# Nombre del barrio para el HUD. El mar queda al este y los cerros al oeste
static func district(point: Vector3) -> String:
	var area := StreetPlan.zone(Vector2(point.x, point.z), -1.0)
	if area != StreetPlan.GRID:
		return StreetPlan.NAMES[area]
	var limit := half_extent()
	var third := limit / 3.0
	if point.x > third * 1.2:
		return "EL MALECÓN"
	if point.x < -third * 1.2:
		return "LA LOMA"
	if point.z < -third:
		return "LA ADUANA"
	if point.z > third:
		return "BARRIO COBRE"
	return "CENTRO"
