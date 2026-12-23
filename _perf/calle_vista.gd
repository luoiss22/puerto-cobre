extends Node
## Capturas de la ciudad andando, para ver coches, gente y agentes juntos.
## Uso: godot --path . res://_perf/calle_vista.tscn -- --salida=CARPETA

var _salida := ""
var main: Node
var cam := Camera3D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			_salida = a.trim_prefix("--salida=")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	cam.fov = 50
	cam.far = 1500
	add_child(cam)
	_ir()


func _espera(s: float) -> void:
	await get_tree().create_timer(s, true).timeout
	if get_tree().paused:
		main._toggle_pause()


func _ir() -> void:
	for k in 5:
		await _espera(3.0)
	var jugador: Node3D = main.player
	var suelo := CityGrid.lift(Vector3(4.0, 0.4, 10.0))
	jugador.global_position = suelo
	jugador.reset_physics_interpolation()
	await _espera(3.0)
	await _foto("jugador_juego")
	cam.make_current()
	# Los coches con más gente alrededor
	var coches := get_tree().get_nodes_in_group("driveable_cars")
	var gente := get_tree().get_nodes_in_group("pedestrians")
	print("DATO coches ", coches.size(), " gente ", gente.size())
	var cuenta := {}
	for c: DriveableCar in coches:
		cuenta[c.definition.title] = cuenta.get(c.definition.title, 0) + 1
	print("DATO ", cuenta)
	var punt := []
	for c: Node3D in coches:
		var n := 0
		for o: Node3D in coches + gente:
			if o.global_position.distance_to(c.global_position) < 26.0:
				n += 1
		punt.append([n, c])
	punt.sort_custom(func(a, b): return a[0] > b[0])
	var usados: Array[Vector3] = []
	var i := 0
	for par in punt:
		var c: Node3D = par[1]
		if usados.any(func(u: Vector3) -> bool: return u.distance_to(c.global_position) < 60.0):
			continue
		usados.append(c.global_position)
		await _mira(c.global_position, "calle_%d" % i)
		i += 1
		if i == 5:
			break
	var persona: Node3D = gente[gente.size() / 2]
	cam.global_position = persona.global_position + Vector3(2.2, 1.7, 3.2)
	jugador.global_position = persona.global_position + Vector3(0, 1.0, 14)
	await _espera(2.0)
	for k in 6:
		var p: Node3D = gente[(k * 5 + 1) % gente.size()]
		cam.global_position = p.global_position - p.global_basis.z * 3.6 + Vector3(0.9, 1.6, 0.4)
		cam.look_at(p.global_position + Vector3.UP * 0.95)
		await _espera(0.4)
		cam.global_position = p.global_position - p.global_basis.z * 3.6 + Vector3(0.9, 1.6, 0.4)
		cam.look_at(p.global_position + Vector3.UP * 0.95)
		await _foto("persona_%d" % k)
	get_tree().quit()


func _mira(p: Vector3, nombre: String) -> void:
	var mejor := Vector3(9, 4.2, 9)
	var libre := -1.0
	var espacio := (main.player as Node3D).get_world_3d().direct_space_state
	for k in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0) * 13.0 + Vector3.UP * 3.6
		var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.8, p + d, 1))
		var l := d.length() if r.is_empty() else p.distance_to(r.position)
		if l > libre + 0.5:
			libre = l
			mejor = d
	cam.global_position = p + mejor.normalized() * maxf(3.0, libre - 0.6)
	cam.look_at(p + Vector3.UP * 0.9)
	await _espera(1.2)
	await _foto(nombre)


func _foto(nombre: String) -> void:
	for k in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(_salida + "/" + nombre + ".jpg", 0.9)
	print("FOTO ", nombre, " llamadas ", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), " triangulos ", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
