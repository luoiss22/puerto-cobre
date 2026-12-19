extends Node3D

const STOP_RADIUS := 6.0
const RECORD_PATH := "user://puerto_cobre_record.cfg"
## Metros por segundo que se esperan de un conductor normal entre paradas
const LEG_SPEED := 11.0
var remaining := 0.0
## Nivel de la ruta actual. Sube al completar una y vuelve a 1 si fallas o cancelas
var level := 1
var best_level := 0
var _stops: Array[Vector3] = []
var _step := 0
var _rng := RandomNumberGenerator.new()
var _ring := MeshInstance3D.new()
var _label := Label3D.new()
var active: bool:
	get:
		return remaining > 0.0


func _ready() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = STOP_RADIUS - 0.32
	mesh.outer_radius = STOP_RADIUS
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("ffd36c")
	mesh.material = paint
	_ring.mesh = mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 3.4
	_label.pixel_size = 0.012
	_label.font = preload("res://assets/fonts/barlow-condensed.ttf")
	_label.font_size = 54
	_label.outline_size = 10
	_label.modulate = paint.albedo_color
	add_child(_label)
	hide()
	_rng.randomize()
	var record := ConfigFile.new()
	if record.load(RECORD_PATH) == OK:
		best_level = int(record.get_value("entregas", "mejor_nivel", 0))


func start(spot: Vector3) -> void:
	_stops.clear()
	var previous := spot
	for index in range(stop_count()):
		var stop := _pick_stop(previous)
		_stops.append(stop)
		previous = stop
	_step = 0
	remaining = _leg_time(spot, _stops[0])
	global_position = _stops[0]
	reset_physics_interpolation()
	show()


func stop_count() -> int:
	return mini(2 + level, 8)


## Un punto junto a la banqueta a media cuadra, a una distancia razonable del anterior
func _pick_stop(from: Vector3) -> Vector3:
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
		if gap > 90.0 and gap < 230.0:
			break
	return best


func _leg_time(from: Vector3, to: Vector3) -> float:
	# Distancia por las calles, con algo menos de margen en niveles altos
	var gap := absf(to.x - from.x) + absf(to.z - from.z)
	var tightness := clampf(1.0 - float(level - 1) * 0.05, 0.7, 1.0)
	return gap / LEG_SPEED * tightness + 8.0


func cancel() -> void:
	remaining = 0.0
	hide()


func fail() -> void:
	cancel()
	level = 1


func update_route(car: DriveableCar, delta: float) -> String:
	remaining = maxf(0.0, remaining - delta)
	if not active:
		fail()
		return "Se acabó el tiempo de entrega"
	var distance := car.global_position.distance_to(global_position)
	_label.text = "FRENA" if distance <= STOP_RADIUS else "ENTREGA %d" % (_step + 1)
	if distance > STOP_RADIUS or car.ground_speed > 2.0 or not car.is_on_floor():
		return ""
	_step += 1
	if _step == _stops.size():
		cancel()
		car.repair()
		var pay := roundi(Ajustes.num("cartera", "pago_entrega_por_parada") * _stops.size() * (1.0 + 0.1 * (level - 1)))
		paid.emit(pay)
		var message := "RUTA %d COMPLETA   ·   $%d   ·   Coche reparado" % [level, pay]
		if level > best_level:
			best_level = level
			_save_record()
			message += "   ·   Récord nuevo"
		level += 1
		return message + "   ·   Num 8 para la ruta %d" % level
	var bonus := _leg_time(_stops[_step - 1], _stops[_step])
	remaining += bonus
	global_position = _stops[_step]
	_label.text = "ENTREGA %d" % (_step + 1)
	reset_physics_interpolation()
	return "Paquete entregado   ·   %d de %d   ·   +%d s" % [_step, _stops.size(), roundi(bonus)]


func _save_record() -> void:
	var record := ConfigFile.new()
	record.load(RECORD_PATH)
	record.set_value("entregas", "mejor_nivel", best_level)
	if record.save(RECORD_PATH) != OK:
		push_warning("No se pudo guardar el récord de entregas")


func status(spot: Vector3) -> String:
	return "RUTA %d   ·   ENTREGA   %d / %d     ·     %d m     ·     %02d s" % [level, _step + 1, _stops.size(), roundi(spot.distance_to(global_position)), ceili(remaining)]


signal paid(amount: int)
