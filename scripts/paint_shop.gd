extends Node3D

## Taller de pintura en la franja del sur. Entrar y frenar con el coche quita las estrellas,
## lo repara y le cambia el color. La boca mira hacia -Z, hacia la avenida.

const WIDTH := 7.4
const DEPTH := 10.5
const HEIGHT := 4.2
const WALL := 0.35
const SERVICE_TIME := 2.6
const COLORS: Array[Color] = [
	Color("1d4e89"), Color("2f7d4a"), Color("c99a2e"), Color("8a1f2d"), Color("e3e0d6"),
	Color("1f2326"), Color("5a3b7a"), Color("cf5a22"), Color("3d8f9b"), Color("6b6f73"),
]

## Cartera del jugador; si es null el taller no cobra
var wallet = null
var _charged := 0
var _cooldown := 0.0
var _busy := false
var _warned := false
var _door: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var walls := _material(Color("e2d3b4"))
	var copper := _material(Color("b5653a"))
	var trim := _material(Color("2b3b40"))
	var floor_paint := _material(Color("6f7375"))
	var body := StaticBody3D.new()
	add_child(body)
	var side_x := WIDTH * 0.5 + WALL * 0.5
	for side in [-1.0, 1.0]:
		_block(body, Vector3(WALL, HEIGHT, DEPTH), Vector3(side * side_x, HEIGHT * 0.5, DEPTH * 0.5), walls)
		# Columnas oscuras en la boca para que se lea como entrada
		_block(null, Vector3(WALL + 0.06, HEIGHT, 0.4), Vector3(side * side_x, HEIGHT * 0.5, 0.18), trim)
	_block(body, Vector3(WIDTH + WALL * 2.0, HEIGHT, WALL), Vector3(0.0, HEIGHT * 0.5, DEPTH + WALL * 0.5), walls)
	# Franja cobre por fuera, a la altura de las ventanas de los coches
	for side in [-1.0, 1.0]:
		_block(null, Vector3(0.04, 0.45, DEPTH), Vector3(side * (side_x + WALL * 0.5 + 0.02), 1.4, DEPTH * 0.5), copper)
	_block(null, Vector3(WIDTH + WALL * 2.0, 0.45, 0.04), Vector3(0.0, 1.4, DEPTH + WALL + 0.02), copper)
	# Rampa de asfalto entre la avenida y la boca del taller
	_block(null, Vector3(WIDTH + 1.6, 0.03, 2.6), Vector3(0.0, 0.035, -1.1), _material(Color("3c494d")))
	_block(body, Vector3(WIDTH + WALL * 2.0 + 0.4, 0.3, DEPTH + WALL + 0.4), Vector3(0.0, HEIGHT + 0.15, DEPTH * 0.5), trim)
	# Franja sobre la entrada con el letrero
	_block(body, Vector3(WIDTH, 1.0, WALL), Vector3(0.0, HEIGHT - 0.5, WALL * 0.5), trim)
	_block(null, Vector3(WIDTH, 0.03, DEPTH), Vector3(0.0, 0.05, DEPTH * 0.5), floor_paint)
	# Franjas amarillas en el piso que guían hacia dentro
	var stripe := _material(Color("e8c14a"))
	for side in [-1.0, 1.0]:
		_block(null, Vector3(0.18, 0.035, DEPTH - 1.0), Vector3(side * (WIDTH * 0.5 - 0.6), 0.07, DEPTH * 0.5), stripe)
	# Letrero en el techo para encontrar el taller desde la avenida
	_block(null, Vector3(WIDTH - 0.6, 1.3, 0.2), Vector3(0.0, HEIGHT + 0.95, 1.2), copper)
	var board := Label3D.new()
	board.text = "PINTURA COBRE"
	board.font = preload("res://assets/fonts/barlow-condensed.ttf")
	board.font_size = 96
	board.pixel_size = 0.011
	board.outline_size = 8
	board.modulate = Color("fff0d4")
	board.outline_modulate = Color("5a2a14")
	board.position = Vector3(0.0, HEIGHT + 0.95, 1.08)
	board.rotation.y = PI
	add_child(board)
	var sign := Label3D.new()
	sign.text = "ENTRA Y FRENA"
	sign.font = preload("res://assets/fonts/barlow-condensed.ttf")
	sign.font_size = 56
	sign.pixel_size = 0.012
	sign.outline_size = 10
	sign.modulate = Color("ffd36c")
	sign.outline_modulate = Color("1b2a2e")
	sign.position = Vector3(0.0, HEIGHT - 0.5, -0.02)
	sign.rotation.y = PI
	add_child(sign)
	_door = MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(WIDTH, HEIGHT - 1.0, 0.12)
	_door.mesh = door_mesh
	_door.material_override = _material(Color("8d9598"))
	_door.position = Vector3(0.0, HEIGHT - 0.5, 0.3)
	_door.scale.y = 0.02
	add_child(_door)


