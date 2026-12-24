class_name Pedestrian
extends CharacterBody3D

## Cuerpos de assets/gente. `outfit` recorre la lista, así que los vecinos salen distintos
const GENTE: Array[String] = [
	"mujer_blusa", "hombre_polo", "mujer_morado", "hombre_chamarra", "hombre_gorra", "mujer_playera", "hombre_camisa",
	"mujer_falda", "hombre_pants", "mujer_verde", "hombre_rojo", "mujer_vestido", "hombre_mezclilla", "mujer_traje",
	"hombre_negro", "mujer_deporte", "hombre_sueter", "mujer_cafe", "hombre_obrero", "mujer_chaleco", "hombre_chaleco",
	"mujer_abrigo", "hombre_formal", "hombre_azul", "mujer_medica", "hombre_sport", "hombre_sudadera", "hombre_verde",
]

var route: PackedVector3Array
## Las terrazas tienen su propia losa por encima del relieve de la ciudad.
var raised_walkway := false
var crosswalk_segments := PackedInt32Array()
var crossing_direction := Vector3.ZERO
var _curb_retry := 0.0
var _curb_wait := 0.0
var start_segment: int = 0
var start_fraction: float = 0.0
var outfit: int = 0
var health: float = 40.0
var is_dead: bool = false
var _hit_push: Vector3 = Vector3.ZERO
var is_down: bool = false
var _target_index: int = 0
var _speed: float = 1.4
var _down_time: float = 0.0
var _model: Node3D
var _animator: AnimationPlayer
# Más lejos de esto la sombra del sol se cambia por la mancha de contacto, que cuesta mucho menos.
const SHADOW_RANGE := 25.0
var _shadow_parts: Array[GeometryInstance3D] = []
var _casts_shadow: bool = true
var _shadow_check: float = 0.0
var _visibility := VisibleOnScreenNotifier3D.new()
const MODEL_RANGE := 150.0
var _walk_clip: StringName
var _death_clip: StringName
var _run_clip: StringName
var _idle_clip: StringName
## Velocidad a la que el clip de caminar y el de correr pisan sin patinar
var _walk_ref := 1.4
var _run_ref := 4.5
const CLIPS_HOMBRE := "res://assets/animations/ual_hombre.res"
const CLIPS_MUJER := "res://assets/animations/ual_mujer.res"
const UAL_WALK_SPEED := 1.0
const UAL_RUN_SPEED := 5.0
## Tiempo que le queda para levantarse del suelo
var _rising: float = 0.0
var fleeing: bool = false
var _flee_time: float = 0.0
var _route_direction: int = 1
var _reaction_timer: float = 0.0
var _straight_walk := false
var _watch_time: float = 0.0
var _watch_cooldown: float = 0.0
var _dodge_cooldown: float = 0.0
var _separation: Vector3
var _rejoining: bool = false
var _rejoin_point: Vector3
var _route_segment: int = 0
var _avoid_direction := Vector3.ZERO
var _avoid_side: float = 1.0
var _avoiding: bool = false
var _safety := PhysicsShapeQueryParameters3D.new()
var _neighbors := PhysicsShapeQueryParameters3D.new()
var _nearby_cars := PhysicsShapeQueryParameters3D.new()
var _stand_query := PhysicsShapeQueryParameters3D.new()
## Lo controla el trabajo de taxi: el peatón espera o camina a un punto fijo
var errand := false
var errand_target := Vector3.ZERO
var errand_face := Vector3.ZERO
## Se queda en su lugar con esta animación (platica, sentado en una banca) sin gastar física, hasta que algo lo
## asusta. Después camina por `route`
var parada := &""
var rumbo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 4
	collision_mask = 7
	floor_snap_length = 0.2
	floor_constant_speed = true
	platform_floor_layers = 0
	var shape := CapsuleShape3D.new()
	shape.height = 1.95
	shape.radius = 0.3
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.975
	add_child(collider)
	_stand_query.shape = shape
	_stand_query.collision_mask = 6
	var nearby := SphereShape3D.new()
	nearby.radius = 1.5
	_neighbors.shape = nearby
	_neighbors.collision_mask = 4
	_neighbors.exclude = [get_rid()]
	var car_range := SphereShape3D.new()
	car_range.radius = 22.0
	_nearby_cars.shape = car_range
	_nearby_cars.collision_mask = 2
	_reaction_timer = 0.015 * (outfit % 12)
	var quien := GENTE[posmod(outfit, GENTE.size())]
	_model = (load("res://assets/gente/%s.glb" % quien) as PackedScene).instantiate() as Node3D
	# Estaturas distintas; el paso se acorta igual y no patina
	var talla := 0.96 + float(posmod(outfit * 5, 9)) * 0.01
	_model.scale = Vector3.ONE * talla
	add_child(_model)
	_animator = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in _animator.get_animation_list():
		if String(clip).ends_with("Man_Walk"):
			_animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			_walk_clip = clip
		elif String(clip).ends_with("Man_Run"):
			_animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			_run_clip = clip
		elif String(clip).ends_with("Man_Idle"):
			_animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			_idle_clip = clip
		elif String(clip).ends_with("Man_Death"):
			_animator.get_animation(clip).loop_mode = Animation.LOOP_NONE
			_death_clip = clip
	var clips := CLIPS_MUJER if quien.begins_with("mujer") else CLIPS_HOMBRE
	if ResourceLoader.exists(clips):
		# Clips de la Universal Animation Library (Quaternius, CC0) pasados a este esqueleto
		_animator.add_animation_library("ual", load(clips))
		_walk_clip = &"ual/Walk_Formal" if outfit % 3 == 1 else &"ual/Walk"
		_run_clip = &"ual/Jog_Fwd"
		_idle_clip = &"ual/Idle_Talking" if outfit % 4 == 2 else &"ual/Idle"
		_death_clip = &"ual/Death01"
		_walk_ref = UAL_WALK_SPEED * talla
		_run_ref = UAL_RUN_SPEED * talla
	_animator.play(_walk_clip)
	_speed = 1.1 + float(outfit % 4) * 0.16
	_animator.speed_scale = _speed / _walk_ref
	_animator.active = false
	_visibility.aabb = AABB(Vector3(-0.6, 0.0, -0.6), Vector3(1.2, 2.2, 1.2))
	_visibility.screen_entered.connect(func(): _animator.active = _model.visible)
	_visibility.screen_exited.connect(func(): _animator.active = false)
	add_child(_visibility)
	for part: GeometryInstance3D in _model.find_children("*", "GeometryInstance3D", true, false):
		_shadow_parts.append(part)
		# A más de 170 m una persona mide menos de ocho puntos en pantalla
		part.visibility_range_end = 170.0
	var contact := preload("res://scripts/contact_shadow.gd").new(Vector2(0.91, 0.66))
	contact.visibility_range_begin = SHADOW_RANGE
	add_child(contact)
	_shadow_check = randf() * 0.5
	add_to_group("pedestrians")
	_place_on_route()
	if parada != &"":
		rotation.y = rumbo
		_animator.play(parada if _animator.has_animation(parada) else _idle_clip)
		_animator.speed_scale = 1.0
		_animator.seek(fposmod(outfit * 0.37, _animator.current_animation_length), true)
	var clearance := SphereShape3D.new()
	clearance.radius = shape.radius - 0.025
	_safety.shape = clearance
	_safety.collision_mask = 7
	_safety.exclude = [get_rid()]
	Eventos.disparo.connect(_on_shot)
	Eventos.explosion.connect(_on_explosion)
	Eventos.peaton_caido.connect(_on_person_down)
	Eventos.alboroto.connect(_on_disturbance)


