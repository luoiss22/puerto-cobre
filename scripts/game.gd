extends Node3D

const PLAYER_SPAWN := Vector3(8.7, 0.15, 18.9)
## Con Isla Plata, la partida empieza en la Plaza del Estrecho, frente a la marina
const ISLAND_SPAWN := Vector3(864.0, 0.15, -36.3)
const Plata := preload("res://scripts/plata.gd")
const PaintShop := preload("res://scripts/paint_shop.gd")
const Controles := preload("res://scripts/controles.gd")

var _current_vehicle: DriveableCar
## Helicóptero pilotable y si el jugador va a los mandos
var _heli: FlyableHelicopter
var _flying := false
var _boarding: DriveableCar
var _boarding_time := 0.0
var _exit_query := PhysicsShapeQueryParameters3D.new()
var _nearby_query := PhysicsShapeQueryParameters3D.new()
var _access_query := PhysicsRayQueryParameters3D.new()
var _vehicle_prompt := ""
var _prompt_remaining := 0.0
var _blips: Array = []
var _blips_remaining := 0.0
var _respawning: bool = false
var _lancha_avisada := false
## Dónde empieza la partida y adónde regresa R: el centro de Puerto Cobre o la plaza de Isla Plata
var _home := PLAYER_SPAWN
var _fire_warned := false
var _wanted: WantedSystem
var _tracks := preload("res://scripts/tire_tracks.gd").new()
var _delivery := preload("res://scripts/delivery.gd").new()
var _paint_shop := PaintShop.new()
var _port_shop: PaintShop
var _taxi := preload("res://scripts/taxi_job.gd").new()
var _wallet := preload("res://scripts/wallet.gd").new()
var _race := preload("res://scripts/street_race.gd").new()
## Todas las carreras. `_race` es la que está en curso o la de salida más cercana
var _races := [_race]
var _vigilante := preload("res://scripts/vigilante.gd").new()
var _race_counting := false
var _armory := preload("res://scripts/armory.gd").new()
var _entry := preload("res://scripts/car_entry.gd").new()
var _last_jump_paid := -100000
const JUMP_RECORD_PATH := "user://puerto_cobre_record.cfg"
var _radio := AudioStreamPlayer.new()
var _tracks_by_station: Dictionary[int, AudioStreamWAV] = {}
var _station := 0
const STATIONS := ["RADIO APAGADA", "BRISA 91.3", "NEÓN 104.7"]
const SONGS := ["", "res://assets/radio/brisa.wav", "res://assets/radio/neon.wav"]

@onready var _plata := get_node_or_null("World/Isla/Plata") as Plata
@onready var player: PlayerController = $Player
@onready var camera_rig: FollowCameraRig = $CameraRig
@onready var hud: GameHud = $HUD


