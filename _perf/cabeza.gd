extends Node3D
## Revisa al conductor sentado en cada coche: cuánto le queda entre la cabeza y el techo.
##   xvfb-run -a godot --path . --rendering-driver opengl3 res://_perf/cabeza.tscn
var frames := 0
var cars := []
var players := []
var cam: Camera3D
const DEFS := ["blue-sedan-car", "brown-hatchback-car", "yellow-taxi-cab", "compact-cargo-van", "grand-tourer", "muscle-coupe", "boxy-off-roader", "cobre_gt", "electrico", "sedan_sport", "suv", "limusina", "compacto", "superdeportivo", "pickup", "camion", "camion_comida", "patrulla"]

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.7, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	add_child(sun)
	for i in DEFS.size():
		var car := (load("res://scenes/car.tscn") as PackedScene).instantiate()
		car.definition = load("res://assets/vehicles/%s.tres" % DEFS[i])
		car.position = Vector3(i * 14.0, 0.4, 0.0)
		add_child(car)
		car.set_physics_process(false)
		cars.append(car)
		var p := (load("res://scenes/player.tscn") as PackedScene).instantiate()
		add_child(p)
		players.append(p)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true

func _process(_d: float) -> void:
	frames += 1
	if frames == 10:
		for i in cars.size():
			var car: Node3D = cars[i]
			car.set_physics_process(false)
			car.global_rotation = Vector3.ZERO
			players[i].sit_in_vehicle(car, players[i].seat_root(car))
	if frames == 30:
		for i in cars.size():
			_measure(cars[i], players[i], DEFS[i])
	if frames < 32:
		return
	var shot := frames - 32
	if shot % 4 != 3:
		if shot % 4 == 0 and shot / 4 < cars.size():
			cam.current = true
			var c: Node3D = cars[shot / 4]
			cam.look_at_from_position(c.global_position + Vector3(-5.2, 1.0, 0.0), c.global_position + Vector3(-0.4, 0.75, 0.0))
		return
	shot /= 4
	if shot >= cars.size():
		get_tree().quit()
		return
	var car: Node3D = cars[shot]
	var p := car.global_position
	cam.current = true
	cam.fov = 40.0
	# Por la ventana del conductor, de lado y un poco arriba
	cam.look_at_from_position(p + Vector3(-5.2, 1.0, 0.0), p + Vector3(-0.4, 0.75, 0.0))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png((OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "/home/user/cab7") + "/cabeza_%s.png" % DEFS[shot])

func _measure(car: Node3D, player: Node3D, name: String) -> void:
	var skel := player.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head := skel.find_bone("Head")
	var top := skel.global_transform * skel.get_bone_global_pose(head).origin
	# Lo más alto de la carrocería a menos de 25 cm de la cabeza, en planta
	var roof: float = player._roof_at(player._roof_triangles(car, player.cabin(car).hip), car.to_local(top), player.cabin(car).hip.y + 0.3) + car.global_position.y
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or part.mesh == null:
			continue
		for s in part.mesh.get_surface_count():
			for v: Vector3 in part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w := part.global_transform * v
				pass
	var cab: Dictionary = player.cabin(car)
	var hipw := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Hips")).origin
	var vis: Node3D = player.visual
	print("MEDIDO %s: _seated_hip %s _seated_head %s, cadera actual rel visual %s, escala visual %s" % [name, player._seated_hip, player._seated_head, vis.global_basis.inverse() * (hipw - vis.global_position), vis.global_basis.get_scale()])
	print("CADERA %s: respaldo %.2f, cadera cabina %s, volante %s, cadera real %.2f, tam %s" % [name, cab.recline, cab.hip, cab.wheel, hipw.y - car.global_position.y, car.definition.collision_size])
	var box := AABB()
	var first := true
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		var b := car.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		box = b if first else box.merge(b)
		first = false
	print("CAJA %s: cabeza local %s, caja carrocería %s" % [name, car.to_local(top), box])
	print("CABEZA %s: cabeza %.2f, techo %.2f, holgura %.2f (coronilla 22 cm arriba del hueso)" % [name, top.y - car.global_position.y, roof - car.global_position.y, roof - top.y - 0.22])
