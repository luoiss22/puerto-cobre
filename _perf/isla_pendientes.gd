extends Node
## Pendiente máxima y cambios bruscos de pendiente en las calles de Isla Plata:
##   godot --headless --path . res://_perf/isla_pendientes.tscn
func _ready() -> void:
	CityGrid.prepare_terrain()
	var worst := []
	for index in range(Isla.street_range.x, Isla.street_range.y):
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var length := a.distance_to(b)
		var steps := maxi(2, int(length / 2.0))
		var last_grade := NAN
		var max_grade := 0.0
		var max_kink := 0.0
		for i in steps:
			var p0 := a.lerp(b, float(i) / steps)
			var p1 := a.lerp(b, float(i + 1) / steps)
			var deck := StreetPlan.flags[index] & StreetPlan.DECK
			var y0 := CityGrid.deck_y(p0.x, p0.y) if deck else CityGrid.ground_y(p0.x, p0.y)
			var y1 := CityGrid.deck_y(p1.x, p1.y) if deck else CityGrid.ground_y(p1.x, p1.y)
			var grade := (y1 - y0) / p0.distance_to(p1)
			max_grade = maxf(max_grade, absf(grade))
			if not is_nan(last_grade):
				max_kink = maxf(max_kink, absf(grade - last_grade))
			last_grade = grade
		worst.append([max_grade, max_kink, a, b, StreetPlan.flags[index]])
	worst.sort_custom(func(x, y): return x[0] > y[0])
	for row in worst.slice(0, 12):
		print("PENDIENTE %.1f%% quiebre %.1f%% %s -> %s banderas %d" % [row[0] * 100.0, row[1] * 100.0, row[2], row[3], row[4]])
	worst.sort_custom(func(x, y): return x[1] > y[1])
	for row in worst.slice(0, 8):
		print("QUIEBRE %.1f%% pendiente %.1f%% %s -> %s" % [row[1] * 100.0, row[0] * 100.0, row[2], row[3]])
	get_tree().quit()
