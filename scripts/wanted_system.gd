class_name WantedSystem
extends Node3D

## Estrellas de búsqueda, aparición de patrullas, agentes y helicópteros, vista y arresto

signal stars_changed(stars: int)
signal arrested
signal escaped

const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const POLICE_SEDAN: VehicleDefinition = preload("res://assets/vehicles/patrulla.tres")
const POLICE_VAN: VehicleDefinition = preload("res://assets/vehicles/swat.tres")
const ARMY_TRUCK: VehicleDefinition = preload("res://assets/vehicles/ejercito.tres")

var player: PlayerController
var camera: Camera3D
var vehicle_getter: Callable
var stars: int = 0
## Delitos contra la propia policía: la víctima es el testigo, así que cuentan siempre
const POLICE_CRIMES := ["herir_policia", "matar_policia", "atropellar_policia", "chocar_patrulla", "destruir_patrulla", "robar_patrulla", "derribar_helicoptero", "disparar_cerca_policia"]
var points: float = 0.0
var unseen_time: float = 0.0
var is_seen: bool = false
var arrest_progress: float = 0.0
var suspended: bool = false
var _car_timer: float = 0.0
var _heli_timer: float = 0.0
var _roadblock_timer: float = 12.0
var _roadblock: Array[DriveableCar] = []
var _vision_timer: float = 0.0
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _space_query := PhysicsShapeQueryParameters3D.new()
var _shot_players: Array[AudioStreamPlayer3D] = []
## Último lugar donde la policía te vio. Si te pierden de vista un rato, buscan ahí
var _search_marker := Node3D.new()
var _last_seen_velocity := Vector3.ZERO
var _crime_cooldowns: Dictionary = {}


func _ready() -> void:
	_search_marker.name = "UltimoAvistamiento"
	add_child(_search_marker)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.randomize()
	_ray.collision_mask = 1
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.0, 6.0)
	_space_query.shape = box
	_space_query.collision_mask = 7
	Eventos.crimen.connect(_on_crime)


func target_node() -> Node3D:
	var vehicle: Node3D = vehicle_getter.call() if vehicle_getter.is_valid() else null
	return vehicle if vehicle != null else player


func police_cars() -> Array[DriveableCar]:
	var result: Array[DriveableCar] = []
	for node in get_tree().get_nodes_in_group("police_cars"):
		if not node.is_queued_for_deletion():
			result.append(node as DriveableCar)
	return result


func officers() -> Array[PoliceOfficer]:
	var result: Array[PoliceOfficer] = []
	for node in get_tree().get_nodes_in_group("police_officers"):
		if not node.is_queued_for_deletion():
			result.append(node as PoliceOfficer)
	return result


func helis() -> Array[PoliceHelicopter]:
	var result: Array[PoliceHelicopter] = []
	for node in get_tree().get_nodes_in_group("police_helis"):
		if not node.is_queued_for_deletion():
			result.append(node as PoliceHelicopter)
	return result


func _physics_process(delta: float) -> void:
	if suspended:
		return
	var target := target_node()
	var active := stars > 0
	if stars == 0 and points > 0.0:
		points = maxf(0.0, points - Ajustes.num("busqueda", "olvido_por_segundo") * delta)
	for kind: String in _crime_cooldowns.keys():
		_crime_cooldowns[kind] = float(_crime_cooldowns[kind]) - delta
		if float(_crime_cooldowns[kind]) <= 0.0:
			_crime_cooldowns.erase(kind)
	var chase: Node3D = target
	if active and not is_seen and unseen_time < 4.0:
		# Suponen que seguiste en la misma dirección unos segundos
		_search_marker.global_position += _last_seen_velocity * delta
	if active and is_searching():
		chase = _search_marker
	var ram := Ajustes.por_estrella("policia", "embestida", stars)
	for car in police_cars():
		car.pursuit_target = chase if active else null
		car.ram_margin = ram
		if active and car.leaving:
			car.resume_pursuit()
		elif not active and not car.leaving and not car.is_destroyed:
			car.leave_patrol()
	for officer in officers():
		officer.target = target if active else null
	for heli in helis():
		heli.target = chase if active else null
		heli.searching = chase != target
		if not active:
			heli.leaving = true
	if active:
		_update_vision(target)
		if stars == 0:
			return
		_update_cars(delta, target, chase)
		_update_helis(delta, chase)
		_update_arrest(delta, target)
	else:
		_update_patrols(delta, target)
	_cleanup(chase)


