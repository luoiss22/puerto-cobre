extends Node
## Barrido automático de Isla Plata, sin ventana:
##   godot --headless --path . res://_perf/isla_barrido.tscn
## Revisa todo lo que isla_mundo.gd colocó (su `registry`) y reporta:
##  - calzada: vértices de edificios, objetos, árboles y escalinatas sobre el arroyo vehicular
##    (StreetPlan.street_distance < 7, el borde de cualquier calzada)
##  - flotando: puntos del perímetro de cada edificio donde la geometría más baja queda más de
##    15 cm arriba del terreno, y objetos cuya base no toca el suelo
##  - repetición: cuántas copias hay de cada modelo y a qué distancia mínima entre sí
var frames := 0
var main: Node

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)

func _process(_d: float) -> void:
	frames += 1
	if frames != 20:
		return
	var isla := main.find_child("Isla", true, false)
	if isla == null:
		print("BARRIDO sin isla")
		get_tree().quit()
		return
	var registry: Array = isla.get("registry")
	var road_hits := {}
	var float_hits := {}
	var float_max := {}
	var counts := {}
	var places := {}
	var unique := {}
	var buildings := 0
	for item: Dictionary in registry:
		var tipo: String = item["tipo"]
		var nombre: String = item["nombre"]
		var family := nombre.rstrip("0123456789_")
		if tipo == "edificio" or tipo == "taller":
			buildings += 1
			var xform: Transform3D = item["xform"]
			var mesh: Mesh = item["mesh"]
			var planta: Transform3D = item["planta"]
			counts[nombre] = int(counts.get(nombre, 0)) + 1
			if not places.has(nombre):
				places[nombre] = []
			(places[nombre] as Array).append(Vector2(planta.origin.x, planta.origin.z))
			unique[mesh.get_instance_id()] = true
			# Vértices del modelo en el mundo
			var verts := PackedVector3Array()
			for s in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(s)
				var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				for v in vs:
					verts.append(xform * v)
			var on_road := 0
			for v in verts:
				if v.y < CityGrid.ground_y(v.x, v.z) + 5.0 and StreetPlan.street_distance(Vector2(v.x, v.z)) < 6.9:
					on_road += 1
			if on_road > 0:
				road_hits[tipo + ":" + family] = int(road_hits.get(tipo + ":" + family, 0)) + 1
				print("CALZADA ", tipo, " ", nombre, " en ", Vector2(planta.origin.x, planta.origin.z).round(), " vértices ", on_road)
			# Perímetro: la geometría más baja junto a cada punto debe tocar el terreno
			if item["zocalo"] and tipo == "edificio":
				continue
			var w: float = item["w"]
			var d: float = item["d"]
			var samples: Array[Vector3] = []
			for k in int(w) + 1:
				samples.append(planta * Vector3(-w * 0.5 + k * w / maxf(int(w), 1), 0, d * 0.5))
				samples.append(planta * Vector3(-w * 0.5 + k * w / maxf(int(w), 1), 0, -d * 0.5))
			for k in int(d) + 1:
				samples.append(planta * Vector3(w * 0.5, 0, -d * 0.5 + k * d / maxf(int(d), 1)))
				samples.append(planta * Vector3(-w * 0.5, 0, -d * 0.5 + k * d / maxf(int(d), 1)))
			var worst := 0.0
			var bad := 0
			for q in samples:
				var lowest := INF
				for v in verts:
					if absf(v.x - q.x) < 1.3 and absf(v.z - q.z) < 1.3:
						lowest = minf(lowest, v.y)
				if lowest == INF:
					continue
				var gap := lowest - CityGrid.ground_y(q.x, q.z)
				if gap > 0.15:
					bad += 1
					worst = maxf(worst, gap)
			if bad > 0:
				float_hits[tipo + ":" + family] = int(float_hits.get(tipo + ":" + family, 0)) + 1
				float_max[tipo + ":" + family] = maxf(float(float_max.get(tipo + ":" + family, 0.0)), worst)
				print("FLOTA ", tipo, " ", nombre, " en ", Vector2(planta.origin.x, planta.origin.z).round(), " puntos ", bad, " hueco máx ", snappedf(worst, 0.01))
		elif tipo == "objeto" or tipo == "arbol":
			var p: Vector2 = item["p"]
			var r: float = item["r"]
			counts[nombre] = int(counts.get(nombre, 0)) + 1
			if not places.has(nombre):
				places[nombre] = []
			(places[nombre] as Array).append(p)
			# Faroles y semáforos van en la banqueta, pegados a la calzada
			var limit := 6.9 if tipo == "arbol" or nombre.begins_with("farol") or nombre == "semaforo" else 6.9 + r * 0.5
			if StreetPlan.street_distance(p) < limit:
				road_hits[tipo + ":" + nombre] = int(road_hits.get(tipo + ":" + nombre, 0)) + 1
				print("CALZADA ", tipo, " ", nombre, " en ", p.round())
			if item.has("base"):
				var low := INF
				for k in 9:
					var q := p + (Vector2.from_angle(TAU * k / 8.0) * r * 0.7 if k < 8 else Vector2.ZERO)
					low = minf(low, CityGrid.ground_y(q.x, q.y))
				var gap: float = float(item["base"]) - low
				if gap > 0.25:
					float_hits[tipo + ":" + nombre] = int(float_hits.get(tipo + ":" + nombre, 0)) + 1
					float_max[tipo + ":" + nombre] = maxf(float(float_max.get(tipo + ":" + nombre, 0.0)), gap)
					print("FLOTA ", tipo, " ", nombre, " en ", p.round(), " hueco ", snappedf(gap, 0.01))
		elif tipo == "escalinata":
			for point: Vector3 in item["puntos"]:
				if point == Vector3.INF:
					continue
				if StreetPlan.street_distance(Vector2(point.x, point.z)) < 6.9:
					road_hits["escalinata"] = int(road_hits.get("escalinata", 0)) + 1
					print("CALZADA escalinata en ", Vector2(point.x, point.z).round())
	print("BARRIDO edificios ", buildings, ", modelos distintos ", unique.size())
	print("BARRIDO sobre la calzada: ", road_hits if not road_hits.is_empty() else "ninguno")
	print("BARRIDO flotando: ", float_hits if not float_hits.is_empty() else "ninguno")
	if not float_max.is_empty():
		print("BARRIDO hueco máximo por tipo: ", float_max)
	# Repetición: copias y distancia mínima entre copias del mismo modelo
	var rows := []
	for nombre: String in counts:
		var pts: Array = places[nombre]
		var nearest := INF
		if pts.size() > 1 and pts.size() < 800:
			for i in pts.size():
				for j in range(i + 1, pts.size()):
					nearest = minf(nearest, (pts[i] as Vector2).distance_to(pts[j]))
		rows.append([counts[nombre], nombre, nearest])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows:
		print("REPITE ", row[1], " x", row[0], (" a %.0f m como mínimo" % row[2]) if row[2] != INF else "")
	get_tree().quit()
