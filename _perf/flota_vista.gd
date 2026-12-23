extends Node
## Fotos de cada helicóptero en su helipuerto y en vuelo, y comprueba que regrese si lo dejas lejos.
## Uso: godot --path . --fixed-fps 60 res://_perf/flota_vista.tscn -- --salida=CARPETA

var _salida := ""
## --solo=2,6 revisa nada mas esos
var _solo := PackedStringArray()
var _cam := Camera3D.new()
var _main: Node
var _jugador: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			_salida = a.trim_prefix("--salida=")
		if a.begins_with("--solo="):
			_solo = a.trim_prefix("--solo=").split(",")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	add_child(_cam)
	_cam.fov = 48
	_ir()


func _ir() -> void:
	await _cuadros(90)
	_jugador = _main.get_node("Player")
	var flota: Helicopteros = _main.get("_flota")
	for k in flota.lista.size():
		if not _solo.is_empty() and not str(k) in _solo:
			continue
		var h := flota.lista[k]
		var nombre := "%d_%s" % [k, h.modelo]
		_jugador.call("stand_at", h.global_position + h.global_basis * Vector3(2.7, -FlyableHelicopter.SKIDS + 0.1, -1.4))
		await _cuadros(150)
		print("DATO ", nombre, " en ", h.global_position.snappedf(0.01), " casa ", h.home.origin.snappedf(0.01), " posado ", h.landed(), " alcance ", _main.call("_heli_in_reach"), " aviso ", _main.get("_vehicle_prompt"), " piso ", CityGrid.district(h.global_position))
		var d := 1.45 if h.modelo == "mula" else 1.0
		await _foto(nombre, h, Vector3(7.0, 1.6, -8.5) * d, Vector3(0, 0.1, 1.2))
		await _foto(nombre + "_lejos", h, Vector3(-24.0, 13.0, 26.0), Vector3(0, 0, 0))
		_main.call("_board_heli")
		h.spin = 1.0
		Input.action_press("accelerate")
		await _cuadros(130)
		Input.action_release("accelerate")
		await _foto(nombre + "_vuelo", h, Vector3(6.0, -1.5, -8.0) * d, Vector3(0, 0.3, 1.0))
		(_main.get("camera_rig").camera as Camera3D).make_current()
		await _cuadros(4)
		await _guarda(nombre + "_camara")
		# Se deja lejos de su helipuerto, en la calle frente a la catedral, y el jugador se va
		h.velocity = Vector3.ZERO
		h.global_position = CityGrid.lift(Vector3(-128.0, 0.0, -10.0)) + Vector3.UP * 4.0
		h.reset_physics_interpolation()
		await _cuadros(60)
		h.global_position = CityGrid.lift(CityGrid.helipad() + Vector3(26.0, 0, 0)) + Vector3.UP * 2.0
		h.velocity = Vector3.ZERO
		Input.action_press("reverse")
		await _cuadros(120)
		Input.action_release("reverse")
		_main.call("_leave_heli")
		await _cuadros(30)
		var dejado := h.global_position
		var posado := h.landed()
		_jugador.call("stand_at", CityGrid.lift(Vector3(200.0, 0.5, -180.0)))
		await _cuadros(400)
		print("DATO    dejado ", dejado.snappedf(0.1), " posado ", posado, " a pie ", not _main.get("_flying"), " regreso ", not h.fuera_de_lugar(), " roto ", h.wrecked)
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
	get_viewport().get_texture().get_image().save_jpg(_salida + "/flota_" + nombre + ".jpg", 0.9)
