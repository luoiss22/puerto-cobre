class_name KitBatch
extends RefCounted

## Junta las copias de cada modelo de kit en un MultiMesh por sector de la ciudad.
## Un sector tiene 64 m de lado: lejos se apaga entero y de cerca cuesta una
## llamada de dibujo por modelo. Las colisiones son cajas de la planta de cada pieza.

const Asientos := preload("res://scripts/asientos.gd")
const SECTOR := 64.0

## Lado del sector de este lote; los árboles sueltos de una ladera usan sectores
## más grandes para gastar menos llamadas de dibujo
var sector_size := SECTOR

var _items := {}  # [sector, modelo] -> Array de [Transform3D, Color]
var _bodies := {}  # sector -> Array de [Shape3D, Transform3D]
var _occluders := []
var _shapes := {}


## `paint` en negro deja el color horneado. `solid` agrega la caja de colisión.
func add(id: String, xform: Transform3D, paint := Color(0, 0, 0), solid := false) -> void:
	if id.begins_with("puesto_"):
		Asientos.puesto(xform)
	var sector := Vector2i(floori(xform.origin.x / sector_size), floori(xform.origin.z / sector_size))
	var key := [sector, id]
	if not _items.has(key):
		_items[key] = []
	(_items[key] as Array).append([xform, paint])
	if solid and (id.begins_with("fresno") or id.begins_with("tabachin") or id.begins_with("pino_") or id.begins_with("palma_")):
		# De un árbol solo estorba el tronco: bajo la copa se camina y pasan coches
		collider(Vector3(0.45, 3.0, 0.45), Transform3D(Basis.IDENTITY, xform.origin + Vector3(0, 1.5, 0)))
	elif solid:
		var box := KitCatalog.mesh(id).get_aabb()
		collider(Vector3(box.size.x, box.size.y, box.size.z) * xform.basis.get_scale(),
			Transform3D(xform.basis.orthonormalized(), xform * box.get_center()))


func collider(size: Vector3, xform: Transform3D) -> void:
	var sector := Vector2i(floori(xform.origin.x / sector_size), floori(xform.origin.z / sector_size))
	var key := size.snapped(Vector3.ONE * 0.05)
	if not _shapes.has(key):
		var shape := BoxShape3D.new()
		shape.size = key
		_shapes[key] = shape
	if not _bodies.has(sector):
		_bodies[sector] = []
	(_bodies[sector] as Array).append([_shapes[key], xform])


## Quita las plantas ya puestas alrededor de un punto, con su tope
func despeja(p: Vector2, radio: float) -> void:
	for key: Array in _items:
		var id: String = key[1]
		if not ["fresno", "tabachin", "pino", "arbusto", "nopal", "agave"].any(func(mata: String) -> bool: return id.begins_with(mata)):
			continue
		var quedan := []  # si no queda ninguna, el modelo sale de la lista
		for item: Array in _items[key]:
			var o: Vector3 = (item[0] as Transform3D).origin
			if Vector2(o.x, o.z).distance_to(p) > radio:
				quedan.append(item)
				continue
			for sector: Vector2i in _bodies:
				_bodies[sector] = (_bodies[sector] as Array).filter(func(cuerpo: Array) -> bool:
					var c: Vector3 = (cuerpo[1] as Transform3D).origin
					return Vector2(c.x, c.z).distance_to(Vector2(o.x, o.z)) > 0.6)
		_items[key] = quedan
	for key: Array in _items.keys():
		if (_items[key] as Array).is_empty():
			_items.erase(key)


## Volumen de oclusión para los edificios grandes
func occluder(size: Vector3, xform: Transform3D) -> void:
	_occluders.append([size, xform])


