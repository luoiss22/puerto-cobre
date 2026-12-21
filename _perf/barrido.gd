extends Node
## Barrido automático de Puerto Cobre y de Isla Plata, sin ventana:
##   godot --headless --path . res://_perf/barrido.tscn
## No depende de cómo se armó cada barrio: revisa lo que quedó en la escena.
##  - calzada (física): rayos sobre cada carril de cada calle; algo sólido a más de 30 cm del
##    asfalto es un estorbo
##  - calzada (dibujo): piezas de MultiMesh cuya planta cae dentro del arroyo vehicular, y
##    vértices de mallas a la altura de una persona sobre el arroyo
##  - flotando: rayos hacia abajo desde las esquinas de cada pieza de MultiMesh; un hueco de
##    más de 35 cm entre la pieza y lo que tiene debajo
##  - repetición: copias de cada modelo y la distancia mínima entre dos copias
## Cada hallazgo sale con su isla (ciudad o isla), su posición y el nombre del modelo o nodo.
var frames := 0
var main: Node
var space: PhysicsDirectSpaceState3D
var ray := PhysicsRayQueryParameters3D.new()
var report := {}
var examples := {}
const TREES := ["pino", "fresno", "palma", "tabachin", "abedul", "abeto", "seco", "arbol", "tree", "arbusto", "laurel", "cipres", "huizache", "nopal", "bush"]
## Lo que va en la calle a propósito: topes, coladeras, conos de obra, boyas o señales en el piso
const ROAD_OK := ["tope", "coladera", "cono", "registro", "alcantarilla", "manhole", "drain", "decal", "rampa"]


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func _physics_process(_d: float) -> void:
	# Isla Brasa se arma en segundo plano: el barrido espera a que termine
	var brasa := main.find_child("Brasa", true, false)
	if brasa != null and not brasa.lista:
		return
	frames += 1
	if frames != 40:
		return
	space = main.get_viewport().world_3d.direct_space_state
	ray.collision_mask = 1
	ray.hit_back_faces = false
	_road_physics()
	_visual_pass()
	_print()
	get_tree().quit()


func _where(p: Vector2) -> String:
	return "isla" if Isla.enabled and p.x > Isla.BRIDGE_END.x - 20.0 else "ciudad"


func _note(kind: String, p: Vector2, what: String, detail := "") -> void:
	var key := _where(p) + " " + kind
	report[key] = int(report.get(key, 0)) + 1
	if not examples.has(key):
		examples[key] = []
	var list: Array = examples[key]
	if list.size() < 400:
		list.append("%s en (%d, %d) %s" % [what, roundi(p.x), roundi(p.y), detail])


func _owner_name(node: Object) -> String:
	var n := node as Node
	var parts: Array[String] = []
	while n != null and n != main and parts.size() < 3:
		var s := String(n.name)
		var sc: Script = n.get_script()
		if sc != null:
			s += "<" + sc.resource_path.get_file() + ">"
		parts.push_front(s)
		n = n.get_parent()
	return "/".join(parts)


func _is_life(node: Object) -> bool:
	var n := node as Node
	while n != null:
		if n is CharacterBody3D or n is RigidBody3D or n is VehicleBody3D:
			return true
		n = n.get_parent()
	return false


func _surface(p: Vector2, flags: int) -> float:
	if flags & StreetPlan.DECK:
		var deck := CityGrid.deck_y(p.x, p.y)
		if deck > -50.0:
			return deck
	return CityGrid.ground_y(p.x, p.y)


## Distancia real al borde del arroyo: negativa adentro de la calzada
func _inside(p: Vector2) -> Array:
	var near := StreetPlan.nearest_street(p, 4.0, 0)
	return near