func _place_on_route() -> void:
	_route_segment = start_segment
	_target_index = (start_segment + 1) % route.size()
	var start := route[start_segment].lerp(route[_target_index], start_fraction)
	global_position = start if raised_walkway else CityGrid.lift(Vector3(start.x, CityGrid.SIDEWALK_Y + 0.05, start.z))
	reset_physics_interpolation()


## Igual que en car.gd: lejos de la cámara el cálculo completo va cada 3 o 5 pasos y en los de en
## medio la persona sigue derecho con el paso que llevaba
var _stride := 1
var _lag := 0.0
var _glide := Vector3.ZERO
## Lo que avanzó sin que nadie lo viera; se le suma junto en el siguiente cálculo completo
var _owed := Vector3.ZERO
const LEJOS := 28.0
## Fuera de cuadro basta con menos
const LEJOS_SIN_VER := 9.0
const MUY_LEJOS := 90.0


## De lejos el cuerpo se mueve a menos cuadros: a 30 m no se nota y era lo más pesado de una calle llena
var _anim_cada := 1
var _anim_lag := 0.0


func _anima(delta: float) -> void:
	_anim_lag += delta
	if (Engine.get_physics_frames() + get_instance_id()) % _anim_cada == 0:
		if _animator.active:
			_animator.advance(_anim_lag)
		_anim_lag = 0.0


