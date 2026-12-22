extends Node
## Edificios que se recorren por dentro. Con ventana toma fotos; con --caminar el personaje entra, sube
## las escaleras y usa los elevadores, y se imprime a dónde llegó:
##   godot --path . --rendering-driver opengl3 res://_perf/interiores.tscn -- --out=<carpeta> [--noche]
##   godot --headless --path . --fixed-fps 60 res://_perf/interiores.tscn -- --caminar
## Los puntos van en las medidas de Blender: x a la derecha, y hacia atrás, z arriba.

const G := PI / 180.0
var _main: Node
var _out := ""
var _caminar := false
var _noche := false
var _cam: Camera3D
var _fotos := []
var _i := 0
var _cuadro := 0


static func _r(radio: float, grados: float, z: float) -> Vector3:
	return Vector3(radio * sin(grados * G), 6.0 - radio * cos(grados * G), z)


func _listas() -> Dictionary:
	return {
		"casa_risco": {
			"fotos": [["entrada", _r(6.0, 0, 1.8), _r(14, -5, 1.6)], ["sala", _r(14.6, 33, 1.9), _r(21, 52, 1.0)], ["comedor", _r(20.6, -12, 1.8), _r(18.2, 22, 1.2)], ["cocina", _r(20.3, -30, 1.9), _r(18.6, -55, 1.0)],
				["escalera", _r(18.6, -12, 1.8), _r(16, -42, 2.0)], ["arriba", _r(21.6, -58, 6.6), _r(18.4, -28, 5.4)], ["estudio", _r(18.4, -46, 6.5), _r(20.0, -68, 5.6)], ["recamara", _r(21.6, -8, 6.6), _r(17, 10, 5.3)], ["afuera", _r(25.0, -36, 1.8), _r(17, -8, 1.8)]],
			"camino": [_r(8.5, -5, 0), _r(15.6, -5, 0), _r(17.6, -14, 0), _r(16, -24, 0), _r(16, -32, 1.3), _r(16, -40, 2.6), _r(16, -48, 3.9), _r(16.4, -57, 4.7), _r(19, -57, 4.7), _r(21.2, -48, 4.7), _r(21.4, -38, 4.7), _r(20.6, -26, 4.7), _r(18.55, -17, 4.7), _r(18.55, -8, 4.7), _r(19.6, 4, 4.7), _r(18.55, -8, 4.7), _r(18.55, -17, 4.7), _r(21.4, -19.6, 4.7), _r(24.6, -19.6, 4.7)],
		},
		"hotel_mar": {
			"fotos": [["calle", Vector3(-7, -22, 2.0), Vector3(-6, 0, 2.4)], ["vestibulo", Vector3(-3.4, -12.6, 2.0), Vector3(-6, 4, 1.6)], ["recepcion", Vector3(-3.0, 1.0, 1.9), Vector3(-8, 10, 1.4)], ["bar", Vector3(3.6, -11.5, 2.0), Vector3(11, 0, 1.2)], ["elevadores", Vector3(1.0, -3.0, 1.9), Vector3(6.4, 4.4, 1.3)],
				["alberca", Vector3(1.0, 2.0, 6.8), Vector3(-7, -9, 5.4)], ["azotea", Vector3(-6, 5.5, 37.6), Vector3(9, 4, 36.6)]],
			"camino": [Vector3(-6.95, -18.0, 0), Vector3(-6.95, -11.5, 0), Vector3(-3.6, -9.5, 0), Vector3(-3.6, 4.2, 0), Vector3(2.4, 1.6, 0), Vector3(5.2, 3.3, 0), "interact", Vector3(-6, -2, 5), Vector3(-3, 1.4, 5), "interact", Vector3(7.6, 3.3, 0), "interact", Vector3(-4, 6, 35)],
		},
		"g_casa": {
			"fotos": [["calle", Vector3(3.6, -10.5, 1.8), Vector3(0, -3, 2.6)], ["cocina", Vector3(2.5, -1.6, 1.75), Vector3(-1.9, 2.2, 0.9)], ["escalera", Vector3(-2.6, 0.8, 1.8), Vector3(3.2, -0.4, 1.2)], ["recamara", Vector3(-2.2, -2.8, 4.6), Vector3(1.2, 2.2, 3.4)], ["azotea", Vector3(-2.0, 3.0, 7.6), Vector3(1.2, -2.8, 6.4)]],
			"camino": [Vector3(1.17, -5.6, 0), Vector3(1.17, -2.5, 0), Vector3(3.2, -2.5, 0), Vector3(3.22, 0.4, 1.4), Vector3(3.22, 3.1, 2.9), Vector3(2.0, 3.0, 2.9), Vector3(2.0, -2.3, 2.9), Vector3(-2.1, -2.3, 2.9), Vector3(-2.1, 3.15, 2.9), Vector3(-3.2, 3.15, 2.9), Vector3(-3.2, 0.4, 4.4), Vector3(-3.2, -2.4, 5.8), Vector3(0.6, -1.4, 5.8)],
		},
	}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a == "--caminar":
			_caminar = true
		if a == "--noche":
			_noche = true
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	for id: String in _listas():
		if not Moderna.abiertos.has(id):
			print("INTERIOR ", id, " no se puso")
			continue
		print("INTERIOR ", id, " en ", (Moderna.abiertos[id] as Transform3D).origin.snapped(Vector3.ONE * 0.1))
		for foto: Array in _listas()[id].fotos:
			_fotos.append([id + "_" + foto[0], _mundo(id, foto[1]), _mundo(id, foto[2])])
	if _caminar:
		_recorrer()
		return
	var hud: Variant = _main.get("hud")
	if hud is CanvasLayer or hud is CanvasItem:
		hud.visible = false
	_cam = Camera3D.new()
	_cam.fov = 72.0
	add_child(_cam)


