class_name FlyableHelicopter
extends CharacterBody3D

## Helicóptero que el jugador puede pilotar. scripts/helicopteros.gd dice cuáles hay. Vuelo arcade:
## Z sube, A baja, flechas arriba / abajo avanzan y retroceden, izquierda / derecha giran
## y con W mantenida se desplaza de lado. Un choque fuerte lo hace explotar y vuelve
## a su helipuerto al rato.

signal crashed(where: Vector3)

const Controles := preload("res://scripts/controles.gd")
const Piezas := preload("res://scripts/heli_piezas.gd")
## Del origen del modelo a la base de los patines
const SKIDS := 1.44
const SIDE_SPEED := 22.0
## Bajando a fondo, cada metro libre bajo los patines permite esta velocidad más la de contacto
const FLARE := 0.8
const TOUCHDOWN := 3.5
const TURN_SPEED := 1.5
const CEILING := 160.0
const CRASH_SPEED := 14.0
const RESPAWN_SECONDS := 20.0

## Clave de Helicopteros.MODELOS. Se elige antes de agregarlo a la escena
var modelo := "cobre"
var title := ""
var turn_speed := TURN_SPEED
## Lo que la cámara se aleja de más para que quepa entero
var camera_extra := 0.0
var forward_speed := Ajustes.num("helicoptero_cobre", "velocidad")
var climb_speed := Ajustes.num("helicoptero_cobre", "subida")
var descent_speed := Ajustes.num("helicoptero_cobre", "bajada")
var piloted := false
var wrecked := false
var ground_speed := 0.0
var signed_speed := 0.0
## Giro del rotor de 0 a 1. Solo levanta el vuelo cerca del máximo
var spin := 0.0
var home := Transform3D.IDENTITY
var _model: Node3D
## Cada rotor: [nodo, disco borroso, es de cola, sentido]
var _rotors: Array[Array] = []
var _pilot: Node3D
## Alcance para subirse, desde el centro: a los lados, al frente y atrás
var _reach := Vector3(3.6, 4.0, 3.0)
var _audio: AudioStreamPlayer3D
var _yaw_rate := 0.0
var _respawn := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("flyable_helis")
	collision_layer = 2
	collision_mask = 3
	floor_max_angle = deg_to_rad(30.0)
	floor_snap_length = 0.3
	var datos: Dictionary = Helicopteros.MODELOS[modelo]
	title = datos.titulo
	forward_speed *= datos.velocidad
	climb_speed *= datos.subida
	turn_speed *= datos.giro
	if datos.get("doble", false):
		_add_shape(Vector3(2.9, 3.0, 10.6), Vector3(0.0, 0.07, 0.0))
		_add_shape(Vector3(1.3, 1.5, 2.4), Vector3(0.0, 2.2, 4.4))
		_reach = Vector3(3.9, 6.8, 6.8)
		camera_extra = 5.0
	else:
		var atras: float = datos.atras
		_add_shape(Vector3(2.5, 2.7, 5.0 + atras), Vector3(0.0, -0.08, -0.2 + atras * 0.5))
		_add_shape(Vector3(0.7, 0.9, 4.2), Vector3(0.0, 0.6, 4.4 + atras))
		_reach.z += maxf(0.0, atras)
	_model = (load("res://assets/vehicles/heli/%s.glb" % modelo) as PackedScene).instantiate() as Node3D
	add_child(_model)
	for rotor: Node3D in _model.find_children("*Rotor*", "Node3D", true, false):
		var de_cola := String(rotor.name).begins_with("Tail")
		_rotors.append([rotor, Piezas.disco(rotor, de_cola, datos.palas), de_cola, -1.0 if String(rotor.name) == "MainRotorB" else 1.0])
	if not datos.get("doble", false):
		_pilot = Piezas.sentar(_model, "jugador", Piezas.ASIENTO_PILOTO)
		_pilot.visible = false
	_audio = Sonidos.start_loop(self, "helicoptero", 70.0)
	home = global_transform
	_update_audio()


func _add_shape(size: Vector3, offset: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = offset
	add_child(collider)


## Desde ese punto se alcanza la puerta
func alcanza(punto: Vector3) -> bool:
	if not landed():
		return false
	var offset := to_local(punto)
	return absf(offset.x) < _reach.x and offset.z > -_reach.y and offset.z < _reach.z and absf(offset.y + SKIDS) < 0.8


## Lejos del jugador no se mueve: el piso donde está parado puede no estar cargado
func descansa(quieto: bool) -> void:
	if quieto and (piloted or wrecked or spin > 0.0 or not landed()):
		return
	set_physics_process(not quieto)


func fuera_de_lugar() -> bool:
	return global_position.distance_to(home.origin) > 3.0


func listo_para_volver() -> bool:
	return wrecked and _respawn <= 0.0 and not piloted


## Parado sobre algo firme: se puede subir o bajar
func landed() -> bool:
	return not wrecked and is_on_floor() and ground_speed < 1.5 and absf(velocity.y) < 1.0


## Altura de los patines sobre el terreno que hay debajo
func altitude() -> float:
	var ground := CityGrid.ground_y(global_position.x, global_position.z)
	# Sobre el mar cuenta la superficie del agua
	if Isla.enabled:
		ground = maxf(ground, Isla.water_y(Vector2(global_position.x, global_position.z)))
	return global_position.y - SKIDS - ground


## Metros libres bajo los patines, contando azoteas, puentes y coches
func _clearance() -> float:
	var free := maxf(0.0, altitude())
	var space := get_world_3d().direct_space_state
	for corner: Vector3 in [Vector3.ZERO, Vector3(1.3, 0, -2.4), Vector3(-1.3, 0, -2.4), Vector3(1.3, 0, 2.2), Vector3(-1.3, 0, 2.2)]:
		var from := global_transform * corner
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, collision_mask, [get_rid()])
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			free = minf(free, maxf(0.0, from.y - SKIDS - (hit["position"] as Vector3).y))
	return free