func _physics_process(delta: float) -> void:
	_anima(delta)
	if parada != &"":
		if not (is_down or fleeing or errand) and _hit_push.is_zero_approx():
			_shadow_check -= delta
			if _shadow_check > 0.0:
				return
			_shadow_check = 0.4
			_update_shadow()
			# Un coche que se le viene encima lo levanta
			var ojo := get_viewport().get_camera_3d()
			if ojo != null and global_position.distance_squared_to(ojo.global_position) < 1600.0:
				_check_surroundings()
				_watch_time = 0.0
			if not fleeing and _hit_push.is_zero_approx():
				return
		parada = &""
	if _stride > 1:
		_lag += delta
		if (Engine.get_physics_frames() + get_instance_id()) % _stride != 0:
			if _visibility.is_on_screen():
				global_position += _glide * delta + _owed
				_owed = Vector3.ZERO
			else:
				_owed += _glide * delta
			return
		delta = _lag
	if not _owed.is_zero_approx():
		global_position += _owed
		_owed = Vector3.ZERO
	_lag = 0.0
	_step(delta)
	_stride = _next_stride()
	if _stride > 1:
		# Solo lo horizontal: la vertical real trae el jalón con que el cuerpo se pega al piso. La
		# altura sigue la pendiente que hay hasta el próximo cálculo completo.
		var pace := get_real_velocity()
		_glide = Vector3(pace.x, 0.0, pace.z).limit_length(Vector2(velocity.x, velocity.z).length())
		var span := get_physics_process_delta_time() * _stride
		var at := global_position
		if raised_walkway:
			return
		_glide.y = (CityGrid.surface_y(at.x + _glide.x * span, at.z + _glide.z * span, at.y) - CityGrid.surface_y(at.x, at.z, at.y)) / span


func _next_stride() -> int:
	if is_down or fleeing or errand or _avoiding or _rising > 0.0 or not _hit_push.is_zero_approx() or not is_on_floor():
		return 1
	var view := get_viewport().get_camera_3d()
	if view == null:
		return 1
	var gap := global_position.distance_squared_to(view.global_position)
	if gap > MUY_LEJOS * MUY_LEJOS:
		return 5
	var cerca := LEJOS if _visibility.is_on_screen() else LEJOS_SIN_VER
	return 3 if gap > cerca * cerca else 1


