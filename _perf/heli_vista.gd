extends Node
## Fotos de los helicópteros en la partida: parado, en vuelo y el de la policía.
## Uso: godot --path . --fixed-fps 60 res://_perf/heli_vista.tscn -- --salida=CARPETA

var _salida := ""
var _cam := Camera3D.new()
var _heli: FlyableHelicopter
var _main: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			_salida = a.trim_prefix("--salida=")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	add_child(_cam)
	_cam.fov = 45
	_ir()


func _ir() -> void:
	await _cuadros(120)
	_heli = _main.get("_heli")
	var jugador: Node3D = _main.get_node("Player")
	jugador.call("stand_at", _heli.global_position + _heli.global_basis * Vector3(2.4, -1.4, -1.2))
	await _cuadros(30)
	await _foto("parado", _heli, Vector3(6.5, 1.0, -7.5), Vector3(0, 0, 1.0))
	await _foto("parado_atras", _heli, Vector3(-7.0, 1.6, 9.5), Vector3(0, 0, 1.6))
	print("DATO alcance ", _main.call("_heli_in_reach"))
	_main.call("_board_heli")
	await _foto("arranca", _heli, Vector3(3.0, 0.8, -5.2), Vector3(0, 0, -0.6))
	Input.action_press("accelerate")
	await _cuadros(330)
	Input.action_release("accelerate")
	Input.action_press("move_forward")
	await _cuadros(50)
	await _foto("piloto", _heli, Vector3(2.4, 0.7, -4.6), Vector3(0, 0.1, -0.7))
	await _foto("vuelo", _heli, Vector3(8.0, -0.5, -9.0), Vector3(0, 0, 1.0))
	(_main.get("camera_rig").camera as Camera3D).make_current()
	await _cuadros(150)
	await _guarda("camara_juego")
	Input.action_release("move_forward")
	var policia := PoliceHelicopter.new()
	policia.target = _heli
	_main.get_node("World").add_child(policia)
	policia.global_position = _heli.global_position + Vector3(20, 4, 30)
	await _cuadros(60)
	await _foto("policia", policia, Vector3(6.5, -1.2, -8.0), Vector3(0, 0, 1.0))
	await _foto("policia_cabina", policia, Vector3(-2.4, 0.4, -4.6), Vector3(0, 0, -0.7))
	var tris := 0
	for p: MeshInstance3D in policia.find_children("*", "MeshInstance3D", true, false):
		tris += p.mesh.get_surface_count()
	print("DATO superficies del de policia ", tris)
	Input.action_press("reverse")
	await _cuadros(420)
	Input.action_release("reverse")
	print("DATO al bajar: posado ", _heli.landed(), " altura ", snappedf(_heli.altitude(), 0.01), " roto ", _heli.wrecked)
	get_tree().quit()


func _cuadros(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func _foto(nombre: String, de: Node3D, desde: Vector3, mira: Vector3) -> void:
	_cam.make_current()
	for k in 5:
		var base := Transform3D(Basis(Vector3.UP, de.global_rotation.y), de.global_position)
		_cam.look_at_from_position(base * desde, base * mira)
		_cam.reset_physics_interpolation()
		await get_tree().process_frame
	await _guarda(nombre)


func _guarda(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_salida + "/heli_" + nombre + ".jpg", 0.9)
	print("FOTO ", nombre)
