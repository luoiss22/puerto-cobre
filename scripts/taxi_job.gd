extends Node3D

# Trabajo de taxi: con el Taxi Cobre, Num 8 busca un pasajero en la banqueta.
# Frena junto a él, espera a que suba y llévalo al destino antes de que se acabe el tiempo.

const TAXI_TITLE := "TAXI COBRE"
const PICKUP_RADIUS := 7.0
const DROP_RADIUS := 6.0
const RECORD_PATH := "user://puerto_cobre_record.cfg"
const LEG_SPEED := 11.0

enum Phase { IDLE, WAITING, BOARDING, RIDING }

var phase := Phase.IDLE
var remaining := 0.0
var fares := 0
var earned := 0
var best_earned := 0
var _passenger: Pedestrian
var _destination := Vector3.ZERO
var _pickup := Vector3.ZERO
var _leg_time := 0.0
var _boarding_time := 0.0
var _health_at_pickup := 0.0
var _fare := 0
var _rng := RandomNumberGenerator.new()
var _ring := MeshInstance3D.new()
var _label := Label3D.new()
var _paint := StandardMaterial3D.new()

var active: bool:
	get:
		return phase != Phase.IDLE


static func is_taxi(car: DriveableCar) -> bool:
	return car != null and car.definition != null and car.definition.title == TAXI_TITLE


func _ready() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = PICKUP_RADIUS - 0.3
	mesh.outer_radius = PICKUP_RADIUS
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.albedo_color = Color("ffd36c")
	mesh.material = _paint
	_ring.mesh = mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.14
	add_child(_ring)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 3.2
	_label.pixel_size = 0.012
	_label.font = preload("res://assets/fonts/barlow-condensed.ttf")
	_label.font_size = 54
	_label.outline_size = 10
	_label.modulate = _paint.albedo_color
	add_child(_label)
	hide()
	_rng.randomize()
	var record := ConfigFile.new()
	if record.load(RECORD_PATH) == OK:
		best_earned = int(record.get_value("taxi", "mejor_turno", 0))


## Empieza el turno. Devuelve el aviso para el HUD
func start(car: DriveableCar) -> String:
	fares = 0
	earned = 0
	if not _find_passenger(car.global_position):
		return "No hay nadie pidiendo taxi cerca   ·   Prueba en otra zona"
	return "Turno de taxi   ·   Recoge al pasajero marcado   ·   Num 8 para terminar"


func _find_passenger(from: Vector3) -> bool:
	var candidates: Array[Pedestrian] = []
	var fallback: Pedestrian = null
	for node in get_tree().get_nodes_in_group("pedestrians"):
		var person := node as Pedestrian
		if person == null or person.is_down or person.is_dead or person.fleeing or person.errand or not person.visible:
			continue
		if not CityGrid.on_sidewalk(person.global_position):
			continue
		var gap := person.global_position.distance_to(from)
		if gap > 45.0 and gap < 200.0:
			candidates.append(person)
		elif gap >= 25.0 and fallback == null:
			fallback = person
	var chosen: Pedestrian = candidates[_rng.randi() % candidates.size()] if not candidates.is_empty() else fallback
	if chosen == null:
		return false
	_passenger = chosen
	_passenger.errand = true
	_passenger.errand_target = _passenger.global_position
	_passenger.errand_face = _toward_road(_passenger.global_position)
	phase = Phase.WAITING
	# El punto de recogida es el carril pegado a la banqueta, frente al pasajero
	_pickup = _passenger.global_position + _passenger.errand_face * 5.2
	_pickup.y = CityGrid.surface_y(_pickup.x, _pickup.z, _passenger.global_position.y)
	remaining = _time_for(from, _pickup) * 1.3 + 25.0
	global_position = _pickup
	_set_ring(PICKUP_RADIUS, Color("ffd36c"))
	_label.text = "PASAJERO"
	reset_physics_interpolation()
	show()
	return true


func _toward_road(point: Vector3) -> Vector3:
	var p := Vector2(point.x, point.z)
	if Isla.on_crossing(p) or StreetPlan.zone(p) != StreetPlan.GRID:
		var curb: Vector3 = CityGrid.snap_to_road(point)["position"]
		return Vector3(curb.x - point.x, 0.0, curb.z - point.z).normalized()
	var road_x := CityGrid.nearest_road(point.x)
	var road_z := CityGrid.nearest_road(point.z)
	if absf(road_x - point.x) < absf(road_z - point.z):
		return Vector3(signf(road_x - point.x), 0.0, 0.0)
	return Vector3(0.0, 0.0, signf(road_z - point.z))


func _set_ring(radius: float, color: Color) -> void:
	var torus := _ring.mesh as TorusMesh
	torus.inner_radius = radius - 0.3
	torus.outer_radius = radius
	_paint.albedo_color = color
	_label.modulate = color