func _step(delta: float) -> void:
	# Quien atraviesa el suelo (pasa si llega antes que la colisión del lugar) vuelve a su recorrido
	if velocity.y < -6.0 and global_position.y < CityGrid.ground_y(global_position.x, global_position.z) - 1.5:
		velocity = Vector3.ZERO
		var regreso := _nearest_route_point(global_position)["point"] as Vector3
		global_position = regreso + Vector3.UP * 0.3 if raised_walkway else CityGrid.lift(Vector3(regreso.x, CityGrid.SIDEWALK_Y + 0.3, regreso.z))
		reset_physics_interpolation()
	_shadow_check -= delta
	if _shadow_check <= 0.0:
		_shadow_check = 0.5
		_update_shadow()
	if is_down:
		_down_time += delta
		if not is_on_floor() or not velocity.is_zero_approx():
			velocity.x = move_toward(velocity.x, 0.0, 9.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 9.0 * delta)
			velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
			move_and_slide()
		if is_dead and _down_time > 25.0:
			queue_free()
		elif _down_time > 25.0:
			_get_up()
		return
	if _rising > 0.0:
		_rising -= delta
		velocity = Vector3(0.0, -0.5 if is_on_floor() else velocity.y - 18.0 * delta, 0.0)
		move_and_slide()
		return
	if errand and not fleeing:
		_run_errand(delta)
		return
	_flee_time = maxf(0.0, _flee_time - delta)
	_watch_time = maxf(0.0, _watch_time - delta)
	_watch_cooldown = maxf(0.0, _watch_cooldown - delta)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	_curb_retry = maxf(0.0, _curb_retry - delta)
	if fleeing and _flee_time <= 0.0:
		fleeing = false
		_route_direction = 1
		_rejoin_route()
	_reaction_timer -= delta
	# En una recta despejada, la dirección se conserva hasta la siguiente
	# observación. Cada paso sigue resolviendo colisiones con la velocidad real.
	if (_straight_walk and not _animator.active and _reaction_timer > 0.0
			and is_on_floor() and not is_on_wall() and _hit_push.is_zero_approx()):
		velocity.y = -0.5
		move_and_slide()
		return
	_straight_walk = false
	var react := false
	if _reaction_timer <= 0.0:
		react = true
		var moving_car := _check_surroundings()
		var camera := get_viewport().get_camera_3d()
		var distant := camera != null and global_position.distance_squared_to(camera.global_position) > 90.0 * 90.0
		var quiet := (not moving_car and not fleeing and not _avoiding
			and _separation.is_zero_approx() and crossing_direction.is_zero_approx() and _curb_wait <= 0.0)
		_reaction_timer = 0.4 if distant and quiet else 0.18
		_straight_walk = (distant and quiet and not _rejoining and _watch_time <= 0.0
			and _hit_push.is_zero_approx() and global_position.distance_squared_to(route[_target_index]) > 4.0)
		_route_segment = int(_nearest_route_point(global_position)["segment"])
	var destination := _rejoin_point if _rejoining else route[_target_index]
	var offset := destination - global_position
	offset.y = 0.0
	if offset.length() < 0.55 or _curb_wait > 0.0:
		if _rejoining:
			_rejoining = false
		else:
			_advance_route(delta)
		offset = route[_target_index] - global_position
		offset.y = 0.0
	var direction := offset.normalized()
	var speed := Ajustes.num("peatones", "velocidad_huida") if fleeing else _speed
	if not crossing_direction.is_zero_approx():
		speed = maxf(speed, 1.85)
	if _watch_time > 0.0 and not fleeing:
		speed = 0.0
	var desired := direction * speed + _separation + _hit_push
	if _curb_wait > 0.0:
		desired = Vector3.ZERO
		_avoiding = false
	# Mientras esquiva un obstáculo puede alejarse un poco más del centro de la ruta
	var next := global_position + desired * delta
	var nearest := Geometry3D.get_closest_point_to_segment(next, route[_route_segment], route[(_route_segment + 1) % route.size()])
	var drift := next - nearest
	drift.y = 0.0
	var route_margin := 2.2 if _avoiding else 0.8
	if drift.length_squared() > route_margin * route_margin:
		_straight_walk = false
		# Tras una caída se regresa andando, sin corregir toda la distancia en un cuadro
		var correction := nearest + drift.normalized() * route_margin - global_position
		correction.y = 0.0
		desired = (correction / delta).limit_length(speed + _hit_push.length())
	if react:
		_update_avoidance(desired)
		if _avoiding:
			_straight_walk = false
			_reaction_timer = minf(_reaction_timer, 0.18)
	if _avoiding and not desired.is_zero_approx():
		desired = _avoid_direction * desired.length()
	velocity.x = desired.x
	velocity.z = desired.z
	_hit_push = _hit_push.move_toward(Vector3.ZERO, delta * 12.0)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	if not desired.is_zero_approx():
		rotation.y = lerp_angle(rotation.y, atan2(-desired.x, -desired.z), 1.0 - exp(-8.0 * delta))
	move_and_slide()
	if _animator.active:
		var actual := get_real_velocity()
		_animate_motion(Vector2(actual.x, actual.z).length())


func _run_errand(delta: float) -> void:
	var offset := errand_target - global_position
	offset.y = 0.0
	var walking := offset.length() > 0.45
	var desired := offset.normalized() * 1.7 if walking else Vector3.ZERO
	velocity.x = desired.x
	velocity.z = desired.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	var look := desired if walking else errand_face
	if not look.is_zero_approx():
		rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-8.0 * delta))
	_animate_motion(1.7 if walking else 0.0)
	move_and_slide()