## Sin estrellas unas pocas patrullas recorren la ciudad. Son las que pueden verte cometer un delito.
func _update_patrols(delta: float, target: Node3D) -> void:
	var desired := Ajustes.entero("policia", "patrullas_ronda")
	var working := 0
	for car in police_cars():
		if not car.is_destroyed:
			working += 1
	_car_timer -= delta
	if working < desired and _car_timer <= 0.0:
		_car_timer = 4.0
		var car := _spawn_police_car(target, "policia")
		if car != null:
			car.leave_patrol()


## Sin estrellas, un delito solo cuenta si un policía (patrulla, agente o helicóptero)
## ve el lugar o te ve a ti en ese momento. Los civiles no te ponen estrellas
func _witnessed(kind: String, where: Vector3) -> bool:
	if stars > 0 or kind in POLICE_CRIMES or not Ajustes.valor("busqueda", "solo_con_testigos"):
		return true
	var points_to_check: Array[Vector3] = [where + Vector3.UP]
	var target := target_node()
	if is_instance_valid(target):
		points_to_check.append(target.global_position + Vector3.UP)
	var sight := Ajustes.num("busqueda", "distancia_vista")
	for point: Vector3 in points_to_check:
		for car in police_cars():
			if not car.is_destroyed and _sees(car.global_position + Vector3.UP * 1.5, point, sight):
				return true
		for officer in officers():
			if not officer.is_down and _sees(officer.global_position + Vector3.UP * 1.5, point, sight):
				return true
		for heli in helis():
			if _heli_ve(heli, point):
				return true
	return false


## La policía te perdió de vista lo bastante para ir a buscarte donde te vio
func is_searching() -> bool:
	return stars > 0 and unseen_time >= Ajustes.num("busqueda", "segundos_para_buscar")


func escape_time() -> float:
	return Ajustes.num("busqueda", "segundos_para_perder") + Ajustes.num("busqueda", "segundos_extra_por_estrella") * float(stars)


func _update_vision(target: Node3D) -> void:
	_vision_timer -= get_physics_process_delta_time()
	if _vision_timer > 0.0:
		return
	_vision_timer = 0.25
	var target_point := target.global_position + Vector3.UP
	var sight := Ajustes.num("busqueda", "distancia_vista")
	is_seen = false
	for car in police_cars():
		if not car.is_destroyed and _sees(car.global_position + Vector3.UP * 1.5, target_point, sight):
			is_seen = true
			break
	if not is_seen:
		for officer in officers():
			if not officer.is_down and _sees(officer.global_position + Vector3.UP * 1.5, target_point, sight):
				is_seen = true
				break
	if not is_seen:
		for heli in helis():
			if _heli_ve(heli, target_point):
				is_seen = true
				break
	if is_seen:
		unseen_time = 0.0
		_search_marker.global_position = target.global_position
		_last_seen_velocity = Vector3.ZERO
		if target is CharacterBody3D:
			_last_seen_velocity = (target as CharacterBody3D).velocity
			_last_seen_velocity.y = 0.0
			_last_seen_velocity = _last_seen_velocity.limit_length(25.0)
		return
	unseen_time += 0.25
	if unseen_time >= escape_time():
		clear_wanted()
		escaped.emit()


func _sees(from: Vector3, to: Vector3, reach: float) -> bool:
	if from.distance_to(to) > reach:
		return false
	return has_clear_shot(from, to)


func has_clear_shot(from: Vector3, to: Vector3) -> bool:
	_ray.from = from
	_ray.to = to
	return get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _update_cars(delta: float, target: Node3D, chase: Node3D) -> void:
	var desired := int(Ajustes.por_estrella("policia", "patrullas", stars))
	var working := 0
	for car in police_cars():
		if not car.is_destroyed and not _roadblock.has(car):
			working += 1
	if chase == target:
		_update_roadblock(delta, target)
	_car_timer -= delta
	if working < desired and _car_timer <= 0.0:
		_car_timer = 1.0
		# Mientras te buscan, los refuerzos llegan a donde te vieron por última vez
		_spawn_police_car(chase)
	var stopped := target is DriveableCar and (target as DriveableCar).ground_speed < 1.2
	for car in police_cars():
		if car.is_destroyed:
			continue
		var distance := car.global_position.distance_to(target.global_position)
		if (target == player or stopped) and not car.deployed and not car.crew_deployed_once and distance < 16.0:
			car.deploy()
			_spawn_officers(car)
		elif car.deployed:
			var crew_present := false
			for officer in officers():
				if officer.home_patrol == car and not officer.is_down:
					crew_present = true
					break
			if not crew_present:
				car.resume_pursuit()


