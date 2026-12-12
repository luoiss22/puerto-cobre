extends Node3D

const STOPS := 3
const STOP_RADIUS := 6.0
const LIMIT := 60.0
var remaining := 0.0
var _stops: Array[Vector3] = []
var _step := 0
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


func start(spot: Vector3) -> void:
	var x := CityGrid.nearest_road(spot.x)
	var z := CityGrid.nearest_road(spot.z)
	var dx := CityGrid.PITCH if x <= 0.0 else -CityGrid.PITCH
	var dz := CityGrid.PITCH if z <= 0.0 else -CityGrid.PITCH
	_stops = [Vector3(x + dx, 0.12, z), Vector3(x + dx, 0.12, z + dz), Vector3(x, 0.12, z + dz)]
	if absf(spot.z - z) > absf(spot.x - x):
		_stops.reverse()
	_step = 0
	remaining = LIMIT
	global_position = _stops[0]
	reset_physics_interpolation()
	show()


func cancel() -> void:
	remaining = 0.0
	hide()


func update_route(car: DriveableCar, delta: float) -> String:
	remaining = maxf(0.0, remaining - delta)
	if not active:
		cancel()
		return "Se acabó el tiempo de entrega"
	var distance := car.global_position.distance_to(global_position)
	_label.text = "FRENA" if distance <= STOP_RADIUS else "ENTREGA %d" % (_step + 1)
	if distance > STOP_RADIUS or car.ground_speed > 2.0 or not car.is_on_floor():
		return ""
	_step += 1
	if _step == STOPS:
		cancel()
		car.repair()
		return "ENTREGA COMPLETA   ·   Coche reparado"
	global_position = _stops[_step]
	_label.text = "ENTREGA %d" % (_step + 1)
	reset_physics_interpolation()
	return "Paquete entregado   ·   %d de %d" % [_step, STOPS]


func status(spot: Vector3) -> String:
	return "ENTREGA   %d / %d     ·     %d m     ·     %02d s" % [_step + 1, STOPS, roundi(spot.distance_to(global_position)), ceili(remaining)]