## Camina, corre o se queda en reposo según lo rápido que se mueve de verdad
func _animate_motion(speed: float) -> void:
	var idle := _animator.current_animation == String(_idle_clip)
	var still := speed < (0.45 if idle else 0.2)
	var clip := _idle_clip if still and _idle_clip != &"" else _run_clip if fleeing and _run_clip != &"" else _walk_clip
	if _animator.current_animation != String(clip):
		_animator.play(clip, 0.25)
		if clip == _idle_clip:
			# Cada quien respira a su ritmo; si no, toda la esquina se mueve igual
			_animator.seek(randf() * _animator.current_animation_length, true)
	if clip == _idle_clip:
		_animator.speed_scale = 1.0
	else:
		_animator.speed_scale = clampf(speed / (_run_ref if fleeing else _walk_ref), 0.3, 2.0)


## Vuelve a su banqueta tras bajarse de un coche
func resume_route(loop: PackedVector3Array) -> void:
	raised_walkway = false
	errand = false
	route = loop
	crosswalk_segments = PackedInt32Array()
	crossing_direction = Vector3.ZERO
	_route_direction = 1
	_rejoin_route()


func _advance_route(delta: float) -> void:
	var next := posmod(_target_index + _route_direction, route.size())
	var segment := _target_index if _route_direction > 0 else next
	if crosswalk_segments.has(segment):
		if _curb_retry > 0.0 or not _crosswalk_clear(route[_target_index], route[next]):
			if _curb_retry <= 0.0:
				_curb_retry = 0.25
			_curb_wait += delta
			if _curb_wait < (0.6 if fleeing else 4.0):
				return
			# Con el paso bloqueado se vuelve por la misma banqueta
			_route_direction *= -1
			next = posmod(_target_index + _route_direction, route.size())
	_target_index = next
	_refresh_crossing()


func _crosswalk_clear(start: Vector3, end: Vector3) -> bool:
	var along := (end - start).normalized()
	var side := along.cross(Vector3.UP)
	var middle := (start + end) * 0.5
	var reach := start.distance_to(end) * 0.5 + 1.5
	_nearby_cars.transform = Transform3D(Basis.IDENTITY, middle + Vector3.UP)
	for hit in get_world_3d().direct_space_state.intersect_shape(_nearby_cars, 20):
		var car := hit.collider as DriveableCar
		if car == null or car.is_queued_for_deletion():
			continue
		var offset := car.global_position - middle
		var gap := offset.dot(side)
		var approach := -signf(gap) * car.velocity.dot(side)
		var clearance := absf(gap) - car.definition.collision_size.z * 0.5 - 0.65
		if clearance > 0.0 and (approach < 0.1 or clearance > approach * 1.5):
			continue
		var arrival := maxf(clearance, 0.0) / maxf(approach, 0.1)
		if absf((offset + car.velocity * arrival).dot(along)) <= reach:
			return false
	return true


func _refresh_crossing() -> void:
	_straight_walk = false
	_curb_retry = 0.0
	_curb_wait = 0.0
	_avoiding = false
	var previous := posmod(_target_index - _route_direction, route.size())
	_route_segment = previous if _route_direction > 0 else _target_index
	if not is_down and crosswalk_segments.has(_route_segment):
		_reaction_timer = minf(_reaction_timer, 0.18)
		crossing_direction = (route[_target_index] - route[previous]).normalized()
		_watch_time = 0.0
		if not is_in_group("crossing_pedestrians"):
			add_to_group("crossing_pedestrians")
	else:
		crossing_direction = Vector3.ZERO
		if is_in_group("crossing_pedestrians"):
			remove_from_group("crossing_pedestrians")


