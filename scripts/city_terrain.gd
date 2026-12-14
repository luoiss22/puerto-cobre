class_name CityTerrain
extends RefCounted

## Mallas y colisiones que siguen la altura de CityGrid.ground_y:
## el suelo, las calles, las banquetas, el pasto de las plazas y el muro del borde

## La colisión del suelo queda a esta altura sobre la malla, como la antigua caja del piso
const COLLISION_LIFT := 0.04
const COLLISION_CELL := 2.0


static func normal_at(x: float, z: float) -> Vector3:
	var e := 0.5
	var dx := CityGrid.ground_y(x + e, z) - CityGrid.ground_y(x - e, z)
	var dz := CityGrid.ground_y(x, z + e) - CityGrid.ground_y(x, z - e)
	return Vector3(-dx / (2.0 * e), 1.0, -dz / (2.0 * e)).normalized()


## Rectángulo que sigue el terreno, elevado `lift` metros. `cells` es el tamaño de celda deseado
static func patch(st: SurfaceTool, center: Vector2, half: Vector2, lift: float, cell: float) -> void:
	var columns := maxi(1, ceili(half.x * 2.0 / cell))
	var rows := maxi(1, ceili(half.y * 2.0 / cell))
	var start := center - half
	var step := Vector2(half.x * 2.0 / columns, half.y * 2.0 / rows)
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for row in rows + 1:
		for column in columns + 1:
			var x := start.x + column * step.x
			var z := start.y + row * step.y
			points.append(Vector3(x, CityGrid.ground_y(x, z) + lift, z))
			normals.append(normal_at(x, z))
	var width := columns + 1
	for row in rows:
		for column in columns:
			var a := row * width + column
			var b := a + 1
			var c := a + width + 1
			var d := a + width
			for index: int in [a, b, c, a, c, d]:
				st.set_normal(normals[index])
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(points[index])


## Cara de cuatro puntos con la normal hacia `facing`
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3, uv2 := Vector2.ZERO) -> void:
	var normal := (c - a).cross(b - a)
	var order: Array[Vector3] = [a, b, c, a, c, d]
	if normal.dot(facing) < 0.0:
		order = [a, c, b, a, d, c]
		normal = -normal
	st.set_normal(normal.normalized())
	st.set_uv2(uv2)
	for point in order:
		st.add_vertex(point)


## Losa de banqueta de una manzana: la cara de arriba sigue el terreno y el borde
## inclinado baja hasta la calle. El borde lleva UV2.x = 1 para pintarlo de amarillo
static func sidewalk(center: Vector2, half: float, top: float, curb: float, cell: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	patch(st, center, Vector2(half, half), top, cell)
	var segments := maxi(1, ceili(half * 2.0 / cell))
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for side in 4:
		var from := corners[side]
		var to := corners[(side + 1) % 4]
		var outward := Vector3(from.x + to.x, 0.0, from.y + to.y) * 0.5
		for segment in segments:
			var p0 := center + from.lerp(to, float(segment) / segments) * half
			var p1 := center + from.lerp(to, float(segment + 1) / segments) * half
			var q0 := center + from.lerp(to, float(segment) / segments) * (half + curb)
			var q1 := center + from.lerp(to, float(segment + 1) / segments) * (half + curb)
			quad(st,
				Vector3(p0.x, CityGrid.ground_y(p0.x, p0.y) + top, p0.y),
				Vector3(p1.x, CityGrid.ground_y(p1.x, p1.y) + top, p1.y),
				Vector3(q1.x, CityGrid.ground_y(q1.x, q1.y) + 0.015, q1.y),
				Vector3(q0.x, CityGrid.ground_y(q0.x, q0.y) + 0.015, q0.y),
				outward + Vector3.UP, Vector2(1.0, 0.0))
	return st.commit()


## Colisión del suelo: un mapa de alturas cada COLLISION_CELL metros, centrado en el origen
static func ground_body(half: float) -> StaticBody3D:
	var count := ceili(half / COLLISION_CELL) * 2 + 1
	var origin := -float(count - 1) * 0.5 * COLLISION_CELL
	var heights := PackedFloat32Array()
	heights.resize(count * count)
	for row in count:
		for column in count:
			var x := origin + column * COLLISION_CELL
			var z := origin + row * COLLISION_CELL
			# La escala uniforme de la forma multiplica también las alturas
			heights[row * count + column] = (CityGrid.ground_y(x, z) + COLLISION_LIFT) / COLLISION_CELL
	var shape := HeightMapShape3D.new()
	shape.map_width = count
	shape.map_depth = count
	shape.map_data = heights
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.scale = Vector3.ONE * COLLISION_CELL
	var body := StaticBody3D.new()
	body.add_child(collider)
	return body


## Muro bajo que sigue el terreno entre dos puntos
static func wall(st: SurfaceTool, from: Vector2, to: Vector2, thickness: float, height: float, cell: float) -> void:
	var length := from.distance_to(to)
	var along := (to - from) / length
	var across := Vector2(-along.y, along.x) * thickness * 0.5
	var segments := maxi(1, ceili(length / cell))
	for segment in segments:
		var a := from + along * length * float(segment) / segments
		var b := from + along * length * float(segment + 1) / segments
		var base_a := CityGrid.ground_y(a.x, a.y) - 0.3
		var base_b := CityGrid.ground_y(b.x, b.y) - 0.3
		var top_a := CityGrid.ground_y(a.x, a.y) + height
		var top_b := CityGrid.ground_y(b.x, b.y) + height
		for side: float in [-1.0, 1.0]:
			var oa := a + across * side
			var ob := b + across * side
			quad(st, Vector3(oa.x, base_a, oa.y), Vector3(ob.x, base_b, ob.y), Vector3(ob.x, top_b, ob.y), Vector3(oa.x, top_a, oa.y), Vector3(across.x * side, 0.0, across.y * side))
		var la := a - across
		var ra := a + across
		var lb := b - across
		var rb := b + across
		quad(st, Vector3(la.x, top_a, la.y), Vector3(ra.x, top_a, ra.y), Vector3(rb.x, top_b, rb.y), Vector3(lb.x, top_b, lb.y), Vector3.UP)