func _ready() -> void:
	Controles.register()
	add_child(_tracks)
	add_child(_delivery)
	add_child(_taxi)
	add_child(_wallet)
	_wallet.changed.connect(hud.update_money)
	hud.update_money(_wallet.money, 0)
	_taxi.paid.connect(_wallet.add)
	_delivery.paid.connect(_wallet.add)
	add_child(_race)
	add_child(_armory)
	_entry.player = player
	_entry.standing_spot = _standing_spot
	_entry.driver_pulled.connect(_on_driver_pulled)
	_entry.entered.connect(_finish_enter)
	_entry.exited.connect(func(_car) -> void: camera_rig.ignore_body(null))
	_entry.cancelled.connect(func(car: DriveableCar) -> void:
		camera_rig.ignore_body(null)
		if is_instance_valid(car):
			car.stopping_for_entry = false)
	add_child(_entry)
	_race.paid.connect(_wallet.add)
	if Volcan.enabled:
		var circuit := preload("res://scripts/street_race.gd").new()
		circuit.circuito = Volcan.pista.slice(0, Volcan.pista.size() - 1)
		var start := preload("res://scripts/brasa_sur.gd").recta() * Vector3(-3.0, 0, 0)
		circuit.salida = Vector2(start.x, start.z)
		circuit.clave = "autodromo"
		add_child(circuit)
		circuit.paid.connect(_wallet.add)
		_races.append(circuit)
	add_child(_vigilante)
	_vigilante.paid.connect(_wallet.add)
	_paint_shop.wallet = _wallet
	_paint_shop.position = CityGrid.lift(CityGrid.paint_shop())
	# El taller sigue la pendiente de la ladera para que los coches entren rodando
	var shop := CityGrid.paint_shop()
	_paint_shop.basis = Basis(Quaternion(Vector3.UP, CityTerrain.normal_at(shop.x, shop.z + 4.0)))
	# La escena pone al jugador como si la ciudad fuera plana
	if Isla.enabled and Ajustes.valor("mapa", "inicio_en_isla"):
		_home = ISLAND_SPAWN
		player.visual.rotation.y = -PI * 0.5
	if Volcan.enabled and Ajustes.valor("mapa", "inicio_en_caleta"):
		var plaza := Volcan.site_frame("caleta")
		_home = plaza * Vector3(4.6, 0, 6.6)
		_home.y = 0.12
		player.visual.rotation.y = plaza.basis.get_euler().y
	if Ajustes.valor("mapa", "inicio_en_helipuerto"):
		# Junto a la puerta del Helicóptero Cobre, viéndolo de frente: S lo aborda sin caminar
		_home = CityGrid.helipad() + Vector3(3.1, 0.15, 0.4)
		player.visual.rotation.y = PI * 0.5
	player.global_position = CityGrid.lift(_home)
	player.reset_physics_interpolation()
	add_child(_paint_shop)
	_paint_shop.finished.connect(_notice)
	if _plata != null:
		_port_shop = PaintShop.new()
		_port_shop.name = "TallerLonja"
		_port_shop.wallet = _wallet
		_port_shop.position = CityGrid.lift(Vector3(995, 0, -220))
		_port_shop.basis = Basis(Quaternion(Vector3.UP, CityTerrain.normal_at(995, -215)))
		_plata.add_child(_port_shop)
		_port_shop.finished.connect(_notice)
	_radio.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_radio)
	player.camera_rig = camera_rig
	_exit_query.shape = player.body_shape.shape
	_exit_query.collision_mask = 7
	_exit_query.exclude = [player.get_rid()]
	var reach := SphereShape3D.new()
	reach.radius = 3.8
	_nearby_query.shape = reach
	_nearby_query.collision_mask = 2
	_access_query.collision_mask = 3
	hud.pause_requested.connect(_toggle_pause)
	hud.reset_requested.connect(_restart, CONNECT_DEFERRED)
	hud.profile_requested.connect(_toggle_profile)
	_apply_profile()
	_wanted = WantedSystem.new()
	_wanted.name = "Policia"
	_wanted.player = player
	_wanted.camera = camera_rig.camera
	_wanted.vehicle_getter = func() -> DriveableCar: return _current_vehicle
	add_child(_wanted)
	player.weapons.camera = camera_rig.camera
	player.weapons.wanted = _wanted
	_wanted.stars_changed.connect(_on_stars_changed)
	_wanted.arrested.connect(func() -> void: _respawn_sequence("ARRESTADO", "Saliste de la comisaría de Puerto Cobre", Ajustes.entero("cartera", "multa_arresto"), "multa"))
	_wanted.escaped.connect(func() -> void: _notice("Perdiste a la policía"))
	player.died.connect(func() -> void: _respawn_sequence("TE MATARON", "Saliste del hospital de Puerto Cobre", Ajustes.entero("cartera", "cuenta_hospital"), "cuenta del hospital"))
	Eventos.coche_destruido.connect(_on_car_destroyed)
	Eventos.explosion.connect(_on_explosion)
	Eventos.salto.connect(_on_jump)
	Eventos.derrape.connect(_on_drift)
	Sonidos.prewarm()
	_spawn_heli()
	hud.prepare_map()
	camera_rig.follow(player, false)
	if _home != PLAYER_SPAWN:
		camera_rig.snap_to_target(0.12)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if Ajustes.valor("mapa", "inicio_en_helipuerto"):
			_notice("Helipuerto   ·   S para subir al helicóptero   ·   Pausa para ver el mapa", 6.0)
		elif _home == ISLAND_SPAWN:
			_notice("Isla Plata   ·   S en los aros turquesa   ·   F6 noche   ·   Pausa para ver el mapa", 6.0)
		elif _home != PLAYER_SPAWN:
			_notice("La Caleta   ·   Autódromo por la costera del oriente, río de lava al poniente   ·   Pausa para ver el mapa", 6.0)
		else:
			_notice("Pausa para ver el mapa: taller, armería, carrera, rampas y helipuerto", 6.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("pause"):
		_toggle_pause()
	elif event.is_action_pressed("toggle_profile"):
		_toggle_profile()
	elif _plata != null and event.is_action_pressed("toggle_night") and not get_tree().paused:
		_plata.toggle_night($WorldEnvironment, $Sun)
		_notice("Noche en el estrecho" if _plata.night else "Atardecer en el estrecho")
	elif event.is_action_pressed("toggle_fps"):
		hud.toggle_fps()
	else:
		return
	get_viewport().set_input_as_handled()


func _apply_profile() -> void:
	var viewport := get_viewport()
	match Ajustes.profile:
		Ajustes.Profile.NORMAL:
			viewport.msaa_3d = Viewport.MSAA_4X
			viewport.scaling_3d_scale = 1.0
		Ajustes.Profile.BALANCED:
			viewport.msaa_3d = Viewport.MSAA_2X
			viewport.scaling_3d_scale = 0.85
		Ajustes.Profile.PERFORMANCE:
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.scaling_3d_scale = 0.68
	$Sun.shadow_enabled = Ajustes.profile != Ajustes.Profile.PERFORMANCE
	$Sun.directional_shadow_max_distance = 52.0 if Ajustes.profile == Ajustes.Profile.BALANCED else 70.0
	hud.show_profile()


func _toggle_profile() -> void:
	Ajustes.next_profile()
	_apply_profile()
	get_tree().call_group("city_buildings", "refresh_draw_distance")
	_notice("Gráficos en modo " + Ajustes.PROFILE_NAMES[Ajustes.profile].to_lower())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not get_tree().paused:
		_toggle_pause()


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if not _respawning:
		if Input.is_action_just_pressed("wanted_up"):
			_wanted.raise_star()
		if Input.is_action_just_pressed("wanted_down"):
			_wanted.lower_star()
		if Input.is_action_just_pressed("recover"):
			if _wanted.stars > 0:
				_notice("No puedes volver al inicio con la policía encima")
			else:
				_recover()
		_update_vehicle_interaction(delta)
		if _current_vehicle != null:
			player.recover_stamina(delta)
			_update_drive_actions(delta)
		elif _flying:
			player.recover_stamina(delta)
			# El jugador va oculto dentro: la policía lo busca donde está el helicóptero
			player.global_position = _heli.global_position + Vector3.DOWN
	player.weapons.update_combat(delta, _current_vehicle, not _respawning and not _flying)
	camera_rig.aiming = player.weapons.aiming
	camera_rig.zoom_enabled = player.weapons.zoom_enabled()
	camera_rig.lock_target = player.weapons.auto_target if player.weapons.targeting else null
	_update_hud(delta)
	if player.visible and _current_vehicle == null and player.global_position.y < -10.0:
		_return_on_foot()
		camera_rig.snap_to_target()


func _update_drive_actions(delta: float) -> void:
	var change := int(Input.is_action_just_pressed("radio_next")) - int(Input.is_action_just_pressed("radio_previous"))
	if change != 0:
		_station = posmod(_station + change, STATIONS.size())
		_tune_radio()
		_notice(STATIONS[_station])
	if Input.is_action_just_pressed("activity") and _race.active:
		_race.cancel()
		_notice("Carrera cancelada")
	elif Input.is_action_just_pressed("activity") and _vigilante.can_use(_current_vehicle):
		if _vigilante.active:
			_notice(_vigilante.stop("Vigilante terminado"))
		else:
			if _delivery.active:
				_delivery.fail()
			_notice(_vigilante.start(_current_vehicle, _wanted.stars))
	elif Input.is_action_just_pressed("activity") and _taxi.is_taxi(_current_vehicle):
		if _taxi.active:
			_notice(_taxi.stop(_current_vehicle, "Turno de taxi terminado"))
		else:
			if _delivery.active:
				_delivery.fail()
			_notice(_taxi.start(_current_vehicle))
	elif Input.is_action_just_pressed("activity"):
		if _delivery.active:
			_delivery.fail()
			_notice("Entrega cancelada")
		else:
			_delivery.start(_current_vehicle.global_position)
			_notice("Ruta %d   ·   Frena en los %d círculos amarillos   ·   Cada entrega suma tiempo" % [_delivery.level, _delivery.stop_count()])
	if _delivery.active:
		var message := _delivery.update_route(_current_vehicle, delta)
		if not message.is_empty():
			_notice(message)
	if _taxi.active:
		var taxi_message: String = _taxi.update(_current_vehicle, _wanted.stars, delta)
		if not taxi_message.is_empty():
			_notice(taxi_message)
	if _vigilante.active:
		var vigilante_message: String = _vigilante.update(_current_vehicle, _wanted.stars, delta)
		if not vigilante_message.is_empty():
			_notice(vigilante_message)
	if not _race.active:
		for other in _races:
			if other.start_position().distance_squared_to(_current_vehicle.global_position) < _race.start_position().distance_squared_to(_current_vehicle.global_position):
				_race = other
	var race_message: String = _race.update(_current_vehicle, _delivery.active or _taxi.active or _vigilante.active, delta)
	if not race_message.is_empty():
		_notice(race_message)
	var countdown: String = _race.countdown_text()
	if countdown != "" or _race_counting:
		hud.show_big_message(countdown)
		_race_counting = countdown != ""
	if _current_vehicle.burning:
		if not _fire_warned:
			_fire_warned = true
			_notice("El coche se está quemando   ·   S para bajarte")
		_show_fuse(_current_vehicle.fuse_left())
	elif _fire_warned:
		_clear_fuse()
	for shop: PaintShop in [_paint_shop, _port_shop]:
		if shop != null:
			var shop_message := shop.update(_current_vehicle, _wanted, delta)
			if not shop_message.is_empty():
				_notice(shop_message)


## Cuenta regresiva grande que parpadea cada vez más rápido en los últimos segundos
func _show_fuse(left: float) -> void:
	var blink_rate := 2.0 if left > 3.0 else 5.0
	var lit := fmod(left * blink_rate, 1.0) > 0.35
	hud.show_big_message("¡BÁJATE!   " + str(ceili(left)) if lit else "")


func _clear_fuse() -> void:
	_fire_warned = false
	if not _race_counting:
		hud.show_big_message("")


func _tune_radio() -> void:
	_radio.stop()
	var volume := clampf(Ajustes.num("sonido", "radio") * Ajustes.num("sonido", "volumen_general"), 0.0, 1.0)
	if _station == 0 or volume <= 0.0:
		return
	var path: String = SONGS[_station]
	var song: AudioStreamWAV = _tracks_by_station.get(_station)
	if song == null:
		if ResourceLoader.exists(path):
			song = load(path) as AudioStreamWAV
		if song == null and FileAccess.file_exists(path):
			song = AudioStreamWAV.load_from_file(path)
		if song == null or song.get_length() <= 0.0:
			_station = 0
			return
		song.loop_mode = AudioStreamWAV.LOOP_FORWARD
		song.loop_end = roundi(song.get_length() * song.mix_rate)
		_tracks_by_station[_station] = song
	_radio.volume_db = linear_to_db(volume)
	_radio.stream = song
	_radio.play(fmod(Time.get_ticks_msec() * 0.001, song.get_length()))


func _vehicles() -> Array[DriveableCar]:
	var result: Array[DriveableCar] = []
	for node in get_tree().get_nodes_in_group("driveable_cars"):
		if not node.is_queued_for_deletion():
			result.append(node as DriveableCar)
	return result


func _update_vehicle_interaction(delta: float) -> void:
	if _entry.busy():
		return
	var pressed := Input.is_action_just_pressed("interact")
	if _flying:
		if pressed:
			_leave_heli()
		return
	if _current_vehicle != null:
		# Con el coche en marcha, S salta fuera y el personaje rueda por el suelo
		if pressed:
			_try_exit(_current_vehicle.ground_speed > 1.5)
		return
	if is_instance_valid(_boarding):
		_boarding_time += delta
		var car := _boarding
		if pressed or car.is_destroyed or car.is_queued_for_deletion() or not player.is_on_floor() or _boarding_time > 1.2 or not _can_reach(car, 4.6):
			_cancel_boarding()
		elif car.ground_speed < 1.5 and _boarding_time >= 0.28:
			_cancel_boarding()
			_enter_car(car)
		return
	if player.nado.escalera.activa:
		return
	if player.nado.activo:
		if not _lancha_avisada and player.nado.salida() != Vector3.INF:
			_lancha_avisada = true
			_notice("Hay escalera en el punto amarillo del radar   ·   S para pedir una lancha", 6.0)
		if player.nado.contra_pared > 1.6 and not _lancha_avisada:
			_lancha_avisada = true
			_notice("Por aquí no se sube   ·   S para pedir una lancha")
		if pressed:
			_pedir_lancha()
		return
	_lancha_avisada = false
	if not pressed or not player.is_on_floor():
		return
	if _plata != null:
		var stop := _plata.at(player.global_position)
		if not stop.is_empty():
			_notice(_plata.use(stop, player, _wallet, _wanted.stars, camera_rig, _standing_spot))
			_prompt_remaining = 0.0
			return
	var pad: int = _armory.pad_at(player.global_position)
	if pad >= 0:
		_notice(_armory.buy(pad, player, _wallet, _wanted.stars))
		return
	if _heli_in_reach():
		_board_heli()
		return
	var nearby := _nearest_vehicle()
	if nearby == null:
		return
	if nearby.police_kind == "" and not nearby.traffic_route.is_empty():
		_boarding = nearby
		_boarding_time = 0.0
		nearby.stopping_for_entry = true
	else:
		_enter_car(nearby)


func _cancel_boarding() -> void:
	if is_instance_valid(_boarding):
		_boarding.stopping_for_entry = false
	_boarding = null


func _can_reach(car: DriveableCar, reach: float) -> bool:
	if absf(car.velocity.y) > 1.0 or absf(player.global_position.y - car.global_position.y) >= 0.75:
		return false
	if player.global_position.distance_squared_to(car.global_position) > reach * reach:
		return false
	var eye := Vector3.UP * 0.8
	_access_query.from = player.global_position + eye
	_access_query.to = car.global_position + eye
	_access_query.exclude = [car.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(_access_query).is_empty()


func _nearest_vehicle() -> DriveableCar:
	if not player.is_on_floor():
		return null
	var nearest: DriveableCar
	var distance := 3.8
	_nearby_query.transform = Transform3D(Basis.IDENTITY, player.global_position + Vector3.UP * 0.8)
	var space := get_world_3d().direct_space_state
	for hit in space.intersect_shape(_nearby_query, 12):
		var vehicle := hit.collider as DriveableCar
		if vehicle == null or vehicle.is_queued_for_deletion():
			continue
		if vehicle.is_destroyed:
			continue
		var speed := vehicle.ground_speed
		if speed >= 1.5:
			if speed > 10.5 or vehicle.police_kind != "" or vehicle.traffic_route.is_empty():
				continue
			var local := vehicle.to_local(player.global_position)
			if absf(local.z) > 1.65 or absf(local.x) < vehicle.definition.collision_size.x * 0.5:
				continue
		if not _can_reach(vehicle, distance):
			continue
		distance = player.global_position.distance_to(vehicle.global_position)
		nearest = vehicle
	return nearest


func _enter_car(car: DriveableCar) -> void:
	var occupied := car.police_kind == "" and not car.traffic_route.is_empty()
	car.stopping_for_entry = true
	camera_rig.ignore_body(car)
	_entry.begin_enter(car, occupied, _wanted.stars)


func _spawn_heli() -> void:
	_build_helipad()
	_heli = FlyableHelicopter.new()
	_heli.position = _helipad() + Vector3.UP * (FlyableHelicopter.SKIDS + 0.05)
	# Mira hacia la ciudad
	_heli.rotation.y = 0.0
	$World.add_child(_heli)
	_heli.crashed.connect(_on_heli_crashed)


## El terreno queda plano alrededor del helipuerto (CityGrid._flat_zones)
func _helipad() -> Vector3:
	return CityGrid.lift(CityGrid.helipad())


## Losa con la H, a ras de la arena en la franja sur de la ciudad
func _build_helipad() -> void:
	var pad := _helipad()
	var parts := [
		[Vector3(16.0, 0.04, 16.0), Vector3(0.0, 0.02, 0.0), Color("7d7a74")],
		[Vector3(13.0, 0.045, 13.0), Vector3(0.0, 0.025, 0.0), Color("f2c230")],
		[Vector3(12.2, 0.05, 12.2), Vector3(0.0, 0.03, 0.0), Color("5c5a56")],
		[Vector3(1.0, 0.06, 6.0), Vector3(-2.2, 0.035, 0.0), Color("f4ead6")],
		[Vector3(1.0, 0.06, 6.0), Vector3(2.2, 0.035, 0.0), Color("f4ead6")],
		[Vector3(3.4, 0.06, 1.0), Vector3(0.0, 0.035, 0.0), Color("f4ead6")],
	]
	for part: Array in parts:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var material := StandardMaterial3D.new()
		material.albedo_color = part[2]
		material.roughness = 0.9
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.position = pad + part[1]
		$World.add_child(instance)
	var sign := Label3D.new()
	sign.text = "HELIPUERTO"
	sign.font = preload("res://assets/fonts/barlow-condensed.ttf")
	sign.font_size = 96
	sign.pixel_size = 0.012
	sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.modulate = Color("f2c230")
	sign.outline_modulate = Color("243136")
	sign.outline_size = 10
	sign.position = pad + Vector3(0.0, 4.5, -9.0)
	$World.add_child(sign)


func _heli_in_reach() -> bool:
	if not is_instance_valid(_heli) or not _heli.landed() or not player.is_on_floor():
		return false
	var offset := _heli.to_local(player.global_position)
	return absf(offset.x) < 3.6 and offset.z > -4.0 and offset.z < 3.0 and absf(player.global_position.y - (_heli.global_position.y - FlyableHelicopter.SKIDS)) < 0.8


func _board_heli() -> void:
	_flying = true
	_heli.piloted = true
	player.sit_in_vehicle(null)
	camera_rig.follow(_heli, true)
	_notice("Z SUBIR   ·   A BAJAR   ·   FLECHAS AVANZAR Y GIRAR   ·   W DE LADO")


func _leave_heli() -> void:
	if not _heli.landed():
		_notice("Aterriza para bajar")
		return
	var spot: Variant = _heli_exit_spot(_heli.global_position + Vector3.DOWN * FlyableHelicopter.SKIDS)
	if spot == null:
		_notice("No hay espacio para bajar aquí")
		return
	_exit_heli(spot)
	_notice("De vuelta a pie")


## Lugar libre junto al helicóptero. Si se posó sobre algo pequeño, como una
## parada de autobús, el jugador baja hasta el piso que haya debajo
func _heli_exit_spot(base: Vector3) -> Variant:
	var space := get_world_3d().direct_space_state
	var side := _heli.global_basis.x
	var back := _heli.global_basis.z
	for offset: Vector3 in [side * -2.4, side * 2.4, side * -3.6, side * 3.6, back * 5.0, back * -4.2, side * -6.0, side * 6.0]:
		var top := base + offset + Vector3.UP * 0.6
		var ray := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 400.0, 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			continue
		var spot: Variant = _standing_spot(hit["position"])
		if spot != null:
			return spot
	return null


func _exit_heli(spot: Vector3) -> void:
	_flying = false
	_heli.piloted = false
	player.stand_at(spot)
	player.visual.rotation.y = _heli.rotation.y
	camera_rig.follow(player, false)


func _on_heli_crashed(where: Vector3) -> void:
	if not _flying:
		return
	var spot: Variant = _heli_exit_spot(where)
	if spot == null:
		spot = CityGrid.snap_to_road(where)["position"]
	_exit_heli(spot)
	player.apply_damage(Ajustes.num("coches", "danio_explosion_dentro"))
	_notice("El helicóptero se estrelló")


func _on_driver_pulled(car: DriveableCar, spot: Vector3) -> void:
	var standing: Variant = _standing_spot(spot)
	$World.release_driver(standing if standing != null else spot, car.global_position)
	Eventos.alboroto.emit(car.global_position, 11.0)
	Eventos.crimen.emit("robar_coche", car.global_position)


func _finish_enter(car: DriveableCar) -> void:
	car.stopping_for_entry = false
	_current_vehicle = car
	player.weapons.vehicle = car
	player.sit_in_vehicle(car, player.seat_root(car))
	car.take_control()
	_tracks.follow(car)
	_tune_radio()
	camera_rig.follow(car, true)
	var job := "TAXI" if _taxi.is_taxi(car) else "VIGILANTE" if _vigilante.can_use(car) else "ENTREGA"
	_notice(car.definition.title + "   ·   NUM 8  " + job + "   ·   NUM 4 / 6  RADIO")


func _exit_spot(car: DriveableCar, lateral_only := false) -> Variant:
	var half := car.definition.collision_size * 0.5
	var best: Variant = null
	var best_score := -INF
	var space := get_world_3d().direct_space_state
	var approaching: Array[DriveableCar] = []
	for other in _vehicles():
		if other != car and other.ground_speed > 1.5 and other.global_position.distance_squared_to(car.global_position) < 36.0 * 36.0:
			approaching.append(other)
	for offset: Vector3 in [
		Vector3.LEFT * (half.x + 1.55), Vector3.RIGHT * (half.x + 1.55),
		Vector3.LEFT * (half.x + 0.65), Vector3.RIGHT * (half.x + 0.65),
		Vector3.BACK * (half.z + 0.85), Vector3.FORWARD * (half.z + 0.85),
		# En ladera o junto a una barda los lados cercanos pueden fallar: se prueba más lejos
		Vector3.LEFT * (half.x + 2.6), Vector3.RIGHT * (half.x + 2.6),
		Vector3(-(half.x + 1.2), 0, half.z * 0.7), Vector3(half.x + 1.2, 0, half.z * 0.7),
		Vector3(-(half.x + 1.2), 0, -half.z * 0.7), Vector3(half.x + 1.2, 0, -half.z * 0.7),
		Vector3.BACK * (half.z + 2.0), Vector3.FORWARD * (half.z + 2.0),
	]:
		if lateral_only and is_zero_approx(offset.x):
			continue
		var exit := car.to_global(offset)
		exit.y = CityGrid.surface_y(exit.x, exit.z, car.global_position.y) + CityTerrain.COLLISION_LIFT
		var candidate: Variant = _standing_spot(exit)
		if candidate == null:
			continue
		var point: Vector3 = candidate
		if _in_traffic_path(point, approaching):
			continue
		var start := car.global_position + Vector3.UP * 0.2
		_exit_query.exclude = [player.get_rid(), car.get_rid()]
		_exit_query.transform = Transform3D(Basis.IDENTITY, start + player.body_shape.position)
		_exit_query.motion = point + Vector3.UP * 0.2 - start
		var sweep := space.cast_motion(_exit_query)
		_exit_query.motion = Vector3.ZERO
		_exit_query.exclude = [player.get_rid()]
		if sweep[0] < 1.0:
			continue
		var score := 4.0 if CityGrid.on_sidewalk(point) else 0.0
		if offset.x != 0.0:
			score += 1.0
		if score > best_score:
			best_score = score
			best = point
	return best


func _in_traffic_path(spot: Vector3, cars: Array[DriveableCar]) -> bool:
	# Proyecta el movimiento de cada coche en su propio espacio durante la salida
	for vehicle in cars:
		var local := vehicle.to_local(spot)
		var motion := vehicle.global_basis.inverse() * vehicle.velocity * 0.7
		var size := vehicle.definition.collision_size
		var bounds := AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size).grow(0.4)
		if bounds.intersects_segment(local, local - motion) != null:
			return true
	return false


func _standing_spot(point: Vector3) -> Variant:
	var space := get_world_3d().direct_space_state
	# La ladera puede quedar un poco por encima o por debajo de la altura calculada
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.3, point + Vector3.DOWN * 1.4, 1)
	var floor_hit := space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit["normal"].y < 0.72:
		return null
	var floor_point: Vector3 = floor_hit["position"]
	var spot := floor_point + Vector3.UP * 0.035
	_exit_query.transform = Transform3D(Basis.IDENTITY, spot + player.body_shape.position)
	if not space.intersect_shape(_exit_query, 1).is_empty():
		return null
	return spot


