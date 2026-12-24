extends Node3D
# Cuánto tarda en crearse cada persona y cada coche.  godot --headless --path . res://_perf/crear_gente.tscn

func _ready() -> void:
	await get_tree().process_frame
	var cam := Camera3D.new()
	add_child(cam)
	for vuelta in 3:
		var t := Time.get_ticks_usec()
		var peor := 0
		for i in 28:
			var a := Time.get_ticks_usec()
			var g := Pedestrian.new()
			g.outfit = i
			g.raised_walkway = true
			g.route = PackedVector3Array([Vector3(i * 2, 0, 0), Vector3(i * 2, 0, 20)])
			add_child(g)
			peor = maxi(peor, Time.get_ticks_usec() - a)
		print("GENTE vuelta %d: %.2f ms cada una, la peor %.1f" % [vuelta, (Time.get_ticks_usec() - t) / 28000.0, peor / 1000.0])
		await get_tree().process_frame
	for vuelta in 2:
		for id: String in ["compacto", "limusina", "camion", "pickup", "superdeportivo", "grand-tourer", "blue-sedan-car", "compact-cargo-van", "electrico", "suv"]:
			var def: VehicleDefinition = load("res://assets/vehicles/%s.tres" % id)
			var a := Time.get_ticks_usec()
			var c := preload("res://scenes/car.tscn").instantiate() as DriveableCar
			c.definition = def
			add_child(c)
			print("COCHE %s vuelta %d: %.1f ms" % [id, vuelta, (Time.get_ticks_usec() - a) / 1000.0])
	get_tree().quit()