func _mundo(id: String, p: Vector3) -> Vector3:
	return (Moderna.abiertos[id] as Transform3D) * Vector3(p.x, p.z, -p.y)


func _process(_d: float) -> void:
	if _caminar:
		return
	_cuadro += 1
	if _cuadro == 30 and _noche:
		_main.get_node("World/Isla/Plata").toggle_night(_main.get_node("WorldEnvironment"), _main.get_node("Sun"))
	if _cuadro < 60:
		return
	var k := (_cuadro - 60) % 12
	if k == 0:
		if _i >= _fotos.size():
			get_tree().quit()
			return
		_cam.global_position = _fotos[_i][1]
		_cam.look_at(_fotos[_i][2])
		_cam.make_current()
	elif k == 11:
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, _fotos[_i][0]])
		_i += 1


func _recorrer() -> void:
	for n in 90:
		await get_tree().physics_frame
	var player: PlayerController = _main.get_node("Player")
	var rig: Node = _main.get_node("CameraRig")
	for id: String in _listas():
		if not Moderna.abiertos.has(id):
			continue
		var camino: Array = _listas()[id].camino
		player.stand_at(_mundo(id, camino[0]) + Vector3.UP * 0.4)
		for n in 40:
			await get_tree().physics_frame
		for paso in range(1, camino.size()):
			if camino[paso] is String:
				print("  %s aviso: %s" % [id, _main.get("_plata").prompt(player.global_position)])
				Input.action_press("interact")
				for n in 4:
					await get_tree().physics_frame
				Input.action_release("interact")
				for n in 40:
					await get_tree().physics_frame
				print("  %s elevador -> altura %.1f" % [id, player.global_position.y - (Moderna.abiertos[id] as Transform3D).origin.y])
				continue
			var goal := _mundo(id, camino[paso])
			var left := 0.0
			var frames := 0
			while frames < 420:
				var to := goal - player.global_position
				left = Vector2(to.x, to.z).length()
				if left < 0.35:
					break
				rig.set("_yaw", atan2(-to.x, -to.z))
				rig.set("_look_delay", 1.0)
				Input.action_press("move_forward")
				frames += 1
				await get_tree().physics_frame
			Input.action_release("move_forward")
			print("%s paso %d: %s, faltó %.1f m, altura %.2f (esperada %.2f)" % [id, paso, "LLEGO" if left < 0.35 else "ATORADO", left,
				player.global_position.y - (Moderna.abiertos[id] as Transform3D).origin.y, (camino[paso] as Vector3).z])
			if left >= 0.35:
				for c in player.get_slide_collision_count():
					var hit := player.get_slide_collision(c)
					var who := hit.get_collider() as Node
					var here := (Moderna.abiertos[id] as Transform3D).affine_inverse() * hit.get_position()
					print("  %s choca con %s en (%.1f, %.1f, %.1f)" % [id, str(who.get_path()).right(60) if who != null else "?", here.x, -here.z, here.y])
	get_tree().quit()