## `ranges` asigna la distancia de dibujo según el alto del modelo
func commit(parent: Node3D, near_range := 90.0, far_range := 190.0) -> Array[GeometryInstance3D]:
	var made: Array[GeometryInstance3D] = []
	for key: Array in _items:
		var placements: Array = _items[key]
		var id: String = key[1]
		var mesh := KitCatalog.mesh(id)
		if mesh == null:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		# En Compatibility el color de instancia multiplica al de vértice aunque no se use:
		# se activa en blanco para conservar los colores horneados
		batch.use_colors = true
		batch.use_custom_data = true
		batch.mesh = mesh
		batch.instance_count = placements.size()
		for i in placements.size():
			batch.set_instance_transform(i, placements[i][0])
			batch.set_instance_color(i, Color.WHITE)
			batch.set_instance_custom_data(i, placements[i][1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		instance.material_override = KitCatalog.material(id)
		var tall := mesh.get_aabb().size.y * (placements[0][0] as Transform3D).basis.get_scale().y
		# Los zócalos se apagan junto con las casas que sostienen
		# Los árboles con textura pesan más que un edificio del kit: se dibujan solo de cerca
		var textured := instance.material_override == null
		instance.visibility_range_end = far_range if (tall > 4.5 and not textured) or id == "zocalo" else near_range
		instance.visibility_range_end_margin = 10.0
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if tall < 2.0 and id != "zocalo":
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
		made.append(instance)
	for sector: Vector2i in _bodies:
		var body := StaticBody3D.new()
		parent.add_child(body)
		for item: Array in _bodies[sector]:
			var shape := CollisionShape3D.new()
			shape.shape = item[0]
			shape.transform = item[1]
			body.add_child(shape)
	for item: Array in _occluders:
		var occluder := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = item[0]
		occluder.occluder = box
		occluder.transform = item[1]
		parent.add_child(occluder)
	_items.clear()
	_bodies.clear()
	_occluders.clear()
	return made


static var _feet := {}


## Baja un objeto suelto hasta que su pie toque el punto más bajo del terreno bajo él. En una
## ladera un seto, una roca o un puesto de planta plana quedaba con una orilla en el aire; así
## se entierra un poco del lado de arriba. No baja más de `limit` metros: lo que pide más es un
## edificio y lleva su zócalo.
static func settle(id: String, xform: Transform3D, limit := 1.2) -> Transform3D:
	var mesh := KitCatalog.mesh(id)
	if mesh == null:
		return xform
	if not _feet.has(id):
		var low := INF
		var verts := PackedVector3Array()
		for s in mesh.get_surface_count():
			verts.append_array(mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
		for v in verts:
			low = minf(low, v.y)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for v in verts:
			if v.y < low + 0.3:
				lo = lo.min(Vector2(v.x, v.z))
				hi = hi.max(Vector2(v.x, v.z))
		var points: Array[Vector3] = [Vector3((lo.x + hi.x) * 0.5, low, (lo.y + hi.y) * 0.5)]
		for c: Vector2 in [Vector2(0.1, 0.1), Vector2(0.9, 0.1), Vector2(0.9, 0.9), Vector2(0.1, 0.9), Vector2(0.5, 0.1), Vector2(0.5, 0.9), Vector2(0.1, 0.5), Vector2(0.9, 0.5)]:
			points.append(Vector3(lerpf(lo.x, hi.x, c.x), low, lerpf(lo.y, hi.y, c.y)))
		_feet[id] = points
	var drop := footing_drop(id, xform)
	if drop <= 0.0 or drop > limit:
		return xform
	return xform.translated(Vector3.DOWN * drop)


## Cuánto hay que bajar el objeto para que ninguna orilla de su pie quede en el aire
static func footing_drop(id: String, xform: Transform3D) -> float:
	if not _feet.has(id):
		settle(id, Transform3D(Basis.IDENTITY, Vector3(0, -1000, 0)))
	var drop := 0.0
	for f: Vector3 in _feet.get(id, []):
		var q := xform * f
		drop = maxf(drop, q.y - CityGrid.ground_y(q.x, q.z) + 0.04)
	return drop
