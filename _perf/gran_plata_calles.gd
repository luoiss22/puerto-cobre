extends Node
## Revisa las calles de la tierra nueva de Isla Plata y su empalme con la isla de siempre:
##   godot --headless --path . res://_perf/gran_plata_calles.tscn
func _ready() -> void:
	CityGrid.prepare_terrain()
	for nombre: String in GranPlata.calles:
		var line: PackedVector2Array = GranPlata.calles[nombre]
		var largo := 0.0
		var peor := 0.0
		var donde := Vector2.ZERO
		var quiebre := 0.0
		var donde_q := Vector2.ZERO
		var bajo := INF
		var antes := NAN
		var giro := 0.0
		var donde_g := Vector2.ZERO
		for i in range(1, line.size()):
			var a := line[i - 1]
			var b := line[i]
			var d := a.distance_to(b)
			largo += d
			if i > 1:
				var g := absf((a - line[i - 2]).angle_to(b - a))
				if g > giro:
					giro = g
					donde_g = a
			var pasos := maxi(1, roundi(d / 2.0))
			for k in pasos:
				var p := a.lerp(b, float(k) / pasos)
				var q := a.lerp(b, float(k + 1) / pasos)
				var y0 := CityGrid.ground_y(p.x, p.y)
				var grado := (CityGrid.ground_y(q.x, q.y) - y0) / p.distance_to(q)
				bajo = minf(bajo, y0)
				if absf(grado) > peor:
					peor = absf(grado)
					donde = p
				if not is_nan(antes) and absf(grado - antes) > quiebre:
					quiebre = absf(grado - antes)
					donde_q = p
				antes = grado
		print("CALLE %-26s %5.0f m  pendiente %4.1f%% %s  quiebre %4.1f%% %s  giro %3.0f° %s  punto bajo %.1f" % [nombre, largo, peor * 100.0, donde.round(), quiebre * 100.0, donde_q.round(), rad_to_deg(giro), donde_g.round(), bajo])
	# Escalón entre las dos cuadrículas, en las dos orillas del rectángulo viejo
	var escalon := 0.0
	var en := Vector2.ZERO
	var b := Isla.BOUNDS
	for i in range(0, 1040):
		for par: Array in [[Vector2(b.position.x + 270.0 + i * 0.76, b.position.y), Vector2(0, 0.05)], [Vector2(b.end.x, b.position.y + i * 0.8), Vector2(0.05, 0)]]:
			var p: Vector2 = par[0]
			var o: Vector2 = par[1]
			var salto := absf(CityGrid.ground_y(p.x - o.x, p.y - o.y) - CityGrid.ground_y(p.x + o.x, p.y + o.y))
			if salto > escalon and maxf(CityGrid.ground_y(p.x - o.x, p.y - o.y), CityGrid.ground_y(p.x + o.x, p.y + o.y)) > Isla.SEA_Y - 1.5:
				escalon = salto
				en = p
	print("ESCALON máximo en el empalme %.2f m en %s" % [escalon, en])
	# Conectada: del faro y de cada puente se llega a la plaza
	for desde: Vector2 in [Vector2(1424, 14), Vector2(850, -150), Vector2(850, 150), Vector2(1250, -234)]:
		var g := StreetPlan._graph
		var ruta := g.get_point_path(g.get_closest_point(desde), g.get_closest_point(GranPlata.PLAZA + Vector2(46, 0)))
		print("RUTA de %s a la plaza: %d puntos" % [desde, ruta.size()])
	var mojados := 0
	for item: Array in GranPlata.recorridos:
		for p: Vector2 in item[0]:
			if StreetPlan.street_distance(p) > 7.0 or CityGrid.ground_y(p.x, p.y) < Isla.SEA_Y + 1.0:
				mojados += 1
				if mojados < 6:
					print("FUERA %s distancia %.1f" % [p, StreetPlan.street_distance(p)])
	print("RECORRIDOS %d, puntos fuera de la calzada %d" % [GranPlata.recorridos.size(), mojados])
	get_tree().quit()
