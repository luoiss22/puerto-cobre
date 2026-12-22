extends Node
## Revisa que nada estorbe en las calles de la isla grande, sin ventana:
##   godot --headless --path . --fixed-fps 60 res://_perf/colonial_recorrido.tscn [-- --segundos=25 --circuito=7]
##  - caja: pasa un volumen del tamaño de un coche por los dos carriles de cada calle, en los dos sentidos
##  - coches: pone un coche del juego en cada circuito, primero en un sentido y luego en el otro, y mide
##    cuánto avanza
##  - con --ensanche hace lo mismo en las calles de la tierra nueva y mide su pendiente
##  - peatones: cuántos siguen de pie sobre el suelo después del recorrido
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const MODEL: VehicleDefinition = preload("res://assets/vehicles/blue-sedan-car.tres")

var main: Node
var frames := 0
var seconds := 25.0
var cars := []
var people := {}
var pending := []
var only := -1
var nueva := false
var camera: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--segundos="):
			seconds = float(a.substr(11))
		if a == "--ensanche":
			nueva = true
		if a.begins_with("--circuito="):
			only = int(a.substr(11))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func _life(node: Object) -> bool:
	var n := node as Node
	while n != null:
		if n is CharacterBody3D or n is RigidBody3D or n is Area3D:
			return true
		n = n.get_parent()
	return false


func _title(node: Object) -> String:
	var n := node as Node
	var parts := []
	while n != null and n != main and parts.size() < 3:
		var script: Script = n.get_script()
		parts.push_front(script.resource_path.get_file() if script != null else String(n.name).trim_prefix("@").get_slice("@", 0))
		n = n.get_parent()
	return "/".join(parts)


func _sweep() -> void:
	var space := main.get_viewport().world_3d.direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.0, 4.3)
	query.shape = shape
	query.collision_mask = 1
	var found := {}
	var tested := 0
	for index in StreetPlan.segments.size():
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		if nueva != (index >= Ensanche.tramos.x and index < Ensanche.tramos.y):
			continue
		if not nueva and maxf(maxf(absf(a.x), absf(b.x)), maxf(absf(a.y), absf(b.y))) > 417.0:
			continue
		var half := StreetPlan.half_widths[index]
		var length := a.distance_to(b)
		var along := (b - a) / length
		var normal := Vector2(-along.y, along.x)
		# En un callejón solo cabe un coche por el centro
		var lanes := [0.0] if half < 4.0 else [-half * 0.45, half * 0.45]
		for lane: float in lanes:
			var t := 2.5
			while t < length - 2.5:
				var p := a + along * t + normal * lane
				t += 1.5
				var y := CityGrid.ground_y(p.x, p.y)
				if StreetPlan.flags[index] & StreetPlan.DECK:
					y = CityGrid.deck_y(p.x, p.y)
				var q := p + along * 2.0
				var r := p - along * 2.0
				var hq := CityGrid.surface_y(q.x, q.y, y)
				var hr := CityGrid.surface_y(r.x, r.y, y)
				var dir := Vector3(q.x - r.x, hq - hr, q.y - r.y).normalized()
				query.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(p.x, maxf(y, (hq + hr) * 0.5) + 0.98, p.y))
				tested += 1
				for hit: Dictionary in space.intersect_shape(query, 6):
					if _life(hit.collider):
						continue
					var key := _title(hit.collider)
					if not found.has(key):
						found[key] = []
					found[key].append(p.round())
	print("CAJA posiciones ", tested, " con estorbo ", found.values().reduce(func(n: int, l: Array) -> int: return n + l.size(), 0))
	for key: String in found:
		print("   ", key, " ", found[key].size(), " ", (found[key] as Array).slice(0, 12))


## Pendiente a lo largo, quiebre entre tramos de 2 m e inclinación de lado a lado
func _slopes() -> void:
	for nombre: String in Ensanche.calles:
		var line: PackedVector2Array = Ensanche.calles[nombre]
		var largo := 0.0
		var grade := 0.0
		var kink := 0.0
		var tilt := 0.0
		var donde := Vector2.ZERO
		var last := NAN
		for i in range(1, line.size()):
			var steps := maxi(1, roundi(line[i - 1].distance_to(line[i]) / 2.0))
			largo += line[i - 1].distance_to(line[i])
			for k in steps:
				var p := line[i - 1].lerp(line[i], float(k) / steps)
				var q := line[i - 1].lerp(line[i], float(k + 1) / steps)
				# Sobre un puente cuenta la losa, no el fondo
				var g := (maxf(CityGrid.ground_y(q.x, q.y), CityGrid.deck_y(q.x, q.y)) - maxf(CityGrid.ground_y(p.x, p.y), CityGrid.deck_y(p.x, p.y))) / p.distance_to(q)
				grade = maxf(grade, absf(g))
				if not is_nan(last) and absf(g - last) > kink:
					kink = absf(g - last)
					donde = p
				last = g
				var side := (q - p).normalized().orthogonal() * 4.4
				tilt = maxf(tilt, absf(CityGrid.ground_y(p.x + side.x, p.y + side.y) - CityGrid.ground_y(p.x - side.x, p.y - side.y)) / 8.8)
		print("CALLE %s: %.0f m, pendiente %.1f %%, quiebre %.1f %% en %s, de lado %.1f %%" % [nombre, largo, grade * 100.0, kink * 100.0, donde.round(), tilt * 100.0])
	var tierra := 0
	for x in range(-980, 184, 4):
		for z in range(-900, 540, 4):
			if Ensanche.contains(Vector2(x, z)) and CityGrid.ground_y(x, z) > Isla.SEA_Y:
				tierra += 1
	print("TIERRA NUEVA %.2f km2, ciudad %.2f km2" % [tierra * 16.0 / 1e6, pow(CityGrid.border() * 2.0, 2.0) / 1e6])