func _road_physics() -> void:
	for index in StreetPlan.segments.size():
		var edge := StreetPlan.segments[index]
		var flags := StreetPlan.flags[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var half := StreetPlan.half_widths[index]
		var length := a.distance_to(b)
		if length < 0.5:
			continue
		var dir := (b - a) / length
		var side := Vector2(-dir.y, dir.x)
		var steps := int(length / 2.0)
		for k in range(1, steps):
			var c := a + dir * (k * 2.0)
			for lateral: float in [-(half - 0.7), 0.0, half - 0.7]:
				var p := c + side * lateral
				# Cerca de otra calle (cruces) el arroyo de la otra manda
				var y := _surface(p, flags)
				ray.from = Vector3(p.x, y + 2.2, p.y)
				ray.to = Vector3(p.x, y - 0.4, p.y)
				var hit := space.intersect_ray(ray)
				if hit.is_empty():
					continue
				if _is_life(hit.collider):
					continue
				var top: float = (hit.position as Vector3).y
				if top > y + 0.3:
					_note("calzada_solido", p, _owner_name(hit.collider), "%.1f m sobre el asfalto" % (top - y))


func _mesh_name(mesh: Mesh) -> String:
	if mesh == null:
		return "?"
	if mesh.resource_name != "":
		return mesh.resource_name
	if mesh.resource_path != "":
		return mesh.resource_path.get_file()
	return "malla#%d" % (mesh.get_instance_id() % 100000)


var _feet := {}


## Planta del pie de un modelo: los vértices a menos de 30 cm de su punto más bajo. Para una
## palmera es la base del tronco; para una casa, toda su planta.
func _foot(mesh: Mesh) -> Array:
	if _feet.has(mesh):
		return _feet[mesh]
	var low := INF
	var all := PackedVector3Array()
	for s in mesh.get_surface_count():
		var vs: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		all.append_array(vs)
	for v in all:
		low = minf(low, v.y)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in all:
		if v.y < low + 0.3:
			lo = lo.min(Vector2(v.x, v.z))
			hi = hi.max(Vector2(v.x, v.z))
	var points: Array[Vector3] = [Vector3((lo.x + hi.x) * 0.5, low, (lo.y + hi.y) * 0.5)]
	if (hi - lo).x * (hi - lo).y > 1.0:
		for c: Vector2 in [Vector2(0.1, 0.1), Vector2(0.9, 0.1), Vector2(0.9, 0.9), Vector2(0.1, 0.9)]:
			points.append(Vector3(lerpf(lo.x, hi.x, c.x), low, lerpf(lo.y, hi.y, c.y)))
	_feet[mesh] = points
	return points


var _supports := {}  # celda -> Array[AABB]


func _support_top(q: Vector3, own: AABB) -> float:
	var best := -INF
	for box: AABB in _supports.get(Vector2i(floori(q.x / 8.0), floori(q.z / 8.0)), []):
		if box == own:
			continue
		if q.x < box.position.x or q.x > box.end.x or q.z < box.position.z or q.z > box.end.z:
			continue
		if box.end.y <= q.y + 0.1:
			best = maxf(best, box.end.y)
	return best


func _visual_pass() -> void:
	# Primero las cajas de todas las piezas, que pueden servir de apoyo (zócalos, losas, pilas)
	for node in main.find_children("*", "MultiMeshInstance3D", true, false):
		if _is_life(node):
			continue
		var mm := (node as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null:
			continue
		var box := mm.mesh.get_aabb()
		var base := (node as Node3D).global_transform
		for i in mm.instance_count:
			var world := (base * mm.get_instance_transform(i)) * box
			for cx in range(floori(world.position.x / 8.0), floori(world.end.x / 8.0) + 1):
				for cz in range(floori(world.position.z / 8.0), floori(world.end.z / 8.0) + 1):
					var key := Vector2i(cx, cz)
					if not _supports.has(key):
						_supports[key] = []
					(_supports[key] as Array).append(world)
	var placements := {}  # nombre -> Array[Vector2]
	for node in main.find_children("*", "GeometryInstance3D", true, false):
		if _is_life(node) or not (node as Node3D).is_visible_in_tree():
			continue
		var path := _owner_name(node)
		if path.contains("Player") or path.contains("Vehicles") or path.contains("Policia"):
			continue
		if node is MultiMeshInstance3D:
			var mm := (node as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null:
				continue
			var name := _mesh_name(mm.mesh)
			if name.begins_with("malla#"):
				name += "@" + path.get_slice("/", path.get_slice_count("/") - 2) + " " + str(mm.mesh.get_aabb().size.snapped(Vector3.ONE * 0.1))
			var box := mm.mesh.get_aabb()
			var base := (node as Node3D).global_transform
			var tree := false
			for t: String in TREES:
				if name.to_lower().contains(t):
					tree = true
			var road_ok := false
			for t: String in ROAD_OK:
				if name.to_lower().contains(t):
					road_ok = true
			for i in mm.instance_count:
				var xf := base * mm.get_instance_transform(i)
				var world := xf * box
				var center := world.get_center()
				# La posición del modelo es donde se plantó: el tronco de un árbol, no su copa
				var p := Vector2(xf.origin.x, xf.origin.z) if tree else Vector2(center.x, center.z)
				if not placements.has(name):
					placements[name] = []
				(placements[name] as Array).append(p)
				var bottom := world.position.y
				var ground := CityGrid.ground_y(p.x, p.y)
				# Sobre el agua o colgado muy arriba (letreros, cables, puentes): no cuenta
				if ground < Isla.SEA_Y + 0.2 and Isla.enabled and p.x > Isla.BRIDGE_START.x:
					continue
				if bottom > ground + 3.0 and CityGrid.deck_y(p.x, p.y) < bottom - 3.0:
					continue
				# Planta sobre el arroyo. La pintura de los pasos peatonales es una caja de 1.5 cm
				# inclinada con la calle: su caja alineada crece, pero no estorba a nadie
				var thin := (xf.basis.get_scale() * box.size)
				var flat := minf(thin.x, minf(thin.y, thin.z)) < 0.05
				if not road_ok and not flat and world.size.y > 0.4:
					var near := StreetPlan.nearest_street(p, 4.0, 0)
					if int(near[0]) >= 0 and float(near[1]) < -0.6:
						var y := _surface(p, StreetPlan.flags[int(near[0])])
						if bottom < y + 1.2 and world.end.y > y + 0.4:
							var tint := ""
							var mo := (node as GeometryInstance3D).material_override
							if mo is ShaderMaterial:
								tint = str((mo as ShaderMaterial).get_shader_parameter("base_color"))
							_note("calzada_pieza", p, name, "tamaño %s %s" % [str(world.size.snapped(Vector3.ONE * 0.1)), tint])
				# Hueco bajo el pie de la pieza: lo que tenga debajo, terreno, losa o zócalo
				var worst := 0.0
				# Un arbusto o un árbol se apoya en su tronco o su centro; la fronda puede salir de
				# la maceta o de la viga
				var feet: Array = [_foot(mm.mesh)[0]] if tree else _foot(mm.mesh)
				for f: Vector3 in feet:
					var q := xf * f
					# Desde un poco arriba del pie: lo que está dentro de una maceta o sobre una viga
					# encuentra la orilla de la maceta o la viga, no el suelo de abajo
					ray.from = q + Vector3.UP * 0.25
					ray.to = q + Vector3.DOWN * 8.0
					var hit := space.intersect_ray(ray)
					var floor_y := CityGrid.ground_y(q.x, q.z) if hit.is_empty() else (hit.position as Vector3).y
					floor_y = maxf(floor_y, _support_top(q, world))
					if floor_y < Isla.SEA_Y + 0.1 and q.x > Isla.BRIDGE_START.x:
						continue
					worst = maxf(worst, q.y - floor_y)
				# Las góndolas de la noria cuelgan de la rueda a propósito
				if worst > 0.35 and not path.contains("BahiaEsmeralda"):
					_note("flotando", p, name, "hueco %.2f m" % worst)
		elif node is MeshInstance3D:
			var mesh := (node as MeshInstance3D).mesh
			if mesh == null:
				continue
			var xf := (node as Node3D).global_transform
			var world := xf * mesh.get_aabb()
			# Calles, banquetas y terreno van a ras del piso; los vértices que cuentan son los que
			# quedan entre 35 cm y 2 m sobre el arroyo
			var hits := 0
			var first := Vector2.ZERO
			for s in mesh.get_surface_count():
				var vs: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				var stride := maxi(1, vs.size() / 60000)
				for i in range(0, vs.size(), stride):
					var w := xf * vs[i]
					var p := Vector2(w.x, w.z)
					if StreetPlan.street_distance(p) > 6.4:
						continue
					var near := StreetPlan.nearest_street(p, 4.0, 0)
					if int(near[0]) < 0 or float(near[1]) > -0.6:
						continue
					var y := _surface(p, StreetPlan.flags[int(near[0])])
					if w.y > y + 0.35 and w.y < y + 2.0:
						hits += 1
						if hits == 1:
							first = p
			if hits >= 4:
				_note("calzada_malla", first, path, "%d vértices, caja %s" % [hits, str(world.size.round())])
	# Repetición
	var rows := []
	for name: String in placements:
		var pts: Array = placements[name]
		var nearest := INF
		var bins := {}
		for p: Vector2 in pts:
			var key := Vector2i((p / 20.0).floor())
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					for q: Vector2 in bins.get(key + Vector2i(dx, dz), []):
						nearest = minf(nearest, p.distance_to(q))
			if not bins.has(key):
				bins[key] = []
			(bins[key] as Array).append(p)
		var city := 0
		var island := 0
		for p: Vector2 in pts:
			if _where(p) == "isla":
				island += 1
			else:
				city += 1
		rows.append([pts.size(), name, nearest, city, island])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows.slice(0, 60):
		print("REPITE %s x%d (ciudad %d, isla %d)%s" % [row[1], row[0], row[3], row[4], (" a %.1f m como mínimo" % row[2]) if row[2] != INF else ""])


func _print() -> void:
	for key: String in examples:
		for line: String in examples[key]:
			print("HALLAZGO ", key, ": ", line)
	print("BARRIDO ", report if not report.is_empty() else "sin hallazgos")