func _update_avoidance(desired: Vector3) -> void:
	var forward := desired.normalized()
	if forward.is_zero_approx():
		_avoiding = false
		return
	_safety.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.8)
	_safety.motion = forward * 1.2
	var space := get_world_3d().direct_space_state
	if space.cast_motion(_safety)[0] >= 1.0:
		_avoiding = false
		return
	var right := forward.cross(Vector3.UP)
	for advance: float in [0.55, 0.0]:
		for side: float in [_avoid_side, -_avoid_side]:
			var detour := (forward * advance + right * side * 0.85).normalized()
			_safety.motion = detour * 1.2
			if space.cast_motion(_safety)[0] >= 1.0:
				_avoid_side = side
				_avoid_direction = detour
				_avoiding = true
				return
	# Retroceder permite encontrar otro ángulo cuando ambos lados están ocupados.
	_avoid_direction = -forward
	_safety.motion = _avoid_direction * 0.7
	if space.cast_motion(_safety)[0] < 1.0:
		_avoid_direction = Vector3.ZERO
	_avoiding = true


func _nearest_route_point(point: Vector3) -> Dictionary:
	var nearest := route[0]
	var segment := 0
	var distance := INF
	for index in range(route.size()):
		var candidate := Geometry3D.get_closest_point_to_segment(point, route[index], route[(index + 1) % route.size()])
		var gap := candidate.distance_squared_to(point)
		if gap < distance:
			distance = gap
			nearest = candidate
			segment = index
	return {"point": nearest, "segment": segment}


func _rejoin_route() -> void:
	var nearest := _nearest_route_point(global_position)
	_rejoin_point = nearest["point"]
	_route_segment = int(nearest["segment"])
	_target_index = (_route_segment + 1) % route.size() if _route_direction > 0 else _route_segment
	_rejoining = true
	_refresh_crossing()


func flee_from(threat: Vector3, duration: float = -1.0) -> void:
	if is_down or is_dead:
		return
	_reaction_timer = minf(_reaction_timer, 0.18)
	fleeing = true
	_watch_time = 0.0
	_flee_time = Ajustes.num("peatones", "segundos_huida") if duration < 0.0 else duration
	var nearest := _nearest_route_point(global_position)
	var segment := int(nearest["segment"])
	var tangent := (route[(segment + 1) % route.size()] - route[segment]).normalized()
	_route_direction = 1 if (global_position + tangent * 4.0).distance_squared_to(threat) > (global_position - tangent * 4.0).distance_squared_to(threat) else -1
	_target_index = (segment + 1) % route.size() if _route_direction > 0 else segment
	_rejoining = false
	_refresh_crossing()


func _on_shot(at: Vector3, _by_player: bool) -> void:
	if global_position.distance_to(at) < Ajustes.num("peatones", "distancia_reaccion"):
		flee_from(at)


func _on_explosion(at: Vector3) -> void:
	if global_position.distance_to(at) < Ajustes.num("peatones", "distancia_reaccion") * 1.5:
		flee_from(at)


func _on_disturbance(at: Vector3, radius: float) -> void:
	if not is_down and global_position.distance_squared_to(at) < radius * radius:
		flee_from(at, maxf(_flee_time, 2.5))


func _on_person_down(at: Vector3) -> void:
	if global_position.distance_to(at) < Ajustes.num("peatones", "distancia_reaccion") * 0.7:
		flee_from(at)


func _car_approaching(car: DriveableCar, gap: Vector3, distance: float) -> bool:
	if not car.is_player_driven:
		return distance < 8.0 and car.velocity.length() > 6.0 and car.velocity.normalized().dot(gap.normalized()) > 0.85
	var speed := car.ground_speed
	if speed < 4.0 or distance > 6.0 + speed * 0.6:
		return false
	var heading := Vector3(car.velocity.x, 0.0, car.velocity.z) / speed
	return gap.dot(heading) > 0.0 and absf(gap.dot(heading.cross(Vector3.UP))) < 3.2


