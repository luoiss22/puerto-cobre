extends Node
# Revisa la ciudad con lomas: nadie debajo del suelo, el tráfico avanza y la policía tiene camino.
# godot --headless --path . --fixed-fps 60 res://_perf/terrain_check.tscn
var main: Node
var frame := 0
var start_positions := {}
var t0 := 0

func _ready() -> void:
	t0 = Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	print("CARGA_MS ", Time.get_ticks_msec() - t0)
	var low := INF
	var high := -INF
	for x in range(-248, 249, 4):
		for z in range(-248, 249, 4):
			var y := CityGrid.ground_y(x, z)
			low = minf(low, y)
			high = maxf(high, y)
	var steepest := 0.0
	var where := Vector2.ZERO
	var road_steepest := 0.0
	var road_where := Vector2.ZERO
	for x in range(-240, 241, 2):
		for z in range(-240, 241, 2):
			var n := CityTerrain.normal_at(x, z)
			var slope := sqrt(n.x * n.x + n.z * n.z) / n.y
			if slope > steepest:
				steepest = slope
				where = Vector2(x, z)
			var on_road := absf(x - CityGrid.nearest_road(x)) < 7.3 or absf(z - CityGrid.nearest_road(z)) < 7.3
			if on_road and maxf(absf(x), absf(z)) < 215.0 and slope > road_steepest:
				road_steepest = slope
				road_where = Vector2(x, z)
	print("TERRENO min=%.2f max=%.2f pendiente_max=%.1f%% en %s calles=%.1f%% en %s" % [low, high, steepest * 100.0, where, road_steepest * 100.0, road_where])

func _below(node: Node3D, margin: float) -> bool:
	return node.global_position.y < CityGrid.ground_y(node.global_position.x, node.global_position.z) - margin

func _physics_process(_d: float) -> void:
	frame += 1
	if frame == 60:
		for car in get_tree().get_nodes_in_group("driveable_cars"):
			start_positions[car] = car.global_position
	if frame % 300 != 0:
		return
	var cars := get_tree().get_nodes_in_group("driveable_cars")
	var peds := get_tree().get_nodes_in_group("pedestrians")
	var sunk_cars := 0
	var sunk_peds := 0
	var moved := 0
	var traffic := 0
	for car in cars:
		if _below(car, 0.3):
			sunk_cars += 1
			if sunk_cars <= 3:
				print("  coche bajo el suelo en ", car.global_position.snapped(Vector3.ONE * 0.1), " suelo ", snappedf(CityGrid.ground_y(car.global_position.x, car.global_position.z), 0.01))
		if not car.traffic_route.is_empty():
			traffic += 1
			if start_positions.has(car) and Vector2(car.global_position.x - start_positions[car].x, car.global_position.z - start_positions[car].z).length() > 15.0:
				moved += 1
	for ped in peds:
		if _below(ped, 0.3):
			sunk_peds += 1
	var player: Node3D = main.get_node("Player")
	var nav_ready := false
	for nav in get_tree().get_nodes_in_group("city_navigation"):
		nav_ready = nav.is_ready
	print("t=%ds coches=%d hundidos=%d trafico_movido=%d/%d peatones=%d hundidos=%d jugador=%s suelo=%.2f nav=%s" % [frame / 60, cars.size(), sunk_cars, moved, traffic, peds.size(), sunk_peds, player.global_position.snapped(Vector3.ONE * 0.01), CityGrid.ground_y(player.global_position.x, player.global_position.z), nav_ready])
	if frame >= 1500:
		get_tree().quit()
