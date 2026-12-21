extends Node
## Animación para subir y bajar del coche.
## Al subir: camina a la puerta del conductor (lado izquierdo), abre la puerta, saca al
## conductor si lo hay, se sienta de espaldas al asiento, gira hacia el frente y cierra.
## Al bajar: abre la puerta desde el asiento, se levanta, sale hacia el lugar libre y la
## cierra. Con estrellas va más rápido, y moverte mientras caminas a la puerta lo cancela.

signal driver_pulled(car: DriveableCar, spot: Vector3)
signal entered(car: DriveableCar)
signal exited(car: DriveableCar)
signal cancelled(car: DriveableCar)

var player: PlayerController
var standing_spot: Callable
var mode := ""
var car: DriveableCar
var _occupied := false
var _driver_spot := Vector3.ZERO
var _time := 0.0
var _duration := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _yaw_from := 0.0
var _yaw_to := 0.0
var _haste := 1.0
## Lado por el que entra: -1 puerta del conductor, 1 puerta del copiloto
var _side := -1.0
var _stand_duration := 0.0


func busy() -> bool:
	return mode != ""


static func _yaw_for(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


func _seat() -> Vector3:
	return car.seat_frame() * player.seat_root(car)


func _door(side := _side) -> Vector3:
	var half := car.definition.collision_size * 0.5
	var door := car.to_global(Vector3(side * (half.x + 0.55), 0.0, -half.z * 0.08))
	door.y = CityGrid.surface_y(door.x, door.z, car.global_position.y) + CityTerrain.COLLISION_LIFT
	return door


func begin_enter(vehicle: DriveableCar, occupied: bool, stars: int) -> void:
	car = vehicle
	_occupied = occupied
	_haste = Ajustes.num("jugador", "prisa_subir_con_estrellas") if stars > 0 else 1.0
	player.begin_scripted()
	_from = player.global_position
	# Del lado del copiloto entra por esa puerta y se desliza al volante, como en GTA,
	# en vez de caminar a través del coche hasta la puerta del conductor
	_side = 1.0 if car.to_local(_from).x > 0.0 else -1.0
	var door := _door()
	if _side > 0.0 and standing_spot.is_valid() and standing_spot.call(door) == null:
		_side = -1.0
		door = _door()
	var reachable: Variant = standing_spot.call(door) if standing_spot.is_valid() else door
	# Si la puerta del conductor está tapada, entra desde donde estás
	_to = (reachable as Vector3) if reachable != null else _from
	_to.y = _from.y
	var gap := Vector2(_to.x - _from.x, _to.z - _from.z).length()
	if gap < 0.25:
		_start_open()
		return
	mode = "walk"
	_time = 0.0
	var speed := player.walk_speed if gap < 2.2 and _haste <= 1.0 else player.run_speed
	_duration = gap / speed
	player.play_clip("Walk" if speed == player.walk_speed else "Run", clampf(speed / player.walk_speed, 0.8, 1.6) if speed == player.walk_speed else 1.0)
	player.visual.rotation.y = _yaw_for(_to - _from)


## Se para frente a la puerta y la abre
func _start_open() -> void:
	mode = "open"
	_time = 0.0
	_duration = Ajustes.num("jugador", "segundos_abrir_puerta") / _haste
	player.visual.rotation.y = _yaw_for(_seat() - player.global_position)
	player.play_clip("Idle", 1.0)
	car.set_door(_side, true)


func _start_sit() -> void:
	mode = "sit"
	_time = 0.0
	_from = player.global_position
	_to = _seat()
	_driver_spot = _door(-1.0) + car.global_basis.z * 1.3
	_driver_spot.y = CityGrid.surface_y(_driver_spot.x, _driver_spot.z, car.global_position.y) + CityGrid.SIDEWALK_Y
	_yaw_from = _yaw_for(player.global_position - _seat()) if player.global_position.distance_to(_seat()) > 0.2 else car.rotation.y + PI * 0.5
	_yaw_to = car.rotation.y
	_duration = Ajustes.num("jugador", "segundos_subir") / _haste
	if _occupied:
		# El conductor sale empujado antes de que te sientes
		_duration += 0.25 / _haste
		driver_pulled.emit(car, _driver_spot)
	# Solo la parte en que se sienta; el resto del clip es estar sentado
	if player.has_clip("SitDown"):
		player.play_clip("SitDown", player.clip_length("SitDown") / maxf(0.1, _duration))
	else:
		player.play_clip("Sitting", player.seated_time / maxf(0.1, _duration))


func begin_exit(vehicle: DriveableCar, spot: Vector3, stars: int) -> void:
	car = vehicle
	_haste = Ajustes.num("jugador", "prisa_subir_con_estrellas") if stars > 0 else 1.0
	player.begin_scripted()
	mode = "stand"
	_time = 0.0
	_from = _seat()
	# Sale desde la altura del asiento
	_to = spot
	_yaw_from = car.rotation.y
	_yaw_to = _yaw_for(spot - _from)
	_duration = Ajustes.num("jugador", "segundos_bajar") / _haste
	player.global_position = _from
	player.visual.rotation.y = _yaw_from
	player.reset_physics_interpolation()
	# Primero abre la puerta del lado por el que sale, todavía sentado
	_side = 1.0 if car.to_local(spot).x > 0.0 else -1.0
	_stand_duration = _duration
	mode = "unlatch"
	_duration = Ajustes.num("jugador", "segundos_abrir_puerta") / _haste
	car.set_door(_side, true)


func _start_stand() -> void:
	mode = "stand"
	_time = 0.0
	_duration = _stand_duration
	player.play_clip("Standing", player.clip_length("Standing") / maxf(0.1, _duration))


func cancel() -> void:
	if mode == "":
		return
	var vehicle := car
	var was_exit := mode == "stand" or mode == "unlatch"
	var spot := _to
	if is_instance_valid(vehicle):
		vehicle.set_door(_side, false)
	mode = ""
	car = null
	if was_exit:
		player.end_scripted(spot)
		exited.emit(vehicle)
	else:
		player.end_scripted(player.global_position)
		cancelled.emit(vehicle)


func _physics_process(delta: float) -> void:
	if mode == "":
		return
	if not is_instance_valid(car) or car.is_queued_for_deletion() or car.is_destroyed or player.is_dead:
		cancel()
		return
	_time += delta
	var t := clampf(_time / maxf(0.01, _duration), 0.0, 1.0)
	match mode:
		"walk":
			# Moverte o alejarse el coche cancela la subida
			if preload("res://scripts/controles.gd").stick().length() > 0.5 or car.ground_speed > 3.0:
				cancel()
				return
			player.global_position = _from.lerp(_to, t)
			if t >= 1.0:
				_start_open()
		"open":
			if t >= 1.0:
				_start_sit()
		"unlatch":
			if t >= 1.0:
				_start_stand()
		"sit":
			var eased := smoothstep(0.0, 1.0, clampf((t - 0.15) / 0.85, 0.0, 1.0))
			var seat := _seat()
			player.global_position = _from.lerp(seat, eased)
			player.visual.rotation.y = lerp_angle(_yaw_from, _yaw_to, smoothstep(0.35, 1.0, t))
			if t >= 1.0:
				var vehicle := car
				mode = ""
				car = null
				# Ya sentado, jala la puerta; se cierra mientras arranca
				vehicle.set_door(_side, false)
				entered.emit(vehicle)
		"stand":
			var eased := smoothstep(0.0, 1.0, clampf(t / 0.8, 0.0, 1.0))
			player.global_position = _from.lerp(_to, eased)
			player.visual.rotation.y = lerp_angle(_yaw_from, _yaw_to, smoothstep(0.0, 0.5, t))
			if t >= 1.0:
				var vehicle := car
				var spot := _to
				mode = ""
				car = null
				# Ya afuera, cierra la puerta de un empujón
				vehicle.set_door(_side, false)
				player.end_scripted(spot)
				exited.emit(vehicle)