## Con suficientes estrellas, dos patrullas se atraviesan en tu calle más adelante.
## Dejan huecos a los lados y en medio: se puede pasar con cuidado o embistiendo.
func _update_roadblock(delta: float, target: Node3D) -> void:
	var still_up := false
	for car in _roadblock:
		if is_instance_valid(car) and not car.is_destroyed and car.deployed and car.global_position.distance_to(target.global_position) < 170.0:
			still_up = true
	if not still_up:
		_roadblock.clear()
	_roadblock_timer -= delta
	var from := Ajustes.entero("policia", "barricada_desde")
	if still_up or _roadblock_timer > 0.0 or from < 1 or from > 6 or stars < from or not target is DriveableCar:
		return
	var driven := target as DriveableCar
	var velocity := Vector3(driven.velocity.x, 0.0, driven.velocity.z)
	if velocity.length() < 10.0:
		return
	_roadblock_timer = 3.0
	var origin := driven.global_position
	var along_z := absf(velocity.z) > absf(velocity.x)
	var heading_sign := signf(velocity.z if along_z else velocity.x)
	var road := CityGrid.nearest_road(origin.x if along_z else origin.z)
	if absf((origin.x if along_z else origin.z) - road) > CityGrid.ROAD_HALF:
		return
	# Media cuadra adelante, lejos de los cruces, entre 95 y 150 m
	var here := origin.z if along_z else origin.x
	var limit := CityGrid.half_extent()
	var best := INF
	for junction in CityGrid.roads():
		var middle := junction + CityGrid.PITCH * 0.5
		var plan_point := Vector2(road, middle) if along_z else Vector2(middle, road)
		if StreetPlan.zone(plan_point, -2.0) != StreetPlan.GRID:
			continue
		var ahead := (middle - here) * heading_sign
		if ahead < 95.0 or ahead > 150.0 or absf(middle) > limit:
			continue
		if absf(ahead - 120.0) < absf(best - 120.0):
			best = ahead
	if best == INF:
		return
	var center := CityGrid.lift(Vector3(road, 0.05, here + best * heading_sign) if along_z else Vector3(here + best * heading_sign, 0.05, road))
	var across := Vector3.RIGHT if along_z else Vector3.BACK
	var kind := _unit_kind()
	var placed: Array[DriveableCar] = []
	for side: float in [-1.0, 1.0]:
		# Atravesadas y un poco abiertas en V
		var yaw := atan2(-across.x, -across.z) + side * 0.4
		var spot := center + across * side * 3.4
		_space_query.transform = Transform3D(Basis(Vector3.UP, yaw), spot + Vector3.UP * 1.1)
		if not get_world_3d().direct_space_state.intersect_shape(_space_query, 1).is_empty():
			continue
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = POLICE_SEDAN if kind == "policia" else ARMY_TRUCK if kind == "ejercito" else POLICE_VAN
		car.transform = Transform3D(Basis(Vector3.UP, yaw), spot)
		add_child(car)
		car.make_police(kind)
		car.deploy()
		placed.append(car)
	if placed.is_empty():
		return
	for car in placed:
		_spawn_officers(car)
	for officer in officers():
		if is_instance_valid(officer.home_patrol) and placed.has(officer.home_patrol):
			officer.guarding = true
	_roadblock = placed
	_roadblock_timer = Ajustes.num("policia", "segundos_entre_barricadas")


func _unit_kind() -> String:
	var swat := Ajustes.entero("policia", "swat_desde")
	var army := Ajustes.entero("policia", "ejercito_desde")
	if army >= 1 and army <= 6 and stars >= army:
		return "ejercito" if _rng.randf() < 0.75 else "swat"
	if swat >= 1 and swat <= 6 and stars >= swat:
		return "swat" if _rng.randf() < 0.6 else "policia"
	return "policia"


func _spawn_police_car(target: Node3D, forced_kind := "") -> DriveableCar:
	var kind := forced_kind if forced_kind != "" else _unit_kind()
	var definition := POLICE_SEDAN if kind == "policia" else ARMY_TRUCK if kind == "ejercito" else POLICE_VAN
	var origin := target.global_position
	for attempt in range(30):
		var angle := _rng.randf() * TAU
		var reach := _rng.randf_range(70.0, 120.0)
		var snapped := CityGrid.snap_to_road(origin + Vector3(cos(angle), 0.0, sin(angle)) * reach)
		var spot: Vector3 = snapped["position"]
		var gap := spot.distance_to(Vector3(origin.x, spot.y, origin.z))
		if gap < 55.0 or gap > 140.0:
			continue
		if attempt < 22 and camera.is_position_in_frustum(spot + Vector3.UP):
			continue
		var toward := origin - spot
		var yaw := 0.0
		if snapped["vertical"]:
			yaw = 0.0 if toward.z < 0.0 else PI
		else:
			yaw = -PI * 0.5 if toward.x > 0.0 else PI * 0.5
		_space_query.transform = Transform3D(Basis(Vector3.UP, yaw), spot + Vector3.UP * 1.1)
		if not get_world_3d().direct_space_state.intersect_shape(_space_query, 1).is_empty():
			continue
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = definition
		car.transform = Transform3D(Basis(Vector3.UP, yaw), spot)
		add_child(car)
		car.make_police(kind)
		return car
	return null