func _block(body: StaticBody3D, size: Vector3, center: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = center
	add_child(mesh)
	if body != null:
		var shape := BoxShape3D.new()
		shape.size = size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = center
		body.add_child(collider)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material


## Punto en la avenida frente a la entrada, para el radar
func entrance() -> Vector3:
	return to_global(Vector3(0.0, 0.0, -3.0))


func contains(car: DriveableCar) -> bool:
	var local := to_local(car.global_position)
	return absf(local.x) < WIDTH * 0.5 - 0.5 and local.z > 1.8 and local.z < DEPTH - 0.6


## Se llama cada cuadro de física mientras el jugador conduce. Devuelve un aviso o texto vacío.
func update(car: DriveableCar, wanted: WantedSystem, delta: float) -> String:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _busy:
		return ""
	if not contains(car):
		_warned = false
		return ""
	if car.ground_speed > 1.5:
		return ""
	if _cooldown > 0.0:
		if _warned:
			return ""
		_warned = true
		return "El taller vuelve a abrir en %d s" % ceili(_cooldown)
	if wanted.stars > 0 and wanted.is_seen:
		if _warned:
			return ""
		_warned = true
		return "La policía te vio entrar. Piérdela de vista y vuelve"
	var price := price_for(wanted.stars > 0)
	if wallet != null and not wallet.can_pay(price):
		if _warned:
			return ""
		_warned = true
		return "El taller cobra $%d   ·   Te faltan $%d" % [price, price - wallet.money]
	if wallet != null:
		wallet.take(price)
	_charged = price if wallet != null else 0
	_service(car, wanted)
	return ""


func _service(car: DriveableCar, wanted: WantedSystem) -> void:
	_busy = true
	var had_stars := wanted.stars > 0
	car.input_locked = true
	var down := create_tween()
	down.tween_property(_door, "scale:y", 1.0, 0.6)
	down.parallel().tween_property(_door, "position:y", (HEIGHT - 1.0) * 0.5, 0.6)
	await get_tree().create_timer(SERVICE_TIME * 0.5, false).timeout
	if is_instance_valid(car) and not car.is_destroyed:
		car.repair()
		var color := COLORS[_rng.randi() % COLORS.size()]
		var painted := car.repaint(color)
		car.set_meta("pintado", painted)
	if had_stars:
		wanted.clear_wanted()
	Sonidos.play_horn(self)
	await get_tree().create_timer(SERVICE_TIME * 0.5, false).timeout
	var up := create_tween()
	up.tween_property(_door, "scale:y", 0.02, 0.6)
	up.parallel().tween_property(_door, "position:y", HEIGHT - 0.5, 0.6)
	if is_instance_valid(car):
		car.input_locked = false
	_cooldown = 25.0
	_busy = false
	# Sin esto el aviso de espera taparía el de "Pintura nueva" mientras el coche sigue dentro
	_warned = true
	var painted: bool = is_instance_valid(car) and car.get_meta("pintado", false)
	var text := "Pintura nueva   ·   " if painted else "Coche reparado   ·   "
	var bill := "   ·   -$%d" % _charged if _charged > 0 else ""
	finished.emit(text + ("Perdiste a la policía" if had_stars else "Listo para salir") + bill)


func price_for(with_stars: bool) -> int:
	return Ajustes.entero("cartera", "costo_taller_con_estrellas" if with_stars else "costo_taller")


signal finished(message: String)
