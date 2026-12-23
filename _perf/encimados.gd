extends Node
## Lista los coches parados que se tocan entre sí o quedaron ladeados al empezar la partida.
var main: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	# Antes de que la física los separe
	await get_tree().process_frame
	await get_tree().process_frame
	_revisa("al nacer")
	for k in 6:
		await get_tree().create_timer(3.0, true).timeout
		if get_tree().paused:
			main._toggle_pause()
	_revisa("a los 18 s")
	for k in 8:
		await get_tree().create_timer(3.0, true).timeout
	var mal := 0
	for c: DriveableCar in get_tree().get_nodes_in_group("driveable_cars"):
		if c.traffic_route.is_empty():
			continue
		var piso := CityTerrain.normal_at(c.global_position.x, c.global_position.z)
		var alto := c.global_position.y - CityGrid.surface_y(c.global_position.x, c.global_position.z, c.global_position.y)
		if alto > 0.6:
			mal += 1
			print("DATO trafico ", c.definition.title, " ", c.global_position.round(), " alto ", snappedf(alto, 0.01), " giro contra el piso ", snappedf(rad_to_deg(c.global_basis.y.angle_to(piso)), 1))
	print("DATO trafico levantado ", mal)
	get_tree().quit()


func _revisa(cuando: String) -> void:
	var coches := get_tree().get_nodes_in_group("driveable_cars").filter(func(c: DriveableCar) -> bool: return c.traffic_route.is_empty())
	var n := 0
	for i in coches.size():
		var a: DriveableCar = coches[i]
		for j in range(i + 1, coches.size()):
			var b: DriveableCar = coches[j]
			if a.global_position.distance_to(b.global_position) > 7.0:
				continue
			if _se_tocan(a, b):
				n += 1
				print("DATO ", cuando, " ", a.definition.title, " ", a.global_position.round(), " con ", b.definition.title, " ", b.global_position.round(), " padres ", a.get_parent().name, " ", b.get_parent().name, " separacion ", snappedf(a.global_position.distance_to(b.global_position), 0.1), " inclinado ", snappedf(rad_to_deg(a.global_basis.y.angle_to(Vector3.UP)), 1))
	print("DATO ", cuando, " parados ", coches.size(), " encimados ", n)


func _se_tocan(a: DriveableCar, b: DriveableCar) -> bool:
	var d := Vector2(b.global_position.x - a.global_position.x, b.global_position.z - a.global_position.z)
	for c: DriveableCar in [a, b]:
		for eje: Vector3 in [c.global_basis.x, c.global_basis.z]:
			var e := Vector2(eje.x, eje.z).normalized()
			var r := 0.0
			for q: DriveableCar in [a, b]:
				r += absf(e.dot(Vector2(q.global_basis.x.x, q.global_basis.x.z))) * q.definition.collision_size.x * 0.5
				r += absf(e.dot(Vector2(q.global_basis.z.x, q.global_basis.z.z))) * q.definition.collision_size.z * 0.5
			if absf(d.dot(e)) > r:
				return false
	return true
