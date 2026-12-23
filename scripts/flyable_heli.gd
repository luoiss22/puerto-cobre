class_name FlyableHelicopter
extends CharacterBody3D

## Helicóptero civil que el jugador puede pilotar. Vuelo arcade:
## Z sube, A baja, flechas arriba / abajo avanzan y retroceden, izquierda / derecha giran
## y con W mantenida se desplaza de lado. Un choque fuerte lo hace explotar y vuelve
## a su helipuerto al rato.

signal crashed(where: Vector3)

const Controles := preload("res://scripts/controles.gd")
const MODEL: PackedScene = preload("res://assets/models/police_heli.glb")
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
const TITLE := "HELICÓPTERO COBRE"
## Colores de la versión civil sobre los materiales del helicóptero policial
const LIVERY := {"Azul marino policial": Color("b5653a"), "Franja azul claro": Color("1f3f46")}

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
var _rotor: Node3D
var _tail: Node3D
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
	_add_shape(Vector3(2.5, 2.7, 5.0), Vector3(0.0, -0.08, -0.2))
	_add_shape(Vector3(0.7, 0.9, 4.2), Vector3(0.0, 0.6, 4.4))
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	_repaint()
	_rotor = _model.find_child("MainRotor", true, false) as Node3D
	_tail = _model.find_child("TailRotor", true, false) as Node3D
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


func _repaint() -> void:
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if String(part.name).begins_with("Polic"):
			part.visible = false
			continue
		for surface in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null or not LIVERY.has(source.resource_name):
				continue
			var paint := source.duplicate() as BaseMaterial3D
			paint.albedo_color = LIVERY[source.resource_name]
			paint.metallic = 0.45
			paint.roughness = 0.4
			part.set_surface_override_material(surface, paint)
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = "PUERTO COBRE"
		label.font = preload("res://assets/fonts/barlow-condensed.ttf")
		label.font_size = 80
		label.pixel_size = 0.005
		label.position = Vector3(side * 1.21, -0.45, 0.2)
		label.rotation.y = side * PI * 0.5
		label.modulate = Color("f4ead6")
		label.outline_size = 0
		label.double_sided = false
		_model.add_child(label)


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
		if _respawn <= 0.0 and not piloted:
			_restore()
		return
	spin = move_toward(spin, 1.0 if piloted else 0.0, delta / (2.2 if piloted else 5.0))
	_rotor.rotate_y(delta * 32.0 * spin)
	_tail.rotate_x(delta * 45.0 * spin)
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
	_yaw_rate = lerpf(_yaw_rate, turn * TURN_SPEED * power, 1.0 - exp(-4.0 * delta))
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


func _restore() -> void:
	global_transform = home
	velocity = Vector3.ZERO
	_yaw_rate = 0.0
	_model.rotation = Vector3.ZERO
	_model.visible = true
	collision_layer = 2
	collision_mask = 3
	wrecked = false
	reset_physics_interpolation()