func _physics_process(delta: float) -> void:
	if wrecked:
		_respawn -= delta
		return
	spin = move_toward(spin, 1.0 if piloted else 0.0, delta / (2.2 if piloted else 5.0))
	for r in _rotors:
		if r[2]:
			(r[0] as Node3D).rotate_x(delta * 45.0 * spin)
		else:
			(r[0] as Node3D).rotate_y(delta * 32.0 * spin * r[3])
		Piezas.girar(r[0], r[1], spin)
	if _pilot != null:
		_pilot.visible = piloted
	_update_audio()
	var lift := 0.0
	var stick := Vector2.ZERO
	var strafe := false
	if piloted:
		lift = Input.get_axis("reverse", "accelerate")
		stick = Controles.stick()
		strafe = Input.is_action_pressed("handbrake")
	var power := smoothstep(0.75, 1.0, spin)
	var grounded := is_on_floor() and lift <= 0.05
	var turn := 0.0 if strafe or grounded else -stick.x
	_yaw_rate = lerpf(_yaw_rate, turn * turn_speed * power, 1.0 - exp(-4.0 * delta))
	rotate_y(_yaw_rate * delta)
	var forward := -global_basis.z
	forward = Vector3(forward.x, 0.0, forward.z).normalized()
	var right := Vector3(-forward.z, 0.0, forward.x)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if grounded:
		# En el suelo no patina: hay que despegar para moverse
		horizontal = horizontal.move_toward(Vector3.ZERO, 20.0 * delta)
	else:
		var wish := forward * -stick.y * forward_speed + right * (stick.x if strafe else 0.0) * SIDE_SPEED
		horizontal = horizontal.lerp(wish * power, 1.0 - exp(-1.2 * delta))
	var climb := velocity.y
	if power < 0.05:
		climb -= 9.8 * delta
	else:
		var goal := lift * climb_speed
		if lift < 0.0:
			goal = lift * minf(descent_speed, TOUCHDOWN + _clearance() * FLARE)
		# Sobre Isla Brasa el techo sube para poder librar el filo del volcán y bajar a La Caldera
		var ceiling := CEILING + (90.0 if Volcan.contains(Vector2(global_position.x, global_position.z)) else 0.0)
		# Y junto a la presa, para pasar por encima del muro. Sube poco a poco al acercarse
		if Ensanche.enabled:
			ceiling += 200.0 * smoothstep(1000.0, 560.0, Vector2(global_position.x, global_position.z).distance_to(Presa.punto(0.0, -200.0)))
		if global_position.y > ceiling:
			goal = minf(goal, (ceiling - global_position.y) * 0.5)
		# Con el rotor a medias no sostiene todo el peso
		goal = lerpf(-6.0, goal, power) if not is_on_floor() else maxf(goal, 0.0) * power
		climb = lerpf(climb, goal, 1.0 - exp(-2.5 * delta))
	velocity = horizontal + Vector3.UP * climb
	var before := velocity
	move_and_slide()
	for index in get_slide_collision_count():
		if -before.dot(get_slide_collision(index).get_normal()) > CRASH_SPEED:
			crash()
			return
	# Fuera de la ciudad no hay suelo: bajar sobre el mar es caer al agua
	var limit := CityGrid.border() + 1.0
	var over_sea := Isla.water_y(Vector2(global_position.x, global_position.z)) > -INF if Isla.enabled else (absf(global_position.x) > limit or absf(global_position.z) > limit)
	if altitude() < 1.0 and over_sea:
		crash()
		return
	ground_speed = horizontal.length()
	signed_speed = velocity.dot(forward)
	# Se inclina hacia donde avanza y se ladea al girar
	var local := global_basis.inverse() * velocity
	var pitch := clampf(local.z / forward_speed, -1.0, 1.0) * 0.3
	var roll := _yaw_rate * 0.25 - clampf(local.x / SIDE_SPEED, -1.0, 1.0) * 0.2
	var blend := 1.0 - exp(-3.0 * delta)
	_model.rotation.x = lerpf(_model.rotation.x, pitch, blend)
	_model.rotation.z = lerpf(_model.rotation.z, roll, blend)


func _update_audio() -> void:
	if _audio == null:
		return
	_audio.stream_paused = spin < 0.02
	_audio.pitch_scale = lerpf(0.55, 1.0, spin)
	_audio.volume_db = linear_to_db(maxf(spin, 0.001))


func crash() -> void:
	if wrecked:
		return
	var where := global_position
	wrecked = true
	velocity = Vector3.ZERO
	spin = 0.0
	_update_audio()
	_model.visible = false
	collision_layer = 0
	collision_mask = 0
	_respawn = RESPAWN_SECONDS
	Effects.explosion(get_parent(), where)
	Eventos.explosion.emit(where)
	crashed.emit(where)


## De vuelta a su helipuerto, apagado
func regresa() -> void:
	global_transform = home
	velocity = Vector3.ZERO
	spin = 0.0
	ground_speed = 0.0
	_update_audio()
	for r in _rotors:
		Piezas.girar(r[0], r[1], 0.0)
	_yaw_rate = 0.0
	_model.rotation = Vector3.ZERO
	_model.visible = true
	collision_layer = 2
	collision_mask = 3
	wrecked = false
	set_physics_process(true)
	reset_physics_interpolation()
