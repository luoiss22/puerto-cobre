extends Node
## Revisa que el tráfico de Isla Plata avance y no caiga al agua:
##   godot --headless --path . --fixed-fps 60 res://_perf/isla_trafico.tscn
var frames := 0
var main: Node
var start := {}

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)

func _cars() -> Array:
	var found := []
	for node in get_tree().get_nodes_in_group("driveable_cars"):
		var car := node as DriveableCar
		if car != null and not car.traffic_route.is_empty() and car.traffic_route[0].x > 370.0:
			found.append(car)
	return found

func _physics_process(_d: float) -> void:
	frames += 1
	# El tráfico lejano se congela: el jugador espera en la explanada de La Lonja
	if frames == 60:
		main.player.stand_at(Vector3(980, CityGrid.ground_y(980, -180) + 0.2, -180))
	if frames == 120:
		for car in _cars():
			start[car] = car.global_position
		print("COCHES_ISLA ", start.size())
	if frames == 120 + 60 * 40:
		for car: DriveableCar in start:
			if not is_instance_valid(car):
				print("DESAPARECIDO")
				continue
			var p := car.global_position
			var ground := CityGrid.surface_y(p.x, p.z, p.y)
			print("COCHE %s de %s a %s recorrido %.0f m altura sobre suelo %.2f agua %s destruido %s" % [car.definition.resource_path.get_file(), str(Vector2(start[car].x, start[car].z).round()), str(Vector2(p.x, p.z).round()), (p - start[car]).length(), p.y - ground, Isla.is_water(Vector2(p.x, p.z)) and p.y < Isla.SEA_Y, car.is_destroyed])
		get_tree().quit()