## El hospital y la comisaría están en Puerto Cobre: después de morir o del arresto se sale
## en el centro aunque la partida haya empezado en la isla
func _return_on_foot(to_city := false) -> void:
	var base := PLAYER_SPAWN if to_city else _home
	for step in range(17):
		var along := ceilf(step * 0.5) * (1.0 if step % 2 else -1.0)
		for across: float in [0.0, 1.0]:
			var spot: Variant = _standing_spot(CityGrid.lift(base + Vector3(across, 0.0, along)))
			if spot != null:
				player.stand_at(spot)
				if base == ISLAND_SPAWN:
					player.visual.rotation.y = -PI * 0.5
				return
	player.stand_at(CityGrid.lift(base) + Vector3.UP * 2.8)


func _try_exit(allow_jump := false) -> void:
	var car := _current_vehicle
	var jumping := allow_jump and car.ground_speed > 1.5
	if absf(car.velocity.y) > 1.0 or not car.is_on_floor():
		_notice("Espera a tocar el suelo")
		return
	var spot: Variant = _exit_spot(car, jumping)
	if spot == null:
		_notice("Espera a que pasen los coches o busca espacio para bajar")
		return
	var motion := car.velocity
	var cancelled := _delivery.active
	_leave_vehicle(spot, jumping)
	if jumping:
		player.jump_from_car(motion)
	else:
		camera_rig.ignore_body(car)
		_entry.begin_exit(car, spot, _wanted.stars)
		if not cancelled:
			_notice("De vuelta a pie")