func _check_surroundings() -> bool:
	_separation = Vector3.ZERO
	var forward := (_rejoin_point if _rejoining else route[_target_index]) - global_position
	forward.y = 0.0
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP)
	_neighbors.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP)
	for hit in get_world_3d().direct_space_state.intersect_shape(_neighbors, 8):
		var other := hit.collider as CharacterBody3D
		if other == null:
			continue
		var gap := global_position - other.global_position
		gap.y = 0.0
		var distance := gap.length()
		# Ceder el paso por el lado más cercano, a la derecha si vienen de frente
		var lateral := gap.dot(right)
		if gap.dot(forward) < 0.0 and absf(lateral) < 0.72:
			var side := -1.0 if lateral < -0.08 else 1.0
			_separation += right * side * (2.5 if fleeing else 1.1)
		if distance < 1.1:
			if distance < 0.01:
				gap = Vector3.RIGHT if get_instance_id() > other.get_instance_id() else Vector3.LEFT
			_separation += gap.normalized() * (1.1 - distance) * 2.0
	_separation = _separation.limit_length(2.8 if fleeing else 1.4)
	_nearby_cars.transform = _neighbors.transform
	var moving_car := false
	for hit in get_world_3d().direct_space_state.intersect_shape(_nearby_cars, 20):
		var car := hit.collider as DriveableCar
		if car == null or car.is_queued_for_deletion():
			continue
		moving_car = moving_car or car.velocity.length_squared() > 1.0
		var gap := global_position - car.global_position
		gap.y = 0.0
		var distance := gap.length()
		if _car_approaching(car, gap, distance):
			flee_from(car.global_position)
			if distance < 8.0 and _dodge_cooldown <= 0.0:
				_dodge_cooldown = 2.5
				if randf() < 0.75:
					var side := Vector3.UP.cross(car.velocity).normalized()
					if side.dot(gap) < 0.0:
						side = -side
					_hit_push = side * 5.0
					if is_on_floor():
						velocity.y = 3.0
		if crossing_direction.is_zero_approx() and not fleeing and _watch_cooldown <= 0.0 and distance < 22.0 and car.police_kind != "" and is_instance_valid(car.pursuit_target):
			_watch_cooldown = 10.0
			if randf() < 0.45:
				flee_from(car.global_position)
			else:
				_watch_time = randf_range(1.0, 2.8)
	return moving_car


func apply_damage(amount: float, by_player: bool = false, push: Vector3 = Vector3.ZERO, melee: bool = false) -> void:
	if is_down or is_dead or amount <= 0.0:
		return
	health = maxf(0.0, health - amount) if melee else 0.0
	_hit_push = push
	if health <= 0.0:
		is_dead = true
		knock_down(push)
	if by_player:
		Eventos.crimen.emit("matar_peaton" if is_dead else "golpear_peaton", global_position)


func knock_down(push: Vector3) -> void:
	if is_down:
		return
	is_down = true
	_stride = 1
	_rising = 0.0
	_refresh_crossing()
	Eventos.peaton_caido.emit(global_position)
	fleeing = false
	_down_time = 0.0
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3(push.x, 0.0, push.z) * 0.5 + Vector3.UP * 3.5
	_animator.active = true
	if _death_clip != &"":
		_animator.speed_scale = 1.0
		_animator.play(_death_clip, 0.1)
	else:
		_model.rotation.x = -PI * 0.5


func _get_up() -> void:
	_stand_query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.975)
	if not get_world_3d().direct_space_state.intersect_shape(_stand_query, 1).is_empty():
		_down_time = 24.6
		return
	is_down = false
	_avoiding = false
	_reaction_timer = 0.0
	collision_layer = 4
	collision_mask = 7
	_model.rotation = Vector3.ZERO
	if _death_clip != &"":
		# Se levanta con la caída al revés antes de seguir caminando
		_rising = 1.1
		_animator.play(_death_clip, 0.1)
		_animator.seek(_animator.current_animation_length, true)
		_animator.speed_scale = -_animator.current_animation_length / _rising
	else:
		_animator.speed_scale = _speed / _walk_ref
		_animator.play(_walk_clip)
	_rejoin_route()


func _update_shadow() -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var distance_sq := camera.global_position.distance_squared_to(global_position)
	var in_range := distance_sq < MODEL_RANGE * MODEL_RANGE
	if _model.visible != in_range:
		_model.visible = in_range
		_animator.active = in_range and _visibility.is_on_screen()
	_anim_cada = 1 if distance_sq < 400.0 else 2 if distance_sq < 1600.0 else 4 if distance_sq < 6400.0 else 6
	var near := distance_sq < SHADOW_RANGE * SHADOW_RANGE
	if near == _casts_shadow:
		return
	_casts_shadow = near
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in _shadow_parts:
		part.cast_shadow = mode