func _time_for(from: Vector3, to: Vector3) -> float:
	var gap := absf(to.x - from.x) + absf(to.z - from.z)
	var tightness := clampf(1.0 - float(fares) * 0.04, 0.7, 1.0)
	return gap / LEG_SPEED * tightness + 8.0


## Avanza el turno. Devuelve un aviso cuando pasa algo
func update(car: DriveableCar, stars: int, delta: float) -> String:
	if not active:
		return ""
	if not is_instance_valid(_passenger) or _passenger.is_dead or (_passenger.is_down and phase != Phase.RIDING):
		_passenger = null
		return _end("El pasajero ya no está   ·   Turno terminado")
	if phase != Phase.RIDING and _passenger.fleeing:
		return _end("El pasajero se asustó y se fue")
	if stars >= 2 and phase == Phase.RIDING and car.ground_speed < 3.0:
		_drop_off(car, false)
		return _end("El pasajero no quiere problemas con la policía y se bajó")
	remaining = maxf(0.0, remaining - delta)
	match phase:
		Phase.WAITING:
			return _update_waiting(car)
		Phase.BOARDING:
			return _update_boarding(car, delta)
		Phase.RIDING:
			return _update_riding(car)
	return ""


func _update_waiting(car: DriveableCar) -> String:
	if remaining <= 0.0:
		_passenger.errand = false
		_passenger = null
		if _find_passenger(car.global_position):
			return "El pasajero se cansó de esperar   ·   Hay otro marcado en el radar"
		return _end("El pasajero se cansó de esperar   ·   Turno terminado")
	var distance := _flat_distance(car.global_position, _pickup)
	_label.text = "FRENA" if distance <= PICKUP_RADIUS else "PASAJERO"
	if distance > PICKUP_RADIUS or car.ground_speed > 1.5:
		return ""
	phase = Phase.BOARDING
	_boarding_time = 0.0
	return ""


func _update_boarding(car: DriveableCar, delta: float) -> String:
	_boarding_time += delta
	var door := _curb_door(car)
	_passenger.errand_target = door
	var distance := _flat_distance(car.global_position, _pickup)
	if distance > PICKUP_RADIUS + 6.0:
		phase = Phase.WAITING
		_passenger.errand_target = _passenger.global_position
		return ""
	if car.ground_speed > 2.5:
		_passenger.errand_target = _passenger.global_position
		_boarding_time = maxf(0.0, _boarding_time - delta)
		return ""
	if _flat_distance(_passenger.global_position, door) > 0.7 and _boarding_time < 7.0:
		return ""
	# Sube al taxi
	_passenger.hide()
	_passenger.process_mode = Node.PROCESS_MODE_DISABLED
	_passenger.collision_layer = 0
	_destination = _pick_destination(car.global_position)
	_leg_time = _time_for(car.global_position, _destination)
	remaining = _leg_time
	_health_at_pickup = car.health
	var gap := absf(_destination.x - car.global_position.x) + absf(_destination.z - car.global_position.z)
	_fare = 25 + roundi(gap * 0.35)
	phase = Phase.RIDING
	global_position = _destination
	reset_physics_interpolation()
	_set_ring(DROP_RADIUS, Color("7fe0a8"))
	_label.text = "DESTINO"
	return "%s   ·   Llévame a %s   ·   Tarifa $%d" % [_greeting(), CityGrid.district(_destination).capitalize(), _fare]


func _update_riding(car: DriveableCar) -> String:
	if remaining <= 0.0:
		_drop_off(car, false)
		return _end("Tardaste demasiado y el pasajero se bajó sin pagar")
	var distance := _flat_distance(car.global_position, _destination)
	_label.text = "FRENA" if distance <= DROP_RADIUS else "DESTINO"
	if distance > DROP_RADIUS or car.ground_speed > 1.5 or not car.is_on_floor():
		return ""
	var tip := 0
	var notes: Array[String] = []
	if remaining > _leg_time * 0.35:
		tip += roundi(_fare * 0.2)
		notes.append("rápido")
	if _health_at_pickup - car.health < 40.0:
		tip += 15
		notes.append("sin choques")
	fares += 1
	earned += _fare + tip
	paid.emit(_fare + tip)
	_drop_off(car, true)
	var message := "Viaje %d completo   ·   $%d" % [fares, _fare]
	if tip > 0:
		message += " + $%d de propina (%s)" % [tip, " y ".join(notes)]
	message += "   ·   Turno $%d" % earned
	if earned > best_earned:
		best_earned = earned
		_save_record()
	if not _find_passenger(car.global_position):
		_finish_silently()
		return message + "   ·   No hay más pasajeros cerca"
	return message