func _spawn_officers(car: DriveableCar) -> void:
	var limit := Ajustes.entero("policia", "agentes_maximos")
	var count := Ajustes.entero("policia", "agentes_por_patrulla")
	for index in range(count):
		if officers().size() >= limit:
			return
		var side := -1.0 if index % 2 == 0 else 1.0
		var offset := car.global_basis.x * side * 1.9 + (-car.global_basis.z) * (0.8 - float(index / 2) * 1.2)
		var officer := PoliceOfficer.new()
		officer.home_patrol = car
		officer.kind = car.police_kind
		officer.wanted = self
		officer.position = car.global_position + offset + Vector3.UP * 0.1
		add_child(officer)


func _update_helis(delta: float, target: Node3D) -> void:
	var desired := mini(int(Ajustes.por_estrella("helicopteros", "por_estrellas", stars)), Ajustes.entero("helicopteros", "maximo"))
	var flying: Array[PoliceHelicopter] = []
	for heli in helis():
		if not heli.leaving:
			flying.append(heli)
	_heli_timer -= delta
	if flying.size() < desired and _heli_timer <= 0.0:
		_heli_timer = 2.0
		var heli := PoliceHelicopter.new()
		heli.wanted = self
		var forward := -camera.global_basis.z
		var bearing := atan2(forward.z, forward.x)
		heli.orbit_angle = bearing - 0.5 + float(flying.size()) * 0.3
		heli.orbit_radius = clampf(Ajustes.num("helicopteros", "radio_orbita") + float(flying.size()) * 2.0, 45.0, 70.0)
		heli.altitude = clampf(Ajustes.num("helicopteros", "altura") + float(flying.size()) * 1.5, 20.0, 26.0)
		heli.position = _llegada(target.global_position, heli.orbit_angle)
		add_child(heli)
	elif flying.size() > desired and not flying.is_empty():
		flying[0].leaving = true


## El helicóptero llega volando bajo, no a tu altura: si estás en lo alto de una torre tiene que subir
func _llegada(center: Vector3, angle: float) -> Vector3:
	var at := center + Vector3(cos(angle), 0.0, sin(angle)) * 120.0
	var ground := CityGrid.ground_y(at.x, at.z)
	_ray.from = Vector3(at.x, 1000.0, at.z)
	_ray.to = Vector3(at.x, ground, at.z)
	var roof := get_world_3d().direct_space_state.intersect_ray(_ray)
	at.y = maxf(minf(center.y + 32.0, ground + 90.0), (roof["position"].y if not roof.is_empty() else ground) + 12.0)
	return at


## El helicóptero te alcanza a ver: cerca, a una altura parecida y con línea libre
func _heli_ve(heli: PoliceHelicopter, point: Vector3) -> bool:
	var eye := heli.global_position + Vector3.DOWN * 1.5
	var sight := Ajustes.num("busqueda", "distancia_vista_helicoptero")
	return (not heli.leaving and Vector2(eye.x - point.x, eye.z - point.z).length() <= sight
		and absf(eye.y - point.y) <= sight and has_clear_shot(eye, point))


func arrest_duration(driving: bool) -> float:
	return maxf(0.1, Ajustes.num("busqueda", "segundos_para_arresto")) * (2.0 if driving else 1.0)


func _update_arrest(delta: float, target: Node3D) -> void:
	var on_foot := target == player
	var radius := 1.6 if on_foot else 2.8
	var slow := (target as CharacterBody3D).velocity.length() < (3.5 if on_foot else 1.2)
	var near := false
	if slow and not player.is_dead:
		for officer in officers():
			if officer.is_down or officer.returning or officer.global_position.distance_to(target.global_position) >= radius:
				continue
			if has_clear_shot(officer.global_position + Vector3.UP, target.global_position + Vector3.UP):
				near = true
				break
	if near:
		arrest_progress += delta
	else:
		arrest_progress = maxf(0.0, arrest_progress - delta * 2.0)
	var needed := arrest_duration(not on_foot)
	if arrest_progress >= needed:
		arrest_progress = 0.0
		arrested.emit()