func _leave_vehicle(spot: Vector3, jumping := false) -> void:
	var car := _current_vehicle
	_radio.stop()
	if _delivery.active:
		_delivery.fail()
		_notice("Entrega cancelada al dejar el coche")
	if _taxi.active:
		_notice(_taxi.stop(car, "Dejaste el taxi   ·   Turno terminado"))
	if _race.cancel():
		_notice("Carrera cancelada al dejar el coche")
	if _vigilante.active:
		_notice(_vigilante.stop("Dejaste la patrulla   ·   Vigilante terminado"))
	if _fire_warned:
		_clear_fuse()
	_tracks.follow(null)
	car.park(jumping)
	player.stand_at(spot)
	player.visual.rotation.y = car.rotation.y
	_current_vehicle = null
	player.weapons.vehicle = null
	camera_rig.follow(player, false)


func _on_car_destroyed(car: Node3D) -> void:
	if car != _current_vehicle:
		return
	if _current_vehicle.hundido:
		_salir_nadando(_current_vehicle)
		return
	var spot: Variant = _exit_spot(_current_vehicle)
	if spot == null:
		spot = car.global_position + Vector3.UP * (_current_vehicle.definition.collision_size.y + 0.12)
	_leave_vehicle(spot)
	# Quedarse dentro hasta la explosión duele mucho más que la onda a pie
	player.apply_damage(Ajustes.num("coches", "danio_explosion_dentro"))
	_notice("El coche explotó")