func _circuits() -> Array[PackedVector2Array]:
	return Ensanche.recorridos if nueva else StreetPlan.loops


## Un coche en el circuito que toca y la cámara encima, porque lejos de ella el tráfico se congela
func _launch(ring: PackedVector2Array, loop_index: int, only_reverse: bool) -> void:
	var world: Node = main.find_child("Maqueta", true, false).get_parent()
	var center := Vector2.ZERO
	for at in ring:
		center += at / ring.size()
	camera.global_position = Vector3(center.x, CityGrid.ground_y(center.x, center.y) + 70.0, center.y)
	camera.look_at(camera.global_position + Vector3(0.1, -1.0, 0.0))
	camera.make_current()
	for reverse: bool in [only_reverse]:
		var points := Array(ring)
		if reverse:
			points.reverse()
		var route := PackedVector3Array()
		for at: Vector2 in points:
			route.append(CityGrid.lift(Vector3(at.x, 0.05, at.y)))
		var start := 1 if not reverse else route.size() / 2
		var before := route[start - 1]
		var dir := (route[start] - before).normalized()
		var middle := before.lerp(route[start], 0.5)
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = MODEL
		car.traffic_route = route
		car.route_start_index = start
		car.transform = Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), CityGrid.lift(Vector3(middle.x, 0.3, middle.z)))
		world.add_child(car)
		cars.append({"car": car, "loop": loop_index, "reverse": reverse, "last": car.position, "path": 0.0, "still": 0.0, "worst": 0.0, "where": Vector3.ZERO})


func _report() -> void:
	for item: Dictionary in cars:
		var car: DriveableCar = item.car
		if not is_instance_valid(car):
			print("COCHE circuito ", item.loop, " desapareció")
			continue
		print("COCHE circuito %d %s avanzó %.0f m, detenido a lo más %.1f s en %s, vida %.0f" % [item.loop, "al revés" if item.reverse else "derecho", item.path, item.worst, str(Vector2(item.where.x, item.where.z).round()), car.health])
		car.queue_free()
	cars.clear()


func _physics_process(delta: float) -> void:
	frames += 1
	if frames == 90:
		camera = Camera3D.new()
		add_child(camera)
		_sweep()
		if nueva:
			_slopes()
		for i in _circuits().size():
			var ring := _circuits()[i]
			if nueva and (only < 0 or i == only):
				pending.append([i, false])
			elif not nueva and (only < 0 or i == only) and absf(ring[0].x) <= 417.0 and absf(ring[0].y) <= 417.0:
				pending.append_array([[i, false], [i, true]])
		# El tráfico de fondo va siempre en un sentido: en contra, el coche de prueba se lo topaba de frente
		for node in get_tree().get_nodes_in_group("driveable_cars"):
			if not (node as DriveableCar).traffic_route.is_empty():
				node.queue_free()
		for node in get_tree().get_nodes_in_group("pedestrians"):
			people[node] = (node as Node3D).global_position
	if frames < 120:
		return
	for item: Dictionary in cars:
		var car: DriveableCar = item.car
		if not is_instance_valid(car):
			continue
		if nueva:
			camera.global_position = car.global_position + Vector3(0, 60, 0)
		var step := car.global_position.distance_to(item.last)
		item.path += step
		item.last = car.global_position
		item.still = item.still + delta if step < 0.01 else 0.0
		if item.still > item.worst:
			item.worst = item.still
			item.where = car.global_position
	if (frames - 120) % int(seconds * 60.0) != 0:
		return
	_report()
	if not pending.is_empty():
		var next: Array = pending.pop_front()
		_launch(_circuits()[next[0]], next[0], next[1])
		return
	var bad := 0
	for node: Node3D in people:
		if is_instance_valid(node) and node.global_position.y < CityGrid.surface_y(node.global_position.x, node.global_position.z, node.global_position.y) - 0.4:
			bad += 1
	print("PEATONES ", people.size(), " hundidos ", bad)
	get_tree().quit()