func _cleanup(target: Node3D) -> void:
	var center := target.global_position
	for car in police_cars():
		var distance := car.global_position.distance_to(center)
		var on_screen := camera.is_position_in_frustum(car.global_position + Vector3.UP)
		if on_screen:
			continue
		# Las patrullas de ronda se quedan mientras sigan cerca; las que sobran se retiran
		var extra := stars == 0 and police_cars().find(car) >= Ajustes.entero("policia", "patrullas_ronda")
		if extra or distance > 170.0 or (car.is_destroyed and distance > 40.0):
			car.queue_free()
	for officer in officers():
		var distance := officer.global_position.distance_to(center)
		var on_screen := camera.is_position_in_frustum(officer.global_position + Vector3.UP)
		# Los agentes de una barricada esperan en su puesto aunque estés lejos
		# La patrulla de origen puede haberse retirado ya de la escena
		var guarding := is_instance_valid(officer.home_patrol) and _roadblock.has(officer.home_patrol) and distance < 170.0 and stars > 0
		if officer.is_down and officer.down_time > 20.0:
			officer.queue_free()
		elif not on_screen and not guarding and (stars == 0 or distance > 90.0 or officer.returning):
			officer.queue_free()
	for heli in helis():
		# En horizontal: puede venir subiendo desde muy abajo
		if Vector2(heli.global_position.x - center.x, heli.global_position.z - center.z).length() > 260.0:
			heli.queue_free()


## Disparo con tirada de precisión. Si acierta hiere al jugador o daña su coche
func fire(origin: Vector3, aim: Vector3, damage: float, precision: float) -> void:
	Eventos.disparo.emit(origin, false)
	Sonidos.play_shot(self, origin, _shot_players)
	var target := target_node()
	var chance := precision
	if (target as CharacterBody3D).velocity.length() > 6.0:
		chance *= 0.6
	var hit := _rng.randf() < chance
	var end := aim
	if not hit:
		var scatter := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 1.2), _rng.randf_range(-1.0, 1.0))
		end = aim + scatter.normalized() * _rng.randf_range(1.2, 2.6)
	Effects.tracer(self, origin, end)
	if not hit:
		return
	if target is DriveableCar:
		(target as DriveableCar).apply_damage(damage * Ajustes.num("coches", "multiplicador_danio_balas"))
	else:
		player.apply_damage(damage)


func _on_crime(kind: String, where: Vector3) -> void:
	if suspended or not _witnessed(kind, where):
		return
	# Sin estrellas, el mismo delito repetido en un par de segundos (un raspón largo
	# contra la patrulla, dos golpes seguidos) cuenta una sola vez
	if stars == 0:
		if _crime_cooldowns.has(kind):
			return
		_crime_cooldowns[kind] = 2.5
	add_points(Ajustes.num("busqueda", "puntos_" + kind))


func add_points(amount: float) -> void:
	if amount <= 0.0:
		return
	points += amount
	unseen_time = 0.0
	_set_stars(maxi(stars, _stars_for(points)))


func _threshold(level: int) -> float:
	var thresholds: Variant = Ajustes.valor("busqueda", "puntos_por_estrella")
	if thresholds is Array and level < thresholds.size():
		return float(thresholds[level])
	return float(level * 10)


func _stars_for(value: float) -> int:
	var result := 0
	for level in range(1, 7):
		if value >= _threshold(level):
			result = level
	return result


func _set_stars(value: int) -> void:
	value = clampi(value, 0, 6)
	if value == stars:
		return
	if value > stars:
		unseen_time = 0.0
		# Al subir de nivel saben dónde estás
		var target := target_node()
		if is_instance_valid(target):
			_search_marker.global_position = target.global_position
			_last_seen_velocity = Vector3.ZERO
	stars = value
	if stars == 0:
		arrest_progress = 0.0
	stars_changed.emit(stars)


func raise_star() -> void:
	var level := mini(6, stars + 1)
	points = maxf(points, _threshold(level))
	unseen_time = 0.0
	_set_stars(level)


func lower_star() -> void:
	if stars == 0:
		return
	var level := stars - 1
	points = _threshold(level)
	_set_stars(level)


func clear_wanted() -> void:
	points = 0.0
	unseen_time = 0.0
	arrest_progress = 0.0
	_set_stars(0)


func reset_all() -> void:
	clear_wanted()
	for car in police_cars():
		car.queue_free()
	for officer in officers():
		officer.queue_free()
	for heli in helis():
		heli.queue_free()