func _drop_off(car: DriveableCar, arrived: bool) -> void:
	if not is_instance_valid(_passenger):
		return
	var person := _passenger
	_passenger = null
	var spot := _curb_door(car) if car != null else person.global_position
	var pos := car.global_position if car != null else spot
	var p := Vector2(pos.x, pos.z)
	var route: PackedVector3Array
	if Isla.on_crossing(p):
		route = Isla.bridge_walk(p)
		var axis := Isla.crossing_axis(p)
		var z := axis + (-Isla.WALK_OFFSET if p.y < axis else Isla.WALK_OFFSET)
		spot = CityGrid.lift(Vector3(p.x, 0.2, z))
	else:
		var center := _nearest_block(spot)
		var path := CityGrid.PITCH * 0.5 - CityGrid.CROSSWALK_OFFSET
		var outward := Vector3(spot.x - center.x, 0.0, spot.z - center.y)
		if absf(outward.x) > absf(outward.z):
			spot.x = center.x + signf(outward.x) * path
		else:
			spot.z = center.y + signf(outward.z) * path
		spot.y = CityGrid.ground_y(spot.x, spot.z) + 0.15
		route = PackedVector3Array([
			CityGrid.lift(Vector3(center.x - path, 0.15, center.y - path)),
			CityGrid.lift(Vector3(center.x + path, 0.15, center.y - path)),
			CityGrid.lift(Vector3(center.x + path, 0.15, center.y + path)),
			CityGrid.lift(Vector3(center.x - path, 0.15, center.y + path)),
		])
	person.global_position = spot
	person.reset_physics_interpolation()
	person.collision_layer = 4
	person.process_mode = Node.PROCESS_MODE_PAUSABLE
	person.show()
	person.resume_route(route)
	if not arrived and car != null:
		person.flee_from(car.global_position, 3.0)


## Termina el turno; si el pasajero iba arriba lo baja junto al coche
func stop(car: DriveableCar, reason: String) -> String:
	if not active:
		return ""
	if phase == Phase.RIDING:
		_drop_off(car, false)
	return _end(reason)


func _end(reason: String) -> String:
	if is_instance_valid(_passenger) and phase != Phase.RIDING:
		_passenger.errand = false
	_passenger = null
	var summary := reason
	if fares > 0:
		summary += "   ·   %d viajes, $%d" % [fares, earned]
	_finish_silently()
	return summary


func _finish_silently() -> void:
	if is_instance_valid(_passenger):
		_passenger.errand = false
	_passenger = null
	phase = Phase.IDLE
	remaining = 0.0
	hide()


func _curb_door(car: DriveableCar) -> Vector3:
	var right := car.global_basis.x
	var center := _nearest_block(car.global_position)
	var to_curb := Vector3(center.x, 0.0, center.y) - car.global_position
	var side := 1.0 if right.dot(to_curb) > 0.0 else -1.0
	return car.global_position + right * side * (car.definition.collision_size.x * 0.5 + 0.55)


func _nearest_block(point: Vector3) -> Vector2:
	var best := Vector2.ZERO
	var best_distance := INF
	for center in CityGrid.block_centers():
		var distance := center.distance_squared_to(Vector2(point.x, point.z))
		if distance < best_distance:
			best_distance = distance
			best = center
	return best


func _pick_destination(from: Vector3) -> Vector3:
	var lines := CityGrid.roads()
	var best := Vector3.ZERO
	for attempt in range(40):
		var road: float = lines[_rng.randi() % lines.size()]
		var block := _rng.randi_range(0, lines.size() - 2)
		var along := lines[block] + CityGrid.PITCH * 0.5
		var lane := 3.6 * (-1.0 if _rng.randf() < 0.5 else 1.0)
		var stop := CityGrid.lift(Vector3(road + lane, 0.12, along) if _rng.randf() < 0.5 else Vector3(along, 0.12, road + lane))
		if StreetPlan.zone(Vector2(stop.x, stop.z), -5.0) != StreetPlan.GRID:
			continue
		var gap := absf(stop.x - from.x) + absf(stop.z - from.z)
		best = stop
		if gap > 120.0 and gap < 320.0:
			break
	return best


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _greeting() -> String:
	return ["Buenas", "Qué tal", "Gracias por parar", "Ando con prisa"][_rng.randi() % 4]


func _save_record() -> void:
	var record := ConfigFile.new()
	record.load(RECORD_PATH)
	record.set_value("taxi", "mejor_turno", best_earned)
	if record.save(RECORD_PATH) != OK:
		push_warning("No se pudo guardar el récord del taxi")


func status(spot: Vector3) -> String:
	var what := "RECOGER" if phase != Phase.RIDING else "DESTINO"
	return "TAXI   ·   %s     ·     %d m     ·     %02d s     ·     $%d" % [what, roundi(_flat_distance(spot, global_position)), ceili(remaining), earned]


func marker_position() -> Vector3:
	return global_position


signal paid(amount: int)