## Desde el agua, una lancha regresa a donde se entró. Con policía encima nadie se acerca
func _pedir_lancha() -> void:
	if _wanted.stars > 0:
		_notice("Con la policía encima ninguna lancha se acerca")
		return
	var spot: Vector3 = player.nado.regreso(_standing_spot)
	if spot == Vector3.INF:
		_return_on_foot()
	else:
		player.stand_at(spot)
	camera_rig.snap_to_target()
	_notice("Una lancha te dejó cerca de donde entraste")


## El coche se pierde en el agua, pero quien iba dentro sale a flote junto a él
func _salir_nadando(car: DriveableCar) -> void:
	var at := car.global_position
	var y := maxf(at.y, Isla.water_y(Vector2(at.x, at.z)) - 1.35)
	var spot := Vector3(at.x, maxf(y, at.y + car.definition.collision_size.y + 0.1), at.z)
	for side: float in [-1.0, 1.0]:
		var p := car.to_global(Vector3(side * (car.definition.collision_size.x * 0.5 + 0.8), 0, 0))
		p.y = y
		_exit_query.exclude = [player.get_rid(), car.get_rid()]
		_exit_query.transform = Transform3D(Basis.IDENTITY, p + player.body_shape.position)
		if get_world_3d().direct_space_state.intersect_shape(_exit_query, 1).is_empty():
			spot = p
			break
	_exit_query.exclude = [player.get_rid()]
	_leave_vehicle(spot)
	_notice("El coche se hundió   ·   Nada hacia la orilla")


