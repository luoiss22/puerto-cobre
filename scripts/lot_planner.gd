class_name LotPlanner
extends RefCounted

## Reparte lotes a lo largo de las calles de un barrio. Cada lote mira a su calle,
## respeta la banqueta, no pisa otra calle ni otro lote y se asienta en el punto
## más alto de su planta; un zócalo de piedra cubre la pendiente hacia abajo.

const SIDEWALK := 2.2
const CELL := 6.0

var area: Rect2
var rng := RandomNumberGenerator.new()
## Zonas que no se construyen: [centro, radio]
var keep_out: Array[Array] = []
var _vacantes: Array[PackedVector2Array] = []
var _cells := {}  # celda -> Array de polígonos ocupados


func _init(zone_rect: Rect2, seed_value: int) -> void:
	area = zone_rect
	rng.seed = seed_value


func reserve_circle(center: Vector2, radius: float) -> void:
	keep_out.append([center, radius])


## Marca una planta ya construida para que nada más la pise
func claim(polygon: PackedVector2Array) -> void:
	var box := _bounds(polygon)
	for key in _keys(box):
		if not _cells.has(key):
			_cells[key] = []
		(_cells[key] as Array).append(polygon)


static func rect_polygon(center: Vector2, size: Vector2, yaw: float) -> PackedVector2Array:
	# Basis(Vector3.UP, yaw) lleva +X a (cos, -sin) y +Z a (sin, cos) en el plano XZ
	var right := Vector2(cos(yaw), -sin(yaw)) * size.x * 0.5
	var front := Vector2(sin(yaw), cos(yaw)) * size.y * 0.5
	return PackedVector2Array([center - right - front, center + right - front, center + right + front, center - right + front])


## ¿Cabe aquí una planta? Revisa calles, límites del barrio, reservas y otros lotes.
func fits(polygon: PackedVector2Array, street_gap := SIDEWALK, inset := 3.0) -> bool:
	var inner := area.grow(-inset)
	var samples := PackedVector2Array()
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		samples.append(a)
		samples.append((a + b) * 0.5)
		samples.append(a.lerp(b, 0.25))
		samples.append(a.lerp(b, 0.75))
	var center := Vector2.ZERO
	for p in polygon:
		center += p / polygon.size()
	samples.append(center)
	for p in samples:
		if not inner.has_point(p):
			return false
		if StreetPlan.street_distance(p) < StreetPlan.AVENIDA + street_gap:
			return false
		if not Presa.libre(p):
			return false
		for zone: Array in keep_out:
			if p.distance_to(zone[0]) < float(zone[1]):
				return false
	for key in _keys(_bounds(polygon)):
		for other: PackedVector2Array in _cells.get(key, []):
			if not Geometry2D.intersect_polygons(polygon, other).is_empty():
				return false
	return true


## Recorre ambos lados de cada calle del barrio y llama a `place(id, centro, giro, tamaño)`
## donde cabe un modelo de `pool`. `size_of(id)` da la planta (frente, fondo) en metros.
func fill_frontage(pool: Array, size_of: Callable, place: Callable, gap := 1.0, setback := 0.4, min_half := 0.0, max_half := 99.0) -> int:
	var placed := 0
	for index in StreetPlan.segments.size():
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var half := StreetPlan.half_widths[index]
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN):
			continue
		if half < min_half or half > max_half:
			continue
		if not area.grow(1.0).has_point(a) or not area.grow(1.0).has_point(b):
			continue
		var length := a.distance_to(b)
		var along := (b - a) / length
		for side: float in [-1.0, 1.0]:
			var normal := Vector2(-along.y, along.x) * side
			# Frente del modelo (+Z local) hacia la calle
			var yaw := atan2(-normal.x, -normal.y)
			var t := 2.0
			var attempts := 0
			while t < length - 2.0 and attempts < 80:
				attempts += 1
				var id: String = pool[rng.randi() % pool.size()]
				var size: Vector2 = size_of.call(id)
				var center := a + along * (t + size.x * 0.5) + normal * (half + SIDEWALK + setback + size.y * 0.5)
				if t + size.x > length + 3.0:
					break
				var polygon := rect_polygon(center, size + Vector2.ONE * 0.4, yaw)
				# El polígono lleva 0.2 m de holgura, así que el frente queda justo en la banqueta
				if fits(polygon, SIDEWALK - 0.4):
					place.call(id, center, yaw, size)
					claim(polygon)
					placed += 1
					t += size.x + gap
				else:
					t += 2.5
	return placed


## Rellena el interior de las manzanas: cada casa mira a la calle más cercana
func fill_interior(pool: Array, size_of: Callable, place: Callable, step := 8.0) -> int:
	var placed := 0
	var x := area.position.x + 5.0
	while x < area.end.x - 5.0:
		var z := area.position.y + 5.0
		while z < area.end.y - 5.0:
			var p := Vector2(x + rng.randf_range(-1.5, 1.5), z + rng.randf_range(-1.5, 1.5))
			z += step
			if StreetPlan.street_distance(p) < StreetPlan.AVENIDA + 5.0:
				continue
			var road := StreetPlan.nearest_street(p, 60.0, StreetPlan.DECK | StreetPlan.SUNKEN)
			var yaw := rng.randi_range(0, 3) * PI * 0.5
			if int(road[0]) >= 0:
				var to_road: Vector2 = (road[2] as Vector2) - p
				yaw = atan2(to_road.x, to_road.y)
			for attempt in 3:
				var id: String = pool[rng.randi() % pool.size()]
				var size: Vector2 = size_of.call(id)
				var polygon := rect_polygon(p, size + Vector2.ONE * 0.4, yaw)
				if fits(polygon, SIDEWALK - 0.4):
					var resultado: Variant = place.call(id, p, yaw, size)
					claim(polygon)
					if resultado is bool and not resultado:
						_vacantes.append(polygon)
					else:
						placed += 1
					break
		x += step
	return placed


## Las reservas fallidas se mantienen hasta terminar el reparto para que las
## decisiones de una ladera no alteren el orden de generación de otros barrios.
func liberar_vacantes() -> void:
	for polygon in _vacantes:
		for key in _keys(_bounds(polygon)):
			(_cells[key] as Array).erase(polygon)
	_vacantes.clear()


## Busca cerca de `target` un lugar libre para una planta que mire hacia `face`
func find_spot(size: Vector2, target: Vector2, face: Vector2, reach := 30.0) -> Array:
	for ring in range(0, int(reach), 3):
		var tries := maxi(1, ring * 2)
		for i in tries:
			var p := target + Vector2.from_angle(TAU * i / tries) * ring
			var to_face := face - p
			var yaw := atan2(to_face.x, to_face.y)
			var polygon := rect_polygon(p, size, yaw)
			if fits(polygon):
				return [p, yaw, polygon]
	return []


func _bounds(polygon: PackedVector2Array) -> Rect2:
	var box := Rect2(polygon[0], Vector2.ZERO)
	for p in polygon:
		box = box.expand(p)
	return box


func _keys(box: Rect2) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	var lo := Vector2i((box.position / CELL).floor())
	var hi := Vector2i((box.end / CELL).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			keys.append(Vector2i(x, y))
	return keys
