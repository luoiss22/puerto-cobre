extends Node
## Revisión de Isla Brasa sin abrir el juego:
##   godot --headless --path . res://_perf/volcan_pendientes.tscn
## Pendiente máxima y quiebres de cada carretera, inclinación de lado a lado, calles bajo el
## agua y picos o pozos sueltos en el terreno horneado.
func _ready() -> void:
	var t := Time.get_ticks_msec()
	CityGrid.prepare_terrain()
	print("PREPARAR %d ms" % (Time.get_ticks_msec() - t))
	var land := 0
	for x in range(-900, 1300, 4):
		for z in range(400, 2400, 4):
			if Volcan.shore(Vector2(x, z)) > 0.0:
				land += 1
	var plata := 0
	for x in range(400, 1600, 4):
		for z in range(-600, 600, 4):
			if Isla.shore(Vector2(x, z)) > 0.0:
				plata += 1
	print("AREA Isla Brasa %.2f km2, Isla Plata %.2f km2, %.1f veces" % [land * 16 / 1e6, plata * 16 / 1e6, float(land) / plata])
	var top := -INF
	var heights := Volcan.heights()
	for h in heights:
		top = maxf(top, h)
	print("CIMA %.1f m sobre el mar" % (top - Volcan.SEA_Y))
	var worst := []
	var tilt_max := 0.0
	var tilt_at := Vector2.ZERO
	var wet := 0
	var total := 0.0
	for index in range(Volcan.street_range.x, Volcan.street_range.y):
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var length := a.distance_to(b)
		total += length
		var steps := maxi(2, int(length / 2.0))
		var last_grade := NAN
		var max_grade := 0.0
		var max_kink := 0.0
		var side := (b - a).normalized().orthogonal()
		var half := StreetPlan.half_widths[index]
		for i in steps:
			var p0 := a.lerp(b, float(i) / steps)
			var p1 := a.lerp(b, float(i + 1) / steps)
			# El anillo del cráter cruza por encima del túnel: ahí cuenta la tapa, no el fondo
			var tunnel := StreetPlan.flags[index] & StreetPlan.TUNEL != 0
			var y0 := CityGrid.ground_y(p0.x, p0.y) if tunnel else maxf(CityGrid.ground_y(p0.x, p0.y), Volcan.roof_y(p0.x, p0.y))
			var y1 := CityGrid.ground_y(p1.x, p1.y) if tunnel else maxf(CityGrid.ground_y(p1.x, p1.y), Volcan.roof_y(p1.x, p1.y))
			var grade := (y1 - y0) / p0.distance_to(p1)
			max_grade = maxf(max_grade, absf(grade))
			if not is_nan(last_grade):
				max_kink = maxf(max_kink, absf(grade - last_grade))
			last_grade = grade
			if y0 < Volcan.SEA_Y + 0.6:
				wet += 1
			var l := p0 + side * (half - 0.5)
			var r := p0 - side * (half - 0.5)
			var tilt := absf(CityGrid.ground_y(l.x, l.y) - CityGrid.ground_y(r.x, r.y)) / (2.0 * half - 1.0)
			if tilt > tilt_max:
				tilt_max = tilt
				tilt_at = p0
		worst.append([max_grade, max_kink, a, b])
	print("CARRETERAS %.0f m en %d tramos" % [total, Volcan.street_range.y - Volcan.street_range.x])
	worst.sort_custom(func(x, y): return x[0] > y[0])
	for row in worst.slice(0, 6):
		print("PENDIENTE %.1f%% quiebre %.1f%% %s -> %s" % [row[0] * 100.0, row[1] * 100.0, row[2], row[3]])
	worst.sort_custom(func(x, y): return x[1] > y[1])
	for row in worst.slice(0, 4):
		print("QUIEBRE %.1f%% pendiente %.1f%% %s -> %s" % [row[1] * 100.0, row[0] * 100.0, row[2], row[3]])
	print("LADEO maximo %.1f%% en %s" % [tilt_max * 100.0, tilt_at])
	print("CALLE MOJADA %d muestras" % wet)
	# Radio de curva más cerrado de cada carretera, con tres nodos seguidos
	var roads := {"costa": Volcan.ring, "crater": Volcan.climb, "filo": Volcan.rim_road, "tunel": Volcan.tunnel_road, "cafetales": Volcan.coffee_road, "calzada": Volcan.causeway}
	for road: String in roads:
		var line: PackedVector2Array = roads[road]
		var tightest := INF
		var where := Vector2.ZERO
		for i in range(1, line.size() - 1):
			var a := line[i - 1]
			var b := line[i]
			var c := line[i + 1]
			var area := absf((b - a).cross(c - a))
			if area < 0.01:
				continue
			var radius := a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (2.0 * area)
			if radius < tightest:
				tightest = radius
				where = b
		print("CURVA %s: radio minimo %.0f m en %s, %d m" % [road, tightest, where, roundi(_length(line))])
	# Picos y pozos: celdas que se separan más de 2.5 m del promedio de sus cuatro vecinas,
	# fuera del cráter y de los taludes de las calles
	var count := Volcan.cache_count()
	var spikes := 0
	var spike_at := []
	for row in range(1, count.y - 1):
		for col in range(1, count.x - 1):
			var i := row * count.x + col
			var mean := (heights[i - 1] + heights[i + 1] + heights[i - count.x] + heights[i + count.x]) * 0.25
			if absf(heights[i] - mean) > 2.5:
				spikes += 1
				if spike_at.size() < 6:
					spike_at.append(Volcan.BOUNDS.position + Vector2(col, row) * Volcan.CACHE_CELL)
	print("PICOS O POZOS %d %s" % [spikes, spike_at])
	get_tree().quit()


func _length(line: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i - 1].distance_to(line[i])
	return total