func _on_explosion(where: Vector3) -> void:
	var radius := Ajustes.num("coches", "radio_explosion")
	if _current_vehicle == null and player.visible:
		var distance := player.global_position.distance_to(where)
		if distance < radius:
			player.apply_damage(Ajustes.num("coches", "danio_explosion") * (1.0 - distance / radius * 0.6))
	for vehicle in _vehicles():
		var distance := vehicle.global_position.distance_to(where)
		if distance > 0.5 and distance < radius * 1.2:
			vehicle.apply_damage(350.0 * (1.0 - distance / (radius * 1.2)))
	for group in ["pedestrians", "police_officers"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			var offset := body.global_position - where
			if offset.length() < radius:
				body.call("knock_down", offset.normalized() * 8.0)


func _on_stars_changed(stars: int) -> void:
	if stars == 0:
		return
	_notice("NIVEL DE BÚSQUEDA  " + str(stars))


func _update_hud(delta: float) -> void:
	var driving := _current_vehicle != null
	var flying := _flying
	# Solo se guarda el texto. La interacción consulta la posición real al pulsar S.
	if driving or flying or _respawning or is_instance_valid(_boarding) or not player.is_on_floor():
		_prompt_remaining = 0.0
		_vehicle_prompt = ""
	else:
		_prompt_remaining -= delta
		if _prompt_remaining <= 0.0:
			_prompt_remaining = 0.08
			_vehicle_prompt = _plata.prompt(player.global_position) if _plata != null else ""
			if _vehicle_prompt.is_empty():
				var nearby := _nearest_vehicle()
				if _heli_in_reach():
					_vehicle_prompt = "S   SUBIR AL " + FlyableHelicopter.TITLE
				elif nearby != null:
					_vehicle_prompt = ("S   TOMAR " if not nearby.traffic_route.is_empty() else "S   SUBIR A ") + nearby.definition.title
	var prompt := ""
	if _entry.busy():
		prompt = ""
	elif is_instance_valid(_boarding):
		prompt = "DETENIENDO EL COCHE   ·   S  CANCELAR"
	elif driving and _current_vehicle.ground_speed <= 1.5 and absf(_current_vehicle.velocity.y) <= 1.0:
		prompt = "S / TRIÁNGULO   BAJAR DEL COCHE"
	elif flying:
		prompt = "S   BAJAR DEL HELICÓPTERO" if _heli.landed() and _heli.spin > 0.5 else "ARRANCANDO ROTOR" if _heli.spin < 0.75 else ""
	elif not driving and not _respawning and _armory.pad_at(player.global_position) >= 0:
		prompt = _armory.prompt(_armory.pad_at(player.global_position))
	else:
		prompt = _vehicle_prompt
	var motion := player.get_real_velocity()
	var speed := _current_vehicle.ground_speed * 3.6 if driving else _heli.ground_speed * 3.6 if flying else Vector2(motion.x, motion.z).length() * 3.6
	var title := _current_vehicle.definition.title if driving else FlyableHelicopter.TITLE if flying else "A PIE"
	if driving:
		title += "   " + str(roundi(_current_vehicle.health / _current_vehicle.max_health * 100.0)) + "%"
	elif flying:
		title += "   " + str(maxi(0, roundi(_heli.altitude()))) + " M"
	hud.update_status(driving or flying, speed, prompt, title)
	var route_text := ""
	if driving and _delivery.active:
		route_text = _delivery.status(_current_vehicle.global_position)
	elif driving and _taxi.active:
		route_text = _taxi.status(_current_vehicle.global_position)
	elif driving and _vigilante.active:
		route_text = _vigilante.status(_current_vehicle.global_position)
	elif driving and _race.active:
		route_text = _race.status(_current_vehicle.global_position)
	hud.show_route(route_text)
	var reversing := driving and _current_vehicle.signed_speed < -0.15
	var checking_rear := driving and _current_vehicle.ground_speed < 1.5 and (Input.is_action_pressed("look_back") or Input.is_action_pressed("reverse"))
	var rear_gap := _current_vehicle.rear_clearance() if reversing or checking_rear else INF
	hud.update_parking(reversing, rear_gap, _current_vehicle.gear if driving else 0)
	hud.update_vitals(player.health, player.max_health, player.armor, player.max_armor, player.hurt_flash)
	hud.update_stamina(player.stamina, player.exhausted, not driving and not flying and not _respawning)
	hud.update_air(player.nado.aire if not driving and not flying and not _respawning else 1.0)
	hud.update_arrest(_wanted.arrest_progress / _wanted.arrest_duration(driving) if not _respawning else 0.0)
	hud.update_weapon(player.weapons, camera_rig.camera)
	hud.update_wanted(_wanted.stars, _wanted.stars > 0 and not _wanted.is_seen)
	var focus: Node3D = _current_vehicle if driving else _heli if flying else player
	var view := camera_rig.camera.global_basis
	var right_axis := Vector2(view.x.x, view.x.z).normalized()
	var forward_axis := Vector2(-view.z.x, -view.z.z).normalized()
	var facing := -focus.global_basis.z if driving or flying else -player.visual.global_basis.z
	_blips_remaining -= delta
	if _blips_remaining <= 0.0:
		_blips = _radar_blips(focus.global_position)
		_blips_remaining = 0.08
	hud.update_radar(focus.global_position, right_axis, forward_axis, Vector2(facing.x, facing.z), _blips)
	hud.update_district(CityGrid.district(focus.global_position))


func _radar_blips(center: Vector3) -> Array:
	var blips: Array = []
	if _delivery.active:
		blips.append({"position": _delivery.global_position, "kind": "delivery"})
	if _taxi.active:
		blips.append({"position": _taxi.marker_position(), "kind": "delivery"})
	# Nadando en la presa, la salida más cercana
	if player.visible and player.nado.activo and player.nado.salida() != Vector3.INF:
		blips.append({"position": player.nado.salida(), "kind": "delivery"})
	blips.append({"position": _armory.entrance(), "kind": "shop"})
	if is_instance_valid(_heli) and not _flying and not _heli.wrecked:
		blips.append({"position": _heli.global_position, "kind": "helipad"})
	if _vigilante.active and _vigilante.suspect_position() != Vector3.INF:
		blips.append({"position": _vigilante.suspect_position(), "kind": "suspect", "edge": true})
	if _race.active:
		blips.append({"position": _race.next_gate(), "kind": "delivery"})
	else:
		for other in _races:
			blips.append({"position": other.start_position(), "kind": "race"})
	# Con estrellas el taller de pintura se marca en el borde del radar aunque esté lejos
	var nearest := _paint_shop
	if _port_shop != null and center.distance_squared_to(_port_shop.entrance()) < center.distance_squared_to(_paint_shop.entrance()):
		nearest = _port_shop
	for shop: PaintShop in [_paint_shop, _port_shop]:
		if shop != null:
			blips.append({"position": shop.entrance(), "kind": "paint", "edge": shop == nearest and _wanted.stars > 0 and _current_vehicle != null})
	for car in _wanted.police_cars():
		if not car.is_destroyed:
			var kind := "patrol" if _wanted.stars == 0 else "car"
			blips.append({"position": car.global_position, "kind": kind, "phase": float(car.get_instance_id() % 7) * 0.07})
	for officer in _wanted.officers():
		if not officer.is_down:
			blips.append({"position": officer.global_position, "kind": "officer"})
	for heli in _wanted.helis():
		blips.append({"position": heli.global_position, "kind": "heli"})
	# Dejar margen para el movimiento hasta la próxima actualización del radar.
	var reach := GameHud.Radar.RANGE + 5.0
	for node in get_tree().get_nodes_in_group("pickups"):
		var pickup := node as Pickup
		if not pickup.is_available:
			continue
		var spot := pickup.global_position
		if Vector2(spot.x - center.x, spot.z - center.z).length_squared() <= reach * reach:
			blips.append({"position": spot, "kind": pickup.kind})
	return blips


func _notice(text: String, duration := 3.0) -> void:
	hud.show_notice(text, duration)


func _recover() -> void:
	if _delivery.active:
		_notice("Cancela la entrega con Num 8 antes de regresar")
		return
	if _taxi.active:
		_notice("Termina el turno de taxi con Num 8 antes de regresar")
		return
	if _race.active:
		_notice("Cancela la carrera con Num 8 antes de regresar")
		return
	if _vigilante.active:
		_notice("Termina el vigilante con Num 8 antes de regresar")
		return
	_cancel_boarding()
	if _flying:
		_notice("Aterriza y baja del helicóptero antes de regresar")
		return
	if _current_vehicle != null:
		if not _current_vehicle.recover():
			_notice("El punto de regreso está ocupado")
			return
	else:
		_return_on_foot()
	camera_rig.snap_to_target()
	_notice("De vuelta al inicio")


func _on_drift(seconds: float, meters: float) -> void:
	if _current_vehicle == null or _respawning:
		return
	var pay := roundi(meters * Ajustes.num("cartera", "pago_por_metro_derrape"))
	var message := "DERRAPE   ·   %.1f s   ·   %d m de lado" % [seconds, roundi(meters)]
	if pay > 0:
		_wallet.add(pay)
		message += "   ·   +$%d" % pay
	_notice(message)


func _on_jump(distance: float, seconds: float) -> void:
	if distance < 10.0 or _current_vehicle == null or _respawning:
		return
	var message := "SALTO   ·   %d m   ·   %.1f s" % [roundi(distance), seconds]
	var now := Time.get_ticks_msec()
	# Para que no se pueda exprimir la misma rampa una y otra vez
	if now - _last_jump_paid > 8000:
		_last_jump_paid = now
		var pay := roundi(distance * Ajustes.num("cartera", "pago_por_metro_salto"))
		_wallet.add(pay)
		message += "   ·   +$%d" % pay
	var record := ConfigFile.new()
	record.load(JUMP_RECORD_PATH)
	if distance > float(record.get_value("saltos", "mejor_distancia", 0.0)):
		record.set_value("saltos", "mejor_distancia", snappedf(distance, 0.1))
		record.save(JUMP_RECORD_PATH)
		message += "   ·   Récord"
	_notice(message)


func _respawn_sequence(title: String, place: String, fee: int = 0, fee_name: String = "") -> void:
	if _respawning:
		return
	_respawning = true
	_entry.cancel()
	_radio.stop()
	_delivery.fail()
	_taxi.stop(_current_vehicle, "")
	_vigilante.stop("")
	_race.cancel()
	_race_counting = false
	_cancel_boarding()
	if _flying:
		_flying = false
		_heli.piloted = false
	player.controls_locked = true
	_wanted.suspended = true
	if _current_vehicle != null:
		_current_vehicle.park()
		_tracks.follow(null)
	hud.show_big_message(title)
	await get_tree().create_timer(3.2, false).timeout
	_current_vehicle = null
	player.weapons.vehicle = null
	_wanted.reset_all()
	_wanted.suspended = false
	player.reset_vitals()
	player.weapons.reset_loadout()
	_return_on_foot(true)
	camera_rig.follow(player, false)
	hud.show_big_message("")
	_respawning = false
	var charged: int = _wallet.take(fee)
	if charged > 0:
		place += "   ·   %s $%d" % [fee_name, charged]
	_notice(place)


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	hud.show_pause(paused)


func _restart() -> void:
	# Recrear también los coches y peatones que ya salieron de la escena
	var tree := get_tree()
	var result := tree.reload_current_scene()
	if result != OK:
		push_error("No se pudo reiniciar Puerto Cobre. " + error_string(result))
		hud.show_restart_error()
		return
	tree.paused = false
